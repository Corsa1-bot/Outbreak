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
-- THE CONTAINMENT CHIEF (Map 3, BossKind ContainmentChief) runs this brain with his own look (kind branches below):
-- CHARGE  anticipation (Release 0.5 s): his cattle prod's head crackles (short amber arcs off ProdTip, a glow + light
--         building on k^1.6, sparks), a rising buzz.
-- BOLTS   each syringe is an ARC BALL instead (white-hot core in an amber halo, a tapering trail, small arcs + sparks
--         breaking off it) on the same arc, leaving the prod tip; release: a static burst (flare, sparks, a zap, light).
--         linger (Cloud.Time): a STATIC FIELD on the floor (arcs jumping across it, amber motes + haze, a scorch and a
--         breathing amber ring, a buzz, one flickering light).
-- SIREN   (his call, the Bell): the amber containment beacon on his air pack spins (a SpotLight + two light shafts
--         sweeping), the klaxon, the lamps round him go amber and flare as the beam passes, amber rings + hazmat dust
--         where each Containment zombie will rise; release: dust + sparks as they come up.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Fx = require(script.Parent.Parent.FX.Fx)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Kit = require(script.Parent.Kit)
local Lightning = require(script.Parent.Parent.FX.Lightning)
local Settings = require(script.Parent.Parent.Settings)
local Room = require(script.Parent.Room)

local HeadDoctor = {}
local rng = Kit.rng
local TEX = Kit.TEX
local SEDATE = Color3.fromRGB(110, 235, 170) -- the sedative (hue family: pale mint core -> green -> dark teal edge)
local SEDATE_DEEP = Color3.fromRGB(30, 150, 110)
local GLASS = Color3.fromRGB(214, 236, 230)
local STEEL = Color3.fromRGB(190, 196, 200)
-- the Containment Chief's hazard amber (hue family: white-hot core -> amber -> deep amber edge; never red)
local HAZ = Color3.fromRGB(255, 148, 16)
local HAZ_PALE = Color3.fromRGB(255, 228, 176)
local HAZ_DEEP = Color3.fromRGB(150, 86, 18)
local zap = Lightning.kit(HAZ)

local function isChief(boss): boolean
	return typeof(boss) == "Instance" and boss:GetAttribute("BossKind") == "ContainmentChief"
end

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

-- ---------------------------------------------------------------- THE CONTAINMENT CHIEF (kind branches)
-- tiny amber motes hopping over a static field
local staticMotes = Kit.emitter({
	Texture = TEX.flare,
	Color = ColorSequence.new(HAZ_PALE, HAZ),
	LightEmission = 1, LightInfluence = 0,
	Size = Kit.seq(0, 0, 0.2, 0.22, 1, 0),
	Lifetime = NumberRange.new(0.2, 0.5),
	Speed = NumberRange.new(0.5, 2.5),
	SpreadAngle = Vector2.new(70, 70),
	Acceleration = Vector3.new(0, -4, 0),
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
	Rate = 14,
})
-- a faint warm haze hugging the field (ozone, dust lifted by the charge)
local staticHaze = Kit.emitter({
	Texture = TEX.mist,
	Color = ColorSequence.new(Color3.fromRGB(150, 116, 64), Color3.fromRGB(96, 78, 52)),
	LightEmission = 0.3, LightInfluence = 0.3,
	Size = Kit.seq(0, 1.6, 0.5, 3.2, 1, 4.2),
	Transparency = Kit.seq(0, 1, 0.3, 0.72, 0.8, 0.82, 1, 1),
	Lifetime = NumberRange.new(1.5, 2.2),
	Speed = NumberRange.new(0.3, 0.9),
	Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
	SpreadAngle = Vector2.new(5, 5),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-20, 20),
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
	Rate = 5,
}, "2x2")
-- grey hazmat dust kicked up where a Containment zombie rises (a warm tint from the beacon)
local hazDust = Kit.emitter({
	Texture = TEX.mist,
	Color = ColorSequence.new(Color3.fromRGB(176, 166, 146), Color3.fromRGB(118, 110, 96)),
	LightEmission = 0.1, LightInfluence = 0.7,
	Size = Kit.seq(0, 1.2, 1, 4),
	Transparency = Kit.seq(0, 0.3, 1, 1),
	Lifetime = NumberRange.new(1, 1.6),
	Speed = NumberRange.new(6, 12),
	SpreadAngle = Vector2.new(30, 30),
	Drag = 3,
	Rotation = NumberRange.new(0, 360),
}, "2x2")
local hazSeep = Kit.emitter({
	Texture = TEX.mist,
	Color = ColorSequence.new(Color3.fromRGB(160, 150, 130)),
	LightEmission = 0.15, LightInfluence = 0.6,
	Size = Kit.seq(0, 1, 1, 3),
	Transparency = Kit.seq(0, 1, 0.3, 0.6, 1, 1),
	Lifetime = NumberRange.new(1, 1.6),
	Speed = NumberRange.new(1, 3),
	SpreadAngle = Vector2.new(20, 20),
	Rotation = NumberRange.new(0, 360),
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
	Rate = 16,
}, "2x2")
-- the glow round a charged prod head / an arc ball (locked on it: it reads as a volume, not a dot)
local hotGlow = Kit.emitter({
	Texture = TEX.flare,
	Color = ColorSequence.new(HAZ_PALE, HAZ),
	LightEmission = 1, LightInfluence = 0,
	Size = Kit.seq(0, 1.7, 1, 0.7),
	Transparency = Kit.seq(0, 0.35, 1, 1),
	Lifetime = NumberRange.new(0.1, 0.18),
	Speed = NumberRange.new(0),
	Rotation = NumberRange.new(0, 360),
	LockedToPart = true,
	Rate = 40,
})

local function particlesOn(): boolean
	return Settings.get("Particles") ~= false
end
-- light budget (<= 3 fx lights in the area): a volley lands 3-5 balls at once, so only a couple of them light up
local fieldLights, lastFlash = 0, 0

-- the prod's head (ProdTip on his Prod group) and the shaft's direction; the stand-in: his right hand
local function prodTip(boss: Instance): (Vector3?, Vector3, Instance?)
	local prod = boss:FindFirstChild("Prod")
	local tip = prod and prod:FindFirstChild("ProdTip")
	local grip = prod and prod:FindFirstChild("ProdGrip")
	if tip and tip:IsA("Attachment") then
		local axis = grip and grip:IsA("Attachment") and (tip.WorldPosition - grip.WorldPosition) or Vector3.yAxis
		return tip.WorldPosition, axis.Magnitude > 0.01 and axis.Unit or Vector3.yAxis, prod
	end
	local hand = boss:FindFirstChild("RightHand")
	return hand and hand.Position, Vector3.new(0, -1, 0), hand
end

-- a short amber arc from p off into the air round it (thin forked bolt, no fat glow tube)
local function crackle(ends, width: number?, time: number?)
	Lightning.bolt(ends, { color = HAZ, time = time or 0.12, width = width or 0.45, forks = 1, thin = true })
end

-- CHARGE: the prod head crackles and glows up over `lead` s (the arc balls leave it at the end)
local function chiefWind(boss: Instance, lead: number)
	local pos, _, holder = prodTip(boss)
	if not pos or not holder then
		return
	end
	local near = Kit.near(pos, 160)
	local host = Kit.host(CFrame.new(pos), lead + 0.6)
	local glow = hotGlow:Clone()
	glow.Rate = 0
	glow.Parent = host
	glow.Enabled = near and particlesOn()
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = HAZ, 10, 0, false
	light.Parent = host
	local buzz = near and Sfx.loop("ElecBuzz", host) or nil
	if buzz then
		buzz.Volume = 0
	end
	Kit.sound("ArcZap", pos, 90, 8, 1.2, 0.6)
	local lastArc, lastZap = 0, 0
	Kit.timeline(lead + 0.15, function(u, t)
		local p = prodTip(boss)
		if not p then
			return
		end
		host.CFrame = CFrame.new(p)
		local k = math.min(t / lead, 1) ^ 1.6
		glow.Rate = 10 + 50 * k
		light.Brightness = 2.4 * k * Kit.rng:NextNumber(0.8, 1.1)
		if buzz then
			buzz.Volume = 0.5 * k
			buzz.PlaybackSpeed = 0.9 + 0.5 * k
		end
		if near and t - lastArc > 0.12 - 0.06 * k then
			lastArc = t
			local reach = 0.5 + 1.1 * k
			local off = Kit.rng:NextUnitVector() * reach
			crackle(function()
				local q = prodTip(boss) or p
				return q, q + off
			end, 0.35 + 0.25 * k, 0.1)
			if Kit.rng:NextNumber() < 0.5 then
				Fx.burst(zap.sparks, p, Vector3.yAxis, 2)
			end
			if Kit.rng:NextNumber() < 0.35 then
				Fx.burst(zap.arcs, p, Vector3.yAxis, 1)
			end
		end
		if near and t - lastZap > 0.3 then
			lastZap = t
			Kit.sound("ArcZap", p, 70, 6, 1 + 0.3 * k, 0.4 + 0.3 * k)
		end
	end, function()
		-- the release: a pop off the head as the bolts leave it
		local p = prodTip(boss)
		if p and near then
			Fx.burst(zap.flare, p, Vector3.yAxis, 2)
			Fx.burst(zap.sparks, p, Vector3.yAxis, 6)
			Kit.sound("ElecZap", p, 120, 10, 1.15, 0.6)
		end
		if buzz then
			buzz:Destroy()
		end
		host:Destroy()
	end)
end

-- the STATIC FIELD an arc ball leaves on the floor for `linger` s (his own; the Doctor keeps cloud())
local function chiefField(at: Vector3, radius: number, linger: number)
	local hit = Kit.floor(at, 6)
	local g = hit and hit.Position or at
	local host = Kit.host(CFrame.new(g + Vector3.new(0, 0.3, 0)), linger + 2, Vector3.new(radius * 1.5, 0.4, radius * 1.5))
	local list = {}
	if particlesOn() then
		for _, t in { staticMotes, staticHaze } do
			local e = t:Clone()
			e.Parent = host
			e.Enabled = true
			table.insert(list, e)
		end
	end
	local light
	if fieldLights < 2 then
		fieldLights += 1
		light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = HAZ, 9, 0, false
		light.Parent = host
	end
	-- the floor: a dark scorch + a breathing amber ring on it (glows, lights nothing)
	local plate = Kit.part("StaticField", Vector3.new(radius * 2, 0.05, radius * 2), CFrame.new(g + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, Kit.rng:NextNumber(0, 6.28), 0))
	plate.Transparency = 1
	local scorchGui = Instance.new("SurfaceGui")
	scorchGui.Face = Enum.NormalId.Top
	scorchGui.LightInfluence = 1
	scorchGui.CanvasSize = Vector2.new(256, 256)
	scorchGui.Parent = plate
	local scorch = Instance.new("ImageLabel")
	scorch.Size = UDim2.fromScale(0.75, 0.75)
	scorch.Position = UDim2.fromScale(0.125, 0.125)
	scorch.BackgroundTransparency = 1
	scorch.Image = TEX.splat
	scorch.ImageColor3 = Color3.fromRGB(34, 30, 26)
	scorch.ImageTransparency = 0.35
	scorch.Parent = scorchGui
	local ringGui = Instance.new("SurfaceGui")
	ringGui.Face = Enum.NormalId.Top
	ringGui.LightInfluence = 0
	ringGui.Brightness = 1.6
	ringGui.Parent = plate
	local ring = Instance.new("ImageLabel")
	ring.Size = UDim2.fromScale(1, 1)
	ring.BackgroundTransparency = 1
	ring.Image = TEX.ring
	ring.ImageColor3 = HAZ
	ring.ImageTransparency = 1
	ring.Parent = ringGui
	local buzz = Kit.near(g, 90) and Sfx.loop("ElecBuzz", host) or nil
	if buzz then
		buzz.Volume = 0.3
		buzz.PlaybackSpeed = 0.8
	end
	local nextArc, lastZap = 0, -1
	Kit.timeline(linger + 1, function(_, t)
		local k = t < 0.2 and t / 0.2 or t > linger and math.max(0, 1 - (t - linger) / 1) or 1
		local flick = Kit.rng:NextNumber(0.6, 1.15)
		if light then
			light.Brightness = 1.2 * k * flick
		end
		ring.ImageTransparency = 1 - k * (0.35 + 0.15 * math.sin(t * 5))
		ring.Rotation = t * 25
		if buzz then
			buzz.Volume = 0.3 * k
		end
		if t > linger then
			for _, e in list do
				e.Enabled = false
			end
		end
		-- arcs jump across the patch (Poisson-timed, thinning out as it dies; <= 2 alive)
		if t >= nextArc and k > 0.05 and Kit.near(g, 120) then
			nextArc = t + Kit.rng:NextNumber(0.12, 0.32) / math.max(k, 0.3)
			local a = Kit.rng:NextNumber(0, 6.28)
			local r = math.sqrt(Kit.rng:NextNumber()) * radius * 0.8
			local p1 = g + Vector3.new(math.cos(a) * r, 0.15, math.sin(a) * r)
			local b = Kit.rng:NextNumber(0, 6.28)
			local p2 = p1 + Vector3.new(math.cos(b), 0, math.sin(b)) * Kit.rng:NextNumber(1.2, math.max(1.4, radius * 0.9)) + Vector3.new(0, Kit.rng:NextNumber(0, 0.6), 0)
			crackle(function()
				return p1, p2
			end, 0.5 * k + 0.1, 0.14)
			if Kit.rng:NextNumber() < 0.4 then
				Fx.burst(zap.sparks, p2, Vector3.yAxis, 2)
			end
			if t - lastZap > 0.35 then
				lastZap = t
				Kit.sound("ArcZap", p2, 60, 6, Kit.rng:NextNumber(0.9, 1.2), 0.35)
			end
		end
	end, function()
		if buzz then
			buzz:Destroy()
		end
		if light then
			fieldLights -= 1
			light:Destroy()
		end
		plate:Destroy()
	end)
end

-- BOLTS: one arc ball on the syringe's arc (same from / to / time / lob as the server's hit), leaving his prod tip
local function chiefBolt(e)
	local boss = e.boss
	local from, to, time, lob = e.from, e.to, math.max(e.time or 0.6, 0.2), e.lob or 3
	local radius, linger = e.cloud or 4, e.linger or 4.5
	if not Kit.near(from, 220) then
		task.delay(time, chiefField, to, radius, linger)
		return
	end
	local tip = typeof(boss) == "Instance" and prodTip(boss) or nil
	local off0 = tip and (tip - from).Magnitude < 12 and tip - from or Vector3.zero
	local function at(u: number): Vector3
		-- (the start bends out of the prod head and settles onto the server's arc; it lands exactly on `to`)
		return from:Lerp(to, u) + Vector3.new(0, 4 * lob * u * (1 - u), 0) + off0 * (1 - u) * (1 - u)
	end
	local core = Kit.part("ArcBall", Vector3.one * 0.5, CFrame.new(at(0)), HAZ_PALE, Enum.Material.Neon)
	core.Shape = Enum.PartType.Ball
	local halo = Kit.part("ArcHalo", Vector3.one * 1.15, CFrame.new(at(0)), HAZ, Enum.Material.Neon)
	halo.Shape = Enum.PartType.Ball
	halo.Transparency = 0.7
	local glow = hotGlow:Clone()
	glow.Parent = core
	glow.Enabled = particlesOn()
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, 0.22, 0), Vector3.new(0, -0.22, 0)
	a0.Parent, a1.Parent = core, core
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = 0.22
	trail.LightEmission, trail.LightInfluence = 1, 0
	trail.FaceCamera = true
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Color = ColorSequence.new(HAZ_PALE, HAZ)
	trail.Transparency = NumberSequence.new(0.15, 1)
	trail.Parent = core
	Kit.sound("ArcZap", at(0), 90, 8, 1.25, 0.7)
	local lastArc, lastBit = 0, 0
	Kit.timeline(time, function(u, t)
		local p = at(u)
		core.CFrame = CFrame.new(p)
		halo.CFrame = CFrame.new(p)
		halo.Size = Vector3.one * (1.05 + 0.25 * math.sin(t * 40))
		if t - lastArc > 0.08 and Kit.near(p, 120) then
			lastArc = t
			local off = Kit.rng:NextUnitVector() * Kit.rng:NextNumber(0.7, 1.4)
			crackle(function()
				local q = core.Position
				return q, q + off
			end, 0.35, 0.09)
		end
		if t - lastBit > 0.1 then
			lastBit = t
			Fx.burst(zap.sparks, p, Vector3.yAxis, 1)
		end
	end, function()
		core:Destroy()
		halo:Destroy()
		-- release: a static burst where it lands (bigger than the launch)
		local g = to + Vector3.new(0, 0.3, 0)
		Fx.burst(zap.flare, g, Vector3.yAxis, 2)
		Fx.burst(zap.arcs, g + Vector3.new(0, 0.4, 0), Vector3.yAxis, 2)
		Fx.burst(zap.sparks, g, Vector3.yAxis, 10)
		Kit.sparks(g, 4, Vector3.yAxis, 22, 0.7, HAZ_PALE)
		if os.clock() - lastFlash > 0.15 then
			lastFlash = os.clock()
			Kit.flash(g + Vector3.new(0, 1, 0), HAZ, 2.4, 12, 0.35)
		end
		Kit.floorRing(to, 0.4, radius * 1.1, 0.35, HAZ, 0.6, 1.6)
		Kit.sound("ElecZap", g, 110, 8, 1.05, 0.7)
		chiefField(to, radius, linger)
	end)
end

-- SIREN: his call. The beacon on his pack spins, the klaxon, the lamps go amber and flare as the beam passes them,
-- amber rings + hazmat dust where each Containment zombie will rise
local function chiefSiren(boss: Instance, root: BasePart, spots, lead: number)
	local total = lead + 2.2
	Kit.sound("VaultAlarm", root, 220, 18, 0.95, 1)
	local dome = boss:FindFirstChild("BeaconDome", true)
	local base = dome and dome:IsA("BasePart") and dome or boss:FindFirstChild("UpperTorso") or root
	local holder = Instance.new("Attachment")
	holder.Name = "SirenBeacon"
	holder.Position = base == dome and Vector3.zero or Vector3.new(0, 2.6, 1.6)
	holder.Parent = base
	local spinA = Instance.new("Attachment")
	spinA.Parent = base
	local ends = {}
	for i = 1, 2 do
		local e = Instance.new("Attachment")
		e.Parent = base
		ends[i] = e
	end
	local spot = Instance.new("SpotLight")
	spot.Color, spot.Range, spot.Angle, spot.Brightness, spot.Shadows = HAZ, 18, 45, 0, false
	spot.Face = Enum.NormalId.Front
	spot.Parent = spinA
	local domeLight = Instance.new("PointLight")
	domeLight.Color, domeLight.Range, domeLight.Brightness, domeLight.Shadows = HAZ, 9, 0, false
	domeLight.Parent = holder
	-- two reflectors back to back: each a narrow core shaft + a wide soft one, fading into the air
	local beams = {}
	for i = 1, 2 do
		for j, spec in { { 0.35, 2.6, 0.35 }, { 0.9, 6, 0.72 } } do
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1 = holder, ends[i]
			b.Width0, b.Width1 = spec[1], spec[2]
			b.Texture = TEX.shaft
			b.TextureMode = Enum.TextureMode.Stretch
			b.TextureSpeed = 0
			b.LightEmission, b.LightInfluence = 1, 0
			b.FaceCamera = true
			b.Color = ColorSequence.new(j == 1 and HAZ_PALE or HAZ, HAZ)
			b.ZOffset = j == 1 and 0.1 or 0
			b.Parent = holder
			table.insert(beams, { beam = b, alpha = spec[3] })
		end
	end
	local h = Room.grab(root.Position, 45)
	local t0 = os.clock()
	local yaw, look = 0, Vector3.zAxis
	Room.drive(h, function(s)
		local t = os.clock() - t0
		local k = t < lead and (t / lead) ^ 1.6 or math.max(0, 1 - (t - lead - 1.2) / 1)
		local lamp = Vector3.zero
		if base.Parent then
			lamp = (s.pos - base.Position) * Vector3.new(1, 0, 1)
		end
		local hitA = lamp.Magnitude > 0.1 and math.max(0, math.abs(lamp.Unit:Dot(look))) ^ 6 or 0
		s.light.Brightness = s.base * (1 - 0.55 * k + 0.6 * k * hitA)
		s.light.Color = s.color:Lerp(HAZ, 0.8 * k)
	end)
	task.delay(total, Room.release, h)
	Kit.timeline(total, function(_, t)
		if not base.Parent then
			return
		end
		local k = t < 0.4 and t / 0.4 or t > total - 0.5 and math.max(0, (total - t) / 0.5) or 1
		yaw = t * 7
		local dir = CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.rad(-10), 0, 0)
		spinA.CFrame = CFrame.new(holder.Position) * dir
		local w = spinA.WorldCFrame.LookVector * Vector3.new(1, 0, 1)
		look = w.Magnitude > 0.01 and w.Unit or look
		ends[1].Position = holder.Position + dir.LookVector * 14
		ends[2].Position = holder.Position - dir.LookVector * 14
		spot.Brightness = 3 * k
		domeLight.Brightness = (1.4 + 0.8 * math.abs(math.sin(t * 7))) * k
		for _, b in beams do
			b.beam.Transparency = NumberSequence.new(1 - (1 - b.alpha) * k, 1)
		end
	end, function()
		for _, a in { holder, spinA, ends[1], ends[2] } do
			a:Destroy()
		end
	end)
	for _, p in spots do
		if typeof(p) == "Vector3" then
			Kit.floorRing(p, 0.5, 3.2, lead, HAZ, 0.6, 1.4)
			task.delay(lead * 0.5, Kit.floorRing, p, 3.2, 0.6, lead * 0.5, HAZ_PALE, 0.4, 1.2)
			if particlesOn() then
				local host = Kit.host(CFrame.new(p + Vector3.new(0, 0.3, 0)), lead + 2.5, Vector3.new(3, 0.4, 3))
				local m = hazSeep:Clone()
				m.Parent = host
				m.Enabled = true
				task.delay(lead + 0.8, function()
					m.Enabled = false
				end)
			end
		end
	end
end

-- the zombies come up through the floor: hazmat dust, a few sparks, an amber pop (lights on the first two only)
local function chiefRise(spots)
	for i, spot in spots do
		if typeof(spot) == "Vector3" then
			task.delay((i - 1) * 0.08, function()
				Fx.burst(hazDust, spot + Vector3.new(0, 0.4, 0), Vector3.yAxis, 14)
				Fx.burst(zap.sparks, spot + Vector3.new(0, 0.6, 0), Vector3.yAxis, 4)
				if i <= 2 then
					Kit.flash(spot + Vector3.new(0, 1.5, 0), HAZ, 2.2, 12, 0.5)
				end
				Kit.sound("NurseRise", spot, 90, 10)
			end)
		end
	end
end

-- the wind-up: syringes appear fanned between his fingers, each with a glint
function HeadDoctor.Wind(e)
	local boss = e.boss
	local hand = typeof(boss) == "Instance" and (boss:FindFirstChild("RightHand") or boss:FindFirstChild("Head"))
	if not hand then
		return
	end
	local lead = math.max(0.15, (e.at or workspace:GetServerTimeNow() + 0.5) - workspace:GetServerTimeNow())
	if isChief(boss) then
		chiefWind(boss, lead)
		return
	end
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
	if isChief(e.boss) then
		chiefBolt(e)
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
	if isChief(boss) then
		chiefSiren(boss, root, e.spots, lead)
		return
	end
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
	if isChief(e.boss) then
		chiefRise(e.spots)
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
	local col, pale = SEDATE, Color3.fromRGB(200, 255, 226)
	if isChief(boss) then
		col, pale = HAZ, HAZ_PALE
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
		b.Color = ColorSequence.new(pale, col)
		b.Transparency = NumberSequence.new(spec[4])
		b.ZOffset = i == 1 and 0.1 or 0
		b.Parent = a0
		table.insert(beams, b)
	end
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness = col, 8, 0.8
	glow.Parent = a1
	local m = healMotes:Clone()
	m.Color = ColorSequence.new(pale, col)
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
	img.ImageColor3 = isChief(doctor) and HAZ or SEDATE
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
		edges(k * (0.75 + 0.25 * thump), isChief(doctor) and HAZ_DEEP or SEDATE_DEEP)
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
