-- Map 2, the Sub-Level B hatch opening after the round-15 boss (user 2026-12-17: "add more vfx, sound ... it slides open
-- with the vfx and dust flies out the sides and up the stairs into the players faces"). Driven by World/Progress off the
-- replicated SealOpenAt (server time); the slab itself moves on the server (Services/Progress, same Config times).
-- Timeline, s from SealOpenAt (Config.SealUnseat 1.3, SealJudder 2.2, SealMove 3.0 -> slam at 5.2):
--   0.0 WHEEL   the hand-wheel spins by itself, lamps stutter down, a hull groan, grit sifts off the ceiling
--   1.3 UNSEAT  the bolts let go: an air burst, thin dust jets out of the seam on all four sides, the lamps drop out
--   2.2 SLIDE   grind + sparks along the slot, stale dust boils out of the widening gap and over both sides, a cold light
--               comes up from below; 2.9 the GUST: trapped air blows up the stair, into the face of whoever is near it
--   5.2 SLAM    the slab hits its stop: boom, a wide dust burst, sparks, chips, lamps strobe, plaster falls
--   5.2-9 LINGER haze rolls off the stair, motes, lamps settle
-- Studio: server `DevSeal = "open" | "reset"`; client DevFxFreeze = s holds the timeline for stills.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Progress)
local Kit = require(script.Parent.Parent.Boss.Kit)
local Room = require(script.Parent.Parent.Boss.Room)
local DustPuff = require(script.Parent.Parent.FX.DustPuff)
local Quality = require(script.Parent.Parent.FX.Quality)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Settings = require(script.Parent.Parent.Settings)

local rng = Kit.rng
local seq = Kit.seq
local T_UNSEAT = Config.SealUnseat
local T_SLIDE = Config.SealJudder
local T_GUST = T_SLIDE + 0.7
local T_SLAM = T_SLIDE + Config.SealMove
local T_END = T_SLAM + 4
local FAR = 130 -- studs: past this only the sounds play

local DUST = Color3.fromRGB(176, 166, 148)
local DUST_DARK = Color3.fromRGB(112, 104, 92)
local SPECK = Color3.fromRGB(220, 208, 184)
local COLD = Color3.fromRGB(150, 214, 205)
local MIST, WISPS = Kit.TEX.mist, Kit.TEX.wisps

local function k01(t: number, a: number, b: number): number
	return math.clamp((t - a) / (b - a), 0, 1)
end

-- ---------------------------------------------------------------- particles (grey-brown stale dust, never smoke-black)
-- thin fast jets out of the seam
local JET = {
	Texture = MIST, Color = ColorSequence.new(SPECK, DUST), Size = seq(0, 0.35, 0.3, 1.5, 1, 3.4),
	Transparency = seq(0, 0.25, 0.35, 0.55, 1, 1), Lifetime = NumberRange.new(0.55, 1.1), Speed = NumberRange.new(11, 20), Drag = 4.5,
	SpreadAngle = Vector2.new(16, 16), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60),
	Acceleration = Vector3.new(0, 1, 0), LightEmission = 0.1, LightInfluence = 0.5,
}
-- the body: big slow puffs boiling out of the gap
local BOIL = {
	Texture = MIST, Color = ColorSequence.new(DUST, DUST_DARK), Size = seq(0, 1.6, 0.35, 4.6, 1, 8),
	Transparency = seq(0, 1, 0.1, 0.4, 0.5, 0.66, 1, 1), Lifetime = NumberRange.new(1.8, 3.2), Speed = NumberRange.new(4, 9), Drag = 1.6,
	SpreadAngle = Vector2.new(34, 34), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-22, 22),
	Acceleration = Vector3.new(0, -0.8, 0), LightEmission = 0.08, LightInfluence = 0.55,
}
-- curling wisps in it, so it moves inside itself
local CURL = {
	Texture = WISPS, Color = ColorSequence.new(SPECK), Size = seq(0, 1.4, 1, 6.5), Transparency = seq(0, 1, 0.15, 0.55, 0.6, 0.78, 1, 1),
	Lifetime = NumberRange.new(1.4, 2.2), Speed = NumberRange.new(6, 12), Drag = 2, SpreadAngle = Vector2.new(28, 28),
	Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40), LightEmission = 0.1, LightInfluence = 0.5,
}
-- grit and motes carried along
local GRIT = {
	Texture = MIST, Color = ColorSequence.new(SPECK), Size = NumberSequence.new(0.1, 0.05), Transparency = seq(0, 0.1, 0.7, 0.35, 1, 1),
	Lifetime = NumberRange.new(1.4, 3.4), Speed = NumberRange.new(6, 17), Drag = 1.7, SpreadAngle = Vector2.new(42, 42),
	Acceleration = Vector3.new(0, -2.2, 0), LightEmission = 0.2, LightInfluence = 0.6,
}
-- the gust: a wall of dust thrown up the stair
local WALL = {
	Texture = MIST, Color = ColorSequence.new(DUST, DUST_DARK), Size = seq(0, 2, 0.4, 6, 1, 10),
	Transparency = seq(0, 0.6, 0.1, 0.3, 0.5, 0.6, 1, 1), Lifetime = NumberRange.new(1.5, 2.7), Speed = NumberRange.new(15, 30), Drag = 2.1,
	SpreadAngle = Vector2.new(24, 24), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-30, 30),
	Acceleration = Vector3.new(0, -1, 0), LightEmission = 0.08, LightInfluence = 0.5,
}
-- what reaches the eye: born 8 studs off, gone as it passes
local FACE = {
	Texture = MIST, Color = ColorSequence.new(SPECK, DUST), Size = seq(0, 1.2, 1, 5), Transparency = seq(0, 1, 0.25, 0.62, 0.7, 0.72, 1, 1),
	Lifetime = NumberRange.new(0.5, 0.85), Speed = NumberRange.new(9, 14), Drag = 0.6, SpreadAngle = Vector2.new(22, 22),
	Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-50, 50), LightEmission = 0.08, LightInfluence = 0.5,
}
local FACE_GRIT = {
	Texture = MIST, Color = ColorSequence.new(SPECK), Size = NumberSequence.new(0.07, 0.04), Transparency = seq(0, 0.2, 1, 0.8),
	Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(16, 26), SpreadAngle = Vector2.new(28, 28), LightEmission = 0.2, LightInfluence = 0.6,
}
-- haze that stays over the stair
local HAZE = {
	Texture = MIST, Color = ColorSequence.new(DUST), Size = seq(0, 5, 1, 10), Transparency = seq(0, 1, 0.3, 0.8, 0.7, 0.84, 1, 1),
	Lifetime = NumberRange.new(2.6, 3.8), Speed = NumberRange.new(0.6, 1.8), SpreadAngle = Vector2.new(60, 60), Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-8, 8), LightEmission = 0.06, LightInfluence = 0.6,
}

-- a box in the hatch's own space that throws particles out of its Top face; rate 0 until a phase sets it
local function source(cf: CFrame, size: Vector3, list)
	local p = Kit.part("SealSrc", size, cf)
	p.Transparency = 1
	local out = { part = p, e = {} }
	for name, props in list do
		local e = Kit.emitter(props, props.Texture == WISPS and "4x4" or "2x2")
		e.EmissionDirection = Enum.NormalId.Top
		e.Rate = 0
		e.Enabled = true
		e.Parent = p
		out.e[name] = e
	end
	return out
end

-- a CFrame at pos whose Top looks along dir, its X along `along`
local function aim(pos: Vector3, dir: Vector3, along: Vector3): CFrame
	local up = dir.Unit
	local x = (along - up * along:Dot(up)).Unit
	return CFrame.fromMatrix(pos, x, up)
end

-- a light made dark and raised later stays dark until it is toggled (lessons/vfx 2026-12-14)
local function coldLight(pos: Vector3, range: number): PointLight
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = COLD, range, 0.05, false
	l.Parent = Kit.host(CFrame.new(pos), T_END + 1)
	task.delay(0.1, function()
		l.Enabled = false
		task.wait()
		l.Enabled = true
	end)
	return l
end

-- soft cold shafts standing up out of the gap
local function shafts(H: CFrame, size: Vector3)
	local host = Kit.part("SealShafts", Vector3.one * 0.2, H)
	host.Transparency = 1
	local list = {}
	for i = 1, 4 do
		local z = -size.Z * 0.5 + size.Z * (i - 0.4 + rng:NextNumber(-0.15, 0.15)) / 4
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(-size.X * 0.3, -5, z), Vector3.new(-size.X * 0.3 + rng:NextNumber(-2, 1), rng:NextNumber(6, 9), z + rng:NextNumber(-3, 3))
		a0.Parent, a1.Parent = host, host
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = a0, a1
		b.Texture, b.TextureMode, b.TextureSpeed = Kit.TEX.shaft, Enum.TextureMode.Stretch, 0
		b.Color = ColorSequence.new(COLD)
		b.LightEmission, b.LightInfluence, b.FaceCamera, b.Segments = 1, 0, true, 20
		b.Width0, b.Width1 = rng:NextNumber(2, 3.5), rng:NextNumber(5, 8)
		b.Transparency = NumberSequence.new(1)
		b.Parent = host
		table.insert(list, b)
	end
	return host, function(k: number)
		for _, b in list do
			b.Transparency = seq(0, 1, 0.25, 1 - 0.3 * k, 0.6, 1 - 0.16 * k, 1, 1)
		end
	end
end

-- ---------------------------------------------------------------- the wheel (every piece but its wall plate, the darkest)
local function wheelSpin(level: Instance?)
	local model = level and level:FindFirstChild("SubBWheel", true)
	local parts, base = {}, nil
	for _, p in model and model:GetDescendants() or {} do
		if p:IsA("MeshPart") then
			table.insert(parts, { p = p, rest = p.CFrame })
			if not base or p.Position.X < base.p.Position.X then
				base = parts[#parts]
			end
		end
	end
	if #parts < 3 then
		return nil, function() end, function() end
	end
	local sum, n = Vector3.zero, 0
	for _, e in parts do
		if e ~= base then
			sum += e.p.Position
			n += 1
		end
	end
	local c = CFrame.new(Vector3.new(sum.X / n, base.p.Position.Y, base.p.Position.Z)) -- the plate is centred on the axle
	return c.Position, function(turns: number)
		local r = c * CFrame.Angles(turns * math.pi * 2, 0, 0) * c:Inverse()
		for _, e in parts do
			if e ~= base then
				e.p.CFrame = r * e.rest
			end
		end
	end, function()
		for _, e in parts do
			e.p.CFrame = e.rest
		end
	end
end

-- ---------------------------------------------------------------- the run
local SealFX = {}
local stop: (() -> ())? = nil

function SealFX.stop()
	if stop then
		stop()
		stop = nil
	end
end

-- home = the shut slab's CFrame (local +X = the way it slides), size = the slab
function SealFX.play(home: CFrame, size: Vector3, startAt: number)
	SealFX.stop()
	local top = home * CFrame.new(0, size.Y / 2, 0)
	local centre = home.Position
	local slide = home.RightVector
	local long = home.LookVector
	local at = function(x: number, y: number, z: number): Vector3
		return (top * CFrame.new(x, y, z)).Position
	end
	local level = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Level1")
	local wheelPos, spin, wheelDone = wheelSpin(level)
	-- the stair climbs toward the wheel's end of the opening: that is where the trapped air comes out
	local climb = wheelPos and ((wheelPos - centre):Dot(long) > 0 and long or -long) or -long
	local halfL = size.Z / 2

	-- sounds play whatever the settings / distance (rolloff does the rest)
	local said = {}
	local function once(name: string, t: number, when: number, fn)
		if t >= when and not said[name] then
			said[name] = true
			if t - when < 0.6 then -- a late joiner skips what is past
				fn()
			end
		end
	end
	local near = (workspace.CurrentCamera.CFrame.Position - centre).Magnitude < FAR
	local dust = near and Settings.get("Particles") ~= false
	local q = Quality.scale()

	local src, lamps, light, beamHost, setShaft = {}, nil, nil, nil, nil
	if near then
		lamps = Room.grab(centre, 48)
		light = coldLight(centre - Vector3.new(0, 3.5, 0), 18)
		beamHost, setShaft = shafts(top, size)
	end
	if dust then
		for i, s in { -1, 1 } do -- the two long sides + the two ends
			src["side" .. i] = source(aim(at(s * (size.X / 2 + 0.1), 0.05, 0), slide * s + Vector3.yAxis * 0.35, long), Vector3.new(size.Z * 0.96, 0.1, 0.2), { jet = JET, grit = GRIT })
			src["end" .. i] = source(aim(centre + long * s * (halfL + 0.1) + Vector3.yAxis * 0.3, long * s + Vector3.yAxis * 0.35, slide), Vector3.new(size.X * 0.9, 0.1, 0.2), { jet = JET, grit = GRIT })
		end
		src.gap = source(top, Vector3.new(0.4, 0.2, size.Z * 0.94), { boil = BOIL, curl = CURL, grit = GRIT, haze = HAZE })
		src.lip = source(aim(at(-size.X / 2, 0.4, 0), -slide + Vector3.yAxis * 0.8, long), Vector3.new(size.Z * 0.9, 0.2, 0.6), { boil = BOIL, curl = CURL })
		src.stair = source(aim(centre + climb * (halfL - 2.5) - Vector3.yAxis * 1.2, climb + Vector3.yAxis * 0.55, slide), Vector3.new(size.X * 0.85, 0.4, 2), { wall = WALL, curl = CURL, grit = GRIT })
	end
	local function rates(name: string, set)
		local s = src[name]
		for e, r in s and set or {} do
			s.e[e].Rate = r * q
		end
	end
	local function emit(name: string, set)
		local s = src[name]
		for e, n in s and set or {} do
			s.e[e]:Emit(math.ceil(n * q))
		end
	end
	local felt = function(range: number): number
		return Kit.felt(centre, range)
	end
	local function shake(k: number)
		FirstPerson.kick(rng:NextNumber(-1, 1) * k, rng:NextNumber(-0.8, 0.8) * k, rng:NextNumber(-1, 1) * k)
	end
	-- the dust that reaches your face: only with the hatch in the open for you, stronger the closer you are
	local function faceDust()
		local cam = workspace.CurrentCamera
		local eye = cam.CFrame.Position
		local from = centre + climb * math.clamp((eye - centre):Dot(climb), -halfL, halfL) + slide * math.clamp((eye - centre):Dot(slide), -size.X / 2, size.X / 2)
		from += Vector3.yAxis * 1.5
		local d = from - eye
		local k = math.clamp(1 - (d.Magnitude - 10) / 26, 0, 1)
		if not dust or k < 0.05 or math.abs(d.Y) > 14 then
			return
		end
		local hit = workspace:Raycast(eye, d * 0.96, Kit.params())
		if hit and (hit.Position - from).Magnitude > 6 then
			return
		end
		local dir = d.Magnitude > 2 and d.Unit or cam.CFrame.LookVector
		local host = source(aim(eye + dir * math.min(8, math.max(4, d.Magnitude)), -dir, dir:Cross(Vector3.yAxis).Magnitude > 0.1 and dir:Cross(Vector3.yAxis) or Vector3.xAxis),
			Vector3.new(7, 0.2, 4.5), { puff = FACE, grit = FACE_GRIT })
		host.e.puff.Rate, host.e.grit.Rate = 20 * k * q, 110 * k * q
		task.delay(0.9, function()
			host.e.puff.Enabled, host.e.grit.Enabled = false, false
			task.delay(1.2, host.part.Destroy, host.part)
		end)
		Kit.grade(1.5, Color3.fromRGB(236, 222, 198), -0.16 * k, -0.22 * k, 7 * k, 0.03 * k) -- eyes full of dust
		Kit.fov(3 * k, 0.9)
		shake(1.6 * k)
	end

	local nextShake, nextSpark, nextSift = 0, 0, 0.3
	local lag = math.max(0, workspace:GetServerTimeNow() - startAt)
	local level_ = 1 -- the lamps' level this frame
	if lamps then
		Room.drive(lamps, function(s)
			s.light.Brightness = s.base * math.clamp(level_ + (level_ < 0.98 and level_ > 0.05 and math.noise(os.clock() * 9, s.seed) * 0.35 or 0), 0, 1.25)
		end)
	end
	local strobe, strobeAt = 1, 0
	stop = Kit.timeline(T_END, function(_, raw)
		local t = raw + lag
		-- sounds
		once("wheel", t, 0, function()
			Kit.sound("SealWheel", wheelPos or centre, 110, 12)
			Kit.sound("SealGroan", centre, 150, 16)
		end)
		once("unseat", t, T_UNSEAT, function()
			Kit.sound("SealBolts", wheelPos or centre, 130, 14)
			Kit.sound("SealAir", centre, 140, 16)
		end)
		once("slide", t, T_SLIDE - 0.05, function()
			Kit.sound("SealGrind", centre, 160, 16)
			Kit.sound("SealDrag", centre, 140, 14)
		end)
		once("gust", t, T_GUST - 0.1, function()
			Kit.sound("SealGust", centre + climb * halfL, 120, 14)
		end)
		once("slam", t, T_SLAM - 0.05, function()
			Kit.sound("SealThud", centre + slide * size.X / 2, 160, 18)
			Kit.sound("SealBoom", centre, 190, 22)
			task.delay(0.25, Kit.sound, "SealDebris", centre, 110, 12)
		end)
		if not near then
			return
		end

		-- the wheel: three whole turns, winding up fast, stopped dead by the bolts
		local w = k01(t, 0.1, T_UNSEAT)
		spin(3 * w ^ 1.8)

		-- lamps: stutter down, drop out as it unseats, half light through the slide, strobe on the slam, back
		if t > strobeAt then
			strobe = rng:NextNumber() < 0.5 and rng:NextNumber(0.05, 0.4) or 1
			strobeAt = t + rng:NextNumber(0.04, 0.13)
		end
		if t < T_UNSEAT then
			level_ = 1 - (1 - strobe) * (0.35 + 0.65 * w)
		elseif t < T_UNSEAT + 0.22 or (t > T_SLAM and t < T_SLAM + 0.14) then
			level_ = 0
		elseif t < T_SLAM then
			level_ = 0.5
		elseif t < T_SLAM + 0.8 then
			level_ = strobe
		else
			level_ = 0.5 + 0.5 * k01(t, T_SLAM + 0.8, T_SLAM + 2.2)
		end

		-- the gap: it opens on the side the slab leaves
		local u = k01(t, T_SLIDE, T_SLAM)
		local open = u * u * (3 - 2 * u)
		local gap = math.max(0.4, size.X * open)
		if src.gap then
			src.gap.part.Size = Vector3.new(gap, 0.2, size.Z * 0.94)
			src.gap.part.CFrame = top * CFrame.new(-size.X / 2 + gap / 2, -0.5, 0)
		end
		local out = k01(t, T_SLAM, T_END - 0.6)
		light.Brightness = 0.05 + 2.3 * open * (1 - out) ^ 1.5
		setShaft(open * (1 - out))

		once("jets", t, T_UNSEAT, function()
			for i = 1, 2 do
				emit("side" .. i, { jet = 46, grit = 40 })
				emit("end" .. i, { jet = 18, grit = 16 })
			end
			Kit.flash(centre + Vector3.yAxis, SPECK, 1.2, 11, 0.3) -- (range 16 drew a lit disc on the ceiling, Play 2026-12-17)
			shake(2.2 * felt(60))
			DustPuff.sift(centre)
		end)
		local jets = (t > T_UNSEAT and t < T_SLIDE) and 1 - 0.6 * k01(t, T_UNSEAT, T_SLIDE) or (t >= T_SLIDE and t < T_SLAM) and 0.3 * (1 - u) or 0
		for i = 1, 2 do
			rates("side" .. i, { jet = 70 * jets, grit = 45 * jets })
			rates("end" .. i, { jet = 26 * jets, grit = 18 * jets })
		end
		local pour = t < T_SLIDE and 0 or t < T_SLAM and 0.35 + 0.65 * math.sin(math.pi * math.min(1, u * 1.15)) or (1 - k01(t, T_SLAM + 0.3, T_SLAM + 1.8)) * 0.6
		rates("gap", { boil = 34 * pour, curl = 9 * pour, grit = 90 * pour,
			haze = t > T_GUST and 8 * (1 - k01(t, T_SLAM + 0.6, T_END - 1.4)) or 0 })
		rates("lip", { boil = 20 * pour, curl = 7 * pour })
		local blow = t > T_GUST and (1 - k01(t, T_GUST, T_GUST + 1.5)) ^ 1.2 or 0
		rates("stair", { wall = 42 * blow, curl = 14 * blow, grit = 130 * blow })

		once("gustfx", t, T_GUST, function()
			emit("stair", { wall = 26, curl = 8, grit = 80 })
			task.delay(0.2, faceDust)
		end)

		-- grind: two places on the slot spit sparks, the floor trembles
		if t > T_SLIDE and t < T_SLAM and t > nextSpark then
			nextSpark = t + rng:NextNumber(0.07, 0.16)
			local z = (rng:NextNumber() < 0.5 and -0.62 or 0.58) * halfL + rng:NextNumber(-1.5, 1.5)
			local p = at(size.X / 2 - 0.15, 0.12, z)
			Kit.sparks(p, rng:NextInteger(2, 4), -slide + Vector3.yAxis * 0.7, rng:NextNumber(13, 24), 0.75)
			if rng:NextNumber() < 0.35 then
				Kit.flash(p + Vector3.yAxis * 0.5, Color3.fromRGB(255, 176, 90), 1.6, 10, 0.12)
			end
		end
		if t > nextShake and t > 0.3 and t < T_SLAM then
			nextShake = t + 0.09
			local k = t < T_UNSEAT and 0.06 * w or t < T_SLIDE and 0.2 or 0.16 + 0.12 * u
			shake(k * felt(55))
		end
		if t > nextSift and t < T_SLAM then
			nextSift = t + rng:NextNumber(0.6, 1)
			DustPuff.sift(centre + Vector3.new(rng:NextNumber(-6, 12), 2, rng:NextNumber(-16, 16)))
		end

		once("slamfx", t, T_SLAM, function()
			local edge = at(size.X / 2, 0.2, 0)
			for i = 1, 2 do
				emit("side" .. i, { jet = 80, grit = 80 })
				emit("end" .. i, { jet = 30, grit = 24 })
			end
			emit("stair", { wall = 24, curl = 8, grit = 70 })
			emit("lip", { boil = 30, curl = 12 })
			emit("gap", { boil = 22, curl = 8, grit = 90, haze = 8 })
			for i = -2, 2 do
				local p = at(size.X / 2 - 0.2, 0.15, i * halfL * 0.4)
				Kit.sparks(p, 4, -slide + Vector3.yAxis, 26, 0.8)
				Kit.chunks(p - slide * 0.6, 2, 0.45, Color3.fromRGB(120, 116, 106), Enum.Material.Concrete, -slide, 0.7)
				DustPuff.sift(centre + long * (i * halfL * 0.45) - slide * 6)
			end
			Kit.flash(edge + Vector3.yAxis, Color3.fromRGB(255, 206, 150), 2.4, 11, 0.3)
			local f = felt(75)
			FirstPerson.kick(-4.5 * f, rng:NextNumber(-1.5, 1.5) * f, rng:NextNumber(-2.5, 2.5) * f)
			Kit.fov(5 * f, 0.6)
		end)
	end, function()
		wheelDone()
		Room.release(lamps)
		for _, s in src do
			for _, e in s.e do
				e.Enabled = false
			end
			task.delay(4, s.part.Destroy, s.part)
		end
		if light then
			light.Parent:Destroy()
		end
		if beamHost then
			beamHost:Destroy()
		end
	end)
end

return SealFX
