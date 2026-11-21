-- A drop's 3D model in a ViewportFrame (3/4 view, tinted to its rarity), used as the drop icon.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Drops = require(ReplicatedStorage.Shared.Config.Drops)

local FOV = 30

-- Returns the model so callers can turn it; nil if the model isn't there yet.
return function(viewport: ViewportFrame, kind: string, id: string, rarity: string)
	viewport:ClearAllChildren()
	viewport.BackgroundTransparency = 1
	viewport.Ambient = Color3.fromRGB(150, 150, 150)
	viewport.LightColor = Color3.new(1, 1, 1)
	viewport.LightDirection = Vector3.new(-1, -1.4, -1)

	local folder = ReplicatedStorage:FindFirstChild("Models") and ReplicatedStorage.Models:FindFirstChild("Drops")
	local template = folder and folder:FindFirstChild(kind == "Boost" and "Boost" .. id or id)
	if not template then
		return nil
	end
	local model = template:Clone()
	local colour = Drops.RarityColor[rarity] or Color3.new(1, 1, 1)
	for _, d in model:GetDescendants() do
		if d.Name == "Glow" and d:IsA("BasePart") then
			d.Color = colour
		elseif d:IsA("Light") or d:IsA("ParticleEmitter") then
			d:Destroy()
		end
	end
	model:PivotTo(CFrame.Angles(0, math.rad(-30), 0))
	model.Parent = viewport

	local _, size = model:GetBoundingBox()
	local radius = size.Magnitude / 2
	local cam = Instance.new("Camera")
	cam.FieldOfView = FOV
	local dist = radius / math.tan(math.rad(FOV / 2)) * 1.05
	cam.CFrame = CFrame.lookAt(Vector3.new(0, radius * 0.45, dist), Vector3.zero)
	cam.Parent = viewport
	viewport.CurrentCamera = cam
	return model
end
