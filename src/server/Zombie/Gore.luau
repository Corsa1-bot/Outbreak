-- Dismemberment: limbs soak up damage and come off where they're hit. Losing a leg makes a crawler.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Kill = require(ReplicatedStorage.Shared.Modules.Kill)
local Ragdoll = require(ReplicatedStorage.Shared.Modules.Ragdoll)
local Zombies = require(ReplicatedStorage.Shared.Config.Zombies)
local Upgrades = require(script.Parent.Parent.Services.Upgrades)

-- hit part -> the piece that gets cut off (its own Motor6D is the one that breaks)
local PIECE = Kill.PIECE
local LEGS = { LeftUpperLeg = true, LeftLowerLeg = true, RightUpperLeg = true, RightLowerLeg = true }

local SOFT = "rbxasset://textures/particles/smoke_main.dds"
local rng = Random.new()
local HANDBACK = 2.5 -- s a killer's client simulates the corpse before the server takes it back

local Gore = {}
Gore.lastGib = nil -- the name of the piece the latest sever took off (main-slot melee: Services/Combat)
Gore.heavy = false -- set round a Big melee swing's Damage.apply: the cut piece is thrown hard (Services/Combat)

-- Anything that changes a zombie's assembly (a joint gone, a stump welded on) hands its root back to AUTOMATIC network
-- ownership, and next to a player that means the player's client: the zombie stood still on every screen until
-- Zombie/Mover took it back (user 2026-12-19: "the zombie freezes for a split second when shooting it"; measured: one
-- client-owned spell per hit, ~19 frames each). Take it back at once, and again next frame (the reset lands when the
-- assembly is rebuilt); Mover also checks every frame.
local function claim(zombie: Model)
	local root = zombie:FindFirstChild("HumanoidRootPart")
	local hum = zombie:FindFirstChildOfClass("Humanoid")
	if not (root and hum and hum.Health > 0) then
		return
	end
	local function own()
		if root.Parent and not root.Anchored and root:GetNetworkOwnershipAuto() then
			pcall(root.SetNetworkOwner, root, nil)
		end
	end
	own()
	task.defer(own)
end
Gore.claim = claim

-- which body piece a hit part belongs to ("Head", "LeftUpperArm", ...), or nil
function Gore.piece(part: BasePart): string?
	return PIECE[part.Name]
end

local function gibFolder()
	local f = workspace:FindFirstChild("Gibs")
	if not f then
		f = Instance.new("Folder")
		f.Name = "Gibs"
		f.Parent = workspace
	end
	return f
end

local function weldTo(part: BasePart, to: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = to, part
	w.Parent = part
end

local stump = Ragdoll.stump

-- Spurts of droplets out of the wound, a burst of mist, then a slow drip.
local function bleed(on: BasePart, at: Vector3, out: Vector3, strength: number)
	local att = Instance.new("Attachment")
	att.Parent = on
	att.WorldCFrame = CFrame.lookAt(at, at + out) * CFrame.Angles(-math.pi / 2, 0, 0)

	local drops = Instance.new("ParticleEmitter")
	drops.Texture = SOFT
	drops.Color = ColorSequence.new(Color3.fromRGB(110, 6, 6), Color3.fromRGB(60, 0, 0))
	drops.LightInfluence = 1
	drops.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.32), NumberSequenceKeypoint.new(1, 0.08) })
	drops.Transparency = NumberSequence.new(0.05)
	drops.Lifetime = NumberRange.new(0.5, 0.9)
	drops.Speed = NumberRange.new(9 * strength, 16 * strength)
	drops.SpreadAngle = Vector2.new(18, 18)
	drops.Acceleration = Vector3.new(0, -70, 0)
	drops.Rotation = NumberRange.new(0, 360)
	drops.Rate = 90
	drops.Parent = att

	local mist = drops:Clone()
	mist.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1.6) })
	mist.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	mist.Lifetime = NumberRange.new(0.25, 0.45)
	mist.Speed = NumberRange.new(3, 6)
	mist.SpreadAngle = Vector2.new(50, 50)
	mist.Acceleration = Vector3.new(0, -8, 0)
	mist.Drag = 6
	mist.Rate = 0
	mist.Parent = att
	mist:Emit(14)

	-- pulse like a heartbeat, then drip
	task.spawn(function()
		for i = 1, 4 do
			drops.Rate = 110 / i
			task.wait(0.22)
			drops.Rate = 8
			task.wait(0.18)
		end
		drops.Speed = NumberRange.new(0.5, 2)
		drops.Rate = 5
		task.wait(4)
		drops.Enabled = false
	end)
end

-- Motor6D inside `part` that holds it to its parent part.
local function jointOf(part: BasePart): Motor6D?
	for _, c in part:GetChildren() do
		if c:IsA("Motor6D") and c.Part1 == part then
			return c
		end
	end
	return nil
end

-- Swap a Motor6D for a loose ball socket (ragdoll) with body-like limits (Shared/Modules/Ragdoll).
function Gore.loosen(motor: Motor6D)
	Ragdoll.socket(motor)
	motor:Destroy()
end

-- A piece comes off. The server only takes it away (stump + bleed on the body); the flying piece is drawn by every
-- client on its own (FX/BloodGibs) from the ZombieFX "Sever" event, cloned from that client's own view of the body the
-- moment the event lands (it is fired BEFORE the parts go, on the reliable remote: same stream as the removal). The
-- server used to throw the real parts: a server-simulated assembly that showed up on screens late and stood still for
-- most of its first 0.8 s (measured 27-33 of 48 frames, 2026-12-19). The killer's instant copy (World/Ragdolls) keeps
-- its own piece instead.
function Gore.sever(zombie: Model, pieceName: string, dir: Vector3, _owner: Player?)
	local piece = zombie:FindFirstChild(pieceName)
	local joint = piece and jointOf(piece)
	if not joint then
		return
	end
	local body = joint.Part0
	local at = (body.CFrame * joint.C0).Position
	local out = (piece.Position - at).Unit
	local width = math.min(piece.Size.X, piece.Size.Z) * 0.9

	-- the piece plus everything hanging off it
	local chain, found = { piece }, { [piece] = true }
	local grew = true
	while grew do
		grew = false
		for _, m in zombie:GetDescendants() do
			if m:IsA("Motor6D") and found[m.Part0] and m.Part1 and not found[m.Part1] then
				found[m.Part1] = true
				table.insert(chain, m.Part1)
				grew = true
			end
		end
	end
	local accessories = {}
	for _, acc in zombie:GetChildren() do
		local handle = acc:IsA("Accessory") and acc:FindFirstChild("Handle")
		local weld = handle and handle:FindFirstChildWhichIsA("JointInstance")
		if weld and (found[weld.Part0] or found[weld.Part1]) then
			table.insert(accessories, acc)
		end
	end

	local heavy = Gore.heavy
	local kick = dir * rng:NextNumber(18, 30) + Vector3.new(0, rng:NextNumber(12, 20), 0) + out * 8
	if heavy then
		kick += dir * 45 + Vector3.new(0, 22, 0) -- a Big melee swing throws it off hard, away from the swing
	end
	local names = {}
	for _, p in chain do
		table.insert(names, p.Name)
	end
	Remotes.get("ZombieFX"):FireAllClients({
		kind = "Sever", zombie = zombie, limb = pieceName, parts = names, part = body, pos = at, normal = out,
		kick = kick, spin = rng:NextUnitVector() * rng:NextNumber(4, 9), heavy = heavy or nil,
	})

	joint:Destroy()
	for _, acc in accessories do
		acc:Destroy()
	end
	for _, p in chain do
		p:Destroy()
	end
	stump(body, at, out, width)
	bleed(body, at, out, 1)
	Gore.lastGib = pieceName
	claim(zombie)
	if LEGS[pieceName] then
		zombie:SetAttribute("Crawler", true)
	end
end

-- Armoured zombies: the helmet parts (named Helmet*) come off as one loose piece.
function Gore.knockHelmet(zombie: Model, dir: Vector3)
	zombie:SetAttribute("Helmet", nil)
	local head = zombie:FindFirstChild("Head")
	if not head then
		return
	end
	local gib = Instance.new("Model")
	gib.Name = zombie.Name .. "_Helmet"
	local main
	for _, p in head:GetChildren() do
		if p:IsA("BasePart") and p.Name:sub(1, 6) == "Helmet" then
			for _, w in p:GetChildren() do
				if w:IsA("WeldConstraint") then
					w:Destroy()
				end
			end
			p.Parent = gib
			if main then
				weldTo(p, main)
			else
				main = p
			end
		end
	end
	if not main then
		return
	end
	for _, p in gib:GetChildren() do
		p.CanCollide = p == main
		p.Massless = p ~= main
		p.CollisionGroup = "Gibs"
	end
	gib.PrimaryPart = main
	gib.Parent = gibFolder()
	pcall(main.SetNetworkOwner, main, nil)
	local mass = main.AssemblyMass
	main:ApplyImpulse((dir * 14 + Vector3.new(0, 18, 0)) * mass)
	main:ApplyAngularImpulse(rng:NextUnitVector() * mass * 6)
	task.delay(10, function()
		gib:Destroy()
	end)
	claim(zombie)
end

-- Takes off a random limb that's still attached (Splatter upgrade).
function Gore.severRandom(zombie: Model, dir: Vector3)
	local left = {}
	for _, name in PIECE do
		if name ~= "Head" and zombie:FindFirstChild(name) and not table.find(left, name) then
			table.insert(left, name)
		end
	end
	if #left > 0 then
		Gore.sever(zombie, left[rng:NextInteger(1, #left)], dir)
	end
end

-- Called for every hit. Limbs have their own HP (Config LimbHealth, sped up by upgrades);
-- the head only comes off on a kill. Returns true if this hit took the head off.
function Gore.hit(zombie: Model, part: BasePart, damage: number, killing: boolean, pos: Vector3, dir: Vector3, player: Player?, kind: string?): boolean
	if zombie:GetAttribute("Boss") then
		-- the boss keeps his limbs (his pose is animated as a whole); he just bleeds (the wound mark: FX/Blood)
		Remotes.get("Gore"):FireAllClients({ zombie = zombie, part = part, pos = pos, normal = -dir, severed = false, progress = 0.7, wound = 0.7 })
		return false
	end
	local pieceName = PIECE[part.Name]
	local piece = pieceName and zombie:FindFirstChild(pieceName)
	local progress = 0
	if piece and pieceName ~= "Head" then
		local limbHp = Zombies.LimbHealth * (Zombies.Types[zombie.Name] and Zombies.Types[zombie.Name].LimbMult or 1)
		local scale = Upgrades.stat(player, "LimbDamageMult") * (LEGS[pieceName] and Upgrades.stat(player, "LegDamageMult") or 1)
		local key = "Dmg_" .. pieceName
		local total = (zombie:GetAttribute(key) or 0) + damage * scale
		zombie:SetAttribute(key, total)
		progress = total / limbHp
		if kind == "knife" and Upgrades.stat(player, "KnifeSever") > 0 then
			progress = math.max(progress, 1)
		end
	end
	local cut = piece ~= nil and (killing or progress >= 1)
	if cut and pieceName == "Head" and zombie:GetAttribute("KeepHead") then
		cut = false -- a melee blade is lodged in it (Services/Combat): it yanks free instead
	end
	-- blood, the wound mark and the flinch are drawn by the clients (FX/Blood, World/ZombieFlinch): the server used to weld a
	-- wound part on and tween the joint's C0 here, and that weld handed the zombie to the shooter's client every hit.
	-- by = the shooter: their client already flinched it the frame they fired (Combat/Gun)
	Remotes.get("Gore"):FireAllClients({
		zombie = zombie, part = part, pos = pos, normal = -dir, limb = pieceName, severed = false, by = player and player.UserId,
		progress = progress, wound = if pieceName == "Head" then 0.3 elseif piece then progress else 0.4,
		flinch = if cut then nil elseif not piece then 0.35 elseif pieceName == "Head" then 0.5 else 0.9,
	})
	if cut then
		Gore.sever(zombie, pieceName, dir, killing and player or nil)
		return pieceName == "Head"
	end
	return false
end

-- Dead zombie goes limp at once and gets knocked back by the killing blow (Ragdoll.push: knock = Kill.knock of the
-- weapon, snap = a head kill with the head still on). owner = the killer whose client already shows its own instant
-- copy (World/Ragdolls): the corpse is theirs to simulate, so it picks up exactly where their copy is.
function Gore.ragdoll(zombie: Model, dir: Vector3?, hitPart: BasePart?, knock: number?, snap: boolean?, owner: Player?)
	local hum = zombie:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	for _, t in animator and animator:GetPlayingAnimationTracks() or {} do
		t:Stop(0)
	end
	for _, m in zombie:GetDescendants() do
		if m:IsA("Motor6D") then
			Gore.loosen(m)
		elseif m:IsA("AlignOrientation") or m:IsA("LinearVelocity") or m:IsA("AngularVelocity") then
			m.Enabled = false -- the walk's steering (Zombie/Mover) lets go now, not on its next step
		end
	end
	local parts = {}
	for _, p in zombie:GetChildren() do
		if p:IsA("BasePart") then
			p.CanCollide = p.Name ~= "HumanoidRootPart"
			p.CanQuery = false
			p.CollisionGroup = "Gibs"
			table.insert(parts, p)
		end
	end
	local root = zombie:FindFirstChild("HumanoidRootPart")
	if root then
		root.Anchored = false
		root.Massless = true
	end
	if dir then
		Ragdoll.push(zombie, hitPart, dir, knock or 1, snap)
	end
	for _, p in parts do
		pcall(p.SetNetworkOwner, p, owner)
	end
	if owner then
		zombie:SetAttribute("RagdollOwner", owner.UserId)
		-- the killer's client only needs the body for the fall (its copy hands over in < 1.5 s); after that it comes back
		-- to the server, so a fast killer isn't simulating and uploading every corpse of the last CorpseTime s (~15
		-- loose limbs each) on top of their own shots (co-op desync 2026-12-03)
		task.delay(HANDBACK, function()
			for _, p in parts do
				if p.Parent == zombie then
					pcall(p.SetNetworkOwner, p, nil)
				end
			end
		end)
	end
end

return Gore
