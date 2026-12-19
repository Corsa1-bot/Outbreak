-- World/Mist: the fallout + fog layer for Last Stop (vault/models-vfx.md VFX bar: layered, soft, continuous).
--   * ash: a dense fine-ash volume around the camera (thin under a roof) + larger flakes tiled over the whole map,
--     all falling slowly on ONE shared wind with tumbling; embers rising over the burning wrecks
--   * ground mist: horizontal sheets hugging the floor + squashed low puffs (you wade through it) in the ditches,
--     the back lot, the drive-in, the pool deck and the forecourt
--   * forest wall: three depth rings of big soft puffs in and past the tree line, denser and taller the deeper,
--     heaviest at the forest zombie spawns so they walk out of the murk
--   * lamp halos: a soft glow + a camera-facing light shaft under every outdoor lamp (power-gated ones follow Power)
-- Placement data per map (STYLE below): Shared.Config.LastStopMist (maps/LastStop/ls_map.py atmos_data()),
-- Shared.Config.BlackwellMist (maps/Blackwell/bw_atmos.py: ash only over open ground, the misty wall along the grounds'
-- edge, gas-lamp halos, dust motes round the camera indoors, thin floor haze in Sub-Level B).
-- No hard cuts (user 2026-12-19: "u can see the cuts in the vfx"): every ground / floor / forest volume is fitted to the
-- map by World/FogFit the first time it comes on (re-laid as pieces with smaller / shorter-lived cards round props, each
-- lifted off its own floor; the same cover and density), and every standing puff fades out as the camera gets inside its
-- reach (no near-plane slice, no card filling the screen).
-- Phone budget: everything is distance-culled on a 0.5 s tick, forest/ground emitters are capped to the nearest N,
-- and the Particles setting turns the whole layer off.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Fx = require(script.Parent.Parent.FX.Fx)
local Settings = require(script.Parent.Parent.Settings)
local Look = require(script.Parent.Look)
local FogFit = require(script.Parent.FogFit)

local Mist = {}

local TEX = {
	mist = "rbxassetid://80766095500800", -- 1024 Grid2x2 soft fbm puffs (tools/fx/make_mist_textures.py)
	-- 512 Grid2x2 torn flakes. Small (<= 0.45) they read as ash; big ones read as paper, soft round motes as glowing snow
	ash = "rbxassetid://74722404292384",
	shaft = "rbxassetid://80374982610574", -- soft beam: gaussian across, fading toward the ground
}
local WIND = Vector3.new(0.55, 0, 0.3) -- the one wind everything drifts on (studs/s at terminal speed)

local RANGE = { ash = 95, ground = 130, forest = 190, lamp = 150, ember = 120, floor = 90, shaft = 110, shaftDust = 45 }
local SHAFT_NEAR = 12
local CAP = { forest = 36, ground = 24, ash = RANGE.ash } -- nearest emitters kept on (ground counts sheets + puffs)

-- per map: its placement module + the look of its layers. Last Stop = the original values (nil = unchanged).
local STYLE = {
	-- rooms (user 2026-12-16: "add the dust particles in the rooms aswell like on blackwell"): motes + sifting plaster, no ash
	LastStop = { config = "LastStopMist", roofAsh = 0, motes = true, sift = true, indoorCap = { forest = 12, ground = 10, ash = 45 } },
	Blackwell = {
		config = "BlackwellMist",
		mist = Color3.fromRGB(90, 102, 108), -- asylum murk: the night blue a step greyer/greener (Look's Blackwell fog)
		roofAsh = 0, -- no ash at all under a roof: indoors gets the dust motes instead
		tileClear = 16, -- 24-stud tiles: the one round the camera (the ring covers it) is off within 16
		motes = true,
		-- review 2026-12-14: "light low ground fog", "moderate" edge: thinner sheets + edge murk than Last Stop's
		sheet = { t = 0.8, size = 9, rate = 0.6 },
		forestAlpha = { 0.55, 0.6, 0.6 },
		underground = -5, -- below this (Sub-Level B) the outdoor layers are all off: none can be seen
		dust = true, -- fine drifting dust outside instead of ash
		shafts = true, -- moonlight shafts through the moon-side windows (D.Windows)
		sift = true, -- plaster dust sifting from the ceilings (D.Ceilings)
		lowSpawns = true,
		-- camera under a roof: the outside is only seen through windows (Play 2026-12-14: ~2000 live outdoor particles
		-- round the stair hall -> ~800); flakes are invisible past ~45 through a window anyway
		indoorCap = { forest = 12, ground = 10, ash = 45 },
		inside = true, -- indoor/outdoor for the sound beds + gun tails = under a roof rect (Look.inside), not by zone
	},
}

local function seq(...)
	local k = { ... }
	local out = {}
	for i = 1, #k, 2 do
		table.insert(out, NumberSequenceKeypoint.new(k[i], k[i + 1]))
	end
	return NumberSequence.new(out)
end

local function sized(v, env)
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, v, env), NumberSequenceKeypoint.new(1, v, env) })
end

local function flip(e)
	e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
	e.FlipbookMode = Enum.ParticleFlipbookMode.Random
	return e
end

-- ---------------------------------------------------------------- templates
local ASH_FINE = flip(Fx.emitter({
	Texture = TEX.ash,
	Color = ColorSequence.new(Color3.fromRGB(150, 150, 150)), -- grey ash, not white snow
	Size = sized(0.11, 0.05),
	Transparency = seq(0, 1, 0.15, 0.25, 0.85, 0.3, 1, 1),
	Lifetime = NumberRange.new(4, 6), -- short: the amount levels off in seconds instead of building up (user)
	Rate = 190, -- total over the ring boxes (split by footprint)
	Speed = NumberRange.new(0, 0.3),
	SpreadAngle = Vector2.new(180, 180),
	Acceleration = Vector3.new(WIND.X, -0.42, WIND.Z), -- with Drag 1: a steady slow fall drifting downwind
	Drag = 1,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-90, 90),
	LightEmission = 0.05,
	LightInfluence = 0.1, -- the viewmodel key light turned the near flakes tan
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
}))

local ASH_FLAKE = flip(Fx.emitter({
	Texture = TEX.ash,
	Color = ColorSequence.new(Color3.fromRGB(145, 145, 145)),
	Size = sized(0.22, 0.1),
	Transparency = seq(0, 1, 0.15, 0.25, 0.85, 0.3, 1, 1),
	Lifetime = NumberRange.new(7, 10),
	Rate = 12,
	Speed = NumberRange.new(0, 0.2),
	SpreadAngle = Vector2.new(180, 180),
	Acceleration = Vector3.new(WIND.X, -0.35, WIND.Z),
	Drag = 1,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-120, 120),
	LightEmission = 0.05,
	LightInfluence = 0.1, -- the viewmodel key light turned the near flakes tan
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
}))

local EMBER = flip(Fx.emitter({
	Texture = TEX.ash,
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 190, 90)),
		ColorSequenceKeypoint.new(0.6, Color3.fromRGB(240, 90, 30)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 40, 30)),
	}),
	Size = sized(0.12, 0.05),
	Transparency = seq(0, 0.1, 0.7, 0.3, 1, 1),
	Lifetime = NumberRange.new(3, 6),
	Rate = 5,
	Speed = NumberRange.new(0.5, 1.5),
	SpreadAngle = Vector2.new(25, 25),
	Acceleration = Vector3.new(WIND.X * 0.6, 1.1, WIND.Z * 0.6),
	Drag = 0.7,
	RotSpeed = NumberRange.new(-180, 180),
	LightEmission = 1,
	LightInfluence = 0,
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
}))

local MIST_COLOR = Color3.fromRGB(98, 111, 128) -- night murk a step lighter than the sky; low LightInfluence so it never goes black

local function forestMist(ring, alphas)
	local alpha = (alphas or { 0.45, 0.46, 0.4 })[ring]
	local size = ({ 20, 28, 38 })[ring]
	return flip(Fx.emitter({
		Texture = TEX.mist,
		Color = ColorSequence.new(MIST_COLOR),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.7, size * 0.15), NumberSequenceKeypoint.new(1, size, size * 0.2) }),
		Transparency = seq(0, 1, 0.3, alpha, 0.7, alpha, 1, 1),
		Lifetime = NumberRange.new(18, 26),
		Rate = ({ 0.9, 1.1, 1.4 })[ring],
		Speed = NumberRange.new(0.2, 0.5),
		SpreadAngle = Vector2.new(30, 30),
		Acceleration = WIND * 0.12,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-5, 5), -- the slow roll
		LightEmission = 0,
		LightInfluence = 0.15,
		Shape = Enum.ParticleEmitterShape.Box,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
	}))
end

-- horizontal sheets: VelocityPerpendicular + a slow rise lays each particle flat on the ground
local GROUND_SHEET = flip(Fx.emitter({
	Texture = TEX.mist,
	Color = ColorSequence.new(MIST_COLOR),
	Size = sized(13, 4),
	Transparency = seq(0, 1, 0.3, 0.6, 0.7, 0.62, 1, 1),
	Lifetime = NumberRange.new(16, 22),
	Rate = 1.2,
	Speed = NumberRange.new(0.06, 0.12),
	SpreadAngle = Vector2.new(2, 2), -- flat: a tilted sheet cuts into the ground with a hard straight edge
	Acceleration = WIND * 0.04,
	Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-3, 3),
	LightEmission = 0,
	LightInfluence = 0.15,
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
}))

-- low wide puffs at knee height: the part you see wading through from eye level
local GROUND_PUFF = flip(Fx.emitter({
	Texture = TEX.mist,
	Color = ColorSequence.new(MIST_COLOR),
	Size = sized(5.5, 1.5), -- below the eye line: at eye height they wash the whole view out
	Squash = NumberSequence.new(-0.55), -- wider than tall
	Transparency = seq(0, 1, 0.3, 0.72, 0.7, 0.74, 1, 1), -- must still read over grey pavement
	Lifetime = NumberRange.new(12, 18),
	Rate = 1.5,
	Speed = NumberRange.new(0.05, 0.2),
	SpreadAngle = Vector2.new(180, 10),
	Acceleration = WIND * 0.06,
	Rotation = NumberRange.new(-12, 12),
	RotSpeed = NumberRange.new(-2, 2),
	LightEmission = 0,
	LightInfluence = 0.15,
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
}))

-- ---------------------------------------------------------------- Blackwell dust (user 2026-12-14: "more of that
-- abandoned dusty feel"): dust is the hero indoors, fine drifting dust outside instead of Map 1's ash
-- indoor motes: a thick-ish drift round the camera, very slow, catching the lamps (LightInfluence) and the moon shafts
-- (TEX.mist at this size is a soft round dot; sparkles_main.dds is an 8-point twinkle that reads as snow/magic)
local MOTES = flip(Fx.emitter({
	Texture = TEX.mist,
	Color = ColorSequence.new(Color3.fromRGB(222, 212, 192)),
	Size = sized(0.11, 0.05),
	Transparency = seq(0, 1, 0.25, 0.45, 0.75, 0.45, 1, 1),
	Lifetime = NumberRange.new(8, 12),
	Rate = 55, -- (28 at 0.09 read as "a few specks"; the user wants the dust to carry the room)
	Speed = NumberRange.new(0.03, 0.15),
	SpreadAngle = Vector2.new(180, 180),
	Acceleration = Vector3.new(0.02, 0.01, 0.012),
	Drag = 0.5,
	RotSpeed = NumberRange.new(-15, 15),
	LightEmission = 0.15, -- 0.3 glowed white: snow
	LightInfluence = 0.8,
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
})) -- (unflipped, the Grid2x2 atlas draws all four puffs: a 4-dot cluster)

-- the same dust inside a moonlight shaft: lit by the moon, so it glows (the brightest specks in the room)
local SHAFT_DUST = MOTES:Clone()
SHAFT_DUST.Color = ColorSequence.new(Color3.fromRGB(210, 222, 245))
SHAFT_DUST.Rate = 7
SHAFT_DUST.Size = sized(0.08, 0.03)
SHAFT_DUST.LightEmission = 0.5 -- 0.9 blue-white blobs read as snow at the panes
SHAFT_DUST.LightInfluence = 0.1
SHAFT_DUST.Transparency = seq(0, 1, 0.3, 0.45, 0.7, 0.45, 1, 1)

-- outdoor dust: soft specks (not torn ash flakes) blown sideways on the wind, barely sinking
local DUST_FINE = flip(Fx.emitter({
	Texture = TEX.mist,
	Color = ColorSequence.new(Color3.fromRGB(115, 108, 98)), -- paler read as snow/stars against the night sky
	Size = sized(0.07, 0.04), -- 0.1 at 0.4 read as snow in the moonlight
	Transparency = seq(0, 1, 0.2, 0.55, 0.8, 0.6, 1, 1),
	Lifetime = NumberRange.new(5, 8),
	Rate = 120, -- total over the ring boxes (split by footprint)
	Speed = NumberRange.new(0, 0.3),
	SpreadAngle = Vector2.new(180, 180),
	Acceleration = Vector3.new(WIND.X * 1.4, -0.05, WIND.Z * 1.4),
	Drag = 1,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-30, 30),
	LightEmission = 0.05,
	LightInfluence = 0.3,
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
}))

local DUST_DRIFT = DUST_FINE:Clone()
DUST_DRIFT.Size = sized(0.12, 0.06)
DUST_DRIFT.Rate = 12 -- per 48x48 tile (scaled to the tile size)
DUST_DRIFT.Lifetime = NumberRange.new(8, 12)
DUST_DRIFT.Acceleration = Vector3.new(WIND.X * 1.6, -0.04, WIND.Z * 1.6)

-- plaster dust sifting from a ceiling now and then: a thin falling trickle + a faint cloud where it lets go
local SIFT = flip(Fx.emitter({
	Texture = TEX.mist,
	Color = ColorSequence.new(Color3.fromRGB(205, 196, 178)),
	Size = sized(0.09, 0.04),
	Transparency = seq(0, 0.1, 0.8, 0.3, 1, 1),
	Lifetime = NumberRange.new(1.6, 2.6),
	Rate = 45,
	Speed = NumberRange.new(0.5, 2),
	SpreadAngle = Vector2.new(10, 10),
	Acceleration = Vector3.new(WIND.X * 0.2, -5, WIND.Z * 0.2),
	Drag = 1.2,
	EmissionDirection = Enum.NormalId.Bottom,
	LightEmission = 0.25,
	LightInfluence = 0.7,
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
}))
local SIFT_CLOUD = flip(Fx.emitter({
	Texture = TEX.mist,
	Color = ColorSequence.new(Color3.fromRGB(176, 168, 152)),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8, 0.3), NumberSequenceKeypoint.new(1, 3.2, 0.8) }),
	Transparency = seq(0, 0.75, 0.3, 0.82, 1, 1),
	Lifetime = NumberRange.new(2.5, 4),
	Rate = 0,
	Speed = NumberRange.new(0.2, 0.6),
	SpreadAngle = Vector2.new(60, 60),
	Acceleration = Vector3.new(0, -0.35, 0),
	Drag = 0.8,
	EmissionDirection = Enum.NormalId.Bottom,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-8, 8),
	LightEmission = 0,
	LightInfluence = 0.6,
}))
local MOON = Color3.fromRGB(168, 188, 226) -- the pilot's LookMoon colour

-- cold floor haze for big indoor rooms (Sub-Level B): the ground sheet, darker and thinner
local FLOOR_SHEET = GROUND_SHEET:Clone()
FLOOR_SHEET.Color = ColorSequence.new(Color3.fromRGB(70, 78, 84))
FLOOR_SHEET.Transparency = seq(0, 1, 0.3, 0.72, 0.7, 0.75, 1, 1)
FLOOR_SHEET.Size = sized(11, 3)
FLOOR_SHEET.Acceleration = Vector3.new(0.02, 0, 0.01)

local HALO = flip(Fx.emitter({
	Texture = TEX.mist,
	Size = sized(6.5, 1.5),
	Transparency = seq(0, 1, 0.35, 0.82, 0.65, 0.82, 1, 1),
	Lifetime = NumberRange.new(6, 9),
	Rate = 0.8,
	Speed = NumberRange.new(0.05, 0.15),
	SpreadAngle = Vector2.new(180, 180),
	Acceleration = WIND * 0.05,
	RotSpeed = NumberRange.new(-6, 6),
	LightEmission = 0.75,
	LightInfluence = 0,
	Shape = Enum.ParticleEmitterShape.Sphere,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
}))

-- ---------------------------------------------------------------- holders
local items = {} -- { part, emitters = {..}, kind, beam? , power? }
local setFog -- (below)
local function holder(name, cf, size)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = size
	p.CFrame = cf
	p.Parent = Fx.folder
	return p
end

local style = STYLE.LastStop
local function sheet()
	local e = GROUND_SHEET:Clone()
	local k = style.sheet
	if k then
		e.Transparency = seq(0, 1, 0.3, k.t, 0.7, k.t + 0.02, 1, 1)
		e.Size = sized(k.size, k.size * 0.3)
		e.Rate *= k.rate
	end
	return e
end
local function add(kind, part, emitters, extra)
	for _, e in emitters do
		e.Enabled = false
		if style.mist and (kind == "forest" or kind == "ground") then
			e.Color = ColorSequence.new(style.mist)
		end
		e.Parent = part
	end
	local it = { part = part, emitters = emitters, kind = kind, pos = part.Position }
	if extra then
		for k, v in extra do
			it[k] = v
		end
	end
	table.insert(items, it)
	return it
end

local function inRoof(roofs, p)
	for _, r in roofs do
		if p.X >= r[1] and p.X <= r[2] and p.Z >= r[3] and p.Z <= r[4] and p.Y < r[5] then
			return true
		end
	end
	return false
end

local function build(D)
	if D.Tiles then
		-- listed tiles over open ground only (generated clear of every roof): the flake density per area matches 48s
		local s = D.TileSize
		for _, t in D.Tiles do
			local t0 = style.dust and DUST_DRIFT or ASH_FLAKE
			local e = t0:Clone()
			e.Rate = t0.Rate * (s / 48) ^ 2
			add("ash", holder("AshTile", CFrame.new(t[1], 16, t[2]), Vector3.new(s, 30, s)), { e })
		end
	else
		-- map-wide flakes: 48-stud tiles over the playable area, thin inside roofed buildings
		local b = D.Bounds
		for x = b[1] + 24, b[2], 48 do
			for z = b[3] + 24, b[4], 48 do
				local part = holder("AshTile", CFrame.new(x, 16, z), Vector3.new(48, 30, 48))
				local e = ASH_FLAKE:Clone()
				if inRoof(D.Roofs, Vector3.new(x, 4, z)) then
					e.Rate *= 0.08 -- the tile box reaches under the roof: keep big flakes out of the rooms
				end
				add("ash", part, { e })
			end
		end
	end
	for _, g in D.Floor or {} do
		add("floor", holder("FloorHaze", CFrame.new(g.X, g.Y + 0.9, g.Z), Vector3.new(22, 0.6, 22)), { FLOOR_SHEET:Clone() })
	end
	for _, f in D.Fires do
		add("ember", holder("Embers", CFrame.new(f + Vector3.new(0, 2, 0)), Vector3.new(3, 1, 3)), { EMBER:Clone() })
	end
	for _, g in D.Ground do
		local part = holder("GroundMist", CFrame.new(g.X, g.Y + 1, g.Z), Vector3.new(18, 0.6, 18))
		local puffAt = holder("GroundPuff", CFrame.new(g.X, g.Y + 1.7, g.Z), Vector3.new(16, 0.6, 16))
		add("ground", part, { sheet() }, { twin = add("ground", puffAt, { GROUND_PUFF:Clone() }) })
	end
	for _, r in D.Forest do
		local ring, x, y, z, ox, oz = r[1], r[2], r[3], r[4], r[5], r[6]
		local h = ({ 16, 18, 32 })[ring]
		local w = ({ 22, 28, 36 })[ring]
		-- emit back toward the map a little so the murk rolls out of the trees
		local cy = y + (ring == 1 and h * 0.38 or h / 2) -- ring 1 sits low so it veils the trunks of the first row
		local cf = CFrame.lookAt(Vector3.new(x, cy, z), Vector3.new(x - ox, cy, z - oz))
		local e = forestMist(ring, style.forestAlpha)
		e.EmissionDirection = Enum.NormalId.Front
		add("forest", holder("ForestMist", cf, Vector3.new(w, h, w)), { e })
		if ring == 1 then
			add("ground", holder("EdgeMist", CFrame.new(x, y + 0.9, z), Vector3.new(20, 1.2, 20)), { sheet() })
		end
	end
	for _, s in D.Spawns do
		if style.lowSpawns then
			-- zombies come in at the windows / over the garden wall: a low bank they wade out of, never a tall puff
			-- in front of the glass
			local e = GROUND_PUFF:Clone()
			e.Rate = 2
			add("ground", holder("SpawnMist", CFrame.new(s + Vector3.new(0, 1.7, 0)), Vector3.new(12, 0.6, 12)), { e, sheet() })
			continue
		end
		local e = forestMist(3, style.forestAlpha)
		e.Rate = 2
		add("forest", holder("SpawnMist", CFrame.new(s + Vector3.new(0, 7, 0)), Vector3.new(24, 14, 24)), { e, sheet() })
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace:FindFirstChild("Map") or workspace, workspace.Terrain }
	for _, l in D.Lamps do
		local name, pos, color, gated, shaft = l[1], l[2], l[3], l[4], l[5]
		local part = holder("LampHalo", CFrame.new(pos), Vector3.new(2, 2, 2))
		local glow = HALO:Clone()
		glow.Color = ColorSequence.new(color)
		local hit = workspace:Raycast(pos - Vector3.new(0, 1, 0), Vector3.new(0, -40, 0), rp)
		local ground = hit and hit.Position or (pos - Vector3.new(0, pos.Y, 0))
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = part, part
		a0.WorldPosition, a1.WorldPosition = pos - Vector3.new(0, 0.6, 0), ground + Vector3.new(0, 0.2, 0)
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a0, a1
		beam.Texture = TEX.shaft
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureSpeed = 0 -- a still cone (the default 1 scrolled the fade down it: a visible loop with a gap)
		beam.FaceCamera = true
		beam.Width0, beam.Width1 = 1.2, math.clamp((pos.Y - ground.Y) * 0.55, 4, 11)
		beam.Color = ColorSequence.new(color)
		beam.Transparency = seq(0, 1, 0.1, 0.78, 0.6, 0.92, 1, 1) -- soft at both ends: a hard top edge floated in the sky
		beam.LightEmission, beam.LightInfluence, beam.Brightness = 0.85, 0, 1
		beam.Segments = 1
		beam.Enabled = false
		beam.Parent = part
		if not shaft then
			beam:Destroy() -- flashers and signs glow but cast no cone (policy: ls_map.py atmos_data)
			beam = nil
		end
		add("lamp", part, { glow }, { beam = beam, gated = gated, name = name })
	end
end

-- ---------------------------------------------------------------- fitting + near fade (World/FogFit)
local FIT_BUDGET = 0.004 -- s of fitting per 0.5 s tick (a volume not fitted yet waits for the next tick)
local fitBudget = 0
local function faded(base: NumberSequence, k: number): NumberSequence
	local out = {}
	for _, kp in base.Keypoints do
		table.insert(out, NumberSequenceKeypoint.new(kp.Time, 1 - (1 - kp.Value) * k, kp.Envelope * k))
	end
	return NumberSequence.new(out)
end
local function fit(it): boolean
	if it.fitted then
		return true
	end
	if os.clock() > fitBudget then
		return false
	end
	local pieces = FogFit.fit(it.part, { floorOnly = it.kind == "forest" })
	it.pieces, it.emitters, it.base, it.fade = {}, {}, {}, {}
	for _, piece in pieces do
		local list = {}
		for _, e in piece:GetChildren() do
			if e:IsA("ParticleEmitter") then
				table.insert(list, e)
				table.insert(it.emitters, e)
				it.base[e] = e.Transparency
				it.fade[e] = 1
			end
		end
		-- a small standing (camera-facing) piece fades near the camera: walking through a low puff sliced it with the
		-- near plane; flat sheets lie under the eye, and a big piece would empty a whole stretch round the player
		local w, flat = FogFit.reach(piece)
		local small = math.max(piece.Size.X, piece.Size.Z) <= 3 * w
		table.insert(it.pieces, { part = piece, emitters = list, reach = w + 1, near = not flat and small and not workspace:GetAttribute("FogFitOff") })
	end
	it.fitted = true
	return true
end
-- on / off, and faded by how far inside a card's reach the camera is (4 steps: a new NumberSequence only on a change)
setFog = function(it, live: boolean, cam: Vector3)
	if live and not fit(it) then
		live = false
	end
	if not it.pieces then
		for _, e in it.emitters do
			e.Enabled = false
		end
		return
	end
	for _, pc in it.pieces do
		local k = if live and pc.near then math.round(FogFit.nearK(pc.part, cam, pc.reach) * 4) / 4 else 1
		for _, e in pc.emitters do
			e.Enabled = live and k > 0
			if it.fade[e] ~= k then
				it.fade[e] = k
				e.Transparency = if k >= 1 then it.base[e] else faded(it.base[e], k)
			end
		end
	end
end

-- ---------------------------------------------------------------- run
Mist.indoor = false -- camera under a roof (World/Ambience cross-fades its beds on this where the map has Mist data)

function Mist.start()
	local level = workspace:WaitForChild("Map"):WaitForChild("Level1")
	style = STYLE[level:GetAttribute("Map") or "LastStop"]
	if not style then
		return -- no placement data for this map
	end
	local ok, D = pcall(function()
		return require(ReplicatedStorage.Shared.Config[style.config])
	end)
	if not ok or type(D) ~= "table" then
		return
	end
	build(D)

	-- fine ash around the camera (the dense close layer): four boxes in a ring leave an 8x8 column clear round the
	-- camera, so no flake spawns at the lens (up close the torn flakes read as flat white paper)
	local ring = {}
	local RING = {
		{ Vector3.new(10, 5, 0), Vector3.new(12, 16, 32) },
		{ Vector3.new(-10, 5, 0), Vector3.new(12, 16, 32) },
		{ Vector3.new(0, 5, 10), Vector3.new(8, 16, 12) },
		{ Vector3.new(0, 5, -10), Vector3.new(8, 16, 12) },
	}
	local area = 0
	for _, r in RING do
		area += r[2].X * r[2].Z
	end
	for _, r in RING do
		local t0 = style.dust and DUST_FINE or ASH_FINE
		local e = t0:Clone()
		e.Rate = t0.Rate * r[2].X * r[2].Z / area
		e.Parent = holder("AshNear", CFrame.new(), r[2])
		table.insert(ring, { part = e.Parent, offset = r[1], e = e, rate = e.Rate })
	end

	-- four boxes round the camera (28x28 with a 6x6 column clear): a speck born at the lens fills the view
	local motes = {}
	if style.motes then
		local boxes = {
			{ Vector3.new(0, 0.5, 8.5), Vector3.new(28, 11, 11) },
			{ Vector3.new(0, 0.5, -8.5), Vector3.new(28, 11, 11) },
			{ Vector3.new(8.5, 0.5, 0), Vector3.new(11, 11, 6) },
			{ Vector3.new(-8.5, 0.5, 0), Vector3.new(11, 11, 6) },
		}
		for _, b in boxes do
			local e = MOTES:Clone()
			e.Rate = MOTES.Rate * b[2].X * b[2].Z / (28 * 28 - 36)
			e.Parent = holder("DustNear", CFrame.new(), b[2])
			table.insert(motes, { e = e, offset = b[1] })
		end
	end

	-- moonlight shafts through the windows on the moon's side: a soft camera-facing beam from the upper pane down to
	-- where it lands (raycast on the map, else 34 studs), slanted in off the live moon direction, with glowing dust in it
	local shafts = {}
	if style.shafts and D.Windows then
		local moon = -game:GetService("Lighting"):GetMoonDirection() -- the way the moonlight travels
		local flat = Vector3.new(moon.X, 0, moon.Z)
		flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(1, 0, 0)
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Include
		rp.FilterDescendantsInstances = { workspace:FindFirstChild("Map") or workspace }
		for _, w in D.Windows do
			local inward = Vector3.new(w[4], 0, w[5])
			if inward:Dot(flat) > 0.25 then -- the moon is on the far side of this wall
				local side = flat - inward * flat:Dot(inward) -- the moon's skew along the wall
				local dir = (inward + side * 0.5 + Vector3.new(0, -0.62, 0)).Unit
				local top = Vector3.new(w[1], w[2], w[3]) + inward * 0.6
				-- the room's floor plane caps it (the map may not have streamed in yet for the raycast)
				-- (up to 60: a high window reaches on down to its floor; a shaft ending in mid-air reads as a cut)
				local reach = math.min(60, (top.Y - (w[8] or top.Y - 20) - 0.1) / -dir.Y)
				local hit = workspace:Raycast(top, dir * reach, rp)
				local foot = hit and hit.Position or top + dir * reach
				local len = (foot - top).Magnitude
				if len > 4 then
					local part = holder("MoonShaft", CFrame.lookAt((top + foot) / 2, foot), Vector3.new(w[6] * 0.8, math.min(w[7], 6) * 0.6, len * 0.85))
					local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
					a0.Parent, a1.Parent = part, part
					a0.WorldPosition, a1.WorldPosition = top, foot
					local beam = Instance.new("Beam")
					beam.Attachment0, beam.Attachment1 = a0, a1
					beam.Texture = TEX.shaft
					beam.TextureMode = Enum.TextureMode.Stretch
					-- constant light: Beam.TextureSpeed defaults to 1, which scrolled the shaft's fade down it, a loop with a
					-- gap every second (user 2026-12-14: "needs to be constant at all times ... it looks bad")
					beam.TextureSpeed = 0
					beam.FaceCamera = true
					beam.Width0, beam.Width1 = w[6] * 0.85, w[6] * 1.25
					beam.Color = ColorSequence.new(MOON)
					-- the shaft texture is already faint (gaussian across, fading down): near-opaque here still reads soft;
					-- 0.55+ vanished against the lamp-lit walls in Play
					-- eases in off the pane, then the straight run down to nothing it always had (user 2026-12-16: "its the
					-- start of the beam that doesnt ease, the ending of it is nice")
					beam.Transparency = seq(0, 1, 0.06, 0.975, 0.14, 0.89, 0.22, 0.81, 0.3, 0.79, 1, 1)
					beam.LightEmission, beam.LightInfluence, beam.Brightness = 1, 0, 6 -- 3 invisible (review), 8 a hard wedge
					beam.Segments = 24 -- a beam reads its Transparency only at segment ends: 1 skipped the fade in (a hard edge)
					beam.Enabled = false
					beam.Parent = part
					local dust = SHAFT_DUST:Clone()
					dust.Enabled = false
					dust.Parent = part
					table.insert(shafts, { pos = (top + foot) / 2, beam = beam, dust = dust })
				end
			end
		end
	end

	-- dust sifting from the ceiling of the room you're in, every 7-16 s (one pooled holder)
	local sift, siftCloud, nextSift = nil, nil, os.clock() + 5
	if style.sift and D.Ceilings then
		local p = holder("CeilingSift", CFrame.new(), Vector3.new(0.6, 0.2, 0.6))
		sift, siftCloud = SIFT:Clone(), SIFT_CLOUD:Clone()
		sift.Enabled = false
		sift.Parent, siftCloud.Parent = p, p
	end
	local function ceilingAt(pos)
		local best, bestArea
		for _, c in D.Ceilings do
			if pos.X > c[1] and pos.X < c[2] and pos.Z > c[3] and pos.Z < c[4] and pos.Y > c[5] - 0.5 and pos.Y < c[6] then
				local area = (c[2] - c[1]) * (c[4] - c[3])
				if not best or area < bestArea then
					best, bestArea = c, area
				end
			end
		end
		return best
	end

	local on = Settings.get("Particles") ~= false
	Settings.watch("Particles", function(v)
		on = v
	end)

	local forest, ground = {}, {}
	for _, it in items do
		if it.kind == "forest" then
			table.insert(forest, it)
		elseif it.kind == "ground" then
			table.insert(ground, it)
		end
	end
	local function byDist(a, b)
		return a.d < b.d
	end

	local acc = 0
	local ticking = false -- (a tick that fits a volume yields over frames inside World/FogFit: no second tick meanwhile)
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.5 or ticking then
			return
		end
		acc = 0
		ticking = true
		local ok, err = pcall(function()
			local cam = workspace.CurrentCamera.CFrame.Position
			-- under a roof the close ash thins to a trace (fallout reads as outside)
			local indoor = inRoof(D.Roofs, cam)
			Mist.indoor = indoor
			if style.inside then
				Look.inside = indoor
			end
			local k = indoor and (style.roofAsh or 0.15) or 1
			local showroom = game:GetService("Players").LocalPlayer:GetAttribute("Showroom")
			for _, r in ring do
				r.part.CFrame = CFrame.new(cam + r.offset)
				r.e.Rate = r.rate * k
				-- none in the SHOP's bundle room (UI/BundleRoom sets attr Showroom)
				r.e.Enabled = on and not showroom and k > 0
			end
			for _, m in motes do
				m.e.Parent.CFrame = CFrame.new(cam + m.offset)
				m.e.Enabled = on and indoor and not showroom
			end
			for _, sh in shafts do
				local d = (sh.pos - cam).Magnitude
				sh.beam.Enabled = on and d < RANGE.shaft
				sh.dust.Enabled = on and d < RANGE.shaftDust
			end
			if sift and on and indoor and os.clock() > nextSift then
				nextSift = os.clock() + 7 + math.random() * 9
				local a = math.random() * math.pi * 2
				local r = 4 + math.random() * 9 -- off to one side: in view, never on the lens
				local at = cam + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
				local c = ceilingAt(at)
				if c and c[6] - c[5] < 32 then
					sift.Parent.CFrame = CFrame.new(at.X, c[6], at.Z)
					siftCloud:Emit(3)
					sift.Enabled = true
					task.delay(0.6 + math.random() * 0.8, function()
						sift.Enabled = false
					end)
				end
			end

			-- indoors only the window views see the outside layers: fewer of them (Blackwell's indoorCap)
			local cap = indoor and style.indoorCap or CAP
			if style.underground and cam.Y < style.underground then
				cap = { forest = 0, ground = 0, ash = 0 }
			end
			local power = workspace:GetAttribute("Power") == true
			for _, it in items do
				it.d = (it.pos - cam).Magnitude
			end
			table.sort(forest, byDist)
			table.sort(ground, byDist)
			fitBudget = os.clock() + FIT_BUDGET
			for i, it in forest do
				setFog(it, on and i <= cap.forest and it.d < RANGE.forest, cam)
			end
			for i, it in ground do
				setFog(it, on and i <= cap.ground and it.d < RANGE.ground, cam)
			end
			for _, it in items do
				if it.kind == "ash" or it.kind == "ember" then
					local live = on and it.d < (it.kind == "ash" and cap.ash or RANGE[it.kind])
					-- the tile round the camera stays off: its flakes spawn at the lens (one fills the view); the ring covers it
					local clear = style.tileClear or 24
					if it.kind == "ash" and math.abs(it.pos.X - cam.X) < clear and math.abs(it.pos.Z - cam.Z) < clear then
						live = false
					end
					for _, e in it.emitters do
						e.Enabled = live
					end
				elseif it.kind == "floor" then
					setFog(it, on and it.d < RANGE.floor, cam)
				elseif it.kind == "lamp" then
					local live = on and it.d < RANGE.lamp and (not it.gated or power)
					it.emitters[1].Enabled = live
					if it.beam then
						it.beam.Enabled = live and it.d > SHAFT_NEAR -- a camera-facing pane reads flat up close
					end
				end
			end
		end)
		if not ok then
			warn("[Mist]", err)
		end
		ticking = false
	end)
end

return Mist
