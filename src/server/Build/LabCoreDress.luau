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
local METAL, SMOOTH, DIAMOND, NEON = Enum.Material.Metal, Enum.Material.SmoothPlastic, Enum.Material.DiamondPlate, Enum.Material.Neon
local CYL = Enum.PartType.Cylinder
local STEEL, DARK, CHANNEL, HAZ, BLACK = Color3.fromRGB(92, 98, 106), Color3.fromRGB(36, 38, 42), Color3.fromRGB(58, 62, 68),
	Color3.fromRGB(196, 150, 40), Color3.fromRGB(24, 24, 26)
local PIPE, PIPE2, RED = Color3.fromRGB(70, 92, 96), Color3.fromRGB(120, 112, 92), Color3.fromRGB(220, 40, 30)

local root: Model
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

------------------------------------------------------------------------------------------- the clamp arms' two mounts
local function clamps(level: Instance): number
	local m = model("ClampMounts", root)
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
		-- the wall face behind its outer end (a segment's inner face: R_IN * cos 2.5 at worst)
		local wallR = R_IN * math.cos(math.rad(2.5)) - 0.02
		local rOut = rad(outer)
		-- the socket: a steel box the arm's end sits in, from 1.6 inside its end to the wall face
		local s0, s1 = rOut - 1.6, wallR
		local sc = polar((s0 + s1) / 2, th, y)
		local socket = part("ArmSocket", m, Vector3.new(sx + 0.7, sy + 0.7, s1 - s0), CFrame.lookAt(sc, sc + o), DARK)
		socket:SetAttribute("Member", true)
		socket:SetAttribute("EndA", polar(s0, th, y))
		socket:SetAttribute("EndB", polar(s1, th, y))
		nMembers += 1
		-- the base plate on the wall, gussets above + below, bolts
		local bp = polar(wallR - 0.3, th, y)
		part("BasePlate", m, Vector3.new(sx + 4, sy + 5, 0.6), CFrame.lookAt(bp, bp + o), CHANNEL)
		for _, e in { -1, 1 } do
			local g = Instance.new("WedgePart")
			g.Name, g.Anchored, g.CanCollide, g.CanQuery, g.CanTouch = "Gusset", true, false, false, false
			g.Size = Vector3.new(0.4, 2.2, 2.4)
			-- (its right angle in the corner of plate + socket, sloping away from the socket)
			local gc = polar(wallR - 0.6 - 1.2, th, y + e * (sy / 2 + 0.35 + 1.1))
			g.CFrame = CFrame.lookAt(gc, gc - o) * (if e > 0 then CFrame.new() else CFrame.Angles(0, 0, math.pi))
			g.Color, g.Material = CHANNEL, METAL
			g.Parent = m
			for _, k in { -1, 1 } do
				local b = polar(wallR - 0.66, th, y + e * (sy / 2 + 1.8)) + Vector3.new(o.Z, 0, -o.X) * k * (sx / 2 + 1.2)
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
	local m = model("Supports", root)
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
			part("CrossTie", bm, Vector3.new(6.5, 0.5, 0.4), CFrame.lookAt(polar(r, th, yTop - 0.3), polar(r, th, yTop - 0.3) + o), STEEL)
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
		local a, b = polar(rWall, th, yb - 0.3), polar(rTip, th, yb - 0.3)
		member("KneeArm", m, a, b, 0.45, 0.6, CHANNEL)
		local foot = polar(rWall, th, yb - drop)
		local tip = polar(rWall + (rTip - rWall) * 0.75, th, yb - 0.6)
		member("KneeStrut", m, foot, tip, 0.35, 0.35, STEEL)
		local pc = polar(rWall + (if rTip > rWall then 0.25 else -0.25), th, yb - drop / 2)
		part("KneePlate", m, Vector3.new(1.6, drop + 0.6, 0.5), CFrame.lookAt(pc, pc + out(th)), DARK)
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
	local m = model("FlightStringers", root)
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
			local off = side * k * (width / 2 + 0.2)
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
	local m = model("Shaft", root)
	local n = 0
	local decks = { PIT, RING0, RING18, RING36, CROOF }
	-- riser bundles: three pipes at r 68.6 between the decks, a flange collar where each meets a deck, wall clips
	-- (between the wall ribs (12.5 + 20k), off the openings + the floods (22.5 + 45k) over ring +36)
	for _, th in { 122.5, 142.5, 222.5, 302.5, 322.5 } do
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
				local cc = polar(69.3, th, y)
				part("PipeClip", m, Vector3.new(3.6, 0.3, 1.4), CFrame.lookAt(cc, cc + out(th)), CHANNEL)
				y += 7
			end
		end
		n += 1
	end
	-- vents: a louvred grille on the wall over each deck, between the ribs
	for _, ry in { RING0, RING18, RING36 } do
		for _, th in { 62.5, 162.5, 242.5, 342.5 } do
			local c = polar(R_IN * math.cos(math.rad(2.5)) - 0.12, th, ry + 6.5)
			local cf = CFrame.lookAt(c, c - out(th))
			part("VentFrame", m, Vector3.new(4.4, 2.6, 0.25), cf, DARK)
			for k = 0, 4 do
				part("Louvre", m, Vector3.new(4.0, 0.12, 0.5), cf * CFrame.new(0, -1.0 + k * 0.5, -0.2) * CFrame.Angles(math.rad(-30), 0, 0), CHANNEL)
			end
		end
	end
	return n
end

-------------------------------------------------------------------------------------- deck edges, soffits, underglow
local function edges(Layout): number
	local m = model("DeckEdges", root)
	local n = 0
	-- the flights' landings lap the decks' inner edges: no band under / in them (their tops sit .08 over the deck)
	local lands = {}
	for _, bx in Layout.Boxes do
		if string.match(bx.n, "^Core_Flight%w+_L%d$") then
			table.insert(lands, { cf = CFrame.new(bx.c[1], bx.c[2], bx.c[3]) * CFrame.Angles(0, math.rad(bx.yaw or 0), 0), h = Vector3.new(bx.s[1], bx.s[2] + 1, bx.s[3]) / 2 + Vector3.new(0.6, 0, 0.6) })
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
			if inLanding(c) then
				continue
			end
			part("EdgeBand", m, Vector3.new(w, 0.05, 0.45), CFrame.lookAt(c, c + out(th)), if k % 2 == 0 then HAZ else BLACK, SMOOTH)
			n += 1
			-- the soffit: a lit strip under the inner edge of the two upper rings
			if y ~= RING0 and k % 2 == 0 then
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
		if k % 6 == 0 then
			light(g, "PointLight", Color3.fromRGB(90, 220, 255), 14, 0.6)
		end
	end
	return n
end

----------------------------------------------------------------------------------------------------- pit machinery
local function pit(): number
	local m = model("PitMachinery", root)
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
		local a, b = polar(R_IN * math.cos(math.rad(2.5)) - 0.05, th, PIT + 0.75), polar(COL_R + 5.0, th, PIT + 0.75)
		local p = rod("CoolantMain", m, a, b, 1.1, PIPE)
		p:SetAttribute("Member", true)
		p:SetAttribute("EndA", a)
		p:SetAttribute("EndB", b)
		nMembers += 1
		part("WallFlange", m, Vector3.new(0.3, 1.8, 1.8), CFrame.lookAt(a - out(th) * 0.15, a) * CFrame.Angles(0, math.rad(90), 0), DARK, METAL, CYL)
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

------------------------------------------------------------------------------------------------- beacons + cover
local function beacons(): number
	local m = model("Beacons", root)
	local n = 0
	for _, ry in { RING0, RING18 } do
		for k = 0, 3 do
			local th = 67.5 + k * 90
			local c = polar(R_IN * math.cos(math.rad(2.5)) - 0.35, th, ry + 9)
			local cf = CFrame.lookAt(c, c - out(th))
			part("BeaconBase", m, Vector3.new(0.9, 0.9, 0.6), cf, DARK)
			local cap = glow(part("Beacon", m, Vector3.new(0.7, 0.7, 0.7), cf * CFrame.new(0, 0, -0.55), RED, SMOOTH, Enum.PartType.Ball))
			light(cap, "PointLight", RED, 16, 0.8)
			part("BeaconCage", m, Vector3.new(0.05, 0.9, 0.9), cf * CFrame.new(0, 0, -0.55) * CFrame.Angles(0, math.rad(90), 0), STEEL, METAL, CYL)
			n += 1
		end
	end
	return n
end

local function cover(level: Instance): number
	local m = model("Cover", root)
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
	local spots = {}
	for _, lv in levels do
		for k = 0, 17 do
			local th = 2.5 + k * 20 -- (mid-way between the wall ribs)
			local ok = not nearAny(th, busy, 12)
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
		local r = 67.2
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
		local kind = if i % 2 == 0 then 2 else 0 -- (consoles + coolant tanks: the kit's crate stacks are the crates)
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

function LabCoreDress.apply(level: Instance, Layout): string
	local old = level.Structure:FindFirstChild("LabCoreDress")
	if old then
		old:Destroy()
	end
	root = Instance.new("Model")
	root.Name = "LabCoreDress"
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
	root.Parent = level.Structure
	local _ = CollectionService
	return ("core: clamp mounts %d, bridge frames %d, knee brackets %d, flight stringers %d, risers %d, edge bands %d, pump skids %d, beacons %d, cover %d (%d members)"):format(
		nc, nb, nk, nf, ns, ne, np, nbe, ncv, nMembers)
end

return LabCoreDress
