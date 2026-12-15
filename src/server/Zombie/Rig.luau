-- Zombie bodies: the Claude Design model when it exists, else an R15 placeholder.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local BodyTidy = require(script.Parent.BodyTidy)

local SKIN = Color3.fromRGB(122, 130, 104)
local LOOK = {
	Walker = { shirt = Color3.fromRGB(74, 68, 58), pants = Color3.fromRGB(52, 50, 46), h = 1, w = 1, d = 1 },
	Runner = { shirt = Color3.fromRGB(88, 54, 48), pants = Color3.fromRGB(44, 46, 52), h = 1.05, w = 0.8, d = 0.85 },
	Brute = { shirt = Color3.fromRGB(58, 62, 52), pants = Color3.fromRGB(40, 38, 36), h = 1.3, w = 1.45, d = 1.3 },
	-- stand-ins only until ReplicatedStorage.Models has the real ones
	Feral = { shirt = Color3.fromRGB(70, 40, 36), pants = Color3.fromRGB(40, 40, 44), h = 1, w = 0.75, d = 0.8 },
	Armoured = { shirt = Color3.fromRGB(30, 34, 44), pants = Color3.fromRGB(26, 28, 34), h = 1.05, w = 1.15, d = 1.1 },
	Bloater = { shirt = Color3.fromRGB(96, 104, 70), pants = Color3.fromRGB(50, 48, 40), h = 1, w = 1.6, d = 1.6 },
	Boss = { shirt = Color3.fromRGB(60, 40, 36), pants = Color3.fromRGB(40, 36, 34), h = 2, w = 2, d = 1.8 },
	Skeleton = { shirt = Color3.fromRGB(176, 168, 146), pants = Color3.fromRGB(150, 142, 122), h = 1, w = 0.8, d = 0.8, skin = Color3.fromRGB(190, 182, 160) },
}
local Types = require(ReplicatedStorage.Shared.Config.Zombies).Types
local ZombieUtil = require(ReplicatedStorage.Shared.Modules.Zombies)
local SMALL_SHADOW = 0.7 -- studs: parts smaller than this on every axis cast no shadow

local Rig = {}
local folder

-- Avatar rigs come with AnimationConstraints; limbs need real Motor6Ds to animate and come off.
local function toMotors(model: Model)
	for _, c in model:GetDescendants() do
		if c:IsA("AnimationConstraint") then
			local a0, a1 = c.Attachment0, c.Attachment1
			local motor = Instance.new("Motor6D")
			motor.Name = c.Name
			motor.Part0, motor.Part1 = a0.Parent, a1.Parent
			motor.C0, motor.C1 = a0.CFrame, a1.CFrame
			motor.Parent = a1.Parent
		end
	end
	for _, c in model:GetDescendants() do
		if c:IsA("AnimationConstraint") or c:IsA("BallSocketConstraint") then
			c:Destroy()
		end
	end
end

local function placeholder(kind: string): Model
	local look = LOOK[kind]
	local desc = Instance.new("HumanoidDescription")
	local skin = look.skin or SKIN
	desc.HeadColor = skin
	desc.LeftArmColor = skin
	desc.RightArmColor = skin
	desc.TorsoColor = look.shirt
	desc.LeftLegColor = look.pants
	desc.RightLegColor = look.pants
	desc.HeightScale = look.h
	desc.WidthScale = look.w
	desc.DepthScale = look.d
	desc.BodyTypeScale = 0
	desc.ProportionScale = 0
	local model = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	toMotors(model)
	local face = model.Head:FindFirstChildOfClass("Decal")
	if face then
		face:Destroy()
	end
	return model
end

local function baked(key: string): Model?
	local models = ReplicatedStorage:FindFirstChild("Models")
	local real = models and models:FindFirstChild("Zombies") and models.Zombies:FindFirstChild(key)
	if real and real:IsA("Folder") then
		local variants = real:GetChildren()
		real = #variants > 0 and variants[math.random(#variants)] or nil
	end
	return real
end

-- the body to clone + whether it still needs the stand-in add-ons. Map 2 types (Config/Zombies Model / Base / Dress):
-- their own baked model (lead/boss-models: NurseZombie ...) when it exists, else the Base type's body dressed up
local function template(kind: string): (Model, boolean)
	local t = Types[kind]
	if t and t.Model then
		local own = baked(t.Model)
		if own then
			return own, false
		end
		return baked(t.Base or "Walker") or folder:WaitForChild(t.Base or "Walker"), true
	end
	return baked(kind) or folder:WaitForChild(kind), false
end

-- ── stand-in add-ons for the Map 2 types until their models are baked (Config/Zombies Dress). Welded to the body's
-- hit boxes (so they go with a severed limb), never collide or take shots. ──
local CANVAS = Color3.fromRGB(206, 198, 176)
local STRAP = Color3.fromRGB(58, 46, 36)
local WHITE = Color3.fromRGB(222, 224, 218)
local GOWN = Color3.fromRGB(150, 176, 168)
local rad = math.rad

local function addOn(model: Model, on: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?): BasePart?
	local host = model:FindFirstChild(on)
	if not host or not host:IsA("BasePart") then
		return nil
	end
	local p = Instance.new("Part")
	p.Name = "Dress"
	p.Size = size
	p.CFrame = host.CFrame * offset
	p.Color = color
	p.Material = material or Enum.Material.Fabric
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	p.CastShadow = math.max(size.X, size.Y, size.Z) >= SMALL_SHADOW
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = host, p
	w.Parent = p
	p.Parent = host
	return p
end

-- a Motor6D turned into a fixed Weld at a new pose: the walk clip can't swing it any more
local function bind(model: Model, joint: string, turn: CFrame)
	for _, m in model:GetDescendants() do
		if m:IsA("Motor6D") and m.Name == joint then
			local w = Instance.new("Weld")
			w.Name = joint
			w.Part0, w.Part1 = m.Part0, m.Part1
			w.C0, w.C1 = m.C0 * turn, m.C1
			w.Parent = m.Parent
			m:Destroy()
			return
		end
	end
end

local DRESS = {}
-- arms crossed and bound in a canvas jacket: sleeves, the wrap, three buckled straps across the chest
function DRESS.Straitjacket(model: Model)
	for _, side in { "Right", "Left" } do
		local s = side == "Right" and 1 or -1
		-- upper arms hang forward (right a little higher), forearms folded flat across the chest: they cross in front
		-- (2026-12-13 Play: Rx 62 + elbow Rx 96 raised the forearms like hands up)
		bind(model, side .. "Shoulder", CFrame.Angles(rad(if s == 1 then 44 else 36), 0, 0))
		bind(model, side .. "Elbow", CFrame.Angles(0, 0, rad(-90 * s)))
		for _, piece in { "UpperArm", "LowerArm" } do
			local arm = model:FindFirstChild(side .. piece)
			if arm then
				addOn(model, side .. piece, arm.Size * Vector3.new(1.18, 1.04, 1.18), CFrame.identity, CANVAS)
			end
		end
		local hand = model:FindFirstChild(side .. "Hand")
		if hand then
			addOn(model, side .. "Hand", hand.Size * Vector3.new(1.25, 1.3, 1.25), CFrame.identity, CANVAS) -- the closed cuff
		end
	end
	local chest = model:FindFirstChild("UpperTorso")
	if chest then
		addOn(model, "UpperTorso", chest.Size * Vector3.new(1.1, 1.02, 1.16), CFrame.identity, CANVAS)
		for k = -1, 1 do
			addOn(model, "UpperTorso", Vector3.new(chest.Size.X * 1.16, 0.16, chest.Size.Z * 1.22), CFrame.new(0, k * chest.Size.Y * 0.28, 0), STRAP, Enum.Material.Leather)
			addOn(model, "UpperTorso", Vector3.new(0.22, 0.22, 0.06), CFrame.new(chest.Size.X * 0.3, k * chest.Size.Y * 0.28, -chest.Size.Z * 0.62), Color3.fromRGB(120, 112, 98), Enum.Material.SmoothPlastic)
		end
	end
	local waist = model:FindFirstChild("LowerTorso")
	if waist then
		addOn(model, "LowerTorso", waist.Size * Vector3.new(1.1, 1.02, 1.16), CFrame.identity, CANVAS)
	end
end

-- the clothes a part wears (baked models: Shirt / Sleeve / Trousers children of the hitbox; the R15 placeholder: the part)
local CLOTH = { "Shirt", "Sleeve", "Trousers", "Belt", "Buckle" }
local function recolour(model: Model, hosts: { string }, colour: Color3)
	for _, name in hosts do
		local host = model:FindFirstChild(name)
		if host and host:IsA("BasePart") then
			if host.Transparency < 1 then
				host.Color = colour
			end
			for _, d in host:GetDescendants() do
				if d:IsA("BasePart") and d.Transparency < 1 then
					for _, c in CLOTH do
						if d.Name:match("^" .. c) then
							d.Color = colour
							break
						end
					end
				end
			end
		end
	end
end

-- a white uniform (shirt, sleeves, trousers recoloured), a knee-length skirt, a tall folded cap with a teal band: reads
-- as a nurse from across a ward (2026-12-13 Play: a chest apron + flat cap hid inside the baked body)
function DRESS.Nurse(model: Model)
	recolour(model, { "UpperTorso", "LowerTorso", "LeftUpperArm", "RightUpperArm", "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg" }, WHITE)
	local head = model:FindFirstChild("Head")
	if head then
		local hs = head.Size
		addOn(model, "Head", Vector3.new(hs.X * 0.8, hs.Y * 0.42, hs.Z * 0.62), CFrame.new(0, hs.Y * 0.68, hs.Z * 0.12) * CFrame.Angles(rad(-14), 0, 0), WHITE, Enum.Material.SmoothPlastic)
		addOn(model, "Head", Vector3.new(hs.X * 0.82, hs.Y * 0.1, hs.Z * 0.64), CFrame.new(0, hs.Y * 0.52, hs.Z * 0.1) * CFrame.Angles(rad(-14), 0, 0), Color3.fromRGB(70, 120, 112), Enum.Material.SmoothPlastic)
	end
	local waist = model:FindFirstChild("LowerTorso")
	if waist then
		addOn(model, "LowerTorso", Vector3.new(waist.Size.X * 1.1, 1.25, waist.Size.Z * 1.2), CFrame.new(0, -0.55, 0), WHITE)
	end
end

-- thin, soot-black from the ducts (the Base is the lean Runner body)
function DRESS.VentCrawler(model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 and not d.Name:match("Eye$") then
			d.Color = d.Color:Lerp(Color3.fromRGB(24, 22, 20), 0.45)
		end
	end
end

-- a pale hospital gown and a wrist tag
function DRESS.Sleeper(model: Model)
	recolour(model, { "UpperTorso", "LowerTorso", "LeftUpperArm", "RightUpperArm", "LeftUpperLeg", "RightUpperLeg" }, GOWN)
	local chest = model:FindFirstChild("UpperTorso")
	if chest then
		addOn(model, "UpperTorso", chest.Size * Vector3.new(1.12, 1.04, 1.16), CFrame.identity, GOWN)
	end
	local waist = model:FindFirstChild("LowerTorso")
	if waist then
		addOn(model, "LowerTorso", waist.Size * Vector3.new(1.14, 1.6, 1.18), CFrame.new(0, -waist.Size.Y * 0.3, 0), GOWN)
	end
	local hand = model:FindFirstChild("LeftLowerArm")
	if hand then
		addOn(model, "LeftLowerArm", Vector3.new(hand.Size.X * 1.15, 0.14, hand.Size.Z * 1.15), CFrame.new(0, -hand.Size.Y * 0.38, 0), WHITE, Enum.Material.SmoothPlastic)
	end
end

function Rig.make(kind: string): Model
	local body, dress = template(kind)
	local zombie = body:Clone()
	zombie.Name = kind
	if dress and Types[kind].Dress and DRESS[Types[kind].Dress] then
		DRESS[Types[kind].Dress](zombie)
	elseif Types[kind] and Types[kind].NoArms then
		-- its own model (AsylumKit StraitjacketZombie) is drawn bound: the arm joints stay where it was designed
		for _, joint in { "RightShoulder", "LeftShoulder", "RightElbow", "LeftElbow", "RightWrist", "LeftWrist" } do
			bind(zombie, joint, CFrame.identity)
		end
	end
	for _, d in zombie:GetDescendants() do
		if d:IsA("BaseScript") then
			d:Destroy()
		end
	end
	local hum = zombie:FindFirstChildOfClass("Humanoid")
	hum.BreakJointsOnDeath = false
	hum.RequiresNeck = false
	hum.AutomaticScalingEnabled = false
	hum.MaxSlopeAngle = 48 -- the sloped hulls of cars and wash drums are not stairs
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	ZombieUtil.trimStates(hum) -- (states it never uses: Shared/Modules/Zombies)
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.PreferLodEnabled = true -- (the engine may step far / off-screen zombies' clips less often; on by default)
	animator.Parent = hum
	-- glowing eyes: bright neon + one small light on the head (tier zombies have their own colour)
	local head = zombie:FindFirstChild("Head")
	local eye = Types[kind] and Types[kind].EyeColor or Color3.fromRGB(255, 226, 120)
	for _, d in zombie:GetDescendants() do
		if d:IsA("BasePart") then
			-- KeepColor: designed eyes (Map 2 asylum kits) keep their own colour
			if d.Name:match("Eye$") and not d:GetAttribute("KeepColor") then
				d.Material = Enum.Material.Neon
				d.Color = eye
			end
			-- (perf pass 2026-12-03) small detail parts (eyes, teeth, buttons, rags: ~24 of each body's ~77) cast no
			-- shadow: a horde re-casts every moving part's shadow each frame and these add nothing you can see
			local s = d.Size
			if math.max(s.X, s.Y, s.Z) < SMALL_SHADOW or d.Transparency >= 1 then
				d.CastShadow = false
			end
		end
	end
	if head then
		local glow = Instance.new("PointLight")
		glow.Color = eye
		glow.Range = 5
		glow.Brightness = 1.2
		glow.Shadows = false
		glow.Parent = head
		-- an invisible head hitbox 25% bigger than the model's head (contract): headshots that look right count
		if head.Transparency >= 1 then
			head.Size *= 1.25
		end
	end
	-- chest-wide column players bump into; taller than a jump, so nobody stands on a zombie. Bullets ignore it.
	local root = zombie:FindFirstChild("HumanoidRootPart")
	local chest = zombie:FindFirstChild("UpperTorso")
	if root and chest then
		local wide = math.clamp(chest.Size.X * 0.75, 1.1, 2.6)
		local bottom = root.Position.Y - root.Size.Y / 2 - hum.HipHeight + 1.6
		local top = math.max(root.Position.Y + 3.2, chest.Position.Y + 2)
		local block = Instance.new("Part")
		block.Name = "Blocker"
		block.Shape = Enum.PartType.Cylinder
		block.Size = Vector3.new(top - bottom, wide, wide)
		block.CFrame = CFrame.new(root.Position.X, (top + bottom) / 2, root.Position.Z) * CFrame.Angles(0, 0, math.rad(90))
		block.Transparency, block.Massless = 1, true
		block.CanCollide = false -- solid on the clients only (World/ZombieBlock)
		block.CanQuery, block.CanTouch, block.CastShadow = false, false, false
		block.CustomPhysicalProperties = PhysicalProperties.new(0.01, 0, 0, 100, 100)
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = root, block
		weld.Parent = block
		block.CollisionGroup = "ZombieBlock"
		block.Parent = root
		-- gone once it's dead or down on the floor
		hum.Died:Once(function()
			block:Destroy()
		end)
		zombie:GetAttributeChangedSignal("Crawler"):Connect(function()
			block:Destroy()
		end)
	end
	zombie:SetAttribute("Type", kind)
	return zombie
end

function Rig.start()
	folder = Instance.new("Folder")
	folder.Name = "ZombieRigs"
	folder.Parent = ServerStorage
	for kind in LOOK do
		task.spawn(function()
			local model = placeholder(kind)
			model.Name = kind
			model.Parent = folder
		end)
	end
	task.spawn(BodyTidy.start)
end

return Rig
