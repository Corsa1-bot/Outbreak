-- THE PATIENT's VFX + sound (server: Zombie/Bosses/Patient). Timelines (assets/design/Map2Bosses/abilities.md):
-- LIGHTS OUT  anticipation (Release 1.3 s): it arches back; electricity crawls over it (shock-therapy arcs), the lamps
--               near it buzz and stutter harder and harder, the camera trembles close by.
--             climax: the shriek; every lamp in the map SURGES (a white pop) then dies in a wave running out from it,
--               neon goes dead, the screen drops to a cold dark grade, the power-down burst + breaker clunks.
--             linger (the dark, Time s): its eyes burn cold, faint arcs flicker over it now and then (you glimpse it),
--               your own eyes adjust (a weak warm light round you), its throat clicks as it listens.
--             release: the lamps stutter back on (failed strikes, buzz) and the grade lifts; on its death a surge first.
-- NOISE       a ring of sound at whoever made the noise (shots: a ring standing up + one on the floor; reloads and
--               sprints: the floor ring), red when it is the hunted player's.
-- HUNTED      you: a heartbeat, red edges pulsing, its click when it locks on.
-- POUNCE      a soft cold ring where it will land, its eyes streak in, the landing lights it in a cold flash.
-- Late join / reconnect: workspace attr Blackout (server time the lights return) puts you straight in the dark.
-- THE OVERGROWN (Map 3, BossKind Overgrown) runs this brain with his own look (kind branches): while he lives, slow
-- wet drips off his Drip* markers (a splash now and then) and thin spore wisps leaking from his Gas* vents (culled).
-- SHRIEK anticipation: the sacs swell + hiss (leaks thicken, spore puffs, a sick green glow on him), lamps stutter
-- green. LIGHTS OUT climax: he VENTS (dense toxic gas from every sac + tube end, spores, a green flash + ring, hiss),
-- linger: a low gas haze rolls over the floor round him for the dark (trailing him), a spore glow now and then where he
-- is instead of the arcs. POUNCE: a gas puff off him on the leap, a gas splat + puff where he lands, green rings.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Fx = require(script.Parent.Parent.FX.Fx)
local DustPuff = require(script.Parent.Parent.FX.DustPuff)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Lightning = require(script.Parent.Parent.FX.Lightning)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Kit = require(script.Parent.Kit)
local Room = require(script.Parent.Room)
local Impacts = require(script.Parent.Impacts)
local Settings = require(script.Parent.Parent.Settings)

local Patient = {}
local rng = Kit.rng
local COLD = Color3.fromRGB(170, 200, 255)
local VOLT = Color3.fromRGB(150, 180, 255)
local RED = Color3.fromRGB(255, 60, 50)

local kit = Lightning.kit(VOLT)
local boss -- the tracked Patient

-- ---------------------------------------------------------------- THE OVERGROWN (kind branches)
local SPORE = Color3.fromRGB(156, 255, 26)
local GAS = Color3.fromRGB(150, 186, 72)
local GAS_DEEP = Color3.fromRGB(78, 104, 44)
local WET = Color3.fromRGB(176, 198, 168)

local function isOvergrown(model): boolean
	return typeof(model) == "Instance" and model:GetAttribute("BossKind") == "Overgrown"
end
local function particlesOn(): boolean
	return Settings.get("Particles") ~= false
end

-- the vent: dense heavy toxic gas rolling out of the sacs + tube ends (sinks a little; reads in the dark)
local gasBurst = Kit.emitter({
	Texture = Kit.TEX.wisps,
	Color = ColorSequence.new(GAS, GAS_DEEP),
	LightEmission = 0.2, LightInfluence = 0.25,
	Size = Kit.seq(0, 1.4, 0.4, 4.5, 1, 7.5),
	Transparency = Kit.seq(0, 0.35, 0.6, 0.55, 1, 1),
	Lifetime = NumberRange.new(2.5, 4),
	Speed = NumberRange.new(6, 14),
	SpreadAngle = Vector2.new(35, 35),
	Drag = 2.2,
	Acceleration = Vector3.new(0, -0.8, 0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-25, 25),
}, "4x4")
-- the low haze it leaves rolling over the floor round him (the lights-out time)
local gasHaze = Kit.emitter({
	Texture = Kit.TEX.mist,
	Color = ColorSequence.new(Color3.fromRGB(128, 156, 74), Color3.fromRGB(70, 92, 44)),
	LightEmission = 0.15, LightInfluence = 0.25,
	Size = Kit.seq(0, 3, 0.5, 6.5, 1, 8.5),
	Transparency = Kit.seq(0, 1, 0.3, 0.6, 0.8, 0.72, 1, 1),
	Lifetime = NumberRange.new(3, 5),
	Speed = NumberRange.new(0.5, 1.6),
	Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
	SpreadAngle = Vector2.new(6, 6),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-10, 10),
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
	Rate = 10,
}, "2x2")
-- a thin spore wisp leaking off a vent while he lives
local leak = Kit.emitter({
	Texture = Kit.TEX.wisps,
	Color = ColorSequence.new(Color3.fromRGB(176, 206, 96), GAS_DEEP),
	LightEmission = 0.25, LightInfluence = 0.3,
	Size = Kit.seq(0, 0.3, 1, 1.7),
	Transparency = Kit.seq(0, 0.6, 1, 1),
	Lifetime = NumberRange.new(1.5, 2.4),
	Speed = NumberRange.new(0.4, 1.2),
	SpreadAngle = Vector2.new(25, 25),
	Acceleration = Vector3.new(0, 0.3, 0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-30, 30),
	Rate = 2,
}, "4x4")
-- glowing spores drifting in the gas
local spores = Kit.emitter({
	Texture = Kit.TEX.flare,
	Color = ColorSequence.new(Color3.fromRGB(226, 255, 160), SPORE),
	LightEmission = 1, LightInfluence = 0,
	Size = Kit.seq(0, 0, 0.3, 0.14, 1, 0),
	Lifetime = NumberRange.new(1.4, 2.4),
	Speed = NumberRange.new(0.8, 3),
	SpreadAngle = Vector2.new(60, 60),
	Drag = 1.2,
	Acceleration = Vector3.new(0, 0.4, 0),
})
-- slow wet drips off the tubes, the mask, the fingers
local drip = Kit.emitter({
	Texture = Kit.TEX.needle,
	Color = ColorSequence.new(WET),
	LightEmission = 0.1, LightInfluence = 0.8,
	Size = NumberSequence.new(0.07),
	Squash = NumberSequence.new(-1.3),
	Orientation = Enum.ParticleOrientation.VelocityParallel,
	Rotation = NumberRange.new(90),
	Lifetime = NumberRange.new(0.5, 0.7),
	Speed = NumberRange.new(0.3, 0.8),
	Acceleration = Vector3.new(0, -45, 0),
	EmissionDirection = Enum.NormalId.Bottom,
	Rate = 1.2,
})
local dripSplash = Kit.emitter({
	Texture = Kit.TEX.mist,
	Color = ColorSequence.new(WET, Color3.fromRGB(120, 140, 112)),
	LightEmission = 0.05, LightInfluence = 0.85,
	Size = Kit.seq(0, 0.2, 1, 0.7),
	Transparency = Kit.seq(0, 0.35, 1, 1),
	Lifetime = NumberRange.new(0.25, 0.4),
	Speed = NumberRange.new(2, 4),
	SpreadAngle = Vector2.new(70, 70),
	Acceleration = Vector3.new(0, -20, 0),
}, "2x2")

-- his vents (Attachments on his model): GasVentA/B (the sacs), GasTube0..2 (the torn tubes), GasLeg
local function vents(model: Instance, drips: boolean): { Attachment }
	local list = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Attachment") and (if drips then d.Name:match("^Drip") else d.Name:match("^Gas")) then
			table.insert(list, d)
		end
	end
	return list
end

-- living layers while he is tracked: drips + leaking wisps (culled past 90 studs, off with Particles)
local ooze = {} -- model -> { emitters, conn }
local function oozeOff(model)
	local o = ooze[model]
	ooze[model] = nil
	if o then
		o.conn:Disconnect()
		for _, e in o.list do
			e:Destroy()
		end
	end
end
local function oozeOn(model: Model)
	if ooze[model] then
		return
	end
	local o = { list = {} }
	for _, a in vents(model, true) do
		local e = drip:Clone()
		e.Parent = a
		table.insert(o.list, e)
	end
	for _, a in vents(model, false) do
		local e = leak:Clone()
		e.Parent = a
		table.insert(o.list, e)
	end
	local drops = vents(model, true)
	local acc, splashAcc = 0, 0
	o.conn = RunService.Heartbeat:Connect(function(dt)
		acc += dt
		splashAcc += dt
		if not model.Parent then
			oozeOff(model)
			return
		end
		if acc > 0.5 then
			acc = 0
			local r = model:FindFirstChild("HumanoidRootPart")
			local on = r and Kit.near(r.Position, 90) and particlesOn() or false
			for _, e in o.list do
				e.Enabled = on
			end
		end
		-- now and then a drop lands: a small wet splash under it
		if splashAcc > 0.7 and #drops > 0 then
			splashAcc = rng:NextNumber(-0.3, 0)
			local a = drops[rng:NextInteger(1, #drops)]
			if a.Parent and Kit.near(a.WorldPosition, 50) and particlesOn() then
				local f = Kit.floor(a.WorldPosition, 14)
				if f then
					Fx.burst(dripSplash, f.Position + Vector3.new(0, 0.05, 0), Vector3.yAxis, 3)
				end
			end
		end
	end)
	ooze[model] = o
end

-- the VENT: a big burst from every vent, spores, a hiss
local function vent(model: Instance, count: number)
	for _, a in vents(model, false) do
		local d = a.WorldPosition - (model:FindFirstChild("UpperTorso") or a.Parent).Position
		local dir = (d.Magnitude > 0.1 and d.Unit or Vector3.yAxis) + Vector3.new(0, 0.6, 0)
		Fx.burst(gasBurst, a.WorldPosition, dir.Unit, count)
		Fx.burst(spores, a.WorldPosition, dir.Unit, math.ceil(count * 0.6))
	end
end

-- the haze rolling over the floor round him for `time` s (it trails him: the emitter host follows his feet)
local function haze(model: Instance, time: number)
	if not particlesOn() then
		return
	end
	local r = model:FindFirstChild("HumanoidRootPart")
	if not r then
		return
	end
	local host = Kit.host(CFrame.new(r.Position), time + 6, Vector3.new(22, 0.6, 22))
	local e = gasHaze:Clone()
	e.Parent = host
	e.Enabled = true
	local s = spores:Clone()
	s.Rate = 6
	s.Parent = host
	s.Enabled = true
	task.spawn(function()
		local stop = os.clock() + time
		while os.clock() < stop and model.Parent and host.Parent do
			local rr = model:FindFirstChild("HumanoidRootPart")
			local f = rr and Kit.floor(rr.Position, 12)
			if f then
				host.CFrame = CFrame.new(f.Position + Vector3.new(0, 0.5, 0))
			end
			e.Enabled = rr ~= nil and Kit.near(rr.Position, 140)
			task.wait(0.4)
		end
		e.Enabled, s.Enabled = false, false
	end)
end

-- a gas splat where he lands: a stain on the floor + a low puff
local function splat(g: Vector3)
	local plate = Kit.part("GasSplat", Vector3.new(7, 0.05, 7), CFrame.new(g + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0))
	plate.Transparency = 1
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.LightInfluence = 0.6
	gui.Brightness = 1.2
	gui.CanvasSize = Vector2.new(256, 256)
	gui.Parent = plate
	local img = Instance.new("ImageLabel")
	img.Size = UDim2.fromScale(1, 1)
	img.BackgroundTransparency = 1
	img.Image = Kit.TEX.splat
	img.ImageColor3 = GAS_DEEP
	img.ImageTransparency = 0.3
	img.Parent = gui
	TweenService:Create(img, TweenInfo.new(4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { ImageTransparency = 1 }):Play()
	task.delay(4.2, plate.Destroy, plate)
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		Fx.burst(gasBurst, g + Vector3.new(0, 0.6, 0), Vector3.new(math.cos(a), 0.15, math.sin(a)), 2)
	end
	Fx.burst(spores, g + Vector3.new(0, 1, 0), Vector3.yAxis, 6)
end

-- SHRIEK (anticipation): the sacs swell and hiss (the leaks thicken, spores puff), the lamps stutter sick green
local function swell(b: Instance, root: BasePart, lead: number)
	local h = Room.grab(root.Position, 60)
	local t0 = os.clock()
	Room.drive(h, function(s)
		local k = math.clamp((os.clock() - t0) / lead, 0, 1) ^ 1.6
		local near = 1 - s.d / 60
		local drop = math.noise(s.seed, (os.clock() - t0) * (8 + 26 * k)) > 0.35 - 0.6 * k * near
		s.light.Brightness = s.base * (drop and 0.15 or 1)
		s.light.Color = s.color:Lerp(GAS, 0.5 * k * near)
	end)
	task.delay(lead, Room.release, h)
	Kit.sound("FlickerBuzz", root, 80, 10)
	Kit.sound("GasHiss", root, 90, 10, 0.8, 0.8)
	local list = vents(b, false)
	local o = ooze[b]
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness, glow.Shadows = SPORE, 10, 0, false
	glow.Parent = b:FindFirstChild("UpperTorso") or root
	local lastPuff = 0
	Kit.timeline(lead, function(u, t)
		local k = u ^ 1.6
		if o then
			for _, e in o.list do
				if e.Name ~= "Drip" and e.Texture == leak.Texture then
					e.Rate = 2 + 14 * k
				end
			end
		end
		glow.Brightness = 2.2 * k * (0.8 + 0.2 * math.sin(t * 14))
		if t - lastPuff > 0.35 - 0.2 * k and particlesOn() then
			lastPuff = t
			local a = list[rng:NextInteger(1, math.max(1, #list))]
			if a and a.Parent then
				Fx.burst(spores, a.WorldPosition, Vector3.yAxis, 2)
				Fx.burst(gasBurst, a.WorldPosition, Vector3.yAxis, 1)
			end
		end
		local kk = Kit.felt(root.Position, 22)
		if kk > 0 then
			local a = 0.5 * kk * k
			FirstPerson.kick((rng:NextNumber() - 0.5) * a, (rng:NextNumber() - 0.5) * a, (rng:NextNumber() - 0.5) * a)
		end
	end, function()
		glow:Destroy()
		if o then
			for _, e in o.list do
				if e.Texture == leak.Texture then
					e.Rate = leak.Rate
				end
			end
		end
	end)
	task.delay(math.max(0, lead - 0.25), function()
		Kit.sound("PatientShriek", b:FindFirstChild("Head") or root, 280, 22)
		Kit.sound("PatientShriekBody", b:FindFirstChild("Head") or root, 280, 22)
	end)
end


-- ---------------------------------------------------------------- the dark
local dark = nil -- { h = Room handle, neon = {}, grade, light, t0, outAt, backAt }
local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "Blackout"
grade.Enabled = false
grade.Parent = Lighting

local function neonParts()
	local list = {}
	local map = workspace:FindFirstChild("Map")
	for _, d in map and map:GetDescendants() or {} do
		if d:IsA("BasePart") and d.Material == Enum.Material.Neon then
			table.insert(list, { part = d, color = d.Color })
		end
	end
	return list
end

local function lightsBack(surge: boolean)
	local d = dark
	if not d or d.backAt then
		return
	end
	d.backAt = os.clock()
	d.surge = surge
	Kit.sound("PowerBreaker", nil)
	task.delay(0.35, Kit.sound, "PowerBreaker", nil)
	-- the grade lifts as they come back; the lamps strike (Room driver below); neon buzzes on with them
	for _, n in d.neon do
		task.delay(rng:NextNumber(0.3, 1.6), function()
			if dark == d and n.part.Parent then
				for _ = 1, rng:NextInteger(1, 3) do
					n.part.Material = Enum.Material.Neon
					task.wait(rng:NextNumber(0.03, 0.08))
					n.part.Material = Enum.Material.SmoothPlastic
					task.wait(rng:NextNumber(0.05, 0.14))
				end
				n.part.Material = Enum.Material.Neon
				n.part.Color = n.color
			end
		end)
	end
	task.delay(2.2, function()
		if dark ~= d then
			return
		end
		Room.release(d.h)
		for _, n in d.neon do
			if n.part.Parent then
				n.part.Material, n.part.Color = Enum.Material.Neon, n.color
			end
		end
		for k, v in d.lighting do
			Lighting[k] = v
		end
		grade.Enabled = false
		if d.eye then
			d.eye:Destroy()
		end
		if d.conn then
			d.conn:Disconnect()
		end
		dark = nil
	end)
end

-- the lamps die in a wave out from `from` (nil = all at once: late join)
local function lightsOut(from: Vector3?, untilAt: number)
	if dark then
		dark.untilAt = untilAt
		return
	end
	local d = { t0 = os.clock(), untilAt = untilAt, neon = neonParts(), lighting = {} }
	dark = d
	d.h = Room.grab(from or Vector3.zero, 1e5)
	for _, s in d.h.lights do
		s.out = from and (s.pos - from).Magnitude / 140 * 0.7 or 0 -- seconds until it dies
	end
	Room.drive(d.h, function(s)
		local t = os.clock() - d.t0
		if d.backAt then
			-- coming back: failed strikes, then on (a surge first after its death)
			local b = os.clock() - d.backAt - (s.seed % 1) * 0.9
			local level = b < 0 and 0 or b < 0.5 and ((math.noise(s.seed, b * 18) > 0.1) and 0.8 or 0) or 1
			if d.surge and b > 0.5 and b < 0.9 then
				level = 1.5 - (b - 0.5) * 1.25
			end
			s.light.Brightness = s.base * level
			return
		end
		local u = t - s.out
		local level = u < -0.12 and 1 or u < 0 and 1.7 or u < 0.25 and ((math.noise(s.seed, u * 30) > 0) and 0.4 or 0) or 0
		s.light.Brightness = s.base * level
	end)
	for _, n in d.neon do
		local wait_ = from and (n.part.Position - from).Magnitude / 140 * 0.7 or 0
		task.delay(wait_, function()
			if dark == d and not d.backAt and n.part.Parent then
				n.part.Material = Enum.Material.SmoothPlastic
				n.part.Color = n.color:Lerp(Color3.new(0, 0, 0), 0.75)
			end
		end)
	end
	for _, k in { "Ambient", "OutdoorAmbient", "Brightness" } do
		d.lighting[k] = Lighting[k]
	end
	-- the grade: dark, cold, drained; eased in over the wave, out when the lamps return
	grade.Enabled = true
	local cam = workspace.CurrentCamera
	local eyeHost = Kit.part("EyesAdjust", Vector3.one * 0.2, cam.CFrame)
	eyeHost.Transparency = 1
	local eye = Instance.new("PointLight")
	eye.Color, eye.Range, eye.Brightness, eye.Shadows = Color3.fromRGB(255, 214, 170), 13, 0, false
	eye.Parent = eyeHost
	d.eye = eyeHost
	d.conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - d.t0
		local k = math.clamp((t - 0.25) / 0.8, 0, 1)
		if d.backAt then
			k = math.max(0, 1 - (os.clock() - d.backAt) / 1.6)
		end
		grade.Brightness = -0.07 * k
		grade.Contrast = 0.18 * k
		grade.Saturation = -0.5 * k
		grade.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(150, 168, 210), k)
		Lighting.Ambient = d.lighting.Ambient:Lerp(Color3.new(0, 0, 0), 0.75 * k)
		Lighting.OutdoorAmbient = d.lighting.OutdoorAmbient:Lerp(Color3.new(0, 0, 0), 0.75 * k)
		-- your eyes adjust: a weak warm light round you, a few seconds into the dark
		eyeHost.CFrame = cam.CFrame * CFrame.new(0, -0.6, -1)
		eye.Brightness = 0.55 * math.clamp((t - 1.5) / 2.5, 0, 1) * k
	end)
end

-- ---------------------------------------------------------------- events
local function eyes(model: Model): BasePart?
	local head = model:FindFirstChild("Head")
	if not head or head:FindFirstChild("PatientGlow") then
		return head
	end
	-- two small cold eyes + a faint light (it is how you find it in the dark); its own model has designed eyes: light only
	local own = false
	for _, d in head:GetDescendants() do
		if d:IsA("BasePart") and d.Name:match("Eye$") then
			own = true
			break
		end
	end
	for _, x in own and {} or { -0.22, 0.22 } do
		local e = Instance.new("Part")
		e.Name = "PatientEyes"
		e.Shape = Enum.PartType.Ball
		e.Size = Vector3.one * 0.16
		e.Material = Enum.Material.Neon
		e.Color = COLD
		e.CanCollide, e.CanQuery, e.CanTouch, e.Massless, e.CastShadow = false, false, false, true, false
		-- PatientBoss: the head box also spans his horns, so by its size an eye hung in the air: on the (tilted) blindfold
		e.CFrame = head.CFrame * (if model:GetAttribute("ModelKey") == "PatientBoss"
			then CFrame.new(0.115, -0.007, -0.87) * CFrame.Angles(0, 0, math.rad(19.5)) * CFrame.new(x * 1.3, 0, 0)
			else CFrame.new(x * head.Size.X / 1.2, head.Size.Y * 0.08, -head.Size.Z * 0.49))
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = head, e
		w.Parent = e
		e.Parent = head
	end
	local l = Instance.new("PointLight")
	l.Name = "PatientGlow"
	l.Color, l.Range, l.Brightness, l.Shadows = isOvergrown(model) and SPORE or COLD, 7, 0.6, false
	l.Parent = head
	return head
end

function Patient.Shriek(e)
	local b = e.boss
	local root = typeof(b) == "Instance" and b:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local lead = math.max(0.3, (e.at or workspace:GetServerTimeNow() + 1.3) - workspace:GetServerTimeNow())
	if isOvergrown(b) then
		swell(b, root, lead)
		return
	end
	-- shock-therapy arcs crawl over it, harder as it builds
	Lightning.body(b, kit, VOLT, lead + 0.4)
	-- the lamps near it buzz and stutter, worse and worse
	local h = Room.grab(root.Position, 60)
	local t0 = os.clock()
	Room.drive(h, function(s)
		local k = math.clamp((os.clock() - t0) / lead, 0, 1) ^ 1.6
		local near = 1 - s.d / 60
		local drop = math.noise(s.seed, (os.clock() - t0) * (8 + 26 * k)) > 0.35 - 0.6 * k * near
		s.light.Brightness = s.base * (drop and 0.15 or 1)
		s.light.Color = s.color:Lerp(COLD, 0.5 * k * near)
	end)
	task.delay(lead, Room.release, h)
	Kit.sound("FlickerBuzz", root, 80, 10)
	task.delay(math.max(0, lead - 0.25), function()
		Kit.sound("PatientShriek", b:FindFirstChild("Head") or root, 280, 22)
		Kit.sound("PatientShriekBody", b:FindFirstChild("Head") or root, 280, 22)
	end)
	Kit.timeline(lead, function(u)
		local k = Kit.felt(root.Position, 22)
		if k > 0 then
			local a = 0.5 * k * u ^ 1.6
			FirstPerson.kick((rng:NextNumber() - 0.5) * a, (rng:NextNumber() - 0.5) * a, (rng:NextNumber() - 0.5) * a)
		end
	end)
end

function Patient.LightsOut(e)
	local b = e.boss
	local root = typeof(b) == "Instance" and b:FindFirstChild("HumanoidRootPart")
	local from = root and root.Position or workspace.CurrentCamera.CFrame.Position
	lightsOut(from, workspace:GetServerTimeNow() + (e.time or 16))
	Kit.sound("PowerDown", nil)
	Kit.sound("PowerBreaker", nil)
	task.delay(0.25, Kit.sound, "PowerBreaker", nil)
	local grown = isOvergrown(b)
	if root and grown then
		-- he VENTS: the gas goes out of every sac and tube end, the room goes dark round it
		vent(b, 14)
		Kit.flash(root.Position + Vector3.new(0, 3, 0), SPORE, 3, 18, 0.7)
		Kit.floorRing(from - Vector3.new(0, 2.5, 0), 2, 30, 1.1, GAS, 0.5, 1.3)
		Kit.sound("VaultHiss", root, 160, 14, 0.85, 1)
		Kit.sound("GasHiss", root, 120, 12, 0.7, 1)
		haze(b, e.time or 16)
	elseif root then
		Fx.burst(kit.flare, root.Position + Vector3.new(0, 2, 0), Vector3.yAxis, 2)
		Kit.flash(root.Position + Vector3.new(0, 3, 0), COLD, 3.2, 18, 0.6)
		Kit.floorRing(from - Vector3.new(0, 2.5, 0), 2, 34, 0.9, COLD, 0.55, 1.4)
	end
	local k = Kit.felt(from, 40)
	if k > 0 then
		FirstPerson.kick(-6 * k, (rng:NextNumber() - 0.5) * 6 * k, (rng:NextNumber() - 0.5) * 8 * k)
		Kit.fov(5 * k, 0.7)
	end
	-- in the dark it flickers with stray arcs now and then (where it is, for a blink)
	task.spawn(function()
		while dark and not dark.backAt and b and b.Parent do
			task.wait(rng:NextNumber(0.9, 2.2))
			local d2 = b:FindFirstChild("HumanoidRootPart")
			if dark and not dark.backAt and d2 and Kit.near(d2.Position, 120) then
				if grown then
					-- a sac pulses: a spore glow + a puff of gas where he is, for a blink
					Kit.flash(d2.Position + Vector3.new(0, 3, 0), SPORE, 1.4, 12, 0.5)
					vent(b, 2)
				else
					Lightning.body(b, kit, VOLT, 0.35)
					Kit.flash(d2.Position + Vector3.new(0, 2, 0), VOLT, 1.6, 12, 0.25)
				end
			end
		end
	end)
end

function Patient.LightsBack(e)
	lightsBack(e.why == "death")
end

-- a ring of sound where someone made noise (red if it is the hunted player's)
function Patient.Noise(e)
	if typeof(e.pos) ~= "Vector3" or not dark then
		return
	end
	local who = e.player
	local hunted = typeof(who) == "Instance" and who:GetAttribute("Hunted")
	local loud = math.clamp(e.loud or 0.3, 0.15, 1)
	local col = hunted and RED or COLD
	local f = Kit.floor(e.pos, 8)
	local g = f and f.Position or e.pos - Vector3.new(0, 3, 0)
	Kit.floorRing(g, 0.8, 4 + 9 * loud, 0.7, col, 0.5 + 0.35 * loud, 1.6)
	if e.why == "shot" then
		Kit.airRing(e.pos + Vector3.new(0, 1, 0), 0.5, 2.5 + 3 * loud, 0.45, col, 0.35)
	end
end

function Patient.PounceWarn(e)
	if typeof(e.pos) ~= "Vector3" then
		return
	end
	local lead = math.max(0.2, (e.at or workspace:GetServerTimeNow() + 1) - workspace:GetServerTimeNow())
	local b = e.boss
	local grown = isOvergrown(b)
	Kit.floorRing(e.pos, (e.radius or 7) * 1.3, (e.radius or 7) * 0.5, lead, grown and GAS or COLD, 0.5, 1.2)
	local torso = grown and b:FindFirstChild("UpperTorso")
	if torso then
		-- the leap: gas squeezed out of him as he goes
		Fx.burst(gasBurst, torso.Position, Vector3.new(0, 1, 0), 6)
		Kit.sound("GasHiss", torso, 90, 10, 1.1, 0.6)
	end
	local head = typeof(b) == "Instance" and b:FindFirstChild("Head")
	if head then
		Kit.sound("PatientLock", head, 120, 10)
	end
end

function Patient.Pounce(e)
	if typeof(e.pos) ~= "Vector3" then
		return
	end
	local f = Kit.floor(e.pos, 8)
	local g = f and f.Position or e.pos
	Kit.sound("PatientPounce", g, 180, 14)
	if not e.rush then
		Kit.sound("BossSlam", g, 160, 12, 1.15, 0.8)
		Impacts.cracks(g, f and f.Normal or Vector3.yAxis, 3.5, Color3.fromRGB(26, 24, 22))
		Kit.chunks(g, 8, 0.8, f and f.Instance.Color or Color3.fromRGB(90, 86, 80), f and f.Instance:IsA("BasePart") and f.Instance.Material or Enum.Material.Concrete)
	end
	-- (the rush: it skids to a stop out of a low dash, no landing; user 2026-12-14 "shouldn't jump")
	local b = e.boss
	local grown = isOvergrown(b)
	Kit.floorRing(g, 1, (e.radius or 7) * (e.rush and 0.9 or 1.3), 0.5, grown and GAS or COLD, 0.7, 1.6)
	DustPuff.at(g + Vector3.new(0, 0.4, 0), Vector3.yAxis, "large") -- the asylum's dust, shaken up (user pick 2026-12-14)
	DustPuff.sift(g)
	Kit.flash(g + Vector3.new(0, 3, 0), grown and SPORE or COLD, grown and 2.4 or 3, 16, 0.35)
	if grown then
		splat(g)
		Kit.sound("GasHiss", g, 100, 10, 0.9, 0.8)
	elseif typeof(b) == "Instance" then
		Lightning.body(b, kit, VOLT, 0.5)
	end
	local k = Kit.felt(g, 36) * (e.rush and 0.5 or 1)
	if k > 0 then
		FirstPerson.kick(-8 * k, (rng:NextNumber() - 0.5) * 6 * k, (rng:NextNumber() - 0.5) * 8 * k)
	end
end

-- ---------------------------------------------------------------- hunted (local player)
function Patient.start()
	local player = Players.LocalPlayer
	local edges = Kit.edges("Hunted", Color3.fromRGB(120, 10, 10), 0.22)
	local pulse
	player:GetAttributeChangedSignal("Hunted"):Connect(function()
		if player:GetAttribute("Hunted") then
			Kit.sound("PatientLock", nil, nil, nil, 1, 0.6)
			FirstPerson.kick(-2, 0, (rng:NextNumber() - 0.5) * 3)
		end
	end)
	RunService.RenderStepped:Connect(function()
		local on = player:GetAttribute("Hunted") and dark and not dark.backAt
		if not on then
			edges(0)
			if pulse then
				pulse:Destroy()
				pulse = nil
			end
			return
		end
		pulse = pulse or Sfx.loop("HuntedPulse")
		local beat = (os.clock() * 1.6) % 1
		local thump = math.max(math.exp(-((beat - 0.05) / 0.05) ^ 2), 0.7 * math.exp(-((beat - 0.2) / 0.05) ^ 2))
		edges(0.25 + 0.35 * thump)
	end)
	-- joined (or respawned the client) while it is dark
	local at = workspace:GetAttribute("Blackout")
	if type(at) == "number" and at > workspace:GetServerTimeNow() then
		lightsOut(nil, at)
	end
	workspace:GetAttributeChangedSignal("Blackout"):Connect(function()
		local v = workspace:GetAttribute("Blackout")
		if v == nil and dark then
			task.delay(0.2, lightsBack, false) -- (LightsBack normally got here first)
		end
	end)
end

function Patient.track(model: Model)
	boss = model
	eyes(model)
	if isOvergrown(model) then
		oozeOn(model)
	end
	if type(workspace:GetAttribute("Blackout")) == "number" and not dark then
		lightsOut(nil, workspace:GetAttribute("Blackout"))
	end
end

function Patient.untrack(model: Model)
	if boss == model then
		boss = nil
	end
	oozeOff(model)
end

function Patient.dead(e)
	lightsBack(true)
	Patient.untrack(e.boss)
end

return Patient
