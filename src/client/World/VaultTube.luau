--!strict
-- The Specimen Wing's centrepiece for the vault ending's last shot. Client-only, built during the black before the window
-- shot: the wing's own tank rows (LabZ1.BwDressLabWing chunks C0 steel, C2 pipes, C3 walkway, C4 glass, C5/C6 murk; the
-- walls are C1/C7) are hidden locally while it stands, restored on release. Map 3 bakes the real core room later.
--
-- What the user asked for (2026-12-18), in order:
--  "1 clear tube in the center, loads of wires, bubbles, vfx, then eyes light up with a large body inside, large tube"
--  "just the glass, cant see much -> closer u see the eyes shine through -> closer u see the bodies outline, too bright rn"
--  "dark scary sfx as the zoom in comes, a really dangerous scary sound as it opens its eyes, not open immediately, vfx
--   from the eyes and glare with a purple tint"
--  "not dramatic enough, the vfx is terrible (remember skills/rules/vfx plugin), no sense of scale or urgency, body not
--   visible AT ALL: just a black LARGER silhouette, more suspense"
-- So: a 14-stud tube, 31 tall, a ~26-stud giant drawn in UNLIT black (Neon black: no light can show its surface) against a
-- glow plate behind it; a catwalk ring + ladder + a console at human size for scale; the eyes are particle stacks from the
-- VFX library (bloom, core, a horizontal glare beam, a lens glare, a star flash, wisps) pushed toward the camera with
-- ZOffset so they shine through the murk; on WIDE: the scream, the glass cracks, a red beacon spins, the camera punches.
--
-- VaultTube.build(folder) -> { update(l, dt, s) (s = { zoom, eyes, outline } 0..1 from the shot's timeline), head, release() }

local Lighting = game:GetService("Lighting")
local C = require(script.Parent.EvacCine)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Fx = require(script.Parent.Parent.FX.Fx)

local VaultTube = {}

local F = -66 -- the wing floor (lab_z1: F - 20)
local TOP = -22 -- the wing ceiling (lab_z1: TOP - 2)
local CEN = Vector3.new(0, F, 227) -- the middle of the room, on the floor
local R = 7 -- the glass
local Y0, Y1 = F + 3.8, F + 35 -- the glass from the base cap to the top cap
local S = 1.8 -- the body's scale (a ~26-stud giant)
local BUBBLE = "rbxassetid://137365852993189" -- acid_bubble (grey, tinted)
local MIST = "rbxassetid://83635367076619" -- acid_mist
-- VFX library (VFX Studio plugin textures, grey on black, tinted in code)
local GLOW = "rbxassetid://11037544815" -- Glow5: a soft round bloom
local STAR = "rbxassetid://11037553791" -- Flare21: a star burst
local LENS = "rbxassetid://100545368205823" -- lens_glare
local WISP = "rbxassetid://9841245292" -- wispy_smoke_small

local STEEL = Color3.fromRGB(52, 56, 62)
local STEEL2 = Color3.fromRGB(78, 84, 92)
local RUBBER = Color3.fromRGB(26, 27, 29)
local BLACK = Color3.new(0, 0, 0)
local EYE_CORE = Color3.fromRGB(240, 222, 255)
local EYE_GLARE = Color3.fromRGB(150, 70, 255)
local LIQ = Color3.fromRGB(120, 255, 160)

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

-- a ring of flat segments (bands, catwalks: a solid cylinder reads as a floor through the glass)
local function ringOf(folder: Instance, radius: number, y: number, w: number, h: number, color: Color3, mat: Enum.Material, n: number)
	local seg = 2 * math.pi * radius / n + 0.06
	for k = 0, n - 1 do
		local a = k / n * math.pi * 2
		local pnt = Vector3.new(CEN.X + math.cos(a) * radius, y, CEN.Z + math.sin(a) * radius)
		part(folder, Vector3.new(seg, h, w), CFrame.lookAt(pnt, Vector3.new(CEN.X, y, CEN.Z)), color, mat)
	end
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

local function seq(a: number, b: number?): NumberSequence
	return NumberSequence.new(a, b or a)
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
	cyl(root, R + 3.6, 0.9, F, STEEL, Enum.Material.DiamondPlate)
	cyl(root, R + 2.6, 0.7, F + 0.9, STEEL2, Enum.Material.Metal)
	local ring = cyl(root, R + 2.65, 0.12, F + 1.45, LIQ, Enum.Material.Neon)
	ring.Transparency = 0.8
	cyl(root, R + 1.0, 2.2, F + 1.6, STEEL, Enum.Material.Metal)
	cyl(root, R + 1.2, 0.35, F + 3.3, STEEL2, Enum.Material.Metal)
	for k = 0, 23 do -- bolts round the base cap
		local a = k / 24 * math.pi * 2
		cyl(root, 0.2, 0.3, F + 3.65, STEEL2, Enum.Material.Metal, CEN + Vector3.new(math.cos(a) * (R + 0.85), 0, math.sin(a) * (R + 0.85)))
	end
	cyl(root, R + 1.0, 2.6, Y1, STEEL, Enum.Material.Metal)
	cyl(root, R + 1.2, 0.35, Y1, STEEL2, Enum.Material.Metal)
	cyl(root, R - 0.4, 1.8, Y1 + 2.6, STEEL2, Enum.Material.Metal)
	cyl(root, R * 0.5, 1.6, Y1 + 4.4, STEEL, Enum.Material.Metal)
	-- hazard stripes on the plinth lip (the only colour at the base: a scale cue)
	for k = 0, 39 do
		local a = k / 40 * math.pi * 2
		local pnt = Vector3.new(CEN.X + math.cos(a) * (R + 3.62), F + 0.45, CEN.Z + math.sin(a) * (R + 3.62))
		part(root, Vector3.new(0.9, 0.9, 0.05), CFrame.lookAt(pnt, Vector3.new(CEN.X, pnt.Y, CEN.Z)) * CFrame.Angles(0, 0, math.rad(35)),
			if k % 2 == 0 then Color3.fromRGB(150, 120, 30) else Color3.fromRGB(22, 22, 24), Enum.Material.SmoothPlastic)
	end

	-- ---- the glass, the liquid, its surface
	local glass = cyl(root, R, Y1 - Y0, Y0, Color3.fromRGB(176, 224, 208), Enum.Material.Glass)
	glass.Transparency, glass.Reflectance = 0.6, 0.22
	local liquid = cyl(root, R - 0.15, Y1 - Y0 - 1.6, Y0, Color3.fromRGB(10, 34, 24), Enum.Material.Glass)
	liquid.Transparency = 0.12
	local surface = cyl(root, R - 0.16, 0.06, Y1 - 1.6, Color3.fromRGB(120, 220, 160), Enum.Material.Neon)
	surface.Transparency = 0.8
	for _, y in { Y0 + 5, Y0 + 26.6 } do -- bands, clear of its head
		ringOf(root, R + 0.22, y + 0.25, 0.3, 0.5, STEEL2, Enum.Material.Metal, 36)
	end
	for k = 0, 5 do -- struts (240 + 300 deg: +-30 off the window line, never over the face)
		local a = k / 6 * math.pi * 2
		part(root, Vector3.new(0.5, Y1 - Y0, 0.5), CFrame.new(CEN + Vector3.new(math.cos(a) * (R + 0.3), Y0 + (Y1 - Y0) / 2 - F, math.sin(a) * (R + 0.3))), STEEL, Enum.Material.Metal)
	end

	-- ---- scale: a catwalk ring at its thigh, a ladder up to it, a console at the base, all at human size
	local CW = F + 15
	ringOf(root, R + 2.4, CW, 2.6, 0.25, Color3.fromRGB(40, 43, 48), Enum.Material.DiamondPlate, 40)
	ringOf(root, R + 3.6, CW + 3.4, 0.12, 0.12, STEEL2, Enum.Material.Metal, 40) -- top rail
	ringOf(root, R + 3.6, CW + 1.7, 0.08, 0.08, STEEL, Enum.Material.Metal, 40) -- mid rail
	for k = 0, 23 do
		local a = k / 24 * math.pi * 2
		part(root, Vector3.new(0.14, 3.4, 0.14), CFrame.new(CEN + Vector3.new(math.cos(a) * (R + 3.6), CW + 1.7 - F, math.sin(a) * (R + 3.6))), STEEL, Enum.Material.Metal)
		if k % 3 == 0 then -- brackets back to the tube
			local p0 = CEN + Vector3.new(math.cos(a) * (R + 0.4), CW - 1.2 - F, math.sin(a) * (R + 0.4))
			local p1 = CEN + Vector3.new(math.cos(a) * (R + 3.4), CW - 0.1 - F, math.sin(a) * (R + 3.4))
			part(root, Vector3.new(0.2, 0.3, (p1 - p0).Magnitude), CFrame.lookAt((p0 + p1) / 2, p1), STEEL, Enum.Material.Metal)
		end
	end
	do -- a ladder on the front-left, floor to catwalk
		local a = math.rad(222)
		local base = CEN + Vector3.new(math.cos(a) * (R + 3.9), 0, math.sin(a) * (R + 3.9))
		local side = Vector3.new(-math.sin(a), 0, math.cos(a))
		for _, s in { -1, 1 } do
			part(root, Vector3.new(0.14, CW - F + 3.4, 0.14), CFrame.new(base + side * 0.75 * s + Vector3.new(0, (CW - F + 3.4) / 2, 0)), STEEL2, Enum.Material.Metal)
		end
		for y = 1, math.floor(CW - F), 1 do
			part(root, Vector3.new(1.5, 0.1, 0.1), CFrame.lookAt(base + Vector3.new(0, y, 0), base + Vector3.new(0, y, 0) + side), STEEL, Enum.Material.Metal)
		end
	end
	for _, s in { -1, 1 } do -- consoles at the base, human height (screens dim)
		local base = Vector3.new(CEN.X + s * (R + 6), F, CEN.Z - 4)
		local yaw = CFrame.Angles(0, math.rad(-s * 55), 0)
		part(root, Vector3.new(3.2, 3.4, 1.8), CFrame.new(base + Vector3.new(0, 1.7, 0)) * yaw, STEEL, Enum.Material.Metal)
		local scr = part(root, Vector3.new(2.2, 1.2, 0.1), CFrame.new(base + Vector3.new(0, 3.0, 0)) * yaw * CFrame.new(0, 0, -0.95), Color3.fromRGB(40, 150, 90), Enum.Material.Neon)
		scr.Transparency = 0.55
		for q = 1, 5 do
			local a = math.rad(s > 0 and (-50 + q * 14) or (130 + q * 14))
			cable(root, CEN + Vector3.new(math.cos(a) * (R + 1.0), 2.0 + (q % 3) * 0.5, math.sin(a) * (R + 1.0)), base + Vector3.new(-s * 1.0, 0.6 + q * 0.3, 0.5),
				rng:NextNumber(0.8, 1.6), rng:NextNumber(0.16, 0.3), RUBBER, 14)
		end
	end

	-- ---- the giant: unlit black, hung in the liquid, cables into its back and head
	local body = Instance.new("Folder")
	body.Name = "TankBorn"
	body.Parent = root
	local BC = CEN + Vector3.new(0, 24.5, 0.4) -- the chest (feet ~1 over the base cap, head ~4 under the surface)
	local pieces = {}
	local function sc(cf: CFrame): CFrame
		return CFrame.new(cf.Position * S) * cf.Rotation
	end
	local function limb(size: Vector3, off: CFrame)
		local o = sc(off)
		local p = part(body, size * S, CFrame.new(BC) * o, BLACK, Enum.Material.Neon)
		table.insert(pieces, { p = p, off = o })
		return p
	end
	limb(Vector3.new(3.0, 3.2, 1.7), CFrame.identity) -- chest
	limb(Vector3.new(3.4, 1.0, 1.9), CFrame.new(0, 1.25, 0.05)) -- the shoulders, hunched
	limb(Vector3.new(2.5, 1.6, 1.5), CFrame.new(0, -2.35, 0.05)) -- belly
	limb(Vector3.new(2.7, 1.2, 1.6), CFrame.new(0, -3.7, 0.05)) -- pelvis
	local HEAD_OFF = sc(CFrame.new(0, 2.75, -0.35) * CFrame.Angles(math.rad(-10), 0, 0)) -- bowed a little, forward
	local head = part(body, Vector3.new(1.75, 2.0, 1.85) * S, CFrame.new(BC) * HEAD_OFF, BLACK, Enum.Material.Neon)
	limb(Vector3.new(0.9, 0.8, 0.9), CFrame.new(0, 1.8, -0.1)) -- neck
	for _, s in { -1, 1 } do -- long arms (past the knees: wrong, grown)
		limb(Vector3.new(1.05, 3.2, 1.05), CFrame.new(s * 2.1, -0.4, 0) * CFrame.Angles(0, 0, math.rad(s * 9)))
		limb(Vector3.new(0.9, 3.3, 0.9), CFrame.new(s * 2.5, -3.5, -0.4) * CFrame.Angles(math.rad(-12), 0, math.rad(s * 5)))
		limb(Vector3.new(0.8, 1.5, 0.5), CFrame.new(s * 2.65, -5.7, -0.7) * CFrame.Angles(math.rad(-18), 0, 0)) -- hand
		for f = -1, 1 do -- fingers: the silhouette's only fine detail
			limb(Vector3.new(0.16, 0.9, 0.16), CFrame.new(s * 2.65 + f * 0.24, -6.8, -0.85) * CFrame.Angles(math.rad(-14), 0, math.rad(f * 6)))
		end
		limb(Vector3.new(1.25, 3.4, 1.25), CFrame.new(s * 0.8, -6.0, -0.1) * CFrame.Angles(math.rad(8), 0, math.rad(s * 3)))
		limb(Vector3.new(1.05, 3.3, 1.05), CFrame.new(s * 0.85, -9.2, 0.35) * CFrame.Angles(math.rad(-10), 0, 0))
		limb(Vector3.new(1.0, 0.5, 1.6), CFrame.new(s * 0.85, -11.0, -0.1))
	end
	local mask = part(body, Vector3.new(0.95, 0.7, 0.45) * S, head.CFrame, BLACK, Enum.Material.Neon) -- breathing mask
	local MASK_REL = CFrame.new(0, -0.55 * S, -0.98 * S)
	-- the eyes: slit parts (dark until lit) + the VFX stack on an attachment at each
	local eyes = {}
	local function emitter(props): ParticleEmitter
		local e = Fx.emitter(props)
		e.LightEmission, e.LightInfluence, e.LockedToPart = 1, 0, true
		e.Enabled = true
		e.Rate = 0
		return e
	end
	for _, s in { -1, 1 } do
		local e = part(body, Vector3.new(0.6 * S, 0.05, 0.06), head.CFrame, Color3.fromRGB(8, 6, 12), Enum.Material.Neon)
		local att = Instance.new("Attachment")
		att.Parent = e
		local bloom = emitter({ Texture = GLOW, Color = ColorSequence.new(EYE_GLARE), Size = seq(1), Lifetime = NumberRange.new(0.12), ZOffset = 6, Speed = NumberRange.new(0) })
		bloom.Parent = att
		-- the lit slit itself: a FaceCamera beam across the eye, drawn in front of the glass (ZOffset)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(-0.32 * S, 0, 0), Vector3.new(0.32 * S, 0, 0)
		a0.Parent, a1.Parent = e, e
		local core = Instance.new("Beam")
		core.Attachment0, core.Attachment1 = a0, a1
		core.Texture = GLOW
		core.FaceCamera, core.LightEmission, core.LightInfluence = true, 1, 0
		core.Segments, core.ZOffset, core.TextureSpeed = 20, 6.2, 0
		core.Color = ColorSequence.new(EYE_CORE, Color3.fromRGB(205, 160, 255))
		core.Transparency = NumberSequence.new(1)
		core.Parent = e
		local wisp = Fx.emitter({
			Texture = WISP, Color = ColorSequence.new(EYE_CORE, EYE_GLARE), LightEmission = 1, LightInfluence = 0,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 2.4) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, 0.45), NumberSequenceKeypoint.new(1, 1) }),
			Lifetime = NumberRange.new(1.0, 1.8), Speed = NumberRange.new(0.8, 1.8), Acceleration = Vector3.new(0, 1.4, 0), Drag = 1,
			SpreadAngle = Vector2.new(18, 18), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-50, 50), Rate = 0,
			Enabled = true, EmissionDirection = Enum.NormalId.Front, ZOffset = 6,
		})
		wisp.Parent = att
		table.insert(eyes, { p = e, att = att, rel = CFrame.new(s * 0.42 * S, 0.15 * S, -0.94 * S), bloom = bloom, core = core, wisp = wisp })
	end
	-- the glare across both eyes: a FaceCamera beam (soft line) + a lens glare + a star flash, on a host between the eyes
	local glareHost = part(body, Vector3.one * 0.2, head.CFrame, BLACK, Enum.Material.SmoothPlastic)
	glareHost.Transparency = 1
	local gA, gB = Instance.new("Attachment"), Instance.new("Attachment")
	gA.Position, gB.Position = Vector3.new(-5.5, 0, 0), Vector3.new(5.5, 0, 0)
	gA.Parent, gB.Parent = glareHost, glareHost
	local streak = Instance.new("Beam")
	streak.Attachment0, streak.Attachment1 = gA, gB
	streak.Texture = GLOW
	streak.FaceCamera, streak.LightEmission, streak.LightInfluence = true, 1, 0
	streak.Width0, streak.Width1, streak.Segments, streak.ZOffset = 0.35, 0.35, 20, 7
	streak.TextureMode, streak.TextureLength, streak.TextureSpeed = Enum.TextureMode.Stretch, 1, 0
	streak.Color = ColorSequence.new(EYE_GLARE)
	streak.Transparency = NumberSequence.new(1)
	streak.Parent = glareHost
	local gC = Instance.new("Attachment")
	gC.Parent = glareHost
	local lens = emitter({ Texture = LENS, Color = ColorSequence.new(Color3.fromRGB(200, 150, 255)), Size = seq(5), Lifetime = NumberRange.new(0.15), ZOffset = 7.5, Speed = NumberRange.new(0) })
	lens.Parent = gC
	local star = emitter({ Texture = STAR, Color = ColorSequence.new(EYE_CORE, EYE_GLARE), Size = NumberSequence.new(3, 9),
		Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.45), ZOffset = 7.6, Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360) })
	star.Parent = gC
	local eyeLight = Instance.new("PointLight")
	eyeLight.Color, eyeLight.Range, eyeLight.Brightness, eyeLight.Shadows = EYE_GLARE, 12, 0, false
	eyeLight.Parent = gC

	-- the glow plate behind it: the only thing lit, so the giant reads as a black cut-out
	-- (a flat plate showed hard box edges: slats on the back half of the glass, so the glow fills the tube edge to edge)
	local backs = {}
	for k = 0, 13 do
		local a = math.rad(8 + k * (164 / 13))
		local rr = R - 0.45
		local pnt = Vector3.new(CEN.X + math.cos(a) * rr, (Y0 + 0.4 + Y0 + 26.6) / 2, CEN.Z + math.sin(a) * rr) -- (base cap to the top band)
		table.insert(backs, part(root, Vector3.new(2 * math.pi * rr / 26 + 0.1, 26.2, 0.1), CFrame.lookAt(pnt, Vector3.new(CEN.X, pnt.Y, CEN.Z)), BLACK, Enum.Material.Neon))
	end

	-- ---- wires: umbilicals from the top cap into its back, head and arms; cap to ceiling; feed pipes
	for k = 1, 9 do
		local a = math.pi * (k - 0.5) / 9 -- (the back half: none cross its face)
		local from = CEN + Vector3.new(math.cos(a) * (R - 1.5), Y1 - F - 0.1, math.sin(a) * (R - 1.5))
		local tg = { Vector3.new(0, 3.6, 0.6), Vector3.new(-0.6, 0.8, 0.95), Vector3.new(0.6, 0.8, 0.95), Vector3.new(-2.0, 1.0, 0.4),
			Vector3.new(2.0, 1.0, 0.4), Vector3.new(0, -1.6, 0.9), Vector3.new(0.3, 3.2, 0.2), Vector3.new(-0.9, 2.6, 0.5), Vector3.new(0.9, -0.4, 0.9) }
		cable(root, from, BC + tg[k] * S, 1.5 + rng:NextNumber(0, 2), 0.2 + rng:NextNumber(0, 0.12), BLACK, 12)
	end
	for k = 1, 12 do -- cap to the ceiling
		local a = (k / 12) * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local from = CEN + Vector3.new(math.cos(a) * (R - 1), Y1 + 2.6 - F, math.sin(a) * (R - 1))
		local to = CEN + Vector3.new(math.cos(a) * rng:NextNumber(10, 20), TOP - F - 0.2, math.sin(a) * rng:NextNumber(10, 20))
		cable(root, from, to, rng:NextNumber(1, 3), rng:NextNumber(0.22, 0.4), RUBBER, 12)
	end
	for k = 1, 4 do
		local a = k / 4 * math.pi * 2 + 0.4
		cyl(root, 0.55, TOP - (Y1 + 6), Y1 + 6, STEEL, Enum.Material.Metal, CEN + Vector3.new(math.cos(a) * 1.8, 0, math.sin(a) * 1.8))
	end

	-- ---- light: low; the liquid glow, a faint underlight; the alarm beacon on the cap (off until it wakes)
	local function host(cf: CFrame, size: Vector3): Part
		local h = part(root, size, cf, BLACK, Enum.Material.SmoothPlastic)
		h.Transparency = 1
		return h
	end
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness, glow.Shadows = LIQ, 26, 0.4, false
	glow.Parent = host(CFrame.new(CEN + Vector3.new(0, 18, R - 2)), Vector3.one * 0.2)
	local beaconHost = host(CFrame.new(CEN + Vector3.new(0, Y1 + 2.6 - F + 0.6, -(R - 0.6))), Vector3.one * 0.2)
	local dome = part(root, Vector3.new(1.1, 0.9, 1.1), beaconHost.CFrame, Color3.fromRGB(70, 12, 10), Enum.Material.Neon, Enum.PartType.Ball)
	local beam = Instance.new("SpotLight")
	beam.Color, beam.Range, beam.Angle, beam.Brightness, beam.Shadows = Color3.fromRGB(255, 40, 30), 40, 40, 0, false
	beam.Face = Enum.NormalId.Front
	beam.Parent = beaconHost

	-- ---- VFX in the liquid: bubbles, a churn, a breath stream, floor mist, a torn cable
	local bubbles = Fx.emitter({
		Texture = BUBBLE, Color = ColorSequence.new(Color3.fromRGB(110, 170, 140)), LightEmission = 0.25, LightInfluence = 0.2,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.14), NumberSequenceKeypoint.new(0.7, 0.36), NumberSequenceKeypoint.new(1, 0.42) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(0.1, 0.3), NumberSequenceKeypoint.new(0.85, 0.4), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(5.5, 7), Speed = NumberRange.new(3, 4.4), Acceleration = Vector3.new(0, 0.6, 0),
		SpreadAngle = Vector2.new(6, 6), Rate = 34, Enabled = true, Shape = Enum.ParticleEmitterShape.Cylinder,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, EmissionDirection = Enum.NormalId.Top, Drag = 0.2,
	})
	bubbles.Parent = host(CFrame.new(CEN + Vector3.new(0, Y0 - F + 0.3, 0)), Vector3.new(2 * R - 1.4, 0.2, 2 * R - 1.4))
	local mouth = bubbles:Clone()
	mouth.Rate, mouth.SpreadAngle, mouth.Lifetime = 8, Vector2.new(3, 3), NumberRange.new(1.6, 2)
	mouth.Shape = Enum.ParticleEmitterShape.Box
	local mouthHost = host(CFrame.new(BC), Vector3.new(0.4, 0.1, 0.4))
	mouth.Parent = mouthHost
	local churn = Fx.emitter({
		Texture = MIST, Color = ColorSequence.new(Color3.fromRGB(50, 130, 90)), LightEmission = 0.25, LightInfluence = 0,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 5) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.88), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(6, 8), Speed = NumberRange.new(1.6, 2.6), Rate = 4, Enabled = true, Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-12, 12), Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
	})
	churn.Parent = host(CFrame.new(CEN + Vector3.new(0, Y0 - F + 1, 0)), Vector3.new(R, 0.2, R))
	local floorMist = Fx.emitter({
		Texture = MIST, Color = ColorSequence.new(Color3.fromRGB(120, 150, 135)), LightInfluence = 0.5,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 5), NumberSequenceKeypoint.new(1, 10) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.84), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(6, 9), Speed = NumberRange.new(0.6, 1.2), Rate = 4, Enabled = true, Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-6, 6), SpreadAngle = Vector2.new(80, 80), EmissionDirection = Enum.NormalId.Top,
	})
	floorMist.Parent = host(CFrame.new(CEN + Vector3.new(0, 0.4, 0)), Vector3.new(26, 0.2, 26))
	local tornAt = CEN + Vector3.new(-(R + 4), 0.5, -(R - 1))
	cable(root, CEN + Vector3.new(-(R + 1), 2.2, -(R - 3)), tornAt, 0.8, 0.22, RUBBER, 8)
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

	-- cracks on the front glass (hidden until it wakes): a few jagged white lines from one impact point
	local cracks = {}
	do
		-- (an even radial star read as a drawing: uneven spokes, kinked, thinning, a few short side forks)
		local a0 = math.rad(256)
		local hit = Vector3.new(CEN.X + math.cos(a0) * (R + 0.05), BC.Y - 5.5, CEN.Z + math.sin(a0) * (R + 0.05))
		local n = 7
		for k = 1, n do
			local ang = (k / n) * math.pi * 2 + rng:NextNumber(-0.4, 0.4)
			local dir = Vector3.new(math.cos(ang), math.sin(ang), 0)
			local p0 = hit
			local th = rng:NextNumber(0.05, 0.09)
			for j = 1, rng:NextInteger(2, 4) do
				local len = rng:NextNumber(0.5, 1.8) * (1.3 - j * 0.15)
				dir = (dir + Vector3.new(rng:NextNumber(-0.6, 0.6), rng:NextNumber(-0.6, 0.6), 0)).Unit
				local p1 = p0 + dir * len
				local cp = part(root, Vector3.new(th, th, len), CFrame.lookAt((p0 + p1) / 2, p1), Color3.fromRGB(200, 220, 214), Enum.Material.Neon)
				cp.Transparency = 1
				table.insert(cracks, { p = cp, at = k * 0.02 + j * 0.06 })
				if rng:NextNumber() < 0.4 then
					local fd = (dir + Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), 0)).Unit
					local f1 = p1 + fd * len * 0.45
					local fp = part(root, Vector3.new(th * 0.6, th * 0.6, len * 0.45), CFrame.lookAt((p1 + f1) / 2, f1), Color3.fromRGB(200, 220, 214), Enum.Material.Neon)
					fp.Transparency = 1
					table.insert(cracks, { p = fp, at = k * 0.02 + j * 0.06 + 0.05 })
				end
				p0 = p1
				th *= 0.75
			end
		end
	end
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "VaultTubeGlare"
	tint.Parent = Lighting

	-- ---- the sound bed (Config/Sounds Tube*): drone, sub rumble, bubbling and whispers swell with the zoom; a heartbeat
	-- that quickens; metal groans; the wake = a sting, a deep shriek over a bellow, the glass cracking, one klaxon
	local loops = {}
	for _, n in { "TubeDrone", "TubeRumble", "TubeBubbles", "TubeWhisper" } do
		local snd = Sfx.loop(n)
		if snd then
			loops[n] = { s = snd, v = snd.Volume }
			snd.Volume = 0
		end
	end
	local self: any = { head = head.Position, punch = 0 }
	local nextSpark = 0.6
	local nextBeat, nextCreak = 1.2, 0.8
	local woke, slit, flick, wokeAt = false, false, false, 0
	local lastEyes = 0

	function self.update(l: number, dt: number, st: { zoom: number, eyes: number, outline: number })
		local eyesK = st.eyes
		local lift = math.clamp((eyesK - 0.4) / 0.6, 0, 1)
		-- hung in the liquid: a slow drift + sway; it twitches when the eyes slit; the head comes up as it wakes
		local bob = math.sin(l * 1.1) * 0.25
		local twitch = if slit and not woke then math.sin(l * 31) * 0.4 * math.max(0, 1 - (l % 1.7) * 3) else 0
		local sway = CFrame.Angles(math.rad(1.2) * math.sin(l * 0.7), math.rad(1.5) * math.sin(l * 0.45) + math.rad(twitch), math.rad(1) * math.sin(l * 0.6 + 1))
		local base = CFrame.new(BC + Vector3.new(0, bob, 0)) * sway
		for _, pc in pieces do
			pc.p.CFrame = base * pc.off
		end
		head.CFrame = base * HEAD_OFF * CFrame.Angles(math.rad(14) * lift, 0, 0)
		for _, e in eyes do
			e.p.CFrame = head.CFrame * e.rel
		end
		mask.CFrame = head.CFrame * MASK_REL
		glareHost.CFrame = head.CFrame * CFrame.new(0, 0.15 * S, -1.2 * S)
		mouthHost.CFrame = head.CFrame * CFrame.new(0, -0.6 * S, -1.2 * S)
		self.head = head.Position

		-- the eyes: a flicker, a slit (thin, dim purple), then WIDE: bloom + core + glare beam + lens glare
		local on = math.min(1, eyesK * 4)
		for i, e in eyes do
			local k = eyesK * (1 + 0.1 * math.noise(l * 9, i * 3))
			e.p.Color = Color3.fromRGB(8, 6, 12):Lerp(EYE_CORE, on)
			e.p.Size = Vector3.new(0.6 * S, 0.05 + 0.22 * lift * S, 0.06)
			e.bloom.Rate = if on > 0.02 then 60 else 0
			e.bloom.Size = seq(0.7 + 1.1 * k)
			e.bloom.Transparency = seq(1 - (0.22 * on + 0.3 * lift))
			local th = 0.05 + 0.2 * lift * S -- (a hairline slit -> an open eye)
			e.core.Width0, e.core.Width1 = th, th
			e.core.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 1 - on), NumberSequenceKeypoint.new(0.75, 1 - on), NumberSequenceKeypoint.new(1, 1) })
			e.wisp.Rate = 2 * on + 14 * lift
		end
		streak.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 1 - 0.5 * lift), NumberSequenceKeypoint.new(1, 1) })
		streak.Width0, streak.Width1 = 0.12 + 0.16 * lift, 0.12 + 0.16 * lift
		lens.Rate = if lift > 0.02 then 30 else 0
		lens.Transparency = seq(1 - 0.3 * lift)
		eyeLight.Brightness = 1.2 * on + 5 * lift

		-- the outline: only the plate behind lights (a black cut-out against it); the giant never gets light of its own
		local bc = BLACK:Lerp(Color3.fromRGB(60, 190, 130), st.outline):Lerp(Color3.fromRGB(110, 60, 210), 0.3 * lift * st.outline)
		for _, b in backs do
			b.Color = bc
		end
		liquid.Transparency = 0.12 + 0.4 * st.outline
		glow.Brightness = 0.35 + 0.4 * st.outline + 0.1 * math.sin(l * 2.1)
		surface.Transparency = 0.8 + 0.08 * math.sin(l * 1.7)
		ring.Transparency = 0.78 + 0.1 * math.sin(l * 2.1)
		tint.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(226, 206, 255), lift)
		tint.Contrast = 0.18 * lift
		tint.Brightness = -0.04 * st.zoom

		-- urgency on WIDE: the beacon spins, the glass cracks in, the camera punches (VaultEnding reads self.punch)
		if woke then
			local w = l - wokeAt
			beaconHost.CFrame = CFrame.new(beaconHost.Position) * CFrame.Angles(0, w * 7, 0) * CFrame.Angles(math.rad(-25), 0, 0)
			beam.Brightness = 6
			dome.Color = Color3.fromRGB(255, 50, 40)
			for _, c in cracks do
				c.p.Transparency = if w >= c.at then 0.55 else 1
			end
			self.punch = math.max(0, 1 - w / 0.35)
		end

		-- sound: the bed swells with the zoom, holds its breath under the scream
		local z = st.zoom
		for n, lp in loops do
			local v = if n == "TubeWhisper" then z * z elseif n == "TubeBubbles" then 0.6 + 0.4 * z else math.min(1, l / 0.8) * (0.45 + 0.55 * z)
			lp.s.Volume = lp.v * v
		end
		nextBeat -= dt
		if nextBeat <= 0 then
			local hb = Sfx.play("LowHeart")
			if hb then
				hb.Volume *= 0.5 + 0.7 * z
			end
			task.delay(0.22, function()
				local h2 = Sfx.play("LowHeart")
				if h2 then
					h2.Volume *= 0.35 + 0.5 * z
				end
			end)
			nextBeat = 1.3 - 0.75 * z
		end
		nextCreak -= dt
		if nextCreak <= 0 then
			local c = Sfx.play(if rng:NextNumber() < 0.5 then "AsylumSettle" else "MetalCreak")
			if c then
				c.Volume *= 0.8 + z
			end
			nextCreak = rng:NextNumber(1.1, 2.2)
		end
		if eyesK > 0.02 and lastEyes <= 0.02 and not flick then
			flick = true
			local g = Sfx.play("TubeSting")
			if g then
				g.Volume *= 0.5
			end
		end
		if eyesK >= 0.3 and not slit then
			slit = true
			Sfx.play("TubeBreath")
			for _, e in eyes do
				e.wisp:Emit(4)
			end
		end
		if lift > 0.05 and not woke then
			woke, wokeAt = true, l
			Sfx.play("TubeWake")
			Sfx.play("TubeWakeLow")
			Sfx.play("TubeSting")
			Sfx.play("TubeCrack")
			Sfx.play("TubeKlaxon")
			star:Emit(3)
			bubbles:Emit(120)
			mouth:Emit(30)
			for _, e in eyes do
				e.wisp:Emit(18)
			end
			for n, lp in loops do
				if n ~= "TubeRumble" then
					lp.v *= 0.55
				end
			end
		end
		lastEyes = eyesK

		nextSpark -= dt
		if nextSpark <= 0 then
			spark:Emit(rng:NextInteger(6, 14))
			sparkLight.Brightness = 3
			nextSpark = rng:NextNumber(0.7, 1.8)
		end
		sparkLight.Brightness = math.max(0, sparkLight.Brightness - dt * 18)
	end

	function self.release()
		for _, lp in loops do
			lp.s:Destroy()
		end
		tint:Destroy()
		for _, m in hidden do
			m.LocalTransparencyModifier = 0
		end
		root:Destroy()
	end

	return self
end

return VaultTube
