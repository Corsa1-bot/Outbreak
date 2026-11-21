-- Edit-time: garage detail pass on Level1 (run once via Studio MCP execute_luau).
-- Car on the lift rebuilt (sloped glass, arches, tyres + rims, primer hood), lift gets arm pads + power unit,
-- garage shelf restocked with oil bottles / cans / boxes in a muted palette. Same pivots + footprints.

local dressing = workspace.Map.Level1.Props.Dressing

local C = {
	paint = Color3.fromRGB(62, 92, 106),
	primer = Color3.fromRGB(128, 128, 122),
	glass = Color3.fromRGB(46, 58, 66),
	tyre = Color3.fromRGB(28, 28, 30),
	rim = Color3.fromRGB(170, 172, 176),
	dark = Color3.fromRGB(36, 38, 40),
	head = Color3.fromRGB(230, 222, 176),
	tail = Color3.fromRGB(150, 36, 30),
	pad = Color3.fromRGB(20, 20, 22),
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
	p.CastShadow = size.Magnitude > 3
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Car: length along local X (front = -X), width along Z, local y 0 = lift pads.
local function car(pivot)
	local m = Instance.new("Model")
	m.Name = "LiftCar"
	local function at(x, y, z) return pivot * CFrame.new(x, y, z) end
	local body = part(m, "Body", Vector3.new(12.4, 1.5, 6.0), at(0, 1.2, 0), C.paint)
	body.CanCollide = true
	part(m, "Hood", Vector3.new(3.9, 0.3, 5.8), at(-4.3, 2.1, 0), C.primer)
	part(m, "Windshield", Vector3.new(5.4, 1.95, 1.8), at(-1.5, 2.925, 0) * CFrame.Angles(0, math.pi / 2, 0), C.glass, "Wedge")
	part(m, "SideGlass", Vector3.new(3.2, 1.75, 5.3), at(1.0, 2.83, 0), C.glass)
	part(m, "Roof", Vector3.new(3.4, 0.25, 5.5), at(1.0, 3.83, 0), C.paint)
	part(m, "RearGlass", Vector3.new(5.4, 1.95, 1.6), at(3.4, 2.925, 0) * CFrame.Angles(0, -math.pi / 2, 0), C.glass, "Wedge")
	part(m, "Trunk", Vector3.new(2.2, 0.3, 5.8), at(5.2, 2.1, 0), C.paint)
	for _, s in { 1, -1 } do
		part(m, "BPillar", Vector3.new(0.3, 1.75, 0.06), at(1.0, 2.83, s * 2.67), C.paint)
		part(m, "Sill", Vector3.new(7.0, 0.25, 0.08), at(0.6, 0.55, s * 3.03), C.dark)
		part(m, "BeltTrim", Vector3.new(6.0, 0.08, 0.06), at(0.8, 1.9, s * 3.02), C.dark, Enum.Material.Metal)
		for _, x in { -0.5, 2.4 } do
			part(m, "DoorLine", Vector3.new(0.05, 1.3, 0.04), at(x, 1.25, s * 3.02), C.dark)
		end
		part(m, "Handle", Vector3.new(0.5, 0.1, 0.08), at(0.6, 1.65, s * 3.04), C.rim, Enum.Material.Metal)
		part(m, "Mirror", Vector3.new(0.45, 0.3, 0.35), at(-1.6, 2.25, s * 3.15), C.paint)
		for _, x in { -4.2, 4.2 } do
			if s == 1 then
				part(m, "Arch", Vector3.new(6.06, 2.4, 2.4), at(x, 0.7, 0) * CFrame.Angles(0, math.pi / 2, 0), C.dark, nil, "Cylinder")
			end
			part(m, "Tyre", Vector3.new(0.7, 2.2, 2.2), at(x, 0.6, s * 2.75) * CFrame.Angles(0, math.pi / 2, 0), C.tyre, nil, "Cylinder")
			part(m, "Rim", Vector3.new(0.62, 1.3, 1.3), at(x, 0.6, s * 2.8) * CFrame.Angles(0, math.pi / 2, 0), C.rim, Enum.Material.Metal, "Cylinder")
		end
		part(m, "Headlight", Vector3.new(0.06, 0.45, 1.2), at(-6.22, 1.55, s * 2.15), C.head)
		part(m, "Taillight", Vector3.new(0.06, 0.45, 1.2), at(6.22, 1.55, s * 2.15), C.tail)
	end
	part(m, "Grille", Vector3.new(0.06, 0.5, 2.4), at(-6.22, 1.2, 0), C.dark)
	part(m, "BumperF", Vector3.new(0.45, 0.55, 6.2), at(-6.35, 0.75, 0), C.dark)
	part(m, "BumperR", Vector3.new(0.45, 0.55, 6.2), at(6.35, 0.75, 0), C.dark)
	part(m, "Plate", Vector3.new(0.05, 0.4, 1.1), at(6.6, 0.8, 0), Color3.fromRGB(214, 208, 190))
	m.PrimaryPart = body
	return m
end

local old = dressing.LiftCar
local pivot = old:GetPivot()
old:Destroy()
car(pivot).Parent = dressing

-- Lift: rubber pads on the arm ends, power unit on one post, post caps.
local lift = dressing.CarLift
local lp = lift:GetPivot()
for _, a in lift:GetChildren() do
	if a.Name == "Arm" then
		local tip = a.CFrame * CFrame.new(a.Size.X / 2 * -math.sign(lp:PointToObjectSpace(a.Position).X), 0.22, 0)
		part(lift, "ArmPad", Vector3.new(0.15, 0.6, 0.6), tip * CFrame.Angles(0, 0, math.pi / 2), C.pad, nil, "Cylinder")
	end
	if a.Name == "Post" then
		part(lift, "PostCap", Vector3.new(1.2, 0.2, 1.2), a.CFrame * CFrame.new(0, a.Size.Y / 2 + 0.1, 0), C.dark, Enum.Material.Metal)
	end
end
local unit = lp * CFrame.new(-6.5, 3.0, 0.9)
part(lift, "PowerUnit", Vector3.new(0.8, 1.2, 0.6), unit, C.dark, Enum.Material.Metal)
part(lift, "Motor", Vector3.new(0.9, 0.55, 0.55), unit * CFrame.new(0, 0.9, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(70, 90, 120), Enum.Material.Metal, "Cylinder")
part(lift, "Reservoir", Vector3.new(0.5, 0.8, 0.4), unit * CFrame.new(0, -1.0, 0), Color3.fromRGB(190, 180, 150))

-- Garage shelf: replace the coloured blocks with oil bottles, paint cans and parts boxes.
local shelf = dressing.GarageShelf
local rng = Random.new(77)
local goods = {}
for _, p in shelf:GetDescendants() do
	if p:IsA("BasePart") and (p.Name == "Goods" or p.Name:find("Good") or p.Name:find("Box") or p.Name:find("Can")) then
		table.insert(goods, p)
	end
end
local oil = { Color3.fromRGB(196, 150, 50), Color3.fromRGB(60, 90, 60), Color3.fromRGB(150, 40, 34), Color3.fromRGB(70, 76, 92) }
for _, g in goods do
	local base = g.CFrame * CFrame.new(0, -g.Size.Y / 2, 0)
	local kind = rng:NextInteger(1, 3)
	local width = g.Size.X
	if kind == 1 then -- oil bottles
		local n = math.max(1, math.floor(width / 0.45))
		local col = oil[rng:NextInteger(1, #oil)]
		for i = 0, n - 1 do
			local c = base * CFrame.new(-width / 2 + 0.225 + i * 0.45, 0, 0)
			part(shelf, "OilBottle", Vector3.new(0.4, 0.75, 0.3), c * CFrame.new(0, 0.375, 0), col)
			part(shelf, "OilCap", Vector3.new(0.14, 0.15, 0.14), c * CFrame.new(0.08, 0.82, 0), C.dark)
		end
	elseif kind == 2 then -- paint cans
		local n = math.max(1, math.floor(width / 0.7))
		for i = 0, n - 1 do
			local c = base * CFrame.new(-width / 2 + 0.35 + i * 0.7, 0, 0)
			part(shelf, "PaintCan", Vector3.new(0.65, 0.6, 0.6), c * CFrame.new(0, 0.325, 0) * CFrame.Angles(0, 0, math.pi / 2), C.rim, Enum.Material.Metal, "Cylinder")
			part(shelf, "CanLabel", Vector3.new(0.35, 0.62, 0.62), c * CFrame.new(0, 0.3, 0) * CFrame.Angles(0, 0, math.pi / 2), oil[rng:NextInteger(1, #oil)], nil, "Cylinder")
		end
	else -- cardboard parts boxes
		part(shelf, "PartsBox", Vector3.new(width * 0.9, math.min(g.Size.Y, 0.8), g.Size.Z * 0.9), base * CFrame.new(0, math.min(g.Size.Y, 0.8) / 2, 0), Color3.fromRGB(168, 132, 92))
	end
	g:Destroy()
end

return "garage detailed (" .. #goods .. " shelf goods swapped)"
