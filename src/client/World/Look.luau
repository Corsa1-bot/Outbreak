-- Map 1 "Last Stop" night look: Lighting + Atmosphere + ColorCorrection + Bloom, and a soft
-- per-zone colour tint (vault/map.md palette). Look.apply() is also run in Studio (Edit) so the
-- place matches; this file is the source of truth.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Look = {}

Look.LIGHTING = {
	ClockTime = 0.2,
	-- play-tested: lower ambient renders the room near pure black (Future lighting, few lamps)
	Brightness = 2,
	Ambient = Color3.fromRGB(96, 104, 112),
	OutdoorAmbient = Color3.fromRGB(100, 112, 120),
	EnvironmentDiffuseScale = 0.6,
	EnvironmentSpecularScale = 0.35,
	ExposureCompensation = 0.6,
	GlobalShadows = true,
	ShadowSoftness = 0.25,
	FogEnd = 100000,
}

Look.EFFECTS = {
	Atmosphere = {
		Density = 0.36,
		Offset = 0.12,
		Color = Color3.fromRGB(52, 66, 68),
		Decay = Color3.fromRGB(26, 32, 36),
		Glare = 0,
		Haze = 1.4,
	},
	ColorCorrectionEffect = {
		Brightness = 0.02,
		Contrast = 0.12,
		Saturation = -0.12,
		TintColor = Color3.fromRGB(236, 242, 246),
	},
	BloomEffect = { Intensity = 0.55, Size = 24, Threshold = 1.5 },
	SunRaysEffect = { Enabled = false },
}

-- zone (Zone attr on Workspace.Map.Level1 zone models) -> tint; outside = cool night
Look.TINT = {
	[0] = Color3.fromRGB(232, 240, 248),
	[1] = Color3.fromRGB(228, 246, 238), -- shop: cold green-white fluorescent
	[2] = Color3.fromRGB(250, 238, 210), -- garage: dim yellow work lamp
	[3] = Color3.fromRGB(255, 232, 206), -- forecourt: sodium orange canopy
	[4] = Color3.fromRGB(255, 226, 216), -- diner: warm amber + neon pink
}

-- reuse the place's own effect of each class (two Atmospheres would fight)
local function effect(class)
	local e = Lighting:FindFirstChildOfClass(class)
	if not e then
		e = Instance.new(class)
		e.Parent = Lighting
	end
	return e
end

function Look.apply()
	for key, value in Look.LIGHTING do
		Lighting[key] = value
	end
	for class, props in Look.EFFECTS do
		local e = effect(class)
		for key, value in props do
			e[key] = value
		end
	end
	return effect("ColorCorrectionEffect")
end

-- Zone boxes from Lane A's zone models (attr Zone); cached, refreshed when the map changes.
local zones = {}
local function scanZones()
	table.clear(zones)
	local level = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Level1")
	if not level then
		return
	end
	for _, m in level:GetDescendants() do
		if m:IsA("Model") and type(m:GetAttribute("Zone")) == "number" then
			local cf, size = m:GetBoundingBox()
			table.insert(zones, { id = m:GetAttribute("Zone"), cf = cf, half = size / 2 })
		end
	end
end

local function zoneAt(pos)
	for _, z in zones do
		local p = z.cf:PointToObjectSpace(pos)
		if math.abs(p.X) <= z.half.X and math.abs(p.Y) <= z.half.Y and math.abs(p.Z) <= z.half.Z then
			return z.id
		end
	end
	return 0
end

function Look.start()
	local cc = Look.apply()
	scanZones()
	local map = workspace:FindFirstChild("Map")
	if map then
		map.DescendantAdded:Connect(function(d)
			if d:IsA("Model") and d:GetAttribute("Zone") then
				task.defer(scanZones)
			end
		end)
	end

	local current, timer = -1, 0
	RunService.Heartbeat:Connect(function(dt)
		timer += dt
		if timer < 0.25 then
			return
		end
		timer = 0
		local zone = zoneAt(workspace.CurrentCamera.CFrame.Position)
		Look.zone = zone
		if zone ~= current then
			current = zone
			TweenService:Create(cc, TweenInfo.new(1.2, Enum.EasingStyle.Sine), { TintColor = Look.TINT[zone] or Look.TINT[0] }):Play()
		end
	end)
end

return Look
