-- Zombie bodies: the Claude Design model when it exists, else an R15 placeholder.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local SKIN = Color3.fromRGB(122, 130, 104)
local LOOK = {
	Walker = { shirt = Color3.fromRGB(74, 68, 58), pants = Color3.fromRGB(52, 50, 46), h = 1, w = 1, d = 1 },
	Runner = { shirt = Color3.fromRGB(88, 54, 48), pants = Color3.fromRGB(44, 46, 52), h = 1.05, w = 0.8, d = 0.85 },
	Brute = { shirt = Color3.fromRGB(58, 62, 52), pants = Color3.fromRGB(40, 38, 36), h = 1.3, w = 1.45, d = 1.3 },
}

local Rig = {}
local folder

local function placeholder(kind: string): Model
	local look = LOOK[kind]
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = SKIN
	desc.LeftArmColor = SKIN
	desc.RightArmColor = SKIN
	desc.TorsoColor = look.shirt
	desc.LeftLegColor = look.pants
	desc.RightLegColor = look.pants
	desc.HeightScale = look.h
	desc.WidthScale = look.w
	desc.DepthScale = look.d
	desc.BodyTypeScale = 0
	desc.ProportionScale = 0
	local model = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	local face = model.Head:FindFirstChildOfClass("Decal")
	if face then
		face:Destroy()
	end
	return model
end

local function template(kind: string): Model
	local models = ReplicatedStorage:FindFirstChild("Models")
	local real = models and models:FindFirstChild("Zombies") and models.Zombies:FindFirstChild(kind)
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
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	for _, s in { "Climbing", "Swimming", "Jumping", "FallingDown", "Ragdoll", "Seated" } do
		hum:SetStateEnabled(Enum.HumanoidStateType[s], false)
	end
	if not hum:FindFirstChildOfClass("Animator") then
		Instance.new("Animator").Parent = hum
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
