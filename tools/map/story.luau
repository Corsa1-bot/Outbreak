-- Edit-time: Map 1 rework, slice 3 = interiors, exterior props, fences, story clutter (run via Studio MCP execute_luau).
-- Each block below is one execute_luau call, in order. New props live in Props.Dressing.Rework.<Area>; fridge contents
-- go into the existing DrinksFridge model; one BarStool is tipped (attr Tipped). All decor is no-collide.

---------------------------------------------------------------- PROP KIT (stored once as ServerStorage._PropKit)
do
local src = [==[
local root = workspace.Map.Level1.Props.Dressing
local rework = root:FindFirstChild("Rework") or Instance.new("Model")
rework.Name = "Rework" rework.Parent = root
local K = { root = root, rework = rework }
function K.part(parent, name, size, cf, color, mat, shape)
	local p
	if shape == "Wedge" then p = Instance.new("WedgePart") else p = Instance.new("Part") if shape then p.Shape = Enum.PartType[shape] end end
	p.Name = name p.Size = size p.CFrame = cf p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = true p.CanCollide = false p.CanTouch = false
	p.CastShadow = size.Magnitude > 2.5
	p.TopSurface = Enum.SurfaceType.Smooth p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
function K.group(name)
	if rework:FindFirstChild(name) then rework[name]:Destroy() end
	local m = Instance.new("Model") m.Name = name m.Parent = rework return m
end
function K.model(parent, name) local m = Instance.new("Model") m.Name = name m.Parent = parent return m end
function K.cyl(parent, name, len, dia, cf, color, mat) -- upright cylinder (axis = Y of cf)
	return K.part(parent, name, Vector3.new(len, dia, dia), cf * CFrame.Angles(0, 0, math.pi / 2), color, mat, "Cylinder")
end
function K.gui(p, face, ppst, light)
	local g = Instance.new("SurfaceGui") g.Face = face g.LightInfluence = light or 1 g.PixelsPerStud = ppst
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud g.Parent = p return g
end
function K.label(g, t, pos, size, col, font, rot)
	local l = Instance.new("TextLabel") l.BackgroundTransparency = 1 l.Position = pos l.Size = size l.Text = t
	l.TextScaled = true l.TextColor3 = col l.FontFace = Font.fromEnum(font or Enum.Font.GothamBlack) l.Rotation = rot or 0 l.Parent = g return l
end
-- Spray paint on a wall: invisible carrier plate facing `n` at `pos`.
function K.spray(parent, text, pos, n, w, h, col, rot)
	local cf = CFrame.lookAt(pos + n * 0.03, pos + n * 2)
	local p = K.part(parent, "Spray", Vector3.new(w, h, 0.02), cf, Color3.new(1, 1, 1))
	p.Transparency = 1 p.CanQuery = false p.CastShadow = false
	local g = K.gui(p, Enum.NormalId.Front, 40, 1)
	K.label(g, text, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), col or Color3.fromRGB(168, 30, 26), Enum.Font.PermanentMarker, rot)
	return p
end
-- Paper flyer taped to a surface.
function K.flyer(parent, title, body, pos, n, rot)
	local cf = CFrame.lookAt(pos + n * 0.03, pos + n * 2) * CFrame.Angles(0, 0, math.rad(rot or 0))
	local p = K.part(parent, "Flyer", Vector3.new(1.1, 1.5, 0.02), cf, Color3.fromRGB(214, 208, 190))
	p.CanQuery = false p.CastShadow = false
	local g = K.gui(p, Enum.NormalId.Front, 120, 1)
	K.label(g, title, UDim2.fromScale(0.06, 0.05), UDim2.fromScale(0.88, 0.2), Color3.fromRGB(150, 30, 26))
	K.label(g, body, UDim2.fromScale(0.08, 0.3), UDim2.fromScale(0.84, 0.6), Color3.fromRGB(40, 36, 34), Enum.Font.Gotham)
	return p
end
-- Cardboard box with tape strip.
function K.box(parent, cf, size, col)
	local m = K.model(parent, "Box")
	K.part(m, "Body", size, cf, col or Color3.fromRGB(156, 120, 82))
	K.part(m, "Tape", Vector3.new(size.X + 0.02, 0.02, 0.3), cf * CFrame.new(0, size.Y / 2 + 0.005, 0), Color3.fromRGB(176, 150, 110))
	return m
end
-- Floor stain (flat disc).
function K.stain(parent, pos, r, col)
	local p = K.part(parent, "Stain", Vector3.new(0.02, r, r * 0.8), CFrame.new(pos) * CFrame.Angles(0, math.random() * 6, math.pi / 2), col or Color3.fromRGB(30, 28, 26), nil, "Cylinder")
	p.CanQuery = false p.CastShadow = false
	return p
end
return K
]==]
local old = game.ServerStorage:FindFirstChild("_PropKit") if old then old:Destroy() end
local m = Instance.new("ModuleScript") m.Name = "_PropKit" m.Source = src m.Parent = game.ServerStorage
local ok, k = pcall(require, m:Clone())
return tostring(ok).." "..(type(k)=="table" and "ok" or tostring(k))
end

---------------------------------------------------------------- FENCES (chain-link texture; image id 168093286 = decal 168093288 resolved via InsertService)
do
local tex = game.ServerStorage._ChainLink.Texture
local O = workspace.Map.Level1.Structure.Outskirts
local shells = workspace.Map.Level1.Structure.Shells
local g = shells:FindFirstChild("Fences") if g then g:Destroy() end
g = Instance.new("Model") g.Name = "Fences" g.Parent = shells
local n = 0
for _, f in O:GetChildren() do
  if f.Name:find("^Fence") and not f.Name:find("Post") and f:IsA("BasePart") then
    f.Transparency = 1
    for _, c in f:GetChildren() do if c:IsA("Texture") then c:Destroy() end end
    local long = f.Size.X > f.Size.Z
    for _, face in (long and {Enum.NormalId.Front, Enum.NormalId.Back} or {Enum.NormalId.Left, Enum.NormalId.Right}) do
      local t = Instance.new("Texture") t.Texture = tex t.Face = face t.StudsPerTileU = 3 t.StudsPerTileV = 3
      t.Color3 = Color3.fromRGB(150, 156, 160) t.Parent = f
    end
    local len = long and f.Size.X or f.Size.Z
    local top = f.Position + Vector3.new(0, f.Size.Y/2, 0)
    local rail = Instance.new("Part") rail.Shape = Enum.PartType.Cylinder rail.Name = "TopRail"
    rail.Size = Vector3.new(len, 0.25, 0.25) rail.CFrame = CFrame.new(top) * (long and CFrame.new() or CFrame.Angles(0, math.pi/2, 0))
    rail.Color = Color3.fromRGB(120, 124, 126) rail.Material = Enum.Material.Metal rail.Anchored = true rail.CanCollide = false rail.CanQuery = false rail.CanTouch = false rail.Parent = g
    local bot = rail:Clone() bot.Name = "BottomWire" bot.Size = Vector3.new(len, 0.08, 0.08) bot.CFrame = rail.CFrame - Vector3.new(0, f.Size.Y - 0.2, 0) bot.Parent = g
    n += 1
  end
  if f.Name:find("Post") and f:IsA("BasePart") then f.Color = Color3.fromRGB(120, 124, 126) f.Material = Enum.Material.Metal end
end
return "fences "..n
end

---------------------------------------------------------------- TERRAIN FIX (WriteVoxels air y -4..4 under the map + highway)
do
local T = workspace.Terrain
local function clear(a, b)
  local region = Region3.new(a, b):ExpandToGrid(4)
  local size = region.Size / 4
  local mats, occ = {}, {}
  for x = 1, size.X do mats[x] = {} occ[x] = {} for y = 1, size.Y do mats[x][y] = {} occ[x][y] = {} for z = 1, size.Z do mats[x][y][z] = Enum.Material.Air occ[x][y][z] = 0 end end end
  T:WriteVoxels(region, 4, mats, occ)
end
for x0 = -712, 700, 236 do clear(Vector3.new(x0, -4, -48), Vector3.new(x0 + 236, 4, -24)) task.wait() end
local hits = {}
for _, p in { {5,-13}, {0,-36}, {200,-36}, {-300,-38}, {-33,2}, {44,-4}, {0,48}, {-55,10} } do
  local r = workspace:Raycast(Vector3.new(p[1], 10, p[2]), Vector3.new(0, -20, 0))
  table.insert(hits, p[1]..","..p[2].."="..(r and r.Instance.Name or "none"))
end
return table.concat(hits, " ")
end

---------------------------------------------------------------- SHOP
do
local K = require(game.ServerStorage._PropKit:Clone())
local part, cyl, gui, label, spray, flyer, box, stain = K.part, K.cyl, K.gui, K.label, K.spray, K.flyer, K.box, K.stain
local rng = Random.new(3131)
local g = K.group("Shop")
local D = K.root
-- Drinks fridge: see-through doors, wire shelves, rows of bottles/cans, COLD DRINKS header.
local fr = D.DrinksFridge
for _, p in fr:GetDescendants() do
	if p.Name == "Bottles" then p:Destroy() end
	if p.Name == "Door" then p.Transparency = 0.55 p.Color = Color3.fromRGB(110, 140, 150) p.Reflectance = 0.1 end
end
local themes = { { Color3.fromRGB(150, 34, 30), "can" }, { Color3.fromRGB(196, 168, 60), "bottle" }, { Color3.fromRGB(120, 160, 176), "bottle" }, { Color3.fromRGB(60, 110, 70), "can" } }
for si, y in { 1.0, 2.6, 4.2, 5.8 } do
	part(fr, "WireShelf", Vector3.new(1.8, 0.06, 8.6), CFrame.new(17.95, y, 13), Color3.fromRGB(150, 156, 158), Enum.Material.Metal)
	for _, dz in { 10, 13, 16 } do
		local th = themes[(si + dz) % #themes + 1]
		local n = th[2] == "can" and 5 or 4
		for k = 0, n - 1 do
			local z = dz - 1.1 + k * (2.2 / (n - 1))
			if rng:NextNumber() > 0.12 then
				if th[2] == "can" then
					cyl(fr, "Can", 0.6, 0.38, CFrame.new(17.75, y + 0.33, z), th[1], Enum.Material.Metal)
				else
					cyl(fr, "Bottle", 0.95, 0.36, CFrame.new(17.75, y + 0.5, z), th[1])
					cyl(fr, "Cap", 0.2, 0.2, CFrame.new(17.75, y + 1.07, z), Color3.fromRGB(220, 220, 214))
				end
			end
		end
	end
end
local hdr = part(fr, "Header", Vector3.new(0.12, 0.9, 8.8), CFrame.new(17.12, 8.5, 13), Color3.fromRGB(40, 62, 92))
label(gui(hdr, Enum.NormalId.Left, 40, 0.3), "COLD DRINKS", UDim2.fromScale(0.1, 0.1), UDim2.fromScale(0.8, 0.8), Color3.fromRGB(236, 240, 244))
-- Coffee station on the east wall (z 29.4..34.4).
local cs = K.model(g, "CoffeeStation")
part(cs, "Cabinet", Vector3.new(1.8, 3.0, 5.0), CFrame.new(18.6, 1.5, 31.9), Color3.fromRGB(70, 56, 46), Enum.Material.Wood)
part(cs, "Top", Vector3.new(2.0, 0.15, 5.2), CFrame.new(18.55, 3.07, 31.9), Color3.fromRGB(150, 146, 136))
for i, z in { 30.4, 31.9 } do
	part(cs, "Brewer", Vector3.new(1.0, 1.7, 1.1), CFrame.new(19.0, 4.0, z), Color3.fromRGB(40, 40, 42))
	part(cs, "BrewHead", Vector3.new(0.8, 0.25, 0.9), CFrame.new(18.65, 4.35, z), Color3.fromRGB(40, 40, 42))
	local pot = cyl(cs, "Pot", 0.8, 0.6, CFrame.new(18.45, 3.55, z), Color3.fromRGB(70, 46, 30))
	pot.Transparency = 0.25
	cyl(cs, "PotLid", 0.12, 0.62, CFrame.new(18.45, 4.0, z), i == 1 and Color3.fromRGB(30, 30, 30) or Color3.fromRGB(196, 120, 30))
end
for k = 0, 2 do cyl(cs, "Cups", 1.2, 0.42, CFrame.new(18.5, 3.75, 33.2 + k * 0.45), Color3.fromRGB(226, 220, 206)) end
part(cs, "LidBox", Vector3.new(0.7, 0.4, 0.7), CFrame.new(18.9, 3.35, 34.0), Color3.fromRGB(60, 60, 60))
local cm = part(cs, "Menu", Vector3.new(0.08, 1.4, 3.0), CFrame.new(19.45, 6.4, 31.9), Color3.fromRGB(46, 36, 30))
label(gui(cm, Enum.NormalId.Left, 60, 0.6), "FRESH COFFEE\nANY SIZE 1.29", UDim2.fromScale(0.05, 0.1), UDim2.fromScale(0.9, 0.8), Color3.fromRGB(236, 214, 170))
-- Counter story: lottery case, scratch cards grabbed in a hurry.
local lc = part(g, "LottoCase", Vector3.new(1.6, 1.0, 1.0), CFrame.new(-8.2, 4.1, 29.0), Color3.fromRGB(200, 220, 226))
lc.Transparency = 0.5
for k = 0, 5 do part(g, "TicketRoll", Vector3.new(0.2, 0.8, 0.8), CFrame.new(-8.85 + k * 0.26, 4.1, 29.0), ({ Color3.fromRGB(196, 60, 50), Color3.fromRGB(60, 120, 190), Color3.fromRGB(220, 180, 60) })[k % 3 + 1]) end
for k = 1, 4 do
	local y = k < 4 and 3.62 or 0.02
	local x, z = -9 + rng:NextNumber(0, 3), (k < 4 and 28.4 or 26.5) + rng:NextNumber(-0.4, 0.4)
	part(g, "ScratchCard", Vector3.new(0.6, 0.02, 0.9), CFrame.new(x, y, z) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), Color3.fromRGB(220, 190, 70)).CanQuery = false
end
-- Fallen stock in the aisles, a dropped basket.
local function fallenBag(pos, col)
	local p = part(g, "ChipBag", Vector3.new(0.9, 0.3, 1.2), CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 6), rng:NextNumber(-0.2, 0.2)), col)
	part(g, "Seal", Vector3.new(0.92, 0.32, 0.12), p.CFrame * CFrame.new(0, 0, 0.55), col:Lerp(Color3.new(1, 1, 1), 0.35))
end
for _, s in { { -9, 24 }, { -3, 23.5 }, { 2, 24.6 }, { 9, 18.6 }, { -10, 18.2 } } do
	local k = rng:NextInteger(1, 3)
	if k == 1 then fallenBag(Vector3.new(s[1], 0.15, s[2]), ({ Color3.fromRGB(196, 70, 40), Color3.fromRGB(60, 110, 170), Color3.fromRGB(200, 170, 50) })[rng:NextInteger(1, 3)])
	elseif k == 2 then box(g, CFrame.new(s[1], 0.35, s[2]) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), Vector3.new(1.2, 0.7, 0.9), Color3.fromRGB(170, 140, 96))
	else for c = 0, 2 do cyl(g, "SpilledCan", 0.6, 0.38, CFrame.new(s[1] + c * 0.5, 0.19, s[2] + rng:NextNumber(-0.5, 0.5)) * CFrame.Angles(math.pi / 2, rng:NextNumber(0, 6), 0), Color3.fromRGB(150, 34, 30), Enum.Material.Metal) end end
end
local bk = K.model(g, "Basket")
local bcf = CFrame.new(-1.5, 0.45, 25.5) * CFrame.Angles(0, 0.4, math.rad(80))
part(bk, "Base", Vector3.new(1.6, 0.08, 1.1), bcf * CFrame.new(0, -0.4, 0), Color3.fromRGB(170, 40, 34))
for _, s in { { 0, 0.55, 1.6, 0.06 }, { 0, -0.55, 1.6, 0.06 } } do part(bk, "Side", Vector3.new(s[3], 0.8, s[4]), bcf * CFrame.new(s[1], 0, s[2]), Color3.fromRGB(170, 40, 34)) end
for _, x in { 0.8, -0.8 } do part(bk, "End", Vector3.new(0.06, 0.8, 1.1), bcf * CFrame.new(x, 0, 0), Color3.fromRGB(170, 40, 34)) end
for k = 0, 2 do
	local b = K.model(g, "BasketStack")
	part(b, "Basket", Vector3.new(1.6, 0.8, 1.1), CFrame.new(4.4, 0.4 + k * 0.28, 10.3), Color3.fromRGB(170, 40, 34))
	part(b, "Inside", Vector3.new(1.4, 0.05, 0.9), CFrame.new(4.4, 0.82 + k * 0.28, 10.3), Color3.fromRGB(80, 20, 18))
end
-- Entry mat, ceiling damage, water stain.
part(g, "EntryMat", Vector3.new(5.2, 0.05, 2.8), CFrame.new(0, 0.025, 10.2), Color3.fromRGB(46, 48, 50)).CanQuery = false
part(g, "MatBorder", Vector3.new(5.4, 0.04, 3.0), CFrame.new(0, 0.02, 10.2), Color3.fromRGB(110, 40, 34)).CanQuery = false
part(g, "MissingTile", Vector3.new(4, 0.04, 4), CFrame.new(10, 13.83, 16), Color3.fromRGB(16, 16, 18)).CastShadow = false
part(g, "HangingTile", Vector3.new(3.9, 0.08, 3.9), CFrame.new(10, 13.83, 14) * CFrame.Angles(math.rad(-58), 0, 0) * CFrame.new(0, 0, 1.95), Color3.fromRGB(150, 156, 152))
local ws = part(g, "WaterStain", Vector3.new(0.02, 3.4, 2.6), CFrame.new(-12, 13.82, 26) * CFrame.Angles(0, 0.7, math.pi / 2), Color3.fromRGB(118, 104, 78), nil, "Cylinder")
ws.CastShadow = false
part(g, "Drip", Vector3.new(0.6, 0.02, 0.5), CFrame.new(-12, 0.015, 26), Color3.fromRGB(70, 74, 76)).CanQuery = false
-- Flyers on the front glass (inside + outside) and graffiti on the back wall.
flyer(g, "EVACUATION", "Report to\nPine Hollow H.S.\nBuses 6 PM\nDo NOT wait", Vector3.new(-14.2, 6.6, 8.15), Vector3.new(0, 0, 1), -3)
flyer(g, "MISSING", "Dale Ruiz, 34\nlast seen\nRt 9 Fri night", Vector3.new(12.6, 6.3, 7.85), Vector3.new(0, 0, -1), 4)
flyer(g, "MISSING", "Have you seen\nour dog\nBISCUIT?", Vector3.new(14.0, 6.0, 7.85), Vector3.new(0, 0, -1), -6)
flyer(g, "CLOSED", "Sorry\nback soon", Vector3.new(-2.5, 6.8, 7.3), Vector3.new(0, 0, -1), 2)
spray(g, "HELP US", Vector3.new(0, 7.2, 38.5), Vector3.new(0, 0, 1), 10, 3.6, nil, -4)
spray(g, "they come at night", Vector3.new(-16.8, 6.2, 38.5), Vector3.new(0, 0, 1), 5, 1.2, Color3.fromRGB(220, 214, 200), 3)
local n = 0 for _, d in g:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
for _, d in fr:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
return "shop props "..n
end

---------------------------------------------------------------- GARAGE + EXTERIOR
do
local K = require(game.ServerStorage._PropKit:Clone())
local part, cyl, gui, label, spray, flyer, box, stain, model = K.part, K.cyl, K.gui, K.label, K.spray, K.flyer, K.box, K.stain, K.model
local rng = Random.new(4141)
local dark, steel = Color3.fromRGB(36, 38, 40), Color3.fromRGB(130, 134, 136)
---------------- garage interior
local g = K.group("Garage")
-- tyre rack on the south wall
local tr = model(g, "TireRack")
for _, x in { -40.6, -34.6 } do part(tr, "Upright", Vector3.new(0.3, 5.6, 1.6), CFrame.new(x, 2.8, 18.6), dark, Enum.Material.Metal) end
for _, y in { 0.4, 2.9 } do
	for _, dz in { -0.6, 0.6 } do part(tr, "Bar", Vector3.new(6.3, 0.15, 0.15), CFrame.new(-37.6, y, 18.6 + dz), steel, Enum.Material.Metal) end
	for k = 0, 5 do
		local x = -40 + k * 0.95 + rng:NextNumber(-0.05, 0.05)
		part(tr, "Tyre", Vector3.new(0.8, 2.3, 2.3), CFrame.new(x, y + 1.2, 18.6) * CFrame.Angles(rng:NextNumber(-0.05, 0.05), 0, 0), Color3.fromRGB(28, 28, 30), nil, "Cylinder")
		part(tr, "TyreHub", Vector3.new(0.82, 1.2, 1.2), CFrame.new(x, y + 1.2, 18.6), Color3.fromRGB(44, 44, 46), nil, "Cylinder")
	end
end
-- air compressor by the workbench
local cp = model(g, "Compressor")
part(cp, "Tank", Vector3.new(3, 1.4, 1.4), CFrame.new(-44, 1.05, 18.4), Color3.fromRGB(150, 40, 34), Enum.Material.Metal, "Cylinder")
for _, x in { -45.1, -42.9 } do part(cp, "Foot", Vector3.new(0.2, 0.4, 1.2), CFrame.new(x, 0.2, 18.4), dark, Enum.Material.Metal) end
part(cp, "Motor", Vector3.new(1.0, 0.8, 0.8), CFrame.new(-44.5, 2.1, 18.4), dark, Enum.Material.Metal)
part(cp, "Pulley", Vector3.new(0.15, 0.9, 0.9), CFrame.new(-43.6, 2.1, 18.4), steel, Enum.Material.Metal, "Cylinder")
part(cp, "Gauge", Vector3.new(0.1, 0.4, 0.4), CFrame.new(-42.5, 1.9, 18.4) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(220, 220, 214), nil, "Cylinder")
for k = 0, 9 do -- coiled hose on the wall
	local a = k / 10 * math.pi * 2
	part(cp, "Hose", Vector3.new(0.12, 0.12, 0.62), CFrame.new(-42.5, 6, 19.35) * CFrame.Angles(0, 0, a) * CFrame.new(0, 0.95, 0) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(196, 150, 40))
end
-- engine on a stand
local en = model(g, "EngineStand")
part(en, "Block", Vector3.new(2.2, 1.6, 1.5), CFrame.new(-40, 2.7, -8) * CFrame.Angles(0, 0.3, 0), Color3.fromRGB(70, 74, 76), Enum.Material.Metal)
part(en, "Heads", Vector3.new(2.3, 0.45, 1.9), CFrame.new(-40, 3.65, -8) * CFrame.Angles(0, 0.3, 0), Color3.fromRGB(150, 40, 34), Enum.Material.Metal)
part(en, "Post", Vector3.new(0.3, 2.2, 0.3), CFrame.new(-41.2, 1.1, -8.4), dark, Enum.Material.Metal)
part(en, "Arm", Vector3.new(1.2, 0.25, 0.25), CFrame.new(-40.7, 2.4, -8.2), dark, Enum.Material.Metal)
part(en, "Base", Vector3.new(2.6, 0.2, 0.3), CFrame.new(-41.2, 0.25, -8.4) * CFrame.Angles(0, 1.0, 0), dark, Enum.Material.Metal)
part(en, "Base", Vector3.new(2.6, 0.2, 0.3), CFrame.new(-41.2, 0.25, -8.4) * CFrame.Angles(0, -0.4, 0), dark, Enum.Material.Metal)
-- creeper + drop light by the lift, oil stains
local cr = model(g, "Creeper")
part(cr, "Board", Vector3.new(1.6, 0.15, 3.4), CFrame.new(-30.5, 0.35, 6.2) * CFrame.Angles(0, 0.25, 0), Color3.fromRGB(150, 40, 34))
for _, o in { { 0.6, 1.4 }, { -0.6, 1.4 }, { 0.6, -1.4 }, { -0.6, -1.4 } } do part(cr, "Caster", Vector3.new(0.25, 0.3, 0.3), CFrame.new(-30.5, 0.15, 6.2) * CFrame.Angles(0, 0.25, 0) * CFrame.new(o[1], 0, o[2]), dark, nil, "Ball") end
local dl = part(g, "DropLight", Vector3.new(0.4, 0.4, 1.0), CFrame.new(-31.8, 0.2, 7.6) * CFrame.Angles(0, 1.2, 0), Color3.fromRGB(196, 150, 40))
local pl = Instance.new("PointLight") pl.Range = 7 pl.Brightness = 1.2 pl.Color = Color3.fromRGB(255, 214, 160) pl.Parent = dl
for k = 0, 6 do part(g, "Cord", Vector3.new(0.08, 0.08, 1.4), CFrame.new(-32.5 - k * 1.2, 0.04, 8 + math.sin(k) * 0.6) * CFrame.Angles(0, 1.3 + math.sin(k * 1.7) * 0.4, 0), dark).CanQuery = false end
for _, s in { { -36, 9, 2.6 }, { -38, 11.5, 1.6 }, { -33, 10, 1.4 }, { -23, -12, 2.2 }, { -41, -12, 2.4 } } do stain(g, Vector3.new(s[1], 0.012, s[2]), s[3], Color3.fromRGB(26, 24, 22)) end
flyer(g, "NOVEMBER", "SERVICE\nSPECIALS\nOIL 19.99", Vector3.new(-45.5, 7.4, -8), Vector3.new(1, 0, 0), 2)
---------------- exterior props
local x = K.group("Exterior")
-- propane exchange cage by the shop front
local pc = model(x, "PropaneCage")
local cage = part(pc, "Mesh", Vector3.new(3.6, 4.2, 2.0), CFrame.new(-16.6, 2.3, 5.0), Color3.fromRGB(150, 152, 150))
cage.Transparency = 1
for _, f in { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right } do
	local t = Instance.new("Texture") t.Texture = "rbxassetid://168093286" t.Face = f t.StudsPerTileU = 1.5 t.StudsPerTileV = 1.5 t.Color3 = Color3.fromRGB(196, 200, 204) t.Parent = cage
end
for _, o in { { -1.8, -1 }, { 1.8, -1 }, { -1.8, 1 }, { 1.8, 1 } } do part(pc, "Post", Vector3.new(0.15, 4.4, 0.15), CFrame.new(-16.6 + o[1], 2.2, 5 + o[2]), Color3.fromRGB(150, 152, 150), Enum.Material.Metal) end
part(pc, "Roof", Vector3.new(3.8, 0.15, 2.2), CFrame.new(-16.6, 4.45, 5.0), Color3.fromRGB(150, 152, 150), Enum.Material.Metal)
part(pc, "Shelf", Vector3.new(3.5, 0.1, 1.9), CFrame.new(-16.6, 2.3, 5.0), Color3.fromRGB(150, 152, 150), Enum.Material.Metal)
for _, y in { 0.05, 2.35 } do for k = 0, 2 do
	local cx = -17.8 + k * 1.2
	cyl(pc, "Tank", 1.5, 0.95, CFrame.new(cx, y + 0.8, 5.0), Color3.fromRGB(210, 206, 196), Enum.Material.Metal)
	cyl(pc, "Collar", 0.4, 0.5, CFrame.new(cx, y + 1.7, 5.0), Color3.fromRGB(110, 112, 112), Enum.Material.Metal)
end end
local ps = part(pc, "Sign", Vector3.new(3.4, 0.7, 0.05), CFrame.new(-16.6, 3.9, 3.97), Color3.fromRGB(40, 70, 120))
label(gui(ps, Enum.NormalId.Front, 60), "PROPANE EXCHANGE", UDim2.fromScale(0.04, 0.1), UDim2.fromScale(0.92, 0.8), Color3.fromRGB(236, 236, 230))
-- squeegee buckets on two islands
for _, p in { { -1.4, -18.9 }, { 16.6, -7.1 } } do
	cyl(x, "Bucket", 0.9, 0.8, CFrame.new(p[1], 0.9, p[2]), Color3.fromRGB(46, 96, 70))
	part(x, "Squeegee", Vector3.new(0.12, 1.9, 0.12), CFrame.new(p[1] + 0.1, 1.6, p[2]) * CFrame.Angles(0.25, 0, 0.15), Color3.fromRGB(30, 30, 32))
end
-- graffiti
spray(x, "NO WAY OUT", Vector3.new(-19.05, 5.6, -4), Vector3.new(1, 0, 0), 12, 3.2, nil, -3)
spray(x, "EVAC → PINE HOLLOW H.S.", Vector3.new(51, 6.6, -20.5), Vector3.new(0, 0, -1), 11, 2.2, Color3.fromRGB(220, 214, 200), 2)
-- back lot: dumpster pads, spilled bags, mattress, tipped cart
for _, dx in { -30, 30 } do part(x, "DumpsterPad", Vector3.new(10, 0.2, 6.5), CFrame.new(dx, 0.1, 44), Color3.fromRGB(88, 88, 84), Enum.Material.Concrete) end
for _, p in { { -26, 46.5 }, { 34.5, 42 }, { 26.5, 47 } } do
	local b = part(x, "TrashBag", Vector3.new(1.6, 1.3, 1.4), CFrame.new(p[1], 0.6, p[2]) * CFrame.Angles(0, rng:NextNumber(0, 6), 0.2), Color3.fromRGB(26, 28, 30), nil, "Ball")
	b.Size = Vector3.new(1.8, 1.3, 1.5)
end
local mt = model(x, "Mattress")
part(mt, "Body", Vector3.new(4.8, 6.4, 0.7), CFrame.new(46, 3.1, 51.2) * CFrame.Angles(math.rad(-14), 0.1, 0), Color3.fromRGB(196, 186, 160))
part(mt, "Stain", Vector3.new(1.6, 1.2, 0.02), CFrame.new(45.6, 3.6, 50.82) * CFrame.Angles(math.rad(-14), 0.1, 0), Color3.fromRGB(120, 96, 70))
local ct = model(x, "ShoppingCart")
local c0 = CFrame.new(-46, 1.1, 40) * CFrame.Angles(0, 0.6, math.rad(84))
part(ct, "Basket", Vector3.new(3.0, 1.6, 1.9), c0 * CFrame.new(0, 0.6, 0), Color3.fromRGB(150, 154, 156), Enum.Material.Metal).Transparency = 0.5
part(ct, "Frame", Vector3.new(3.0, 0.12, 1.6), c0 * CFrame.new(0, -0.6, 0), Color3.fromRGB(150, 154, 156), Enum.Material.Metal)
part(ct, "Handle", Vector3.new(0.12, 0.12, 1.9), c0 * CFrame.new(1.6, 1.3, 0), Color3.fromRGB(170, 40, 34))
for _, o in { { 1.3, 0.7 }, { -1.3, 0.7 }, { 1.3, -0.7 }, { -1.3, -0.7 } } do part(ct, "Wheel", Vector3.new(0.2, 0.45, 0.45), c0 * CFrame.new(o[1], -1.0, o[2]), dark, nil, "Cylinder") end
-- flares + police tape by the cruiser on the west road
for k, p in ipairs({ { -84, -37.5 }, { -86.5, -40 }, { -83, -33 } }) do
	local f = part(x, "Flare", Vector3.new(0.8, 0.18, 0.18), CFrame.new(p[1], 0.1, p[2]) * CFrame.Angles(0, k, 0), Color3.fromRGB(255, 60, 40), Enum.Material.Neon)
	local l = Instance.new("PointLight") l.Color = Color3.fromRGB(255, 70, 40) l.Range = 10 l.Brightness = 1.6 l.Parent = f
end
local function tape(a, b)
	local n = 5
	for k = 1, n do
		local p0 = a:Lerp(b, (k - 1) / n) - Vector3.new(0, 0.6 * 4 * ((k - 1) / n) * (1 - (k - 1) / n), 0)
		local p1 = a:Lerp(b, k / n) - Vector3.new(0, 0.6 * 4 * (k / n) * (1 - k / n), 0)
		part(x, "Tape", Vector3.new(0.03, 0.25, (p1 - p0).Magnitude + 0.05), CFrame.lookAt((p0 + p1) / 2, p1), Color3.fromRGB(226, 196, 40)).CastShadow = false
	end
end
tape(Vector3.new(-78, 3.4, -39.5), Vector3.new(-86, 2.4, -42))
tape(Vector3.new(-78, 3.4, -34.5), Vector3.new(-86, 2.6, -30.5))
-- neon owl: rear bracing so the back isn't a flat slab
local ow = K.root.NeonOwlSign
for _, z in { -8.5, 0.5 } do
	part(x, "OwlStrut", Vector3.new(0.3, 4.4, 0.3), CFrame.new(32.6, 15.8, z) * CFrame.Angles(0, 0, math.rad(38)), dark, Enum.Material.Metal)
end
part(x, "OwlRearRail", Vector3.new(0.3, 0.3, 11.6), CFrame.new(31.5, 17.2, -4), dark, Enum.Material.Metal)
part(x, "OwlJunction", Vector3.new(0.6, 0.9, 0.7), CFrame.new(31.55, 16.5, -2), Color3.fromRGB(70, 74, 76), Enum.Material.Metal)
part(x, "OwlConduit", Vector3.new(0.15, 2.2, 0.15), CFrame.new(31.55, 15.0, -2), Color3.fromRGB(70, 74, 76), Enum.Material.Metal)
local n = 0 for _, d in g:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
for _, d in x:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
return "garage+exterior parts "..n
end

---------------------------------------------------------------- DINER + STOREROOM
do
local K = require(game.ServerStorage._PropKit:Clone())
local part, cyl, gui, label, flyer, box, stain, model = K.part, K.cyl, K.gui, K.label, K.flyer, K.box, K.stain, K.model
local rng = Random.new(5151)
local dark, steel, chrome = Color3.fromRGB(36, 38, 40), Color3.fromRGB(130, 134, 136), Color3.fromRGB(176, 180, 184)
local cream = Color3.fromRGB(226, 220, 206)
local D = K.root
local g = K.group("Diner")
local ceilY = 12.4
for _, p in D.Trims:GetDescendants() do if p:IsA("BasePart") and p.Name:find("Ceil") and p.Position.X > 30 then ceilY = p.Position.Y - p.Size.Y / 2 break end end
-- back bar along the north wall (x 46..57)
local bb = model(g, "BackBar")
part(bb, "Cabinet", Vector3.new(11, 3.2, 1.6), CFrame.new(51.5, 1.6, -18.7), Color3.fromRGB(150, 40, 36))
part(bb, "Top", Vector3.new(11.2, 0.15, 1.8), CFrame.new(51.5, 3.27, -18.65), steel, Enum.Material.Metal)
part(bb, "Kick", Vector3.new(11, 0.4, 0.05), CFrame.new(51.5, 0.2, -17.88), dark)
for i, x in { 47.2, 48.8 } do
	part(bb, "CoffeeMachine", Vector3.new(1.3, 2.0, 1.2), CFrame.new(x, 4.35, -18.9), chrome, Enum.Material.Metal)
	local pot = cyl(bb, "Pot", 0.8, 0.6, CFrame.new(x, 3.75, -18.25), Color3.fromRGB(70, 46, 30)) pot.Transparency = 0.25
	cyl(bb, "Handle", 0.12, 0.64, CFrame.new(x, 4.2, -18.25), i == 1 and dark or Color3.fromRGB(196, 120, 30))
end
local case = part(bb, "PieCase", Vector3.new(2.2, 1.6, 1.3), CFrame.new(52.6, 4.15, -18.7), Color3.fromRGB(200, 220, 226)) case.Transparency = 0.55
part(bb, "PieCaseBase", Vector3.new(2.3, 0.2, 1.4), CFrame.new(52.6, 3.43, -18.7), chrome, Enum.Material.Metal)
for _, x in { 52.0, 53.2 } do
	cyl(bb, "Pie", 0.3, 0.9, CFrame.new(x, 3.7, -18.7), Color3.fromRGB(190, 140, 80))
	cyl(bb, "PieFill", 0.32, 0.6, CFrame.new(x, 3.72, -18.7), Color3.fromRGB(150, 30, 36))
end
part(bb, "Mixer", Vector3.new(0.7, 1.6, 0.7), CFrame.new(55.0, 4.15, -18.9), Color3.fromRGB(110, 170, 160))
cyl(bb, "MixerCup", 0.9, 0.5, CFrame.new(55.0, 3.8, -18.45), chrome, Enum.Material.Metal)
for k = 0, 5 do cyl(bb, "Plate", 0.08, 1.0, CFrame.new(56.4, 3.4 + k * 0.09, -18.7), cream) end
-- order rail + tickets
part(bb, "OrderRail", Vector3.new(4.5, 0.15, 0.15), CFrame.new(48.4, 6.4, -19.35), chrome, Enum.Material.Metal)
for k = 0, 3 do part(bb, "Ticket", Vector3.new(0.5, 0.8, 0.02), CFrame.new(46.8 + k * 1.0, 5.95, -19.3) * CFrame.Angles(0, 0, rng:NextNumber(-0.08, 0.08)), Color3.fromRGB(232, 228, 214)) end
-- booth tables: plates, mugs, condiments; one half-eaten meal
for i, b in { D:GetChildren() } do end
local booths = {}
for _, c in D:GetChildren() do if c.Name == "DinerBooth" then table.insert(booths, c) end end
for i, b in booths do
	local top = b:FindFirstChild("TableTop")
	local tcf = top and top.CFrame * CFrame.new(0, top.Size.Y / 2, 0) or b:GetPivot() * CFrame.new(0, 2.8, 0)
	for _, s in { -1, 1 } do
		cyl(g, "Plate", 0.06, 1.1, tcf * CFrame.new(s * 1.1, 0.03, s * 0.55), cream)
		if i == 1 or s == 1 then cyl(g, "Food", 0.18, 0.6, tcf * CFrame.new(s * 1.1, 0.12, s * 0.55), Color3.fromRGB(150, 100, 60)) end
		cyl(g, "Mug", 0.5, 0.42, tcf * CFrame.new(s * 2.0, 0.25, s * 0.2), cream)
		part(g, "Fork", Vector3.new(0.6, 0.03, 0.08), tcf * CFrame.new(s * 0.3, 0.02, s * 0.75) * CFrame.Angles(0, 0.3, 0), chrome, Enum.Material.Metal)
	end
	cyl(g, "Ketchup", 0.75, 0.3, tcf * CFrame.new(-0.2, 0.38, -0.1), Color3.fromRGB(170, 30, 26))
	cyl(g, "Mustard", 0.75, 0.3, tcf * CFrame.new(0.15, 0.38, -0.1), Color3.fromRGB(220, 180, 40))
	if i == 2 then -- knocked-over mug, coffee spill
		part(g, "TippedMug", Vector3.new(0.5, 0.42, 0.42), tcf * CFrame.new(1.6, 0.21, -0.6) * CFrame.Angles(0, 0.7, 0), cream, nil, "Cylinder")
		part(g, "Spill", Vector3.new(1.6, 0.02, 1.0), tcf * CFrame.new(1.0, 0.01, -0.7) * CFrame.Angles(0, 0.4, 0), Color3.fromRGB(60, 36, 22)).CanQuery = false
	end
end
-- tip a bar stool, drop a tray of broken plates by the counter
local stools = {}
for _, c in D:GetChildren() do if c.Name == "BarStool" then table.insert(stools, c) end end
table.sort(stools, function(a, b) return a:GetPivot().X > b:GetPivot().X end)
local st = stools[1]
if st and not st:GetAttribute("Tipped") then
	local p = st:GetPivot()
	st:PivotTo(CFrame.new(p.X + 1.0, 0.75, p.Z + 2.2) * CFrame.Angles(0, 0.8, 0) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.new(-0.75, 0, 0) * p.Rotation)
	st:SetAttribute("Tipped", true)
end
part(g, "Tray", Vector3.new(1.8, 0.08, 1.3), CFrame.new(46.5, 0.05, -6.6) * CFrame.Angles(0, 0.5, 0.06), Color3.fromRGB(110, 60, 40))
for k = 1, 6 do part(g, "Shard", Vector3.new(rng:NextNumber(0.2, 0.5), 0.05, rng:NextNumber(0.2, 0.4)), CFrame.new(46.5 + rng:NextNumber(-1.4, 1.6), 0.03, -6.6 + rng:NextNumber(-1.2, 1.4)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), cream).CanQuery = false end
stain(g, Vector3.new(48.2, 0.015, -6.2), 1.8, Color3.fromRGB(60, 36, 22))
-- walls: framed photos on the east wall, chalkboard stand, ceiling fan
for _, z in { -15.5, -11.5 } do
	part(g, "Frame", Vector3.new(0.1, 2.2, 2.8), CFrame.new(57.42, 7, z), Color3.fromRGB(40, 30, 26), Enum.Material.Wood)
	part(g, "Photo", Vector3.new(0.05, 1.8, 2.4), CFrame.new(57.35, 7, z), z < -13 and Color3.fromRGB(120, 130, 120) or Color3.fromRGB(150, 120, 90))
end
local cb = model(g, "Chalkboard")
local cbcf = CFrame.new(32.2, 0, -3.4) * CFrame.Angles(0, math.rad(-70), 0)
local board = part(cb, "Board", Vector3.new(2.2, 3.0, 0.12), cbcf * CFrame.new(0, 2.0, 0) * CFrame.Angles(math.rad(-12), 0, 0), Color3.fromRGB(34, 40, 36))
label(gui(board, Enum.NormalId.Front, 60, 0.8), "PIE OF\nTHE DAY\nCHERRY\n2.20", UDim2.fromScale(0.08, 0.08), UDim2.fromScale(0.84, 0.84), Color3.fromRGB(230, 226, 214), Enum.Font.PermanentMarker)
part(cb, "LegBack", Vector3.new(0.12, 3.2, 0.12), cbcf * CFrame.new(0, 1.6, 0.6) * CFrame.Angles(math.rad(14), 0, 0), Color3.fromRGB(110, 80, 56), Enum.Material.Wood)
local fan = model(g, "CeilingFan")
local fc = CFrame.new(44, ceilY, -5)
part(fan, "Rod", Vector3.new(0.15, 1.2, 0.15), fc * CFrame.new(0, -0.6, 0), dark, Enum.Material.Metal)
cyl(fan, "Hub", 0.5, 0.8, fc * CFrame.new(0, -1.35, 0), dark, Enum.Material.Metal)
for k = 0, 3 do part(fan, "Blade", Vector3.new(3.2, 0.06, 0.7), fc * CFrame.new(0, -1.4, 0) * CFrame.Angles(0, k * math.pi / 2 + 0.3, 0) * CFrame.new(1.9, 0, 0) * CFrame.Angles(0.12, 0, 0), Color3.fromRGB(96, 70, 50), Enum.Material.Wood) end
---------------- storeroom (power): shelving, breaker panels, bare bulb, warning sign
local s = K.group("Storeroom")
for _, z in { 3.4, 10.6 } do for _, x in { 49.0, 50.4 } do part(s, "Upright", Vector3.new(0.15, 7, 0.15), CFrame.new(x, 3.5, z), steel, Enum.Material.Metal) end end
for _, y in { 0.4, 2.4, 4.4, 6.4 } do
	part(s, "Shelf", Vector3.new(1.6, 0.1, 7.4), CFrame.new(49.7, y, 7), steel, Enum.Material.Metal)
	local z = 3.8
	while z < 10.2 do
		local w = rng:NextNumber(0.9, 1.6)
		if rng:NextNumber() > 0.25 then box(s, CFrame.new(49.7, y + 0.05 + 0.45, z + w / 2) * CFrame.Angles(0, rng:NextNumber(-0.1, 0.1), 0), Vector3.new(1.3, 0.9, w), Color3.fromRGB(150 + rng:NextInteger(-15, 15), 116, 80)) end
		z += w + 0.15
	end
end
for k, z in { 3.4, 4.8 } do
	part(s, "Panel", Vector3.new(0.3, 2.4, 1.2), CFrame.new(57.3, 5.2, z), Color3.fromRGB(110, 114, 112), Enum.Material.Metal)
	part(s, "PanelDoor", Vector3.new(0.05, 2.2, 1.0), CFrame.new(57.13, 5.2, z), Color3.fromRGB(124, 128, 126), Enum.Material.Metal)
end
part(s, "Conduit", Vector3.new(0.18, 5, 0.18), CFrame.new(57.4, 9.0, 4.1), Color3.fromRGB(80, 82, 84), Enum.Material.Metal)
local warn = part(s, "Warning", Vector3.new(0.05, 1.0, 1.6), CFrame.new(57.45, 7.4, 7), Color3.fromRGB(220, 190, 40))
label(gui(warn, Enum.NormalId.Left, 80), "⚡ DANGER\nHIGH VOLTAGE", UDim2.fromScale(0.05, 0.05), UDim2.fromScale(0.9, 0.9), Color3.fromRGB(20, 20, 20))
part(s, "BulbCord", Vector3.new(0.05, 2.5, 0.05), CFrame.new(54.5, ceilY - 1.25, 7), dark)
local bulb = part(s, "Bulb", Vector3.new(0.45, 0.6, 0.45), CFrame.new(54.5, ceilY - 2.75, 7), Color3.fromRGB(255, 226, 170), Enum.Material.Neon, "Ball")
local bl = Instance.new("PointLight") bl.Range = 12 bl.Brightness = 1.4 bl.Color = Color3.fromRGB(255, 210, 150) bl.Shadows = true bl.Parent = bulb
part(s, "MopSink", Vector3.new(2.2, 1.2, 2.2), CFrame.new(51.2, 0.6, 10.3), Color3.fromRGB(150, 150, 146))
local n = 0 for _, d in g:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
for _, d in s:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
return "diner+storeroom parts "..n.." ceilY "..ceilY
end

-- After: tipped stool re-seated on the floor (bbox min y = 0); storeroom trims recoloured grey (Wainscot (92,94,92) Concrete,
-- rail/skirting (60,62,64)) because the diner style had leaked into the storeroom.
-- Reviewer fixes (after the play-test): shop Trims.Ceiling → (128,136,134); MissingTile raised 0.9 + greyed with a PlenumDuct,
-- PlenumPipe and 4 HoleEdge parts above it; ShoppingCart rebuilt upright (wheels y 0.22, basket y 2.2); Creeper board dark +
-- red Headrest; BackBar tickets moved onto the wall (z -0.17); World.Highway Cracks +0.02 y; west RoadClosed text → "DETOUR";
-- shop "HELP US" spray moved to x -1.8 (6.5 x 3.2) clear of the meter box.
