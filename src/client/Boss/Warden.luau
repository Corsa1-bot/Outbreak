-- THE WARDEN's VFX + sound (server: Zombie/Bosses/Warden; poses, the whirl + the ring's flight: Shared/Modules/BossPose).
-- Timelines (assets/design/Map2Bosses/abilities.md):
-- LOCKDOWN  anticipation (WindUp 1.4 s): he raises the keys (jangle + glint); along each gate line the floor shows a row
--             of hazard dashes pulsing faster, the ceiling track screeches and spits sparks, grit pours down the line, a
--             ghost of the gate creeps down out of the dark, the lamps on the line dip amber.
--           climax (slam): the gate drops in 0.22 s; a double metal slam + a long echo; dust blown out both sides along
--             its foot, sparks at the base, chunks, the lamps round it stutter, camera kick by distance.
--           linger (Hold s): it stands; release: it grinds back up into the dark (jail-door rattle, grit).
-- CHAIN HOOK anticipation (WindUp 2.6 s): the keys jangle as he takes the ring off his hip; it swings out and whirls over
--             his head on its chain (a rattle loop rising, one deep whum per turn, a ribbon off the ring, dust stirred on
--             the floor under him, the lamps round him dip); the LINE on the floor (dark strip, rust chevrons racing out,
--             a hook ring at the end) follows his aim, then LOCKS 0.8 s before the throw (hot red flash + a clink).
--           climax (release): the chain pays out rattling, the ring dives down the line trailing its ribbon.
--           hit: a clang + body thump + sparks on the one it hooks; their screen jerks toward him, red edges; the chain
--             snaps taut (winch), they are reeled in over the floor (a dust wake, sparks off the dragging links) and his
--             club comes down (the shared Smash impact).
--           miss: the ring clatters onto the floor at the end of the line and he drags it back (scrape + sparks).
--           SNAP (shot through): a bright spark burst + snap at the break, links fly loose, the ring drops and rolls, he
--             reels back stunned: a red glow pulses on him for the opening.
-- SHOCKWAVE (WindUp 1.2 s, one explosive beat): the club charges white-hot in layers while three crack lines rip out
--             toward you, the room dims and strobes; the slam; a fissure tears open along each line. Timeline + layers:
--             Boss/WardenQuake.
-- PHASE (2, 3): his roar, grit shaken off the ceiling over him, a dust shock ring on the floor. His long coat stays on all
--   fight (user 2026-12-13: it is his look; no tear-off).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Fx = require(script.Parent.Parent.FX.Fx)
local DustPuff = require(script.Parent.Parent.FX.DustPuff)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Kit = require(script.Parent.Kit)
local Room = require(script.Parent.Room)
local Pose = require(ReplicatedStorage.Shared.Modules.BossPose)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Quake = require(script.Parent.WardenQuake)

local Warden = {}
local rng = Kit.rng
local TEX = Kit.TEX
local AMBER = Color3.fromRGB(255, 150, 60)
local RUSTLINE = Color3.fromRGB(214, 104, 44)
local HOT = Color3.fromRGB(255, 70, 36)
local MOLTEN = Color3.fromRGB(255, 120, 40)
local WHITEHOT = Color3.fromRGB(255, 226, 180)
local IRON = Color3.fromRGB(58, 56, 54)
local LINK = Color3.fromRGB(78, 76, 74)
local BRASSC = Color3.fromRGB(176, 141, 72)
-- THE DIRECTOR (Map 3 round 20, BossKind "Director") runs this brain with his own looks (cold reactor cyan, never warm or
-- red): his gates are containment shutters (the client ghost + the line), his "chain" is the reactor cable he ripped
-- out (KeyRing group = a coiled cable + grab clamp), sparks are cyan, his phase 3 is the CABLE RIP (Services/Lab cuts
-- the power on it). Map 2's Warden is untouched (every branch is `isDir(boss)`).
local REACTOR = Color3.fromRGB(34, 220, 255)
local ICE = Color3.fromRGB(214, 248, 255)
local CYANDIM = Color3.fromRGB(40, 150, 200)
local CABLE = Color3.fromRGB(30, 32, 36)
local SHUTTER = Color3.fromRGB(92, 98, 106)
local HAZARD = Color3.fromRGB(214, 164, 23)

local function isDir(b): boolean
	return typeof(b) == "Instance" and b:GetAttribute("BossKind") == "Director"
end

-- cyan electric sparks (upright spark streaks flying apart, falling, white core -> cyan -> deep blue): his "sparks"
local zaps = Kit.emitter({
	Texture = TEX.spark,
	Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, ICE), ColorSequenceKeypoint.new(0.4, REACTOR),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(20, 90, 170)) }),
	LightEmission = 1, LightInfluence = 0,
	Size = NumberSequence.new(0.22, 0.06),
	Squash = NumberSequence.new(-0.8),
	Orientation = Enum.ParticleOrientation.VelocityParallel,
	Rotation = NumberRange.new(90),
	Lifetime = NumberRange.new(0.25, 0.55),
	Speed = NumberRange.new(10, 26),
	SpreadAngle = Vector2.new(55, 55),
	Acceleration = Vector3.new(0, -60, 0),
	Drag = 1.2,
	Brightness = 2,
})
-- the hot cyan flash core of a zap (round flare, first frames only)
local zapFlare = Kit.emitter({
	Texture = TEX.flare,
	Color = ColorSequence.new(ICE, REACTOR),
	LightEmission = 1, LightInfluence = 0,
	Size = Kit.seq(0, 3.5, 1, 0.8),
	Transparency = Kit.seq(0, 0.1, 1, 1),
	Lifetime = NumberRange.new(0.1, 0.16),
	Speed = NumberRange.new(0),
	Rotation = NumberRange.new(0, 360),
})
-- a burst of his sparks (+ a flare at the core) at pos, thrown along d (culled far away)
local function zap(pos: Vector3, d: Vector3, n: number, flareToo: boolean?)
	if not Kit.near(pos, 160) then
		return
	end
	Fx.burst(zaps, pos, d.Magnitude > 1e-3 and d.Unit or Vector3.yAxis, n)
	if flareToo then
		Fx.burst(zapFlare, pos, Vector3.yAxis, 1)
	end
end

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
local glint = Kit.emitter({
	Texture = TEX.flare,
	Color = ColorSequence.new(Color3.fromRGB(255, 236, 190)),
	LightEmission = 1, LightInfluence = 0,
	Size = Kit.seq(0, 0, 0.3, 1, 1, 0),
	Lifetime = NumberRange.new(0.2, 0.3),
	Speed = NumberRange.new(0),
})
-- dust stirred round his feet by the whirl (a low ring, rate rises with the spin)
local stir = Kit.emitter({
	Texture = TEX.mist,
	Color = ColorSequence.new(Color3.fromRGB(116, 110, 100)),
	LightInfluence = 0.9,
	Size = Kit.seq(0, 1.2, 1, 4),
	Transparency = Kit.seq(0, 0.65, 1, 1),
	Lifetime = NumberRange.new(0.9, 1.4),
	Speed = NumberRange.new(3, 6),
	SpreadAngle = Vector2.new(10, 70),
	Drag = 2,
	Shape = Enum.ParticleEmitterShape.Cylinder,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
	ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-40, 40),
	Rate = 0,
}, "2x2")
-- a dust puff kicked off the floor (crack fronts, the dragged body, the ring landing)
local puff = Kit.emitter({
	Texture = TEX.mist,
	Color = ColorSequence.new(Color3.fromRGB(122, 114, 102)),
	LightInfluence = 0.9,
	Size = Kit.seq(0, 1.1, 1, 3.6),
	Transparency = Kit.seq(0, 0.5, 1, 1),
	Lifetime = NumberRange.new(0.8, 1.3),
	Speed = NumberRange.new(4, 9),
	SpreadAngle = Vector2.new(50, 50),
	Drag = 3,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-30, 30),
}, "2x2")
-- the hot core of a hit (round flare, first frames only)
local flare = Kit.emitter({
	Texture = TEX.flare,
	Color = ColorSequence.new(WHITEHOT, MOLTEN),
	LightEmission = 1, LightInfluence = 0,
	Size = Kit.seq(0, 4, 1, 1),
	Transparency = Kit.seq(0, 0.1, 1, 1),
	Lifetime = NumberRange.new(0.12, 0.18),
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
local function ghostGate(cf: CFrame, width: number, height: number, shutter: boolean?): Model
	local m = Instance.new("Model")
	m.Name = "GateGhost"
	if shutter then
		-- the Director's containment shutter: stacked steel slats, a hazard-striped foot bar
		local slat, gap = 1.1, 0.12
		local k = math.max(2, math.floor((height - 0.6) / (slat + gap)))
		for i = 0, k - 1 do
			local p = Instance.new("Part")
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Size = Vector3.new(width - 0.2, slat, 0.22)
			p.Color, p.Material = SHUTTER:Lerp(Color3.new(0, 0, 0), (i % 2) * 0.12), Enum.Material.DiamondPlate
			p.CFrame = cf * CFrame.new(0, 0.6 + (i + 0.5) * (slat + gap), 0)
			p.Parent = m
		end
		local n = math.max(2, math.floor(width / 1.4))
		for i = 0, n - 1 do
			local p = Instance.new("Part")
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Size = Vector3.new((width - 0.2) / n, 0.55, 0.28)
			p.Color, p.Material = i % 2 == 0 and HAZARD or Color3.fromRGB(24, 24, 24), Enum.Material.SmoothPlastic
			p.CFrame = cf * CFrame.new(-(width - 0.2) / 2 + (i + 0.5) * (width - 0.2) / n, 0.3, 0)
			p.Parent = m
		end
		m.Parent = Fx.folder
		return m
	end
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
	local D = isDir(b)
	if D then
		-- the Director: one containment klaxon blast, his cable's coupling spits as he raises it (no keys)
		local root = own and own:FindFirstChild("HumanoidRootPart")
		if root then
			Kit.sound("VaultAlarm", root, 200, 24, 0.9)
		end
		local at = tip and tip.Parent and tip or nil
		for i = 0, 3 do
			task.delay(i * lead / 4, function()
				local pos = at and at.WorldPosition or (keyPart and keyPart.Position)
				if pos then
					zap(pos, Vector3.yAxis, 4, true)
					if i % 2 == 0 then
						Kit.sound("ArcZap", pos, 100, 10, 0.9)
					end
				end
			end)
		end
	elseif keyPart then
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
			local p = Kit.part("GateDash", Vector3.new(w / n * 0.55, 0.05, 0.5), cf * CFrame.new(x, 0.07, 0), D and REACTOR or AMBER, Enum.Material.Neon)
			p.Transparency = 1
			table.insert(dashes, p)
		end
		local strip = Kit.part("GateStrip", Vector3.new(w, 0.04, 2.2), cf * CFrame.new(0, 0.05, 0), D and Color3.fromRGB(4, 10, 16) or Color3.fromRGB(20, 8, 4))
		strip.Transparency = 1
		-- the ceiling track: screech, sparks, grit pouring down the line
		local top = cf * CFrame.new(0, h, 0)
		Kit.sound("GateTrack", top.Position, 160, 14)
		local gHost = Kit.host(top * CFrame.new(0, -0.4, 0), lead + 2.5, Vector3.new(w, 0.2, 0.8))
		local g1 = grit:Clone()
		g1.Parent = gHost
		g1.Enabled = true
		-- a ghost of the gate creeping down out of the dark
		local ghost = ghostGate(cf * CFrame.new(0, h * 0.85, 0), w, h, D)
		local lamps = Room.grab(cf.Position, w / 2 + 18)
		local t0 = os.clock()
		Room.drive(lamps, function(s)
			local k = math.clamp((os.clock() - t0) / lead, 0, 1)
			s.light.Brightness = s.base * (1 - 0.45 * k ^ 1.5)
			s.light.Color = s.color:Lerp(D and REACTOR or AMBER, 0.8 * k)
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
				if D then -- (the shutter track arcs: cyan sparks raining off it)
					zap((top * CFrame.new(x, -0.3, 0)).Position, Vector3.new(0, -1, 0), 3, k > 0.6 and rng:NextNumber() < 0.3)
				else
					Kit.sparks((top * CFrame.new(x, -0.3, 0)).Position, 2, Vector3.new(0, -1, 0), 10, 0.8)
				end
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
		local D = isDir(e.boss)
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
				local sp = (final * CFrame.new(rng:NextNumber(-w / 2, w / 2), 0.2, 0)).Position
				if D then
					zap(sp, Vector3.new(0, 1, 0), 5)
				else
					Kit.sparks(sp, 2, Vector3.new(0, 1, 0), 18, 0.9)
				end
			end
			if D then -- (the shutter seals: a hard electric lock-shut)
				Kit.sound("ElecZap", foot, 140, 14, 0.8, 0.7)
			end
			DustPuff.sift(foot) -- plaster off the ceiling over the gate (user pick 2026-12-14)
			local f = Kit.floor(foot, 6)
			Kit.chunks(foot, 8, 0.7, f and f.Instance.Color or Color3.fromRGB(90, 86, 80), f and f.Instance:IsA("BasePart") and f.Instance.Material or Enum.Material.Concrete)
			Kit.flash(foot + Vector3.new(0, 2, 0), D and ICE or Color3.fromRGB(255, 200, 150), 2.4, 16, 0.3)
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
			if isDir(e.boss) then -- (the shutter's hydraulics let go)
				Kit.sound("VaultHiss", final.Position, 70, 8, 1.1, 0.8)
			end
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

-- ---------------------------------------------------------------- chain hook
local hooks = {} -- boss -> the hook being drawn (ring copy, chain links, mode)
local reel = nil -- our own body being reeled in: { conn, freed }

local function flat(v: Vector3): Vector3
	return v * Vector3.new(1, 0, 1)
end

-- his own key ring (the KeyRing group on his hip) or the stand-in's built Keyring: hidden locally while we draw a copy
local function hideRing(boss: Instance, hide: boolean)
	for _, name in { "KeyRing", "Keyring" } do
		local src = boss:FindFirstChild(name)
		if src then
			for _, d in src:GetDescendants() do
				if d:IsA("BasePart") then
					d.LocalTransparencyModifier = hide and 1 or 0
				end
			end
		end
	end
end

-- our copy of the ring: an invisible box with its parts welded on (his KeyRing group, else a built brass ring), and the
-- ring's centre in the box's space. Parented BEFORE it is moved (a WeldConstraint only carries its parts once it is in
-- the workspace: dawn-vfx).
local function makeRing(boss: Instance): (BasePart, Vector3)
	local src = boss:FindFirstChild("KeyRing")
	if src and src:IsA("BasePart") then
		local g = src:Clone()
		for _, d in g:GetDescendants() do
			if d:IsA("Motor6D") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.Massless = false, false, false, false, true
				d.LocalTransparencyModifier = 1
			end
		end
		g.Anchored, g.CanCollide, g.CanQuery, g.CanTouch, g.Transparency = true, false, false, false, 1
		g.Parent = Fx.folder
		local att = src:FindFirstChild("KeyRing")
		return g, att and att:IsA("Attachment") and att.Position or Vector3.zero
	end
	local box = Kit.part("RingBox", Vector3.new(2.4, 4, 0.6), CFrame.new())
	box.Transparency = 1
	local function add(size, cf, color, shape)
		local p = Instance.new("Part")
		p.Size, p.Color, p.Material = size, color, Enum.Material.Metal
		if shape then
			p.Shape = shape
		end
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
		p.LocalTransparencyModifier = 1
		p.Parent = box
		p.CFrame = box.CFrame * cf
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = box, p
		w.Parent = p
	end
	for i = 0, 13 do
		add(Vector3.new(0.45, 0.16, 0.18), CFrame.Angles(0, 0, i / 14 * math.pi * 2) * CFrame.new(0, 0.95, 0), BRASSC)
	end
	for i = 1, 4 do
		add(Vector3.new(0.1, 0.8, 0.08), CFrame.new((i - 2.5) * 0.3, -1.4, 0) * CFrame.Angles(0, 0, (i - 2.5) * 0.25), i % 2 == 0 and BRASSC or IRON)
	end
	return box, Vector3.zero
end

local function showParts(box: BasePart, on: boolean)
	for _, d in box:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = on and 0 or 1
		end
	end
end

-- the ring at `centre`, its clip pointing along `up` (to the chain), its plane holding `along` (the way it moves)
local function placeRing(h, centre: Vector3, up: Vector3, along: Vector3)
	local y = up.Magnitude > 1e-3 and up.Unit or Vector3.yAxis
	local x = along - y * along:Dot(y)
	if x.Magnitude < 1e-3 then
		x = y:Cross(Vector3.zAxis)
		x = x.Magnitude > 1e-3 and x or Vector3.xAxis
	end
	h.ring.CFrame = CFrame.fromMatrix(centre, x.Unit, y) * CFrame.new(-h.centre)
	return centre + y * (h.clipOff or 1.75) -- (where the chain meets its clip; the Director's coil is smaller)
end

-- the chain: links laid end to end from a to b, every other one turned a quarter (sag = studs it dips at the middle)
-- the Director's reactor cable instead: a few thick dark cylinders on the same sagging curve (no links), overlapping
local function drawCable(h, a: Vector3, b: Vector3, sag: number)
	local len = (b - a).Magnitude
	local n = math.clamp(math.ceil(len / 2.2), 1, 40)
	local prev = a
	for i = 1, math.max(n, #h.links) do
		local l = h.links[i]
		if i <= n then
			if not l then
				l = Kit.part("CableSeg", Vector3.new(1, 0.34, 0.34), CFrame.new(), CABLE, Enum.Material.Rubber)
				l.Shape = Enum.PartType.Cylinder
				h.links[i] = l
			end
			local s = i / n
			local p = a:Lerp(b, s) - Vector3.new(0, sag * 4 * s * (1 - s), 0)
			local seg = (p - prev).Magnitude
			if seg > 1e-3 then
				l.Size = Vector3.new(seg + 0.14, 0.34, 0.34)
				-- (a cylinder's axis is X: turned a quarter about Y it lies along the look)
				l.CFrame = CFrame.lookAt((prev + p) / 2, p) * CFrame.Angles(0, math.pi / 2, 0)
			end
			l.Transparency = 0
			prev = p
		elseif l then
			l.Transparency = 1
		end
	end
	h.shownLinks = n
end

local function drawChain(h, a: Vector3, b: Vector3, sag: number)
	if h.cable then
		drawCable(h, a, b, sag)
		return
	end
	local len = (b - a).Magnitude
	local n = math.clamp(math.floor(len / 0.62), 1, 110)
	local prev = a
	for i = 1, math.max(n, #h.links) do
		local l = h.links[i]
		if i <= n then
			if not l then
				l = Kit.part("ChainLink", Vector3.new(0.3, 0.12, 0.72), CFrame.new(), LINK, Enum.Material.Metal)
				l.Reflectance = 0.15
				h.links[i] = l
			end
			local s = i / n
			local p = a:Lerp(b, s) - Vector3.new(0, sag * 4 * s * (1 - s), 0)
			if (p - prev).Magnitude > 1e-3 then
				l.CFrame = CFrame.lookAt((prev + p) / 2, p) * CFrame.Angles(0, 0, i % 2 == 0 and math.pi / 2 or 0)
			end
			l.Transparency = 0
			prev = p
		elseif l then
			l.Transparency = 1
		end
	end
	h.shownLinks = n
end

local function fist(boss: Instance): Vector3?
	local hand = boss:FindFirstChild("LeftHand")
	return hand and hand.Position
end

-- the floor line: a dark strip, rust chain links laid down it lighting up away from him, a hook ring at the end;
-- follows his aim until he commits, then flashes hot and holds
local function hookLine(e, h)
	local boss = e.boss
	local D = h.cable
	local markCol, lockCol = D and CYANDIM or RUSTLINE, D and ICE or HOT
	local root = boss:FindFirstChild("HumanoidRootPart")
	local length, width, time, commit = e.length or 40, e.width or 3, e.time or 2.6, e.commit or 0.69
	local strip = Kit.part("HookLane", Vector3.new(width * 1.25, 0.04, length), CFrame.new(), D and Color3.fromRGB(4, 10, 16) or Color3.fromRGB(22, 10, 6))
	strip.Transparency = 1
	local n = math.max(4, math.floor(length / 1.6))
	local marks = {}
	for i = 1, n do
		-- links lying flat: one a long oval (two rails), the next a bar across it
		local long = i % 2 == 1
		local p = Kit.part("HookMark", long and Vector3.new(0.5, 0.05, 1.3) or Vector3.new(0.16, 0.05, 1.3), CFrame.new(), markCol, Enum.Material.Neon)
		p.Transparency = 1
		table.insert(marks, { p = p, i = i, long = long })
	end
	local endRing = Kit.part("HookEnd", Vector3.new(width * 1.6, 0.05, width * 1.6), CFrame.new())
	endRing.Transparency = 1
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.LightInfluence, gui.Brightness, gui.CanvasSize = Enum.NormalId.Top, 0, 2, Vector2.new(256, 256)
	gui.Parent = endRing
	local img = Instance.new("ImageLabel")
	img.Size, img.BackgroundTransparency, img.Image, img.ImageColor3 = UDim2.fromScale(1, 1), 1, TEX.ring, markCol
	img.ImageTransparency = 1
	img.Parent = gui
	local base = CFrame.lookAt(e.from, e.from + e.dir)
	local locked = false
	Kit.timeline(time + 0.3, function(_, t)
		if t < time * commit and root and root.Parent then
			local look = flat(root.CFrame.LookVector)
			if look.Magnitude > 0.1 then
				local g = Kit.floor(root.Position, 16)
				local at = g and g.Position or e.from
				base = CFrame.lookAt(at, at + look.Unit)
			end
		elseif not locked then
			locked = true
			for _, m in marks do
				m.p.Color = lockCol
			end
			img.ImageColor3 = lockCol
			local mid = (base * CFrame.new(0, 0.5, -length / 2)).Position
			Kit.flash(mid, D and REACTOR or HOT, 1.6, 16, 0.35)
			Kit.sound(D and "ArcZap" or "ChainClink", mid, 90, 12, 0.8)
		end
		local k = math.min(1, t / time)
		local fade = t > time and 1 - (t - time) / 0.3 or 1
		strip.CFrame = base * CFrame.new(0, 0.06, -2.5 - length / 2)
		strip.Transparency = 1 - 0.5 * math.min(1, t / 0.25) * fade
		for _, m in marks do
			local z = -2.5 - (m.i - 0.5) * length / n
			m.p.CFrame = base * CFrame.new(0, 0.09, z)
			local lit = math.clamp((k * 1.8 - m.i / n) * 5, 0, 1)
			local pulse = 0.5 + 0.5 * math.sin(t * (8 + 16 * k) - m.i * 0.6)
			m.p.Transparency = 1 - lit * (0.3 + 0.4 * pulse * k + (locked and 0.25 or 0)) * fade
		end
		local r = width * (1.6 - (locked and 0.35 or 0))
		endRing.Size = Vector3.new(r, 0.05, r)
		endRing.CFrame = base * CFrame.new(0, 0.1, -2.5 - length)
		img.Rotation = t * (40 + 160 * k)
		img.ImageTransparency = 1 - math.clamp(k * 1.4 - 0.3, 0, 1) * (0.55 + 0.35 * (locked and 1 or 0)) * fade
	end, function()
		strip:Destroy()
		endRing:Destroy()
		for _, m in marks do
			m.p:Destroy()
		end
	end)
end

local function endHook(boss)
	local h = hooks[boss]
	if h and h.stop then
		h.stop()
	end
end

local function cleanup(h)
	if hooks[h.boss] == h then
		hooks[h.boss] = nil
	end
	if h.ring and not h.loose then
		h.ring:Destroy()
	end
	for _, l in h.links do
		if not h.looseLinks or not h.looseLinks[l] then
			l:Destroy()
		end
	end
	for _, s in { h.rattle, h.drag } do
		if s then
			TweenService:Create(s, TweenInfo.new(0.25), { Volume = 0 }):Play()
			task.delay(0.3, s.Destroy, s)
		end
	end
	if h.stirHost then
		h.stirHost:Destroy()
	end
	if h.lamps then
		Room.release(h.lamps)
	end
	if h.boss.Parent then
		hideRing(h.boss, false)
	end
end

-- our own body reeled in to the spot in front of him (our client owns it): held for the catch, then hauled over the
-- floor with a hop in it, eased out on the landing
local function reelMe(e)
	local char = me().Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (root and hum) or typeof(e.to) ~= "Vector3" then
		return
	end
	if reel then
		reel.conn:Disconnect()
	end
	local start = root.Position
	local goal = e.to + Vector3.new(0, hum.HipHeight + root.Size.Y / 2, 0)
	local catch, yank = e.catch or 0.3, e.yank or 0.55
	local r = { freed = false }
	reel = r
	r.conn = RunService.PreSimulation:Connect(function()
		local t = workspace:GetServerTimeNow() - (e.at or 0)
		if r.freed or not root.Parent or hum.Health <= 0 then
			r.conn:Disconnect()
			return
		end
		local rot = root.CFrame.Rotation
		if t < catch then
			root.CFrame = CFrame.new(start) * rot
		elseif t < catch + yank then
			local k = (t - catch) / yank
			local s = 1 - (1 - k) * (1 - k)
			root.CFrame = CFrame.new(start:Lerp(goal, s) + Vector3.new(0, 1.8 * math.sin(math.pi * k), 0)) * rot
		else
			root.CFrame = CFrame.new(goal) * rot
			r.conn:Disconnect()
		end
		root.AssemblyLinearVelocity = Vector3.zero
	end)
end

-- small cyan sparks crawling along the Director's live cable while it is out (+ a throttled crackle)
local function crawl(h, t: number)
	if not h.cable or (h.shownLinks or 0) < 1 or t - (h.lastCrawl or 0) < 0.07 then
		return
	end
	h.lastCrawl = t
	local l = h.links[rng:NextInteger(1, h.shownLinks)]
	if l and l.Transparency < 1 and Kit.near(l.Position, 110) then
		zap(l.Position + rng:NextUnitVector() * 0.2, Vector3.new(0, 0.4, 0) + rng:NextUnitVector(), 1, rng:NextNumber() < 0.12)
		if t - (h.lastCrackle or 0) > 0.35 and rng:NextNumber() < 0.4 then
			h.lastCrackle = t
			Kit.sound("BoxZap", l.Position, 50, 6, 0.8)
		end
	end
end

local function update(h, t: number, dt: number)
	local boss = h.boss
	h.t = t
	if h.mode ~= "whirl" then
		crawl(h, t)
	end
	local root = boss.Parent and boss:FindFirstChild("HumanoidRootPart")
	local hand = fist(boss)
	if not (root and hand) then
		h.stop()
		return
	end
	local ta = t + h.lag -- (his clip's time)
	if h.mode == "whirl" then
		if ta < 0.45 then
			return
		end
		if not h.shown then
			h.shown = true
			showParts(h.ring, true)
			hideRing(boss, true)
		end
		local off = Pose.hookRing(ta, boss:GetAttribute("Roof")) or Vector3.new(0, -2.3, 0)
		local centre = hand + root.CFrame:VectorToWorldSpace(off)
		local along = centre - (h.lastC or centre)
		h.lastC = centre
		local clip = placeRing(h, centre, hand - centre, along.Magnitude > 1e-3 and along or root.CFrame.LookVector)
		drawChain(h, hand, clip, 0)
		local open = math.clamp((ta - 1.0) / 0.45, 0, 1)
		local k = math.clamp((ta - 1.0) / (Pose.HookRelease - 1.0), 0, 1)
		h.k = k
		if h.rattle then
			h.rattle.Volume = h.rattleVol * (0.25 + 0.75 * open)
			h.rattle.PlaybackSpeed = h.rattlePitch * (0.85 + 0.35 * k)
		end
		h.trail.Enabled = open > 0.3
		-- one deep whum each time it comes round the front
		local turn = math.floor((Pose.whirlAngle(ta) + math.pi / 2) / (2 * math.pi))
		if open > 0.5 and turn ~= h.turn then
			h.turn = turn
			Kit.sound("ChainWhum", centre, 110, 12, 0.85 + 0.25 * k, 0.6 + 0.4 * k)
		end
		if h.stir then
			h.stir.Rate = 26 * k
		end
		local near = Kit.felt(root.Position, 24)
		if near > 0 and k > 0 then
			local a = 0.22 * near * k ^ 1.6
			FirstPerson.kick((rng:NextNumber() - 0.5) * a, (rng:NextNumber() - 0.5) * a, (rng:NextNumber() - 0.5) * a)
		end
	elseif h.mode == "fly" then
		local e = h.e
		local ft = math.min(t - h.flyAt, e.time)
		local pos = Pose.hookAt(e, ft)
		if ft < e.time then
			local clip = placeRing(h, pos, hand - pos, e.dir)
			drawChain(h, hand, clip, math.min(1.2, (hand - pos).Magnitude * 0.03))
		else
			-- down at the end of the line: it lies flat on the floor, the chain slack back to his fist
			if not h.landed then
				h.landed = true
				local g = Kit.floor(pos, 10)
				h.rest = (g and g.Position or Vector3.new(pos.X, e.floor, pos.Z)) + Vector3.new(0, 0.15, 0)
				h.trail.Enabled = false
				if h.cable then
					zap(h.rest + Vector3.new(0, 0.3, 0), e.dir + Vector3.new(0, 0.6, 0), 8, true)
				else
					Kit.sparks(h.rest + Vector3.new(0, 0.3, 0), 6, e.dir + Vector3.new(0, 0.6, 0), 24, 0.6)
				end
				Fx.burst(puff, h.rest, Vector3.yAxis, 3)
				Kit.sound("HookLand", h.rest, 120, 12)
			end
			local clip = placeRing(h, h.rest, -e.dir, e.dir:Cross(Vector3.yAxis))
			drawChain(h, hand, clip, 1.5)
		end
	elseif h.mode == "hooked" then
		local char = h.victim and h.victim.Character
		local body = char and (char:FindFirstChild("UpperTorso") or char:FindFirstChild("HumanoidRootPart"))
		local ht = t - h.hookAt
		if not body then
			h.mode, h.hangUntil = "hang", t + 1
			return
		end
		local to = (hand - body.Position)
		local pos = body.Position + (to.Magnitude > 0.1 and to.Unit * 0.7 or Vector3.zero)
		local clip = placeRing(h, pos, to, to:Cross(Vector3.yAxis))
		drawChain(h, hand, clip, ht < h.catch and 0.4 or 0)
		-- the drag: dust under them and sparks off the links on the floor
		if ht > h.catch and ht < h.catch + h.yank and t - (h.lastDrag or 0) > 0.07 then
			h.lastDrag = t
			local g = Kit.floor(body.Position, 8)
			if g then
				Fx.burst(puff, g.Position, (to * Vector3.new(1, 0, 1) + Vector3.new(0, 0.6, 0)).Unit, 1)
				local sp = g.Position:Lerp(Vector3.new(hand.X, g.Position.Y, hand.Z), 0.3) + Vector3.new(0, 0.2, 0)
				if h.cable then
					zap(body.Position, Vector3.new(0, 0.5, 0), 2) -- (the current still running through them)
				else
					Kit.sparks(sp, 1, Vector3.new(0, 0.5, 0), 16, 0.6)
				end
			end
		end
		if ht > h.catch + h.yank then
			h.mode, h.hangUntil = "hang", h.hookAt + Pose.Length.Haul - 0.25
		end
	elseif h.mode == "hang" then
		local centre = hand + Vector3.new(0, -2.3, 0)
		local clip = placeRing(h, centre, hand - centre, root.CFrame.LookVector)
		drawChain(h, hand, clip, 0)
		if t > h.hangUntil then
			h.stop()
		end
	elseif h.mode == "recall" then
		local rt = t - h.recallAt
		local k = math.clamp(rt / h.recallTime, 0, 1)
		local s = k * k * (3 - 2 * k)
		local under = Vector3.new(hand.X, h.from.Y, hand.Z)
		local pos
		if k < 1 then
			pos = h.from:Lerp(under, s) + Vector3.new(0, 0.15 + 0.8 * math.max(0, s - 0.7) / 0.3 * 2.3, 0)
			if t - (h.lastDrag or 0) > 0.06 and Kit.near(pos, 100) then
				h.lastDrag = t
				if h.cable then
					zap(pos + Vector3.new(0, 0.2, 0), Vector3.new(0, 0.6, 0) + (under - h.from).Unit, 1)
				else
					Kit.sparks(pos + Vector3.new(0, 0.2, 0), 1, Vector3.new(0, 0.6, 0) + (under - h.from).Unit, 18, 0.5)
				end
			end
			local clip = placeRing(h, pos, hand - pos, (under - h.from))
			drawChain(h, hand, clip, 0.6 * (1 - s))
		else
			pos = hand + Vector3.new(0, -2.3, 0)
			local clip = placeRing(h, pos, hand - pos, root.CFrame.LookVector)
			drawChain(h, hand, clip, 0)
			if h.drag then
				h.drag:Destroy()
				h.drag = nil
			end
			if rt > h.recallTime + 0.3 then
				h.stop()
			end
		end
	end
end

function Warden.HookWarn(e)
	local boss = e.boss
	local root = typeof(boss) == "Instance" and boss:FindFirstChild("HumanoidRootPart")
	if not root or typeof(e.from) ~= "Vector3" or typeof(e.dir) ~= "Vector3" then
		return
	end
	endHook(boss)
	local h = { boss = boss, links = {}, mode = "whirl", t = 0,
		lag = math.clamp(workspace:GetServerTimeNow() - (boss:GetAttribute("AnimAt") or workspace:GetServerTimeNow()), 0, 0.5) }
	local D = isDir(boss)
	if D then
		-- the Director whirls his coiled reactor cable + clamp (his KeyRing group: coil r ~0.85, the cable meets its top)
		h.cable, h.clipOff = true, 0.95
	end
	hooks[boss] = h
	hookLine(e, h)
	h.ring, h.centre = makeRing(boss)
	-- the ribbon off the whirling ring (reads its circle at speed)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = h.centre + Vector3.new(-0.9, 0, 0), h.centre + Vector3.new(0.9, 0, 0)
	a0.Parent, a1.Parent = h.ring, h.ring
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Color = D and ColorSequence.new(Color3.fromRGB(150, 225, 245), Color3.fromRGB(30, 90, 130))
		or ColorSequence.new(Color3.fromRGB(214, 190, 140), Color3.fromRGB(120, 104, 80))
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	tr.Lifetime, tr.LightInfluence, tr.LightEmission = 0.18, D and 0.2 or 0.6, D and 0.5 or 0.15
	tr.Enabled = false
	tr.Parent = h.ring
	h.trail = tr
	-- sound: the keys jangle as he takes them off his hip; the chain's rattle (rising with the spin)
	local hip = boss:FindFirstChild("KeyRing") or boss:FindFirstChild("LowerTorso") or root
	-- (the Director: the cable's live buzz instead of the chain's rattle, rising with the spin the same way)
	task.delay(math.max(0, 0.35 - h.lag), Kit.sound, D and "ArcZap" or "WardenKeysRaise", hip, 120, 10)
	local rattle = Sfx.loop(D and "ElecBuzz" or "ChainRattle", h.ring)
	if rattle then
		rattle.RollOffMinDistance, rattle.RollOffMaxDistance = 10, 110
		h.rattle, h.rattleVol, h.rattlePitch = rattle, rattle.Volume, rattle.PlaybackSpeed
		rattle.Volume = 0
	end
	-- dust stirred off the floor round his feet; the lamps round him sink and warm as it winds up
	local g = Kit.floor(root.Position, 16)
	if g then
		h.stirHost = Kit.host(CFrame.new(g.Position + Vector3.new(0, 0.3, 0)), nil, Vector3.new(9, 0.2, 9))
		h.stir = stir:Clone()
		h.stir.Parent = h.stirHost
		h.stir.Enabled = true
	end
	h.lamps = Room.grab(root.Position, 42)
	Room.drive(h.lamps, function(s)
		local k = (h.k or 0) ^ 1.5
		if h.mode ~= "whirl" then
			k = math.max(0, (h.k or 0) - (h.t - (h.flyAt or h.t)) * 2)
		end
		s.light.Brightness = s.base * (1 - 0.35 * k)
		s.light.Color = s.color:Lerp(D and REACTOR or AMBER, (D and 0.8 or 0.45) * k)
	end)
	h.stop = Kit.timeline(30, function(_, t, dt)
		update(h, t, dt)
	end, function()
		cleanup(h)
	end)
end

function Warden.Hook(e)
	local h = hooks[e.boss]
	if not h or typeof(e.from) ~= "Vector3" or typeof(e.dir) ~= "Vector3" then
		return
	end
	h.mode, h.e = "fly", e
	h.flyAt = h.t - math.clamp(workspace:GetServerTimeNow() - (e.at or workspace:GetServerTimeNow()), 0, 0.5)
	h.trail.Enabled = true
	local hand = fist(e.boss)
	if h.cable then -- (the cable pays out hissing and crackling)
		Kit.sound("ChainWhum", hand or e.from, 140, 14, 1.1)
		Kit.sound("ElecZap", hand or e.from, 120, 12, 1.1, 0.6)
		if hand then
			zap(hand, e.dir + Vector3.new(0, 0.4, 0), 6, true)
		end
	else
		Kit.sound("ChainThrow", hand or e.from, 140, 14)
	end
	local root = e.boss:FindFirstChild("HumanoidRootPart")
	if root then
		local k = Kit.felt(root.Position, 30)
		if k > 0 then
			FirstPerson.kick(-2 * k, 0, (rng:NextNumber() - 0.5) * 3 * k)
		end
		local f = Kit.floor(root.Position, 16)
		if f then
			Fx.burst(puff, f.Position + e.dir * 3, (e.dir + Vector3.new(0, 0.4, 0)).Unit, 4)
		end
	end
	if h.stir then
		h.stir.Enabled = false
	end
end

function Warden.Hooked(e)
	local h = hooks[e.boss]
	if not h then
		return
	end
	h.mode, h.victim = "hooked", e.player
	h.hookAt = h.t - math.clamp(workspace:GetServerTimeNow() - (e.at or workspace:GetServerTimeNow()), 0, 0.5)
	h.catch, h.yank = e.catch or 0.3, e.yank or 0.55
	h.trail.Enabled = false
	local char = typeof(e.player) == "Instance" and e.player.Character
	local body = char and (char:FindFirstChild("UpperTorso") or char:FindFirstChild("HumanoidRootPart"))
	if body then
		local at = body.Position
		local back = -(typeof(e.dir) == "Vector3" and e.dir or Vector3.zero) + Vector3.new(0, 0.5, 0)
		if h.cable then -- the clamp bites and the current jolts through them (looks only: the damage is the server's)
			zap(at, back, 12, true)
			Kit.flash(at, REACTOR, 2, 12, 0.3)
			Kit.sound("HookHit", at, 140, 12, 1.1, 0.8)
			Kit.sound("ElecZap", at, 120, 12)
			Kit.timeline(0.4, function(_, t)
				if t > 0.1 and t < 0.35 and rng:NextNumber() < 0.5 and body.Parent then
					zap(body.Position + rng:NextUnitVector() * 0.8, rng:NextUnitVector(), 1)
				end
			end)
		else
			Fx.burst(flare, at, Vector3.yAxis, 1)
			Kit.sparks(at, 6, back, 26, 0.8)
			Kit.flash(at, AMBER, 1.8, 12, 0.3)
			Kit.sound("HookHit", at, 140, 12)
			Kit.sound("HookThud", at, 100, 10)
		end
	end
	local hand = fist(e.boss)
	task.delay(math.max(0, h.catch - 0.12), Kit.sound, "ChainWinch", hand and e.boss:FindFirstChild("LeftHand") or body, 120, 12)
	if e.player == me() then
		reelMe(e)
		-- jerked toward him: the view snaps round + red edges + the hit grade
		FirstPerson.kick(-6, (rng:NextNumber() - 0.5) * 10, (rng:NextNumber() < 0.5 and -1 or 1) * 8)
		Kit.fov(-6, 0.9, 0.35)
		if h.cable then
			-- the jolt: a cold flash grade + a short buzzing shake (<= 0.7 deg)
			Kit.grade(0.8, Color3.fromRGB(190, 232, 255), 0.25, -0.3, 2, 0.08)
			Kit.timeline(0.35, function(u)
				local a = 0.7 * (1 - u)
				FirstPerson.kick((rng:NextNumber() - 0.5) * a, (rng:NextNumber() - 0.5) * a, (rng:NextNumber() - 0.5) * a)
			end)
		else
			Kit.grade(1.1, Color3.fromRGB(255, 150, 140), 0.2, -0.25, 3, 0.03)
		end
	end
end

function Warden.Recall(e)
	local h = hooks[e.boss]
	if not h or typeof(e.from) ~= "Vector3" then
		return
	end
	local g = Kit.floor(e.from, 12)
	h.mode, h.from = "recall", g and g.Position or Vector3.new(e.from.X, e.floor or e.from.Y, e.from.Z)
	h.recallAt, h.recallTime = h.t, e.time or 0.7
	h.trail.Enabled = false
	h.drag = Kit.sound(h.cable and "GateTrack" or "ChainDrag", h.ring, 110, 10, h.cable and 1.3 or nil, h.cable and 0.5 or nil)
end

-- the chain parts: a spark burst where it broke, its links flung loose, the ring dropped; he reels (the opening glow)
function Warden.Snap(e)
	local h = hooks[e.boss]
	local at = typeof(e.pos) == "Vector3" and e.pos or nil
	if e.freed == me() and reel then
		reel.freed = true
	end
	local D = isDir(e.boss)
	if at and D then
		-- the cable parts: a spark shower out of both cut ends, a cold flash, the crack of the short
		zap(at, Vector3.new(0, 0.6, 0), 22, true)
		zap(at, Vector3.new(0, -0.3, 0), 10)
		Kit.flash(at, ICE, 2.8, 16, 0.4)
		Kit.sound("PowerSparks", at, 160, 14)
		Kit.sound("ElecZap", at, 140, 14, 0.9)
	elseif at then
		Fx.burst(flare, at, Vector3.yAxis, 2)
		Kit.sparks(at, 12, Vector3.new(0, 0.6, 0), 30, 1)
		Kit.flash(at, WHITEHOT, 2.8, 16, 0.4)
		Kit.sound("ChainSnap", at, 160, 14)
		Kit.sound("ChainClink", at, 120, 12, 0.7)
	end
	if h then
		h.looseLinks = {}
		local hand = fist(e.boss)
		local n = 0
		for _, l in h.links do
			if l.Transparency < 1 and at and (l.Position - at).Magnitude < 7 and n < 16 then
				n += 1
				h.looseLinks[l] = true
				l.Anchored = false
				l.CanCollide = true
				l.CollisionGroup = "Gibs"
				l.AssemblyLinearVelocity = (l.Position - at).Unit * rng:NextNumber(8, 18) + Vector3.new(0, rng:NextNumber(6, 14), 0)
				l.AssemblyAngularVelocity = rng:NextUnitVector() * 12
				task.delay(rng:NextNumber(2, 3), function()
					TweenService:Create(l, TweenInfo.new(0.5), { Transparency = 1 }):Play()
					task.delay(0.6, l.Destroy, l)
				end)
			end
		end
		-- the ring drops where it was and clatters (a loose local copy)
		local ring = h.ring
		h.loose = true
		ring.Anchored, ring.CanCollide = false, true
		ring.CollisionGroup = "Gibs"
		local away = hand and flat(ring.Position - hand) or Vector3.zero
		ring.AssemblyLinearVelocity = (away.Magnitude > 0.1 and away.Unit * 10 or Vector3.zero) + Vector3.new(0, 6, 0)
		ring.AssemblyAngularVelocity = rng:NextUnitVector() * 6
		task.delay(0.5, Kit.sound, "HookLand", ring, 100, 10, 1.1, 0.8)
		task.delay(2.6, function()
			for _, d in ring:GetDescendants() do
				if d:IsA("BasePart") then
					TweenService:Create(d, TweenInfo.new(0.5), { Transparency = 1 }):Play()
				end
			end
			task.delay(0.6, ring.Destroy, ring)
		end)
		h.stop()
	end
	-- the opening: a slow red pulse on him while he is open (Brittle)
	local boss = e.boss
	if typeof(boss) == "Instance" and boss.Parent then
		local hl = Instance.new("Highlight")
		hl.Adornee = boss
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		-- (the Director's opening pulses cold cyan: his theme is never red)
		hl.FillColor, hl.OutlineColor = D and REACTOR or Color3.fromRGB(255, 70, 50), D and ICE or Color3.fromRGB(255, 150, 110)
		hl.FillTransparency, hl.OutlineTransparency = 1, 1
		hl.Parent = Fx.highlights
		local time = e.opening or 3
		Kit.timeline(time, function(u, t)
			local pulse = 0.5 + 0.5 * math.sin(t * 7)
			local fade = math.min(1, t / 0.15) * (u > 0.8 and (1 - u) / 0.2 or 1)
			hl.FillTransparency = 1 - (0.12 + 0.12 * pulse) * fade
			hl.OutlineTransparency = 1 - (0.35 + 0.35 * pulse) * fade
		end, function()
			hl:Destroy()
		end)
		local head = boss:FindFirstChild("Head")
		if head then
			Kit.sound("WardenRoar", head, 200, 18, 1.25, 0.45) -- (a pained bark, higher and shorter)
		end
	end
end

-- a shot on the chain: sparks + a clink where it struck (Health counts down on the Shootable)
local function watchChain(m: Instance)
	if not m:IsA("Model") or m.Name ~= "WardenChain" then
		return
	end
	local last = m:GetAttribute("Health")
	m:GetAttributeChangedSignal("Health"):Connect(function()
		local hp = m:GetAttribute("Health") or 0
		local at = m:GetAttribute("HitAt")
		if type(last) == "number" and hp < last and typeof(at) == "Vector3" and Kit.near(at, 140) and hp > 0 then
			Kit.sparks(at, 5, Vector3.new(0, 0.7, 0), 22, 0.9)
			Fx.burst(flare, at, Vector3.yAxis, 1)
			Kit.sound("ChainClink", at, 120, 12, 0.95 + 0.15 * hp)
		end
		last = hp
	end)
end

-- ---------------------------------------------------------------- shockwave (Boss/WardenQuake: charge, lines, slam, cracks)
Warden.QuakeWarn = Quake.warn
Warden.Quake = Quake.slam

function Warden.QuakeHit(e)
	local D = isDir(e.boss)
	if e.player == me() then
		push(e)
		Kit.grade(0.9, D and Color3.fromRGB(180, 228, 255) or Color3.fromRGB(255, 170, 130), 0.2, -0.2, 3, 0.04)
	end
	local char = typeof(e.player) == "Instance" and e.player.Character
	local r = char and char:FindFirstChild("HumanoidRootPart")
	if r and D then
		-- (no flare card at YOUR own feet: the camera sat inside it and a third of the screen went white-cyan, review
		-- 2026-12-19; teammates still see it on you)
		zap(r.Position - Vector3.new(0, 2, 0), Vector3.yAxis, 8, e.player ~= me())
	elseif r then
		Kit.sparks(r.Position - Vector3.new(0, 2, 0), 5, Vector3.yAxis, 24, 0.7)
	end
end

-- burnt insulation smoking off the Director's ripped cable ends (dark, lit by the room)
local burnt = Kit.emitter({
	Texture = TEX.wisps,
	Color = ColorSequence.new(Color3.fromRGB(70, 74, 80), Color3.fromRGB(40, 42, 46)),
	LightInfluence = 0.9, LightEmission = 0,
	Size = Kit.seq(0, 0.5, 1, 2.6),
	Transparency = Kit.seq(0, 0.5, 1, 1),
	Lifetime = NumberRange.new(1.2, 1.8),
	Speed = NumberRange.new(1.5, 3),
	SpreadAngle = Vector2.new(25, 25),
	Acceleration = Vector3.new(0, 2, 0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-30, 30),
	Rate = 0,
}, "4x4")

local function att(b: Instance, part: string, name: string): Attachment?
	local p = b:FindFirstChild(part)
	local a = p and p:FindFirstChild(name)
	return a and a:IsA("Attachment") and a or nil
end

-- THE DIRECTOR's phase beats. 2: the crown crackles. 3 = the CABLE RIP (Services/Lab cuts the lab power on it):
--   anticipation 0-0.4 the crown + the coupling crackle harder and harder (arcs, a rising buzz),
--   climax 0.4 a shower of sparks + flash off the coupling (KeyTip) and the crown (CrownTop), a short + the power-down
--     sparks, the lamps round him stutter, a camera jolt near,
--   release 0.4-1.6 sparks keep pouring off both, thinning; linger ~3 s burnt insulation smoking off them.
-- Lights: 2 flashes (tip + crown), the room lamps are only stuttered (Room.flicker restores them).
local function directorPhase(b: Instance, root: BasePart, phase: number)
	local tip, crown = att(b, "KeyClub", "KeyTip"), att(b, "UpperTorso", "CrownTop")
	local function at(a: Attachment?): Vector3
		return a and a.Parent and a.WorldPosition or root.Position + Vector3.new(0, 5, 0)
	end
	if not Kit.near(root.Position, 200) then
		return
	end
	local rip = phase >= 3
	local RIP = 0.4
	local fired = false
	Kit.sound("ArcZap", at(crown), 120, 12, 0.85)
	local smoke
	Kit.timeline(rip and 3.2 or 0.9, function(u, t)
		if t < RIP then -- the build: crackles faster as the roar comes
			if rng:NextNumber() < 0.25 + 0.6 * t / RIP then
				zap(at(crown) + rng:NextUnitVector() * 0.5, rng:NextUnitVector() + Vector3.yAxis, 1)
				if rip then
					zap(at(tip), rng:NextUnitVector(), 1)
				end
			end
		elseif not fired then
			fired = true
			if not rip then
				zap(at(crown), Vector3.yAxis, 10, true)
				Kit.sound("ElecZap", at(crown), 120, 12, 1.1, 0.7)
				return
			end
			zap(at(tip), Vector3.new(0, 0.5, 0), 26, true)
			zap(at(tip), Vector3.new(0, -0.5, 0), 12)
			zap(at(crown), Vector3.yAxis, 20, true)
			Kit.flash(at(tip), REACTOR, 3.2, 16, 0.5)
			Kit.flash(at(crown), ICE, 2.6, 14, 0.4)
			Kit.sound("PowerSparks", at(tip), 180, 16)
			Kit.sound("ElecZap", at(crown), 200, 18, 0.8)
			task.delay(0.12, Kit.sound, "TowerZap", at(tip), 160, 16, 0.7, 0.7)
			Room.flicker(root.Position, 50, 1.6, 0.95)
			local f = Kit.floor(root.Position, 14)
			if f then
				Kit.floorRing(f.Position, 1.5, 18, 0.5, REACTOR, 0.6, 2.5)
			end
			local k = Kit.felt(root.Position, 45)
			if k > 0 then
				FirstPerson.kick(-4 * k, (rng:NextNumber() - 0.5) * 5 * k, (rng:NextNumber() - 0.5) * 6 * k)
				if k > 0.5 then
					Kit.grade(0.3, Color3.fromRGB(200, 240, 255), 0.15, 0, 0, 0.1 * k)
				end
			end
			smoke = Kit.host(CFrame.new(at(tip)), 5)
			local sm = burnt:Clone()
			sm.Parent, sm.Enabled, sm.Rate = smoke, true, 10
		elseif rip then -- the shower thins out; smoke curls off the coupling
			local left = 1 - (t - RIP) / (3.2 - RIP)
			if rng:NextNumber() < 0.7 * left * left then
				zap(at(tip), Vector3.new(0, -0.3, 0) + rng:NextUnitVector() * 0.5, 1)
			end
			if rng:NextNumber() < 0.35 * left * left then
				zap(at(crown), rng:NextUnitVector() + Vector3.yAxis, 1)
			end
			if smoke and smoke.Parent then
				smoke.CFrame = CFrame.new(at(tip))
				local sm = smoke:FindFirstChildOfClass("ParticleEmitter")
				if sm then
					sm.Rate = 10 * left
				end
			end
		end
	end, function()
		if smoke and smoke.Parent then
			local sm = smoke:FindFirstChildOfClass("ParticleEmitter")
			if sm then
				sm.Enabled = false
			end
		end
	end)
end

-- his phase roar: the bar chip changes (Bars reads PhaseName); his roar, a dust ring off the floor, grit off the ceiling
function Warden.Phase(e)
	local b = e.boss
	local root = typeof(b) == "Instance" and b:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	if isDir(b) then
		directorPhase(b, root, type(e.phase) == "number" and e.phase or 2)
	end
	local head = b:FindFirstChild("Head") or root
	task.delay(0.35, Kit.sound, "WardenRoar", head, 320, 24, 0.9)
	local f = Kit.floor(root.Position, 14)
	if f then
		task.delay(0.4, function()
			Kit.floorRing(f.Position, 2, 26, 0.8, Color3.fromRGB(150, 138, 120), 0.7, 0)
			local h = Kit.host(CFrame.new(f.Position + Vector3.new(0, 0.4, 0)), 3)
			local d = dust:Clone()
			d.Parent = h
			d:Emit(12)
		end)
	end
	local k = Kit.felt(root.Position, 60)
	if k > 0 then
		task.delay(0.4, function()
			FirstPerson.kick(-5 * k, (rng:NextNumber() - 0.5) * 6 * k, (rng:NextNumber() - 0.5) * 6 * k)
			Kit.fov(3 * k, 0.8)
		end)
	end
	local ceil = Kit.ceiling(root.Position, 30)
	if ceil then
		local host = Kit.host(CFrame.new(ceil.Position - Vector3.new(0, 0.4, 0)), 3, Vector3.new(14, 0.2, 14))
		local g1 = grit:Clone()
		g1.Parent = host
		g1.Enabled = true
		task.delay(1.2, function()
			g1.Enabled = false
		end)
		Kit.sound("CeilingGrit", ceil.Position, 90, 10)
	end
end

local function drop(model: Instance)
	local h = hooks[model]
	if h and h.stop then
		h.stop()
	end
	Quake.drop(model)
	if reel then
		reel.freed = true
		reel = nil
	end
end

function Warden.untrack(model: Model)
	drop(model)
end

function Warden.dead(e)
	if typeof(e.boss) == "Instance" then
		drop(e.boss)
	end
end

function Warden.start()
	local props = workspace:FindFirstChild("BossProps")
	local function watch(f: Instance)
		f.ChildAdded:Connect(watchChain)
	end
	if props then
		watch(props)
	end
	workspace.ChildAdded:Connect(function(c)
		if c.Name == "BossProps" then
			watch(c)
		end
	end)
end

return Warden
