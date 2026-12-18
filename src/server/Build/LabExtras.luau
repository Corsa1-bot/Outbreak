-- Map 3 The Lab, the orientation + landmark pass (Haiku 1, 2026-12-18; research: maps/Lab/RESEARCH.md). User: "players
-- have no clue where they are", "memorable areas", "the map just lacks harmony". Run at the end of BuildLab.dress() after
-- LabRework. Parts only, render-only (CanCollide / CanQuery off) and flat on walls; nothing blocks a walkway, doorway,
-- stair or the lift. Rebuilt from scratch on every call; the Z<n> folders are what Client/World/MapCull culls.
--   * YOU ARE HERE plan boards on two walls: Decon Control (zone 2) and the Cafeteria's east wall (zone 4). The plan is
--     drawn from Layout.Zones (every area box, area colours = the floor stripes), with area names and a marker.
--   * CAFETERIA landmark: a serving line (counter, sneeze guard, trays) with a MENU board on the east wall, and a tipped
--     trolley group in the dark west half, so the big room has a place to head for.
--   * STAFF HALL landmark: a STAFF NOTICES board on the hall's east wall (the hall's own identity).
--   * DOOR accent lights: one warm/cool PointLight per door frame in its area's colour, so the doorways read in the dark.
local LabExtras = {}

local SMOOTH, METAL, CYL = Enum.Material.SmoothPlastic, Enum.Material.Metal, Enum.PartType.Cylinder
local DARK, STEEL, STEEL_LT = Color3.fromRGB(34, 36, 40), Color3.fromRGB(98, 104, 112), Color3.fromRGB(150, 156, 160)
local F = -46 -- the main floor (the same as LabRework)

-- one colour per area (the same palette as LabRework's floor stripes and door signs)
local COL = {
	decon = Color3.fromRGB(70, 214, 226), wing = Color3.fromRGB(86, 206, 112), cafe = Color3.fromRGB(240, 172, 60),
	server = Color3.fromRGB(80, 140, 245), power = Color3.fromRGB(255, 124, 34), quarters = Color3.fromRGB(226, 230, 234),
	vault = Color3.fromRGB(156, 96, 245), core = Color3.fromRGB(190, 76, 210), obs = Color3.fromRGB(226, 204, 150), ante = Color3.fromRGB(180, 190, 196),
}
-- Layout.Zones name -> colour key (the same areas as LabRework's AREA table)
local AREAKEY = {
	Ante = "ante", DeconC1 = "decon", DeconU1 = "decon", DeconC2 = "decon", DeconHub = "decon", DeconStair = "decon",
	Wing = "wing", CafeStair = "cafe", Cafe = "cafe", ServerHall = "server", Server = "server", RodBay = "core",
	HallA = "quarters", Quarters = "quarters", VaultLift = "vault", VaultLink = "vault", VaultPit = "vault", Core = "core",
	ObsTower = "obs", ObsP1 = "obs", ObsP2 = "obs", Obs = "obs", Lift = "obs", Power = "power",
}
-- zone number -> colour key, for the door lights (Door_VaultLink opens zone 8 but reads as the vault)
local ZONE_KEY = { [1] = "ante", [2] = "decon", [3] = "wing", [4] = "cafe", [5] = "server", [6] = "core", [7] = "obs", [8] = "quarters", [9] = "obs", [10] = "power" }
local DOOR_KEY = { Door_VaultLink = "vault" }
-- the plan's extent (world X, Z; the whole lab)
local X0, X1, Z0, Z1 = -185, 170, 150, 500
-- where the plan's labels go (name, x, z)
local PLAN_LABELS = {
	{ "ANTE", 0, 161 }, { "DECON", -92, 190 }, { "SPECIMEN WING", -5, 236 }, { "CAFETERIA", 124, 330 }, { "SERVER", 40, 472 },
	{ "STAFF", -114, 262 }, { "QUARTERS", -131, 352 }, { "VAULT CELL", -111, 430 }, { "POWER", -153, 244 }, { "CORE", 0, 354 },
	{ "OBSERVATORY", -30, 470 },
}

local zoneRoots: { [number]: Model } = {}
local root: Model

local function part(name: string, parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, material or METAL
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end
local function model(name: string, parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end
local function zroot(z: number): Model
	if not zoneRoots[z] then
		zoneRoots[z] = model("Z" .. z, root)
	end
	return zoneRoots[z]
end
local function gui(p: BasePart, face: Enum.NormalId, ppsd: number?): SurfaceGui
	local g = Instance.new("SurfaceGui")
	g.Face, g.LightInfluence, g.Brightness = face, 0, 1.2
	g.SizingMode, g.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, ppsd or 40
	g.Parent = p
	return g
end
local function frame(parent: Instance, pos: UDim2, size: UDim2, color: Color3, alpha: number?): Frame
	local f = Instance.new("Frame")
	f.Position, f.Size, f.BackgroundColor3, f.BackgroundTransparency, f.BorderSizePixel = pos, size, color, alpha or 0, 0
	f.Parent = parent
	return f
end
local function label(parent: Instance, pos: UDim2, size: UDim2, s: string, color: Color3, rich: boolean?): TextLabel
	local t = Instance.new("TextLabel")
	t.Position, t.Size, t.BackgroundTransparency = pos, size, 1
	t.Text, t.TextColor3, t.TextScaled, t.Font = s, color, true, Enum.Font.GothamBlack
	t.RichText = rich or false
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Parent = parent
	return t
end

-- YOU ARE HERE plan: the whole lab from Layout.Zones, north up, area colours; a marker where the board stands.
local function planBoard(name: string, z: number, at: Vector3, face: Enum.NormalId, mark: Vector2, zones: { any })
	local p = part(name, zroot(z), Vector3.new(0.2, 12, 12), CFrame.new(at), DARK, SMOOTH)
	local g = gui(p, face)
	frame(g, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), Color3.fromRGB(20, 22, 26), 0)
	label(g, UDim2.fromScale(0.03, 0.02), UDim2.fromScale(0.94, 0.11), "YOU ARE HERE", Color3.fromRGB(245, 245, 245))
	local plan = frame(g, UDim2.fromScale(0.04, 0.15), UDim2.fromScale(0.92, 0.82), Color3.fromRGB(30, 33, 38), 0)
	plan.ClipsDescendants = true
	local W, H = X1 - X0, Z1 - Z0
	for _, zn in zones do
		local key = AREAKEY[zn.name]
		if key then
			local c, s = zn.c, zn.s
			frame(plan, UDim2.fromScale((c[1] - s[1] / 2 - X0) / W, (c[3] - s[3] / 2 - Z0) / H), UDim2.fromScale(s[1] / W, s[3] / H), COL[key], 0.1)
		end
	end
	for _, l in PLAN_LABELS do
		local u, v = (l[2] - X0) / W, (l[3] - Z0) / H
		label(plan, UDim2.fromScale(u - 0.12, v - 0.025), UDim2.fromScale(0.24, 0.05), l[1], Color3.fromRGB(245, 245, 245))
	end
	local mu, mv = (mark.X - X0) / W, (mark.Y - Z0) / H
	local dot = frame(plan, UDim2.fromScale(mu, mv), UDim2.fromScale(0.06, 0.06 * 0.9), Color3.fromRGB(255, 255, 255), 0)
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = dot
	local you = label(plan, UDim2.fromScale(mu - 0.1, mv - 0.1), UDim2.fromScale(0.2, 0.04), "YOU", Color3.fromRGB(255, 255, 255))
	you.TextXAlignment = Enum.TextXAlignment.Center
	return 1
end

-- MENU board on the cafeteria's east wall (the queue side reads it first)
local function menuBoard(at: Vector3)
	local p = part("MenuBoard", zroot(4), Vector3.new(0.2, 10, 14), CFrame.new(at), DARK, SMOOTH)
	local g = gui(p, Enum.NormalId.Left)
	frame(g, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), Color3.fromRGB(22, 24, 26), 0)
	label(g, UDim2.fromScale(0.04, 0.04), UDim2.fromScale(0.92, 0.14), "MENU", Color3.fromRGB(240, 240, 240))
	local rows = { "RATION A      MEATLESS STEW", "RATION B      OATS + BROTH", "RATION C      TINNED PEACHES", "DRINK          WATER (ALWAYS)", "QUEUE HERE  >" }
	for i, s in rows do
		local t = label(g, UDim2.fromScale(0.05, 0.2 + (i - 1) * 0.15), UDim2.fromScale(0.9, 0.11), s, i == 5 and COL.cafe or Color3.fromRGB(210, 214, 216))
		t.Font = Enum.Font.Code
	end
end

-- the cafeteria serving line (render-only, north of the kitchen hatch; the queue stands on the north side)
local function servingLine()
	local m = model("ServingLine", zroot(4))
	local z = 353.5
	part("Counter", m, Vector3.new(22, 3.2, 2.6), CFrame.new(149, F + 1.6, z), STEEL_LT, METAL)
	part("CounterFront", m, Vector3.new(22, 2.6, 0.4), CFrame.new(149, F + 1.3, z - 1.3), DARK, METAL)
	part("CounterBody", m, Vector3.new(22, 2.6, 2.2), CFrame.new(149, F + 1.3, z + 0.2), DARK, METAL)
	for i, x in { 141.5, 145.5, 149.5, 153.5 } do
		part("Tray", m, Vector3.new(3.2, 0.25, 2.0), CFrame.new(x, F + 3.4, z), STEEL, METAL)
	end
	local guard = part("SneezeGuard", m, Vector3.new(22, 2.4, 0.2), CFrame.new(149, F + 4.6, z - 1.2), Color3.fromRGB(150, 184, 196), SMOOTH)
	guard.Transparency = 0.55
	for _, x in { 138.2, 159.8 } do
		part("GuardPost", m, Vector3.new(0.3, 3.2, 0.3), CFrame.new(x, F + 3.0, z - 1.2), STEEL, METAL)
	end
	return 1
end

-- an overturned trolley group in the dark west half of the canteen (render-only)
local function trolleys()
	local m = model("TrolleyGroup", zroot(4))
	part("TrolleyShelf", m, Vector3.new(3.2, 0.18, 2.0), CFrame.new(96, F + 1.4, 372) * CFrame.Angles(0, 0, math.rad(72)), STEEL, METAL)
	part("TrolleyLower", m, Vector3.new(3.0, 0.12, 1.8), CFrame.new(96.6, F + 0.25, 374.4) * CFrame.Angles(0, math.rad(12), 0), STEEL, METAL)
	for _, wz in { 371.2, 373.2 } do
		part("Wheel", m, Vector3.new(0.25, 0.5, 0.5), CFrame.new(97.6, F + 0.3, wz), DARK, METAL, CYL)
	end
	part("TrolleyRail", m, Vector3.new(3.4, 0.14, 0.14), CFrame.new(95.2, F + 0.12, 371.1), STEEL, METAL)
	part("TrayA", m, Vector3.new(1.4, 0.1, 1.0), CFrame.new(90.5, F + 0.06, 368.5) * CFrame.Angles(0, math.rad(20), 0), STEEL_LT, METAL)
	part("TrayB", m, Vector3.new(1.2, 0.1, 0.9), CFrame.new(101.5, F + 0.06, 377.5) * CFrame.Angles(0, math.rad(-35), 0), STEEL_LT, METAL)
	return 1
end

-- STAFF NOTICES on the Staff Hall's east wall (the hall side, face Left), cork with pinned papers
local function noticeBoard()
	local p = part("NoticeBoard", zroot(8), Vector3.new(0.2, 10, 22), CFrame.new(-110.15, -38, 236), Color3.fromRGB(120, 92, 62), SMOOTH)
	local g = gui(p, Enum.NormalId.Left)
	frame(g, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), Color3.fromRGB(120, 92, 62), 0)
	label(g, UDim2.fromScale(0.04, 0.03), UDim2.fromScale(0.92, 0.13), "STAFF NOTICES", Color3.fromRGB(30, 24, 20))
	local papers = {
		{ "SHIFT ROTA: SEE DESK", -0.04, 0.2 }, { "BUNKS: DORM WEST", 0.52, 0.22 },
		{ "SHOWERS: 5 MIN LIMIT", 0.02, 0.56 }, { "VAULT CELL LIFT: AUTHORISED ONLY", 0.5, 0.58 },
	}
	for i, pp in papers do
		local sheet = frame(g, UDim2.fromScale(pp[2], pp[3]), UDim2.fromScale(0.46, 0.3), Color3.fromRGB(232, 228, 214), 0)
		sheet.Rotation = (i % 2 == 0) and 2 or -2
		label(sheet, UDim2.fromScale(0.06, 0.2), UDim2.fromScale(0.88, 0.6), pp[1], Color3.fromRGB(40, 40, 44))
	end
	return 1
end

-- one warm/cool light per door frame, in its area's colour (render-only; the lamp sits under the lintel)
local function doorLights(Layout): number
	local n = 0
	for _, d in Layout.Doors do
		local key = DOOR_KEY[d.name] or ZONE_KEY[d.opens]
		if key then
			local cf = CFrame.new(d.pos[1], d.pos[2], d.pos[3]) * CFrame.Angles(0, math.rad(d.yaw), 0)
			local at = cf.Position + cf.LookVector * 2 + Vector3.new(0, 9.5, 0)
			local p = part("DoorAccent_" .. d.name, zroot(d.opens), Vector3.new(0.4, 0.4, 0.4), CFrame.new(at), COL[key], SMOOTH)
			p.Transparency = 1
			local lt = Instance.new("PointLight")
			lt.Color, lt.Brightness, lt.Range, lt.Shadows = COL[key], 0.45, 10, false
			lt.Parent = p
			n += 1
		end
	end
	return n
end

function LabExtras.apply(level: Instance, Layout): string
	local old = level.Structure:FindFirstChild("LabExtras")
	if old then
		old:Destroy()
	end
	root = Instance.new("Model")
	root.Name = "LabExtras"
	zoneRoots = {}
	local plans = 0
	-- Decon Control: the hub's west wall (DeconHub_WE_0, x -128..-126: the room face is -126; the board sits above the
	-- locker fins, which reach y -39.5)
	plans += planBoard("PlanDeconHub", 2, Vector3.new(-125.9, -33, 172), Enum.NormalId.Right, Vector2.new(-119, 172), Layout.Zones)
	-- the cafeteria's east wall (Cafe_WW_0, x 164..166: the room face is 164, so the board stands at 163.8)
	plans += planBoard("PlanCafe", 4, Vector3.new(163.8, -35, 300), Enum.NormalId.Left, Vector2.new(158, 300), Layout.Zones)
	menuBoard(Vector3.new(163.8, -36, 314))
	local lights = doorLights(Layout)
	local sl = servingLine()
	local tr = trolleys()
	local nb = noticeBoard()
	root.Parent = level.Structure
	return ("extras: plans %d, menu 1, serving %d, trolleys %d, notices %d, door lights %d"):format(plans, sl, tr, nb, lights)
end

return LabExtras
