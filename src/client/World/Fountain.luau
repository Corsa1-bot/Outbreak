-- World/Fountain: running water on the Blackwell garden fountain (user 2026-12-12: "fountain needs running water with
-- vfx/sfx"; dawn-build R4.1). A gravity fountain, so it runs ALWAYS (no power gate).
--   * jet: a short spray out of the spire tip falling back onto the upper dish (core beam + droplet streaks)
--   * spills: thin curved streams over each dish lip into the tier below (scrolling sheet beams + droplets)
--   * landings: splash rings, small up-splashes and low mist where each stream hits water
--   * surfaces: the basin pool + a film on each dish: a see-through grey-blue disc with two ripple textures scrolling
--     against each other (no Glass: it hides particles behind it), random ripple rings, a few glints
--   * sound: one positional water loop (Config/Sounds FountainLoop), InverseTapered, silent past ~40 studs
-- Geometry: measured from the fountain MeshParts' vertices (2026-12-12) as offsets from the two models' pivots, so a
-- map rebuild that keeps the bowls keeps the water on them. Cheap: particles off past 90 studs, all off past 160,
-- rates x Quality.scale(), the Particles setting turns the particles off (surfaces + streams stay).
local RunService = game:GetService("RunService")

local Fx = require(script.Parent.Parent.FX.Fx)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Quality = require(script.Parent.Parent.FX.Quality)
local Settings = require(script.Parent.Parent.Settings)

local Fountain = {}

local TEX = {
	ripple = "rbxassetid://89080248556977", -- tools/fx/fountain_tex.py water_ripple.png (caustic cells, tileable)
	sheet = "rbxassetid://138110851433863", -- water_sheet.png (strands along U, soft sides)
	streak = "rbxassetid://16171607099", -- vertical needle: droplets with VelocityParallel
	ring = "rbxassetid://139032865080266", -- perk_shock_ring: soft ragged ring, laid flat = a ripple
	mist = "rbxassetid://80766095500800", -- Grid2x2 soft puffs (World/Mist)
	glint = "rbxassetid://10598374841", -- round flare
}

-- cool grey-blue that reads under Blackwell's pre-dawn light (no Neon)
local DEEP = Color3.fromRGB(64, 84, 98) -- the water body
local WATER = Color3.fromRGB(150, 172, 186) -- streams, ripples
local FOAM = Color3.fromRGB(200, 214, 224) -- droplets, splash, glints

-- offsets from the model pivots (studs). Basin: model "Fountain" (pivot y = world -0.25). Dishes + spire: model
-- "FountainTop" (pivot y = world -0.24). Measured: basin inner wall vertex radius 6.40 (octagon, apothem 5.91), floor
-- 0.61, rim 2.25, outer wall apothem 6.84; lower dish lip r 3.00 at 5.64 (stem 0.6 at 5.74); upper dish lip r 1.70 at
-- 8.34 (spire 0.3 at 8.44); spire tip 10.24.
local GEO = {
	pool = { y = 1.85, r = 6.45 }, -- a round disc between the inner vertices (6.40) and the outer wall (6.84): its rim hides in the wall
	films = {
		{ y0 = 5.64, y1 = 5.78, r = 3.02 }, -- lower dish: from the lip up to just over the stem foot (a bulge at the lip)
		{ y0 = 8.34, y1 = 8.48, r = 1.72 }, -- upper dish
	},
	tip = 10.24,
	tiers = {
		-- lip (on FountainTop), landing (radius + height; lower tier lands in the basin = pool.y on Fountain)
		-- arc = how far the water shoots out off the lip before it bends down (Beam CurveSize0)
		{ lipR = 1.72, lipY = 8.45, toR = 2.3, toY = 5.78, arc = 0.55, n = 8, w0 = 0.42, w1 = 0.3, spin = 0 },
		{ lipR = 3.02, lipY = 5.75, toR = 3.9, pool = true, arc = 0.8, n = 12, w0 = 0.55, w1 = 0.42, spin = math.pi / 12 },
	},
}

local RANGE_PARTICLES = 90
local RANGE_ALL = 160
local RANGE_SCROLL = 80
local SOUND_ON, SOUND_OFF = 55, 65

local function seq(...)
	local k = { ... }
	local out = {}
	for i = 1, #k, 2 do
		table.insert(out, NumberSequenceKeypoint.new(k[i], k[i + 1]))
	end
	return NumberSequence.new(out)
end

-- ---------------------------------------------------------------- emitter templates
local DROP = Fx.emitter({
	Texture = TEX.streak,
	Color = ColorSequence.new(FOAM),
	Size = seq(0, 0.09, 1, 0.06),
	Transparency = seq(0, 0.35, 0.7, 0.5, 1, 1),
	Lifetime = NumberRange.new(0.4, 0.55),
	Rate = 4,
	Speed = NumberRange.new(0.6, 1.3),
	SpreadAngle = Vector2.new(18, 18),
	Acceleration = Vector3.new(0, -30, 0),
	Orientation = Enum.ParticleOrientation.VelocityParallel,
	LightEmission = 0.3,
	LightInfluence = 0.6,
	EmissionDirection = Enum.NormalId.Right, -- the lip attachment's X = outward
})

local JET = Fx.emitter({
	Texture = TEX.streak,
	Color = ColorSequence.new(FOAM),
	Size = seq(0, 0.17, 1, 0.1),
	Transparency = seq(0, 0.12, 0.75, 0.35, 1, 1),
	Lifetime = NumberRange.new(0.45, 0.62),
	Rate = 48,
	Speed = NumberRange.new(6.5, 8),
	SpreadAngle = Vector2.new(9, 9),
	Acceleration = Vector3.new(0, -38, 0),
	Orientation = Enum.ParticleOrientation.VelocityParallel,
	LightEmission = 0.3,
	LightInfluence = 0.6,
})

-- the crown where the jet tops out: drops thrown sideways all round, falling onto the upper dish
local CROWN = Fx.emitter({
	Texture = TEX.streak,
	Color = ColorSequence.new(FOAM),
	Size = seq(0, 0.15, 1, 0.08),
	Transparency = seq(0, 0.12, 0.7, 0.4, 1, 1),
	Lifetime = NumberRange.new(0.4, 0.55),
	Rate = 42,
	Speed = NumberRange.new(1.6, 2.6),
	SpreadAngle = Vector2.new(75, 75), -- round the up axis: a fan of drops all round
	Acceleration = Vector3.new(0, -28, 0),
	Orientation = Enum.ParticleOrientation.VelocityParallel,
	LightEmission = 0.35,
	LightInfluence = 0.6,
})

-- a soft white burst at the crown and on every landing (foam), short-lived so it never piles into a blob
local FOAM_PUFF = Fx.emitter({
	Texture = TEX.mist,
	FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2,
	FlipbookMode = Enum.ParticleFlipbookMode.Random,
	Color = ColorSequence.new(FOAM),
	Size = seq(0, 0.3, 1, 0.85),
	Transparency = seq(0, 0.5, 0.5, 0.7, 1, 1),
	Lifetime = NumberRange.new(0.35, 0.5),
	Rate = 5,
	Speed = NumberRange.new(0.4, 0.9),
	SpreadAngle = Vector2.new(45, 45),
	Acceleration = Vector3.new(0, -1.5, 0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-60, 60),
	LightEmission = 0.2,
	LightInfluence = 0.55,
})

local RING = Fx.emitter({
	Texture = TEX.ring,
	Color = ColorSequence.new(WATER),
	Size = seq(0, 0.25, 1, 1.4),
	Transparency = seq(0, 1, 0.12, 0.35, 1, 1),
	Lifetime = NumberRange.new(0.55, 0.8),
	Rate = 2,
	Speed = NumberRange.new(0.01, 0.01),
	SpreadAngle = Vector2.new(0, 0),
	Orientation = Enum.ParticleOrientation.VelocityPerpendicular, -- flat on the water
	Rotation = NumberRange.new(0, 360),
	LightEmission = 0.2,
	LightInfluence = 0.5,
})

local SPLASH = Fx.emitter({
	Texture = TEX.streak,
	Color = ColorSequence.new(FOAM),
	Size = seq(0, 0.09, 1, 0.05),
	Transparency = seq(0, 0.25, 1, 1),
	Lifetime = NumberRange.new(0.22, 0.36),
	Rate = 6,
	Speed = NumberRange.new(2.4, 3.8),
	SpreadAngle = Vector2.new(35, 35),
	Acceleration = Vector3.new(0, -35, 0),
	Orientation = Enum.ParticleOrientation.VelocityParallel,
	LightEmission = 0.3,
	LightInfluence = 0.6,
})

local MIST = Fx.emitter({
	Texture = TEX.mist,
	FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2,
	FlipbookMode = Enum.ParticleFlipbookMode.Random,
	Color = ColorSequence.new(Color3.fromRGB(176, 192, 204)),
	Size = seq(0, 0.9, 1, 2.2),
	Transparency = seq(0, 1, 0.3, 0.82, 0.7, 0.87, 1, 1),
	Lifetime = NumberRange.new(2, 3),
	Rate = 0.25,
	Speed = NumberRange.new(0.2, 0.45),
	SpreadAngle = Vector2.new(40, 40),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-12, 12),
	LightEmission = 0.1,
	LightInfluence = 0.3, -- cold vapour: low, or the warm lamps turn it beige
})

local RIPPLE = Fx.emitter({
	Texture = TEX.ring,
	Color = ColorSequence.new(WATER),
	Size = seq(0, 0.4, 1, 2.2),
	Transparency = seq(0, 1, 0.15, 0.6, 1, 1),
	Lifetime = NumberRange.new(1.2, 1.8),
	Rate = 1.2,
	Speed = NumberRange.new(0.01, 0.01),
	SpreadAngle = Vector2.new(0, 0),
	Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
	Rotation = NumberRange.new(0, 360),
	LightEmission = 0.15,
	LightInfluence = 0.5,
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
})

local GLINT = Fx.emitter({
	Texture = TEX.glint,
	Color = ColorSequence.new(Color3.fromRGB(214, 228, 240)),
	Size = seq(0, 0.05, 0.3, 0.22, 1, 0.05),
	Transparency = seq(0, 1, 0.3, 0.35, 1, 1),
	Lifetime = NumberRange.new(0.18, 0.32),
	Rate = 2.5,
	Speed = NumberRange.new(0, 0),
	LightEmission = 1,
	LightInfluence = 0,
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
})

-- ---------------------------------------------------------------- build
local built -- { folder, emitters = { {e, rate} }, beams, textures = { {t, du, dv} }, at = Vector3, base, top, sound? }

local function part(name: string, cf: CFrame, size: Vector3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = size
	p.CFrame = cf
	p.Parent = parent
	return p
end

local function att(parent: Instance, pos: Vector3, x: Vector3, y: Vector3): Attachment
	local a = Instance.new("Attachment")
	a.Parent = parent
	a.WorldCFrame = CFrame.fromMatrix(pos, x, y)
	return a
end

local function add(b, template: ParticleEmitter, parent: Instance)
	local e = template:Clone()
	e.Parent = parent
	table.insert(b.emitters, { e = e, rate = template.Rate })
	return e
end

-- a disc of water (cylinder lying flat, top face = Right) with two ripple layers scrolling against each other
local function disc(b, name: string, cf: CFrame, r: number, thick: number, transp: number)
	local p = part(name, cf * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(thick, r * 2, r * 2), b.folder)
	p.Shape = Enum.PartType.Cylinder
	p.Material = Enum.Material.SmoothPlastic
	p.Color = DEEP
	p.Transparency = transp
	p.Reflectance = 0.06
	for i, l in { { 5, 0.55, 0.35, 0.12 }, { 8, 0.68, -0.2, 0.27 } } do
		local t = Instance.new("Texture")
		t.Name = "Ripple" .. i
		t.Texture = TEX.ripple
		t.Face = Enum.NormalId.Right
		t.StudsPerTileU, t.StudsPerTileV = l[1], l[1]
		t.Color3 = WATER
		t.Transparency = l[2]
		t.Parent = p
		table.insert(b.textures, { t = t, du = l[3], dv = l[4] })
	end
	return p
end

local function stream(b, holder: Instance, from: Vector3, to: Vector3, out: Vector3, w0: number, w1: number, arc: number)
	local a0 = att(holder, from, out, Vector3.yAxis)
	local a1 = att(holder, to, -Vector3.yAxis, out)
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.FaceCamera = true
	beam.Texture = TEX.sheet
	beam.TextureMode = Enum.TextureMode.Wrap
	beam.TextureLength = 1.6
	beam.TextureSpeed = 1.6
	beam.Width0, beam.Width1 = w0, w1
	beam.CurveSize0 = arc -- leaves the lip outward (a falling arc, not a straight drop) ...
	beam.CurveSize1 = (from.Y - to.Y) * 0.55 -- ... and bends down onto the water
	beam.Segments = 10
	beam.Color = ColorSequence.new(WATER)
	beam.Transparency = seq(0, 0.3, 0.6, 0.4, 0.9, 0.6, 1, 0.85)
	beam.LightEmission = 0.25
	beam.LightInfluence = 0.65
	beam.Parent = holder
	table.insert(b.beams, beam)
	return a0, a1
end

local function build(base: Model, top: Model)
	local b = { emitters = {}, beams = {}, textures = {}, base = base, top = top }
	local folder = Instance.new("Folder")
	folder.Name = "Fountain"
	folder.Parent = Fx.folder
	b.folder = folder
	local bcf, tcf = base:GetPivot(), top:GetPivot()
	local poolY = (bcf * CFrame.new(0, GEO.pool.y, 0)).Position.Y
	b.at = (bcf * CFrame.new(0, GEO.pool.y, 0)).Position

	-- surfaces
	local pool = disc(b, "Pool", bcf * CFrame.new(0, GEO.pool.y, 0), GEO.pool.r, 0.05, 0.3)
	for i, f in GEO.films do
		disc(b, "Film" .. i, tcf * CFrame.new(0, (f.y0 + f.y1) / 2, 0), f.r, f.y1 - f.y0, 0.38)
	end

	-- jet
	local tip = tcf * CFrame.new(0, GEO.tip - 0.05, 0)
	local jetHolder = part("Jet", tip, Vector3.new(0.12, 0.05, 0.12), folder)
	add(b, JET, jetHolder)
	local j0 = att(jetHolder, tip.Position, Vector3.yAxis, Vector3.xAxis)
	local apex = tip.Position + Vector3.new(0, 1.05, 0)
	local j1 = att(jetHolder, apex, Vector3.yAxis, Vector3.xAxis)
	local crownAt = att(jetHolder, apex, Vector3.yAxis, Vector3.xAxis)
	add(b, CROWN, crownAt).EmissionDirection = Enum.NormalId.Right -- crownAt's X = up
	local foam = add(b, FOAM_PUFF, crownAt)
	foam.EmissionDirection = Enum.NormalId.Right
	foam.Rate, b.emitters[#b.emitters].rate = 7, 7
	foam.Size = seq(0, 0.35, 1, 1)
	local core = Instance.new("Beam")
	core.Attachment0, core.Attachment1 = j0, j1
	core.FaceCamera = true
	core.Texture = TEX.sheet
	core.TextureMode = Enum.TextureMode.Wrap
	core.TextureLength = 2.2 -- long: a short repeat squashed the sheet's gaps into rings round the column
	core.TextureSpeed = -1.2 -- up, away from the spout
	core.Width0, core.Width1 = 0.34, 0.22
	core.Segments = 1
	core.Color = ColorSequence.new(FOAM)
	core.Transparency = seq(0, 0.05, 0.75, 0.2, 1, 0.85)
	core.LightEmission = 0.55
	core.LightInfluence = 0.6
	core.Parent = jetHolder
	table.insert(b.beams, core)

	-- spills over each lip + landings
	for ti, tier in GEO.tiers do
		local holder = part("Tier" .. ti, tcf, Vector3.one * 0.2, folder)
		for i = 1, tier.n do
			local ang = tier.spin + (i - 1) * 2 * math.pi / tier.n + (math.random() - 0.5) * 0.12
			local dir = tcf:VectorToWorldSpace(Vector3.new(math.cos(ang), 0, math.sin(ang)))
			local lip = (tcf * CFrame.new(0, tier.lipY, 0)).Position + dir * tier.lipR
			local toY = tier.pool and poolY or (tcf * CFrame.new(0, tier.toY, 0)).Position.Y
			local land = Vector3.new(lip.X, toY + 0.03, lip.Z) + dir * (tier.toR - tier.lipR)
			local jitter = 0.85 + math.random() * 0.3
			local a0, a1 = stream(b, holder, lip, land, dir, tier.w0 * jitter, tier.w1 * jitter, tier.arc * jitter)
			add(b, DROP, a0)
			-- landing (on the dish below or the pool): flat ripple, white foam, up-splash, low mist
			add(b, RING, a1).EmissionDirection = Enum.NormalId.Left -- a1's -X = world up
			add(b, FOAM_PUFF, a1).EmissionDirection = Enum.NormalId.Left
			add(b, SPLASH, a1).EmissionDirection = Enum.NormalId.Left
			add(b, MIST, a1).EmissionDirection = Enum.NormalId.Left
		end
	end

	-- pool life: random ripples + glints over the basin (a box well inside the octagon: corner 5.66 < apothem 5.91)
	local sheetCF = bcf * CFrame.new(0, GEO.pool.y + 0.04, 0)
	local over = part("PoolFx", sheetCF, Vector3.new(8, 0.02, 8), folder)
	add(b, RIPPLE, over)
	add(b, GLINT, over)
	for i, f in GEO.films do
		local film = part("FilmFx" .. i, tcf * CFrame.new(0, f.y1 + 0.03, 0), Vector3.new(f.r * 1.3, 0.02, f.r * 1.3), folder)
		add(b, GLINT, film).Rate = 0.8
		b.emitters[#b.emitters].rate = 0.8
	end
	b.pool = pool
	return b
end

local function find(): (Model?, Model?)
	local map = workspace:FindFirstChild("Map")
	local top = map and map:FindFirstChild("FountainTop", true)
	local base = top and top.Parent and top.Parent:FindFirstChild("Fountain")
	if top and top:IsA("Model") and base and base:IsA("Model") then
		return base, top
	end
	return nil, nil
end

local function teardown()
	if built then
		if built.sound then
			built.sound:Stop()
			built.sound:Destroy()
		end
		built.folder:Destroy()
		built = nil
	end
end

-- ---------------------------------------------------------------- run
function Fountain.start()
	local particles = Settings.get("Particles") ~= false
	Settings.watch("Particles", function(v)
		particles = v ~= false
	end)

	local acc, look = 0, 0
	local state = { near = nil, all = nil, scale = -1 }
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		look += dt
		-- find (or re-find after a map rebuild) every 2 s
		if look >= 2 then
			look = 0
			if built and not (built.base:IsDescendantOf(workspace) and built.top:IsDescendantOf(workspace)) then
				teardown()
			end
			if not built then
				local base, top = find()
				if base and top then
					built = build(base, top)
					state.near, state.all, state.scale = nil, nil, -1
				end
			end
		end
		if not built then
			return
		end
		local cam = workspace.CurrentCamera
		local d = (cam.CFrame.Position - built.at).Magnitude

		-- per frame (near only): the ripple layers drift
		if d < RANGE_SCROLL then
			for _, l in built.textures do
				l.t.OffsetStudsU += l.du * dt
				l.t.OffsetStudsV += l.dv * dt
			end
		end

		if acc < 0.25 then
			return
		end
		acc = 0
		local all = d < RANGE_ALL
		local near = all and particles and d < RANGE_PARTICLES
		local scale = Quality.scale()
		if all ~= state.all then
			state.all = all
			for _, beam in built.beams do
				beam.Enabled = all
			end
		end
		if near ~= state.near or math.abs(scale - state.scale) > 0.05 then
			state.near, state.scale = near, scale
			for _, it in built.emitters do
				it.e.Rate = it.rate * scale
				it.e.Enabled = near
			end
		end
		-- the water loop: positional, InverseTapered so it fades to 0 at RollOffMaxDistance (Config Far)
		if d < SOUND_ON and not built.sound then
			local s = Sfx.loop("FountainLoop", built.pool)
			if s then
				s.RollOffMode = Enum.RollOffMode.InverseTapered
				built.sound = s
			end
		elseif d > SOUND_OFF and built.sound then
			built.sound:Stop()
			built.sound:Destroy()
			built.sound = nil
		end
	end)
end

return Fountain
