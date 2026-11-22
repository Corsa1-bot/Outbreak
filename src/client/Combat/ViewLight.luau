-- Lights for the first-person arms + gun. Lights inside the Camera light nothing, so a key and a
-- faint cool rim ride on invisible parts in Workspace that follow the camera while the arms show.
local RunService = game:GetService("RunService")

local LIGHTS = {
	-- name, offset from the camera, colour, brightness, range
	{ "Key", CFrame.new(0.35, -0.1, 0.15), Color3.fromRGB(255, 236, 214), 2, 4 },
	{ "Rim", CFrame.new(-0.6, 0.3, 1), Color3.fromRGB(170, 200, 255), 1.2, 4 },
}

local ViewLight = {}

-- Viewmodel copies only: Metal renders near black in the night look, and the kit colours are dark.
function ViewLight.lift(model)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Material ~= Enum.Material.Neon then
			if p.Material == Enum.Material.Metal then
				p.Material = Enum.Material.SmoothPlastic
			end
			local h, s, v = p.Color:ToHSV()
			p.Color = Color3.fromHSV(h, s, math.min(1, v * 1.3))
		end
	end
	return model
end

function ViewLight.start(arms)
	local parts = {}
	for _, l in LIGHTS do
		local p = Instance.new("Part")
		p.Name = "ViewLight" .. l[1]
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Transparency = 1
		p.Size = Vector3.one * 0.1
		local light = Instance.new("PointLight")
		light.Color, light.Brightness, light.Range, light.Shadows = l[3], l[4], l[5], false
		light.Parent = p
		p.Parent = workspace
		parts[p] = { light, l[2] }
	end
	RunService:BindToRenderStep("ViewLight", Enum.RenderPriority.Camera.Value + 3, function()
		local cam = workspace.CurrentCamera.CFrame
		local shown = arms.Parent ~= nil
		for p, l in parts do
			l[1].Enabled = shown
			if shown then
				p.CFrame = cam * l[2]
			end
		end
	end)
end

return ViewLight
