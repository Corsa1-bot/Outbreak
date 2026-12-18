--!strict
-- The Specimen Wing's centrepiece for the vault ending's last shot (user 2026-12-18: "should just be 1 clear tube in the
-- center of the room, loads of wires connected, bubbles, vfx and then eyes light up with a large body inside, large tube").
-- Client-only, built during the black before the window shot: the wing's own tank rows (LabZ1.BwDressLabWing chunks
-- C0 steel (bars, bases, caps), C2 pipes, C3 walkway, C4 glass, C5/C6 murk; the walls are C1/C7) are hidden locally while
-- it stands, restored on release.
-- Map 3 proper should get the same room baked in (maps/Lab/lab_z1.py wing()) when Map 3 is built.
--
-- VaultTube.build(folder) -> { update(l, dt) (l = seconds since the window cut), open(k 0..1) (the eyes), head: Vector3,
-- release() }

local C = require(script.Parent.EvacCine)
local Fx = require(script.Parent.Parent.FX.Fx)

local VaultTube = {}

local F = -66 -- the wing floor (lab_z1: F - 20)
local TOP = -22 -- the wing ceiling (lab_z1: TOP - 2)
local CEN = Vector3.new(0, F, 227) -- the middle of the room, on the floor
local R = 4.6 -- the glass
local Y0, Y1 = F + 3.8, F + 25.8 -- the glass from the base cap to the top cap
local BUBBLE = "rbxassetid://137365852993189" -- acid_bubble (grey, tinted)
local MIST = "rbxassetid://83635367076619" -- acid_mist

local STEEL = Color3.fromRGB(52, 56, 62)
local STEEL2 = Color3.fromRGB(78, 84, 92)
local RUBBER = Color3.fromRGB(26, 27, 29)
local SKIN = Color3.fromRGB(80, 92, 84) -- (grey-green: grown, not born; the liquid tints it further)
local GLOW = Color3.fromRGB(120, 255, 160)

local function part(folder: Instance, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat
	if shape then
		p.Shape = shape
	end
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	C.quiet(p, true)
	p.CastShadow = false
	p.Parent = folder
	return p
end

-- an upright cylinder (Roblox cylinders run along X: turn it up)
local function cyl(folder: Instance, r: number, h: number, yBottom: number, color: Color3, mat: Enum.Material, at: Vector3?): Part
	local c = at or CEN
	return part(folder, Vector3.new(h, 2 * r, 2 * r), CFrame.new(c.X, yBottom + h / 2, c.Z) * CFrame.Angles(0, 0, math.rad(90)), color, mat, Enum.PartType.Cylinder)
end

-- a cable: a sagging curve from a to b as short round segments (a quadratic Bezier with its middle dropped by `sag`)
local function cable(folder: Instance, a: Vector3, b: Vector3, sag: number, r: number, color: Color3, n: number?)
	local m = (a + b) / 2 - Vector3.new(0, sag, 0)
	local segs = n or 12
	local prev = a
	for i = 1, segs do
		local u = i / segs
		local pt = a * (1 - u) ^ 2 + m * 2 * u * (1 - u) + b * u * u
		local len = (pt - prev).Magnitude
		if len > 1e-3 then
			part(folder, Vector3.new(len + r * 0.9, 2 * r, 2 * r), CFrame.lookAt((prev + pt) / 2, pt) * CFrame.Angles(0, math.rad(90), 0),
				color, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		end
		prev = pt
	end
end

function VaultTube.build(folder: Instance)
	local root = Instance.new("Folder")
	root.Name = "VaultTube"
	root.Parent = folder
	local rng = Random.new(18)

	-- hide the old tank rows (local only)
	local hidden = {}
	local wing = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Level1")
		and workspace.Map.Level1:FindFirstChild("Structure") and workspace.Map.Level1.Structure:FindFirstChild("LabZ1")
		and workspace.Map.Level1.Structure.LabZ1:FindFirstChild("BwDressLabWing")
	if wing then
		for _, n in { "C0", "C2", "C3", "C4", "C5", "C6" } do
			local m = wing:FindFirstChild("BwDressLabWing_" .. n)
			if m and m:IsA("BasePart") then
				table.insert(hidden, m)
				m.LocalTransparencyModifier = 1
			end
		end
	end

	-- ---- the plinth + caps
	cyl(root, 8.2, 0.9, F, STEEL, Enum.Material.DiamondPlate)
	cyl(root, 7.2, 0.7, F + 0.9, STEEL2, Enum.Material.Metal)
	local ring = cyl(root, 7.25, 0.12, F + 1.45, GLOW, Enum.Material.Neon)
	ring.Transparency = 0.35
	cyl(root, 5.6, 2.2, F + 1.6, STEEL, Enum.Material.Metal)
	cyl(root, 5.8, 0.35, F + 3.3, STEEL2, Enum.Material.Metal)
	for k = 0, 15 do -- bolts round the base cap
		local a = k / 16 * math.pi * 2
		local p = CEN + Vector3.new(math.cos(a) * 5.45, 0, math.sin(a) * 5.45)
		cyl(root, 0.16, 0.25, F + 3.65, STEEL2, Enum.Material.Metal, p)
	end
	cyl(root, 5.6, 2.4, Y1, STEEL, Enum.Material.Metal)
	cyl(root, 5.8, 0.35, Y1, STEEL2, Enum.Material.Metal)
	cyl(root, 4.4, 1.6, Y1 + 2.4, STEEL2, Enum.Material.Metal)
	cyl(root, 2.6, 1.4, Y1 + 4.0, STEEL, Enum.Material.Metal)

	-- ---- the glass, the liquid, its surface
	local glass = cyl(root, R, Y1 - Y0, Y0, Color3.fromRGB(176, 224, 208), Enum.Material.Glass)
	glass.Transparency, glass.Reflectance = 0.6, 0.2
	local liquid = cyl(root, R - 0.15, Y1 - Y0 - 1.6, Y0, Color3.fromRGB(40, 150, 96), Enum.Material.Glass)
	liquid.Transparency = 0.45
	local surface = cyl(root, R - 0.16, 0.06, Y1 - 1.6, Color3.fromRGB(170, 255, 200), Enum.Material.Neon)
	surface.Transparency = 0.55
	-- steel bands + struts
	for _, y in { Y0 + 4, Y0 + 10.5, Y0 + 20.4 } do -- (the top one over its head: one at eye height hid the eyes) -- (rings of segments: a solid band read as a floor through the body)
		local n = 28
		local w = 2 * math.pi * (R + 0.22) / n + 0.06
		for k = 0, n - 1 do
			local a = k / n * math.pi * 2
			local pnt = CEN + Vector3.new(math.cos(a) * (R + 0.22), y + 0.22 - F, math.sin(a) * (R + 0.22))
			part(root, Vector3.new(w, 0.45, 0.28), CFrame.lookAt(pnt, Vector3.new(CEN.X, pnt.Y, CEN.Z)), STEEL2, Enum.Material.Metal)
		end
	end
	for k = 0, 5 do
		local a = k / 6 * math.pi * 2 -- (240 + 300 deg: +-30 off the window line, never over the face)
		local p = CEN + Vector3.new(math.cos(a) * (R + 0.25), Y0 + (Y1 - Y0) / 2 - F, math.sin(a) * (R + 0.25))
		part(root, Vector3.new(0.4, Y1 - Y0, 0.4), CFrame.new(p), STEEL, Enum.Material.Metal)
	end

	-- ---- the body inside (big: ~11 studs), facing the window (-Z), hung in the liquid, cables into its back and head
	local body = Instance.new("Folder")
	body.Name = "TankBorn"
	body.Parent = root
	local BC = CEN + Vector3.new(0, 19, 0.3) -- the chest (head near the window camera's height, ~2 under the surface)
	local pieces = {}
	local function limb(size: Vector3, off: CFrame, color: Color3?)
		local p = part(body, size, CFrame.new(BC) * off, color or SKIN, Enum.Material.SmoothPlastic)
		table.insert(pieces, { p = p, off = off })
		return p
	end
	local face = CFrame.identity -- (its front is -Z: the window)
	limb(Vector3.new(3.0, 3.2, 1.7), face) -- chest
	limb(Vector3.new(2.5, 1.6, 1.5), face * CFrame.new(0, -2.35, 0.05)) -- belly
	limb(Vector3.new(2.7, 1.2, 1.6), face * CFrame.new(0, -3.7, 0.05), Color3.fromRGB(120, 130, 120)) -- pelvis
	local HEAD_OFF = face * CFrame.new(0, 2.85, -0.25) * CFrame.Angles(math.rad(-8), 0, 0) -- bowed a little
	local head = part(body, Vector3.new(1.75, 2.0, 1.85), CFrame.new(BC) * HEAD_OFF, SKIN, Enum.Material.SmoothPlastic)
	limb(Vector3.new(0.8, 0.7, 0.8), face * CFrame.new(0, 1.85, -0.05)) -- neck
	for _, s in { -1, 1 } do
		limb(Vector3.new(1.05, 3.0, 1.05), face * CFrame.new(s * 2.05, -0.2, 0) * CFrame.Angles(0, 0, math.rad(s * 10)))
		limb(Vector3.new(0.9, 2.9, 0.9), face * CFrame.new(s * 2.45, -3.0, -0.35) * CFrame.Angles(math.rad(-12), 0, math.rad(s * 6)))
		limb(Vector3.new(0.75, 1.1, 0.5), face * CFrame.new(s * 2.6, -4.95, -0.6) * CFrame.Angles(math.rad(-20), 0, 0), Color3.fromRGB(128, 140, 128))
		limb(Vector3.new(1.25, 3.4, 1.25), face * CFrame.new(s * 0.8, -6.0, -0.1) * CFrame.Angles(math.rad(8), 0, math.rad(s * 3)))
		limb(Vector3.new(1.05, 3.3, 1.05), face * CFrame.new(s * 0.85, -9.2, 0.35) * CFrame.Angles(math.rad(-10), 0, 0))
		limb(Vector3.new(1.0, 0.5, 1.6), face * CFrame.new(s * 0.85, -11.0, -0.1), Color3.fromRGB(120, 130, 120))
	end
	-- seams + a dark spine port (read through the green as stitched, grown, not born)
	-- a Y-incision (shoulders to sternum, then down; a plain + read as a cross)
	limb(Vector3.new(0.1, 2.3, 0.05), face * CFrame.new(0, -0.5, -0.87), Color3.fromRGB(58, 66, 60))
	for _, s in { -1, 1 } do
		limb(Vector3.new(0.1, 1.5, 0.05), face * CFrame.new(s * 0.55, 1.05, -0.87) * CFrame.Angles(0, 0, math.rad(s * 52)), Color3.fromRGB(58, 66, 60))
	end
	-- a breathing mask over its mouth, its hose up to the cap; dark vein lines down the arms
	local mask = part(body, Vector3.new(0.95, 0.7, 0.45), head.CFrame, Color3.fromRGB(28, 30, 30), Enum.Material.SmoothPlastic)
	local MASK_REL = CFrame.new(0, -0.55, -0.98)
	for _, s in { -1, 1 } do
		limb(Vector3.new(0.08, 2.6, 0.04), face * CFrame.new(s * 2.05, -0.2, -0.55) * CFrame.Angles(0, 0, math.rad(s * 10)), Color3.fromRGB(58, 66, 62))
		limb(Vector3.new(0.07, 3.0, 0.04), face * CFrame.new(s * 0.8, -6.0, -0.7) * CFrame.Angles(math.rad(8), 0, math.rad(s * 3)), Color3.fromRGB(58, 66, 62))
	end
	local eyes = {}
	for _, s in { -1, 1 } do
		local e = part(body, Vector3.new(0.6, 0.06, 0.06), head.CFrame, Color3.fromRGB(40, 52, 40), Enum.Material.Neon)
		table.insert(eyes, { p = e, rel = CFrame.new(s * 0.42, 0.15, -0.93) })
	end
	local eyeLight = Instance.new("PointLight")
	eyeLight.Color, eyeLight.Range, eyeLight.Brightness, eyeLight.Shadows = Color3.fromRGB(170, 255, 120), 8, 0, false
	eyeLight.Parent = head

	-- ---- wires: umbilicals from the top cap into its back, head and arms; cap to ceiling; base out to the consoles
	for k = 1, 7 do
		local a = math.pi * (k - 0.5) / 7 -- (the back half: none cross its face)
		local from = CEN + Vector3.new(math.cos(a) * 2.6, Y1 - F - 0.1, math.sin(a) * 2.6)
		local targets = { BC + Vector3.new(0, 3.6, 0.6), BC + Vector3.new(-0.6, 0.8, 0.95), BC + Vector3.new(0.6, 0.8, 0.95),
			BC + Vector3.new(-2.0, 1.0, 0.4), BC + Vector3.new(2.0, 1.0, 0.4), BC + Vector3.new(0, -1.6, 0.9), BC + Vector3.new(0.3, 3.2, 0.2) }
		cable(root, from, targets[k], 1.2 + rng:NextNumber(0, 1.2), 0.11 + rng:NextNumber(0, 0.06), Color3.fromRGB(46, 52, 48), 10)
	end
	for k = 1, 9 do -- cap to the ceiling
		local a = (k / 9) * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local from = CEN + Vector3.new(math.cos(a) * 3.6, Y1 + 2.4 - F, math.sin(a) * 3.6)
		local to = CEN + Vector3.new(math.cos(a) * rng:NextNumber(7, 14), TOP - F - 0.2, math.sin(a) * rng:NextNumber(7, 14))
		cable(root, from, to, rng:NextNumber(1.5, 4), rng:NextNumber(0.18, 0.34), RUBBER, 12)
	end
	for k = 1, 4 do -- the thick feed pipes straight up
		local a = k / 4 * math.pi * 2 + 0.4
		local p = CEN + Vector3.new(math.cos(a) * 1.3, 0, math.sin(a) * 1.3)
		cyl(root, 0.45, TOP - (Y1 + 5.4), Y1 + 5.4, STEEL, Enum.Material.Metal, p)
	end
	-- the consoles either side + the floor runs to them
	for _, s in { -1, 1 } do
		local cx = s * 17
		local base = Vector3.new(cx, F, CEN.Z + 2)
		part(root, Vector3.new(4.2, 5.6, 2.4), CFrame.new(base + Vector3.new(0, 2.8, 0)) * CFrame.Angles(0, math.rad(-s * 70), 0), STEEL, Enum.Material.Metal)
		local scr = part(root, Vector3.new(2.6, 1.6, 0.1), CFrame.new(base + Vector3.new(0, 4.0, 0)) * CFrame.Angles(0, math.rad(-s * 70), 0) * CFrame.new(0, 0, -1.25), Color3.fromRGB(60, 200, 120), Enum.Material.Neon)
		scr.Transparency = 0.35
		for q = 1, 6 do
			local a = math.rad(s > 0 and (-40 + q * 13) or (140 + q * 13))
			local from = CEN + Vector3.new(math.cos(a) * 5.5, 2.0 + (q % 3) * 0.5, math.sin(a) * 5.5)
			local to = base + Vector3.new(-s * 1.2, 0.8 + q * 0.35, rng:NextNumber(-0.8, 0.8))
			cable(root, from, to, rng:NextNumber(1.5, 2.6), rng:NextNumber(0.16, 0.3), RUBBER, 14)
		end
	end

	-- ---- light + VFX: the liquid's glow, a cold key from the cap, bubbles, a churn up the middle, floor mist, a bad cable
	local glowHost = part(root, Vector3.one * 0.2, CFrame.new(CEN + Vector3.new(0, 12, 0)), GLOW, Enum.Material.SmoothPlastic)
	glowHost.Transparency = 1
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness, glow.Shadows = Color3.fromRGB(110, 255, 160), 36, 2.2, false
	glow.Parent = glowHost
	local under = Instance.new("SpotLight") -- lit from below through the liquid (the classic tank read)
	under.Face, under.Angle, under.Range, under.Brightness, under.Shadows = Enum.NormalId.Top, 60, 26, 3.5, false
	under.Color = Color3.fromRGB(120, 255, 170)
	local underHost = part(root, Vector3.one * 0.2, CFrame.new(CEN + Vector3.new(0, Y0 - F + 0.4, -2.2)), GLOW, Enum.Material.SmoothPlastic)
	underHost.Transparency = 1
	under.Parent = underHost
	local key = Instance.new("SpotLight")
	key.Face, key.Angle, key.Range, key.Brightness, key.Shadows = Enum.NormalId.Bottom, 50, 30, 0.7, false
	key.Color = Color3.fromRGB(200, 240, 255)
	local keyHost = part(root, Vector3.one * 0.2, CFrame.new(CEN + Vector3.new(0, Y1 - F - 0.3, -1.5)), GLOW, Enum.Material.SmoothPlastic)
	keyHost.Transparency = 1
	key.Parent = keyHost

	local function host(cf: CFrame, size: Vector3): Part
		local h = part(root, size, cf, GLOW, Enum.Material.SmoothPlastic)
		h.Transparency = 1
		return h
	end
	local bubbles = Fx.emitter({
		Texture = BUBBLE, Color = ColorSequence.new(Color3.fromRGB(210, 255, 225)), LightEmission = 0.6, LightInfluence = 0.2,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(0.7, 0.3), NumberSequenceKeypoint.new(1, 0.36) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(0.1, 0.25), NumberSequenceKeypoint.new(0.85, 0.35), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(4.2, 5.2), Speed = NumberRange.new(2.4, 3.4), Acceleration = Vector3.new(0, 0.6, 0),
		SpreadAngle = Vector2.new(6, 6), Rate = 46, Enabled = true, Shape = Enum.ParticleEmitterShape.Cylinder,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, EmissionDirection = Enum.NormalId.Top, Drag = 0.2,
	})
	bubbles.Parent = host(CFrame.new(CEN + Vector3.new(0, Y0 - F + 0.3, 0)), Vector3.new(2 * R - 1.2, 0.2, 2 * R - 1.2))
	local mouth = bubbles:Clone() -- a thin stream off its face (it breathes)
	mouth.Rate, mouth.SpreadAngle, mouth.Lifetime = 7, Vector2.new(3, 3), NumberRange.new(2.0, 2.6)
	mouth.Shape = Enum.ParticleEmitterShape.Box
	mouth.Parent = host(CFrame.new(BC + Vector3.new(0, 2.5, -1.1)), Vector3.new(0.3, 0.1, 0.3))
	local churn = Fx.emitter({
		Texture = MIST, Color = ColorSequence.new(Color3.fromRGB(120, 255, 170)), LightEmission = 0.5, LightInfluence = 0,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.2), NumberSequenceKeypoint.new(1, 3.6) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.86), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(5, 7), Speed = NumberRange.new(1.2, 2), Rate = 3, Enabled = true, Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-12, 12), Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
	})
	churn.Parent = host(CFrame.new(CEN + Vector3.new(0, Y0 - F + 1, 0)), Vector3.new(5, 0.2, 5))
	local floorMist = Fx.emitter({
		Texture = MIST, Color = ColorSequence.new(Color3.fromRGB(150, 180, 165)), LightInfluence = 0.6,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4), NumberSequenceKeypoint.new(1, 8) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.82), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(6, 9), Speed = NumberRange.new(0.6, 1.2), Rate = 4, Enabled = true, Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-6, 6), SpreadAngle = Vector2.new(80, 80), EmissionDirection = Enum.NormalId.Top,
	})
	floorMist.Parent = host(CFrame.new(CEN + Vector3.new(0, 0.4, 0)), Vector3.new(18, 0.2, 18))
	-- a torn cable by the base that spits now and then
	local tornAt = CEN + Vector3.new(-6.4, 0.5, -4.6)
	cable(root, CEN + Vector3.new(-5.2, 2.2, -2.6), tornAt, 0.8, 0.2, RUBBER, 8)
	local spark = Fx.emitter({
		Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(Color3.fromRGB(255, 230, 170)),
		LightEmission = 1, Size = NumberSequence.new(0.18, 0.02), Lifetime = NumberRange.new(0.25, 0.6), Speed = NumberRange.new(8, 16),
		SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, -40, 0), Drag = 2,
	})
	local sparkHost = host(CFrame.lookAt(tornAt, tornAt + Vector3.new(-1, 1, -0.4)), Vector3.one * 0.2)
	spark.EmissionDirection = Enum.NormalId.Front
	spark.Parent = sparkHost
	local sparkLight = Instance.new("PointLight")
	sparkLight.Color, sparkLight.Range, sparkLight.Brightness, sparkLight.Shadows = Color3.fromRGB(255, 220, 160), 10, 0, false
	sparkLight.Parent = sparkHost

	local self: any = { head = head.Position }
	local nextSpark = 0.6
	local opened = 0

	function self.update(l: number, dt: number)
		-- hung in the liquid: a slow drift + sway, breathing
		local bob = math.sin(l * 1.3) * 0.18
		local sway = CFrame.Angles(math.rad(1.6) * math.sin(l * 0.8), math.rad(2) * math.sin(l * 0.5), math.rad(1.2) * math.sin(l * 0.7 + 1))
		local jolt = if opened > 0 then CFrame.Angles(math.rad(12) * math.sin(math.min(opened, 1) * math.pi * 0.5), 0, 0) else CFrame.identity
		local base = CFrame.new(BC + Vector3.new(0, bob, 0)) * sway
		for _, pc in pieces do
			pc.p.CFrame = base * pc.off
		end
		head.CFrame = base * HEAD_OFF * jolt -- (the head comes up a little as it wakes)
		for _, e in eyes do
			e.p.CFrame = head.CFrame * e.rel
		end
		mask.CFrame = head.CFrame * MASK_REL
		self.head = head.Position
		glow.Brightness = 2.0 + 0.35 * math.sin(l * 2.1) + 0.15 * math.noise(l * 3, 1)
		surface.Transparency = 0.55 + 0.1 * math.sin(l * 1.7)
		ring.Transparency = 0.35 + 0.2 * math.sin(l * 2.1)
		nextSpark -= dt
		if nextSpark <= 0 then
			spark:Emit(rng:NextInteger(6, 14))
			sparkLight.Brightness = 3
			nextSpark = rng:NextNumber(0.7, 1.8)
		end
		sparkLight.Brightness = math.max(0, sparkLight.Brightness - dt * 18)
	end

	-- k 0..1: the eyes open (and the tube answers: a surge of bubbles, the glow jumps)
	function self.open(k: number)
		if k > 0 and opened == 0 then
			bubbles:Emit(80)
			mouth:Emit(20)
		end
		opened = k
		for _, e in eyes do
			e.p.Color = Color3.fromRGB(40, 52, 40):Lerp(Color3.fromRGB(190, 255, 120), k)
			e.p.Size = Vector3.new(0.6, 0.06 + 0.18 * k, 0.06)
		end
		eyeLight.Brightness = 8 * k
		glow.Color = Color3.fromRGB(110, 255, 160):Lerp(Color3.fromRGB(170, 255, 120), k)
	end

	function self.release()
		for _, m in hidden do
			m.LocalTransparencyModifier = 0
		end
		root:Destroy()
	end

	return self
end

return VaultTube
