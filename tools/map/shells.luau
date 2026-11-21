-- Edit-time: Map 1 rework, slice 2 = building shells (paste HELPERS + one SECTION per execute_luau call).
-- Exterior facade layers (brick/steel plinths, reveals, ribs), storefront glass, parapets + coping, roof kit
-- (HVAC, vents, hatch, pipes), downpipes, wall-pack lights over the window spawns, signs.
-- All parts go in Structure.Shells.<Building>, CanCollide/CanQuery false (bullets + zombies unaffected).
-- Facade runs are found by raycasting the real wall parts, so window + door openings are skipped automatically.

---------------------------------------------------------------- HELPERS
local level = workspace.Map.Level1
local S = level.Structure
local shells = S:FindFirstChild("Shells")
if not shells then
	shells = Instance.new("Model")
	shells.Name = "Shells"
	shells.Parent = S
end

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
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = size.Magnitude > 4
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function group(name)
	if shells:FindFirstChild(name) then shells[name]:Destroy() end
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = shells
	return m
end

local floors = {}
for _, z in S:GetChildren() do
	local f = z:FindFirstChild("Floor")
	if f then table.insert(floors, f) end
end
local function indoors(p)
	for _, f in floors do
		local l = f.CFrame:PointToObjectSpace(p)
		if math.abs(l.X) < f.Size.X / 2 and math.abs(l.Z) < f.Size.Z / 2 then return true end
	end
	return false
end

-- A face = { a = Vector3 (start on the outer wall face, y ignored), b = Vector3 (end), n = Vector3 outward normal }.
-- Returns runs { {t0, t1} } in studs along a→b where the zone's walls cover y0..y1 and the outside isn't another room.
local function runs(zone, face, y0, y1)
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Include
	ray.FilterDescendantsInstances = { zone }
	local dir = (face.b - face.a) * Vector3.new(1, 0, 1)
	local len = dir.Magnitude
	dir = dir.Unit
	local out, start = {}, nil
	local step = 0.25
	local t = step / 2
	while t < len do
		local base = face.a * Vector3.new(1, 0, 1) + dir * t
		local ok = not indoors(base + face.n * 1.5)
		if ok then
			for _, y in { y0 + 0.15, (y0 + y1) / 2, y1 - 0.15 } do
				local o = base + Vector3.new(0, y, 0) + face.n * 2
				local hit = workspace:Raycast(o, -face.n * 2.4, ray)
				if not (hit and hit.Instance.Name:find("Wall") and math.abs((hit.Position - o).Magnitude - 2) < 0.3) then
					ok = false
					break
				end
			end
		end
		if ok and not start then start = t - step / 2 end
		if not ok and start then
			table.insert(out, { start, t - step / 2 })
			start = nil
		end
		t += step
	end
	if start then table.insert(out, { start, len }) end
	return out, dir
end

-- Lay a band (y0..y1, `depth` proud of the face) along every run of a face.
local function band(parent, zone, face, y0, y1, depth, color, mat, name, minLen)
	local rs, dir = runs(zone, face, y0, y1)
	local made = {}
	for _, r in rs do
		local l = r[2] - r[1]
		if l >= (minLen or 0.5) then
			local mid = face.a * Vector3.new(1, 0, 1) + dir * ((r[1] + r[2]) / 2) + face.n * (depth / 2) + Vector3.new(0, (y0 + y1) / 2, 0)
			local cf = CFrame.fromMatrix(mid, dir, Vector3.yAxis)
			table.insert(made, part(parent, name, Vector3.new(l, y1 - y0, depth), cf, color, mat))
		end
	end
	return made, rs, dir
end

local function gui(p, face, ppst, light)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.LightInfluence = light or 1
	g.PixelsPerStud = ppst
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.Parent = p
	return g
end
local function label(g, t, pos, size, col, font)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = pos
	l.Size = size
	l.Text = t
	l.TextScaled = true
	l.TextColor3 = col
	l.FontFace = Font.fromEnum(font or Enum.Font.GothamBlack)
	l.Parent = g
	return l
end

-- Parapet + coping around a roof rectangle (x0..x1, z0..z1) standing on roofTop.
local function parapet(parent, x0, x1, z0, z1, roofTop, h, wallColor, copeColor, skip)
	skip = skip or {}
	local t = 0.6
	local sides = {
		N = { Vector3.new((x0 + x1) / 2, 0, z0 + t / 2), Vector3.new(x1 - x0, 0, t) },
		S = { Vector3.new((x0 + x1) / 2, 0, z1 - t / 2), Vector3.new(x1 - x0, 0, t) },
		W = { Vector3.new(x0 + t / 2, 0, (z0 + z1) / 2), Vector3.new(t, 0, z1 - z0 - 2 * t) },
		E = { Vector3.new(x1 - t / 2, 0, (z0 + z1) / 2), Vector3.new(t, 0, z1 - z0 - 2 * t) },
	}
	for k, s in sides do
		if not skip[k] then
			part(parent, "Parapet", s[2] + Vector3.new(0, h, 0), CFrame.new(s[1] + Vector3.new(0, roofTop + h / 2, 0)), wallColor, Enum.Material.Concrete)
			local cs = s[2] + Vector3.new(s[2].X > t and 0.5 or 0.5, 0.25, s[2].Z > t and 0.5 or 0.5)
			part(parent, "Coping", cs, CFrame.new(s[1] + Vector3.new(0, roofTop + h + 0.125, 0)), copeColor, Enum.Material.Metal)
		end
	end
end

-- Rooftop HVAC unit: cabinet, louvres, fan shroud, curb.
local function hvac(parent, cf, w, d)
	local m = Instance.new("Model")
	m.Name = "HVAC"
	local grey = Color3.fromRGB(128, 132, 130)
	part(m, "Curb", Vector3.new(w + 0.4, 0.5, d + 0.4), cf * CFrame.new(0, 0.25, 0), Color3.fromRGB(70, 72, 72), Enum.Material.Metal)
	part(m, "Cabinet", Vector3.new(w, 2.4, d), cf * CFrame.new(0, 1.7, 0), grey, Enum.Material.Metal)
	for i = 0, 5 do
		part(m, "Louvre", Vector3.new(w * 0.7, 0.08, 0.06), cf * CFrame.new(0, 1.0 + i * 0.28, d / 2 + 0.03), Color3.fromRGB(84, 88, 88), Enum.Material.Metal)
	end
	part(m, "Shroud", Vector3.new(0.4, d * 0.7, d * 0.7), cf * CFrame.new(w * 0.2, 3.05, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(96, 100, 100), Enum.Material.Metal, "Cylinder")
	part(m, "FanGrill", Vector3.new(0.05, d * 0.6, d * 0.6), cf * CFrame.new(w * 0.2, 3.27, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(40, 42, 44), Enum.Material.Metal, "Cylinder")
	part(m, "Duct", Vector3.new(1.2, 1.2, 1.6), cf * CFrame.new(-w / 2 - 0.6, 1.0, 0), grey, Enum.Material.Metal)
	m.Parent = parent
	return m
end

local function ventPipe(parent, pos, h, r)
	part(parent, "VentPipe", Vector3.new(h, r, r), CFrame.new(pos + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(110, 112, 112), Enum.Material.Metal, "Cylinder")
	part(parent, "VentCap", Vector3.new(0.2, r * 1.8, r * 1.8), CFrame.new(pos + Vector3.new(0, h + 0.25, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(80, 82, 82), Enum.Material.Metal, "Cylinder")
end

-- Wall pack light: box + lens on a face at height y, shining down/out.
local function wallPack(parent, pos, n, color, bright)
	local cf = CFrame.lookAt(pos, pos + n)
	local m = Instance.new("Model")
	m.Name = "WallPack"
	part(m, "Housing", Vector3.new(1.1, 0.8, 0.6), cf * CFrame.new(0, 0, -0.3), Color3.fromRGB(46, 48, 50), Enum.Material.Metal)
	local lens = part(m, "Lens", Vector3.new(0.9, 0.08, 0.45), cf * CFrame.new(0, -0.42, -0.3), color, Enum.Material.Neon)
	local s = Instance.new("SpotLight")
	s.Face = Enum.NormalId.Bottom
	s.Angle = 120
	s.Range = 18
	s.Brightness = bright or 1.6
	s.Color = color
	s.Shadows = false
	s.Parent = lens
	m.Parent = parent
	return m
end

-- Downpipe from the roof edge to the ground on a face point.
local function downpipe(parent, pos, n, top)
	local p = pos + n * 0.35
	part(parent, "Downpipe", Vector3.new(0.4, top, 0.4), CFrame.new(p.X, top / 2, p.Z), Color3.fromRGB(88, 92, 94), Enum.Material.Metal)
	part(parent, "Hopper", Vector3.new(0.9, 0.7, 0.9), CFrame.new(p.X, top - 0.2, p.Z), Color3.fromRGB(88, 92, 94), Enum.Material.Metal)
	part(parent, "Shoe", Vector3.new(0.4, 0.4, 0.9), CFrame.lookAt(Vector3.new(p.X, 0.3, p.Z), Vector3.new(p.X, 0.3, p.Z) + n) * CFrame.new(0, 0, -0.3), Color3.fromRGB(88, 92, 94), Enum.Material.Metal)
	for y = 2, top - 2, 4 do
		part(parent, "Bracket", Vector3.new(0.6, 0.12, 0.6), CFrame.new(p.X, y, p.Z), Color3.fromRGB(60, 62, 64), Enum.Material.Metal)
	end
end

-- Storefront glass: frame + panes + mullions on one side of a wall (n = the side's normal).
local function storefront(parent, centre, along, n, width, y0, y1, panes, inside)
	local cf = CFrame.fromMatrix(centre, along, Vector3.yAxis, -n) -- local X along the wall, -Z out of the face
	local frame = Color3.fromRGB(66, 70, 74)
	local glass = Color3.fromRGB(30, 40, 46)
	local h = y1 - y0
	local yc = (y0 + y1) / 2
	local g = part(parent, "Glass", Vector3.new(width, h, 0.1), cf * CFrame.new(0, yc, -0.05), glass, Enum.Material.SmoothPlastic)
	g.Reflectance = 0.14
	part(parent, "FrameTop", Vector3.new(width + 0.3, 0.3, 0.25), cf * CFrame.new(0, y1 + 0.15, -0.12), frame, Enum.Material.Metal)
	part(parent, "Sill", Vector3.new(width + 0.5, 0.25, 0.45), cf * CFrame.new(0, y0 - 0.12, -0.22), frame, Enum.Material.Metal)
	for i = 0, panes do
		local x = -width / 2 + i * width / panes
		part(parent, "Mullion", Vector3.new(0.25, h, 0.22), cf * CFrame.new(x, yc, -0.11), frame, Enum.Material.Metal)
	end
	if inside then -- half-drawn blinds seen from inside
		for y = y1 - 0.25, y1 - h * 0.45, -0.22 do
			part(parent, "Blind", Vector3.new(width - 0.3, 0.06, 0.12), cf * CFrame.new(0, y, -0.18) * CFrame.Angles(0.3, 0, 0), Color3.fromRGB(176, 170, 156))
		end
	end
	return g
end

---------------------------------------------------------------- SECTION SHOP
do
	local zone = S.Zone1_Shop
	local g = group("Shop")
	local faces = {
		N = { a = Vector3.new(-20.5, 0, 7.5), b = Vector3.new(20.5, 0, 7.5), n = Vector3.new(0, 0, -1) },
		S = { a = Vector3.new(-20.5, 0, 38.5), b = Vector3.new(20.5, 0, 38.5), n = Vector3.new(0, 0, 1) },
		W = { a = Vector3.new(-20.5, 0, 7.5), b = Vector3.new(-20.5, 0, 38.5), n = Vector3.new(-1, 0, 0) },
		E = { a = Vector3.new(20.5, 0, 7.5), b = Vector3.new(20.5, 0, 38.5), n = Vector3.new(1, 0, 0) },
	}
	local brick = Color3.fromRGB(104, 66, 56)
	local cap = Color3.fromRGB(118, 116, 110)
	for _, f in faces do
		band(g, zone, f, 0, 3.0, 0.35, brick, Enum.Material.Brick, "BrickPlinth")
		band(g, zone, f, 3.0, 3.25, 0.55, cap, Enum.Material.Concrete, "PlinthCap")
		band(g, zone, f, 9.9, 10.15, 0.12, Color3.fromRGB(84, 88, 84), Enum.Material.Concrete, "Reveal")
		band(g, zone, f, 13.4, 14.0, 0.25, cap, Enum.Material.Concrete, "Cornice")
	end
	-- Storefront glass either side of the door (outside + inside with blinds).
	for _, x in { -10.6, 10.6 } do
		storefront(g, Vector3.new(x, 0, 7.5), Vector3.new(1, 0, 0), Vector3.new(0, 0, -1), 11.5, 3.4, 8.2, 4, false)
		storefront(g, Vector3.new(x, 0, 8.5), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), 11.5, 3.4, 8.2, 4, true)
	end
	-- Door frame + push bar + hours decal around the front opening (x -3..3).
	part(g, "DoorJamb", Vector3.new(0.35, 9, 0.5), CFrame.new(-3.15, 4.5, 7.45), Color3.fromRGB(66, 70, 74), Enum.Material.Metal)
	part(g, "DoorJamb", Vector3.new(0.35, 9, 0.5), CFrame.new(3.15, 4.5, 7.45), Color3.fromRGB(66, 70, 74), Enum.Material.Metal)
	local hours = part(g, "HoursPlate", Vector3.new(2.2, 1.4, 0.05), CFrame.new(6.4, 6.4, 7.36), Color3.fromRGB(30, 40, 46))
	local hg = gui(hours, Enum.NormalId.Front, 60, 0.4)
	label(hg, "OPEN 24 HRS\nCASH · CARD", UDim2.fromScale(0.05, 0.1), UDim2.fromScale(0.9, 0.8), Color3.fromRGB(220, 214, 196), Enum.Font.GothamBold)
	-- Awning across the front: sloped steel deck on brackets, red fascia.
	local aw = CFrame.new(0, 9.75, 6.0) * CFrame.Angles(math.rad(-10), 0, 0)
	part(g, "AwningDeck", Vector3.new(34, 0.25, 3.2), aw, Color3.fromRGB(84, 88, 90), Enum.Material.Metal)
	part(g, "AwningFascia", Vector3.new(34.2, 0.7, 0.2), aw * CFrame.new(0, -0.1, -1.65), Color3.fromRGB(142, 42, 36))
	for _, x in { -16, -8, 8, 16 } do
		part(g, "AwningBracket", Vector3.new(0.2, 0.2, 3.4), CFrame.new(x, 9.0, 6.1) * CFrame.Angles(math.rad(28), 0, 0), Color3.fromRGB(60, 62, 64), Enum.Material.Metal)
	end
	-- Sign band text (existing red SignBand at z 7.3, face -Z).
	local sg = gui(zone.SignBand, Enum.NormalId.Front, 30, 0.35)
	label(sg, "LAST STOP  MARKET", UDim2.fromScale(0.08, 0.12), UDim2.fromScale(0.62, 0.76), Color3.fromRGB(246, 236, 214))
	label(sg, "ATM · ICE · COFFEE", UDim2.fromScale(0.72, 0.3), UDim2.fromScale(0.24, 0.4), Color3.fromRGB(240, 200, 120), Enum.Font.GothamBold)
	-- Parapet + coping, roof kit.
	parapet(g, -21, 21, 7, 39, 15, 1.6, Color3.fromRGB(100, 104, 98), Color3.fromRGB(96, 100, 102), { W = true })
	part(g, "Parapet", Vector3.new(0.6, 1.6, 18), CFrame.new(-20.7, 15.8, 30), Color3.fromRGB(100, 104, 98), Enum.Material.Concrete)
	part(g, "Coping", Vector3.new(1.1, 0.25, 18.5), CFrame.new(-20.7, 16.725, 30), Color3.fromRGB(96, 100, 102), Enum.Material.Metal)
	hvac(g, CFrame.new(-8, 15, 26), 4.5, 3.2)
	hvac(g, CFrame.new(9, 15, 30) * CFrame.Angles(0, math.pi / 2, 0), 3.6, 2.8)
	ventPipe(g, Vector3.new(4, 15, 18), 2.2, 0.5)
	ventPipe(g, Vector3.new(14, 15, 14), 1.6, 0.35)
	part(g, "RoofHatch", Vector3.new(3, 0.8, 3), CFrame.new(-14, 15.4, 16), Color3.fromRGB(96, 98, 96), Enum.Material.Metal)
	part(g, "Conduit", Vector3.new(16, 0.25, 0.25), CFrame.new(1, 15.15, 26), Color3.fromRGB(70, 72, 72), Enum.Material.Metal)
	-- Back of house: downpipes, wall packs over the window spawns, meter box, propane cage.
	downpipe(g, Vector3.new(-19.2, 0, 38.5), Vector3.new(0, 0, 1), 15.3)
	downpipe(g, Vector3.new(19.2, 0, 38.5), Vector3.new(0, 0, 1), 15.3)
	local cool = Color3.fromRGB(196, 210, 214)
	wallPack(g, Vector3.new(-10, 10.9, 38.5), Vector3.new(0, 0, 1), cool)
	wallPack(g, Vector3.new(10, 10.9, 38.5), Vector3.new(0, 0, 1), Color3.fromRGB(255, 180, 110))
	wallPack(g, Vector3.new(-20.5, 10.9, 30), Vector3.new(-1, 0, 0), cool, 1.3)
	wallPack(g, Vector3.new(20.5, 10.9, 24), Vector3.new(1, 0, 0), cool, 1.3)
	part(g, "MeterBox", Vector3.new(1.6, 2.2, 0.5), CFrame.new(3.5, 5, 38.75), Color3.fromRGB(110, 114, 112), Enum.Material.Metal)
	part(g, "MeterGlass", Vector3.new(0.6, 0.6, 0.6), CFrame.new(3.5, 5.3, 39.0) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(150, 170, 176), nil, "Cylinder")
	part(g, "Conduit", Vector3.new(0.25, 9, 0.25), CFrame.new(3.5, 10.5, 38.7), Color3.fromRGB(70, 72, 72), Enum.Material.Metal)
end

--[[ How these were run: HELPERS were stored once as ServerStorage._ShellKit (ModuleScript, Source = the HELPERS block +
`return { S, shells, part, group, runs, band, gui, label, parapet, hvac, ventPipe, wallPack, downpipe, storefront }`),
then each SECTION was a call starting with `local K = require(game.ServerStorage._ShellKit:Clone())`.

Shop front windows are REAL openings: Zone1_Shop.WallN_0 / WallN_2 were split into the original (now the y 0..3.4 base),
`_Top` (8.2..14), `_PierA`, `_PierB`, plus a collidable `WindowGlass` (0.3 thick, Transparency 0.62) at x -16.35..-4.85 and
4.85..16.35, y 3.4..8.2. The overlay "Glass" panes from storefront() were removed (frames, sills, blinds stay).
Wall-pack SpotLights were raised to brightness ×1.9, range 22 after the first look.
]]

---------------------------------------------------------------- SECTION GARAGE
-- Concrete block plinth, flashing, corrugated ribs every 1.5 studs (from runs()), top flashing; shutter guide rails,
-- bottom bar, handle, padlock, yellow/black hazard posts; "AUTO REPAIR / TIRES · OIL · BRAKES" box sign over the shutter
-- with two gooseneck lamps; 1-stud parapet; 3 turbine vents, 2 skylights, exhaust stack; wall packs over Window_2_1
-- (x -46.5, z 2, amber) and Window_2_2 (z -16.5, x -33, cool); downpipes NW + SW. (Code = the SECTION GARAGE call in
-- the session transcript; same helpers.)

---------------------------------------------------------------- SECTION DINER
-- Real windows in the forecourt-side wall: Zone4_Diner.WallW_2 split (glass z 1..10.5, y 4.6..9.4, over the booth) and
-- WallW_0 split (glass z -19..-12.5, y 4..9.4), same split scheme as the shop (along Z). Steel skirt 0..3.4 (112,116,120)
-- with 3 ribs + cap, red band on S/E to match W/N, steel top trim, enamel seams every 4 studs; striped red/cream door
-- awning; white roof rim closed with RoofEdgeW/E (176,172,160); HVAC, kitchen exhaust fan + grease stain, vent pipes;
-- fake STAFF ONLY back door on the storeroom (E face z 8.5); wall packs over Window_4_1/4_2/4_3 + back door; downpipes.
