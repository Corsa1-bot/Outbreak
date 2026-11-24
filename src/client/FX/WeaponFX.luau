-- Area-weapon visuals from the server's "WeaponFX" remote (Lane A decides every hit; this only draws them):
--   Projectile {id, gun, shooter, origin, vel, gravity}: the round flies the same ballistic arc the server steps
--   Explode {id, gun, pos, radius}: fireball + smoke + debris + light (Thumper), green plasma burst (Nova)
--   Dud {id, gun, pos}: a puff and a clink
--   Arc {gun, shooter, points}: a jagged bolt origin -> zombie -> zombie..., sparks + smoke on each (Arc Coil)
--   Gust {gun, shooter, origin, dir, range, deg}: a cone of air streaks and dust (Gale)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Net = require(script.Parent.Parent.Net)
local Fx = require(script.Parent.Fx)
local Sfx = require(script.Parent.Sfx)

local WeaponFX = {}

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local ARC = Color3.fromRGB(170, 215, 255)
local PLASMA = Color3.fromRGB(120, 255, 140)

local FIREBALL = Fx.emitter({
	Texture = FIRE, LightEmission = 0.9, LightInfluence = 0,
	Color = ColorSequence.new(Color3.fromRGB(255, 210, 120), Color3.fromRGB(230, 70, 20)),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 5) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(0.25, 0.5), Speed = NumberRange.new(8, 18), SpreadAngle = Vector2.new(180, 180),
	Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90),
})
local SMOKE_E = Fx.emitter({
	Texture = SMOKE, LightInfluence = 1,
	Color = ColorSequence.new(Color3.fromRGB(60, 56, 52)),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.5), NumberSequenceKeypoint.new(1, 8) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(2, 3.5), Speed = NumberRange.new(4, 9), SpreadAngle = Vector2.new(180, 180),
	Acceleration = Vector3.new(0, 3, 0), Drag = 2, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-30, 30),
})
local DEBRIS = Fx.emitter({
	Texture = SPARK, LightEmission = 0.6, LightInfluence = 0.4,
	Color = ColorSequence.new(Color3.fromRGB(255, 190, 110), Color3.fromRGB(90, 80, 70)),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0.08) }),
	Lifetime = NumberRange.new(0.6, 1.4), Speed = NumberRange.new(18, 35), SpreadAngle = Vector2.new(70, 70),
	Acceleration = Vector3.new(0, -60, 0), Drag = 1.5,
})
local PLASMA_E = Fx.emitter({
	Texture = SPARK, LightEmission = 1, LightInfluence = 0,
	Color = ColorSequence.new(Color3.fromRGB(200, 255, 200), PLASMA),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 0) }),
	Lifetime = NumberRange.new(0.3, 0.7), Speed = NumberRange.new(10, 22), SpreadAngle = Vector2.new(180, 180), Drag = 3,
})
local ZAP = Fx.emitter({
	Texture = SPARK, LightEmission = 1, LightInfluence = 0,
	Color = ColorSequence.new(Color3.fromRGB(230, 245, 255), ARC),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) }),
	Lifetime = NumberRange.new(0.2, 0.5), Speed = NumberRange.new(6, 14), SpreadAngle = Vector2.new(180, 180),
	Acceleration = Vector3.new(0, -20, 0), Drag = 2,
})
local SINGE = Fx.emitter({
	Texture = SMOKE, LightInfluence = 1,
	Color = ColorSequence.new(Color3.fromRGB(70, 70, 75)),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 2.2) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(1, 1.8), Speed = NumberRange.new(1, 2.5), SpreadAngle = Vector2.new(40, 40),
	Acceleration = Vector3.new(0, 2.5, 0),
})
local STREAK = Fx.emitter({
	Texture = SMOKE, LightInfluence = 0.6,
	Color = ColorSequence.new(Color3.fromRGB(210, 215, 220)),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 2.6) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(0.35, 0.6), Speed = NumberRange.new(40, 70), SpreadAngle = Vector2.new(15, 15),
	Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NumberSequence.new(-1.5), Drag = 4,
})

local flying = {} -- projectile id -> { part, conn }

local function light(pos, color, range, brightness, time)
	local a = Instance.new("Attachment")
	a.WorldPosition = pos
	a.Parent = workspace.Terrain
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, brightness, false
	l.Parent = a
	TweenService:Create(l, TweenInfo.new(time), { Brightness = 0 }):Play()
	task.delay(time + 0.1, a.Destroy, a)
end

local function round(gun)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, 0.12, 0), Vector3.new(0, -0.12, 0)
	a0.Parent, a1.Parent = p, p
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = gun == "Nova" and 0.12 or 0.35
	trail.Parent = p
	if gun == "Nova" then
		-- a green plasma bolt: hot core, glow, a short streak
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.one * 0.35
		p.Material = Enum.Material.Neon
		p.Color = PLASMA
		trail.Color = ColorSequence.new(PLASMA)
		trail.LightEmission = 1
		trail.Transparency = NumberSequence.new(0.2, 1)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = PLASMA, 8, 2
		l.Parent = p
	else
		-- a 40mm grenade: dark slug with a smoke trail
		p.Size = Vector3.new(0.18, 0.18, 0.32)
		p.Color = Color3.fromRGB(70, 74, 60)
		p.Material = Enum.Material.Metal
		trail.Color = ColorSequence.new(Color3.fromRGB(150, 150, 150))
		trail.Transparency = NumberSequence.new(0.6, 1)
		trail.WidthScale = NumberSequence.new(0.6, 2)
	end
	p.Parent = Fx.folder
	return p
end

local handlers = {}

function handlers.Projectile(ev)
	local p = round(ev.gun)
	local start, origin, vel, g = os.clock(), ev.origin, ev.vel, ev.gravity or 0
	local item = { part = p }
	item.conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		local pos = origin + vel * t + Vector3.new(0, -0.5 * g * t * t, 0)
		local dir = vel + Vector3.new(0, -g * t, 0)
		p.CFrame = CFrame.lookAt(pos, pos + dir)
		if t > 6 then -- the server's event never came: let it go
			item.conn:Disconnect()
			p:Destroy()
			flying[ev.id] = nil
		end
	end)
	flying[ev.id] = item
	-- the shooter already heard it from the gun (FX/GunFX), everyone else hears it here
	if ev.shooter ~= Players.LocalPlayer then
		Sfx.play(ev.gun == "Nova" and "NovaFire" or "ThumperFire", origin)
	end
end

local function land(id)
	local item = flying[id]
	if item then
		item.conn:Disconnect()
		item.part:Destroy()
		flying[id] = nil
	end
end

function handlers.Explode(ev)
	land(ev.id)
	local r = ev.radius or 8
	if ev.gun == "Nova" then
		Fx.burst(PLASMA_E, ev.pos, Vector3.yAxis, 30)
		Fx.burst(SINGE, ev.pos, Vector3.yAxis, 4)
		light(ev.pos, PLASMA, r * 2, 4, 0.5)
		Sfx.play("NovaHit", ev.pos)
		return
	end
	Fx.burst(FIREBALL, ev.pos, Vector3.yAxis, math.floor(10 + r))
	Fx.burst(SMOKE_E, ev.pos, Vector3.yAxis, math.floor(6 + r * 0.6))
	Fx.burst(DEBRIS, ev.pos, Vector3.yAxis, 30)
	light(ev.pos, Color3.fromRGB(255, 170, 90), r * 2.5, 6, 0.6)
	Fx.disc(ev.pos + Vector3.new(0, 0.05, 0), Vector3.yAxis, r * 0.5, Color3.fromRGB(25, 22, 20), 20)
	Sfx.play("ThumperBoom", ev.pos)
end

function handlers.Dud(ev)
	land(ev.id)
	Fx.burst(SINGE, ev.pos, Vector3.yAxis, 3)
	Sfx.play("ShellClink", ev.pos)
end

-- one jagged bolt segment from a to b: a beam through a few kinked attachments, flickering for `time`
local function bolt(a, b, time)
	local holder = Instance.new("Part")
	holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch = true, false, false, false
	holder.Transparency = 1
	holder.Size = Vector3.one * 0.1
	holder.CFrame = CFrame.new(a)
	holder.Parent = Fx.folder
	local kinks = 5
	local atts = {}
	for i = 0, kinks do
		local at = Instance.new("Attachment")
		at.Parent = holder
		atts[i] = at
	end
	local beams = {}
	for i = 1, kinks do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = atts[i - 1], atts[i]
		beam.Color = ColorSequence.new(ARC)
		beam.LightEmission, beam.LightInfluence = 1, 0
		beam.FaceCamera = true
		beam.Width0, beam.Width1 = 0.22, 0.14
		beam.Transparency = NumberSequence.new(0)
		beam.Parent = holder
		beams[i] = beam
	end
	local start = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		if t > time then
			conn:Disconnect()
			holder:Destroy()
			return
		end
		local d = b - a
		local side = d:Cross(Vector3.yAxis).Magnitude > 0.01 and d:Cross(Vector3.yAxis).Unit or Vector3.xAxis
		local up = side:Cross(d).Unit
		for i = 0, kinks do
			local f = i / kinks
			local jag = (i == 0 or i == kinks) and 0 or (math.random() - 0.5) * 0.9 * d.Magnitude / kinks
			local jag2 = (i == 0 or i == kinks) and 0 or (math.random() - 0.5) * 0.9 * d.Magnitude / kinks
			atts[i].WorldPosition = a + d * f + side * jag + up * jag2
		end
		local on = math.random() < 0.85
		for _, beam in beams do
			beam.Enabled = on
		end
	end)
end

function handlers.Arc(ev)
	local pts = ev.points or {}
	if ev.shooter ~= Players.LocalPlayer then
		Sfx.play("ArcFire", pts[1])
	end
	for i = 1, #pts - 1 do
		task.delay((i - 1) * 0.05, function()
			bolt(pts[i], pts[i + 1], 0.35)
			Fx.burst(ZAP, pts[i + 1], Vector3.yAxis, 12)
			Fx.burst(SINGE, pts[i + 1], Vector3.yAxis, 3)
			light(pts[i + 1], ARC, 10, 3, 0.35)
			Sfx.play("ArcZap", pts[i + 1])
		end)
	end
end

function handlers.Gust(ev)
	local origin, dir = ev.origin, ev.dir.Unit
	if ev.shooter ~= Players.LocalPlayer then
		Sfx.play("GaleFire", origin)
	end
	-- streaks fan out along the cone, dust kicks up where it reaches the ground
	local spread = (ev.deg or 30) / 2
	local emitter = STREAK:Clone()
	emitter.SpreadAngle = Vector2.new(spread, spread)
	emitter.Speed = NumberRange.new((ev.range or 30) * 1.6, (ev.range or 30) * 2.4)
	local att = Instance.new("Attachment")
	att.Parent = workspace.Terrain
	att.WorldCFrame = CFrame.lookAt(origin, origin + dir) * CFrame.Angles(-math.pi / 2, 0, 0)
	emitter.Parent = att
	emitter:Emit(40)
	task.delay(1, att.Destroy, att)
	local hit = workspace:Raycast(origin + dir * 6, Vector3.new(0, -8, 0))
	if hit then
		Fx.burst(SMOKE_E, hit.Position, Vector3.yAxis, 5)
	end
end

function WeaponFX.start()
	Net.on("WeaponFX", function(ev)
		local fn = type(ev) == "table" and handlers[ev.kind]
		if fn then
			fn(ev)
		end
	end)
end

return WeaponFX
