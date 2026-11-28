-- Mystery box moving away (user 2026-11-25: "more VFX when it floats up, real crows flying off, not just particles").
-- Layers, per vault/models-vfx.md: ground (a dust ring kicked out + a gold light pool that dies), the crate (grit and
-- flakes falling off it, a smoke trail it drags up, embers seeping from the seams, its own flickering light), crows (real
-- meshes from ReplicatedStorage.CrowMesh, wings flapped about the shoulders) circling it on the way up, and the top
-- (a flash, a black smoke puff, slow falling feathers, sparks, the whole flock scattering into the dark).
-- World/MysteryBox: local fx = BoxLift.start(spotPos, crateCF, crateSize); fx.update(cf, t) each frame; fx.finish(pos).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Fx = require(script.Parent.Parent.FX.Fx)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Settings = require(script.Parent.Parent.Settings)

local BoxLift = {}

local SMOKE_TEX = "rbxassetid://13012348654" -- Grid8x8 dense photographic puffs (its own sheet, user 2026-11-27)
local FLAKE_TEX = "rbxassetid://74722404292384" -- Grid2x2 torn flakes (World/Mist ash)
local SPARK_TEX = "rbxasset://textures/particles/sparkles_main.dds"
local GOLD, DEEP = Color3.fromRGB(255, 206, 128), Color3.fromRGB(255, 138, 52)
local DUST = Color3.fromRGB(96, 92, 84)
local SOOT = Color3.fromRGB(30, 28, 30)
local SHOULDER = Vector3.new(0.2, 0.06, -0.12)

local function seq(...)
	local list = {}
	for i, k in { ... } do
		list[i] = NumberSequenceKeypoint.new(k[1], k[2])
	end
	return NumberSequence.new(list)
end

local function smoke(props)
	props.Texture = SMOKE_TEX
	props.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid8x8
	props.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	props.Rotation = props.Rotation or NumberRange.new(0, 360)
	props.RotSpeed = props.RotSpeed or NumberRange.new(-25, 25)
	return Fx.emitter(props)
end
local function flakes(props)
	props.Texture = FLAKE_TEX
	props.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
	props.FlipbookMode = Enum.ParticleFlipbookMode.Random
	props.Rotation = NumberRange.new(0, 360)
	props.RotSpeed = props.RotSpeed or NumberRange.new(-180, 180)
	return Fx.emitter(props)
end

-- ground: a ring of dust pushed out flat from under the crate
local RING = smoke({
	Color = ColorSequence.new(DUST), LightInfluence = 0.7, LightEmission = 0,
	Size = seq({ 0, 1.2 }, { 1, 4.2 }), Transparency = seq({ 0, 0.55 }, { 0.5, 0.75 }, { 1, 1 }),
	Lifetime = NumberRange.new(1.2, 2.2), Speed = NumberRange.new(9, 15), Drag = 3,
	Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
	ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward, Acceleration = Vector3.new(0, 0.6, 0),
})
-- the crate: grit raining off it, a dragged smoke trail, embers out of the seams
local GRIT = flakes({
	Color = ColorSequence.new(Color3.fromRGB(58, 52, 46)), LightInfluence = 1,
	Size = NumberSequence.new(0.14, 0.22), Transparency = seq({ 0, 0 }, { 0.8, 0 }, { 1, 1 }),
	Lifetime = NumberRange.new(0.9, 1.5), Speed = NumberRange.new(0, 1), SpreadAngle = Vector2.new(180, 180),
	Acceleration = Vector3.new(0, -30, 0), Rate = 34,
	Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
})
local TRAIL = smoke({
	Color = ColorSequence.new(Color3.fromRGB(70, 66, 62), Color3.fromRGB(38, 36, 38)), LightInfluence = 0.5,
	Size = seq({ 0, 1.0 }, { 1, 3.6 }), Transparency = seq({ 0, 1 }, { 0.15, 0.72 }, { 1, 1 }),
	Lifetime = NumberRange.new(1.6, 2.6), Speed = NumberRange.new(0.3, 1.2), SpreadAngle = Vector2.new(60, 60),
	Acceleration = Vector3.new(0, -1.2, 0), Drag = 0.8, Rate = 16,
	Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
})
local SEEP = Fx.emitter({
	Texture = SPARK_TEX, Color = ColorSequence.new(GOLD, DEEP), LightEmission = 1, LightInfluence = 0,
	Size = seq({ 0, 0.06 }, { 0.2, 0.14 }, { 1, 0 }), Transparency = seq({ 0, 1 }, { 0.1, 0.1 }, { 1, 1 }),
	Lifetime = NumberRange.new(0.7, 1.4), Speed = NumberRange.new(0.5, 2.5), SpreadAngle = Vector2.new(180, 180),
	Acceleration = Vector3.new(0, -6, 0), Drag = 0.6, Rate = 20,
	Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
})
-- the top: soot puff, slow feathers, sparks
local PUFF = smoke({
	Color = ColorSequence.new(SOOT), LightInfluence = 0.3,
	Size = seq({ 0, 2.0 }, { 1, 6.5 }), Transparency = seq({ 0, 0.25 }, { 0.6, 0.6 }, { 1, 1 }),
	Lifetime = NumberRange.new(1.4, 2.4), Speed = NumberRange.new(5, 11), SpreadAngle = Vector2.new(180, 180), Drag = 2.5,
})
local DRIFT = flakes({
	Color = ColorSequence.new(Color3.fromRGB(22, 22, 24)), LightInfluence = 1,
	Size = NumberSequence.new(0.42, 0.3), Transparency = seq({ 0, 0 }, { 0.85, 0.1 }, { 1, 1 }),
	Lifetime = NumberRange.new(3.5, 5.5), Speed = NumberRange.new(2, 7), SpreadAngle = Vector2.new(180, 180),
	Acceleration = Vector3.new(0, -2.2, 0), Drag = 1.6, RotSpeed = NumberRange.new(-90, 90),
})
local SPARKS = Fx.emitter({
	Texture = SPARK_TEX, Color = ColorSequence.new(Color3.fromRGB(255, 240, 205), DEEP), LightEmission = 1, LightInfluence = 0,
	Orientation = Enum.ParticleOrientation.VelocityParallel,
	Size = seq({ 0, 0.18 }, { 1, 0 }), Squash = seq({ 0, 1.6 }, { 1, 2.2 }), Transparency = seq({ 0, 0 }, { 0.7, 0.2 }, { 1, 1 }),
	Lifetime = NumberRange.new(0.4, 0.9), Speed = NumberRange.new(10, 22), SpreadAngle = Vector2.new(180, 180),
	Acceleration = Vector3.new(0, -26, 0), Drag = 1.4,
})

local function part(size, cf)
	local p = Instance.new("Part")
	p.Name = "BoxLiftFX"
	p.Size, p.CFrame, p.Transparency = size, cf, 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = Fx.folder
	return p
end

local function add(template, parent, rateK)
	local e = template:Clone()
	if rateK then
		e.Rate *= rateK
	end
	e.Parent = parent
	return e
end

-- ------------------------------------------------------------------ crows
local flock = {} -- { body, wl, wr, parts, s, pos, vel, phase, mode, born, life, orbit }
local stepConn

local function newCrow(scale)
	local src = ReplicatedStorage:FindFirstChild("CrowMesh")
	if not src then
		return nil
	end
	local c = { s = scale, parts = {}, phase = math.random() * 6, born = os.clock() }
	for key, name in { body = "CrowFly", wl = "CrowWingL", wr = "CrowWingR" } do
		local m = src[name]:Clone()
		if scale ~= 1 then
			m:ScaleTo(scale)
		end
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				table.insert(c.parts, p)
				p.Transparency = 1
			end
		end
		m.Parent = Fx.folder
		c[key] = m
	end
	return c
end

local function pose(c, cf, flap)
	local s = c.s
	c.body:PivotTo(cf)
	c.wr:PivotTo(cf * CFrame.new(SHOULDER.X * s, SHOULDER.Y * s, SHOULDER.Z * s) * CFrame.Angles(0, 0, flap))
	c.wl:PivotTo(cf * CFrame.new(-SHOULDER.X * s, SHOULDER.Y * s, SHOULDER.Z * s) * CFrame.Angles(0, 0, -flap))
end

local function setAlpha(c, a)
	for _, p in c.parts do
		p.Transparency = a
	end
end

local function kill(c)
	for _, k in { "body", "wl", "wr" } do
		if c[k] then
			c[k]:Destroy()
		end
	end
end

local function step(dt)
	local now = os.clock()
	for i = #flock, 1, -1 do
		local c = flock[i]
		local age = now - c.born
		local flapRate = c.mode == "orbit" and 13 or 16
		c.phase += dt * flapRate
		if c.mode == "orbit" then
			local o = c.orbit
			o.a += o.w * dt
			local centre = o.centre()
			local want = centre + Vector3.new(math.cos(o.a) * o.r, o.h + math.sin(now * 2.3 + o.a) * 0.6, math.sin(o.a) * o.r)
			c.vel = (want - c.pos) / math.max(dt, 1e-3)
			c.pos = want
			setAlpha(c, math.clamp(1 - age / 0.35, 0, 1))
		else
			-- flee: speed up and away, a little lift, a slow turn; fade out at the end
			local dir = c.vel.Unit
			local turn = CFrame.fromAxisAngle(Vector3.yAxis, c.turn * dt)
			c.vel = turn:VectorToWorldSpace(c.vel) + (dir * 16 + Vector3.new(0, 4, 0)) * dt
			if c.vel.Magnitude > 34 then
				c.vel = c.vel.Unit * 34
			end
			c.pos += c.vel * dt
			local left = c.life - age
			setAlpha(c, left < 0.6 and 1 - left / 0.6 or 0)
			if left <= 0 then
				kill(c)
				table.remove(flock, i)
				continue
			end
		end
		local flat = Vector3.new(c.vel.X, c.vel.Y * 0.5, c.vel.Z)
		local fwd = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
		local bank = c.mode == "orbit" and -0.5 * math.sign(c.orbit.w) or c.turn * -0.35
		local cf = CFrame.lookAt(c.pos, c.pos + fwd) * CFrame.Angles(0, 0, bank)
		pose(c, cf, math.sin(c.phase) * 0.95 + 0.15)
	end
	if #flock == 0 and stepConn then
		stepConn:Disconnect()
		stepConn = nil
	end
end

local function track(c)
	table.insert(flock, c)
	if not stepConn then
		stepConn = RunService.RenderStepped:Connect(step)
	end
end

local function flee(c, from)
	local out = c.pos - from
	out = Vector3.new(out.X, 0, out.Z)
	out = out.Magnitude > 0.1 and out.Unit or CFrame.Angles(0, math.random() * 6.28, 0).LookVector
	c.mode = "flee"
	c.vel = out * (9 + math.random() * 5) + Vector3.new(0, 4 + math.random() * 5, 0)
	c.turn = (math.random() - 0.5) * 1.2
	c.born, c.life = os.clock(), 2.6 + math.random() * 1.4
end

-- ------------------------------------------------------------------ the lift
function BoxLift.start(ground: Vector3, crate: CFrame, size: Vector3)
	local full = Settings.get("Particles") ~= false
	local k = full and 1 or 0.4
	local fx = {}
	-- ground: dust ring + a gold light pool that dies away
	local base = part(Vector3.new(size.X + 1, 0.4, size.Z + 1), CFrame.new(ground + Vector3.new(0, 0.3, 0)))
	add(RING, base):Emit(math.floor(30 * k))
	local pool = Instance.new("PointLight")
	pool.Color, pool.Range, pool.Brightness, pool.Shadows = GOLD, 16, 2.2, false
	pool.Parent = base
	TweenService:Create(pool, TweenInfo.new(1.8, Enum.EasingStyle.Quad), { Brightness = 0 }):Play()
	task.delay(3, base.Destroy, base)
	-- the crate's own emitters + light, carried with it
	local body = part(Vector3.new(size.X * 0.9, size.Y * 0.4, size.Z * 0.9), crate)
	local grit, trail, seep = add(GRIT, body, k), add(TRAIL, body, k), add(SEEP, body, k)
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness, glow.Shadows = GOLD, 14, 1.4, false
	glow.Parent = body
	-- three crows swoop in and circle the crate as it rises
	local centre = crate.Position
	local crows = {}
	for i = 1, 3 do
		local c = newCrow(0.8 + math.random() * 0.25)
		if c then
			local a = i * 2.1
			c.mode = "orbit"
			c.orbit = { a = a, w = (i % 2 == 0 and -1 or 1) * (2.0 + math.random() * 0.6), r = 4 + math.random() * 1.5, h = 1.5 + i * 0.9,
				centre = function() return centre end }
			c.pos = centre + Vector3.new(math.cos(a) * 6, 8, math.sin(a) * 6)
			c.vel = Vector3.new(0, -1, 0)
			track(c)
			table.insert(crows, c)
		end
	end

	function fx.update(cf: CFrame, t: number)
		body.CFrame = cf * CFrame.new(0, -size.Y * 0.3, 0)
		centre = cf.Position
		glow.Brightness = (1.4 - t * 1.0) * (0.75 + 0.35 * math.sin(os.clock() * 23) * math.sin(os.clock() * 7))
		trail.Rate = TRAIL.Rate * k * (0.6 + t)
		grit.Rate = GRIT.Rate * k * (1 - t * 0.7)
	end

	function fx.finish(at: Vector3)
		grit.Enabled, trail.Enabled, seep.Enabled = false, false, false
		glow:Destroy()
		task.delay(3, body.Destroy, body)
		local top = part(Vector3.one, CFrame.new(at))
		add(PUFF, top):Emit(math.floor(20 * k))
		add(DRIFT, top):Emit(math.floor(30 * k))
		add(SPARKS, top):Emit(math.floor(26 * k))
		local flash = Instance.new("PointLight")
		flash.Color, flash.Range, flash.Brightness, flash.Shadows = Color3.fromRGB(255, 226, 170), 38, 5, false
		flash.Parent = top
		TweenService:Create(flash, TweenInfo.new(0.55, Enum.EasingStyle.Quad), { Brightness = 0 }):Play()
		task.delay(6, top.Destroy, top)
		-- the circling crows break off, five more burst out of the puff
		for _, c in crows do
			flee(c, at)
		end
		for i = 1, (full and 5 or 3) do
			local c = newCrow(0.75 + math.random() * 0.35)
			if c then
				local a = i * 1.26 + math.random() * 0.5
				c.pos = at + Vector3.new(math.cos(a) * 0.8, math.random() * 0.6, math.sin(a) * 0.8)
				flee(c, at)
				c.born = os.clock() -- visible at once (orbit crows fade in, these pop out of the smoke)
				setAlpha(c, 0)
				track(c)
			end
		end
		for i = 1, 3 do
			task.delay(0.15 + i * 0.35, function()
				Sfx.play("CrowCaw", at + Vector3.new(math.random(-6, 6), 3, math.random(-6, 6)))
			end)
		end
		Sfx.play("CrowFlap", at)
	end

	return fx
end

return BoxLift
