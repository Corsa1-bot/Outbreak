-- Map 3 The Lab, the rework step (user 2026-12-18: "too many long corridors", "players have no clue where they are",
-- "power cant be seen", "hazmat suits ... copy map1s", "make a lift area to the vault cell"), run at the end of
-- BuildLab.dress() after LabPolish. Numbers from maps/Lab/lab_layout.py (QX0.., VX0.., PX0.., PWX0..).
--   * WAYFINDING (map3 published review: "the signs look too ai ... look at other signs in our other maps"): one colour
--     per area (COL); every door / opening names the area beyond it on a small house plate per face (plate(): Maps 1-2's
--     Oswald cream on dark enamel, lit by the room), a status lamp per face (tag LabDoorLamp, attr Target / Hook:
--     Services/LabLift turns it green when open), a caged lamp; thin floor stripes in the area colour; two way signs flat
--     on walls (no hanging boards / blades). The staff side's swing doors get a painted architrave + a STAFF ONLY plate.
--   * POWER STATION (zone 10): two turbine generators (colliders), floor conduits, the shared Build/PowerBox on the E
--     wall at the PowerSwitch hook (its lever: Services/LabLift throws it when LabPower leaves "off").
--   * STAFF QUARTERS (zone 8): double bunks, the shower cell (tiles, heads, full stalls, a carried curtain rail).
--   * VAULT CELL LIFT (zone 8): a freight cage car (Structure.VaultLiftCar: Services/LabLift rides it; mesh sides,
--     gussets, gates that shut while it rides, a hazard floor plate, control panel, cage lamp), the shaft (posts, head
--     frame, motor, guide rails + a counterweight), call stations top + bottom, the three HOIST BRAKES (LabLift's
--     unlock), a torn vent in the pit wall (the zombies' way in), rails round the pit (no stair: the lift is the way).
--   * HAZMAT: the Lockers kit's quick stand-in suit (part _C2) is hidden everywhere; Map 1's bunker suits
--     (ServerStorage.LabExtra.HazmatSuits, LastStopBunkerDress BunkerDressSuits) hang beside the lockers banks.
-- Render-only parts unless named in COLLIDE (no collide / query / touch); rebuilt from scratch on every call.
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local LabRework = {}

local F, PITF, HR = -46, -66, -22
local OBS_TOP = 14 -- the Observatory stair tower's roof (lab_layout OR)
local CAGE = 7.6 -- the vault lift car's cage height (its crosshead; the hoist ropes end there)
local METAL, SMOOTH, DIAMOND, NEON = Enum.Material.Metal, Enum.Material.SmoothPlastic, Enum.Material.DiamondPlate, Enum.Material.Neon
local CYL = Enum.PartType.Cylinder
local STEEL, DARK, HAZ, BLACK = Color3.fromRGB(98, 104, 112), Color3.fromRGB(34, 36, 40), Color3.fromRGB(196, 150, 40), Color3.fromRGB(24, 24, 26)
local RED, GREEN = Color3.fromRGB(220, 50, 36), Color3.fromRGB(70, 230, 110)

-- one colour per area (map3 rework brief): thin stripes + sign text
local COL = {
	decon = Color3.fromRGB(70, 214, 226), wing = Color3.fromRGB(86, 206, 112), cafe = Color3.fromRGB(240, 172, 60),
	server = Color3.fromRGB(80, 140, 245), power = Color3.fromRGB(255, 124, 34), quarters = Color3.fromRGB(226, 230, 234),
	vault = Color3.fromRGB(156, 96, 245), core = Color3.fromRGB(190, 76, 210), obs = Color3.fromRGB(226, 204, 150), ante = Color3.fromRGB(180, 190, 196),
}
-- room name (Layout.Zones) -> colour key, sign name
local AREA = {
	Ante = { "ante", "VAULT ANTECHAMBER" }, DeconC1 = { "decon", "DECON HALLS" }, DeconU1 = { "decon", "DECON HALLS" },
	DeconC2 = { "decon", "DECON HALLS" }, DeconHub = { "decon", "DECON CONTROL" }, DeconStair = { "decon", "DECON HALLS" },
	Wing = { "wing", "SPECIMEN WING" }, CafeStair = { "wing", "SPECIMEN WING" }, Cafe = { "cafe", "CAFETERIA" },
	ServerHall = { "server", "SERVER ROOM" }, Server = { "server", "SERVER ROOM" }, RodBay = { "core", "ROD BAY" },
	HallA = { "quarters", "STAFF QUARTERS" }, Quarters = { "quarters", "STAFF QUARTERS" }, VaultLift = { "vault", "VAULT CELL LIFT" },
	VaultLink = { "vault", "VAULT CELL LIFT" }, VaultPit = { "vault", "VAULT CELL" }, Core = { "core", "REACTOR CORE" },
	ObsTower = { "obs", "OBSERVATORY" }, ObsP1 = { "obs", "OBSERVATORY" }, ObsP2 = { "obs", "OBSERVATORY" }, Obs = { "obs", "OBSERVATORY" },
	Lift = { "obs", "FREIGHT LIFT" }, Power = { "power", "POWER STATION" },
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
local function solid(p: BasePart): BasePart -- a collider (players, zombies, the route / sweep gates see it)
	p.CanCollide, p.CanQuery = true, true
	return p
end
local function glow(p: BasePart, power: boolean?): BasePart
	p.Material, p.CastShadow = NEON, false
	p.Name = "LabLens_Glow_" .. p.Name -- (client Look keeps it Neon)
	if power then
		CollectionService:AddTag(p, "PowerNeon")
	end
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
local function rod(name: string, parent: Instance, a: Vector3, b: Vector3, d: number, color: Color3, material: Enum.Material?): Part
	local c, l = (a + b) / 2, (b - a).Magnitude
	return part(name, parent, Vector3.new(l, d, d), CFrame.lookAt(c, b) * CFrame.Angles(0, math.rad(90), 0), color, material, CYL)
end
local function text(p: BasePart, face: Enum.NormalId, s: string, color: Color3, bg: Color3?)
	local g = Instance.new("SurfaceGui")
	g.Face, g.LightInfluence, g.Brightness = face, 0, 1.6
	g.SizingMode, g.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 40
	local t = Instance.new("TextLabel")
	t.Size, t.BackgroundTransparency = UDim2.fromScale(1, 1), bg and 0 or 1
	t.BackgroundColor3 = bg or Color3.new()
	t.Text, t.TextColor3, t.TextScaled, t.Font = s, color, true, Enum.Font.GothamBlack
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom = UDim.new(0.04, 0), UDim.new(0.04, 0), UDim.new(0.12, 0), UDim.new(0.12, 0)
	pad.Parent = t
	t.Parent = g
	g.Parent = p
end

-- the house sign (Maps 1-2: Build/BunkerDress SIGNS, RoomDress text; map3 published review "the signs look too ai ...
-- look at other signs in our other maps"): an Oswald stencil in cream on a dark enamel plate, lit by the room
-- (LightInfluence .85, never self-lit), four screws, a thin band of the area's colour painted down its left edge.
-- cf: a point ON the wall face, LookVector = out to the reader. Small: door names ~1 tall, way signs <= 2 lines.
local INK, CREAM = Color3.fromRGB(30, 30, 28), Color3.fromRGB(226, 216, 186)
local function plate(name: string, parent: Instance, cf: CFrame, w: number, h: number, lines: { string }, key: string?, centre: boolean?): Part
	local p = part(name, parent, Vector3.new(w, h, 0.08), cf * CFrame.new(0, 0, -0.04), INK, SMOOTH)
	p.CastShadow = false
	local g = Instance.new("SurfaceGui")
	g.Face, g.LightInfluence, g.MaxDistance = Enum.NormalId.Front, 0.85, 80
	g.SizingMode, g.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 80
	local band = if key then 0.32 / w else 0 -- (the band is on the reader's left: the plate's +X)
	local lh = 0.8 / #lines
	for k, s in lines do
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency, t.TextScaled, t.Font = 1, true, Enum.Font.Oswald
		t.Size, t.Position = UDim2.fromScale(0.9 - band, lh), UDim2.fromScale(0.05 + band, 0.1 + (k - 1) * lh)
		t.Text, t.TextColor3, t.TextTransparency = s, CREAM, 0.12
		t.TextXAlignment = if centre then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
		t.Parent = g
	end
	g.Parent = p
	if key then
		part("Band", parent, Vector3.new(0.18, h - 0.2, 0.02), cf * CFrame.new(w / 2 - 0.2, 0, -0.12), COL[key]:Lerp(Color3.fromRGB(70, 70, 66), 0.3), SMOOTH).CastShadow = false
	end
	for _, c in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do
		part("Screw", parent, Vector3.new(0.08, 0.08, 0.03), cf * CFrame.new(c[1] * (w / 2 - 0.12), c[2] * (h / 2 - 0.12), -0.095), STEEL).CastShadow = false
	end
	return p
end
-- the visible face behind a point (kit walls are render-only: LabRework.apply turns CanQuery on for the build)
local faceParams = RaycastParams.new()
faceParams.FilterType = Enum.RaycastFilterType.Include
local floorParams = RaycastParams.new() -- (the shell's floors: LabRework.apply)
floorParams.FilterType = Enum.RaycastFilterType.Include
local function onWall(at: Vector3, n: Vector3, out: number?): (CFrame, boolean) -- at: roughly on the wall, n: out of it
	local hit = workspace:Raycast(at + n * 3, -n * 6, faceParams)
	local guard = 0
	while hit and hit.Instance.Transparency > 0.9 and guard < 6 do
		hit = workspace:Raycast(hit.Position - n * 0.02, -n * 6, faceParams)
		guard += 1
	end
	local p = if hit then hit.Position else at
	p += n * (out or 0.01)
	return CFrame.lookAt(p, p + n), hit ~= nil
end
-- a plate w x h on the wall: proud of the FRONTMOST face under its whole outline (map3 round 3: the SERVER ROOM plate sat
-- on a kit panel's recess and the panel's frame bars cut it in three - "the CAFETERIA sign proud of the wall")
local function onWallWide(at: Vector3, n: Vector3, w: number, h: number): (CFrame, boolean)
	local cf, ok = onWall(at, n)
	if not ok then
		return cf, ok
	end
	local best = 0
	for _, u in { -0.5, -0.25, 0, 0.25, 0.5 } do
		for _, v in { -0.4, 0, 0.4 } do
			local q = (cf * CFrame.new(u * w, v * h, 0)).Position
			local hit = workspace:Raycast(q + n * 2, -n * 2.6, faceParams)
			if hit and hit.Instance.Transparency <= 0.9 then
				best = math.max(best, (hit.Position - q):Dot(n))
			end
		end
	end
	return cf + n * (math.min(best, 0.8) + 0.01), ok -- (never floated off on a pipe run)
end
-- a door / opening name over it, one per face (counted apart from the way signs: tools/review/lab_signs.luau)
local function doorName(m: Instance, at: Vector3, n: Vector3, label: string, key: string?, w: number?, fallback: CFrame?): Part
	local s = label
	local width = w or math.clamp(#s * 0.34 + 1.0, 3, 5.6)
	local cf, ok = onWallWide(at, n, width, 0.85)
	if not ok and fallback then -- (no wall over the opening: on the door frame's header instead, never in the air)
		cf = fallback
	end
	return plate("DoorName", m, cf, width, 0.85, { s }, key, true)
end

-- the area (Layout.Zones box, turned by its yaw; the smallest box wins) at a point -> colour, name, zone
local zones = {}
local function areaAt(p: Vector3): (Color3, string, number)
	local best, bv = nil, math.huge
	for _, z in zones do
		local c, s = z.c, z.s
		local q = CFrame.Angles(0, math.rad(z.yaw or 0), 0):PointToObjectSpace(Vector3.new(p.X - c[1], 0, p.Z - c[3])) -- (the rod bay's box is turned)
		if math.abs(q.X) <= s[1] / 2 + 0.5 and p.Y >= c[2] - 2 and p.Y <= c[2] + s[2] + 1 and math.abs(q.Z) <= s[3] / 2 + 0.5 then
			local v = s[1] * s[2] * s[3]
			if v < bv then
				best, bv = z, v
			end
		end
	end
	local a = best and AREA[best.name]
	if not a then
		return COL.ante, best and string.upper(best.label or best.name) or "", best and best.zone or 0
	end
	return COL[a[1]], a[2], best.zone
end

-- a floor stripe a -> b (thin, the area colour, faded into the floor)
local stripeN = 0
local stripeBoxes: { any } = {}
local function stripe(z: number, a: Vector3, b: Vector3, color: Color3, w: number?)
	local d = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local c = (a + b) / 2
	stripeN += 1
	-- crossing / touching stripes never share a top plane (map3 round 3: "part glitch at this crossroad on the floor"):
	-- each takes the lowest layer no earlier stripe it touches holds; the base clears the kit's floor plates (.04)
	local w2 = (w or 0.45) / 2 + 0.1
	local lo = Vector3.new(math.min(a.X, b.X) - w2, 0, math.min(a.Z, b.Z) - w2)
	local hi = Vector3.new(math.max(a.X, b.X) + w2, 0, math.max(a.Z, b.Z) + w2)
	local used = {}
	for _, q in stripeBoxes do
		if math.abs(q.y - a.Y) < 1 and q.lo.X <= hi.X and lo.X <= q.hi.X and q.lo.Z <= hi.Z and lo.Z <= q.hi.Z then
			used[q.layer] = true
		end
	end
	local layer = 0
	while used[layer] do
		layer += 1
	end
	table.insert(stripeBoxes, { lo = lo, hi = hi, y = a.Y, layer = layer })
	local y = a.Y + 0.02 + layer * 0.035 -- (layers .035 apart: under the zfight gate's .03)
	w = (w or 0.45) + layer * 0.04 -- (and its sides never on a neighbour's side plane)
	local p = part("Stripe", zroot(z), Vector3.new(w or 0.45, 0.04, d.Magnitude), CFrame.lookAt(Vector3.new(c.X, y, c.Z), Vector3.new(b.X, y, b.Z)), color:Lerp(Color3.fromRGB(60, 62, 64), 0.3), SMOOTH)
	p.CastShadow = false
	return p
end

------------------------------------------------------------------------------------------------------------------ doors
-- a story door's control panel (map3 published review: "the door to the inner core isn't even done (into rod bay)"): a
-- wall box on the buyer's face beside the frame - steel bezel, a status screen (SurfaceGui "DoorScreen": Services/Lab
-- writes SEALED / READY / OPEN), an override slot with an amber surround, a status strip, a conduit up into the wall.
-- Its DoorPanel_<hook> part (attr PanelFor = the hook; a DevPrompt name) carries the Lab's prompt. Placed on the first clear wall spot beside the frame
-- (pilasters, kit panels and props checked with the build's forced queries); none clear = in front of the frame's jamb.
local SCREEN_BG, SCREEN_INK = Color3.fromRGB(12, 18, 20), Color3.fromRGB(255, 176, 70)
local function doorPanel(m: Instance, face: CFrame, w: number, n: Vector3, hookName: string)
	local PW, PH, PD = 1.5, 2.3, 0.42
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Include
	op.FilterDescendantsInstances = { root.Parent or workspace }
	local at: CFrame? = nil
	for _, d in { w / 2 + 2.3, w / 2 + 3.9, w / 2 + 5.6 } do
		for _, s in { 1, -1 } do
			local guess = (face * CFrame.new(s * d, 4.7, 0)).Position
			local cf, ok = onWallWide(guess, n, PW, PH)
			if ok then
				local hits = workspace:GetPartBoundsInBox(cf * CFrame.new(0, 0, -(PD / 2 + 0.12)), Vector3.new(PW + 0.3, PH + 0.3, PD), op)
				local clear = true
				for _, h in hits do
					if h.Transparency < 0.95 then
						clear = false
						break
					end
				end
				if clear then
					at = cf
					break
				end
			end
		end
		if at then
			break
		end
	end
	local fb = (face * CFrame.new(w / 2 + 2.3, 4.7, 0)).Position
	local cf = at or CFrame.lookAt(fb, fb + n)
	local pm = model("Panel", m)
	-- (body back .02 off the face, bezel/screen/slot each proud of what they sit on: no shared planes)
	part("PanelBody", pm, Vector3.new(PW, PH, PD), cf * CFrame.new(0, 0, -(PD / 2 + 0.02)), DARK, METAL)
	local front = cf * CFrame.new(0, 0, -(PD + 0.02))
	part("Bezel", pm, Vector3.new(1.16, 0.82, 0.06), front * CFrame.new(0, 0.55, -0.03), STEEL, METAL)
	local scr = part("DoorScreen", pm, Vector3.new(1.0, 0.66, 0.04), front * CFrame.new(0, 0.55, -0.07), SCREEN_BG, SMOOTH)
	scr.CastShadow = false
	local g = Instance.new("SurfaceGui")
	g.Name = "DoorScreen"
	g.Face, g.LightInfluence, g.Brightness, g.MaxDistance = Enum.NormalId.Front, 0, 1.4, 70
	g.SizingMode, g.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 90
	local t = Instance.new("TextLabel")
	t.Name = "State"
	t.Size, t.Position = UDim2.fromScale(0.9, 0.5), UDim2.fromScale(0.05, 0.1)
	t.BackgroundTransparency, t.TextScaled, t.Font = 1, true, Enum.Font.Code
	t.Text, t.TextColor3 = "SEALED", SCREEN_INK
	t.Parent = g
	local sub = Instance.new("TextLabel")
	sub.Name = "Sub"
	sub.Size, sub.Position = UDim2.fromScale(0.9, 0.26), UDim2.fromScale(0.05, 0.64)
	sub.BackgroundTransparency, sub.TextScaled, sub.Font = 1, true, Enum.Font.Code
	sub.Text, sub.TextColor3, sub.TextTransparency = "OVERRIDE LOCKED", SCREEN_INK, 0.35
	sub.Parent = g
	g.Parent = scr
	-- the override slot: an amber surround, a dark throat
	part("SlotRim", pm, Vector3.new(0.78, 0.36, 0.06), front * CFrame.new(0, -0.32, -0.03), Color3.fromRGB(170, 120, 40), METAL)
	part("SlotThroat", pm, Vector3.new(0.6, 0.16, 0.04), front * CFrame.new(0, -0.32, -0.07), BLACK, SMOOTH)
	local strip = glow(part("StatusStrip", pm, Vector3.new(1.1, 0.08, 0.05), front * CFrame.new(0, -0.82, -0.03), SCREEN_INK, NEON))
	strip:SetAttribute("PanelStrip", hookName)
	for _, c in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do
		part("Screw", pm, Vector3.new(0.08, 0.08, 0.03), front * CFrame.new(c[1] * (PW / 2 - 0.13), c[2] * (PH / 2 - 0.13), -0.015), STEEL).CastShadow = false
	end
	-- the conduit: out of the box top, up 2.4 into a wall clip
	local topAt = (cf * CFrame.new(0, PH / 2, -0.2)).Position
	rod("Conduit", pm, topAt, topAt + Vector3.new(0, 2.4, 0), 0.22, Color3.fromRGB(60, 64, 70), METAL)
	part("ConduitClip", pm, Vector3.new(0.4, 0.14, 0.34), CFrame.lookAt(topAt + Vector3.new(0, 1.8, 0), topAt + Vector3.new(0, 1.8, 0) + n) * CFrame.new(0, 0, 0.02), STEEL, METAL)
	-- the prompt's anchor, a stride out from the screen (Services/Lab finds it by attr PanelFor)
	local pa = part("DoorPanel_" .. hookName, pm, Vector3.new(0.6, 0.6, 0.6), front * CFrame.new(0, 0.2, -0.6), DARK)
	pa.Transparency = 1
	pa:SetAttribute("PanelFor", hookName)
	return at ~= nil
end

-- cf: the opening's floor centre, LookVector into the zone it opens; w, h the opening; t the wall's thickness. A security
-- shutter gets a hazard frame; the staff side's swing doors (style "swing") a painted architrave + a STAFF ONLY plate.
-- Each face: the name of the area it leads into (a house plate, doorName), a status lamp (red shut / green open:
-- Services/LabLift) and a caged work lamp over it; a threshold band in the colour of the floor it lies on.
local function doorDress(name: string, cf: CFrame, w: number, h: number, t: number, attr: string, z: number, story: boolean, labels: { { string } }?, style: string?)
	local m = model("DoorFrame_" .. name, zroot(z))
	m:SetAttribute("Zone", z)
	for _, side in { -1, 1 } do -- -1 = the face toward the zone it opens (LookVector side), 1 = the buyer's face
		local face = cf * CFrame.new(0, 0, side * (t / 2 + 0.25))
		local n = cf.LookVector * -side -- out of this face, to its readers
		local col, label, key
		local fixed = labels and labels[if side < 0 then 1 else 2]
		for _, d in if fixed then {} else { 6, 10, 14 } do -- the area you walk INTO through this face (a door in a turned wall reaches further)
			col, label = areaAt(cf.Position + cf.LookVector * side * d + Vector3.new(0, 3, 0))
			if label ~= "" then
				break
			end
		end
		if label == "" and side > 0 then -- the zone it opens has no box: the door's own name
			local a = AREA[(string.gsub(name, "Door$", ""))]
			if a then
				label = a[2]
			end
		end
		if fixed then -- (an opening that is no zone door: the Wing stair's mouth)
			label, key = fixed[1], fixed[2]
		end
		assert(label ~= "", "[LabRework] door " .. name .. " has a face with no area name")
		if not key then
			for k, c in COL do
				if c == col then
					key = k
				end
			end
		end
		if style == "swing" then -- a painted timber architrave (the staff side reads domestic, not industrial)
			local ARCH = Color3.fromRGB(196, 188, 168)
			for _, e in { -1, 1 } do
				part("Architrave", m, Vector3.new(0.55, h + 0.55, 0.3), face * CFrame.new(e * (w / 2 + 0.27), (h + 0.55) / 2, 0), ARCH, SMOOTH)
				part("Plinth", m, Vector3.new(0.62, 0.9, 0.36), face * CFrame.new(e * (w / 2 + 0.27), 0.45, 0), Color3.fromRGB(150, 144, 128), SMOOTH)
			end
			part("Head", m, Vector3.new(w + 1.1, 0.55, 0.3), face * CFrame.new(0, h + 0.27, 0), ARCH, SMOOTH)
			part("Stop", m, Vector3.new(w, 0.12, 0.2), face * CFrame.new(0, h - 0.06, -side * 0.2), Color3.fromRGB(150, 144, 128), SMOOTH)
			if side > 0 then
				plate("StaffOnly", m, onWall((face * CFrame.new(w / 2 + 1.9, 6.2, 0)).Position, n), 2.4, 0.7, { "STAFF ONLY" }, nil, true)
			end
		else -- the hazard frame: two jambs + a header, yellow / black bands
			-- (map3 fix 3, user: the SPECIMEN WING door's "glitching part on its edges": stacked yellow / black blocks
			-- shared faces with each other, the header and the kit panels. Now one black body per member, its back .057
			-- off the wall face (an odd step, off the kit panels' planes), and yellow sleeves with gaps between them, each
			-- .035-.04 proud of what it wraps, its back hidden inside it: no two faces share a plane)
			local D, back = 0.5, 0.057
			m:SetAttribute("NoTidy", true) -- (a layered set: LabFit tidy moving one body .05 buried its sleeves)
			local zc = side * back -- (`face` is .25 out of the wall face; the body `back` further toward its reader)
			local HT = h + 0.7
			for _, e in { -1, 1 } do
				local x = e * (w / 2 + 0.31)
				part("Jamb", m, Vector3.new(0.7, h + 0.2, D), face * CFrame.new(x, (h + 0.2) / 2, zc), BLACK, SMOOTH)
				local nseg = math.max(3, math.floor(HT / 1.2))
				local seg = HT / nseg
				for i = 0, nseg - 1, 2 do
					local y0, y1 = i * seg + 0.06, math.min((i + 1) * seg - 0.02, h - 0.2)
					if y1 - y0 > 0.2 then
						part("JambBand", m, Vector3.new(0.78, y1 - y0, D + 0.01), face * CFrame.new(x, (y0 + y1) / 2, zc + side * 0.035), HAZ, SMOOTH)
					end
				end
			end
			local HW = w + 1.4
			part("Header", m, Vector3.new(HW + 0.04, 0.78, D + 0.01), face * CFrame.new(0, h + 0.35, zc + side * 0.035), BLACK, SMOOTH)
			local nh = math.max(3, math.floor(HW / 1.2))
			local seg = HW / nh
			for i = 1, nh - 1, 2 do
				local x0 = -HW / 2 + i * seg + 0.02
				part("HeaderBand", m, Vector3.new(seg - 0.04, 0.92, D + 0.01), face * CFrame.new(x0 + (seg - 0.04) / 2, h + 0.35, zc + side * 0.075), HAZ, SMOOTH)
			end
		end
		-- the name: a small house plate over the opening, on the wall's face
		local nameAt = (face * CFrame.new(0, h + 1.45, 0)).Position
		local headY = if style == "swing" then h + 0.27 else h + 0.35
		local onHead = CFrame.lookAt((face * CFrame.new(0, headY, 0)).Position + n * (if style == "swing" then 0.16 else 0.37), (face * CFrame.new(0, headY, 0)).Position + n * 2)
		local _, wallOver = onWall(nameAt, n)
		local sign = doorName(m, nameAt, n, label, key, nil, onHead)
		if not labels then -- the status lamp (red shut / green open: Services/LabLift); an opening has none
			local lw = if wallOver then onWall((sign.CFrame * CFrame.new(sign.Size.X / 2 + 0.6, 0, 0)).Position, n) else sign.CFrame * CFrame.new(sign.Size.X / 2 + 0.6, 0, 0.04)
			part("LampBase", m, Vector3.new(0.6, 0.6, 0.2), lw * CFrame.new(0, 0, -0.1), DARK, METAL)
			local lamp = part("StatusLamp", m, Vector3.new(0.42, 0.42, 0.42), lw * CFrame.new(0, 0, -0.34), RED, NEON, Enum.PartType.Ball)
			lamp.CastShadow = false
			lamp.Name = "LabLens_Glow_StatusLamp"
			lamp:SetAttribute(attr, name)
			local pl = Instance.new("PointLight")
			pl.Color, pl.Range, pl.Brightness = RED, 7, 1.0
			pl.Parent = lamp
			CollectionService:AddTag(lamp, "LabDoorLamp")
		end
		if story and side > 0 and attr == "Hook" then
			doorPanel(m, face, w, n, name)
		end
		-- a caged work lamp over the opening, left of the name (always on: emergency circuit)
		local lc = if wallOver then onWall((sign.CFrame * CFrame.new(-(sign.Size.X / 2 + 0.65), 0, 0)).Position, n) else sign.CFrame * CFrame.new(-(sign.Size.X / 2 + 0.65), 0, 0.04)
		part("LampBase", m, Vector3.new(0.7, 0.5, 0.25), lc * CFrame.new(0, 0, -0.125), DARK, METAL)
		local bulb = part("DoorLamp", m, Vector3.new(0.5, 0.36, 0.3), lc * CFrame.new(0, 0, -0.4), Color3.fromRGB(236, 214, 170), SMOOTH)
		bulb.CastShadow = false
		part("Cage", m, Vector3.new(0.06, 0.44, 0.06), lc * CFrame.new(0, 0, -0.58), STEEL)
		local sl = Instance.new("SpotLight")
		sl.Face, sl.Angle, sl.Range, sl.Brightness, sl.Color = Enum.NormalId.Bottom, 100, 14, 0.9, Color3.fromRGB(255, 190, 120)
		sl.Parent = bulb
		-- a threshold band in the colour of the floor it lies on (the area this face stands in), a stride out from the face
		local th = face * CFrame.new(0, 0, side * 1.4)
		local here = areaAt(th.Position + Vector3.new(0, 3, 0))
		-- (only on a floor: the cafe door's stair side is a flight 2+ below - the band floated there, map3 round 3)
		local below = workspace:Raycast(th.Position + Vector3.new(0, 1, 0), Vector3.new(0, -1.6, 0), floorParams)
		if below and math.abs(below.Position.Y - th.Position.Y) < 0.3 then
			stripe(z, (th * CFrame.new(-w / 2, 0, 0)).Position, (th * CFrame.new(w / 2, 0, 0)).Position, here, 0.5)
		end
	end
	return story
end

local function doors(Layout): number
	local n = 0
	for _, d in Layout.Doors do
		local cf = CFrame.new(d.pos[1], d.pos[2], d.pos[3]) * CFrame.Angles(0, math.rad(d.yaw), 0)
		doorDress(d.name, cf, d.w, d.h, 2, "Target", d.opens, false, nil, d.style)
		n += 1
	end
	for _, h in Layout.Hooks do
		if h.kind == "BlastDoorEast" or h.kind == "RodBayDoor" or h.kind == "ObsStair" then -- (LiftDoor: LabPolish's gate frame)
			local cf = CFrame.new(h.pos[1], h.pos[2], h.pos[3]) * CFrame.Angles(0, math.rad(h.yaw), 0)
			doorDress(h.name, cf, h.attrs.Width or 12, h.attrs.Height or 12, 2, "Hook", h.attrs.Opens or 0, true)
			n += 1
		end
	end
	return n
end

-- arrow signs: at pos, readable from the side its face normal n points to; each line = { target (or nil: no arrow),
-- name, colour key }. Hung from the ceiling (ceil) or wall / post mounted (ceil nil). Head height + lit (map3 haiku pass:
-- the first ones hung 11-27 studs up in dark shafts and nobody looked up).
local function arrowText(pos: Vector3, n: Vector3, target: Vector3?, label: string): string
	if not target then
		return label
	end
	local fwd = -n
	local right = fwd:Cross(Vector3.yAxis)
	local d = Vector3.new(target.X - pos.X, 0, target.Z - pos.Z).Unit
	local fr, rr = d:Dot(fwd), d:Dot(right)
	local arrow = if math.abs(rr) > 0.7 or fr < -0.3 then (if rr >= 0 then "  >" else "<  ") else "^ " -- (behind: turn)
	return if arrow == "<  " then arrow .. label else label .. " " .. arrow
end
-- a way sign: a house plate flat on a wall at a junction (map3 published review: "too many signs ... so in the way":
-- no hanging boards or blades; <= 3 per zone, door names apart). lines = { { target (nil: no arrow), name } }.
local function waySign(z: number, at: Vector3, n: Vector3, lines: { { any } }, w: number?)
	local m = model("WaySign", zroot(z))
	local txt = {}
	for _, ln in lines do
		table.insert(txt, arrowText(at, n, ln[1], ln[2]))
	end
	plate("WaySign", m, (onWallWide(at, n, w or 5.2, 0.85 * #lines + 0.3)), w or 5.2, 0.85 * #lines + 0.3, txt, lines[1][3])
	return m
end

-- the Decon hall's checkpoint bulkhead at x -66 (map3 haiku pass: 104 straight studs with nothing to remember): a
-- hazard portal across the hall and a lamp; no words on it (map3 published review: fewer signs)
local function bulkhead()
	local m = model("Checkpoint", zroot(2))
	m:SetAttribute("NoTidy", true)
	local x, z0, z1, H = -66, 185, 197, 13
	for _, z in { z0 + 1.6, z1 - 1.6 } do -- (proud of the walls' kit modules)
		for i = 0, 9 do
			part("Jamb", m, Vector3.new(1.4, H / 10, 1.2), CFrame.new(x, F + (i + 0.5) * H / 10, z), if i % 2 == 0 then HAZ else BLACK, SMOOTH)
		end
	end
	part("Header", m, Vector3.new(1.4, 1.6, z1 - z0), CFrame.new(x, F + H + 0.8, (z0 + z1) / 2), DARK, METAL)
	for i = 0, 7 do
		part("HeaderBand", m, Vector3.new(1.5, 0.56, (z1 - z0) / 8), CFrame.new(x, F + H - 0.32, z0 + (i + 0.5) * (z1 - z0) / 8), if i % 2 == 0 then HAZ else BLACK, SMOOTH)
	end
	local sl = Instance.new("SpotLight")
	sl.Face, sl.Angle, sl.Range, sl.Brightness, sl.Color = Enum.NormalId.Bottom, 110, 18, 1.2, Color3.fromRGB(200, 240, 255)
	sl.Parent = part("Lamp", m, Vector3.new(1.0, 0.3, 4), CFrame.new(x, F + H - 0.65, 191), Color3.fromRGB(220, 232, 236), SMOOTH)
	stripe(2, Vector3.new(x - 0.9, F, z0 + 1.2), Vector3.new(x - 0.9, F, z1 - 1.2), HAZ, 0.4)
	stripe(2, Vector3.new(x + 0.9, F, z0 + 1.2), Vector3.new(x + 0.9, F, z1 - 1.2), HAZ, 0.4)
end

local function wayfinding()
	local y = F
	-- route lines in the DESTINATION's colour (follow green to the Wing, orange to Power, white to the quarters), plus
	-- the area-colour runs inside the rooms. Power is two bought doors on: Decon -> the staff doors -> the Staff Hall's
	-- power door (map3 published review: "power is found way too early")
	local runs = {
		-- green: spawn -> along the north hall -> round the U-turn -> the south hall -> the Wing stair's mouth
		{ 2, Vector3.new(-28, y, 191.9), Vector3.new(-97.4, y, 191.9), "wing" }, { 2, Vector3.new(-97.4, y, 191.9), Vector3.new(-97.4, y, 159.6), "wing" },
		{ 2, Vector3.new(-97.4, y, 159.6), Vector3.new(-40, y, 159.6), "wing" }, { 2, Vector3.new(-40, y, 159.6), Vector3.new(-40, y, 162.4), "wing" },
		-- white + orange side by side: spawn -> Decon Control -> the staff doors -> up the Staff Hall
		{ 2, Vector3.new(-28, y, 190.1), Vector3.new(-119.2, y, 190.1), "power" }, { 2, Vector3.new(-119.2, y, 190.1), Vector3.new(-119.2, y, 216.4), "power" },
		{ 2, Vector3.new(-115.6, y, 192.2), Vector3.new(-115.6, y, 216.4), "quarters" },
		{ 8, Vector3.new(-119.2, y, 220), Vector3.new(-119.2, y, 266), "power" }, { 8, Vector3.new(-119.2, y, 266), Vector3.new(-123.6, y, 266), "power" },
		{ 8, Vector3.new(-115.6, y, 220), Vector3.new(-115.6, y, 300), "quarters" }, { 8, Vector3.new(-116, y, 302), Vector3.new(-116, y, 391) },
		{ 8, Vector3.new(-80, y, 453), Vector3.new(-62, y, 453) }, { 5, Vector3.new(118, y, 393), Vector3.new(118, y, 434) },
		{ 10, Vector3.new(-127, y, 266), Vector3.new(-168, y, 266), "power" }, { 10, Vector3.new(-168, y, 266), Vector3.new(-168, y, 250.75), "power" },
		{ 10, Vector3.new(-168, y, 250.75), Vector3.new(-176.5, y, 250.75), "power" },
	}
	for _, r in runs do
		local col = if r[4] then COL[r[4]] else areaAt(r[2] + Vector3.new(0, 3, 0))
		stripe(r[1], r[2], r[3], col)
	end
	-- way signs: two in the whole lab (the junctions where you choose); every door + opening names where it leads
	waySign(2, Vector3.new(-84, F + 7.4, 197), Vector3.new(0, 0, -1), { { Vector3.new(-98, F, 170), "SPECIMEN WING", "wing" }, { Vector3.new(-117, F, 205), "STAFF QUARTERS", "quarters" } }, 5.4)
	waySign(3, Vector3.new(-52, -66 + 7.4, 203), Vector3.new(0, 0, 1), { { Vector3.new(76, -66, 268), "CAFETERIA", "cafe" } }, 4.2)
	-- names over openings (no door in them): the Wing stair's mouth, the cafe stair's foot, the quarters' rooms, the lift room
	doorDress("WingStair", CFrame.new(-46, F, 159) * CFrame.Angles(0, math.rad(270), 0), 9.6, 12, 0.6, "Opening", 2, false,
		{ { "DECON HALLS", "decon" }, { "SPECIMEN WING  (DOWN)", "wing" } })
	local nm = model("OpeningNames", zroot(8))
	doorName(nm, Vector3.new(-116, F + 13.2, 392), Vector3.new(0, 0, -1), "VAULT CELL LIFT", "vault")
	doorName(nm, Vector3.new(-116, F + 13.2, 394), Vector3.new(0, 0, 1), "STAFF QUARTERS", "quarters")
	doorName(nm, Vector3.new(-128, F + 11.2, 314), Vector3.new(1, 0, 0), "DORMITORY", "quarters")
	doorName(nm, Vector3.new(-158, F + 10.2, 376), Vector3.new(1, 0, 0), "SHOWERS", "quarters")
	doorName(nm, Vector3.new(-101, F + 9, 300), Vector3.new(0, 0, 1), "CANTEEN", "quarters")
	doorName(model("OpeningNames", zroot(3)), Vector3.new(76, -48.4, 270), Vector3.new(0, 0, -1), "CAFETERIA  (UP)", "cafe")
	bulkhead()
end

------------------------------------------------------------------------------------------------------- power station
local function turbine(z: number, at: Vector3)
	local m = model("Turbine", zroot(z))
	local PAINT, PAINT2 = Color3.fromRGB(86, 96, 84), Color3.fromRGB(64, 72, 66)
	local c = CFrame.new(at) -- axis along X
	solid(part("Plinth", m, Vector3.new(26, 1.6, 11), c * CFrame.new(0, 0.8, 0), DARK, DIAMOND))
	for _, e in { -1, 1 } do
		part("PlinthBand", m, Vector3.new(26.1, 0.5, 0.1), CFrame.new(at.X, F + 1.3, at.Z + e * 5.52), HAZ, SMOOTH)
	end
	local cy = F + 1.6 + 5.4
	solid(part("Housing", m, Vector3.new(20, 10.4, 10.4), CFrame.new(at.X, cy, at.Z), PAINT, METAL, CYL))
	for i = -2, 2 do
		part("Rib", m, Vector3.new(0.7, 11.2, 11.2), CFrame.new(at.X + i * 4.4, cy, at.Z), PAINT2, METAL, CYL)
	end
	solid(part("Generator", m, Vector3.new(7, 9.6, 9.6), CFrame.new(at.X - 13, cy - 0.4, at.Z), Color3.fromRGB(70, 74, 80), METAL))
	part("GenGrille", m, Vector3.new(0.1, 6, 7), CFrame.new(at.X - 16.55, cy, at.Z), BLACK, DIAMOND)
	part("Cone", m, Vector3.new(3, 8, 8), CFrame.new(at.X + 11.5, cy, at.Z), STEEL, METAL, CYL)
	part("Hub", m, Vector3.new(1.4, 3, 3), CFrame.new(at.X + 13.6, cy, at.Z), DARK, METAL, CYL)
	glow(part("Status", m, Vector3.new(0.1, 0.5, 4), CFrame.new(at.X - 16.56, cy + 3.8, at.Z), Color3.fromRGB(255, 150, 60)), true)
	-- the exhaust up to the roof, the conduit along the floor to the breaker wall (x -178)
	rod("Stack", m, Vector3.new(at.X + 4, cy + 5, at.Z), Vector3.new(at.X + 4, -6, at.Z), 2.6, STEEL)
	rod("StackBand", m, Vector3.new(at.X + 4, cy + 9, at.Z), Vector3.new(at.X + 4, cy + 9.6, at.Z), 3.0, HAZ, SMOOTH)
	local gx = at.X - 16.5
	rod("Conduit", m, Vector3.new(gx, F + 0.7, at.Z + 3), Vector3.new(-177.8, F + 0.7, at.Z + 3), 1.1, Color3.fromRGB(60, 60, 58))
	rod("ConduitUp", m, Vector3.new(-177.8, F + 0.7, at.Z + 3), Vector3.new(-177.8, F + 9.5, at.Z + 3), 1.1, Color3.fromRGB(60, 60, 58))
end

-- the backup power: the ONE power box every map uses (Build/PowerBox, as BuildBlackwell places it; map3 published
-- review: "power needs to be our power model we already have across other maps") on the station's E wall, the
-- PowerSwitch hook moved onto its prompt spot (Services/Lab's "BACKUP POWER" prompt; Services/LabLift throws its lever
-- when LabPower leaves "off"), a conduit up the wall from it and one plate over it
local function powerBox(level: Instance, hook: BasePart?): string
	local z0 = hook and hook.Position.Z or 250.75
	-- the bay behind it is cleared of LabPolish's wall devices (a cabinet + a hose box stood behind the box)
	local polish = level.Structure:FindFirstChild("LabPolish")
	for _, d in polish and polish:GetDescendants() or {} do
		if d:IsA("Model") and d.Name == "WallDevice" and d.Parent then
			local p = d:GetPivot().Position
			if p.X < -175 and math.abs(p.Z - z0) < 7.5 then
				d:Destroy()
			end
		end
	end
	local m = model("PowerStation", zroot(10))
	local face = onWall(Vector3.new(-179.5, F + 5, z0), Vector3.new(1, 0, 0), 0)
	local frame = CFrame.lookAt(Vector3.new(face.X, F, z0), Vector3.new(face.X + 1, F, z0))
	local ok, err = pcall(function()
		local PowerBox = require(game:GetService("ServerScriptService").Server.Build.PowerBox)
		PowerBox.place(frame, m)
		if hook then
			local cf, size = PowerBox.spot(frame)
			hook.CFrame, hook.Size = cf, size
		end
	end)
	for k = 0, 1 do
		rod("Conduit", m, Vector3.new(face.X + 0.25, F + 8.2, z0 - 0.6 + k * 1.2), Vector3.new(face.X + 0.25, F + 22, z0 - 0.6 + k * 1.2), 0.3, Color3.fromRGB(64, 66, 64))
	end
	plate("PowerPlate", m, onWall(Vector3.new(-179.5, F + 10.6, z0), Vector3.new(1, 0, 0)), 4.6, 0.9, { "BACKUP POWER" }, "power", true)
	return if ok then "power box" else "power box FAILED " .. tostring(err)
end

----------------------------------------------------------------------------------------------------- staff quarters
local function bunk(m: Model, cf: CFrame) -- cf: the bunk's centre on the floor, its length along local Z
	local FR, MAT, BL = Color3.fromRGB(70, 76, 80), Color3.fromRGB(184, 182, 170), Color3.fromRGB(84, 104, 94) -- (cloth = SmoothPlastic: the Look turns Fabric to gravel)
	for _, ex in { -1.5, 1.5 } do
		for _, ez in { -3.4, 3.4 } do
			part("Post", m, Vector3.new(0.25, 6.4, 0.25), cf * CFrame.new(ex, 3.2, ez), FR)
		end
	end
	for _, y in { 1.2, 4.4 } do
		solid(part("Frame", m, Vector3.new(3.2, 0.3, 7), cf * CFrame.new(0, y, 0), FR))
		part("Mattress", m, Vector3.new(2.9, 0.5, 6.6), cf * CFrame.new(0, y + 0.4, 0), MAT, SMOOTH)
		part("Blanket", m, Vector3.new(3.0, 0.12, 4.2), cf * CFrame.new(0, y + 0.66, 1.1) * CFrame.Angles(math.rad(1.5), 0, 0), BL, SMOOTH)
		part("Pillow", m, Vector3.new(2.2, 0.4, 1.0), cf * CFrame.new(0, y + 0.8, -2.6), Color3.fromRGB(196, 194, 184), SMOOTH)
	end
	part("GuardRail", m, Vector3.new(0.15, 0.15, 6.8), cf * CFrame.new(1.5, 5.6, 0), FR)
	-- one collider box for the whole bunk (only the frames collided: the posts + ladder let you walk into its ends, pass 1 C6)
	local col = solid(part("BunkCollider", m, Vector3.new(3.4, 6.4, 7.2), cf * CFrame.new(0, 3.2, 0), FR))
	col.Transparency = 1
	for i = 0, 3 do
		part("Ladder", m, Vector3.new(0.15, 0.12, 1.0), cf * CFrame.new(1.55, 1.8 + i * 0.85, 2.8), FR)
	end
end

-- a barricade window's landing: its bay + 1 a side, 5 deep either side of its wall (zombies climb in there: lab_routes
-- WIN_LANDING; map3 fix 3, a moved window landed on the dorm bunks)
local function inLanding(Layout, p: Vector3, r: number): boolean
	for _, w in Layout.Windows or {} do
		local alongZ = math.abs(math.sin(math.rad(w.yaw or 0))) > 0.7
		local u, v = if alongZ then p.Z else p.X, if alongZ then p.X - w.pos[1] else p.Z - w.pos[3]
		if u > w.bay[1] - 1 - r and u < w.bay[2] + 1 + r and math.abs(v) < 5 + r and math.abs(p.Y - w.pos[2]) < 8 then
			return true
		end
	end
	return false
end

local function quarters(Layout)
	local m = model("Bunks", zroot(8))
	for _, z in { 318, 325.5, 333, 340.5, 348 } do
		for _, x in { -175.4, -152 } do -- (posts .3 clear of the kit wall's face: pass 1 Z15)
			if not inLanding(Layout, Vector3.new(x, F, z), 3.6) then
				bunk(m, CFrame.new(x, F, z) * CFrame.Angles(0, math.rad(90), 0))
			end
		end
	end
	-- the shower cell (x -180..-160, z 364..392, walls to the ceiling): tiled floor + a tiled dado on its walls, three
	-- stalls on the E wall between full partitions (7.6 tall, floor to rail), heads + pipes, drains, and ONE curtain rail
	-- across the stall fronts from the S wall to the last partition, carried on the partitions and two drop rods to
	-- the ceiling (map3 published review: "showers rack needs fixing its floating and in wrong POS")
	local s = model("Showers", zroot(8))
	local TILE, PART = Color3.fromRGB(176, 182, 178), Color3.fromRGB(150, 160, 156)
	part("TileFloor", s, Vector3.new(19.8, 0.06, 27.8), CFrame.new(-170, F + 0.03, 378), Color3.fromRGB(150, 156, 152), Enum.Material.CeramicTiles)
	local _ = TILE -- (its walls: the kit dressing, lab_dress)
	local D, Z0, Z1, RX = 5.4, 364, 382, -174.4 -- stall depth from the E wall (x -180), the stalls' span, the rail line
	local wide = (Z1 - Z0) / 3
	for i = 1, 3 do
		local z = Z0 + (i - 0.5) * wide
		part("Pipe", s, Vector3.new(0.25, 7.5, 0.25), CFrame.new(-179.6, F + 3.9, z), STEEL)
		part("Arm", s, Vector3.new(1.2, 0.2, 0.2), CFrame.new(-179.0, F + 7.6, z), STEEL)
		part("Head", s, Vector3.new(0.3, 0.9, 0.9), CFrame.new(-178.4, F + 7.45, z) * CFrame.Angles(0, 0, math.rad(-20)), STEEL, METAL, CYL)
		part("Valve", s, Vector3.new(0.3, 0.6, 0.6), CFrame.new(-179.55, F + 4, z), Color3.fromRGB(120, 124, 120), METAL, CYL)
		part("Drain", s, Vector3.new(0.05, 0.8, 0.8), CFrame.new(-177.2, F + 0.07, z) * CFrame.Angles(0, 0, math.rad(90)), BLACK, DIAMOND, CYL)
		solid(part("Partition", s, Vector3.new(D, 7.6, 0.18), CFrame.new(-180 + D / 2, F + 3.8, Z0 + i * wide), PART, SMOOTH)) -- (a wall: it collides, pass 1 C4)
		part("PartitionCap", s, Vector3.new(D, 0.12, 0.26), CFrame.new(-180 + D / 2, F + 7.66, Z0 + i * wide), STEEL)
		-- the curtain of this stall, half drawn (bunched to one side), on rings
		for k = 0, 2 do
			local cz = Z0 + (i - 1) * wide + 0.5 + k * 0.55
			part("Curtain", s, Vector3.new(0.1, 6.0, 0.62), CFrame.new(RX, F + 4.25, cz) * CFrame.Angles(0, math.rad(if k % 2 == 0 then 14 else -14), 0), Color3.fromRGB(150, 168, 170), SMOOTH)
			part("Ring", s, Vector3.new(0.05, 0.3, 0.3), CFrame.new(RX, F + 7.35, cz), STEEL, METAL, CYL)
		end
	end
	part("CurtainRail", s, Vector3.new(0.14, 0.14, Z1 - Z0), CFrame.new(RX, F + 7.35, (Z0 + Z1) / 2), STEEL)
	for _, z in { Z0 + wide, Z0 + 2 * wide } do -- (drop rods to the ceiling at the partitions: the rail is carried, not hung in air)
		rod("DropRod", s, Vector3.new(RX, F + 7.4, z), Vector3.new(RX, HR, z), 0.1, STEEL)
	end
end

----------------------------------------------------------------------------------------------------- vault cell lift
-- the Vault Cell's power feeds (map3 fix 3, user: "needs wires connecting up to it loosely across the floor to give it that
-- important factor"): heavy cables from junction boxes / a breaker on the pit's back walls (behind the machine: never the
-- lift landing, the vent or the machine's front), laid loose on the floor in S-curves of short flat segments, a slack loop
-- on two of them, a collar where each plugs into the machine's base. Render-only (no collide / query / touch).
local function powerFeeds(spot: BasePart?, sp: Vector3)
	local PITF = -66
	local yaw = if spot then spot.Orientation.Y else 0
	-- the machine's frame as Services/VaultCell builds it (the spot turned 180: its front = -Z of this frame)
	local M = CFrame.new(sp.X, PITF, sp.Z) * CFrame.Angles(0, math.rad(yaw) + math.pi, 0)
	local feeds = model("VaultFeeds", zroot(8))
	local RUBBER, SLEEVE_Y, SLEEVE_R = Color3.fromRGB(26, 26, 28), Color3.fromRGB(196, 150, 40), Color3.fromRGB(140, 32, 28)
	-- (source on the wall, its normal into the pit, cable dia, sleeve colour, the plug's spot on the base in M's frame, slack;
	-- plugs in the same angular order round the machine as their sources: the runs never cross)
	local SRC = {
		{ Vector3.new(-134, PITF + 3.4, 405), Vector3.new(1, 0, 0), 0.8, SLEEVE_Y, Vector3.new(1.4, 0.3, 1.9), false, "Breaker" },
		{ Vector3.new(-134, PITF + 3.0, 414), Vector3.new(1, 0, 0), 0.6, nil, Vector3.new(2.7, 0.35, 1.0), true, "Junction" },
		{ Vector3.new(-134, PITF + 3.0, 426), Vector3.new(1, 0, 0), 0.55, SLEEVE_R, Vector3.new(2.7, 0.3, -0.6), false, "Junction" },
		{ Vector3.new(-126, PITF + 3.0, 400), Vector3.new(0, 0, 1), 0.7, nil, Vector3.new(-1.4, 0.35, 1.9), true, "Junction" },
		{ Vector3.new(-120, PITF + 3.0, 400), Vector3.new(0, 0, 1), 0.5, nil, Vector3.new(-2.7, 0.3, 0.4), false, "Junction" },
	}
	local n = 0
	local function seg(a: Vector3, b: Vector3, d: number, col: Color3)
		local p = rod("Cable", feeds, a, b, d, col, Enum.Material.SmoothPlastic)
		p.CastShadow = false
		n += 1
	end
	for k, f in SRC do
		local at, nrm, d, sleeve, plug, slack, kind = f[1], f[2], f[3], f[4], f[5], f[6], f[7]
		local wall = onWall(at, nrm, 0.02)
		local box = wall.Position
		local big = kind == "Breaker"
		local bw, bh = if big then 2.4 else 1.4, if big then 3.0 else 1.8
		local bcf = CFrame.lookAt(box + nrm * 0.3, box + nrm * 1.3)
		part(kind, feeds, Vector3.new(bw, bh, 0.6), bcf, Color3.fromRGB(70, 76, 72), METAL)
		part(kind .. "Door", feeds, Vector3.new(bw - 0.3, bh - 0.3, 0.06), bcf * CFrame.new(0, 0, -0.32), Color3.fromRGB(84, 90, 86), METAL)
		part(kind .. "Tag", feeds, Vector3.new(0.5, 0.3, 0.04), bcf * CFrame.new(0, bh / 2 - 0.35, -0.36), HAZ, SMOOTH)
		-- the conduit drop from the box's bottom to the floor, then a gland where the cable leaves it
		local dropTop = (bcf * CFrame.new(0, -bh / 2, 0)).Position
		local foot = Vector3.new(dropTop.X, PITF, dropTop.Z)
		rod("Drop", feeds, dropTop, foot + Vector3.new(0, d * 0.5 + 0.35, 0), d + 0.12, Color3.fromRGB(60, 64, 66), METAL)
		part("Gland", feeds, Vector3.new(d + 0.35, 0.35, d + 0.35), CFrame.new(foot + Vector3.new(0, d * 0.5 + 0.2, 0)), DARK, METAL)
		-- the run: a cubic curve from the gland out along the wall's normal to the plug, bowed sideways (an S), flat on the floor
		local plugW = (M * CFrame.new(plug)).Position
		local outDir = (plugW - M.Position) * Vector3.new(1, 0, 1)
		outDir = if outDir.Magnitude > 0.01 then outDir.Unit else nrm
		local endP = Vector3.new(plugW.X, PITF, plugW.Z) + outDir * 0.5
		local p0 = Vector3.new(foot.X, PITF, foot.Z)
		local L = (endP - p0).Magnitude
		local side = Vector3.new(-nrm.Z, 0, nrm.X) * (if k % 2 == 0 then 1 else -1)
		local c1 = p0 + nrm * (L * 0.35) + side * 2.2
		local c2 = endP + outDir * (L * 0.35) - side * 2.0
		local pts = {}
		local steps = math.max(8, math.floor(L / 1.6))
		for i = 0, steps do
			local t = i / steps
			local u = 1 - t
			local q = p0 * u * u * u + c1 * 3 * u * u * t + c2 * 3 * u * t * t + endP * t * t * t
			table.insert(pts, Vector3.new(q.X, PITF + d / 2 + 0.01 + (k - 1) * 0.004, q.Z))
		end
		-- a slack loop two thirds of the way along: a flat ring beside the run (it laps the run where it closes)
		for i = 1, #pts - 1 do
			local a, b = pts[i], pts[i + 1]
			local col = if sleeve and (i <= 2 or i >= #pts - 2) then sleeve else RUBBER
			seg(a, b + (b - a).Unit * (d * 0.45), d, col) -- (overlapped a little: no seam at the joints)
			if slack and i == math.floor(#pts * 0.66) then
				local dir = (b - a).Unit
				local lat = Vector3.new(-dir.Z, 0, dir.X)
				local cen = b + lat * 1.1
				local prev = nil
				for j = 0, 10 do
					local t = j / 10 * math.pi * 2
					local q = cen + (-lat * math.cos(t) + dir * math.sin(t)) * 1.1
					q = Vector3.new(q.X, PITF + d / 2 + 0.01 + d * 0.98 * (j / 10), q.Z) -- (rising over the run where it crosses itself)
					if prev then
						seg(prev, q + (q - prev).Unit * (d * 0.4), d, RUBBER)
					end
					prev = q
				end
			end
		end
		-- the plug: a collar on the base + a strain-relief sleeve
		local last = pts[#pts]
		local into = (Vector3.new(plugW.X, last.Y, plugW.Z) - last)
		into = if into.Magnitude > 0.01 then into.Unit else -outDir
		rod("Plug", feeds, last, Vector3.new(plugW.X, last.Y, plugW.Z), d + 0.2, DARK, METAL)
		part("Collar", feeds, Vector3.new(0.3, d + 0.5, d + 0.5), CFrame.lookAt(Vector3.new(plugW.X, last.Y, plugW.Z) - into * 0.15, Vector3.new(plugW.X, last.Y, plugW.Z) + into) * CFrame.Angles(0, math.rad(90), 0), HAZ, METAL, Enum.PartType.Cylinder)
	end
	for _, p in feeds:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		end
	end
	return n
end

local function vaultLift(level: Instance, hook: BasePart?, spot: BasePart?)
	-- (map3 published review: "dont have stairs just elevator that needs the power and another sort of mini game to unlock
	-- the elevator ... make the elevator look better its super poor quality") the shaft: guide rails + a moving counterweight
	-- on the pit's W wall, posts + a head frame, motor + drum; the car: a freight cage (Services/LabLift rides it).
	local cx, cz = -106, 435
	local W = 9
	if hook then
		cx, cz = hook.Position.X, hook.Position.Z
		W = hook:GetAttribute("Width") or W
	end
	local m = model("VaultShaft", zroot(8))
	local VIO = COL.vault
	local FRAME, PANEL = Color3.fromRGB(64, 66, 74), Color3.fromRGB(78, 80, 86)
	local WALLX = -100 -- the pit's W wall face (the shaft's back)
	local PO = W / 2 + 0.55
	-- the shaft: 4 posts from the pit floor to +14 over the deck (the back two against the wall), a head frame
	for _, ex in { -1, 1 } do
		for _, ez in { -1, 1 } do
			local x, z = if ex > 0 then WALLX - 0.5 else cx - PO, cz + ez * PO
			solid(part("Post", m, Vector3.new(0.9, F + 14 - PITF, 0.9), CFrame.new(x, (F + 14 + PITF) / 2, z), FRAME, METAL))
			for i = 0, 5 do -- a hazard collar at the pit floor
				part("Chevron", m, Vector3.new(1.0, 0.5, 1.0), CFrame.new(x, PITF + 0.35 + i * 0.5, z), if i % 2 == 0 then HAZ else BLACK, SMOOTH)
			end
		end
	end
	local x0, x1 = cx - PO, WALLX - 0.5
	for _, ez in { -1, 1 } do
		part("HeadBeam", m, Vector3.new(x1 - x0 + 0.9, 0.9, 0.9), CFrame.new((x0 + x1) / 2, F + 14, cz + ez * PO), FRAME, METAL)
	end
	for _, x in { x0, x1 } do
		part("HeadBeamZ", m, Vector3.new(0.9, 0.9, 2 * PO), CFrame.new(x, F + 14, cz), FRAME, METAL)
	end
	part("MotorBed", m, Vector3.new(x1 - x0, 0.4, 3.6), CFrame.new((x0 + x1) / 2, F + 14.65, cz), DARK, DIAMOND)
	part("Motor", m, Vector3.new(3, 2.2, 2.6), CFrame.new(cx - 1.5, F + 15.95, cz), Color3.fromRGB(52, 70, 62), METAL)
	part("MotorFins", m, Vector3.new(3.1, 1.6, 2.7), CFrame.new(cx - 1.5, F + 15.95, cz), DARK, DIAMOND)
	part("Drum", m, Vector3.new(4.4, 1.8, 1.8), CFrame.new(cx + 1.6, F + 15.75, cz), STEEL, METAL, CYL)
	part("Brake", m, Vector3.new(0.8, 2.2, 2.2), CFrame.new(cx + 4.1, F + 15.75, cz), HAZ, SMOOTH, CYL)
	for _, ex in { -1, 1 } do
		-- the hoist ropes: drum -> the car's crosshead (Services/LabLift keeps their foot on the car while it rides)
		local cab = part("Cable", m, Vector3.new(0.14, F + 14.4 - (F + CAGE), 0.14), CFrame.new(cx + ex * 1.2, (F + 14.4 + F + CAGE) / 2, cz), BLACK)
		cab:SetAttribute("Top", F + 14.4)
		CollectionService:AddTag(cab, "LabLiftCable")
	end
	-- the guide rails (T-section) + the counterweight between them on the W wall (it rides opposite the car: LabLift)
	for _, ez in { -1, 1 } do
		local z = cz + ez * 2.9
		part("RailWeb", m, Vector3.new(0.5, F + 14 - PITF, 0.14), CFrame.new(WALLX - 0.31, (F + 14 + PITF) / 2, z), STEEL, METAL)
		part("RailFlange", m, Vector3.new(0.12, F + 14 - PITF, 0.6), CFrame.new(WALLX - 0.08, (F + 14 + PITF) / 2, z), STEEL, METAL)
		for y = PITF + 2, F + 12, 4.5 do
			part("RailBracket", m, Vector3.new(0.3, 0.4, 1.0), CFrame.new(WALLX - 0.13, y, z), DARK, METAL)
		end
	end
	local cw = model("Counterweight", m)
	local cwFoot = PITF + 1.2
	local cwc = CFrame.new(WALLX - 0.72, cwFoot + 2.2, cz)
	part("CwFrame", cw, Vector3.new(0.9, 4.4, 4.6), cwc, DARK, METAL)
	for k = -3, 3 do
		part("CwBlock", cw, Vector3.new(0.98, 0.5, 4.2), cwc * CFrame.new(0, k * 0.58, 0), Color3.fromRGB(86, 82, 76), METAL)
	end
	part("CwBand", cw, Vector3.new(1.06, 0.4, 4.68), cwc * CFrame.new(0, 1.96, 0), HAZ, SMOOTH)
	cw.WorldPivot = cwc
	cw:SetAttribute("Low", cwFoot + 2.2)
	cw:SetAttribute("High", F + 9)
	CollectionService:AddTag(cw, "LabLiftCounterweight")
	local cr = part("CwRope", m, Vector3.new(0.12, 1, 0.12), CFrame.new(WALLX - 0.72, F + 10, cz), BLACK)
	cr:SetAttribute("Top", F + 14.4)
	CollectionService:AddTag(cr, "LabLiftCwRope")
	cr.Size = Vector3.new(0.12, F + 14.4 - (cwFoot + 4.4), 0.12)
	cr.CFrame = CFrame.new(WALLX - 0.72, (F + 14.4 + cwFoot + 4.4) / 2, cz)
	local sl = Instance.new("SpotLight")
	sl.Face, sl.Angle, sl.Range, sl.Brightness, sl.Color = Enum.NormalId.Bottom, 70, 40, 1.2, Color3.fromRGB(220, 210, 255)
	sl.Parent = part("ShaftLamp", m, Vector3.new(1.6, 0.3, 1.0), CFrame.new(cx, F + 13.4, cz - PO + 0.6), Color3.fromRGB(226, 220, 236), SMOOTH)
	-- the car (Structure.VaultLiftCar: Services/LabLift unanchors + rides it; built at the top, its floor flush with the deck)
	local old = level.Structure:FindFirstChild("VaultLiftCar")
	if old then
		old:Destroy()
	end
	local car = Instance.new("Model")
	car.Name = "VaultLiftCar"
	local CH, hw = CAGE, W / 2 - 0.35
	-- (a .3 floor: at the bottom stop it rests ON the pit floor, its top .3 over it)
	local base = solid(part("Floor", car, Vector3.new(W - 0.3, 0.3, W - 0.3), CFrame.new(cx, F - 0.15, cz), Color3.fromRGB(74, 74, 78), DIAMOND))
	base.CanTouch = true
	car.PrimaryPart = base
	part("Skirt", car, Vector3.new(W - 0.2, 0.7, W - 0.2), CFrame.new(cx, F - 0.65, cz), FRAME, METAL)
	for _, ez in { -1, 1 } do -- the hazard-edged floor plate on the two open faces (chevron blocks)
		local n = 9
		for k = 0, n - 1 do
			part("EdgeBand", car, Vector3.new((W - 0.6) / n, 0.05, 0.5), CFrame.new(cx - (W - 0.6) / 2 + (k + 0.5) * (W - 0.6) / n, F + 0.025, cz + ez * (hw - 0.3)), if k % 2 == 0 then HAZ else BLACK, SMOOTH)
		end
	end
	-- frame: box-section corner posts, top + bottom rings, gussets in every top / bottom corner of the side frames
	for _, ex in { -1, 1 } do
		for _, ez in { -1, 1 } do
			part("CagePost", car, Vector3.new(0.36, CH, 0.36), CFrame.new(cx + ex * hw, F + CH / 2, cz + ez * hw), FRAME, METAL)
		end
		part("CageTopX", car, Vector3.new(0.3, 0.36, 2 * hw), CFrame.new(cx + ex * hw, F + CH, cz), FRAME, METAL)
		part("CageTopZ", car, Vector3.new(2 * hw, 0.36, 0.3), CFrame.new(cx, F + CH, cz + ex * hw), FRAME, METAL)
		for _, ez in { -1, 1 } do
			for _, yy in { F + CH - 0.75, F + 0.95 } do
				local up = if yy > F + 2 then 1 else -1
				part("Gusset", car, Vector3.new(0.24, 0.26, 1.4), CFrame.new(cx + ex * hw, yy, cz + ez * (hw - 0.55)) * CFrame.Angles(math.rad(45 * ez * up), 0, 0), FRAME, METAL)
			end
		end
		-- a mesh side: a solid kick plate, then a weld-mesh panel (bars both ways) in a channel frame
		solid(part("Kick", car, Vector3.new(0.14, 1.3, 2 * hw), CFrame.new(cx + ex * hw, F + 0.65, cz), PANEL, DIAMOND))
		part("KickBand", car, Vector3.new(0.32, 0.26, 2 * hw - 0.1), CFrame.new(cx + ex * hw, F + 1.22, cz), HAZ, SMOOTH) -- (its foot .05 over the kick's top, ends in: Z13)
		local nb = 15
		for k = 1, nb do
			part("MeshV", car, Vector3.new(0.06, CH - 1.6, 0.06), CFrame.new(cx + ex * hw, F + 1.3 + (CH - 1.6) / 2, cz - hw + k * 2 * hw / (nb + 1)), STEEL)
		end
		for y = F + 2.1, F + CH - 0.4, 0.8 do
			part("MeshH", car, Vector3.new(0.06, 0.06, 2 * hw), CFrame.new(cx + ex * hw, y, cz), STEEL)
		end
		for _, y in { F + 1.33, F + CH / 2 + 0.6 } do
			part("Channel", car, Vector3.new(0.44, 0.24, 2 * hw), CFrame.new(cx + ex * hw, y, cz), FRAME, METAL)
		end
		local col = solid(part("SideCol", car, Vector3.new(0.3, CH - 1.3, 2 * hw), CFrame.new(cx + ex * hw, F + 1.3 + (CH - 1.3) / 2, cz), STEEL))
		col.Transparency = 1
	end
	-- the gates on the open faces (+Z: the way in at the top, -Z: out at the bottom): a folding lattice, SHUT (full
	-- width + a collider) or OPEN (folded against the -X post); Services/LabLift shows one set: shut while it rides
	for _, ez in { -1, 1 } do
		local g = model(if ez > 0 then "GateN" else "GateS", car)
		g:SetAttribute("Face", ez)
		CollectionService:AddTag(g, "LabLiftCarGate")
		local z = cz + ez * (hw - 0.05)
		local shut = model("Shut", g)
		local nb = 11
		for k = 0, nb do
			part("Bar", shut, Vector3.new(0.08, CH - 0.9, 0.05), CFrame.new(cx - hw + 0.2 + k * (2 * hw - 0.4) / nb, F + 0.45 + (CH - 0.9) / 2, z), STEEL)
		end
		for k = 0, nb - 1 do -- the scissor links: X between each pair of bars, at three heights
			local xa = cx - hw + 0.2 + (k + 0.5) * (2 * hw - 0.4) / nb
			for _, yy in { 1.6, CH / 2, CH - 1.6 } do
				for _, a in { 50, -50 } do
					part("Link", shut, Vector3.new(0.05, 1.0, 0.04), CFrame.new(xa, F + yy, z) * CFrame.Angles(0, 0, math.rad(a)), STEEL)
				end
			end
		end
		part("GateRailTop", shut, Vector3.new(2 * hw - 0.2, 0.16, 0.14), CFrame.new(cx, F + CH - 0.4, z), FRAME, METAL)
		part("GateRailFoot", shut, Vector3.new(2 * hw - 0.2, 0.16, 0.14), CFrame.new(cx, F + 0.45, z), FRAME, METAL)
		local gc = solid(part("GateCol", shut, Vector3.new(2 * hw, CH - 0.6, 0.3), CFrame.new(cx, F + (CH - 0.6) / 2 + 0.3, z), STEEL))
		gc.Transparency = 1
		local open = model("Open", g)
		for k = 0, 6 do
			part("Bar", open, Vector3.new(0.08, CH - 0.9, 0.05), CFrame.new(cx - hw + 0.25 + k * 0.09, F + 0.45 + (CH - 0.9) / 2, z - ez * 0.06), STEEL) -- (never on the Shut set's plane)
		end
		part("Fold", open, Vector3.new(0.62, CH - 0.9, 0.08), CFrame.new(cx - hw + 0.52, F + 0.45 + (CH - 0.9) / 2, z - ez * 0.14), FRAME, METAL)
		part("Handle", open, Vector3.new(0.12, 0.9, 0.16), CFrame.new(cx - hw + 0.92, F + 3.6, z - ez * 0.14), HAZ, SMOOTH)
		-- (built as it rests at the top: the deck-side gate (+Z) open, the pit side shut; Services/LabLift drives them)
		local isOpen = ez > 0
		for _, b in open:GetChildren() do
			b.Transparency = if isOpen then 0 else 1
		end
		for _, b in shut:GetChildren() do -- (the set not shown is hidden from the start: both on one plane z-fought; LabLift.carGates)
			if b:IsA("BasePart") and b.Name ~= "GateCol" then
				b.Transparency = if isOpen then 1 else 0
			elseif b.Name == "GateCol" then
				b.CanCollide = not isOpen
			end
		end
		for _, b in shut:GetChildren() do
			if b.Name == "GateCol" then
				b.CanCollide = not isOpen
			else
				b.Transparency = if isOpen then 1 else 0
			end
		end
	end
	part("Crosshead", car, Vector3.new(2 * hw, 0.5, 0.6), CFrame.new(cx, F + CH + 0.1, cz), FRAME, METAL)
	for _, ex in { -1, 1 } do
		part("Sheave", car, Vector3.new(0.3, 1.1, 1.1), CFrame.new(cx + ex * 1.2, F + CH + 0.5, cz), STEEL, METAL, CYL)
		part("Shoe", car, Vector3.new(0.5, 1.0, 0.8), CFrame.new(cx + hw + 0.3, F + CH - 0.6 + (ex - 1) * -(CH - 2) / 2 - (CH - 2.0) * 0, cz + ex * 2.9), DARK, METAL) -- (guide shoes on the rails)
	end
	-- the cage lamp: a caged bulkhead under the crosshead
	local lampBase = part("CageLampBase", car, Vector3.new(1.0, 0.18, 1.0), CFrame.new(cx, F + CH - 0.27, cz), DARK, METAL)
	local bulb = part("CageLamp", car, Vector3.new(0.7, 0.32, 0.7), CFrame.new(cx, F + CH - 0.52, cz), Color3.fromRGB(240, 226, 196), SMOOTH)
	bulb.CastShadow = false
	for _, a in { 0, 90 } do
		part("LampCage", car, Vector3.new(0.9, 0.06, 0.06), CFrame.new(cx, F + CH - 0.72, cz) * CFrame.Angles(0, math.rad(a), 0), STEEL)
	end
	local cl = Instance.new("PointLight")
	cl.Color, cl.Range, cl.Brightness, cl.Shadows = Color3.fromRGB(255, 226, 180), 14, 1.1, false
	cl.Parent = bulb
	local _ = lampBase
	-- the control panel: a steel box on the +X side by the way in (UP / DOWN, a key switch, the status lamp)
	local pcf = CFrame.new(cx + hw - 0.32, F + 4.2, cz + hw - 1.4) * CFrame.Angles(0, math.rad(90), 0) -- (its front, -Z local, faces -X: into the car)
	local panel = part("LiftCarPanel", car, Vector3.new(1.2, 2.0, 0.42), pcf, PANEL, METAL)
	part("PanelFace", car, Vector3.new(1.0, 1.8, 0.04), pcf * CFrame.new(0, 0, -0.23), DARK, SMOOTH)
	glow(part("BtnUp", car, Vector3.new(0.3, 0.3, 0.08), pcf * CFrame.new(-0.22, 0.45, -0.27), GREEN, NEON, CYL))
	glow(part("BtnDown", car, Vector3.new(0.3, 0.3, 0.08), pcf * CFrame.new(-0.22, -0.05, -0.27), Color3.fromRGB(255, 176, 60), NEON, CYL))
	part("KeySwitch", car, Vector3.new(0.22, 0.22, 0.1), pcf * CFrame.new(0.25, 0.2, -0.27), STEEL, METAL, CYL)
	local st = glow(part("CarLamp", car, Vector3.new(0.26, 0.26, 0.1), pcf * CFrame.new(0, 0.75, -0.27), RED, NEON, Enum.PartType.Ball))
	CollectionService:AddTag(st, "LabLiftReadyLamp")
	plate("CarPlate", car, pcf * CFrame.new(0, -0.62, -0.25), 0.9, 0.34, { "HOIST" }, nil, true)
	for _, p in car:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
		end
	end
	car:SetAttribute("Top", F)
	car:SetAttribute("Bottom", PITF + 0.3)
	car.Parent = level.Structure
	-- the top landing's gates: fixed on the pit faces (-X, -Z: a drop at the top) and the +X back (the rails); the +Z face
	-- (the way in) has a LANDING gate that Services/LabLift closes while the car is away from the top
	for _, g in { { Vector3.new(0.3, 3.6, W + 0.2), Vector3.new(cx - PO, F + 1.8, cz), false }, { Vector3.new(W + 0.2, 3.6, 0.3), Vector3.new(cx, F + 1.8, cz - PO), false },
		{ Vector3.new(W + 0.2, 3.6, 0.3), Vector3.new(cx, F + 1.8, cz + PO), true } } do
		local gm = if g[3] then model("LandingGate", m) else m
		local col = solid(part("GateCol", gm, g[1], CFrame.new(g[2]), STEEL))
		col.Transparency = 1
		for _, y in { -1.6, -0.1, 1.4 } do
			part("GateBar", gm, Vector3.new(math.max(g[1].X, 0.16), 0.16, math.max(g[1].Z, 0.16)), CFrame.new(g[2] + Vector3.new(0, y, 0)), HAZ, SMOOTH)
		end
		if g[3] then -- open while the car stands at the top (built there)
			CollectionService:AddTag(gm, "LabLiftLandingGate")
			col.CanCollide = false
			for _, b in gm:GetChildren() do
				if b.Name == "GateBar" then
					b.Transparency = 1
				end
			end
		end
	end
	doorName(m, Vector3.new(cx, F + 14, cz + PO + 0.5), Vector3.new(0, 0, 1), "VAULT CELL LIFT", "vault", 4.6) -- (on the head beam, over the way in)
	-- the call stations (top: on the N deck beside the shaft; bottom: in the pit by the car's -Z side): a post, the box
	-- with the call button and a row of three brake lamps (the HOIST BRAKES: Services/LabLift)
	for _, c in { { "LiftCallTop", CFrame.new(cx - PO - 2.2, F, cz + PO + 1.6) * CFrame.Angles(0, math.rad(180), 0) }, { "LiftCallBottom", CFrame.new(cx + 1.0, PITF, cz - PO - 2.4) } } do
		solid(part("CallPost", m, Vector3.new(0.5, 4, 0.5), c[2] * CFrame.new(0, 2, 0), FRAME, METAL))
		local stale = level.Structure:FindFirstChild(c[1]) -- (older builds parented these to Structure)
		while stale do
			stale:Destroy()
			stale = level.Structure:FindFirstChild(c[1])
		end
		local box = part(c[1], m, Vector3.new(1.3, 1.7, 0.5), c[2] * CFrame.new(0, 4.6, 0), PANEL, METAL)
		box.CanQuery = true -- (the prompt's line of sight)
		part("CallFace", m, Vector3.new(1.1, 1.5, 0.04), c[2] * CFrame.new(0, 4.6, -0.27), DARK, SMOOTH)
		local btn = glow(part("CallButton", m, Vector3.new(0.1, 0.5, 0.5), c[2] * CFrame.new(0.15, 4.5, -0.3) * CFrame.Angles(0, math.rad(90), 0), RED, NEON, CYL))
		CollectionService:AddTag(btn, "LabLiftReadyLamp")
		local bl = Instance.new("PointLight")
		bl.Color, bl.Range, bl.Brightness, bl.Shadows = RED, 6, 1.0, false
		bl.Parent = btn
		for k = 1, 3 do -- (a column down the box's edge, beside the button: the brakes' state)
			local l = glow(part("BrakeLamp", m, Vector3.new(0.16, 0.16, 0.08), c[2] * CFrame.new(-0.42, 5.05 - (k - 1) * 0.3, -0.3), RED, NEON, Enum.PartType.Ball))
			l:SetAttribute("Brake", k)
			CollectionService:AddTag(l, "LabLiftBrakeLamp")
		end
	end
	-- the HOIST BRAKES: three brake stands round the pit deck (Services/LabLift: power on, then all three released within
	-- 20 s or they all clamp back on). Each: a housing on a plinth, a lever (Model "Arm", pivot = its hinge), a lamp
	local BRAKES = { { Vector3.new(-122, F, 396.2), Vector3.new(0, 0, 1) }, { Vector3.new(-138.2, F, 418), Vector3.new(1, 0, 0) },
		{ Vector3.new(-126, F, 446.5), Vector3.new(0, 0, -1) } }
	for k, b in BRAKES do
		local bm = model("HoistBrake" .. k, m)
		bm:SetAttribute("Brake", k)
		CollectionService:AddTag(bm, "LabLiftBrake")
		local cf = CFrame.lookAt(b[1], b[1] + b[2]) -- front (-Z local) faces the pit
		solid(part("Plinth", bm, Vector3.new(2.4, 0.4, 1.6), cf * CFrame.new(0, 0.2, 0), DARK, DIAMOND))
		solid(part("Housing", bm, Vector3.new(1.8, 3.0, 1.2), cf * CFrame.new(0, 1.9, 0.1), Color3.fromRGB(70, 74, 70), METAL))
		part("HousingBand", bm, Vector3.new(1.84, 0.3, 1.24), cf * CFrame.new(0, 3.15, 0.1), HAZ, SMOOTH)
		part("Drum", bm, Vector3.new(1.2, 1.1, 1.1), cf * CFrame.new(0, 1.4, -0.6) * CFrame.Angles(0, math.rad(90), 0), STEEL, METAL, CYL)
		rod("Cable", bm, (cf * CFrame.new(0, 0.5, 0.8)).Position, (cf * CFrame.new(0, 0.05, 1.6)).Position, 0.16, BLACK)
		local hinge = cf * CFrame.new(1.0, 2.4, -0.1) -- (the lever on the housing's right; up = clamped, thrown down = released)
		local arm = model("Arm", bm)
		part("Boss", arm, Vector3.new(0.3, 0.7, 0.7), hinge * CFrame.Angles(0, 0, math.rad(90)), DARK, METAL, CYL)
		part("Shaft", arm, Vector3.new(0.18, 2.0, 0.18), hinge * CFrame.new(0.15, 1.0, 0), STEEL, METAL)
		part("Grip", arm, Vector3.new(0.34, 0.6, 0.34), hinge * CFrame.new(0.15, 2.1, 0), Color3.fromRGB(200, 60, 40), SMOOTH, CYL)
		arm.WorldPivot = hinge
		local lamp = glow(part("BrakeLamp", bm, Vector3.new(0.36, 0.36, 0.36), cf * CFrame.new(-0.5, 3.55, 0.1), RED, NEON, Enum.PartType.Ball))
		lamp:SetAttribute("Brake", k)
		CollectionService:AddTag(lamp, "LabLiftBrakeLamp")
		local pl = Instance.new("PointLight")
		pl.Color, pl.Range, pl.Brightness, pl.Shadows = RED, 7, 1.0, false
		pl.Parent = lamp
		local handle = part("BrakeHandle", bm, Vector3.new(1.4, 2.4, 1.0), cf * CFrame.new(0.6, 2.6, -0.2), DARK)
		handle.Transparency, handle.CanQuery = 1, true
		handle:SetAttribute("Brake", k)
		plate("BrakePlate", bm, cf * CFrame.new(0, 2.2, -0.5), 1.5, 0.5, { "BRAKE " .. k }, nil, true)
	end
	-- the zombies' way into the pit: a torn vent in its S wall (the pit spawn stands in front of it: lab_layout)
	local vent = model("PitVent", zroot(8))
	local vface = onWall(Vector3.new(-112, PITF + 2, 400), Vector3.new(0, 0, 1), 0) -- (on the kit dado's face, not the shell behind it)
	local vcf = CFrame.lookAt(Vector3.new(-112, PITF, vface.Z), Vector3.new(-112, PITF, vface.Z + 1))
	part("VentHole", vent, Vector3.new(3.6, 3.2, 0.06), vcf * CFrame.new(0, 1.9, -0.03), Color3.fromRGB(8, 8, 9), SMOOTH)
	for _, e in { { 0, 3.65, 4.4, 0.5 }, { 0, 0.15, 4.4, 0.3 }, { -2.0, 1.9, 0.4, 3.8 }, { 2.0, 1.9, 0.4, 3.8 } } do
		part("VentFrame", vent, Vector3.new(e[3], e[4], 0.5), vcf * CFrame.new(e[1], e[2], -0.25), FRAME, METAL)
	end
	for k = 0, 2 do -- the grille torn off its lower bolts, bent out over the floor
		part("Louvre", vent, Vector3.new(3.4, 0.12, 0.7), vcf * CFrame.new(0, 3.2 - k * 0.55, -0.5 - k * 0.25) * CFrame.Angles(math.rad(-35 - k * 10), 0, 0), STEEL)
	end
	part("GrilleDown", vent, Vector3.new(3.4, 0.12, 2.6), vcf * CFrame.new(0.4, 0.12, -1.7) * CFrame.Angles(0, math.rad(12), 0), STEEL, METAL)
	for k = 0, 4 do
		part("Scrape", vent, Vector3.new(0.12, 0.04, 1.4 + k * 0.2), vcf * CFrame.new(-1.2 + k * 0.6, 0.02, -1.5 - k * 0.1) * CFrame.Angles(0, math.rad(-8 + k * 4), 0), Color3.fromRGB(26, 24, 22), SMOOTH)
	end
	-- hazard edges + rails round the pit (open only at the car's two inner sides)
	local PX0, PX1, PZ0, PZ1 = -134, -100, 400, 440
	local runs = { -- (a, b, the deck side)
		{ Vector3.new(PX0, F, PZ0), Vector3.new(PX1, F, PZ0), Vector3.new(0, 0, -1) }, { Vector3.new(PX0, F, PZ0), Vector3.new(PX0, F, PZ1), Vector3.new(-1, 0, 0) },
		{ Vector3.new(PX0, F, PZ1), Vector3.new(cx - PO - 0.6, F, PZ1), Vector3.new(0, 0, 1) }, { Vector3.new(PX1, F, PZ0), Vector3.new(PX1, F, cz - PO - 0.6), Vector3.new(1, 0, 0) },
	}
	local r = model("PitRails", zroot(8))
	local postAt = {}
	for _, run in runs do
		local a, b = run[1], run[2]
		local d = (b - a)
		local L = d.Magnitude
		local cf = CFrame.lookAt((a + b) / 2, b)
		stripe(8, a + run[3] * 0.45, b + run[3] * 0.45, HAZ, 0.5)
		solid(part("RailCol", r, Vector3.new(0.3, 3.6, L), cf * CFrame.new(0, 1.8, 0), STEEL)).Transparency = 1
		for _, y in { 1.6, 3.3 } do
			part("Rail", r, Vector3.new(0.16, 0.16, L), cf * CFrame.new(0, y, 0), STEEL)
		end
		local n = math.max(1, math.ceil(L / 4))
		for i = 0, n do
			local at = cf * CFrame.new(0, 1.75, -L / 2 + i * L / n)
			local key = ("%d,%d"):format(math.round(at.X * 2), math.round(at.Z * 2))
			if not postAt[key] then -- (two runs meet at a corner: one post, not two coincident)
				postAt[key] = true
				part("Post", r, Vector3.new(0.28, 3.5, 0.28), at, STEEL)
			end
		end
		part("Kick", r, Vector3.new(0.1, 0.3, L), cf * CFrame.new(0, 0.19, 0), HAZ, SMOOTH)
	end
	-- the pit's E wall (the back stair's wall until the published review): two conduits along it + a junction box
	local pw = model("PitWallDress", zroot(8))
	for k = 0, 1 do
		rod("Conduit", pw, Vector3.new(-133.75, PITF + 9 + k * 0.6, 401), Vector3.new(-133.75, PITF + 9 + k * 0.6, 439), 0.22, Color3.fromRGB(70, 76, 80))
	end
	-- the Vault Cell's floor ring (violet, always on) + a hazard square
	local sp = spot and spot.Position or Vector3.new(-114, PITF, 410)
	local ring = model("VaultRing", zroot(8))
	for i = 0, 15 do
		local t = i * math.pi / 8
		-- painted, not neon (review: glare); the RingLight + the pit spot light it
		part("Ring", ring, Vector3.new(1.6, 0.05, 0.25), CFrame.new(sp.X + math.cos(t) * 6, PITF + 0.03, sp.Z + math.sin(t) * 6) * CFrame.Angles(0, -t + math.pi / 2, 0), VIO:Lerp(Color3.new(), 0.2), SMOOTH)
	end
	local pl = Instance.new("PointLight")
	pl.Color, pl.Range, pl.Brightness = VIO, 16, 0.9
	pl.Parent = part("RingLight", ring, Vector3.new(0.2, 0.2, 0.2), CFrame.new(sp.X, PITF + 1, sp.Z), VIO)
	ring.RingLight.Transparency = 1
	powerFeeds(spot, sp)
end

--------------------------------------------------------------------------------------------------------- hazmat
local SUITS = { -- (wall-face point on the floor, the room-side normal): Map 1's suits beside the lockers banks
	{ 8, Vector3.new(-159.5, F, 300), Vector3.new(0, 0, 1) },
	{ 8, Vector3.new(-116.5, F, 460), Vector3.new(0, 0, -1) },
	{ 3, Vector3.new(-81, -66, 203.2), Vector3.new(0, 0, 1) },
}
local function hazmat(level: Instance): string
	local hidden = 0
	local dress = level.Structure:FindFirstChild("LabDress")
	for _, d in dress and dress:GetDescendants() or {} do
		if d.Name == "BwDressLabKitLockers_C2" and d:IsA("BasePart") then -- the quick stand-in suit (lab_props.lockers)
			d.Transparency = 1
			d.CastShadow = false
			hidden += 1
		end
	end
	local tpl = ServerStorage:FindFirstChild("LabExtra") and ServerStorage.LabExtra:FindFirstChild("HazmatSuits")
	if not tpl then
		return ("suits MISSING (ServerStorage.LabExtra.HazmatSuits), stand-ins hidden %d"):format(hidden)
	end
	local n = 0
	for _, s in SUITS do
		local m = tpl:Clone()
		m.Name = "HazmatSuits"
		local at = s[2] + s[3] * 0.78 -- in front of the kit wall field
		m:PivotTo(CFrame.lookAt(at, at + s[3]))
		m.Parent = zroot(s[1])
		n += 1
	end
	return ("suits %d (Map 1), stand-ins hidden %d"):format(n, hidden)
end


local function junction(m: Instance, at: Vector3, n: Vector3, label: string?, col: Color3?)
	local cf = CFrame.lookAt(at, at + n) -- LookVector out of the wall: its Front face (-Z) faces the room
	part("Box", m, Vector3.new(1.6, 2.2, 0.7), cf * CFrame.new(0, 0, -0.35), Color3.fromRGB(70, 78, 72), METAL)
	part("Lid", m, Vector3.new(1.4, 2.0, 0.08), cf * CFrame.new(0, 0, -0.72), Color3.fromRGB(84, 92, 86), METAL)
	part("Stripe", m, Vector3.new(1.42, 0.22, 0.09), cf * CFrame.new(0, 0.7, -0.73), HAZ, SMOOTH)
	local lamp = glow(part("Lamp", m, Vector3.new(0.5, 0.5, 0.5), cf * CFrame.new(0, 1.7, -0.45), Color3.fromRGB(255, 200, 140), NEON, Enum.PartType.Ball))
	for _, e in { -1, 1 } do
		part("Cage", m, Vector3.new(0.06, 0.7, 0.06), cf * CFrame.new(e * 0.28, 1.7, -0.62), STEEL)
	end
	local pl = Instance.new("PointLight")
	pl.Color, pl.Range, pl.Brightness, pl.Shadows = Color3.fromRGB(255, 196, 140), 10, 0.5, false
	pl.Parent = lamp
	if label then
		plate("LevelPlate", m, cf * CFrame.new(0, 3.0, 0), math.clamp(#label * 0.36 + 1, 3, 6), 0.8, { label }, nil, true)
		local _ = col
	end
end
-- (the Rod Bay's mouth walls are gone: lab_layout clips the bay into the server wall since the map3 published review)

-------------------------------------------------------------------------------------- bare walls (map3 haiku pass)
-- the walls the kit dressing skips (a stair runs along them / a jamb strip too narrow for a module): service runs, a
-- junction box with a dim caged lamp, level plates. Render-only.
local function bareWalls()
	-- the Observatory stair tower: conduits up two corners, a box + a level plate on every landing, a box on the
	-- narrow strip beside the door
	local m = model("TowerDress", zroot(7))
	for _, c in { { -59.4, 466.6, OBS_TOP }, { -44.6, 495.4, OBS_TOP }, { -44.6, 466.6, -0.6 } } do -- (the last stops under the top door)
		for k = 0, 1 do
			local o = if c[1] < -52 then Vector3.new(k * 0.5, 0, 0) else Vector3.new(-k * 0.5, 0, 0)
			rod("Conduit", m, Vector3.new(c[1], F, c[2]) + o, Vector3.new(c[1], c[3], c[2]) + o, 0.22, Color3.fromRGB(70, 76, 80))
		end
	end
	-- (map3 fix 3, user: "there are these boxes that don't fit? remove them ... signs stuck in wall remove them": no
	-- junction boxes, no level plates in the tower; a caged lamp on a wall bracket over every landing lights it instead)
	local levels = { { 495.0, F + 11.5, -1 }, { 467.0, F + 23, 1 }, { 495.0, F + 34.5, -1 }, { 467.0, 0, 1 }, { 467.0, F, 1 } }
	for _, l in levels do
		local wallAt = onWall(Vector3.new(-50.6, l[2] + 7.5, l[1] - l[3] * 1.0), Vector3.new(0, 0, l[3]), 0.02)
		local base = wallAt.Position
		local n = Vector3.new(0, 0, l[3])
		local lm = model("BracketLamp", m)
		part("WallPlate", lm, Vector3.new(0.8, 1.0, 0.12), CFrame.lookAt(base + n * 0.06, base + n * 2), DARK, METAL)
		rod("Arm", lm, base + n * 0.1 + Vector3.new(0, 0.2, 0), base + n * 1.1 + Vector3.new(0, 0.2, 0), 0.14, STEEL)
		rod("Drop", lm, base + n * 1.1 + Vector3.new(0, 0.27, 0), base + n * 1.1 + Vector3.new(0, -0.1, 0), 0.12, STEEL)
		local shade = part("Shade", lm, Vector3.new(0.3, 0.8, 0.8), CFrame.new(base + n * 1.1 + Vector3.new(0, -0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(52, 56, 60), METAL, Enum.PartType.Cylinder)
		local _ = shade
		local lamp = glow(part("Bulb", lm, Vector3.new(0.4, 0.4, 0.4), CFrame.new(base + n * 1.1 + Vector3.new(0, -0.5, 0)), Color3.fromRGB(255, 200, 140), NEON, Enum.PartType.Ball))
		part("Guard", lm, Vector3.new(0.04, 0.6, 0.6), CFrame.new(base + n * 1.1 + Vector3.new(0, -0.55, 0)) * CFrame.Angles(0, 0, math.rad(90)), STEEL, METAL, Enum.PartType.Cylinder)
		local pl = Instance.new("PointLight")
		pl.Color, pl.Range, pl.Brightness, pl.Shadows = Color3.fromRGB(255, 196, 140), 14, 0.6, false
		pl.Parent = lamp
	end
	-- the W wall beside the z- flights (F1, F3): a conduit pair up the slope
	for _, f in { { F + 23, F + 11.5 }, { 0, F + 34.5 } } do -- (top, foot)
		for k = 0, 1 do
			rod("Conduit", m, Vector3.new(-44.5, f[2] + 6.5 + k * 0.5, 491), Vector3.new(-44.5, f[1] + 6.5 + k * 0.5, 475), 0.2, Color3.fromRGB(70, 76, 80))
		end
	end
end

-------------------------------------------------------------------------------- work lights (always on: emergency circuit)
-- (map3 haiku pass: the Power Station floor + lever, the Staff Quarters / canteen and the Vault Cell pit floor read
-- near-black before power) warm pools at floor level; dark but readable. No shadows (cheap).
local function workLights(): number
	local W, AMBER, PALE = Color3.fromRGB(255, 196, 140), Color3.fromRGB(255, 150, 70), Color3.fromRGB(236, 226, 210)
	local list = { -- zone, pos, kind, colour, brightness, range
		{ 10, Vector3.new(-171.5, F + 9.5, 250.75), "spot", W, 2.4, 16 }, -- the lever
		{ 10, Vector3.new(-140, F + 3, 206), "point", AMBER, 0.8, 22 }, { 10, Vector3.new(-140, F + 3, 250), "point", AMBER, 0.8, 22 },
		{ 10, Vector3.new(-140, F + 3, 292), "point", AMBER, 0.8, 22 }, { 10, Vector3.new(-168, F + 3, 236), "point", AMBER, 0.7, 18 },
		{ 10, Vector3.new(-168, F + 3, 266), "point", AMBER, 0.7, 18 },
		{ 8, Vector3.new(-94, F + 14, 320), "spot", W, 1.4, 26 }, { 8, Vector3.new(-94, F + 14, 372), "spot", W, 1.4, 26 },
		{ 8, Vector3.new(-110, F + 14, 346), "spot", W, 1.2, 26 }, { 8, Vector3.new(-142, F + 8, 318), "point", W, 0.8, 16 },
		{ 8, Vector3.new(-142, F + 8, 346), "point", W, 0.8, 16 }, { 8, Vector3.new(-168, F + 8, 330), "point", W, 0.8, 16 },
		{ 8, Vector3.new(-170, F + 8, 378), "point", PALE, 0.8, 16 }, { 8, Vector3.new(-117, F + 8, 240), "point", W, 0.7, 18 },
		{ 8, Vector3.new(-117, F + 8, 282), "point", W, 0.7, 18 },
		{ 8, Vector3.new(-120, PITF + 2.5, 410), "point", W, 1.0, 18 }, { 8, Vector3.new(-110, PITF + 2.5, 424), "point", W, 0.9, 16 },
		{ 8, Vector3.new(-128, PITF + 2.5, 430), "point", W, 0.9, 16 },
	}
	for _, l in list do
		local m = zroot(l[1]):FindFirstChild("WorkLights") or model("WorkLights", zroot(l[1]))
		local p = part("WorkLight", m, Vector3.new(0.3, 0.3, 0.3), CFrame.new(l[2]), DARK)
		p.Transparency = 1
		local li = if l[3] == "spot" then Instance.new("SpotLight") else Instance.new("PointLight")
		li.Color, li.Brightness, li.Range, li.Shadows = l[4], l[5], l[6], false
		if li:IsA("SpotLight") then
			li.Face, li.Angle = Enum.NormalId.Bottom, 80
		end
		li.Parent = p
	end
	return #list
end

-------------------------------------------------------------------------------------------------- edge guards (no falls)
-- (map3 haiku pass: a playtest agent walked off ring 0 into the core pit and died; the drop gate
-- tools/review/lab_drops.luau found open edges on the collar, the bridge sides, the ring's inner edge along the flights,
-- the flights + landings, the Wing viewport mouth, the Obs tower + pit stairs.) Every walkway edge with nothing beyond
-- it (no floor within 1.6 down, no collider across it) gets a rail: posts, a hazard handrail, a mid-rail and an
-- invisible collider. Flat decks by their top edges; stair flights by their sides (a slanted rail). Parts that already
-- carry a visual rail (the bridges, the polished stairs) get the collider only.
local GUARD_FLAT = { "^Core_Ring0_%d+$", "^Core_Ring18_%d+$", "^Core_Ring36_%d+$", "^Core_Collar_%d+$", "^Core_Bridge%d$",
	"^Core_Flight.-_L%d$", "^ObsTower_Land%d$", "^VaultLift_Deck" }
local POLISHED = { "^Server_CatStair[AB]$", "^CafeStair_Flight$", "^ObsTower_F[02]$" }
-- no guard where something moves through the edge: the vault lift's shaft (its gates are LabLift's; a rail there stopped
-- the car on its way up)
local NO_GUARD = { { Vector3.new(-105, 0, 435), Vector3.new(6.5, 0, 6.5) } }
local function noGuard(p: Vector3): boolean
	for _, b in NO_GUARD do
		if math.abs(p.X - b[1].X) < b[2].X and math.abs(p.Z - b[1].Z) < b[2].Z then
			return true
		end
	end
	return false
end
local function matchAny(n: string, pats: { string }): boolean
	for _, pat in pats do
		if string.match(n, pat) then
			return true
		end
	end
	return false
end
local gp: RaycastParams
local gop: OverlapParams
local function occupied(p: Vector3, y0: number, y1: number): boolean -- any collider in the column p.X, p.Z, y0..y1 (not a guard)
	for _, q in workspace:GetPartBoundsInBox(CFrame.new(p.X, (y0 + y1) / 2, p.Z), Vector3.new(0.4, y1 - y0, 0.4), gop) do
		if q.Name ~= "GuardCol" then
			return true
		end
	end
	return false
end
local function guarded(at: Vector3, out: Vector3, reach: number): boolean -- a collider across the edge at knee / chest
	return workspace:Raycast(at + Vector3.new(0, 1.2, 0), out * reach, gp) ~= nil or workspace:Raycast(at + Vector3.new(0, 3, 0), out * reach, gp) ~= nil
end
local function railRun(parent: Instance, a: Vector3, b: Vector3, visual: boolean, query: boolean) -- a .. b on the walking surface
	local L = (b - a).Magnitude
	if L < 0.6 then
		return
	end
	local up = Vector3.yAxis
	local mid = (a + b) / 2
	local col = solid(part("GuardCol", parent, Vector3.new(0.3, 3.6, L + 0.3), CFrame.lookAt(mid + up * 1.8, mid + up * 1.8 + (b - a)), STEEL))
	col.Transparency, col.CanQuery = 1, query
	-- the navmesh ignores a guard (PassThrough): it only stops a body going over the edge. Rasterised, the diagonal core
	-- flights' two rails left less than an agent's width and the route gate lost the ring 18 climb
	local pm = Instance.new("PathfindingModifier")
	pm.PassThrough = true
	pm.Parent = col
	if not visual then
		return
	end
	local n = math.max(1, math.ceil(L / 3))
	for i = 0, n do
		local p = a + (b - a) * (i / n)
		local post = part("Post", parent, Vector3.new(0.2, 3.1, 0.2), CFrame.new(p + up * 1.55), STEEL)
		post.CanQuery = query
	end
	for _, r in { { 3.1, 0.2, HAZ, SMOOTH }, { 1.6, 0.13, STEEL, METAL }, { 0.18, 0.1, HAZ, SMOOTH } } do
		local rr = rod(if r[1] > 3 then "Handrail" else "MidRail", parent, a + up * r[1], b + up * r[1], r[2], r[3], r[4])
		rr.CanQuery = query
	end
end
local function flatGuards(level: Instance, gm: (Vector3) -> Model): number
	local n = 0
	for _, p in level.Structure.LabShell:GetDescendants() do
		if not (p:IsA("BasePart") and p.CanCollide and matchAny(p.Name, GUARD_FLAT)) then
			continue
		end
		local visual = not string.match(p.Name, "^Core_Bridge") -- (LabPolish.bridgeRails draws theirs)
		local query = not visual -- (a bridge's rail falls with its deck: LabCore's smash box collects CanQuery parts)
		local cf, sz = p.CFrame, p.Size
		local top = sz.Y / 2
		local parent = gm(p.Position)
		local corners = { Vector3.new(-sz.X / 2, top, -sz.Z / 2), Vector3.new(sz.X / 2, top, -sz.Z / 2), Vector3.new(sz.X / 2, top, sz.Z / 2), Vector3.new(-sz.X / 2, top, sz.Z / 2) }
		for e = 1, 4 do
			local la, lb = corners[e], corners[e % 4 + 1]
			local a, b = cf * la, cf * lb
			local along = (b - a)
			local L = along.Magnitude
			local outL = ((la + lb) / 2 * Vector3.new(1, 0, 1)).Unit
			local out = cf:VectorToWorldSpace(outL)
			local steps = math.max(2, math.floor(L / 1.0))
			local run0, last = nil, nil
			local function flush()
				if run0 then
					-- just off the edge (the walk keeps its full width; a body at the very edge still meets it), a stud past each end: a ring / collar is a polygon of slabs
					-- whose joints left wedge gaps between two rails (the drop gate found them)
					local u = along.Unit
					railRun(parent, run0 + out * 0.3 - u, last + out * 0.3 + u, visual, query)
					n += 1
				end
				run0, last = nil, nil
			end
			for i = 0, steps do
				local s = a + along * (i / steps)
				local inner = s - out * 1.2 -- (from well inside: a kit rail stands ~0.6 in from the edge; a ray born past it misses it)
				-- (anything solid beyond from 4.2 up to 6 down: a flight climbing off this edge is a way on (a rail there
				-- would cut through its treads: the ring 0 edge under the core flights' feet), a 6 step down is no fall:
				-- under the drop gate's own limit of 6)
				local open = not occupied(s + out * 0.9, s.Y - 5.5, s.Y + 4.2) and not guarded(inner, out, 2.3) and not noGuard(s + out * 0.9)
				if open then
					run0 = run0 or s
					last = s
				else
					flush()
				end
			end
			flush()
		end
	end
	return n
end
local function flightGuards(Layout, level: Instance, gm: (Vector3) -> Model): number
	local groups = {}
	for _, b in Layout.Boxes do
		if b.k == "stair" then
			local g = string.match(b.n, "^(.+)_T%d+$")
			if g then
				groups[g] = groups[g] or {}
				table.insert(groups[g], b)
			end
		end
	end
	local n = 0
	for name, list in groups do
		if #list < 3 or string.match(name, "^DeconStair") then -- (the decon stair runs between two walls)
			continue
		end
		table.sort(list, function(x, y) -- (by the tread's top: a solid stair's blocks reach down to different depths)
			return x.c[2] + x.s[2] / 2 < y.c[2] + y.s[2] / 2
		end)
		local visual = not matchAny(name, POLISHED)
		local function frameOf(b): (CFrame, Vector3)
			return CFrame.new(b.c[1], b.c[2], b.c[3]) * CFrame.Angles(0, math.rad(b.yaw or 0), 0), Vector3.new(b.s[1], b.s[2], b.s[3])
		end
		local cf0 = frameOf(list[1])
		local cf1 = frameOf(list[#list])
		local dirW = (cf1.Position - cf0.Position) * Vector3.new(1, 0, 1)
		for _, side in { -1, 1 } do
			-- per tread: is this side open (no collider across it, nothing walkable beside it from 1 up to 6 down)? The
			-- open treads in a row get one slanted rail (a flight's foot that runs beside a deck stays open: the way on)
			local run0, run1 = nil, nil
			local function flush()
				if run0 then
					local ca, sa = frameOf(list[run0])
					local cb, sb = frameOf(list[run1])
					local right = ca.RightVector * side
					local dd = (cb.Position - ca.Position) * Vector3.new(1, 0, 1)
					local d = if dd.Magnitude > 0.1 then dd.Unit elseif dirW.Magnitude > 0 then dirW.Unit else Vector3.zero
					local a = ca.Position + Vector3.new(0, sa.Y / 2, 0) + right * (sa.X / 2 + 0.3) - d * (if run0 == 1 then sa.Z / 2 else 0)
					local b = cb.Position + Vector3.new(0, sb.Y / 2, 0) + right * (sb.X / 2 + 0.3) + d * (if run1 == #list then sb.Z / 2 else 0)
					if (b - a).Magnitude >= 2 then
						railRun(gm(a), a, b, visual, false)
						n += 1
					end
				end
				run0, run1 = nil, nil
			end
			for k, t in list do
				local cf, sz = frameOf(t)
				local right = cf.RightVector * side
				local at = cf.Position + Vector3.new(0, sz.Y / 2, 0)
				-- (a floor 6 or less below is a step off, not a fall: the flight's foot stays open to walk off sideways)
				local besideAt = at + right * (sz.X / 2 + 0.9)
				if run1 and ((cf.Position - frameOf(list[run1]).Position) * Vector3.new(1, 0, 1)).Magnitude > 2.5 then
					flush() -- (a landing between two runs of the same flight: never rail across it)
				end
				if not occupied(besideAt, at.Y - 5.5, at.Y + 1) and not guarded(at, right, sz.X / 2 + 1.0) then
					run0 = run0 or k
					run1 = k
				else
					flush()
				end
			end
			flush()
		end
	end
	return n
end
local function edgeGuards(level: Instance, Layout): string
	gp = RaycastParams.new()
	gp.FilterType = Enum.RaycastFilterType.Include
	gp.FilterDescendantsInstances = { level }
	gp.RespectCanCollide = true
	gop = OverlapParams.new()
	gop.FilterType = Enum.RaycastFilterType.Include
	gop.FilterDescendantsInstances = { level }
	gop.RespectCanCollide = true
	local per = {}
	local function gm(at: Vector3): Model -- the guards' model in the zone they stand in (MapCull culls per zone)
		local _, _, z = areaAt(at + Vector3.new(0, 2, 0))
		z = if z and z > 0 then z else 6
		per[z] = per[z] or model("EdgeGuards", zroot(z))
		return per[z]
	end
	local nf = flightGuards(Layout, level, gm)
	local nr = flatGuards(level, gm)
	return ("guards: %d edge runs, %d flight sides"):format(nr, nf)
end

-- ================================================================================================ prop colliders
-- (map3 round 3: "player has no collision on almost every prop in game mainly start room"): the spawn's kit H props get
-- the world boxes maps/Lab/lab_z1_colliders.py found in its chunks (Build/LabZ1Colliders); every chair in LabDress
-- (the only dress props with no collider) gets a box at its body, 3 tall (never stepped over). Invisible, anchored, CanCollide + CanQuery.
local function propColliders(level: Instance, Layout): string
	local m = model("PropColliders", root)
	local nz, nc = 0, 0
	local B = game:GetService("ServerScriptService").Server.Build
	local mod = B:FindFirstChild("LabZ1Colliders")
	if mod and level.Structure:FindFirstChild("LabZ1") then
		for _, b in require(mod:Clone()) :: any do
			-- never over a zombie / player spawn (a zombie born inside a box was shoved through the floor: Play test,
			-- "fell out of the map" x3 - the spawn by the bay cabinet at -20, 131)
			local clear = true
			for _, sp in Layout.Spawns do
				if math.abs(sp.pos[1] - b[1]) < b[4] / 2 + 2.5 and math.abs(sp.pos[3] - b[3]) < b[6] / 2 + 2.5 and math.abs(sp.pos[2] - b[2]) < 8 then
					clear = false
				end
			end
			if not clear then
				continue
			end
			local p = solid(part("Z1Collider", m, Vector3.new(b[4], b[5], b[6]), CFrame.new(b[1], b[2], b[3]), Color3.new(), SMOOTH))
			p.Transparency = 1
			nz += 1
		end
	end
	local dress = level.Structure:FindFirstChild("LabDress")
	for _, d in (dress or Instance.new("Folder")):GetDescendants() do
		if d:IsA("Model") and (d.Name == "Chair" or d.Name == "ChairTipped") then
			local cf, sz = d:GetBoundingBox()
			local r = cf.Rotation
			local h = Vector3.new(
				math.abs(r.XVector.X) * sz.X + math.abs(r.YVector.X) * sz.Y + math.abs(r.ZVector.X) * sz.Z,
				math.abs(r.XVector.Y) * sz.X + math.abs(r.YVector.Y) * sz.Y + math.abs(r.ZVector.Y) * sz.Z,
				math.abs(r.XVector.Z) * sz.X + math.abs(r.YVector.Z) * sz.Y + math.abs(r.ZVector.Z) * sz.Z)
			local y0 = cf.Position.Y - h.Y / 2
			local hh = math.max(h.Y, 3.0) -- (3 tall even for a tipped one: a humanoid steps over anything under ~2 - Play walk test)
			-- (the footprint = the mesh box less .1 a side: at 85% a tipped chair let the player 1.0 into it, pass 1 C7)
			local p = solid(part("ChairCollider", m, Vector3.new(math.max(0.5, h.X - 0.2), hh, math.max(0.5, h.Z - 0.2)), CFrame.new(cf.Position.X, y0 + hh / 2, cf.Position.Z), Color3.new(), SMOOTH))
			p.Transparency = 1
			nc += 1
		end
	end
	return ("colliders: spawn %d, chairs %d"):format(nz, nc)
end

function LabRework.apply(level: Instance, Layout): string
	local old = level.Structure:FindFirstChild("LabRework")
	if old then
		old:Destroy()
	end
	root = Instance.new("Model")
	root.Name = "LabRework"
	zoneRoots = {}
	stripeBoxes = {}
	zones = Layout.Zones
	local hooks = level:FindFirstChild("LabHooks")
	local function hook(name: string): BasePart?
		local h = hooks and hooks:FindFirstChild(name)
		return if h and h:IsA("BasePart") then h else nil
	end
	-- the kit walls are render-only (CanQuery off): turn queries on for the build so onWall finds their faces
	local forced = {}
	for _, d in level.Structure:GetDescendants() do
		if d:IsA("BasePart") and not d.CanQuery and d.Transparency < 0.95 then
			d.CanQuery = true
			table.insert(forced, d)
		end
	end
	faceParams.FilterDescendantsInstances = { level.Structure }
	floorParams.FilterDescendantsInstances = { level.Structure:FindFirstChild("LabShell") or level.Structure }
	local nd = doors(Layout)
	wayfinding()
	turbine(10, Vector3.new(-153, F, 224))
	turbine(10, Vector3.new(-153, F, 278))
	local pb = powerBox(level, hook("PowerSwitch"))
	quarters(Layout)
	vaultLift(level, hook("VaultLift"), hook("VaultCellSpot"))
	local hz = hazmat(level)
	local wl = workLights()
	bareWalls()
	local pc = propColliders(level, Layout)
	for _, d in forced do
		d.CanQuery = false
	end
	root.Parent = level.Structure
	local eg = edgeGuards(level, Layout) -- (last: it reads every collider above, its own runs included)
	return ("rework: doors %d, %s, %s, work lights %d, %s, %s"):format(nd, pb, hz, wl, eg, pc)
end

return LabRework
