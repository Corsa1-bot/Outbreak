-- THE HEAD DOCTOR's VFX + sound (server: Zombie/Bosses/HeadDoctor). Timelines (assets/design/Map2Bosses/abilities.md):
-- VOLLEY  anticipation (0.5 s): syringes fan out in his fingers with a glint each, his mutter rises.
--         flight: each syringe flies needle first on its arc, a thin sedative trail + glints, a whip on release.
--         release (land): glass shards + glinting splinters, a sedative splash on the floor, the cloud blooms (flat floor
--         mist + slow billows + glowing motes + a breathing green light), shatter + hiss.
--         linger (Cloud.Time): the cloud breathes and thins out; the splash dries off.
-- SEDATED (you): green edges creep in with each dose, a slowed heartbeat, the view sways and blurs on each beat.
-- BELL    anticipation (Release 1.1 s): the hand bell rings, the lamps round him sicken (dim + green), a green glow wells
--         up where each nurse will rise, whispers. release: mist bursts, they claw up.
-- TETHER  a nurse in reach heals him: a pulsing green beam nurse -> chest, motes flowing along it, a soft glow on him.
--         A fallback aura nurse (only when the Nurse type is missing): a soft green ring breathing at its feet.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Fx = require(script.Parent.Parent.FX.Fx)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Kit = require(script.Parent.Kit)
local Room = require(script.Parent.Room)

local HeadDoctor = {}
local rng = Kit.rng
local TEX = Kit.TEX
local SEDATE = Color3.fromRGB(110, 235, 170) -- the sedative (hue family: pale mint core -> green -> dark teal edge)
local SEDATE_DEEP = Color3.fromRGB(30, 150, 110)
local GLASS = Color3.fromRGB(214, 236, 230)
local STEEL = Color3.fromRGB(190, 196, 200)

local shards = Kit.emitter({
	Texture = TEX.shard,
	Color = ColorSequence.new(Color3.fromRGB(230, 255, 246), SEDATE),
	LightEmission = 0.6, LightInfluence = 0.2,
	Size = Kit.seq(0, 0.32, 1, 0.12),
	Transparency = Kit.seq(0, 0, 0.7, 0.2, 1, 1),
	Lifetime = NumberRange.new(0.4, 0.75),
	Speed = NumberRange.new(9, 18),
	SpreadAngle = Vector2.new(70, 70),
	Acceleration = Vector3.new(0, -50, 0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-400, 400),
})
local splash = Kit.emitter({
	Texture = TEX.mist,
	Color = ColorSequence.new(SEDATE, SEDATE_DEEP),
	LightEmission = 0.35, LightInfluence = 0.3,
	Size = Kit.seq(0, 0.5, 1, 1.8),
	Transparency = Kit.seq(0, 0.2, 1, 1),
	Lifetime = NumberRange.new(0.35, 0.6),
	Speed = NumberRange.new(6, 12),
	SpreadAngle = Vector2.new(55, 55),
	Acceleration = Vector3.new(0, -30, 0),
}, "2x2")
local floorMist = Kit.emitter({
	Texture = TEX.mist,
	Color = ColorSequence.new(Color3.fromRGB(150, 220, 186), Color3.fromRGB(90, 160, 130)),
	LightEmission = 0.25, LightInfluence = 0.3,
	Size = Kit.seq(0, 2, 0.5, 4, 1, 5.5),
	Transparency = Kit.seq(0, 1, 0.25, 0.45, 0.8, 0.6, 1, 1),
	Lifetime = NumberRange.new(1.8, 2.6),
	Speed = NumberRange.new(0.4, 1.2),
	Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
	SpreadAngle = Vector2.new(5, 5),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-14, 14),
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
	Rate = 14,
}, "2x2")
local billow = Kit.emitter({
	Texture = TEX.wisps,
	Color = ColorSequence.new(Color3.fromRGB(160, 226, 196), Color3.fromRGB(100, 170, 140)),
	LightEmission = 0.3, LightInfluence = 0.35,
	Size = Kit.seq(0, 1.2, 1, 4.2),
	Transparency = Kit.seq(0, 1, 0.2, 0.5, 1, 1),
	Lifetime = NumberRange.new(2, 3),
	Speed = NumberRange.new(0.6, 1.6),
	SpreadAngle = Vector2.new(30, 30),
	Acceleration = Vector3.new(0, 0.5, 0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-20, 20),
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
	Rate = 6,
}, "4x4")
local motes = Kit.emitter({
	Texture = TEX.flare,
	Color = ColorSequence.new(Color3.fromRGB(200, 255, 226), SEDATE),
	LightEmission = 1, LightInfluence = 0,
	Size = Kit.seq(0, 0, 0.3, 0.16, 1, 0),
	Lifetime = NumberRange.new(1.2, 2),
	Speed = NumberRange.new(0.3, 1),
	SpreadAngle = Vector2.new(180, 180),
	Acceleration = Vector3.new(0, 0.6, 0),
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
	Rate = 9,
})
local glint = Kit.emitter({
	Texture = TEX.flare,
	Color = ColorSequence.new(Color3.fromRGB(240, 255, 250)),
	LightEmission = 1, LightInfluence = 0,
	Size = Kit.seq(0, 0, 0.3, 0.7, 1, 0),
	Lifetime = NumberRange.new(0.18, 0.25),
	Speed = NumberRange.new(0),
	Rotation = NumberRange.new(0, 360),
})
local rise = Kit.emitter({
	Texture = TEX.mist,
	Color = ColorSequence.new(Color3.fromRGB(170, 230, 200)),
	LightEmission = 0.3, LightInfluence = 0.4,
	Size = Kit.seq(0, 1.2, 1, 4),
	Transparency = Kit.seq(0, 0.3, 1, 1),
	Lifetime = NumberRange.new(1, 1.6),
	Speed = NumberRange.new(6, 12),
	SpreadAngle = Vector2.new(30, 30),
	Drag = 3,
	Rotation = NumberRange.new(0, 360),
}, "2x2")
local healMotes = Kit.emitter({
	Texture = TEX.flare,
	Color = ColorSequence.new(Color3.fromRGB(200, 255, 220), SEDATE),
	LightEmission = 1, LightInfluence = 0,
	Size = Kit.seq(0, 0, 0.25, 0.3, 1, 0),
	Lifetime = NumberRange.new(0.8, 1.2),
	Speed = NumberRange.new(1.5, 3),
	SpreadAngle = Vector2.new(40, 40),
	Rate = 10,
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
})

-- a syringe (in code: glass barrel with the sedative in it, needle, plunger, finger flange), length ~1.1
local function syringe(): Model
	local m = Instance.new("Model")
	m.Name = "Syringe"
	local function add(name, size, cf, color, material, transp)
		local p = Instance.new("Part")
		p.Name = name
		p.Shape = Enum.PartType.Cylinder
		p.Size, p.CFrame, p.Color = size, cf, color
		p.Material = material
		p.Transparency = transp or 0
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Parent = m
		return p
	end
	-- along -Z (needle first): cylinders lie on X, so turn them
	local r = CFrame.Angles(0, math.rad(90), 0)
	m.PrimaryPart = add("Barrel", Vector3.new(0.6, 0.16, 0.16), r, GLASS, Enum.Material.Glass, 0.45)
	add("Dose", Vector3.new(0.5, 0.11, 0.11), CFrame.new(0, 0, -0.04) * r, SEDATE, Enum.Material.Neon)
	add("Needle", Vector3.new(0.42, 0.03, 0.03), CFrame.new(0, 0, -0.5) * r, STEEL, Enum.Material.SmoothPlastic)
	add("Hub", Vector3.new(0.08, 0.09, 0.09), CFrame.new(0, 0, -0.32) * r, STEEL, Enum.Material.SmoothPlastic)
	add("Plunger", Vector3.new(0.34, 0.05, 0.05), CFrame.new(0, 0, 0.44) * r, STEEL, Enum.Material.SmoothPlastic)
	add("Thumb", Vector3.new(0.03, 0.2, 0.2), CFrame.new(0, 0, 0.62) * r, STEEL, Enum.Material.SmoothPlastic)
	add("Flange", Vector3.new(0.03, 0.26, 0.26), CFrame.new(0, 0, 0.3) * r, GLASS, Enum.Material.SmoothPlastic, 0.2)
	return m
end

-- the wind-up: syringes appear fanned between his fingers, each with a glint
function HeadDoctor.Wind(e)
	local boss = e.boss
	local hand = typeof(boss) == "Instance" and (boss:FindFirstChild("RightHand") or boss:FindFirstChild("Head"))
	if not hand then
		return
	end
	local lead = math.max(0.15, (e.at or workspace:GetServerTimeNow() + 0.5) - workspace:GetServerTimeNow())
	local list = {}
	for i = 1, 3 do
		local s = syringe()
		s.Parent = Fx.folder
		table.insert(list, s)
		task.delay(0.06 * i, Fx.burst, glint, hand.Position, Vector3.yAxis, 1)
	end
	Kit.sound("DoctorMutter", boss:FindFirstChild("Head"), 80, 10, 1.25, 1.3)
	local mark = hand:FindFirstChild("SyringeThrow") -- (his own model: fan them from the syringe he holds)
	Kit.timeline(lead, function()
		local base = mark and mark:IsA("Attachment") and CFrame.new(mark.WorldPosition) * hand.CFrame.Rotation or hand.CFrame * CFrame.new(0, -0.45, 0)
		for i, s in list do
			local fan = CFrame.Angles(0, 0, math.rad((i - 2) * 22))
			s:PivotTo(base * fan * CFrame.Angles(math.rad(-90), 0, 0))
		end
	end, function()
		for _, s in list do
			s:Destroy()
		end
	end)
end

-- the cloud a syringe bursts into + its splash, for `linger` s
local function cloud(at: Vector3, radius: number, linger: number)
	local hit = Kit.floor(at, 6)
	local g = hit and hit.Position or at
	local host = Kit.host(CFrame.new(g + Vector3.new(0, 0.4, 0)), linger + 3.2, Vector3.new(radius * 1.6, 0.4, radius * 1.6))
	local list = {}
	for _, t in { floorMist, billow, motes } do
		local e = t:Clone()
		e.Parent = host
		e.Enabled = true
		table.insert(list, e)
	end
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = SEDATE, 9, 0, false
	light.Parent = host
	-- the splash on the floor: a tinted splat on a SurfaceGui, glowing a little, drying out at the end
	local plate = Kit.part("Splash", Vector3.new(radius * 1.3, 0.05, radius * 1.3), CFrame.new(g + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0))
	plate.Transparency = 1
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.LightInfluence = 0.45
	gui.Brightness = 1.4
	gui.CanvasSize = Vector2.new(256, 256)
	gui.Parent = plate
	local img = Instance.new("ImageLabel")
	img.Size = UDim2.fromScale(1, 1)
	img.BackgroundTransparency = 1
	img.Image = TEX.splat
	img.ImageColor3 = SEDATE:Lerp(SEDATE_DEEP, 0.4)
	img.ImageTransparency = 0.25
	img.Parent = gui
	Kit.timeline(linger + 3, function(u, t)
		local k = t < 0.25 and t / 0.25 or t > linger and math.max(0, 1 - (t - linger) / 1) or 1
		light.Brightness = 1.4 * k * (0.8 + 0.2 * math.sin(t * 3.2))
		img.ImageTransparency = 1 - 0.75 * (t > linger and math.max(0, 1 - (t - linger) / 2.5) or 1)
		if t > linger then
			for _, e in list do
				e.Enabled = false
			end
		end
	end, function()
		plate:Destroy()
	end)
end

function HeadDoctor.Syringe(e)
	if typeof(e.from) ~= "Vector3" or typeof(e.to) ~= "Vector3" then
		return
	end
	local from, to, time, lob = e.from, e.to, math.max(e.time or 0.6, 0.2), e.lob or 3
	if not Kit.near(from, 220) then
		task.delay(time, cloud, to, e.cloud or 4, e.linger or 4.5)
		return
	end
	local s = syringe()
	s.Parent = Fx.folder
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, 0.05, 0), Vector3.new(0, -0.05, 0)
	a0.Parent, a1.Parent = s.PrimaryPart, s.PrimaryPart
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = 0.18
	trail.LightEmission, trail.LightInfluence = 0.8, 0
	trail.FaceCamera = true
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Color = ColorSequence.new(Color3.fromRGB(220, 255, 236), SEDATE)
	trail.Transparency = NumberSequence.new(0.3, 1)
	trail.Parent = s.PrimaryPart
	Kit.sound("SyringeThrow", from, 90, 8)
	local function at(u: number): Vector3
		return from:Lerp(to, u) + Vector3.new(0, 4 * lob * u * (1 - u), 0)
	end
	local lastGlint = 0
	Kit.timeline(time, function(u, t)
		local p, q = at(u), at(math.min(u + 0.02, 1))
		if (q - p).Magnitude > 1e-3 then
			s:PivotTo(CFrame.lookAt(p, q))
		end
		if t - lastGlint > 0.12 then
			lastGlint = t
			Fx.burst(glint, p, Vector3.yAxis, 1)
		end
	end, function()
		s:Destroy()
		-- release: glass + the dose bursting out
		local g = to + Vector3.new(0, 0.3, 0)
		Fx.burst(shards, g, Vector3.yAxis, 14)
		Fx.burst(splash, g, Vector3.yAxis, 10)
		Fx.burst(glint, g + Vector3.new(0, 0.3, 0), Vector3.yAxis, 2)
		Kit.chunks(g, 4, 0.5, GLASS, Enum.Material.Glass, Vector3.yAxis, 0.35)
		Kit.flash(g + Vector3.new(0, 1, 0), SEDATE, 2.2, 12, 0.4)
		Kit.sound("SyringeShatter", g, 100, 8)
		Kit.sound("SyringeHiss", g, 80, 8)
		cloud(to, e.cloud or 4, e.linger or 4.5)
	end)
end

-- the bell: he rings for his nurses; the lamps round him sicken; a green glow wells up where each will rise
function HeadDoctor.Bell(e)
	local boss = e.boss
	local root = typeof(boss) == "Instance" and boss:FindFirstChild("HumanoidRootPart")
	if not root or type(e.spots) ~= "table" then
		return
	end
	local lead = math.max(0.3, (e.at or workspace:GetServerTimeNow() + 1) - workspace:GetServerTimeNow())
	Kit.sound("DoctorBell", boss:FindFirstChild("RightHand") or root, 220, 16)
	local h = Room.grab(root.Position, 40)
	local t0 = os.clock()
	local sick = Color3.fromRGB(120, 235, 160)
	Room.drive(h, function(s)
		local t = os.clock() - t0
		local k = t < lead and (t / lead) ^ 1.6 or math.max(0, 1 - (t - lead) / 1.4)
		local wobble = 0.85 + 0.15 * math.sin(t * 9 + s.seed)
		s.light.Brightness = s.base * (1 - 0.6 * k) * wobble
		s.light.Color = s.color:Lerp(sick, 0.85 * k)
	end)
	task.delay(lead + 1.5, Room.release, h)
	for _, spot in e.spots do
		if typeof(spot) == "Vector3" then
			local host = Kit.host(CFrame.new(spot + Vector3.new(0, 0.3, 0)), lead + 3, Vector3.new(3.2, 0.4, 3.2))
			local m = floorMist:Clone()
			m.Rate = 22
			m.Parent = host
			m.Enabled = true
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Shadows = SEDATE, 10, 0, false
			l.Parent = host
			TweenService:Create(l, TweenInfo.new(lead, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Brightness = 2.6 }):Play()
			Kit.floorRing(spot, 0.5, 3.2, lead, SEDATE, 0.6, 1.4)
			task.delay(lead + 1, function()
				m.Enabled = false
				TweenService:Create(l, TweenInfo.new(0.8), { Brightness = 0 }):Play()
			end)
		end
	end
end

function HeadDoctor.Nurses(e)
	if type(e.spots) ~= "table" then
		return
	end
	for i, spot in e.spots do
		if typeof(spot) == "Vector3" then
			task.delay((i - 1) * 0.08, function()
				Fx.burst(rise, spot + Vector3.new(0, 0.4, 0), Vector3.yAxis, 14)
				Fx.burst(motes, spot + Vector3.new(0, 1, 0), Vector3.yAxis, 8)
				Kit.flash(spot + Vector3.new(0, 1.5, 0), SEDATE, 2.4, 12, 0.6)
				Kit.sound("NurseRise", spot, 90, 10)
			end)
		end
	end
end

-- ---------------------------------------------------------------- tethers + auras (polled; nothing to replicate)
local tethers = {} -- nurse -> { beam, a0, a1, glow }
local auras = {} -- nurse -> { part, img }
local doctor -- the tracked doctor model

local function clearTether(z)
	local t = tethers[z]
	tethers[z] = nil
	if t then
		for _, d in t do
			if typeof(d) == "Instance" then
				d:Destroy()
			end
		end
	end
end

local function tetherFor(z: Model, boss: Model)
	local from = z:FindFirstChild("UpperTorso") or z:FindFirstChild("HumanoidRootPart")
	local to = boss:FindFirstChild("UpperTorso") or boss:FindFirstChild("HumanoidRootPart")
	if not from or not to then
		return nil
	end
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Parent, a1.Parent = from, to
	-- his own model: the heal runs into the IV bag on his stand
	local iv = boss:FindFirstChild("IVStand")
	local bag = iv and iv:FindFirstChild("IVBag")
	if bag and bag:IsA("Attachment") then
		a1.Parent = iv
		a1.WorldPosition = bag.WorldPosition
	end
	local beams = {}
	for i, spec in { { 0.5, 0.2, TEX.energy, 0.45 }, { 1.4, 0.9, TEX.band, 0.7 } } do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = a0, a1
		b.Width0, b.Width1 = spec[1], spec[2]
		b.Texture = spec[3]
		b.TextureMode = Enum.TextureMode.Wrap
		b.TextureLength = 3
		b.TextureSpeed = 1.6 * i
		b.LightEmission, b.LightInfluence = 1, 0
		b.FaceCamera = true
		b.Segments = 12
		b.CurveSize0, b.CurveSize1 = 2, -1
		b.Color = ColorSequence.new(Color3.fromRGB(200, 255, 226), SEDATE)
		b.Transparency = NumberSequence.new(spec[4])
		b.ZOffset = i == 1 and 0.1 or 0
		b.Parent = a0
		table.insert(beams, b)
	end
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness = SEDATE, 8, 0.8
	glow.Parent = a1
	local m = healMotes:Clone()
	m.Parent = to
	m.Enabled = true
	return { a0, a1, glow, m, beam = beams[1], halo = beams[2] }
end

local function auraFor(z: Model)
	local root = z:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil
	end
	local p = Kit.part("NurseAura", Vector3.new(7, 0.05, 7), root.CFrame)
	p.Transparency = 1
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.LightInfluence = 0
	gui.Brightness = 1.3
	gui.Parent = p
	local img = Instance.new("ImageLabel")
	img.Size = UDim2.fromScale(1, 1)
	img.BackgroundTransparency = 1
	img.Image = TEX.ring
	img.ImageColor3 = SEDATE
	img.Parent = gui
	return { part = p, img = img, root = root }
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	local now = os.clock()
	-- per frame: pulse the beams and keep the auras under their nurses
	for z, t in tethers do
		if t.beam and t.beam.Parent then
			local k = 0.5 + 0.5 * math.sin(now * 6)
			t.beam.Transparency = NumberSequence.new(0.25 + 0.35 * k)
			t.halo.Transparency = NumberSequence.new(0.6 + 0.25 * k)
		end
	end
	for z, a in auras do
		if a.root.Parent then
			local f = Kit.floor(a.root.Position, 8)
			a.part.CFrame = CFrame.new((f and f.Position or a.root.Position - Vector3.new(0, 3, 0)) + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, now * 0.6, 0)
			local s = 6 + 1.2 * math.sin(now * 3)
			a.part.Size = Vector3.new(s, 0.05, s)
			a.img.ImageTransparency = 0.45 + 0.2 * math.sin(now * 3)
		end
	end
	if acc < 0.25 then
		return
	end
	acc = 0
	local folder = workspace:FindFirstChild("Zombies")
	for _, z in folder and folder:GetChildren() or {} do
		local alive = z:FindFirstChildOfClass("Humanoid")
		alive = alive and alive.Health > 0
		if z:GetAttribute("BossNurse") then
			local want = alive and z:GetAttribute("Healing") and doctor and doctor.Parent
			if want and not tethers[z] then
				tethers[z] = tetherFor(z, doctor) or nil
			elseif not want and tethers[z] then
				clearTether(z)
			end
			local wantAura = alive and z:GetAttribute("HealAura")
			if wantAura and not auras[z] then
				auras[z] = auraFor(z)
			end
		end
	end
	for z in tethers do
		if not z.Parent then
			clearTether(z)
		end
	end
	for z, a in auras do
		local h = z.Parent and z:FindFirstChildOfClass("Humanoid")
		if not h or h.Health <= 0 then
			auras[z] = nil
			a.part:Destroy()
		end
	end
end)

-- ---------------------------------------------------------------- sedated: the screen (local player)
function HeadDoctor.start()
	local player = Players.LocalPlayer
	local edges = Kit.edges("Sedated", SEDATE_DEEP, 0.3)
	local beatAt, pulse = 0, nil
	RunService.RenderStepped:Connect(function()
		local left = (player:GetAttribute("StunnedUntil") or 0) - workspace:GetServerTimeNow()
		local on = player:GetAttribute("StunTint") == "Sedate" and left > 0
		if not on then
			edges(0)
			if pulse then
				pulse:Destroy()
				pulse = nil
			end
			return
		end
		local dose = player:GetAttribute("SedateDose") or 1
		local k = math.clamp(left / 1.2, 0, 1) * (0.45 + 0.18 * dose)
		-- a slowed heartbeat: two thumps, a long gap; the edges swell and the view sways on each
		local beat = (os.clock() * (0.95 - 0.1 * dose)) % 1
		local thump = math.max(math.exp(-((beat - 0.05) / 0.05) ^ 2), 0.7 * math.exp(-((beat - 0.22) / 0.05) ^ 2))
		edges(k * (0.75 + 0.25 * thump))
		if not pulse then
			pulse = Sfx.loop("SedatePulse")
		end
		if pulse then
			pulse.Volume = 0.35 * k
			pulse.PlaybackSpeed = 0.75 - 0.05 * dose
		end
		if os.clock() - beatAt > 0.9 and thump > 0.9 then
			beatAt = os.clock()
			FirstPerson.kick(0.6 * dose, (rng:NextNumber() - 0.5) * 1.2 * dose, (rng:NextNumber() - 0.5) * 2 * dose)
		end
	end)
end

function HeadDoctor.track(model: Model)
	doctor = model
end

function HeadDoctor.untrack(model: Model)
	if doctor == model then
		doctor = nil
	end
	for z in tethers do
		clearTether(z)
	end
end

function HeadDoctor.dead(e)
	HeadDoctor.untrack(e.boss)
end

return HeadDoctor
