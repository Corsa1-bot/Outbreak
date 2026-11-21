-- Edit-time: Map 1 rework, slice 1 = the world around Level1 (run once via Studio MCP execute_luau).
-- Terrain ground + hills to the horizon, the highway running off into the fog both ways (shoulders, guardrail,
-- cracks, patches), utility poles with sagging wires, low-poly pine forest (Creator Store "Low-Poly Pine Trees"
-- by Cliosow, cleaned + flat-coloured, kit in ServerStorage._TreeKit), skyline props (water tower, farmhouse,
-- radio mast, billboard) and abandoned cars past the truck wrecks. Everything goes in Structure.World,
-- non-collidable, outside the play area. Gameplay pieces untouched.

local level = workspace.Map.Level1
local S = level.Structure
local rng = Random.new(2111)

if S:FindFirstChild("World") then S.World:Destroy() end
local world = Instance.new("Model")
world.Name = "World"

local C = {
	asphalt = Color3.fromRGB(43, 45, 48),
	asphaltPatch = Color3.fromRGB(52, 53, 55),
	seam = Color3.fromRGB(26, 27, 29),
	line = Color3.fromRGB(186, 180, 160),
	yellow = Color3.fromRGB(176, 146, 60),
	gravel = Color3.fromRGB(74, 70, 64),
	steel = Color3.fromRGB(132, 136, 138),
	wood = Color3.fromRGB(78, 62, 48),
	leaves = Color3.fromRGB(40, 58, 46),
	leaves2 = Color3.fromRGB(48, 64, 44),
	trunk = Color3.fromRGB(64, 48, 38),
	dark = Color3.fromRGB(34, 36, 38),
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
	p.CanCollide = false
	p.CanTouch = false
	p.CastShadow = size.Magnitude > 6
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function folder(name)
	local f = Instance.new("Model")
	f.Name = name
	f.Parent = world
	return f
end

-- Is (x, z) inside the playable map footprint (+ margin)?
local function inMap(x, z, m)
	m = m or 0
	return x > -68 - m and x < 68 + m and z > -56 - m and z < 56 + m
end

---------------------------------------------------------------- terrain ground + hills
local T = workspace.Terrain
T:Clear()
T.Decoration = false
T:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(44, 52, 38))
T:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(58, 50, 40))
T:SetMaterialColor(Enum.Material.Rock, Color3.fromRGB(70, 70, 68))
-- Ground plane, top at y = -0.4 (the map's own ground parts sit on y = 0 above it).
T:FillBlock(CFrame.new(0, -6.4, 0), Vector3.new(1600, 12, 1600), Enum.Material.Grass)
T:FillBlock(CFrame.new(0, -6.4, -36), Vector3.new(1600, 12, 22), Enum.Material.Ground) -- dirt verge along the road
task.wait()
-- Rolling ridges well outside the map; the highway corridor (z -60..-10) stays flat.
local hills = {
	{ -320, -260, 120 }, { -120, -300, 140 }, { 90, -280, 110 }, { 300, -250, 130 }, { 480, -340, 150 },
	{ -480, -330, 150 }, { -360, 260, 130 }, { -150, 280, 150 }, { 70, 240, 110 }, { 260, 290, 140 },
	{ 450, 240, 120 }, { -520, 200, 120 }, { -40, -420, 160 }, { 180, 420, 170 },
}
for _, h in hills do
	T:FillBall(Vector3.new(h[1], -h[3] * 0.72, h[2]), h[3], Enum.Material.Grass)
end
task.wait()

---------------------------------------------------------------- highway out to the fog
local road = folder("Highway")
local Z = -36
for _, side in { -1, 1 } do
	local x0, x1 = 66, 700
	local cx = side * (x0 + x1) / 2
	local len = x1 - x0
	part(road, "Highway", Vector3.new(len, 1, 12), CFrame.new(cx, -0.5, Z), C.asphalt, Enum.Material.Asphalt)
	part(road, "Shoulder", Vector3.new(len, 1, 3), CFrame.new(cx, -0.55, Z - 7.5), C.gravel, Enum.Material.Pebble)
	part(road, "Shoulder", Vector3.new(len, 1, 3), CFrame.new(cx, -0.55, Z + 7.5), C.gravel, Enum.Material.Pebble)
	part(road, "EdgeLine", Vector3.new(len, 0.04, 0.3), CFrame.new(cx, 0.01, Z - 5.2), C.line)
	part(road, "EdgeLine", Vector3.new(len, 0.04, 0.3), CFrame.new(cx, 0.01, Z + 5.2), C.line)
	for x = x0 + 6, x1, 10 do
		part(road, "LaneDash", Vector3.new(4, 0.04, 0.3), CFrame.new(side * x, 0.01, Z), C.yellow)
	end
end
-- South edge line through the map (the north one exists as Road.EdgeLineN).
part(road, "EdgeLineS", Vector3.new(132, 0.04, 0.3), CFrame.new(0, 0.01, Z + 5.2), C.line)
task.wait()

-- Cracks (tar seams) and patches on the highway + forecourt asphalt. Thin, darker, never perfectly axis-aligned.
local function seam(parent, x, z, len, ang)
	local cf = CFrame.new(x, 0.015, z) * CFrame.Angles(0, ang, 0)
	local segs = rng:NextInteger(2, 4)
	local p = cf * CFrame.new(-len / 2, 0, 0)
	for _ = 1, segs do
		local l = len / segs
		local turn = rng:NextNumber(-0.5, 0.5)
		local seg = p * CFrame.Angles(0, turn, 0) * CFrame.new(l / 2, 0, 0)
		local q = part(parent, "Crack", Vector3.new(l + 0.1, 0.03, rng:NextNumber(0.1, 0.18)), seg, C.seam)
		q.CanQuery = false
		p = seg * CFrame.new(l / 2, 0, 0) * CFrame.Angles(0, -turn, 0)
	end
end
for _ = 1, 70 do
	local x = rng:NextNumber(-300, 300)
	seam(road, x, Z + rng:NextNumber(-5, 5), rng:NextNumber(3, 9), rng:NextNumber(-0.6, 0.6))
end
for _ = 1, 22 do -- forecourt (x -20..30, z -29..7), avoiding the pump islands
	local x, z = rng:NextNumber(-18, 28), rng:NextNumber(-28, 5)
	seam(road, x, z, rng:NextNumber(2, 6), rng:NextNumber(0, math.pi))
end
for _ = 1, 14 do
	local x = rng:NextNumber(-250, 250)
	local w, d = rng:NextNumber(4, 12), rng:NextNumber(2.5, 5)
	local p = part(road, "Patch", Vector3.new(w, 0.03, d), CFrame.new(x, 0.006, Z + rng:NextNumber(-3, 3)) * CFrame.Angles(0, rng:NextNumber(-0.05, 0.05), 0), C.asphaltPatch, Enum.Material.Asphalt)
	p.CanQuery = false
end
-- Forecourt expansion joints: a 10-stud concrete-style grid under the canopy.
for x = -15, 25, 10 do
	part(road, "Joint", Vector3.new(0.12, 0.02, 34), CFrame.new(x, 0.006, -11), C.seam).CanQuery = false
end
for z = -26, 4, 10 do
	part(road, "Joint", Vector3.new(48, 0.02, 0.12), CFrame.new(5, 0.006, z), C.seam).CanQuery = false
end
-- Oil stains where cars stood (pump lanes, garage apron).
for _, s in { { 0.5, -13 }, { 9.5, -13 }, { 9, -20 }, { 0, -6 }, { -14, -10 }, { 22, -24 } } do
	local r = rng:NextNumber(1.6, 3)
	part(road, "OilStain", Vector3.new(0.02, r, r * rng:NextNumber(0.7, 1.1)), CFrame.new(s[1], 0.012, s[2]) * CFrame.Angles(0, rng:NextNumber(0, 3), math.pi / 2), Color3.fromRGB(24, 24, 26), nil, "Cylinder").CanQuery = false
end
task.wait()

-- Guardrail on the north shoulder (outside the tree-line PlayerWall), posts every 8 studs.
local rail = folder("Guardrail")
for _, seg in { { -260, -2 }, { 34, 260 } } do -- gap opposite the forecourt where the tree-line spawns come through
	local a, b = seg[1], seg[2]
	local len = b - a
	part(rail, "Beam", Vector3.new(len, 0.9, 0.2), CFrame.new((a + b) / 2, 2.3, Z - 9.4), C.steel, Enum.Material.Metal)
	part(rail, "BeamLip", Vector3.new(len, 0.12, 0.35), CFrame.new((a + b) / 2, 2.78, Z - 9.45), C.steel, Enum.Material.Metal)
	for x = a, b, 8 do
		part(rail, "Post", Vector3.new(0.35, 2.8, 0.5), CFrame.new(x, 1.0, Z - 9.75), C.wood, Enum.Material.Wood)
	end
	-- bent end
	part(rail, "EndCap", Vector3.new(0.9, 0.9, 0.5), CFrame.new(a - 0.4, 2.3, Z - 9.6), C.steel, Enum.Material.Metal)
	part(rail, "EndCap", Vector3.new(0.9, 0.9, 0.5), CFrame.new(b + 0.4, 2.3, Z - 9.6), C.steel, Enum.Material.Metal)
end
task.wait()

---------------------------------------------------------------- utility poles + wires
local poles = folder("Poles")
local tops = {}
local PZ = Z - 13
for i = -9, 9 do
	local x = i * 52 + rng:NextNumber(-3, 3)
	local lean = rng:NextNumber(-0.035, 0.035)
	local base = CFrame.new(x, 0, PZ) * CFrame.Angles(lean, 0, rng:NextNumber(-0.02, 0.02))
	if i == 3 then base = CFrame.new(x, 0, PZ) * CFrame.Angles(0.16, 0, 0.1) end -- the one the wrecked car hit
	local pole = Instance.new("Model")
	pole.Name = "UtilityPole"
	part(pole, "Pole", Vector3.new(30, 0.9, 0.9), base * CFrame.new(0, 14.5, 0) * CFrame.Angles(0, 0, math.pi / 2), C.wood, Enum.Material.Wood, "Cylinder")
	local arm = base * CFrame.new(0, 27.6, 0)
	part(pole, "Crossarm", Vector3.new(0.45, 0.45, 7), arm, C.wood, Enum.Material.Wood)
	part(pole, "Brace", Vector3.new(0.15, 2.4, 0.15), arm * CFrame.new(0, -1, 1.4) * CFrame.Angles(0.9, 0, 0), C.steel, Enum.Material.Metal)
	part(pole, "Brace", Vector3.new(0.15, 2.4, 0.15), arm * CFrame.new(0, -1, -1.4) * CFrame.Angles(-0.9, 0, 0), C.steel, Enum.Material.Metal)
	local ends = {}
	for _, z in { -3, 0, 3 } do
		local ins = arm * CFrame.new(0, 0.5, z)
		part(pole, "Insulator", Vector3.new(0.55, 0.32, 0.32), ins * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(96, 110, 102), nil, "Cylinder")
		table.insert(ends, (ins * CFrame.new(0, 0.3, 0)).Position)
	end
	if i % 3 == 0 then
		local tf = base * CFrame.new(0, 23.5, 0.95)
		part(pole, "Transformer", Vector3.new(2.4, 1.3, 1.3), tf * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(96, 100, 100), Enum.Material.Metal, "Cylinder")
		part(pole, "TransformerLid", Vector3.new(0.15, 1.45, 1.45), tf * CFrame.new(0, 1.25, 0) * CFrame.Angles(0, 0, math.pi / 2), C.dark, Enum.Material.Metal, "Cylinder")
	end
	pole.Parent = poles
	table.insert(tops, ends)
end
-- Wires: 3 per span, 6 straight segments approximating a catenary (sag ~2.2 studs).
local wireColor = Color3.fromRGB(20, 20, 22)
for i = 1, #tops - 1 do
	for w = 1, 3 do
		local a, b = tops[i][w], tops[i + 1][w]
		if a and b then
			local n = 6
			local prev = a
			for k = 1, n do
				local t = k / n
				local p = a:Lerp(b, t) - Vector3.new(0, 2.2 * 4 * t * (1 - t), 0)
				local mid = (prev + p) / 2
				local len = (p - prev).Magnitude
				local q = part(poles, "Wire", Vector3.new(0.08, 0.08, len + 0.05), CFrame.lookAt(mid, p), wireColor)
				q.CastShadow = false
				q.CanQuery = false
				prev = p
			end
		end
	end
end
task.wait()

---------------------------------------------------------------- forest
local kit = game.ServerStorage:FindFirstChild("_TreeKit")
if not kit then
	local pack = game.ServerStorage._PinePack
	pack = pack:FindFirstChild("Low-Poly Pine Trees by Cliosow") or pack
	kit = Instance.new("Folder")
	kit.Name = "_TreeKit"
	for _, m in pack:GetChildren() do
		if m:IsA("Model") and not m.Name:find("Snowy") then
			local c = m:Clone()
			for _, d in c:GetDescendants() do
				if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("Decal") or d:IsA("Texture") then d:Destroy() end
			end
			for _, d in c:GetDescendants() do
				if d:IsA("MeshPart") then
					d.TextureID = ""
					d.Material = Enum.Material.SmoothPlastic
					d.Color = d.Name:find("Trunk") and C.trunk or C.leaves
					d.Anchored = true
					d.CanCollide = false
					d.CanTouch = false
					d.CanQuery = false
					d.RenderFidelity = Enum.RenderFidelity.Performance
				end
			end
			c:PivotTo(CFrame.new(c:GetPivot().Position))
			c.Parent = kit
		end
	end
	kit.Parent = game.ServerStorage
end
local kinds = kit:GetChildren()

-- Old placeholder pines (box + bar) go; the forest replaces them.
for _, p in S.Outskirts:GetChildren() do
	if p.Name == "Pine" or p.Name == "Trunk" then p:Destroy() end
end

local forest = folder("Forest")
local groundRay = RaycastParams.new()
groundRay.FilterType = Enum.RaycastFilterType.Include
groundRay.FilterDescendantsInstances = { workspace.Terrain }
local placed = 0
local clear = { -- keep spawns + their walk-in lanes free of trunks
	{ 6, -51, 9 }, { 26, -51, 9 }, { -63, -36, 10 }, { 63, -36, 10 },
}
local function free(x, z)
	if inMap(x, z, 2) then return false end
	if z > -52 and z < -18 then return false end -- highway corridor + shoulders + poles
	for _, c in clear do
		if (Vector2.new(x, z) - Vector2.new(c[1], c[2])).Magnitude < c[3] then return false end
	end
	if x > -12 and x < 36 and z > -66 and z < -45 then return false end -- tree-line spawn clearing
	return true
end
local function tree(x, z, scale, near)
	local src = kinds[rng:NextInteger(1, #kinds)]
	local t = src:Clone()
	t.Name = "Pine"
	local _, size = t:GetBoundingBox()
	local s = scale * rng:NextNumber(0.8, 1.25)
	t:ScaleTo(s)
	local cf, sz = t:GetBoundingBox()
	local hit = workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -400, 0), groundRay)
	local gy = hit and hit.Position.Y or -0.4
	t:PivotTo(CFrame.new(x, gy + sz.Y / 2 - 0.4 + (t:GetPivot().Y - cf.Y), z) * CFrame.Angles(rng:NextNumber(-0.03, 0.03), rng:NextNumber(0, math.pi * 2), rng:NextNumber(-0.03, 0.03)))
	local tint = rng:NextNumber(0, 1)
	for _, d in t:GetDescendants() do
		if d:IsA("MeshPart") then
			d.CastShadow = near
			if not d.Name:find("Trunk") then d.Color = C.leaves:Lerp(C.leaves2, tint):Lerp(Color3.new(0, 0, 0), rng:NextNumber(0, 0.12)) end
		end
	end
	t.Parent = forest
	placed += 1
	return size
end
-- Dense band behind the guardrail (north), sparser further out; back woods south of the fence; flanks E/W.
local bands = {
	{ -240, 240, -110, -55, 11, 1.0, true },
	{ -420, 420, -200, -110, 18, 1.2, false },
	{ -230, 230, 62, 140, 13, 1.05, true },
	{ -380, 380, 140, 230, 20, 1.25, false },
	{ -200, -72, -14, 62, 12, 1.0, true },
	{ 72, 200, -14, 62, 12, 1.0, true },
}
for _, b in bands do
	for x = b[1], b[2], b[5] do
		for z = b[3], b[4], b[5] do
			local px, pz = x + rng:NextNumber(-b[5] * 0.45, b[5] * 0.45), z + rng:NextNumber(-b[5] * 0.45, b[5] * 0.45)
			if free(px, pz) and rng:NextNumber() > 0.12 then
				tree(px, pz, b[6], b[7] and math.abs(px) < 120)
			end
		end
	end
	task.wait()
end
-- A few trees just behind the tree-line wall, like the old ones but real.
for _, x in { -60, -48, -40, -28, -20, 40, 52, 60 } do
	tree(x + rng:NextNumber(-2, 2), -50 - rng:NextNumber(0, 3), 0.9, true)
end
task.wait()

-- Stage B (second call): skyline props.
do
local S = workspace.Map.Level1.Structure
local world = S.World
local rng = Random.new(2112)
for _, n in {"Skyline","Wrecks"} do if world:FindFirstChild(n) then world[n]:Destroy() end end
local C = { steel = Color3.fromRGB(132, 136, 138), wood = Color3.fromRGB(78, 62, 48), dark = Color3.fromRGB(34, 36, 38) }
local function part(parent, name, size, cf, color, mat, shape)
	local p
	if shape == "Wedge" then p = Instance.new("WedgePart") else p = Instance.new("Part") if shape then p.Shape = Enum.PartType[shape] end end
	p.Name = name p.Size = size p.CFrame = cf p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = true p.CanCollide = false p.CanTouch = false
	p.CastShadow = size.Magnitude > 6
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
local function folder(name) local f = Instance.new("Model") f.Name = name f.Parent = world return f end
local function gui(partObj, face, ppst, light)
	local g = Instance.new("SurfaceGui") g.Face = face g.LightInfluence = light or 1 g.PixelsPerStud = ppst
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud g.Parent = partObj return g
end
local function label(g, t, pos, size, col, font)
	local l = Instance.new("TextLabel") l.BackgroundTransparency = 1 l.Position = pos l.Size = size l.Text = t
	l.TextScaled = true l.TextColor3 = col l.FontFace = Font.fromEnum(font or Enum.Font.GothamBlack) l.Parent = g return l
end

local sky = folder("Skyline")
do
	local m = Instance.new("Model") m.Name = "WaterTower"
	local base = CFrame.new(-150, 0, 165)
	for _, l in { { 7, 7 }, { -7, 7 }, { 7, -7 }, { -7, -7 } } do
		part(m, "Leg", Vector3.new(1.2, 46, 1.2), base * CFrame.new(l[1] * 0.85, 23, l[2] * 0.85) * CFrame.Angles(-l[2] * 0.012, 0, l[1] * 0.012), C.steel, Enum.Material.Metal)
	end
	for _, y in { 14, 30 } do
		part(m, "Ring", Vector3.new(13, 0.5, 0.5), base * CFrame.new(0, y, 6.2), C.steel, Enum.Material.Metal)
		part(m, "Ring", Vector3.new(13, 0.5, 0.5), base * CFrame.new(0, y, -6.2), C.steel, Enum.Material.Metal)
		part(m, "Ring", Vector3.new(0.5, 0.5, 13), base * CFrame.new(6.2, y, 0), C.steel, Enum.Material.Metal)
		part(m, "Ring", Vector3.new(0.5, 0.5, 13), base * CFrame.new(-6.2, y, 0), C.steel, Enum.Material.Metal)
	end
	local tank = part(m, "Tank", Vector3.new(14, 20, 20), base * CFrame.new(0, 53, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(150, 152, 146), Enum.Material.Metal, "Cylinder")
	part(m, "Roof", Vector3.new(4, 20.4, 20.4), base * CFrame.new(0, 61.5, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(120, 122, 118), Enum.Material.Metal, "Cylinder")
	part(m, "Cap", Vector3.new(3, 8, 8), base * CFrame.new(0, 64, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(120, 122, 118), Enum.Material.Metal, "Cylinder")
	part(m, "Walkway", Vector3.new(1, 21.5, 21.5), base * CFrame.new(0, 43, 0) * CFrame.Angles(0, 0, math.pi / 2), C.dark, Enum.Material.Metal, "Cylinder")
	part(m, "Ladder", Vector3.new(1.4, 44, 0.2), base * CFrame.new(0, 22, 7.1), C.dark, Enum.Material.Metal)
	local beacon = part(m, "Beacon", Vector3.new(0.8, 0.8, 0.8), base * CFrame.new(0, 66, 0), Color3.fromRGB(255, 60, 50), Enum.Material.Neon, "Ball")
	local l = Instance.new("PointLight") l.Color = Color3.fromRGB(255, 60, 50) l.Range = 14 l.Brightness = 2 l.Parent = beacon
	-- painted town name on a flat plate facing the map
	local plate = part(m, "NamePlate", Vector3.new(14, 4, 0.1), base * CFrame.new(0, 53, -10.05) * CFrame.Angles(0, math.pi, 0), Color3.fromRGB(150, 152, 146), Enum.Material.Metal)
	plate.Transparency = 1
	label(gui(plate, Enum.NormalId.Back, 20), "PINE HOLLOW", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), Color3.fromRGB(60, 64, 66))
	m.Parent = sky
end
do
	local m = Instance.new("Model") m.Name = "Farmhouse"
	local base = CFrame.new(-150, 0, -150) * CFrame.Angles(0, 0.3, 0)
	part(m, "House", Vector3.new(26, 14, 18), base * CFrame.new(0, 7, 0), Color3.fromRGB(86, 80, 72), Enum.Material.WoodPlanks)
	part(m, "RoofN", Vector3.new(27, 7, 9.6), base * CFrame.new(0, 17.5, -4.6), Color3.fromRGB(46, 42, 40), nil, "Wedge")
	part(m, "RoofS", Vector3.new(27, 7, 9.6), base * CFrame.new(0, 17.5, 4.6) * CFrame.Angles(0, math.pi, 0), Color3.fromRGB(46, 42, 40), nil, "Wedge")
	part(m, "Chimney", Vector3.new(2, 8, 2), base * CFrame.new(8, 19, 3), Color3.fromRGB(80, 56, 48), Enum.Material.Brick)
	local win = part(m, "LitWindow", Vector3.new(2.4, 3, 0.2), base * CFrame.new(-6, 8, 9.05), Color3.fromRGB(255, 196, 120), Enum.Material.Neon)
	local l = Instance.new("SurfaceLight") l.Face = Enum.NormalId.Back l.Color = Color3.fromRGB(255, 180, 110) l.Range = 12 l.Brightness = 1.2 l.Parent = win
	for _, wx in { 2, 8 } do part(m, "DarkWindow", Vector3.new(2.4, 3, 0.2), base * CFrame.new(wx, 8, 9.05), Color3.fromRGB(26, 28, 30)) end
	part(m, "Porch", Vector3.new(12, 0.5, 4), base * CFrame.new(-4, 0.25, 11), Color3.fromRGB(70, 60, 50), Enum.Material.WoodPlanks)
	part(m, "PorchRoof", Vector3.new(12.4, 0.4, 4.4), base * CFrame.new(-4, 9.5, 11.2) * CFrame.Angles(0.15, 0, 0), Color3.fromRGB(46, 42, 40))
	for _, px in { -9.5, 1.5 } do part(m, "PorchPost", Vector3.new(0.4, 9, 0.4), base * CFrame.new(px, 4.9, 12.9), Color3.fromRGB(70, 60, 50), Enum.Material.Wood) end
	part(m, "Barn", Vector3.new(20, 18, 26), base * CFrame.new(32, 9, -6), Color3.fromRGB(92, 44, 36), Enum.Material.WoodPlanks)
	part(m, "BarnRoofE", Vector3.new(26.6, 8, 10.4), base * CFrame.new(37.2, 22, -6) * CFrame.Angles(0, -math.pi / 2, 0), Color3.fromRGB(50, 46, 44), nil, "Wedge")
	part(m, "BarnRoofW", Vector3.new(26.6, 8, 10.4), base * CFrame.new(26.8, 22, -6) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(50, 46, 44), nil, "Wedge")
	part(m, "BarnDoor", Vector3.new(8, 10, 0.2), base * CFrame.new(32, 5, 7.05), Color3.fromRGB(70, 34, 30), Enum.Material.WoodPlanks)
	part(m, "Silo", Vector3.new(30, 9, 9), base * CFrame.new(46, 15, -14) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(110, 112, 108), Enum.Material.Metal, "Cylinder")
	part(m, "SiloCap", Vector3.new(9, 9, 9), base * CFrame.new(46, 30, -14), Color3.fromRGB(96, 98, 94), Enum.Material.Metal, "Ball")
	m.Parent = sky
end
do
	local m = Instance.new("Model") m.Name = "RadioMast"
	local base = CFrame.new(240, 0, -300)
	for i = 0, 7 do
		local y = i * 12 local w = 5 - i * 0.5
		for _, c in { { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } } do
			part(m, "Chord", Vector3.new(0.5, 12.2, 0.5), base * CFrame.new(c[1] * w / 2, y + 6, c[2] * w / 2), Color3.fromRGB(150, 70, 60), Enum.Material.Metal)
		end
		part(m, "Brace", Vector3.new(w, 0.3, 0.3), base * CFrame.new(0, y + 12, w / 2), Color3.fromRGB(150, 70, 60), Enum.Material.Metal)
		part(m, "Brace", Vector3.new(0.3, 0.3, w), base * CFrame.new(w / 2, y + 12, 0), Color3.fromRGB(150, 70, 60), Enum.Material.Metal)
	end
	local beacon = part(m, "Beacon", Vector3.new(1.4, 1.4, 1.4), base * CFrame.new(0, 98, 0), Color3.fromRGB(255, 50, 40), Enum.Material.Neon, "Ball")
	beacon.CastShadow = false
	m.Parent = sky
end
do
	local m = Instance.new("Model") m.Name = "Billboard"
	local base = CFrame.new(-110, 0, -56) * CFrame.Angles(0, -0.35, 0)
	for _, x in { -7, 7 } do part(m, "Post", Vector3.new(1, 18, 1), base * CFrame.new(x, 9, 0), C.wood, Enum.Material.Wood) end
	part(m, "Catwalk", Vector3.new(24, 0.3, 1.6), base * CFrame.new(0, 13.6, -0.9), C.dark, Enum.Material.DiamondPlate)
	local board = part(m, "Board", Vector3.new(24, 9, 0.5), base * CFrame.new(0, 18.5, 0), Color3.fromRGB(210, 200, 176))
	part(m, "Frame", Vector3.new(24.6, 9.6, 0.4), base * CFrame.new(0, 18.5, 0.2), C.dark)
	local g = gui(board, Enum.NormalId.Front, 20)
	local bg = Instance.new("Frame") bg.Size = UDim2.fromScale(1, 1) bg.BackgroundColor3 = Color3.fromRGB(176, 58, 46) bg.BorderSizePixel = 0 bg.Parent = g
	label(g, "NITE OWL DINER", UDim2.fromScale(0.05, 0.08), UDim2.fromScale(0.9, 0.38), Color3.fromRGB(246, 232, 206))
	label(g, "OPEN ALL NIGHT  ·  EXIT 1 MILE", UDim2.fromScale(0.05, 0.55), UDim2.fromScale(0.9, 0.2), Color3.fromRGB(246, 232, 206))
	label(g, "PIE · COFFEE · GAS", UDim2.fromScale(0.05, 0.77), UDim2.fromScale(0.9, 0.15), Color3.fromRGB(40, 32, 30))
	part(m, "Peel", Vector3.new(3, 4, 0.06), base * CFrame.new(9, 16.5, -0.3) * CFrame.Angles(0.25, 0, 0.1), Color3.fromRGB(216, 206, 180))
	for _, x in { -8, 0, 8 } do
		local lamp = part(m, "Lamp", Vector3.new(1.2, 0.4, 0.6), base * CFrame.new(x, 14, -1.4) * CFrame.Angles(-0.4, 0, 0), C.dark, Enum.Material.Metal)
	end
	m.Parent = sky
end

end

-- Stage C (third call): wrecks, sawhorses, cones.
do
local world = workspace.Map.Level1.Structure.World
local rng = Random.new(2113)
if world:FindFirstChild("Wrecks") then world.Wrecks:Destroy() end
local C = { steel = Color3.fromRGB(132, 136, 138), wood = Color3.fromRGB(78, 62, 48), dark = Color3.fromRGB(34, 36, 38) }
local function part(parent, name, size, cf, color, mat, shape)
	local p
	if shape == "Wedge" then p = Instance.new("WedgePart") else p = Instance.new("Part") if shape then p.Shape = Enum.PartType[shape] end end
	p.Name = name p.Size = size p.CFrame = cf p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = true p.CanCollide = false p.CanTouch = false
	p.CastShadow = size.Magnitude > 6
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
local function gui(partObj, face, ppst)
	local g = Instance.new("SurfaceGui") g.Face = face g.PixelsPerStud = ppst
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud g.Parent = partObj return g
end
local function label(g, t, col)
	local l = Instance.new("TextLabel") l.BackgroundTransparency = 1 l.Size = UDim2.fromScale(1, 1) l.Text = t
	l.TextScaled = true l.TextColor3 = col l.FontFace = Font.fromEnum(Enum.Font.GothamBlack) l.Parent = g return l
end
local wrecks = Instance.new("Model") wrecks.Name = "Wrecks" wrecks.Parent = world
local function car(pivot, paint, opts)
	local m = Instance.new("Model") m.Name = "AbandonedCar"
	local function at(x, y, z) return pivot * CFrame.new(x, y, z) end
	local glass = Color3.fromRGB(30, 38, 44)
	local body = part(m, "Body", Vector3.new(12.4, 1.5, 6.0), at(0, 1.2, 0), paint)
	local hood = at(-4.3, 2.1, 0)
	if opts.hoodUp then hood = at(-2.35, 2.1, 0) * CFrame.Angles(0, 0, -0.9) * CFrame.new(-1.95, 0, 0) end
	part(m, "Hood", Vector3.new(3.9, 0.3, 5.8), hood, paint)
	part(m, "Windshield", Vector3.new(5.4, 1.95, 1.8), at(-1.5, 2.925, 0) * CFrame.Angles(0, math.pi / 2, 0), glass, nil, "Wedge")
	part(m, "SideGlass", Vector3.new(3.2, 1.75, 5.3), at(1.0, 2.83, 0), glass)
	part(m, "Roof", Vector3.new(3.4, 0.25, 5.5), at(1.0, 3.83, 0), paint)
	part(m, "RearGlass", Vector3.new(5.4, 1.95, 1.6), at(3.4, 2.925, 0) * CFrame.Angles(0, -math.pi / 2, 0), glass, nil, "Wedge")
	part(m, "Trunk", Vector3.new(2.2, 0.3, 5.8), at(5.2, 2.1, 0), paint)
	for _, s in { 1, -1 } do
		part(m, "Sill", Vector3.new(7.0, 0.25, 0.08), at(0.6, 0.55, s * 3.03), C.dark)
		for _, x in { -4.2, 4.2 } do
			local flat = opts.flat == x * s
			part(m, "Tyre", Vector3.new(0.7, 2.2, 2.2), at(x, flat and 0.35 or 0.6, s * 2.75) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(26, 26, 28), nil, "Cylinder")
			part(m, "Rim", Vector3.new(0.62, 1.3, 1.3), at(x, flat and 0.35 or 0.6, s * 2.8) * CFrame.Angles(0, math.pi / 2, 0), C.steel, Enum.Material.Metal, "Cylinder")
		end
		part(m, "Headlight", Vector3.new(0.06, 0.45, 1.2), at(-6.22, 1.55, s * 2.15), Color3.fromRGB(200, 196, 170))
		part(m, "Taillight", Vector3.new(0.06, 0.45, 1.2), at(6.22, 1.55, s * 2.15), Color3.fromRGB(120, 30, 26))
	end
	part(m, "BumperF", Vector3.new(0.45, 0.55, 6.2), at(-6.35, 0.75, 0), C.dark)
	part(m, "BumperR", Vector3.new(0.45, 0.55, 6.2), at(6.35, 0.75, 0), C.dark)
	if opts.doorOpen then
		part(m, "Door", Vector3.new(3.4, 1.6, 0.15), at(-2.2, 1.25, -3.05) * CFrame.Angles(0, 0.9, 0) * CFrame.new(1.7, 0, 0), paint)
		part(m, "DoorGap", Vector3.new(3.3, 1.5, 0.05), at(-0.5, 1.25, -3.04), Color3.fromRGB(30, 30, 32))
	end
	if opts.lightbar then
		part(m, "LightBarBase", Vector3.new(1, 0.25, 4.2), at(1.0, 4.07, 0), C.dark)
		part(m, "LightRed", Vector3.new(0.9, 0.35, 1.9), at(1.0, 4.3, -1.05), Color3.fromRGB(150, 30, 28))
		part(m, "LightBlue", Vector3.new(0.9, 0.35, 1.9), at(1.0, 4.3, 1.05), Color3.fromRGB(34, 54, 140))
		part(m, "DoorPanel", Vector3.new(4.6, 1.3, 0.06), at(0.6, 1.25, 3.04), Color3.fromRGB(220, 218, 210))
		part(m, "DoorPanel", Vector3.new(4.6, 1.3, 0.06), at(0.6, 1.25, -3.04), Color3.fromRGB(220, 218, 210))
	end
	m.PrimaryPart = body
	return m
end
local poleX
for _, p in world.Poles:GetChildren() do if p:IsA("Model") then local x = p.Pole.Position.X if x > 140 and x < 175 then poleX = x end end end
local cars = {
	{ CFrame.new(96, 0, -38.5) * CFrame.Angles(0, 0.18, 0), Color3.fromRGB(110, 46, 40), { doorOpen = true } },
	{ CFrame.new((poleX or 156) + 6.5, 0, -45.5) * CFrame.Angles(0, 0.55, 0) * CFrame.Angles(0, 0, 0.03), Color3.fromRGB(70, 78, 60), { hoodUp = true, flat = 4.2 } },
	{ CFrame.new(-92, 0, -34) * CFrame.Angles(0, math.pi + 0.1, 0), Color3.fromRGB(30, 30, 34), { lightbar = true } },
	{ CFrame.new(-140, 0, -38) * CFrame.Angles(0, math.pi - 0.25, 0), Color3.fromRGB(150, 138, 110), { doorOpen = true, flat = -4.2 } },
	{ CFrame.new(210, 0, -33) * CFrame.Angles(0, 0.05, 0), Color3.fromRGB(60, 74, 96), {} },
}
for _, c in cars do car(c[1], c[2], c[3]).Parent = wrecks end
local function sawhorse(cf)
	local m = Instance.new("Model") m.Name = "RoadClosed"
	local board = part(m, "Board", Vector3.new(6, 1.2, 0.2), cf * CFrame.new(0, 3.2, 0), Color3.fromRGB(220, 214, 200))
	part(m, "Rail", Vector3.new(6, 0.5, 0.2), cf * CFrame.new(0, 2.2, 0), Color3.fromRGB(196, 70, 40))
	for _, x in { -2.6, 2.6 } do
		part(m, "Leg", Vector3.new(0.25, 3.4, 0.25), cf * CFrame.new(x, 1.6, 0.4) * CFrame.Angles(-0.25, 0, 0), C.wood, Enum.Material.Wood)
		part(m, "Leg", Vector3.new(0.25, 3.4, 0.25), cf * CFrame.new(x, 1.6, -0.4) * CFrame.Angles(0.25, 0, 0), C.wood, Enum.Material.Wood)
	end
	label(gui(board, Enum.NormalId.Front, 40), "ROAD CLOSED", Color3.fromRGB(30, 28, 26))
	label(gui(board, Enum.NormalId.Back, 40), "ROAD CLOSED", Color3.fromRGB(30, 28, 26))
	m.Parent = wrecks
end
sawhorse(CFrame.new(78, 0, -36) * CFrame.Angles(0, math.pi / 2 + 0.1, 0))
sawhorse(CFrame.new(-78, 0, -37) * CFrame.Angles(0, -math.pi / 2 + 0.15, 0))
for _, p in { { 76, -40.5 }, { 77, -31 }, { 80, -33.5 }, { -76, -41 }, { -77.5, -31.5 }, { -81, -38 } } do
	local m = Instance.new("Model") m.Name = "Cone"
	local cf = CFrame.new(p[1], 0, p[2]) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
	part(m, "Base", Vector3.new(1.4, 0.15, 1.4), cf * CFrame.new(0, 0.075, 0), Color3.fromRGB(30, 30, 30))
	part(m, "Body", Vector3.new(2.2, 0.8, 0.8), cf * CFrame.new(0, 1.2, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(210, 90, 40), nil, "Cylinder")
	part(m, "Band", Vector3.new(0.4, 0.85, 0.85), cf * CFrame.new(0, 1.4, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(220, 220, 214), nil, "Cylinder")
	if rng:NextNumber() > 0.6 then m:PivotTo(cf * CFrame.new(0, 0.45, 0) * CFrame.Angles(math.pi / 2, 0, 0)) end
	m.Parent = wrecks
end
local n = 0 for _, d in world:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
return "world parts "..n
end

--[[ Applied after the first look (second execute_luau call, same session):
- Keep-out: trees within (bbox radius + 8, farmhouse + 22) of the skyline props and (+3) of the wrecks were removed.
- Trunks recoloured to (50, 42, 36) (the first brown read red under the sodium light).
- World.RoadLamps: 6 cobra-head lamps on the south shoulder at x 90, 170, 250, -120, -200, -280; the ones at 90, 250, -200
  are lit (Neon lens + SpotLight 110°, range 30, brightness 3, 255/170/90, no shadows), the rest dead.
- Zone3_Forecourt.Asphalt → Concrete (96, 96, 92): forecourts are concrete slabs; the joints above now read as slab joints.
]]
