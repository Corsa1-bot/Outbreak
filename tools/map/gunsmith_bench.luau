-- SUPERSEDED 2026-12-11: every map now builds the bench from src/server/Build/GunsmithKit (Build/GunsmithBench; Services/
-- Gunsmith rebuilds each Model "Gunsmith" at server start). Edit the bench by hand in the DAWN place, then re-run
-- tools/map/gunsmith_dump.luau + tools/map/gunsmith_diff.luau; never run this file again (it drops every hand edit).
-- History:
-- Edit-time builder: the Garage gunsmith bench (replaces Workbench_s2, kept in ServerStorage.PreRemodel.Workbench_s2).
-- Paste into execute_luau (Edit). Look: refs/bunker-bench/ss2_workbench.webp - warm wood worktop, red work mat, pegboard
-- back with guns + wrenches, ammo shelf, under-cabinet warm light, parts trays / soldering station / magnifier lamp,
-- a metal locker and a stool. Services/Gunsmith finds it by name (Gunsmith) and uses MatCenter + PromptSpot.
-- The bench faces +X with its back on the Garage west wall (x -61.5); Window_2_1's landing (-58.5, 3, 0) stays clear.
-- Hand edits made in Studio after this ran (2026-12-04, lead review): mat (176,30,26) / edge (122,22,20); honey worktop
-- Slab (200,146,82) / Lip (156,104,58); upper cabinet body + doors (60,68,82), base (46,52,64); LightStrip's SpotLight
-- replaced by part UpperCabinet.GunsmithLamp (SpotLight Bottom, angle 115, warm, graded by Look.LIGHTS.GunsmithLamp);
-- RifleHang / ShortHang = anchored clones of Models.Weapons Ranger / Coachgun on the pegboard (x -61.245 back face),
-- two extra Peg pins under the Coachgun; Clutter.Grenades = a frag pair on the front strip; part GunsmithPool (PointLight
-- 0.85 over the mat, warm, graded by Look.LIGHTS.GunsmithPool). Saved v812. Later (v818+): Mat SmoothPlastic (170,30,26) (Rubber read as grain up close),
-- MatEdge SmoothPlastic (92,16,14), Worktop.MatLines (printed edge line); Pegboard.Board tan SmoothPlastic + SurfaceGui
-- Holes (hole grid), Coil black rubber + CoilHole; AmmoShelf items re-laid on the plank; RifleHang -0.2; Cabinet
-- (60,68,82); part GunsmithPeg (PointLight, graded by Look.LIGHTS.GunsmithPeg). v825: pegs under the hung guns raised
-- to touch, a coil peg, WrenchRack +0.25 z, LampLens tinted glass, Clutter Trays stacked at the far front end.
-- v827 (all kept out of the bench camera's frame): Grenades (-59.83, z -4.70) at the front near end; Station
-- (-60.5, z -9.75) + Dial at the far end, turned 90 deg; Iron lying on the Station top. Re-running this builder
-- drops those edits.
local garage = workspace.Map.Level1.Structure.LastStop.Garage
local old = garage:FindFirstChild("Workbench_s2")
if old then
	local store = game.ServerStorage:FindFirstChild("PreRemodel") or Instance.new("Folder")
	store.Name = "PreRemodel"
	store.Parent = game.ServerStorage
	old.Parent = store
end
local prev = garage:FindFirstChild("Gunsmith")
if prev then
	prev:Destroy()
end

local bench = Instance.new("Model")
bench.Name = "Gunsmith"
local FLOOR = 0.02

local C = {
	cab = Color3.fromRGB(34, 40, 52), cabEdge = Color3.fromRGB(24, 28, 37), handle = Color3.fromRGB(150, 152, 156),
	wood = Color3.fromRGB(150, 100, 58), woodDark = Color3.fromRGB(104, 68, 40), back = Color3.fromRGB(118, 80, 50),
	mat = Color3.fromRGB(128, 28, 26), matEdge = Color3.fromRGB(92, 20, 20), steel = Color3.fromRGB(96, 100, 106),
	dark = Color3.fromRGB(30, 30, 32), red = Color3.fromRGB(150, 32, 28), brass = Color3.fromRGB(150, 116, 56),
	locker = Color3.fromRGB(84, 40, 48), lockerEdge = Color3.fromRGB(62, 28, 36), card = Color3.fromRGB(140, 112, 76),
	green = Color3.fromRGB(70, 86, 52), blue = Color3.fromRGB(44, 86, 140), cream = Color3.fromRGB(170, 160, 140),
}

local function part(parent, name, size, cf, color, material, solid, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.Locked = true
	p.CanCollide = solid == true
	p.CanTouch = false
	p.CanQuery = solid == true
	p.CastShadow = math.min(size.X, size.Y, size.Z) >= 0.4 or (size.X * size.Z >= 2)
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

-- axis-aligned box from world bounds
local function box(parent, name, x0, x1, y0, y1, z0, z1, color, material, solid)
	return part(parent, name, Vector3.new(x1 - x0, y1 - y0, z1 - z0), CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), color, material, solid)
end
local function group(name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = bench
	return m
end

-- bench footprint
local WALL, FRONT = -61.48, -58.8
local Z0, Z1 = -10.0, -4.4
local TOP = 3.5

-- base cabinet: dark steel body on a recessed kick plate, 2 x 2 drawers with seams and bar handles
local base = group("Cabinet")
box(base, "Kick", WALL + 0.02, FRONT - 0.32, FLOOR, FLOOR + 0.28, Z0 + 0.14, Z1 - 0.14, C.cabEdge, nil, true)
box(base, "Body", WALL + 0.02, FRONT - 0.16, FLOOR + 0.28, TOP - 0.22, Z0 + 0.06, Z1 - 0.06, C.cab, Enum.Material.Metal, true)
local zs = { Z0 + 0.12, (Z0 + Z1) / 2 - 0.03, (Z0 + Z1) / 2 + 0.03, Z1 - 0.12 }
local ys = { FLOOR + 0.36, 1.78, 1.84, TOP - 0.3 }
for col = 0, 1 do
	for row = 0, 1 do
		local za, zb = zs[col * 2 + 1], zs[col * 2 + 2]
		local ya, yb = ys[row * 2 + 1], ys[row * 2 + 2]
		box(base, "Drawer", FRONT - 0.16, FRONT - 0.1, ya, yb, za, zb, C.cab, Enum.Material.Metal, false)
		local zc, yc = (za + zb) / 2, yb - 0.32
		box(base, "Handle", FRONT - 0.1, FRONT - 0.04, yc - 0.035, yc + 0.035, zc - 0.55, zc + 0.55, C.handle, Enum.Material.Metal, false)
		box(base, "Label", FRONT - 0.1, FRONT - 0.095, yb - 0.2, yb - 0.1, zc - 0.22, zc + 0.22, C.cream, nil, false)
	end
end

-- worktop: thick warm wood with a darker front lip, then the red work mat with a darker rolled edge
local top = group("Worktop")
box(top, "Slab", WALL, FRONT, TOP - 0.22, TOP, Z0, Z1, C.wood, Enum.Material.Wood, true)
box(top, "Lip", FRONT, FRONT + 0.05, TOP - 0.24, TOP - 0.02, Z0, Z1, C.woodDark, Enum.Material.Wood, false)
local MX0, MX1, MZ0, MZ1 = -61.05, -58.95, -9.3, -5.1
box(top, "MatEdge", MX0, MX1, TOP, TOP + 0.02, MZ0, MZ1, C.matEdge, Enum.Material.Fabric, false)
box(top, "Mat", MX0 + 0.06, MX1 - 0.06, TOP + 0.02, TOP + 0.035, MZ0 + 0.06, MZ1 - 0.06, C.mat, Enum.Material.Fabric, false)
local centre = part(bench, "MatCenter", Vector3.new(0.2, 0.05, 0.2), CFrame.new((MX0 + MX1) / 2, TOP + 0.035, (MZ0 + MZ1) / 2), C.mat)
centre.Transparency = 1
centre.CastShadow = false
local spot = part(bench, "PromptSpot", Vector3.new(0.5, 0.5, 0.5), CFrame.new(FRONT + 0.2, TOP + 0.4, (MZ0 + MZ1) / 2), C.mat)
spot.Transparency = 1
spot.CastShadow = false

-- back board (pegboard): plywood with a frame and two battens
local back = group("Pegboard")
box(back, "Board", WALL, WALL + 0.1, TOP, 6.75, Z0, Z1, C.back, Enum.Material.Wood, true)
box(back, "FrameTop", WALL + 0.1, WALL + 0.16, 6.6, 6.75, Z0, Z1, C.woodDark, Enum.Material.Wood, false)
box(back, "FrameL", WALL + 0.1, WALL + 0.16, TOP, 6.6, Z0, Z0 + 0.12, C.woodDark, Enum.Material.Wood, false)
box(back, "FrameR", WALL + 0.1, WALL + 0.16, TOP, 6.6, Z1 - 0.12, Z1, C.woodDark, Enum.Material.Wood, false)
-- a pegboard hole grid as a Texture would need an upload: rows of dark pegs instead, only where tools hang
for i = 0, 7 do
	local z = Z0 + 0.5 + i * 0.7
	part(back, "Peg", Vector3.new(0.12, 0.04, 0.04), CFrame.new(WALL + 0.16, 5.95, z), C.steel, Enum.Material.Metal, false)
end

-- upper cabinet with door seams, a warm light strip under its front edge (the bench's own pool of light)
local upper = group("UpperCabinet")
box(upper, "Body", WALL, WALL + 1.15, 6.75, 8.35, Z0, Z1, C.cab, Enum.Material.Metal, true)
box(upper, "Base", WALL, WALL + 1.2, 6.69, 6.75, Z0, Z1, C.cabEdge, Enum.Material.Metal, false)
for i = 0, 3 do
	local za = Z0 + 0.06 + i * (Z1 - Z0 - 0.12) / 4
	local zb = za + (Z1 - Z0 - 0.12) / 4 - 0.05
	box(upper, "Door", WALL + 1.15, WALL + 1.2, 6.82, 8.28, za, zb, C.cab, Enum.Material.Metal, false)
	local hz = (i % 2 == 0) and zb - 0.15 or za + 0.15
	box(upper, "Knob", WALL + 1.2, WALL + 1.25, 6.95, 7.35, hz - 0.03, hz + 0.03, C.handle, Enum.Material.Metal, false)
end
local strip = box(upper, "LightStrip", WALL + 0.95, WALL + 1.08, 6.64, 6.69, Z0 + 0.25, Z1 - 0.25, Color3.fromRGB(255, 196, 140), Enum.Material.Neon, false)
local light = Instance.new("SpotLight")
light.Face = Enum.NormalId.Bottom
light.Color = Color3.fromRGB(255, 186, 120)
light.Brightness = 2.2
light.Range = 9
light.Angle = 115
light.Shadows = true
light.Parent = strip

-- ammo shelf (right of the board): a bracketed plank with boxes and two green tins
local shelf = group("AmmoShelf")
local SZ0, SZ1 = Z1 - 2.1, Z1 - 0.25
box(shelf, "Plank", WALL + 0.1, WALL + 0.55, 5.5, 5.58, SZ0, SZ1, C.woodDark, Enum.Material.Wood, false)
box(shelf, "Bracket", WALL + 0.1, WALL + 0.5, 5.3, 5.5, SZ0 + 0.1, SZ0 + 0.16, C.steel, Enum.Material.Metal, false)
box(shelf, "Bracket", WALL + 0.1, WALL + 0.5, 5.3, 5.5, SZ1 - 0.16, SZ1 - 0.1, C.steel, Enum.Material.Metal, false)
local zc = SZ0 + 0.15
for i, b in { { 0.36, 0.3, 0.42, C.card }, { 0.36, 0.22, 0.34, C.card }, { 0.3, 0.3, 0.3, C.green, true }, { 0.3, 0.3, 0.3, C.green, true }, { 0.36, 0.26, 0.4, C.cream } } do
	local w, h, l, col, tin = b[1], b[2], b[3], b[4], b[5]
	if tin then
		part(shelf, "Tin", Vector3.new(h, w, w), CFrame.new(WALL + 0.32, 5.58 + h / 2, zc + w / 2) * CFrame.Angles(0, 0, math.rad(90)), col, Enum.Material.Metal, false, Enum.PartType.Cylinder)
		zc += w + 0.04
	else
		box(shelf, "AmmoBox", WALL + 0.14, WALL + 0.14 + w, 5.58, 5.58 + h, zc, zc + l, col, nil, false)
		box(shelf, "Stripe", WALL + 0.14 + w, WALL + 0.145 + w, 5.58 + h * 0.35, 5.58 + h * 0.65, zc + 0.04, zc + l - 0.04, C.red, nil, false)
		zc += l + 0.04
	end
end

-- hanging long guns (simple silhouettes on two pegs each): a lever rifle up top, a sawn-off below
local function longGun(name, y, z0, length, stockColor)
	local g = group(name)
	local x = WALL + 0.2
	box(g, "Barrel", x - 0.04, x + 0.04, y + 0.04, y + 0.12, z0 + length * 0.42, z0 + length, C.dark, Enum.Material.Metal, false)
	box(g, "Tube", x - 0.035, x + 0.035, y - 0.04, y + 0.03, z0 + length * 0.42, z0 + length * 0.9, C.dark, Enum.Material.Metal, false)
	box(g, "Receiver", x - 0.06, x + 0.06, y - 0.08, y + 0.14, z0 + length * 0.3, z0 + length * 0.43, C.steel, Enum.Material.Metal, false)
	box(g, "Fore", x - 0.055, x + 0.055, y - 0.07, y + 0.05, z0 + length * 0.44, z0 + length * 0.66, stockColor, Enum.Material.Wood, false)
	local stock = part(g, "Stock", Vector3.new(0.1, 0.2, length * 0.32), CFrame.new(x, y - 0.06, z0 + length * 0.16) * CFrame.Angles(math.rad(-8), 0, 0), stockColor, Enum.Material.Wood, false)
	part(g, "Butt", Vector3.new(0.1, 0.3, 0.05), stock.CFrame * CFrame.new(0, -0.03, -stock.Size.Z / 2 - 0.025), C.dark, nil, false)
	box(g, "Lever", x - 0.02, x + 0.02, y - 0.2, y - 0.08, z0 + length * 0.3, z0 + length * 0.36, C.dark, Enum.Material.Metal, false)
	return g
end
longGun("RifleHang", 6.05, Z0 + 0.45, 3.4, Color3.fromRGB(150, 72, 36))
longGun("ShortHang", 5.2, Z0 + 0.9, 2.0, Color3.fromRGB(112, 64, 38))

-- wrench rack: a red holder bar with five wrenches hanging, sizes stepping down
local rack = group("WrenchRack")
local RZ = Z0 + 3.55
box(rack, "Holder", WALL + 0.1, WALL + 0.2, 5.35, 5.45, RZ - 0.1, RZ + 1.0, C.red, nil, false)
for i = 0, 4 do
	local len = 0.62 - i * 0.07
	local z = RZ + i * 0.2
	box(rack, "Wrench", WALL + 0.17, WALL + 0.2, 5.35 - len, 5.35, z - 0.025, z + 0.025, C.steel, Enum.Material.Metal, false)
	box(rack, "Jaw", WALL + 0.17, WALL + 0.2, 5.35 - len - 0.07, 5.35 - len, z - 0.06, z + 0.06, C.steel, Enum.Material.Metal, false)
end
-- coiled cable on a hook
local coil = part(back, "Coil", Vector3.new(0.06, 0.55, 0.55), CFrame.new(WALL + 0.16, 4.6, Z1 - 0.45) * CFrame.Angles(0, 0, 0), Color3.fromRGB(110, 40, 30), nil, false, Enum.PartType.Cylinder)
coil.Shape = Enum.PartType.Cylinder

-- worktop clutter, off the mat: parts trays (back left), soldering station (back right), magnifier lamp (front right),
-- a bench vise at the left end, loose rounds
local clutter = group("Clutter")
for i = 0, 2 do
	local z = Z0 + 0.12 + i * 0.32
	box(clutter, "Tray", WALL + 0.18, WALL + 0.68, TOP, TOP + 0.12, z, z + 0.28, C.card, Enum.Material.Wood, false)
	box(clutter, "Parts", WALL + 0.21, WALL + 0.65, TOP + 0.12, TOP + 0.14, z + 0.03, z + 0.25, ({ C.steel, C.brass, C.dark })[i + 1], Enum.Material.Metal, false)
end
-- soldering station: blue box, dial, stand + iron
box(clutter, "Station", WALL + 0.2, WALL + 0.62, TOP, TOP + 0.26, Z1 - 0.95, Z1 - 0.55, C.blue, nil, false)
box(clutter, "Dial", WALL + 0.62, WALL + 0.64, TOP + 0.08, TOP + 0.18, Z1 - 0.8, Z1 - 0.7, C.cream, nil, false)
local iron = part(clutter, "Iron", Vector3.new(0.5, 0.05, 0.05), CFrame.new(WALL + 0.9, TOP + 0.08, Z1 - 0.7) * CFrame.Angles(0, math.rad(20), math.rad(10)), C.dark, nil, false)
iron.CastShadow = false
-- magnifier lamp: base, two arm pieces, ring
local lb = part(clutter, "LampBase", Vector3.new(0.08, 0.3, 0.3), CFrame.new(FRONT - 0.35, TOP + 0.04, Z1 - 0.35) * CFrame.Angles(0, 0, math.rad(90)), C.dark, Enum.Material.Metal, false, Enum.PartType.Cylinder)
lb.CastShadow = false
part(clutter, "LampArm", Vector3.new(0.04, 0.8, 0.04), CFrame.new(FRONT - 0.35, TOP + 0.44, Z1 - 0.35) * CFrame.Angles(0, 0, math.rad(-12)), C.dark, Enum.Material.Metal, false)
part(clutter, "LampArm2", Vector3.new(0.04, 0.04, 0.6), CFrame.new(FRONT - 0.45, TOP + 0.84, Z1 - 0.62), C.dark, Enum.Material.Metal, false)
part(clutter, "LampRing", Vector3.new(0.05, 0.42, 0.42), CFrame.new(FRONT - 0.45, TOP + 0.74, Z1 - 0.95) * CFrame.Angles(0, 0, math.rad(70)), C.dark, Enum.Material.Metal, false, Enum.PartType.Cylinder)
local lens = part(clutter, "LampLens", Vector3.new(0.02, 0.36, 0.36), CFrame.new(FRONT - 0.45, TOP + 0.74, Z1 - 0.95) * CFrame.Angles(0, 0, math.rad(70)) * CFrame.new(0.02, 0, 0), Color3.fromRGB(150, 175, 185), Enum.Material.SmoothPlastic, false, Enum.PartType.Cylinder)
lens.Transparency, lens.Reflectance = 0.55, 0.2
-- vise at the left (north) end
box(clutter, "ViseBase", FRONT - 0.7, FRONT - 0.1, TOP, TOP + 0.1, Z0 + 0.15, Z0 + 0.6, C.steel, Enum.Material.Metal, false)
box(clutter, "ViseJaw", FRONT - 0.62, FRONT - 0.18, TOP + 0.1, TOP + 0.36, Z0 + 0.2, Z0 + 0.32, C.dark, Enum.Material.Metal, false)
box(clutter, "ViseJaw2", FRONT - 0.62, FRONT - 0.18, TOP + 0.1, TOP + 0.36, Z0 + 0.42, Z0 + 0.54, C.dark, Enum.Material.Metal, false)
part(clutter, "ViseScrew", Vector3.new(0.5, 0.05, 0.05), CFrame.new(FRONT - 0.1, TOP + 0.22, Z0 + 0.37), C.handle, Enum.Material.Metal, false)
-- loose rounds by the mat
for i = 0, 3 do
	local r = part(clutter, "Round", Vector3.new(0.14, 0.04, 0.04), CFrame.new(FRONT - 0.35 - i * 0.05, TOP + 0.02, MZ0 - 0.15 - i * 0.07) * CFrame.Angles(0, math.rad(20 + i * 35), 0), C.brass, Enum.Material.Metal, false, Enum.PartType.Cylinder)
	r.CastShadow = false
end

-- locker on the north end: body, door with vents and handle, a top rim
local locker = group("Locker")
local LX0, LX1, LZ0, LZ1 = WALL, WALL + 1.5, -11.42, -10.12
box(locker, "Body", LX0, LX1, FLOOR, 6.9, LZ0, LZ1, C.locker, Enum.Material.Metal, true)
box(locker, "Rim", LX0, LX1 + 0.04, 6.9, 7.0, LZ0, LZ1, C.lockerEdge, Enum.Material.Metal, false)
box(locker, "Door", LX1, LX1 + 0.04, 0.25, 6.75, LZ0 + 0.08, LZ1 - 0.08, C.locker, Enum.Material.Metal, false)
for i = 0, 3 do
	local y = 6.2 - i * 0.14
	box(locker, "Vent", LX1 + 0.04, LX1 + 0.05, y, y + 0.05, LZ0 + 0.35, LZ1 - 0.35, C.lockerEdge, nil, false)
end
box(locker, "Handle", LX1 + 0.04, LX1 + 0.1, 3.2, 3.9, LZ1 - 0.25, LZ1 - 0.19, C.handle, Enum.Material.Metal, false)
box(locker, "Tag", LX1 + 0.04, LX1 + 0.045, 5.3, 5.5, LZ0 + 0.4, LZ1 - 0.4, C.cream, nil, false)

-- stool tucked at the south end (round seat, post, foot ring, base)
local stool = group("Stool")
local SX, SZ = FRONT + 0.75, Z1 - 0.55
part(stool, "Seat", Vector3.new(0.22, 1.1, 1.1), CFrame.new(SX, 2.35, SZ) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(110, 34, 34), Enum.Material.Fabric, true, Enum.PartType.Cylinder)
part(stool, "Post", Vector3.new(0.14, 2.1, 0.14), CFrame.new(SX, 1.2, SZ), C.steel, Enum.Material.Metal, false)
part(stool, "Ring", Vector3.new(0.05, 0.7, 0.7), CFrame.new(SX, 0.9, SZ) * CFrame.Angles(0, 0, math.rad(90)), C.steel, Enum.Material.Metal, false, Enum.PartType.Cylinder)
part(stool, "Base", Vector3.new(0.1, 0.9, 0.9), CFrame.new(SX, FLOOR + 0.05, SZ) * CFrame.Angles(0, 0, math.rad(90)), C.dark, Enum.Material.Metal, false, Enum.PartType.Cylinder)

bench.Parent = garage
local n = 0
for _, d in bench:GetDescendants() do
	if d:IsA("BasePart") then
		n += 1
	end
end
return "Gunsmith bench parts: " .. n
