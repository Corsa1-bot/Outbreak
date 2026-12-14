-- The Map 2 zombie types' own behaviour (PDF page 4; tuning Config/Asylum, stats Config/Zombies):
--   Straitjacket: arms bound (Rig DRESS / its model), a headbutt (Anim noArms) and a CHARGE: lean back + shriek
--     (attr Charge = server time), then a straight run at Speed that knocks the player it hits back (player attrs
--     KnockVec / KnockAt: client World/AsylumFX shoves the root) and staggers itself if it runs into a wall.
--   Nurse: weak, heals the damaged zombies round her every Every s (ZombieFX "NurseHeal": ring + beams), a soft
--     green-white light on her chest so players can pick her out and kill her first.
--   Vent Crawler: comes out of a ceiling vent (Build/BlackwellPickups.VENTS) behind the players: the grate rattles
--     (ZombieFX "VentRattle", the tell), falls (a loose physics copy) with dust, the crawler drops and lands crouched.
--   Sleeper: lies on a hospital bed in an open zone (placed at round start, Services/Zombies.runRound) and wakes on
--     a shot nearby (any player's Fire remote), damage, someone close, MaxSleep, or when only sleepers are left; it
--     sits up, swings off the bed and hunts.
-- Hooks: Services/Zombies calls Kinds.place (where it starts) and Kinds.onDeath; Zombie/Brain calls Kinds.prepare
-- (may yield: sleep / vent drop) and the returned tick (the charge). Kinds.died = { fn(zombie, pos) } (Services/Pickups),
-- called for EVERY zombie that dies, on every map (bosses too: check attrs Boss / Summoned).
-- Studio: workspace DevWake = true wakes every sleeper; DevAI shows attr Kind state.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Cfg = require(ReplicatedStorage.Shared.Config.Asylum)
local ZConfig = require(ReplicatedStorage.Shared.Config.Zombies)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Mover = require(script.Parent.Mover)
local Services = script.Parent.Parent.Services
local Survivors = require(Services.Survivors)
local Unlocks = require(Services.Unlocks)
local Vents = require(script.Parent.Parent.Build.BlackwellPickups)

local rad = math.rad
local rng = Random.new()

local Kinds = {}
Kinds.died = {} -- fn(zombie, pos): a zombie died, any map (Services/Pickups: a nurse's syringe, the rare item drops)

local sleepers = {} -- [zombie] = { pos, bed, wake = false }
local beds = nil -- cached { model, top: Vector3, axis: Vector3 } list
local takenBed = {} -- [bed model] = zombie
local ventUsed = {} -- [vent name] = os.clock() of its last drop

local function now()
	return workspace:GetServerTimeNow()
end

local function level(): Instance?
	local map = workspace:FindFirstChild("Map")
	return map and map:FindFirstChild("Level1")
end

function Kinds.onMap(): boolean
	local l = level()
	return l ~= nil and l:GetAttribute("Map") == "Blackwell"
end

-- the zone a point is in: the smallest Structure zone Bounds box holding it (boxes overlap)
local zoneBoxes = nil
local function zoneAt(pos: Vector3): number?
	if not zoneBoxes then
		zoneBoxes = {}
		local l = level()
		for _, m in l and l.Structure:GetChildren() or {} do
			local b = m:GetAttribute("Zone") and m:FindFirstChild("Bounds")
			if b and b:IsA("BasePart") then
				table.insert(zoneBoxes, { zone = m:GetAttribute("Zone"), cf = b.CFrame, size = b.Size })
			end
		end
	end
	local best, bestVol = nil, math.huge
	for _, z in zoneBoxes do
		local p = z.cf:PointToObjectSpace(pos)
		local h = z.size / 2
		if math.abs(p.X) <= h.X and math.abs(p.Y) <= h.Y + 1 and math.abs(p.Z) <= h.Z then
			local vol = z.size.X * z.size.Y * z.size.Z
			if vol < bestVol then
				best, bestVol = z.zone, vol
			end
		end
	end
	return best
end
Kinds.zoneAt = zoneAt

-- pos lies in a zone the players have not opened (its Structure Bounds box, smallest wins): never a place for a zombie
-- (user 2026-12-14, live Blackwell: "the last one spawned in a room that wasnt unlocked yet"). Services/Zombies' guard,
-- Brain's pounce landing, Revive's push and boss summons check it.
-- A zone reached only through another (spawn attr Via: Sub-Level B through the morgue, whose seal can open on a boss kill
-- with the morgue still shut) counts as shut until that one is open too.
local via = nil
function Kinds.lockedAt(pos: Vector3): boolean
	local zone = zoneAt(pos)
	if zone == nil then
		return false
	end
	if not via then
		via = {}
		local l = level()
		for _, s in l and l:FindFirstChild("Spawns") and l.Spawns:GetChildren() or {} do
			local z, v = s:GetAttribute("Zone"), s:GetAttribute("Via")
			if z and v then
				via[z] = v
			end
		end
	end
	return not Unlocks.isOpen(zone) or via[zone] ~= nil and not Unlocks.isOpen(via[zone])
end

local function players(): { BasePart }
	local list = {}
	for _, p in Survivors.list() do
		local _, r = Survivors.standing(p)
		if r then
			table.insert(list, r)
		end
	end
	return list
end

local function nearestRoot(pos: Vector3): (BasePart?, number)
	local best, bd = nil, math.huge
	for _, r in players() do
		local d = (r.Position - pos).Magnitude
		if d < bd then
			best, bd = r, d
		end
	end
	return best, bd
end

local sight = RaycastParams.new()
sight.CollisionGroup = "ZombieSight" -- the map only
local function floorUnder(pos: Vector3, depth: number): Vector3?
	local hit = workspace:Raycast(pos, Vector3.new(0, -depth, 0), sight)
	return hit and hit.Position
end

local function alive(zombie: Model, hum: Humanoid): boolean
	return zombie.Parent ~= nil and hum.Health > 0
end

-- ───────────────────────── Sleeper: beds ─────────────────────────
local function findBeds()
	beds = {}
	local l = level()
	if not l then
		return
	end
	for _, m in l:GetDescendants() do
		if m:IsA("Model") then
			for _, pat in Cfg.Sleeper.Beds do
				if m.Name:match(pat) then
					local cf, size = m:GetBoundingBox()
					local params = RaycastParams.new()
					params.FilterType = Enum.RaycastFilterType.Include
					params.FilterDescendantsInstances = { m }
					local hit = workspace:Raycast(cf.Position + Vector3.new(0, size.Y, 0), Vector3.new(0, -size.Y * 2, 0), params)
					-- the long horizontal axis of the box is the bed's length
					local axis = (size.Z >= size.X and cf.LookVector or cf.RightVector) * Vector3.new(1, 0, 1)
					if hit and axis.Magnitude > 0.1 then
						table.insert(beds, { model = m, top = hit.Position, axis = axis.Unit, zone = zoneAt(cf.Position) })
					end
					break
				end
			end
		end
	end
end

-- a free bed in an open zone, preferring ones the players aren't standing over
local function pickBed()
	if not beds then
		findBeds()
	end
	local list, weights, total = {}, {}, 0
	for _, b in beds do
		local taken = takenBed[b.model]
		if taken and not taken.Parent then
			takenBed[b.model], taken = nil, nil
		end
		if not taken and b.model.Parent and b.zone and Unlocks.isOpen(b.zone) then
			local _, d = nearestRoot(b.top)
			local w = d < 12 and 0.05 or d < 25 and 0.4 or 1
			table.insert(list, b)
			table.insert(weights, w)
			total += w
		end
	end
	local roll = rng:NextNumber(0, total)
	for i, b in list do
		roll -= weights[i]
		if roll <= 0 then
			return b
		end
	end
	return list[#list]
end

-- how many sleepers lie in wait at the start of this round (Services/Zombies.runRound)
function Kinds.sleeperCount(round: number): number
	local s = Cfg.Sleeper
	if not Kinds.onMap() or round < s.FromRound then
		return 0
	end
	local n = math.min(s.Max, 1 + (round - s.FromRound) // s.Every)
	if round >= Cfg.Late.From and round <= Cfg.Late.To then
		n += 1
	end
	if not beds then
		findBeds()
	end
	local free = 0
	for _, b in beds do
		if b.zone and Unlocks.isOpen(b.zone) and not (takenBed[b.model] and takenBed[b.model].Parent) then
			free += 1
		end
	end
	return math.min(n, free)
end

-- lying on its back along the bed, face up (LookVector = up, UpVector = toward the head end)
local function lyingFrame(zombie: Model, b): CFrame
	local chest = zombie:FindFirstChild("UpperTorso")
	local depth = chest and chest.Size.Z or 1
	local pos = b.top + Vector3.new(0, depth / 2 + 0.08, 0) - b.axis * 0.4
	local back = Vector3.new(0, -1, 0)
	return CFrame.fromMatrix(pos, b.axis:Cross(back), b.axis, back)
end

-- ───────────────────────── Vent Crawler: vents ─────────────────────────
local function pickVent()
	local folder = Vents.ensure()
	if not folder then
		return nil
	end
	local list, weights, total = {}, {}, 0
	local clock = os.clock()
	for _, v in Vents.VENTS do
		local name, at, zone = v[1], v[2], v[3]
		local model = folder:FindFirstChild(name)
		if model and Unlocks.isOpen(zone) and clock - (ventUsed[name] or -100) > Cfg.VentCrawler.Reuse then
			local floor = floorUnder(at - Vector3.new(0, 0.6, 0), 40)
			local r, d = nearestRoot(at)
			if floor and at.Y - floor.Y >= 4 and r and d >= Cfg.VentCrawler.Near and d <= Cfg.VentCrawler.Far then
				-- behind them: the vent lies against the way the nearest player is facing
				local look = r.CFrame.LookVector * Vector3.new(1, 0, 1)
				local to = (at - r.Position) * Vector3.new(1, 0, 1)
				local behind = look.Magnitude > 0.1 and to.Magnitude > 0.1 and look.Unit:Dot(to.Unit) < 0.1
				local w = behind and 3 or 0.5
				table.insert(list, { name = name, at = at, floor = floor, model = model })
				table.insert(weights, w)
				total += w
			end
		end
	end
	if #list == 0 then
		return nil
	end
	local roll = rng:NextNumber(0, total)
	for i, v in list do
		roll -= weights[i]
		if roll <= 0 then
			return v
		end
	end
	return list[#list]
end

-- Where a Map 2 type starts instead of a spawn point (nil = the normal spawn). Called before the zombie is parented;
-- it is anchored there until Kinds.prepare lets it go.
function Kinds.place(kind: string, zombie: Model, stand: number): CFrame?
	if not Kinds.onMap() then
		return nil
	end
	if kind == "Sleeper" then
		local b = pickBed()
		if not b then
			return nil
		end
		takenBed[b.model] = zombie
		sleepers[zombie] = { bed = b, pos = b.top, wake = false, since = os.clock() }
		zombie:SetAttribute("Sleeping", true)
		return lyingFrame(zombie, b)
	elseif kind == "VentCrawler" then
		local v = pickVent()
		if not v then
			return nil
		end
		ventUsed[v.name] = os.clock()
		zombie:SetAttribute("Vent", v.name)
		zombie:SetAttribute("VentFloor", v.floor)
		local face = nearestRoot(v.at)
		local look = face and Vector3.new(face.Position.X, v.at.Y, face.Position.Z) or v.at + Vector3.new(0, 0, -1)
		if (look - v.at).Magnitude < 0.1 then
			look = v.at + Vector3.new(0, 0, -1)
		end
		-- the drop starts with the head just under the hole. Until then it waits far over the roof (above a morgue vent
		-- is the theatre floor: anything "just above the ceiling" would stand in plain view up there)
		local root = zombie:FindFirstChild("HumanoidRootPart")
		local head = zombie:FindFirstChild("Head")
		local over = if root and head then head.Position.Y + head.Size.Y / 2 - root.Position.Y else stand
		local start = v.at - Vector3.new(0, over + 0.1, 0)
		zombie:SetAttribute("VentStart", CFrame.lookAt(start, Vector3.new(look.X, start.Y, look.Z)))
		return CFrame.new(v.at + Vector3.new(0, 80, 0))
	end
	return nil
end

-- a shot (or any loud noise) at pos: sleepers within ShotRadius wake
function Kinds.noise(pos: Vector3)
	for _, s in sleepers do
		if (s.pos - pos).Magnitude <= Cfg.Sleeper.ShotRadius then
			s.wake = true
		end
	end
end

local function fx(e)
	Remotes.get("ZombieFX"):FireAllClients(e)
end

local function tween(root: BasePart, from: CFrame, to: CFrame, time: number, ease: (number) -> number, hum: Humanoid)
	local t0 = os.clock()
	while hum.Health > 0 and root.Parent do
		local a = math.min(1, (os.clock() - t0) / time)
		root.CFrame = from:Lerp(to, ease(a))
		if a >= 1 then
			break
		end
		RunService.Heartbeat:Wait()
	end
end

local function smooth(a: number): number
	return a * a * (3 - 2 * a)
end

local function release(zombie: Model, root: BasePart)
	if root.Parent then
		root.Anchored = false
		pcall(root.SetNetworkOwner, root, nil)
	end
end

-- the Sleeper's night: lies still (no idle sway) until something wakes it, then gets up
local function sleep(zombie: Model, hum: Humanoid, root: BasePart, anim)
	local s = sleepers[zombie]
	if not s then
		return
	end
	for _, track in anim.tracks do
		track:Stop(0)
	end
	local health = hum.Health
	local hc = hum.HealthChanged:Connect(function(h)
		if h < health then
			s.wake = true
			s.hurt = true
		end
		health = h
	end)
	local quietSince = nil
	while alive(zombie, hum) and not s.wake do
		task.wait(0.2)
		if workspace:GetAttribute("Frozen") then
			continue
		end
		local _, d = nearestRoot(s.pos)
		if d <= Cfg.Sleeper.Touch or os.clock() - s.since > Cfg.Sleeper.MaxSleep or workspace:GetAttribute("DevWake") then
			s.wake = true
		end
		-- only sleepers left on the map: the round would wait forever
		local awake = 0
		for _, z in workspace.Zombies:GetChildren() do
			local h = z:FindFirstChildOfClass("Humanoid")
			if h and h.Health > 0 and not z:GetAttribute("Sleeping") then
				awake += 1
			end
		end
		quietSince = if awake == 0 then quietSince or os.clock() else nil
		if quietSince and os.clock() - quietSince > Cfg.Sleeper.LastAlone then
			s.wake = true
		end
	end
	-- a quiet wake (someone close, its time up, last alone) stirs first: attr Stir tells the clients to hush the world
	-- for Stir s (World/AsylumFX -> Sfx.hush) so the gasp lands in silence; a shot or a hit wakes it at once
	local stir = Cfg.Sleeper.Stir or 0
	if not s.hurt and stir > 0 and alive(zombie, hum) then
		zombie:SetAttribute("StirTime", stir)
		zombie:SetAttribute("Stir", now())
		local t0 = os.clock()
		while os.clock() - t0 < stir and not s.hurt and alive(zombie, hum) do
			task.wait(0.05)
		end
	end
	hc:Disconnect()
	if not alive(zombie, hum) then
		return
	end
	-- wake: a gasp (attack voice), sits bolt upright, swings its legs off the side and stands by the bed
	zombie:SetAttribute("Swing", (zombie:GetAttribute("Swing") or 0) + 1)
	zombie:SetAttribute("Woke", now())
	local b = s.bed
	local stand = hum.HipHeight + root.Size.Y / 2
	local lying = root.CFrame
	local foot = -b.axis
	local sit = CFrame.lookAt(b.top + Vector3.new(0, root.Size.Y / 2 + 0.6, 0) + b.axis * 0.6, b.top + Vector3.new(0, root.Size.Y / 2 + 0.6, 0) + b.axis * 0.6 + foot)
	anim:pose("RightHip", CFrame.Angles(rad(80), 0, 0), Cfg.Sleeper.WakeTime * 0.4)
	anim:pose("LeftHip", CFrame.Angles(rad(80), 0, 0), Cfg.Sleeper.WakeTime * 0.4)
	tween(root, lying, sit, Cfg.Sleeper.WakeTime * 0.4, function(a)
		return 1 - (1 - a) ^ 3
	end, hum)
	task.wait(0.15)
	local r = nearestRoot(b.top)
	local side = b.axis:Cross(Vector3.yAxis)
	if r and side:Dot(r.Position - b.top) < 0 then
		side = -side
	end
	local spot = b.top + side * 2.9
	local floor = floorUnder(spot + Vector3.new(0, 2, 0), 12) or (spot - Vector3.new(0, 2, 0))
	local standAt = floor + Vector3.new(0, stand, 0)
	local faceTo = r and Vector3.new(r.Position.X, standAt.Y, r.Position.Z) or standAt + side
	if (faceTo - standAt).Magnitude < 0.1 then
		faceTo = standAt + side
	end
	anim:pose("RightHip", CFrame.identity, Cfg.Sleeper.WakeTime * 0.5)
	anim:pose("LeftHip", CFrame.identity, Cfg.Sleeper.WakeTime * 0.5)
	tween(root, root.CFrame, CFrame.lookAt(standAt, faceTo), Cfg.Sleeper.WakeTime * 0.5, smooth, hum)
	sleepers[zombie] = nil
	takenBed[b.model] = nil
	zombie:SetAttribute("Sleeping", nil)
	anim.tracks.Idle:Play(0.2)
	release(zombie, root)
end

-- the Vent Crawler's entrance: rattle, the grate falls, it drops, lands crouched
local function ventDrop(zombie: Model, hum: Humanoid, root: BasePart, anim)
	local name = zombie:GetAttribute("Vent")
	local floor = zombie:GetAttribute("VentFloor")
	local folder = Vents.ensure()
	local vent = folder and folder:FindFirstChild(name)
	local data
	for _, v in Vents.VENTS do
		if v[1] == name then
			data = v
		end
	end
	if not vent or not data or typeof(floor) ~= "Vector3" then
		release(zombie, root)
		return
	end
	local C = Cfg.VentCrawler
	fx({ kind = "VentRattle", pos = data[2], vent = name, time = C.Rattle })
	task.wait(C.Rattle)
	if not alive(zombie, hum) then
		return
	end
	-- the grate falls: a loose copy (world-only collisions), the real one hidden until the vent is free again
	local grate = vent:FindFirstChild("Grate")
	if grate then
		local loose = grate:Clone()
		local main = loose.PrimaryPart
		for _, p in loose:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored = false
				p.CanCollide = p.Name == "Frame"
				p.CollisionGroup = "Gibs"
				if p ~= main then
					local w = Instance.new("WeldConstraint")
					w.Part0, w.Part1 = main, p
					w.Parent = p
				end
			end
		end
		loose.Parent = workspace
		main.AssemblyLinearVelocity = Vector3.new(rng:NextNumber(-3, 3), -4, rng:NextNumber(-3, 3))
		main.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-4, 4), 0, rng:NextNumber(-4, 4))
		game:GetService("Debris"):AddItem(loose, 7)
		for _, p in grate:GetDescendants() do
			if p:IsA("BasePart") then
				p.Transparency = 1
			end
		end
		task.delay(C.Reuse + 12, function()
			for _, p in grate:GetDescendants() do
				if p:IsA("BasePart") then
					p.Transparency = 0
				end
			end
		end)
	end
	fx({ kind = "VentDrop", pos = data[2], floor = floor, time = C.Drop })
	zombie:SetAttribute("Swing", (zombie:GetAttribute("Swing") or 0) + 1) -- a shriek as it drops
	local stand = hum.HipHeight + root.Size.Y / 2
	local start = zombie:GetAttribute("VentStart")
	local from = if typeof(start) == "CFrame" then start else CFrame.new(data[2] - Vector3.new(0, stand + 2, 0))
	root.CFrame = from
	local land = CFrame.lookAt(floor + Vector3.new(0, stand - 0.6, 0), floor + Vector3.new(0, stand - 0.6, 0) + from.LookVector * Vector3.new(1, 0, 1))
	anim:pose("Waist", CFrame.Angles(rad(30), 0, 0), C.Drop)
	tween(root, from * CFrame.Angles(rad(-25), 0, 0), land, C.Drop, function(a)
		return a * a
	end, hum)
	task.wait(C.Land)
	if not alive(zombie, hum) then
		return
	end
	root.CFrame = land + Vector3.new(0, 0.6, 0)
	-- hunched for good: the lean goes into its rest pose (like a crawler's prone base)
	if anim.base.Waist then
		anim.base.Waist = anim.base.Waist * CFrame.Angles(rad(16), 0, 0)
	end
	if anim.base.Neck then
		anim.base.Neck = anim.base.Neck * CFrame.Angles(rad(-14), 0, 0)
	end
	anim:pose("Waist", CFrame.identity, 0.3)
	anim:pose("Neck", CFrame.identity, 0.3)
	release(zombie, root)
end

-- ───────────────────────── Nurse: heal pulses ─────────────────────────
local function nurse(zombie: Model, hum: Humanoid, root: BasePart)
	local chest = zombie:FindFirstChild("UpperTorso") or root
	local glow = Instance.new("PointLight")
	glow.Name = "NurseGlow"
	glow.Color, glow.Range, glow.Brightness, glow.Shadows = Color3.fromRGB(200, 255, 225), 8, 0.9, false
	glow.Parent = chest
	local N = Cfg.Nurse
	task.spawn(function()
		while alive(zombie, hum) do
			task.wait(N.Every * rng:NextNumber(0.9, 1.1))
			if not alive(zombie, hum) or workspace:GetAttribute("Frozen") or zombie:GetAttribute("Sleeping") then
				continue
			end
			local hurt = {}
			for _, z in workspace.Zombies:GetChildren() do
				local h = z ~= zombie and not z:GetAttribute("Boss") and z:FindFirstChildOfClass("Humanoid")
				local r = h and z:FindFirstChild("HumanoidRootPart")
				if r and h.Health > 0 and h.Health < h.MaxHealth - 1 and (r.Position - root.Position).Magnitude <= N.Radius then
					table.insert(hurt, { z = z, h = h, missing = (h.MaxHealth - h.Health) / h.MaxHealth })
				end
			end
			if #hurt > 0 then
				table.sort(hurt, function(a, b)
					return a.missing > b.missing
				end)
				local targets = {}
				for i = 1, math.min(#hurt, N.MaxTargets) do
					local e = hurt[i]
					e.h.Health = math.min(e.h.MaxHealth, e.h.Health + e.h.MaxHealth * N.Share)
					table.insert(targets, e.z)
				end
				zombie:SetAttribute("Heals", (zombie:GetAttribute("Heals") or 0) + #targets)
				fx({ kind = "NurseHeal", pos = chest.Position, zombie = zombie, targets = targets, radius = N.Radius })
			end
		end
	end)
end

-- ───────────────────────── Straitjacket: the charge ─────────────────────────
local function knock(player: Player, dir: Vector3)
	local S = Cfg.Straitjacket
	player:SetAttribute("KnockVec", dir * S.Knock + Vector3.new(0, S.KnockUp, 0))
	player:SetAttribute("KnockTime", S.KnockTime)
	player:SetAttribute("KnockAt", now())
end
Kinds.knock = knock

local function charge(zombie: Model, hum: Humanoid, root: BasePart, anim, move, target: BasePart, damage: number)
	local S = Cfg.Straitjacket
	local base = hum.WalkSpeed
	move.face(target.Position)
	zombie:SetAttribute("Swing", (zombie:GetAttribute("Swing") or 0) + 1) -- the shriek
	zombie:SetAttribute("Charge", now())
	anim:pose("Waist", CFrame.Angles(rad(-16), 0, 0), S.WindUp * 0.8)
	anim:pose("Neck", CFrame.Angles(rad(-12), 0, 0), S.WindUp * 0.8)
	local t0 = os.clock()
	while os.clock() - t0 < S.WindUp and alive(zombie, hum) do
		if target.Parent then
			move.face(target.Position)
		end
		task.wait()
	end
	if not alive(zombie, hum) then
		return
	end
	move.go(root.Position) -- hands turning back to the Humanoid (AutoRotate) ...
	move.stop() -- ... with the mover standing aside
	local dir = (target.Position - root.Position) * Vector3.new(1, 0, 1)
	dir = dir.Magnitude > 0.1 and dir.Unit or root.CFrame.LookVector * Vector3.new(1, 0, 1)
	anim:pose("Waist", CFrame.Angles(rad(26), 0, 0), 0.15)
	anim:pose("Neck", CFrame.Angles(rad(-20), 0, 0), 0.15)
	hum.WalkSpeed = S.Speed
	zombie:SetAttribute("Charging", true)
	local hit, rammed = false, false
	t0 = os.clock()
	while alive(zombie, hum) do
		local t = os.clock() - t0
		if t > S.Time or workspace:GetAttribute("Frozen") then
			break
		end
		local dt = RunService.Heartbeat:Wait()
		local want = (target.Position - root.Position) * Vector3.new(1, 0, 1)
		if target.Parent and want.Magnitude > 4 and want.Unit:Dot(dir) > 0.4 then
			local cross = dir:Cross(want.Unit).Y
			dir = CFrame.Angles(0, math.clamp(cross, -1, 1) * rad(S.Turn) * dt, 0) * dir
		end
		hum:Move(dir)
		for _, p in Survivors.list() do
			local _, r = Survivors.standing(p)
			local off = r and r.Position - root.Position
			if off and math.abs(off.Y) < 4 then
				local f = off:Dot(dir)
				local side = (off - dir * f) * Vector3.new(1, 0, 1)
				if f > -0.5 and f < 3.4 and side.Magnitude < S.Width then
					hit = true
					Survivors.hurt(p, damage * S.DamageMult, root.Position)
					knock(p, dir)
				end
			end
		end
		if hit then
			break
		end
		local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
		if t > 0.3 and (speed < S.Speed * 0.3 or workspace:Raycast(root.Position, dir * 3.2, sight)) then
			rammed = true
			break
		end
		if want.Magnitude > 8 and want.Unit:Dot(dir) < -0.2 then
			break -- ran past: stop and turn
		end
	end
	hum:Move(Vector3.zero)
	hum.WalkSpeed = base
	zombie:SetAttribute("Charging", nil)
	anim:pose("Waist", CFrame.identity, 0.3)
	anim:pose("Neck", CFrame.identity, 0.3)
	if rammed and alive(zombie, hum) then
		zombie:SetAttribute("StunnedUntil", now() + S.Stagger) -- dazed (Brain stands it still)
		fx({ kind = "Spark", pos = root.Position + dir * 1.6, normal = -dir })
	end
	move.reset()
end

-- Brain.run calls this once before its loop. May yield (a Sleeper sleeps, a Vent Crawler drops in). Returns the
-- per-tick hook (or nil): tick(now, target, dist, reach, state) -> true when it acted this tick (a charge ran).
function Kinds.prepare(zombie: Model, stats, anim, move)
	local kind = zombie.Name
	local t = ZConfig.Types[kind]
	if not t or not t.Map then
		return nil
	end
	local hum = zombie:FindFirstChildOfClass("Humanoid")
	local root = zombie:FindFirstChild("HumanoidRootPart")
	if t.NoArms then
		anim.noArms = true -- the headbutt (Zombie/Anim)
	end
	if kind == "Sleeper" and sleepers[zombie] then
		sleep(zombie, hum, root, anim)
	elseif kind == "VentCrawler" and zombie:GetAttribute("Vent") then
		ventDrop(zombie, hum, root, anim)
	elseif kind == "Nurse" then
		nurse(zombie, hum, root)
	end
	if kind ~= "Straitjacket" then
		return nil
	end
	local S = Cfg.Straitjacket
	local last = os.clock() - S.Cooldown * 0.5
	return {
		tick = function(clock: number, target: BasePart?, dist: number, _reach: number, state: string): boolean
			if state ~= "Chase" or not target or root.Anchored or anim.crawling or clock - last < S.Cooldown
				or dist < S.ChargeMin or dist > S.ChargeMax or math.abs(target.Position.Y - root.Position.Y) > 3
				or hum:GetState() ~= Enum.HumanoidStateType.Running then
				return false
			end
			local stand = hum.HipHeight + root.Size.Y / 2
			if not Mover.clear(root.Position, Vector3.new(target.Position.X, root.Position.Y, target.Position.Z), stand, 1.4) then
				return false
			end
			last = clock
			charge(zombie, hum, root, anim, move, target, stats.damage)
			last = os.clock() + rng:NextNumber(0, 2)
			return true
		end,
	}
end

function Kinds.onDeath(zombie: Model)
	local s = sleepers[zombie]
	if s then
		sleepers[zombie] = nil
		takenBed[s.bed.model] = nil
	end
	-- every map (Services/Pickups: the rare syringe / defib kill drops run on Last Stop too since 2026-12-14)
	local root = zombie:FindFirstChild("HumanoidRootPart")
	for _, fn in Kinds.died do
		task.spawn(fn, zombie, root and root.Position)
	end
end

function Kinds.start()
	-- any player's shot is a noise the sleepers hear (the Fire remote's origin; Services/Combat checks the shot itself)
	Remotes.get("Fire").OnServerEvent:Connect(function(_player, _name, origin)
		if typeof(origin) == "Vector3" and next(sleepers) then
			Kinds.noise(origin)
		end
	end)
	workspace:GetAttributeChangedSignal("DevWake"):Connect(function()
		if workspace:GetAttribute("DevWake") then
			for _, s in sleepers do
				s.wake = true
			end
			task.delay(0.5, workspace.SetAttribute, workspace, "DevWake", nil)
		end
	end)
	-- the map can be swapped (Studio rebuild): bed + zone caches go stale
	workspace.ChildAdded:Connect(function(c)
		if c.Name == "Map" then
			beds, zoneBoxes, via = nil, nil, nil
		end
	end)
end

return Kinds
