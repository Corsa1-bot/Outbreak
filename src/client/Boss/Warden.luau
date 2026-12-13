-- THE WARDEN's VFX + sound (server: Zombie/Bosses/Warden). Timelines (assets/design/Map2Bosses/abilities.md):
-- LOCKDOWN  anticipation (WindUp 1.4 s): he raises the keys (jangle + glint); along each gate line the floor shows a row
--             of hazard dashes pulsing faster, the ceiling track screeches and spits sparks, grit pours down the line, a
--             ghost of the gate creeps down out of the dark, the lamps on the line dip amber.
--           climax (slam): the gate drops in 0.22 s; a double metal slam + a long echo; dust blown out both sides along
--             its foot, sparks at the base, chunks, the lamps round it stutter, camera kick by distance.
--           linger (Hold s): it stands; release: it grinds back up into the dark (jail-door rattle, grit).
-- ALARM     (phase 2) his roar; the asylum alarm: ONE red rotating beacon high on the far wall (base flat on a plate,
--             dome into the room, two light shafts sweeping) + every lamp in the arena tinted deep red, pulsing on a
--             slow cycle; a klaxon blast at the start and on each wave. Cell doors burst open for each wave (the map's
--             gates rattle, dust + sparks out of the cell, a red flash).
-- UNCHAINED (phase 3) the coat torn off (the model's Coat group flung off, or cloth scraps), steam bursting off him,
--             a shock ring, the lamps surge then strobe; from then on he steams, and every ground hit makes the lights
--             flicker and grit fall from the ceiling.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Fx = require(script.Parent.Parent.FX.Fx)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Kit = require(script.Parent.Kit)
local Room = require(script.Parent.Room)

local Warden = {}
local rng = Kit.rng
local TEX = Kit.TEX
local AMBER = Color3.fromRGB(255, 150, 60)
local ALARM = Color3.fromRGB(255, 24, 16)
local IRON = Color3.fromRGB(58, 56, 54)

local boss
local alarm -- { h, beacon, conn }

local grit = Kit.emitter({
	Texture = TEX.needle,
	Color = ColorSequence.new(Color3.fromRGB(150, 140, 126)),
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
	Rate = 50,
})
local dust = Kit.emitter({
	Texture = TEX.mist,
	Color = ColorSequence.new(Color3.fromRGB(120, 112, 100), Color3.fromRGB(84, 78, 70)),
	LightInfluence = 0.9,
	Size = Kit.seq(0, 1.4, 1, 5.5),
	Transparency = Kit.seq(0, 0.45, 1, 1),
	Lifetime = NumberRange.new(1.2, 2),
	Speed = NumberRange.new(8, 16),
	SpreadAngle = Vector2.new(30, 8),
	Drag = 3,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-25, 25),
}, "2x2")
local steam = Kit.emitter({
	Texture = TEX.wisps,
	Color = ColorSequence.new(Color3.fromRGB(210, 204, 196)),
	LightInfluence = 0.6, LightEmission = 0.1,
	Size = Kit.seq(0, 0.8, 1, 3.2),
	Transparency = Kit.seq(0, 0.55, 1, 1),
	Lifetime = NumberRange.new(1, 1.6),
	Speed = NumberRange.new(2, 5),
	SpreadAngle = Vector2.new(25, 25),
	Acceleration = Vector3.new(0, 3, 0),
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-30, 30),
}, "4x4")
local fibres = Kit.emitter({
	Texture = TEX.needle,
	Color = ColorSequence.new(Color3.fromRGB(60, 56, 52)),
	LightInfluence = 1,
	Size = NumberSequence.new(0.1, 0.04),
	Squash = NumberSequence.new(-0.8),
	Orientation = Enum.ParticleOrientation.VelocityParallel,
	Rotation = NumberRange.new(90),
	Lifetime = NumberRange.new(0.6, 1.2),
	Speed = NumberRange.new(10, 22),
	SpreadAngle = Vector2.new(80, 80),
	Acceleration = Vector3.new(0, -20, 0),
	Drag = 2,
})
local glint = Kit.emitter({
	Texture = TEX.flare,
	Color = ColorSequence.new(Color3.fromRGB(255, 236, 190)),
	LightEmission = 1, LightInfluence = 0,
	Size = Kit.seq(0, 0, 0.3, 1, 1, 0),
	Lifetime = NumberRange.new(0.2, 0.3),
	Speed = NumberRange.new(0),
})

local function me(): Player
	return Players.LocalPlayer
end

local function push(e)
	if e.player == me() and typeof(e.push) == "Vector3" then
		local root = me().Character and me().Character:FindFirstChild("HumanoidRootPart")
		if root then
			root.AssemblyLinearVelocity = e.push
		end
		FirstPerson.kick(-10, (rng:NextNumber() - 0.5) * 12, (rng:NextNumber() < 0.5 and -1 or 1) * 10)
	end
end
Warden.GatePush = push

-- ---------------------------------------------------------------- lockdown
local function ghostGate(cf: CFrame, width: number, height: number): Model
	local m = Instance.new("Model")
	m.Name = "GateGhost"
	local n = math.max(2, math.floor(width / 1.05))
	for i = 0, n do
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Size = Vector3.new(0.2, height - 0.35, 0.2)
		p.Color = IRON
		p.Material = Enum.Material.CorrodedMetal
		p.CFrame = cf * CFrame.new(-width / 2 + 0.15 + (width - 0.3) * i / n, (height - 0.35) / 2, 0)
		p.Parent = m
	end
	m.Parent = Fx.folder
	return m
end

function Warden.LockWarn(e)
	local b = e.boss
	if type(e.lines) ~= "table" then
		return
	end
	local lead = math.max(0.3, (e.at or workspace:GetServerTimeNow() + 1.4) - workspace:GetServerTimeNow())
	-- his own model: the KeyClub in his fist (KeyTip marker) + the KeyRing on his hip; else the built Keyring
	local own = typeof(b) == "Instance" and b
	local club = own and own:FindFirstChild("KeyClub")
	local tip = club and club:FindFirstChild("KeyTip")
	local keys = own and (own:FindFirstChild("KeyRing") or own:FindFirstChild("Keyring", true))
	local keyPart = keys and (keys:IsA("BasePart") and keys or keys:FindFirstChildWhichIsA("BasePart")) or club or (own and own:FindFirstChild("RightHand"))
	if keyPart then
		Kit.sound("WardenKeysRaise", keyPart, 120, 10)
		for i = 0, 3 do
			task.delay(i * lead / 4, function()
				Fx.burst(glint, tip and tip.Parent and tip.WorldPosition or keyPart.Position, Vector3.yAxis, 1)
			end)
		end
	end
	for _, line in e.lines do
		local cf, w, h = line.cf, line.width, line.height
		if typeof(cf) ~= "CFrame" then
			continue
		end
		-- the floor: hazard dashes along the line, pulsing faster as it comes
		local dashes = {}
		local n = math.max(3, math.floor(w / 1.6))
		for i = 0, n - 1 do
			local x = -w / 2 + (i + 0.5) * w / n
			local p = Kit.part("GateDash", Vector3.new(w / n * 0.55, 0.05, 0.5), cf * CFrame.new(x, 0.07, 0), AMBER, Enum.Material.Neon)
			p.Transparency = 1
			table.insert(dashes, p)
		end
		local strip = Kit.part("GateStrip", Vector3.new(w, 0.04, 2.2), cf * CFrame.new(0, 0.05, 0), Color3.fromRGB(20, 8, 4))
		strip.Transparency = 1
		-- the ceiling track: screech, sparks, grit pouring down the line
		local top = cf * CFrame.new(0, h, 0)
		Kit.sound("GateTrack", top.Position, 160, 14)
		local gHost = Kit.host(top * CFrame.new(0, -0.4, 0), lead + 2.5, Vector3.new(w, 0.2, 0.8))
		local g1 = grit:Clone()
		g1.Parent = gHost
		g1.Enabled = true
		-- a ghost of the gate creeping down out of the dark
		local ghost = ghostGate(cf * CFrame.new(0, h * 0.85, 0), w, h)
		local lamps = Room.grab(cf.Position, w / 2 + 18)
		local t0 = os.clock()
		Room.drive(lamps, function(s)
			local k = math.clamp((os.clock() - t0) / lead, 0, 1)
			s.light.Brightness = s.base * (1 - 0.45 * k ^ 1.5)
			s.light.Color = s.color:Lerp(AMBER, 0.8 * k)
		end)
		local lastSpark = 0
		Kit.timeline(lead + 0.2, function(u, t)
			local k = u ^ 1.6
			local pulse = 0.5 + 0.5 * math.sin(t * (8 + 22 * k))
			for _, p in dashes do
				p.Transparency = 1 - (0.25 + 0.55 * pulse) * math.min(1, t / 0.15)
			end
			strip.Transparency = 1 - 0.45 * math.min(1, t / 0.2)
			ghost:PivotTo(cf * CFrame.new(0, h * (0.85 - 0.25 * k), 0))
			if t - lastSpark > 0.18 - 0.12 * k then
				lastSpark = t
				local x = rng:NextNumber(-w / 2, w / 2)
				Kit.sparks((top * CFrame.new(x, -0.3, 0)).Position, 2, Vector3.new(0, -1, 0), 10, 0.8)
			end
		end, function()
			for _, p in dashes do
				p:Destroy()
			end
			strip:Destroy()
			ghost:Destroy()
			g1.Enabled = false
			Room.release(lamps)
		end)
	end
end

-- the gates come down (the server put them in place; we drop them from above in Drop s)
function Warden.Slam(e)
	if type(e.gates) ~= "table" then
		return
	end
	for _, gate in e.gates do
		if typeof(gate) ~= "Instance" then
			continue
		end
		local final = gate:GetPivot()
		local block = gate:FindFirstChild("Block")
		local h = block and block.Size.Y or 12
		local w = block and block.Size.X or 20
		local drop = gate:GetAttribute("Drop") or 0.22
		gate:PivotTo(final * CFrame.new(0, h * 0.6, 0))
		Kit.timeline(drop, function(u)
			gate:PivotTo(final * CFrame.new(0, h * 0.6 * (1 - u * u), 0))
		end, function()
			gate:PivotTo(final)
			local foot = final.Position
			Kit.sound("GateSlam", foot, 240, 18)
			Kit.sound("GateEcho", foot, 260, 20)
			-- dust blown out both sides along the foot, sparks off the spikes, chunks of floor
			for i = -2, 2 do
				local at = (final * CFrame.new(i * w / 5, 0.5, 0)).Position
				Fx.burst(dust, at, final.LookVector, 3)
				Fx.burst(dust, at, -final.LookVector, 3)
			end
			for _ = 1, 4 do
				Kit.sparks((final * CFrame.new(rng:NextNumber(-w / 2, w / 2), 0.2, 0)).Position, 2, Vector3.new(0, 1, 0), 18, 0.9)
			end
			local f = Kit.floor(foot, 6)
			Kit.chunks(foot, 8, 0.7, f and f.Instance.Color or Color3.fromRGB(90, 86, 80), f and f.Instance:IsA("BasePart") and f.Instance.Material or Enum.Material.Concrete)
			Kit.flash(foot + Vector3.new(0, 2, 0), Color3.fromRGB(255, 200, 150), 2.4, 16, 0.3)
			Room.flicker(foot, 40, 0.8, 0.9)
			local k = Kit.felt(foot, 45)
			if k > 0 then
				FirstPerson.kick(-7 * k, (rng:NextNumber() - 0.5) * 6 * k, (rng:NextNumber() - 0.5) * 8 * k)
			end
		end)
	end
end

function Warden.Lift(e)
	if type(e.gates) ~= "table" then
		return
	end
	for _, gate in e.gates do
		if typeof(gate) == "Instance" and gate.Parent then
			local final = gate:GetPivot()
			local block = gate:FindFirstChild("Block")
			local h = block and block.Size.Y or 12
			Kit.sound("GateLift", final.Position, 140, 12)
			local gHost = Kit.host(final * CFrame.new(0, h, 0), 1.5, Vector3.new(block and block.Size.X or 10, 0.2, 0.8))
			local g1 = grit:Clone()
			g1.Parent = gHost
			g1.Enabled = true
			task.delay(0.6, function()
				g1.Enabled = false
			end)
			Kit.timeline(0.65, function(u)
				if gate.Parent then
					gate:PivotTo(final * CFrame.new(0, h * 0.9 * u ^ 1.5, 0))
				end
			end)
		end
	end
end

-- ---------------------------------------------------------------- alarm
-- ONE red rotating beacon on the wall he faces most open (prefers the far wall: in Sub-Level B, over the vault door)
local function beacon(from: Vector3): (Model?, Vector3?, Vector3?)
	local params = Kit.params()
	local best, bestD
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local hit = workspace:Raycast(from + Vector3.new(0, 8, 0), dir * 80, params)
		if hit and math.abs(hit.Normal.Y) < 0.3 and (not bestD or hit.Distance > bestD) then
			best, bestD = hit, hit.Distance
		end
	end
	if not best then
		return nil
	end
	local n = Vector3.new(best.Normal.X, 0, best.Normal.Z).Unit
	local at = best.Position + n * 0.1
	local base = CFrame.lookAt(at, at + n) -- front (-Z) = into the room
	local m = Instance.new("Model")
	m.Name = "AlarmBeacon"
	local plate = Kit.part("Plate", Vector3.new(1.6, 1.6, 0.18), base * CFrame.new(0, 0, -0.09), Color3.fromRGB(40, 40, 42))
	plate.Parent = m
	local cap = Kit.part("Cap", Vector3.new(1.1, 1.1, 0.25), base * CFrame.new(0, 0, -0.3), Color3.fromRGB(70, 70, 72))
	cap.Shape = Enum.PartType.Cylinder
	cap.CFrame = base * CFrame.new(0, 0, -0.3) * CFrame.Angles(0, math.rad(90), 0)
	cap.Parent = m
	local dome = Kit.part("Dome", Vector3.one * 0.95, base * CFrame.new(0, 0, -0.55), ALARM, Enum.Material.Neon)
	dome.Shape = Enum.PartType.Ball
	dome.Transparency = 0.15
	dome.Parent = m
	local spin = Kit.part("Spin", Vector3.one * 0.1, base * CFrame.new(0, 0, -0.55))
	spin.Transparency = 1
	spin.Parent = m
	local spot = Instance.new("SpotLight")
	spot.Color, spot.Range, spot.Brightness, spot.Angle, spot.Shadows = ALARM, 45, 3, 55, false
	spot.Face = Enum.NormalId.Top
	spot.Parent = spin
	local a0 = Instance.new("Attachment")
	a0.Parent = spin
	local beams = {}
	for _, side in { 1, -1 } do
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, side * 26, -10) -- (angled out into the room, not raking the wall)
		a1.Parent = spin
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = a0, a1
		b.Texture = TEX.shaft
		b.Width0, b.Width1 = 0.6, 7
		b.LightEmission, b.LightInfluence = 1, 0
		b.Color = ColorSequence.new(ALARM)
		b.Transparency = NumberSequence.new(0.72, 1)
		b.FaceCamera = true
		b.Parent = spin
		table.insert(beams, b)
	end
	m.Parent = Fx.folder
	return m, at, n
end

local function startAlarm(from: Vector3)
	if alarm then
		return
	end
	local m, at, n = beacon(from)
	local h = Room.grab(from, 95)
	local t0 = os.clock()
	alarm = { h = h, beacon = m }
	Room.drive(h, function(s)
		local t = os.clock() - t0
		local cycle = 0.5 + 0.5 * math.sin(t * math.pi * 2 / 1.6) -- a slow alarm cycle
		local k = math.min(1, t / 0.6)
		s.light.Color = s.color:Lerp(ALARM, 0.88 * k)
		s.light.Brightness = s.base * (0.55 + 0.6 * cycle * k)
	end)
	if m then
		local spin = m:FindFirstChild("Spin")
		local base = CFrame.lookAt(at, at + n)
		alarm.conn = RunService.RenderStepped:Connect(function()
			if spin and spin.Parent and Kit.near(at, 140) then
				spin.CFrame = base * CFrame.new(0, 0, -0.55) * CFrame.Angles(0, 0, os.clock() * 5)
			end
		end)
	end
	Kit.sound("WardenKlaxon", at or from, 400, 30) -- (one blast; each wave adds one: review V10)
end

local function stopAlarm()
	local a = alarm
	alarm = nil
	if a then
		Room.release(a.h)
		if a.conn then
			a.conn:Disconnect()
		end
		if a.beacon then
			a.beacon:Destroy()
		end
	end
end

function Warden.Alarm(e)
	local b = e.boss
	local root = typeof(b) == "Instance" and b:FindFirstChild("HumanoidRootPart")
	local head = typeof(b) == "Instance" and b:FindFirstChild("Head")
	Kit.sound("WardenRoar", head or root, 320, 24)
	startAlarm(root and root.Position or workspace.CurrentCamera.CFrame.Position)
	local k = root and Kit.felt(root.Position, 60) or 0
	if k > 0 then
		FirstPerson.kick(-5 * k, 0, (rng:NextNumber() - 0.5) * 6 * k)
		Kit.grade(1.2, Color3.fromRGB(255, 160, 150), 0.2, -0.2, 3 * k, 0.04)
	end
end

-- a wave out of the cells: the map's cell gates rattle, dust + sparks out of each, a red flash, the klaxon
local function rattle(spot: Vector3)
	local map = workspace:FindFirstChild("Map")
	for _, m in map and map:GetDescendants() or {} do
		if m:IsA("Model") and m.Name:match("^CellGate") then
			local cf = m:GetBoundingBox()
			if (cf.Position - spot).Magnitude < 6 then
				local parts = {}
				for _, p in m:GetDescendants() do
					if p:IsA("BasePart") then
						table.insert(parts, { p = p, cf = p.CFrame })
					end
				end
				Kit.timeline(0.7, function(u)
					local a = (1 - u) * 0.18
					local off = CFrame.new(rng:NextNumber(-a, a), rng:NextNumber(-a, a) * 0.5, rng:NextNumber(-a, a))
					for _, s in parts do
						s.p.CFrame = s.cf * off
					end
				end, function()
					for _, s in parts do
						s.p.CFrame = s.cf
					end
				end)
				return
			end
		end
	end
end

function Warden.Wave(e)
	if type(e.spots) ~= "table" then
		return
	end
	local first
	for i, spot in e.spots do
		if typeof(spot) == "Vector3" then
			first = first or spot
			task.delay((i - 1) * 0.12, function()
				rattle(spot)
				Kit.sound("CellBurst", spot, 150, 12)
				Fx.burst(dust, spot + Vector3.new(0, 1.5, 0), Vector3.yAxis, 8)
				Kit.sparks(spot + Vector3.new(0, 3, 0), 4, Vector3.new(0, 0.5, 0), 16, 0.9)
				Kit.flash(spot + Vector3.new(0, 3, 0), ALARM, 2.6, 14, 0.5)
			end)
		end
	end
	if first and alarm then
		Kit.sound("WardenKlaxon", first, 400, 30)
	end
end

-- ---------------------------------------------------------------- unchained
local function scraps(root: BasePart)
	for _ = 1, 12 do
		local p = Instance.new("Part")
		p.Name = "CoatScrap"
		p.Size = Vector3.new(rng:NextNumber(0.6, 1.4), 0.05, rng:NextNumber(0.5, 1.2))
		p.Color = Color3.fromRGB(46, 44, 46):Lerp(Color3.fromRGB(70, 60, 50), rng:NextNumber())
		p.Material = Enum.Material.Fabric
		p.CanQuery, p.CanTouch, p.CastShadow = false, false, false
		p.CollisionGroup = "Gibs"
		p.CFrame = root.CFrame * CFrame.new(rng:NextNumber(-1.5, 1.5), rng:NextNumber(0, 3), rng:NextNumber(-1, 1)) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
		p.Parent = Fx.folder
		p.AssemblyLinearVelocity = (root.CFrame.RightVector * rng:NextNumber(-1, 1) - root.CFrame.LookVector * rng:NextNumber(0.2, 1)) * 26 + Vector3.new(0, rng:NextNumber(14, 26), 0)
		p.AssemblyAngularVelocity = rng:NextUnitVector() * 14
		task.delay(rng:NextNumber(2.5, 3.5), function()
			TweenService:Create(p, TweenInfo.new(0.6), { Transparency = 1 }):Play()
			task.delay(0.7, p.Destroy, p)
		end)
	end
end

function Warden.CoatOff(e)
	local b = e.boss
	local root = typeof(b) == "Instance" and b:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local torso = b:FindFirstChild("UpperTorso") or root
	-- the coat: his own model's Layer "Coat" parts (the server tears them off as real loose pieces), else a Coat group
	-- flung off as local copies (the server drops it a beat later), else scraps
	local layered = b:GetAttribute("Torn") == "Coat"
	for _, p in b:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("Layer") == "Coat" then
			layered = true
			break
		end
	end
	local coat = not layered and b:FindFirstChild("Coat", true)
	if layered then
		-- (nothing to copy: the pieces fly for everyone)
	elseif coat then
		for _, p in coat:GetDescendants() do
			if p:IsA("BasePart") then
				local c = p:Clone()
				c:ClearAllChildren()
				c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch = false, true, false, false
				c.CollisionGroup = "Gibs"
				c.Parent = Fx.folder
				c.AssemblyLinearVelocity = (p.Position - root.Position).Unit * 22 + Vector3.new(0, 18, 0)
				c.AssemblyAngularVelocity = rng:NextUnitVector() * 10
				p.LocalTransparencyModifier = 1
				task.delay(3.5, c.Destroy, c)
			end
		end
	else
		scraps(torso)
	end
	Fx.burst(fibres, torso.Position, Vector3.yAxis, 30)
	-- steam bursting off him, a shock ring, the lamps surge then strobe
	local s = steam:Clone()
	s.Parent = torso
	s:Emit(40)
	s.Rate = 9
	s.Enabled = true
	local rim = Instance.new("PointLight")
	rim.Name = "UnchainedRim"
	rim.Color, rim.Range, rim.Brightness = Color3.fromRGB(255, 90, 50), 10, 1.4
	rim.Parent = torso
	local f = Kit.floor(root.Position, 14)
	if f then
		Kit.floorRing(f.Position, 2, 30, 0.8, Color3.fromRGB(255, 120, 70), 0.75, 1.6)
	end
	Kit.flash(torso.Position, Color3.fromRGB(255, 180, 130), 3.2, 18, 0.5, true)
	Room.flicker(root.Position, 80, 1.6, 1)
	Kit.sound("CoatRip", torso, 140, 12)
	task.delay(0.12, Kit.sound, "CoatRip", torso, 140, 12, 0.85)
	Kit.sound("WardenRoar", b:FindFirstChild("Head") or torso, 320, 24, 0.85)
	local k = Kit.felt(root.Position, 60)
	if k > 0 then
		FirstPerson.kick(-8 * k, (rng:NextNumber() - 0.5) * 8 * k, (rng:NextNumber() - 0.5) * 10 * k)
		Kit.fov(6 * k, 0.8)
		Kit.grade(1, Color3.fromRGB(255, 190, 170), 0.25, -0.15, 4 * k, 0.06)
	end
end

-- his Slam / Smash (server events carry the boss): unchained, every hit makes the lamps flicker and grit fall
function Warden.impact(e)
	local b = e.boss
	if typeof(b) ~= "Instance" or (b:GetAttribute("Phase") or 1) < 3 or typeof(e.pos) ~= "Vector3" then
		return
	end
	Room.flicker(e.pos, 70, e.kind == "Slam" and 1.1 or 0.7, 1)
	local ceil = Kit.ceiling(e.pos, 30)
	if ceil then
		local host = Kit.host(CFrame.new(ceil.Position - Vector3.new(0, 0.4, 0)), 3, Vector3.new(10, 0.2, 10))
		local g1 = grit:Clone()
		g1.Parent = host
		g1.Enabled = true
		task.delay(0.9, function()
			g1.Enabled = false
		end)
		Kit.sound("CeilingGrit", ceil.Position, 90, 10)
	end
end

function Warden.track(model: Model)
	boss = model
	if type(workspace:GetAttribute("WardenAlarm")) == "number" then
		local root = model:FindFirstChild("HumanoidRootPart")
		startAlarm(root and root.Position or workspace.CurrentCamera.CFrame.Position)
	end
end

function Warden.untrack(model: Model)
	if boss == model then
		boss = nil
		stopAlarm()
	end
end

function Warden.dead(e)
	-- the alarm winds down over a second (the lamps let go back to normal)
	task.delay(1.2, stopAlarm)
end

function Warden.start()
	workspace:GetAttributeChangedSignal("WardenAlarm"):Connect(function()
		if workspace:GetAttribute("WardenAlarm") == nil then
			task.delay(1.2, stopAlarm)
		end
	end)
end

return Warden
