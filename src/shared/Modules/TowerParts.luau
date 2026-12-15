-- Last Stop radio tower parts (Config/RadioTower) built from Parts: four salvaged radio-mast components, each with a
-- plug under it that fits one socket of the tower's fuse box (round, square, hex, tall card slot).
-- Frame (scale 1, ~1 stud tall): Y up, the plug at the bottom, the front (labels, LEDs) facing -Z.
--   Coil    = a copper-wound power coil on a round plug, dark end caps, a brass terminal on top
--   Battery = a squat olive battery pack, red + black terminals, a carry bar, a square plug
--   Valve   = a transmitter valve (vacuum tube): glass envelope with a glowing filament on a hex base with pins
--   Card    = a tall frequency card: green board, black chips, a red LED, gold contacts along its bottom edge
-- TowerParts.build(piece, scale) -> Model centred on its middle (PrimaryPart "Root" there, WorldPivot = identity);
--   attr Half = half its height. TowerParts.seat(piece, scale, socketCF, out) = the same model pushed plug-first into
--   the fuse box (the holes face the player, so the part lies on its side with its plug in the hole).
-- The plugs are cut to the holes of assets/design/RadioTower/tower_props.py fusebox() (2026-12-15 "the slots dont match the
--   part"): hole sizes round 0.46 across, square 0.37, hex 0.415 flat to flat, card slot 0.13 x 0.445; plug x SeatScale
--   fills each one, and the body behind it keeps the same outline.
-- Every part anchored, no collision / query / touch, no shadow.
local TowerParts = {}

TowerParts.GLOW = Color3.fromRGB(255, 118, 36) -- the objective-pickup orange (= Modules/KeyParts.GLOW)

local COPPER = Color3.fromRGB(168, 92, 52)
local DARK = Color3.fromRGB(40, 42, 46)
local STEEL = Color3.fromRGB(110, 114, 120)
local BRASS = Color3.fromRGB(150, 118, 60)
local OLIVE = Color3.fromRGB(74, 80, 56)
local LABEL = Color3.fromRGB(196, 186, 152)
local RED = Color3.fromRGB(176, 34, 30)
local BOARD = Color3.fromRGB(22, 70, 40)
local CHIP = Color3.fromRGB(20, 20, 22)
local GOLD = Color3.fromRGB(214, 172, 74)
local GLASS = Color3.fromRGB(200, 214, 220)
local LED = Color3.fromRGB(255, 40, 30)

local UP = CFrame.Angles(0, 0, math.pi / 2) -- a cylinder's axis (its X) stood up on Y

-- spec: { name, "Block" | "Cyl" | "Ball", size, cframe (piece frame, bottom of the plug at y = -H/2), colour, material?, props? }
local SPECS = {}

do -- POWER COIL (round socket): 1.0 tall
	local S = {}
	table.insert(S, { "Plug", "Cyl", Vector3.new(0.22, 0.54, 0.54), CFrame.new(0, -0.42, 0) * UP, DARK })
	table.insert(S, { "CapLow", "Cyl", Vector3.new(0.07, 0.62, 0.62), CFrame.new(0, -0.31, 0) * UP, DARK })
	table.insert(S, { "Core", "Cyl", Vector3.new(0.66, 0.34, 0.34), CFrame.new(0, 0.04, 0) * UP, STEEL })
	for k = 0, 6 do
		local y = -0.22 + k * 0.085
		table.insert(S, { "Winding", "Cyl", Vector3.new(0.06, 0.54, 0.54), CFrame.new(0, y, 0) * UP, COPPER, Enum.Material.Metal, { Reflectance = 0.1 } })
	end
	table.insert(S, { "CapHigh", "Cyl", Vector3.new(0.07, 0.62, 0.62), CFrame.new(0, 0.38, 0) * UP, DARK })
	table.insert(S, { "Terminal", "Cyl", Vector3.new(0.12, 0.12, 0.12), CFrame.new(0, 0.47, 0) * UP, BRASS })
	table.insert(S, { "Tag", "Block", Vector3.new(0.18, 0.1, 0.02), CFrame.new(0, -0.31, -0.31), LABEL, Enum.Material.SmoothPlastic })
	SPECS.Coil = S
end

do -- BATTERY PACK (square socket): 1.0 tall, square all the way up
	local S = {}
	table.insert(S, { "Plug", "Block", Vector3.new(0.46, 0.24, 0.46), CFrame.new(0, -0.41, 0), DARK })
	table.insert(S, { "Body", "Block", Vector3.new(0.6, 0.56, 0.6), CFrame.new(0, -0.02, 0), OLIVE, Enum.Material.SmoothPlastic })
	table.insert(S, { "Foot", "Block", Vector3.new(0.64, 0.06, 0.64), CFrame.new(0, -0.3, 0), DARK })
	table.insert(S, { "Band", "Block", Vector3.new(0.62, 0.16, 0.62), CFrame.new(0, -0.04, 0), LABEL, Enum.Material.SmoothPlastic })
	table.insert(S, { "Lid", "Block", Vector3.new(0.64, 0.06, 0.64), CFrame.new(0, 0.28, 0), DARK })
	table.insert(S, { "Plus", "Cyl", Vector3.new(0.1, 0.12, 0.12), CFrame.new(-0.2, 0.36, 0) * UP, RED })
	table.insert(S, { "Minus", "Cyl", Vector3.new(0.1, 0.12, 0.12), CFrame.new(0.2, 0.36, 0) * UP, STEEL })
	for _, x in { -0.1, 0.1 } do
		table.insert(S, { "BarPost", "Block", Vector3.new(0.04, 0.12, 0.04), CFrame.new(x, 0.37, 0), STEEL })
	end
	table.insert(S, { "Bar", "Block", Vector3.new(0.26, 0.04, 0.05), CFrame.new(0, 0.44, 0), STEEL })
	SPECS.Battery = S
end

do -- TRANSMITTER VALVE (hex socket): 1.1 tall; a hex = three slabs turned 60 deg apart: the plug (0.5 flat to flat) and a wider hex skirt over it
	local S = {}
	for _, h in { { 0.25, 0.24, -0.38, DARK }, { 0.32, 0.1, -0.22, STEEL } } do
		for k = 0, 2 do
			table.insert(S, { "Hex", "Block", Vector3.new(2 * h[1] / math.sqrt(3), h[2], 2 * h[1]), CFrame.new(0, h[3], 0) * CFrame.Angles(0, k * math.pi / 3, 0), h[4] })
		end
	end
	for k = 0, 3 do
		local ang = k * math.pi / 2 + math.pi / 4
		table.insert(S, { "Pin", "Cyl", Vector3.new(0.12, 0.04, 0.04), CFrame.new(math.cos(ang) * 0.12, -0.5, math.sin(ang) * 0.12) * UP, STEEL })
	end
	table.insert(S, { "Collar", "Cyl", Vector3.new(0.06, 0.44, 0.44), CFrame.new(0, -0.15, 0) * UP, BRASS })
	table.insert(S, { "Plate", "Block", Vector3.new(0.22, 0.4, 0.06), CFrame.new(0, 0.02, 0), STEEL })
	table.insert(S, { "Filament", "Block", Vector3.new(0.05, 0.34, 0.05), CFrame.new(0, 0.02, -0.06), TowerParts.GLOW, Enum.Material.Neon })
	table.insert(S, { "Glass", "Cyl", Vector3.new(0.56, 0.42, 0.42), CFrame.new(0, 0.02, 0) * UP, GLASS, Enum.Material.Glass, { Transparency = 0.55 } })
	table.insert(S, { "Dome", "Ball", Vector3.new(0.42, 0.42, 0.42), CFrame.new(0, 0.3, 0), GLASS, Enum.Material.Glass, { Transparency = 0.55 } })
	table.insert(S, { "Tip", "Cyl", Vector3.new(0.08, 0.06, 0.06), CFrame.new(0, 0.53, 0) * UP, GLASS, Enum.Material.Glass, { Transparency = 0.4 } })
	SPECS.Valve = S
end

do -- FREQUENCY CARD (tall card slot): 1.1 tall, thin on Z
	local S = {}
	table.insert(S, { "Board", "Block", Vector3.new(0.56, 0.9, 0.05), CFrame.new(0, 0, 0), BOARD, Enum.Material.SmoothPlastic })
	table.insert(S, { "Plug", "Block", Vector3.new(0.56, 0.24, 0.16), CFrame.new(0, -0.43, 0), DARK }) -- the edge connector that fills the slot
	for k = 0, 6 do
		table.insert(S, { "Contact", "Block", Vector3.new(0.05, 0.16, 0.175), CFrame.new(-0.21 + k * 0.07, -0.43, 0), GOLD, Enum.Material.Metal, { Reflectance = 0.25 } })
	end
	table.insert(S, { "ChipA", "Block", Vector3.new(0.22, 0.16, 0.05), CFrame.new(-0.08, 0.12, -0.04), CHIP, Enum.Material.SmoothPlastic })
	table.insert(S, { "ChipB", "Block", Vector3.new(0.14, 0.12, 0.05), CFrame.new(0.14, -0.12, -0.04), CHIP, Enum.Material.SmoothPlastic })
	table.insert(S, { "Dial", "Cyl", Vector3.new(0.04, 0.13, 0.13), CFrame.new(-0.12, -0.16, -0.045) * CFrame.Angles(0, math.pi / 2, 0), LABEL, Enum.Material.SmoothPlastic })
	table.insert(S, { "Led", "Block", Vector3.new(0.05, 0.05, 0.03), CFrame.new(0.18, 0.3, -0.04), LED, Enum.Material.Neon })
	table.insert(S, { "Bracket", "Block", Vector3.new(0.6, 0.1, 0.12), CFrame.new(0, 0.5, 0), STEEL })
	table.insert(S, { "Pull", "Block", Vector3.new(0.16, 0.06, 0.16), CFrame.new(0, 0.56, -0.06), RED, Enum.Material.SmoothPlastic })
	SPECS.Card = S
end

local SHAPE = { Block = Enum.PartType.Block, Cyl = Enum.PartType.Cylinder, Ball = Enum.PartType.Ball }

function TowerParts.build(piece: string, scale: number?): Model
	local s = scale or 1
	local m = Instance.new("Model")
	m.Name = "Tower" .. piece
	local r = Instance.new("Part")
	r.Name = "Root"
	r.Size = Vector3.one * 0.2
	r.Transparency = 1
	r.Anchored, r.CanCollide, r.CanQuery, r.CanTouch = true, false, false, false
	r.CFrame = CFrame.identity
	r.Parent = m
	m.PrimaryPart = r
	local lo, hi = math.huge, -math.huge
	for _, spec in SPECS[piece] do
		local p = Instance.new("Part")
		p.Name = spec[1]
		p.Shape = SHAPE[spec[2]]
		p.Size = spec[3] * s
		local cf = spec[4]
		p.CFrame = CFrame.new(cf.Position * s) * cf.Rotation
		p.Color = spec[5]
		p.Material = spec[6] or Enum.Material.Metal
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		for k, v in spec[7] or {} do
			(p :: any)[k] = v
		end
		p.Parent = m
	end
	-- centre it on its own middle (height from the world-space extents)
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and p ~= r then
			local ext = math.abs(p.CFrame.RightVector.Y) * p.Size.X / 2 + math.abs(p.CFrame.UpVector.Y) * p.Size.Y / 2
				+ math.abs(p.CFrame.LookVector.Y) * p.Size.Z / 2
			lo = math.min(lo, p.Position.Y - ext)
			hi = math.max(hi, p.Position.Y + ext)
		end
	end
	local mid = (lo + hi) / 2
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and p ~= r then
			p.CFrame = p.CFrame - Vector3.new(0, mid, 0)
		end
	end
	if piece == "Valve" then
		local l = Instance.new("PointLight")
		l.Color, l.Brightness, l.Range, l.Shadows = TowerParts.GLOW, 1, math.clamp(3 * s, 3, 8), false
		l.Parent = m:FindFirstChild("Filament")
	end
	m:SetAttribute("Half", (hi - lo) / 2)
	m.WorldPivot = CFrame.identity
	return m
end

-- how a part sits in a fuse-box hole: socketCF = a Socket marker (mid hole, -Z out to the player), plug in, top out
-- towards the player, labels up; the card on edge like its slot. out = studs pulled back out of the hole
local LIE = CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(0, math.pi, 0)
function TowerParts.seatCFrame(piece: string, half: number, socketCF: CFrame, out: number?): CFrame
	local turn = if piece == "Card" then CFrame.Angles(0, math.pi / 2, 0) else CFrame.identity
	return socketCF * CFrame.new(0, 0, 0.1 - (out or 0)) * LIE * turn * CFrame.new(0, half, 0)
end

return TowerParts
