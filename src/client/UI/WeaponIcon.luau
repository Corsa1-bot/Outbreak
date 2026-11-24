-- Flat side-on silhouette of a weapon model in a ViewportFrame (barrel pointing left).
local Models = require(script.Parent.Parent.Combat.Models)

local TINT = Color3.fromRGB(214, 211, 202)
local FOV = 20

return function(viewport, name)
	viewport:ClearAllChildren()
	viewport.Ambient = Color3.new(1, 1, 1)
	viewport.LightColor = Color3.new(0, 0, 0)
	viewport.BackgroundTransparency = 1

	local model = Models.weapon(name)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.Color = TINT
			d.Material = Enum.Material.SmoothPlastic
			if d:IsA("MeshPart") then
				d.TextureID = ""
			end
		elseif d:IsA("Decal") or d:IsA("Texture") or d:IsA("SurfaceAppearance") then
			d:Destroy()
		end
	end
	model:PivotTo(CFrame.identity)
	model.Parent = viewport

	local cf, size = model:GetBoundingBox()
	local aspect = viewport.Size.X.Offset / math.max(viewport.Size.Y.Offset, 1)
	local half = math.tan(math.rad(FOV / 2))
	local camera = Instance.new("Camera")
	camera.FieldOfView = FOV
	if size.X > size.Z then
		-- the knife lies along X with its flat side up: seen from above, blade left, edge down (from the side it was a dot)
		local dist = math.max(size.X / aspect, size.Z) / (2 * half) * 1.08 + size.Y / 2
		camera.CFrame = CFrame.lookAt(cf.Position + cf.UpVector * dist, cf.Position, cf.LookVector)
	else
		local dist = math.max(size.Z / aspect, size.Y) / (2 * half) * 1.08 + size.X / 2
		camera.CFrame = CFrame.lookAt(cf.Position - cf.RightVector * dist, cf.Position)
	end
	camera.Parent = viewport
	viewport.CurrentCamera = camera
end
