-- The Warden's Key (Map 2 exit, Config/WardenKey) built from Parts: one old asylum master key in four pieces.
-- Key frame (scale 1, ~3.3 long): X along the key (bow at 0, tip at +3.3), Y up (the bit's teeth hang down), Z = the
-- flat faces' normal. Pieces sit at their place in the whole key, so the jig / cutscene key is the pieces together.
--   Seal  = the bow: a brass disc with a beaded iron rim, the Warden's crossed-keys crest and a dark socket at its heart
--   Chip  = the collar under the bow: an iron housing with a keycard chip (green board, gold contacts, red LED) on each face
--   Blade = the shaft and bit: an iron shaft, brass shoulder + tip, a bit with three cut teeth
--   Core  = a glowing orange cell in a brass cage that fills the bow's socket
-- KeyParts.build(piece, scale) -> Model: one piece centred on its own middle (PrimaryPart "Root" there).
-- KeyParts.key(have, scale) -> Model: the pieces in `have` ({ Blade = true, ... }) assembled; Root at the bow centre
--   (the key's frame), attr Tip = the tip's offset along +X. Every part anchored, no collision / query / touch.
local KeyParts = {}

local IRON = Color3.fromRGB(88, 92, 98)
local DARK_IRON = Color3.fromRGB(58, 61, 66)
local BRASS = Color3.fromRGB(138, 110, 56) -- the vault door's brass (Blackwell VaultDoor_C5)
local DEEP_BRASS = Color3.fromRGB(104, 87, 53)
local PALE_BRASS = Color3.fromRGB(176, 138, 70)
local BEAD = Color3.fromRGB(62, 58, 52)
local SOCKET = Color3.fromRGB(14, 12, 12)
local BOARD = Color3.fromRGB(22, 44, 32)
local GOLD = Color3.fromRGB(214, 172, 74)
local LED = Color3.fromRGB(255, 40, 30)
KeyParts.GLOW = Color3.fromRGB(255, 118, 36) -- deep orange (pale amber neon reads lime under the grading)

local ZAXIS = CFrame.Angles(0, math.pi / 2, 0) -- a cylinder's axis (its X) turned onto Z

-- spec: { name, shape ("Block" | "Cyl"), size, cframe (key frame), colour, material?, extra props? }
local SPECS = {}
local CENTRE = { Seal = Vector3.zero, Chip = Vector3.new(0.95, 0, 0), Blade = Vector3.new(2.22, -0.15, 0), Core = Vector3.zero }

do
	local S = {}
	table.insert(S, { "Disc", "Cyl", Vector3.new(0.16, 1.24, 1.24), ZAXIS, BRASS })
	table.insert(S, { "Face", "Cyl", Vector3.new(0.22, 0.88, 0.88), ZAXIS, DEEP_BRASS })
	for k = 0, 13 do
		local a = k * math.pi * 2 / 14
		table.insert(S, { "Bead", "Block", Vector3.new(0.13, 0.13, 0.22), CFrame.Angles(0, 0, a) * CFrame.new(0.6, 0, 0), BEAD })
	end
	for _, a in { 45, -45 } do -- the crest: two crossed keys (bars) under the socket
		table.insert(S, { "Crest", "Block", Vector3.new(0.66, 0.07, 0.25), CFrame.Angles(0, 0, math.rad(a)), PALE_BRASS })
	end
	table.insert(S, { "SocketRing", "Cyl", Vector3.new(0.3, 0.44, 0.44), ZAXIS, DARK_IRON })
	table.insert(S, { "Socket", "Cyl", Vector3.new(0.31, 0.27, 0.27), ZAXIS, SOCKET, Enum.Material.SmoothPlastic })
	table.insert(S, { "Neck", "Block", Vector3.new(0.3, 0.24, 0.16), CFrame.new(0.68, 0, 0), BRASS })
	SPECS.Seal = S
end
do
	local S = {}
	table.insert(S, { "Housing", "Block", Vector3.new(0.36, 0.38, 0.24), CFrame.new(0.95, 0, 0), DARK_IRON })
	for _, z in { -1, 1 } do
		table.insert(S, { "Board", "Block", Vector3.new(0.3, 0.3, 0.03), CFrame.new(0.95, 0, z * 0.13), BOARD, Enum.Material.SmoothPlastic })
		for _, y in { -0.06, 0.06 } do
			for _, x in { -0.08, 0, 0.08 } do
				table.insert(S, { "Contact", "Block", Vector3.new(0.055, 0.09, 0.014), CFrame.new(0.95 + x, y - 0.02, z * 0.148), GOLD, Enum.Material.Metal, { Reflectance = 0.25 } })
			end
		end
		table.insert(S, { "Led", "Block", Vector3.new(0.045, 0.045, 0.02), CFrame.new(1.06, 0.115, z * 0.15), LED, Enum.Material.Neon })
	end
	SPECS.Chip = S
end
do
	local S = {}
	table.insert(S, { "Shoulder", "Cyl", Vector3.new(0.1, 0.3, 0.3), CFrame.new(1.18, 0, 0), BRASS })
	table.insert(S, { "Shaft", "Cyl", Vector3.new(2.0, 0.17, 0.17), CFrame.new(2.23, 0, 0), IRON })
	table.insert(S, { "TipCap", "Cyl", Vector3.new(0.07, 0.21, 0.21), CFrame.new(3.26, 0, 0), BRASS })
	table.insert(S, { "Bit", "Block", Vector3.new(0.52, 0.4, 0.08), CFrame.new(2.96, -0.27, 0), IRON })
	for _, t in { { 2.77, 0.16 }, { 2.94, 0.27 }, { 3.12, 0.12 } } do
		table.insert(S, { "Tooth", "Block", Vector3.new(0.11, t[2], 0.08), CFrame.new(t[1], -0.47 - t[2] / 2, 0), IRON })
	end
	table.insert(S, { "Ward", "Block", Vector3.new(0.07, 0.2, 0.086), CFrame.new(2.86, -0.3, 0), SOCKET, Enum.Material.SmoothPlastic })
	SPECS.Blade = S
end
do
	local S = {}
	table.insert(S, { "Glow", "Cyl", Vector3.new(0.56, 0.24, 0.24), ZAXIS, KeyParts.GLOW, Enum.Material.Neon })
	for k = 0, 3 do
		local a = k * math.pi / 2
		table.insert(S, { "Cage", "Block", Vector3.new(0.035, 0.035, 0.52), CFrame.new(math.cos(a) * 0.15, math.sin(a) * 0.15, 0), DEEP_BRASS })
	end
	for _, z in { -0.28, 0.28 } do
		table.insert(S, { "Cap", "Cyl", Vector3.new(0.04, 0.3, 0.3), CFrame.new(0, 0, z) * ZAXIS, BRASS })
	end
	SPECS.Core = S
end

local function make(model: Model, spec, frame: CFrame, scale: number)
	local p = Instance.new("Part")
	p.Name = spec[1]
	p.Shape = if spec[2] == "Cyl" then Enum.PartType.Cylinder else Enum.PartType.Block
	p.Size = spec[3] * scale
	local cf = spec[4]
	p.CFrame = frame * (CFrame.new(cf.Position * scale) * cf.Rotation)
	p.Color = spec[5]
	p.Material = spec[6] or Enum.Material.Metal
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in spec[7] or {} do
		p[k] = v
	end
	p.Parent = model
	return p
end

local function root(model: Model, cf: CFrame): Part
	local r = Instance.new("Part")
	r.Name = "Root"
	r.Size = Vector3.one * 0.2
	r.Transparency = 1
	r.Anchored, r.CanCollide, r.CanQuery, r.CanTouch = true, false, false, false
	r.CFrame = cf
	r.Parent = model
	model.PrimaryPart = r
	return r
end

local function coreLight(model: Model, scale: number)
	local glow = model:FindFirstChild("Glow")
	if glow then
		local l = Instance.new("PointLight")
		l.Color, l.Brightness, l.Range, l.Shadows = KeyParts.GLOW, 1.2, math.clamp(4 * scale, 4, 10), false
		l.Parent = glow
	end
end

function KeyParts.build(piece: string, scale: number?): Model
	scale = scale or 1
	local m = Instance.new("Model")
	m.Name = "Key" .. piece
	local frame = CFrame.new(-CENTRE[piece] * scale) -- the piece's middle on the origin
	root(m, CFrame.identity)
	for _, spec in SPECS[piece] do
		make(m, spec, frame, scale)
	end
	if piece == "Core" then
		coreLight(m, scale)
	end
	m.WorldPivot = CFrame.identity
	return m
end

function KeyParts.key(have: { [string]: boolean }, scale: number?): Model
	scale = scale or 1
	local m = Instance.new("Model")
	m.Name = "WardenKey"
	root(m, CFrame.identity)
	for _, piece in { "Seal", "Chip", "Blade", "Core" } do
		if have[piece] then
			for _, spec in SPECS[piece] do
				make(m, spec, CFrame.identity, scale)
			end
		end
	end
	if have.Core then
		coreLight(m, scale)
	end
	m:SetAttribute("Tip", 3.3 * scale)
	m.WorldPivot = CFrame.identity
	return m
end

-- each piece's middle in the key frame (scale 1): the jig lays a held piece there before it is welded in
function KeyParts.centre(piece: string): Vector3
	return CENTRE[piece]
end

return KeyParts
