-- Sub-Level B, the hall under the morgue where the run ends at the vault and Map 3 begins (user 2026-12-17: "the vault needs
-- to be more wow factor", "the whole room needs that depth change", "debris need fixing on floor", "the roof is slightly off",
-- "the stairs also need full rework ... brutal"; then "remember the GRIME worn down post apocalyptic feel with darker colours
-- and textures baked that we have across map").
-- Lays kit F (maps/Blackwell/bw_dress4.py) as Level1.Structure.BlackwellSubB: looks-only meshes in the map's worn LK_
-- materials, simple colliders, stain cards, four lights; takes out what it replaces and ages the old walls, pillars and gates.
-- The vault door, the hatch, the lamps and the pillars' collision stay. It is its own Model, so the rest of the map and the
-- user's hand edits are never touched. By hand in Edit, safe to run again:
--   Remodel.assemble(imported, require(Build.BlackwellDressKitF), "BlackwellDressKitF")
--   BlackwellSubB.apply(workspace.Map.Level1); BlackwellShadows.apply(workspace.Map.Level1)
local ServerStorage = game:GetService("ServerStorage")

local Kit = require(script.Parent.BlackwellDressKitF) :: any
local LookStains = require(script.Parent.LookStains)

local BlackwellSubB = {}

local F = -46 -- the floor
local CAP = F + 14 -- nobody perches on the furniture (players only; zombies and shots pass)
local REMOVED = {
	Static = { "^Shell_subb_plaster_", "^SubBStair_" },
	Props = { "^Rubble_s30$", "^Rubble_s31$", "^Rubble_s32$" },
	Fixtures = { "^PipeRun60_s20$", "^PipeRun60_s21$" },
}
local AGED = { "^Shell_subb_", "^SubBPillars", "^CellGate10_s[01267]$" }
local GRIME = Color3.fromRGB(46, 40, 32)
local VARIANT = { Metal = "LK_PaintMetal", Concrete = "LK_Concrete", Fabric = "LK_Leather", CeramicTiles = "LK_Tile" }
local TINT = { lime = Color3.fromRGB(128, 122, 106), mould = Color3.fromRGB(44, 50, 34), damp = Color3.fromRGB(42, 34, 25), soot = Color3.fromRGB(18, 17, 15), rust = Color3.fromRGB(62, 42, 28),
	tide = Color3.fromRGB(52, 43, 32), splash = Color3.fromRGB(30, 26, 21), scuff = Color3.fromRGB(26, 24, 21), fade = Color3.fromRGB(58, 48, 36) }
local LAMP = Color3.fromRGB(255, 218, 178)
local AMBER, LEAK = Color3.fromRGB(255, 150, 62), Color3.fromRGB(128, 214, 196)

local function ghost(p: BasePart)
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
end

-- the export rounds every grey to pinks and greens: back to one warm concrete, one dull steel, one rust; all a step darker
local function paint(p: BasePart)
	local c, name = p.Color, p.Material.Name
	local _, sat, v = c:ToHSV()
	if name == "Concrete" then
		v *= 0.92
		p.Color = Color3.new(v * 1.01, v * 0.985, v * 0.93)
	elseif name == "Metal" and sat > 0.4 and v > 0.38 then
		v *= 0.82
		p.Color = Color3.new(v, v * 0.77, v * 0.42)
		p.MaterialVariant = "LK_Brass"
		return
	elseif name == "Metal" and c.R > c.B + 0.05 and c.R > c.G + 0.03 then
		v *= 0.95
		p.Color = Color3.new(v, v * 0.68, v * 0.48)
	elseif name == "Metal" and c.G > c.R + 0.03 and c.G > c.B + 0.03 then -- the old green paint
		p.Color = Color3.new(v * 0.66, v * 0.84, v * 0.7)
	elseif name == "Metal" then
		v *= 0.86
		p.Color = Color3.new(v * 0.97, v * 0.99, v * 1.02)
	else
		p.Color = c:Lerp(GRIME, 0.35)
	end
	p.MaterialVariant = VARIANT[name] or ""
end

-- ---------------------------------------------------------------- colliders
local function box(f: Instance, name: string, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number): BasePart
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanTouch, p.CastShadow, p.Transparency = name, true, false, false, 1
	p.Material = Enum.Material.Concrete
	p.Size, p.CFrame = Vector3.new(x1 - x0, y1 - y0, z1 - z0), CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
	p.Parent = f
	return p
end

local function playersOnly(p: BasePart)
	p.CollisionGroup, p.CanQuery = "PlayerWall", false
	local pass = Instance.new("PathfindingModifier")
	pass.PassThrough = true
	pass.Parent = p
end

-- a slope rising toward -Z: from (z0, y0) up to (z1, y1)
local function slope(f: Instance, name: string, x0: number, x1: number, z0: number, y0: number, z1: number, y1: number): BasePart
	local p = Instance.new("WedgePart")
	p.Name, p.Anchored, p.CanTouch, p.CastShadow, p.Transparency = name, true, false, false, 1
	p.Material = Enum.Material.Concrete
	p.Size = Vector3.new(x1 - x0, y1 - y0, z0 - z1)
	p.CFrame = CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2) * CFrame.Angles(0, math.pi, 0)
	p.Parent = f
	return p
end

local function colliders(m: Model): number
	local f = Instance.new("Folder")
	f.Name = "Colliders"
	f.Parent = m
	-- the flight: one ramp a third of a riser under the step edges, flush with the morgue floor at the top
	slope(f, "Stair", -30, -18, 98.5, F, 56.5, -18)
	box(f, "StairTop", -30, -18, -19, -18, 55.9, 56.5)
	for _, s in { { "E", -18, -16.9 }, { "W", -31.1, -30 } } do
		slope(f, "Cheek" .. s[1], s[2], s[3], 102.5, F, 60.5, -18) -- the side wall up to its coping, solid to the floor
		local cap = box(f, "Cheek" .. s[1] .. "Cap", s[2], s[3], -2.5, 2.5, -22.2, 22.2) -- nobody on the coping
		cap.CFrame = CFrame.new((s[2] + s[3]) / 2, F + (98 - 82.5) * 2 / 3 + 5.9, 82.5) * CFrame.Angles(math.atan(2 / 3), 0, 0)
		playersOnly(cap)
		box(f, "Lining" .. s[1], s[2], s[3], -22.75, -19, 56, 98)
		local foot = box(f, "Foot" .. s[1], (s[2] + s[3]) / 2 - 1.25, (s[2] + s[3]) / 2 + 1.25, F, F + 5.65, 97.8, 101)
		playersOnly(box(f, "Foot" .. s[1] .. "Cap", foot.Position.X - 1.25, foot.Position.X + 1.25, F + 5.65, F + 14, 97.8, 101))
	end
	box(f, "LiningN", -31.1, -16.9, -22.75, -19, 98, 99.2)
	box(f, "BaysHigh", -18, -16, F, F + 13, 59.7, 75) -- fins and machines under the open side
	box(f, "BaysLow", -18, -16, F, F + 9, 75, 87.3)
	for _, z in { 73.5, 80, 86.5 } do
		box(f, "FinW", -32, -30, F, F + 9, z - 0.8, z + 0.8)
	end
	-- upstairs: the parapet round the opening
	for _, b in { { -18.4, -17.3, 63.7, 99 }, { -31, -17.3, 97.6, 98.7 } } do
		box(f, "Parapet", b[1], b[2], -18, -15.2, b[3], b[4])
		playersOnly(box(f, "ParapetCap", b[1], b[2], -15.2, -7, b[3], b[4]))
	end
	-- the walls: fins beside the gates, pipes, the fan
	for _, g in { { 1, { 64, 84, 104 } }, { -1, { 84, 104 } } } do
		for _, z in g[2] :: { number } do
			for _, e in { -6.45, 6.45 } do
				local a, b = g[1] * 37, g[1] * 39
				box(f, "Fin", math.min(a, b), math.max(a, b), F, -22, z + e - 1, z + e + 1)
			end
		end
	end
	for _, x in { -14.6, -4.2, 12.2, 22.4 } do
		box(f, "Fin", x - 1.05, x + 1.05, F, -22, 49, 51)
	end
	box(f, "Pipes", 37.6, 39, F, -24, 71.8, 76.2)
	box(f, "Fan", -2.2, 10.2, F + 5.8, F + 18.2, 49, 50.6)
	-- furniture: the boxes modelled with the kit
	for room, list in Kit.Boxes do
		for _, b in list do
			if b[1]:find("^Fall%u") then
				continue -- the two fallen beams lie turned: below
			end
			local p = box(f, room .. b[1], b[2], b[3], F, b[4], b[5], b[6])
			if b[4] < CAP - 1 then
				playersOnly(box(f, p.Name .. "Cap", b[2], b[3], b[4], CAP, b[5], b[6]))
			end
		end
	end
	for _, b in { { 28, 56.6, 5.2, 64 }, { 33.6, 57.6, 4.2, -18 } } do -- knee high: stepped over, so no cap
		local p = box(f, "FallenBeam", -b[3] / 2, b[3] / 2, F, F + 1.4, -0.65, 0.65)
		p.CFrame = CFrame.new(b[1], F + 0.7, b[2]) * CFrame.Angles(0, math.rad(b[4]), 0)
	end
	return #f:GetChildren()
end

-- ---------------------------------------------------------------- dirt
local function cards(m: Model): number
	local f = Instance.new("Folder")
	f.Name = "Stains"
	f.Parent = m
	for _, c in Kit.Cards do
		local pos, out, up = Vector3.new(c[2], c[3], c[4]), Vector3.new(c[5], c[6], c[7]), Vector3.new(c[8], c[9], c[10])
		local p = Instance.new("Part")
		p.Name, p.Size, p.Transparency = "Grime_" .. c[1], Vector3.new(c[11], c[12], 0.02), 1
		p.CFrame = CFrame.fromMatrix(pos, out:Cross(up) * -1, up) -- LookVector = out
		if p.CFrame.LookVector:Dot(out) < 0 then
			p.CFrame = CFrame.fromMatrix(pos, out:Cross(up), up)
		end
		ghost(p)
		-- the images are soft: one layer vanishes on dark concrete (Play 2026-12-17), so the floor and the dark wall runs are
		-- laid twice; the wide floor dirt has its own ragged image
		local floor = out.Y > 0.9
		local layers = if floor then 2 elseif c[1] == "lime" then 1 else 2
		local tint = if floor then TINT[c[1]]:Lerp(Color3.new(), 0.45) else TINT[c[1]]
		local image = if floor and c[11] > 10 then LookStains.FLOORS.trodden else LookStains.IMAGES[c[1]] or LookStains.IMAGES.damp
		for k = 1, layers do
			local d = Instance.new("Decal")
			d.Texture, d.Face, d.Color3 = "rbxassetid://" .. image, Enum.NormalId.Front, tint
			d.Transparency = if floor then 0 elseif k == 2 then 0.25 elseif c[1] == "lime" then math.max(0, c[13] - 0.15) else c[13]
			d.ZIndex = k
			d.Parent = p
		end
		p.Parent = f
	end
	return #f:GetChildren()
end

-- the old walls, pillars and gates go down with the new pieces; the clean colour sits in attribute Clean
local function age(structure: Instance): number
	local n = 0
	for _, p in structure.Blackwell:GetDescendants() do
		if not p:IsA("BasePart") or p.Transparency > 0.1 then
			continue
		end
		local owner = p.Parent :: Instance
		for _, pat in AGED do
			if owner.Name:find(pat) then
				local clean = p:GetAttribute("Clean") or p.Color
				p:SetAttribute("Clean", clean)
				local h, sat, v = (clean :: Color3):ToHSV()
				p.Color = Color3.fromHSV(h, sat * 0.84, v * (if p.Name:find("concrete_0_C[13]$") then 0.67 else 0.84)):Lerp(GRIME, 0.1) -- C1 / C3 = the floor
				if p.MaterialVariant == "" then
					p.MaterialVariant = VARIANT[p.Material.Name] or ""
				end
				n += 1
				break
			end
		end
	end
	return n
end

-- the door itself stays; only its clean chrome goes dull like every other piece of steel on the map
local function dullDoor(structure: Instance)
	local door = structure:FindFirstChild("VaultDoor", true)
	for _, p in door and door:GetDescendants() or {} do
		if p:IsA("BasePart") then
			local clean = p:GetAttribute("Clean") or p.Color
			p:SetAttribute("Clean", clean)
			local h, sat, v = (clean :: Color3):ToHSV()
			p.MaterialVariant = p.Material == Enum.Material.Concrete and "LK_Concrete" or sat > 0.4 and "LK_Brass" or "LK_Steel" -- the paint's chips repeat as a grid on one big disc
			p.Color = Color3.fromHSV(h, sat * 0.8, v * 0.74)
		end
	end
end

local function light(f: Instance, name: string, pos: Vector3, color: Color3, brightness: number, range: number, flicker: boolean?, dir: Vector3?, angle: number?)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Position, p.Transparency = name, Vector3.one * 0.4, pos, 1
	ghost(p)
	local l: any = Instance.new(dir and "SpotLight" or "PointLight")
	if dir then
		p.CFrame = CFrame.lookAt(pos, pos + dir)
		l.Face, l.Angle = Enum.NormalId.Front, angle
	end
	l.Color, l.Brightness, l.Range, l.Shadows = color, brightness, range, false
	l.Parent = p
	if flicker then
		p:AddTag("Flicker")
	end
	p.Parent = f
end

-- the old roof was lower: two of the four lamps hung half off the new girder. Four more like them where the hall was black
-- (review 2026-12-17: 83-96 % of the picture under 40 / 255 at the fall, the stair's open side and the west aisle)
local GIRDER = { y = -22.6125, z = 70 } -- a lamp's middle when its top touches the underside
local MORE = { Vector3.new(33, GIRDER.y, 70), Vector3.new(-13.6, GIRDER.y, 70), Vector3.new(-35, GIRDER.y, 70), Vector3.new(-24, -22.265, 101) }
local function lamps(level: Instance, structure: Instance, m: Model, lights: Instance)
	local one
	for _, d in structure.Blackwell.Fixtures:GetChildren() do
		if d.Name == "Bulkhead" and d:IsA("Model") then
			local at = d:GetBoundingBox().Position
			if at.Y < -21 and at.Y > -24 then
				one = d
				if math.abs(at.Z - 69.5) < 2 then
					d:PivotTo(d:GetPivot() + Vector3.new(0, GIRDER.y - at.Y, GIRDER.z - at.Z))
				end
			end
		end
	end
	for _, d in level.Lights:GetChildren() do
		if d.Name:find("^Light_bulk") and d:IsA("BasePart") and d.Position.Y < -22 and math.abs(d.Position.Z - 69.5) < 2 then
			d.Position = Vector3.new(d.Position.X, -23.45, GIRDER.z)
		end
	end
	for _, at in if one then MORE else {} do
		local c = one:Clone()
		c:PivotTo(c:GetPivot() + (at - c:GetBoundingBox().Position))
		c.Parent = m
		light(lights, "SubbLamp", at - Vector3.yAxis * 0.9, LAMP, 1, 28)
	end
end

-- the old slab has the same flat seven-sided patches baked in (top at F + .08) that BlackwellFloors took out elsewhere: their
-- corners poked through the new bays like scraps. The whole layer goes just under the floor's own face.
function BlackwellSubB.sinkPatches(level: Instance): boolean
	local p = level.Structure.Blackwell.Static:FindFirstChild("Shell_subb_concrete_0_C1", true)
	local top = p and p:IsA("BasePart") and p.Position.Y + p.Size.Y / 2
	if not top or math.abs(top - (F + 0.08)) > 0.02 then
		return false -- done already, or someone moved it
	end
	p.Position -= Vector3.yAxis * 0.09
	return true
end

function BlackwellSubB.apply(level: Instance): string
	local structure = level.Structure
	local old = structure:FindFirstChild("BlackwellSubB")
	if old then
		old:Destroy()
	end
	local folder = assert(ServerStorage:FindFirstChild("BlackwellDressKitF"), "assemble BlackwellDressKitF first")
	local gone = 0
	for name, pats in REMOVED do
		for _, d in structure.Blackwell[name]:GetChildren() do
			for _, pat in pats do
				if d.Name:find(pat) then
					d:Destroy()
					gone += 1
					break
				end
			end
		end
	end
	local decals = level:FindFirstChild("LookDecals")
	for _, d in decals and decals:GetChildren() or {} do -- the old wall stains would hang behind or through the new pieces
		if d:IsA("BasePart") and d.Position.Y < -18.6 and math.abs(d.Position.X) < 40 and d.Position.Z > 48 and d.Position.Z < 122 then
			d:Destroy()
			gone += 1
		end
	end
	local m = Instance.new("Model")
	m.Name = "BlackwellSubB"
	local n = 0
	for _, t in folder:GetChildren() do
		if not t:IsA("Model") then
			continue
		end
		local c = t:Clone()
		c:PivotTo(CFrame.identity)
		for _, p in c:GetDescendants() do
			if p:IsA("MeshPart") then
				ghost(p)
				if t.Name:find("SubbGlow") then
					p.Transparency, p.Reflectance, p.MaterialVariant = 0, 0, ""
					p.Color = p.Material == Enum.Material.Metal and AMBER or LEAK
					p.Material = Enum.Material.Neon
				else
					paint(p)
				end
				n += 1
			end
		end
		c.Parent = m
	end
	local solid = colliders(m)
	local dirt = cards(m)
	local lights = Instance.new("Folder")
	lights.Name = "Lights"
	lights.Parent = m
	light(lights, "SubbWarnL", Vector3.new(-17.8, F + 13.1, 114.6), AMBER, 1, 15)
	light(lights, "SubbWarnR", Vector3.new(17.8, F + 13.1, 114.6), AMBER, 1, 15, true)
	light(lights, "SubbLeak", Vector3.new(0, F + 2.2, 115.6), LEAK, 0.8, 15)
	-- the four bulkheads hang 23 over the floor with a 16 range: their pools are thrown down here
	for _, x in { 5, 21 } do
		for _, z in { 69, 101 } do
			light(lights, "SubbPool", Vector3.new(x, -23.5, z), LAMP, 1.8, 32, false, Vector3.new(0.01, -1, 0), 110)
		end
	end
	light(lights, "SubbPool", Vector3.new(-24, -23.5, 101), LAMP, 1.6, 30, false, Vector3.new(0.01, -1, 0), 100)
	light(lights, "SubbStairWash", Vector3.new(-24, -14, 60), Color3.fromRGB(150, 178, 205), 2.4, 48, false, Vector3.new(0, -0.72, 1), 75) -- the morgue's cold light down the flight
	light(lights, "SubbBoard", Vector3.new(-31, F + 9.5, 116), AMBER, 0.55, 11)
	lamps(level, structure, m, lights)
	m.Parent = structure
	local aged = age(structure)
	dullDoor(structure)
	BlackwellSubB.sinkPatches(level)
	return ("%d meshes, %d colliders, %d stains, %d aged, %d old pieces out"):format(n, solid, dirt, aged, gone)
end

return BlackwellSubB
