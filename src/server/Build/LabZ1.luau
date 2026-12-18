-- Map 3 zone 1, the Vault Antechamber (user 2026-12-17: layout "A · Airlock", then "needs our post apocalyptic feel and
-- more detail on some of the buttons, bake our textures, stains, rips, holes etc and add ... vfx and mist"). It stands behind
-- Sub-Level B's vault door in Blackwell's own coordinates: the ending's cutscene shows it, Map 3 starts in it.
-- Lays kit H (maps/Lab/lab_z1.py, KIT=H) as Level1.Structure.LabZ1: looks-only meshes in the map's worn LK_ materials, see-
-- through glass, glowing red lenses, stain cards and its lamps; its mist, beacon and sparks are client side (World/LabZ1FX).
-- cutWall opens the round doorway in the vault wall (maps/Lab/subb_shell_cut.py: the merged shell meshes re-made with the
-- hole; the old mesh ids stay in attribute OldMesh, uncutWall puts them back). By hand in Edit, safe to run again:
--   Remodel.assemble(imported, require(Build.BlackwellDressKitH), "BlackwellDressKitH")
--   LabZ1.apply(workspace.Map.Level1); LabZ1.cutWall(workspace.Map.Level1, <the loaded SubbShellCut model>)
local ServerStorage = game:GetService("ServerStorage")

local Kit = require(script.Parent.BlackwellDressKitH) :: any
local LookStains = require(script.Parent.LookStains)

local LabZ1 = {}

LabZ1.ANCHOR = Vector3.new(0, -46, 121) -- the room face of the vault wall, on the floor, at the bore's middle
local GRIME = Color3.fromRGB(46, 40, 32)
local VARIANT = { Metal = "LK_PaintMetal", Concrete = "LK_Concrete", Fabric = "LK_Leather", CeramicTiles = "LK_Tile", SmoothPlastic = "LK_PaintMetal" }
local TINT = { lime = Color3.fromRGB(128, 122, 106), mould = Color3.fromRGB(44, 50, 34), damp = Color3.fromRGB(42, 34, 25), soot = Color3.fromRGB(18, 17, 15), rust = Color3.fromRGB(62, 42, 28),
	tide = Color3.fromRGB(52, 43, 32), splash = Color3.fromRGB(30, 26, 21), scuff = Color3.fromRGB(26, 24, 21), fade = Color3.fromRGB(58, 48, 36) }
local RED, COLD, WING = Color3.fromRGB(255, 46, 30), Color3.fromRGB(150, 176, 200), Color3.fromRGB(120, 220, 215)
local GLASS = Color3.fromRGB(52, 66, 70)

local function ghost(p: BasePart)
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
end

-- the export rounds greys to pinks and greens: back to one concrete, one dull steel, the lab's yellowed white, hazard
-- yellow kept yellow (never brass), red lenses lit; everything a step darker than clean
local function paint(p: BasePart)
	local c, name = p.Color, p.Material.Name
	local h, sat, v = c:ToHSV()
	if name == "Glass" then
		p.Material, p.Transparency, p.Reflectance, p.Color = Enum.Material.SmoothPlastic, 0.55, 0.08, GLASS -- (Glass hides what is behind it: lessons/map)
		p.MaterialVariant = ""
		return
	end
	if (h < 0.03 or h > 0.96) and sat > 0.55 and v > 0.65 then -- the lamp lenses, the status lamps (the stop buttons, v .56, stay paint)
		p.Material, p.MaterialVariant, p.Color = Enum.Material.Neon, "", Color3.fromRGB(200, 34, 22)
		p.Name = "LabLens_Glow_" .. p.Name -- Look keeps it Neon (NEON_KEEP), its box spans the room
		return
	end
	if name == "Metal" and h > 0.08 and h < 0.17 and sat > 0.45 then -- hazard paint
		p.Color = Color3.fromHSV(h, sat * 0.85, v * 0.82)
		p.MaterialVariant = "LK_PaintMetal"
		return
	end
	if name == "Concrete" then
		v *= 0.9
		p.Color = Color3.new(v * 1.01, v * 0.985, v * 0.93)
	elseif name == "CeramicTiles" then -- lab white gone yellow-grey
		p.Color = Color3.new(v * 0.93, v * 0.9, v * 0.8)
	elseif name == "Metal" and c.R > c.B + 0.05 and c.R > c.G + 0.03 then -- rust
		v *= 0.95
		p.Color = Color3.new(v, v * 0.68, v * 0.48)
	elseif name == "Metal" then
		v *= 0.86
		p.Color = Color3.new(v * 0.97, v * 0.99, v * 1.02)
	else
		p.Color = c:Lerp(GRIME, 0.35)
	end
	-- a big mesh (the airlock's wall modules, the bay walls) takes the calm long-repeat wall map: the 4-stud paint map put
	-- the same smudge on every 4-stud panel (user 2026-12-18: "same stain across these walls"); LookLibrary's BIG rule
	local big = math.max(p.Size.X, p.Size.Y, p.Size.Z) > 10
	p.MaterialVariant = if big and name == "Metal" then "LK_WallMetal" elseif big and name == "SmoothPlastic" then "LK_WallSmooth" else VARIANT[name] or ""
end

-- stain cards (seated on the real faces by the export): laid twice, the images are soft (BlackwellSubB.cards)
local function cards(m: Model): number
	local f = Instance.new("Folder")
	f.Name = "Stains"
	f.Parent = m
	for _, c in Kit.Cards do
		local pos, out, up = Vector3.new(c[2], c[3], c[4]), Vector3.new(c[5], c[6], c[7]), Vector3.new(c[8], c[9], c[10])
		local p = Instance.new("Part")
		p.Name, p.Size, p.Transparency = "Grime_" .. c[1], Vector3.new(c[11], c[12], 0.02), 1
		p.CFrame = CFrame.fromMatrix(pos, out:Cross(up) * -1, up)
		if p.CFrame.LookVector:Dot(out) < 0 then
			p.CFrame = CFrame.fromMatrix(pos, out:Cross(up), up)
		end
		ghost(p)
		local floor = out.Y > 0.9
		local tint = if floor then Color3.fromRGB(58, 56, 52) else TINT[c[1]] -- (Play: near-black floor dirt under the red beacon read as blood: dusty grey)
		local image = if floor and c[11] > 10 then LookStains.FLOORS.trodden else LookStains.IMAGES[c[1]] or LookStains.IMAGES.damp
		for k = 1, if c[1] == "lime" then 1 else 2 do
			local d = Instance.new("Decal")
			d.Texture, d.Face, d.Color3 = "rbxassetid://" .. image, Enum.NormalId.Front, tint
			d.Transparency = if floor then (if k == 2 then 0.55 else 0.3) elseif k == 2 then 0.25 else c[13]
			d.ZIndex = k
			d.Parent = p
		end
		p.Parent = f
	end
	return #f:GetChildren()
end

local function light(f: Instance, name: string, pos: Vector3, color: Color3, brightness: number, range: number)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Position, p.Transparency = name, Vector3.one * 0.4, pos, 1
	ghost(p)
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Shadows = color, brightness, range, false
	l.Parent = p
	p.Parent = f
end

-- in front of each red lens (lab_z1.py: wall A, wall B, the decon door, the airlock's two corners); a faint cold fill so the
-- bay reads past the torch; the specimen wing's tanks below the window
local LAMPS = {
	-- v3 scale (lab_z1.py: bay 48 x 28, airlock 22 x 18, doors 13 x 14)
	{ "LabRed", Vector3.new(-8.9, -32.6, 150.8) }, { "LabRed", Vector3.new(9.5, -33, 181.2) }, { "LabRed", Vector3.new(-23, -32.4, 191) },
	{ "LabRedLow", Vector3.new(10.4, -28.9, 154.9) }, { "LabRedLow", Vector3.new(-10.4, -28.9, 177.1) }, -- (Play: full red washed the steel chamber pink)
	{ "LabFill", Vector3.new(0, -30, 140) }, { "LabFill", Vector3.new(0, -34, 191) },
	{ "LabWing", Vector3.new(-11, -56, 214) }, { "LabWing", Vector3.new(11, -56, 232) }, { "LabWing", Vector3.new(-11, -56, 246) },
}

function LabZ1.apply(level: Instance): string
	local structure = level.Structure
	local old = structure:FindFirstChild("LabZ1")
	if old then
		old:Destroy()
	end
	local folder = assert(ServerStorage:FindFirstChild("BlackwellDressKitH"), "assemble BlackwellDressKitH first")
	local m = Instance.new("Model")
	m.Name = "LabZ1"
	local n = 0
	for _, t in folder:GetChildren() do
		if t:IsA("Model") then
			local c = t:Clone()
			c:PivotTo(CFrame.identity)
			for _, p in c:GetDescendants() do
				if p:IsA("MeshPart") then
					ghost(p)
					paint(p)
					n += 1
				end
			end
			c.Parent = m
		end
	end
	local dirt = cards(m)
	local lights = Instance.new("Folder")
	lights.Name = "Lights"
	lights.Parent = m
	for _, l in LAMPS do
		local name, at = l[1], l[2]
		local red = name:find("^LabRed") ~= nil
		light(lights, name, at, if red then RED elseif name == "LabFill" then COLD else WING, if name == "LabRedLow" then 0.45 elseif name == "LabFill" then 0.35 else 1, if name == "LabRedLow" then 14 elseif red then 24 elseif name == "LabFill" then 36 else 30)
	end
	m.Parent = structure
	return ("%d meshes, %d stains, %d lights"):format(n, dirt, #lights:GetChildren())
end

local SHELL = { "Shell_subb_concrete_0_C0", "Shell_subb_concrete_0_C2" }

-- cut: a Model holding MeshParts named like SHELL (InsertService:LoadAsset of the SubbShellCut upload)
function LabZ1.cutWall(level: Instance, cut: Instance): string
	local static = level.Structure.Blackwell.Static
	local done = {}
	for _, name in SHELL do
		local p = static:FindFirstChild(name, true) :: MeshPart
		local new = cut:FindFirstChild(name, true) :: MeshPart
		assert(p and new, "missing " .. name)
		if not p:GetAttribute("OldMesh") then
			p:SetAttribute("OldMesh", p.MeshId)
		end
		local size, cf = p.Size, p.CFrame
		p:ApplyMesh(new)
		p.Size, p.CFrame = size, cf
		table.insert(done, name .. " " .. p.MeshId)
	end
	return table.concat(done, "; ")
end

return LabZ1
