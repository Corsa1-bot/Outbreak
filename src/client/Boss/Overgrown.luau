-- THE OVERGROWN's abilities on the clients (server Zombie/Bosses/Overgrown; design assets/design/Map3/BOSS_ABILITIES.md).
-- Spore green + wet dark rot, never red.
--   Burrow: the club breaks the floor (crack, chunks), it sinks; while its model attr Under is set it is hidden here and
--     a cracking, spore-puffing mound runs under the floor (model attr Mound, 10 Hz); the LOCK ring with tendril tips;
--     the ERUPT (a ring of tendrils lancing up, chunks, the floor torn). Bloom adds tendril spikes along the trail.
--   Pods: the back vents swell, pods arc out and sit ripening (swelling, the pulse quickening and brightening); shot =
--     a harmless pop; ripe = a thick spore cloud for its time.
--   Feed: the club driven in, a web of glowing roots spreads over the floor, the light running IN along them (feeding);
--     torn out = the roots snap; run out = they wither back.
--   Bloom: it splits open: a green flash, a spore burst, the room's lights sicken green.
local RunService = game:GetService("RunService")

local Kit = require(script.Parent.Kit)
local LabFx = require(script.Parent.LabFx)
local Room = require(script.Parent.Room)
local Fx = require(script.Parent.Parent.FX.Fx)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)

local Overgrown = {}
local TEX = Kit.TEX
local rng = Kit.rng

local SPORE = Color3.fromRGB(164, 255, 110)
local DARKSPORE = Color3.fromRGB(60, 110, 40)
local PALE = Color3.fromRGB(232, 255, 204)
local SICK = Color3.fromRGB(206, 255, 140)
local ROT = Color3.fromRGB(46, 58, 34)
local ROOT = Color3.fromRGB(70, 84, 48)
local CRACK = Color3.fromRGB(24, 30, 18)

local function now(): number
	return workspace:GetServerTimeNow()
end

local sporePuff = Kit.emitter({
	Texture = TEX.mist, Color = ColorSequence.new(SICK, SPORE), LightEmission = 0.3, LightInfluence = 0.7,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 3.5) }),
	Transparency = Kit.seq(0, 0.35, 1, 1), Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(3, 8),
	SpreadAngle = Vector2.new(50, 50), Drag = 2, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-30, 30),
}, "2x2")
local dirt = Kit.emitter({
	Texture = TEX.mist, Color = ColorSequence.new(Color3.fromRGB(78, 74, 62)), LightEmission = 0, LightInfluence = 1,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 4) }),
	Transparency = Kit.seq(0, 0.4, 1, 1), Lifetime = NumberRange.new(0.6, 1.1), Speed = NumberRange.new(8, 18),
	SpreadAngle = Vector2.new(40, 40), Drag = 4, Rotation = NumberRange.new(0, 360),
}, "2x2")

-- a tendril: a tapering dark wedge with a glowing tip, lanced up out of the floor at `at` (height h, over time t, held, retracted)
local function tendril(at: Vector3, h: number, t: number, hold: number, lean: Vector3?)
	local w = rng:NextNumber(0.5, 0.9)
	local body = Kit.part("Tendril", Vector3.new(w, 0.1, w), CFrame.new(at), ROOT, Enum.Material.Slate)
	local tip = Kit.part("TendrilTip", Vector3.new(w * 0.6, w * 0.6, w * 0.6), CFrame.new(at), SICK, Enum.Material.Neon)
	tip.Shape = Enum.PartType.Ball
	local tilt = lean or Vector3.zero
	local up = (Vector3.yAxis + tilt).Unit
	local rot = CFrame.fromMatrix(Vector3.zero, up:Cross(Vector3.xAxis).Magnitude > 0.1 and up:Cross(Vector3.xAxis).Unit or Vector3.zAxis, up)
	rot = CFrame.fromMatrix(Vector3.zero, rot.XVector, up, rot.XVector:Cross(up))
	Kit.timeline(t + hold + 0.35, function(_, s)
		local k
		if s < t then
			k = 1 - (1 - s / t) ^ 3
		elseif s < t + hold then
			k = 1
		else
			k = 1 - (s - t - hold) / 0.35
		end
		local len = math.max(0.1, h * k)
		body.Size = Vector3.new(w, len, w)
		body.CFrame = CFrame.new(at) * rot * CFrame.new(0, len / 2, 0)
		tip.CFrame = CFrame.new(at) * rot * CFrame.new(0, len, 0)
	end, function()
		body:Destroy()
		tip:Destroy()
	end)
end

-- ============================================================ BURROW
local burrows = {} -- boss -> { conn, last, trail }

local function mound(boss: Model)
	local st = burrows[boss]
	if st then
		return st
	end
	st = { lastCrack = Vector3.zero }
	burrows[boss] = st
	local host = Kit.host(CFrame.new(), nil, Vector3.one)
	st.host = host
	local a = Instance.new("Attachment")
	a.Parent = host
	local puff = sporePuff:Clone()
	puff.Rate = 14
	puff.Parent = a
	local dust = dirt:Clone()
	dust.Rate = 10
	dust.Speed = NumberRange.new(2, 6)
	dust.Parent = a
	-- the bulge: a few broken floor slabs heaving round the mound
	st.slabs = {}
	-- (5 slabs of 1.4-2.4 read as one dark chip from 25 studs in Play: 7 bigger ones, wider, higher)
	for i = 1, 7 do
		local sz = rng:NextNumber(2.0, 3.2)
		local slab = Kit.part("Mound", Vector3.new(sz, 0.5, sz), CFrame.new(), Color3.fromRGB(68, 66, 60), Enum.Material.Slate)
		slab.Transparency = 1
		st.slabs[i] = { p = slab, a = i / 7 * math.pi * 2 + rng:NextNumber(-0.3, 0.3), r = rng:NextNumber(1.2, 2.6) }
	end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = SPORE, 14, 0
	light.Parent = host
	st.light = light
	st.grind = Kit.sound("BoulderGrind", host, 90, 8, 0.7, 2.2)
	if st.grind then
		st.grind.Looped = true
	end
	st.pos = nil
	st.conn = RunService.RenderStepped:Connect(function(dt)
		local m = boss:GetAttribute("Mound")
		if typeof(m) ~= "Vector3" then
			return
		end
		st.pos = st.pos and st.pos:Lerp(m, math.min(1, dt * 10)) or m
		local p = st.pos
		host.CFrame = CFrame.new(p + Vector3.new(0, 0.4, 0))
		-- (under a gap - the core pit, a stair well - nothing heaves: the mound shows only over floor)
		local onFloor = LabFx.floor(p, 1, 2) ~= nil
		puff.Enabled, dust.Enabled = onFloor, onFloor
		light.Brightness = onFloor and 2 or 0
		for i, s in st.slabs do
			local bob = math.sin(os.clock() * 9 + i) * 0.25
			s.p.Transparency = onFloor and 0 or 1
			s.p.CFrame = CFrame.new(p + Vector3.new(math.cos(s.a) * s.r, 0.35 + bob, math.sin(s.a) * s.r))
				* CFrame.Angles(math.rad(26) * math.cos(s.a), s.a, math.rad(26) * math.sin(s.a))
		end
		if onFloor and (p - st.lastCrack).Magnitude > 3.2 then
			st.lastCrack = p
			Kit.crackDecal(p, Vector3.yAxis, 2.4, CRACK, 2.5, 1.5, 0.8)
		end
	end)
	return st
end

local function endMound(boss: Model)
	local st = burrows[boss]
	burrows[boss] = nil
	if not st then
		return
	end
	st.conn:Disconnect()
	if st.grind then
		st.grind:Destroy()
	end
	for _, s in st.slabs do
		s.p:Destroy()
	end
	st.host:Destroy()
end

local watched = setmetatable({}, { __mode = "k" })
local function watch(boss: Model)
	if typeof(boss) ~= "Instance" or watched[boss] then
		return
	end
	watched[boss] = true
	local function under()
		local on = boss:GetAttribute("Under") == true
		LabFx.hide(boss, on)
		if on then
			mound(boss)
		else
			endMound(boss)
		end
	end
	boss:GetAttributeChangedSignal("Under"):Connect(under)
	under()
end

function Overgrown.Sink(e)
	local pos = typeof(e.pos) == "Vector3" and e.pos
	if not pos then
		return
	end
	watch(e.boss)
	local lead = math.max(0, (e.at or now()) - now())
	task.delay(math.min(0.45, lead), function()
		Kit.sound("GroundCrack", pos, 160, 14, 1.1, 0.9)
		Kit.crackDecal(pos, Vector3.yAxis, 6, CRACK, 3, 2, 0.95)
		Kit.chunks(pos + Vector3.new(0, 0.5, 0), 8, 18, Color3.fromRGB(80, 78, 70), Enum.Material.Slate)
		Fx.burst(dirt, pos + Vector3.new(0, 0.4, 0), Vector3.yAxis, 14)
		Fx.burst(sporePuff, pos + Vector3.new(0, 0.6, 0), Vector3.yAxis, 10)
		Kit.flash(pos + Vector3.new(0, 2, 0), SPORE, 1.6, 12, 0.5)
		if Kit.near(pos, 30) then
			FirstPerson.kick(-3, 0, 2)
		end
	end)
end

function Overgrown.Lock(e)
	local pos = typeof(e.pos) == "Vector3" and e.pos
	if not pos then
		return
	end
	local radius = e.radius or 7
	local lead = math.max(0.3, (e.at or now() + 0.85) - now())
	local edge, edgeImg = LabFx.disc(pos, radius, SPORE, 0, TEX.ring, 2.2)
	local fill, fillImg = LabFx.disc(pos, 1, SICK, 0, TEX.ring, 2)
	local glow = Kit.host(CFrame.new(pos + Vector3.new(0, 1, 0)), lead + 0.1)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = SPORE, radius + 6, 0
	l.Parent = glow
	Kit.sound("QuakeRumble", pos, 120, 12, 1.1, 0.9)
	Kit.sound("WetPull", pos, 90, 8, 0.6, 1.2)
	-- tendril tips peek through the floor round the edge
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		tendril(pos + Vector3.new(math.cos(a), 0, math.sin(a)) * radius * 0.85, 0.9, 0.25, lead - 0.25, Vector3.new(math.cos(a), 0, math.sin(a)) * 0.3)
	end
	Kit.timeline(lead, function(u)
		edgeImg.ImageTransparency = 1 - (0.45 + 0.25 * math.sin(u * 28))
		local r = math.max(1, radius * u)
		fill.Size = Vector3.new(r * 2, 0.05, r * 2)
		fillImg.ImageTransparency = 1 - 0.6 * u
		l.Brightness = 2.2 * u
	end, function()
		edge:Destroy()
		fill:Destroy()
	end)
end

function Overgrown.Erupt(e)
	local pos = typeof(e.pos) == "Vector3" and e.pos
	if not pos then
		return
	end
	local radius = e.radius or 7
	Kit.sound("GroundCrack", pos, 200, 16, 0.8, 1.2)
	Kit.sound("WetPull", pos, 120, 10, 0.7, 1.4)
	Kit.flash(pos + Vector3.new(0, 3, 0), SPORE, 3, 18, 0.6)
	Kit.crackDecal(pos, Vector3.yAxis, radius + 2, CRACK, 5, 2.5, 1)
	Kit.floorRing(pos, 1, radius + 2, 0.4, SICK, 0.85, 2.2)
	Kit.chunks(pos + Vector3.new(0, 0.5, 0), 12, 28, Color3.fromRGB(80, 78, 70), Enum.Material.Slate)
	Fx.burst(dirt, pos + Vector3.new(0, 0.5, 0), Vector3.yAxis, 20)
	Fx.burst(sporePuff, pos + Vector3.new(0, 1, 0), Vector3.yAxis, 16)
	-- the lances: a ring at the edge leaning out, a few in the middle straight up
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2 + rng:NextNumber(-0.15, 0.15)
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		tendril(pos + d * radius * rng:NextNumber(0.55, 0.95), rng:NextNumber(5, 8), 0.12, 0.5, d * 0.45)
	end
	for _ = 1, 4 do
		tendril(pos + Vector3.new(rng:NextNumber(-2, 2), 0, rng:NextNumber(-2, 2)), rng:NextNumber(6, 9), 0.1, 0.4)
	end
	Room.flicker(pos, 30, 0.6, 0.6)
	if Kit.near(pos, 24) then
		FirstPerson.kick(-6, 0, 4)
		Kit.fov(5, 0.45)
	end
	for _, h in e.hits or {} do
		LabFx.push(h, 1.1)
	end
	if typeof(e.boss) == "Instance" then
		endMound(e.boss)
	end
end

function Overgrown.Spike(e)
	local pos = typeof(e.pos) == "Vector3" and e.pos
	if not pos then
		return
	end
	local lead = math.max(0.2, (e.at or now() + 1) - now())
	local r = e.radius or 2.4
	local d, img = LabFx.disc(pos, r, SPORE, 0.15, TEX.ring, 2)
	Kit.timeline(lead, function(u)
		img.ImageTransparency = 1 - (0.15 + 0.55 * u)
	end, function()
		d:Destroy()
		Kit.sound("WetPull", pos, 70, 6, 1.3, 0.6)
		for _ = 1, 3 do
			tendril(pos + Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)), rng:NextNumber(3, 4.5), 0.08, 0.35,
				Vector3.new(rng:NextNumber(-0.3, 0.3), 0, rng:NextNumber(-0.3, 0.3)))
		end
	end)
end

-- ============================================================ SPORE PODS
local pods = {} -- id -> state

local function ventPoint(boss, i: number): Vector3?
	return LabFx.point(boss, { i % 2 == 1 and "GasVentA" or "GasVentB" }, { "UpperTorso" }, Vector3.new(0, 1, 1.2))
end

function Overgrown.FlingWarn(e)
	local boss = e.boss
	if typeof(boss) ~= "Instance" then
		return
	end
	local lead = math.max(0.2, (e.at or now() + 0.8) - now())
	local hosts = {}
	for i = 1, 2 do
		local p = ventPoint(boss, i)
		if p then
			local h = Kit.host(CFrame.new(p), lead + 0.15)
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness = SPORE, 8, 0
			l.Parent = h
			local a = Instance.new("Attachment")
			a.Parent = h
			local puff = sporePuff:Clone()
			puff.Rate = 10
			puff.Speed = NumberRange.new(1, 3)
			puff.Parent = a
			puff.Enabled = true
			table.insert(hosts, { h = h, l = l, i = i })
		end
	end
	Kit.sound("WetPull", hosts[1] and hosts[1].h.Position or boss:GetPivot().Position, 100, 10, 0.8, 1)
	Kit.timeline(lead, function(u)
		for _, h in hosts do
			local p = ventPoint(boss, h.i)
			if p and h.h.Parent then
				h.h.CFrame = CFrame.new(p)
				h.l.Brightness = 1.4 * u * (0.7 + 0.3 * math.sin(u * 30))
			end
		end
	end)
end

local function podModel(at: Vector3)
	-- a thin membrane over a solid glowing spore core (an opaque shell hid the core: a dull bush in Play; a Glass
	-- shell hides every see-through part behind it, so the core stays solid and the shell is SmoothPlastic)
	local body = Kit.part("Pod", Vector3.new(1.6, 1.8, 1.6), CFrame.new(at), Color3.fromRGB(70, 96, 44), Enum.Material.SmoothPlastic)
	body.Shape = Enum.PartType.Ball
	body.Transparency = 0.55
	local core = Kit.part("PodCore", Vector3.new(1, 1.1, 1), CFrame.new(at), SPORE, Enum.Material.Neon)
	core.Shape = Enum.PartType.Ball
	core.Transparency = 0
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = SPORE, 7, 0.3, false
	l.Parent = core
	return body, core, l
end

function Overgrown.Pod(e)
	if typeof(e.from) ~= "Vector3" or typeof(e.to) ~= "Vector3" then
		return
	end
	local st = { id = e.id }
	pods[e.id] = st
	local body, core, light = podModel(e.from)
	st.body, st.core, st.light = body, core, light
	local fly = math.max(0.2, (e.at or now()) + (e.time or 0.8) - now())
	local ripenAt = (e.at or now()) + (e.time or 0.8) + (e.ripen or 7)
	local trailA = Instance.new("Attachment")
	trailA.Parent = core
	local wisp = sporePuff:Clone()
	wisp.Rate = 20
	wisp.Size = NumberSequence.new(0.5, 1.6)
	wisp.Parent = trailA
	wisp.Enabled = true
	Kit.timeline(fly, function(u)
		local p = LabFx.arc(e.from, e.to, u, 6) + Vector3.new(0, 0.9, 0)
		body.CFrame = CFrame.new(p) * CFrame.Angles(u * 6, u * 4, 0)
		core.CFrame = body.CFrame
	end, function()
		wisp.Enabled = false
		if pods[e.id] ~= st then
			return
		end
		local seat = e.to + Vector3.new(0, 0.85, 0)
		body.CFrame, core.CFrame = CFrame.new(seat), CFrame.new(seat)
		Kit.sound("WetPull", seat, 80, 8, 1.2, 0.7)
		Fx.burst(sporePuff, seat, Vector3.yAxis, 4)
		local base = Kit.part("PodRoots", Vector3.new(2.6, 0.12, 2.6), CFrame.new(e.to + Vector3.new(0, 0.06, 0)), ROOT, Enum.Material.Slate)
		base.Shape = Enum.PartType.Cylinder
		base.CFrame = CFrame.new(e.to + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, 0, math.rad(90))
		base.Size = Vector3.new(0.12, 2.8, 2.8)
		st.base = base
		-- its reach on the floor (the cloud's radius), pulsing with it: you see which ones to shoot first
		local ring, ringImg = LabFx.disc(e.to, 8, SPORE, 0, TEX.ring, 1.6)
		st.ring = ring
		-- ripening: it swells, the pulse quickens and brightens toward the burst
		st.stop = Kit.timeline(math.max(0.1, ripenAt - now()) + 0.5, function()
			local left = ripenAt - now()
			local k = math.clamp(1 - left / (e.ripen or 7), 0, 1)
			local beat = math.sin(os.clock() * (3 + 12 * k * k))
			local s = 1.6 + 1.2 * k + 0.08 * beat * (0.5 + k)
			body.Size = Vector3.new(s, s * 1.12, s)
			core.Size = body.Size * 0.72
			body.CFrame = CFrame.new(e.to + Vector3.new(0, s * 0.5, 0))
			core.CFrame = body.CFrame
			core.Color = DARKSPORE:Lerp(SPORE, 0.35 + 0.65 * math.max(k, beat * k))
			ringImg.ImageTransparency = 1 - (0.08 + 0.4 * k * k) * (0.6 + 0.4 * beat)
			core.Color = SPORE:Lerp(Color3.fromRGB(240, 255, 120), k)
			light.Brightness = 0.3 + 1.3 * k * (0.6 + 0.4 * beat)
		end)
	end)
end

local function dropPod(id)
	if id == nil then
		return nil
	end
	local st = pods[id]
	pods[id] = nil
	if not st then
		return nil
	end
	if st.stop then
		st.stop()
	end
	local at = st.body.Position
	st.body:Destroy()
	st.core:Destroy()
	if st.base then
		st.base:Destroy()
	end
	if st.ring then
		st.ring:Destroy()
	end
	return at
end

function Overgrown.PodPop(e)
	local at = dropPod(e.id) or (typeof(e.pos) == "Vector3" and e.pos)
	if not at then
		return
	end
	if e.wither then
		Fx.burst(sporePuff, at, Vector3.yAxis, 3)
		return
	end
	Kit.sound("BloaterPop", at, 90, 8, 1.5, 0.6)
	Fx.burst(sporePuff, at, Vector3.yAxis, 6)
	Kit.chunks(at, 4, 10, Color3.fromRGB(96, 112, 60), Enum.Material.Slate, nil, 0.6)
end

local cloud = Kit.emitter({
	Texture = TEX.mist, Color = ColorSequence.new(SICK, SPORE), LightEmission = 0.15, LightInfluence = 0.85,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 7) }),
	Transparency = Kit.seq(0, 1, 0.25, 0.45, 0.75, 0.55, 1, 1), Lifetime = NumberRange.new(2, 3), Speed = NumberRange.new(0.5, 1.5),
	SpreadAngle = Vector2.new(180, 180), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-15, 15),
	Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
}, "2x2")
function Overgrown.PodBurst(e)
	local pos = dropPod(e.id) or (typeof(e.pos) == "Vector3" and e.pos)
	if not pos then
		return
	end
	if typeof(e.pos) == "Vector3" then
		pos = e.pos
	end
	local r, time = e.radius or 8, e.time or 6
	Kit.sound("BloaterPop", pos, 140, 12, 0.7, 1.1)
	local hiss = Kit.sound("GasHiss", pos, 90, 8, 0.6, 1)
	Kit.flash(pos + Vector3.new(0, 2, 0), SPORE, 2, 14, 0.5)
	Kit.floorRing(pos, 1, r, 0.5, SICK, 0.8)
	local host = Kit.host(CFrame.new(pos + Vector3.new(0, 2.5, 0)), time + 3.5, Vector3.new(r * 1.6, 4, r * 1.6))
	local c = cloud:Clone()
	c.Parent = host -- (Cylinder volume on the host's box)
	c.Rate = 14
	c.Enabled = true
	Fx.burst(sporePuff, pos + Vector3.new(0, 1, 0), Vector3.yAxis, 14)
	local d, img = LabFx.disc(pos, r, SPORE, 0.35, TEX.ring, 1.2)
	local edge = LabFx.edges("Spore", SPORE)
	local inside = false
	Kit.timeline(time, function(u)
		img.ImageTransparency = 1 - 0.35 * (1 - u * u)
		local root = LabFx.myRoot()
		local k = 0
		if root then
			local off = root.Position - pos
			k = ((off * Vector3.new(1, 0, 1)).Magnitude < r and off.Y > -2 and off.Y < 9) and 0.5 or 0
		end
		if k > 0 or inside then
			inside = k > 0
			edge(k)
		end
	end, function()
		c.Enabled = false
		d:Destroy()
		if inside then
			edge(0)
		end
		if hiss then
			hiss:Stop()
		end
	end)
end

LabFx.props("OvergrownPod", function(m)
	LabFx.onHit(m, function(at)
		Kit.sound("WetPull", at, 50, 6, 1.6, 0.35)
		Fx.burst(sporePuff, at, Vector3.yAxis, 2)
		local st = pods[m:GetAttribute("PodId") or -1]
		if st and st.core then
			st.core.Transparency = 0
			task.delay(0.08, function()
				if st.core.Parent then
					st.core.Transparency = 0.3
				end
			end)
		end
	end)
end)

-- ============================================================ ROOT FEED
local feeds = {} -- boss -> state

function Overgrown.FeedWarn(e)
	local boss = e.boss
	local root = typeof(boss) == "Instance" and boss:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local lead = math.max(0.2, (e.at or now() + 0.9) - now())
	local feet = LabFx.floor(root.Position, 0, 12) or root.Position
	local d, img = LabFx.disc(feet, 3, SPORE, 0, TEX.ring, 2)
	Kit.sound("WetPull", feet, 100, 10, 0.6, 1)
	Kit.timeline(lead, function(u)
		local r = 3 + 3 * u
		d.Size = Vector3.new(r * 2, 0.05, r * 2)
		img.ImageTransparency = 1 - 0.7 * u
	end, function()
		d:Destroy()
		Kit.sound("GroundCrack", feet, 120, 12, 1.3, 0.7)
		Kit.crackDecal(feet, Vector3.yAxis, 5, CRACK, 6, 2, 0.9)
		Fx.burst(dirt, feet + Vector3.new(0, 0.4, 0), Vector3.yAxis, 10)
	end)
end

function Overgrown.Feed(e)
	local pos = typeof(e.pos) == "Vector3" and e.pos
	if not pos then
		return
	end
	local boss = e.boss
	local grow, radius, time = e.grow or 6, e.radius or 22, e.time or 4.5
	local start = e.at or now()
	-- the web: roots out from the club along the floor (each a chain of short floor segments that follow the floor and
	-- stop at a wall), with branches; a ring of light at the growing edge; light running IN along them
	local roots, branches = {}, {}
	local n = 14
	for i = 1, n do
		local a = i / n * math.pi * 2 + rng:NextNumber(-0.12, 0.12)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local pts = Kit.groundLine(pos + dir * 1.5, dir, radius - 1, 1.6)
		-- a branch off each root halfway out, 35 deg to one side
		if #pts > 4 then
			local mid = pts[math.floor(#pts / 2)]
			local bd = CFrame.Angles(0, math.rad(i % 2 == 0 and 35 or -35), 0) * dir
			local more = Kit.groundLine(mid, bd, (radius - (mid - pos).Magnitude) * 0.7, 1.6)
			if #more > 1 then
				local bsegs = {}
				for k = 1, #more - 1 do
					local w = 0.5 * (1 - k / (#more + 2)) + 0.15
					local seg = Kit.part("Root", Vector3.new(w, 0.18, 1), CFrame.new(), ROOT, Enum.Material.Slate)
					Kit.segment(seg, more[k], more[k + 1], w, 0.08)
					seg.Transparency = 1
					local vein = Kit.part("Vein", Vector3.new(w * 0.4, 0.05, 1), CFrame.new(), SPORE, Enum.Material.Neon)
					Kit.segment(vein, more[k], more[k + 1], w * 0.4, 0.18)
					vein.Transparency = 1
					bsegs[k] = { seg = seg, vein = vein, d = (mid - pos).Magnitude + (k - 0.5) * 1.6 }
				end
				branches[#branches + 1] = bsegs
			end
		end
		local segs = {}
		for k = 1, #pts - 1 do
			local w = 1.0 * (1 - k / (#pts + 2)) + 0.22
			local seg = Kit.part("Root", Vector3.new(w, 0.18, 1), CFrame.new(), ROOT, Enum.Material.Slate)
			Kit.segment(seg, pts[k], pts[k + 1], w, 0.08)
			seg.Transparency = 1
			local vein = Kit.part("Vein", Vector3.new(w * 0.3, 0.05, 1), CFrame.new(), SPORE, Enum.Material.Neon)
			Kit.segment(vein, pts[k], pts[k + 1], w * 0.3, 0.18)
			vein.Transparency = 1
			segs[k] = { seg = seg, vein = vein, d = 1.5 + (k - 0.5) * 1.6 }
		end
		roots[i] = segs
	end
	for _, b in branches do
		table.insert(roots, b)
	end
	local edge, edgeImg = LabFx.disc(pos, 1, SPORE, 0, TEX.ring, 2)
	local glow = Kit.host(CFrame.new(pos + Vector3.new(0, 1.5, 0)))
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = SPORE, 16, 0
	l.Parent = glow
	local gulp = Kit.sound("TubeBubbles", pos, 80, 10, 0.8, 2)
	if gulp then
		gulp.Looped = true
	end
	local webEdge = LabFx.edges("Web", SPORE)
	local st = { roots = roots, edge = edge, glow = glow, gulp = gulp, done = false, on = false }
	feeds[boss] = st
	st.stop = Kit.timeline(time + 0.2, function(_, t)
		local tt = now() - start
		local r = math.min(radius, grow * tt)
		for _, segs in roots do
			for _, s in segs do
				if s.d <= r then
					s.seg.Transparency = 0
					-- the light runs in toward it
					local wave = 0.5 + 0.5 * math.sin(s.d * 0.9 + t * 9)
					s.vein.Transparency = 0.75 - 0.6 * wave
				end
			end
		end
		edge.Size = Vector3.new(math.max(1, r) * 2, 0.05, math.max(1, r) * 2)
		edgeImg.ImageTransparency = 1 - (0.55 + 0.15 * math.sin(t * 10))
		l.Brightness = 1.4 + 0.4 * math.sin(t * 7)
		-- caught on the web here: the green edges + the drag
		local on = (LabFx.me():GetAttribute("WebbedUntil") or 0) > now()
		if on or st.on then
			st.on = on
			webEdge(on and 0.45 or 0)
		end
	end)
	-- a pulse back up the club every 0.9 s (feeding)
	task.spawn(function()
		while not st.done and feeds[boss] == st do
			Kit.floorRing(pos, math.min(radius, grow * (now() - start)), 1, 0.6, SICK, 0.35)
			task.wait(0.9)
		end
	end)
end

local function endFeed(boss, snap: boolean)
	local st = feeds[boss]
	feeds[boss] = nil
	if not st then
		return
	end
	st.done = true
	if st.stop then
		st.stop()
	end
	if st.on then
		LabFx.edges("Web", SPORE)(0)
	end
	if st.gulp then
		st.gulp:Destroy()
	end
	st.edge:Destroy()
	st.glow:Destroy()
	local all = {}
	for _, segs in st.roots do
		for _, s in segs do
			table.insert(all, s)
		end
	end
	if snap then
		for i = 1, #all, 4 do
			local s = all[i]
			if s.seg.Transparency < 1 then
				Kit.chunks(s.seg.Position, 1, 12, ROOT, Enum.Material.Slate, nil, 0.5)
			end
		end
	end
	Kit.timeline(snap and 0.35 or 1.2, function(u)
		for _, s in all do
			if s.seg.Transparency < 1 then
				s.seg.Transparency = math.max(s.seg.Transparency, u)
			end
			s.vein.Transparency = 1
		end
	end, function()
		for _, s in all do
			s.seg:Destroy()
			s.vein:Destroy()
		end
	end)
end

function Overgrown.FeedBreak(e)
	local pos = typeof(e.pos) == "Vector3" and e.pos or Vector3.zero
	Kit.sound("WetPull", pos, 160, 14, 0.5, 1.5)
	Kit.sound("BloaterPop", pos, 140, 12, 1.1, 0.8)
	Kit.flash(pos + Vector3.new(0, 3, 0), SICK, 2.6, 16, 0.5)
	Kit.floorRing(pos, 2, 12, 0.35, PALE, 0.8)
	Kit.chunks(pos + Vector3.new(0, 1, 0), 8, 24, ROOT, Enum.Material.Slate)
	Fx.burst(sporePuff, pos + Vector3.new(0, 2, 0), Vector3.yAxis, 12)
	endFeed(e.boss, true)
end

function Overgrown.FeedEnd(e)
	endFeed(e.boss, false)
end

-- ============================================================ BLOOM (P2)
local sick = {} -- boss -> Room handle
function Overgrown.Bloom(e)
	local boss = e.boss
	local root = typeof(boss) == "Instance" and boss:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local at = root.Position
	Kit.sound("BloaterPop", at, 220, 18, 0.5, 1.3)
	Kit.sound("WetPull", at, 200, 16, 0.45, 1.4)
	task.delay(0.8, function()
		Kit.flash(at + Vector3.new(0, 5, 0), SICK, 3.2, 18, 0.9)
		Kit.airRing(at + Vector3.new(0, 4, 0), 2, 18, 0.6, SICK, 0.6)
		Kit.floorRing(at - Vector3.new(0, 3, 0), 2, 22, 0.6, SPORE, 0.8)
		Fx.burst(sporePuff, at + Vector3.new(0, 4, 0), Vector3.yAxis, 30)
		Kit.chunks(at + Vector3.new(0, 4, 0), 10, 26, Color3.fromRGB(96, 112, 60), Enum.Material.Slate)
		if Kit.near(at, 40) then
			FirstPerson.kick(-6, 2, 5)
			Kit.grade(1.2, SICK, 0.1, -0.15, 4, 0.05)
		end
	end)
	-- the room sickens: the lights round the fight ease toward spore green and stay a little that way
	if not sick[boss] then
		local h = Room.grab(at, 70)
		sick[boss] = h
		local t0 = os.clock()
		Room.drive(h, function(s)
			local k = math.clamp((os.clock() - t0 - 0.8) / 1.2, 0, 1)
			local hold = 0.35 + 0.65 * math.max(0, 1 - math.max(0, os.clock() - t0 - 3) / 3) -- strong, then settles
			s.light.Color = s.color:Lerp(SICK, 0.75 * k * hold)
		end)
	end
end

function Overgrown.track(model: Model)
	watch(model)
end

local function clear(model)
	endMound(model)
	endFeed(model, false)
	if sick[model] then
		Room.release(sick[model])
		sick[model] = nil
	end
	if typeof(model) == "Instance" then
		LabFx.hide(model, false)
	end
end
function Overgrown.untrack(model: Model)
	clear(model)
end
function Overgrown.dead(e)
	clear(e.boss)
	for id in pods do
		Overgrown.PodPop({ id = id, wither = true })
	end
end

return Overgrown
