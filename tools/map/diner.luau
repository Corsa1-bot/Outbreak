-- Edit-time: diner detail pass on Level1 (run once via Studio MCP execute_luau).
-- Booths rebuilt in place (same pivot + footprint), counter front ribbed with chrome, menu board gets real text.

local dressing = workspace.Map.Level1.Props.Dressing

local C = {
	vinyl = Color3.fromRGB(160, 42, 38),
	vinylLight = Color3.fromRGB(184, 54, 46),
	shell = Color3.fromRGB(96, 38, 34),
	dark = Color3.fromRGB(40, 36, 36),
	chrome = Color3.fromRGB(186, 188, 192),
	laminate = Color3.fromRGB(226, 214, 190),
	cream = Color3.fromRGB(236, 228, 210),
}

local function part(parent, name, size, cf, color, mat, shape)
	local p = Instance.new("Part")
	if shape then p.Shape = Enum.PartType[shape] end
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = size.Magnitude > 3
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function booth(pivot)
	local m = Instance.new("Model")
	m.Name = "DinerBooth"
	local function at(x, y, z) return pivot * CFrame.new(x, y, z) end
	for _, s in { 1, -1 } do
		local z = s * 2.6
		part(m, "Plinth", Vector3.new(6, 0.3, 1.6), at(0, 0.15, z + s * 0.1), C.dark)
		part(m, "SeatBox", Vector3.new(6, 1.0, 1.7), at(0, 0.8, z), C.shell).CanCollide = true
		part(m, "Cushion", Vector3.new(5.9, 0.4, 1.6), at(0, 1.5, z + s * 0.05), C.vinyl)
		part(m, "SeatRoll", Vector3.new(5.9, 0.45, 0.45), at(0, 1.48, z - s * 0.75), C.vinylLight, nil, "Cylinder")
		part(m, "SeatChrome", Vector3.new(6.02, 0.08, 0.06), at(0, 1.27, z - s * 0.86), C.chrome, Enum.Material.Metal)
		part(m, "BackShell", Vector3.new(6, 3.0, 0.3), at(0, 2.7, s * 3.45), C.shell).CanCollide = true
		for i = 0, 3 do
			part(m, "Channel", Vector3.new(1.38, 2.0, 0.3), at(-2.22 + i * 1.48, 2.75, s * 3.18), C.vinyl)
		end
		part(m, "BackRoll", Vector3.new(6, 0.5, 0.5), at(0, 3.95, s * 3.25), C.vinylLight, nil, "Cylinder")
		part(m, "BackCap", Vector3.new(6.04, 0.1, 0.62), at(0, 4.24, s * 3.4), C.chrome, Enum.Material.Metal)
	end
	part(m, "TableTop", Vector3.new(5.0, 0.18, 2.4), at(0, 2.71, 0), C.laminate).CanCollide = true
	part(m, "TableEdge", Vector3.new(5.08, 0.12, 2.48), at(0, 2.58, 0), C.chrome, Enum.Material.Metal)
	part(m, "Pedestal", Vector3.new(2.4, 0.4, 0.4), at(0, 1.3, 0) * CFrame.Angles(0, 0, math.pi / 2), C.chrome, Enum.Material.Metal, "Cylinder")
	part(m, "Foot", Vector3.new(0.12, 1.6, 1.6), at(0, 0.06, 0) * CFrame.Angles(0, 0, math.pi / 2), C.dark, Enum.Material.Metal, "Cylinder")
	m.PrimaryPart = part(m, "Origin", Vector3.new(0.2, 0.2, 0.2), pivot, C.dark)
	m.PrimaryPart.Transparency = 1
	return m
end

for _, old in dressing:GetChildren() do
	if old.Name == "DinerBooth" then
		booth(old:GetPivot()).Parent = dressing
		old:Destroy()
	end
end

-- Counter: ribbed front panel with chrome strips, chrome top edge.
local counter = dressing.DinerCounter
local cp = counter:GetPivot()
local function cat(x, y, z) return cp * CFrame.new(x, y, z) end
part(counter, "FrontPanel", Vector3.new(13.6, 2.2, 0.06), cat(0, 1.75, -1.13), C.vinylLight)
for x = -6, 6, 2 do
	part(counter, "Rib", Vector3.new(0.08, 2.2, 0.08), cat(x, 1.75, -1.17), C.chrome, Enum.Material.Metal)
end
counter.TrimTop.Color = C.chrome
counter.TrimTop.Material = Enum.Material.Metal
counter.Top.Color = C.laminate

-- Menu board: text instead of placeholder bars.
local menu = dressing.MenuBoard
for _, p in menu:GetChildren() do
	if p.Name == "Line" or p.Name == "Price" or p.Name == "Title" then p:Destroy() end
end
local g = Instance.new("SurfaceGui")
g.Face = Enum.NormalId.Front
g.LightInfluence = 0.3
g.PixelsPerStud = 50
g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
local function text(t, pos, size, color, align)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = pos
	l.Size = size
	l.Text = t
	l.TextColor3 = color
	l.TextScaled = true
	l.TextXAlignment = align or Enum.TextXAlignment.Center
	l.FontFace = Font.fromEnum(Enum.Font.GothamBold)
	l.Parent = g
end
text("NITE OWL MENU", UDim2.fromScale(0.1, 0.05), UDim2.fromScale(0.8, 0.18), Color3.fromRGB(230, 70, 60))
text("BURGER\nFRIES\nTOAST\nPIE", UDim2.fromScale(0.06, 0.3), UDim2.fromScale(0.26, 0.62), C.cream, Enum.TextXAlignment.Left)
text("4.50\n1.90\n2.75\n2.20", UDim2.fromScale(0.34, 0.3), UDim2.fromScale(0.12, 0.62), Color3.fromRGB(240, 190, 80), Enum.TextXAlignment.Right)
text("COFFEE\nSHAKE\nSODA\nEGGS", UDim2.fromScale(0.54, 0.3), UDim2.fromScale(0.26, 0.62), C.cream, Enum.TextXAlignment.Left)
text("0.95\n2.50\n1.25\n3.10", UDim2.fromScale(0.82, 0.3), UDim2.fromScale(0.12, 0.62), Color3.fromRGB(240, 190, 80), Enum.TextXAlignment.Right)
g.Parent = menu.Board

-- Checker floor: dark 2x2 tiles on the existing (recoloured) Checker slab.
local ck = workspace.Map.Level1.Structure.Zone4_Diner.Checker
ck.Color = Color3.fromRGB(214, 206, 190)
local tiles = Instance.new("Model")
tiles.Name = "CheckerTiles"
for i = 0, math.floor(ck.Size.X / 2) - 1 do
	for j = 0, math.floor(ck.Size.Z / 2) - 1 do
		if (i + j) % 2 == 0 then
			local p = part(tiles, "Tile", Vector3.new(2, 0.02, 2), CFrame.new(ck.Position.X - ck.Size.X / 2 + 1 + i * 2, ck.Position.Y + ck.Size.Y / 2 + 0.012, ck.Position.Z - ck.Size.Z / 2 + 1 + j * 2), Color3.fromRGB(50, 46, 46))
			p.CanQuery = false
		end
	end
end
tiles.Parent = dressing

return "diner detailed"
