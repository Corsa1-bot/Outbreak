-- Map 3 The Lab, the orientation + landmark pass (Haiku 1, 2026-12-18; research: maps/Lab/RESEARCH.md). User: "players
-- have no clue where they are", "memorable areas", "the map just lacks harmony". Run at the end of BuildLab.dress() after
-- LabRework. Parts only, render-only (CanCollide / CanQuery off) and flat on walls; nothing blocks a walkway, doorway,
-- stair or the lift. Rebuilt from scratch on every call; the Z<n> folders are what Client/World/MapCull culls.
--   * BOARDS sit IN a kit wall bay (map3 published review: "the you are here sign is half hidden by a wall", "staff
--     notices board ... needs to be more flush and in a bay"): bay() finds the WallLoA/B module nearest the spot, the board
--     fills its tiled field between the concrete lips (front just inside them), a thin steel frame round it, the wall
--     devices in that bay go. House style (Maps 1-2): Oswald cream on dark enamel, lit by the room, never self-lit.
--   * YOU ARE HERE plans: Decon Control (zone 2) and the Cafeteria's east wall (zone 4), drawn from Layout.Zones.
--   * CAFETERIA: a serving line (counter, sneeze guard, trays), the canteen MENU board, trolleys. Kit props that stand
--     inside the counter or a trolley go (review: "a prop stuck in the trays").
--   * STAFF HALL: a cork STAFF NOTICES board with pinned sheets (parts, not a picture).
--   * DOOR accent lights: one PointLight per door frame in its area's colour, so the doorways read in the dark.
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
	{ "ANTE", 0, 161 }, { "DECON", -92, 190 }, { "SPECIMEN WING", -5, 236 }, { "CAFETERIA", 124, 330 }, { "SERVER", 62, 458 },
	{ "STAFF", -117, 292 }, { "QUARTERS", -131, 352 }, { "VAULT CELL", -111, 430 }, { "POWER", -150, 246 }, { "CORE", 0, 354 },
	{ "OBS", -40, 482 }, -- (labels kept apart + inside the plan: the review read "OWER" and OBSERVATORY over SERVER)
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
	g.Face, g.LightInfluence, g.MaxDistance = face, 0.85, 90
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
	t.Text, t.TextColor3, t.TextScaled, t.Font = s, color, true, Enum.Font.Oswald
	t.RichText = rich or false
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Parent = parent
	return t
end

-- the kit wall bay nearest a spot (LabDress WallLoA / WallLoB: WallLoC carries a deep switch box): its pivot (the wall
-- face's centre at the floor, LookVector into the room) and the tiled field's width
local INK, CREAM = Color3.fromRGB(30, 30, 28), Color3.fromRGB(226, 216, 186)
local fronts: { { any } } = {} -- the floor in front of each board (clearProps)
local function bay(level: Instance, near: Vector3, n: Vector3?): (CFrame?, number)
	local dress = level.Structure:FindFirstChild("LabDress")
	local best, bd = nil, 18
	for _, m in dress and dress:GetDescendants() or {} do
		if m:IsA("Model") and string.match(m.Name, "^WallLo") then
			local p = m:GetPivot().Position
			local d = Vector2.new(p.X - near.X, p.Z - near.Z).Magnitude
			if d < bd and math.abs(p.Y - near.Y) < 4 and (not n or m:GetPivot().LookVector:Dot(n) > 0.9) then
				best, bd = m, d
			end
		end
	end
	if not best then
		return nil, 0
	end
	table.insert(fronts, { best:GetPivot() * CFrame.new(0, 4, -2.6), Vector3.new(11, 7.6, 4) })
	local w = 10.3
	best:SetAttribute("Boarded", true) -- (the bay's phone, WallLoB, is covered by the board's ledge: bayBoard)
	for _, c in best:GetChildren() do
		if c:IsA("BasePart") and c.Material == Enum.Material.CeramicTiles and c.Size.X > 6 then
			w = c.Size.X
		end
	end
	return best:GetPivot(), w
end
-- a board in a bay: the slab (its Front face to the room), a steel frame, and the box of the bay (for clearDevices)
local FIELD_Y, FIELD_H = 7.03, 4.8
local function bayBoard(name: string, parent: Instance, piv: CFrame, w: number, color: Color3, material: Enum.Material?): (Part, { Vector3 })
	local bw = w - 0.3
	-- (its face 1.0 off the wall: proud of the bay's baked junction box, inside the steel case that closes it to the wall)
	local cf = piv * CFrame.new(0, FIELD_Y, -0.7)
	local p = part(name, parent, Vector3.new(bw, FIELD_H - 0.3, 0.6), cf, color, material or SMOOTH)
	for _, e in { { 0, (FIELD_H - 0.3) / 2, bw + 0.24, 0.12 }, { 0, -(FIELD_H - 0.3) / 2, bw + 0.24, 0.12 }, { -bw / 2, 0, 0.12, FIELD_H - 0.3 }, { bw / 2, 0, 0.12, FIELD_H - 0.3 } } do
		part("Frame", parent, Vector3.new(e[3], e[4], 1.0), cf * CFrame.new(e[1], e[2], 0.18), STEEL, METAL)
	end
	for _, c in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do
		part("Bolt", parent, Vector3.new(0.1, 0.16, 0.16), cf * CFrame.new(c[1] * (bw / 2 - 0.02), c[2] * ((FIELD_H - 0.3) / 2 - 0.02), -0.35) * CFrame.Angles(0, math.rad(90), 0), STEEL_LT, METAL, CYL)
	end
	-- a ledge under it (the bay's dado-top phone handset hangs there on WallLoB; a board with a shelf reads made)
	local ledge = piv * CFrame.new(0, 3.95, -0.6)
	part("Ledge", parent, Vector3.new(bw + 0.24, 1.4, 1.2), ledge, Color3.fromRGB(58, 60, 62), METAL)
	part("LedgeLip", parent, Vector3.new(bw + 0.3, 0.12, 1.32), ledge * CFrame.new(0, 0.72, -0.04), STEEL, METAL)
	-- a hooded picture lamp over it (the room is dark: the board is lit, not self-lit)
	local hood = piv * CFrame.new(0, FIELD_Y + FIELD_H / 2 + 0.55, -1.3)
	part("LampArm", parent, Vector3.new(0.12, 0.12, 1.3), hood * CFrame.new(0, 0.05, 0.65), STEEL, METAL)
	local lamp = part("BoardLamp", parent, Vector3.new(2.6, 0.3, 0.5), hood, Color3.fromRGB(54, 58, 60), METAL)
	local sl = Instance.new("SpotLight")
	sl.Face, sl.Angle, sl.Range, sl.Brightness, sl.Color, sl.Shadows = Enum.NormalId.Bottom, 100, 9, 1.4, Color3.fromRGB(255, 226, 180), false
	sl.Parent = lamp
	local at = (piv * CFrame.new(0, FIELD_Y, -1)).Position
	return p, { at, Vector3.new(14, 10, 14) }
end

-- YOU ARE HERE plan: the whole lab from Layout.Zones, north up, area colours, the area names, a marker where the board
-- stands (the look the user approved on the published map: "its good now just the icon of player needs to be smaller and
-- have 'You' under it"). Hung centred on a kit wall bay between its pilasters (bay()), in a steel case 0.95 off the
-- wall, the whole face clear of the lips + devices (map3 published review: one was half hidden by a wall).
local function planBoard(level: Instance, name: string, z: number, near: Vector3, n: Vector3, y: number, mark: Vector2, zones: { any }, clear: { any }): number
	local piv = bay(level, near, n)
	if not piv then
		warn("[LabExtras] no wall bay near " .. name)
		return 0
	end
	if y > 10 then -- (hung high over a bank of lockers: they stay)
		table.remove(fronts)
	end
	local m = model(name, zroot(z))
	local cf = piv * CFrame.new(0, y, -0.95) * CFrame.Angles(0, math.rad(90), 0) -- (the slab's Right face = the room side)
	local p = part("PlanBoard", m, Vector3.new(0.2, 10, 11), cf, DARK, SMOOTH)
	local face = piv * CFrame.new(0, y, -0.95)
	for _, e in { { 0, 5.1, 11.5, 0.3 }, { 0, -5.1, 11.5, 0.3 }, { -5.6, 0, 0.3, 10.5 }, { 5.6, 0, 0.3, 10.5 } } do -- the case round it
		part("Case", m, Vector3.new(e[3], e[4], 1.0), face * CFrame.new(e[1], e[2], 0.4), STEEL, METAL)
	end
	table.insert(clear, { (piv * CFrame.new(0, y, -1)).Position, Vector3.new(14, 12, 14) })
	local g = gui(p, Enum.NormalId.Right)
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
		label(plan, UDim2.fromScale(math.clamp(u - 0.12, 0, 0.76), v - 0.025), UDim2.fromScale(0.24, 0.05), l[1], Color3.fromRGB(245, 245, 245))
	end
	-- the marker: a small white dot with a dark ring, "YOU" under it
	local mu, mv = (mark.X - X0) / W, (mark.Y - Z0) / H
	local dot = frame(plan, UDim2.fromScale(mu, mv), UDim2.fromScale(0.024, 0.026), Color3.fromRGB(255, 255, 255), 0)
	dot.ZIndex = 5
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = dot
	local ring = Instance.new("UIStroke")
	ring.Color, ring.Thickness = Color3.fromRGB(20, 22, 26), 2
	ring.Parent = dot
	local you = label(plan, UDim2.fromScale(mu - 0.04, mv + 0.02), UDim2.fromScale(0.08, 0.04), "YOU", Color3.fromRGB(255, 255, 255))
	you.TextXAlignment = Enum.TextXAlignment.Center
	you.BackgroundColor3, you.BackgroundTransparency, you.ZIndex = Color3.fromRGB(20, 22, 26), 0.1, 5 -- (a dark chip: it reads over an area name)
	g.LightInfluence, g.Brightness = 0, 1.2 -- (its published look: self-lit, GothamBlack)
	for _, t in g:GetDescendants() do
		if t:IsA("TextLabel") then
			t.Font = Enum.Font.GothamBlack
		end
	end
	return 1
end

-- the canteen MENU (map3 published review: "the QUEUE HERE menu sign needs way more work"): a black menu board in its
-- bay, a cream header band, two columns of items with ration-chit prices, a hand-written "OUT" slip over one line, a
-- taped paper notice in the corner. Painted + lit by the room.
local function menuBoard(level: Instance, near: Vector3, n: Vector3, clear: { any }): number
	local piv, w = bay(level, near, n)
	if not piv then
		return 0
	end
	local m = model("MenuBoard", zroot(4))
	local p, box = bayBoard("Menu", m, piv, w, Color3.fromRGB(26, 28, 26))
	table.insert(clear, box)
	local g = gui(p, Enum.NormalId.Front, 60)
	frame(g, UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.2), Color3.fromRGB(196, 186, 158), 0)
	local h = label(g, UDim2.fromScale(0.03, 0.02), UDim2.fromScale(0.94, 0.16), "STAFF CANTEEN  ·  TODAY", INK)
	h.TextXAlignment = Enum.TextXAlignment.Center
	local rows = { { "MEATLESS STEW", "2 CHITS" }, { "OATS + BROTH", "1 CHIT" }, { "TINNED PEACHES", "1 CHIT" }, { "RATION BAR", "1 CHIT" },
		{ "BLACK TEA", "FREE" }, { "WATER", "FREE" } }
	for i, r in rows do
		local col, row = (i - 1) // 3, (i - 1) % 3
		local x, y = 0.04 + col * 0.5, 0.27 + row * 0.22
		label(g, UDim2.fromScale(x, y), UDim2.fromScale(0.3, 0.15), r[1], CREAM).TextTransparency = 0.1
		local pr = label(g, UDim2.fromScale(x + 0.31, y), UDim2.fromScale(0.13, 0.15), r[2], Color3.fromRGB(214, 170, 92))
		pr.TextXAlignment = Enum.TextXAlignment.Right
		frame(g, UDim2.fromScale(x, y + 0.165), UDim2.fromScale(0.44, 0.006), Color3.fromRGB(90, 88, 80), 0)
	end
	-- the OUT slip (a paper strip across the peaches' price, the name still reads) + a taped notice, both parts on the board's face
	local cf = p.CFrame
	local slip = part("Slip", m, Vector3.new(1.5, 0.45, 0.02), cf * CFrame.new(p.Size.X / 2 - 0.43 * p.Size.X, p.Size.Y / 2 - 0.775 * p.Size.Y, -0.33) * CFrame.Angles(0, 0, math.rad(-6)), Color3.fromRGB(232, 226, 206), SMOOTH)
	label(gui(slip, Enum.NormalId.Front, 80), UDim2.fromScale(0.08, 0.1), UDim2.fromScale(0.84, 0.8), "SOLD OUT", Color3.fromRGB(150, 40, 34)).TextXAlignment = Enum.TextXAlignment.Center
	-- (the note: taped on the ledge's face under the board; the board's +X is the reader's left)
	local note = part("Note", m, Vector3.new(1.3, 1.1, 0.02), piv * CFrame.new(-w / 2 + 1.6, 3.95, -1.215) * CFrame.Angles(0, 0, math.rad(4)), Color3.fromRGB(226, 220, 196), SMOOTH)
	local ng = gui(note, Enum.NormalId.Front, 80)
	label(ng, UDim2.fromScale(0.08, 0.06), UDim2.fromScale(0.84, 0.3), "TRAYS BACK", Color3.fromRGB(40, 40, 44))
	label(ng, UDim2.fromScale(0.08, 0.4), UDim2.fromScale(0.84, 0.3), "TO THE LINE", Color3.fromRGB(40, 40, 44))
	for _, e in { -1, 1 } do
		part("Tape", m, Vector3.new(0.5, 0.18, 0.025), note.CFrame * CFrame.new(e * 0.45, 0.5, -0.005) * CFrame.Angles(0, 0, math.rad(e * 30)), Color3.fromRGB(200, 190, 150), SMOOTH).Transparency = 0.2
	end
	return 1
end

-- the cafeteria serving line (render-only, north of the kitchen hatch; the queue stands on the north side, -z): ONE
-- clean model on the floor, no box inside another (map3 published review: "in kitchen fix this glitch part": a dark
-- front slab poked out of the old counter): a recessed kick, the cabinet with four door panels proud of its face, a
-- worktop with an overhang, a tray slide on brackets along the front, trays, a sneeze guard on two posts.
local function servingLine(): { { any } }
	local m = model("ServingLine", zroot(4))
	local x, z, L = 149, 353.5, 21.6
	local BODY, DOOR = Color3.fromRGB(58, 62, 66), Color3.fromRGB(72, 76, 80)
	part("Kick", m, Vector3.new(L - 0.4, 0.3, 2.0), CFrame.new(x, F + 0.15, z + 0.1), Color3.fromRGB(24, 24, 26), METAL)
	part("Cabinet", m, Vector3.new(L, 2.75, 2.4), CFrame.new(x, F + 0.3 + 1.375, z), BODY, METAL)
	for k = 0, 3 do -- door panels on the queue face (-z), each proud of the cabinet's face, a pull on each
		local dx = x - L / 2 + (k + 0.5) * L / 4
		part("Door", m, Vector3.new(L / 4 - 0.25, 2.3, 0.05), CFrame.new(dx, F + 0.3 + 1.375, z - 1.2 - 0.025), DOOR, METAL)
		part("Pull", m, Vector3.new(1.2, 0.1, 0.1), CFrame.new(dx, F + 2.7, z - 1.2 - 0.1), STEEL_LT, METAL)
	end
	part("Worktop", m, Vector3.new(L + 0.6, 0.15, 2.9), CFrame.new(x, F + 3.05 + 0.075, z - 0.15), STEEL_LT, METAL)
	for _, y in { F + 2.85, F + 3.0 } do -- the tray slide: two round rails on brackets, along the queue face
		part("TrayRail", m, Vector3.new(L, 0.12, 0.12), CFrame.new(x, y, z - 2.05), STEEL, METAL)
	end
	for k = 0, 4 do
		part("RailBracket", m, Vector3.new(0.12, 0.3, 0.8), CFrame.new(x - L / 2 + 0.4 + k * (L - 0.8) / 4, F + 2.9, z - 1.65), STEEL, METAL)
	end
	for _, tx in { 141.5, 145.5, 149.5, 153.5 } do
		part("Tray", m, Vector3.new(3.0, 0.12, 1.8), CFrame.new(tx, F + 3.2 + 0.06, z + 0.2), STEEL, METAL)
	end
	local gy, gz = F + 4.7, z - 0.9
	local guard = part("SneezeGuard", m, Vector3.new(L - 0.9, 1.9, 0.1), CFrame.new(x, gy, gz), Color3.fromRGB(150, 184, 196), SMOOTH)
	guard.Transparency, guard.CastShadow = 0.6, false
	for _, px in { x - L / 2 + 0.25, x + L / 2 - 0.25 } do
		part("GuardPost", m, Vector3.new(0.2, 2.6, 0.2), CFrame.new(px, F + 3.2 + 1.3, gz), STEEL, METAL)
	end
	part("GuardRail", m, Vector3.new(L - 0.3, 0.14, 0.14), CFrame.new(x, F + 5.73, gz), STEEL, METAL)
	return { { CFrame.new(x, F + 3, z - 0.5), Vector3.new(L + 1, 6, 4.6) } }
end

-- service trolleys (render-only): two upright carts at the serving line's end + one tipped in the dark west half. Pale
-- shelves on a dark frame + a red handle: they read as carts, not slabs (haiku review)
local function cart(m: Instance, cf: CFrame)
	local FRAME, SHELF, HANDLE = Color3.fromRGB(46, 50, 54), Color3.fromRGB(158, 164, 166), Color3.fromRGB(150, 62, 46)
	for _, ex in { -1, 1 } do
		for _, ez in { -1, 1 } do
			part("Post", m, Vector3.new(0.14, 3.2, 0.14), cf * CFrame.new(ex * 1.55, 1.9, ez * 0.85), FRAME, METAL)
			part("Wheel", m, Vector3.new(0.22, 0.5, 0.5), cf * CFrame.new(ex * 1.45, 0.25, ez * 0.85) * CFrame.Angles(0, math.rad(90), 0), DARK, METAL, CYL)
		end
	end
	for i, y in { 0.7, 1.9, 3.1 } do
		part("Shelf", m, Vector3.new(3.3, 0.14, 1.9), cf * CFrame.new(0, y, 0), SHELF, METAL)
		if i < 3 then
			for k = -1, 1 do
				part("Tray", m, Vector3.new(0.9, 0.08, 1.3), cf * CFrame.new(k * 1.0, y + 0.12, 0), STEEL_LT, METAL)
			end
		end
	end
	part("Handle", m, Vector3.new(0.12, 0.12, 1.9), cf * CFrame.new(1.85, 3.3, 0), HANDLE, SMOOTH)
	for _, ez in { -1, 1 } do
		part("HandlePost", m, Vector3.new(0.12, 0.5, 0.12), cf * CFrame.new(1.75, 3.15, ez * 0.85), HANDLE, SMOOTH)
	end
end
local function trolleys(boxes: { { any } }): number
	local m = model("TrolleyGroup", zroot(4))
	for _, cf in { CFrame.new(134.5, F, 351.5) * CFrame.Angles(0, math.rad(8), 0), CFrame.new(134, F, 356.5) * CFrame.Angles(0, math.rad(-14), 0) } do
		cart(model("Trolley", m), cf)
		table.insert(boxes, { cf * CFrame.new(0, 1.9, 0), Vector3.new(4.2, 3.8, 2.4) })
	end
	local tip = CFrame.new(96, F + 1.83, 372) * CFrame.Angles(0, math.rad(30), math.rad(90)) -- tipped on its side (its 3.6 width now upright: on the floor, not sunk; lab_props)
	cart(model("Trolley", m), tip)
	table.insert(boxes, { tip * CFrame.new(0, 1.9, 0), Vector3.new(4.2, 3.8, 2.4) })
	return 3
end

-- kit props (LabDress, not walls / ceilings) whose box overlaps a piece of this pass's furniture go
local FIXED = { WallLoA = true, WallLoB = true, WallLoC = true, WallLoD = true, WallLoE = true, WallHi = true, WallHiPlain = true, Pilaster = true, CeilBay = true, Duct = true,
	Rail = true, RingBrace = true, ColBand = true, Clamp = true, AisleTile = true, LiftCage = true, LiftPlatform = true }
local function clearProps(level: Instance, boxes: { { any } }): number
	local dress = level.Structure:FindFirstChild("LabDress")
	local n = 0
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { dress }
	params.RespectCanCollide = false
	local seen = {}
	for _, b in boxes do
		for _, p in workspace:GetPartBoundsInBox(b[1], b[2], params) do
			local m = p.Parent
			while m and m.Parent ~= dress and m.Parent and m.Parent.Parent ~= dress do
				m = m.Parent
			end
			if m and m:IsA("Model") and not FIXED[m.Name] and not seen[m] then
				seen[m] = true
				m:Destroy()
				n += 1
			end
		end
	end
	return n
end

-- WallDevice / pipe dressing in a board's bay goes (a board reads flat, nothing over it): {centre, size}
local function clearDevices(level: Instance, boxes: { { Vector3 } }): number
	local n = 0
	local polish = level.Structure:FindFirstChild("LabPolish")
	for _, m in polish and polish:GetDescendants() or {} do
		if m:IsA("Model") and (m.Name == "WallDevice" or m.Name:match("^Svc")) then
			local p = m:GetPivot().Position
			for _, b in boxes do
				local d = p - b[1]
				if math.abs(d.X) < b[2].X / 2 and math.abs(d.Y) < b[2].Y / 2 and math.abs(d.Z) < b[2].Z / 2 then
					m:Destroy()
					n += 1
					break
				end
			end
		end
	end
	return n
end

-- STAFF NOTICES in a bay of the Staff Hall's E wall: a cork board in a timber frame, paper sheets pinned at angles,
-- each a part (depth, not a picture) with its words
local function noticeBoard(level: Instance, near: Vector3, n: Vector3, clear: { any }): number
	local piv, w = bay(level, near, n)
	if not piv then
		return 0
	end
	local m = model("NoticeBoard", zroot(8))
	local p, box = bayBoard("Cork", m, piv, w, Color3.fromRGB(132, 100, 66), Enum.Material.Fabric)
	table.insert(clear, box)
	for _, f in m:GetChildren() do
		if f.Name == "Frame" then
			f.Color, f.Material = Color3.fromRGB(96, 70, 46), Enum.Material.Wood
		end
	end
	local head = part("Header", m, Vector3.new(3.6, 0.7, 0.03), p.CFrame * CFrame.new(0, p.Size.Y / 2 - 0.55, -0.33), Color3.fromRGB(226, 220, 196), SMOOTH)
	label(gui(head, Enum.NormalId.Front, 80), UDim2.fromScale(0.04, 0.1), UDim2.fromScale(0.92, 0.8), "STAFF NOTICES", Color3.fromRGB(30, 26, 22)).TextXAlignment = Enum.TextXAlignment.Center
	local sheets = { -- text lines, x, y (from the board centre), tilt, size
		{ { "BUNKS + SHOWERS", "STRAIGHT AHEAD" }, -3.3, -0.2, -3, Vector2.new(2.2, 1.6) }, { { "VAULT CELL LIFT", "BRAKES OFF FIRST", "AUTHORISED ONLY" }, 0, -0.4, 2, Vector2.new(2.4, 2.0) },
		{ { "POWER STATION", "STAFF HALL DOOR" }, 3.3, -0.1, -2, Vector2.new(2.2, 1.6) }, { { "NIGHT ROTA", "WEEK 12" }, -2.5, -1.55, 4, Vector2.new(1.5, 1.0) },
	}
	for _, sh in sheets do
		local cf = p.CFrame * CFrame.new(sh[2], sh[3], -0.33) * CFrame.Angles(0, 0, math.rad(sh[4]))
		local sp = part("Sheet", m, Vector3.new(sh[5].X, sh[5].Y, 0.02), cf, Color3.fromRGB(230, 226, 210), SMOOTH)
		local g = gui(sp, Enum.NormalId.Front, 80)
		for i, ln in sh[1] do
			label(g, UDim2.fromScale(0.08, 0.1 + (i - 1) * 0.27), UDim2.fromScale(0.84, 0.24), ln, Color3.fromRGB(40, 40, 44))
		end
		part("Pin", m, Vector3.new(0.14, 0.14, 0.14), cf * CFrame.new(0, sh[5].Y / 2 - 0.15, -0.06), Color3.fromRGB(176, 52, 40), SMOOTH, Enum.PartType.Ball)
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
	fronts = {}
	local plans, clear = 0, {}
	-- Decon Control: a bay of the hub's W wall (the room face x -126); the cafeteria's E wall (x 164)
	-- (the hub's: over the lockers bank, as published; the cafe's: the E wall's WallLoA bay, not the WallLoC one whose
	-- deep switch box stood through the old board)
	plans += planBoard(level, "PlanDeconHub", 2, Vector3.new(-126, F, 172), Vector3.new(1, 0, 0), 12.6, Vector2.new(-119, 172), Layout.Zones, clear)
	plans += planBoard(level, "PlanCafe", 4, Vector3.new(164, F, 325.7), Vector3.new(-1, 0, 0), 8.4, Vector2.new(158, 325.7), Layout.Zones, clear)
	local menu = menuBoard(level, Vector3.new(164, F, 311.4), Vector3.new(-1, 0, 0), clear)
	local nb = noticeBoard(level, Vector3.new(-110, F, 252.75), Vector3.new(-1, 0, 0), clear)
	local cleared = clearDevices(level, clear)

	local lights = doorLights(Layout)
	local furniture = servingLine()
	local tr = trolleys(furniture)
	for _, f in fronts do -- (kit props standing in front of a board go too: crates hid the menu)
		table.insert(furniture, f)
	end
	local props = clearProps(level, furniture)
	root.Parent = level.Structure
	return ("extras: plans %d, menu %d, trolleys %d, notices %d, door lights %d, devices cleared %d, props in furniture cleared %d"):format(plans, menu, tr, nb, lights, cleared, props)
end

return LabExtras
