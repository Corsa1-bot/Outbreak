-- Zombie bodies: the Claude Design model when it exists, else an R15 placeholder.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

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

local function template(kind: string): Model
	local models = ReplicatedStorage:FindFirstChild("Models")
	local real = models and models:FindFirstChild("Zombies") and models.Zombies:FindFirstChild(kind)
	if real and real:IsA("Folder") then
		local variants = real:GetChildren()
		real = #variants > 0 and variants[math.random(#variants)] or nil
	end
	return real or folder:WaitForChild(kind)
end

function Rig.make(kind: string): Model
	local zombie = template(kind):Clone()
	zombie.Name = kind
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
end

return Rig
