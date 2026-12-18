-- Map 3 (The Lab) shared items built from Parts (Config/Lab.Items): the coolant cell, the access code, the reactor rod,
-- the Director's keycard. Server Services/LabItems lays them out as glowing pickups and rides a copy on the holder's
-- back; client World/LabGuide draws neon ghosts of them. STAND-IN looks (TODO a later task: Claude Design kit +
-- dawn-design-part), sized for a 5.5-stud avatar.
-- LabItemModels.build(kind, scale?) -> Model, PrimaryPart "Root" (invisible, at the centre, anchored), every part
-- anchored, no collision / queries / touch.
local LabItemModels = {}

local STEEL = Color3.fromRGB(70, 76, 84)
local DARK = Color3.fromRGB(32, 34, 38)
local WHITE = Color3.fromRGB(214, 220, 226)

local UP = CFrame.Angles(0, 0, math.pi / 2) -- a Cylinder runs along X: this stands it up

local function part(m: Model, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.Metal
	p.Shape = shape or Enum.PartType.Block
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = m
	return p
end

local function cyl(m: Model, name: string, dia: number, len: number, y: number, color: Color3, material: Enum.Material?): Part
	return part(m, name, Vector3.new(len, dia, dia), CFrame.new(0, y, 0) * UP, color, material, Enum.PartType.Cylinder)
end

-- a capped canister, a cyan core seen through a frosted shell, a carry bar on top
local function cell(m: Model, glow: Color3)
	cyl(m, "Core", 0.62, 1.15, 0, glow, Enum.Material.Neon)
	local shell = cyl(m, "Shell", 0.84, 1.2, 0, Color3.fromRGB(190, 230, 240), Enum.Material.SmoothPlastic)
	shell.Transparency = 0.55
	cyl(m, "CapTop", 0.96, 0.22, 0.7, STEEL)
	cyl(m, "CapBottom", 0.96, 0.22, -0.7, STEEL)
	for _, y in { -0.3, 0.3 } do
		cyl(m, "Band", 0.88, 0.07, y, DARK)
	end
	part(m, "Bar", Vector3.new(0.7, 0.1, 0.12), CFrame.new(0, 1.02, 0), DARK)
	for _, x in { -0.32, 0.32 } do
		part(m, "Post", Vector3.new(0.1, 0.22, 0.1), CFrame.new(x, 0.9, 0), DARK)
	end
end

-- a data cartridge: a dark slab, an amber light strip, contacts at one end
local function code(m: Model, glow: Color3)
	part(m, "Body", Vector3.new(1.1, 0.14, 0.7), CFrame.new(), DARK)
	part(m, "Strip", Vector3.new(0.7, 0.02, 0.12), CFrame.new(-0.05, 0.08, -0.18), glow, Enum.Material.Neon)
	part(m, "Label", Vector3.new(0.5, 0.02, 0.26), CFrame.new(-0.12, 0.08, 0.12), WHITE, Enum.Material.SmoothPlastic)
	part(m, "Contacts", Vector3.new(0.12, 0.1, 0.5), CFrame.new(0.58, 0, 0), Color3.fromRGB(196, 160, 80), Enum.Material.Metal)
end

-- the reactor rod: a long green core in a steel cage, heavy end fittings
local function rod(m: Model, glow: Color3)
	cyl(m, "Core", 0.36, 4.4, 0, glow, Enum.Material.Neon)
	local shell = cyl(m, "Shell", 0.5, 4.2, 0, Color3.fromRGB(200, 240, 200), Enum.Material.SmoothPlastic)
	shell.Transparency = 0.6
	cyl(m, "Head", 0.66, 0.42, 2.25, STEEL)
	cyl(m, "Foot", 0.66, 0.42, -2.25, STEEL)
	part(m, "Eye", Vector3.new(0.14, 0.4, 0.4), CFrame.new(0, 2.6, 0), DARK)
	for _, y in { -1.2, 0, 1.2 } do
		cyl(m, "Ring", 0.56, 0.08, y, DARK)
	end
end

-- the keycard: a white card, a dark stripe, a cold light strip, a lanyard clip
local function keycard(m: Model, glow: Color3)
	part(m, "Card", Vector3.new(0.9, 0.05, 0.58), CFrame.new(), WHITE, Enum.Material.SmoothPlastic)
	part(m, "Stripe", Vector3.new(0.9, 0.06, 0.12), CFrame.new(0, 0, 0.14), DARK, Enum.Material.SmoothPlastic)
	part(m, "Strip", Vector3.new(0.3, 0.07, 0.06), CFrame.new(-0.22, 0, -0.16), glow, Enum.Material.Neon)
	part(m, "Clip", Vector3.new(0.1, 0.06, 0.16), CFrame.new(0.48, 0, 0), STEEL)
end

local BUILD = { Cell = cell, Code = code, Rod = rod, Keycard = keycard }

function LabItemModels.build(kind: string, glow: Color3, scale: number?): Model
	local m = Instance.new("Model")
	m.Name = "Lab" .. kind
	local root = part(m, "Root", Vector3.new(0.4, 0.4, 0.4), CFrame.new(), Color3.new(1, 1, 1))
	root.Transparency = 1
	m.PrimaryPart = root
	BUILD[kind](m, glow)
	if scale and scale ~= 1 then
		m:ScaleTo(scale)
	end
	return m
end

return LabItemModels
