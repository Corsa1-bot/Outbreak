-- The core giant's body (Map 3, World/LabCore draws it): a posed-parts rig in body units (pelvis = root, ~15 units
-- sole to crown, x Config/LabCore Giant.Scale = ~53 studs). Blocky DAWN style shaped for the SILHOUETTE: hunched hump,
-- long arms (fingertips past the knees), a restraint harness (collar, chest bands, cuffs), feeding lines.
-- Two looks on the same parts: "shadow" (every piece black Neon = unlit, a cut-out against the glow; rounds 1-24) and
-- "born" (the breakout reveal: wet see-through pale-blue skin over darker insides, steel harness, glass shards stuck in
-- it, torn feeding tubes).
-- Motion: clips of spline keys per joint (monotone cubic Hermite: dawn-boss-anim), a base layer + one action layer
-- blended on top, procedural breath / sway / twitch / head look, and two-bone arm IK for hits that land on a point.
local Rig = {}

-- ============================================================ skeleton (body units)
local BONES = {
	{ "Hips", nil, Vector3.new(0, 0, 0) },
	{ "Waist", "Hips", Vector3.new(0, 1.0, 0) },
	{ "Chest", "Waist", Vector3.new(0, 1.5, 0.1) },
	{ "Neck", "Chest", Vector3.new(0, 2.5, -0.25) },
	{ "Head", "Neck", Vector3.new(0, 0.6, -0.2) },
	{ "ShL", "Chest", Vector3.new(-2.1, 1.9, 0.1) },
	{ "ElL", "ShL", Vector3.new(0, -3.4, 0) },
	{ "WrL", "ElL", Vector3.new(0, -3.4, 0) },
	{ "ShR", "Chest", Vector3.new(2.1, 1.9, 0.1) },
	{ "ElR", "ShR", Vector3.new(0, -3.4, 0) },
	{ "WrR", "ElR", Vector3.new(0, -3.4, 0) },
	{ "HipL", "Hips", Vector3.new(-0.9, -0.4, 0) },
	{ "KnL", "HipL", Vector3.new(0, -3.4, 0) },
	{ "AnL", "KnL", Vector3.new(0, -3.3, 0) },
	{ "HipR", "Hips", Vector3.new(0.9, -0.4, 0) },
	{ "KnR", "HipR", Vector3.new(0, -3.4, 0) },
	{ "AnR", "KnR", Vector3.new(0, -3.3, 0) },
}
Rig.BONES = BONES
local UPPER, LOWER = 3.4, 3.4

-- ============================================================ pieces: { bone, size, offset CFrame, kind }
-- kind: "skin" (body: shadow black / born pale skin), "inner" (born only: the darker insides seen through the skin),
-- "steel" (the harness), "shard" (born only: glass in its hide)
local PIECES = {}
local function add(bone: string, size: Vector3, off: CFrame, kind: string?)
	table.insert(PIECES, { bone = bone, size = size, off = off, kind = kind or "skin" })
end
local function A(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end
-- body
add("Hips", Vector3.new(2.8, 1.3, 1.7), CFrame.new(0, 0, 0.05))
add("Waist", Vector3.new(2.5, 1.7, 1.5), CFrame.new(0, 0.75, 0.05))
add("Chest", Vector3.new(3.1, 2.5, 1.85), CFrame.new(0, 1.1, 0.05))
add("Chest", Vector3.new(3.8, 1.15, 2.05), CFrame.new(0, 2.0, 0.15)) -- the shoulder mass
add("Chest", Vector3.new(2.3, 1.1, 1.2), CFrame.new(0, 2.25, 0.75) * A(-20, 0, 0)) -- the hump (silhouette)
add("Chest", Vector3.new(1.3, 0.9, 0.7), CFrame.new(0.5, 2.6, 0.85) * A(-35, 0, 12)) -- a growth off the hump (asymmetry)
add("Neck", Vector3.new(0.95, 1.1, 0.95), CFrame.new(0, 0.3, 0))
add("Head", Vector3.new(1.75, 1.85, 1.85), CFrame.new(0, 0.95, -0.1))
add("Head", Vector3.new(1.45, 0.65, 1.35), CFrame.new(0, 0.1, -0.35) * A(8, 0, 0)) -- jaw
add("Head", Vector3.new(1.9, 0.32, 0.45), CFrame.new(0, 1.2, -0.95)) -- brow ridge
for _, s in { -1, 1 } do
	local sh, el, wr = if s < 0 then "ShL" else "ShR", if s < 0 then "ElL" else "ElR", if s < 0 then "WrL" else "WrR"
	local hip, kn, an = if s < 0 then "HipL" else "HipR", if s < 0 then "KnL" else "KnR", if s < 0 then "AnL" else "AnR"
	add(sh, Vector3.new(1.45, 1.3, 1.45), CFrame.new(0, -0.3, 0)) -- deltoid
	add(sh, Vector3.new(1.1, UPPER, 1.1), CFrame.new(0, -UPPER / 2, 0))
	add(el, Vector3.new(0.95, LOWER, 0.95), CFrame.new(0, -LOWER / 2, 0))
	add(el, Vector3.new(1.05, 1.2, 1.05), CFrame.new(0, -0.7, 0.05)) -- forearm swell
	-- the hand: wrist -> fingertip 1.65 units = ~6 studs, about a player's height (lead #717 scale read)
	add(wr, Vector3.new(0.9, 0.95, 0.5), CFrame.new(0, -0.47, -0.05))
	for f = -1, 1 do
		add(wr, Vector3.new(0.17, 0.72, 0.17), CFrame.new(f * 0.26, -1.29, -0.08) * A(-6, 0, f * 5))
	end
	add(wr, Vector3.new(0.17, 0.6, 0.17), CFrame.new(-s * 0.42, -0.75, -0.25) * A(-20, 0, -s * 30)) -- thumb
	add(hip, Vector3.new(1.3, UPPER, 1.3), CFrame.new(0, -UPPER / 2, 0))
	add(kn, Vector3.new(1.1, 3.3, 1.1), CFrame.new(0, -1.65, 0))
	add(an, Vector3.new(1.05, 0.5, 1.75), CFrame.new(0, -0.12, -0.3))
	-- the insides (born): bone-dark cores in the limbs
	add(sh, Vector3.new(0.55, UPPER * 0.9, 0.55), CFrame.new(0, -UPPER / 2, 0), "inner")
	add(el, Vector3.new(0.45, LOWER * 0.9, 0.45), CFrame.new(0, -LOWER / 2, 0), "inner")
	add(hip, Vector3.new(0.65, UPPER * 0.9, 0.65), CFrame.new(0, -UPPER / 2, 0), "inner")
	add(kn, Vector3.new(0.5, 3.0, 0.5), CFrame.new(0, -1.65, 0), "inner")
	-- harness: cuffs + shoulder caps
	add(wr, Vector3.new(1.2, 0.5, 1.2), CFrame.new(0, 0.15, 0), "steel")
	add(el, Vector3.new(1.25, 0.35, 1.25), CFrame.new(0, -2.6, 0), "steel")
	add(an, Vector3.new(1.35, 0.45, 1.35), CFrame.new(0, 0.35, 0), "steel")
	add(sh, Vector3.new(1.7, 0.4, 1.7), CFrame.new(0, 0.3, 0) * A(0, 0, s * 12), "steel")
end
add("Chest", Vector3.new(2.0, 1.4, 1.6), CFrame.new(0, 1.2, 0.05), "inner") -- ribcage dark
add("Waist", Vector3.new(1.4, 1.2, 1.0), CFrame.new(0, 0.7, 0.05), "inner")
add("Head", Vector3.new(1.1, 1.1, 1.1), CFrame.new(0, 1.0, 0.0), "inner")
-- harness: the collar (4 plates round the neck), chest bands, a back plate with the feed sockets
for k = 0, 3 do
	add("Neck", Vector3.new(1.4, 0.45, 0.3), CFrame.new(0, 0.05, 0) * A(0, k * 90, 0) * CFrame.new(0, 0, 0.72), "steel")
end
add("Chest", Vector3.new(3.3, 0.32, 2.1), CFrame.new(0, 1.55, 0.05), "steel")
add("Chest", Vector3.new(3.25, 0.32, 2.05), CFrame.new(0, 0.45, 0.05), "steel")
add("Chest", Vector3.new(0.35, 2.3, 2.12), CFrame.new(0, 1.0, 0.05) * A(0, 0, 32), "steel") -- the X strap
add("Chest", Vector3.new(1.6, 1.8, 0.35), CFrame.new(0, 1.3, 1.05), "steel") -- back plate
add("Hips", Vector3.new(3.0, 0.4, 1.85), CFrame.new(0, 0.35, 0.05), "steel") -- belt
-- glass shards in its hide (born)
local SHARDS = {
	{ "Chest", Vector3.new(1.4, 2.45, 0.9), A(-30, 20, 15) }, { "Chest", Vector3.new(-1.2, 2.6, 0.7), A(-45, -10, -20) },
	{ "Chest", Vector3.new(0.3, 2.8, 1.0), A(-60, 0, 5) }, { "ShL", Vector3.new(-0.5, -1.2, 0.4), A(30, 0, -40) },
	{ "ShR", Vector3.new(0.6, -2.0, -0.3), A(-20, 30, 50) }, { "Head", Vector3.new(0.6, 1.7, 0.6), A(-30, 0, 20) },
	{ "Waist", Vector3.new(-0.9, 0.9, -0.7), A(40, 10, -10) }, { "HipR", Vector3.new(0.4, -1.0, -0.5), A(60, 0, 20) },
	{ "ElL", Vector3.new(0.3, -1.5, 0.4), A(-30, 0, 30) }, { "Chest", Vector3.new(-0.4, 1.6, -0.9), A(60, 20, 0) },
}
for _, s in SHARDS do
	add(s[1], Vector3.new(0.12, 0.9, 0.45), CFrame.new(s[2]) * s[3], "shard")
end
-- veins (born only): thin sick-green Neon strips just over the skin on the chest, arms and neck, pulsing with the heart
-- (0.042 body units = 0.15 studs; World/LabCore drives their Transparency off the beat)
local VW = 0.042
local VEINS = {
	-- chest front (z -0.9 = just over the 1.85-deep chest's face): a trunk up the sternum, branches out to the pecs
	{ "Chest", Vector3.new(0.15, 1.0, -0.9), Vector3.new(VW, 1.3, VW), A(0, 0, 8) },
	{ "Chest", Vector3.new(0.55, 1.65, -0.9), Vector3.new(VW, 0.9, VW), A(0, 0, -55) },
	{ "Chest", Vector3.new(-0.35, 1.5, -0.9), Vector3.new(VW, 1.0, VW), A(0, 0, 60) },
	{ "Chest", Vector3.new(-0.9, 0.9, -0.9), Vector3.new(VW, 0.8, VW), A(0, 0, -25) },
	{ "Waist", Vector3.new(0.2, 0.7, -0.72), Vector3.new(VW, 0.9, VW), A(0, 0, -12) },
	{ "Neck", Vector3.new(0.25, 0.35, -0.5), Vector3.new(VW, 0.8, VW), A(0, 0, 10) },
	{ "Head", Vector3.new(-0.35, 0.55, -1.04), Vector3.new(VW, 0.6, VW), A(0, 0, -20) },
}
for _, s in { -1, 1 } do
	local sh, el = if s < 0 then "ShL" else "ShR", if s < 0 then "ElL" else "ElR"
	table.insert(VEINS, { sh, Vector3.new(s * 0.12, -1.6, -0.58), Vector3.new(VW, 2.4, VW), A(0, 0, s * 6) })
	table.insert(VEINS, { sh, Vector3.new(-s * 0.2, -2.4, -0.58), Vector3.new(VW, 1.1, VW), A(0, 0, -s * 35) })
	table.insert(VEINS, { el, Vector3.new(0, -1.5, -0.5), Vector3.new(VW, 2.2, VW), A(0, 0, -s * 8) })
	table.insert(VEINS, { el, Vector3.new(s * 0.25, -2.4, -0.5), Vector3.new(VW, 0.9, VW), A(0, 0, s * 40) })
end
for _, v in VEINS do
	add(v[1], v[3], CFrame.new(v[2]) * v[4], "vein")
end

-- feeding sockets on the back (cables run from these: World/LabCore draws the lines)
Rig.SOCKETS = {
	{ "Chest", Vector3.new(-0.5, 1.8, 1.2) }, { "Chest", Vector3.new(0.5, 1.8, 1.2) }, { "Chest", Vector3.new(0, 0.9, 1.2) },
	{ "Head", Vector3.new(0, 1.3, 0.85) }, { "Chest", Vector3.new(-1.2, 2.3, 0.9) }, { "Chest", Vector3.new(1.2, 2.3, 0.9) },
}
-- chain points (the harness rings): collar back, both wrist cuffs
Rig.CHAIN = { L = { "WrL", Vector3.new(0, 0.15, 0) }, R = { "WrR", Vector3.new(0, 0.15, 0) }, Back = { "Chest", Vector3.new(0, 2.2, 1.0) } }

-- ============================================================ build
local BLACK = Color3.new(0, 0, 0)
-- born skin: deep blue-grey/black-teal, wet (lead #717: pale or mid grey read as a flat-lit toy, never pale)
local SKIN = Color3.fromRGB(20, 28, 33)
local INNER = Color3.fromRGB(26, 34, 44)
local STEEL = Color3.fromRGB(34, 32, 30) -- dark leather/steel harness
local VEIN = Color3.fromRGB(120, 255, 140)

function Rig.build(parent: Instance, S: number)
	local self: any = { S = S, parts = {}, list = {}, cfs = {}, look = "", veins = {} }
	local folder = Instance.new("Folder")
	folder.Name = "Giant"
	folder.Parent = parent
	self.folder = folder
	for i, pc in PIECES do
		local p = Instance.new("Part")
		p.Name = pc.bone .. "_" .. pc.kind
		p.Size = pc.size * S
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = folder
		self.parts[i] = { p = p, bone = pc.bone, off = CFrame.new(pc.off.Position * S) * pc.off.Rotation, kind = pc.kind }
		self.list[i] = p
		self.cfs[i] = CFrame.identity
		if pc.kind == "vein" then
			table.insert(self.veins, p)
		end
	end
	Rig.setLook(self, "shadow")
	return self
end

-- "shadow": black Neon (no light shows on it: a cut-out); "born": wet see-through skin over dark insides
function Rig.setLook(self, look: string)
	if self.look == look then
		return
	end
	self.look = look
	for _, e in self.parts do
		local p = e.p
		if look == "shadow" then
			p.Material, p.Color, p.Reflectance = Enum.Material.Neon, BLACK, 0
			p.Transparency = if e.kind == "inner" or e.kind == "shard" or e.kind == "vein" then 1 else 0
		elseif e.kind == "skin" then
			p.Material, p.Color, p.Reflectance, p.Transparency = Enum.Material.SmoothPlastic, SKIN, 0.14, 0 -- (0.2+ mirrored the sky: mid blue-grey up close)
		elseif e.kind == "inner" then
			p.Material, p.Color, p.Reflectance, p.Transparency = Enum.Material.SmoothPlastic, INNER, 0, 1 -- (opaque skin now)
		elseif e.kind == "vein" then
			p.Material, p.Color, p.Reflectance, p.Transparency = Enum.Material.Neon, VEIN, 0, 0.4
		elseif e.kind == "steel" then
			p.Material, p.Color, p.Reflectance, p.Transparency = Enum.Material.Metal, STEEL, 0.1, 0
		else -- shard
			p.Material, p.Color, p.Reflectance, p.Transparency = Enum.Material.Ice, Color3.fromRGB(190, 235, 240), 0.2, 0.35
		end
	end
end

-- ============================================================ clips (deg per joint; X = pitch: +X swings a hanging limb
-- FORWARD and tips the spine/head BACK; Z on the left arm: - = out; on the right: + = out)
local V = Vector3.new
local function pose(base: { [string]: Vector3 }?, over: { [string]: any }): { [string]: Vector3 }
	local out = {}
	for k, v in base or {} do
		out[k] = v
	end
	for k, v in over do
		out[k] = v
	end
	return out
end
local function mirror(p: { [string]: Vector3 }): { [string]: Vector3 }
	local out = {}
	for k, v in p do
		local m = string.gsub(string.gsub(string.gsub(k, "L$", "#"), "R$", "L"), "#", "R")
		if k == "Root" then
			out[k] = V(-v.X, v.Y, v.Z)
		else
			out[m] = V(v.X, -v.Y, -v.Z)
		end
	end
	return out
end
Rig.mirror = mirror

-- the held rest: hung in the column, head bowed, arms pinned, feet trailing
local HANG = {
	Hips = V(0, 0, 0), Waist = V(-7, 0, 0), Chest = V(-14, 0, 0), Neck = V(-18, 0, 0), Head = V(-16, 0, 0),
	ShL = V(14, 0, -9), ElL = V(26, 0, 0), WrL = V(10, 0, 0), ShR = V(12, 0, 10), ElR = V(30, 0, 0), WrR = V(6, 0, 2),
	HipL = V(6, 0, -2), KnL = V(-12, 0, 0), AnL = V(22, 0, 0), HipR = V(3, 0, 2), KnR = V(-8, 0, 0), AnR = V(26, 0, 0),
}
local STAND = { -- the free stance: hunched forward, knees bent, arms hanging in front, head up to look ahead
	Hips = V(0, 0, 0), Waist = V(-10, 0, 0), Chest = V(-16, 0, 0), Neck = V(6, 0, 0), Head = V(16, 0, 0),
	ShL = V(18, 0, 10), ElL = V(22, 0, 0), WrL = V(10, 0, 0), ShR = V(16, 0, -10), ElR = V(26, 0, 0), WrR = V(8, 0, 0),
	HipL = V(24, 0, -6), KnL = V(-38, 0, 0), AnL = V(14, 0, 0), HipR = V(22, 0, 6), KnR = V(-34, 0, 0), AnR = V(12, 0, 0),
	Root = V(0, 0, 0),
}
Rig.HANG, Rig.STAND = HANG, STAND

local C = {}
-- held base poses (loops)
C.Hang = { len = 7, loop = true, keys = {
	{ 0, HANG },
	{ 3.5, pose(HANG, { Head = V(-19, 2, 1), Chest = V(-8, 1, 0), ShL = V(4, 0, 5), ShR = V(6, 0, -4), Root = V(0, 0.08, 0) }) },
} }
C.Watch = { len = 6, loop = true, keys = {
	{ 0, pose(HANG, { Head = V(-6, 0, 0), Neck = V(-4, 0, 0), Chest = V(-6, 0, 0), ShL = V(6, 0, 6), ShR = V(6, 0, -6) }) },
	{ 3, pose(HANG, { Head = V(-4, 3, 0), Neck = V(-3, 0, 0), Chest = V(-5, 0, 0), ShL = V(7, 0, 7), ShR = V(7, 0, -7), Root = V(0, 0.06, 0) }) },
} }
C.Agitated = { len = 2.6, loop = true, keys = {
	{ 0, pose(HANG, { Head = V(-10, -4, 0), Chest = V(-8, -3, 0), ShL = V(10, 0, 2), ShR = V(12, 0, -2), ElL = V(30, 0, 0), ElR = V(34, 0, 0) }) },
	{ 0.9, pose(HANG, { Head = V(-6, 6, 3), Chest = V(-7, 4, 0), ShL = V(14, 0, 0), ShR = V(8, 0, -4), ElL = V(38, 0, 0), ElR = V(26, 0, 0) }) },
	{ 1.7, pose(HANG, { Head = V(-12, 0, -3), Chest = V(-9, 0, 1), ShL = V(8, 0, 3), ShR = V(14, 0, -1), ElL = V(28, 0, 0), ElR = V(38, 0, 0) }) },
} }
C.Track = C.Watch
C.Thrash = { len = 3.2, loop = true, keys = {
	{ 0, pose(HANG, { Head = V(-4, -14, 6), Chest = V(-4, -10, 4), ShL = V(30, 0, 10), ElL = V(60, 0, 0), ShR = V(10, 0, -12), ElR = V(30, 0, 0) }) },
	{ 0.8, pose(HANG, { Head = V(4, 6, -4), Chest = V(2, 4, -2), ShL = V(18, 0, 4), ElL = V(40, 0, 0), ShR = V(40, 0, -6), ElR = V(70, 0, 0) }) },
	{ 1.6, pose(HANG, { Head = V(-8, 14, -6), Chest = V(-6, 10, -4), ShL = V(8, 0, 10), ElL = V(26, 0, 0), ShR = V(34, 0, -10), ElR = V(64, 0, 0) }) },
	{ 2.4, pose(HANG, { Head = V(2, -4, 3), Chest = V(0, -3, 2), ShL = V(40, 0, 6), ElL = V(72, 0, 0), ShR = V(14, 0, -4), ElR = V(36, 0, 0) }) },
} }
C.Limp = { len = 8, loop = true, keys = {
	{ 0, pose(HANG, { Head = V(-46, 0, 9), Neck = V(-22, 0, 0), Chest = V(-15, 0, 4), Waist = V(-8, 0, 2), ShL = V(2, 0, 1), ShR = V(3, 0, -1), ElL = V(4, 0, 0), ElR = V(5, 0, 0), KnL = V(-18, 0, 0), KnR = V(-15, 0, 0) }) },
	{ 4, pose(HANG, { Head = V(-44, 2, 11), Neck = V(-21, 0, 0), Chest = V(-14, 1, 5), Waist = V(-8, 0, 2), ShL = V(2, 0, 2), ShR = V(3, 0, -2), ElL = V(5, 0, 0), ElR = V(5, 0, 0), KnL = V(-17, 0, 0), KnR = V(-16, 0, 0), Root = V(0.05, 0.04, 0) }) },
} }
local AWAKE = pose(HANG, { Head = V(4, 0, 0), Neck = V(-2, 0, 0), Chest = V(0, 0, 0), Waist = V(-2, 0, 0), ShL = V(10, 0, -10), ShR = V(10, 0, 10), ElL = V(26, 0, 0), ElR = V(24, 0, 0), WrL = V(-10, 0, 0), WrR = V(-10, 0, 0) })
C.Awake = { len = 4.4, loop = true, keys = {
	{ 0, AWAKE },
	{ 2.2, pose(AWAKE, { Chest = V(3, 0, 0), Head = V(6, 0, 0), ShL = V(11, 0, -12), ShR = V(11, 0, 12), Root = V(0, 0.1, 0) }) },
} }
-- palms on the glass (World/LabCore IKs both hands to the glass: these are the FK under it)
local PUSH = pose(HANG, { Head = V(-10, 0, 0), Neck = V(-6, 0, 0), Chest = V(-14, 0, 0), Waist = V(-8, 0, 0), ShL = V(60, 0, -14), ShR = V(60, 0, 14), ElL = V(50, 0, 0), ElR = V(50, 0, 0), WrL = V(-60, 0, 0), WrR = V(-60, 0, 0), KnL = V(-20, 0, 0), KnR = V(-24, 0, 0) })
C.Push = { len = 3, loop = true, keys = {
	{ 0, PUSH },
	{ 1.5, pose(PUSH, { Chest = V(-18, 2, 0), Head = V(-14, -3, 2), Root = V(0, 0, -0.12) }) },
} }
C.Dark = C.Limp

-- fight base poses
C.Idle = { len = 3.4, loop = true, keys = {
	{ 0, STAND },
	{ 1.7, pose(STAND, { Chest = V(-13, 2, 0), Head = V(14, -3, 0), ShL = V(16, 0, 12), ShR = V(14, 0, -12), Root = V(0, 0.15, 0) }) },
} }
do -- walk: a heavy lurch, 2.6 s a cycle (left plant 0, right plant 1.3)
	local W = 2.6
	local function step(l: number)
		local s = if l > 0 then 1 else -1
		return pose(STAND, {
			HipL = V(24 + 26 * s, 0, -6), KnL = V(-38 - (if s < 0 then 34 else 4), 0, 0), AnL = V(14 + 10 * s, 0, 0),
			HipR = V(22 - 26 * s, 0, 6), KnR = V(-34 - (if s > 0 then 34 else 4), 0, 0), AnR = V(12 - 10 * s, 0, 0),
			ShL = V(18 - 22 * s, 0, 10), ShR = V(16 + 22 * s, 0, -10), Chest = V(-16, 8 * s, -3 * s), Waist = V(-10, -5 * s, 2 * s),
			Head = V(16, -6 * s, 2 * s), Root = V(0.25 * s, -0.25, 0),
		})
	end
	local mid = pose(STAND, { Root = V(0, 0.35, 0), Chest = V(-15, 0, 0) })
	C.Walk = { len = W, loop = true, keys = { { 0, step(1) }, { W * 0.25, mid }, { W * 0.5, step(-1) }, { W * 0.75, mid } } }
end
local CLIMB = pose(STAND, { Hips = V(-10, 0, 0), Waist = V(-14, 0, 0), Chest = V(-12, 0, 0), Head = V(28, 0, 0), HipL = V(60, 0, -10), KnL = V(-80, 0, 0), HipR = V(30, 0, 10), KnR = V(-50, 0, 0) })
C.Climb = { len = 3.2, loop = true, keys = {
	{ 0, pose(CLIMB, { ShL = V(165, 0, -10), ElL = V(20, 0, 0), ShR = V(110, 0, 20), ElR = V(60, 0, 0), HipL = V(70, 0, -10), KnL = V(-90, 0, 0), HipR = V(24, 0, 10), KnR = V(-40, 0, 0), Chest = V(-12, -8, 0) }) },
	{ 1.6, pose(CLIMB, { ShL = V(110, 0, -20), ElL = V(60, 0, 0), ShR = V(165, 0, 10), ElR = V(20, 0, 0), HipL = V(24, 0, -10), KnL = V(-40, 0, 0), HipR = V(70, 0, 10), KnR = V(-90, 0, 0), Chest = V(-12, 8, 0) }) },
} }

-- one-shot actions: { len (or from the server AnimLen), keys, ik = { side = { from, to, hold, out } } in s }
local ROAR = pose(STAND, { Waist = V(4, 0, 0), Chest = V(14, 0, 0), Neck = V(12, 0, 0), Head = V(30, 0, 0), ShL = V(20, 0, -55), ElL = V(55, 0, 0), ShR = V(20, 0, 55), ElR = V(55, 0, 0), WrL = V(-20, 0, 0), WrR = V(-20, 0, 0) })
C.Roar = { len = 3.2, keys = {
	{ 0, pose(STAND, { Chest = V(-26, 0, 0), Head = V(4, 0, 0), ShL = V(30, 0, 4), ShR = V(30, 0, -4), Root = V(0, -0.3, 0) }) },
	{ 0.7, ROAR }, { 2.4, pose(ROAR, { Chest = V(16, 2, 1), Head = V(32, -4, 2) }) }, { 3.2, STAND },
} }
C.Pull = { len = 2.6, keys = {
	{ 0, STAND },
	{ 0.5, pose(STAND, { Chest = V(-28, 0, 0), Head = V(24, 0, 0), ShL = V(-35, 0, 12), ShR = V(-35, 0, -12), ElL = V(30, 0, 0), ElR = V(30, 0, 0), Root = V(0, -0.2, 0.4) }) },
	{ 1.4, pose(STAND, { Chest = V(-34, 5, 0), Head = V(30, -6, 0), ShL = V(-45, 0, 14), ShR = V(-40, 0, -14), ElL = V(26, 0, 0), ElR = V(34, 0, 0), Root = V(0, -0.3, 0.6) }) },
	{ 2.6, STAND },
} }
C.Stagger = { len = 1.8, keys = {
	{ 0, STAND },
	{ 0.25, pose(STAND, { Chest = V(-4, 22, 10), Head = V(4, 26, 14), ShL = V(40, 0, -30), ShR = V(-10, 0, 20), Root = V(0.4, -0.2, 0.3) }) },
	{ 1.0, pose(STAND, { Chest = V(-20, -8, -4), Head = V(10, -10, -6), Root = V(-0.1, -0.35, 0) }) },
	{ 1.8, STAND },
} }
-- slam (right hand; mirror for left): overhead by 1.0, down onto the point by the hit (IK), hold, back
local SLAM_UP = pose(STAND, { Chest = V(4, -14, -6), Waist = V(-4, -6, 0), Head = V(20, -6, 0), ShR = V(165, 0, 12), ElR = V(30, 0, 0), WrR = V(-10, 0, 0), ShL = V(30, 0, 18), ElL = V(30, 0, 0), Root = V(0, 0.2, 0.2) })
local SLAM_DOWN = pose(STAND, { Chest = V(-32, 8, 4), Waist = V(-16, 4, 0), Head = V(8, 4, 0), ShR = V(70, 0, 6), ElR = V(10, 0, 0), ShL = V(40, 0, 14), ElL = V(40, 0, 0), Root = V(0, -0.5, -0.3) })
C.Slam = { hit = "AnimLen-1.2", keys = {
	{ 0, STAND }, { 0.55, SLAM_UP }, { -1, SLAM_UP }, { 0, SLAM_DOWN }, { 0.55, SLAM_DOWN }, { 1.2, STAND },
}, ik = { R = true } }
local SMASH_UP = pose(STAND, { Chest = V(10, 0, 0), Head = V(26, 0, 0), ShL = V(170, 0, -8), ShR = V(170, 0, 8), ElL = V(36, 0, 0), ElR = V(36, 0, 0), Root = V(0, 0.4, 0.3) })
local SMASH_DOWN = pose(STAND, { Chest = V(-38, 0, 0), Waist = V(-18, 0, 0), Head = V(6, 0, 0), ShL = V(70, 0, -4), ShR = V(70, 0, 4), Root = V(0, -0.8, -0.4) })
C.Smash = { hit = "AnimLen-1.5", keys = { { 0, STAND }, { 0.8, SMASH_UP }, { -1, SMASH_UP }, { 0, SMASH_DOWN }, { 0.7, SMASH_DOWN }, { 1.5, STAND } }, ik = { L = true, R = true } }
-- swipe (right arm sweeping right to left = side "R"): wound out to the side, then across through the hit
local SW_OUT = pose(STAND, { Chest = V(-10, 38, 4), Waist = V(-6, 18, 0), Head = V(14, -10, 0), ShR = V(30, 0, 95), ElR = V(18, 0, 0), ShL = V(20, 0, 10) })
local SW_IN = pose(STAND, { Chest = V(-14, -42, -4), Waist = V(-8, -20, 0), Head = V(14, 12, 0), ShR = V(80, 40, 40), ElR = V(10, 0, 0), ShL = V(-10, 0, 20) })
C.Swipe = { hit = "AnimLen-1.3", keys = { { 0, STAND }, { 0.6, SW_OUT }, { -1, SW_OUT }, { 0.45, SW_IN }, { 1.3, STAND } } }
C.ClimbSlap = { hit = "AnimLen-1.2", keys = {
	{ 0, CLIMB }, { 0.6, pose(CLIMB, { ShR = V(170, 0, -20), ElR = V(20, 0, 0), ShL = V(150, 0, -10), Head = V(40, 30, 0), Chest = V(0, 30, 0) }) },
	{ -1, pose(CLIMB, { ShR = V(175, 0, -30), ElR = V(10, 0, 0), ShL = V(150, 0, -10), Head = V(40, 34, 0), Chest = V(2, 34, 0) }) },
	{ 0, pose(CLIMB, { ShR = V(120, 0, -60), ElR = V(10, 0, 0), ShL = V(150, 0, -10), Head = V(30, 40, 0), Chest = V(-4, 40, 0) }) },
	{ 1.2, CLIMB },
}, ik = { R = true } }
-- held one-shots
C.Bump = { hit = 1.0, keys = {
	{ 0, HANG },
	{ 0.7, pose(HANG, { Chest = V(4, 14, 0), ShR = V(40, 0, -10), ElR = V(100, 0, 0), Head = V(-8, 8, 0), Root = V(0, 0, 0.3) }) },
	{ 1.0, pose(HANG, { Chest = V(-14, -10, 0), ShR = V(80, 0, -6), ElR = V(20, 0, 0), Head = V(-16, -4, 0), Root = V(0, 0, -0.3) }) },
	{ 1.35, pose(HANG, { Chest = V(-12, -8, 0), ShR = V(74, 0, -6), ElR = V(24, 0, 0), Head = V(-18, -4, 0), Root = V(0, 0, -0.25) }) },
	{ 2.4, HANG },
}, ik = { R = true }, glass = true }
C.ColumnSlam = { hit = 1.5, keys = {
	{ 0, HANG },
	{ 1.0, pose(HANG, { Chest = V(10, 0, 0), Head = V(10, 0, 0), ShL = V(150, 0, -10), ShR = V(150, 0, 10), ElL = V(60, 0, 0), ElR = V(60, 0, 0), Root = V(0, 0.3, 0.4) }) },
	{ 1.5, pose(HANG, { Chest = V(-20, 0, 0), Head = V(-14, 0, 0), ShL = V(80, 0, -14), ShR = V(80, 0, 14), Root = V(0, -0.2, -0.3) }) },
	{ 2.0, pose(HANG, { Chest = V(-16, 0, 0), Head = V(-18, 0, 0), ShL = V(70, 0, -14), ShR = V(70, 0, 14), Root = V(0, -0.15, -0.25) }) },
	{ 2.9, HANG },
}, ik = { L = true, R = true }, glass = true }
C.Reach = { hit = 1.8, keys = {
	{ 0, PUSH },
	{ 1.2, pose(PUSH, { ShR = V(88, 0, 6), ElR = V(4, 0, 0), WrR = V(-10, 0, 0), Chest = V(-20, 0, 0), Head = V(-6, 0, 0), Root = V(0, 0, -0.6) }) },
	{ 4.2, pose(PUSH, { ShR = V(88, 0, 6), ElR = V(4, 0, 0), WrR = V(-10, 0, 0), Chest = V(-20, 0, 0), Head = V(-6, 0, 0), Root = V(0, 0, -0.6) }) },
	{ 5.4, PUSH },
} }
-- the breakout (s from breakout(); Config Fight.Breakout): pushing, straining, the blow-out, the drop, the roar
C.Breakout = { keys = {
	{ 0, pose(HANG, { Head = V(-30, 0, 0) }) },
	{ 0.8, pose(HANG, { Head = V(-26, 0, 0) }) },
	{ 1.8, pose(PUSH, { Head = V(2, 0, 0) }) },
	{ 3.6, pose(PUSH, { Chest = V(-4, 0, 0), Head = V(10, 0, 0), ShL = V(70, 0, -20), ShR = V(70, 0, 20) }) },
	{ 5.0, pose(PUSH, { Chest = V(-24, 0, 0), Head = V(-8, 0, 0), ShL = V(40, 0, -10), ShR = V(40, 0, 10), Root = V(0, 0, 0.6) }) },
	{ 5.3, pose(ROAR, { Chest = V(-6, 0, 0), ShL = V(95, 0, -40), ShR = V(90, 0, 44), ElL = V(45, 0, 0), ElR = V(40, 0, 0), WrL = V(-30, 0, 0), WrR = V(-30, 0, 0), Root = V(0, 0, -0.8) }) },
	{ 6.0, pose(STAND, { HipL = V(40, 0, -10), KnL = V(-70, 0, 0), HipR = V(38, 0, 10), KnR = V(-66, 0, 0), Chest = V(-30, 0, 0), Root = V(0, -1.4, 0) }) },
	{ 6.6, pose(STAND, { Chest = V(-24, 0, 0), Root = V(0, -0.6, 0) }) },
	{ 7.2, ROAR }, { 9.2, pose(ROAR, { Head = V(34, 6, 2) }) }, { 10, STAND },
} }
C.Death = { keys = {
	{ 0, STAND },
	{ 0.15, pose(STAND, { Head = V(-30, 0, 0), Neck = V(-14, 0, 0), Chest = V(-30, 0, 0), ShL = V(60, 0, -30), ShR = V(60, 0, 30), Root = V(0, -0.6, 0) }) },
	{ 0.9, pose(STAND, { Head = V(36, 10, 6), Chest = V(20, 6, 0), ShL = V(150, 0, -40), ShR = V(130, 0, 50), ElL = V(40, 0, 0), ElR = V(30, 0, 0), HipL = V(-10, 0, -10), KnL = V(-20, 0, 0) }) },
	{ 2.4, pose(STAND, { Head = V(20, 14, 10), Chest = V(10, 0, 0), ShL = V(170, 0, -60), ShR = V(160, 0, 70), ElL = V(20, 0, 0), ElR = V(20, 0, 0), HipL = V(30, 0, -14), KnL = V(-50, 0, 0), HipR = V(10, 0, 12), KnR = V(-20, 0, 0) }) },
	{ 3.6, pose(STAND, { Hips = V(0, 0, 0), Waist = V(0, 0, 0), Chest = V(0, 0, 0), Neck = V(0, 0, 0), Head = V(-10, 40, 0), ShL = V(160, 0, -80), ShR = V(150, 0, 85), ElL = V(10, 0, 0), ElR = V(16, 0, 0), HipL = V(10, 0, -16), KnL = V(-14, 0, 0), HipR = V(4, 0, 12), KnR = V(-10, 0, 0), AnL = V(0, 0, 0), AnR = V(0, 0, 0) }) },
} }
Rig.CLIPS = C

-- resolve a clip's keys: a key time of -1 = "the hit minus what follows" (the wind-up holds until the strike), times
-- after it are offsets from the hit. Returns { {t, pose} } in absolute seconds + the hit time.
local resolved = {}
function Rig.keys(name: string, len: number?): ({ any }, number?)
	local clip = C[name]
	if not clip then
		return {}, nil
	end
	local hit = clip.hit
	if type(hit) == "string" then
		local off = tonumber(string.match(hit, "AnimLen%-([%d%.]+)")) or 1
		hit = math.max(0.6, (len or 2) - off)
	end
	local cacheKey = name .. ":" .. tostring(hit)
	if resolved[cacheKey] then
		return resolved[cacheKey], hit
	end
	local out = {}
	local after = false
	for _, k in clip.keys do
		if k[1] == -1 then
			table.insert(out, { (hit :: number) - 0.18, k[2] })
			after = true
		elseif after then
			table.insert(out, { (hit :: number) + k[1], k[2] })
		else
			table.insert(out, { k[1], k[2] })
		end
	end
	resolved[cacheKey] = out
	return out, hit
end

-- monotone cubic Hermite between keys, per component (no overshoot at a turn: dawn-boss-anim)
local function tangent(p0: number, p1: number, p2: number, t0: number, t1: number, t2: number): number
	local d0, d1 = (p1 - p0) / math.max(t1 - t0, 1e-3), (p2 - p1) / math.max(t2 - t1, 1e-3)
	if d0 * d1 <= 0 then
		return 0
	end
	return (d0 + d1) / 2
end
local function herm(a: number, b: number, ma: number, mb: number, u: number, h: number): number
	local u2, u3 = u * u, u * u * u
	return (2 * u3 - 3 * u2 + 1) * a + (u3 - 2 * u2 + u) * h * ma + (-2 * u3 + 3 * u2) * b + (u3 - u2) * h * mb
end
local ZERO = Vector3.zero
function Rig.sample(keys: { any }, t: number, loop: number?): { [string]: Vector3 }
	local n = #keys
	local out = {}
	if n == 0 then
		return out
	end
	if loop then
		t = t % loop
	end
	if n == 1 or t <= keys[1][1] and not loop then
		for k, v in keys[1][2] do
			out[k] = v
		end
		return out
	end
	-- the segment
	local i = n
	for j = 1, n - 1 do
		if t < keys[j + 1][1] then
			i = j
			break
		end
	end
	local a, b, tA, tB
	local iPrev, iNext
	if loop then
		if t < keys[1][1] then
			i = n
		end
		a, b = keys[i], keys[(i % n) + 1]
		tA = a[1]
		tB = if i == n then keys[1][1] + loop else b[1]
		if i == n and t < keys[1][1] then
			t += loop
		end
		iPrev, iNext = keys[((i - 2) % n) + 1], keys[((i + 1) % n) + 1]
	else
		if i == n then
			for k, v in keys[n][2] do
				out[k] = v
			end
			return out
		end
		a, b = keys[i], keys[i + 1]
		tA, tB = a[1], b[1]
		iPrev, iNext = keys[math.max(1, i - 1)], keys[math.min(n, i + 2)]
	end
	local h = math.max(tB - tA, 1e-3)
	local u = math.clamp((t - tA) / h, 0, 1)
	local tP = if iPrev == a then tA - h else (if iPrev[1] > tA then iPrev[1] - (loop or 0) else iPrev[1])
	local tN = if iNext == b then tB + h else (if iNext[1] < tB then iNext[1] + (loop or 0) else iNext[1])
	local seen = {}
	for _, src in { a[2], b[2] } do
		for k in src do
			if not seen[k] then
				seen[k] = true
				local pa, pb = a[2][k] or ZERO, b[2][k] or ZERO
				local pp, pn = iPrev[2][k] or pa, iNext[2][k] or pb
				local x = herm(pa.X, pb.X, tangent(pp.X, pa.X, pb.X, tP, tA, tB), tangent(pa.X, pb.X, pn.X, tA, tB, tN), u, h)
				local y = herm(pa.Y, pb.Y, tangent(pp.Y, pa.Y, pb.Y, tP, tA, tB), tangent(pa.Y, pb.Y, pn.Y, tA, tB, tN), u, h)
				local z = herm(pa.Z, pb.Z, tangent(pp.Z, pa.Z, pb.Z, tP, tA, tB), tangent(pa.Z, pb.Z, pn.Z, tA, tB, tN), u, h)
				out[k] = Vector3.new(x, y, z)
			end
		end
	end
	return out
end

function Rig.blend(a: { [string]: Vector3 }, b: { [string]: Vector3 }, w: number): { [string]: Vector3 }
	if w <= 0 then
		return a
	elseif w >= 1 then
		return b
	end
	local out = {}
	for k, v in a do
		out[k] = v:Lerp(b[k] or v, w)
	end
	for k, v in b do
		if not out[k] then
			out[k] = v * w
		end
	end
	return out
end

-- ============================================================ solve: pose -> world CFrames per bone
function Rig.solve(self, root: CFrame, p: { [string]: Vector3 }): { [string]: CFrame }
	local S = self.S
	local w = {}
	local r = p.Root or ZERO
	local rr = p.RootRot or ZERO
	local base = root * CFrame.new(r * S) * CFrame.Angles(math.rad(rr.X), math.rad(rr.Y), math.rad(rr.Z))
	for _, b in BONES do
		local name, parent, at = b[1], b[2], b[3]
		local a = p[name] or ZERO
		local pcf = if parent then w[parent] else base
		w[name] = pcf * CFrame.new(at * S) * CFrame.Angles(math.rad(a.X), math.rad(a.Y), math.rad(a.Z))
	end
	return w
end

-- two-bone arm IK: puts the wrist on `target` (world), elbow bent toward `pole`; blended with the FK by k (0..1)
function Rig.armIK(self, w: { [string]: CFrame }, side: string, target: Vector3, pole: Vector3, k: number)
	if k <= 0 then
		return
	end
	local S = self.S
	local sh, el, wr = "Sh" .. side, "El" .. side, "Wr" .. side
	local a, b = UPPER * S, LOWER * S
	local sp = w[sh].Position
	local to = target - sp
	local d = math.clamp(to.Magnitude, 0.2 * (a + b), (a + b) * 0.995)
	local dir = to.Unit
	local cosA = math.clamp((a * a + d * d - b * b) / (2 * a * d), -1, 1)
	local n = dir:Cross(pole)
	if n.Magnitude < 1e-3 then
		n = dir:Cross(Vector3.yAxis)
	end
	n = n.Unit
	local upperDir = CFrame.fromAxisAngle(n, math.acos(cosA)) * dir
	local elbow = sp + upperDir * a
	local foreDir = (sp + dir * d - elbow).Unit
	local function boneCF(pos: Vector3, down: Vector3, ref: CFrame): CFrame
		local up = -down
		local right = ref.LookVector:Cross(up)
		if right.Magnitude < 1e-3 then
			right = ref.RightVector
		end
		right = right.Unit
		local back = right:Cross(up).Unit
		return CFrame.fromMatrix(pos, right, up, back)
	end
	local shIK = boneCF(sp, upperDir, w[sh])
	local elIK = boneCF(elbow, foreDir, w[el])
	local wrRel = w[el]:ToObjectSpace(w[wr])
	w[sh] = w[sh]:Lerp(shIK, k)
	w[el] = w[el]:Lerp(elIK, k)
	w[wr] = w[el] * wrRel
end

-- place every piece from the solved bones (BulkMoveTo: one call for the whole body)
function Rig.place(self, w: { [string]: CFrame })
	for i, e in self.parts do
		self.cfs[i] = w[e.bone] * e.off
	end
	workspace:BulkMoveTo(self.list, self.cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

-- the lowest sole height (for planting a standing pose on the floor)
function Rig.sole(self, w: { [string]: CFrame }): number
	local S = self.S
	local l = (w.AnL * CFrame.new(0, -0.37 * S, 0)).Position.Y
	local r = (w.AnR * CFrame.new(0, -0.37 * S, 0)).Position.Y
	return math.min(l, r)
end

function Rig.point(w: { [string]: CFrame }, bone: string, off: Vector3, S: number): Vector3
	return (w[bone] * CFrame.new(off * S)).Position
end

return Rig
