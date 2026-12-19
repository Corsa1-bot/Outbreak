--!strict
-- Map 3 The Lab, the finish step (map3 pass 2 whole-map review): the dressing the review still found missing, built from
-- the layout as rules, BEFORE Build/LabFit (whose fit / colliders / clad / tidy / snap then run over it too).
--   * underDecks  every ring deck seen through the viewports gets catwalk lamps under its inner edge (a lens + a soft cold
--                 point light that lifts the deck's underside): the dark slab band across the Wing / Server viewports (V4/V5)
--   * rodBay      the Rod Bay's turned walls (G15; their wall kit comes from lab_dress dress_line): two pipe runs on
--                 brackets, spare-rod racks, hazard floor bands along the walls and across both mouths
--   * observatory the control room (pass 2 #7): the dais edge, monitors on the supervisor's desk, a core status board,
--                 filing cabinets, a coffee machine on the counter, ladder cable trays under the ceiling
--   * glazing     a framed glass partition (DeconHub_PowerGlass read as a bare grey sheet: NG1) gets a steel frame,
--                 mullions + a transom on both faces
local LabFinish = {}

local METAL, SMOOTH, NEON, DIAMOND = Enum.Material.Metal, Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.DiamondPlate
local STEEL, DARK, CHANNEL = Color3.fromRGB(92, 98, 102), Color3.fromRGB(34, 37, 40), Color3.fromRGB(60, 65, 70)
local HAZ, BLACK = Color3.fromRGB(176, 140, 46), Color3.fromRGB(36, 36, 34)
local CORE = Vector3.new(0, 0, 354)

local function part(name: string, parent: Instance, size: Vector3, cf: CFrame, col: Color3, mat: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Size, p.CFrame, p.Color, p.Material = size, cf, col, mat or METAL
	p.CastShadow = size.Magnitude > 3
	p.Parent = parent
	return p
end

local function model(name: string, parent: Instance, zone: number?): Model
	local m = Instance.new("Model")
	m.Name = name
	if zone then
		m:SetAttribute("Zone", zone)
	end
	m.Parent = parent
	return m
end

local function zroot(root: Instance, zone: number): Model
	local z = root:FindFirstChild("Z" .. zone) :: Model?
	if not z then
		z = model("Z" .. zone, root)
	end
	return z :: Model
end

-- a hidden solid box round a model (its own collider: LabFit's collide rule only knows the kit's furniture)
local function collider(m: Model)
	local cf, sz = m:GetBoundingBox()
	local c = part("Collider", m, Vector3.new(math.max(0.4, sz.X - 0.2), sz.Y, math.max(0.4, sz.Z - 0.2)), cf, DARK, SMOOTH)
	c.Transparency, c.CanCollide, c.CanQuery, c.CastShadow = 1, true, true, false
end

------------------------------------------------------------------------------------------------------ under decks
local function underDecks(level: Instance, root: Instance): string
	local shell = level.Structure:FindFirstChild("LabShell")
	local core = shell and shell:FindFirstChild("Core")
	local n = 0
	for _, p in core and core:GetChildren() or {} do
		local ring, idx = string.match(p.Name, "^Core_Ring(%d+)_(%d+)$")
		if not (p:IsA("BasePart") and ring and idx) then
			continue
		end
		local i = tonumber(idx) :: number
		local every = if ring == "0" then 2 else 3 -- (ring 0 is the band the Wing + hall viewports look up at)
		if ring == "36" or i % every ~= 0 then
			continue
		end
		local radial = Vector3.new(p.Position.X - CORE.X, 0, p.Position.Z - CORE.Z).Unit
		local depth = p.Size.Z -- (lab_layout ring(): the slab's local Z is radial)
		local bottom = p.Position.Y - p.Size.Y / 2
		local at = p.Position - radial * (depth / 2 - 2.2)
		local cf = CFrame.lookAt(Vector3.new(at.X, bottom - 0.2, at.Z), Vector3.new(at.X, bottom - 0.2, at.Z) + radial)
		local m = model("DeckLamp", zroot(root, 6), 6)
		part("Housing", m, Vector3.new(1.8, 0.32, 0.6), cf * CFrame.new(0, -0.01, 0), DARK)
		part("Bracket", m, Vector3.new(0.2, 0.18, 1.2), cf * CFrame.new(-0.7, 0.05, 0), CHANNEL)
		part("Bracket", m, Vector3.new(0.2, 0.18, 1.2), cf * CFrame.new(0.7, 0.05, 0), CHANNEL)
		local lens = part("Lens", m, Vector3.new(1.5, 0.08, 0.38), cf * CFrame.new(0, -0.2, 0), Color3.fromRGB(205, 228, 245), NEON)
		lens.Transparency = 0.15
		local l = Instance.new("PointLight")
		l.Color, l.Brightness, l.Range, l.Shadows = Color3.fromRGB(170, 205, 235), 0.55, 16, false
		l.Parent = lens
		n += 1
	end
	return ("deck lamps %d"):format(n)
end

---------------------------------------------------------------------------------------------------------- rod bay
local function rodBay(level: Instance, root: Instance): string
	local shell = level.Structure:FindFirstChild("LabShell")
	local bay = shell and shell:FindFirstChild("RodBay")
	local floor = bay and bay:FindFirstChild("RodBay_Floor") :: BasePart?
	if not (bay and floor) then
		return "rod bay: none"
	end
	local fy = floor.Position.Y + floor.Size.Y / 2 -- the floor's top
	local z = zroot(root, 6)
	local racks, runs = 0, 0
	local function ok(q: Vector3): boolean -- (on the bay's own run: past the core wall, short of the server wall)
		return Vector3.new(q.X - CORE.X, 0, q.Z - CORE.Z).Magnitude > 77.5 and q.Z < 432.6
	end
	for _, wn in { "RodBay_Wall1", "RodBay_Wall-1" } do
		local w = bay:FindFirstChild(wn) :: BasePart?
		if not w then
			continue
		end
		local wcf = w.CFrame
		local toC = floor.Position - w.Position
		local n = if wcf.RightVector:Dot(toC) > 0 then wcf.RightVector else -wcf.RightVector
		n = Vector3.new(n.X, 0, n.Z).Unit
		local along = wcf.LookVector
		local face = w.Position + n * (w.Size.X / 2)
		-- the usable run (u along the wall)
		local u0, u1 = math.huge, -math.huge
		for u = -w.Size.Z / 2, w.Size.Z / 2, 0.25 do
			if ok(face + along * u) then
				u0, u1 = math.min(u0, u), math.max(u1, u)
			end
		end
		if u1 - u0 < 8 then
			continue
		end
		local function at(u: number, y: number, out: number): Vector3
			return Vector3.new(face.X, fy + y, face.Z) + along * u + n * out
		end
		local rot = CFrame.lookAt(Vector3.zero, n).Rotation -- local -Z = into the bay, X along the wall
		local m = model("PipeRun", z, 6)
		-- two pipes high on the wall, clear of the pilasters (1.55 proud), flanged every ~12, on brackets every ~6
		for k, spec in { { 17.2, 2.05, 0.8, STEEL }, { 18.6, 1.85, 0.55, Color3.fromRGB(70, 98, 92) } } do
			local y, out, d, col = spec[1], spec[2], spec[3], spec[4]
			local a, b = at(u0 + 0.5, y, out), at(u1 - 0.5, y, out)
			local mid = (a + b) / 2
			part("Pipe", m, Vector3.new((b - a).Magnitude, d, d), CFrame.lookAt(mid, b) * CFrame.Angles(0, math.rad(90), 0), col, METAL, Enum.PartType.Cylinder)
			local u = u0 + 3 + k
			while u < u1 - 2 do
				local q = at(u, y, out)
				part("Flange", m, Vector3.new(0.18, d + 0.3, d + 0.3), CFrame.lookAt(q, q + along) * CFrame.Angles(0, math.rad(90), 0), CHANNEL, METAL, Enum.PartType.Cylinder)
				u += 12
			end
			u = u0 + 1.5
			while u < u1 - 1 do
				local q = at(u, y - d / 2 - 0.12, 0)
				local cf = CFrame.new(q + n * (out / 2 + 0.45)) * rot
				part("Bracket", m, Vector3.new(0.22, 0.2, out - 0.85), cf, CHANNEL) -- (from the kit's face to under the pipe)
				u += 6
			end
		end
		runs += 1
		-- spare control rods in open racks along the wall's foot (2 on a long wall, 1 on a short one)
		local len = u1 - u0
		local spots = if len > 40 then { u0 + len * 0.32, u0 + len * 0.7 } else { u0 + len * 0.5 }
		for _, u in spots do
			local r = model("RodRack", z, 6)
			local base = CFrame.new(at(u, 0, 2.75)) * rot
			part("Plinth", r, Vector3.new(4.8, 0.5, 1.5), base * CFrame.new(0, 0.25, 0), DARK)
			part("PlinthBand", r, Vector3.new(4.84, 0.14, 1.54), base * CFrame.new(0, 0.39, 0), HAZ, SMOOTH) -- (its top .04 under the plinth top)
			for _, s in { -1, 1 } do
				part("Upright", r, Vector3.new(0.28, 8.8, 0.28), base * CFrame.new(s * 2.25, 4.9, 0.55), CHANNEL)
				part("Upright", r, Vector3.new(0.28, 8.8, 0.28), base * CFrame.new(s * 2.25, 4.9, -0.55), CHANNEL)
			end
			for _, y in { 3.6, 7.4 } do
				part("Bar", r, Vector3.new(4.2, 0.18, 0.18), base * CFrame.new(0, y, -0.55), STEEL)
				part("Bar", r, Vector3.new(4.2, 0.18, 0.18), base * CFrame.new(0, y, 0.55), STEEL)
			end
			part("TopBar", r, Vector3.new(4.8, 0.24, 1.38), base * CFrame.new(0, 9.42, 0), CHANNEL)
			for k = 0, 5 do
				local x = -1.75 + k * 0.7
				if k == 4 then
					continue -- (one taken: the one in the core)
				end
				part("Rod", r, Vector3.new(7.6, 0.42, 0.42), base * CFrame.new(x, 0.5 + 3.85, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(112, 118, 122), METAL, Enum.PartType.Cylinder)
				part("RodCap", r, Vector3.new(0.3, 0.5, 0.5), base * CFrame.new(x, 8.28, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(70, 190, 220), NEON, Enum.PartType.Cylinder)
			end
			collider(r)
			racks += 1
		end
		-- the hazard band on the floor along the wall, in front of the racks
		do
			local a, b = at(u0 + 0.6, 0, 4.2), at(u1 - 0.6, 0, 4.2)
			local s = model("FloorBand", z, 6)
			part("Stripe", s, Vector3.new(0.35, 0.04, (b - a).Magnitude), CFrame.lookAt((a + b) / 2 + Vector3.new(0, 0.02, 0), b + Vector3.new(0, 0.02, 0)), HAZ, SMOOTH)
		end
	end
	-- chevron bands across both mouths (the core end + the server door end): yellow / black blocks
	local w1, w2 = bay:FindFirstChild("RodBay_Wall1") :: BasePart?, bay:FindFirstChild("RodBay_Wall-1") :: BasePart?
	if w1 and w2 then
		local across = Vector3.new(w2.Position.X - w1.Position.X, 0, w2.Position.Z - w1.Position.Z).Unit
		local along = w1.CFrame.LookVector
		if along:Dot(Vector3.new(0, 0, 1)) < 0 then
			along = -along
		end
		local mid = Vector3.new((w1.Position.X + w2.Position.X) / 2, fy, (w1.Position.Z + w2.Position.Z) / 2)
		for _, t in { -1, 1 } do
			-- the band's centre: 4 in from the end of the run along the bay axis
			local q = mid
			local step = 0
			repeat
				step += 0.5
				q = mid + along * t * step
			until not ok(q - across * 11 + along * t * 4) and not ok(q + across * 11 + along * t * 4) or step > 80
			q -= along * t * (if t > 0 then 9 else 4) -- (the door end: clear of the shutter, the bay meets it at 45)
			local s = model("Chevrons", z, 6)
			for k = -10, 10 do
				local c = q + across * (k * 1.05)
				part("Chevron", s, Vector3.new(1.0, 0.04, 1.6), CFrame.lookAt(c + Vector3.new(0, 0.05, 0), c + Vector3.new(0, 0.05, 0) + along), if k % 2 == 0 then HAZ else BLACK, SMOOTH)
			end
		end
	end
	return ("rod bay: pipe runs %d, rod racks %d"):format(runs, racks)
end

------------------------------------------------------------------------------------------------------ observatory
local function nearest(level: Instance, zone: number, name: string, at: Vector3): Model?
	local zf = level.Structure:FindFirstChild("LabDress")
	zf = zf and zf:FindFirstChild("Z" .. zone)
	local best, bd = nil, math.huge
	for _, m in zf and zf:GetChildren() or {} do
		if m:IsA("Model") and m.Name == name then
			local d = (m:GetPivot().Position - at).Magnitude
			if d < bd then
				best, bd = m, d
			end
		end
	end
	return if bd < 4 then best else nil
end

local function observatory(level: Instance, root: Instance): string
	local shell = level.Structure:FindFirstChild("LabShell")
	local obs = shell and shell:FindFirstChild("Obs")
	local dais = obs and obs:FindFirstChild("Obs_Dais") :: BasePart?
	if not obs then
		return "observatory: none"
	end
	local z = zroot(root, 7)
	local Y = 0
	local got = {}
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	-- the dais: a hazard nosing round its top edge (its two long + two short sides)
	if dais then
		local m = model("DaisEdge", z, 7)
		local c, s = dais.Position, dais.Size
		local top = c.Y + s.Y / 2
		part("Nose", m, Vector3.new(s.X + 0.1, 0.08, 0.3), CFrame.new(c.X, top + 0.04, c.Z - s.Z / 2 + 0.1), HAZ, SMOOTH)
		part("Nose", m, Vector3.new(s.X + 0.1, 0.08, 0.3), CFrame.new(c.X, top + 0.04, c.Z + s.Z / 2 - 0.1), HAZ, SMOOTH)
		part("Nose", m, Vector3.new(0.3, 0.08, s.Z - 0.5), CFrame.new(c.X - s.X / 2 + 0.1, top + 0.04, c.Z), HAZ, SMOOTH)
		part("Nose", m, Vector3.new(0.3, 0.08, s.Z - 0.5), CFrame.new(c.X + s.X / 2 - 0.1, top + 0.04, c.Z), HAZ, SMOOTH)
		part("Kick", m, Vector3.new(s.X + 0.06, s.Y - 0.1, 0.06), CFrame.new(c.X, c.Y - 0.03, c.Z - s.Z / 2 - 0.03), BLACK, SMOOTH)
		table.insert(got, "dais")
	end
	-- the supervisor's desk: three monitors on stands, a keyboard tray, facing the chair (+z), on the bench
	local desk = nearest(level, 7, "LabBench", Vector3.new(0, Y + 0.45, 416))
	if desk then
		local cf, sz = desk:GetBoundingBox()
		rp.FilterDescendantsInstances = { desk }
		local hit = workspace:Raycast(Vector3.new(cf.X, cf.Y + sz.Y, cf.Z), Vector3.new(0, -sz.Y, 0), rp)
		local top = if hit then hit.Position.Y else cf.Y + sz.Y / 2
		local face = CFrame.lookAt(Vector3.new(cf.X, top, cf.Z), Vector3.new(cf.X, top, cf.Z - 1)) -- local -Z toward the glass
		for k, x in { -2.5, 0, 2.5 } do
			local yaw = math.rad(({ -12, 0, 12 })[k])
			local base = face * CFrame.new(x, 0, -0.35) * CFrame.Angles(0, -yaw, 0)
			part("MonFoot", desk, Vector3.new(0.9, 0.08, 0.6), base * CFrame.new(0, 0.04, 0), DARK)
			part("MonNeck", desk, Vector3.new(0.16, 0.9, 0.16), base * CFrame.new(0, 0.5, 0.05), CHANNEL)
			part("MonBody", desk, Vector3.new(2.2, 1.35, 0.16), base * CFrame.new(0, 1.3, 0), DARK)
			local scr = part("MonScreen", desk, Vector3.new(1.98, 1.13, 0.04), base * CFrame.new(0, 1.3, 0.1), Color3.fromRGB(40, 118, 112), NEON)
			scr.Transparency = 0.2
		end
		part("Keyboard", desk, Vector3.new(1.8, 0.08, 0.6), face * CFrame.new(0, 0.05, 0.6), DARK)
		local sl = Instance.new("SurfaceLight")
		sl.Color, sl.Brightness, sl.Range, sl.Angle, sl.Face = Color3.fromRGB(90, 200, 190), 0.6, 8, 90, Enum.NormalId.Back
		sl.Parent = desk:FindFirstChild("MonScreen")
		table.insert(got, "monitors")
	end
	-- the core status board on the N wall between the lift's jamb and the bay pilaster (x 8.6..19): no text, a schematic
	do
		local m = model("StatusBoard", z, 7)
		local W, H = 9.6, 6.4
		local cf = CFrame.lookAt(Vector3.new(13.8, Y + 6.2, 431.78), Vector3.new(13.8, Y + 6.2, 420)) -- (its back .07 off the wall face)
		part("Backing", m, Vector3.new(W, H, 0.3), cf, Color3.fromRGB(26, 30, 34), SMOOTH)
		for _, s in { -1, 1 } do
			part("FrameH", m, Vector3.new(W + 0.3, 0.32, 0.42), cf * CFrame.new(0, s * (H / 2 + 0.06), -0.08), CHANNEL)
			part("FrameV", m, Vector3.new(0.32, H - 0.2, 0.42), cf * CFrame.new(s * (W / 2 + 0.06), 0, -0.08), CHANNEL)
		end
		-- the core schematic: the containment column, ring 0, the wall, the four bridges, the rod bay spoke (amber)
		local sc = cf * CFrame.new(-2.0, 0.2, -0.17)
		local function disc(nm: string, d: number, z0: number, col: Color3, mat: Enum.Material)
			part(nm, m, Vector3.new(0.04, d, d), sc * CFrame.new(0, 0, -z0) * CFrame.Angles(0, math.rad(90), 0), col, mat, Enum.PartType.Cylinder)
		end
		disc("RingWall", 5.2, 0.0, Color3.fromRGB(46, 128, 140), NEON)
		disc("RingWallIn", 4.8, 0.04, Color3.fromRGB(22, 26, 30), SMOOTH)
		disc("Ring0", 3.5, 0.08, Color3.fromRGB(46, 128, 140), NEON)
		disc("Ring0In", 3.1, 0.12, Color3.fromRGB(22, 26, 30), SMOOTH)
		disc("Column", 1.3, 0.16, Color3.fromRGB(70, 150, 170), NEON)
		for k = 0, 3 do
			part("Bridge", m, Vector3.new(0.14, 0.9, 0.04), sc * CFrame.new(0, 0, -0.18) * CFrame.Angles(0, 0, math.rad(k * 90 + 45)) * CFrame.new(0, 1.15, 0), Color3.fromRGB(46, 128, 140), NEON)
		end
		part("Spoke", m, Vector3.new(0.22, 1.2, 0.04), sc * CFrame.new(0, 0, -0.2) * CFrame.Angles(0, 0, math.rad(-45)) * CFrame.new(0, 2.85, 0), Color3.fromRGB(205, 150, 60), NEON)
		-- the indicator grid + the bar graphs on the right
		local rng = Random.new(31)
		local cols = { Color3.fromRGB(60, 170, 90), Color3.fromRGB(205, 150, 60), Color3.fromRGB(60, 170, 200), Color3.fromRGB(40, 44, 48) }
		for i = 0, 3 do
			for j = 0, 4 do
				local col = cols[rng:NextInteger(1, 4)]
				part("Lamp", m, Vector3.new(0.42, 0.42, 0.05), cf * CFrame.new(1.9 + i * 0.62, 1.9 - j * 0.62, -0.17), col, if col == cols[4] then SMOOTH else NEON)
			end
		end
		for i = 0, 4 do
			local h = rng:NextNumber(0.5, 1.6)
			part("Bar", m, Vector3.new(0.34, h, 0.05), cf * CFrame.new(1.9 + i * 0.5, -2.6 + h / 2, -0.17), Color3.fromRGB(60, 170, 200), NEON)
		end
		local sl = Instance.new("SurfaceLight")
		sl.Color, sl.Brightness, sl.Range, sl.Angle, sl.Face = Color3.fromRGB(110, 185, 205), 0.45, 9, 100, Enum.NormalId.Front
		sl.Parent = m:FindFirstChild("Backing")
		table.insert(got, "board")
	end
	-- filing cabinets on the -x wall's second bay (z 415..432), four drawers each
	for k, zz in { 417.2, 419.0, 420.8 } do
		local m = model("FileCabinet", z, 7)
		local base = CFrame.lookAt(Vector3.new(-28.0, Y, zz), Vector3.new(-20, Y, zz)) -- local -Z = its front (+x)
		local tall = if k == 2 then 3.6 else 4.4
		part("Body", m, Vector3.new(1.65, tall, 2.1), base * CFrame.new(0, tall / 2, 0), Color3.fromRGB(78, 86, 84), METAL)
		local nd = if k == 2 then 3 else 4
		for d = 0, nd - 1 do
			local y = 0.2 + (d + 0.5) * (tall - 0.3) / nd
			part("Drawer", m, Vector3.new(1.45, (tall - 0.3) / nd - 0.1, 0.06), base * CFrame.new(0, y, -1.08), Color3.fromRGB(88, 96, 94), METAL)
			part("Handle", m, Vector3.new(0.55, 0.09, 0.1), base * CFrame.new(0, y + 0.12, -1.15), STEEL)
			part("Label", m, Vector3.new(0.4, 0.2, 0.02), base * CFrame.new(0, y + 0.32, -1.12), Color3.fromRGB(196, 190, 170), SMOOTH)
		end
		if k == 1 then -- one drawer pulled open
			part("DrawerOpen", m, Vector3.new(1.35, 0.8, 1.3), base * CFrame.new(0, 0.2 + 2.5 * (tall - 0.3) / 4, -1.6), Color3.fromRGB(70, 78, 76), METAL)
		end
	end
	table.insert(got, "cabinets")
	-- the coffee machine, a carafe + mugs on the counter's top (parented to it: they move with it when LabFit fits it)
	local counter = nearest(level, 7, "Counter", Vector3.new(28.3, Y, 406.5))
	if counter then
		local cf, sz = counter:GetBoundingBox()
		rp.FilterDescendantsInstances = { counter }
		local hit = workspace:Raycast(Vector3.new(cf.X - 0.4, Y + 4.8, cf.Z + 2), Vector3.new(0, -4.6, 0), rp)
		if hit then
			local top = hit.Position.Y
			local base = CFrame.lookAt(Vector3.new(cf.X - 0.2, top, cf.Z + 2.5), Vector3.new(cf.X - 10, top, cf.Z + 2.5))
			part("CoffeeBody", counter, Vector3.new(1.2, 1.7, 1.1), base * CFrame.new(0, 0.85, 0.15), Color3.fromRGB(30, 32, 34), METAL)
			part("CoffeeHood", counter, Vector3.new(1.24, 0.3, 1.5), base * CFrame.new(0, 1.55, -0.05), Color3.fromRGB(44, 46, 48), METAL)
			local car = part("Carafe", counter, Vector3.new(0.7, 0.55, 0.55), base * CFrame.new(0, 0.38, -0.45) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(70, 50, 36), SMOOTH, Enum.PartType.Cylinder)
			car.Transparency = 0.35
			part("Pilot", counter, Vector3.new(0.12, 0.12, 0.04), base * CFrame.new(0.4, 1.2, -0.42), Color3.fromRGB(90, 200, 110), NEON)
			for k, off in { -1.4, -1.0, 1.3 } do
				part("Mug", counter, Vector3.new(0.4, 0.34, 0.34), base * CFrame.new(off, 0.2, -0.2 + k * 0.15) * CFrame.Angles(0, 0, math.rad(90)), if k == 2 then Color3.fromRGB(60, 90, 120) else Color3.fromRGB(205, 200, 190), SMOOTH, Enum.PartType.Cylinder)
			end
			table.insert(got, "coffee")
		end
	end
	-- ladder cable trays under the dropped ceiling: along the N wall's lane + down the +x side (clear of the ducts)
	local function tray(a: Vector3, b: Vector3)
		local m = model("Tray", z, 7)
		local L = (b - a).Magnitude
		local cf = CFrame.lookAt((a + b) / 2, b)
		for _, s in { -1, 1 } do
			part("Rail", m, Vector3.new(0.1, 0.35, L), cf * CFrame.new(s * 0.75, 0, 0), CHANNEL)
		end
		for u = -L / 2 + 0.5, L / 2 - 0.4, 1.0 do
			part("Rung", m, Vector3.new(1.4, 0.07, 0.16), cf * CFrame.new(0, -0.13, u), CHANNEL)
		end
		for k, x in { -0.4, 0, 0.38 } do
			part("Cable", m, Vector3.new(L - 0.2, 0.24, 0.24), cf * CFrame.new(x, -0.0 + 0.01 * k, 0) * CFrame.Angles(0, math.rad(90), 0), if k == 2 then Color3.fromRGB(70, 60, 40) else Color3.fromRGB(28, 28, 30), SMOOTH, Enum.PartType.Cylinder)
		end
		for u = -L / 2 + 1.5, L / 2 - 1, 4 do
			for _, s in { -1, 1 } do
				local q = (cf * CFrame.new(s * 0.75, 0.17, u)).Position
				part("Hanger", m, Vector3.new(0.08, 13.92 - q.Y, 0.08), CFrame.new(q.X, (q.Y + 13.92) / 2, q.Z), STEEL)
			end
		end
	end
	tray(Vector3.new(-27.5, Y + 9.85, 427.6), Vector3.new(26.6, Y + 9.85, 427.6))
	tray(Vector3.new(27.6, Y + 9.6, 400.6), Vector3.new(27.6, Y + 9.6, 426.6))
	table.insert(got, "trays")
	return "observatory: " .. table.concat(got, " ")
end

---------------------------------------------------------------------------------------------------------- glazing
local function glazing(level: Instance, root: Instance): string
	local shell = level.Structure:FindFirstChild("LabShell")
	local n = 0
	for _, g in shell and shell:GetDescendants() or {} do
		if not (g:IsA("BasePart") and g.Name == "DeconHub_PowerGlass") then
			continue
		end
		local thin = if g.Size.X < g.Size.Z then "X" else "Z"
		local nrm = if thin == "X" then g.CFrame.RightVector else g.CFrame.LookVector
		local along = if thin == "X" then g.CFrame.LookVector else g.CFrame.RightVector
		local W, H = math.max(g.Size.X, g.Size.Z), g.Size.Y
		local m = model("GlassFrame", zroot(root, 2), 2)
		for _, s in { -1, 1 } do
			local face = g.Position + nrm * s * (0.15 + 0.1)
			local rot = CFrame.lookAt(face, face + nrm * s).Rotation
			local function bar(nm: string, size: Vector3, u: number, y: number)
				part(nm, m, size, CFrame.new(face + along * u + Vector3.new(0, y, 0)) * rot, CHANNEL)
			end
			bar("Head", Vector3.new(W + 0.2, 0.4, 0.2), 0, H / 2 - 0.12)
			bar("Sill", Vector3.new(W + 0.2, 0.5, 0.2), 0, -H / 2 + 0.17)
			bar("Jamb", Vector3.new(0.4, H - 0.86, 0.2), -W / 2 + 0.12, 0)
			bar("Jamb", Vector3.new(0.4, H - 0.86, 0.2), W / 2 - 0.12, 0)
			for k = 1, 2 do
				bar("Mullion", Vector3.new(0.22, H - 0.86, 0.18), -W / 2 + k * W / 3, 0)
			end
			bar("Transom", Vector3.new(W - 0.6, 0.18, 0.16), 0, H * 0.18)
		end
		g.Transparency = 0.62 -- (a touch more there: it read as a flat grey sheet)
		n += 1
	end
	return ("glazing %d"):format(n)
end

-- a viewport's glass stands off the core wall's cut stub under it: the slot between them (.75) fell to nothing in the
-- lab_drops gate (a foot can't fit, the gate's flood still walks it): a hidden cap at the stub's top closes each slot
local function gapCaps(level: Instance, root: Instance): string
	local shell = level.Structure:FindFirstChild("LabShell")
	local n = 0
	local rp = RaycastParams.new()
	rp.RespectCanCollide = true
	for _, g in shell and shell:GetDescendants() or {} do
		if not (g:IsA("BasePart") and string.match(g.Name, "PortGlass$")) then
			continue
		end
		local thinX = g.Size.X < g.Size.Z
		local nrm = if thinX then g.CFrame.RightVector else g.CFrame.LookVector
		local along = if thinX then g.CFrame.LookVector else g.CFrame.RightVector
		local toCore = Vector3.new(CORE.X - g.Position.X, 0, CORE.Z - g.Position.Z)
		if nrm:Dot(toCore) < 0 then
			nrm = -nrm
		end
		local W, T = math.max(g.Size.X, g.Size.Z), math.min(g.Size.X, g.Size.Z)
		local bottom = g.Position.Y - g.Size.Y / 2
		-- the stub's top: the highest hit 1.4 behind the glass, its bottom's height down to 4 under it
		local top, gapAt = nil, {}
		for k = -4, 4 do
			local base = g.Position + along * (k * W / 9)
			local behind = Vector3.new(base.X, bottom, base.Z) + nrm * (T / 2 + 1.4)
			local r = workspace:Raycast(behind, Vector3.new(0, -4, 0), rp)
			if r then
				top = math.max(top or -math.huge, r.Position.Y)
			end
			local slot = Vector3.new(base.X, bottom - 0.05, base.Z) + nrm * (T / 2 + 0.2)
			if not workspace:Raycast(slot, Vector3.new(0, -12, 0), rp) then
				table.insert(gapAt, k)
			end
		end
		if top and #gapAt > 0 then
			local c = Vector3.new(g.Position.X, top - 0.3, g.Position.Z) + nrm * (T / 2 + 0.6)
			local cap = part("ViewportGapCap", model("SlotSeal", root), Vector3.new(W, 0.6, 1.2), CFrame.lookAt(c, c + nrm), DARK, SMOOTH)
			cap.Transparency, cap.CanCollide, cap.CanQuery, cap.CastShadow = 1, true, true, false
			n += 1
		end
	end
	return ("viewport slot caps %d"):format(n)
end

function LabFinish.apply(level: Instance, Layout): string
	local old = level.Structure:FindFirstChild("LabFinish")
	if old then
		old:Destroy()
	end
	local root = Instance.new("Model")
	root.Name = "LabFinish"
	root.Parent = level.Structure
	local out = {}
	for _, f in { underDecks, rodBay, observatory, glazing, gapCaps } do
		local ok, r = pcall(f :: any, level, root)
		table.insert(out, if ok then r else "LabFinish FAILED " .. tostring(r))
	end
	return table.concat(out, ", ")
end

return LabFinish
