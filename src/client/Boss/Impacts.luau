-- Ground impacts for the boss: the slam telegraph, slam (dust shockwave, rippling air ring, debris chunks,
-- floor cracks that fade, flash, sound, camera kick + concussion), the smash and the death fall.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Fx = require(script.Parent.Parent.FX.Fx)
local DustPuff = require(script.Parent.Parent.FX.DustPuff)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Concussion = require(script.Parent.Concussion)
local Kit = require(script.Parent.Kit)

local Impacts = {}
local rng = Random.new()

local CRACK = Color3.fromRGB(16, 14, 13)
local ALERT = Color3.fromRGB(236, 54, 46)

local dust = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(118, 110, 98), Color3.fromRGB(78, 72, 66)),
	LightInfluence = 1,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(0.4, 5.5), NumberSequenceKeypoint.new(1, 8) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.6, 0.7), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(1.4, 2.4),
	Speed = NumberRange.new(26, 40),
	SpreadAngle = Vector2.new(12, 8),
	Drag = 3.2,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-30, 30),
	Acceleration = Vector3.new(0, 2.5, 0),
})
local skirt = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(92, 86, 78)),
	LightInfluence = 1,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 10) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(2.5, 3.6),
	Speed = NumberRange.new(4, 9),
	SpreadAngle = Vector2.new(70, 70),
	Drag = 1.5,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-15, 15),
	Acceleration = Vector3.new(0, 1.2, 0),
})
local grit = Fx.emitter({
	Texture = "rbxasset://textures/particles/sparkles_main.dds",
	Color = ColorSequence.new(Color3.fromRGB(70, 64, 56)),
	LightInfluence = 1,
	Size = NumberSequence.new(0.22, 0.08),
	Lifetime = NumberRange.new(0.6, 1.1),
	Speed = NumberRange.new(18, 34),
	SpreadAngle = Vector2.new(55, 55),
	Acceleration = Vector3.new(0, -70, 0),
	Rotation = NumberRange.new(0, 360),
})

local function floorAt(pos: Vector3, up: number?, down: number?)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { workspace:FindFirstChild("Zombies"), Fx.folder, workspace:FindFirstChild("Gibs"), workspace.CurrentCamera }
	for _, p in Players:GetPlayers() do
		table.insert(ignore, p.Character)
	end
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	return workspace:Raycast(pos + Vector3.new(0, up or 3, 0), Vector3.new(0, -(down or 10), 0), params)
end

local function fadeOut(part: BasePart, after: number, time: number)
	task.delay(after, function()
		if part.Parent then
			TweenService:Create(part, TweenInfo.new(time), { Transparency = 1 }):Play()
			task.delay(time + 0.1, part.Destroy, part)
		end
	end)
end

local function flat(name, size, cf, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = Fx.folder
	return p
end

-- the next crack segment from `at` to `to` stays on this floor: no wall in the way, floor under its end at the same level
-- (review 2026-11-26: slam cracks ran straight through walls)
local function onFloor(at: Vector3, to: Vector3): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { workspace:FindFirstChild("Zombies"), Fx.folder, workspace.CurrentCamera }
	params.RespectCanCollide = true
	local lift = Vector3.new(0, 0.35, 0)
	if workspace:Raycast(at + lift, to - at, params) then
		return false
	end
	local floor = workspace:Raycast(to + Vector3.new(0, 1.5, 0), Vector3.new(0, -2.5, 0), params)
	return floor ~= nil and math.abs(floor.Position.Y - at.Y) < 0.4 and floor.Normal.Y > 0.8
end

-- Jagged dark cracks running out from the impact, lying on the floor, fading out after a while.
local function cracks(pos: Vector3, normal: Vector3, radius: number, color: Color3)
	local up = normal
	local branches = math.floor(radius * 0.6) + 4
	for i = 1, branches do
		local angle = (i / branches) * math.pi * 2 + rng:NextNumber(-0.25, 0.25)
		local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local at = pos
		local width = rng:NextNumber(0.25, 0.4)
		local reach = radius * rng:NextNumber(0.45, 0.85)
		local done = 0
		while done < reach and width > 0.06 do
			local len = rng:NextNumber(1.2, 2.6)
			dir = (dir + Vector3.new(rng:NextNumber(-0.45, 0.45), 0, rng:NextNumber(-0.45, 0.45))).Unit
			local to = at + dir * len
			if not onFloor(at, to) then
				break
			end
			local mid = (at + to) / 2 + up * 0.03
			local c = flat("Crack", Vector3.new(width, 0.04, len + width * 0.6), CFrame.lookAt(mid, mid + dir, up), color)
			fadeOut(c, 5 + rng:NextNumber(0, 1.5), 2.5)
			-- small side split now and then
			if rng:NextNumber() < 0.35 then
				local side = (dir:Cross(up) * (rng:NextNumber() < 0.5 and 1 or -1) + dir * 0.4).Unit
				local sl = rng:NextNumber(0.6, 1.3)
				if onFloor(to, to + side * sl) then
					local smid = to + side * sl / 2 + up * 0.03
					local s = flat("Crack", Vector3.new(width * 0.6, 0.04, sl), CFrame.lookAt(smid, smid + side, up), color)
					fadeOut(s, 5, 2.5)
				end
			end
			at, done = to, done + len
			width *= 0.78
		end
	end
	-- crushed centre
	local crater = flat("Crater", Vector3.new(0.05, radius * 0.32, radius * 0.32), CFrame.new(pos + up * 0.025) * CFrame.Angles(0, 0, math.pi / 2), color)
	crater.Shape = Enum.PartType.Cylinder
	crater.Transparency = 0.25
	fadeOut(crater, 6, 2.5)
end

-- Chunks of whatever the floor is made of, thrown up and bouncing. (review 2026-11-26: plain blocks lying about read as
-- "a debris cube left on the floor": most are wedges now so they read as broken rubble, and they clear sooner)
local RUBBLE = { "WedgePart", "CornerWedgePart", "WedgePart", "Part" }
local function chunks(pos: Vector3, count: number, power: number, color: Color3, material: Enum.Material)
	for _ = 1, count do
		local s = rng:NextNumber(0.25, 0.75)
		local p = Instance.new(RUBBLE[rng:NextInteger(1, #RUBBLE)])
		p.Name = "Chunk"
		p.Size = Vector3.new(s, s * rng:NextNumber(0.5, 0.9), s * rng:NextNumber(0.7, 1.2))
		p.CFrame = CFrame.new(pos + Vector3.new(rng:NextNumber(-1.5, 1.5), 0.6, rng:NextNumber(-1.5, 1.5))) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
		p.Color = color:Lerp(Color3.new(0, 0, 0), rng:NextNumber(0, 0.35))
		p.Material = material
		p.CanQuery, p.CanTouch = false, false
		p.CollisionGroup = "Gibs"
		p.Parent = Fx.folder
		local out = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1))
		out = out.Magnitude > 0.05 and out.Unit or Vector3.xAxis
		p.AssemblyLinearVelocity = out * rng:NextNumber(10, 22) * power + Vector3.new(0, rng:NextNumber(18, 34) * power, 0)
		p.AssemblyAngularVelocity = rng:NextUnitVector() * rng:NextNumber(6, 14)
		task.delay(rng:NextNumber(1.6, 2.4), function()
			TweenService:Create(p, TweenInfo.new(0.5), { Size = p.Size * 0.1, Transparency = 1 }):Play()
			task.delay(0.6, p.Destroy, p)
		end)
	end
end

-- Air ripple: a flat ForceField ring racing out over the floor.
local function shockRing(pos: Vector3, radius: number, time: number)
	local ring = flat("Shock", Vector3.new(0.6, 2, 2), CFrame.new(pos + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(255, 236, 214), Enum.Material.ForceField)
	ring.Shape = Enum.PartType.Cylinder
	ring.Transparency = 0.1
	TweenService:Create(ring, TweenInfo.new(time, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.3, radius * 2.4, radius * 2.4),
		Transparency = 1,
	}):Play()
	task.delay(time + 0.1, ring.Destroy, ring)
end

local function flashLight(pos: Vector3, brightness: number, range: number)
	local host = flat("Flash", Vector3.one * 0.2, CFrame.new(pos + Vector3.new(0, 2, 0)), Color3.new(1, 1, 1))
	host.Transparency = 1
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 214, 170)
	light.Range = range
	light.Brightness = brightness
	light.Shadows = true
	light.Parent = host
	TweenService:Create(light, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { Brightness = 0 }):Play()
	task.delay(0.5, host.Destroy, host)
end

local function ringOfDust(pos: Vector3, count: number, perEmit: number)
	for i = 1, count do
		local a = (i / count) * math.pi * 2 + rng:NextNumber(-0.1, 0.1)
		local out = Vector3.new(math.cos(a), 0.08, math.sin(a))
		Fx.burst(dust, pos + out * 1.5 + Vector3.new(0, 0.6, 0), out, perEmit)
	end
end

-- How hard this client feels a hit at pos: 1 on top of it, 0 at `range`.
local function felt(pos: Vector3, range: number): number
	local d = (workspace.CurrentCamera.CFrame.Position - pos).Magnitude
	return math.clamp(1 - d / range, 0, 1)
end

local function loud(name: string, pos: Vector3, range: number)
	local s = Sfx.play(name, pos)
	if s then
		s.RollOffMaxDistance = range
		s.RollOffMinDistance = 12
	end
end

Impacts.cracks = cracks -- (Boss/Necro: cracks where a skeleton breaks out)

function Impacts.slam(pos: Vector3, radius: number, concuss: number, time: number)
	local hit = floorAt(pos)
	local ground = hit and hit.Position or pos
	local normal = hit and hit.Normal or Vector3.yAxis
	local color = hit and hit.Instance.Color or Color3.fromRGB(90, 86, 80)
	local material = hit and hit.Instance:IsA("BasePart") and hit.Instance.Material or Enum.Material.Concrete
	ringOfDust(ground, 22, 3)
	DustPuff.sift(ground) -- plaster shaken off the ceiling over it (indoors only; user pick 2026-12-14)
	Fx.burst(skirt, ground + Vector3.new(0, 0.5, 0), Vector3.yAxis, 8)
	Fx.burst(grit, ground, Vector3.yAxis, 40)
	shockRing(ground, radius, 0.45)
	task.delay(0.08, shockRing, ground, radius * 0.6, 0.6)
	chunks(ground, 14, 1, color, material)
	cracks(ground, normal, radius * 0.55, CRACK:Lerp(color, 0.15))
	flashLight(ground, 6, radius * 1.4)
	loud("BossSlam", ground, 180)
	loud("BossBoom", ground, 260)
	task.delay(0.25, loud, "Debris", ground, 90)
	local k = felt(ground, concuss * 2.2)
	FirstPerson.kick(-14 * k, (rng:NextNumber() - 0.5) * 8 * k, (rng:NextNumber() - 0.5) * 12 * k)
	-- (review 2026-11-26: right next to it, the old 0.35..1 power was near-blinding; you should still see him)
	local c = felt(ground, concuss)
	if c > 0 then
		Concussion.hit(0.25 + 0.45 * c, time)
	end
end

function Impacts.smash(pos: Vector3, power: number)
	local hit = floorAt(pos)
	local ground = hit and hit.Position or pos
	local color = hit and hit.Instance.Color or Color3.fromRGB(90, 86, 80)
	local material = hit and hit.Instance:IsA("BasePart") and hit.Instance.Material or Enum.Material.Concrete
	ringOfDust(ground, 10, 2)
	DustPuff.sift(ground)
	Fx.burst(grit, ground, Vector3.yAxis, math.floor(24 * power))
	chunks(ground, math.floor(7 * power), 0.7, color, material)
	cracks(ground, hit and hit.Normal or Vector3.yAxis, 3.5 * power, CRACK:Lerp(color, 0.15))
	flashLight(ground, 3, 14)
	loud("BossSmash", ground, 140)
	local k = felt(ground, 40)
	FirstPerson.kick(-7 * k * power, (rng:NextNumber() - 0.5) * 5 * k, (rng:NextNumber() - 0.5) * 6 * k)
end

-- Where he'll land: a dark translucent pool ringed by thin red segments (the blast edge), and a red fill
-- growing out to the edge until touch-down. Pulses so it reads in the corner of your eye.
function Impacts.warn(pos: Vector3, radius: number, landAt: number)
	local hit = floorAt(pos)
	local ground = (hit and hit.Position or pos) + Vector3.new(0, 0.05, 0)
	local spin = CFrame.Angles(0, 0, math.pi / 2)
	local parts = {}
	-- the floor under each edge segment: on a stair / slope a level disc floats over the lower treads (a second, lifted
	-- floor, user 2026-12-14), so there only the edge segments show, each on its own floor
	local count = 40
	local edgeY, level = {}, true
	for i = 1, count do
		local a = i / count * math.pi * 2
		local f = floorAt(ground + Vector3.new(math.cos(a), 0, math.sin(a)) * radius, 6, 14) -- (from 6 up: the higher treads)
		edgeY[i] = f and f.Position.Y
		level = level and edgeY[i] ~= nil and math.abs(edgeY[i] - ground.Y + 0.05) < 0.5
	end
	if level then
		local pool = flat("WarnPool", Vector3.new(0.04, radius * 2, radius * 2), CFrame.new(ground) * spin, Color3.fromRGB(26, 4, 4))
		pool.Shape = Enum.PartType.Cylinder
		pool.Transparency = 0.6
		table.insert(parts, pool)
	end
	local seg = 2 * math.pi * radius / count * 0.7
	for i = 1, count do
		local a = i / count * math.pi * 2
		local at = ground + Vector3.new(math.cos(a), 0.02, math.sin(a)) * radius
		if not level then
			if not edgeY[i] then
				continue
			end
			at = Vector3.new(at.X, edgeY[i] + 0.07, at.Z)
		end
		local p = flat("WarnEdge", Vector3.new(0.28, 0.05, seg), CFrame.lookAt(at, at + Vector3.new(-math.sin(a), 0, math.cos(a))), ALERT, Enum.Material.Neon)
		p.Transparency = 0.25
		table.insert(parts, p)
		TweenService:Create(p, TweenInfo.new(0.22, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.65 }):Play()
	end
	local left = math.max(0.2, landAt - workspace:GetServerTimeNow())
	if level then
		local fill = flat("WarnFill", Vector3.new(0.05, 0.5, 0.5), CFrame.new(ground + Vector3.new(0, 0.01, 0)) * spin, ALERT, Enum.Material.ForceField)
		fill.Shape = Enum.PartType.Cylinder
		fill.Transparency = 0.2
		table.insert(parts, fill)
		TweenService:Create(fill, TweenInfo.new(left, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = Vector3.new(0.05, radius * 2, radius * 2) }):Play()
	end
	task.delay(left, function()
		for _, p in parts do
			TweenService:Create(p, TweenInfo.new(0.3), { Transparency = 1 }):Play()
			task.delay(0.35, p.Destroy, p)
		end
	end)
end

-- The charge lane: red chevrons racing away from him down a dark strip, gone as he sets off.
function Impacts.lane(from: Vector3, dir: Vector3, length: number, width: number, time: number)
	local hit = floorAt(from)
	local ground = hit and hit.Position or from
	local flatDir = dir * Vector3.new(1, 0, 1)
	if flatDir.Magnitude < 1e-3 then
		return
	end
	-- draped over the floor in 1-stud pieces: one level strip floated over a flight below him and read as a second,
	-- lifted stair (user 2026-12-14); it stops at a drop or a wall
	local pts = Kit.groundLine(ground, flatDir, length, 1)
	for i = 1, #pts - 1 do
		local strip = flat("ChargeLane", Vector3.new(width * 1.6, 0.04, 1), CFrame.new(), Color3.fromRGB(26, 4, 4))
		Kit.segment(strip, pts[i], pts[i + 1], width * 1.6, 0.06)
		strip.Transparency = 0.65
		TweenService:Create(strip, TweenInfo.new(time), { Transparency = 0.85 }):Play()
		task.delay(time, strip.Destroy, strip)
	end
	local count = math.floor(length / 5)
	for i = 1, count do
		local at = Kit.alongLine(pts, (i - 0.5) * length / count)
		if not at then
			break
		end
		local base = CFrame.lookAt(at, at + flatDir)
		for _, s in { -1, 1 } do
			local p = flat("ChargeMark", Vector3.new(width * 0.72, 0.05, 0.5), base * CFrame.new(s * width * 0.28, 0.08, 0) * CFrame.Angles(0, math.rad(s * 35), 0), ALERT, Enum.Material.Neon)
			p.Transparency = 1
			task.delay(time * 0.6 * i / count, function()
				TweenService:Create(p, TweenInfo.new(0.12), { Transparency = 0.25 }):Play()
			end)
			task.delay(time + 0.15, p.Destroy, p)
		end
	end
end

function Impacts.fall(pos: Vector3)
	local hit = floorAt(pos)
	local ground = hit and hit.Position or pos
	ringOfDust(ground, 14, 2)
	Fx.burst(skirt, ground + Vector3.new(0, 0.5, 0), Vector3.yAxis, 6)
	loud("BossSlam", ground, 160)
	local k = felt(ground, 50)
	FirstPerson.kick(-8 * k, 0, (rng:NextNumber() - 0.5) * 6 * k)
end

return Impacts
