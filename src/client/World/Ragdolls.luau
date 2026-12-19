-- The killer's own instant ragdoll (user 2026-12-03: "i still notice when killing zombies they dont ragdoll instantly, we
-- want that natural gritty flow with ragdoll as zombie dies").
--
-- The server's corpse reaches this screen a round trip after the hit, and then Roblox's interpolation buffer holds the
-- newly loose parts a few more frames (measured in Studio before this: limp body moving 37 frames after the shot, of
-- which 19 were #442's stagger). So the shooting client calls the kill itself with the server's own maths
-- (Shared/Modules/Kill: a lower bound, never more damage than the server deals) and, the same frame, swaps the zombie
-- for a local copy that is already a ragdoll: loose joints with body-like limits, the walk's momentum, the weapon's
-- shove (Ragdoll.push), the cut piece flying off (Zombie/Gore cuts the hit piece on a killing blow).
--
-- The server ragdolls in the same step it registers the kill and gives the corpse to the killer (attr RagdollOwner).
-- Once this client simulates the real parts, it moves them to where the copy's are, with the copy's velocities, and
-- drops the copy: from then on the real corpse is the one on screen (stumps, wounds, blood stick to it) and the
-- other players see it fall the same way. A call the server doesn't confirm in CONFIRM s is undone (zombie shown again).
-- If the server gave the corpse to someone else, the copy stays until the corpse is cleaned up.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local ZConfig = require(ReplicatedStorage.Shared.Config.Zombies)
local Kill = require(ReplicatedStorage.Shared.Modules.Kill)
local Ragdoll = require(ReplicatedStorage.Shared.Modules.Ragdoll)
local Zombies = require(ReplicatedStorage.Shared.Modules.Zombies)
local Quality = require(script.Parent.Parent.FX.Quality)
local BloodGibs = require(script.Parent.Parent.FX.BloodGibs)
local Diag = require(script.Parent.Parent.Diag)

local me = Players.LocalPlayer
local rng = Random.new()

local Ragdolls = {}

local CONFIRM = 1 -- s for the server to agree it died; else the copy goes and the zombie shows again
local GIB_WAIT = 0.2 -- s after the server's cut piece shows before ours hands it its state (its ownership should be here by then)
local MAX = 6 -- copies alive at once at full quality (a shotgun into a crowd); past that the server's corpse shows
-- Out of sync = no calls (co-op desync 2026-12-03: "zombies were spawning on top of them (not rendering)"). Every call
-- hides the real zombie; one the server doesn't confirm shows it again CONFIRM s later, right where it now stands. When
-- the server is refusing our shots (a laggy link) that is a horde turning invisible and popping back on top of you.
-- So: no calls while the ping is past MAX_PING, and UNDO_LIMIT undone calls inside UNDO_WINDOW s pause them PAUSE s.
local MAX_PING = 0.3 -- s (GetNetworkPing)
local UNDO_LIMIT, UNDO_WINDOW, PAUSE = 2, 10, 20

local live = {} -- real zombie -> state
local flying = {} -- local cut pieces waiting for the server's
local sent = {} -- real zombie -> { dmg, hp, at }: damage sent that the replicated Health may not show yet
local folder: Folder? = nil
local undos = {} -- os.clock() of each call the server undid, newest last
local pausedUntil = 0

local function undone(zombie: Model)
	local now = os.clock()
	table.insert(undos, now)
	while undos[1] and now - undos[1] > UNDO_WINDOW do
		table.remove(undos, 1)
	end
	Diag.note(("ragdoll call undone: %s lives (ping %d ms)"):format(zombie.Name, me:GetNetworkPing() * 1000))
	if #undos >= UNDO_LIMIT and now >= pausedUntil then
		pausedUntil = now + PAUSE
		Diag.note(("ragdoll calls paused %d s: %d undone in %d s"):format(PAUSE, #undos, UNDO_WINDOW))
	end
end

-- may this client call kills right now?
local function calling(): boolean
	return os.clock() >= pausedUntil and me:GetNetworkPing() <= MAX_PING
end

local function getFolder(): Folder
	if not folder or not folder.Parent then
		folder = Instance.new("Folder")
		folder.Name = "LocalRagdolls"
		folder.Parent = workspace
	end
	return folder :: Folder
end

-- ---------------------------------------------------------------- hiding the real body while the copy is drawn
local function hide(st, d: Instance)
	if d:IsA("BasePart") or d:IsA("Decal") then -- (Texture is a Decal)
		if st.hidden[d] == nil then
			st.hidden[d] = d.LocalTransparencyModifier
		end
		d.LocalTransparencyModifier = 1
	elseif d:IsA("Light") or d:IsA("SurfaceGui") then
		if st.hidden[d] == nil then
			st.hidden[d] = d.Enabled
		end
		d.Enabled = false
	end
end

local function showOne(hidden, d: Instance)
	local was = hidden[d]
	if was == nil then
		return
	end
	hidden[d] = nil
	if d:IsA("BasePart") or d:IsA("Decal") then
		d.LocalTransparencyModifier = was
	else
		(d :: any).Enabled = was
	end
end

local function showTree(hidden, root: Instance)
	showOne(hidden, root)
	for _, d in root:GetDescendants() do
		showOne(hidden, d)
	end
end

-- ---------------------------------------------------------------- the copy
-- every part hanging off `piece` through the copy's motors (a forearm takes the hand)
local function chainOf(model: Model, piece: BasePart)
	local found = { [piece] = true }
	local grew = true
	while grew do
		grew = false
		for _, m in model:GetDescendants() do
			if m:IsA("Motor6D") and m.Part0 and found[m.Part0] and m.Part1 and not found[m.Part1] then
				found[m.Part1] = true
				grew = true
			end
		end
	end
	return found
end

local STRIP = { "Humanoid", "Sound", "BaseScript", "ParticleEmitter", "Beam", "Trail", "AlignOrientation", "LinearVelocity",
	"AngularVelocity", "BodyMover", "ProximityPrompt", "BillboardGui", "ClickDetector" }
local function strip(d: Instance): boolean
	for _, c in STRIP do
		if d:IsA(c) then
			return true
		end
	end
	return d.Name == "Blocker" -- the players' bump column (Zombie/Rig)
end

local function count(t): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

-- Swap `zombie` for a ragdolled copy this frame. hit = the part the killing blow landed on, knock = Kill.knock,
-- snap = a head kill (the head whips back if it stays on), cut = the piece the server cuts off (Kill.PIECE), heavy = a
-- Big melee swing (the cut piece is thrown hard, Services/Combat).
function Ragdolls.predict(zombie: Model, hit: BasePart, dir: Vector3, knock: number, snap: boolean, cut: string?, heavy: boolean?)
	if live[zombie] or count(live) >= Quality.cap(MAX, 2) or not calling() then
		return
	end
	local hum = zombie:FindFirstChildOfClass("Humanoid")
	local realRoot = zombie:FindFirstChild("HumanoidRootPart")
	if not hum or not realRoot then
		return
	end
	local archivable = zombie.Archivable
	zombie.Archivable = true
	local copy = zombie:Clone()
	zombie.Archivable = archivable
	if not copy then
		return
	end
	copy.Name = zombie.Name .. "_Ragdoll"

	-- the piece the server will cut: it leaves with everything below it and stumps both sides
	local gib
	local piece = cut and copy:FindFirstChild(cut)
	if piece and piece:IsA("BasePart") then
		local joint
		for _, m in piece:GetChildren() do
			if m:IsA("Motor6D") and m.Part1 == piece then
				joint = m
			end
		end
		if joint and joint.Part0 then
			local body = joint.Part0
			local at = (body.CFrame * joint.C0).Position
			local out = (piece.Position - at).Unit
			local width = math.min(piece.Size.X, piece.Size.Z) * 0.9
			local chain = chainOf(copy, piece)
			joint:Destroy()
			gib = Instance.new("Model")
			gib.Name = copy.Name .. "_" .. cut
			for p in chain do
				p.Parent = gib
			end
			for _, acc in copy:GetChildren() do
				local handle = acc:IsA("Accessory") and acc:FindFirstChild("Handle")
				local weld = handle and handle:FindFirstChildWhichIsA("JointInstance")
				if weld and (chain[weld.Part0] or chain[weld.Part1]) then
					acc.Parent = gib
				end
			end
			Ragdoll.stump(body, at, out, width)
			Ragdoll.stump(piece, at, -out, width)
			gib:SetAttribute("Out", out)
		end
	end

	for _, model in { copy, gib } do
		for _, d in model:GetDescendants() do
			if strip(d) then
				d:Destroy()
			end
		end
		for _, d in model:GetDescendants() do
			if d:IsA("Motor6D") then
				Ragdoll.socket(d)
				d:Destroy()
			end
		end
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = false
				d.CanQuery, d.CanTouch = false, false
				d.CollisionGroup = "Gibs"
				d.CanCollide = d.Parent == model and d.Name ~= "HumanoidRootPart"
			end
		end
	end
	local root = copy:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.Massless = true
	end

	local v = realRoot.AssemblyLinearVelocity
	copy.Parent = getFolder()
	for _, p in copy:GetChildren() do
		if p:IsA("BasePart") then
			p.AssemblyLinearVelocity = v
		end
	end
	local copyHit = hit and copy:FindFirstChild(hit.Name)
	Ragdoll.push(copy, copyHit and copyHit:IsA("BasePart") and copyHit or nil, dir, knock, snap)

	local st = { zombie = zombie, hum = hum, copy = copy, hidden = {}, conns = {}, at = os.clock(), showing = "copy" }
	for _, d in zombie:GetDescendants() do
		hide(st, d)
	end
	-- stumps / wounds the server adds meanwhile belong to the corpse we take over: keep them hidden until then
	table.insert(st.conns, zombie.DescendantAdded:Connect(function(d)
		if st.showing == "copy" then
			hide(st, d)
		end
	end))
	-- pieces the server takes off (the one we called, Splatter's extra, a lodged head yanked free, a helmet): the one we
	-- called stays hidden until our flying copy of it hands over; any other leaves the copy and shows for real
	table.insert(st.conns, zombie.DescendantRemoving:Connect(function(d)
		if not (d:IsA("BasePart") or d:IsA("Accessory")) then
			return
		end
		local path, node = {}, d
		while node and node ~= zombie do
			table.insert(path, 1, node.Name)
			node = node.Parent
		end
		task.defer(function()
			if live[zombie] ~= st or d:IsDescendantOf(zombie) then
				return
			end
			local top = d
			while top.Parent and not top.Parent:IsA("Model") and top.Parent ~= workspace do
				top = top.Parent
			end
			local g = st.gib
			if g and top.Parent and top.Parent.Name == g.name then
				g.realModel = top.Parent
				g.seen = g.seen or os.clock()
				return
			end
			local twin: Instance? = copy
			for _, n in path do
				twin = twin and twin:FindFirstChild(n)
			end
			if twin then
				twin:Destroy()
			end
			showTree(st.hidden, d)
		end)
	end))
	live[zombie] = st

	if gib then
		local out = gib:GetAttribute("Out") or dir
		gib.Parent = getFolder()
		local kick = dir * rng:NextNumber(18, 30) + Vector3.new(0, rng:NextNumber(12, 20), 0) + out * 8
		if heavy then
			kick += dir * 45 + Vector3.new(0, 22, 0)
		end
		for _, p in gib:GetChildren() do
			if p:IsA("BasePart") then
				p.AssemblyLinearVelocity = v + kick
				p.AssemblyAngularVelocity = rng:NextUnitVector() * rng:NextNumber(4, 9)
			end
		end
		st.gib = { model = gib, cut = cut, name = zombie.Name .. "_" .. cut, st = st }
		table.insert(flying, st.gib)
	end
end

-- ---------------------------------------------------------------- handing over to the real corpse
-- The client can't ask who simulates a part (GetNetworkOwner is server-only, ReceiveAge reads 0 for server-owned parts
-- too), so the hand-over checks itself: the real corpse takes the copy's state and shows, the copy keeps simulating
-- out of sight for VERIFY frames, and if the real torso drifts off it (our writes were overwritten: the ownership
-- hadn't reached us yet) the copy comes back and we try again a moment later.
local VERIFY = 8 -- frames
local DRIFT = 0.8 -- studs between the real torso and the hidden copy's that means "not ours yet"
local TURN = math.cos(math.rad(15)) -- ... or this far turned from it
local RETRY = 0.12 -- s before the next try
local TRIES = 6
local SETTLE = 0.05 -- s after RagdollOwner shows before the first try

local function copyState(from: BasePart, to: BasePart)
	to.CFrame = from.CFrame
	to.AssemblyLinearVelocity = from.AssemblyLinearVelocity
	to.AssemblyAngularVelocity = from.AssemblyAngularVelocity
end

local function copyVisible(st, on: boolean)
	for _, d in st.copy:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			d.LocalTransparencyModifier = on and 0 or 1
		elseif d:IsA("Light") or d:IsA("SurfaceGui") then
			d.Enabled = on
		end
	end
end

local function showReal(st)
	local g = st.gib
	local flyingReal = g and g.model.Parent and g.realModel
	for d in st.hidden do
		if not (flyingReal and d:IsDescendantOf(flyingReal)) then
			showOne(st.hidden, d)
		end
	end
end

-- real corpse takes the copy's place (the copy stays, hidden, until the hand-over checks out)
local function takeOver(st)
	local zombie = st.zombie
	for _, c in st.copy:GetChildren() do
		local r = c:IsA("BasePart") and zombie:FindFirstChild(c.Name)
		if r and r:IsA("BasePart") and r.Parent == zombie then
			copyState(c, r)
		end
	end
	st.showing = "real"
	st.checks = 0
	st.tries = (st.tries or 0) + 1
	showReal(st)
	copyVisible(st, false)
end

-- the hand-over didn't take: the copy shows again
local function takeBack(st)
	st.showing = "copy"
	for _, d in st.zombie:GetDescendants() do
		hide(st, d)
	end
	copyVisible(st, true)
	st.retryAt = os.clock() + RETRY
end

local function finish(st, showRealCorpse: boolean)
	for _, c in st.conns do
		c:Disconnect()
	end
	if showRealCorpse or st.showing == "copy" then
		showReal(st)
	end
	st.copy:Destroy()
	if live[st.zombie] == st then
		live[st.zombie] = nil
	end
	st.done = true
end

local function dropGib(g, takeOver: boolean)
	local real = g.realModel
	if real then
		for _, c in g.model:GetChildren() do
			local r = c:IsA("BasePart") and real:FindFirstChild(c.Name)
			if takeOver and r and r:IsA("BasePart") then
				copyState(c, r)
			end
		end
		showTree(g.st.hidden, real)
	end
	g.model:Destroy()
	local i = table.find(flying, g)
	if i then
		table.remove(flying, i)
	end
end

local entry, flyingStep
local function step()
	local now = os.clock()
	for z, rec in sent do
		if now - rec.at > 1 then
			sent[z] = nil
		end
	end
	for zombie, st in live do
		-- (protected per body: one that errors is shown for real and dropped, never left hidden)
		local ok = Diag.call("ragdoll", entry, zombie, st, now)
		if not ok then
			pcall(showTree, st.hidden, zombie)
			pcall(function()
				for _, c in st.conns do
					c:Disconnect()
				end
				st.copy:Destroy()
			end)
			live[zombie] = nil
			st.done = true
		end
	end
	flyingStep(now)
end

entry = function(zombie: Model, st, now: number)
	do
		if not zombie.Parent then
			finish(st, true)
		elseif st.hum.Health > 0 and st.showing == "copy" then
			if now - st.at > CONFIRM then
				finish(st, true) -- the server says it lives: show it again
				undone(zombie)
			end
		elseif st.showing == "real" then
			local real = zombie:FindFirstChild("UpperTorso")
			local mine = st.copy:FindFirstChild("UpperTorso")
			if not (real and mine and real:IsA("BasePart") and mine:IsA("BasePart")) then
				finish(st, true)
			elseif (real.Position - mine.Position).Magnitude > DRIFT or real.CFrame.UpVector:Dot(mine.CFrame.UpVector) < TURN then
				takeBack(st)
			else
				st.checks += 1
				if st.checks >= VERIFY then
					finish(st, true)
				end
			end
		elseif not st.keep and now >= (st.retryAt or 0) then
			local owner = zombie:GetAttribute("RagdollOwner")
			if owner == me.UserId and (st.tries or 0) < TRIES then
				-- (the ownership itself can land a frame or two after the attr: a short wait saves most take-backs)
				st.ownerAt = st.ownerAt or now
				if now - st.ownerAt >= SETTLE then
					takeOver(st)
				end
			elseif owner ~= nil or now - st.at > CONFIRM + 1 then
				st.keep = true -- someone else's corpse (or never ours): the copy stays drawn until it's cleaned up
			end
		end
	end
end

flyingStep = function(now: number)
	for i = #flying, 1, -1 do
		local g = flying[i]
		local ok = Diag.call("gib", function()
			local zombie = g.st.zombie
			local realPiece = g.realModel and g.realModel:FindFirstChild(g.cut)
			if not zombie.Parent or (g.st.done and not g.realModel) or now - g.st.at > CONFIRM + GIB_WAIT + 1 then
				dropGib(g, false) -- no cut came (a lodged blade kept the head on), it was undone, or the corpse is gone
			elseif realPiece and realPiece:IsA("BasePart") then
				-- (no way to see the hand-over from here: give the ownership GIB_WAIT to arrive, then take its state over)
				if now - g.seen > GIB_WAIT then
					dropGib(g, zombie:GetAttribute("GibOwner_" .. g.cut) == me.UserId)
				end
			end
		end)
		if not ok then
			pcall(function()
				g.model:Destroy()
				if g.realModel then
					showTree(g.st.hidden, g.realModel)
				end
			end)
			local j = table.find(flying, g)
			if j then
				table.remove(flying, j)
			end
		end
	end
end
RunService.Heartbeat:Connect(function()
	Diag.call("ragdollStep", step)
end)

-- The server's cut (ZombieFX "Sever", FX/BloodGibs): no real piece flies any more (2026-12-19), so the piece our copy
-- threw is confirmed and kept as the flying limb; any other cut on a body whose copy is on screen is cloned from the copy.
BloodGibs.claim = function(zombie: Model, limb: string): Model?
	for i = #flying, 1, -1 do
		local g = flying[i]
		if g.st.zombie == zombie and g.cut == limb and g.model.Parent then
			table.remove(flying, i)
			BloodGibs.keep(g.model)
			return g.model
		end
	end
	return nil
end
BloodGibs.source = function(zombie: Model): Model?
	local st = live[zombie]
	return if st and st.showing == "copy" and st.copy.Parent then st.copy else nil
end

-- ---------------------------------------------------------------- calling the kill (a lower bound of the server's maths)
local function levelDamage(name: string): number
	local level = Weapons.Levels[me:GetAttribute("Level_" .. name) or 1] or Weapons.Levels[1]
	return level.Damage or 1
end

local function liveHum(zombie: Instance?): Humanoid?
	if not zombie or not zombie:IsA("Model") or live[zombie] or zombie:GetAttribute("Boss") ~= nil or zombie:GetAttribute("Invulnerable") then
		return nil
	end
	local hum = zombie:FindFirstChildOfClass("Humanoid")
	return hum and hum.Health > 0 and hum or nil
end

-- a vest soaks body hits, a helmet the head (Zombie/Damage)
local function armour(zombie: Model, zone: string, dmg: number): number
	local t = ZConfig.Types[zombie.Name]
	if t and t.Armour and (zone == "Torso" or zone == "Neck") then
		return dmg * t.Armour
	elseif t and t.Helmet and zone == "Head" and zombie:GetAttribute("Helmet") then
		return dmg * t.Helmet
	end
	return dmg
end

-- adds this hit to what was sent at this zombie since its replicated Health last changed; a kill -> predict
local function judge(zombie: Model, hum: Humanoid, part: BasePart, dir: Vector3, dealt: number, knock: number, head: boolean, mayCut: boolean, heavy: boolean?)
	local now = os.clock()
	local s = sent[zombie]
	local before = (s and s.hp == hum.Health and now - s.at < 0.5) and s.dmg or 0
	local total = before + dealt
	if (workspace:GetAttribute("PowerUpOneShot") or 0) > workspace:GetServerTimeNow() then
		total = math.huge -- One Shot drop
	end
	sent[zombie] = { dmg = total, hp = hum.Health, at = now }
	if total >= hum.Health then
		local cut = mayCut and Kill.PIECE[part.Name] or nil
		Ragdolls.predict(zombie, part, dir, knock, head, cut, heavy)
	end
end

-- Guns (Combat/Gun, after the Fire remote): shots = the Fire payload, { {dir, hit, hitPos, hit2, hitPos2, ...}, ... }.
function Ragdolls.shot(name: string, cfg, origin: Vector3, shots)
	if type(cfg) ~= "table" or cfg.Projectile or cfg.Chain or cfg.Cone then
		return -- area guns: the server picks who they hit
	end
	local knock = Kill.knock(cfg)
	local base = cfg.Damage * levelDamage(name)
	for _, s in shots do
		local dir = s[1]
		local mult = 1
		for k = 0, cfg.Penetration or 0 do
			local hit, pos = s[2 + 2 * k], s[3 + 2 * k]
			if typeof(hit) ~= "Instance" or typeof(pos) ~= "Vector3" or typeof(dir) ~= "Vector3" then
				break
			end
			if k > 0 then
				mult *= cfg.PenDamage or 1
			end
			local zombie = Zombies.modelOf(hit)
			local hum = liveHum(zombie)
			if hum then
				local f = cfg.Falloff
				local d = (pos - origin).Magnitude
				local share = f and 1 - (1 - f[3]) * math.clamp((d - f[1]) / (f[2] - f[1]), 0, 1) or 1
				local zone = Kill.zone(hit, pos)
				local head = zone == "Head" or zone == "Weak"
				local dmg = base * share * mult * (head and Kill.gunHead(cfg) or 1) * ZConfig.HitMult[if zone == "Weak" then "Head" else zone]
				judge(zombie, hum, hit, dir.Unit, armour(zombie, zone, dmg), knock, head, true)
			end
		end
	end
end

-- Main-slot melee (Combat/Melee, after the Knife remote): hits = { {part, pos}, ... }, move = the swing's index.
function Ragdolls.melee(name: string, cfg, hits, move: number?, look: Vector3)
	if type(cfg) ~= "table" then
		return
	end
	local m = move and cfg.Moves and cfg.Moves[move]
	local least = 1 -- the server keeps its own combo count: the weakest move is the safe call
	if cfg.Moves then
		least = math.huge
		for _, mv in cfg.Moves do
			least = math.min(least, mv.Mult or 1)
		end
	end
	local big = m ~= nil and m.Big == true
	local knock = Kill.knock(cfg, big)
	local flat = look * Vector3.new(1, 0, 1)
	local dir = flat.Magnitude > 0.01 and flat.Unit or look
	for _, h in hits do
		local hit, pos = h[1], h[2]
		if typeof(hit) ~= "Instance" or not hit:IsA("BasePart") or typeof(pos) ~= "Vector3" then
			continue
		end
		if not Kill.PIECE[hit.Name] and hit.Parent:IsA("BasePart") and Kill.PIECE[hit.Parent.Name] then
			hit = hit.Parent -- a skin part counts as the body part it rides on (as the server does)
		end
		local zombie = Zombies.modelOf(hit)
		local hum = liveHum(zombie)
		if hum then
			local dealt = cfg.Damage * least * levelDamage(name)
			if cfg.OneShot then
				dealt = math.max(dealt, (zombie:GetAttribute("MaxHealth") or hum.MaxHealth) * cfg.OneShot * least * 1.05)
			end
			local zone = Kill.zone(hit, pos)
			local head = zone == "Head" or zone == "Weak"
			if head then
				dealt *= ZConfig.MeleeHeadMult
			end
			-- a head hit that may lodge the blade (Stick, not a Big swing) may keep its head: don't call that cut
			local mayCut = not (Kill.PIECE[hit.Name] == "Head" and not big and (cfg.Stick or 0) > 0)
			judge(zombie, hum, hit, dir, armour(zombie, zone, dealt), knock, head, mayCut, big)
		end
	end
end

-- Knife slot (Combat/Knife, after the Knife remote): one stab. from = the player's root (the server's push direction).
function Ragdolls.knife(cfg, hit: Instance?, pos: Vector3?, from: Vector3)
	if type(cfg) ~= "table" or typeof(hit) ~= "Instance" or not hit:IsA("BasePart") then
		return
	end
	local zombie = Zombies.modelOf(hit)
	local hum = liveHum(zombie)
	if not hum then
		return
	end
	pos = pos or hit.Position
	local zone = Kill.zone(hit, pos :: Vector3)
	local head = zone == "Head" or zone == "Weak"
	local dealt = cfg.Damage * (head and ZConfig.MeleeHeadMult or 1)
	local to = hit.Position - from
	if to.Magnitude < 0.01 then
		return
	end
	judge(zombie, hum, hit, to.Unit, armour(zombie, zone, dealt), Kill.knock(cfg), head, true)
end

-- (Studio probes) copies alive right now
function Ragdolls.count(): number
	return count(live)
end

-- the weapon scripts call these mid-attack: an error in a kill call is logged, never thrown into the gun / swing
local api: any = Ragdolls
for _, key in { "shot", "melee", "knife" } do
	local raw = api[key]
	api[key] = function(...)
		Diag.call("ragdoll." .. key, raw, ...)
	end
end

return Ragdolls
