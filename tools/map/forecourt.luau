-- Edit-time: forecourt detail pass on Level1 (run once via Studio MCP execute_luau).
-- Replaces the paired block pumps with one dispenser per island, clads the canopy pillars,
-- trims the canopy, and rebuilds the station sign with real text. Layout and collision footprint unchanged.

local level = workspace.Map.Level1
local dressing = level.Props.Dressing
local zone = level.Structure.Zone3_Forecourt

local C = {
	cream = Color3.fromRGB(222, 214, 198),
	panel = Color3.fromRGB(196, 188, 172),
	dark = Color3.fromRGB(52, 54, 58),
	black = Color3.fromRGB(30, 30, 32),
	red = Color3.fromRGB(176, 38, 32),
	white = Color3.fromRGB(236, 232, 222),
	metal = Color3.fromRGB(150, 152, 156),
	yellow = Color3.fromRGB(214, 170, 48),
	screen = Color3.fromRGB(150, 186, 168),
	concrete = Color3.fromRGB(150, 148, 140),
}

local function part(parent, name, size, cf, color, mat, shape)
	local p
	if shape == "Wedge" then
		p = Instance.new("WedgePart")
	else
		p = Instance.new("Part")
		if shape then p.Shape = Enum.PartType[shape] end
	end
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = size.Magnitude > 2.5
	p.CanCollide = false
	p.Parent = parent
	return p
end

local function cyl(parent, name, a, b, d, color, mat)
	local len = (b - a).Magnitude + 0.1
	local cf = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0)
	return part(parent, name, Vector3.new(len, d, d), cf, color, mat, "Cylinder")
end

local function label(p, face, text, color, font)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.LightInfluence = 0
	g.Brightness = 1.4
	g.PixelsPerStud = 60
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextColor3 = color
	t.TextScaled = true
	t.FontFace = Font.fromEnum(font or Enum.Font.GothamBlack)
	t.Parent = g
	g.Parent = p
	return t
end

local function dispenser(base, name)
	local m = Instance.new("Model")
	m.Name = name
	local function at(x, y, z) return base * CFrame.new(x, y, z) end

	local plinth = part(m, "Plinth", Vector3.new(3.2, 0.3, 1.9), at(0, 0.15, 0), C.dark, Enum.Material.Metal)
	part(m, "Kick", Vector3.new(2.9, 0.35, 1.55), at(0, 0.475, 0), C.black)
	local cab = part(m, "Cabinet", Vector3.new(2.8, 2.5, 1.5), at(0, 1.9, 0), C.cream)
	cab.CanCollide = true
	part(m, "Waist", Vector3.new(3.0, 0.22, 1.65), at(0, 3.26, 0), C.dark)
	local head = part(m, "Head", Vector3.new(2.9, 2.2, 1.35), at(0, 4.47, 0), C.cream)
	head.CanCollide = true
	part(m, "Header", Vector3.new(3.0, 0.6, 1.45), at(0, 5.87, 0), C.red)
	part(m, "Stripe", Vector3.new(3.02, 0.1, 1.47), at(0, 5.62, 0), C.white)
	part(m, "RoofMid", Vector3.new(3.0, 0.25, 0.85), at(0, 6.295, 0), C.red)
	part(m, "RoofF", Vector3.new(3.0, 0.25, 0.3), at(0, 6.295, 0.575) * CFrame.Angles(0, math.pi, 0), C.red, nil, "Wedge")
	part(m, "RoofB", Vector3.new(3.0, 0.25, 0.3), at(0, 6.295, -0.575), C.red, nil, "Wedge")

	for _, s in { 1, -1 } do
		local face = s == 1 and Enum.NormalId.Back or Enum.NormalId.Front
		local z = s * 0.78
		part(m, "Door", Vector3.new(2.3, 1.7, 0.06), at(0, 2.0, z), C.panel)
		part(m, "Vent", Vector3.new(1.4, 0.12, 0.04), at(0, 1.25, s * 0.82), C.dark)
		part(m, "Bezel", Vector3.new(2.3, 1.4, 0.06), at(0, 4.6, s * 0.7), C.dark)
		local screen = part(m, "Screen", Vector3.new(1.5, 0.6, 0.04), at(-0.2, 4.9, s * 0.74), C.screen)
		label(screen, face, "0.00 GAL", C.dark, Enum.Font.Code)
		part(m, "Keypad", Vector3.new(0.5, 0.42, 0.04), at(0.75, 4.15, s * 0.74), C.metal, Enum.Material.Metal)
		for i, col in { Color3.fromRGB(200, 160, 60), Color3.fromRGB(96, 150, 96), Color3.fromRGB(76, 110, 156) } do
			part(m, "Grade", Vector3.new(0.3, 0.22, 0.04), at(-0.85 + (i - 1) * 0.42, 4.15, s * 0.74), col)
		end
		local brand = part(m, "BrandFace", Vector3.new(2.6, 0.42, 0.02), at(0, 5.9, s * 0.735), C.red)
		label(brand, face, "LAST STOP", C.white)
	end

	for _, s in { 1, -1 } do
		local side = base * CFrame.new(s * 1.45, 0, 0)
		part(m, "Holster", Vector3.new(0.2, 0.7, 0.5), side * CFrame.new(s * 0.1, 3.75, 0.2), C.dark)
		part(m, "Handle", Vector3.new(0.22, 0.6, 0.3), side * CFrame.new(s * 0.3, 3.75, 0.2) * CFrame.Angles(0, 0, s * 0.25), C.black)
		local tip = (side * CFrame.new(s * 0.3, 3.4, 0.2)).Position
		cyl(m, "Spout", tip, tip + Vector3.new(0, -0.45, 0) + base.RightVector * s * 0.1, 0.12, C.metal, Enum.Material.Metal)
		local pts = {
			Vector3.new(s * 0.32, 3.45, 0.2), Vector3.new(s * 0.55, 2.2, 0.3), Vector3.new(s * 0.5, 1.4, 0.35),
			Vector3.new(s * 0.15, 1.55, 0.35), Vector3.new(-s * 0.05, 2.6, 0.35),
		}
		for i = 1, #pts - 1 do
			cyl(m, "Hose", (side * CFrame.new(pts[i])).Position, (side * CFrame.new(pts[i + 1])).Position, 0.17, C.black)
		end
	end

	m.PrimaryPart = plinth
	return m
end

local function bollard(parent, cf)
	part(parent, "Bollard", Vector3.new(2.6, 0.55, 0.55), cf * CFrame.new(0, 1.3, 0) * CFrame.Angles(0, 0, math.pi / 2), C.yellow, nil, "Cylinder").CanCollide = true
	part(parent, "BollardBand", Vector3.new(0.25, 0.58, 0.58), cf * CFrame.new(0, 2.25, 0) * CFrame.Angles(0, 0, math.pi / 2), C.black, nil, "Cylinder")
	part(parent, "BollardCap", Vector3.new(0.55, 0.55, 0.55), cf * CFrame.new(0, 2.6, 0), C.yellow, nil, "Ball")
end

-- Pumps: one dispenser per island, bollards at the island ends, pill-shaped island ends.
for _, m in dressing:GetChildren() do
	if m.Name == "FuelPump" then m:Destroy() end
end
local islands = Instance.new("Model")
islands.Name = "PumpIslands"
for i, c in { Vector2.new(-4, -18), Vector2.new(-4, -8), Vector2.new(14, -18), Vector2.new(14, -8) } do
	local top = CFrame.new(c.X, 0.45, c.Y)
	dispenser(top, "Dispenser" .. i).Parent = islands
	for _, s in { 1, -1 } do
		part(islands, "IslandEnd", Vector3.new(0.4, 2.5, 2.5), CFrame.new(c.X + s * 3, 0.2, c.Y) * CFrame.Angles(0, 0, math.pi / 2), C.dark, Enum.Material.Concrete, "Cylinder").CanCollide = true
		part(islands, "IslandEndCap", Vector3.new(0.1, 2.6, 2.6), CFrame.new(c.X + s * 3, 0.42, c.Y) * CFrame.Angles(0, 0, math.pi / 2), C.concrete, Enum.Material.Concrete, "Cylinder")
		bollard(islands, top * CFrame.new(s * 2.55, 0, 0))
	end
end
for _, p in zone:GetChildren() do
	if p.Name == "IslandCap" then
		p.Color = C.concrete
		p.Material = Enum.Material.Concrete
	end
end
islands.Parent = dressing

-- Canopy: clad pillars (collar, cream cladding, red band) and trimmed fascia + soffit panel lines.
local canopy = Instance.new("Model")
canopy.Name = "CanopyTrim"
for _, p in zone:GetChildren() do
	if p.Name == "Pillar" then
		local x, z = p.Position.X, p.Position.Z
		part(canopy, "Collar", Vector3.new(1.8, 1.2, 1.8), CFrame.new(x, 0.6, z), C.dark, Enum.Material.Concrete).CanCollide = true
		part(canopy, "Cladding", Vector3.new(1.45, 10.8, 1.45), CFrame.new(x, 6.6, z), Color3.fromRGB(168, 164, 156))
		part(canopy, "Band", Vector3.new(1.5, 0.45, 1.5), CFrame.new(x, 3.4, z), C.red)
		part(canopy, "Band", Vector3.new(1.5, 0.15, 1.5), CFrame.new(x, 11.9, z), C.dark)
	end
end
local cf, size = zone.Canopy.CFrame, zone.Canopy.Size
for _, e in { { 0, -1, size.X + 1.2 }, { 0, 1, size.X + 1.2 }, { -1, 0, size.Z + 1.2 }, { 1, 0, size.Z + 1.2 } } do
	local along = e[1] == 0
	local pos = cf.Position + Vector3.new(e[1] * (size.X / 2 + 0.25), 0, e[2] * (size.Z / 2 + 0.25))
	local sz = along and Vector3.new(e[3], 0.2, 0.7) or Vector3.new(0.7, 0.2, e[3])
	part(canopy, "FasciaTop", sz, CFrame.new(pos + Vector3.new(0, 13.65 - pos.Y, 0)), C.dark, Enum.Material.Metal)
	part(canopy, "FasciaLip", sz, CFrame.new(pos + Vector3.new(0, 11.95 - pos.Y, 0)), C.white)
end
for x = -10, 20, 3.75 do
	part(canopy, "Soffit", Vector3.new(0.12, 0.06, size.Z - 0.4), CFrame.new(x, cf.Y - size.Y / 2 - 0.03, cf.Z), C.dark)
end
canopy.Parent = dressing

-- Station sign: real text instead of block letters; keeps the old light.
local old = dressing:FindFirstChild("StationSign")
local light = old and old:FindFirstChildWhichIsA("Light", true)
local sign = Instance.new("Model")
sign.Name = "StationSign"
local o = CFrame.new(26, 0, -27)
part(sign, "Footing", Vector3.new(4.2, 0.8, 1.4), o * CFrame.new(0, 0.4, 0), C.concrete, Enum.Material.Concrete).CanCollide = true
for _, s in { 1, -1 } do
	part(sign, "Pole", Vector3.new(0.5, 9.4, 0.5), o * CFrame.new(s * 1.5, 5.1, 0), C.dark, Enum.Material.Metal).CanCollide = true
end
local prices = part(sign, "PriceBoard", Vector3.new(4.4, 3.4, 0.6), o * CFrame.new(0, 7.6, 0), C.black)
part(sign, "PriceFrame", Vector3.new(4.6, 3.6, 0.5), o * CFrame.new(0, 7.6, 0), C.dark, Enum.Material.Metal)
local brand = part(sign, "Brand", Vector3.new(5.0, 2.8, 0.8), o * CFrame.new(0, 11.0, 0), C.red)
part(sign, "BrandFrame", Vector3.new(5.2, 3.0, 0.7), o * CFrame.new(0, 11.0, 0), C.white)
part(sign, "Cap", Vector3.new(5.4, 0.25, 1.0), o * CFrame.new(0, 12.62, 0), C.dark, Enum.Material.Metal)
for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
	local t = label(brand, face, "LAST STOP\nGAS", C.white)
	t.Size = UDim2.fromScale(0.9, 0.85)
	t.Position = UDim2.fromScale(0.05, 0.075)
	local p = label(prices, face, "REG  3.49\nPLUS 3.69\nDSL  3.99", Color3.fromRGB(255, 176, 60), Enum.Font.Code)
	p.Size = UDim2.fromScale(0.86, 0.86)
	p.Position = UDim2.fromScale(0.07, 0.07)
	p.TextXAlignment = Enum.TextXAlignment.Left
end
if light then
	light.Parent = brand
end
sign.PrimaryPart = brand
if old then old:Destroy() end
sign.Parent = dressing

return "forecourt detailed"
