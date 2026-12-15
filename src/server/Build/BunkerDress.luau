-- The bunker room's dressing (user 2026-12-15: "the room and the wires behind it are terrible made with the box on wall,
-- fix the room up"): places the BunkerDress* kit props (maps/LastStop/ls_bunker_dress.py, KIT=bunkerdress) in
-- Level1.Structure.Bunker as one Model "BunkerDress", with its colliders, lights and text. Run by hand in Edit:
--   Remodel.assemble(imported, require(Build.BunkerDressKit), "BunkerDressKit"); BunkerDress.apply(workspace.Map.Level1)
-- Its textures are the look library's (LK_* variants, run LookLibrary.apply once before on a fresh place). Idempotent. It only adds its own model and removes the old loose junction box
-- and cables from VaultDress, so hand edits in the room stay.
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local BunkerBuild = require(script.Parent.BunkerBuild)

local BunkerDress = {}

local HEAD = BunkerBuild.HEAD
local F, ROOM_H = -16, 11
local OLD = { JunctionBox = true, BoxLabel = true, CableWall1 = true, CableWall2 = true, CableFloor1 = true, CableFloor2 = true }

-- x0, x1, height, z0, z1 in the bunker's frame, on the floor
local BOXES = {
	{ "Switchgear", -7, 7, 7.6, 60.3, 62.3 }, { "Tanks", -14, -8, 7, 59.6, 62.3 }, { "Batteries", 7.5, 14, 6.4, 60.3, 62.3 },
	{ "Bunk", -14, -11.4, 6.5, 33.2, 40.2 }, { "Lockers", -14, -12.3, 6.5, 40.2, 46 }, { "Stores", -14, -12, 7, 46.6, 52.4 },
	{ "WaterBarrels", -14, -12, 3.3, 52.8, 57 },
	{ "Files", 11.7, 14, 5.1, 30.6, 34.5 }, { "Comms", 11.4, 14, 5.6, 34.8, 41.7 }, { "AirPlant", 11.4, 14, 4.7, 42.6, 49.2 },
	{ "Crates", 11.8, 14, 3.4, 49.6, 54.6 }, { "OilBarrels", 11.9, 14, 3.3, 54.7, 58.8 },
	{ "HoseReel", -12.6, -7.5, 6.1, 30.3, 31.1 }, { "Suits", 7, 11.4, 6.1, 30.3, 31.5 },
	{ "PostL", -5.7, -4.5, ROOM_H, 30.3, 31.1 }, { "PostR", 4.5, 5.7, ROOM_H, 30.3, 31.1 },
	{ "Coupling", -1.4, 2.1, 2.6, 48.2, 49.3 },
}

local function invisible(name: string, cf: CFrame, size: Vector3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanTouch, p.Transparency, p.CastShadow = true, false, 1, false
	p.Material = Enum.Material.Metal
	p.Size, p.CFrame = size, cf
	p.Parent = parent
	return p
end

-- the look library's variants (Build/LookLibrary), big parts on the calm set; the export rounds greys to pinks and greens,
-- so the steel goes back to one cool grey and the paint a step darker
local SMALL = { Wood = "LK_Wood", WoodPlanks = "LK_Planks", SmoothPlastic = "LK_PaintSmooth", Metal = "LK_PaintMetal", Concrete = "LK_Concrete" }
local BIG = { Wood = "LK_Wood", WoodPlanks = "LK_Planks", SmoothPlastic = "LK_WallSmooth", Metal = "LK_WallMetal", Concrete = "LK_Concrete" }

local function look(m: Model)
	for _, p in m:GetDescendants() do
		if p:IsA("MeshPart") and not p.Name:find("_Glow_") then
			local s = p.Size
			p.MaterialVariant = (if math.max(s.X, s.Y, s.Z) > 6 then BIG else SMALL)[p.Material.Name] or ""
			if p.Material == Enum.Material.Metal then
				local _, sat, v = p.Color:ToHSV()
				p.Color = if sat < 0.22 then Color3.new(v * 0.74, v * 0.77, v * 0.8) else p.Color:Lerp(Color3.new(), 0.18)
			elseif p.Material == Enum.Material.SmoothPlastic then
				p.Color = p.Color:Lerp(Color3.new(), 0.12)
			end
		end
	end
end

local function colliders(m: Model)
	local f = Instance.new("Folder")
	f.Name = "Colliders"
	f.Parent = m
	for _, b in BOXES do
		local x0, x1, h, z0, z1 = b[2], b[3], b[4], b[5], b[6]
		local size = Vector3.new(x1 - x0, h, z1 - z0)
		invisible(b[1], HEAD * CFrame.new((x0 + x1) / 2, F + h / 2, (z0 + z1) / 2), size, f)
		if h < ROOM_H then -- nobody perches on the furniture out of the zombies' reach (shots and zombies pass)
			local cap = invisible(b[1] .. "Cap", HEAD * CFrame.new((x0 + x1) / 2, F + (h + ROOM_H) / 2, (z0 + z1) / 2), Vector3.new(size.X, ROOM_H - h, size.Z), f)
			cap.CollisionGroup, cap.CanQuery = "PlayerWall", false
			local pass = Instance.new("PathfindingModifier")
			pass.PassThrough = true
			pass.Parent = cap
		end
	end
	-- the cable ramp: a low step you walk over
	invisible("CableRamp", HEAD * CFrame.new(0.35, F + 0.27, 54.8), Vector3.new(2.6, 0.54, 11), f)
end

local function lights(m: Model)
	local f = Instance.new("Folder")
	f.Name = "Lights"
	f.Parent = m
	for _, x in { -6.4, 4.2 } do
		for _, z in { 38.2, 54.4 } do
			local p = invisible("BunkerTube", HEAD * CFrame.new(x, F + ROOM_H - 1.8, z), Vector3.one * 0.4, f)
			p.CanCollide, p.CanQuery = false, false
			local l = Instance.new("PointLight")
			l.Color, l.Brightness, l.Range, l.Shadows = Color3.fromRGB(214, 232, 240), 0.5, 15, false
			l.Parent = p
			CollectionService:AddTag(p, "PowerLight")
		end
	end
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d.Name:find("_Glow_") then
			CollectionService:AddTag(d, "PowerNeon")
		end
	end
end

local INK, CREAM, AMBER, RED = Color3.fromRGB(28, 28, 26), Color3.fromRGB(226, 216, 186), Color3.fromRGB(226, 168, 44), Color3.fromRGB(170, 36, 30)
-- pos (bunker frame), yaw, w, h, plate colour (nil = painted straight on), lines { text, colour }
local SIGNS = {
	{ Vector3.new(0, F + 1.1, 60.66), 0, 1.9, 0.75, AMBER, { { "DANGER", RED }, { "HIGH VOLTAGE", INK } } },
	{ Vector3.new(0, F + 7.95, 60.7), 0, 4.6, 0.55, INK, { { "VAULT CELL SUPPLY", CREAM } } },
	{ Vector3.new(-5.2, F + 7.03, 60.66), 0, 1.1, 0.26, INK, { { "BUS A", CREAM } } },
	{ Vector3.new(5.2, F + 7.03, 60.66), 0, 1.1, 0.26, INK, { { "BUS B", CREAM } } },
	{ Vector3.new(-10.95, F + 8.3, 62.26), 0, 2.2, 0.6, nil, { { "COOLANT", CREAM } } },
	{ Vector3.new(10.5, F + 7.6, 62.26), 0, 4.4, 0.8, nil, { { "BATTERY BANK", CREAM } } },
	{ Vector3.new(13.95, F + 5.6, 44.4), 90, 3.2, 0.7, nil, { { "AIR PLANT", CREAM } } },
	{ Vector3.new(-13.95, F + 7.4, 49.9), -90, 3.6, 0.8, nil, { { "STORES", CREAM } } },
	{ Vector3.new(0, F + 10.3, 30.9), 180, 6, 0.8, nil, { { "SHELTER 7  EXIT", CREAM } } },
}

local function signs(m: Model)
	local f = Instance.new("Folder")
	f.Name = "Text"
	f.Parent = m
	for i, s in SIGNS do
		local plate = s[5]
		local p = invisible("Text" .. i, HEAD * CFrame.new(s[1]) * CFrame.Angles(0, math.rad(s[2]), 0), Vector3.new(s[3], s[4], 0.04), f)
		p.CanCollide, p.CanQuery = false, false
		if plate then
			p.Transparency, p.Color, p.Material = 0, plate, Enum.Material.SmoothPlastic
		end
		local gui = Instance.new("SurfaceGui")
		gui.Face, gui.LightInfluence, gui.MaxDistance = Enum.NormalId.Front, 0.85, 70
		gui.SizingMode, gui.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 80
		gui.Parent = p
		for k, line in s[6] do
			local l = Instance.new("TextLabel")
			l.BackgroundTransparency, l.TextScaled, l.Font = 1, true, Enum.Font.Oswald
			l.Size, l.Position = UDim2.fromScale(0.92, 0.9 / #s[6]), UDim2.fromScale(0.04, 0.05 + (k - 1) * 0.9 / #s[6])
			l.Text, l.TextColor3, l.TextTransparency = line[1], line[2], if plate then 0 else 0.2
			l.Parent = gui
		end
	end
end

function BunkerDress.apply(level: Instance): string
	local bunker = level:FindFirstChild("Structure") and (level :: any).Structure:FindFirstChild("Bunker")
	assert(bunker, "no Structure.Bunker under " .. level:GetFullName())
	local kit = assert(ServerStorage:FindFirstChild("BunkerDressKit"), "assemble BunkerDressKit first")
	local old = bunker:FindFirstChild("BunkerDress")
	if old then
		old:Destroy()
	end
	local gone = 0
	local vault = bunker:FindFirstChild("VaultDress")
	for _, d in vault and vault:GetChildren() or {} do
		if OLD[d.Name] then
			d:Destroy()
			gone += 1
		end
	end
	local m = Instance.new("Model")
	m.Name = "BunkerDress"
	for _, t in kit:GetChildren() do
		if t:IsA("Model") and t.Name:match("^BunkerDress") then
			local c = t:Clone()
			c:PivotTo(HEAD)
			c.Parent = m
		end
	end
	look(m)
	colliders(m)
	lights(m)
	signs(m)
	m.Parent = bunker
	return ("%d props, %d old bits removed"):format(#m:GetChildren() - 3, gone)
end

return BunkerDress
