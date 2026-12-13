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
-- SHOCKWAVE anticipation (WindUp 2.4 s): the club heats from the grip to the bit (a hot shell, embers, a light at the
--             tip rising), his strained growl + a deep grind; three CRACK LINES fan out on the floor toward you (dark
--             strips, a molten seam filling outward), the lamps near him sink warm; they lock 0.8 s before the slam.
--           climax (slam): white-hot flash, a shock ring, chunks, cracks, a deep boom + clank, camera kick + FOV.
--           release (~2 s): a crack runs out along each line (glowing seams left behind, chunks, sparks, keys flung,
--             dust, a rolling crack sound + a light riding each front).
--           linger: the seams cool and fade, dust settles.
-- COAT OFF (phase 3 beat): the coat torn away (the model's Coat layer flies), fibres, steam, a shock ring, roar.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Fx = require(script.Parent.Parent.FX.Fx)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Kit = require(script.Parent.Kit)
local Room = require(script.Parent.Room)
local Impacts = require(script.Parent.Impacts)
local Pose = require(ReplicatedStorage.Shared.Modules.BossPose)
local Sfx = require(script.Parent.Parent.FX.Sfx)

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
-- embers off the heating club
local embers = Kit.emitter({
	Texture = TEX.needle,
	Color = ColorSequence.new(WHITEHOT, MOLTEN),
	LightEmission = 1, LightInfluence = 0,
	Size = NumberSequence.new(0.09, 0.02),
	Squash = NumberSequence.new(-0.6),
	Orientation = Enum.ParticleOrientation.VelocityParallel,
	Rotation = NumberRange.new(90),
	Lifetime = NumberRange.new(0.4, 0.8),
	Speed = NumberRange.new(2, 5),
	SpreadAngle = Vector2.new(60, 60),
	Acceleration = Vector3.new(0, 6, 0),
	Drag = 1.5,
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
	Rate = 0,
})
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
	return centre + y * 1.75 -- (where the chain meets its clip)
end

-- the chain: links laid end to end from a to b, every other one turned a quarter (sag = studs it dips at the middle)
local function drawChain(h, a: Vector3, b: Vector3, sag: number)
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
	local root = boss:FindFirstChild("HumanoidRootPart")
	local length, width, time, commit = e.length or 40, e.width or 3, e.time or 2.6, e.commit or 0.69
	local strip = Kit.part("HookLane", Vector3.new(width * 1.25, 0.04, length), CFrame.new(), Color3.fromRGB(22, 10, 6))
	strip.Transparency = 1
	local n = math.max(4, math.floor(length / 1.6))
	local marks = {}
	for i = 1, n do
		-- links lying flat: one a long oval (two rails), the next a bar across it
		local long = i % 2 == 1
		local p = Kit.part("HookMark", long and Vector3.new(0.5, 0.05, 1.3) or Vector3.new(0.16, 0.05, 1.3), CFrame.new(), RUSTLINE, Enum.Material.Neon)
		p.Transparency = 1
		table.insert(marks, { p = p, i = i, long = long })
	end
	local endRing = Kit.part("HookEnd", Vector3.new(width * 1.6, 0.05, width * 1.6), CFrame.new())
	endRing.Transparency = 1
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.LightInfluence, gui.Brightness, gui.CanvasSize = Enum.NormalId.Top, 0, 2, Vector2.new(256, 256)
	gui.Parent = endRing
	local img = Instance.new("ImageLabel")
	img.Size, img.BackgroundTransparency, img.Image, img.ImageColor3 = UDim2.fromScale(1, 1), 1, TEX.ring, RUSTLINE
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
				m.p.Color = HOT
			end
			img.ImageColor3 = HOT
			local mid = (base * CFrame.new(0, 0.5, -length / 2)).Position
			Kit.flash(mid, HOT, 1.6, 16, 0.35)
			Kit.sound("ChainClink", mid, 90, 12, 0.8)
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

local function update(h, t: number, dt: number)
	local boss = h.boss
	h.t = t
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
		local off = Pose.hookRing(ta) or Vector3.new(0, -2.3, 0)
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
				Kit.sparks(h.rest + Vector3.new(0, 0.3, 0), 6, e.dir + Vector3.new(0, 0.6, 0), 24, 0.6)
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
				Kit.sparks(g.Position:Lerp(Vector3.new(hand.X, g.Position.Y, hand.Z), 0.3) + Vector3.new(0, 0.2, 0), 1, Vector3.new(0, 0.5, 0), 16, 0.6)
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
				Kit.sparks(pos + Vector3.new(0, 0.2, 0), 1, Vector3.new(0, 0.6, 0) + (under - h.from).Unit, 18, 0.5)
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
	hooks[boss] = h
	hookLine(e, h)
	h.ring, h.centre = makeRing(boss)
	-- the ribbon off the whirling ring (reads its circle at speed)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = h.centre + Vector3.new(-0.9, 0, 0), h.centre + Vector3.new(0.9, 0, 0)
	a0.Parent, a1.Parent = h.ring, h.ring
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Color = ColorSequence.new(Color3.fromRGB(214, 190, 140), Color3.fromRGB(120, 104, 80))
	tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	tr.Lifetime, tr.LightInfluence, tr.LightEmission = 0.18, 0.6, 0.15
	tr.Enabled = false
	tr.Parent = h.ring
	h.trail = tr
	-- sound: the keys jangle as he takes them off his hip; the chain's rattle (rising with the spin)
	local hip = boss:FindFirstChild("KeyRing") or boss:FindFirstChild("LowerTorso") or root
	task.delay(math.max(0, 0.35 - h.lag), Kit.sound, "WardenKeysRaise", hip, 120, 10)
	local rattle = Sfx.loop("ChainRattle", h.ring)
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
		s.light.Color = s.color:Lerp(AMBER, 0.45 * k)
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
	Kit.sound("ChainThrow", hand or e.from, 140, 14)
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
		Fx.burst(flare, at, Vector3.yAxis, 1)
		Kit.sparks(at, 6, -(typeof(e.dir) == "Vector3" and e.dir or Vector3.zero) + Vector3.new(0, 0.5, 0), 26, 0.8)
		Kit.flash(at, AMBER, 1.8, 12, 0.3)
		Kit.sound("HookHit", at, 140, 12)
		Kit.sound("HookThud", at, 100, 10)
	end
	local hand = fist(e.boss)
	task.delay(math.max(0, h.catch - 0.12), Kit.sound, "ChainWinch", hand and e.boss:FindFirstChild("LeftHand") or body, 120, 12)
	if e.player == me() then
		reelMe(e)
		-- jerked toward him: the view snaps round + red edges + the hit grade
		FirstPerson.kick(-6, (rng:NextNumber() - 0.5) * 10, (rng:NextNumber() < 0.5 and -1 or 1) * 8)
		Kit.fov(-6, 0.9, 0.35)
		Kit.grade(1.1, Color3.fromRGB(255, 150, 140), 0.2, -0.25, 3, 0.03)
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
	h.drag = Kit.sound("ChainDrag", h.ring, 110, 10)
end

-- the chain parts: a spark burst where it broke, its links flung loose, the ring dropped; he reels (the opening glow)
function Warden.Snap(e)
	local h = hooks[e.boss]
	local at = typeof(e.pos) == "Vector3" and e.pos or nil
	if e.freed == me() and reel then
		reel.freed = true
	end
	if at then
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
		hl.FillColor, hl.OutlineColor = Color3.fromRGB(255, 70, 50), Color3.fromRGB(255, 150, 110)
		hl.FillTransparency, hl.OutlineTransparency = 1, 1
		hl.Parent = Fx.folder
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

-- ---------------------------------------------------------------- shockwave
local quakes = {} -- boss -> the wind-up being drawn

-- the club heats from the grip out to the bit: a hot shell over its parts (a Highlight), embers, a light at the tip
local function heatClub(boss: Instance, time: number, slamAt: number)
	local club = boss:FindFirstChild("KeyClub")
	local tipAtt = club and club:FindFirstChild("KeyTip", true)
	local hand = boss:FindFirstChild("RightHand")
	local anchor = (tipAtt and tipAtt:IsA("Attachment")) and tipAtt or nil
	local host = anchor == nil and hand or nil
	local hl
	if club then
		hl = Instance.new("Highlight")
		hl.Adornee = club
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.FillColor, hl.OutlineColor = MOLTEN, WHITEHOT
		hl.FillTransparency, hl.OutlineTransparency = 1, 1
		hl.Parent = Fx.folder
	end
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Shadows = MOLTEN, 0, 8, false
	light.Parent = anchor or host
	local em = embers:Clone()
	em.Parent = club or hand
	em.Enabled = club ~= nil or hand ~= nil
	local strain = boss:FindFirstChild("Head") and Kit.sound("QuakeStrain", boss:FindFirstChild("Head"), 140, 14) or nil
	local stop = Kit.timeline(time + 0.9, function(_, t)
		-- rises with the lift (1.0-1.35), holds hot at the top, flares on the drive, cools after the slam
		local k = math.clamp((t - 0.6) / (slamAt - 0.6), 0, 1)
		k = k * k
		local after = t > slamAt and math.max(0, 1 - (t - slamAt) / 0.8) or 1
		local flick = 0.9 + 0.1 * math.sin(t * 31) * math.sin(t * 17)
		if hl then
			hl.FillTransparency = 1 - 0.55 * k * after * flick
			hl.OutlineTransparency = 1 - 0.75 * k * after
		end
		light.Brightness = 2.6 * k * after * flick
		light.Range = 6 + 6 * k
		em.Rate = 40 * k * after
	end, function()
		if hl then
			hl:Destroy()
		end
		light:Destroy()
		em.Enabled = false
		task.delay(1, em.Destroy, em)
	end)
	return stop, strain
end

-- the three crack lines on the floor: dark strips (cracked ground), a molten seam filling out from the impact spot,
-- following his aim until he commits, then a hot pulse + hold until the slam
local function quakeLines(e, q)
	local boss = e.boss
	local root = boss:FindFirstChild("HumanoidRootPart")
	local n, fan, reach, length, width = e.lines or 3, e.fan or 20, e.reach or 7.2, e.length or 50, e.width or 3.2
	local time, commit = e.time or 2.4, e.commit or 0.67
	local strips, seams = {}, {}
	for i = 1, n do
		local s = Kit.part("QuakeLane", Vector3.new(width * 1.1, 0.04, length), CFrame.new(), Color3.fromRGB(16, 8, 4))
		s.Transparency = 1
		local m = Kit.part("QuakeSeam", Vector3.new(0.22, 0.05, length), CFrame.new(), MOLTEN, Enum.Material.Neon)
		m.Transparency = 1
		strips[i], seams[i] = s, m
	end
	local pad = Kit.part("QuakeMark", Vector3.new(7, 0.05, 7), CFrame.new())
	pad.Transparency = 1
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.LightInfluence, gui.Brightness, gui.CanvasSize = Enum.NormalId.Top, 0, 2, Vector2.new(256, 256)
	gui.Parent = pad
	local img = Instance.new("ImageLabel")
	img.Size, img.BackgroundTransparency, img.Image, img.ImageColor3 = UDim2.fromScale(1, 1), 1, TEX.ring, MOLTEN
	img.ImageTransparency = 1
	img.Parent = gui
	local origin, dir
	local locked = false
	q.stopLines = Kit.timeline(time + 0.5, function(_, t)
		if (t < time * commit or not origin) and root and root.Parent then
			local look = flat(root.CFrame.LookVector)
			if look.Magnitude > 0.1 then
				dir = look.Unit
				local g = Kit.floor(root.Position, 16)
				local feet = g and g.Position or Vector3.new(root.Position.X, e.floor or root.Position.Y, root.Position.Z)
				origin = feet + dir * reach
			end
		elseif not locked and origin then
			locked = true
			for _, m in seams do
				m.Color = WHITEHOT
			end
			Kit.flash(origin + Vector3.new(0, 1, 0), MOLTEN, 1.6, 16, 0.35)
			Kit.sound("ChainClink", origin, 100, 12, 0.6, 0.8)
		end
		if not origin then
			return
		end
		q.origin, q.dir = origin, dir
		local k = math.min(1, t / time)
		local fade = t > time and math.max(0, 1 - (t - time) / 0.5) or 1
		for i = 1, n do
			local a = math.rad((i - (n + 1) / 2) * fan)
			local d = CFrame.Angles(0, a, 0) * dir
			local base = CFrame.lookAt(origin, origin + d)
			strips[i].CFrame = base * CFrame.new(0, 0.05, -length / 2)
			strips[i].Transparency = 1 - 0.55 * math.min(1, t / 0.3) * fade
			-- the seam fills outward over the wind-up (reaches the end at commit), then pulses
			local fill = math.clamp(t / (time * commit), 0.02, 1) * length
			seams[i].Size = Vector3.new(0.22 + (locked and 0.1 or 0), 0.05, fill)
			seams[i].CFrame = base * CFrame.new(0, 0.08, -fill / 2)
			local pulse = 0.5 + 0.5 * math.sin(t * (6 + 14 * k))
			seams[i].Transparency = 1 - (0.35 + 0.35 * pulse * k + (locked and 0.2 or 0)) * fade
		end
		pad.CFrame = CFrame.new(origin + Vector3.new(0, 0.1, 0))
		img.Rotation = -t * 30
		img.ImageTransparency = 1 - math.clamp(k * 1.5, 0, 1) * 0.7 * fade
	end, function()
		for i = 1, n do
			strips[i]:Destroy()
			seams[i]:Destroy()
		end
		pad:Destroy()
	end)
end

function Warden.QuakeWarn(e)
	local boss = e.boss
	local root = typeof(boss) == "Instance" and boss:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local old = quakes[boss]
	if old and old.stopHeat then
		old.stopHeat()
	end
	local q = {}
	quakes[boss] = q
	local time = e.time or 2.4
	q.stopHeat = heatClub(boss, time, Pose.QuakeSlam)
	quakeLines(e, q)
	-- the lamps round him sink and warm as the club rises
	q.lamps = Room.grab(root.Position, 46)
	local t0 = os.clock()
	Room.drive(q.lamps, function(s)
		local k = math.clamp((os.clock() - t0) / time, 0, 1) ^ 1.5
		s.light.Brightness = s.base * (1 - 0.4 * k)
		s.light.Color = s.color:Lerp(Color3.fromRGB(255, 120, 60), 0.4 * k)
	end)
	task.delay(time + 0.4, Room.release, q.lamps)
	-- a deep grind under it all + the camera's slow build
	Kit.sound("QuakeRumble", root, 150, 16)
	Kit.timeline(time, function(u)
		local near = Kit.felt(root.Position, 40)
		if near > 0 then
			local a = 0.3 * near * u ^ 2
			FirstPerson.kick((rng:NextNumber() - 0.5) * a, (rng:NextNumber() - 0.5) * a, (rng:NextNumber() - 0.5) * a)
		end
	end)
end

-- one crack running out along a line: a moving front (light, sound, chunks, sparks, dust, keys) leaving a glowing
-- seam behind it that cools; travel = length / speed
local function crack(origin: Vector3, d: Vector3, length: number, speed: number, width: number, i: number)
	local time = length / speed
	local host = Kit.host(CFrame.new(origin), nil, Vector3.new(0.5, 0.5, 0.5))
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Shadows = MOLTEN, 2.4, 12, false
	light.Parent = host
	local snd = i == 2 and Kit.sound("GroundCrack", host, 140, 14) or nil
	local segs = {}
	local lastSeg, lastBurst = 0, 0
	local side = d:Cross(Vector3.yAxis)
	local params = Kit.params()
	local function ground(p: Vector3): Vector3
		local hit = workspace:Raycast(p + Vector3.new(0, 3, 0), Vector3.new(0, -7, 0), params)
		return hit and hit.Position or p
	end
	Kit.timeline(time + 2.2, function(_, t)
		local s = math.min(t * speed, length)
		local at = ground(origin + d * s)
		host.CFrame = CFrame.new(at + Vector3.new(0, 0.6, 0))
		if t < time then
			light.Brightness = 2.4
			-- a crack segment every ~1.3 studs: zig-zagged, a little off the line, glowing, then cooling dark
			while lastSeg + 1.3 <= s do
				local a = origin + d * lastSeg + side * rng:NextNumber(-0.5, 0.5)
				local b = origin + d * (lastSeg + 1.3) + side * rng:NextNumber(-0.5, 0.5)
				a, b = ground(a), ground(b)
				local mid = (a + b) / 2 + Vector3.new(0, 0.06, 0)
				local seg = Kit.part("Crack", Vector3.new(rng:NextNumber(0.2, 0.42), 0.05, (b - a).Magnitude + 0.15),
					CFrame.lookAt(mid, mid + (b - a)), WHITEHOT, Enum.Material.Neon)
				table.insert(segs, { p = seg, born = t })
				if rng:NextNumber() < 0.35 then -- a fork off it
					local f = b + (side * (rng:NextNumber() < 0.5 and -1 or 1) + d * 0.6).Unit * rng:NextNumber(0.8, 1.6)
					f = ground(f)
					local fm = (b + f) / 2 + Vector3.new(0, 0.06, 0)
					local fork = Kit.part("Crack", Vector3.new(0.14, 0.05, (f - b).Magnitude), CFrame.lookAt(fm, fm + (f - b)), WHITEHOT, Enum.Material.Neon)
					table.insert(segs, { p = fork, born = t })
				end
				lastSeg += 1.3
			end
			-- the debris thrown up at the front
			if t - lastBurst > 0.09 and Kit.near(at, 160) then
				lastBurst = t
				Kit.chunks(at, 2, 0.55, Color3.fromRGB(86, 80, 72), Enum.Material.Slate, Vector3.new(0, 1, 0) + d * 0.3, 0.9)
				Fx.burst(puff, at, (Vector3.yAxis + d * 0.4).Unit, 1)
				if rng:NextNumber() < 0.5 then
					Kit.sparks(at + Vector3.new(0, 0.2, 0), 2, Vector3.new(0, 1, 0) + d * 0.5, 22, 0.6)
				end
				if rng:NextNumber() < 0.3 then -- loose keys flung out of the crack
					Kit.chunks(at, 1, 0.6, BRASSC, Enum.Material.Metal, Vector3.new(0, 1, 0), 0.5)
				end
			end
		else
			light.Brightness = math.max(0, 2.4 * (1 - (t - time) / 0.4))
		end
		-- the seams: white-hot -> orange -> dark red -> gone
		for _, g in segs do
			local age = t - g.born
			local c = math.clamp(age / 1.4, 0, 1)
			g.p.Color = WHITEHOT:Lerp(MOLTEN, math.min(1, c * 2)):Lerp(Color3.fromRGB(90, 24, 10), math.max(0, c * 2 - 1))
			g.p.Transparency = math.clamp((age - 1.0) / 1.0, 0, 1) * 0.9 + 0.1 * c
		end
	end, function()
		for _, g in segs do
			g.p:Destroy()
		end
		if snd then
			TweenService:Create(snd, TweenInfo.new(0.3), { Volume = 0 }):Play()
		end
		task.delay(0.4, host.Destroy, host)
	end)
end

function Warden.Quake(e)
	local q = quakes[e.boss]
	if q and q.stopLines then
		q.stopLines()
	end
	quakes[e.boss] = nil
	if typeof(e.origin) ~= "Vector3" or type(e.lines) ~= "table" then
		return
	end
	local at = e.origin
	-- the slam: white-hot core, a shock ring on the floor + one in the air, chunks, cracks, boom + clank
	Fx.burst(flare, at + Vector3.new(0, 0.6, 0), Vector3.yAxis, 2)
	Kit.flash(at + Vector3.new(0, 1.5, 0), WHITEHOT, 3.2, 18, 0.45)
	Kit.floorRing(at, 1, 18, 0.55, Color3.fromRGB(255, 170, 110), 0.35, 1.2)
	Kit.airRing(at + Vector3.new(0, 1.2, 0), 2, 12, 0.35, Color3.fromRGB(220, 200, 180), 0.6)
	Kit.chunks(at, 10, 1.1, Color3.fromRGB(86, 80, 72), Enum.Material.Slate)
	Kit.sparks(at + Vector3.new(0, 0.5, 0), 8, Vector3.yAxis, 30, 0.9)
	Impacts.cracks(at, Vector3.yAxis, 7, Color3.fromRGB(28, 24, 20))
	local h = Kit.host(CFrame.new(at + Vector3.new(0, 0.4, 0)), 3)
	local d = dust:Clone()
	d.Parent = h
	d:Emit(14)
	Kit.sound("ClubSlam", at, 220, 22)
	Kit.sound("ClubClank", at, 160, 16)
	local k = Kit.felt(at, 60)
	if k > 0 then
		FirstPerson.kick(-9 * k, (rng:NextNumber() - 0.5) * 6 * k, (rng:NextNumber() - 0.5) * 8 * k)
		Kit.fov(4 * k, 0.5, 0.06)
	end
	-- the lamps round it jolt
	local lamps = Room.grab(at, 50)
	local t0 = os.clock()
	Room.drive(lamps, function(s)
		local u = os.clock() - t0
		s.light.Brightness = s.base * (u < 0.08 and 1.35 or 0.75 + 0.25 * math.min(1, (u - 0.08) / 0.6))
	end)
	task.delay(0.75, Room.release, lamps)
	for i, l in e.lines do
		if typeof(l.dir) == "Vector3" and type(l.length) == "number" then
			crack(at, l.dir, l.length, e.speed or 26, e.width or 3.2, i)
		end
	end
end

function Warden.QuakeHit(e)
	if e.player == me() then
		push(e)
		Kit.grade(0.9, Color3.fromRGB(255, 170, 130), 0.2, -0.2, 3, 0.04)
	end
	local char = typeof(e.player) == "Instance" and e.player.Character
	local r = char and char:FindFirstChild("HumanoidRootPart")
	if r then
		Kit.sparks(r.Position - Vector3.new(0, 2, 0), 5, Vector3.yAxis, 24, 0.7)
	end
end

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
	-- steam bursting off him, a shock ring, a hot rim light stays on him
	local s = steam:Clone()
	s.Parent = torso
	s:Emit(40)
	s.Rate = 9
	s.Enabled = true
	local rim = Instance.new("PointLight")
	rim.Name = "WardenRim"
	rim.Color, rim.Range, rim.Brightness = Color3.fromRGB(255, 90, 50), 10, 1.4
	rim.Parent = torso
	local f = Kit.floor(root.Position, 14)
	if f then
		Kit.floorRing(f.Position, 2, 30, 0.8, Color3.fromRGB(255, 120, 70), 0.75, 1.6)
	end
	Kit.flash(torso.Position, Color3.fromRGB(255, 180, 130), 3.2, 18, 0.5, true)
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

-- his phase roar: the bar chip changes (Bars reads PhaseName); a dust shake off the ceiling over him
function Warden.Phase(e)
	local b = e.boss
	local root = typeof(b) == "Instance" and b:FindFirstChild("HumanoidRootPart")
	if not root then
		return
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
	local q = quakes[model]
	if q then
		if q.stopHeat then
			q.stopHeat()
		end
		if q.stopLines then
			q.stopLines()
		end
		if q.lamps then
			Room.release(q.lamps)
		end
		quakes[model] = nil
	end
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
