-- Map 3 "The Lab": the ambient air of every zone (research assets/design/Map3/research/03-props-vfx-core.md B, V01-V19).
-- Client only, driven by the anchors Build/BuildLab leaves in workspace.Map.Level1.FX: invisible anchored Parts named
-- FX_<Kind>_<n>, attr FX = the kind, Zone = n. The part's Size is the effect's volume, its LookVector the jet / pour /
-- facing direction. Optional attrs: Floor (world y below: Drip / Coolant / Sparks; else one ray down), To (Vector3, the
-- arc's far end), Rate (x emitter rates, default 1), Off (true = stopped: a sealed leak, an unalarmed beacon; read live).
-- Each anchor's layers are built the first time the camera comes near (lazy) and only run while it is near (distance to
-- the anchor's box: 120 studs, Steam / Sparks / Drip 80, x Quality.distanceScale()). One Heartbeat loop: a cull pass
-- every 0.5 s, per-frame work only for the near ones. Also V04: every light under Level1.Lights whose part has attr
-- Flicker = true stutters (Brightness only, only while the power system has it Enabled; base re-read when anyone else
-- writes it). Runs only while Level1's attr Map == "Lab"; a replaced Level1 is re-checked.
-- Taste (lessons/vfx): dark lab, cyan / teal / amber / yellow-green accents, cold vapour LightInfluence <= 0.15, sparks
-- = pooled Trail bodies (never a shower), still beams TextureSpeed 0 + Segments 20, subtle.
local RunService = game:GetService("RunService")

local Sfx = require(script.Parent.Parent.FX.Sfx)
local Quality = require(script.Parent.Parent.FX.Quality)
local Lightning = require(script.Parent.Parent.FX.Lightning)
local FogFit = require(script.Parent.FogFit)

local LabFX = {}

local TEX = {
	mist = "rbxassetid://80766095500800", -- World/Mist soft puffs (Grid2x2 Random = one puff / one dot)
	wisps = "rbxassetid://13013256540", -- curling smoke, Grid4x4 OneShot
	shaft = "rbxassetid://80374982610574", -- light shaft (Stretch)
	streak = "rbxassetid://16171607099", -- vertical needle: VelocityParallel + Rotation 90 = a falling drop
	arcs = "rbxassetid://13780092154", -- FX/Lightning arcs flipbook, Grid4x4
	bubble = "rbxassetid://137365852993189", -- acid_bubble: thin ring + glint
	energy = "rbxassetid://75662060254457", -- flowing filaments, grey on black
	ring = "rbxassetid://139032865080266", -- perk_shock_ring: soft ragged ring (a drip's ripple)
}
local C = {
	fog = Color3.fromRGB(150, 165, 175),
	frost = Color3.fromRGB(190, 222, 235),
	steam = Color3.fromRGB(200, 206, 212),
	amber = Color3.fromRGB(255, 158, 40),
	teal = Color3.fromRGB(70, 215, 195),
	screen = Color3.fromRGB(120, 255, 215),
	gas = Color3.fromRGB(150, 170, 80),
	spore = Color3.fromRGB(200, 240, 120),
	pool = Color3.fromRGB(80, 170, 255),
	mote = Color3.fromRGB(150, 215, 255),
	dust = Color3.fromRGB(200, 196, 188),
	arc = Color3.fromRGB(130, 215, 255),
	drop = Color3.fromRGB(185, 215, 225),
}
local FAR, NEAR = 120, 80 -- cull: most kinds / the small busy ones
local SHORT = { Steam = true, Sparks = true, Drip = true }
local HYST = 8 -- on inside d, off past d + HYST
local CULL_EVERY = 0.5
local SPIN = 0.9 -- beacon turns a second
local FLICKER_RANGE = 120

type Entry = { [string]: any }

local folder: Folder? = nil
local level: Instance? = nil
local isLab = false
local hookedFX, hookedLights = false, false
local entries: { [BasePart]: Entry } = {}
local active: { Entry } = {}
local flick: { [Light]: { [string]: any } } = {}
local nearLights: { { [string]: any } } = {}
local conns: { RBXScriptConnection } = {}
local rateScale = 1

local function seq(...)
	local a, out = { ... }, {}
	for i = 1, #a, 2 do
		table.insert(out, NumberSequenceKeypoint.new(a[i], a[i + 1]))
	end
	return NumberSequence.new(out)
end

local function rnd(a: number, b: number): number
	return a + math.random() * (b - a)
end

-- ---------------------------------------------------------------- building blocks

local function holder(e: Entry, name: string, cf: CFrame, size: Vector3): Part
	local p = Instance.new("Part")
	p.Name, p.Transparency = name, 1
	p.Size = Vector3.new(math.max(size.X, 0.05), math.max(size.Y, 0.05), math.max(size.Z, 0.05))
	p.CFrame = cf
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Parent = folder
	table.insert(e.parts, p)
	return p
end

-- a disabled emitter on p; list = the entry list that switches it (default: on while the anchor is near)
local function emitter(e: Entry, p: Instance, props: { [string]: any }, list: { ParticleEmitter }?): ParticleEmitter
	local em = Instance.new("ParticleEmitter")
	em.Enabled = false
	for k, v in props do
		(em :: any)[k] = v
	end
	if props.Rate then
		em.Rate = props.Rate * e.rate * rateScale
	end
	em.Parent = p
	table.insert(list or e.emitters, em)
	return em
end

-- the fog volumes World/FogFit keeps clear of the geometry (no hard cut where a sheet meets a desk / a step / a wall,
-- user 2026-12-19): name -> pieces it may split into round props
local FIT = { Fog = 3, AisleSheet = 2, GasSheet = 2, CoolantPool = 1, PoolHaze = 1 }

-- a box of air: the volume cf/size, emitting by its CFrame
local function box(e: Entry, name: string, cf: CFrame, size: Vector3, props: { [string]: any }, list: { ParticleEmitter }?): ParticleEmitter
	props.Shape, props.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
	local em = emitter(e, holder(e, name, cf, size), props, list)
	if FIT[name] then
		local pieces = FogFit.fit(em.Parent :: BasePart, { pieces = FIT[name] })
		for i = 2, #pieces do
			table.insert(e.parts, pieces[i])
			for _, c in pieces[i]:GetChildren() do
				if c:IsA("ParticleEmitter") then
					table.insert(list or e.emitters, c)
				end
			end
		end
	end
	return em
end

local function light(e: Entry, p: Instance, class: string, props: { [string]: any }): Light
	local l = Instance.new(class) :: Light
	for k, v in props do
		(l :: any)[k] = v
	end
	l.Shadows, l.Enabled = false, false
	l.Parent = p
	table.insert(e.lights, l)
	return l
end

-- puffs of vapour (mist flipbook): a base table plus the effect's own numbers
local function mist(color: Color3, influence: number, extra: { [string]: any }): { [string]: any }
	local t = {
		Texture = TEX.mist, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random,
		Color = ColorSequence.new(color), LightInfluence = influence, LightEmission = 0, Rotation = NumberRange.new(0, 360),
	}
	for k, v in extra do
		t[k] = v
	end
	return t
end

local function wisps(color: Color3, influence: number, extra: { [string]: any }): { [string]: any }
	local t = mist(color, influence, extra)
	t.Texture, t.FlipbookLayout, t.FlipbookMode = TEX.wisps, Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.OneShot
	return t
end

-- tiny lit dots (one mist puff, shrunk)
local function motes(color: Color3, extra: { [string]: any }): { [string]: any }
	local t = mist(color, 0, extra)
	t.LightEmission = 1
	return t
end

-- a falling needle drop: lifetime = time to fall h studs from speed v with gravity g
local function fallTime(h: number, v: number, g: number): number
	h = math.max(h, 0.3)
	return (-v + math.sqrt(v * v + 2 * g * h)) / g
end

local function drops(life: number, speed: number, g: number, rate: number): { [string]: any }
	return {
		Texture = TEX.streak, Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(90, 90),
		Color = ColorSequence.new(C.drop), LightInfluence = 0.6, LightEmission = 0.25,
		Size = seq(0, 0.14, 1, 0.14), Transparency = seq(0, 0.3, 1, 0.3), Lifetime = NumberRange.new(life, life),
		Rate = rate, Speed = NumberRange.new(speed, speed), EmissionDirection = Enum.NormalId.Bottom, Acceleration = Vector3.new(0, -g, 0),
	}
end

local function floorY(e: Entry): number?
	local f = e.anchor:GetAttribute("Floor")
	if type(f) == "number" then
		return f
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { folder :: Instance, e.anchor.Parent :: Instance }
	local from = e.cf.Position - Vector3.new(0, e.size.Y / 2, 0)
	local hit = workspace:Raycast(from, Vector3.new(0, -80, 0), params)
	return hit and hit.Position.Y or nil
end

local function bottom(e: Entry, lift: number): CFrame
	return e.cf * CFrame.new(0, -e.size.Y / 2 + lift, 0)
end

local function area(e: Entry): number
	return e.size.X * e.size.Z
end

-- ---------------------------------------------------------------- sparks (pooled ballistic Trail bodies, LabZ1FX)

local pool: { { p: BasePart, t: Trail, v: Vector3, life: number, floor: number } } = {}
local SPARK_MAX = 24

local function spark(at: Vector3, v: Vector3, life: number, floor: number)
	local s
	for _, q in pool do
		if q.life <= 0 then
			s = q
			break
		end
	end
	if not s then
		if #pool >= SPARK_MAX then
			return
		end
		local p = Instance.new("Part")
		p.Name, p.Size, p.Material, p.Color, p.Shape = "Spark", Vector3.one * 0.06, Enum.Material.Neon, Color3.fromRGB(255, 220, 160), Enum.PartType.Ball
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(0, 0.02, 0), Vector3.new(0, -0.02, 0)
		a0.Parent, a1.Parent = p, p
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1, t.Lifetime, t.LightEmission, t.FaceCamera = a0, a1, 0.12, 1, true
		t.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 246, 225)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 160, 60)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 70, 25)),
		})
		t.WidthScale, t.Transparency = seq(0, 1, 1, 0.2), seq(0, 0, 1, 1)
		t.Parent = p
		p.Parent = folder
		s = { p = p, t = t, v = Vector3.zero, life = 0, floor = 0 }
		table.insert(pool, s)
	end
	s.p.CFrame = CFrame.new(at)
	s.t:Clear()
	s.p.Transparency = 0
	s.v, s.life, s.floor = v, life, floor
end

local function stepSparks(dt: number)
	for _, s in pool do
		if s.life > 0 then
			s.life -= dt
			s.v += Vector3.new(0, -50 * dt, 0)
			local pos = s.p.Position + s.v * dt
			if pos.Y < s.floor + 0.05 and s.v.Y < 0 then
				pos = Vector3.new(pos.X, s.floor + 0.05, pos.Z)
				s.v = Vector3.new(s.v.X * 0.5, -s.v.Y * 0.3, s.v.Z * 0.5)
			end
			s.p.CFrame = CFrame.new(pos)
			if s.life <= 0 then
				s.p.Transparency = 1
			end
		end
	end
end

-- a light that blinks on for `on` s (Enabled toggles: a light raised from 0 stays dark under Future, lessons/vfx)
local function blink(l: Light, on: number, tail: number?)
	l.Enabled = true
	task.delay(on, function()
		l.Enabled = false
		if tail then
			task.wait(0.05 + math.random() * 0.06)
			l.Enabled = true
			task.wait(tail)
			l.Enabled = false
		end
	end)
end

-- ---------------------------------------------------------------- the kinds

local BUILD: { [string]: (Entry) -> () } = {}

-- V01 steam jet: clear first inch, a tight wisp jet, a billow that slows and rises, a faint haze; 6 s on / 3-10 s off
BUILD.Steam = function(e)
	local look = e.cf.LookVector
	local origin = e.cf * Vector3.new(0, 0, e.size.Z / 2) + look * 0.15 -- the anchor's back face = the leak
	local cf = CFrame.new(origin) * e.cf.Rotation
	local p = holder(e, "SteamJet", cf, Vector3.one * 0.2)
	e.pulse = {}
	emitter(e, p, wisps(C.steam, 0.4, { -- core
		Rate = 50, Lifetime = NumberRange.new(0.25, 0.4), Speed = NumberRange.new(18, 26), SpreadAngle = Vector2.new(5, 5),
		Size = seq(0, 0.2, 1, 0.9), Transparency = seq(0, 0.45, 0.6, 0.75, 1, 1), Drag = 3, LightEmission = 0.05,
		EmissionDirection = Enum.NormalId.Front, RotSpeed = NumberRange.new(-40, 40),
	}), e.pulse)
	emitter(e, p, mist(C.steam, 0.3, { -- billow
		Rate = 10, Lifetime = NumberRange.new(1.6, 2.4), Speed = NumberRange.new(6, 9), SpreadAngle = Vector2.new(12, 12),
		Size = seq(0, 1.5, 1, 5), Transparency = seq(0, 1, 0.12, 0.62, 0.6, 0.8, 1, 1), Drag = 2.5,
		Acceleration = Vector3.new(0, 1.5, 0), EmissionDirection = Enum.NormalId.Front, RotSpeed = NumberRange.new(-20, 20),
	}), e.pulse)
	emitter(e, p, mist(C.steam, 0.25, { -- haze hanging round the leak
		Rate = 2, Lifetime = NumberRange.new(3, 4), Speed = NumberRange.new(2, 3), SpreadAngle = Vector2.new(30, 30),
		Size = seq(0, 2.5, 1, 6), Transparency = seq(0, 1, 0.2, 0.86, 0.7, 0.9, 1, 1), Drag = 1.5,
		Acceleration = Vector3.new(0, 0.6, 0), EmissionDirection = Enum.NormalId.Front, RotSpeed = NumberRange.new(-8, 8),
	}), e.pulse)
	e.jet, e.nextT, e.at = false, os.clock() + rnd(0, 9), origin
	e.tick = function(_, now)
		if now < e.nextT then
			return
		end
		e.jet = not e.jet
		e.nextT = now + (if e.jet then 6 else rnd(3, 10))
		for _, em in e.pulse do
			em.Enabled = e.jet
		end
		if e.jet then
			Sfx.play("SyringeHiss", e.at)
		end
	end
	e.onOff = function()
		e.jet = false
		for _, em in e.pulse do
			em.Enabled = false
		end
	end
end

-- V02 coolant: a cold pour that sinks, a spread pool on the floor, a few drops, a faint cyan glow at the pool
BUILD.Coolant = function(e)
	local origin = e.cf.Position
	local look = e.cf.LookVector
	local fy = floorY(e) or (origin.Y - e.size.Y / 2 - 6)
	local p = holder(e, "CoolantPour", CFrame.new(origin) * e.cf.Rotation, Vector3.one * 0.3)
	emitter(e, p, mist(C.frost, 0.12, {
		Rate = 12, Lifetime = NumberRange.new(1.5, 2), Speed = NumberRange.new(1, 2), SpreadAngle = Vector2.new(12, 12),
		Size = seq(0, 1, 1, 3), Transparency = seq(0, 1, 0.15, 0.55, 0.7, 0.8, 1, 1), Acceleration = Vector3.new(0, -3, 0),
		LightEmission = 0.05, EmissionDirection = Enum.NormalId.Front, RotSpeed = NumberRange.new(-15, 15),
	}))
	emitter(e, p, drops(fallTime(origin.Y - fy, 10, 40), 10, 40, 3))
	local flat = Vector3.new(look.X, 0, look.Z)
	local at = Vector3.new(origin.X, fy + 0.25, origin.Z) + flat * 1.2
	local w = math.max(6, math.max(e.size.X, e.size.Z))
	local s = math.min(8, w)
	box(e, "CoolantPool", CFrame.new(at), Vector3.new(w, 0.2, w), mist(C.frost, 0.12, {
		Rate = 6, Lifetime = NumberRange.new(4, 6), Speed = NumberRange.new(0.05, 0.15), EmissionDirection = Enum.NormalId.Top,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Size = seq(0, s * 0.5, 1, s),
		Transparency = seq(0, 1, 0.2, 0.75, 0.75, 0.82, 1, 1), RotSpeed = NumberRange.new(-6, 6), Acceleration = Vector3.new(0.04, 0, 0.03),
	}))
	light(e, holder(e, "CoolantGlow", CFrame.new(at + Vector3.new(0, 0.6, 0)), Vector3.one * 0.2), "PointLight", {
		Color = Color3.fromRGB(140, 220, 240), Brightness = 0.4, Range = 6,
	})
end

-- V03 torn cable: bursts of 3-6 pooled Trail sparks every 2-7 s, an arc flipbook flash at the tip, a 0.06 s light flash
-- with a short flicker tail, a thin wisp of smoke
BUILD.Sparks = function(e)
	local origin = e.cf.Position
	local fy = floorY(e) or (origin.Y - 8)
	local p = holder(e, "SparkTip", CFrame.new(origin) * e.cf.Rotation, Vector3.one * 0.2)
	local flash = light(e, p, "PointLight", { Color = Color3.fromRGB(255, 190, 120), Brightness = 3.5, Range = 9 })
	table.remove(e.lights) -- the flash is switched by the bursts, not by the cull
	local arc = emitter(e, p, {
		Texture = TEX.arcs, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Color = ColorSequence.new(Color3.fromRGB(225, 240, 255), Color3.fromRGB(150, 205, 255)), LightEmission = 1, LightInfluence = 0,
		Brightness = 2, Size = seq(0, 1.1, 1, 1.5), Transparency = seq(0, 0, 0.8, 0.2, 1, 1), Lifetime = NumberRange.new(0.08, 0.15),
		Rate = 0, Speed = NumberRange.new(0, 0), Rotation = NumberRange.new(0, 360),
	}, {})
	arc.Enabled = true -- Rate 0: only Emit() draws
	emitter(e, p, mist(Color3.fromRGB(120, 118, 115), 1, {
		Rate = 1.5, Lifetime = NumberRange.new(2.2, 3.2), Speed = NumberRange.new(0.3, 0.6), SpreadAngle = Vector2.new(20, 20),
		Size = seq(0, 0.25, 1, 1.4), Transparency = seq(0, 1, 0.2, 0.84, 1, 1), EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, 0.25, 0), Drag = 0.6, RotSpeed = NumberRange.new(-20, 20),
	}))
	local look, right, up = e.cf.LookVector, e.cf.RightVector, e.cf.UpVector
	e.nextT = os.clock() + rnd(0.5, 4)
	e.tick = function(_, now)
		if now < e.nextT then
			return
		end
		e.nextT = now + rnd(2, 7) / math.max(e.rate, 0.25)
		for _ = 1, math.random(3, 6) do
			local v = look * rnd(2, 5) + right * rnd(-2.5, 2.5) + up * rnd(-0.5, 2) + Vector3.new(0, rnd(0, 1.5), 0)
			spark(origin, v, rnd(0.5, 1), fy)
		end
		arc:Emit(1)
		blink(flash, 0.06, 0.08)
		Sfx.play("BoxZap", origin)
	end
end

-- V05 rotating amber beacon: a small Neon lens in a tinted shell, two back-to-back spot lamps turning round the
-- anchor's LookVector (the wall normal into the room), each with one soft still shaft
BUILD.Beacon = function(e)
	local at, n = e.cf.Position, e.cf.LookVector
	local r = math.clamp(math.min(e.size.X, e.size.Y, e.size.Z) * 0.8, 0.35, 0.8)
	local lens = holder(e, "BeaconLens", CFrame.new(at), Vector3.one * r)
	lens.Shape, lens.Material, lens.Color, lens.Transparency = Enum.PartType.Ball, Enum.Material.Neon, C.amber, 0.15
	local shell = holder(e, "BeaconShell", CFrame.new(at), Vector3.one * r * 1.4)
	shell.Shape, shell.Material, shell.Color, shell.Transparency = Enum.PartType.Ball, Enum.Material.SmoothPlastic, Color3.fromRGB(255, 175, 70), 0.5
	local u = n:Cross(Vector3.yAxis)
	if u.Magnitude < 0.1 then
		u = n:Cross(Vector3.xAxis)
	end
	u = u.Unit
	local v = n:Cross(u).Unit
	e.heads = {}
	for k = 1, 2 do
		local p = holder(e, "BeaconHead", CFrame.new(at), Vector3.one * 0.2)
		light(e, p, "SpotLight", { Color = C.amber, Brightness = 3.5, Range = 22, Angle = 50, Face = Enum.NormalId.Front })
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(0, 0, -r * 0.5), Vector3.new(0, 0, -14)
		a0.Parent, a1.Parent = p, p
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1, b.Texture, b.TextureMode, b.TextureSpeed = a0, a1, TEX.shaft, Enum.TextureMode.Stretch, 0
		b.Width0, b.Width1, b.FaceCamera, b.LightEmission, b.LightInfluence = 0.5, 4.5, true, 1, 0
		b.Color, b.Transparency, b.Segments, b.Enabled = ColorSequence.new(C.amber), seq(0, 0.72, 1, 1), 20, false
		b.Parent = p
		table.insert(e.beams, b)
		e.heads[k] = p
	end
	e.t = math.random() * 10
	e.tick = function(_, _now, dt)
		e.t += dt
		for k, p in e.heads do
			local a = e.t * SPIN * math.pi * 2 + (k - 1) * math.pi
			p.CFrame = CFrame.lookAt(at, at + u * math.cos(a) + v * math.sin(a) + n * 0.55, n)
		end
	end
end

-- V07 decon shower: a 2.5 s mist burst from the volume's top every 8-20 s, a haze hanging in the arch, drops after
BUILD.Shower = function(e)
	local s = e.size
	local top = e.cf * CFrame.new(0, s.Y / 2 - 0.1, 0)
	local a = area(e)
	e.spray, e.hang, e.drip = {}, {}, {}
	box(e, "ShowerSpray", top, Vector3.new(s.X * 0.9, 0.2, s.Z * 0.9), mist(Color3.fromRGB(205, 222, 228), 0.3, {
		Rate = math.clamp(a * 0.7, 12, 40), Lifetime = NumberRange.new(0.8, 1.1), Speed = NumberRange.new(10, 14),
		SpreadAngle = Vector2.new(12, 12), Drag = 4, Acceleration = Vector3.new(0, -6, 0), LightEmission = 0.05,
		Size = seq(0, 0.3, 1, 1.6), Transparency = seq(0, 0.55, 0.5, 0.75, 1, 1), EmissionDirection = Enum.NormalId.Bottom,
		RotSpeed = NumberRange.new(-30, 30),
	}), e.spray)
	local h = math.min(6, math.min(s.X, s.Z) * 0.8)
	box(e, "ShowerHaze", e.cf, s, mist(Color3.fromRGB(205, 222, 228), 0.25, {
		Rate = math.clamp(s.X * s.Y * s.Z / 60, 3, 8), Lifetime = NumberRange.new(3, 4), Speed = NumberRange.new(0, 0.2),
		SpreadAngle = Vector2.new(180, 180), Size = seq(0, h * 0.5, 1, h), Transparency = seq(0, 1, 0.25, 0.85, 0.7, 0.9, 1, 1),
		RotSpeed = NumberRange.new(-6, 6),
	}), e.hang)
	box(e, "ShowerDrips", top, Vector3.new(s.X * 0.8, 0.2, s.Z * 0.8), drops(fallTime(s.Y - 0.2, 2, 50), 2, 50, math.clamp(a * 0.15, 2, 6)), e.drip)
	local mouth = top.Position
	e.burstAt, e.nextT = -100, os.clock() + rnd(2, 20)
	e.tick = function(_, now)
		if now >= e.nextT then
			e.burstAt, e.nextT = now, now + rnd(8, 20) / math.max(e.rate, 0.25)
			Sfx.play("GasHiss", mouth)
		end
		local t = now - e.burstAt
		local spray, hang, drip = t < 2.5, t < 4, t >= 2.5 and t < 5.5
		if e.spray[1].Enabled ~= spray then
			e.spray[1].Enabled = spray
		end
		if e.hang[1].Enabled ~= hang then
			e.hang[1].Enabled = hang
		end
		if e.drip[1].Enabled ~= drip then
			e.drip[1].Enabled = drip
		end
	end
	e.onOff = function()
		e.burstAt = -100
		e.spray[1].Enabled, e.hang[1].Enabled, e.drip[1].Enabled = false, false, false
	end
end

-- V08 toxic gas: a low yellow-green sheet on the volume's floor, slow curls, a few bright spores, a breathing green light
BUILD.Gas = function(e)
	local s, a = e.size, area(e)
	local w = math.min(10, math.min(s.X, s.Z))
	box(e, "GasSheet", bottom(e, 0.3), Vector3.new(s.X, 0.2, s.Z), mist(C.gas, 0.25, {
		Rate = math.clamp(a / 120, 1.5, 5), Lifetime = NumberRange.new(5, 7), Speed = NumberRange.new(0.05, 0.15),
		EmissionDirection = Enum.NormalId.Top, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Size = seq(0, w * 0.6, 1, w), Transparency = seq(0, 1, 0.2, 0.7, 0.75, 0.8, 1, 1), LightEmission = 0.08,
		RotSpeed = NumberRange.new(-5, 5), Acceleration = Vector3.new(0.03, 0, -0.02),
	}))
	box(e, "GasCurls", bottom(e, 0.6), Vector3.new(s.X * 0.8, 0.4, s.Z * 0.8), wisps(C.gas, 0.25, {
		Rate = math.clamp(a / 60, 1, 3), Lifetime = NumberRange.new(2, 3), Speed = NumberRange.new(0.5, 1),
		EmissionDirection = Enum.NormalId.Top, Size = seq(0, 0.8, 1, 2.5), Transparency = seq(0, 1, 0.2, 0.72, 1, 1),
		LightEmission = 0.08, Drag = 0.5, RotSpeed = NumberRange.new(-25, 25),
	}))
	box(e, "GasSpores", bottom(e, math.min(1.5, s.Y / 2)), Vector3.new(s.X * 0.8, math.min(3, s.Y), s.Z * 0.8), motes(C.spore, {
		Rate = math.clamp(a / 40, 2, 6), Lifetime = NumberRange.new(3, 4), Speed = NumberRange.new(0.2, 0.5),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(40, 40), Size = seq(0, 0.07, 1, 0.05),
		Transparency = seq(0, 1, 0.2, 0.25, 0.8, 0.4, 1, 1),
	}))
	local l = light(e, holder(e, "GasGlow", bottom(e, 0.8), Vector3.one * 0.2), "PointLight", {
		Color = Color3.fromRGB(150, 200, 90), Brightness = 0.8, Range = 10,
	})
	local phase = math.random() * 10
	e.tick = function(_, now)
		l.Brightness = 0.8 + 0.2 * math.sin((now + phase) * math.pi * 2 * 0.25)
	end
end

-- V09 drip: one slow drop every ~2 s (x Rate) from the anchor to Floor, a tiny splash + ripple when it lands
BUILD.Drip = function(e)
	local origin = e.cf.Position
	local fy = floorY(e)
	local h = if fy then origin.Y - fy else 8
	local life = fallTime(h - 0.05, 2, 50)
	local p = holder(e, "DripFrom", CFrame.new(origin), Vector3.one * 0.2)
	local drop = emitter(e, p, drops(life, 2, 50, 0), {})
	drop.Enabled = true -- Rate 0: driven by Emit
	local splash, ripple
	if fy then
		local f = holder(e, "DripSplash", CFrame.new(origin.X, fy + 0.05, origin.Z), Vector3.one * 0.2)
		splash = emitter(e, f, motes(C.drop, {
			LightEmission = 0.3, LightInfluence = 0.6, Rate = 0, Lifetime = NumberRange.new(0.25, 0.4), Speed = NumberRange.new(1.5, 3),
			EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(55, 55), Acceleration = Vector3.new(0, -20, 0),
			Size = seq(0, 0.08, 1, 0.03), Transparency = seq(0, 0.2, 1, 1),
		}), {})
		ripple = emitter(e, f, {
			Texture = TEX.ring, Color = ColorSequence.new(C.drop), LightEmission = 0.3, LightInfluence = 0.5, Rate = 0,
			Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(0.01, 0.01), Lifetime = NumberRange.new(0.35, 0.35), Size = seq(0, 0.1, 1, 0.7),
			Transparency = seq(0, 0.6, 1, 1),
		}, {})
		splash.Enabled, ripple.Enabled = true, true
	end
	e.nextT = os.clock() + rnd(0, 2)
	e.tick = function(_, now)
		if now < e.nextT then
			return
		end
		e.nextT = now + rnd(1.2, 2.8) / math.max(e.rate, 0.25)
		drop:Emit(1)
		if splash and ripple then
			local sp, rp = splash, ripple
			task.delay(life, function()
				if sp.Parent then
					sp:Emit(math.random(3, 4))
					rp:Emit(1)
				end
			end)
		end
	end
end

-- V10 specimen tank life: ring bubbles rising through the liquid (dying under the top), two slow churn filaments, a
-- teal light under it that breathes
BUILD.TankLife = function(e)
	local s = e.size
	local life = math.clamp((s.Y - 0.8) / 2, 1, 4)
	box(e, "TankBubbles", bottom(e, 0.3), Vector3.new(s.X * 0.6, 0.4, s.Z * 0.6), {
		Texture = TEX.bubble, Color = ColorSequence.new(Color3.fromRGB(175, 245, 235)), LightEmission = 0.6, LightInfluence = 0.2,
		Rate = 4.5, Lifetime = NumberRange.new(life * 0.85, life), Speed = NumberRange.new(1.5, 2.5), SpreadAngle = Vector2.new(6, 6),
		EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, 0.3, 0),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12, 0.04), NumberSequenceKeypoint.new(1, 0.2, 0.05) }),
		Transparency = seq(0, 1, 0.1, 0.3, 0.85, 0.4, 1, 1), Rotation = NumberRange.new(0, 360),
	})
	local p = holder(e, "TankChurn", e.cf, Vector3.one * 0.2)
	local wide = math.min(s.X, s.Z)
	for k, cfg in { { 0.7, 0.05, 0 }, { 0.45, -0.035, 0.15 } } do
		local off = e.cf.RightVector * (cfg[3] * wide)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position = p.CFrame:PointToObjectSpace(e.cf.Position - e.cf.UpVector * (s.Y / 2 - 0.3) + off)
		a1.Position = p.CFrame:PointToObjectSpace(e.cf.Position + e.cf.UpVector * (s.Y / 2 - 0.3) + off)
		a0.Parent, a1.Parent = p, p
		local b = Instance.new("Beam")
		b.Name = "Churn" .. k
		b.Attachment0, b.Attachment1, b.Texture, b.TextureMode, b.TextureLength = a0, a1, TEX.energy, Enum.TextureMode.Wrap, 4
		b.TextureSpeed, b.FaceCamera, b.Segments, b.LightEmission, b.LightInfluence = cfg[2], true, 20, 1, 0
		b.Width0, b.Width1 = wide * cfg[1], wide * cfg[1]
		b.Color, b.Transparency, b.Enabled = ColorSequence.new(Color3.fromRGB(60, 200, 185)), seq(0, 1, 0.2, 0.86, 0.8, 0.86, 1, 1), false
		b.Parent = p
		table.insert(e.beams, b)
	end
	local l = light(e, holder(e, "TankGlow", bottom(e, 0.5), Vector3.one * 0.2), "PointLight", {
		Color = Color3.fromRGB(90, 235, 205), Brightness = 1.4, Range = 10,
	})
	local phase = math.random() * 10
	e.tick = function(_, now)
		l.Brightness = 1.4 * (0.85 + 0.15 * math.sin((now + phase) * math.pi * 2 * 0.2))
	end
end

-- V12 terminal screen: a cyan-green SurfaceLight off the LookVector face with a hum wobble and short dips, and a soft
-- scanline band rolling down a SurfaceGui on that face
BUILD.Screen = function(e)
	local p = holder(e, "ScreenFace", e.cf + e.cf.LookVector * 0.03, e.size)
	local l = light(e, p, "SurfaceLight", { Color = C.screen, Brightness = 1, Range = 8, Angle = 70, Face = Enum.NormalId.Front }) :: SurfaceLight
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.LightInfluence, gui.Brightness = Enum.NormalId.Front, 0, 1.4
	gui.SizingMode, gui.PixelsPerStud, gui.AlwaysOnTop, gui.Enabled = Enum.SurfaceGuiSizingMode.PixelsPerStud, 40, false, false
	gui.Parent = p
	local band = Instance.new("Frame")
	band.Name, band.BorderSizePixel, band.BackgroundColor3, band.BackgroundTransparency = "Scan", 0, C.screen, 0.2
	band.Size, band.AnchorPoint = UDim2.fromScale(1, 0.14), Vector2.new(0, 0.5)
	band.Parent = gui
	local grad = Instance.new("UIGradient")
	grad.Rotation, grad.Transparency = 90, seq(0, 1, 0.5, 0.8, 1, 1)
	grad.Parent = band
	table.insert(e.guis, gui)
	local phase, dipUntil, nextDip = math.random(), 0, os.clock() + rnd(2, 7)
	e.tick = function(_, now)
		local k = 0.94 + 0.04 * math.sin(now * 31) + 0.02 * math.noise(now * 3, phase * 10)
		if now >= nextDip then
			dipUntil, nextDip = now + rnd(0.05, 0.12), now + rnd(2, 7)
		end
		if now < dipUntil then
			k = 0.35
		end
		l.Brightness = k
		band.BackgroundTransparency = if now < dipUntil then 0.7 else 0.2
		band.Position = UDim2.fromScale(0, (now * 0.4 + phase) % 1.3 - 0.15)
	end
end

-- V14 server cold aisle: cold air welling up off the floor tiles + a thin fog sheet lying in the aisle
BUILD.ColdAisle = function(e)
	local s, a = e.size, area(e)
	box(e, "AisleRise", bottom(e, 0.15), Vector3.new(s.X * 0.9, 0.2, s.Z * 0.9), mist(C.frost, 0.12, {
		Rate = math.clamp(a / 8, 4, 18), Lifetime = NumberRange.new(1.8, 2.4), Speed = NumberRange.new(1, 2), Drag = 0.6,
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(10, 10), Size = seq(0, 1, 1, 3),
		Transparency = seq(0, 1, 0.2, 0.8, 0.6, 0.86, 1, 1), LightEmission = 0.03, RotSpeed = NumberRange.new(-15, 15),
	}))
	local w = math.min(8, math.min(s.X, s.Z) * 1.2)
	box(e, "AisleSheet", bottom(e, 0.25), Vector3.new(s.X, 0.2, s.Z), mist(C.frost, 0.12, {
		Rate = math.clamp(a / 200, 1, 5), Lifetime = NumberRange.new(8, 11), Speed = NumberRange.new(0.05, 0.15),
		EmissionDirection = Enum.NormalId.Top, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Size = seq(0, w * 0.6, 1, w), Transparency = seq(0, 1, 0.25, 0.8, 0.75, 0.85, 1, 1), RotSpeed = NumberRange.new(-5, 5),
	}))
end

-- V15 reactor pool: a deep blue SpotLight up + a PointLight breathing at 0.2 Hz, slow ionised motes rising, a faint haze
BUILD.PoolGlow = function(e)
	local s, a = e.size, area(e)
	local big = math.max(s.X, s.Z)
	local p = holder(e, "PoolGlow", CFrame.new(bottom(e, 0.5).Position), Vector3.one * 0.2)
	local spot = light(e, p, "SpotLight", { Color = C.pool, Brightness = 2, Range = math.clamp(big * 1.2, 20, 40), Angle = 70, Face = Enum.NormalId.Top })
	local point = light(e, p, "PointLight", { Color = C.pool, Brightness = 1.4, Range = math.clamp(big * 0.8, 14, 28) })
	box(e, "PoolMotes", e.cf, s, motes(C.mote, {
		Rate = math.clamp(a / 30, 3, 10), Lifetime = NumberRange.new(6, 9), Speed = NumberRange.new(0.2, 0.4),
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(20, 20), Size = seq(0, 0.06, 1, 0.05),
		Transparency = seq(0, 1, 0.2, 0.2, 0.8, 0.3, 1, 1),
	}))
	box(e, "PoolHaze", bottom(e, 0.8), Vector3.new(s.X * 0.8, 0.6, s.Z * 0.8), mist(C.pool, 0.1, {
		Rate = 1.5, Lifetime = NumberRange.new(5, 7), Speed = NumberRange.new(0.2, 0.4), EmissionDirection = Enum.NormalId.Top,
		Size = seq(0, 4, 1, 8), Transparency = seq(0, 1, 0.3, 0.9, 0.7, 0.92, 1, 1), LightEmission = 0.15,
		RotSpeed = NumberRange.new(-4, 4),
	}))
	local phase = math.random() * 10
	e.tick = function(_, now)
		local k = 0.85 + 0.15 * math.sin((now + phase) * math.pi * 2 * 0.2)
		spot.Brightness = 2 * k
		point.Brightness = 1.4 * (0.85 + 0.15 * math.sin((now + phase) * math.pi * 2 * 0.2 + 1.3))
	end
end

-- V17 electric arc: a 0.1-0.2 s Lightning bolt from the anchor to To every 3-9 s, a crackle at both ends, one flash
BUILD.Arcs = function(e)
	local to = e.anchor:GetAttribute("To")
	if typeof(to) ~= "Vector3" then
		return
	end
	local from = e.cf.Position
	local mid = (from + to) / 2
	local flash = light(e, holder(e, "ArcFlash", CFrame.new(mid), Vector3.one * 0.2), "PointLight", {
		Color = Color3.fromRGB(170, 225, 255), Brightness = 3, Range = 12,
	})
	table.remove(e.lights)
	local ends = {}
	for _, at in { from, to } do
		local em = emitter(e, holder(e, "ArcEnd", CFrame.new(at), Vector3.one * 0.2), {
			Texture = TEX.arcs, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			Color = ColorSequence.new(Color3.fromRGB(225, 245, 255), C.arc), LightEmission = 1, LightInfluence = 0, Brightness = 2,
			Size = seq(0, 0.8, 1, 1.2), Transparency = seq(0, 0, 0.8, 0.2, 1, 1), Lifetime = NumberRange.new(0.1, 0.18),
			Rate = 0, Speed = NumberRange.new(0, 0), Rotation = NumberRange.new(0, 360),
		}, {})
		em.Enabled = true
		table.insert(ends, em)
	end
	e.nextT = os.clock() + rnd(1, 6)
	e.tick = function(_, now)
		if now < e.nextT then
			return
		end
		e.nextT = now + rnd(3, 9) / math.max(e.rate, 0.25)
		local t = rnd(0.1, 0.2)
		Lightning.bolt(function()
			return from, to
		end, { color = C.arc, time = t, width = 0.7, forks = 1 })
		for _, em in ends do
			em:Emit(1)
		end
		blink(flash, math.min(t, 0.1))
		Sfx.play("BoxZap", mid)
	end
end

-- V18 dust: very sparse motes drifting in the volume, LightInfluence 1 so only lit air shows them
BUILD.Dust = function(e)
	local s = e.size
	box(e, "Dust", e.cf, s, mist(C.dust, 1, {
		Rate = math.clamp(s.X * s.Y * s.Z / 3500, 2, 9), Lifetime = NumberRange.new(7, 10), Speed = NumberRange.new(0.1, 0.3),
		SpreadAngle = Vector2.new(180, 180), Size = seq(0, 0.05, 1, 0.04), Transparency = seq(0, 1, 0.2, 0.6, 0.8, 0.7, 1, 1),
		Acceleration = Vector3.new(0.02, -0.015, 0.01), RotSpeed = NumberRange.new(-40, 40),
	}))
end

-- V19 cryo vapour: cold wisps rolling over the anchor's top and falling, a softer body of mist under them
BUILD.Cryo = function(e)
	local s = e.size
	local top = e.cf * CFrame.new(0, s.Y / 2, 0)
	local lip = Vector3.new(math.max(s.X * 0.8, 0.4), 0.1, math.max(s.Z * 0.8, 0.4))
	box(e, "CryoRoll", top, lip, wisps(C.frost, 0.12, {
		Rate = 5, Lifetime = NumberRange.new(2.5, 3.5), Speed = NumberRange.new(0.4, 0.7), EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(70, 70), Acceleration = Vector3.new(0, -2, 0), Drag = 0.4, Size = seq(0, 0.8, 1, 2.5),
		Transparency = seq(0, 1, 0.15, 0.6, 1, 1), LightEmission = 0.04, RotSpeed = NumberRange.new(-20, 20),
	}))
	box(e, "CryoBody", top, lip, mist(C.frost, 0.12, {
		Rate = 2.5, Lifetime = NumberRange.new(3, 4), Speed = NumberRange.new(0.3, 0.6), EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(80, 80), Acceleration = Vector3.new(0, -1.5, 0), Drag = 0.5, Size = seq(0, 1.5, 1, 3.5),
		Transparency = seq(0, 1, 0.2, 0.75, 0.7, 0.85, 1, 1), RotSpeed = NumberRange.new(-8, 8),
	}))
end

-- low floor fog in the volume (LabZ1FX bay fog: flat sheets, VelocityPerpendicular + a tiny up speed)
BUILD.Fog = function(e)
	local s, a = e.size, area(e)
	local w = math.min(11, math.min(s.X, s.Z) * 1.2)
	box(e, "Fog", bottom(e, 0.25), Vector3.new(s.X, 0.2, s.Z), mist(C.fog, 0.15, {
		Rate = math.clamp(a / 140, 1.5, 6), Lifetime = NumberRange.new(9, 13), Speed = NumberRange.new(0.04, 0.08),
		EmissionDirection = Enum.NormalId.Top, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Size = seq(0, w * 0.64, 1, w), Transparency = seq(0, 1, 0.25, 0.74, 0.75, 0.8, 1, 1),
		-- slow drift (0.05 / -0.04 carried a sheet 5 studs: off its fitted clear patch into the desks)
		RotSpeed = NumberRange.new(-6, 6), Acceleration = Vector3.new(0.02, 0, -0.015),
	}))
end

-- ---------------------------------------------------------------- anchors: track, build lazily, cull

local function boxDist(cf: CFrame, size: Vector3, at: Vector3): number
	local l = cf:PointToObjectSpace(at)
	local h = size / 2
	local c = Vector3.new(math.clamp(l.X, -h.X, h.X), math.clamp(l.Y, -h.Y, h.Y), math.clamp(l.Z, -h.Z, h.Z))
	return (l - c).Magnitude
end

local function setOn(e: Entry, on: boolean)
	e.on = on
	for _, em in e.emitters do
		em.Enabled = on
	end
	for _, l in e.lights do
		l.Enabled = on
	end
	for _, b in e.beams do
		b.Enabled = on
	end
	for _, g in e.guis do
		g.Enabled = on
	end
	if not on and e.onOff then
		e.onOff()
	end
end

local function build(e: Entry)
	e.built = true
	e.cf, e.size = e.anchor.CFrame, e.anchor.Size
	local r = e.anchor:GetAttribute("Rate")
	e.rate = if type(r) == "number" then math.clamp(r, 0, 4) else 1
	local f = BUILD[e.kind]
	if f then
		f(e)
	end
end

local function drop(e: Entry)
	for _, p in e.parts do
		p:Destroy()
	end
	table.clear(e.parts)
end

local function track(d: Instance)
	if not d:IsA("BasePart") or entries[d] then
		return
	end
	local kind = d:GetAttribute("FX")
	if type(kind) ~= "string" or not BUILD[kind] then
		return
	end
	entries[d] = {
		anchor = d, kind = kind, built = false, on = false, rate = 1,
		parts = {}, emitters = {}, lights = {}, beams = {}, guis = {},
	}
end

local function untrack(d: Instance)
	local e = entries[d :: BasePart]
	if e then
		drop(e)
		entries[d :: BasePart] = nil
	end
end

-- ---------------------------------------------------------------- V04 flicker (Level1.Lights, part attr Flicker)

local function gap(): number
	local r = math.random()
	return 3 + r * r * 22
end

-- a burst = { time offset, level } steps: a stutter, a dropout that sputters back, or a dim wobble (World/Flicker)
local function burst(): ({ { number } }, string)
	local steps, t = {}, 0
	local kind = math.random()
	if kind < 0.55 then
		for _ = 1, math.random(3, 7) do
			table.insert(steps, { t, if math.random() < 0.6 then 0.08 else 0.55 })
			t += 0.04 + math.random() * 0.08
			table.insert(steps, { t, 1 })
			t += 0.03 + math.random() * 0.1
		end
	elseif kind < 0.8 then
		table.insert(steps, { 0, 0 })
		t = 0.4 + math.random() * 1.1
		for _ = 1, math.random(2, 3) do
			table.insert(steps, { t, 0.7 })
			t += 0.05 + math.random() * 0.06
			table.insert(steps, { t, 0.05 })
			t += 0.06 + math.random() * 0.1
		end
	else
		for _ = 1, math.random(4, 8) do
			table.insert(steps, { t, 0.4 + math.random() * 0.4 })
			t += 0.06 + math.random() * 0.08
		end
	end
	table.insert(steps, { t, 1 })
	return steps, if kind < 0.55 then "FlickerBuzz" else "LightFlicker"
end

local function trackLight(d: Instance)
	if not d:IsA("Light") or flick[d] then
		return
	end
	local part = d.Parent
	if not (part and part:IsA("BasePart") and part:GetAttribute("Flicker") == true) then
		return
	end
	flick[d] = { light = d, part = part, base = d.Brightness, written = d.Brightness, level = 1, next = os.clock() + rnd(1, 8) }
end

local function setLevel(s: { [string]: any }, lv: number)
	s.level = lv
	local b = s.base * lv
	s.light.Brightness = b
	s.written = b
end

-- back to the base, no burst pending (far, unpowered, teardown)
local function rest(s: { [string]: any })
	s.steps = nil
	if s.level ~= 1 then
		setLevel(s, 1)
	end
end

local function stepLight(s: { [string]: any }, now: number, cam: Vector3)
	local l = s.light :: Light
	if math.abs(l.Brightness - s.written) > 1e-3 then
		s.base, s.written = l.Brightness, l.Brightness -- someone else set it (grade, power): the new base
	end
	if not l.Enabled then
		if s.steps then
			s.next = now + gap()
		end
		rest(s)
		return
	end
	if not s.steps and now >= s.next then
		local sound
		s.steps, sound = burst()
		s.start, s.i = now, 1
		if (s.part.Position - cam).Magnitude < 45 then
			Sfx.play(sound, s.part.Position)
		end
	end
	if s.steps then
		local step = s.steps[s.i]
		while step and now - s.start >= step[1] do
			setLevel(s, step[2])
			s.i += 1
			step = s.steps[s.i]
		end
		if not step then
			s.steps = nil
			s.next = now + gap()
			setLevel(s, 1)
		end
	end
end

-- ---------------------------------------------------------------- lifecycle

local function cullPass(cam: Vector3)
	local dScale = Quality.distanceScale()
	table.clear(active)
	for d, e in entries do
		local cf, size = if e.built then e.cf else d.CFrame, if e.built then e.size else d.Size
		local dist = boxDist(cf, size, cam)
		if e.kind == "Arcs" then
			local to = d:GetAttribute("To")
			if typeof(to) == "Vector3" then
				dist = math.min(dist, (to - cam).Magnitude)
			end
		end
		local reach = (if SHORT[e.kind] then NEAR else FAR) * dScale
		local want = d:GetAttribute("Off") ~= true and (dist < reach or (e.on and dist < reach + HYST))
		if want and not e.built then
			build(e)
		end
		if e.built and want ~= e.on then
			setOn(e, want)
		end
		if e.on and e.tick then
			table.insert(active, e)
		end
	end
	for _, s in nearLights do
		if (s.part.Position - cam).Magnitude > FLICKER_RANGE * dScale then
			rest(s)
		end
	end
	table.clear(nearLights)
	for l, s in flick do
		if not l.Parent then
			flick[l] = nil
		elseif (s.part.Position - cam).Magnitude <= FLICKER_RANGE * dScale then
			table.insert(nearLights, s)
		end
	end
end

local function teardown()
	for _, c in conns do
		c:Disconnect()
	end
	table.clear(conns)
	for _, s in flick do
		if s.light.Parent then
			rest(s)
		end
	end
	table.clear(flick)
	table.clear(nearLights)
	table.clear(entries)
	table.clear(active)
	table.clear(pool)
	if folder then
		folder:Destroy()
		folder = nil
	end
	isLab, hookedFX, hookedLights = false, false, false
end

local function setup()
	isLab = true
	rateScale = if Quality.perf() then 1 else math.max(Quality.scale(), 0.5) -- (PerfMode scales world emitters itself)
	local f = Instance.new("Folder")
	f.Name = "LabFX"
	f.Parent = workspace
	folder = f
	local check = 0
	table.insert(conns, RunService.Heartbeat:Connect(function(dt)
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local at = cam.CFrame.Position
		check -= dt
		if check <= 0 then
			check = CULL_EVERY
			cullPass(at)
		end
		local now = os.clock()
		for _, e in active do
			e.tick(e, now, dt)
		end
		for _, s in nearLights do
			stepLight(s, now, at)
		end
		stepSparks(dt)
	end))
end

-- hook a folder of Level1 once it exists (the place may stream it in after Level1)
local function hook(lv: Instance)
	if not hookedFX then
		local fx = lv:FindFirstChild("FX")
		if fx then
			hookedFX = true
			for _, d in fx:GetDescendants() do
				track(d)
			end
			table.insert(conns, fx.DescendantAdded:Connect(track))
			table.insert(conns, fx.DescendantRemoving:Connect(untrack))
		end
	end
	if not hookedLights then
		local lights = lv:FindFirstChild("Lights")
		if lights then
			hookedLights = true
			for _, d in lights:GetDescendants() do
				trackLight(d)
			end
			table.insert(conns, lights.DescendantAdded:Connect(trackLight))
			table.insert(conns, lights.DescendantRemoving:Connect(function(d)
				if d:IsA("Light") then
					flick[d] = nil
				end
			end))
		end
	end
end

function LabFX.start()
	task.spawn(function()
		while true do
			local map = workspace:FindFirstChild("Map")
			local lv = map and map:FindFirstChild("Level1")
			if lv ~= level then
				teardown()
				level = lv
			end
			if lv and not isLab and lv:GetAttribute("Map") == "Lab" then
				setup()
			end
			if lv and isLab and not (hookedFX and hookedLights) then
				hook(lv)
			end
			task.wait(1)
		end
	end)
end

return LabFX
