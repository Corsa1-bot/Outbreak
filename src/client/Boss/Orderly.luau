-- THE ORDERLY's VFX + sound (server: Zombie/Bosses/Orderly; poses + the gurney's flight path: Shared/Modules/BossPose).
-- THROW  anticipation (WindUp 1.2 s): the gurney scrapes up off the floor (metal scrape, dust at the grip), its wheels
--          shriek as he drags it round behind him, the LANE lights up along the floor (dark strip + chevrons racing away
--          from him, following his aim until he commits, then a hard flash = locked), the lamps down it stutter in a wave,
--          grit sifts off the ceiling over it, the floor trembles close by.
--        climax (the release): his heave roar, a dust kick off his feet, a camera thump close by; the gurney tumbles end
--          over end down the lane: a dust trail ribbon off its ends, sparks + a bang each time a corner strikes the
--          floor, rattling wheels, a wake of dust, a whoosh + kick when it passes you close.
--        release (BREAK on the wall): white flash, plaster blown out, chunks, cracks, sparks, the gurney comes apart in
--          scraps with its wheels rolling off, a dust skirt, grit off the ceiling, the lamps stutter, metal crash.
-- LUNGE  crouch (stamp dust, a grunt), the landing ring tell (generic SlamWarn), the landing: shockwave ring over the
--          floor, a dust skirt all round, floor chunks, lamps jolt, body slam + debris, camera kick by distance;
--        linger: he stays low, breath steaming off him (the opening).
-- HIT: the player is thrown clear (their client owns the body), red edges, thump.
-- THE NIGHT GUARD (Map 3, e.prop = "Baton": same server events + timings, his own look):
-- THROW  anticipation (WindUp): his torch beam (the SpotLight on his TorchBeam marker) tightens and brightens, a cone
--          of light sweeps the lane with his chest (BossPose ThrowBaton), the baton tip crackles ice-blue and hums,
--        build: the sweep LOCKS onto you at Commit (lens flare + a zap), the crackle quickens while he cocks it back.
--        climax (release): a zap, his own baton vanishes from his fist (local), a copy flies tumbling at chest height
--          with an ice-blue ribbon off the tip, sparks spitting off it, a hum doppler past you.
--        release (BREAK): a cold flash, an arc burst + sparks + a small spark-dust puff where it hits, PowerSparks;
--          the dead baton drops and clatters, smoking.  linger: he draws his spare (the baton is back, a spark at it).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Fx = require(script.Parent.Parent.FX.Fx)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local DustPuff = require(script.Parent.Parent.FX.DustPuff)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Kit = require(script.Parent.Kit)
local Room = require(script.Parent.Room)
local Impacts = require(script.Parent.Impacts)
local Pose = require(ReplicatedStorage.Shared.Modules.BossPose)

local Orderly = {}
local rng = Kit.rng
local TEX = Kit.TEX
local RED = Color3.fromRGB(236, 54, 46)
local SODIUM = Color3.fromRGB(255, 196, 120)

local flying = {} -- boss -> our flying copy of his gurney
local ICE = Color3.fromRGB(150, 205, 255) -- the Night Guard's baton charge (white -> ice blue -> deep blue; never red)
local ICE_DEEP = Color3.fromRGB(40, 110, 220)
local Lightning = require(script.Parent.Parent.FX.Lightning)


-- grey plaster dust blown out of a wall (dense, slow, lit by the room)
local plaster = Kit.emitter({
	Texture = TEX.mist,
	Color = ColorSequence.new(Color3.fromRGB(176, 170, 158), Color3.fromRGB(120, 114, 104)),
	LightInfluence = 0.85, LightEmission = 0.05,
	Size = Kit.seq(0, 1.6, 0.35, 4.5, 1, 7.5),
	Transparency = Kit.seq(0, 0.25, 0.5, 0.55, 1, 1),
	Lifetime = NumberRange.new(1.4, 2.6),
	Speed = NumberRange.new(14, 30),
	SpreadAngle = Vector2.new(38, 38),
	Drag = 3.4,
	Acceleration = Vector3.new(0, -1.5, 0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-35, 35),
}, "2x2")
-- low skirt rolling over the floor
local skirt = Kit.emitter({
	Texture = TEX.mist,
	Color = ColorSequence.new(Color3.fromRGB(110, 104, 96)),
	LightInfluence = 0.9,
	Size = Kit.seq(0, 2.5, 1, 8),
	Transparency = Kit.seq(0, 0.5, 1, 1),
	Lifetime = NumberRange.new(2.2, 3.4),
	Speed = NumberRange.new(5, 11),
	SpreadAngle = Vector2.new(80, 6),
	Drag = 1.6,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-12, 12),
}, "2x2")
-- grit pouring off the ceiling (thin falling streaks)
local grit = Kit.emitter({
	Texture = TEX.needle,
	Color = ColorSequence.new(Color3.fromRGB(150, 142, 128)),
	LightInfluence = 0.8,
	Size = NumberSequence.new(0.08),
	Squash = NumberSequence.new(-1.2),
	Orientation = Enum.ParticleOrientation.VelocityParallel,
	Rotation = NumberRange.new(90),
	Lifetime = NumberRange.new(0.6, 1.1),
	Speed = NumberRange.new(2, 6),
	Acceleration = Vector3.new(0, -40, 0),
	EmissionDirection = Enum.NormalId.Bottom,
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
	Rate = 40,
})
local siftPuff = Kit.emitter({
	Texture = TEX.mist,
	Color = ColorSequence.new(Color3.fromRGB(140, 134, 122)),
	LightInfluence = 0.9,
	Size = Kit.seq(0, 0.6, 1, 2.4),
	Transparency = Kit.seq(0, 0.7, 1, 1),
	Lifetime = NumberRange.new(1.2, 1.8),
	Speed = NumberRange.new(1, 3),
	Acceleration = Vector3.new(0, -3, 0),
	EmissionDirection = Enum.NormalId.Bottom,
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
	Rate = 10,
}, "2x2")
-- the hot flash core on an impact (round flare, first frames only)
local flare = Kit.emitter({
	Texture = TEX.flare,
	Color = ColorSequence.new(Color3.fromRGB(255, 240, 214), Color3.fromRGB(255, 170, 90)),
	LightEmission = 1, LightInfluence = 0,
	Size = Kit.seq(0, 5, 1, 1),
	Transparency = Kit.seq(0, 0.1, 1, 1),
	Lifetime = NumberRange.new(0.14, 0.2),
	Speed = NumberRange.new(0),
})
-- the Night Guard's cold flare (torch lock, baton break): white -> ice blue, never the warm impact flare
local iceFlare = Kit.emitter({
	Texture = TEX.flare,
	Color = ColorSequence.new(Color3.fromRGB(236, 246, 255), Color3.fromRGB(120, 190, 255)),
	LightEmission = 1, LightInfluence = 0,
	Size = Kit.seq(0, 5, 1, 1),
	Transparency = Kit.seq(0, 0.1, 1, 1),
	Lifetime = NumberRange.new(0.14, 0.2),
	Speed = NumberRange.new(0),
})
-- dust kicked up by his stamping feet in the wind-up
local stamp = Kit.emitter({
	Texture = TEX.mist,
	Color = ColorSequence.new(Color3.fromRGB(118, 110, 98)),
	LightInfluence = 1,
	Size = Kit.seq(0, 1, 1, 3.2),
	Transparency = Kit.seq(0, 0.55, 1, 1),
	Lifetime = NumberRange.new(0.6, 1),
	Speed = NumberRange.new(4, 8),
	SpreadAngle = Vector2.new(70, 10),
	Drag = 3,
}, "2x2")
-- the dust wake behind the run (on a host following him)
local wake = Kit.emitter({
	Texture = TEX.mist,
	Color = ColorSequence.new(Color3.fromRGB(116, 110, 100)),
	LightInfluence = 0.9,
	Size = Kit.seq(0, 1.4, 1, 5),
	Transparency = Kit.seq(0, 0.55, 1, 1),
	Lifetime = NumberRange.new(0.9, 1.4),
	Speed = NumberRange.new(1, 3),
	SpreadAngle = Vector2.new(60, 60),
	Drag = 2,
	Rate = 34,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-30, 30),
}, "2x2")
-- breath steaming off him in the daze
local steam = Kit.emitter({
	Texture = TEX.wisps,
	Color = ColorSequence.new(Color3.fromRGB(200, 198, 190)),
	LightInfluence = 0.6, LightEmission = 0.1,
	Size = Kit.seq(0, 0.6, 1, 2.6),
	Transparency = Kit.seq(0, 0.6, 1, 1),
	Lifetime = NumberRange.new(0.9, 1.4),
	Speed = NumberRange.new(2, 4),
	SpreadAngle = Vector2.new(20, 20),
	Acceleration = Vector3.new(0, 1.5, 0),
	EmissionDirection = Enum.NormalId.Front,
}, "4x4")

-- the lane: a dark strip + chevrons lit away from him, following his aim until he commits (then a hard flash)
local function lane(e)
	local boss = e.boss
	local root = boss and boss:FindFirstChild("HumanoidRootPart")
	local length, width, time, commit = e.length or 40, e.width or 4.6, e.time or 1.35, e.commit or 0.55
	-- the Night Guard's lane (a prop throw) is ice blue, never the Orderly's red (Map 3 glow rule)
	local guard = e.prop ~= nil
	-- the strip drapes over the floor in 1-stud pieces (Kit.groundLine): one level strip floated over a flight below him
	-- and read as a second, lifted stair (user 2026-12-14)
	local strips = {}
	for i = 1, math.ceil(length) do
		local s = Kit.part("RamLane", Vector3.new(width * 1.5, 0.04, 1), CFrame.new(),
			if guard then Color3.fromRGB(4, 10, 22) else Color3.fromRGB(26, 4, 4))
		s.Transparency = 1
		strips[i] = s
	end
	local pts, ptsFor = {}, nil :: CFrame?
	local n = math.max(3, math.floor(length / 4.5))
	local marks = {}
	for i = 1, n do
		for _, s in { -1, 1 } do
			local p = Kit.part("RamMark", Vector3.new(width * 0.6, 0.05, 0.45), CFrame.new(), if guard then ICE else RED, Enum.Material.Neon)
			p.Transparency = 1
			table.insert(marks, { p = p, i = i, s = s })
		end
	end
	local base = e.from and CFrame.lookAt(e.from, e.from + e.dir) or CFrame.new()
	local locked = false
	Kit.timeline(time + 0.25, function(u, t)
		if t < time * commit and root and root.Parent then
			local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
			if look.Magnitude > 0.1 then
				local g = Kit.floor(root.Position, 14)
				local at = g and g.Position or e.from
				base = CFrame.lookAt(at, at + look.Unit)
			end
		elseif not locked then
			locked = true
			for _, m in marks do
				m.p.Color = if guard then Color3.fromRGB(215, 238, 255) else Color3.fromRGB(255, 120, 90)
			end
		end
		local k = math.min(1, t / time)
		local fade = t > time and 1 - (t - time) / 0.25 or 1
		-- re-lay the pieces only when the aim moved (a ray pair per stud of lane)
		if not ptsFor or (ptsFor.Position - base.Position).Magnitude > 0.2 or ptsFor.LookVector:Dot(base.LookVector) < 0.9995 then
			ptsFor = base
			pts = Kit.groundLine(base.Position, base.LookVector, length, 1)
			for i, s in strips do
				if pts[i + 1] then
					Kit.segment(s, pts[i], pts[i + 1], width * 1.5, 0.06)
				end
			end
		end
		local alpha = 1 - 0.45 * math.min(1, t / 0.2) * fade
		for i, s in strips do
			s.Transparency = if pts[i + 1] then alpha else 1
		end
		local flatLook = base.LookVector * Vector3.new(1, 0, 1)
		for _, m in marks do
			local at = Kit.alongLine(pts, (m.i - 0.5) * length / n)
			if at then
				m.p.CFrame = CFrame.lookAt(at, at + flatLook) * CFrame.new(m.s * width * 0.24, 0.09, 0) * CFrame.Angles(0, math.rad(m.s * 35), 0)
			end
			-- each chevron lights in turn, racing away from him; pulsing harder as the run nears
			local lit = math.clamp((k * 1.6 - m.i / n) * 6, 0, 1)
			local pulse = 0.5 + 0.5 * math.sin(t * (10 + 14 * k) - m.i * 0.7)
			local a = lit * (0.35 + 0.45 * pulse * k + (locked and 0.2 or 0))
			m.p.Transparency = if at then 1 - a * fade else 1
		end
	end, function()
		for _, s in strips do
			s:Destroy()
		end
		for _, m in marks do
			m.p:Destroy()
		end
	end)
	return base
end

-- the corridor lamps stutter in a wave running away from him down the lane, then come back
local function laneLights(from: Vector3, dir: Vector3, length: number, time: number)
	local centre = from + dir * length / 2
	local h = Room.grab(centre, length / 2 + 14)
	for _, s in h.lights do
		local off = s.pos - from
		local along = off:Dot(dir)
		local lateral = (off - dir * along) * Vector3.new(1, 0, 1)
		if along > -6 and along < length + 6 and lateral.Magnitude < 14 then
			s.along = along -- (lamps off the lane stay held but untouched, so release still balances the count)
		end
	end
	local t0 = os.clock()
	Room.drive(h, function(s)
		if not s.along then
			return
		end
		local t = os.clock() - t0
		local front = (t / time) * (length + 10)
		local gap = front - s.along
		local level = 1
		if gap > 0 and gap < 9 then
			level = (math.noise(s.seed, t * 22) > 0.05) and 0.08 or 0.6 -- the wave passing: dropouts + buzz
		elseif gap >= 9 then
			level = 0.55 + 0.45 * math.min(1, (gap - 9) / 12) -- coming back behind it
		end
		s.light.Brightness = s.base * level
		s.light.Color = s.color:Lerp(SODIUM, 0.35 * (1 - level))
	end)
	task.delay(time * 1.6, Room.release, h)
end

-- the wall where it smashes: flash, plaster, chunks, cracks, sparks, dust skirt, grit, lamps, crash, camera
local function wallBreak(at: Vector3, normal: Vector3, boss)
	local hit = workspace:Raycast(at + normal * 0.5, -normal * 2, Kit.params())
	local color = hit and hit.Instance.Color or Color3.fromRGB(150, 144, 132)
	local material = hit and hit.Instance:IsA("BasePart") and hit.Instance.Material or Enum.Material.Concrete
	local face = at + normal * 0.6
	-- core: the white-hot flash
	Fx.burst(flare, face, normal, 2)
	Kit.flash(face + normal, Color3.fromRGB(255, 226, 190), 3.2, 18, 0.5, true)
	-- body: plaster blown out of the wall, chunks of it, a crack where he hit
	Fx.burst(plaster, face, normal, 18)
	task.delay(0.08, Fx.burst, plaster, face + Vector3.new(0, 1.5, 0), (normal + Vector3.new(0, 0.5, 0)).Unit, 8)
	Kit.chunks(face, 16, 1.1, color, material, normal + Vector3.new(0, 0.3, 0))
	Impacts.cracks(at + normal * 0.03, normal, 4.2, Color3.fromRGB(22, 20, 18):Lerp(color, 0.15))
	-- secondary: sparks spraying off the frame along the wall
	local side = normal:Cross(Vector3.yAxis)
	side = side.Magnitude > 0.1 and side.Unit or Vector3.xAxis
	Kit.sparks(face, 7, side + normal * 0.4, 34, 0.45)
	Kit.sparks(face, 7, -side + normal * 0.4, 34, 0.45)
	-- atmosphere: a skirt of dust over the floor, grit pouring off the ceiling above
	local floor = Kit.floor(face, 14)
	if floor then
		Fx.burst(skirt, floor.Position + normal * 2 + Vector3.new(0, 0.5, 0), (normal + Vector3.new(0, 0.1, 0)).Unit, 10)
		Kit.floorRing(floor.Position + normal * 1.5, 1, 14, 0.6, Color3.fromRGB(255, 226, 190), 0.55, 1.2)
	end
	local ceil = Kit.ceiling(face, 30)
	if ceil then
		local strip = Kit.host(CFrame.new(ceil.Position - Vector3.new(0, 0.4, 0)) * CFrame.new(normal * 3), 3.5, Vector3.new(8, 0.2, 8))
		local g1, g2 = grit:Clone(), siftPuff:Clone()
		g1.Rate, g2.Rate = 90, 18
		g1.Parent, g2.Parent = strip, strip
		g1.Enabled, g2.Enabled = true, true
		task.delay(1.4, function()
			g1.Enabled, g2.Enabled = false, false
		end)
		Kit.sound("CeilingGrit", ceil.Position, 90, 10)
	end
	-- room: the lamps round it stutter from the shock
	Room.flicker(at, 36, 1.3, 0.95)
	-- sound
	Kit.sound("OrderlyCrash", at, 240, 18)
	Kit.sound("OrderlyWallHit", at, 160, 12)
	task.delay(0.18, Kit.sound, "Debris", at, 100, 10)
	-- camera
	local k = Kit.felt(at, 50)
	if k > 0 then
		FirstPerson.kick(-10 * k, (rng:NextNumber() - 0.5) * 8 * k, (rng:NextNumber() - 0.5) * 12 * k)
		Kit.fov(-3 * k, 0.6)
		if k > 0.6 then
			Kit.grade(0.8, Color3.fromRGB(255, 232, 210), 0.2, -0.3, 6 * k, 0.08)
		end
	end
end


local function heldGurney(boss: Instance): BasePart?
	local g = boss:FindFirstChild("Gurney")
	return g and g:IsA("BasePart") and g or nil
end

-- breath steaming off him (the daze after a break, the winded crouch after the lunge)
local function winded(boss: Instance, puffs: number)
	local head = typeof(boss) == "Instance" and boss:FindFirstChild("Head")
	if not head then
		return
	end
	local a = Instance.new("Attachment")
	a.Position = Vector3.new(0, -0.2, -head.Size.Z * 0.5)
	a.Parent = head
	local s = steam:Clone()
	s.Parent = a
	task.spawn(function()
		for _ = 1, puffs do
			s:Emit(6)
			task.wait(0.5)
		end
		task.wait(1.5)
		a:Destroy()
	end)
	task.delay(0.3, Kit.sound, "OrderlyBreath", head, 100, 12, 0.7, 1.2)
end

-- the Night Guard's torch (BuildModels SPOTS: SpotLight "Spot" on the TorchBeam attachment) and his baton tip
local function torchOf(boss: Instance): (Attachment?, SpotLight?)
	local hand = boss:FindFirstChild("LeftHand")
	local a = hand and hand:FindFirstChild("TorchBeam")
	local l = a and a:FindFirstChild("Spot")
	return a, l and l:IsA("SpotLight") and l or nil
end
local function batonTip(boss: Instance): Attachment?
	local b = boss:FindFirstChild("Baton")
	local a = b and b:FindFirstChild("BatonTip")
	return a and a:IsA("Attachment") and a or nil
end
local function hideProp(boss: Instance, name: string, hide: boolean)
	local p = boss:FindFirstChild(name)
	if p then
		for _, d in p:GetDescendants() do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = hide and 1 or 0
			end
		end
	end
end
-- a short ice-blue arc off a point (thin forked bolt)
local function crackle(at: () -> Vector3?, reach: number, time: number?)
	local p0 = at()
	if not p0 then
		return
	end
	local d = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.6, 1), rng:NextNumber(-1, 1)).Unit
	Lightning.bolt(function()
		local p = at() or p0
		return p, p + d * reach
	end, { color = ICE, time = time or 0.1, width = 0.3, forks = 1, thin = true })
end

-- THE NIGHT GUARD's wind-up: the torch tightens on the lane and sweeps it, locks on at Commit; the baton crackles
local function guardWarn(e, time: number, length: number)
	local boss = e.boss
	local beamAt, spot = torchOf(boss)
	local tip = function()
		local a = batonTip(boss)
		return a and a.WorldPosition
	end
	local commit = time * (e.commit or 0.71)
	-- the visible cone: a soft light shaft from the lens to where it lands (re-aimed every frame)
	local host, beam, a1
	if beamAt then
		host = Kit.host(beamAt.WorldCFrame, time + 0.6)
		a1 = Instance.new("Attachment")
		a1.Parent = host
		beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = beamAt, a1
		beam.Texture = TEX.shaft
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.Color = ColorSequence.new(Color3.fromRGB(255, 240, 214))
		beam.LightEmission, beam.LightInfluence = 0.6, 0
		beam.Transparency = NumberSequence.new(1)
		beam.Width0, beam.Width1 = 0.5, 6
		beam.FaceCamera = true
		beam.Segments = 1
		beam.Parent = host
	end
	local base = spot and { spot.Brightness, spot.Angle, spot.Range }
	local hum = boss:FindFirstChild("Baton") and Sfx.loop("ElecBuzz", boss.Baton)
	if hum then
		hum.Volume = 0
		hum.RollOffMaxDistance, hum.RollOffMinDistance = 70, 8
	end
	local locked, nextArc, nextSpark = false, 0, 0
	-- the hand pose alone pointed the lens at the ceiling (Play 2026-12-19): aim the torch (light + cone) down the lane,
	-- sweeping it side to side until Commit, then dead on the lane; the attachment's own frame comes back at the end
	local root = boss:FindFirstChild("HumanoidRootPart") :: BasePart?
	local rest = beamAt and beamAt.CFrame
	local function aim(t: number)
		if not (beamAt and root) then
			return
		end
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		local fwd = if look.Magnitude > 0.1 then look.Unit else e.dir
		local ang = if locked then 0 else math.sin(t * 3.4) * math.rad(28) * math.min(1, t / 0.4)
		local o = beamAt.WorldPosition
		local to = Vector3.new(o.X, e.from.Y + 2.6, o.Z) + CFrame.Angles(0, ang, 0):VectorToWorldSpace(fwd) * 24
		beamAt.WorldCFrame = CFrame.lookAt(o, to)
	end
	Kit.timeline(time, function(u, t)
		if not boss.Parent then
			return
		end
		aim(t)
		local k = math.min(1, t / 0.5)
		if spot and base then
			spot.Brightness = base[1] + (3.2 - base[1]) * k * (locked and 1 or 0.7)
			spot.Angle = base[2] - (base[2] - 22) * k
			spot.Range = base[3] + 8 * k
		end
		if beam and beamAt and a1 then
			local o = beamAt.WorldPosition
			local dir = beamAt.WorldCFrame.LookVector
			local hit = workspace:Raycast(o, dir * 40, Kit.params())
			host.CFrame = CFrame.new(hit and hit.Position or o + dir * 40)
			beam.Transparency = NumberSequence.new(1 - (locked and 0.38 or 0.24) * k, 1)
		end
		if not locked and t >= commit then
			locked = true
			-- the lock: the lens flares, a zap, the cone snaps brighter
			if beamAt then
				Fx.burst(iceFlare, beamAt.WorldPosition, Vector3.yAxis, 1)
				Kit.sound("ArcZap", beamAt.WorldPosition, 100, 10, 1.2, 0.6)
			end
		end
		-- the baton tip: crackles quicken toward the release
		if t >= nextArc then
			local p = tip()
			if p and Kit.near(p, 120) then
				crackle(tip, 0.9 + 0.6 * u, 0.08 + 0.06 * u)
				if t >= nextSpark then
					nextSpark = t + 0.25
					Kit.sparks(p, 2, Vector3.yAxis, 10, 0.8, ICE)
				end
			end
			nextArc = t + 0.42 - 0.32 * u
		end
		if hum then
			hum.Volume = 0.15 + 0.45 * u
		end
	end, function()
		if beamAt and rest then
			beamAt.CFrame = rest
		end
		if spot and base then
			TweenService:Create(spot, TweenInfo.new(0.6), { Brightness = base[1], Angle = base[2], Range = base[3] }):Play()
		end
		if hum then
			hum:Destroy()
		end
	end)
	Kit.sound("OrderlyBreath", boss:FindFirstChild("Head"), 110, 12, 1.1, 1)
end

function Orderly.ThrowWarn(e)
	local boss = e.boss
	if typeof(boss) ~= "Instance" or typeof(e.from) ~= "Vector3" or typeof(e.dir) ~= "Vector3" then
		return
	end
	local time = e.time or 2.75
	local base = lane(e)
	local length = e.length or 40
	laneLights(e.from, e.dir, length, time)
	if e.prop then
		guardWarn(e, time, length)
		return
	end
	local root = boss:FindFirstChild("HumanoidRootPart")
	-- the grip: the frame scrapes up off the floor, dust where it stood
	local g = heldGurney(boss)
	Kit.sound("OrderlyScrape", g or root, 110, 10)
	task.delay(0.05, function()
		local f = root and Kit.floor(root.Position + root.CFrame.LookVector * 6, 14)
		if f then
			Fx.burst(stamp, f.Position, Vector3.yAxis, 5)
			Fx.burst(skirt, f.Position + Vector3.new(0, 0.4, 0), Vector3.yAxis, 3)
		end
	end)
	-- the wheels shriek as he heaves it up off the floor (BossPose Throw: squat 0.95 -> on end 1.45 -> overhead 2.0),
	-- then spin down while he holds it up there
	local k = time / 2.75
	task.delay(0.8 * k, function()
		local s = Kit.sound("GurneySqueal", heldGurney(boss) or root, 120, 10)
		if s then
			TweenService:Create(s, TweenInfo.new(1.1 * k, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { PlaybackSpeed = s.PlaybackSpeed * 1.3 }):Play()
			task.delay(1.1 * k, function()
				TweenService:Create(s, TweenInfo.new(0.5 * k), { Volume = 0 }):Play()
			end)
		end
	end)
	task.delay(1.05 * k, Kit.sound, "OrderlyBreath", boss:FindFirstChild("Head"), 120, 14, 0.75, 1.2) -- (the effort of the lift)
	Kit.sound("OrderlyBreath", boss:FindFirstChild("Head"), 120, 14, 0.85, 1.4)
	-- grit sifting off the ceiling over the lane
	local mid = e.from + e.dir * math.min(length, 30) / 2
	local ceil = Kit.ceiling(mid, 30)
	if ceil then
		local strip = Kit.host(CFrame.lookAt(ceil.Position - Vector3.new(0, 0.4, 0), ceil.Position - Vector3.new(0, 0.4, 0) + e.dir), time + 2,
			Vector3.new(4, 0.2, math.min(length, 30)))
		local g1, g2 = grit:Clone(), siftPuff:Clone()
		g1.Parent, g2.Parent = strip, strip
		g1.Enabled, g2.Enabled = true, true
		task.delay(time + 0.3, function()
			g1.Enabled, g2.Enabled = false, false
		end)
	end
	-- the wheels spit sparks off the floor while he drags it round (the held copy's tyres)
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < time and boss.Parent do
			local k = (os.clock() - t0) / time
			local held = heldGurney(boss)
			if held and k > 0.25 and Kit.near(held.Position, 90) then
				local f = Kit.floor(held.Position, 8)
				if f then
					Kit.sparks(f.Position + Vector3.new(0, 0.2, 0), 1 + math.floor(k * 2), -base.LookVector + Vector3.new(0, 0.6, 0), 16, 0.5)
				end
			end
			task.wait(0.14 - 0.06 * k)
		end
	end)
	-- close by: the floor trembles
	Kit.timeline(time, function(u)
		local r = boss:FindFirstChild("HumanoidRootPart")
		local k = r and Kit.felt(r.Position, 18) or 0
		if k > 0 then
			local a = 0.3 * k * u ^ 1.6
			FirstPerson.kick((rng:NextNumber() - 0.5) * a, (rng:NextNumber() - 0.5) * a, (rng:NextNumber() - 0.5) * a)
		end
	end)
end

-- a pale ribbon off both ends of the tumbling gurney (reads its spin at speed)
local function trail(g: BasePart, half: Vector3)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, 0, -half.Z), Vector3.new(0, 0, half.Z)
	a0.Parent, a1.Parent = g, g
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Color = ColorSequence.new(Color3.fromRGB(196, 190, 178))
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.72), NumberSequenceKeypoint.new(1, 1) })
	tr.Lifetime = 0.16
	tr.LightInfluence = 0.8
	tr.FaceCamera = false
	tr.Parent = g
	return tr
end

-- THE NIGHT GUARD's baton in flight: a copy of the one in his fist (hidden locally until he has drawn his spare)
local function guardThrow(e)
	local boss = e.boss
	local src = typeof(boss) == "Instance" and boss:FindFirstChild(e.prop)
	if not (src and src:IsA("BasePart")) then
		return
	end
	local g = src:Clone()
	for _, d in g:GetDescendants() do
		if d:IsA("Motor6D") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
			d.LocalTransparencyModifier = 0
		end
	end
	g.Anchored, g.CanCollide, g.CanQuery, g.CanTouch = true, false, false, false
	g.Parent = Fx.folder
	g.CFrame = e.from
	hideProp(boss, e.prop, true)
	task.delay(math.max(1, e.back or 3), function()
		if boss.Parent then
			hideProp(boss, e.prop, false)
			local a = batonTip(boss)
			if a then -- he draws the spare: a snap of charge at its tip
				Kit.sparks(a.WorldPosition, 4, Vector3.yAxis, 12, 0.8, ICE)
				Kit.sound("ArcZap", a.WorldPosition, 80, 8, 1.3, 0.4)
			end
		end
	end)
	flying[boss] = g
	g:SetAttribute("Prop", e.prop)
	task.delay((e.time or 1) + 3, function()
		if flying[boss] == g then
			flying[boss] = nil
		end
		g:Destroy()
	end)
	local root = boss:FindFirstChild("HumanoidRootPart")
	local tipA = g:FindFirstChild("BatonTip")
	local gripA = g:FindFirstChild("BatonGrip")
	Kit.sound("ElecZap", g.Position, 120, 10, 1.15, 0.7)
	if root then
		Kit.sound("OrderlyHeave", boss:FindFirstChild("Head") or root, 140, 14, 1.25, 0.7)
	end
	-- an ice-blue ribbon off the tumbling tip + a thin one off the grip end
	local tr
	if tipA and gripA then
		local a0 = Instance.new("Attachment")
		a0.Position = tipA.Position:Lerp(gripA.Position, 0.15)
		a0.Parent = g
		tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, tipA
		tr.Color = ColorSequence.new(Color3.fromRGB(235, 248, 255), ICE)
		tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
		tr.Lifetime = 0.14
		tr.LightEmission, tr.LightInfluence = 1, 0
		tr.FaceCamera = false
		tr.Parent = g
	end
	local hum = Sfx.loop("ElecBuzz", g)
	if hum then
		hum.RollOffMaxDistance, hum.RollOffMinDistance = 80, 8
		hum.Volume *= 0.7
	end
	local lag = math.clamp(workspace:GetServerTimeNow() - (e.at or workspace:GetServerTimeNow()), 0, 0.5)
	local time = e.time or 1
	local passed, nextSpit = false, 0
	Kit.timeline(time, function(_, t)
		local tt = math.min(t + lag, time)
		if not g.Parent then
			return
		end
		local cf = Pose.thrown(e, tt)
		g.CFrame = cf
		if t >= nextSpit then
			nextSpit = t + 0.09
			local p = tipA and tipA.WorldPosition or cf.Position
			if Kit.near(p, 110) then
				Kit.sparks(p, 1, -e.dir + Vector3.new(0, 0.4, 0), 12, 0.7, ICE)
				if rng:NextNumber() < 0.35 then
					crackle(function()
						return tipA and tipA.WorldPosition or g.Position
					end, 1.1, 0.08)
				end
			end
		end
		local d = (workspace.CurrentCamera.CFrame.Position - cf.Position).Magnitude
		if d < 8 and not passed then
			passed = true
			FirstPerson.kick(-1.5, (rng:NextNumber() - 0.5) * 3, (rng:NextNumber() - 0.5) * 4)
			Kit.sound("ArcZap", cf.Position, 60, 6, 0.9, 0.8)
		end
	end, function()
		if tr then
			tr.Enabled = false
		end
		if hum then
			hum:Destroy()
		end
	end)
end

-- the baton hits: a cold flash, an arc burst, sparks; the dead baton drops and clatters (local physics), smoking
local function guardBreak(g: BasePart?, e, normal: Vector3)
	local at = e.pos
	Kit.flash(at, ICE, 3, 16, 0.35)
	Fx.burst(iceFlare, at, Vector3.yAxis, 1)
	Kit.sparks(at, 14, normal + Vector3.new(0, 0.4, 0), 30, 0.7, ICE)
	Kit.sparks(at, 6, normal, 18, 1, Color3.fromRGB(226, 240, 255))
	for _ = 1, 3 do
		crackle(function()
			return at
		end, rng:NextNumber(1.5, 3), 0.16)
	end
	Fx.burst(stamp, at, normal, 4)
	if e.wall then
		Fx.burst(plaster, at, normal, 3)
		Impacts.cracks(at + normal * 0.03, normal, 1.4, Color3.fromRGB(28, 30, 34))
	end
	Kit.sound("ElecZap", at, 140, 12, 1, 0.9)
	Kit.sound("PowerSparks", at, 120, 10, 1.1, 0.7)
	Room.flicker(at, 18, 0.35, 0.3)
	if g and g.Parent then
		-- the spent baton falls out of the air and clatters
		for _, d in g:GetDescendants() do
			if d:IsA("Trail") or d:IsA("Sound") then
				d:Destroy()
			end
		end
		g.Anchored = false
		g.CollisionGroup = "Gibs"
		g.CanCollide = true
		g.Massless = false
		g.AssemblyLinearVelocity = normal * 8 + Vector3.new(0, 6, 0)
		g.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-12, 12), rng:NextNumber(-6, 6), rng:NextNumber(-12, 12))
		task.delay(0.5, Kit.sound, "GurneyBump", g, 60, 6, 1.8, 0.5)
		local smoke = steam:Clone()
		smoke.Rate = 6
		smoke.Parent = g
		smoke.Enabled = true
		task.delay(2.5, function()
			smoke.Enabled = false
			if g.Parent then
				for _, d in g:GetDescendants() do
					if d:IsA("BasePart") then
						TweenService:Create(d, TweenInfo.new(0.8), { Transparency = 1 }):Play()
					end
				end
			end
		end)
		task.delay(3.6, g.Destroy, g)
	end
end

function Orderly.Throw(e)
	local boss = e.boss
	if typeof(e.from) ~= "CFrame" or typeof(e.dir) ~= "Vector3" or typeof(e.half) ~= "Vector3" then
		return
	end
	local root = typeof(boss) == "Instance" and boss:FindFirstChild("HumanoidRootPart")
	-- the release: his heave roar, dust kicked off his feet, a thump close by
	if root then
		Kit.sound("OrderlyHeave", boss:FindFirstChild("Head") or root, 160, 16)
		local f = Kit.floor(root.Position, 14)
		if f then
			Fx.burst(stamp, f.Position + e.dir * 1.5, (e.dir + Vector3.new(0, 0.5, 0)).Unit, 8)
			Fx.burst(skirt, f.Position + Vector3.new(0, 0.4, 0), (-e.dir + Vector3.new(0, 0.2, 0)).Unit, 4)
		end
		local k = Kit.felt(root.Position, 30)
		if k > 0 then
			FirstPerson.kick(-2.5 * k, 0, (rng:NextNumber() - 0.5) * 3 * k)
		end
	end
	if e.prop then
		guardThrow(e)
		return
	end
	-- our own copy of the gurney in his hands (the server drops its one a moment later)
	local src = typeof(boss) == "Instance" and heldGurney(boss)
	if not src then
		local key = typeof(boss) == "Instance" and boss:GetAttribute("ModelKey")
		local models = ReplicatedStorage:FindFirstChild("Models")
		local kit = key and models and models:FindFirstChild("Zombies") and models.Zombies:FindFirstChild(key)
		src = kit and kit:FindFirstChild("Gurney")
	end
	if not src then
		return
	end
	local g = src:Clone()
	for _, d in g:GetDescendants() do
		if d:IsA("Motor6D") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
		end
	end
	g.Anchored, g.CanCollide, g.CanQuery, g.CanTouch = true, false, false, false
	-- parented BEFORE it is moved: a WeldConstraint only carries its parts along once it is in the workspace (moved
	-- first, the template's parts stayed where the template sits and the welds locked that gap in: an invisible throw)
	g.Parent = Fx.folder
	g.CFrame = e.from
	if src:IsDescendantOf(workspace) then
		for _, d in src:GetDescendants() do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = 1 -- (the held one, gone from the server a moment later)
			end
		end
	end
	flying[boss] = g
	task.delay((e.time or 1) + 3, function()
		if flying[boss] == g then
			flying[boss] = nil
		end
		g:Destroy()
	end)
	local lag = math.clamp(workspace:GetServerTimeNow() - (e.at or workspace:GetServerTimeNow()), 0, 0.5)
	local time = e.time or 1
	local tr = trail(g, e.half)
	local rattle = Kit.sound("GurneyRush", g, 160, 14)
	local host = Kit.host(CFrame.new(e.from.Position), time + 2)
	local w = wake:Clone()
	w.Rate = 26
	w.Parent = host
	w.Enabled = true
	local quarter = math.rad(e.spin) > 0 and 90 / e.spin or 1 -- a corner strikes the floor every quarter turn
	local lastStrike, passed = -1, false
	Kit.timeline(time, function(_, t)
		local tt = math.min(t + lag, time)
		if not g.Parent then
			return
		end
		local cf = Pose.thrown(e, tt)
		g.CFrame = cf
		host.CFrame = CFrame.new(cf.X, e.floor + 0.4, cf.Z)
		local strike = tt > 0.2 and math.floor(tt / quarter) or -1
		if strike ~= lastStrike and strike >= 0 then
			lastStrike = strike
			local foot = Vector3.new(cf.X, e.floor + 0.15, cf.Z)
			if Kit.near(foot, 110) then
				Kit.sparks(foot, 4, e.dir + Vector3.new(0, 0.5, 0), 26, 0.55)
				Fx.burst(stamp, foot, Vector3.yAxis, 2)
				if strike % 2 == 0 then
					Kit.sound("GurneyBump", foot, 100, 10, 1, 0.8)
				end
			end
		end
		local d = (workspace.CurrentCamera.CFrame.Position - cf.Position).Magnitude
		if d < 9 and not passed then
			passed = true
			FirstPerson.kick(-2, (rng:NextNumber() - 0.5) * 4, (rng:NextNumber() - 0.5) * 6)
			Kit.fov(3, 0.4)
		end
	end, function()
		w.Enabled = false
		tr.Enabled = false
		if rattle then
			TweenService:Create(rattle, TweenInfo.new(0.3), { Volume = 0 }):Play()
			task.delay(0.4, rattle.Destroy, rattle)
		end
	end)
end

-- the gurney comes apart: its own parts as loose scraps (local physics), the wheels rolling off
local function scraps(g: BasePart, dir: Vector3, normal: Vector3, wall: boolean)
	local list = {}
	for _, p in g:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			table.insert(list, p)
		end
	end
	-- bigger pieces first, then every wheel, capped
	table.sort(list, function(a, b)
		return a.Size.Magnitude > b.Size.Magnitude
	end)
	local made, wheelsMade = 0, 0
	local back = wall and normal or dir
	for _, p in list do
		local wheel = p.Name:match("Tyre") or p.Name:match("Wheel")
		if (wheel and wheelsMade < 4) or (not wheel and made < 10 and p.Size.Magnitude > 0.8) then
			local c = Instance.new("Part")
			c.Size, c.CFrame = p.Size, p.CFrame
			c.Color, c.Material, c.Shape = p.Color, p.Material, p:IsA("Part") and p.Shape or Enum.PartType.Block
			c.CanQuery, c.CanTouch, c.CastShadow = false, false, p.Size.Magnitude > 1.5
			c.CollisionGroup = "Gibs"
			c.Massless = false
			c.Parent = Fx.folder
			local side = back:Cross(Vector3.yAxis) * rng:NextNumber(-1, 1)
			if wheel then
				wheelsMade += 1
				-- rolled off along the floor, spinning
				c.AssemblyLinearVelocity = (back * rng:NextNumber(8, 16) + side * 14 + Vector3.new(0, 6, 0))
				c.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-30, 30), 0, rng:NextNumber(-30, 30))
			else
				made += 1
				c.AssemblyLinearVelocity = back * rng:NextNumber(10, 22) + side * 12 + Vector3.new(0, rng:NextNumber(10, 22), 0)
				c.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-8, 8), rng:NextNumber(-8, 8), rng:NextNumber(-8, 8))
			end
			task.delay(rng:NextNumber(5, 7), function()
				if c.Parent then
					TweenService:Create(c, TweenInfo.new(0.8), { Transparency = 1 }):Play()
					task.delay(0.85, c.Destroy, c)
				end
			end)
		end
	end
end

function Orderly.Break(e)
	if typeof(e.pos) ~= "Vector3" or typeof(e.dir) ~= "Vector3" then
		return
	end
	local normal = typeof(e.normal) == "Vector3" and e.normal or -e.dir
	local g = flying[e.boss]
	flying[e.boss] = nil
	if e.prop or (g and g:GetAttribute("Prop")) then
		if typeof(e.cf) == "CFrame" and g.Parent then
			g.CFrame = e.cf
		end
		guardBreak(g, e, normal)
		return
	end
	if g and g.Parent then
		if typeof(e.cf) == "CFrame" then
			g.CFrame = e.cf
		end
		scraps(g, e.dir, normal, e.wall)
		g:Destroy()
	end
	if e.wall then
		wallBreak(e.pos, normal, e.boss)
	else
		-- it ran out of lane on open floor: a skid and a smaller crash
		local at = e.pos
		local f = Kit.floor(at + Vector3.new(0, 2, 0), 10)
		local ground = f and f.Position or at
		Fx.burst(skirt, ground + Vector3.new(0, 0.5, 0), (e.dir + Vector3.new(0, 0.2, 0)).Unit, 7)
		Kit.sparks(ground + Vector3.new(0, 0.3, 0), 8, e.dir + Vector3.new(0, 0.3, 0), 28, 0.5)
		Kit.sound("OrderlySkid", ground, 120, 10)
		Kit.sound("OrderlyCrash", ground, 200, 14, 1.05, 0.7)
		task.delay(0.15, Kit.sound, "Debris", ground, 100, 10)
	end
end

function Orderly.Hit(e)
	local me = Players.LocalPlayer
	if typeof(e.pos) == "Vector3" and e.prop then
		-- the Night Guard's baton: a shock, not a crash
		Kit.sound("ElecZap", e.pos, 100, 8, 1.1, 0.8)
		Kit.sparks(e.pos + Vector3.new(0, 1.5, 0), 10, Vector3.yAxis, 22, 0.9, ICE)
		Kit.flash(e.pos + Vector3.new(0, 1.5, 0), ICE, 2.4, 12, 0.25)
	elseif typeof(e.pos) == "Vector3" then
		Kit.sound("GurneyBump", e.pos, 90, 8)
		Kit.sound("OrderlyWallHit", e.pos, 120, 10, 1.2, 0.7)
	end
	if e.player == me and typeof(e.push) == "Vector3" then
		local char = me.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			root.AssemblyLinearVelocity = e.push
		end
		FirstPerson.kick(-12, (rng:NextNumber() - 0.5) * 16, (rng:NextNumber() < 0.5 and -1 or 1) * 14)
	end
end

-- the lunge crouch: he stamps down to spring (dust, a grunt)
function Orderly.Crouch(e)
	local root = typeof(e.boss) == "Instance" and e.boss:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local f = Kit.floor(root.Position, 14)
	if f then
		Fx.burst(stamp, f.Position, Vector3.yAxis, 6)
	end
	Kit.sound("OrderlyBreath", e.boss:FindFirstChild("Head") or root, 110, 12, 0.9, 1.2)
end

-- the landing: a shockwave ring over the floor, dust skirt all round, floor chunks, lamps jolt, body slam
function Orderly.Land(e)
	if typeof(e.pos) ~= "Vector3" then
		return
	end
	local at = e.pos
	local radius = e.radius or 10
	local hit = workspace:Raycast(at + Vector3.new(0, 1, 0), Vector3.new(0, -3, 0), Kit.params())
	local color = hit and hit.Instance.Color or Color3.fromRGB(120, 114, 104)
	local material = hit and hit.Instance:IsA("BasePart") and hit.Instance.Material or Enum.Material.Concrete
	Kit.floorRing(at, 1, radius * 1.4, 0.5, Color3.fromRGB(255, 226, 190), 0.6, 1.1)
	task.delay(0.08, Kit.floorRing, at, 1, radius * 0.9, 0.6, Color3.fromRGB(176, 168, 152), 0.45, 0.6)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		Fx.burst(skirt, at + Vector3.new(0, 0.5, 0), Vector3.new(math.cos(a), 0.12, math.sin(a)), 2)
	end
	Fx.burst(stamp, at, Vector3.yAxis, 8)
	DustPuff.at(at + Vector3.new(0, 0.4, 0), Vector3.yAxis, "large") -- the asylum's dust, shaken up (user pick 2026-12-14)
	DustPuff.sift(at)
	Kit.chunks(at + Vector3.new(0, 0.4, 0), 12, 0.9, color, material, Vector3.yAxis)
	Impacts.cracks(at + Vector3.new(0, 0.03, 0), Vector3.yAxis, 3.4, Color3.fromRGB(22, 20, 18):Lerp(color, 0.15))
	Room.flicker(at, 30, 0.7, 0.6)
	Kit.sound("OrderlyWallHit", at, 180, 14, 0.85, 1)
	Kit.sound("BossStepBody", at, 160, 14, 0.8)
	task.delay(0.12, Kit.sound, "Debris", at, 100, 10, 1, 0.7)
	local k = Kit.felt(at, 45)
	if k > 0 then
		FirstPerson.kick(-8 * k, (rng:NextNumber() - 0.5) * 6 * k, (rng:NextNumber() - 0.5) * 10 * k)
		Kit.fov(-2.5 * k, 0.5)
	end
	task.delay(0.4, winded, e.boss, 3)
end

return Orderly
