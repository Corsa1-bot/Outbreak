-- Edit-time builder (paste into execute_luau, Edit; then save_place): landmarks that make the Vault Cell and the
-- gunsmith bench easy to find and stand out (user 2026-12-09: "players wont find the attachment workbench easily ...
-- the pack a punch isnt really standing out"). Idempotent: removes its own folders first.
--   Bunker.VaultDress: real bunker hardware, no neon shapes (the first pass of pylons / neon frames / a glowing ring
--     "looked wayyyy too AI"): an exhaust duct + caged beacon on the roof (height), a pendant lamp whose bare bulb
--     carries the element colour, a yellow steel sign on chains, cables to a wall box, survivor
--     graffiti on the bunker head + the stair shaft.
--   Garage.GunsmithDress: a graffiti trail in the map's spray font (Shop side of the door -> the west wall ahead ->
--     floor arrows round the car lift -> over the bench), a caged work light on the bench, and the door prompt reads
--     "GUNSMITH INSIDE".
-- Glowing parts carry attr LandmarkGlow = "Vault"; World/Landmarks colours + pulses them (they cycle the 4 element
-- colours with World/VaultCell's idle look).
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

-- an enamel shade that tapers like a cone (3 stepped discs; one flat disc read as a plate from below)
local function shade(model, at, color)
	deco(cyl(model, "Cap", 0.4, 0.3, at * CFrame.new(0, 0.62, 0), DARK))
	deco(cyl(model, "ShadeTop", 0.8, 0.16, at * CFrame.new(0, 0.42, 0), color, Enum.Material.SmoothPlastic))
	deco(cyl(model, "ShadeMid", 1.35, 0.16, at * CFrame.new(0, 0.27, 0), color, Enum.Material.SmoothPlastic))
	deco(cyl(model, "Shade", 1.9, 0.16, at * CFrame.new(0, 0.12, 0), color, Enum.Material.SmoothPlastic))
end

-- 1. height: an exhaust duct from the roof's back-left corner up into the ceiling + a caged beacon on the back-right
local roof = 6.15
local duct = Instance.new("Model")
duct.Name = "Duct"
duct.Parent = dress
deco(cyl(duct, "Pipe", 0.85, CEIL - roof, L(-1.55, (CEIL + roof) / 2, 1.05), STEEL))
deco(cyl(duct, "FlangeLow", 1.15, 0.18, L(-1.55, roof + 0.09, 1.05), DARK))
deco(cyl(duct, "FlangeMid", 1.05, 0.14, L(-1.55, 8.6, 1.05), DARK))
deco(cyl(duct, "FlangeTop", 1.2, 0.2, L(-1.55, CEIL - 0.1, 1.05), DARK))
local beacon = Instance.new("Model")
beacon.Name = "VaultBeacon" -- (World/Look grades lights by fixture name: "Beacon" is the 0.5 roof beacons)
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
lamp.Name = "VaultLamp" -- (World/Look.LIGHTS.VaultLamp)
lamp.Parent = dress
local LY, LX = 8.1, -3.1
deco(part(lamp, "Rose", Vector3.new(0.5, 0.12, 0.5), L(LX, CEIL - 0.06, -3.9), DARK))
deco(part(lamp, "Cord", Vector3.new(0.07, CEIL - LY - 0.75, 0.07), L(LX, (CEIL + LY + 0.75) / 2, -3.9), RUBBER, Enum.Material.Rubber))
shade(lamp, L(LX, LY, -3.9), GREEN)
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

-- 5. power: two cables from the machine's back to a junction box on the back wall (inner face 16 studs behind;
--    the wall runs touch it)
local box = deco(part(dress, "JunctionBox", Vector3.new(1.3, 1.6, 0.45), L(2.4, 3.6, 15.75), GREEN, Enum.Material.SmoothPlastic))
local _ = box
deco(part(dress, "BoxLabel", Vector3.new(0.7, 0.35, 0.02), L(2.4, 3.95, 15.52), YELLOW, Enum.Material.SmoothPlastic))
for i, x in { 2.15, 2.6 } do
	local w = 0.26 - (i - 1) * 0.06
	deco(part(dress, "CableFloor" .. i, Vector3.new(w, w, 13.0), L(x + (i - 1) * 0.12, w / 2, 9.25) * CFrame.Angles(0, math.rad(i == 1 and 0.6 or -0.9), 0),
		RUBBER, Enum.Material.Rubber))
	deco(part(dress, "CableWall" .. i, Vector3.new(w, 2.85, w), L(x + (i - 1) * 0.12, 1.42, 15.98 - w / 2), RUBBER, Enum.Material.Rubber))
end

-- 6. survivor graffiti for the way down, in the map's own spray font (Shared.Modules.Graffiti, like "NO WAY OUT")
local Graffiti = require(game:GetService("ReplicatedStorage").Shared.Modules.Graffiti)
local WHITE = Color3.fromRGB(217, 214, 200)
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
ray.FilterDescendantsInstances = { dress }
-- an invisible carrier on a surface (Front = the surface normal, text up = `up`), the letters sprayed on it
local function sprayAt(parent, name, pos, normal, up, w, h, str, slant)
	local p = deco(part(parent, name, Vector3.new(w, h, 0.05), CFrame.lookAt(pos, pos + normal, up), WHITE, Enum.Material.SmoothPlastic))
	p.Transparency = 1
	Graffiti.write(p, str, "SPRAY", WHITE, { slant = slant })
	return p
end
local function onWall(parent, name, origin, cast, w, h, str, slant)
	local hit = workspace:Raycast(origin, cast, ray)
	if not hit then
		warn("[landmarks] no wall for " .. name)
		return
	end
	return sprayAt(parent, name, hit.Position + hit.Normal * 0.04, hit.Normal, Vector3.yAxis, w, h, str, slant)
end
-- outside, on the dark lintel band right over the door (BunkerHead_C8, front face ~x 180.3; the head collider behind
-- it hid half the letters). Placed off the mesh, not by raycast: the bunker meshes are CanQuery off.
local lintel = bunker:FindFirstChild("BunkerHead_C8", true)
local lx = lintel and lintel.Position.X - lintel.Size.Z / 2 - 0.04 or 180.28
sprayAt(dress, "SprayHead", Vector3.new(lx, lintel and lintel.Position.Y or 10.05, 78), -Vector3.xAxis, Vector3.yAxis, 6.6, 1.35,
	"VAULT CELL ↓", -2)
-- the stair shaft's left wall, eye height a few steps down, pointing on down the stairs
local floorHit = workspace:Raycast(Vector3.new(190, 3, 78), Vector3.new(0, -20, 0), ray)
local fy = floorHit and floorHit.Position.Y or -2
onWall(dress, "SprayShaft", Vector3.new(190, fy + 3.2, 78), Vector3.new(0, 0, -8), 5.6, 1.7, "VAULT CELL →", 3)
print("[landmarks] bunker dress built")

----------------------------------------------------------------------------------------------------------------------
-- GARAGE: the bench (Model Gunsmith, west wall x -61.5, z -10..-4.4) sits behind the car lift (LiftB x -43..-29,
-- z -2.5..14.5) from the Shop door (x -25, z 20; players walk in facing west, the bench is to their RIGHT past the
-- lift). A graffiti trail from the Shop side of the door to the bench + a caged work light that makes it the
-- brightest corner of the room, power or not.
local garage = structure.LastStop.Garage
local oldG = garage:FindFirstChild("GunsmithDress")
if oldG then
	oldG:Destroy()
end
local gd = Instance.new("Model")
gd.Name = "GunsmithDress"
gd.Parent = garage
ray.FilterDescendantsInstances = { dress, gd }
-- 1. the Shop side of the Garage door: on the wall left of the door at eye height, over the blood splat (z 25..29,
--    y < 6), the arrow at the door (over the door it was squeezed under the ceiling tiles: "placed poorly")
onWall(gd, "SprayShopDoor", Vector3.new(-15, 7.0, 27.1), Vector3.new(-20, 0, 0), 5.4, 1.9, "GUNSMITH →", -3)
-- 2. (a "GUNSMITH →" on the west wall between the windows was cut by the user: the floor arrows carry the way)
-- 3. arrows sprayed on the floor (top 0.02) round the north end of the lift and down its west side
local function onFloor(name, x, z, dir, w, h, str, slant)
	return sprayAt(gd, name, Vector3.new(x, 0.07, z), Vector3.yAxis, dir.Unit, w, h, str, slant)
end
onFloor("FloorDoor", -31, 16.8, Vector3.new(-1, 0, 0), 4.6, 3.8, "GUNSMITH\n↑", 2)
onFloor("FloorBend", -46.5, 16.5, Vector3.new(-0.6, 0, -1), 2.6, 3.2, "↑", -4)
onFloor("FloorSide", -50.5, 6, Vector3.new(0, 0, -1), 2.6, 3.2, "↑", 3)
onFloor("FloorBench", -54.5, -3.2, Vector3.new(-1, 0, -0.9), 2.6, 3.2, "↑", -2)
-- 4. over the bench: above the upper cabinet (top ~8.4), under the beams
onWall(gd, "SprayBench", Vector3.new(-50, 11.1, -7.6), Vector3.new(-20, 0, 0), 7.2, 2.7, "GUNSMITH", -2)
-- 5. the work light: a caged steel shade on a cord in front of the bench (roof underside 14.6), cool white light down
local wl = Instance.new("Model")
wl.Name = "GunsmithWorkLight" -- (World/Look.LIGHTS + NEON_KEEP GunsmithWorkLight)
wl.Parent = gd
local WX, WY, WZ, TOP = -57.6, 11.0, -7.4, 14.6
deco(part(wl, "Rose", Vector3.new(0.5, 0.12, 0.5), CFrame.new(WX, TOP - 0.06, WZ), DARK))
deco(part(wl, "Cord", Vector3.new(0.07, TOP - WY - 0.75, 0.07), CFrame.new(WX, (TOP + WY + 0.75) / 2, WZ), RUBBER, Enum.Material.Rubber))
shade(wl, CFrame.new(WX, WY, WZ), STEEL)
local wb = deco(part(wl, "GunsmithWorkLight_Glow_Bulb", Vector3.new(0.4, 0.4, 0.4), CFrame.new(WX, WY - 0.1, WZ), Color3.fromRGB(235, 242, 255), Enum.Material.Neon,
	Enum.PartType.Ball))
for i = 0, 3 do -- the guard wires under the shade
	local a = i * math.pi / 2 + math.pi / 4
	deco(part(wl, "Guard" .. i, Vector3.new(0.05, 0.45, 0.05), CFrame.new(WX + math.cos(a) * 0.4, WY - 0.18, WZ + math.sin(a) * 0.4), DARK))
end
local ws = Instance.new("SpotLight")
ws.Name = "WorkSpot"
ws.Face, ws.Angle, ws.Range, ws.Brightness, ws.Color, ws.Shadows = Enum.NormalId.Bottom, 75, 16, 3, Color3.fromRGB(235, 242, 255), true
ws.Parent = wb
-- 6. the door prompt names what's inside (UI/ActionPrompt shows ObjectText under the action)
local bp = level.Buyables:FindFirstChild("Buy_Door_Garage")
local pr = bp and bp:FindFirstChildWhichIsA("ProximityPrompt", true)
if pr then
	pr.ObjectText = "GUNSMITH INSIDE"
end
print("[landmarks] garage dress built")
