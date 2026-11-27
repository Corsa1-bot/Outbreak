-- Dismemberment: limbs soak up damage and come off where they're hit. Losing a leg makes a crawler.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Surface = require(ReplicatedStorage.Shared.Modules.Surface)
local Zombies = require(ReplicatedStorage.Shared.Config.Zombies)
local Upgrades = require(script.Parent.Parent.Services.Upgrades)

-- hit part -> the piece that gets cut off (its own Motor6D is the one that breaks)
local PIECE = {
	Head = "Head",
	LeftUpperArm = "LeftUpperArm", LeftLowerArm = "LeftLowerArm", LeftHand = "LeftLowerArm",
	RightUpperArm = "RightUpperArm", RightLowerArm = "RightLowerArm", RightHand = "RightLowerArm",
	LeftUpperLeg = "LeftUpperLeg", LeftLowerLeg = "LeftLowerLeg", LeftFoot = "LeftLowerLeg",
	RightUpperLeg = "RightUpperLeg", RightLowerLeg = "RightLowerLeg", RightFoot = "RightLowerLeg",
}
local LEGS = { LeftUpperLeg = true, LeftLowerLeg = true, RightUpperLeg = true, RightLowerLeg = true }

local FLESH = Color3.fromRGB(96, 14, 12)
local BONE = Color3.fromRGB(214, 204, 178)
local SOFT = "rbxasset://textures/particles/smoke_main.dds"
local rng = Random.new()

local Gore = {}
Gore.lastGib = nil -- the piece the latest sever threw (main-slot melee flings it harder: Services/Combat)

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

-- Red cap with a bone nub, facing `out` from the joint.
local function stump(on: BasePart, at: Vector3, out: Vector3, width: number)
	local frame = CFrame.lookAt(at, at + out) * CFrame.Angles(0, math.rad(90), 0)
	local cap = Instance.new("Part")
	cap.Name = "Stump"
	cap.Shape = Enum.PartType.Cylinder
	cap.Size = Vector3.new(0.18, width, width)
	cap.CFrame = frame
	cap.Color = FLESH
	cap.Material = Enum.Material.SmoothPlastic
	cap.Reflectance = 0.08
	cap.CanCollide, cap.CanQuery, cap.CanTouch, cap.Massless = false, false, false, true
	local bone = cap:Clone()
	bone.Name = "Bone"
	bone.Size = Vector3.new(0.45, width * 0.32, width * 0.32)
	bone.CFrame = frame * CFrame.new(0.2, 0, 0)
	bone.Color = BONE
	bone.Reflectance = 0
	cap.Parent, bone.Parent = on, on
	weldTo(cap, on)
	weldTo(bone, on)
end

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

-- Swap a Motor6D for a loose ball socket (ragdoll), using the R15 rig attachments.
function Gore.loosen(motor: Motor6D)
	local a0 = motor.Part0 and motor.Part0:FindFirstChild(motor.Name .. "RigAttachment")
	local a1 = motor.Part1 and motor.Part1:FindFirstChild(motor.Name .. "RigAttachment")
	if a0 and a1 then
		local socket = Instance.new("BallSocketConstraint")
		socket.Attachment0, socket.Attachment1 = a0, a1
		socket.LimitsEnabled = true
		socket.UpperAngle = 70
		socket.TwistLimitsEnabled = true
		socket.TwistLowerAngle, socket.TwistUpperAngle = -30, 30
		socket.Parent = motor.Part1
	end
	motor:Destroy()
end

function Gore.sever(zombie: Model, pieceName: string, dir: Vector3)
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

	joint:Destroy()
	local gib = Instance.new("Model")
	gib.Name = zombie.Name .. "_" .. pieceName
	for _, p in chain do
		for _, m in p:GetChildren() do
			if m:IsA("Motor6D") then
				Gore.loosen(m)
			end
		end
		p.Parent = gib
		p.CanCollide = true
		p.CanQuery = false
		p.Massless = false
		p.CollisionGroup = "Gibs"
	end
	for _, acc in zombie:GetChildren() do
		local handle = acc:IsA("Accessory") and acc:FindFirstChild("Handle")
		local weld = handle and handle:FindFirstChildWhichIsA("JointInstance")
		if weld and (found[weld.Part0] or found[weld.Part1]) then
			acc.Parent = gib
		end
	end
	gib.Parent = gibFolder()

	stump(body, at, out, width)
	stump(piece, at, -out, width)
	bleed(body, at, out, 1)
	bleed(piece, at, -out, 0.5)

	pcall(piece.SetNetworkOwner, piece, nil)
	Gore.lastGib = piece
	local mass = piece.AssemblyMass
	local kick = dir * rng:NextNumber(18, 30) + Vector3.new(0, rng:NextNumber(12, 20), 0) + out * 8
	piece:ApplyImpulse(kick * mass)
	piece:ApplyAngularImpulse(rng:NextUnitVector() * mass * rng:NextNumber(4, 9))
	task.delay(12, function()
		gib:Destroy()
	end)

	Remotes.get("Gore"):FireAllClients({ zombie = zombie, part = body, pos = at, normal = out, limb = pieceName, severed = true })
	if LEGS[pieceName] then
		zombie:SetAttribute("Crawler", true)
	end
end

-- Snap the hit joint away from the shot, then let it settle back.
local resting = {}
local function flinch(motor: Motor6D?, dir: Vector3, strength: number)
	if not motor or not motor.Part0 then
		return
	end
	local base = resting[motor] or motor.C0
	resting[motor] = base
	local away = motor.Part0.CFrame:VectorToObjectSpace(dir)
	local kick = CFrame.Angles(-away.Z * strength, rng:NextNumber(-0.25, 0.25), away.X * strength)
	motor.C0 = base * kick
	local back = TweenService:Create(motor, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { C0 = base })
	back.Completed:Once(function()
		if resting[motor] == base then
			resting[motor] = nil
		end
	end)
	back:Play()
end

-- A dark wound patch where the bullet went in, so you can see a limb getting chewed up.
local function wound(part: BasePart, pos: Vector3, dir: Vector3, progress: number)
	-- `part` is a hit box; the wound goes on the body you see, or nowhere
	local model = part:FindFirstAncestorOfClass("Model")
	local at, normal, seen = Surface.body(model, pos, dir)
	if not at or not seen then
		return
	end
	pos, dir = at, -normal
	if (part:GetAttribute("Wounds") or 0) >= (model:GetAttribute("Boss") and 14 or 4) then
		return
	end
	part:SetAttribute("Wounds", (part:GetAttribute("Wounds") or 0) + 1)
	local s = 0.22 + 0.25 * math.min(progress, 1)
	local w = Instance.new("Part")
	w.Name = "Wound"
	w.Size = Vector3.new(s * rng:NextNumber(0.8, 1.3), s, 0.06)
	w.CFrame = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, rng:NextNumber(0, math.pi))
	w.Color = rng:NextNumber() < 0.5 and Color3.fromRGB(72, 10, 9) or Color3.fromRGB(46, 5, 5)
	w.Material = Enum.Material.SmoothPlastic
	w.Reflectance = 0.15
	w.CanCollide, w.CanQuery, w.CanTouch, w.Massless = false, false, false, true
	w.Parent = part
	weldTo(w, seen)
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
		-- the boss keeps his limbs (his pose is animated as a whole); he just bleeds
		Remotes.get("Gore"):FireAllClients({ zombie = zombie, part = part, pos = pos, normal = -dir, severed = false, progress = 0.7 })
		wound(part, pos, dir, 0.7)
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
	Remotes.get("Gore"):FireAllClients({
		zombie = zombie, part = part, pos = pos, normal = -dir, limb = pieceName, severed = false, progress = progress,
	})
	if not piece then
		flinch(jointOf(part), dir, 0.35)
		wound(part, pos, dir, 0.4)
		return false
	end
	local cut = killing or progress >= 1
	if cut and pieceName == "Head" and zombie:GetAttribute("KeepHead") then
		cut = false -- a melee blade is lodged in it (Services/Combat): it yanks free instead
	end
	if cut then
		Gore.sever(zombie, pieceName, dir)
		return pieceName == "Head"
	end
	flinch(jointOf(piece), dir, pieceName == "Head" and 0.5 or 0.9)
	wound(part, pos, dir, pieceName == "Head" and 0.3 or progress)
	return false
end

-- Dead zombie goes limp and gets knocked back by the last hit.
function Gore.ragdoll(zombie: Model, dir: Vector3?, hitPart: BasePart?)
	for _, m in zombie:GetDescendants() do
		if m:IsA("Motor6D") then
			Gore.loosen(m)
		end
	end
	for _, p in zombie:GetChildren() do
		if p:IsA("BasePart") then
			p.CanCollide = p.Name ~= "HumanoidRootPart"
			p.CanQuery = false
			p.CollisionGroup = "Gibs"
		end
	end
	local root = zombie:FindFirstChild("HumanoidRootPart")
	if root then
		root.Anchored = false
		root.Massless = true
		pcall(root.SetNetworkOwner, root, nil)
	end
	if dir and hitPart and hitPart.Parent then
		hitPart:ApplyImpulse((dir * 14 + Vector3.new(0, 6, 0)) * hitPart.AssemblyMass * 0.6)
	end
end

return Gore
