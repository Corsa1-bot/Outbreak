-- Mystery box light + particles (World/MysteryBox calls these). No discs or cylinders: soft sheets of light leaking from
-- the lid seams and fanning out of the opening (Beams that fade to nothing), streaked sparks, embers and dust in the
-- light, ribbons wound round the revealed gun.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Fx = require(script.Parent.Parent.FX.Fx)

local BoxFX = {}

local GOLD, DEEP = Color3.fromRGB(255, 206, 128), Color3.fromRGB(255, 138, 52)
local SPARK_TEX = "rbxasset://textures/particles/sparkles_main.dds"

local function seq(...)
	local list = {}
	for i, k in { ... } do
		list[i] = NumberSequenceKeypoint.new(k[1], k[2])
	end
	return NumberSequence.new(list)
end

local EMBERS = Fx.emitter({
	Texture = SPARK_TEX, Color = ColorSequence.new(GOLD, DEEP), LightEmission = 1, LightInfluence = 0,
	Size = seq({ 0, 0.05 }, { 0.2, 0.13 }, { 1, 0 }), Transparency = seq({ 0, 1 }, { 0.15, 0.1 }, { 0.7, 0.35 }, { 1, 1 }),
	Lifetime = NumberRange.new(1.6, 3.2), Speed = NumberRange.new(0.6, 1.8), SpreadAngle = Vector2.new(22, 22),
	Acceleration = Vector3.new(0, 0.5, 0), Drag = 0.4, RotSpeed = NumberRange.new(-60, 60), Rate = 5,
})
local DUST = Fx.emitter({
	Color = ColorSequence.new(GOLD), LightEmission = 0.5, LightInfluence = 0,
	Size = seq({ 0, 0.4 }, { 1, 1.8 }), Transparency = seq({ 0, 1 }, { 0.3, 0.93 }, { 1, 1 }),
	Lifetime = NumberRange.new(2, 3.5), Speed = NumberRange.new(0.5, 1.4), SpreadAngle = Vector2.new(30, 30),
	Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-15, 15), Rate = 7,
})
local STREAK = Fx.emitter({
	Texture = SPARK_TEX, Color = ColorSequence.new(Color3.fromRGB(255, 240, 205), DEEP), LightEmission = 1, LightInfluence = 0,
	Orientation = Enum.ParticleOrientation.VelocityParallel,
	Size = seq({ 0, 0.16 }, { 1, 0 }), Squash = seq({ 0, 1.6 }, { 1, 2.2 }), Transparency = seq({ 0, 0 }, { 0.7, 0.2 }, { 1, 1 }),
	Lifetime = NumberRange.new(0.35, 0.8), Speed = NumberRange.new(8, 19), SpreadAngle = Vector2.new(38, 38),
	Acceleration = Vector3.new(0, -26, 0), Drag = 1.5,
})
local WISP = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(120, 92, 60), Color3.fromRGB(40, 34, 30)), LightInfluence = 0.4, LightEmission = 0.1,
	Size = seq({ 0, 0.3 }, { 0.5, 1.1 }, { 1, 1.8 }), Transparency = seq({ 0, 1 }, { 0.2, 0.75 }, { 1, 1 }),
	Lifetime = NumberRange.new(1, 1.9), Speed = NumberRange.new(2, 4.5), SpreadAngle = Vector2.new(20, 20), Drag = 1.2,
	Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-70, 70),
})

local function host(cf)
	local p = Instance.new("Part")
	p.Name = "BoxLight"
	p.Size = Vector3.one * 0.1
	p.Transparency = 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.CFrame = cf
	p.Parent = Fx.folder
	return p
end

local function point(part, at)
	local a = Instance.new("Attachment")
	a.Position = at
	a.Parent = part
	return a
end

-- a sheet of light from a to b (part space), bright at the foot and gone at the tip
local function sheet(part, a, b, w0, w1, strength, color)
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = point(part, a), point(part, b)
	beam.Width0, beam.Width1 = w0, w1
	beam.FaceCamera = true
	beam.Segments = 12
	beam.Texture = "rbxassetid://80374982610574" -- the lamp shaft (World/Mist): soft across
	beam.TextureMode, beam.TextureLength, beam.TextureSpeed = Enum.TextureMode.Stretch, 1, 0
	beam.LightEmission, beam.LightInfluence = 1, 0
	beam.Color = ColorSequence.new(color or GOLD, DEEP)
	beam:SetAttribute("Strength", strength)
	beam.Parent = part
	return beam
end

local function fade(beam, k)
	local s = math.clamp((beam:GetAttribute("Strength") or 0.3) * k, 0, 1)
	beam.Transparency = seq({ 0, 1 - s }, { 0.25, 1 - s * 0.55 }, { 0.6, 1 - s * 0.18 }, { 1, 1 })
end

local function emit(template, att, count)
	local e = template:Clone()
	e.Parent = att
	if count then
		e:Emit(count)
		task.delay(e.Lifetime.Max + 0.3, e.Destroy, e)
	else
		e.Enabled = true
	end
	return e
end

-- The live box. cf = spot (front -Z), size = its length / depth, top = height of the opening.
-- Returns { open(on), tick(), reveal(gunModel), burst(), step(now), destroy() }.
function BoxFX.new(cf: CFrame, long: number, deep: number, top: number)
	local part = host(cf)
	local fx = { openK = 0, target = 0, flash = 0 }
	local x, z = long / 2 - 0.35, deep / 2 - 0.15
	local idle, out = {}, {}
	-- idle: light leaking flat out of the lid seam, front and back, and up past the corners; a thin tall glow to find it by
	for i = -2, 2 do
		for _, side in { -1, 1 } do
			table.insert(idle, sheet(part, Vector3.new(i * x / 2.4, top - 0.12, z * side), Vector3.new(i * x / 2, top + 0.35 + (i % 2) * 0.25, (z + 1.1) * side), 0.5, 1.2, 0.3))
		end
	end
	local tall = {}
	for i = -1, 1 do
		table.insert(tall, sheet(part, Vector3.new(i * 0.9, top, 0), Vector3.new(i * 2.2, top + 62, i * 1.4), 0.9, 5, 0.16))
	end
	-- open: sheets standing on the edge of the opening, leaning outward like light through a trapdoor
	for i = -3, 3 do
		local k = i / 3
		table.insert(out, sheet(part, Vector3.new(k * x, top - 0.3, z * 0.8), Vector3.new(k * (x + 1.6), top + 5.2, z + 1.7), 0.8, 2.6, 0.2))
		table.insert(out, sheet(part, Vector3.new(k * x, top - 0.3, -z * 0.8), Vector3.new(k * (x + 1.6), top + 4.6, -z - 1.7), 0.8, 2.6, 0.2))
	end
	for _, side in { -1, 1 } do
		table.insert(out, sheet(part, Vector3.new(x * side, top - 0.3, 0), Vector3.new((x + 2.2) * side, top + 5, 0), 1.4, 3, 0.22))
	end
	local centre = point(part, Vector3.new(0, top, 0))
	local ends = { point(part, Vector3.new(x * 0.6, top, 0)), point(part, Vector3.new(-x * 0.6, top, 0)) }
	local steady = { emit(EMBERS, centre), emit(EMBERS, ends[1]), emit(EMBERS, ends[2]) }
	local dust = { emit(DUST, ends[1]), emit(DUST, ends[2]) }
	for _, d in dust do
		d.Rate = 0
	end

	function fx.open(on: boolean)
		fx.target = on and 1 or 0
		for _, d in dust do
			d.Rate = on and 9 or 0
		end
		for _, e in steady do
			e.Rate = on and 16 or 5
		end
		if on then
			for _, a in ends do
				emit(STREAK, a, 14)
				emit(WISP, a, 5)
			end
			fx.flash = 1
		end
	end
	-- a model swap
	function fx.tick()
		fx.flash = math.max(fx.flash, 0.45)
		emit(STREAK, ends[math.random(2)], 3)
	end
	function fx.burst()
		emit(STREAK, centre, 34)
		emit(WISP, centre, 12)
		fx.flash = 1.4
	end
	-- two ribbons wind up round the chosen gun, then let go
	function fx.reveal(at: Vector3, color: Color3?)
		fx.burst()
		for k = 0, 1 do
			local p = host(CFrame.new(at))
			local a0, a1 = point(p, Vector3.new(0, 0.07, 0)), point(p, Vector3.new(0, -0.07, 0))
			local trail = Instance.new("Trail")
			trail.Attachment0, trail.Attachment1 = a0, a1
			trail.Lifetime = 0.45
			trail.LightEmission, trail.LightInfluence = 1, 0
			trail.Color = ColorSequence.new(color or GOLD, DEEP)
			trail.Transparency = seq({ 0, 0.1 }, { 0.5, 0.5 }, { 1, 1 })
			trail.WidthScale = seq({ 0, 1 }, { 1, 0 })
			trail.Parent = p
			local start = os.clock()
			local conn
			conn = RunService.RenderStepped:Connect(function()
				local t = (os.clock() - start) / 1.5
				if t >= 1 then
					conn:Disconnect()
					task.delay(0.6, p.Destroy, p)
					return
				end
				local turn = t * 13 + k * math.pi
				local r = 1.15 * (1 - t * 0.35)
				p.CFrame = CFrame.new(at + cf:VectorToWorldSpace(Vector3.new(math.cos(turn) * r * 1.3, -0.9 + 1.9 * t, math.sin(turn) * r * 0.8)))
					* CFrame.Angles(0, -turn, 0)
			end)
		end
	end

	function fx.step(now: number, dt: number)
		fx.openK += (fx.target - fx.openK) * (1 - math.exp(-5 * dt))
		fx.flash *= math.exp(-4.5 * dt)
		for i, b in idle do
			fade(b, (0.65 + 0.35 * math.sin(now * 1.1 + i * 1.9)) * (1 - 0.7 * fx.openK) + fx.flash * 0.4)
		end
		for i, b in tall do
			fade(b, 0.8 + 0.25 * math.sin(now * 0.7 + i * 2.1) + fx.flash * 0.5)
		end
		for i, b in out do
			-- each sheet breathes and leans on its own, like light through moving dust
			fade(b, fx.openK * (0.8 + 0.35 * math.sin(now * 2.3 + i * 1.3)) + fx.flash * 0.5 * fx.openK)
			b.CurveSize0 = math.sin(now * 0.9 + i) * 0.5
		end
	end
	function fx.destroy()
		part:Destroy()
	end
	fx.step(os.clock(), 0)
	return fx
end

return BoxFX
