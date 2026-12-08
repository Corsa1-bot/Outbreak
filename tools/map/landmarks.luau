-- Edit-time builder (paste into execute_luau, Edit; then save_place): landmarks that make the Vault Cell and the
-- gunsmith bench easy to find and stand out (user 2026-12-09: "players wont find the attachment workbench easily ...
-- the pack a punch isnt really standing out"). Idempotent: removes its own folders first.
--   Bunker.VaultDress: real bunker hardware, no neon shapes (the first pass of pylons / neon frames / a glowing ring
--     "looked wayyyy too AI"): an exhaust duct + caged beacon on the roof (height), a pendant lamp whose bare bulb
--     carries the element colour, a yellow steel sign on chains, cables to a wall box, survivor
--     spray paint with hand-sprayed arrows on the bunker head + the stair shaft.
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
local OSWALD = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)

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

-- (rework 2026-12-08, user: "looks wayyyy too AI": no neon pylons / neon frames / glowing floor ring. Real bunker
-- hardware instead; the only glowing bits are one pendant bulb and the roof beacon, which carry the element colour.)
local GREEN = Color3.fromRGB(62, 74, 58) -- enamel lamp shade, same olive as the bunker doors
local YELLOW = Color3.fromRGB(214, 172, 52) -- floor / sign paint
local SPRAY = Color3.fromRGB(228, 226, 214)
local MARKER = Font.new("rbxasset://fonts/families/PermanentMarker.json")

-- 1. height: an exhaust duct from the roof's back-left corner up into the ceiling + a caged beacon on the back-right
local roof = 6.15
local duct = Instance.new("Model")
duct.Name = "Duct"
duct.Parent = dress
deco(cyl(duct, "Pipe", 0.85, CEIL - roof, L(-1.55, (CEIL + roof) / 2, 1.05), STEEL))
deco(cyl(duct, "FlangeLow", 1.15, 0.18, L(-1.55, roof + 0.09, 1.05), DARK))
deco(cyl(duct, "FlangeMid", 1.05, 0.14, L(-1.55, 8.6, 1.05), DARK))
deco(cyl(duct, "FlangeTop", 1.2, 0.2, L(-1.55, CEIL - 0.1, 1.05), DARK))
deco(part(duct, "Strap", Vector3.new(0.12, 0.9, 1.0), L(-1.0, 9.6, 1.05) * CFrame.Angles(0, 0, math.rad(-12)), DARK))
local beacon = Instance.new("Model")
beacon.Name = "Beacon"
beacon.Parent = dress
deco(cyl(beacon, "Base", 0.9, 0.3, L(1.6, roof + 0.15, 0.9), DARK))
local dome = glow(deco(part(beacon, "Dome", Vector3.new(0.62, 0.62, 0.62), L(1.6, roof + 0.55, 0.9), ICE, nil, Enum.PartType.Ball)), "Vault")
local bl = Instance.new("PointLight")
bl.Range, bl.Brightness, bl.Color, bl.Shadows = 7, 0.8, ICE, false
bl.Parent = dome
for i = 0, 3 do -- the wire cage
	local a = i * math.pi / 2
	deco(part(beacon, "Cage" .. i, Vector3.new(0.05, 0.62, 0.05), L(1.6 + math.cos(a) * 0.36, roof + 0.6, 0.9 + math.sin(a) * 0.36), DARK))
end
deco(cyl(beacon, "CageTop", 0.8, 0.06, L(1.6, roof + 0.93, 0.9), DARK))

-- 2. the pendant lamp over the apron, off to one side (centred, its cord cut the sign in half from the door): cord, enamel shade, bare bulb (the element colour), light down on the machine face
local lamp = Instance.new("Model")
lamp.Name = "Pendant"
lamp.Parent = dress
local LY, LX = 8.1, -3.1
deco(part(lamp, "Rose", Vector3.new(0.5, 0.12, 0.5), L(LX, CEIL - 0.06, -3.9), DARK))
deco(part(lamp, "Cord", Vector3.new(0.07, CEIL - LY - 0.5, 0.07), L(LX, (CEIL + LY + 0.5) / 2, -3.9), RUBBER, Enum.Material.Rubber))
deco(cyl(lamp, "Cap", 0.4, 0.3, L(LX, LY + 0.45, -3.9), DARK))
deco(cyl(lamp, "ShadeTop", 0.9, 0.18, L(LX, LY + 0.28, -3.9), GREEN, Enum.Material.SmoothPlastic))
deco(cyl(lamp, "Shade", 1.9, 0.22, L(LX, LY + 0.1, -3.9), GREEN, Enum.Material.SmoothPlastic))
local bulb = glow(deco(part(lamp, "Bulb", Vector3.new(0.42, 0.42, 0.42), L(LX, LY - 0.12, -3.9), ICE, nil, Enum.PartType.Ball)), "Vault")
local spotLight = Instance.new("SpotLight")
spotLight.Name = "VaultSpot"
spotLight.Face = Enum.NormalId.Bottom
spotLight.Angle, spotLight.Range, spotLight.Brightness, spotLight.Color, spotLight.Shadows = 80, 16, 3, ICE, false
spotLight.Parent = bulb

-- 3. the sign: a yellow-painted steel plate on two chains over the machine, black lettering, hung a little crooked
local sign = Instance.new("Model")
sign.Name = "Sign"
sign.Parent = dress
local signAt = L(0.15, 9.55, -2.4) * CFrame.Angles(0, 0, math.rad(2.5))
local plate = deco(part(sign, "Plate", Vector3.new(4.8, 1.05, 0.1), signAt, YELLOW, Enum.Material.SmoothPlastic))
for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
	text(plate, face, "VAULT CELL", Color3.fromRGB(28, 28, 30), OSWALD, 0.78)
end
for i, x in { -2.15, 2.15 } do
	for j = 0, 1 do -- bolt heads
		deco(part(sign, "Bolt" .. i .. j, Vector3.new(0.12, 0.12, 0.16), signAt * CFrame.new(x, 0.32 - j * 0.64, 0), DARK, nil, Enum.PartType.Ball))
	end
	local top = (signAt * CFrame.new(x, 0.52, 0)).Position
	local cl = CEIL - (top.Y - at.Position.Y)
	deco(part(sign, "Chain" .. i, Vector3.new(0.09, cl, 0.09), CFrame.new(top + Vector3.new(0, cl / 2, 0)) * at.Rotation, DARK))
end

-- 5. power: two cables from the machine's back to a junction box on the back wall (inner face 16 studs behind)
local box = deco(part(dress, "JunctionBox", Vector3.new(1.3, 1.6, 0.45), L(2.4, 3.6, 15.75), GREEN, Enum.Material.SmoothPlastic))
local _ = box
deco(part(dress, "BoxLabel", Vector3.new(0.7, 0.35, 0.02), L(2.4, 3.95, 15.52), YELLOW, Enum.Material.SmoothPlastic))
for i, x in { 2.15, 2.6 } do
	local w = 0.26 - (i - 1) * 0.06
	deco(part(dress, "CableFloor" .. i, Vector3.new(w, w, 13.0), L(x + (i - 1) * 0.12, w / 2, 9.25) * CFrame.Angles(0, math.rad(i == 1 and 0.6 or -0.9), 0),
		RUBBER, Enum.Material.Rubber))
	deco(part(dress, "CableWall" .. i, Vector3.new(w, 2.85, w), L(x + (i - 1) * 0.12, 1.42, 15.85 - w / 2), RUBBER, Enum.Material.Rubber))
end

-- 6. survivor spray paint for the way down: hand-written text + a 3-stroke sprayed arrow, a little crooked
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
ray.FilterDescendantsInstances = { dress }
local function stroke(parent, name, a, b, n, w)
	local mid = (a + b) / 2
	local p = deco(part(parent, name, Vector3.new(w, (b - a).Magnitude + w * 0.6, 0.04), CFrame.lookAt(mid, mid + n, (b - a).Unit), SPRAY,
		Enum.Material.SmoothPlastic))
	p.Transparency = 0.18
	return p
end
-- text centred `pos` on the wall, then an arrow from `from` along world direction `dir`
local function spray(name, origin, cast, w, h, str, tilt, arrowAt, dir, len)
	local hit = workspace:Raycast(origin, cast, ray)
	if not hit then
		warn("[landmarks] no wall for " .. name)
		return
	end
	local n = hit.Normal
	local g = Instance.new("Model")
	g.Name = name
	g.Parent = dress
	local pos = hit.Position + n * 0.05
	local p = deco(part(g, "Text", Vector3.new(w, h, 0.04), CFrame.lookAt(pos, pos + n, Vector3.yAxis), SPRAY, Enum.Material.SmoothPlastic))
	p.Transparency = 1
	local _, l = text(p, Enum.NormalId.Front, str, SPRAY, MARKER, 1)
	l.TextTransparency, l.Rotation = 0.12, tilt
	-- the arrow, on the same wall plane
	local a = hit.Position + n * 0.05 + arrowAt
	a = a - n * (a - pos):Dot(n)
	local d = (dir - n * dir:Dot(n)).Unit
	local tip = a + d * len
	stroke(g, "ArrowShaft", a, tip, n, 0.26)
	for i, s in { 1, -1 } do
		local back = CFrame.fromAxisAngle(n, s * math.rad(145)):VectorToWorldSpace(d)
		stroke(g, "ArrowHead" .. i, tip, tip + back * len * 0.38, n, 0.24)
	end
end
-- outside, on the bunker head over the door: "VAULT CELL", arrow down at the door
local door = bunker:FindFirstChild("Door")
local dcf, dsize = door:GetBoundingBox()
local headY = dcf.Position.Y + dsize.Y / 2 + 1.7
spray("SprayHead", Vector3.new(dcf.Position.X - 8, headY, dcf.Position.Z - 0.6), Vector3.new(12, 0, 0), 5.6, 1.8, "VAULT CELL", -3,
	Vector3.new(0, -0.2, 3.6), Vector3.new(0.2, -1, 0.15), 1.6)
-- the stair shaft's left wall, eye height a few steps down: text + an arrow pointing on down the stairs
local sx = 190
local floorHit = workspace:Raycast(Vector3.new(sx, 3, 78), Vector3.new(0, -20, 0), ray)
local fy = floorHit and floorHit.Position.Y or -2
spray("SprayShaft", Vector3.new(sx, fy + 3.4, 78), Vector3.new(0, 0, -8), 4.4, 1.5, "VAULT CELL", 4,
	Vector3.new(-0.4, -1.4, 0), Vector3.new(1, -0.55, 0), 2.6)

print("[landmarks] bunker dress built")
