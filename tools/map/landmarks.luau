-- Edit-time builder (paste into execute_luau, Edit; then save_place): landmarks that make the Vault Cell and the
-- gunsmith bench easy to find and stand out (user 2026-12-09: "players wont find the attachment workbench easily ...
-- the pack a punch isnt really standing out"). Idempotent: removes its own folders first.
--   Bunker.VaultDress: two floor-to-ceiling capacitor pylons plugged into the machine's roof by conduits (the room has
--     only 2.9 studs over the machine: taller = pylons, not a roof stack), a ceiling spot fixture over the apron, a
--     glowing floor ring, a "VAULT CELL" sign on the back wall, painted stencils on the stair shaft + the bunker head.
--   Garage.GunsmithDress: a neon GUNSMITH sign over the bench, a hanging blade sign visible from the Shop door past the
--     car lift, yellow floor stencils from the door round the lift to the bench, a cool work light.
-- Glowing parts carry attr LandmarkGlow = "Vault" | "Gunsmith"; World/Landmarks colours + pulses them (the Vault
-- ones cycle the 4 element colours with World/VaultCell's idle look).
local level = workspace.Map.Level1
local structure = level.Structure
local bunker = structure.Bunker

local STEEL = Color3.fromRGB(78, 84, 94)
local DARK = Color3.fromRGB(38, 41, 48)
local RUBBER = Color3.fromRGB(24, 24, 27)
local ICE = Color3.fromRGB(143, 227, 255)
local STENCIL = Color3.fromRGB(232, 190, 60)
local RING = "rbxassetid://139032865080266" -- perk_shock_ring (soft ragged rim)
local OSWALD = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
local STENCIL_FONT = Font.new("rbxasset://fonts/families/Bangers.json") -- blocky, painted

local function part(parent, name, size, cf, color, material, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.Metal
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end
local function deco(p) -- no collision, no queries (bullets / prompts / zombies ignore it)
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	return p
end
local function glow(p, kind)
	p.Material = Enum.Material.Neon
	p:SetAttribute("LandmarkGlow", kind)
	return p
end
-- an upright cylinder (Roblox cylinders run along X)
local function cyl(parent, name, dia, h, cf, color, material)
	return part(parent, name, Vector3.new(h, dia, dia), cf * CFrame.Angles(0, 0, math.pi / 2), color, material, Enum.PartType.Cylinder)
end
-- text on a part face
local function text(p, face, str, color, font, scale, glowB)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	gui.LightInfluence = glowB and 0 or 1
	gui.Brightness = glowB or 1
	gui.Parent = p
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, scale or 1)
	l.Position = UDim2.fromScale(0, (1 - (scale or 1)) / 2)
	l.Text, l.TextColor3, l.FontFace, l.TextScaled = str, color, font, true
	l.Parent = gui
	return gui, l
end
-- a painted floor / wall stencil: a thin no-collide part flush on the surface, text + an optional arrow (chevrons)
local function stencil(parent, name, cf, w, h, str, arrow)
	local p = deco(part(parent, name, Vector3.new(w, h, 0.04), cf, STENCIL, Enum.Material.SmoothPlastic))
	p.Transparency = 1
	local gui, l = text(p, Enum.NormalId.Front, str, STENCIL, STENCIL_FONT, arrow and 0.62 or 1)
	l.TextTransparency = 0.12
	if arrow then
		l.Position = UDim2.fromScale(0, 0)
		local a = Instance.new("TextLabel")
		a.BackgroundTransparency = 1
		a.Size, a.Position = UDim2.fromScale(1, 0.38), UDim2.fromScale(0, 0.62)
		a.Text, a.TextColor3, a.FontFace, a.TextScaled, a.TextTransparency = arrow, STENCIL, STENCIL_FONT, true, 0.12
		a.Parent = gui
	end
	return p
end

----------------------------------------------------------------------------------------------------------------------
-- BUNKER: the Vault Cell's frame = the placeholder's floor point turned to face the stairs (Services/VaultCell.start)
local old = bunker:FindFirstChild("VaultDress")
if old then
	old:Destroy()
end
local spot = bunker:FindFirstChild("VaultCellSpot") or bunker:FindFirstChild("PackAPunch")
local plinth = spot:IsA("BasePart") and spot or spot:FindFirstChild("Plinth")
local at = (spot:IsA("BasePart") and plinth.CFrame or plinth.CFrame * CFrame.new(0, -0.4, 0)) * CFrame.Angles(0, math.pi, 0)
at = CFrame.new(at.Position.X, -16, at.Position.Z) * at.Rotation -- the room floor's top
local CEIL = 11 -- floor -16 .. ceiling underside -5
local dress = Instance.new("Model")
dress.Name = "VaultDress"
dress.Parent = bunker
local function L(x, y, z)
	return at * CFrame.new(x, y, z)
end

for _, side in { -1, 1 } do
	local x, z = 6.4 * side, 0.6
	local g = Instance.new("Model")
	g.Name = side < 0 and "PylonL" or "PylonR"
	g.Parent = dress
	part(g, "Base", Vector3.new(2.6, 1, 2.6), L(x, 0.5, z), DARK)
	glow(deco(cyl(g, "GlowLow", 1.95, 0.16, L(x, 1.08, z), ICE)), "Vault")
	cyl(g, "CollarLow", 1.9, 0.6, L(x, 1.46, z), STEEL)
	local shell = cyl(g, "Shell", 1.5, 7.3, L(x, 5.4, z), Color3.fromRGB(176, 206, 226), Enum.Material.SmoothPlastic)
	shell.Transparency = 0.55 -- (SmoothPlastic, not Glass: Glass hides what's inside, lessons/map)
	local core = glow(deco(cyl(g, "Core", 0.9, 7.1, L(x, 5.4, z), ICE)), "Vault")
	local wash = Instance.new("PointLight") -- the pylon tints the room round the machine
	wash.Name, wash.Range, wash.Brightness, wash.Color, wash.Shadows = "Wash", 11, 1.3, ICE, false
	wash.Parent = core
	for i, y in { 3.2, 5.4, 7.6 } do
		cyl(g, "Band" .. i, 1.68, 0.22, L(x, y, z), DARK)
	end
	cyl(g, "CollarTop", 1.9, 0.6, L(x, 9.35, z), STEEL)
	glow(deco(cyl(g, "GlowTop", 1.95, 0.16, L(x, 9.73, z), ICE)), "Vault")
	part(g, "Cap", Vector3.new(2.3, 1.2, 2.3), L(x, CEIL - 0.6, z), DARK)
	-- the conduit into the machine's roof (RoofCap at 6.15 studs, 5.5 x 3.9): a run under the ceiling, a drop into the roof
	local inX = 2.5 * side
	local run = deco(part(g, "ConduitRun", Vector3.new(math.abs(x - inX) + 0.55, 0.55, 0.55), L((x + inX) / 2, CEIL - 0.75, z + 1.2),
		RUBBER, Enum.Material.Rubber, Enum.PartType.Cylinder))
	local _ = run
	deco(cyl(g, "ConduitDrop", 0.55, CEIL - 0.75 - 6.1, L(inX, (CEIL - 0.75 + 6.1) / 2, z + 1.2), RUBBER, Enum.Material.Rubber))
	deco(cyl(g, "ConduitClamp", 0.8, 0.3, L(inX, 6.35, z + 1.2), STEEL))
	-- floor cable from the base to the machine's side (shell half-width 2.75, the plinth's edge ~3.5)
	local len = math.abs(x) - 1.3 - 3.4
	deco(part(g, "Cable", Vector3.new(len, 0.32, 0.32), L((3.4 + len / 2) * side, 0.16, z - 0.5), RUBBER, Enum.Material.Rubber,
		Enum.PartType.Cylinder))
end

-- the ceiling spot over the apron, tilted 25 deg at the machine's face
local fix = Instance.new("Model")
fix.Name = "Spot"
fix.Parent = dress
local fixAt = L(0, CEIL - 0.45, -5.2) * CFrame.Angles(math.rad(25), 0, 0)
deco(cyl(fix, "Housing", 1.3, 0.7, fixAt, DARK))
deco(part(fix, "Mount", Vector3.new(0.3, 0.4, 0.3), L(0, CEIL - 0.2, -5.2), STEEL))
local lens = glow(deco(cyl(fix, "Lens", 1.0, 0.06, fixAt * CFrame.new(0, -0.37, 0), ICE)), "Vault")
local spotLight = Instance.new("SpotLight")
spotLight.Name = "VaultSpot"
spotLight.Face = Enum.NormalId.Left -- the cylinder's -X end = straight down the fixture's axis
spotLight.Angle, spotLight.Range, spotLight.Brightness, spotLight.Color, spotLight.Shadows = 60, 18, 4, ICE, false
spotLight.Parent = lens

-- the floor ring round the apron
local ringPart = deco(part(dress, "Ring", Vector3.new(9.5, 0.05, 9.5), L(0, 0.05, -4.6), ICE, Enum.Material.SmoothPlastic))
ringPart.Transparency = 1
local rg = Instance.new("SurfaceGui")
rg.Face, rg.LightInfluence, rg.Brightness, rg.CanvasSize = Enum.NormalId.Top, 0, 1.4, Vector2.new(512, 512)
rg.Parent = ringPart
local ri = Instance.new("ImageLabel")
ri.Name = "Ring"
ri.BackgroundTransparency, ri.Image, ri.ImageColor3, ri.ImageTransparency = 1, RING, ICE, 0.3
ri.Size = UDim2.fromScale(1, 1)
ri.Parent = rg
ringPart:SetAttribute("LandmarkGlow", "VaultRing")

-- the marquee: a sign hung from the ceiling over the machine's front, facing the stairs (on the back wall the lamp
-- hid its middle from the stairs)
local sign = Instance.new("Model")
sign.Name = "Sign"
sign.Parent = dress
local signAt = L(0, 9.75, -2.6)
local plate = deco(part(sign, "Plate", Vector3.new(6.6, 1.35, 0.2), signAt, DARK, Enum.Material.Metal))
text(plate, Enum.NormalId.Front, "VAULT CELL", Color3.fromRGB(236, 246, 255), OSWALD, 0.84, 2.2)
text(plate, Enum.NormalId.Back, "VAULT CELL", Color3.fromRGB(236, 246, 255), OSWALD, 0.84, 2.2)
for i, e in { { 0, 0.7, 6.75, 0.1 }, { 0, -0.7, 6.75, 0.1 }, { 3.37, 0, 0.1, 1.5 }, { -3.37, 0, 0.1, 1.5 } } do
	glow(deco(part(sign, "Frame" .. i, Vector3.new(e[3], e[4], 0.26), signAt * CFrame.new(e[1], e[2], 0), ICE)), "Vault")
end
for i, x in { -2.6, 2.6 } do
	deco(part(sign, "Rod" .. i, Vector3.new(0.12, CEIL - 10.45, 0.12), L(x, (CEIL + 10.45) / 2, -2.6), STEEL))
end

-- stencils, placed on the real surfaces by raycast: over the bunker door (outside, facing the apron) and on the stair
-- shaft's left wall a few studs down, arrows pointing down the stairs
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
ray.FilterDescendantsInstances = { dress }
local function onWall(name, from, dir, up, w, h, str, arrow)
	local hit = workspace:Raycast(from, dir, ray)
	if not hit then
		warn("[landmarks] no wall for " .. name)
		return
	end
	local pos = hit.Position + hit.Normal * 0.05
	return stencil(dress, name, CFrame.lookAt(pos, pos + hit.Normal, up), w, h, str, arrow)
end
-- over the door: the head's outer face, 2.4 studs over the door's top
local door = bunker:FindFirstChild("Door")
local dcf, dsize = door:GetBoundingBox()
onWall("StencilHead", Vector3.new(dcf.Position.X - 8, dcf.Position.Y + dsize.Y / 2 + 1.6, dcf.Position.Z), Vector3.new(12, 0, 0),
	Vector3.yAxis, 6.4, 2.2, "VAULT CELL", nil)
-- the shaft: stand on the stairs 6 studs in, read the floor, put it at eye height on the left (-Z) wall
local sx = 191
local floorHit = workspace:Raycast(Vector3.new(sx, 3, 78), Vector3.new(0, -20, 0), ray) -- (under the shaft ceiling)
local fy = floorHit and floorHit.Position.Y or -2
onWall("StencilShaft", Vector3.new(sx, fy + 2.6, 78), Vector3.new(0, 0, -8), Vector3.yAxis, 4.6, 2.6, "VAULT CELL", "▼ ▼ ▼")

print("[landmarks] bunker dress built")
