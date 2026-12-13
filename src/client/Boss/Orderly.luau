-- THE ORDERLY's VFX + sound (server: Zombie/Bosses/Orderly). Timelines (assets/design/Map2Bosses/abilities.md):
-- RAM  anticipation (WindUp 1.35 s): wheels squeal and spit sparks as he grinds them, he stamps (dust), the LANE lights up
--        down the corridor (dark strip + chevrons lighting away from him, following his aim until he commits, then a hard
--        flash = locked), the corridor lamps stutter in a wave running away from him, grit sifts off the ceiling over it,
--        a rising rumble, camera tremble close by.
--      climax (the run, up to 2.4 s): gurney roll-by roaring, sparks trailing off every wheel, a dust wake, the lamps he
--        passes flare and swing, a whoosh + kick when he passes you close.
--      release (CRASH into a wall): white flash on the impact, a plaster plume blown out of the wall, chunks of wall,
--        sparks sprayed along it, cracks on the wall, a floor skirt of dust, grit pouring off the ceiling, a lamp
--        stutter round it, metal crash + body slam + debris, camera kick by distance.
--      linger (his daze): dust hangs, breath steams off him, a groan.
-- RAM HIT: the player is thrown clear (their client owns the body), red edges, thump.
-- Walk: the gurney rolls (quiet rattling loop at the gurney, louder with speed).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Fx = require(script.Parent.Parent.FX.Fx)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Kit = require(script.Parent.Kit)
local Room = require(script.Parent.Room)
local Impacts = require(script.Parent.Impacts)

local Orderly = {}
local rng = Kit.rng
local TEX = Kit.TEX
local RED = Color3.fromRGB(236, 54, 46)
local SODIUM = Color3.fromRGB(255, 196, 120)

local live = {} -- model -> { roll = Sound, conn }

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

local function wheels(model: Model): { BasePart }
	local list = {}
	local g = model:FindFirstChild("Gurney")
	for _, d in g and g:GetDescendants() or {} do
		if d:IsA("BasePart") and (d.Name:match("Wheel") or d.Name:match("^Tyre")) then
			table.insert(list, d)
		end
	end
	return list
end

local function gurneyPart(model: Model): BasePart?
	local g = model:FindFirstChild("Gurney")
	if g and g:IsA("BasePart") then
		return g -- (the kit's Gurney: an invisible box round it, its parts welded under it)
	end
	return g and (g:FindFirstChild("GurneyMattress") or g:FindFirstChildWhichIsA("BasePart", true))
end

-- the lane: a dark strip + chevrons lit away from him, following his aim until he commits (then a hard flash)
local function lane(e)
	local boss = e.boss
	local root = boss and boss:FindFirstChild("HumanoidRootPart")
	local length, width, time, commit = e.length or 40, e.width or 4.6, e.time or 1.35, e.commit or 0.55
	local strip = Kit.part("RamLane", Vector3.new(width * 1.5, 0.04, length), CFrame.new(), Color3.fromRGB(26, 4, 4))
	strip.Transparency = 1
	local n = math.max(3, math.floor(length / 4.5))
	local marks = {}
	for i = 1, n do
		for _, s in { -1, 1 } do
			local p = Kit.part("RamMark", Vector3.new(width * 0.6, 0.05, 0.45), CFrame.new(), RED, Enum.Material.Neon)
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
				m.p.Color = Color3.fromRGB(255, 120, 90)
			end
		end
		local k = math.min(1, t / time)
		local fade = t > time and 1 - (t - time) / 0.25 or 1
		strip.CFrame = base * CFrame.new(0, 0.06, -length / 2)
		strip.Transparency = 1 - 0.45 * math.min(1, t / 0.2) * fade
		for _, m in marks do
			local z = -(m.i - 0.5) * length / n
			m.p.CFrame = base * CFrame.new(m.s * width * 0.24, 0.09, z) * CFrame.Angles(0, math.rad(m.s * 35), 0)
			-- each chevron lights in turn, racing away from him; pulsing harder as the run nears
			local lit = math.clamp((k * 1.6 - m.i / n) * 6, 0, 1)
			local pulse = 0.5 + 0.5 * math.sin(t * (10 + 14 * k) - m.i * 0.7)
			local a = lit * (0.35 + 0.45 * pulse * k + (locked and 0.2 or 0))
			m.p.Transparency = 1 - a * fade
		end
	end, function()
		strip:Destroy()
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

function Orderly.RamWarn(e)
	local boss = e.boss
	if typeof(boss) ~= "Instance" or typeof(e.from) ~= "Vector3" or typeof(e.dir) ~= "Vector3" then
		return
	end
	local time = e.time or 1.35
	local base = lane(e)
	local length = e.length or 40
	laneLights(e.from, e.dir, length, time)
	local g = gurneyPart(boss)
	local squeal = Kit.sound("GurneySqueal", g or boss:FindFirstChild("HumanoidRootPart"), 120, 10)
	if squeal then
		TweenService:Create(squeal, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { PlaybackSpeed = squeal.PlaybackSpeed * 1.35 }):Play()
	end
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
	-- the wheels ground into the floor: spark spits + stamping dust, faster as it builds
	local list = wheels(boss)
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < time and boss.Parent do
			local k = (os.clock() - t0) / time
			local w = list[rng:NextInteger(1, math.max(1, #list))]
			if w and Kit.near(w.Position, 90) then
				Kit.sparks(w.Position - Vector3.new(0, 0.2, 0), 1 + math.floor(k * 3), -base.LookVector + Vector3.new(0, 0.6, 0), 18, 0.5)
			end
			local root = boss:FindFirstChild("HumanoidRootPart")
			if root and rng:NextNumber() < 0.35 then
				local f = Kit.floor(root.Position, 14)
				if f then
					Fx.burst(stamp, f.Position, Vector3.yAxis, 3)
				end
			end
			task.wait(0.16 - 0.1 * k)
		end
	end)
	-- close by: the floor trembles
	Kit.timeline(time, function(u)
		local root = boss:FindFirstChild("HumanoidRootPart")
		local k = root and Kit.felt(root.Position, 18) or 0
		if k > 0 then
			local a = 0.35 * k * u ^ 1.6
			FirstPerson.kick((rng:NextNumber() - 0.5) * a, (rng:NextNumber() - 0.5) * a, (rng:NextNumber() - 0.5) * a)
		end
	end)
end

function Orderly.Ram(e)
	local boss = e.boss
	local root = typeof(boss) == "Instance" and boss:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local time = e.time or 2.4
	local g = gurneyPart(boss)
	local rush = Kit.sound("GurneyRush", g or root, 160, 14)
	local host = Kit.host(root.CFrame, time + 2)
	local w = wake:Clone()
	w.Parent = host
	w.Enabled = true
	local list = wheels(boss)
	local passed = false
	local lamps = Room.grab(root.Position + (e.dir or root.CFrame.LookVector) * 40, 56)
	Room.drive(lamps, function(s)
		local r = boss:FindFirstChild("HumanoidRootPart")
		local d = r and ((s.pos - r.Position) * Vector3.new(1, 0, 1)).Magnitude or 99
		-- a lamp he rushes under flares and swings (brightness wobble), then settles
		local k = math.clamp(1 - d / 10, 0, 1)
		s.light.Brightness = s.base * (1 + 0.9 * k * (0.7 + 0.3 * math.sin(os.clock() * 40 + s.seed)))
	end)
	Kit.timeline(time, function(_, t)
		local r = boss:FindFirstChild("HumanoidRootPart")
		if not r or not boss:GetAttribute("Charging") and t > 0.2 then
			return
		end
		host.CFrame = r.CFrame - Vector3.new(0, 2.5, 0)
		if rng:NextNumber() < 0.55 then
			local wh = list[rng:NextInteger(1, math.max(1, #list))]
			if wh and Kit.near(wh.Position, 80) then
				Kit.sparks(wh.Position, 1, -r.CFrame.LookVector + Vector3.new(0, 0.4, 0), 22, 0.35)
			end
		end
		local d = (workspace.CurrentCamera.CFrame.Position - r.Position).Magnitude
		if d < 9 and not passed then
			passed = true
			FirstPerson.kick(-2.5, (rng:NextNumber() - 0.5) * 4, (rng:NextNumber() - 0.5) * 6)
			Kit.fov(4, 0.5)
		end
	end, function()
		w.Enabled = false
		if rush then
			TweenService:Create(rush, TweenInfo.new(0.5), { Volume = 0 }):Play()
			task.delay(0.6, rush.Destroy, rush)
		end
		task.delay(0.6, Room.release, lamps)
	end)
end

function Orderly.RamHit(e)
	local me = Players.LocalPlayer
	if typeof(e.pos) == "Vector3" then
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

function Orderly.Crash(e)
	if typeof(e.pos) ~= "Vector3" then
		return
	end
	local at, normal = e.pos, typeof(e.normal) == "Vector3" and e.normal or Vector3.yAxis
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
	-- secondary: sparks spraying off the gurney frame along the wall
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
	-- linger: he is dazed; breath steams off him
	local boss = e.boss
	local head = typeof(boss) == "Instance" and boss:FindFirstChild("Head")
	if head then
		local a = Instance.new("Attachment")
		a.Position = Vector3.new(0, -0.2, -head.Size.Z * 0.5)
		a.Parent = head
		local s = steam:Clone()
		s.Parent = a
		task.spawn(function()
			for _ = 1, 4 do
				s:Emit(6)
				task.wait(0.6)
			end
			task.wait(1.5)
			a:Destroy()
		end)
		task.delay(0.6, Kit.sound, "OrderlyBreath", head, 100, 12, 0.7, 1.2)
	end
end

function Orderly.Skid(e)
	if typeof(e.pos) ~= "Vector3" then
		return
	end
	local dir = typeof(e.dir) == "Vector3" and e.dir or Vector3.zAxis
	Kit.sound("OrderlySkid", e.pos, 120, 10)
	Fx.burst(skirt, e.pos + Vector3.new(0, 0.5, 0), (dir + Vector3.new(0, 0.2, 0)).Unit, 5)
	Kit.sparks(e.pos + Vector3.new(0, 0.3, 0), 6, dir + Vector3.new(0, 0.3, 0), 26, 0.5)
end

-- his walk: the gurney rattles along, louder with his speed
function Orderly.track(model: Model)
	local t0 = os.clock()
	while not model:FindFirstChild("Gurney") and os.clock() - t0 < 5 and model.Parent do
		task.wait(0.2) -- (his own model builds it a beat after he spawns)
	end
	local part = gurneyPart(model)
	if not part then
		return
	end
	local loop = require(script.Parent.Parent.FX.Sfx).loop("GurneyRoll", part)
	local entry = { loop = loop }
	live[model] = entry
	local last = part.Position
	entry.conn = RunService.Heartbeat:Connect(function(dt)
		if not part.Parent or not loop then
			return
		end
		local v = (part.Position - last).Magnitude / math.max(dt, 1e-3)
		last = part.Position
		local want = math.clamp(v / 12, 0, 1)
		loop.Volume += (0.4 * want - loop.Volume) * math.min(1, dt * 6)
		loop.PlaybackSpeed = 0.8 + 0.3 * want
	end)
end

function Orderly.untrack(model: Model)
	local entry = live[model]
	live[model] = nil
	if entry then
		if entry.conn then
			entry.conn:Disconnect()
		end
		if entry.loop then
			entry.loop:Destroy()
		end
	end
end

function Orderly.dead(e)
	Orderly.untrack(e.boss)
end

return Orderly
