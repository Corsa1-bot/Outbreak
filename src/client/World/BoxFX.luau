-- Mystery box light + effects (World/MysteryBox calls these; the per-rarity reveal tiers live in World/BoxThemes).
-- Theme: the box's own identity (dark chest, brass bands, the "?" glow, its beam) - gritty survival horror, warm gold
-- light out of an old crate, never neon arcade. User 2026-12-14: "really outshined by the vault ... make the beam more
-- noticeable and some vfx around the actual box ... different vfx dependent on the gun rarity".
--
-- IDLE (always, distance-culled): the beam out of the lid = core (thin, warm white, shimmer) -> inner glow -> body
--   (wide, faint, rising) -> haze (widest, slow), soft-edged + tapering, a flare at the foot, a ~2.6 s breath, 90 studs
--   up; spill puffs + a flat glow at the mouth, motes rising in it; light leaking flat out of
--   the lid seam; a soft gold pool breathing on the floor; embers drifting round the crate; the "?" marks breathing;
--   a quiet choral hum within ~22 studs. Culls: embers + pool < 70 studs, motes < 140, hum 24 on / 30 off; the
--   Particles setting turns every ambient emitter off (the beam stays: it is how you find the box).
-- USE (Config/Box RollTime, k = w^1.6 over it): ANTICIPATION the lid rattles, the seam light stutters (MysteryBox) ->
--   KICK the lid snaps open past its stop, a light burst + dust puff + sparks out of it, motes shoot up the beam ->
--   BUILD guns cycle, every swap flickers the box light + seams + nearby lamps, the inner light, embers, motes and the
--   beam rise with k, the room lamps take a gold tint, the hum swells -> (rarer tiers) a CHARGED PAUSE: the last gun is
--   gone, the light draws into the box, motes converge on the opening, the lamps die down, a build swells, the camera
--   trembles -> CLIMAX the tier's reveal (BoxThemes) -> RELEASE < 1 s -> LINGER the gun keeps the tier's glow (rim,
--   motes, circling trails on Legendary) and the beam the tier's hue until it is taken.
-- Budget: dynamic lights = the box light + one reveal flash (<= 3); bursts pooled (Fx.burst) and scaled (FX/Quality).

local Fx = require(script.Parent.Parent.FX.Fx)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Quality = require(script.Parent.Parent.FX.Quality)
local Settings = require(script.Parent.Parent.Settings)
local Kit = require(script.Parent.Parent.Boss.Kit)
local Room = require(script.Parent.Parent.Boss.Room)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Themes = require(script.Parent.BoxThemes)
local Lightning = require(script.Parent.Parent.FX.Lightning)

local BoxFX = {}

local rng = Random.new()
local GOLD, DEEP = Color3.fromRGB(255, 206, 128), Color3.fromRGB(255, 138, 52)
local WARM = Color3.fromRGB(255, 240, 214)
local MARK = Color3.fromRGB(255, 240, 200)
local WOOD = Color3.fromRGB(62, 44, 30)
local TEX = {
	shaft = "rbxassetid://80374982610574", -- soft light shaft (World/Mist)
	energy = "rbxassetid://75662060254457", -- flowing filaments, grey on black (tools/fx/vault_tex.py)
	flare = "rbxassetid://10598374841", -- round flash
	spark = "rbxassetid://124590371473978", -- thin hot line (VelocityParallel + Rotation 90)
	wisps = "rbxassetid://13013256540", -- 4x4 curling smoke
	soft = "rbxasset://textures/particles/smoke_main.dds",
	beam = "rbxassetid://102261162149236", -- box_beam3.png (tools/fx/box_tex.py, grey on black): soft across, dusty streaks
	haze = "rbxassetid://121447205943455", -- box_haze5.png (grey on black): wide soft skirt broken into big wisps
}
local BEAM_H = 90
local NEAR_FX, NEAR_MOTES = 70, 140
local HUM_ON, HUM_OFF = 24, 30
local ROOM_R = 26

local function seq(...)
	local list = {}
	for i, k in { ... } do
		list[i] = NumberSequenceKeypoint.new(k[1], k[2])
	end
	return NumberSequence.new(list)
end

-- persistent layers (cloned per box)
local EMBER = Fx.emitter({
	Texture = TEX.flare, Color = ColorSequence.new(GOLD, DEEP), LightEmission = 1, LightInfluence = 0,
	Size = seq({ 0, 0.04 }, { 0.2, 0.13 }, { 1, 0.02 }), Transparency = seq({ 0, 1 }, { 0.15, 0.15 }, { 0.75, 0.4 }, { 1, 1 }),
	Lifetime = NumberRange.new(2.5, 4.5), Speed = NumberRange.new(0.3, 1.1), SpreadAngle = Vector2.new(180, 180),
	Acceleration = Vector3.new(0, 0.45, 0), Drag = 0.5, Rate = 3,
	Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
})
local MOTE = Fx.emitter({
	Texture = TEX.flare, Color = ColorSequence.new(WARM, GOLD), LightEmission = 1, LightInfluence = 0,
	Size = seq({ 0, 0.1 }, { 0.15, 0.2 }, { 1, 0.08 }), Transparency = seq({ 0, 1 }, { 0.1, 0.25 }, { 0.8, 0.5 }, { 1, 1 }),
	Lifetime = NumberRange.new(6, 9), Speed = NumberRange.new(3, 5.5), SpreadAngle = Vector2.new(5, 5), Rate = 2.5,
	Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
})
-- the floor pool: soft blobs lying flat (VelocityPerpendicular on a tiny up speed), overlapping and slowly turning
local POOL = Fx.emitter({
	Texture = TEX.soft, Color = ColorSequence.new(GOLD), LightEmission = 1, LightInfluence = 0,
	Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
	Size = seq({ 0, 8 }, { 1, 10.5 }), Transparency = seq({ 0, 1 }, { 0.3, 0.84 }, { 0.7, 0.84 }, { 1, 1 }),
	Lifetime = NumberRange.new(5, 7), Speed = NumberRange.new(0.01, 0.02), SpreadAngle = Vector2.new(0, 0),
	Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-6, 6), Rate = 0.7,
})
-- bursts (Fx.burst pools)
local PUFF = Fx.emitter({
	Texture = TEX.wisps, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
	Color = ColorSequence.new(Color3.fromRGB(120, 104, 86), Color3.fromRGB(60, 54, 48)), LightInfluence = 0.6, LightEmission = 0.1,
	Size = seq({ 0, 0.6 }, { 1, 2.4 }), Transparency = seq({ 0, 0.65 }, { 1, 1 }),
	Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(70, 70), Drag = 2,
	Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40),
})
local STREAK = Themes.TIERS.Common.kit.streak
local UP = Themes.TIERS.Common.kit.up
-- the charged pause: motes pulled in off a sphere onto the opening
local CONVERGE = Fx.emitter({
	Texture = TEX.flare, Color = ColorSequence.new(GOLD, WARM), LightEmission = 1, LightInfluence = 0,
	Size = seq({ 0, 0.08 }, { 0.8, 0.2 }, { 1, 0 }), Transparency = seq({ 0, 1 }, { 0.2, 0.2 }, { 1, 0.4 }),
	Lifetime = NumberRange.new(0.45, 0.55), Speed = NumberRange.new(8, 9),
	Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
	ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
})
-- the beam's foot: a soft glow puffing on the lid (FaceCamera: volume from any angle) + a flat glow lying on the lid
local FOOT = Fx.emitter({ -- a soft round puff (the flare's rays read as a cartoon star twinkle on the lid)
	Texture = TEX.soft, Color = ColorSequence.new(WARM, GOLD), LightEmission = 1, LightInfluence = 0, LockedToPart = true,
	Size = seq({ 0, 1.2 }, { 1, 2.2 }), Transparency = seq({ 0, 1 }, { 0.3, 0.6 }, { 1, 1 }),
	Lifetime = NumberRange.new(0.9, 1.3), Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-20, 20), Rate = 2.5,
})
local LIDGLOW = Fx.emitter({
	Texture = TEX.soft, Color = ColorSequence.new(GOLD), LightEmission = 1, LightInfluence = 0, LockedToPart = true,
	Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
	Size = seq({ 0, 2.6 }, { 1, 3.6 }), Transparency = seq({ 0, 1 }, { 0.35, 0.7 }, { 0.7, 0.7 }, { 1, 1 }),
	Lifetime = NumberRange.new(2.5, 3.5), Speed = NumberRange.new(0.01), SpreadAngle = Vector2.new(0, 0),
	Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-10, 10), Rate = 1,
})
-- where the column meets a roof: a soft pool of its light on the ceiling's underside
local CEILGLOW = LIDGLOW:Clone()
CEILGLOW.Size = seq({ 0, 3.2 }, { 1, 4.4 })
CEILGLOW.Transparency = seq({ 0, 1 }, { 0.35, 0.62 }, { 0.7, 0.62 }, { 1, 1 })
-- the open crate's floor lit from inside (from the side the mouth read as a black hole under the beam)
local INNERGLOW = LIDGLOW:Clone()
INNERGLOW.LockedToPart = false
INNERGLOW.Size = seq({ 0, 1.6 }, { 1, 2.4 })
INNERGLOW.Lifetime = NumberRange.new(0.8, 1.2)
INNERGLOW.Transparency = seq({ 0, 1 }, { 0.3, 0.5 }, { 0.7, 0.55 }, { 1, 1 })
-- a reveal under a roof: the pool on the ceiling flares in the tier colour (the column itself stays capped)
local CEILFLASH = LIDGLOW:Clone()
CEILFLASH.Size = seq({ 0, 3 }, { 0.3, 7.5 }, { 1, 9 })
CEILFLASH.Transparency = seq({ 0, 0.15 }, { 0.4, 0.45 }, { 1, 1 })
CEILFLASH.Lifetime = NumberRange.new(0.7, 1.1)
CEILFLASH.Rate = 0
-- spin zaps: tiny gold bolts round the crate (user 2026-12-14 "little zaps while box is spinning ... gold gradients")
local ZAP_COL = Color3.fromRGB(255, 176, 64)
local ZAPKIT = Lightning.kit(ZAP_COL)
ZAPKIT.sparks.Speed = NumberRange.new(4, 10) -- a few hot specks where a zap lands, not a weld spray
ZAPKIT.sparks.Size = seq({ 0, 0.1 }, { 1, 0 })
-- light spilling up out of the mouth: short soft puffs that rise into the column
local SPILL = Fx.emitter({
	Texture = TEX.soft, Color = ColorSequence.new(WARM, GOLD), LightEmission = 1, LightInfluence = 0,
	Size = seq({ 0, 0.5 }, { 1, 1.6 }), Transparency = seq({ 0, 1 }, { 0.2, 0.65 }, { 1, 1 }),
	Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(1.5, 3), SpreadAngle = Vector2.new(12, 12), Rate = 6,
	Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-30, 30),
})
-- dust kicked flat over the floor by the shock (BoxLift's ring)
local DUSTRING = Fx.emitter({
	Texture = TEX.wisps, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
	Color = ColorSequence.new(Color3.fromRGB(96, 90, 80)), LightInfluence = 0.7, LightEmission = 0,
	Size = seq({ 0, 1.2 }, { 1, 4 }), Transparency = seq({ 0, 0.55 }, { 0.5, 0.75 }, { 1, 1 }),
	Lifetime = NumberRange.new(1.1, 2), Speed = NumberRange.new(10, 16), Drag = 3, Acceleration = Vector3.new(0, 0.6, 0),
	Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-25, 25),
	Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
	ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
})

local function host(cf: CFrame, size: Vector3?): Part
	local p = Instance.new("Part")
	p.Name = "BoxLight"
	p.Size = size or Vector3.one * 0.1
	p.Transparency = 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.CFrame = cf
	p.Parent = Fx.folder
	return p
end

local function point(part: Instance, at: Vector3): Attachment
	local a = Instance.new("Attachment")
	a.Position = at
	a.Parent = part
	return a
end

-- a sheet of light from a to b (part space), bright at the foot and gone at the tip
local function sheet(part, a, b, w0, w1, strength)
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = point(part, a), point(part, b)
	beam.Width0, beam.Width1 = w0, w1
	beam.FaceCamera = true
	beam.Segments = 12
	beam.Texture = TEX.shaft
	beam.TextureMode, beam.TextureLength, beam.TextureSpeed = Enum.TextureMode.Stretch, 1, 0
	beam.LightEmission, beam.LightInfluence = 1, 0
	beam.Color = ColorSequence.new(GOLD, DEEP)
	beam:SetAttribute("Strength", strength)
	beam.Parent = part
	return beam
end

local function fade(beam: Beam, k: number)
	local s = math.clamp((beam:GetAttribute("Strength") or 0.3) * k, 0, 1)
	beam.Transparency = seq({ 0, 1 - s }, { 0.25, 1 - s * 0.55 }, { 0.6, 1 - s * 0.18 }, { 1, 1 })
end

-- one layer of the tall beam. The box beam scrolls UP on purpose (user 2026-12-14: "needs to be dynamic, depth, layered
-- and animated"): speed > 0 = Wrap every `length` studs; 0 = Stretch + still (window shafts stay still, lessons V34)
local function column(part, a0, a1, w0, w1, texture, z, brightness, length, speed)
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1 = a0, a1
	b.Width0, b.Width1 = w0, w1
	b.FaceCamera, b.Segments = true, 24 -- the alpha keys sit 3-4 % apart at the foot: 10 segments smeared them
	b.LightEmission, b.LightInfluence = 1, 0
	b.Texture = texture
	if speed and speed ~= 0 then
		b.TextureMode, b.TextureLength, b.TextureSpeed = Enum.TextureMode.Wrap, length, speed
	else
		b.TextureMode, b.TextureLength, b.TextureSpeed = Enum.TextureMode.Stretch, 1, 0
	end
	b.ZOffset = z
	b.Brightness = brightness
	b:SetAttribute("W0", w0)
	b:SetAttribute("W1", w1)
	b.Parent = part
	return b
end

-- the column's alpha up its length for strength s, by shape: "free" (open sky: strongest low, gone at the top), "cap"
-- (under a roof: holds up to the ceiling, fades out over its last quarter into the ceiling pool, never a hard cut),
-- "sky" (the beacon carrying on above that roof: fades IN off the roof, gone at the top)
-- `foot` (0..0.2): a wide layer fades IN over that share of its length (seen from above, a FaceCamera plane tilts and
-- its full-width foot showed as a hard cut over the lid, review 2026-12-14)
local function columnAlpha(s: number, shape: string?, foot: number?)
	local function a(v)
		return math.clamp(1 - v, 0, 1)
	end
	if foot and foot > 0 and shape ~= "skyWide" then
		local f = foot
		if shape == "cap" then
			return seq({ 0, 1 }, { f, a(s) }, { math.max(0.45, f + 0.05), a(s * 0.85) }, { 0.75, a(s * 0.5) }, { 1, 1 })
		elseif shape == "sky" then
			return seq({ 0, 1 }, { f, a(s) }, { math.max(0.25, f + 0.05), a(s * 0.85) }, { 0.6, a(s * 0.32) }, { 1, 1 })
		end
		return seq({ 0, 1 }, { f, a(s) }, { math.max(0.22, f + 0.05), a(s * 0.9) }, { 0.6, a(s * 0.35) }, { 1, 1 })
	end
	if shape == "cap" then
		return seq({ 0, a(s * 0.8) }, { 0.05, a(s) }, { 0.45, a(s * 0.85) }, { 0.75, a(s * 0.5) }, { 1, 1 })
	elseif shape == "skyWide" then -- wide layers grow out of the roof's peak (a full-width foot floated over it, flat-cut)
		return seq({ 0, 1 }, { 0.05, a(s * 0.9) }, { 0.3, a(s * 0.8) }, { 0.6, a(s * 0.3) }, { 1, 1 }) -- 0.12 floated ~10 studs over the peak
	elseif shape == "sky" then
		return seq({ 0, a(s * 0.55) }, { 0.04, a(s) }, { 0.25, a(s * 0.85) }, { 0.6, a(s * 0.32) }, { 1, 1 })
	end
	return seq({ 0, a(s * 0.8) }, { 0.03, a(s) }, { 0.22, a(s * 0.9) }, { 0.6, a(s * 0.35) }, { 1, 1 })
end

-- the first solid surface straight up from `from` within `reach` studs (skips glass-clear + non-colliding bits), or nil
local function ceilingAbove(from: Vector3, reach: number, skip: { Instance }): RaycastResult?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = skip
	local origin, left = from, reach
	for _ = 1, 6 do
		local hit = workspace:Raycast(origin, Vector3.new(0, left, 0), params)
		if not hit then
			return nil
		end
		local part = hit.Instance
		if part:IsA("BasePart") and part.Transparency < 0.6 and part.CanCollide then
			return hit
		end
		params:AddToFilter(part)
		left -= hit.Position.Y - origin.Y
		origin = hit.Position
	end
	return nil
end

local function emit(template, parent)
	local e = template:Clone()
	e.Parent = parent
	e.Enabled = true
	return e
end

-- a camera shake that dies off over `time` (FirstPerson.kick: degrees, Settings Shake applied there)
local function quake(amp: number, time: number)
	FirstPerson.kick(-amp * 1.1, rng:NextNumber(-0.6, 0.6) * amp, rng:NextNumber(-1, 1) * amp)
	local nextAt = 0.05
	Kit.timeline(time, function(u, t)
		if t >= nextAt then
			nextAt = t + 0.045
			local a = amp * 0.45 * (1 - u) ^ 2
			FirstPerson.kick(rng:NextNumber(-a, a), rng:NextNumber(-a, a) * 0.8, rng:NextNumber(-a, a) * 0.6)
		end
	end)
end

-- light trails weaving up round `at` (the revealed gun), then letting go; climb = a spiral up the beam instead
local function trails(cf: CFrame, at: Vector3, n: number, col: Color3, climb: boolean)
	for k = 0, n - 1 do
		local p = host(CFrame.new(at))
		local a0, a1 = point(p, Vector3.new(0, 0.07, 0)), point(p, Vector3.new(0, -0.07, 0))
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a0, a1
		trail.Lifetime = climb and 0.6 or 0.45
		trail.LightEmission, trail.LightInfluence = 1, 0
		trail.FaceCamera = true
		trail.Color = ColorSequence.new(WARM:Lerp(col, 0.5), col)
		trail.Transparency = seq({ 0, 0.1 }, { 0.5, 0.5 }, { 1, 1 })
		trail.WidthScale = seq({ 0, 1 }, { 1, 0 })
		trail.Parent = p
		local time = climb and 1.3 or 1.5
		local phase = k * math.pi * 2 / n
		Kit.timeline(time, function(t)
			local turn = t * (climb and 9 or 13) + phase
			local pos
			if climb then
				local r = 1.1 * (1 - t * 0.5)
				pos = at + Vector3.new(math.cos(turn) * r, -0.6 + 22 * t * t, math.sin(turn) * r)
			else
				local r = 1.15 * (1 - t * 0.35)
				pos = at + cf:VectorToWorldSpace(Vector3.new(math.cos(turn) * r * 1.4, -1.1 + 2.8 * t, math.sin(turn) * 0.2))
			end
			p.CFrame = CFrame.new(pos)
		end, function()
			task.delay(0.7, p.Destroy, p)
		end)
	end
end

-- The live box. cf = spot (front -Z, at the floor), long / deep = its size, top = height of the opening,
-- light = the crate's PointLight, marks = the "?" TextLabels (each in its SurfaceGui), lid = height of the shut lid's top
-- surface (the beam stands ON it, never through the crate: user 2026-12-14 "penetrates box").
function BoxFX.new(cf: CFrame, long: number, deep: number, top: number, light: PointLight?, marks: { TextLabel }?, lid: number?)
	lid = math.max(lid or top, top)
	local part = host(cf)
	local fx = {
		openK = 0, target = 0, flash = 0, k = 0, charge = 0, erupt = 0, eruptFade = 1, dip = 0, surge = 0, zap = 0, spinning = false,
		col = GOLD, colNow = GOLD, hold = 0, holdCol = GOLD, gateAt = 0, near = false, dist = 999, tint = 0,
	}
	local own = { part } -- destroyed with the box
	local x, z = long / 2 - 0.35, deep / 2 - 0.15
	local idle, out = {}, {}
	-- light leaking flat out of the lid seam, front and back, and up past the corners
	for i = -2, 2 do
		for _, side in { -1, 1 } do
			table.insert(idle, sheet(part, Vector3.new(i * x / 2.4, top - 0.12, z * side), Vector3.new(i * x / 2, top + 0.35 + (i % 2) * 0.25, (z + 1.1) * side), 0.5, 1.2, 0.3))
		end
	end
	-- open: sheets standing on the edge of the opening, leaning outward like light through a trapdoor
	for i = -3, 3 do
		local k = i / 3
		table.insert(out, sheet(part, Vector3.new(k * x, top - 0.3, z * 0.8), Vector3.new(k * (x + 1.6), top + 5.2, z + 1.7), 0.8, 2.6, 0.38))
		table.insert(out, sheet(part, Vector3.new(k * x, top - 0.3, -z * 0.8), Vector3.new(k * (x + 1.6), top + 4.6, -z - 1.7), 0.8, 2.6, 0.38))
	end
	for _, side in { -1, 1 } do
		table.insert(out, sheet(part, Vector3.new(x * side, top - 0.3, 0), Vector3.new((x + 2.2) * side, top + 5, 0), 1.4, 3, 0.4))
	end
	-- the beam comes OUT of the box (user 2026-12-14: "penetrates box", then "needs to collide into it ... without the
	-- gaps"): its foot sits just inside the shut lid (the lid hides the inch below) and drops into the mouth as the lid
	-- opens (step). Layers fade into each other from the core out (user: "too square ... needs more depth, layers"):
	-- core (thin, hot, shimmering) -> inner glow -> body (wide, faint, rising 0.45) -> haze (widest, faintest, slow
	-- 0.15), every layer soft-edged (box_beam / box_haze) and tapering up; a flare at the foot spreads the light where
	-- it leaves the box; motes, spill puffs and a flat lid glow at the mouth hide the join.
	local closedY, openY = lid - 0.12, top - 0.35
	-- under a roof (the Blackwell gazebo) the column stops at the ceiling in a soft light pool on its underside and a
	-- fainter beacon carries on from the roof top; ray once per spot (a relocation builds a new BoxFX)
	local players = {}
	for _, pl in game:GetService("Players"):GetPlayers() do
		if pl.Character then
			table.insert(players, pl.Character)
		end
	end
	local ceil = ceilingAbove(cf * Vector3.new(0, lid + 0.3, 0), 40, { Fx.folder, table.unpack(players) })
	local ceilY = ceil and ceil.Position.Y - cf.Y
	local roofY
	if ceil then
		local skip = { Fx.folder, table.unpack(players) }
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = skip
		local from = cf * Vector3.new(0, ceilY + 40, 0)
		local down = workspace:Raycast(from, Vector3.new(0, -40.5, 0), params)
		roofY = (down and down.Position.Y or from.Y - 40) - cf.Y
	end
	local shape = ceil and "cap" or "free"
	local base = point(part, Vector3.new(0, closedY, 0))
	local tip = point(part, Vector3.new(0, ceil and ceilY - 0.15 or lid + BEAM_H, 0))
	local flareTip = point(part, Vector3.new(0, closedY + math.min(7, ceil and (ceilY - closedY) * 0.7 or 7), 0))
	local beams = {
		-- ZOffset only a hair (studs toward the camera: 1+ drew the column over the lid's front face)
		-- the core tiles every 8 studs (Stretched over 80 studs its streaks became dark gaps tens of studs long)
		core = column(part, base, tip, 0.4, 0.2, TEX.beam, 0.04, 2.2, 8, 0.12),
		glow = column(part, base, tip, 1.2, 0.55, TEX.beam, 0.03, 2, 12, 0.2),
		-- under a roof the wide layers taper less (a 6 -> 2.5 cone in a 6-stud gap read as a lampshade)
		body = column(part, base, tip, ceil and 2.4 or 2.8, ceil and 1.6 or 1.2, TEX.haze, 0.02, 1.8, 16, 0.45),
		halo = column(part, base, tip, ceil and 3.2 or 5, ceil and 3 or 2.5, TEX.haze, 0, 1.5, 26, 0.15),
		flare = column(part, base, flareTip, 2.6, 0.5, TEX.beam, 0.01, 2),
	}
	local STRENGTH = { core = 0.95, glow = 0.62, body = 0.42, halo = 0.24, flare = 0.6, skyCore = 0.9, skyBody = 0.42, skyHalo = 0.24 }
	local shapes = {}
	local feetIn = {} -- wide layers fade in over their first ~0.7 stud
	do
		local len = (ceil and ceilY - 0.15 or lid + BEAM_H) - closedY
		feetIn.body = math.clamp(0.7 / len, 0.005, 0.15)
		feetIn.halo = math.clamp(1 / len, 0.005, 0.18)
	end
	local ceilGlow, ceilAt
	if ceil then
		-- the pool on the ceiling's underside (a flat glow, like the lid's) + the beacon above the roof
		local at = point(part, Vector3.new(0, ceilY - 0.12, 0))
		ceilAt = at
		ceilGlow = emit(CEILGLOW, at)
		local skyBase, skyTip = point(part, Vector3.new(0, roofY + 0.1, 0)), point(part, Vector3.new(0, lid + BEAM_H, 0))
		beams.skyCore = column(part, skyBase, skyTip, 0.35, 0.2, TEX.beam, 0.04, 2.2, 8, 0.12)
		beams.skyBody = column(part, skyBase, skyTip, 1.6, 0.7, TEX.haze, 0.02, 1.8, 16, 0.45)
		beams.skyHalo = column(part, skyBase, skyTip, 3, 1.2, TEX.haze, 0, 1.5, 26, 0.15)
		shapes.skyCore, shapes.skyBody, shapes.skyHalo = "sky", "skyWide", "skyWide"
	end
	local foot = point(part, Vector3.new(0, closedY + 0.2, 0))
	local lidAt = point(part, Vector3.new(0, lid + 0.08, 0))
	local feet = { emit(FOOT, foot), emit(LIDGLOW, lidAt), emit(SPILL, foot), ceilGlow }
	local innerGlow
	do
		local params = RaycastParams.new()
		params.FilterDescendantsInstances = { Fx.folder, table.unpack(players) }
		local from = cf * Vector3.new(0, top - 0.1, 0)
		local hit = workspace:Raycast(from, -cf.UpVector * math.max(top, 1), params)
		local y = hit and (cf:PointToObjectSpace(hit.Position).Y + 0.06) or top * 0.45
		innerGlow = emit(INNERGLOW, point(part, Vector3.new(0, y, 0)))
		innerGlow.Enabled = false
	end
	-- ambient emitters
	local emberBox = host(cf * CFrame.new(0, top + 0.2, 0), Vector3.new(long + 0.8, 0.8, deep + 0.8))
	local moteBox = host(cf * CFrame.new(0, lid + 0.3, 0), Vector3.new(1.1, 0.3, 1.1))
	table.insert(own, emberBox)
	table.insert(own, moteBox)
	local embers, motes = emit(EMBER, emberBox), emit(MOTE, moteBox)
	local pools = {}
	for _, side in { -1, 1 } do
		local a = point(part, Vector3.new(side * 2.2, 0.14, 0))
		table.insert(pools, emit(POOL, a))
	end
	local centre = point(part, Vector3.new(0, top, 0))
	local ends = { point(part, Vector3.new(x * 0.6, top, 0)), point(part, Vector3.new(-x * 0.6, top, 0)) }
	local seamAt = {}
	for _, side in { -1, 1 } do
		table.insert(seamAt, point(part, Vector3.new(0, top - 0.1, z * side)))
	end

	local hum
	local room -- Boss/Room handle while the box is open
	local converge
	local offer -- { model, th, hl, host, motes, orbit = { parts } }
	local shakeAt = 0

	local function world(v: Vector3): Vector3
		return cf * v
	end
	local function particlesOn(): boolean
		return Settings.get("Particles") ~= false
	end

	-- the lamps round the box (only while open, and only when near): dim, tint, flicker on swaps, surge on a reveal
	local rs = { dim = 1, surge = 0, tintK = 0, dip = 0 }
	local function grabRoom()
		if room or fx.dist > 120 then
			return
		end
		room = Room.grab(cf.Position, ROOM_R)
		Room.drive(room, function(s)
			local near = math.clamp(1 - s.d / ROOM_R, 0, 1)
			local flick = 1 - rs.dip * near * (0.55 + 0.45 * math.sin(s.seed + os.clock() * 37))
			s.light.Brightness = s.base * rs.dim * flick * (1 + rs.surge)
			s.light.Color = s.color:Lerp(fx.colNow, math.clamp(rs.tintK, 0, 1))
		end)
	end
	local function dropRoom()
		if room then
			Room.release(room)
			room = nil
		end
	end

	function fx.open(on: boolean)
		fx.target = on and 1 or 0
		fx.charging, fx.charge = nil, 0
		if converge then
			converge.Enabled = false
		end
		fx.spinning = on
		if on then
			fx.k, fx.charge, fx.erupt, fx.surge = 0, 0, 0, 0
			fx.col, fx.hold = GOLD, 0
			grabRoom()
			fx.flash = math.max(fx.flash, 0.6)
		else
			fx.k = 0
			fx.endOffer()
		end
	end

	-- the lid snaps open: light bursts out, dust off the seams, sparks out, motes shoot up the beam
	function fx.kick()
		fx.flash = 1.3
		fx.dip = 0
		Sfx.play("BoxKick", world(Vector3.new(0, top, 0)))
		if fx.dist > NEAR_MOTES then
			return
		end
		local up = cf.UpVector
		for _, a in seamAt do
			Fx.burst(PUFF, a.WorldPosition, up, 4)
		end
		for _, a in ends do
			Fx.burst(STREAK, a.WorldPosition, up, 6)
		end
		Fx.burst(UP, centre.WorldPosition, up, 6)
	end

	-- the build's intensity 0..1 (k = w^1.6 over the roll)
	function fx.build(k: number)
		fx.k = math.clamp(k, 0, 1)
	end

	-- a model swap: the light stutters, a couple of sparks
	function fx.tick()
		fx.dip = 1
		fx.flash = math.max(fx.flash, 0.3 + 0.35 * fx.k)
		if fx.dist < NEAR_FX then
			Fx.burst(STREAK, ends[rng:NextInteger(1, 2)].WorldPosition, cf.UpVector, 2 + math.floor(3 * fx.k))
		end
	end

	-- the charged pause before a rarer gun shows: u 0..1 over `time`, the tier's room dim, the build sound, a tremble
	function fx.windup(key: string, mine: boolean, time: number)
		local th = Themes.of(key)
		local me = { th = th, mine = mine }
		fx.charging = me
		if th.charge then
			local s = Kit.sound(th.charge, centre, 110, 10)
			if s then
				-- the swell peaks ~2.2 s in: start late enough that it lands on the reveal
				s.TimePosition = math.max(0, 2.2 - time)
			end
		end
		if fx.dist < NEAR_MOTES and time >= 0.3 then
			if not converge then
				local ball = host(cf * CFrame.new(0, top + 0.4, 0), Vector3.new(9, 9, 9))
				table.insert(own, ball)
				converge = emit(CONVERGE, ball)
			end
			converge.Rate = 70 * Quality.scale()
			converge.Enabled = particlesOn() or th.rank >= 4
		end
		Kit.timeline(time, function(u)
			if fx.charging == me then
				fx.charge = u ^ 1.3
			end
		end)
	end

	-- the climax: the final gun's rarity picks the tier (BoxThemes). at = the gun's centre; mine = I rolled it
	function fx.reveal(at: Vector3, key: string, mine: boolean)
		local th = Themes.of(key)
		fx.spinning = false
		fx.charging = nil
		fx.charge = 0
		if converge then
			converge.Enabled = false
		end
		fx.th = th
		fx.col = th.col
		fx.flash = th.flash
		fx.erupt = th.erupt
		fx.eruptFade = th.eruptFade
		fx.hold = th.hold
		fx.holdCol = th.col
		fx.colNow = th.col:Lerp(WARM, 0.2) -- the hit flashes the full hue, then settles to the held share
		for _, name in th.sounds do
			Kit.sound(name, at, nil, 10)
		end
		-- shake: heavy for the buyer, light for anyone near (Settings Shake scales both)
		if th.shake then
			if mine then
				quake(th.shake.me, th.shake.meTime)
			elseif fx.dist < th.shake.reach then
				quake(th.shake.near * Kit.felt(cf.Position, th.shake.reach) ^ 0.5, 0.5)
			end
		end
		if mine and th.fov then
			Kit.fov(th.fov, 0.75, 0.1)
		end
		if mine and th.grade then
			Kit.grade(0.7, Color3.new(1, 1, 1):Lerp(th.col, 0.35), 0.12, 0.15, 2, 0.04)
		end
		if th.room then
			fx.surge = th.room.surge
			fx.surgePeak = th.room.surge
			fx.surgeTime = th.room.time
			fx.surgeTint = th.room.tint
			fx.surgeKeep = th.room.keep or 0
		end
		if fx.dist > 160 then
			return -- the beam's surge (step) still shows from across the map
		end
		local up = cf.UpVector
		Kit.flash(at, th.col:Lerp(WARM, 0.3), th.light[1], 18, th.light[2])
		if ceilAt and th.rank >= 2 then
			local e = CEILFLASH:Clone()
			e.Color = ColorSequence.new(WARM:Lerp(th.col, 0.45), th.col)
			e.Parent = ceilAt
			e:Emit(th.rank - 1)
			task.delay(1.5, e.Destroy, e)
		end
		local q = th.kit
		Fx.burst(q.pop, at, up, th.pop)
		for _, a in ends do
			Fx.burst(q.streak, a.WorldPosition, up, math.ceil(th.streaks / 2))
		end
		Fx.burst(q.up, centre.WorldPosition, up, th.up)
		trails(cf, at, th.ribbons, th.col, false)
		if th.climb then
			trails(cf, centre.WorldPosition, th.climb, th.col, true)
		end
		local ground = cf.Position + up * 0.05
		if th.ring then
			for i = 1, th.ring.n do
				task.delay((i - 1) * 0.16, function()
					Kit.floorRing(ground, 1.5, th.ring.r1 * (1 - 0.25 * (i - 1)), th.ring.time, th.col, 0.85, 2.2)
				end)
			end
		end
		if th.air then
			Kit.airRing(at, 0.8, th.air.r1, th.air.time, th.col:Lerp(WARM, 0.25), 0.6)
		end
		if th.dust and particlesOn() then
			local d = Kit.host(cf * CFrame.new(0, 0.3, 0), 3, Vector3.new(long + 1, 0.4, deep + 1))
			local e = DUSTRING:Clone()
			e.Parent = d
			e:Emit(math.max(1, math.floor(th.dust * Quality.scale())))
		end
		if th.sparks then
			-- speed 20, mostly up: at 34 they skidded 15+ studs over the floor and through the buyer's view as long white sticks
			Kit.sparks(centre.WorldPosition, math.max(3, math.floor(th.sparks * Quality.scale())), up, 20, 0.6, WARM)
		end
		if th.chunks then
			Kit.chunks(centre.WorldPosition, th.chunks, 0.8, WOOD, Enum.Material.Wood, up, 0.55)
		end
	end

	-- the gun on offer keeps the tier's glow until it is taken / sinks back
	function fx.offer(model: Model?, key: string)
		fx.endOffer()
		local th = Themes.of(key)
		if not (model and th.glow) then
			return
		end
		local o = { model = model, th = th, orbit = {} }
		local hl = Instance.new("Highlight")
		hl.Adornee = model
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.FillColor, hl.OutlineColor = th.col, th.col:Lerp(WARM, 0.3)
		hl.FillTransparency, hl.OutlineTransparency = th.glow.fill, th.glow.outline
		hl.Parent = Fx.highlights -- never workspace / a Model (lessons V31)
		o.hl = hl
		local boxCf, size = model:GetBoundingBox()
		o.host = host(boxCf, size)
		o.motes = th.kit.mote:Clone()
		o.motes.Rate = th.glow.motes * Quality.scale()
		o.motes.Enabled = particlesOn() or th.rank >= 4
		o.motes.Parent = o.host
		for i = 1, th.orbit or 0 do
			local p = host(boxCf)
			local a0, a1 = point(p, Vector3.new(0, 0.06, 0)), point(p, Vector3.new(0, -0.06, 0))
			local trail = Instance.new("Trail")
			trail.Attachment0, trail.Attachment1 = a0, a1
			trail.Lifetime, trail.FaceCamera = 0.5, true
			trail.LightEmission, trail.LightInfluence = 1, 0
			trail.Color = ColorSequence.new(WARM:Lerp(th.col, 0.5), th.col)
			trail.Transparency = seq({ 0, 0.15 }, { 0.6, 0.6 }, { 1, 1 })
			trail.WidthScale = seq({ 0, 1 }, { 1, 0 })
			trail.Parent = p
			table.insert(o.orbit, { part = p, phase = i * math.pi })
		end
		offer = o
	end

	function fx.endOffer()
		if offer then
			offer.hl:Destroy()
			offer.host:Destroy()
			for _, o in offer.orbit do
				task.delay(0.5, o.part.Destroy, o.part)
			end
			offer = nil
		end
		fx.hold = 0
		fx.col = GOLD
	end

	-- the crow (and the box leaving): a dark burst of sparks + dust
	function fx.burst()
		fx.spinning = false
		fx.charging, fx.charge = nil, 0
		Fx.burst(STREAK, centre.WorldPosition, cf.UpVector, 20)
		Fx.burst(PUFF, centre.WorldPosition, cf.UpVector, 8)
		fx.flash = 1.4
	end

	local lastCol
	-- spin zaps: Poisson-timed tiny gold bolts from the rim / corners to a nearby spot on the crate (rarely a short hop into
	-- the air), sparse early and busy toward the reveal (more through a charged pause); <= 3 alive, culled past NEAR_FX
	local zapStep
	local nextZap, zapSoundAt = 0, 0
	local function rimPoint(): Vector3
		local r = rng:NextNumber()
		if r < 0.3 then -- a corner
			return Vector3.new((rng:NextNumber() < 0.5 and -1 or 1) * x, top, (rng:NextNumber() < 0.5 and -1 or 1) * z)
		elseif r < 0.75 then -- along the long rims
			return Vector3.new(rng:NextNumber(-x, x), top, (rng:NextNumber() < 0.5 and -1 or 1) * z)
		end
		return Vector3.new((rng:NextNumber() < 0.5 and -1 or 1) * x, top, rng:NextNumber(-z, z))
	end
	-- a zap hugs the crate (lead review 2026-12-14: the Lightning.bolt version read as a wide flat white ribbon ~8 studs
	-- long): 1.5-4 studs from a rim / corner to another point on the box or just off it, rarely a short hop into the air
	local function boxPoint(): Vector3
		if rng:NextNumber() < 0.5 then
			return rimPoint()
		end
		local side = rng:NextNumber() < 0.5 and -1 or 1
		-- a face a hair OUTSIDE the crate (x / z are inset: z + 0.08 put half the zaps inside the front wall, unseen)
		if rng:NextNumber() < 0.7 then -- a long face
			return Vector3.new(rng:NextNumber(-x, x), rng:NextNumber(0.3, 0.8) * top, (deep / 2 + 0.06) * side)
		end
		return Vector3.new((long / 2 + 0.06) * side, rng:NextNumber(0.3, 0.8) * top, rng:NextNumber(-z, z))
	end
	local function zapTarget(from: Vector3): Vector3
		if rng:NextNumber() < 0.85 then
			for _ = 1, 8 do
				local b = boxPoint()
				local d = (b - from).Magnitude
				if d >= 1.5 and d <= 4 then
					return b
				end
			end
		end
		local out = Vector3.new(from.X, 0, from.Z)
		out = (out.Magnitude > 0.1 and out.Unit or Vector3.xAxis) + Vector3.new(rng:NextNumber(-0.5, 0.5), rng:NextNumber(0.1, 0.7), rng:NextNumber(-0.5, 0.5))
		return from + out.Unit * rng:NextNumber(1.5, 2.5)
	end
	-- 3 pooled bolts on the crate's host part: a white 0.035 hairline inside a solid gold 0.14 core + a soft 0.4 amber
	-- glow copy at alpha 0.8 (0.11 / 0.3 at 0.4 almost vanished at 9 studs), 9 short segments with sharp alternating
	-- kinks, 1-2 tiny forks; re-formed every ~35 ms through its 0.08-0.15 s life, thinning out
	local ZAP_N, FORK_N = 9, 3
	local ZAP_HOT, ZAP_CORE, ZAP_GLOW = Color3.fromRGB(255, 246, 222), Color3.fromRGB(255, 190, 80), ZAP_COL
	local function zapBeam(a0, a1, w, color, alpha, z, soft)
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = a0, a1
		b.Width0, b.Width1 = w, w
		b.FaceCamera, b.Segments = true, 1
		b.LightEmission, b.LightInfluence = 1, 0
		-- solid core strokes (the soft texture's bright band is a third of the width: a 0.11 core drew ~2 px, gone on the
		-- brass bands); only the glow copy is soft
		b.Texture, b.TextureMode = soft and TEX.beam or "", Enum.TextureMode.Stretch
		b.Color = ColorSequence.new(color)
		b.Transparency = NumberSequence.new(alpha)
		b.Brightness, b.ZOffset = 2, z
		b.Enabled = false
		b.Parent = part
		b:SetAttribute("W", w)
		b:SetAttribute("A", alpha)
		return b
	end
	local zaps = {}
	for k = 1, 3 do
		local z = { atts = {}, core = {}, hot = {}, glow = {}, forks = {}, on = false }
		for n = 0, ZAP_N do
			z.atts[n] = point(part, Vector3.zero)
		end
		for n = 1, ZAP_N do
			z.hot[n] = zapBeam(z.atts[n - 1], z.atts[n], 0.035, ZAP_HOT, 0, 0.03) -- white only at the very centre
			z.core[n] = zapBeam(z.atts[n - 1], z.atts[n], 0.14, ZAP_CORE, 0.1, 0.02)
			z.glow[n] = zapBeam(z.atts[n - 1], z.atts[n], 0.4, ZAP_GLOW, 0.2, 0, true) -- 0.6 = gone at 9 studs
		end
		for f = 1, 2 do
			local fk = { atts = {}, beams = {} }
			for n = 0, FORK_N do
				fk.atts[n] = point(part, Vector3.zero)
			end
			for n = 1, FORK_N do
				fk.beams[n] = zapBeam(fk.atts[n - 1], fk.atts[n], 0.06 * (1 - (n - 1) / FORK_N * 0.6), ZAP_CORE:Lerp(ZAP_GLOW, 0.35), 0.1, 0.01)
			end
			z.forks[f] = fk
		end
		zaps[k] = z
	end
	-- a jagged path a -> b in part space: sharp zigzag (alternating side) + a little wander out of plane, ends pinned
	local function jag(a: Vector3, b: Vector3, n: number, amp: number): { Vector3 }
		local d = b - a
		local along = d.Unit
		local p1 = along:Cross(math.abs(along.Y) < 0.9 and Vector3.yAxis or Vector3.xAxis).Unit
		local p2 = along:Cross(p1)
		local pts = {}
		local sign = rng:NextNumber() < 0.5 and -1 or 1
		for i = 0, n do
			local t = i / n
			local off = Vector3.zero
			if i > 0 and i < n then
				sign = -sign
				off = p1 * sign * rng:NextNumber(0.45, 1) * amp + p2 * rng:NextNumber(-0.5, 0.5) * amp
			end
			pts[i] = a + d * t + off
		end
		return pts
	end
	local function zapForm(z, now: number)
		z.formed = now
		local u = (now - z.t0) / z.life
		local fade = 1 - u * u
		local len = (z.b - z.a).Magnitude
		local pts = jag(z.a, z.b, ZAP_N, math.clamp(len * 0.07, 0.1, 0.28))
		for n = 0, ZAP_N do
			z.atts[n].Position = pts[n]
		end
		local flash = rng:NextNumber(0.75, 1.15)
		for n = 1, ZAP_N do
			local c, g, h = z.core[n], z.glow[n], z.hot[n]
			c.Width0, c.Width1 = 0.14 * fade * flash, 0.14 * fade * flash
			h.Width0, h.Width1 = 0.035 * fade * flash, 0.035 * fade * flash
			g.Width0, g.Width1 = 0.4 * fade, 0.4 * fade
			c.Enabled, g.Enabled, h.Enabled = true, true, true
		end
		for f, fk in z.forks do
			local on = f <= z.nForks and rng:NextNumber() < 0.8
			if on then
				local from = pts[rng:NextInteger(2, ZAP_N - 2)]
				local dir = ((z.b - z.a).Unit * rng:NextNumber(0.2, 0.8) + rng:NextUnitVector()).Unit
				local fp = jag(from, from + dir * rng:NextNumber(0.4, 0.9), FORK_N, 0.1)
				for n = 0, FORK_N do
					fk.atts[n].Position = fp[n]
				end
			end
			for _, b in fk.beams do
				b.Enabled = on
			end
		end
	end
	local function zapOff(z)
		z.on = false
		for n = 1, ZAP_N do
			z.core[n].Enabled, z.glow[n].Enabled, z.hot[n].Enabled = false, false, false
		end
		for _, fk in z.forks do
			for _, b in fk.beams do
				b.Enabled = false
			end
		end
	end
	zapStep = function(now: number)
		for _, z in zaps do -- live bolts first: re-form, fade, retire
			if z.on then
				if now - z.t0 >= z.life then
					zapOff(z)
				elseif now - z.formed >= 0.035 then
					zapForm(z, now)
				end
			end
		end
		if not fx.spinning or fx.openK < 0.2 or fx.dist > NEAR_FX or not particlesOn() then
			nextZap = now + 0.1
			return
		end
		if now < nextZap then
			return
		end
		local rate = (2.5 + 14 * fx.k ^ 1.2 + 9 * fx.charge) * math.max(Quality.scale(), 0.4) -- zaps per second: ~3 -> ~16
		nextZap = now - math.log(1 - rng:NextNumber() * 0.999) / rate
		local slot
		for _, z in zaps do
			if not z.on then
				slot = z
				break
			end
		end
		if not slot then
			return -- <= 3 alive
		end
		local a = rimPoint()
		local b = zapTarget(a)
		local len = (b - a).Magnitude
		if len < 1.5 then
			b = a + (len > 0.01 and (b - a).Unit or Vector3.yAxis) * 1.5
		elseif len > 4 then
			b = a + (b - a).Unit * 4
		end
		slot.on, slot.a, slot.b, slot.t0 = true, a, b, now
		slot.life = rng:NextNumber(0.08, 0.15)
		slot.nForks = rng:NextInteger(1, 2)
		zapForm(slot, now)
		local wa, wb = world(a), world(b)
		Fx.burst(ZAPKIT.sparks, wb, (wb - wa).Unit, rng:NextInteger(2, 3))
		fx.zap = math.max(fx.zap, rng:NextNumber(0.6, 1))
		if now - zapSoundAt > 0.14 then
			zapSoundAt = now
			Sfx.play("BoxZap", wa)
		end
	end

	function fx.step(now: number, dt: number)
		local cam = workspace.CurrentCamera
		fx.dist = cam and (cam.CFrame.Position - cf.Position).Magnitude or 999
		fx.openK += (fx.target - fx.openK) * (1 - math.exp(-5 * dt))
		fx.flash *= math.exp(-4.5 * dt)
		fx.dip *= math.exp(-16 * dt)
		fx.zap *= math.exp(-22 * dt)
		zapStep(now)
		fx.erupt *= math.exp(-fx.eruptFade * dt)
		if fx.target == 0 then
			fx.k *= math.exp(-3 * dt)
		end
		-- the beam's hue: the tier's colour on a reveal, held (share fx.hold) while the gun is on offer, else gold
		local want = fx.hold > 0 and GOLD:Lerp(fx.holdCol, fx.hold) or GOLD
		fx.colNow = fx.colNow:Lerp(want, 1 - math.exp(-(fx.erupt > 0.3 and 1.2 or 3) * dt))
		local col = fx.colNow
		local k, charge, open = fx.k, fx.charge, fx.openK
		local pulse = 0.5 + 0.5 * math.sin(now * 2.4) -- ~2.6 s breath
		local shimmer = 1 + 0.12 * math.sin(now * 17.3) * math.sin(now * 6.1 + 1.3)

		-- beam
		local s = (0.78 + 0.16 * pulse) * (1 + 0.55 * k * open) * (1 - 0.6 * charge) + 0.45 * fx.flash + 0.5 * math.min(fx.erupt, 1.5)
		local wide = (0.92 + 0.12 * pulse + 0.3 * k * open) * (1 - 0.45 * charge) + 1.1 * fx.erupt
		if col ~= lastCol then
			lastCol = col
			-- warm white core -> saturated body -> deeper haze (one hue family; a pale body burns white under additive)
			beams.core.Color = ColorSequence.new(WARM:Lerp(col, 0.25))
			beams.glow.Color = ColorSequence.new(WARM:Lerp(col, 0.6))
			beams.body.Color = ColorSequence.new(col:Lerp(DEEP, 0.45))
			beams.halo.Color = ColorSequence.new(col:Lerp(DEEP, 0.7))
			beams.flare.Color = ColorSequence.new(WARM:Lerp(col, 0.5), col:Lerp(DEEP, 0.4))
			if beams.skyCore then
				beams.skyCore.Color, beams.skyBody.Color = beams.core.Color, beams.body.Color
				beams.skyHalo.Color = ColorSequence.new(col:Lerp(DEEP, 0.3)) -- DEEP at low alpha on a blue sky went brown
			end
			for _, b in out do
				b.Color = ColorSequence.new(col, DEEP:Lerp(col, fx.hold))
			end
		end
		-- the foot drops into the mouth as the lid opens (and back as it shuts)
		local footY = closedY + (openY - closedY) * math.clamp(open * 1.6, 0, 1)
		base.Position = Vector3.new(0, footY, 0)
		flareTip.Position = Vector3.new(0, footY + (ceil and math.min(7, (ceilY - footY) * 0.7) or 7), 0)
		foot.Position = Vector3.new(0, footY + 0.2, 0)
		lidAt.Position = Vector3.new(0, footY + 0.2, 0)
		-- far away the wide layers carry the beam (at 60 studs in fog it was a grey hairline): 30 -> 90 studs ramps
		-- their strength to 2.5x and width to 2.2x (the core doubles its width)
		local far = math.clamp((fx.dist - 30) / 60, 0, 1)
		for name, b in beams do
			local wideLayer = name == "body" or name == "halo" or name == "skyBody" or name == "skyHalo"
			local v = s * STRENGTH[name] * (name == "core" and shimmer or 1) * (wideLayer and (1 + 1.5 * far) or 1)
			b.Transparency = name == "flare" and seq({ 0, math.clamp(1 - v, 0, 1) }, { 0.2, math.clamp(1 - v * 0.6, 0, 1) }, { 1, 1 })
				or columnAlpha(v, shapes[name] or shape, feetIn[name])
			-- capped layers widen little on a reveal (it shows in the ceiling flare, the flare, the core + the beacon);
			-- the beacon's layers stop at 1.6 (wider = a parallel slab) and put the rest into brightness
			local coreK
			if name == "core" or name == "skyCore" then
				coreK = 1 + 0.8 * charge + 0.5 * k * open + (shape == "cap" and 0.9 or 0.3) * math.min(fx.erupt, 1.5)
			elseif shapes[name] then
				coreK = math.min(wide, 1.6)
			elseif shape == "cap" and name ~= "flare" then
				coreK = math.min(wide, 1.3)
			else
				coreK = wide
			end
			coreK *= wideLayer and (1 + 1.2 * far) or (name == "core" or name == "skyCore") and (1 + far) or 1
			b.Width0 = b:GetAttribute("W0") * coreK
			b.Width1 = b:GetAttribute("W1") * coreK
		end
		-- seams + opening
		for i, b in idle do
			fade(b, ((0.65 + 0.35 * math.sin(now * 1.1 + i * 1.9)) * (1 - 0.7 * open) + fx.flash * 0.4) * (1 - fx.dip * 0.6) * (1 - 0.8 * charge))
		end
		for i, b in out do
			fade(b, (open * (0.55 + 0.6 * k) * (0.8 + 0.35 * math.sin(now * 2.3 + i * 1.3)) + fx.flash * 0.5 * open + 0.35 * fx.erupt * open)
				* (1 - fx.dip * 0.7) * (1 - 0.8 * charge))
			b.CurveSize0 = math.sin(now * 0.9 + i) * 0.5
		end
		-- the crate's own light
		if light then
			local b = 0.7 + 0.15 * pulse + open * (0.7 + 1.6 * k) + 1.2 * fx.flash + 0.8 * fx.erupt
			-- no lit lamps round the spot (Blackwell's gazebo): the crate's own light is the room beat (surge reach + glow)
			local lampless = room ~= nil and #room.lights == 0
			local surgeL = lampless and math.min(rs.surge, 1.4) or 0
			light.Brightness = math.clamp(b * (1 - 0.7 * fx.dip) * (1 - 0.85 * charge) + 1.2 * surgeL + 2.2 * fx.zap, 0, 3.2)
			light.Range = 12 + 4 * open + 8 * surgeL
			light.Color = col
		end
		-- the "?" marks breathe; flicker with the swaps, go dark in the pause, blaze on the reveal
		if marks then
			for _, t in marks do
				t.TextTransparency = math.clamp(0.08 + 0.4 * pulse * (1 - open) + 0.5 * fx.dip + 0.9 * charge, 0, 0.98)
				t.TextColor3 = MARK:Lerp(col, 0.5 * fx.hold)
				local gui = t.Parent
				if gui and gui:IsA("SurfaceGui") then
					gui.Brightness = (1.4 + 1.8 * (1 - pulse) + 2.5 * k * open + 3 * fx.flash + 2 * math.min(fx.erupt, 1)) * (1 - charge)
				end
			end
		end
		-- the room's lamps
		local surgeK = 0
		if fx.surge > 0 then
			fx.surge = math.max(0, fx.surge - dt * (fx.surgePeak or 1) / math.max(fx.surgeTime or 1, 0.1))
			surgeK = fx.surge * fx.surge / math.max(fx.surgePeak or 1, 0.01) -- eases off: fast drop, long settle
		end
		local th = fx.charging and fx.charging.th
		local dimTo = th and th.room and th.room.dim or 0.75
		rs.dim = (1 - 0.15 * k * open) * (1 - (1 - dimTo) * charge)
		rs.surge = surgeK
		rs.dip = fx.dip * 0.5
		rs.tintK = math.max(0.3 * k * open, (fx.surgeTint or 0) * math.min(surgeK * 1.5, 1), (fx.surgeKeep or 0) * fx.hold * open)
		if fx.target == 0 and open < 0.03 then
			dropRoom()
		elseif fx.target == 1 and not room then
			grabRoom()
		end
		-- the buyer's tremble through a charged pause (others near it a little)
		if fx.charging and charge > 0.05 and now - shakeAt > 0.06 then
			shakeAt = now
			local a = fx.charging.mine and (0.12 + 0.55 * charge) or (fx.dist < 20 and 0.18 * charge or 0)
			if a > 0 then
				FirstPerson.kick(rng:NextNumber(-a, a), rng:NextNumber(-a, a) * 0.7, rng:NextNumber(-a, a) * 0.5)
			end
		end
		-- the offered gun's linger
		if offer then
			local m = offer.model
			if not m.Parent then
				fx.endOffer()
			else
				local boxCf, size = m:GetBoundingBox()
				offer.host.CFrame, offer.host.Size = boxCf, size
				offer.hl.FillTransparency = offer.th.glow.fill + 0.08 * math.sin(now * 3)
				for _, o in offer.orbit do
					local a = now * 4.2 + o.phase
					local r = math.max(size.X, size.Z) * 0.5 + 0.5
					o.part.CFrame = CFrame.new(boxCf.Position + Vector3.new(math.cos(a) * r, math.sin(now * 2.6 + o.phase) * 0.45, math.sin(a) * r))
				end
			end
		end
		-- culling + rates (4x a second)
		if now >= fx.gateAt then
			fx.gateAt = now + 0.25
			local q = Quality.scale()
			local on = particlesOn()
			local near = on and fx.dist < NEAR_FX
			embers.Enabled = near
			embers.Rate = (3 + 4 * open + 14 * k * open) * q
			motes.Enabled = on and fx.dist < NEAR_MOTES
			motes.Rate = (2.5 + 9 * k * open) * q
			for _, p in pools do
				p.Enabled = near and not fx.following
				p.Rate = 0.7 * q
			end
			for _, e in feet do
				e.Enabled = on and fx.dist < NEAR_MOTES
			end
			innerGlow.Enabled = on and near and open > 0.15
			innerGlow.Rate = (1.5 + 3 * k + 3 * math.min(fx.erupt, 1)) * q
			if not hum and fx.dist < HUM_ON then
				hum = Sfx.loop("BoxIdleHum", part)
				if hum then
					hum.RollOffMode = Enum.RollOffMode.InverseTapered
					hum.RollOffMinDistance, hum.RollOffMaxDistance = 4, 22
				end
			elseif hum and fx.dist > HUM_OFF then
				hum:Destroy()
				hum = nil
			end
		end
	end

	-- the crate leaves on its chains (MysteryBox Move): the beam and its foot ride with it; the floor pool goes
	function fx.follow(spotCf: CFrame)
		if not fx.following then
			fx.following = true
			dropRoom()
			for _, p in pools do
				p.Enabled = false
			end
		end
		local delta = spotCf * cf:Inverse()
		cf = spotCf
		part.CFrame = spotCf
		emberBox.CFrame = delta * emberBox.CFrame
		moteBox.CFrame = delta * moteBox.CFrame
	end

	function fx.destroy()
		fx.endOffer()
		dropRoom()
		if hum then
			hum:Destroy()
			hum = nil
		end
		for _, p in own do
			if typeof(p) == "Instance" and p:IsA("BasePart") then
				p:Destroy()
			end
		end
	end

	fx.step(os.clock(), 0)
	return fx
end

return BoxFX
