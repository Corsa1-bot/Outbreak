-- Map 3 The Lab, the Reactor Core's end-game dressing + its connections (user 2026-12-19: "there's a lot of parts that
-- aren't connected properly like the beams to the main containment cell but also the whole area needs work as the players
-- will be here near end game"). Run from BuildLab.dress() after LabFinish, before LabFit. Numbers: maps/Lab/lab_layout.py
-- (CORE, R_IN, PIT, RING0/18/36, CROOF, COL_R, BRIDGE_TH, the flights, the clamp hooks).
--   * CONNECTIONS (gate: tools/review/lab_core.luau): every structural member carries attr Member + its two end points
--     (EndA / EndB); each end lies on (within .1 of) a real support. Clamp arms: a wall socket + base plate + gussets at the
--     outer end, a bolted flange on the column at the inner end. Bridges: two stringers under the deck from the collar's
--     underside to ring 0's (CanQuery: LabCore's smash drops them with the deck). Ring 0 + the collar: knee brackets
--     (arm + strut) from the wall / the column under every slab bay. Flights: a channel stringer each side from the lower
--     deck to the head landing, its top on the nose line.
--   * ARENA: riser pipe bundles up the shaft wall between the decks (a flange at each deck), wall vents, hazard edges on
--     every deck's inner edge, pit machinery (pump skids round the column foot, coolant mains along the pit floor, valve
--     wheels), red beacons, a cyan underglow under the collar, lit soffits under ring +18 / +36's inner edges, and cover
--     (consoles, crate stacks, coolant tanks: colliders) against the wall on ring 0 + in the pit, clear of the flights,
--     bridges, wall openings, the rod's path (45 deg) and every viewport's axis (no member axial to a viewport, A15).
-- Render-only unless solid(); rebuilt from scratch on every call.
local CollectionService = game:GetService("CollectionService")

local LabCoreDress = {}

local CORE = Vector3.new(0, 0, 354)
local R_IN, PIT, RING0, RING18, RING36, CROOF, COL_R = 70, -70, -46, -28, -10, 44, 16
local HOLES = { 0, 45, 90, 180, 270 } -- the core wall's openings (viewports, the Rod Bay spoke, the Observatory)
local VPORT = { 0, 90, 180, 270 }
local BRIDGES = { 45, 135, 225, 315 }
local RISERS = { 122.5, 142.5, 222.5, 302.5, 322.5 } -- (the wall riser bundles: nothing against the wall in front of them)
local METAL, SMOOTH, DIAMOND, NEON = Enum.Material.Metal, Enum.Material.SmoothPlastic, Enum.Material.DiamondPlate, Enum.Material.Neon
local CYL = Enum.PartType.Cylinder
local STEEL, DARK, CHANNEL, HAZ, BLACK = Color3.fromRGB(92, 98, 106), Color3.fromRGB(36, 38, 42), Color3.fromRGB(58, 62, 68),
	Color3.fromRGB(196, 150, 40), Color3.fromRGB(24, 24, 26)
local PIPE, PIPE2, RED = Color3.fromRGB(70, 92, 96), Color3.fromRGB(120, 112, 92), Color3.fromRGB(220, 40, 30)

local root: Model
local zroot: Model -- (root.Z6: MapCull's unit folder, the core is zone 6)
local nMembers = 0

local function polar(r: number, th: number, y: number): Vector3
	local t = math.rad(th)
	return Vector3.new(CORE.X + r * math.sin(t), y, CORE.Z + r * math.cos(t))
end
local function out(th: number): Vector3 -- radial, outward
	local t = math.rad(th)
	return Vector3.new(math.sin(t), 0, math.cos(t))
end
local function angd(a: number, b: number): number
	return math.abs((a - b + 180) % 360 - 180)
end
local function nearAny(th: number, list: { number }, d: number): boolean
	for _, t in list do
		if angd(th, t) < d then
			return true
		end
	end
	return false
end
local function model(name: string, parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end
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
local function solid(p: BasePart): BasePart
	p.CanCollide, p.CanQuery = true, true
	return p
end
local function rod(name: string, parent: Instance, a: Vector3, b: Vector3, d: number, color: Color3, material: Enum.Material?): Part
	local c, l = (a + b) / 2, (b - a).Magnitude
	return part(name, parent, Vector3.new(l, d, d), CFrame.lookAt(c, b) * CFrame.Angles(0, math.rad(90), 0), color, material, CYL)
end
-- a structural member: a box from a to b (its long axis), w wide, h deep, "up" roughly up; tagged for the gate
local function member(name: string, parent: Instance, a: Vector3, b: Vector3, w: number, h: number, color: Color3, up: Vector3?): Part
	local c, l = (a + b) / 2, (b - a).Magnitude
	local dir = (b - a).Unit
	local u = up or Vector3.yAxis
	if math.abs(dir:Dot(u)) > 0.98 then
		u = Vector3.xAxis
	end
	local p = part(name, parent, Vector3.new(w, h, l), CFrame.lookAt(c, c + dir, u), color, METAL)
	p:SetAttribute("Member", true)
	p:SetAttribute("EndA", a)
	p:SetAttribute("EndB", b)
	nMembers += 1
	return p
end
local function glow(p: BasePart): BasePart
	p.Material, p.CastShadow = NEON, false
	p.Name = "LabLens_Glow_" .. p.Name
	return p
end
local function light(parent: BasePart, kind: string, color: Color3, range: number, bright: number, face: Enum.NormalId?, angle: number?)
	local l = Instance.new(kind) :: any
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, bright, false
	if face then
		l.Face = face
	end
	if angle then
		l.Angle = angle
	end
	l.Parent = parent
	return l
end

-- the support under a point: the first collider / shell part a ray finds going down (or nil)
local downRP = RaycastParams.new()
downRP.FilterType = Enum.RaycastFilterType.Include

-- the shaft wall's face at (th, y): a ray out from the ring finds the shell wall (map3 core review C2/C3: plates + beacons set
-- from R_IN * cos 2.5 stood .10-.16 off the real face). Returns the hit point + the inward normal (level)
local function wallAt(th: number, y: number): (Vector3, Vector3)
	local o = out(th)
	local r = workspace:Raycast(polar(R_IN - 8, th, y), o * 14, downRP)
	if r then
		return r.Position, Vector3.new(r.Normal.X, 0, r.Normal.Z).Unit
	end
	return polar(R_IN * math.cos(math.rad(2.5)), th, y), -o
end
-- a wall-mounted box: its back face .03 into the wall, LookVector = inward (CFrame.new(0, 0, -d) steps away from the wall);
-- attr WallMount: lab_core checks it sits flush (back within .05 of the wall)
local function mount(name: string, parent: Instance, size: Vector3, th: number, y: number, color: Color3, embed: number?): (Part, CFrame, Vector3, Vector3)
	local hit, n = wallAt(th, y)
	local e = embed or 0.03
	local c = hit - n * e + n * (size.Z / 2)
	local cf = CFrame.lookAt(c, c + n)
	local p = part(name, parent, size, cf, color, METAL)
	p:SetAttribute("WallMount", true)
	return p, cf, hit, n
end
-- the radius where the radial line at th meets the plane through point f with normal n
local function radAtPlane(th: number, f: Vector3, n: Vector3): number
	local o = out(th)
	local d = o:Dot(n)
	if math.abs(d) < 1e-3 then
		return (Vector3.new(f.X, 0, f.Z) - Vector3.new(CORE.X, 0, CORE.Z)).Magnitude
	end
	return (Vector3.new(f.X - CORE.X, 0, f.Z - CORE.Z)):Dot(n) / d
end

------------------------------------------------------------------------------------------- the clamp arms' two mounts
local function clamps(level: Instance): number
	local m = model("ClampMounts", zroot)
	local n = 0
	local dress = level.Structure:FindFirstChild("LabDress")
	local z6 = dress and dress:FindFirstChild("Z6")
	for _, c in (z6 and z6:GetChildren() or {}) do
		if c.Name ~= "Clamp" or not c:IsA("Model") then
			continue
		end
		-- the arm: the kit's long piece; its axis along its local Z
		local arm, len = nil, 0
		for _, p in c:GetDescendants() do
			if p:IsA("BasePart") and p.Size.Z > len then
				arm, len = p, p.Size.Z
			end
		end
		if not arm or len < 20 then
			continue
		end
		local cf = arm.CFrame
		local e1, e2 = (cf * CFrame.new(0, 0, len / 2)).Position, (cf * CFrame.new(0, 0, -len / 2)).Position
		local function rad(p: Vector3): number
			return Vector2.new(p.X - CORE.X, p.Z - CORE.Z).Magnitude
		end
		local inner, outer = e1, e2
		if rad(e1) > rad(e2) then
			inner, outer = e2, e1
		end
		local o = Vector3.new(outer.X - CORE.X, 0, outer.Z - CORE.Z).Unit
		local th = math.deg(math.atan2(o.X, o.Z))
		local y = outer.Y
		local sx, sy = arm.Size.X, arm.Size.Y
		local rOut = rad(outer)
		-- the base plate flush on the wall face behind the arm's end (found by a ray), gussets above + below, bolts
		local _, pcf, _, nrm = mount("BasePlate", m, Vector3.new(sx + 4, sy + 5, 0.6), th, y, CHANNEL)
		local front = (pcf * CFrame.new(0, 0, -0.3)).Position
		local wallR = radAtPlane(th, front, nrm) -- (the plate's front face on the arm's line)
		-- the socket: a steel box the arm's end sits in, from 1.6 inside its end into the plate (.05)
		local s0, s1 = rOut - 1.6, wallR + 0.05
		local sc = polar((s0 + s1) / 2, th, y)
		local socket = part("ArmSocket", m, Vector3.new(sx + 0.7, sy + 0.7, s1 - s0), CFrame.lookAt(sc, sc + o), DARK)
		socket:SetAttribute("Member", true)
		socket:SetAttribute("EndA", polar(s0, th, y))
		socket:SetAttribute("EndB", polar(s1 - 0.05, th, y))
		nMembers += 1
		for _, e in { -1, 1 } do
			local g = Instance.new("WedgePart")
			g.Name, g.Anchored, g.CanCollide, g.CanQuery, g.CanTouch = "Gusset", true, false, false, false
			g.Size = Vector3.new(0.4, 2.2, 2.4)
			-- (its right angle in the corner of plate + socket, sloping away from the socket)
			local gc = polar(wallR - 1.18, th, y + e * (sy / 2 + 0.35 + 1.1))
			g.CFrame = CFrame.lookAt(gc, gc - o) * (if e > 0 then CFrame.new() else CFrame.Angles(0, 0, math.pi))
			g.Color, g.Material = CHANNEL, METAL
			g.Parent = m
			for _, k in { -1, 1 } do
				local b = polar(wallR - 0.03, th, y + e * (sy / 2 + 1.8)) + Vector3.new(o.Z, 0, -o.X) * k * (sx / 2 + 1.2)
				part("Bolt", m, Vector3.new(0.12, 0.45, 0.45), CFrame.lookAt(b, b + o) * CFrame.Angles(0, math.rad(90), 0), STEEL, METAL, CYL)
			end
		end
		-- the column flange at the inner end: a bolted plate on the ribs' outer face round the arm
		local cr = COL_R + 1.1
		local fc = polar(cr + 0.25, th, inner.Y)
		local fl = part("ColFlange", m, Vector3.new(sx + 2.2, sy + 2.2, 0.5), CFrame.lookAt(fc, fc + o), CHANNEL)
		fl:SetAttribute("Member", true)
		fl:SetAttribute("EndA", polar(cr, th, inner.Y))
		fl:SetAttribute("EndB", polar(cr + 0.5, th, inner.Y))
		nMembers += 1
		for _, k in { -1, 1 } do
			for _, e in { -1, 1 } do
				local b = polar(cr + 0.55, th, inner.Y + e * (sy / 2 + 0.6)) + Vector3.new(o.Z, 0, -o.X) * k * (sx / 2 + 0.6)
				part("Bolt", m, Vector3.new(0.14, 0.4, 0.4), CFrame.lookAt(b, b + o) * CFrame.Angles(0, math.rad(90), 0), STEEL, METAL, CYL)
			end
		end
		-- the arm itself goes into the gate as a member: carried by its socket on the wall and by the column flange it
		-- passes through (its tip, the jaw, grips the giant inside the column: that end is the flange crossing)
		arm:SetAttribute("Member", true)
		arm:SetAttribute("EndA", inner + (outer - inner).Unit * ((cr + 0.25) - rad(inner)))
		arm:SetAttribute("EndB", outer)
		nMembers += 1
		n += 1
	end
	return n
end

------------------------------------------------------------------------------------------ bridges, ring 0 + the collar
local function supports(level: Instance, Layout): (number, number)
	local m = model("Supports", zroot)
	local nb, nk = 0, 0
	-- bridges: two stringers under each deck + cross ties; CanQuery so LabCore's smash takes them with the deck
	for _, th in BRIDGES do
		local o = out(th)
		local side = Vector3.new(o.Z, 0, -o.X)
		local yTop = RING0 - 0.36 - 0.4 - 0.01 -- the bridge's underside
		local bm = model("BridgeFrame", m)
		for _, k in { -1, 1 } do
			local a = polar(COL_R + 7.0, th, yTop - 0.55) + side * k * 3
			local b = polar(57.2, th, yTop - 0.55) + side * k * 3
			member("Stringer", bm, a, b, 0.5, 1.1, CHANNEL)
		end
		for i = 0, 5 do
			local r = 26 + i * 5.8
			part("CrossTie", bm, Vector3.new(6.46, 0.5, 0.4), CFrame.lookAt(polar(r, th, yTop - 0.3), polar(r, th, yTop - 0.3) + o), STEEL)
		end
		for _, p in bm:GetDescendants() do
			if p:IsA("BasePart") then
				p.CanQuery = true
			end
		end
		nb += 1
	end
	-- knee brackets: under ring 0 from the wall, under the collar from the column; one per bay, clear of the bridges,
	-- the flights' feet and the wall openings
	local function knee(th: number, rWall: number, rTip: number, y: number, drop: number)
		local yb = y - 0.85 -- (the deck's underside: slabs alternate 0 / -.04, .8 thick)
		local rIn -- (the arm + strut start .1 inside the plate: no end face on the plate's face)
		if rTip < rWall then -- (from the shaft wall: the plate flush on the real face)
			local _, pcf, _, nrm = mount("KneePlate", m, Vector3.new(1.6, drop + 0.6, 0.5), th, yb - drop / 2, DARK)
			rIn = radAtPlane(th, (pcf * CFrame.new(0, 0, -0.25)).Position, nrm) + 0.1
		else -- (from the column's ribs)
			local pc = polar(rWall + 0.25, th, yb - drop / 2)
			part("KneePlate", m, Vector3.new(1.6, drop + 0.6, 0.5), CFrame.lookAt(pc, pc + out(th)), DARK)
			rIn = rWall + 0.4
		end
		local a, b = polar(rIn, th, yb - 0.3), polar(rTip, th, yb - 0.3)
		member("KneeArm", m, a, b, 0.45, 0.6, CHANNEL)
		local foot = polar(rIn, th, yb - drop)
		local tip = polar(rWall + (rTip - rWall) * 0.75, th, yb - 0.6)
		member("KneeStrut", m, foot, tip, 0.35, 0.35, STEEL)
		nk += 1
	end
	local wallR = R_IN * math.cos(math.rad(2.5)) - 0.01
	for k = 0, 23 do
		local th = 7.5 + k * 15
		if not nearAny(th, HOLES, 9) and not nearAny(th, BRIDGES, 6) then
			knee(th, wallR, 57.2, RING0, 4.5)
		end
	end
	for k = 0, 11 do
		local th = 15 + k * 30 -- (on the column's ribs: their outer face at r 17.06)
		if not nearAny(th, BRIDGES, 8) then
			knee(th, COL_R + 1.07, COL_R + 7.5, RING0, 3.5)
		end
	end
	return nb, nk
end

-------------------------------------------------------------------------------------- the core flights' stringers
local function flightStringers(Layout): number
	local m = model("FlightStringers", zroot)
	local groups = {}
	for _, b in Layout.Boxes do
		local name = b.k == "stair" and string.match(b.n, "^(Core_Flight%w+)_T%d+$")
		if name then
			groups[name] = groups[name] or {}
			table.insert(groups[name], b)
		end
	end
	local n = 0
	for name, list in groups do
		table.sort(list, function(a, b)
			return a.c[2] < b.c[2]
		end)
		local lo, hi = list[1], list[#list]
		local tLo, tHi = lo.c[2] + lo.s[2] / 2, hi.c[2] + hi.s[2] / 2
		local cLo, cHi = Vector3.new(lo.c[1], 0, lo.c[3]), Vector3.new(hi.c[1], 0, hi.c[3])
		local dir = (cHi - cLo).Unit
		local run = lo.s[3]
		local dy = (tHi - tLo) / math.max(1, #list - 1)
		local width = lo.s[1]
		local side = Vector3.new(dir.Z, 0, -dir.X)
		-- the nose line: from the lower deck at the foot (a tread below the first) to the head (the last tread's back edge)
		local footP = cLo - dir * (run / 2) -- the first tread's front edge, at the lower deck's level
		local headP = cHi + dir * (run / 2)
		local yFoot, yHead = tLo - dy, tHi
		for _, k in { -1, 1 } do
			local off = side * k * (width / 2 + 0.3) -- (under the flight's side rail posts: they stand on it, trimRails)
			-- (its centre .6 under the nose line, 1.2 deep: the top edge on the noses, the ends inside the decks / landings)
			local a = Vector3.new(footP.X, yFoot - 0.6, footP.Z) + off - dir * 0.6
			local b = Vector3.new(headP.X, yHead - 0.6, headP.Z) + off + dir * 0.4
			member("Stringer", m, a, b, 0.3, 1.2, CHANNEL)
		end
		n += 1
	end
	return n
end

---------------------------------------------------------------------------------------------------- the shaft wall
local function shaft(): number
	local m = model("Shaft", zroot)
	local n = 0
	local decks = { PIT, RING0, RING18, RING36, CROOF }
	-- riser bundles: three pipes at r 68.6 between the decks, a flange collar where each meets a deck, wall clips
	-- (between the wall ribs (12.5 + 20k), off the openings + the floods (22.5 + 45k) over ring +36)
	for _, th in RISERS do
		local t = Vector3.new(out(th).Z, 0, -out(th).X)
		for i = 1, #decks - 1 do
			local y0, y1 = decks[i] + (if i == 1 then 0 else 0), decks[i + 1] - 0.85
			if i == 1 then
				y0 = PIT
			end
			for j = -1, 1 do
				local base = polar(68.4 - math.abs(j) * 0.3, th, 0) + t * j * 1.1
				local d = if j == 0 then 1.0 else 0.7
				rod("Riser", m, Vector3.new(base.X, y0, base.Z), Vector3.new(base.X, y1, base.Z), d, if j == 0 then PIPE else PIPE2)
				if i > 1 then
					part("DeckFlange", m, Vector3.new(0.25, d + 0.5, d + 0.5), CFrame.new(base.X, y0 + 0.12, base.Z) * CFrame.Angles(0, 0, math.rad(90)), DARK, METAL, CYL)
				end
				part("DeckFlange", m, Vector3.new(0.25, d + 0.5, d + 0.5), CFrame.new(base.X, y1 - 0.12, base.Z) * CFrame.Angles(0, 0, math.rad(90)), DARK, METAL, CYL)
			end
			local y = y0 + 3
			while y < y1 - 2 do
				mount("PipeClip", m, Vector3.new(3.6, 0.3, 1.4), th, y, CHANNEL, 0.02)
				y += 7
			end
		end
		n += 1
	end
	-- vents: a louvred grille on the wall over each deck, between the ribs
	for _, ry in { RING0, RING18, RING36 } do
		for _, th in { 62.5, 162.5, 242.5, 342.5 } do
			local clash = false -- (not over a clamp's wall plate)
			for _, bp in zroot.ClampMounts:GetChildren() do
				if bp.Name == "BasePlate" and (bp.Position - polar(69, th, ry + 6.5)).Magnitude < 8 then
					clash = true
				end
			end
			if clash then
				continue
			end
			local _, cf = mount("VentFrame", m, Vector3.new(4.4, 2.6, 0.25), th, ry + 6.5, DARK)
			for k = 0, 4 do
				part("Louvre", m, Vector3.new(4.0, 0.12, 0.5), cf * CFrame.new(0, -1.0 + k * 0.5, -0.2) * CFrame.Angles(math.rad(-30), 0, 0), CHANNEL)
			end
		end
	end
	return n
end

-------------------------------------------------------------------------------------- deck edges, soffits, underglow
local function edges(Layout): number
	local m = model("DeckEdges", zroot)
	local n = 0
	-- the flights' landings lap the decks' inner edges: no band under / in them (their tops sit .08 over the deck)
	local lands = {}
	for _, bx in Layout.Boxes do
		if string.match(bx.n, "^Core_Flight%w+_L%d$") then
			table.insert(lands, { cf = CFrame.new(bx.c[1], bx.c[2], bx.c[3]) * CFrame.Angles(0, math.rad(bx.yaw or 0), 0), h = Vector3.new(bx.s[1], bx.s[2] + 1, bx.s[3]) / 2 + Vector3.new(0.15, 0, 0.15) })
		end
	end
	local function inLanding(p: Vector3): boolean
		for _, l in lands do
			local q = l.cf:PointToObjectSpace(p)
			if math.abs(q.X) < l.h.X and math.abs(q.Y) < l.h.Y and math.abs(q.Z) < l.h.Z then
				return true
			end
		end
		return false
	end
	for _, d in { { RING0, 56.0 }, { RING18, 60.0 }, { RING36, 60.0 } } do
		local y, rin = d[1], d[2]
		for k = 0, 71 do
			local th = 2.5 + k * 5
			if d[1] == RING0 and nearAny(th, BRIDGES, 6) then
				continue
			end
			-- a hazard band .9 in from the inner edge, alternating yellow / black chevron blocks, .06 over the higher slab
			local r = rin + 1.0
			local w = 2 * r * math.sin(math.rad(2.5)) - 0.06
			local c = polar(r, th, y + 0.035)
			local cfb = CFrame.lookAt(c, c + out(th))
			local hit = false
			for _, q in { Vector3.new(-w / 2, 0, -0.23), Vector3.new(w / 2, 0, -0.23), Vector3.new(-w / 2, 0, 0.23), Vector3.new(w / 2, 0, 0.23), Vector3.zero } do
				if inLanding(cfb * q) then
					hit = true
				end
			end
			if hit then -- (map3 core review C5: a band block under a landing's top z-fought it)
				continue
			end
			part("EdgeBand", m, Vector3.new(w, 0.05, 0.45), CFrame.lookAt(c, c + out(th)), if k % 2 == 0 then HAZ else BLACK, SMOOTH)
			n += 1
			-- the soffit: a lit strip under every ring's inner edge (ring 0's underside fills the top third of the S + N
			-- viewports: map3 core review C8)
			if k % 2 == 0 then
				local sc = polar(rin + 0.5, th, y - 0.92)
				glow(part("Soffit", m, Vector3.new(w * 2 - 0.4, 0.08, 0.3), CFrame.lookAt(sc, sc + out(th)), Color3.fromRGB(200, 226, 236), SMOOTH))
			end
		end
	end
	-- the collar's underglow: a cyan strip under its outer edge, round the column
	for k = 0, 23 do
		local th = 7.5 + k * 15
		if nearAny(th, BRIDGES, 9) then
			continue
		end
		local r = COL_R + 7.6
		local w = 2 * r * math.sin(math.rad(7.5)) - 0.1
		local c = polar(r, th, RING0 - 0.92)
		local g = glow(part("Underglow", m, Vector3.new(w, 0.1, 0.25), CFrame.lookAt(c, c + out(th)), Color3.fromRGB(90, 220, 255), SMOOTH))
		if k % 12 == 1 then -- (two lights for the whole strip: the core's light budget)
			light(g, "PointLight", Color3.fromRGB(90, 220, 255), 22, 0.7)
		end
	end
	return n
end

----------------------------------------------------------------------------------------------------- pit machinery
local function pit(): number
	local m = model("PitMachinery", zroot)
	local n = 0
	-- pump skids round the column's foot (off every viewport axis by 15+), valve wheels on top
	for k = 0, 7 do
		local th = 22.5 + k * 45
		local c = polar(COL_R + 3.6, th, PIT)
		local cf = CFrame.lookAt(c, c + out(th))
		local sk = model("PumpSkid", m)
		solid(part("Skid", sk, Vector3.new(4.2, 0.5, 3.4), cf * CFrame.new(0, 0.25, 0), DARK))
		solid(part("Pump", sk, Vector3.new(3.0, 2.4, 2.4), cf * CFrame.new(0, 1.7, 0) * CFrame.Angles(0, math.rad(90), 0), PIPE, METAL, CYL))
		part("Motor", sk, Vector3.new(1.6, 1.8, 1.8), cf * CFrame.new(0, 1.7, 1.7) * CFrame.Angles(0, math.rad(90), 0), CHANNEL, METAL, CYL)
		part("Wheel", sk, Vector3.new(0.15, 1.4, 1.4), cf * CFrame.new(0, 3.2, -0.2) * CFrame.Angles(0, 0, math.rad(90)), RED, METAL, CYL)
		rod("Stem", sk, (cf * CFrame.new(0, 2.9, -0.2)).Position, (cf * CFrame.new(0, 3.15, -0.2)).Position, 0.18, STEEL)
		-- the feed into the column base
		rod("Feed", sk, (cf * CFrame.new(0, 1.7, -1.2)).Position, polar(COL_R + 1.05, th, PIT + 1.7), 0.9, PIPE)
		part("FeedFlange", sk, Vector3.new(0.25, 1.5, 1.5), CFrame.lookAt(polar(COL_R + 1.2, th, PIT + 1.7), polar(COL_R + 3, th, PIT + 1.7)) * CFrame.Angles(0, math.rad(90), 0), DARK, METAL, CYL)
		n += 1
	end
	-- coolant mains: from the wall to four skids, low on the pit floor on saddles (render-only: the agents walk over)
	for _, th in { 22.5, 157.5, 202.5, 337.5 } do
		local _, fcf = mount("WallFlange", m, Vector3.new(1.8, 1.8, 0.3), th, PIT + 0.75, DARK)
		local a, b = (fcf * CFrame.new(0, 0, -0.05)).Position, polar(COL_R + 5.0, th, PIT + 0.75)
		local p = rod("CoolantMain", m, a, b, 1.1, PIPE)
		p:SetAttribute("Member", true)
		p:SetAttribute("EndA", a)
		p:SetAttribute("EndB", b)
		nMembers += 1
		local r = COL_R + 9
		while r < R_IN - 4 do
			part("Saddle", m, Vector3.new(1.6, 0.25, 0.6), CFrame.lookAt(polar(r, th, PIT + 0.12), polar(r, th, PIT + 0.12) + out(th)), DARK)
			r += 8
		end
		part("Valve", m, Vector3.new(0.15, 1.3, 1.3), CFrame.new(polar(R_IN - 8, th, PIT + 1.75)) * CFrame.Angles(0, 0, math.rad(90)), RED, METAL, CYL)
		rod("ValveStem", m, polar(R_IN - 8, th, PIT + 1.3), polar(R_IN - 8, th, PIT + 1.7), 0.2, STEEL)
	end
	return n
end

--------------------------------------------------------------------------- ring 0's underside + the pit floor (C8)
local function underside(): number
	local m = model("Underside", zroot)
	local n = 0
	-- joists: a channel under every slab seam of ring 0 (5 deg), wall to the inner edge, off the knee brackets + bridges;
	-- a lit panel line between them in the viewports' sectors (the S + N glass looks straight up at it)
	local yb = RING0 - 0.85
	for k = 0, 71 do
		local th = k * 5
		if nearAny(th, BRIDGES, 6) or nearAny(th, HOLES, 3) then
			continue
		end
		local rw = R_IN * math.cos(math.rad(2.5)) - 0.4
		local a, b = polar(56.6, th, yb - 0.2), polar(rw, th, yb - 0.2)
		part("Joist", m, Vector3.new(0.3, 0.4, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), CHANNEL)
		n += 1
		if (angd(th, 180) < 30 or angd(th, 0) < 30) and k % 2 == 1 then
			-- (a dim panel light between two joists, not a white spoke: the first pass read as glaring radial streaks)
			local c = polar(64, th + 2.5, yb - 0.06)
			glow(part("PanelLine", m, Vector3.new(0.9, 0.08, 4), CFrame.lookAt(c, c + out(th + 2.5)), Color3.fromRGB(62, 84, 96), SMOOTH))
		end
	end
	return n
end

local function pitFloor(): number
	local m = model("PitFloor", zroot)
	local n = 0
	local y = PIT + 0.03 -- (overlays .03 over the floor, never on it; each kind on its own radius band: no overlap)
	-- a drain channel ring at r 34: a dark trough strip with steel grate bars across it
	for k = 0, 35 do
		local th = k * 10 + 5
		local r = 34
		local w = 2 * r * math.sin(math.rad(5)) - 0.08
		local c = polar(r, th, y)
		local cf = CFrame.lookAt(c, c + out(th))
		part("Drain", m, Vector3.new(w, 0.04, 1.4), cf, BLACK, SMOOTH)
		for j = -2, 2 do
			part("Grate", m, Vector3.new(0.12, 0.06, 1.3), cf * CFrame.new(j * w / 5, 0.03, 0), STEEL)
		end
		n += 1
	end
	-- diamond floor plates between the coolant mains (r 42..50) with corner bolts
	for _, th in { 67.5, 112.5, 247.5, 292.5 } do
		local c = polar(46, th, y)
		local cf = CFrame.lookAt(c, c + out(th))
		part("FloorPlate", m, Vector3.new(7, 0.04, 7), cf, Color3.fromRGB(70, 74, 80), DIAMOND)
		for _, q in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do
			part("Bolt", m, Vector3.new(0.1, 0.35, 0.35), cf * CFrame.new(q[1] * 3.1, 0.05, q[2] * 3.1) * CFrame.Angles(0, 0, math.rad(90)), STEEL, METAL, CYL)
		end
		n += 1
	end
	-- stencils (no text): a yellow walk line ring at r 40 broken every 30 deg, hazard chevron pads round each pump skid
	for k = 0, 35 do
		if k % 3 == 2 then
			continue
		end
		local th = k * 10 + 5
		local c = polar(40, th, y)
		part("WalkLine", m, Vector3.new(2 * 40 * math.sin(math.rad(5)) - 0.2, 0.04, 0.3), CFrame.lookAt(c, c + out(th)), HAZ, SMOOTH)
	end
	for k = 0, 7 do
		local th = 22.5 + k * 45
		local c = polar(COL_R + 3.6, th, y)
		local cf = CFrame.lookAt(c, c + out(th))
		for i = -3, 3 do
			part("Chevron", m, Vector3.new(0.5, 0.04, 0.5), cf * CFrame.new(i * 0.85, 0, -2.4), if i % 2 == 0 then HAZ else BLACK, SMOOTH)
		end
		n += 1
	end
	return n
end

------------------------------------------------------------------------------------------------- beacons + cover
local function beacons(): number
	local m = model("Beacons", zroot)
	local n = 0
	for _, ry in { RING0, RING18 } do
		for k = 0, 3 do
			local th = 67.5 + k * 90
			local _, cf = mount("BeaconBase", m, Vector3.new(0.9, 0.9, 0.6), th, ry + 9, DARK)
			glow(part("Beacon", m, Vector3.new(0.7, 0.7, 0.7), cf * CFrame.new(0, 0, -0.55), RED, SMOOTH, Enum.PartType.Ball))
			-- (no PointLight: a decorative lamp, the core's light budget; the neon cap reads in the dark)
			part("BeaconCage", m, Vector3.new(0.05, 0.9, 0.9), cf * CFrame.new(0, 0, -0.55) * CFrame.Angles(0, math.rad(90), 0), STEEL, METAL, CYL)
			n += 1
		end
	end
	return n
end

local function cover(level: Instance): number
	local m = model("Cover", zroot)
	local n = 0
	-- the kit's own props on the decks (crates, debris): no cover next to them
	local taken = {}
	local dress = level.Structure:FindFirstChild("LabDress")
	local z6 = dress and dress:FindFirstChild("Z6")
	for _, c in (z6 and z6:GetChildren() or {}) do
		if c:IsA("Model") and (c.Name == "Crates" or string.match(c.Name, "^Debris")) then
			table.insert(taken, c:GetPivot().Position)
		end
	end
	-- the free angles on ring 0 against the wall: off the openings, the bridges, the flights' feet + heads, the rod (45)
	-- (and on ring +18: off its flights' feet + heads (155 / 325 from ring 0, 50 / 230 up to +36) and the openings)
	local busy = { 0, 45, 90, 180, 270, 135, 225, 315 }
	local levels = {
		{ RING0, { { 90, 32 }, { 270, 32 }, { 155, 27 }, { 325, 27 } } }, -- (centre, half span in degrees round the ring)
		{ RING18, { { 155, 27 }, { 325, 27 }, { 50, 26 }, { 230, 26 } } },
	}
	-- (map3 core review C9: ring +36 had none, ring 0 two, all at the wall) ring +36 against the wall off its flight heads
	-- (50 / 230), the rod lever (59), the openings; ring 0 two coolant tanks mid-deck (r 62: 4.3 clear to the inner rail,
	-- 6.5 to the wall), off the bridges, the flights' feet + the rod's bridge (45)
	local spots = { { 102.5, RING36 }, { 162.5, RING36 }, { 282.5, RING36 }, { 210, RING0, 62, 2 }, { 12.5, RING0, 62, 2 } }
	for _, lv in levels do
		for k = 0, 17 do
			local th = 2.5 + k * 20 -- (mid-way between the wall ribs)
			local ok = not nearAny(th, busy, 12) and not nearAny(th, RISERS, 6)
			for _, f in lv[2] do
				if angd(th, f[1]) < f[2] then
					ok = false
				end
			end
			if ok then
				table.insert(spots, { th, lv[1] })
			end
		end
	end
	for _, th in { 45, 135, 225, 315 } do -- (the pit: a coolant tank pair under each bridge's outer end, against the wall)
		local c = polar(65.5, th, PIT)
		local cf = CFrame.lookAt(c, c - out(th))
		local pm = model("CoverTankPit", m)
		for _, k in { -1, 1 } do
			solid(part("Tank", pm, Vector3.new(5.2, 3.0, 3.0), cf * CFrame.new(k * 2.0, 2.6, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(64, 112, 124), METAL, CYL))
			part("Band", pm, Vector3.new(0.3, 3.1, 3.1), cf * CFrame.new(k * 2.0, 3.6, 0) * CFrame.Angles(0, 0, math.rad(90)), HAZ, SMOOTH, CYL)
		end
		part("Skid", pm, Vector3.new(7.4, 0.5, 3.6), cf * CFrame.new(0, 0.25, 0), DARK)
		rod("Manifold", pm, (cf * CFrame.new(-2.0, 5.45, 0)).Position, (cf * CFrame.new(2.0, 5.45, 0)).Position, 0.5, PIPE)
		n += 1
	end
	local i = 0
	for _, sp in spots do
		local th, ry = sp[1], sp[2]
		local r = sp[3] or 67.2
		local c = polar(r, th, ry)
		local free = true
		for _, q in taken do
			if (q - c).Magnitude < 7 then
				free = false
			end
		end
		if not free then
			continue
		end
		i += 1
		local kind = sp[4] or (if i % 2 == 0 then 2 else 0) -- (consoles + coolant tanks: the kit's crate stacks are the crates)
		local cf = CFrame.lookAt(c, c - out(th)) -- (facing the column)
		local pm = model(if kind == 0 then "CoverConsole" elseif kind == 1 then "CoverCrates" else "CoverTank", m)
		if kind == 0 then
			solid(part("Body", pm, Vector3.new(3.6, 3.2, 1.8), cf * CFrame.new(0, 1.6, 0), CHANNEL))
			part("Desk", pm, Vector3.new(3.8, 0.25, 1.2), cf * CFrame.new(0, 3.1, -1.1) * CFrame.Angles(math.rad(20), 0, 0), DARK)
			glow(part("Screen", pm, Vector3.new(1.6, 0.9, 0.06), cf * CFrame.new(-0.7, 3.6, -0.88) * CFrame.Angles(math.rad(-12), 0, 0), Color3.fromRGB(70, 200, 160), SMOOTH))
			glow(part("Lamp", pm, Vector3.new(0.25, 0.25, 0.06), cf * CFrame.new(1.2, 3.4, -0.92), RED, SMOOTH))
		elseif kind == 1 then
			solid(part("Crate", pm, Vector3.new(3.0, 2.6, 2.6), cf * CFrame.new(-0.9, 1.3, 0), Color3.fromRGB(78, 84, 66)))
			solid(part("Crate", pm, Vector3.new(2.4, 2.2, 2.2), cf * CFrame.new(1.6, 1.1, 0.1) * CFrame.Angles(0, math.rad(8), 0), Color3.fromRGB(66, 72, 58)))
			part("Crate", pm, Vector3.new(2.2, 1.8, 2.0), cf * CFrame.new(-0.7, 3.5, 0.1) * CFrame.Angles(0, math.rad(-6), 0), Color3.fromRGB(84, 90, 70))
			part("Strap", pm, Vector3.new(3.04, 2.64, 0.12), cf * CFrame.new(-0.9, 1.3, 0), HAZ, SMOOTH)
		else
			solid(part("Tank", pm, Vector3.new(4.6, 2.8, 2.8), cf * CFrame.new(0, 2.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(64, 112, 124), METAL, CYL))
			part("Cradle", pm, Vector3.new(2.6, 0.4, 2.2), cf * CFrame.new(0, 0.2, 0), DARK)
			part("Band", pm, Vector3.new(0.3, 2.9, 2.9), cf * CFrame.new(0, 2.5, 0) * CFrame.Angles(0, 0, math.rad(90)), HAZ, SMOOTH, CYL)
			part("Gauge", pm, Vector3.new(0.12, 0.7, 0.7), cf * CFrame.new(0.9, 2.5, -1.45) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(220, 220, 210), SMOOTH, CYL)
		end
		n += 1
	end
	return n
end

------------------------------------------------------------- rails vs the flights (map3 core review C4), chain anchors
-- every visible rail piece (EdgeGuards / BridgeRail*: Post, MidRail, Handrail) that runs into a core flight's tread or ramp
-- or one of its stringers: a rail ends at the face (split where it crosses), a post stands on the top below it
local function trimRails(level: Instance): (number, number)
	local obst = {}
	for _, p in level.Structure.LabShell:GetDescendants() do
		if p:IsA("BasePart") and string.match(p.Name, "^Core_Flight%w+_T%d+$") then -- (the treads; the invisible walk ramp is no seat)
			table.insert(obst, p)
		end
	end
	for _, p in zroot.FlightStringers:GetChildren() do
		table.insert(obst, p)
	end
	local saved = {}
	for _, p in obst do
		saved[p] = p.CanQuery
		p.CanQuery = true
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = obst
	local function inside(p: BasePart, q: Vector3, pad: number): boolean
		local o = p.CFrame:PointToObjectSpace(q)
		local h = p.Size / 2 + Vector3.new(pad, pad, pad)
		return math.abs(o.X) < h.X and math.abs(o.Y) < h.Y and math.abs(o.Z) < h.Z
	end
	local cut, posts = 0, 0
	for _, r in level.Structure:GetDescendants() do
		if not (r:IsA("BasePart") and r.Transparency < 1 and r.Parent and (r.Parent.Name == "EdgeGuards" or string.match(r.Parent.Name, "^BridgeRail"))) then
			continue
		end
		if Vector2.new(r.Position.X - CORE.X, r.Position.Z - CORE.Z).Magnitude > 72 then
			continue
		end
		if r.Name == "Post" then
			local top = r.Position.Y + r.Size.Y / 2
			local hit = workspace:Raycast(Vector3.new(r.Position.X, top + 0.01, r.Position.Z), Vector3.new(0, -(r.Size.Y + 0.6), 0), rp)
			if hit then
				local bot = hit.Position.Y - 0.02
				if top - bot < 0.3 then
					r:Destroy()
				else
					r.Size = Vector3.new(r.Size.X, top - bot, r.Size.Z)
					r.CFrame = r.CFrame.Rotation + Vector3.new(r.Position.X, (top + bot) / 2, r.Position.Z)
				end
				posts += 1
			end
		elseif r.Name == "MidRail" or r.Name == "Handrail" then
			-- its long axis: the biggest size component
			local sz = r.Size
			local ax, len = Vector3.xAxis, sz.X
			if sz.Y > len then
				ax, len = Vector3.yAxis, sz.Y
			end
			if sz.Z > len then
				ax, len = Vector3.zAxis, sz.Z
			end
			local near = {}
			for _, o in obst do
				if (o.Position - r.Position).Magnitude < (o.Size.Magnitude + len) / 2 + 1 then
					table.insert(near, o)
				end
			end
			if #near == 0 then
				continue
			end
			local step = 0.05
			local nS = math.floor(len / step)
			local runs, cur, any = {}, nil, false
			for i = 0, nS do
				local t = -len / 2 + i * step
				local q = r.CFrame * (ax * t)
				local blocked = false
				for _, o in near do
					if inside(o, q, 0.06) then
						blocked = true
						break
					end
				end
				if blocked then
					any = true
					if cur then
						table.insert(runs, cur)
						cur = nil
					end
				else
					if cur then
						cur[2] = t
					else
						cur = { t, t }
					end
				end
			end
			if cur then
				table.insert(runs, cur)
			end
			if not any then
				continue
			end
			cut += 1
			local base = r.CFrame
			local first = true
			for _, run in runs do
				local l = run[2] - run[1]
				if l < 0.3 then
					continue
				end
				local piece = if first then r else r:Clone()
				first = false
				piece.Size = sz - ax * sz:Dot(ax) + ax * l
				piece.CFrame = base * CFrame.new(ax * ((run[1] + run[2]) / 2))
				piece.Parent = r.Parent
			end
			if first then
				r:Destroy()
			end
		end
	end
	for p, v in saved do
		p.CanQuery = v
	end
	return cut, posts
end

-- the two chain anchors on ring +18's rail (LabHooks.ChainAnchor1/2: the giant's chains end there): a bolted deck plate,
-- a pad-eye lug + its shackle ring round the hook (the hook itself never moves)
local function chainAnchors(level: Instance): number
	local hooks = level:FindFirstChild("LabHooks")
	local m = model("ChainAnchors", zroot)
	local n = 0
	for _, name in { "ChainAnchor1", "ChainAnchor2" } do
		local h = hooks and hooks:FindFirstChild(name)
		if not (h and h:IsA("BasePart")) then
			continue
		end
		local hp = h.Position
		local o = Vector3.new(hp.X - CORE.X, 0, hp.Z - CORE.Z).Unit
		local floorY = RING18
		local c = Vector3.new(hp.X, floorY + 0.06, hp.Z)
		local cf = CFrame.lookAt(c, c + o) -- (local Z along the radius, X tangent)
		part("AnchorPlate", m, Vector3.new(2.6, 0.12, 2.0), cf, CHANNEL)
		for _, q in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do
			part("Bolt", m, Vector3.new(0.12, 0.4, 0.4), cf * CFrame.new(q[1] * 1.05, 0.08, q[2] * 0.75) * CFrame.Angles(0, 0, math.rad(90)), STEEL, METAL, CYL)
		end
		-- the lug: an upright plate along the radius, rounded top (a disc), up to the hook's centre
		local yTop = hp.Y
		part("Lug", m, Vector3.new(0.35, yTop - floorY - 0.12, 1.2), cf * CFrame.new(0, (yTop - floorY - 0.12) / 2 + 0.06, 0), DARK)
		part("LugEye", m, Vector3.new(0.36, 1.2, 1.2), CFrame.new(hp) * cf.Rotation, DARK, METAL, CYL) -- (its axis = the tangent)
		-- the shackle: a ring of 8 short links across the lug (tangent / up plane) through the eye
		local t = cf.RightVector
		local sc = hp + Vector3.new(0, 0.45, 0)
		for k = 0, 7 do
			local a = math.rad(k * 45 + 22.5)
			local lp = sc + t * math.cos(a) * 0.75 + Vector3.yAxis * math.sin(a) * 0.75
			local tan = (t * -math.sin(a) + Vector3.yAxis * math.cos(a)).Unit
			part("Shackle", m, Vector3.new(0.62, 0.2, 0.2), CFrame.lookAt(lp, lp + tan) * CFrame.Angles(0, math.rad(90), 0), STEEL, METAL, CYL)
		end
		n += 1
	end
	return n
end

------------------------------------------------------------------- the core's light budget (review perf: ~100 -> ~40)
-- lamps stay (their neon lenses read), lights merge: one light serves its neighbours (range grows by the spread), and a
-- light per power group / kind only merges with its own (Config.LightGroups toggles by group)
local function lightBudget(level: Instance): (number, number)
	local function inCore(pos: Vector3): boolean
		return Vector2.new(pos.X - CORE.X, pos.Z - CORE.Z).Magnitude < 72 and pos.Y > PIT - 2 and pos.Y < CROOF + 1
	end
	local function posOf(l: Light): Vector3?
		local p = l.Parent
		if p and p:IsA("BasePart") then
			return p.Position
		elseif p and p:IsA("Attachment") then
			return p.WorldPosition
		end
		return nil
	end
	local function count(): number
		local n = 0
		for _, l in level:GetDescendants() do
			if l:IsA("Light") and l.Enabled then
				local pos = posOf(l)
				if pos and inCore(pos) then
					n += 1
				end
			end
		end
		return n
	end
	local before = count()
	-- the sets: one kind + power group + deck level each, thinned to one light per S-degree sector round the core (the light
	-- nearest the sector's middle stays, its range grows over the sector, the others go; their lamps keep their lenses)
	local sets = {}
	for _, l in level:GetDescendants() do
		if not (l:IsA("Light") and l.Enabled) then
			continue
		end
		local pos = posOf(l)
		if not (pos and inCore(pos)) or l:IsDescendantOf(root) then
			continue
		end
		local g = l.Parent:GetAttribute("Group")
		local kind, S
		if g == nil and l:IsA("PointLight") and l.Parent:FindFirstAncestor("LabFinish") then
			kind, S = "deck", 90 -- (the 40 deck lamps: 4 lights a deck)
		elseif g == "Backup" and l:IsA("PointLight") and l.Range <= 14 then
			kind, S = "railBackup", 90 -- (the ring rails' backup lamps)
		elseif (g == "Main" or g == "Backup") and l:IsA("SpotLight") and math.abs(l.Range - 22) < 1 then
			kind, S = "soffit", 180 -- (the downlights under ring +18 / +36, alternating main / backup)
		elseif g == "Main" and l:IsA("SpotLight") and l.Range >= 59 and pos.Y > 30 then
			kind, S = "roof", 90 -- (the roof floods)
		elseif (g == "Main" or g == "Backup") and Vector2.new(pos.X - CORE.X, pos.Z - CORE.Z).Magnitude < 36 and math.abs(pos.Y - RING0) < 6 then
			kind, S = "collar" .. l.ClassName, 180 -- (the collar + bridge-end lamps: 4 of each kind round it)
		end
		if kind then
			local key = ("%s/%s/%d"):format(kind, tostring(g), math.floor((pos.Y + 2) / 6))
			sets[key] = sets[key] or { S = S, list = {} }
			table.insert(sets[key].list, { l = l, pos = pos, th = math.deg(math.atan2(pos.X - CORE.X, pos.Z - CORE.Z)) % 360 })
		end
	end
	for _, set in sets do
		local sectors = {}
		for _, e in set.list do
			local k = math.floor(((e.th + set.S / 2) % 360) / set.S)
			sectors[k] = sectors[k] or {}
			table.insert(sectors[k], e)
		end
		for k, cl in sectors do
			if #cl < 2 then
				continue
			end
			local mid = (k * set.S) % 360
			table.sort(cl, function(a, b)
				return angd(a.th, mid) < angd(b.th, mid)
			end)
			local keep = cl[1]
			local far, rng, br = 0, 0, 0
			for _, x in cl do
				far = math.max(far, (x.pos - keep.pos).Magnitude)
				rng = math.max(rng, x.l.Range)
				br = math.max(br, x.l.Brightness)
			end
			local kl = keep.l :: any
			kl.Range = math.min(60, rng * 1.7, rng + far * 0.6)
			kl.Brightness = br * math.min(1.5, 1 + 0.12 * (#cl - 1))
			if kl:IsA("SpotLight") then
				kl.Angle = math.min(120, kl.Angle + 30)
			end
			for _, x in cl do
				if x ~= keep then
					x.l:Destroy()
				end
			end
		end
	end
	return before, count()
end

function LabCoreDress.apply(level: Instance, Layout): string
	local old = level.Structure:FindFirstChild("LabCoreDress")
	if old then
		old:Destroy()
	end
	root = Instance.new("Model")
	root.Name = "LabCoreDress"
	zroot = model("Z6", root)
	nMembers = 0
	local shell = level.Structure:FindFirstChild("LabShell")
	downRP.FilterDescendantsInstances = { shell :: Instance }
	local nc = clamps(level)
	local nb, nk = supports(level, Layout)
	local nf = flightStringers(Layout)
	local ns = shaft()
	local ne = edges(Layout)
	local np = pit()
	local nbe = beacons()
	local ncv = cover(level)
	local nu = underside()
	local npf = pitFloor()
	local nca = chainAnchors(level)
	root.Parent = level.Structure
	local nrc, nrp = trimRails(level)
	local lb, la = lightBudget(level)
	local nparts = 0
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") then
			nparts += 1
		end
	end
	local _ = CollectionService
	return ("core: clamp mounts %d, bridge frames %d, knee brackets %d, flight stringers %d, risers %d, edge bands %d, pump skids %d, beacons %d, cover %d, joists %d, pit floor %d, chain anchors %d (%d members, %d parts); rails cut %d, posts seated %d; core lights %d -> %d"):format(
		nc, nb, nk, nf, ns, ne, np, nbe, ncv, nu, npf, nca, nMembers, nparts, nrc, nrp, lb, la)
end

return LabCoreDress
