-- Lights for the first-person arms + gun. Lights inside the Camera light nothing, so a key, a
-- faint cool rim and the muzzle flash ride on invisible parts in Workspace.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local REAL = require(game:GetService("ReplicatedStorage").Shared.Config.Asylum).Flashlight.Real.ViewLight

local LIGHTS = {
	-- name, offset from the camera, colour, brightness, range
	{ "Key", CFrame.new(0.35, -0.1, 0.15), Color3.fromRGB(255, 236, 214), 2, 4 },
	{ "Rim", CFrame.new(-0.6, 0.3, 1), Color3.fromRGB(170, 200, 255), 1.2, 4 },
}

local ViewLight = {}

local function lamp(name, color, brightness, range)
	local p = Instance.new("Part")
	p.Name = "ViewLight" .. name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.one * 0.1
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Shadows = color, brightness, range, false
	light.Parent = p
	p.Parent = workspace
	return p, light
end

-- muzzle flash: lights walls and zombies for the few frames the flash shows
local flashPart, flashLight = lamp("Flash", Color3.fromRGB(255, 190, 120), 3, 10)
flashLight.Enabled = false

-- cf = muzzle world CFrame while the flash shows, nil to turn it off
local FLASH_COLOR = flashLight.Color
function ViewLight.flash(cf, color)
	flashLight.Enabled = cf ~= nil
	if cf then
		flashLight.Color = color or FLASH_COLOR
		flashPart.CFrame = cf
	end
end

-- Viewmodel copies only: Metal renders near black in the night look, and the kit colours are dark.
-- (attrs BareMetal / Lift tell Shared/Modules/Skin the part's bare finish: without them the lifted buffer tube and
-- grey bumps read as paint and took the skin's Trim tone in first person only)
function ViewLight.lift(model)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Material ~= Enum.Material.Neon then
			if p.Material == Enum.Material.Metal then
				p.Material = Enum.Material.SmoothPlastic
				p:SetAttribute("BareMetal", true)
			end
			local h, s, v = p.Color:ToHSV()
			p.Color = Color3.fromHSV(h, s, math.min(1, v * 1.3))
			p:SetAttribute("Lift", 1.3)
		end
	end
	return model
end

function ViewLight.start(arms)
	local parts = {}
	for _, l in LIGHTS do
		local p, light = lamp(l[1], l[3], l[4], l[5])
		parts[p] = { light, l[2], l[4] }
	end
	RunService:BindToRenderStep("ViewLight", Enum.RenderPriority.Camera.Value + 3, function()
		local cam = workspace.CurrentCamera.CFrame
		local shown = arms.Parent ~= nil
		local k = Lighting:GetAttribute("RealLight") and REAL or 1 -- (per-pixel light is far stronger this close)
		for p, l in parts do
			l[1].Enabled = shown
			l[1].Brightness = l[3] * k
			if shown then
				p.CFrame = cam * l[2]
			end
		end
	end)
end

return ViewLight
