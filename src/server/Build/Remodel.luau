-- Edit-time: the remodel kit (maps/LastStop/remodel_export.py -> one uploaded model) put into the built level.
--   Remodel.assemble(imported)  groups the parts into ServerStorage.RemodelKit models (materials, colours, pivots)
--   Remodel.apply(level)        swaps doors, debris, fences, the back bar, sign letters; takes out what the user wants gone;
--                               puts the mystery box meshes in ReplicatedStorage.MysteryBoxMesh. Safe to run again.
-- BuildLevel2.build() calls apply() when the kit is there.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Kit = require(script.Parent.RemodelKit)

local DEBRIS_SCALE = 1.22
local LETTERS = {
	Sign_aisle0w = "Letters_aisle0", Sign_aisle0e = "Letters_aisle0", Sign_aisle1w = "Letters_aisle1", Sign_aisle1e = "Letters_aisle1",
	Sign_hut = "Letters_hut", Sign_lightbox = "Letters_lightbox", ["Sign_gas-1"] = "Letters_gas", Sign_gas1 = "Letters_gas",
}

-- the map is dark: what read well in the render went black or lost its contrast in Studio
local LETTER_FACE, LETTER_SIDE = Color3.fromRGB(158, 34, 30), Color3.fromRGB(92, 18, 18)
local function tint(name: string, c: Color3, material: string): Color3
	if name:match("^DoorPanelB") and material == "Metal" then
		return Color3.new(math.min(c.R * 1.45, 1), math.min(c.G * 1.45, 1), math.min(c.B * 1.4, 1))
	elseif name:match("^DoorPanelB") and c.R > 0.4 and c.G < 0.2 then
		return Color3.fromRGB(176, 40, 36)
	elseif name == "CarB_cruiser_l1_Glow_neon" then
		return Color3.fromRGB(60, 96, 255)
	elseif (name:match("^CarB_") or name:match("^LiftB")) and material == "Rubber" then
		return Color3.fromRGB(44, 43, 42)
	elseif name:match("^Booth_b") and material == "Rubber" or name:match("^DinerCounter_b") and material == "Rubber" then
		return Color3.fromRGB(46, 44, 42)
	elseif name:match("^PumpOne") and material == "Neon" then -- the palette glow burns out to white at this size
		return Color3.fromRGB(58, 98, 80)
	elseif name:match("^PumpOne") and (material == "Concrete" or material == "Metal") then
		local v = (c.R + c.G + c.B) / 3
		v *= material == "Metal" and 1.2 or 0.9
		return Color3.new(v, v, v)
	elseif name:match("^MysteryBox") and material == "Metal" then -- gunmetal, not the palette's green-grey
		local v = (c.R + c.G + c.B) / 3
		return Color3.new(v * 0.94, v * 0.96, v * 1.02)
	elseif name:match("^MysteryBox") and material == "Plastic" and c.G > 0.3 then -- old brass, not bollard yellow
		local v = c.R / 0.78
		return Color3.fromRGB(168 * v, 130 * v, 66 * v)
	elseif name:match("^BossBloat") and material == "SmoothPlastic" and c.R > 0.25 and c.G > 0.25 and c.B < c.G then -- sallow, sickly skin
		local v = (c.R + c.G + c.B) / 3
		return Color3.new(math.min(1, v * 1.08), math.min(1, v * 1.1), v * 0.82)
	elseif name:match("^BossBoulder") and material == "Slate" then -- cold grey stone, not brown
		local v = (c.R + c.G + c.B) / 3
		return Color3.new(v * 0.96, v * 0.97, v)
	elseif name:match("^BossAbom") and material == "SmoothPlastic" and c.R > c.G * 2 then -- raw, dark meat (not toy red)
		local v = c.R
		return Color3.new(v * 0.78, v * 0.3, v * 0.3)
	elseif name:match("^BossBoulder") and material == "SmoothPlastic" and c.R > c.G * 2 then -- dark meat between the stones
		local v = c.R
		return Color3.new(v * 0.85, v * 0.36, v * 0.34)
	elseif name:match("^BackGround") and material == "Grass" then -- the same dark grass as the hills behind
		local v = math.max(c.R, c.G, c.B)
		return Color3.new(v * 0.86, v * 1.14, v * 0.52)
	elseif name:match("^TerracePlanters") and material == "SmoothPlastic" then -- leaves, not the palette teal
		local v = math.max(c.R, c.G, c.B)
		return Color3.new(v * 0.52, v * 0.8, v * 0.34)
	elseif name:match("^TerraceWall") and material == "CeramicTiles" then -- pool tile
		local v = (c.R + c.G + c.B) / 3
		return Color3.new(v * 0.38, v * 0.86, v * 0.86)
	elseif name:match("^TerraceWall") and material == "Concrete" then -- where the mural flaked off: the wall itself
		return Color3.fromRGB(104, 78, 76)
	elseif name:match("^TerraceFloor") and material == "Plastic" and c.G > c.R + 0.1 then -- the painted court
		return Color3.fromRGB(34, 86, 84)
	elseif name:match("^Debris_") and material == "Rubber" then
		return Color3.fromRGB(82, 80, 77)
	elseif name:match("^Debris_") and material == "WoodPlanks" then
		return Color3.fromRGB(122, 98, 72)
	elseif name:match("^LootCooler%d_C") and material == "Metal" and math.abs(c.R * 255 - 88) < 8 and math.abs(c.G * 255 - 110) < 8 then
		return Color3.fromRGB(110, 110, 132) -- the inside panels: the cabinet's grey, not a green cast (split apart at 17 groups)
	elseif name:match("^LootCooler4_C") and material == "Plastic" and math.abs(c.R * 255 - 44) < 8 and math.abs(c.G * 255 - 88) < 8 and math.abs(c.B * 255 - 88) < 8 then
		-- its header (the teal group, whatever number the export gives it), the same blue as the small cooler's
		return Color3.fromRGB(44, 88, 132)
	elseif name:match("^Letters_aisle") then -- on cream / tan boards
		return name:match("_C0$") and LETTER_FACE or LETTER_SIDE
	end
	return c
end
-- doors whose plain side met the player: the wheel faces where you come from (the prompt side; the shop for ShopBack)
local FACE_AWAY = { Door_ShopBack = true }

local Remodel = {}

local function style(p: MeshPart, info)
	p.Anchored, p.CanTouch, p.CanCollide, p.CanQuery = true, false, false, false
	if info[1] == "CarPaint" then
		p:SetAttribute("Paint", true)
	end
	p.Material = info[1] == "CarPaint" and Enum.Material.SmoothPlastic or Enum.Material[info[1]]
	p.Color = tint(p.Name, Color3.fromRGB(info[2], info[3], info[4]), info[1])
	if p.Material == Enum.Material.Glass then
		p.Material, p.Color, p.Reflectance, p.Transparency = Enum.Material.SmoothPlastic, Color3.fromRGB(70, 96, 92), 0.2, 0.3
		if p.Name:match("^Loot") then
			p.Color, p.Reflectance, p.Transparency = Color3.fromRGB(150, 186, 190), 0.05, 0.55
		end
	end
	if p.Name == "Letters_hut_C0" then
		p.Color = Color3.fromRGB(110, 78, 24)
	elseif p.Name == "Letters_hut_C1" then -- lit faces: the hut wall is dark at night
		p.Material, p.Color = Enum.Material.Neon, Color3.fromRGB(196, 146, 58)
	end
	p.CastShadow = p.Material ~= Enum.Material.Neon and p.Size.Magnitude > 1.5
end

-- The importer may turn / move / rescale the whole thing: the kit knows where every part's centre belongs.
-- kit / folderName: another generated kit (Build/BunkerKit -> ServerStorage.BunkerKit); default the remodel kit.
function Remodel.assemble(imported: Instance, kit, folderName: string?): string
	kit, folderName = kit or Kit, folderName or "RemodelKit"
	local found, at, want = {}, Vector3.zero, Vector3.zero
	for _, p in imported:GetDescendants() do
		local info = p:IsA("MeshPart") and kit.Parts[p.Name]
		if info then
			table.insert(found, { p = p, info = info, to = Vector3.new(info[5], info[6], info[7]) })
		end
	end
	assert(#found > 0, "no remodel parts in " .. imported:GetFullName())
	for _, f in found do
		at += f.p.Position
		want += f.to
	end
	at /= #found
	want /= #found
	local best, bestErr, bestScale = nil, math.huge, 1
	local a, b = 0, 0
	for _, f in found do
		a += (f.p.Position - at).Magnitude
		b += (f.to - want).Magnitude
	end
	bestScale = b / a
	for k = 0, 3 do
		local rot = CFrame.Angles(0, k * math.pi / 2, 0)
		local err = 0
		for _, f in found do
			err += (rot * ((f.p.Position - at) * bestScale) - (f.to - want)).Magnitude
		end
		if err < bestErr then
			best, bestErr = rot, err
		end
	end
	assert(bestErr / #found < 0.002, "remodel parts don't line up (an older upload?), mean error " .. bestErr / #found)
	local folder = ServerStorage:FindFirstChild(folderName)
	if folder then
		folder:Destroy()
	end
	folder = Instance.new("Folder")
	folder.Name = folderName
	folder.Parent = ServerStorage
	for _, f in found do
		local name = f.p.Name:gsub("_C%d+$", ""):gsub("_Glow_%a+$", "")
		local m = folder:FindFirstChild(name)
		if not m then
			m = Instance.new("Model")
			m.Name = name
			m.Parent = folder
		end
		local p = f.p:Clone()
		p:ClearAllChildren()
		p.Size *= bestScale
		p.CFrame = CFrame.new(f.to) * best * f.p.CFrame.Rotation
		style(p, f.info)
		p.Parent = m
	end
	for _, m in folder:GetChildren() do
		m.WorldPivot = CFrame.new()
		if m.Name:match("^Chainlink") then
			for _, p in m:GetChildren() do
				pcall(function()
					p.DoubleSided = true -- the wires are one-sided ribbons
				end)
			end
		end
	end
	return ("%d parts, %d models, scale %.4f, yaw %d, mean error %.4f"):format(#found, #folder:GetChildren(), bestScale,
		math.round(math.deg(select(2, best:ToOrientation()))), bestErr / #found)
end

local function yawOnly(cf: CFrame): CFrame
	local look = cf.LookVector * Vector3.new(1, 0, 1)
	return CFrame.lookAt(cf.Position, cf.Position + look)
end

local function firstPart(m: Instance): BasePart?
	return m:FindFirstChildWhichIsA("BasePart", true)
end

-- `name` from the kit at cf, taking the collision settings of the model it replaces
local function swap(folder: Instance, old: Model, name: string, cf: CFrame, scale: number?): Model?
	local tpl = folder:FindFirstChild(name)
	if not tpl then
		warn("[Remodel] kit is missing " .. name)
		return nil
	end
	local new = tpl:Clone()
	if scale then
		new:ScaleTo(scale)
	end
	new:PivotTo(cf)
	local ref = firstPart(old)
	for _, p in new:GetChildren() do
		if ref and p.Material ~= Enum.Material.Neon then
			p.CanCollide, p.CanQuery, p.CollisionGroup = ref.CanCollide, ref.CanQuery, ref.CollisionGroup
			if CollectionService:HasTag(ref, "BulletPass") then
				CollectionService:AddTag(p, "BulletPass")
			end
		end
	end
	new:SetAttribute("Remodel", true)
	for k, v in old:GetAttributes() do
		new:SetAttribute(k, v)
	end
	new.Parent = old.Parent
	old:Destroy()
	return new
end

local function doors(folder, level)
	for _, target in level.Structure:GetChildren() do
		for _, leaf in target:GetChildren() do
			local side = leaf:IsA("Model") and (leaf.Name:match("^DoorPanel_metal_([LR])$") or leaf.Name:match("^DoorPanelB_([LR])$"))
			if side and target.Name:match("^Door_") then
				local cf, buy = leaf:GetPivot(), level.Buyables:FindFirstChild("Buy_" .. target.Name)
				local to = buy and (buy.Position - target.Seal.Position) * (FACE_AWAY[target.Name] and -1 or 1)
				if to and cf.LookVector:Dot(to) < 0 then -- same hinge, same free edge, turned round
					cf *= CFrame.Angles(0, math.pi, 0)
					side = side == "L" and "R" or "L"
				end
				swap(folder, leaf, "DoorPanelB_" .. side, cf)
			end
		end
	end
end

local function debris(folder, level)
	for _, target in level.Structure:GetChildren() do
		local n = target.Name:match("^Debris_")
		local seal = n and target:FindFirstChild("Seal")
		local buy = level.Buyables:FindFirstChild("Buy_" .. target.Name)
		for _, old in target:GetChildren() do
			local seed = old:IsA("Model") and old.Name:match("^Debris_[sb](%d)$")
			if seed and seal and buy then
				-- standing in the opening, its front to the side the buyer stands on
				local floor = seal.Position - Vector3.new(0, seal.Size.Y / 2, 0)
				local to = (buy.Position - seal.Position) * Vector3.new(1, 0, 1)
				local new = swap(folder, old, "Debris_b" .. seed, CFrame.lookAt(floor, floor + to), DEBRIS_SCALE)
				if new then
					for _, p in new:GetChildren() do
						p.CanCollide = false -- the Seal is the wall
					end
				end
			end
		end
	end
end

local function fences(folder, level)
	local n = 0
	for _, old in level.Structure.LastStop:GetDescendants() do
		if old:IsA("Model") and old.Name:match("^Chainlink") and not old:GetAttribute("Remodel") then
			local name = old.Name:gsub("_v%d+$", "")
			if folder:FindFirstChild(name) then
				-- the old collision stays (an invisible box), the new mesh is looks only
				local cf, size = old:GetBoundingBox()
				local ref = firstPart(old)
				local box = Instance.new("Part")
				box.Name = "FenceBox"
				box.Anchored, box.CanTouch, box.Transparency, box.CastShadow = true, false, 1, false
				box.Size, box.CFrame = size, cf
				box.CanCollide, box.CanQuery, box.CollisionGroup = ref.CanCollide, ref.CanQuery, ref.CollisionGroup
				if CollectionService:HasTag(ref, "BulletPass") then
					CollectionService:AddTag(box, "BulletPass")
				end
				local new = swap(folder, old, name, old:GetPivot())
				if new then
					for _, p in new:GetChildren() do
						p.CanCollide, p.CanQuery, p.CastShadow = false, false, true
					end
					box.Parent = new
					n += 1
				end
			end
		end
	end
	return n
end

local function capPart(name, cf, size, parent)
	local w = Instance.new("Part")
	w.Name = name
	w.Anchored, w.CanCollide, w.CanQuery, w.CanTouch, w.Transparency, w.CastShadow = true, true, false, false, 1, false
	w.Size, w.CFrame = size, cf
	w.CollisionGroup = "PlayerWall"
	local modifier = Instance.new("PathfindingModifier")
	modifier.PassThrough = true
	modifier.Parent = w
	w.Parent = parent
	return w
end

local function backbar(folder, level)
	for _, old in level.Structure.LastStop:GetDescendants() do
		if old:IsA("Model") and old.Name:match("^Backbar_[sb]") then
			local cf = old:GetPivot()
			local new = swap(folder, old, "Backbar_b", cf)
			if new then
				for _, p in new:GetChildren() do
					p.CanCollide, p.CanQuery = false, false
				end
				for _, b in { { Vector3.new(20, 3.3, 2.3), Vector3.new(0, 1.65, -1.15) }, { Vector3.new(4.2, 3, 2.2), Vector3.new(-7.5, 4.8, -1.15) } } do
					local box = Instance.new("Part")
					box.Name = "BarBox"
					box.Anchored, box.CanTouch, box.Transparency, box.CastShadow, box.CanCollide = true, false, 1, false, true -- never read off the old bar: a second run read its own looks-only mesh and left players walking through
					box.Size, box.CFrame = b[1], cf * CFrame.new(b[2])
					box.Parent = new
				end
				capPart("BarCap", cf * CFrame.new(0, 6.15, -1.15), Vector3.new(20, 5.7, 2.3), new) -- nobody perches on the worktop
			end
		end
	end
end

local function letters(folder, level)
	local old = level.Structure:FindFirstChild("Letters")
	if old then
		old:Destroy()
	end
	local group = Instance.new("Folder")
	group.Name = "Letters"
	group.Parent = level.Structure
	for sign, name in LETTERS do
		local sheet = level.Decals:FindFirstChild(sign)
		local tpl = folder:FindFirstChild(name)
		if sheet and tpl then
			local m = tpl:Clone()
			m:PivotTo(sheet.CFrame)
			m.Parent = group
			local gui = sheet:FindFirstChildOfClass("SurfaceGui")
			if gui then
				gui:Destroy()
			end
		end
	end
end

local function box(folder)
	local body, lid = folder:FindFirstChild("MysteryBoxBody"), folder:FindFirstChild("MysteryBoxLid")
	if not (body and lid) then
		return
	end
	local old = ReplicatedStorage:FindFirstChild("MysteryBoxMesh")
	if old then
		old:Destroy()
	end
	local m = Instance.new("Folder")
	m.Name = "MysteryBoxMesh"
	for name, tpl in { Crate = body, Lid = lid } do
		local c = tpl:Clone()
		c.Name = name
		c.Parent = m
	end
	m.Parent = ReplicatedStorage
	local empty = folder:FindFirstChild("BoxEmpty") -- the spots the box is not at
	if empty then
		local was = ReplicatedStorage:FindFirstChild("BoxEmptyMesh")
		if was then
			was:Destroy()
		end
		local c = empty:Clone()
		c.Name = "BoxEmptyMesh"
		c.Parent = ReplicatedStorage
	end
	-- bosses 2-4 (maps/LastStop/ls_bosses): pieces in root space, grouped per kind; Zombie/Boss dresses the rig with them
	local kinds = {}
	for _, m in folder:GetChildren() do
		local kind = m.Name:match("^Boss(%a+)_%a+$")
		if kind and m:IsA("Model") then
			kinds[kind] = kinds[kind] or {}
			table.insert(kinds[kind], m)
		end
	end
	if next(kinds) then
		local was = ReplicatedStorage:FindFirstChild("BossMeshes")
		if was then
			was:Destroy()
		end
		local root = Instance.new("Folder")
		root.Name = "BossMeshes"
		for kind, list in kinds do
			local f = Instance.new("Folder")
			f.Name = kind
			for _, m in list do
				local c = m:Clone()
				for _, p in c:GetDescendants() do
					if p:IsA("BasePart") then
						p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
					end
				end
				c.Parent = f
			end
			f.Parent = root
		end
		root.Parent = ReplicatedStorage
	end
	-- the crows that burst off the crate when it moves (World/BoxLift): body + two wings, flapped on the client
	if folder:FindFirstChild("CrowFly") then
		local was = ReplicatedStorage:FindFirstChild("CrowMesh")
		if was then
			was:Destroy()
		end
		local f = Instance.new("Folder")
		f.Name = "CrowMesh"
		for _, n in { "CrowFly", "CrowWingL", "CrowWingR" } do
			local c = folder[n]:Clone()
			for _, p in c:GetDescendants() do
				if p:IsA("BasePart") then
					p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
				end
			end
			c.Parent = f
		end
		f.Parent = ReplicatedStorage
	end
end

-- invisible solid: what bodies and bullets meet (the meshes are looks only)
local function solid(parent, name, cf, size, material)
	local box = Instance.new("Part")
	box.Name = name
	box.Anchored, box.CanTouch, box.Transparency, box.CastShadow = true, false, 1, false
	box.Size, box.CFrame = size, cf
	box.Material = material or Enum.Material.Metal
	box.Parent = parent
end

local PAINT = {
	teal = Color3.fromRGB(48, 96, 94), red = Color3.fromRGB(122, 40, 38), cream = Color3.fromRGB(172, 158, 128),
	blue = Color3.fromRGB(50, 80, 116), yellow = Color3.fromRGB(168, 132, 56), black = Color3.fromRGB(34, 36, 40),
}
local BURNT, RUST = Color3.fromRGB(34, 30, 28), Color3.fromRGB(62, 44, 34)

-- wreck 0 = whole, 1 = flat tyres + dirty, 2 = burnt out (no glass)
local function carLook(new: Model, colour: string, wreck: number)
	for _, p in new:GetChildren() do
		p.CanCollide, p.CanQuery, p.CollisionGroup = false, false, "Default"
		if p:GetAttribute("Paint") then
			p.Color = PAINT[colour] or PAINT.teal
			if wreck == 1 then
				p.Color = p.Color:Lerp(Color3.fromRGB(88, 80, 66), 0.3)
			elseif wreck == 2 then
				p.Color, p.Material = BURNT, Enum.Material.CorrodedMetal
			end
		elseif wreck == 2 then
			if p.Transparency > 0 then
				p.Transparency, p.CastShadow = 1, false
			else
				p.Color = p.Color:Lerp(p.Color.R > 0.4 and RUST or BURNT, 0.75)
			end
		end
	end
end

local function cars(folder, level)
	local n = 0
	for _, old in level.Structure.LastStop:GetDescendants() do
		if old:IsA("Model") and not old:GetAttribute("Remodel") then
			local kind, colour, wreck = old.Name:match("^Car_(%a+)_(%a+)_%d+_w(%d)")
			local name, cf = nil, old:GetPivot()
			wreck = tonumber(wreck) or 0
			if kind then
				local far = old.Parent.Name == "Street" or old.Parent.Name == "Roadside" or old.Parent.Name == "DriveIn" and cf.Position.Z > 80
				local lod = old.Parent.Name == "Forecourt" and 0 or far and 2 or 1
				name = ("CarB_%s_l%d"):format(kind, lod)
				if lod == 0 and not folder:FindFirstChild(name) then
					name = ("CarB_%s_l1"):format(kind)
				end
			elseif old.Name == "Cruiser_s1" then
				name, kind, colour, wreck = "CarB_cruiser_l1", "sedan", "black", 1
			end
			if name then
				-- a wreck sits low and leans on its flat tyre
				local lean = wreck > 0 and CFrame.new(0, -0.16, 0) * CFrame.Angles(0, 0, math.rad(n % 2 == 0 and 1.6 or -1.6)) or CFrame.identity
				local new = swap(folder, old, name, cf * lean)
				if new then
					carLook(new, colour, wreck)
					local long = kind == "pickup" and 18 or 16.8
					solid(new, "CarBox", cf * CFrame.new(0, 1.55, 0), Vector3.new(6.4, 3.1, long))
					if kind == "wagon" then
						solid(new, "CarBox", cf * CFrame.new(0, 3.8, 2.2), Vector3.new(5, 1.8, 10))
					elseif kind == "pickup" then
						solid(new, "CarBox", cf * CFrame.new(0, 4, -1.4), Vector3.new(5, 2, 4.6))
						solid(new, "CarBox", cf * CFrame.new(0, 3.4, 5), Vector3.new(6, 1.2, 8))
					else
						solid(new, "CarBox", cf * CFrame.new(0, 3.8, 0.9), Vector3.new(5, 1.7, 7))
					end
					n += 1
				end
			elseif old.Name == "Lift_car" then
				local new = swap(folder, old, "LiftB", cf)
				if new then
					carLook(new, "teal", 0)
					solid(new, "LiftBox", cf * CFrame.new(0, 6.2, 0), Vector3.new(6.4, 3.4, 16.8))
					solid(new, "LiftBox", cf * CFrame.new(0, 8.6, 0.9), Vector3.new(5, 1.7, 7))
					for _, x in { -5.6, 5.6 } do
						solid(new, "LiftBox", cf * CFrame.new(x, 6.2, 0), Vector3.new(1.8, 12.4, 2))
					end
					solid(new, "LiftBox", cf * CFrame.new(6.55, 3.6, 0.4), Vector3.new(1, 2.6, 1.1))
				end
			end
		end
	end
	-- a car left with its lights on: the lit lens (Level1.FX) sits on the new lamps
	for _, lens in level.FX:GetChildren() do
		if lens.Name:match("^Headlight_") then
			for _, m in level.Structure.LastStop:GetDescendants() do
				local sedan = m:IsA("Model") and (m.Name:match("^CarB_sedan") or m.Name == "CarB_cruiser_l1")
				local at = sedan and m:GetPivot():PointToObjectSpace(lens.Position)
				if at and at.Magnitude < 10 then
					lens.Size = Vector3.new(0.64, 0.4, 0.06)
					lens.CFrame = m:GetPivot() * CFrame.new(math.sign(at.X) * 2.2, 1.88, -8.36)
				end
			end
		end
	end
	return n
end

-- one pump per canopy pillar (user 2026-11-25), on its outer side: the middle of the forecourt stays open
local PUMPS = { { -7, -16, 180 }, { -7, -26, 180 }, { 13, -16, 0 }, { 13, -26, 0 } }
local function pumps(folder, level)
	local tpl, yard = folder:FindFirstChild("PumpOne"), level.Structure.LastStop.Forecourt
	if not tpl or yard:FindFirstChild("PumpOne") then
		return
	end
	for _, m in yard:GetChildren() do
		if m.Name:match("^PumpStation") or m.Name == "ColumnBox" then
			m:Destroy()
		end
	end
	for _, at in PUMPS do
		local cf = CFrame.new(at[1], 0, at[2]) * CFrame.Angles(0, math.rad(at[3]), 0)
		local m = tpl:Clone()
		m:PivotTo(cf)
		for _, b in {
			{ Vector3.new(2.5, 0.25, 0), Vector3.new(9.4, 0.5, 3.4) }, -- the kerb: a step up
			{ Vector3.new(4, 4.2, 0), Vector3.new(3.9, 7.8, 2.4) }, { Vector3.new(0, 8, 0), Vector3.new(1.7, 16, 1.7) }, -- pump, canopy column
			{ Vector3.new(-1.55, 1.9, 0), Vector3.new(1.3, 2.8, 1.3) }, { Vector3.new(6.55, 2.2, 0), Vector3.new(0.7, 3.5, 0.7) },
		} do
			solid(m, "PumpBox", cf * CFrame.new(b[1]), b[2])
		end
		m.Parent = yard
	end
end

-- pieces the user wants out: name pattern, about where (nil = all of them)
local GONE = {
	{ "^Gondola2W_s6$", Vector3.new(-24.4, 0, 33.5) }, { "^Shipper_s1$", Vector3.new(-13, 0, 19.5) },
	{ "^WheelieBin_" }, { "^Picnic_s1$", Vector3.new(83, 0, 70) },
	{ "^Cone_s%d+$" }, { "^Tape%d+$" }, { "^LifeChair$" }, -- user 2026-11-25: cones + barrier tape, lifeguard chair
}
local function gone(level)
	for _, m in level.Structure.LastStop:GetDescendants() do
		if m:IsA("Model") then
			for _, g in GONE do
				if m.Name:match(g[1]) and (not g[2] or (m:GetPivot().Position - g[2]).Magnitude < 4) then
					m:Destroy()
					break
				end
			end
		elseif m:IsA("BasePart") and m.Name:match("^Sawhorse_s%d_Glow") then -- the amber beacons on the barricades
			m:Destroy()
		elseif m:IsA("BasePart") and m.Name:match("^Sawhorse_s%d_C0$") then -- their black cups share a mesh with the feet: plain feet instead
			local pivot = m.Parent:GetPivot()
			for _, x in { -2.6, 2.6 } do
				for _, z in { -1.1, 1.1 } do
					local foot = Instance.new("Part")
					foot.Name = "Foot"
					foot.Anchored, foot.CanCollide, foot.CanQuery, foot.CanTouch = true, false, false, false
					foot.Size, foot.CFrame = Vector3.new(0.4, 0.12, 0.5), pivot * CFrame.new(x, 0.06, z)
					foot.Color, foot.Material = m.Color, Enum.Material.SmoothPlastic
					foot.Parent = m.Parent
				end
			end
			m:Destroy()
		end
	end
	local old = level.Structure:FindFirstChild("Cracks") -- floor holes + torn ceilings: zombies do not come through them any more
	if old then
		old:Destroy()
	end
end

-- The lot between the car wash, the diner and the pool is one open space with the pool (user 2026-11-25): its fence, the
-- zombie window in it and the short-lived buy door are out. What stands there: terrace().
local LOT = Vector3.new(84, 0, 34)
local function invisible(parent, name, size, pos)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanTouch, p.CanQuery, p.CanCollide, p.Transparency, p.CastShadow = true, false, false, false, 1, false
	p.Size, p.Position = size, pos
	p.Parent = parent
	return p
end
local function lot(level)
	if level.Structure:FindFirstChild("Zone6_Lot") then
		return
	end
	for _, path in { { level.Structure, "Door_Courtyard" }, { level.Structure, "Zone8_Courtyard" }, { level.Buyables, "Buy_Door_Courtyard" }, { level.Windows, "Window_6_3" },
		{ level.PlayerWalls, "Edge_GateTop" }, { level.PlayerWalls, "Edge_CourtW2" }, { level.Lights, "CourtGateLamp1" }, { level.Lights, "CourtGateLamp2" } } do
		local x = path[1]:FindFirstChild(path[2])
		if x then
			x:Destroy()
		end
	end
	for _, s in level.Spawns:GetChildren() do
		if s:GetAttribute("Window") == "Window_6_3" then
			s:Destroy()
		end
	end
	for _, m in level.Structure.LastStop:GetDescendants() do
		local n = m:IsA("Model") and m.Name
		if n then
			local at = m:GetPivot().Position
			if n == "CourtGate" or n == "DoorFrame8_Courtyard" or (n:match("^Barrier_s10") or n == "BarrierBrace" or n:match("^Shards")) and (at - LOT).Magnitude < 6
				or n:match("^Chainlink") and math.abs(at.X - LOT.X) < 0.5 and at.Z > 0 and at.Z < 46 then
				m:Destroy()
			end
		end
	end
	for _, c in level.Structure.Colliders:GetChildren() do
		if math.abs(c.Position.X - LOT.X) < 0.6 and c.Position.Z > 0 and c.Position.Z < 46 then
			c:Destroy()
		end
	end
	-- players: the old line keeps only its stretch beside the stairs' back, the lot's own edges close the rest
	local edge = level.PlayerWalls:FindFirstChild("Edge_CourtW1") or level.PlayerWalls:FindFirstChild("Edge_CourtW")
	if edge then
		local z0 = edge.Position.Z - edge.Size.Z / 2
		edge.Name = "Edge_CourtW"
		edge.Size = Vector3.new(edge.Size.X, edge.Size.Y, -2.4 - z0)
		edge.Position = Vector3.new(edge.Position.X, edge.Position.Y, (z0 - 2.4) / 2)
		for i, e in { { Vector3.new(13.5, 24, 0.6), Vector3.new(54.2, 12, 49.4) }, { Vector3.new(36.5, 24, 0.6), Vector3.new(65.7, 12, -2.4) } } do
			if not level.PlayerWalls:FindFirstChild("Edge_Lot" .. i) then
				local p = edge:Clone()
				p.Name, p.Size, p.Position = "Edge_Lot" .. i, e[1], e[2]
				p.Parent = level.PlayerWalls
			end
		end
	end
	local zone = Instance.new("Model") -- the same zone as the pool: open when the pool is (Look only reads the box)
	zone.Name = "Zone6_Lot"
	invisible(zone, "Bounds", Vector3.new(36.4, 14, 53), Vector3.new(65.8, 7, 23.5))
	zone:SetAttribute("Zone", 6)
	zone:SetAttribute("Open", false)
	zone.Parent = level.Structure
end

-- The pool terrace (maps/LastStop/ls_props10): modelled in place, so every piece shares one pivot. Looks and solids apart.
local TERRACE_AT = CFrame.new(66, 0, 24)
local TERRACE_PIECES = { "TerraceFloor", "TerraceDeck", "StringLights", "TerraceWall", "TerracePlanters", "SunBeds" }
local TERRACE_LOOSE = { { "DeckTable", 54, 0.32, 17, 20 }, { "DeckTable", 54.4, 0.32, 28.6, 160 } }
local TERRACE_SOLIDS = { -- centre, size, yaw
	TerraceDeck = {
		{ Vector3.new(54.1, 0.16, 23), Vector3.new(11.9, 0.32, 26.1) },
		{ Vector3.new(59.5, 5.6, 10.5), Vector3.new(1.2, 10.8, 1.2) }, { Vector3.new(59.5, 5.6, 35.5), Vector3.new(1.2, 10.8, 1.2) },
	},
	TerracePlanters = {
		{ Vector3.new(68.85, 0.8, -0.9), Vector3.new(8.9, 1.6, 2.3) }, { Vector3.new(79.4, 0.8, -0.9), Vector3.new(8.6, 1.6, 2.3) },
		{ Vector3.new(55.7, 0.8, 48), Vector3.new(9.6, 1.6, 2.3) }, { Vector3.new(78.3, 0.8, 48), Vector3.new(10.8, 1.6, 2.3) },
	},
	SunBeds = {
		{ Vector3.new(80.4, 0.6, 12.4), Vector3.new(5, 1.2, 1.9) }, { Vector3.new(80.4, 0.6, 16), Vector3.new(5, 1.2, 1.9) },
		{ Vector3.new(80.4, 0.6, 24.6), Vector3.new(5, 1.2, 1.9) }, { Vector3.new(80.4, 0.6, 28.4), Vector3.new(5, 1.2, 1.9) },
	},
	TerraceWall = { { Vector3.new(48.3, 3.7, 48.4), Vector3.new(1.5, 7.4, 0.6) } },
}
local TERRACE_LIGHTS = { Vector3.new(54, 8.4, 15), Vector3.new(54, 8.4, 31), Vector3.new(58, 8.6, 23) } -- under the hanging bulbs
local function terrace(folder, level)
	local pool = level.Structure.LastStop.Pool
	if not folder:FindFirstChild("TerraceFloor") or pool:FindFirstChild("TerraceFloor") then
		return
	end
	for _, m in pool:GetChildren() do
		local at = m:GetPivot().Position
		if m.Name:match("^Patio") or m.Name == "WallPackLamp" or m.Name:match("^Lounger") and at.X < 110 and at.Z > -12 or m.Name == "Lounger_s2" then
			m:Destroy()
		end
	end
	for _, l in level.Lights:GetChildren() do
		if l.Name:match("^LotLamp") then
			l:Destroy()
		end
	end
	local function place(name, cf)
		local m = folder[name]:Clone()
		m:PivotTo(cf)
		for _, p in m:GetChildren() do
			p.CanCollide, p.CanQuery = false, false
			if name == "TerraceFloor" or name == "TerraceWall" or name == "StringLights" then
				p.CastShadow = false
			end
		end
		for _, b in TERRACE_SOLIDS[name] or {} do
			solid(m, "TerraceBox", CFrame.new(b[1]) * CFrame.Angles(0, math.rad(b[3] or 0), 0), b[2], Enum.Material.WoodPlanks)
		end
		m.Parent = pool
		return m
	end
	for _, name in TERRACE_PIECES do
		place(name, TERRACE_AT)
	end
	for _, l in TERRACE_LOOSE do
		local cf = CFrame.new(l[2], l[3], l[4]) * CFrame.Angles(0, math.rad(l[5]), 0)
		local m = place(l[1], cf)
		solid(m, "TerraceBox", cf * CFrame.new(0, l[1] == "LifeChair" and 2.8 or 1.4, 0), l[1] == "LifeChair" and Vector3.new(2.6, 5.6, 3) or Vector3.new(2.4, 2.8, 2.4), Enum.Material.WoodPlanks)
	end
	for i, at in TERRACE_LIGHTS do
		local holder = invisible(level.Lights, "TerraceLight" .. i, Vector3.one * 0.4, at)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = Color3.fromRGB(255, 200, 130), 36, 0.6, false
		light.Parent = holder
	end
end

-- Floors (user 2026-11-25): the back lot + alley are grass with trodden earth, the shop and diner tiles are filthy. Meshes from
-- maps/LastStop/ls_props11; the soft dirt is painted (maps/LastStop/grime_tex.py), one picture per floor on an invisible sheet.
local FLOOR_MESHES = { BackGround = "BackLot", GrimeShop = "Shop", GrimeDiner = "Diner" }
local FLOOR_SHEETS = { -- name, texture, x0, x1, z0, z1, height of the picture
	{ "Grime_shop", "rbxassetid://136025838514827", -24.5, 24.5, 8.5, 47.5, 0.105 },
	{ "Grime_diner", "rbxassetid://75554058621185", 40.5, 79.5, -39.5, -6.5, 0.105 },
	{ "Grime_lotW", "rbxassetid://70636251755285", -27.6, 16.4, 48.55, 70.2, 0.09 },
	{ "Grime_lotE", "rbxassetid://82989844897041", 16.4, 60.4, 48.55, 70.2, 0.09 },
	{ "Grime_alley", "rbxassetid://106475770602329", 25.55, 32.45, 6.2, 48.6, 0.095 },
}
local function floors(folder, level)
	if not folder:FindFirstChild("BackGround") then
		return
	end
	for name, where in FLOOR_MESHES do
		local parent = level.Structure.LastStop[where]
		if not parent:FindFirstChild(name) then
			local m = folder[name]:Clone()
			m:PivotTo(TERRACE_AT)
			for _, p in m:GetChildren() do
				p.CanCollide, p.CanQuery, p.CastShadow = false, false, false
			end
			m.Parent = parent
		end
	end
	for _, f in FLOOR_SHEETS do
		local old = level.Decals:FindFirstChild(f[1])
		if old then
			old:Destroy()
		end
		local sheet = invisible(level.Decals, f[1], Vector3.new(f[4] - f[3], 0.04, f[6] - f[5]), Vector3.new((f[3] + f[4]) / 2, f[7] - 0.02, (f[5] + f[6]) / 2))
		sheet.CFrame *= CFrame.Angles(0, math.pi, 0) -- a Top decal reads from +X, +Z: this way left = -X, top = -Z
		local d = Instance.new("Decal")
		d.Texture, d.Face = f[2], Enum.NormalId.Top
		d.Parent = sheet
	end
end

-- `name`'s meshes again in every model already placed (a lighter or fixed version), collision as it was
function Remodel.renew(level: Instance, name: string): number
	local tpl, n = ServerStorage.RemodelKit:FindFirstChild(name), 0
	for _, m in level.Structure:GetDescendants() do
		if tpl and m:IsA("Model") and m.Name == name then
			local ref = m:FindFirstChildWhichIsA("MeshPart")
			local collide, query, group, pivot = ref.CanCollide, ref.CanQuery, ref.CollisionGroup, m:GetPivot()
			for _, p in m:GetChildren() do
				if p:IsA("MeshPart") then
					p:Destroy()
				end
			end
			local new = tpl:Clone()
			if m:GetScale() ~= 1 then
				new:ScaleTo(m:GetScale())
			end
			new:PivotTo(pivot)
			for _, p in new:GetChildren() do
				if p.Material ~= Enum.Material.Neon then
					p.CanCollide, p.CanQuery, p.CollisionGroup = collide, query, group
				end
				p.Parent = m
			end
			n += 1
		end
	end
	return n
end

-- Fence panels were built a little short of their places (0.5 to 0.7 between two): each end is stretched to its neighbour's
-- post (or to the panel it runs into), so a run reads as one fence. Done once per panel.
local function joinFences(level): number
	local ends, panels = {}, {}
	for _, m in level.Structure.LastStop:GetDescendants() do
		if m:IsA("Model") and m.Name:match("^Chainlink") and not m:GetAttribute("Joined") then
			local pivot = m:GetPivot()
			local lo, hi = math.huge, -math.huge
			for _, p in m:GetChildren() do
				if p:IsA("MeshPart") then
					local v = { p.CFrame.RightVector * p.Size.X, p.CFrame.UpVector * p.Size.Y, p.CFrame.LookVector * p.Size.Z }
					local w = 0
					for _, e in v do
						w += math.abs(pivot:VectorToObjectSpace(e).X) / 2
					end
					local x = pivot:PointToObjectSpace(p.Position).X
					lo, hi = math.min(lo, x - w), math.max(hi, x + w)
				end
			end
			local tail = m.Name:match("_(n%a)$")
			local rec = { m = m, pivot = pivot, lo = lo, hi = hi }
			-- where the post stands (its foot sticks out 0.2), or where the rail stops
			rec.postL, rec.postR = tail ~= "nl" and tail ~= "np", tail ~= "nr" and tail ~= "np"
			rec.a, rec.b = rec.postL and lo + 0.2 or lo, rec.postR and hi - 0.2 or hi
			rec.na, rec.nb = rec.a, rec.b
			table.insert(panels, rec)
			table.insert(ends, { rec = rec, side = "a", post = rec.postL })
			table.insert(ends, { rec = rec, side = "b", post = rec.postR })
		end
	end
	local function at(e)
		return (e.rec.pivot * CFrame.new(e.rec["n" .. e.side], 0, 0)).Position
	end
	local n = 0
	for pass = 1, 2 do -- ends without a post first: they go to one
		for _, e in ends do
			if (pass == 1) == not e.post and not e.done then
				local here, best, bestD = at(e), nil, 1.9
				for _, o in ends do
					if o.rec ~= e.rec and (o.post or pass == 2) then
						local d = (at(o) - here).Magnitude
						if d < bestD then
							best, bestD = at(o), d
							e.other = o
						end
					end
				end
				if not best then -- runs into the middle of another panel
					for _, r in panels do
						local q = r.pivot:PointToObjectSpace(here)
						if r ~= e.rec and q.X > r.na and q.X < r.nb and math.abs(q.Z) < 1.2 and math.abs(q.Y) < 2 then
							best = (r.pivot * CFrame.new(q.X, 0, 0)).Position
						end
					end
				end
				if best then
					e.rec["n" .. e.side] = e.rec.pivot:PointToObjectSpace(best).X
					e.done = true
					if e.other then
						e.other.done = true
					end
				end
			end
		end
	end
	for _, r in panels do
		local k = (r.nb - r.na) / (r.b - r.a)
		if math.abs(r.na - r.a) > 0.01 or math.abs(r.nb - r.b) > 0.01 then
			for _, p in r.m:GetChildren() do
				if p:IsA("BasePart") then
					local rel = r.pivot:ToObjectSpace(p.CFrame)
					local axis = math.abs(rel.RightVector.X) > 0.9 and "X" or math.abs(rel.LookVector.X) > 0.9 and "Z" or "Y"
					p.Size = Vector3.new(p.Size.X * (axis == "X" and k or 1), p.Size.Y * (axis == "Y" and k or 1), p.Size.Z * (axis == "Z" and k or 1))
					p.CFrame = r.pivot * (rel.Rotation + Vector3.new(r.na + (rel.X - r.a) * k, rel.Y, rel.Z))
				end
			end
			n += 1
		end
		r.m:SetAttribute("Joined", true)
	end
	return n
end

-- Wall ends that share a plane with another wall (two colours fighting in one spot), found by comparing every face of the
-- wall meshes: a thin skin in the colour of the wall that should win. { like (wall mesh), min corner, max corner, outward }
local P = 0.014
local SEAMS = {
	{ "C6", Vector3.new(-24.5, 0.5, 29.4), Vector3.new(-24.5, 11.6, 30.65), Vector3.xAxis }, -- the garage wall's end in the shop
	{ "C6", Vector3.new(-24.5, 9, 39), Vector3.new(-24.5, 11.6, 45), Vector3.xAxis }, -- grey patches on the shop's green walls
	{ "C6", Vector3.new(24.5, 0.5, 8.5), Vector3.new(24.5, 11.6, 33), -Vector3.xAxis },
	{ "C6", Vector3.new(24.5, 0.02, 33), Vector3.new(24.5, 3, 39), -Vector3.xAxis },
	{ "C6", Vector3.new(24.5, 9, 33), Vector3.new(24.5, 11.6, 39), -Vector3.xAxis },
	{ "C6", Vector3.new(21, 0.5, 47.5), Vector3.new(24.5, 11.6, 47.5), -Vector3.zAxis },
	{ "C6", Vector3.new(-5.5, 0.5, 8.5), Vector3.new(-4, 11.6, 8.5), Vector3.zAxis },
	{ "C6", Vector3.new(-4, 9, 8.5), Vector3.new(4, 11.6, 8.5), Vector3.zAxis },
	{ "C6", Vector3.new(5.5, 0.02, 8.5), Vector3.new(10.5, 2.5, 8.5), Vector3.zAxis },
	{ "C6", Vector3.new(10.5, 0.5, 8.5), Vector3.new(13, 11.6, 8.5), Vector3.zAxis },
	{ "C6", Vector3.new(13, 0.02, 8.5), Vector3.new(19, 3, 8.5), Vector3.zAxis },
	{ "C6", Vector3.new(13, 9, 8.5), Vector3.new(19, 11.6, 8.5), Vector3.zAxis },
	{ "C6", Vector3.new(19, 0.5, 8.5), Vector3.new(24.5, 11.6, 8.5), Vector3.zAxis },
	{ "C1", Vector3.new(25.5, 0, 7.97), Vector3.new(25.5, 14, 8.53), Vector3.xAxis }, -- outside corners: shop, diner, wash, laundry
	{ "C1", Vector3.new(-25.5, 0, 47.47), Vector3.new(-25.5, 14, 48.03), -Vector3.xAxis },
	{ "C1", Vector3.new(-25.5, 0, 7.97), Vector3.new(-25.5, 14, 8.53), -Vector3.xAxis },
	{ "C2", Vector3.new(80.5, 0, -40.03), Vector3.new(80.5, 13, -39.47), Vector3.xAxis },
	{ "C2", Vector3.new(80.5, 0, -6.53), Vector3.new(80.5, 13, -5.97), Vector3.xAxis },
	{ "C2", Vector3.new(39.5, 0, -40.03), Vector3.new(39.5, 13, -39.47), -Vector3.xAxis },
	{ "C2", Vector3.new(39.5, 0, -6.53), Vector3.new(39.5, 13, -5.97), -Vector3.xAxis },
	{ "C3", Vector3.new(47.5, 0, 49.47), Vector3.new(47.5, 13, 50.03), Vector3.xAxis },
	{ "C3", Vector3.new(47.5, 0, 5.97), Vector3.new(47.5, 13, 6.53), Vector3.xAxis },
	{ "C3", Vector3.new(32.5, 0, 49.47), Vector3.new(32.5, 13, 50.03), -Vector3.xAxis },
	{ "C3", Vector3.new(32.5, 0, 5.97), Vector3.new(32.5, 13, 6.53), -Vector3.xAxis },
	{ "C2", Vector3.new(83.5, 0, -16.53), Vector3.new(83.5, 10, -15.97), -Vector3.xAxis },
	{ "C2", Vector3.new(83.5, 0, -40.03), Vector3.new(83.5, 10, -39.47), -Vector3.xAxis },
}
local function seams(level)
	local old = level.Structure:FindFirstChild("Seams")
	if old then
		old:Destroy()
	end
	local group = Instance.new("Folder")
	group.Name = "Seams"
	local walls = level.Structure.LastStop.Static.Static_Walls_0
	for _, s in SEAMS do
		local like = walls["Static_Walls_0_" .. s[1]]
		local p = Instance.new("Part")
		p.Name = "Seam"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Size = s[3] - s[2] + Vector3.new(math.abs(s[4].X), 0, math.abs(s[4].Z)) * P * 2
		p.Position = (s[2] + s[3]) / 2
		p.Color, p.Material = like.Color, like.Material
		p.Parent = group
	end
	group.Parent = level.Structure
	for _, m in level.Structure.LastStop.Shop:GetChildren() do -- the posters on those walls come forward with the skin
		local at = m:GetPivot().Position
		if m.Name:match("^Poster") and not m:GetAttribute("Proud") and (math.abs(at.Z - 8.5) < 0.3 or math.abs(at.Z - 47.5) < 0.3) then
			m:SetAttribute("Proud", true)
			m:PivotTo(m:GetPivot() + Vector3.new(0, 0, at.Z < 20 and 0.03 or -0.03))
		end
	end
end

-- The window frames share their inner faces with the holes in the wall meshes (flickering triangles): pulled 0.05 in
-- and the sill 0.04 up. Done once per frame.
local function windows(level)
	for _, m in level.Structure.LastStop.Frames:GetChildren() do
		if m.Name:match("^WinFrame") and not m:GetAttribute("Proud") then
			m:SetAttribute("Proud", true)
			local pivot = m:GetPivot()
			for _, p in m:GetChildren() do
				local rel = pivot:ToObjectSpace(p.CFrame)
				if p.Size.Y < 0.4 and rel.Y < 0.2 then
					p.CFrame = pivot * (rel + Vector3.new(0, 0.04, 0))
				else
					p.Size *= Vector3.new(0.983, 0.991, 1.02)
					p.CFrame = pivot * (rel.Rotation + rel.Position * Vector3.new(0.983, 0.991, 1))
				end
			end
		end
	end
end

local DINER = { ["^Booth_s"] = "Booth_b", ["^DinerCounter_s"] = "DinerCounter_b", ["^Jukebox$"] = "JukeboxB", ["^Pendant$"] = "PendantB",
	["^TrashCan_s1$"] = "TrashCan_b", ["^Condiments$"] = "Condiments_b",
	["^Gondola2D_s1$"] = "LootGondola_a", ["^Gondola2D_s2$"] = "LootGondola_b", ["^Gondola2W_s5$"] = "LootGondola_w", ["^Gondola2W_s9$"] = "LootGondola_g",
	["^CoolerBank4_s4$"] = "LootCooler4", ["^CoolerBank2_s3$"] = "LootCooler2", ["^Spill_s1$"] = "LootSpill" }
-- what is solid, where one box round the old prop will not do (centre, size in the model's own space)
local SOLIDS = {
	LootSpill = {},
	LootGondola_b = { -- one bay standing, the other on its side
		{ Vector3.new(2.95, 2.6, 0), Vector3.new(5.7, 5.2, 3.2) }, { Vector3.new(-2.7, 1.55, 0.55), Vector3.new(4.9, 3.1, 1.6) }, { Vector3.new(-2.7, 0.95, 3.2), Vector3.new(4.9, 1.9, 4) },
	},
	LootCooler4 = { { Vector3.new(0, 4.3, -1.65), Vector3.new(10.9, 8.6, 3.5) } },
	LootCooler2 = { { Vector3.new(0, 4.3, -1.65), Vector3.new(5.9, 8.6, 3.5) } },
}
local function diner(folder, level)
	for _, old in level.Structure.LastStop:GetDescendants() do
		if old:IsA("Model") and not old:GetAttribute("Remodel") then
			for pattern, name in DINER do
				if old.Name:match(pattern) then
					local cf, box, size = old:GetPivot(), old:GetBoundingBox()
					local powered = old.Name == "Pendant" or old.Name == "Jukebox"
					if name == "DinerCounter_b" then -- it stood with its stools on the staff side
						local rel = cf:ToObjectSpace(box)
						cf *= CFrame.Angles(0, math.pi, 0)
						box = cf * rel
					end
					if name == "Condiments_b" then -- served the snack bar's wall from 3 studs off: back against it, facing out
						cf = CFrame.lookAt(Vector3.new(82.05, 0, 84), Vector3.new(90, 0, 84))
						box = cf * CFrame.new(0, size.Y / 2, 0)
					end
					if name == "LootSpill" then -- on top of the tiles, clear of the toppled bay
						cf += Vector3.new(0.6, 0.06, -1.7)
					end
					local new = swap(folder, old, name, cf)
					for _, p in new and new:GetChildren() or {} do
						p.CanCollide, p.CanQuery = false, false
						if powered and p.Material == Enum.Material.Neon then
							CollectionService:AddTag(p, "PowerNeon")
						end
						if name == "DinerCounter_b" and p.Transparency > 0 then
							p.Transparency = 0.55 -- the pie dome
						end
					end
					if new and SOLIDS[name] then
						for _, b in SOLIDS[name] do
							solid(new, "DinerBox", cf * CFrame.new(b[1]), b[2])
						end
					elseif new and name ~= "PendantB" then
						solid(new, "DinerBox", box, size, Enum.Material.Wood) -- same block as before: paths stay the same
					end
					break
				end
			end
		end
	end
end

-- after a new upload + assemble: the new meshes into every model already placed (looks, collision and tags kept)
function Remodel.refresh(level: Instance): number
	local folder, n = ServerStorage.RemodelKit, 0
	for _, m in level.Structure:GetDescendants() do
		local tpl = m:IsA("Model") and folder:FindFirstChild(m.Name)
		if tpl then
			for _, p in tpl:GetChildren() do
				local old = m:FindFirstChild(p.Name)
				if old then
					local new = p:Clone()
					new.CFrame = m:GetPivot() * p.CFrame
					for _, prop in { "Color", "Material", "Transparency", "CanCollide", "CanQuery", "CollisionGroup", "CastShadow" } do
						new[prop] = old[prop]
					end
					for _, t in old:GetTags() do
						CollectionService:AddTag(new, t)
					end
					for _, c in old:GetChildren() do
						c:Clone().Parent = new
					end
					if m:GetScale() ~= 1 then
						local rel = p.CFrame
						new.Size = p.Size * m:GetScale()
						new.CFrame = m:GetPivot() * (rel.Rotation + rel.Position * m:GetScale())
					end
					old:Destroy()
					new.Parent = m
					n += 1
				end
			end
		end
	end
	return n
end

-- user 2026-11-25: players stood on the back-lot dumpsters where zombies can't reach. A player-only block over each
-- (PlayerWalls = the PlayerWall group: shots, zombies and their paths pass through).
local NO_PERCH = { "^Dumpster_" }
local function noPerch(level)
	local walls = level:FindFirstChild("PlayerWalls")
	if not walls then
		return
	end
	for _, m in level.Structure.LastStop:GetDescendants() do
		if m:IsA("Model") then
			for _, pat in NO_PERCH do
				if m.Name:match(pat) and not walls:FindFirstChild("NoPerch_" .. m.Name) then
					local cf, size = m:GetBoundingBox()
					local w = Instance.new("Part")
					w.Name = "NoPerch_" .. m.Name
					w.Anchored, w.CanQuery, w.CanTouch, w.Transparency, w.CastShadow = true, false, false, 1, false
					w.Size = Vector3.new(size.X + 0.4, 16, size.Z + 0.4)
					w.CFrame = cf * CFrame.new(0, 8 - size.Y / 2, 0)
					local modifier = Instance.new("PathfindingModifier")
					modifier.PassThrough = true
					modifier.Parent = w
					w.Parent = walls
				end
			end
		end
	end
end

-- user 2026-12-04: "a glitch to get over barricade by the car park by standing on the top of the fences". The debris
-- Seals stop at y 9 with 1-stud gaps to the borders beside them, so from a fence top (7: stair-B skirt, drums,
-- planters, the lane jersey barrier, the laundromat dryers) a jump cleared them. Player-only caps (PlayerWall group:
-- shots, zombies and their paths pass) up to the borders' y 24: SealCaps live in the debris model, so Unlocks clears
-- them with it; the rest are permanent edges in PlayerWalls.
local SEAL_CAPS = { "Debris_DriveIn", "Debris_DriveInGate" }
local CLIMB_CAPS = { -- name, centre, size
	{ "Edge_LotDrive", Vector3.new(84.15, 12, 48), Vector3.new(0.7, 24, 3.4) }, -- lot -> drive-in over the x 84 fence (2.2 gap between the borders)
	{ "Edge_AlleyGate", Vector3.new(29, 12, 7.5), Vector3.new(7.4, 24, 1) }, -- lane -> back-lot alley over the jersey + chain-link
	{ "Edge_LaundryN", Vector3.new(95, 17, -40), Vector3.new(23, 14, 1) }, -- dryer stacks -> over the 10-high north wall, off the map
	{ "Edge_DriveSE", Vector3.new(166.75, 12, 47.3), Vector3.new(1.7, 24, 2.6) }, -- drive-in SE corner: 1.5 gap behind the motel
}
local function climbCaps(level)
	for _, name in SEAL_CAPS do
		local target = level.Structure:FindFirstChild(name)
		local seal = target and target:FindFirstChild("Seal")
		if seal and not target:FindFirstChild("SealCap") then
			-- the opening + the 1-stud gaps each side, ground to 24, 1.4 thick so it meets the borders' line
			local cf = seal.CFrame.Rotation + Vector3.new(seal.Position.X, 12, seal.Position.Z)
			capPart("SealCap", cf, Vector3.new(seal.Size.X + 2.2, 24, 1.4), target)
		end
	end
	local walls = level:FindFirstChild("PlayerWalls")
	if walls then
		for _, c in CLIMB_CAPS do
			if not walls:FindFirstChild(c[1]) then
				capPart(c[1], CFrame.new(c[2]), c[3], walls)
			end
		end
	end
end

-- user 2026-11-25: a dark band flickered just under the pool coping. The ground mesh's skirt round the pool hole lies in the
-- same planes as the pool walls (x 96 / 124, z 2 / 26, y -0.35 .. 0.1). A thin facing in the wall's own colour, 0.015 proud.
local function poolFacing(level)
	local pool = level.Structure.LastStop:FindFirstChild("Pool")
	local wall = level.Structure.LastStop.Static:FindFirstChild("Static_Pool_C2", true) or level.Structure.LastStop.Static:FindFirstChild("Static_Pool_0_C2", true)
	if not pool or not wall or pool:FindFirstChild("PoolFacing") then
		return
	end
	local f = Instance.new("Model")
	f.Name = "PoolFacing"
	local Y0, Y1, T = -0.45, 0.1, 0.02
	for _, w in { { Vector3.new(124 - 0.015 - T / 2, 0, 14), Vector3.new(T, 0, 24) }, { Vector3.new(96 + 0.015 + T / 2, 0, 14), Vector3.new(T, 0, 24) },
		{ Vector3.new(110, 0, 26 - 0.015 - T / 2), Vector3.new(28, 0, T) }, { Vector3.new(110, 0, 2 + 0.015 + T / 2), Vector3.new(28, 0, T) } } do
		local p = Instance.new("Part")
		p.Name = "Facing"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Locked = true, false, false, false, false, true
		p.Size = Vector3.new(w[2].X, Y1 - Y0, w[2].Z)
		p.Position = Vector3.new(w[1].X, (Y0 + Y1) / 2, w[1].Z)
		p.Color, p.Material = wall.Color, wall.Material
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = f
	end
	f.Parent = pool
end

function Remodel.apply(level: Instance): string
	local folder = ServerStorage:FindFirstChild("RemodelKit")
	if not folder then
		return "no RemodelKit"
	end
	doors(folder, level)
	debris(folder, level)
	local n = fences(folder, level)
	backbar(folder, level)
	letters(folder, level)
	box(folder)
	diner(folder, level)
	gone(level)
	lot(level)
	terrace(folder, level)
	pumps(folder, level)
	floors(folder, level)
	noPerch(level)
	climbCaps(level)
	poolFacing(level)
	local joined = joinFences(level)
	windows(level)
	seams(level)
	-- the bunker (Build/BunkerBuild, user 2026-12-04) goes in last: it cuts the fence notch into the finished fences and
	-- splits the east edge caps climbCaps made. A level rebuild (BuildLevel2.build) keeps it this way.
	local bunker = if ServerStorage:FindFirstChild("BunkerKit") then require(script.Parent.BunkerBuild).apply(level) else "no BunkerKit"
	-- the radio tower (Build/RadioTowerBuild, user 2026-12-14): a level rebuild puts it back from ServerStorage.RadioTowerKit
	local tower = if ServerStorage:FindFirstChild("RadioTowerKit") then require(script.Parent.RadioTowerBuild).apply(level) else "no RadioTowerKit"
	return "fences " .. n .. " joined " .. joined .. " cars " .. cars(folder, level) .. "; " .. bunker .. "; " .. tower
end

return Remodel
