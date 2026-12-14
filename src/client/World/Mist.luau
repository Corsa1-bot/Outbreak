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
-- Phone budget: everything is distance-culled on a 0.5 s tick, forest/ground emitters are capped to the nearest N,
-- and the Particles setting turns the whole layer off.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Fx = require(script.Parent.Parent.FX.Fx)
local Settings = require(script.Parent.Parent.Settings)
local Look = require(script.Parent.Look)

local Mist = {}

local TEX = {
	mist = "rbxassetid://80766095500800", -- 1024 Grid2x2 soft fbm puffs (tools/fx/make_mist_textures.py)
	-- 512 Grid2x2 torn flakes. Small (<= 0.45) they read as ash; big ones read as paper, soft round motes as glowing snow
	ash = "rbxassetid://74722404292384",
	shaft = "rbxassetid://80374982610574", -- soft beam: gaussian across, fading toward the ground
}
local WIND = Vector3.new(0.55, 0, 0.3) -- the one wind everything drifts on (studs/s at terminal speed)

local RANGE = { ash = 95, ground = 130, forest = 190, lamp = 150, ember = 120, floor = 90 }
local SHAFT_NEAR = 12
local CAP = { forest = 36, ground = 24 } -- nearest emitters kept on (ground counts sheets + puffs)

-- per map: its placement module + the look of its layers. Last Stop = the original values (nil = unchanged).
local STYLE = {
	LastStop = { config = "LastStopMist" },
	Blackwell = {
		config = "BlackwellMist",
		mist = Color3.fromRGB(90, 102, 108), -- asylum murk: the night blue a step greyer/greener (Look's Blackwell fog)
		roofAsh = 0, -- no ash at all under a roof: indoors gets the dust motes instead
		tileClear = 16, -- 24-stud tiles: the one round the camera (the ring covers it) is off within 16
		motes = true,
		lowSpawns = true,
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

local function forestMist(ring)
	local alpha = ({ 0.45, 0.46, 0.4 })[ring]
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

-- indoor dust: tiny motes drifting round the camera, lit mostly by the room's lamps (thin: a few in every view)
local MOTES = Fx.emitter({
	Texture = "rbxasset://textures/particles/sparkles_main.dds",
	Color = ColorSequence.new(Color3.fromRGB(214, 206, 188)),
	Size = NumberSequence.new(0.09),
	Transparency = seq(0, 1, 0.3, 0.4, 0.7, 0.4, 1, 1),
	Lifetime = NumberRange.new(6, 10),
	Rate = 28, -- (16 at 0.07 read as one speck a view in the stair hall: Play 2026-12-14)
	Speed = NumberRange.new(0.05, 0.2),
	SpreadAngle = Vector2.new(180, 180),
	Acceleration = Vector3.new(0.02, 0.015, 0.01),
	RotSpeed = NumberRange.new(-20, 20),
	LightEmission = 0.45,
	LightInfluence = 0.55,
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
})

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
			local e = ASH_FLAKE:Clone()
			e.Rate = ASH_FLAKE.Rate * (s / 48) ^ 2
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
		add("ground", part, { GROUND_SHEET:Clone() }, { twin = add("ground", puffAt, { GROUND_PUFF:Clone() }) })
	end
	for _, r in D.Forest do
		local ring, x, y, z, ox, oz = r[1], r[2], r[3], r[4], r[5], r[6]
		local h = ({ 16, 18, 32 })[ring]
		local w = ({ 22, 28, 36 })[ring]
		-- emit back toward the map a little so the murk rolls out of the trees
		local cy = y + (ring == 1 and h * 0.38 or h / 2) -- ring 1 sits low so it veils the trunks of the first row
		local cf = CFrame.lookAt(Vector3.new(x, cy, z), Vector3.new(x - ox, cy, z - oz))
		local e = forestMist(ring)
		e.EmissionDirection = Enum.NormalId.Front
		add("forest", holder("ForestMist", cf, Vector3.new(w, h, w)), { e })
		if ring == 1 then
			add("ground", holder("EdgeMist", CFrame.new(x, y + 0.9, z), Vector3.new(20, 1.2, 20)), { GROUND_SHEET:Clone() })
		end
	end
	for _, s in D.Spawns do
		if style.lowSpawns then
			-- zombies come in at the windows / over the garden wall: a low bank they wade out of, never a tall puff
			-- in front of the glass
			local e = GROUND_PUFF:Clone()
			e.Rate = 2
			add("ground", holder("SpawnMist", CFrame.new(s + Vector3.new(0, 1.7, 0)), Vector3.new(12, 0.6, 12)), { e, GROUND_SHEET:Clone() })
			continue
		end
		local e = forestMist(3)
		e.Rate = 2
		add("forest", holder("SpawnMist", CFrame.new(s + Vector3.new(0, 7, 0)), Vector3.new(24, 14, 24)), { e, GROUND_SHEET:Clone() })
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
		local e = ASH_FINE:Clone()
		e.Rate = ASH_FINE.Rate * r[2].X * r[2].Z / area
		e.Parent = holder("AshNear", CFrame.new(), r[2])
		table.insert(ring, { part = e.Parent, offset = r[1], e = e, rate = e.Rate })
	end

	local motes
	if style.motes then
		motes = MOTES:Clone()
		motes.Parent = holder("DustNear", CFrame.new(), Vector3.new(26, 10, 26))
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
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.5 then
			return
		end
		acc = 0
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
		if motes then
			motes.Parent.CFrame = CFrame.new(cam + Vector3.new(0, 0.5, 0))
			motes.Enabled = on and indoor and not showroom
		end

		local power = workspace:GetAttribute("Power") == true
		for _, it in items do
			it.d = (it.pos - cam).Magnitude
		end
		table.sort(forest, byDist)
		table.sort(ground, byDist)
		for i, it in forest do
			local live = on and i <= CAP.forest and it.d < RANGE.forest
			for _, e in it.emitters do
				e.Enabled = live
			end
		end
		for i, it in ground do
			local live = on and i <= CAP.ground and it.d < RANGE.ground
			for _, e in it.emitters do
				e.Enabled = live
			end
		end
		for _, it in items do
			if it.kind == "ash" or it.kind == "ember" then
				local live = on and it.d < RANGE[it.kind]
				-- the tile round the camera stays off: its flakes spawn at the lens (one fills the view); the ring covers it
				local clear = style.tileClear or 24
				if it.kind == "ash" and math.abs(it.pos.X - cam.X) < clear and math.abs(it.pos.Z - cam.Z) < clear then
					live = false
				end
				for _, e in it.emitters do
					e.Enabled = live
				end
			elseif it.kind == "floor" then
				it.emitters[1].Enabled = on and it.d < RANGE.floor
			elseif it.kind == "lamp" then
				local live = on and it.d < RANGE.lamp and (not it.gated or power)
				it.emitters[1].Enabled = live
				if it.beam then
					it.beam.Enabled = live and it.d > SHAFT_NEAR -- a camera-facing pane reads flat up close
				end
			end
		end
	end)
end

return Mist
