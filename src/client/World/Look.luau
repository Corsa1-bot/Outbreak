-- Map 1 "Last Stop" night look: Lighting + Atmosphere + ColorCorrection + Bloom, and a soft
-- per-zone colour tint (vault/map.md palette). Look.apply() is also run in Studio (Edit) so the
-- place matches; this file is the source of truth.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Look = {}
-- camera indoors (true/false) where the map's World/Mist data has roof rects (Blackwell); nil = use the zone (Last Stop)
Look.inside = nil

Look.LIGHTING = {
	-- 2026-11-23: v2's tree line / car park / alleys read pure black. Pre-dawn 5.0 gives a deep blue sky
	-- (stars still out) so the tree line and roofs read as silhouettes; at 0.2 the sky was black.
	ClockTime = 5.0,
	-- ambient is the "never pure black" floor (~35 rendered black); the lamps make the pools.
	Brightness = 1.3,
	Ambient = Color3.fromRGB(86, 94, 104),
	OutdoorAmbient = Color3.fromRGB(108, 124, 140),
	EnvironmentDiffuseScale = 0.45,
	EnvironmentSpecularScale = 0.6, -- the shine on objects (user 2026-12-15 "no glare, no shine on objects at all")
	ExposureCompensation = 0.4, -- outdoors; Look.EXPOSURE sets it per zone
	GlobalShadows = true,
	ShadowSoftness = 0.25,
	FogEnd = 100000,
}

Look.EFFECTS = {
	Atmosphere = {
		-- forest fog: dark blue-grey, the tree line fades from ~60-80 studs and the far rows (and the
		-- horizon) dissolve into haze, so nothing past ~120 reads as a hard edge; the lots stay readable
		-- 2026-11-24 (fog pass): a touch thicker with a softer, paler horizon so the World/Mist layers blend into
		-- it; lots + wall-buys stay readable at 30-40 studs
		Density = 0.6,
		Offset = 0.22,
		Color = Color3.fromRGB(72, 84, 96),
		Decay = Color3.fromRGB(52, 62, 74),
		Glare = 0,
		Haze = 3.1,
	},
	ColorCorrectionEffect = {
		Brightness = 0,
		Contrast = 0.16,
		Saturation = -0.12,
		TintColor = Color3.fromRGB(236, 242, 246),
	},
	BloomEffect = { Intensity = 0.15, Size = 16, Threshold = 2.4 },
	SunRaysEffect = { Enabled = false },
}

-- Map lights, graded by fixture name (digits stripped): { brightness, range }. Pools, not floods.
-- Unlisted lights get DEFAULT_LIGHT's caps. Only HERO lights cast shadows.
Look.LIGHTS = {
	ShopTube = { 0.8, 12 },
	GarageWorkLamp = { 1, 14 },
	GarageFill = { 0.5, 12 },
	GarageEmergency = { 0.35, 12 },
	CanopyLight = { 1, 16 },
	DinerPendant = { 0.9, 12 },
	DinerEmergency = { 0.35, 12 },
	-- the heads hang 21 studs up: at range 16 the pool never reached the road (2026-11-27, with the lights moved under the heads)
	StreetLight = { 0.9, 27 },
	-- the drive-in lot's two fill lights hang lower (18) with no fixture: at 27 they flooded the whole lot an even warm
	-- brown (Play 2026-11-27); 22 keeps two pools with dark between
	StreetLight3 = { 0.75, 22 },
	StreetLight4 = { 0.75, 22 },
	StationSign = { 0.6, 10 },
	NeonOwlSign = { 0.8, 14 },
	Jukebox = { 0.6, 8 },
	PerkMachine = { 0.6, 8 },
	MysteryBox = { 0.7, 8 },
	DrinksFridge = { 0.5, 8 },
	PowerSwitch = { 0.5, 8 },
	WallPack = { 0.6, 10 },
	WallPack3 = { 0.55, 22 }, -- back-lot sodium on the car-wash back wall: throws across the whole lot
	WallPackLamp = { 0.55, 22 }, -- its lamp prop, if the light ends up graded by the prop name
	RoadLamp = { 0.8, 14 },
	Flare = { 0.7, 8 },
	DropLight = { 0.7, 10 },
	-- the Garage gunsmith bench (not power-gated: the bench works before power). The under-cabinet spot lights the
	-- pegboard + guns but never reached the worktop top in Play; a low point light over the mat makes the warm pool
	GunsmithLamp = { 4, 9 },
	GunsmithPool = { 1.8, 3.6 }, -- (0.85 over the mat, short range: the mat centre beats its edges)
	GunsmithPeg = { 0.8, 3 }, -- (a soft fill on the guns hung on the pegboard)
	-- station landmarks (tools/map/landmarks.luau): the caged work light makes the bench the brightest corner; the
	-- Vault Cell pendant + roof beacon carry the element colour (World/Landmarks pulses them off these values)
	GunsmithWorkLight = { 5, 16 },
	VaultLamp = { 2.4, 16 },
	VaultBeacon = { 0.9, 8 },
	GooseShade = { 0.6, 10 },
	Storeroom = { 0.6, 10 },
	Beacon = { 0.5, 8 },
	LitWindow = { 0.4, 8 },
	-- Last Stop v2 (Blender build, Lane A): fixture names from maps/LastStop/ls_map.py light()
	WashStrip = { 0.6, 14 },
	LaundryTube = { 0.6, 14 },
	PoolLamp = { 0.5, 16 },
	GalleryLamp = { 0.4, 10 },
	VacancySign = { 0.6, 14 },
	ScreenGlow = { 0.6, 16 },
	ConcessionLamp = { 0.5, 12 },
	-- Blackwell Warden's office look pilot (Build/LookPilot): moonlight through the window + the banker's lamp pool
	LookMoon = { 1.6, 30 },
	LookDeskLamp = { 2, 10 },
	-- Sub-Level B (Build/BlackwellSubB): the two caged warning lamps beside the vault, the light leaking round its door
	SubbWarnL = { 1.4, 16 },
	SubbWarnR = { 1.4, 16 },
	SubbLeak = { 1.2, 16 },
	SubbPool = { 1.8, 32 }, -- down from the bulkheads to the floor
	SubbLamp = { 1, 28 }, -- the added ceiling lamps where the hall was black
	SubbStairWash = { 2.4, 48 },
	SubbBoard = { 0.6, 11 },
	-- the Vault Antechamber behind the vault (Build/LabZ1; its beacon is World/LabZ1FX's)
	LabRed = { 1, 16 },
	LabRedLow = { 0.45, 10 }, -- the airlock's two corner lamps: a small steel room goes pink at 1 / 16
	LabFill = { 0.35, 24 },
	LabWing = { 1, 24 },
	LabBeacon = { 2.2, 30 },
}
Look.DEFAULT_LIGHT = { 0.8, 8, 16 } -- max brightness, min range, max range
-- by holder-name pattern (Lane A's FX + car props): { pattern, brightness, range, keep the authored shadows }
Look.LIGHT_PATTERNS = {
	{ "^FX_.*[Ff]ire", 1, 18 },
	{ "^FX_.*[Ff]lare", 0.8, 12 },
	{ "^FX_cruiserBar", 0.9, 14 },
	{ "^Headlight", 0.9, 22, true }, -- always on (not power-gated), shadows kept
}
-- shadow casters, by holder name (v2 numbers them): road lamp by the forecourt + one at the drive-in = 4 casters
Look.HERO = { GarageWorkLamp = true, CanopyLight1 = true, StreetLight1 = true, StreetLight3 = true,
	LookMoon = true, LookDeskLamp = true } -- Blackwell Warden's office look pilot (Build/LookPilot)
Look.NEON_MAX = 12 -- neon parts whose biggest face is over this many sq studs go plain (neon only on small sources)
-- big glow pieces that stay Neon (prop name before "_Glow_" in the part name) -> their colour peak
Look.NEON_KEEP = { ScreenGlow = 0.48, GunsmithWorkLight = 0.9, LabLens = 0.8 } -- 0.3 read as a dim grey panel (review); #a3b4c4 -> ~106/117/128
-- Neon renders its colour as light: bright colours clip to white (the concession lightbox read pure white).
-- Every Neon part's brightest channel is capped here (hue kept); Power uses the same colour when it lights up.
Look.NEON_PEAK = 0.55

-- zone (Zone attr on Workspace.Map.Level1 zone models) -> tint; outside = cool night
Look.TINT = {
	[0] = Color3.fromRGB(232, 240, 248),
	[1] = Color3.fromRGB(228, 246, 238), -- shop: cold green-white fluorescent
	[2] = Color3.fromRGB(250, 238, 210), -- garage: dim yellow work lamp
	[3] = Color3.fromRGB(255, 232, 206), -- forecourt: sodium orange canopy
	[4] = Color3.fromRGB(255, 226, 216), -- diner: warm amber + neon pink
	[5] = Color3.fromRGB(226, 238, 255), -- car wash: blue-white strips
	[6] = Color3.fromRGB(240, 236, 230), -- motel + laundromat: tube light + amber porch lamps
	[7] = Color3.fromRGB(232, 238, 248), -- drive-in: pale screen glow
	[8] = Color3.fromRGB(250, 236, 214), -- bunker: old caged tungsten lamps on concrete
}

-- zone -> ExposureCompensation (tweened with the tint): outside gets the most so the dark reads, rooms a
-- little less so their lamp pools stay soft
Look.EXPOSURE = {
	[0] = 0.4,
	[1] = 0.3, -- shop
	[2] = 0.3, -- garage
	[3] = 0.35, -- forecourt (under the canopy)
	[4] = 0.3, -- diner
	[5] = 0.42, -- car wash + back lot + alley (read near-black at 0.35)
	[6] = 0.35, -- motel + laundromat
	[7] = 0.4, -- drive-in
	[8] = 0.3, -- bunker (underground: the lamp pools carry it)
}

-- Last Stop before the power is on (user 2026-12-16: "before power is on in map reduce lighting across whole map its way
-- too bright"): the base light drops, the flickering / emergency lamps carry the map. Back to LIGHTING + EXPOSURE with
-- the power (over Fade s, with World/Power's cascade). Ambient / Outdoor / Brightness are shares of LIGHTING's.
-- RealAmbient: both, when the place's LightingStyle is Realistic, where shadows go much blacker.
Look.REAL_LIT = 1.25 -- the share for the powered look
Look.DARK = { Ambient = 0.5, RealAmbient = 1.4, Outdoor = 0.55, Brightness = 0.6, Exposure = -0.45, Fade = 2.4 }

-- Other maps: overrides on top of the Last Stop values above (applied by Look.start once Level1's Map attr is known;
-- Last Stop and Studio's Edit apply() keep the values above unchanged).
--   EFFECTS: per-class props; TINT / EXPOSURE: per zone; AIR: Atmosphere { Density, Haze } indoors vs outdoors,
--   eased with the zone (OUTDOOR = zone ids that are open air).
Look.MAPS = {
	Blackwell = {
		-- 2026-12-14 ambience pass (user: "our ambience we have in map 1 introduce into map 2 ... and fog"; then "i like a
		-- bit of fog too and more of that abandoned dusty feel"): an ABANDONED, DUSTY asylum, not Map 1's burning night.
		-- A moderate haze (corridors fade softly, never thick), a dusty warm grey indoors, cool moonlit air outside; the
		-- grade a step more faded (less saturation + contrast) except the Warden's office (zone 6, the approved pilot).
		EFFECTS = {
			Atmosphere = {
				Density = 0.5,
				Offset = 0.22,
				Color = Color3.fromRGB(86, 82, 76),
				Decay = Color3.fromRGB(62, 58, 54),
				Glare = 0,
				Haze = 2.2,
			},
			ColorCorrectionEffect = { Contrast = 0.12, Saturation = -0.2 },
		},
		-- Atmosphere per side of the walls: { Density, Haze, Color, Decay }, eased with the zone
		AIR = {
			indoor = { 0.5, 2.2, Color3.fromRGB(86, 82, 76), Color3.fromRGB(62, 58, 54) }, -- dusty warm grey
			outdoor = { 0.56, 2.8, Color3.fromRGB(70, 82, 92), Color3.fromRGB(50, 60, 70) }, -- cool moonlit night
		},
		OUTDOOR = { [0] = true, [2] = true }, -- no zone (the drive / lawn) + the airing court and its arcade
		-- the court was graded as Last Stop's garage (zone 2: yellow, 0.3): cool night like Map 1's outside
		TINT = { [2] = Color3.fromRGB(232, 240, 248) },
		EXPOSURE = { [2] = 0.4 },
		-- ColorCorrection per zone { Contrast, Saturation }: the pilot office keeps Map 1's grade
		GRADE = { default = { 0.12, -0.2 }, [6] = { 0.16, -0.12 } },
		-- the night sky (user pick 2026-12-14 "a pale moon low over the asylum"): our own moon (tools/fx/moon_tex.py: a pale
		-- disc in a soft cold halo, the disc = 0.34 of the texture) and fewer stars. The moon keeps ClockTime 5's
		-- direction (low, ~14 deg, toward -X/-Z): World/Mist's moon shafts come in through the windows on that side.
		SKY = { MoonTextureId = "rbxassetid://114297460812965", MoonAngularSize = 22, StarCount = 1200 },
	},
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

-- the fixture a light belongs to: its part, or the props-kit model it sits in
local function fixtureName(light)
	local part = light.Parent
	local model = part and part:FindFirstAncestorWhichIsA("Model")
	if part and Look.LIGHTS[(part.Name:gsub("%d+$", ""))] then
		return part.Name
	end
	return model and model.Name or (part and part.Name) or ""
end

-- Sets a light's graded values and returns its "on" brightness (Power/Flicker cache it).
-- Brightness is only written once (or with force) so a light Power already switched off stays off.
function Look.grade(light, force)
	local cached = light:GetAttribute("GradedBrightness")
	if cached and not force then
		return cached
	end
	local name = fixtureName(light)
	local cfg = Look.LIGHTS[name] or Look.LIGHTS[(name:gsub("%d+$", ""))] -- exact name first (WallPack3), then the kit name
	local holder = light.Parent and light.Parent.Name or ""
	local keepShadows = false
	for _, pat in Look.LIGHT_PATTERNS do
		if holder:match(pat[1]) then
			cfg, keepShadows = { pat[2], pat[3] }, pat[4] == true
			break
		end
	end
	local d = Look.DEFAULT_LIGHT
	local brightness = cfg and cfg[1] or math.min(light.Brightness, d[1])
	light.Range = cfg and cfg[2] or math.clamp(light.Range, d[2], d[3])
	light.Shadows = Look.HERO[name] == true or (keepShadows and light.Shadows)
	light:SetAttribute("GradedBrightness", brightness)
	light.Brightness = brightness
	return brightness
end

local function lit(c, real)
	local k = real and Look.REAL_LIT or 1
	return Color3.new(math.min(c.R * k, 1), math.min(c.G * k, 1), math.min(c.B * k, 1))
end

-- Metal renders near black under a night sky (it mostly reflects the dark environment): map props go plain.
-- Parts with a MaterialVariant keep Metal: the variant's MetalnessMap/RoughnessMap decide the look (Build/LookPilot).
-- Realistic lighting gives metal a true highlight, so it stays metal there; Soft only turned it black
local function gradeMetal(part)
	if Lighting.LightingStyle == Enum.LightingStyle.Realistic then
		return
	end
	if part.Material == Enum.Material.Metal and part.MaterialVariant == "" then
		part.Material = Enum.Material.SmoothPlastic
	end
end

-- A glow part's lit colour: its authored colour (kept in attr GlowBase so repeated calls don't keep
-- dimming it) with the brightest channel capped at NEON_PEAK (or its NEON_KEEP peak).
function Look.glowColor(part)
	local base = part:GetAttribute("GlowBase")
	if typeof(base) ~= "Color3" then
		base = part.Color
		part:SetAttribute("GlowBase", base)
	end
	local peak = Look.NEON_KEEP[(part.Name:match("^(.-)_Glow_") or "")] or Look.NEON_PEAK
	local top = math.max(base.R, base.G, base.B)
	return top > peak and Color3.new(base.R * peak / top, base.G * peak / top, base.B * peak / top) or base
end

local function gradeNeon(part)
	if part.Material ~= Enum.Material.Neon then
		return
	end
	local s = { part.Size.X, part.Size.Y, part.Size.Z }
	table.sort(s)
	if not Look.NEON_KEEP[(part.Name:match("^(.-)_Glow_") or "")] and s[2] * s[3] > Look.NEON_MAX then
		part.Material = Enum.Material.SmoothPlastic
		return
	end
	part.Color = Look.glowColor(part)
end

local function gradeMap(map)
	for _, d in map:GetDescendants() do
		if d:IsA("Light") then
			Look.grade(d, true)
		elseif d:IsA("BasePart") then
			gradeNeon(d)
			gradeMetal(d)
		end
	end
end

function Look.apply()
	local map = workspace:FindFirstChild("Map")
	if map then
		gradeMap(map)
	end
	local real = Lighting.LightingStyle == Enum.LightingStyle.Realistic
	for key, value in Look.LIGHTING do
		Lighting[key] = if key == "Ambient" or key == "OutdoorAmbient" then lit(value, real) else value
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
local rescanQueued = false
local function scanZones()
	table.clear(zones)
	local level = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Level1")
	if not level then
		return
	end
	local windows = level:FindFirstChild("Windows")
	for _, m in level:GetDescendants() do
		-- windows carry a Zone attr too; only the zone volumes count. A zone model whose box hasn't
		-- streamed in yet has no parts: skip it (rescanned when its part arrives)
		if m:IsA("Model") and type(m:GetAttribute("Zone")) == "number" and not (windows and m:IsDescendantOf(windows))
			and m:FindFirstChildWhichIsA("BasePart", true) then
			local cf, size = m:GetBoundingBox()
			table.insert(zones, { id = m:GetAttribute("Zone"), cf = cf, half = size / 2 })
		end
	end
end

-- boxes overlap at the seams (the forecourt runs into the garage door): the smallest box that holds you wins
local function zoneAt(pos)
	local best, bestSize = 0, math.huge
	for _, z in zones do
		local p = z.cf:PointToObjectSpace(pos)
		local size = z.half.X * z.half.Y * z.half.Z
		if math.abs(p.X) <= z.half.X and math.abs(p.Y) <= z.half.Y and math.abs(p.Z) <= z.half.Z and size < bestSize then
			best, bestSize = z.id, size
		end
	end
	return best
end

Look.zoneAt = function(pos)
	return zoneAt(pos)
end

function Look.start()
	local cc = Look.apply()
	scanZones()
	local map = workspace:FindFirstChild("Map")
	if map then
		map.DescendantAdded:Connect(function(d)
			if d:IsA("Light") then
				Look.grade(d)
			elseif d:IsA("BasePart") then
				gradeNeon(d)
				gradeMetal(d)
			end
			-- streaming: zone models and their boxes arrive separately, rescan when either lands
			local zoneModel = d:IsA("Model") and d or d.Parent
			if zoneModel and zoneModel:IsA("Model") and zoneModel:GetAttribute("Zone") and not rescanQueued then
				rescanQueued = true
				task.delay(0.5, function()
					rescanQueued = false
					scanZones()
				end)
			end
		end)
	end

	local current, timer = -1, 0
	local known, wasDark = false, false
	local over -- this map's Look.MAPS entry (nil = Last Stop values)
	local tint, exposure = Look.TINT, Look.EXPOSURE
	task.spawn(function()
		local level = workspace:WaitForChild("Map"):WaitForChild("Level1")
		over = Look.MAPS[level:GetAttribute("Map") or "LastStop"]
		known = true
		if not over then
			return
		end
		for class, props in over.EFFECTS or {} do
			local e = effect(class)
			for key, value in props do
				e[key] = value
			end
		end
		local sky = over.SKY and Lighting:FindFirstChildOfClass("Sky")
		if sky then
			for key, value in over.SKY do
				sky[key] = value
			end
		end
		tint, exposure = table.clone(Look.TINT), table.clone(Look.EXPOSURE)
		for zone, c in over.TINT or {} do
			tint[zone] = c
		end
		for zone, v in over.EXPOSURE or {} do
			exposure[zone] = v
		end
		current = -1 -- re-grade the zone we're in
	end)
	RunService.Heartbeat:Connect(function(dt)
		timer += dt
		if timer < 0.25 then
			return
		end
		timer = 0
		local zone = zoneAt(workspace.CurrentCamera.CFrame.Position)
		Look.zone = zone
		local dark = known and not over and workspace:GetAttribute("Power") ~= true and workspace:GetAttribute("GameState") == "Playing"
			and not Players.LocalPlayer:GetAttribute("InMenu")
		local relight = dark ~= wasDark
		if relight then
			wasDark = dark
			current = -1
			local L, D = Look.LIGHTING, Look.DARK
			local black = Color3.new()
			local real = Lighting.LightingStyle == Enum.LightingStyle.Realistic
			TweenService:Create(Lighting, TweenInfo.new(D.Fade, Enum.EasingStyle.Sine), {
				Ambient = dark and black:Lerp(L.Ambient, real and D.RealAmbient or D.Ambient) or lit(L.Ambient, real),
				OutdoorAmbient = dark and black:Lerp(L.OutdoorAmbient, real and D.RealAmbient or D.Outdoor) or lit(L.OutdoorAmbient, real),
				Brightness = L.Brightness * (dark and D.Brightness or 1),
			}):Play()
		end
		if zone ~= current then
			current = zone
			local fade = TweenInfo.new(1.2, Enum.EasingStyle.Sine)
			TweenService:Create(cc, fade, { TintColor = tint[zone] or tint[0] }):Play()
			TweenService:Create(Lighting, relight and TweenInfo.new(Look.DARK.Fade, Enum.EasingStyle.Sine) or fade, {
				ExposureCompensation = (exposure[zone] or exposure[0]) + (dark and Look.DARK.Exposure or 0),
			}):Play()
			if over and over.AIR then
				local air = over.AIR[over.OUTDOOR[zone] and "outdoor" or "indoor"]
				local goal = { Density = air[1], Haze = air[2], Color = air[3], Decay = air[4] }
				if Lighting:FindFirstChild("BossLightning") then
					goal.Color, goal.Decay = nil, nil -- Boss/Weather's purple fog owns the colours until it restores them
				end
				TweenService:Create(effect("Atmosphere"), TweenInfo.new(2.5, Enum.EasingStyle.Sine), goal):Play()
			end
			if over and over.GRADE then
				local g = over.GRADE[zone] or over.GRADE.default
				TweenService:Create(cc, fade, { Contrast = g[1], Saturation = g[2] }):Play()
			end
		end
	end)
end

return Look
