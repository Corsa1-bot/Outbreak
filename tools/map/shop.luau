-- Edit-time: shop detail pass on Level1 (run once via Studio MCP execute_luau).
-- Rebuilds ShopShelf / ShopShelfWall in place (same pivot + footprint) as gondola shelving with themed
-- product rows (bags, cans, boxes, bottles) in a muted palette, instead of random cubes.

local dressing = workspace.Map.Level1.Props.Dressing

local C = {
	steel = Color3.fromRGB(70, 74, 78),
	shelf = Color3.fromRGB(206, 208, 210),
	peg = Color3.fromRGB(150, 160, 162),
	lip = Color3.fromRGB(232, 226, 200),
	cap = Color3.fromRGB(64, 82, 86),
	white = Color3.fromRGB(236, 232, 222),
}

local THEMES = {
	Snacks = { kind = "bag", colors = { Color3.fromRGB(196, 72, 56), Color3.fromRGB(214, 170, 64), Color3.fromRGB(70, 120, 170), Color3.fromRGB(92, 140, 84) } },
	Cans = { kind = "can", colors = { Color3.fromRGB(176, 60, 50), Color3.fromRGB(220, 204, 172), Color3.fromRGB(90, 110, 140), Color3.fromRGB(120, 140, 90) } },
	Boxes = { kind = "box", colors = { Color3.fromRGB(200, 150, 70), Color3.fromRGB(150, 62, 58), Color3.fromRGB(226, 216, 196), Color3.fromRGB(80, 100, 130) } },
	Bottles = { kind = "bottle", colors = { Color3.fromRGB(60, 90, 60), Color3.fromRGB(150, 100, 40), Color3.fromRGB(70, 74, 90), Color3.fromRGB(180, 60, 50) } },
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
	p.CastShadow = size.Magnitude > 3
	p.CanCollide = false
	p.Parent = parent
	return p
end

local function label(p, face, text, color)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.LightInfluence = 0.6
	g.PixelsPerStud = 60
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(0.9, 0.8)
	t.Position = UDim2.fromScale(0.05, 0.1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextColor3 = color
	t.TextScaled = true
	t.FontFace = Font.fromEnum(Enum.Font.GothamBold)
	t.Parent = g
	g.Parent = p
end

-- One front row of a product family on a shelf: groups ("facings") of 2-4 identical items.
-- `cf` = shelf top centre, local -Z = front. `len` = usable width.
local function stock(m, cf, len, depth, maxH, theme, rng)
	local t = THEMES[theme]
	local x = -len / 2 + 0.1
	while true do
		local color = t.colors[rng:NextInteger(1, #t.colors)]
		local n = rng:NextInteger(2, 4)
		local w, h
		if t.kind == "bag" then w, h = 0.6, math.min(0.85, maxH)
		elseif t.kind == "can" then w, h = 0.38, 0.5
		elseif t.kind == "box" then w, h = 0.55, math.min(rng:NextNumber(0.6, 0.95), maxH)
		else w, h = 0.32, math.min(0.9, maxH) end
		if x + n * (w + 0.04) > len / 2 then break end
		for _ = 1, n do
			local c = cf * CFrame.new(x + w / 2, 0, -depth / 2 + 0.25)
			if t.kind == "bag" then
				part(m, "Bag", Vector3.new(w - 0.06, h - 0.15, 0.3), c * CFrame.new(0, (h - 0.15) / 2, 0), color)
				part(m, "BagSeal", Vector3.new(w, 0.15, 0.06), c * CFrame.new(0, h - 0.075, 0), color:Lerp(Color3.new(1, 1, 1), 0.35))
			elseif t.kind == "can" then
				part(m, "Can", Vector3.new(h, w, w), c * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.pi / 2), color, Enum.Material.SmoothPlastic, "Cylinder")
			elseif t.kind == "box" then
				part(m, "Box", Vector3.new(w, h, 0.3), c * CFrame.new(0, h / 2, 0), color)
			else
				part(m, "Bottle", Vector3.new(h * 0.7, w, w), c * CFrame.new(0, h * 0.35, 0) * CFrame.Angles(0, 0, math.pi / 2), color, Enum.Material.SmoothPlastic, "Cylinder")
				part(m, "Neck", Vector3.new(h * 0.3, w * 0.45, w * 0.45), c * CFrame.new(0, h * 0.85, 0) * CFrame.Angles(0, 0, math.pi / 2), C.white, Enum.Material.SmoothPlastic, "Cylinder")
			end
			x += w + 0.04
		end
		-- stock behind the front row, one darker block per facing
		local back = cf * CFrame.new(x - n * (w + 0.04) / 2 - 0.02, h * 0.45, 0.15)
		part(m, "Stock", Vector3.new(n * (w + 0.04) - 0.04, h * 0.9, depth - 0.7), back, color:Lerp(Color3.new(0, 0, 0), 0.35))
		x += 0.12
	end
end

-- Gondola: length along local X, faces local -Z (and +Z when twoSided).
local function gondola(name, pivot, len, height, depth, levels, twoSided, themes, signText, rng)
	local m = Instance.new("Model")
	m.Name = name
	local back = twoSided and 0 or depth / 2 - 0.1
	local origin = pivot * CFrame.new(0, 0, twoSided and 0 or -depth / 2)
	local function at(x, y, z) return origin * CFrame.new(x, y, z) end

	local base = part(m, "Kick", Vector3.new(len, 0.45, depth - 0.2), at(0, 0.225, 0), C.steel)
	base.CanCollide = true
	part(m, "Deck", Vector3.new(len, 0.08, depth - 0.1), at(0, 0.49, 0), C.shelf)
	local spine = part(m, "Spine", Vector3.new(len - 0.1, height - 0.5, 0.15), at(0, 0.5 + (height - 0.5) / 2, back), C.peg)
	spine.CanCollide = true
	for _, x in { -len / 2, 0, len / 2 } do
		part(m, "Upright", Vector3.new(0.18, height, 0.3), at(x, height / 2, back), C.steel, Enum.Material.Metal)
	end
	part(m, "TopRail", Vector3.new(len + 0.18, 0.12, 0.34), at(0, height + 0.06, back), C.steel, Enum.Material.Metal)

	local sides = twoSided and { -1, 1 } or { -1 }
	local shelfDepth = twoSided and depth / 2 - 0.15 or depth - 0.3
	local gap = (height - 0.6) / levels
	for _, s in sides do
		local zc = back + s * (shelfDepth / 2 + 0.08)
		for i = 0, levels - 1 do
			local y = 0.53 + i * gap
			if i > 0 then
				part(m, "Shelf", Vector3.new(len - 0.2, 0.08, shelfDepth), at(0, y, zc), C.shelf, Enum.Material.Metal)
			end
			part(m, "PriceStrip", Vector3.new(len - 0.2, 0.16, 0.04), at(0, y - 0.04, zc + s * shelfDepth / 2), C.lip)
			local shelfTop = at(0, y + 0.04, zc) * (s == 1 and CFrame.Angles(0, math.pi, 0) or CFrame.identity)
			stock(m, shelfTop, len - 0.4, shelfDepth, gap - 0.2, themes[(i % #themes) + 1], rng)
		end
	end
	if twoSided then
		for _, e in { -1, 1 } do
			local cap = part(m, "EndCap", Vector3.new(0.12, height - 0.4, depth - 0.2), at(e * (len / 2 + 0.15), (height - 0.4) / 2 + 0.45, 0), C.cap)
			local sign = part(m, "EndSign", Vector3.new(0.04, 0.7, depth - 0.6), at(e * (len / 2 + 0.23), height - 0.7, 0), C.white)
			label(sign, e == 1 and Enum.NormalId.Right or Enum.NormalId.Left, signText, C.cap)
			cap.CanCollide = true
		end
	else
		for _, e in { -1, 1 } do
			part(m, "SidePanel", Vector3.new(0.12, height, depth), at(e * (len / 2 + 0.06), height / 2, 0), C.cap).CanCollide = true
		end
		local sign = part(m, "Header", Vector3.new(len + 0.24, 0.6, 0.12), at(0, height + 0.42, -depth / 2 + 0.2), C.cap)
		label(sign, Enum.NormalId.Front, signText, C.white)
	end
	m.PrimaryPart = base
	return m
end

local rng = Random.new(1121)
local plan = {
	{ "ShopShelf", 4.6, 2.5, 3, true, { "Snacks", "Boxes", "Snacks" }, "SNACKS" },
	{ "ShopShelf", 4.6, 2.5, 3, true, { "Cans", "Boxes", "Cans" }, "GROCERY" },
	{ "ShopShelf", 4.6, 2.5, 3, true, { "Boxes", "Snacks", "Boxes" }, "SWEETS" },
	{ "ShopShelfWall", 7.0, 2.0, 5, false, { "Bottles", "Cans", "Bottles", "Boxes", "Bottles" }, "AUTO CARE" },
	{ "ShopShelfWall", 7.0, 2.0, 5, false, { "Boxes", "Snacks", "Cans", "Boxes", "Snacks" }, "ESSENTIALS" },
}
local olds = {}
for _, m in dressing:GetChildren() do
	if m.Name == "ShopShelf" or m.Name == "ShopShelfWall" then table.insert(olds, m) end
end
table.sort(olds, function(a, b) return a.Name .. a:GetPivot().X < b.Name .. b:GetPivot().X end)
local i = { ShopShelf = 0, ShopShelfWall = 3 }
for _, old in olds do
	i[old.Name] += 1
	local p = plan[i[old.Name]]
	local pivot = old:GetPivot()
	if not p[5] then pivot *= CFrame.new(0, 0, -0.05) end -- wall units: back against the wall
	gondola(p[1], pivot, 8, p[2], p[3], p[4], p[5], p[6], p[7], rng).Parent = dressing
	old:Destroy()
end

return "shop shelves rebuilt"
