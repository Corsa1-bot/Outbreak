-- Map 3 The Lab, the Parts-built polish step (map3-polish, lead review 2026-12-18), run at the end of BuildLab.dress():
--   * the server room's two catwalk stairs as metal stairs: steel-channel stringers, diamond-plate treads with nosing,
--     dark risers, clad sides with stiffeners, a back plate, posts + handrail + mid-rail along both sides (never across the
--     top or the foot). The shell's solid stair boxes stay as the colliders, hidden.
--   * the freight-lift gate (Story_LiftDoor): a rising lattice gate in the Leaf (Open = "Roll": Unlocks rolls every part
--     up into the wall over the opening), a guide frame with hazard chevrons, a header, a motor box + a beacon outside it.
--   * cracks in the Observatory glass (thin dark lines from three impacts, both faces).
--   * services runs (a conduit pair on stand-off brackets + a device every ~7 studs) on the hub's W wall, the wing piers by
--     the S viewport and the kitchen corner.
--   * the fixtures of the dressing's lights that ask for one (DressLayout.Lights fix = cage / flood / post: the core's
--     ring + bridge light pools).
--   * the Vault Antechamber's own lamps (Build/LabZ1) join the power groups (attr LightGroup + the World/Power tags).
-- Everything is render-only (no collide / query / touch) and rebuilt from scratch on every call.
local CollectionService = game:GetService("CollectionService")

local LabPolish = {}

local STEEL = Color3.fromRGB(98, 104, 112)
local CHANNEL = Color3.fromRGB(60, 64, 70)
local DARK = Color3.fromRGB(34, 36, 40)
local PLATE = Color3.fromRGB(80, 84, 90)
local HAZ = Color3.fromRGB(176, 140, 46)
local BLACK = Color3.fromRGB(24, 24, 26)
local PAINT = Color3.fromRGB(70, 80, 74)
local DIAL = Color3.fromRGB(196, 192, 176)
local CRACK = Color3.fromRGB(18, 22, 24)
local METAL, SMOOTH, DIAMOND = Enum.Material.Metal, Enum.Material.SmoothPlastic, Enum.Material.DiamondPlate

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

local function glow(p: BasePart, power: boolean?)
	p.Material, p.CastShadow = Enum.Material.Neon, false
	p.Name = "LabLens_Glow_" .. p.Name -- client Look keeps it Neon
	if power then
		CollectionService:AddTag(p, "PowerNeon")
	end
end

local CYL = Enum.PartType.Cylinder
local BALL = Enum.PartType.Ball
-- a cylinder (axis = its X) from a to b
local function rod(name: string, parent: Instance, a: Vector3, b: Vector3, d: number, color: Color3, material: Enum.Material?): Part
	local c, l = (a + b) / 2, (b - a).Magnitude
	return part(name, parent, Vector3.new(l, d, d), CFrame.lookAt(c, b) * CFrame.Angles(0, math.rad(90), 0), color, material, CYL)
end

-- ===================================================================================================== the catwalk stairs
local function stair(root: Instance, shell: Instance?, name: string, list: { any }, doors: { any }?)
	table.sort(list, function(a, b)
		return a.c[3] < b.c[3]
	end)
	local m = model(name, root)
	local b0 = list[1]
	local x0, x1 = b0.c[1] - b0.s[1] / 2, b0.c[1] + b0.s[1] / 2
	local xm, w = (x0 + x1) / 2, x1 - x0 - 0.3
	local tops, fronts = {}, {}
	for i, b in list do
		tops[i] = b.c[2] + b.s[2] / 2
		fronts[i] = b.c[3] - b.s[3] / 2 + 0.01
		local box = shell and shell:FindFirstChild(b.n, true)
		if box and box:IsA("BasePart") then -- the solid box stays the collider, hidden
			box.Transparency, box.CastShadow = 1, false
			for _, d in box:GetChildren() do
				if d:IsA("Decal") or d:IsA("Texture") then
					d.Transparency = 1
				end
			end
		end
	end
	local n = #list
	local dy = tops[2] - tops[1]
	local run = fronts[2] - fronts[1]
	local F = tops[1] - dy
	local z0, z1 = fronts[1], fronts[n] + run
	local k = dy / run
	local ang = math.atan(k)
	local function nose(z: number): number -- the line through the tread noses
		return tops[1] + (z - z0) * k
	end
	-- treads: diamond plate flush with the collider top, a steel nosing angle with a painted edge, a dark riser under it
	for i = 1, n do
		local top, zf = tops[i], fronts[i]
		part("Tread", m, Vector3.new(w, 0.16, run - 0.08), CFrame.new(xm, top - 0.08, zf + run / 2 + 0.04), PLATE, DIAMOND) -- (its nose inside the nosing: no shared face)
		part("Nosing", m, Vector3.new(w, 0.32, 0.14), CFrame.new(xm, top - 0.12, zf + 0.07), STEEL) -- (a lip .04 over the tread)
		part("NoseEdge", m, Vector3.new(w - 0.2, 0.04, 0.1), CFrame.new(xm, top + 0.06, zf + 0.09), HAZ, SMOOTH)
		local rb = (i == 1) and F or tops[i - 1]
		if top - 0.32 - rb > 0.05 then
			part("Riser", m, Vector3.new(w, top - 0.32 - rb, 0.06), CFrame.new(xm, (top - 0.32 + rb) / 2, zf + 0.05), DARK)
		end
	end
	-- stringers (steel channel, toes out), the clad sides with stiffeners, posts + handrail + mid-rail
	local D = 1.5
	local za, zb = z0 - 0.6, z1 - 0.05
	local function centre(z: number): number
		return nose(z) + 0.35 - (D / 2) / math.cos(ang)
	end
	local function under(z: number): number -- the stringer's bottom edge
		return nose(z) + 0.35 - D / math.cos(ang)
	end
	local dir = Vector3.new(0, math.sin(ang), math.cos(ang))
	local L = (zb - za) / math.cos(ang)
	local zs = z0 + (F - under(z0)) / k -- where the bottom edge meets the floor
	local H = under(zb) - F
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Include
	op.FilterDescendantsInstances = { shell :: Instance }
	for _, side in { -1, 1 } do
		local xw = if side < 0 then x0 - 0.12 else x1 + 0.12
		-- a side against a wall: its stringer, cladding + rail come from stairWalls (here they were inside the wall)
		local zc = (z0 + z1) / 2
		local walled = false
		for _, p in (if shell then workspace:GetPartBoundsInBox(CFrame.new(xw + side * 0.3, nose(zc) + 3, zc), Vector3.new(0.3, 1, 2), op) else {}) do
			if not string.find(p.Name, "Flight") then
				walled = true
			end
		end
		if walled then
			continue
		end
		-- the head (map3 fix 3, user: "a grey wedge sticking up out of the floor near the top"): the sloped stringer stops
		-- where its top edge meets the landing's floor; a level seat channel carries it on under the landing edge
		local zt = math.min(zb, z0 + (tops[n] - 0.35 - tops[1]) / k)
		local Lt = (zt - za) / math.cos(ang)
		local c = Vector3.new(xw, centre((za + zt) / 2), (za + zt) / 2)
		local cf = CFrame.lookAt(c, c + dir)
		part("StringerWeb", m, Vector3.new(0.18, D, Lt), cf, CHANNEL)
		for _, e in { -1, 1 } do
			part("StringerFlange", m, Vector3.new(0.5, 0.12, Lt - 0.1), cf * CFrame.new(side * 0.2, e * (D / 2 - 0.01), 0), CHANNEL) -- (.05 past the web: never its top plane, pass 1)
		end
		if zb - zt > 0.1 then
			part("StringerSeat", m, Vector3.new(0.18, D * 0.8, zb - zt + 0.3), CFrame.new(xw, tops[n] - 0.05 - D * 0.4, (zt - 0.3 + zb) / 2), CHANNEL)
		end
		part("FootShoe", m, Vector3.new(0.7, 0.14, 1.2), CFrame.new(xw + side * 0.1, F + 0.07, z0 + 0.1), DARK)
		local wedge = Instance.new("WedgePart")
		wedge.Name, wedge.Anchored, wedge.CanCollide, wedge.CanQuery, wedge.CanTouch = "Cladding", true, false, false, false
		wedge.Size = Vector3.new(0.1, H, zb - zs)
		wedge.CFrame = CFrame.new(xw - side * 0.04, F + H / 2, (zs + zb) / 2)
		wedge.Color, wedge.Material = Color3.fromRGB(44, 47, 52), METAL
		wedge.Parent = m
		part("BaseAngle", m, Vector3.new(0.3, 0.3, zb - zs), CFrame.new(xw + side * 0.15, F + 0.15, (zs + zb) / 2), DARK)
		local z = zs + 1.6
		while z < zb - 0.6 do
			local h = under(z) - F - 0.05
			if h > 0.5 then
				part("Stiffener", m, Vector3.new(0.1, h, 0.26), CFrame.new(xw + side * 0.1, F + h / 2, z), CHANNEL)
			end
			z += 3.4
		end
		-- posts on the top flange, the handrail (painted) + the mid-rail parallel to the flight
		local xp = xw + side * 0.18
		local np = 8
		local pa, pb = z0 + 0.4, math.min(zb - 0.25, zt - 0.2) -- (the posts stand on the sloped stringer: none past its head)
		-- a side that a door opens off (the cafe stair's top: Door_Cafe) stops short of its jamb (map3 published review:
		-- the handrail ran across the cafe doorway; tools/review/lab_doorleaf)
		for _, d in doors or {} do
			local across = math.abs(math.sin(math.rad(d.yaw))) > 0.7 -- (the opening's plane runs along z)
			if across and math.abs(d.pos[1] - xw) < 2.5 then
				local lo, hi = d.pos[3] - d.w / 2, d.pos[3] + d.w / 2
				if hi > pa and lo < pb then
					pb = math.min(pb, lo - 0.4)
					np = math.max(3, math.floor(8 * (pb - pa) / (zb - 0.25 - pa)))
				end
			end
		end
		for i = 0, np - 1 do
			local zp = pa + (pb - pa) * i / (np - 1)
			local yb = nose(zp) + 0.35
			part("Post", m, Vector3.new(0.2, 3.15, 0.2), CFrame.new(xp, yb + 1.625, zp), STEEL) -- (its foot inside the shoe)
			part("PostFoot", m, Vector3.new(0.34, 0.1, 0.34), CFrame.new(xp, yb + 0.05, zp), DARK)
		end
		local function railAt(h: number): (Vector3, Vector3)
			local e = math.min(zb, pb + 0.25)
			return Vector3.new(xp, nose(pa - 0.12) + 0.35 + h, pa - 0.12), Vector3.new(xp, nose(e) + 0.35 + h, e)
		end
		local ra, rb = railAt(3.15)
		rod("Handrail", m, ra, rb, 0.22, HAZ, SMOOTH)
		local ma, mb = railAt(1.6)
		rod("MidRail", m, ma, mb, 0.14, STEEL)
	end
	-- the back plate under the catwalk (the space under it is open)
	local hb = tops[n] - 0.8 - F
	part("BackPlate", m, Vector3.new(x1 - x0 + 0.5, hb, 0.08), CFrame.new(xm, F + hb / 2, z1 + 0.1), Color3.fromRGB(44, 47, 52))
	for i = 1, 2 do
		local x = x0 + (x1 - x0) * i / 3
		part("BackRib", m, Vector3.new(0.26, hb, 0.1), CFrame.new(x, F + hb / 2, z1 + 0.2), CHANNEL)
	end
end

local function stairs(level: Instance, root: Instance, Layout): number
	local groups = {}
	for _, b in Layout.Boxes do
		local name = string.match(b.n, "^(Server_CatStair[AB])_T%d+$") or string.match(b.n, "^(CafeStair_Flight)_T%d+$")
			or string.match(b.n, "^(VaultPit_Flight)_T%d+$") or string.match(b.n, "^(ObsTower_F[02])_T%d+$") -- (the +z climbers; map3 rework A12)
		if name then
			groups[name] = groups[name] or {}
			table.insert(groups[name], b)
		end
	end
	local shell = level.Structure:FindFirstChild("LabShell")
	local n = 0
	for name, list in groups do
		if #list >= 2 then
			stair(root, shell, name, list, Layout.Doors)
			n += 1
		end
	end
	return n
end

-- ===================================================================================================== stair walls
-- map3 round 3 ("the stair side-wall dressing intersects the flights", "cafe stair full rework"): a flight between two
-- walls gets, on each wall: a steel stringer channel on the wall (its top .35 over the noses), a diamond-plate wainscot
-- with a steel dado cap parallel to the flight, framed lab panels stepping up from the cap to STAIR_UP over the flight's
-- top (where lab_dress's kit bays start) or the ceiling, and a wall-bracketed yellow handrail. A door in the wall: every
-- run passes under its sill or stops .4 short of its jamb (the cafe's door at the top).
local STAIR_UP = 4.5 -- (lab_dress STAIR_UP: the kit bays start this far over the flight's top)
local function stairWalls(level: Instance, root: Instance, Layout): number
	local shell = level.Structure:FindFirstChild("LabShell")
	if not shell then
		return 0
	end
	local groups = {}
	for _, b in Layout.Boxes do
		local name = string.match(b.n, "^(CafeStair_Flight)_T%d+$") or string.match(b.n, "^(DeconStair_Flight)_T%d+$")
		if name then
			groups[name] = groups[name] or {}
			table.insert(groups[name], b)
		end
	end
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Include
	op.FilterDescendantsInstances = { shell }
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { shell }
	local INFILL, FRAMEC = Color3.fromRGB(78, 82, 80), Color3.fromRGB(56, 60, 62)
	local n = 0
	for name, list in groups do
		table.sort(list, function(a, b)
			return a.c[3] < b.c[3]
		end)
		local m = model(name .. "_Walls", root)
		local x0, x1 = list[1].c[1] - list[1].s[1] / 2, list[1].c[1] + list[1].s[1] / 2
		local sz, st, szz, szt, cnt, top = 0, 0, 0, 0, #list, -math.huge
		for _, b in list do
			local z, t = b.c[3], b.c[2] + b.s[2] / 2
			sz, st, szz, szt = sz + z, st + t, szz + z * z, szt + z * t
			top = math.max(top, t)
		end
		local k = (cnt * szt - sz * st) / (cnt * szz - sz * sz)
		local a0 = (st - k * sz) / cnt
		local dy = math.abs(k * (list[2].c[3] - list[1].c[3]))
		local function nose(z: number): number
			return a0 + k * z + dy / 2
		end
		local zA, zB = list[1].c[3] - list[1].s[3] / 2, list[#list].c[3] + list[#list].s[3] / 2
		local ytop = top + STAIR_UP
		local ang = math.atan(k)
		local cs = math.cos(ang)
		local dir = Vector3.new(0, math.sin(ang), cs)
		for _, side in { -1, 1 } do
			local face = if side < 0 then x0 else x1
			local zc = (zA + zB) / 2
			local walled = false
			for _, p in workspace:GetPartBoundsInBox(CFrame.new(face + side * 0.4, nose(zc) + 3, zc), Vector3.new(0.3, 1, 2), op) do
				if not string.find(p.Name, "Flight") then
					walled = true
				end
			end
			if not walled then
				continue
			end
			local function X(d: number): number -- d off the wall face, into the flight
				return face - side * d
			end
			local holes = {}
			for _, d in Layout.Doors do
				if math.abs(math.sin(math.rad(d.yaw))) > 0.7 and math.abs(d.pos[1] - face) < 2.5 then
					table.insert(holes, { lo = d.pos[3] - d.w / 2, hi = d.pos[3] + d.w / 2, y = d.pos[2] })
				end
			end
			local function span(h: number): (number, number) -- the run of an element whose top is h over the noses
				local za, ze = zA, zB
				for _, o in holes do
					if o.hi > za and o.lo < ze and k > 0 then
						local zs = (o.y - 0.05 - h - a0 - dy / 2) / k -- where its top reaches the door's sill
						if zs < ze then
							ze = math.max(zs, o.lo - 0.4)
						end
					end
				end
				return za, ze
			end
			local landing = top -- (the floor at the flight's head)
			local function sloped(nm: string, h0: number, hh: number, d0: number, d1: number, color: Color3, mat: Enum.Material?, flush: boolean?)
				-- a box parallel to the flight: its bottom edge h0 over the noses, hh tall (square to the slope), d0..d1 off the wall
				local za, ze = span(h0 + hh / cs)
				-- the head end (map3 fix 3, the Wing stair's "grey wedge sticking up out of the floor near the top"): a flush
				-- member stops where its top edge meets the landing floor; any other stops short by its square-cut overhang
				local zt = if flush then (landing - h0 - hh / cs - a0 - dy / 2) / k else nil
				local over = hh * math.abs(math.sin(ang))
				if k < 0 then
					za = math.max(za, if zt then zt else za + over)
				else
					ze = math.min(ze, if zt then zt else ze - over)
				end
				if flush and zt then
					local hd = if k < 0 then zA else zB -- a level seat from its head to the landing edge, flush under the floor
					local lo, hi = math.min(zt, hd), math.max(zt, hd)
					if hi - lo > 0.1 then
						part(nm .. "Seat", m, Vector3.new(d1 - d0, 1.2, hi - lo + 0.3), CFrame.new(X((d0 + d1) / 2), landing - 0.05 - 0.6, (lo + hi) / 2), color, mat)
					end
				end
				if ze - za < 1 then
					return
				end
				local zm = (za + ze) / 2
				local c = Vector3.new(X((d0 + d1) / 2), nose(zm) + h0 + (hh / 2) / cs, zm)
				part(nm, m, Vector3.new(d1 - d0, hh, (ze - za) / cs), CFrame.lookAt(c, c + dir), color, mat)
			end
			sloped("Stringer", 0.35 - 1.5 / cs, 1.5, 0, 0.3, CHANNEL, nil, true)
			local H = 3.4
			sloped("Wainscot", 0.35, H, 0.04, 0.2, PLATE, DIAMOND)
			sloped("DadoCap", 0.35 + H / cs, 0.25, 0.04, 0.34, STEEL)
			-- the panels: 3-wide columns, each from under the cap (at its low end) to ytop / the ceiling
			local capTop = 0.35 + (H + 0.25) / cs
			local PW = 3.0
			local ncol = math.floor((zB - zA) / PW)
			local z = zA + ((zB - zA) - ncol * PW) / 2
			for _ = 1, ncol do
				local za, zb = z, z + PW
				z += PW
				local blocked = false
				for _, o in holes do
					if o.hi + 0.4 > za and o.lo - 0.4 < zb then
						blocked = true
					end
				end
				local zm = (za + zb) / 2
				local hit = workspace:Raycast(Vector3.new(X(1.5), nose(zm) + 2, zm), Vector3.new(0, 80, 0), rp)
				local yt = math.min(ytop, if hit then hit.Position.Y - 0.05 else ytop)
				local yb = math.min(nose(za), nose(zb)) + capTop - 0.6 -- (tucked behind the wainscot + cap)
				if blocked or yt - yb < 1.2 then
					continue
				end
				part("PanelInfill", m, Vector3.new(0.06, yt - yb, PW - 0.1), CFrame.new(X(0.05), (yt + yb) / 2, zm), INFILL, SMOOTH) -- (its ends tucked into the stiles: pass 1 Z7)
				part("PanelStile", m, Vector3.new(0.105, yt - yb, 0.22), CFrame.new(X(0.0875), (yt + yb) / 2, za + 0.13), FRAMEC)
				local y = yt - 0.15
				while y > yb + 0.5 do
					part("PanelRail", m, Vector3.new(0.09, 0.2, PW - 0.3), CFrame.new(X(0.075), y, zm + 0.02), FRAMEC)
					y -= 4.6
				end
				n += 1
			end
			-- the handrail on wall brackets, 3.1 over the noses
			local ra, re = span(3.3)
			if re - ra > 2 then
				local a = Vector3.new(X(0.62), nose(ra + 0.3) + 3.1, ra + 0.3)
				local b = Vector3.new(X(0.62), nose(re - 0.3) + 3.1, re - 0.3)
				rod("WallRail", m, a, b, 0.2, HAZ, SMOOTH)
				local nb = math.max(2, math.floor((re - ra) / 4.5) + 1)
				for i = 0, nb - 1 do
					local zz = ra + 0.8 + (re - ra - 1.6) * i / (nb - 1)
					local yy = nose(zz) + 3.1
					part("RailBracket", m, Vector3.new(0.46, 0.12, 0.12), CFrame.new(X(0.43), yy - 0.05, zz), STEEL)
					part("RailRose", m, Vector3.new(0.06, 0.4, 0.4), CFrame.new(X(0.23), yy - 0.05, zz), DARK, METAL, CYL)
				end
			end
		end
	end
	return n
end

-- ===================================================================================================== the freight-lift gate
local function chevrons(m: Instance, cf: CFrame, w: number, h: number, pitch: number, along: string)
	-- yellow diagonal stripes on a black band (the band centred at cf, w x h, front face +Z of cf)
	part("ChevronBand", m, Vector3.new(w, h, 0.06), cf, BLACK, SMOOTH)
	local sl = math.min(w, h) * 0.98 / 0.707 - 0.26
	if along == "y" then
		local y = -h / 2 + pitch / 2
		while y < h / 2 - pitch / 4 do
			part("Chevron", m, Vector3.new(sl, 0.26, 0.04), cf * CFrame.new(0, y, 0.07) * CFrame.Angles(0, 0, math.rad(45)), HAZ, SMOOTH)
			y += pitch
		end
	else
		local x = -w / 2 + pitch / 2
		while x < w / 2 - pitch / 4 do
			part("Chevron", m, Vector3.new(sl, 0.26, 0.04), cf * CFrame.new(x, 0, 0.07) * CFrame.Angles(0, 0, math.rad(45)), HAZ, SMOOTH)
			x += pitch
		end
	end
end

local function liftGate(level: Instance, root: Instance, Layout): string
	local hook
	for _, h in Layout.Hooks do
		if h.kind == "LiftDoor" then
			hook = h
		end
	end
	local story = level.Structure:FindFirstChild("Story_LiftDoor")
	local leaf = story and story:FindFirstChild("Leaf")
	if not (hook and leaf) then
		return "no lift door"
	end
	local w, h = hook.attrs.Width or 14, hook.attrs.Height or 10
	local cf = CFrame.new(hook.pos[1], hook.pos[2], hook.pos[3]) * CFrame.Angles(0, math.rad(hook.yaw), 0)
	for _, c in leaf:GetChildren() do -- the stand-in shutter (or an older gate) goes
		if c:IsA("Model") and c:GetAttribute("Open") == "Roll" then
			c:Destroy()
		end
	end
	local old = story:FindFirstChild("GateFrame")
	if old then
		old:Destroy()
	end
	-- the gate: flat-bar verticals, channel rails, an X lattice per bay, a kick plate, a hazard bottom rail. It rolls up
	-- into the wall over the opening (RollTop + the diagonals' half height stay above the opening's head)
	local gate = Instance.new("Model")
	gate.Name = "Gate"
	gate:SetAttribute("Open", "Roll")
	gate:SetAttribute("RollTop", cf.Position.Y + h + 1.25)
	local gw = w + 0.4
	for i = 0, 14 do
		local x = -w / 2 + 0.2 + (w - 0.4) * i / 14
		part("Bar", gate, Vector3.new(0.16, h - 0.5, 0.1), cf * CFrame.new(x, 0.25 + (h - 0.5) / 2, 0), STEEL)
	end
	local rails = { 0.5, 2.9, 5.3, 7.7, h - 0.2 }
	for i, y in rails do
		if i > 1 then
			part("Rail", gate, Vector3.new(gw, 0.22, 0.2), cf * CFrame.new(0, y, 0), CHANNEL)
		end
	end
	part("BottomRail", gate, Vector3.new(gw, 0.5, 0.3), cf * CFrame.new(0, 0.25, 0), HAZ, SMOOTH)
	part("KickPlate", gate, Vector3.new(w, 1.1, 0.06), cf * CFrame.new(0, 1.05, -0.09), PLATE, DIAMOND)
	for i = 2, #rails - 1 do
		local ya, yb = rails[i], rails[i + 1]
		local bh, cw = yb - ya - 0.2, 2.0
		local len = math.sqrt(cw * cw + bh * bh)
		local a = math.atan2(bh, cw)
		for j = 0, 6 do
			local x = -w / 2 + cw / 2 + j * cw
			local c = cf * CFrame.new(x, (ya + yb) / 2, 0)
			part("Lattice", gate, Vector3.new(len, 0.1, 0.05), c * CFrame.new(0, 0, -0.07) * CFrame.Angles(0, 0, a), STEEL)
			part("Lattice", gate, Vector3.new(len, 0.1, 0.05), c * CFrame.new(0, 0, 0.07) * CFrame.Angles(0, 0, -a), STEEL)
		end
	end
	gate.Parent = leaf
	-- the frame (stays put): guide channels in the jambs, chevron jamb plates + header on the Observatory face (local +Z),
	-- the motor box, the drive + chain, the beacon
	local fr = model("GateFrame", story)
	local face = 1.0 -- the wall's Observatory face, from the hook (local +Z)
	for _, s in { -1, 1 } do
		part("Guide", fr, Vector3.new(0.4, h + 0.6, 2.1), cf * CFrame.new(s * (w / 2 - 0.2), (h + 0.6) / 2, 0), CHANNEL)
		part("GuideLip", fr, Vector3.new(0.12, h, 0.12), cf * CFrame.new(s * (w / 2 - 0.45), h / 2, 0.22), STEEL)
		part("GuideLip", fr, Vector3.new(0.12, h, 0.12), cf * CFrame.new(s * (w / 2 - 0.45), h / 2, -0.22), STEEL)
		part("JambPlate", fr, Vector3.new(1.5, h + 0.1, 0.3), cf * CFrame.new(s * (w / 2 + 0.75), (h + 0.1) / 2, face + 0.15), DARK)
		chevrons(fr, cf * CFrame.new(s * (w / 2 + 0.75), h / 2, face + 0.33), 1.2, h - 0.3, 0.9, "y")
		part("Bumper", fr, Vector3.new(0.5, 0.8, 0.6), cf * CFrame.new(s * (w / 2 + 0.75), 0.4, face + 0.6), BLACK, SMOOTH)
	end
	-- (bottom h + .04, the lip h - .04: never on the wall's soffit. Its back .65 off the wall face: the wall kit panel stands
	-- .6 proud there; the lip .05 shorter + .05 off the header's back plane: map3 pass 2 Z12)
	part("Header", fr, Vector3.new(w + 3, 2.36, 0.6), cf * CFrame.new(0, h + 1.22, face + 0.95), DARK)
	part("HeaderLip", fr, Vector3.new(w + 2.9, 0.2, 0.75), cf * CFrame.new(0, h + 0.06, face + 1.075), CHANNEL)
	chevrons(fr, cf * CFrame.new(0, h + 1.25, face + 1.28), w + 2.4, 0.8, 0.7, "x")
	-- motor + drive on the header's top (local -X side), the beacon on the other
	local mc = cf * CFrame.new(-4.2, h + 2.4 + 0.65, face + 0.95)
	part("MotorBase", fr, Vector3.new(3.2, 0.14, 1.1), mc * CFrame.new(0, -0.58, 0), CHANNEL)
	part("Motor", fr, Vector3.new(1.4, 1.0, 1.0), mc * CFrame.new(0.4, -0.02, 0), PAINT)
	part("MotorCap", fr, Vector3.new(0.3, 1.04, 1.04), mc * CFrame.new(-0.42, -0.02, 0) * CFrame.Angles(0, 0, 0), CHANNEL, METAL, CYL)
	for i = 0, 3 do
		part("Fin", fr, Vector3.new(1.2, 0.06, 1.08), mc * CFrame.new(0.45, 0.2 - i * 0.14, 0), CHANNEL)
	end
	part("Gearbox", fr, Vector3.new(0.8, 0.9, 0.9), mc * CFrame.new(1.5, -0.07, 0), DARK)
	part("Shaft", fr, Vector3.new(2.6, 0.2, 0.2), mc * CFrame.new(3.2, -0.07, 0), STEEL, METAL, CYL)
	part("Sprocket", fr, Vector3.new(0.12, 0.9, 0.9), mc * CFrame.new(4.4, -0.07, 0) * CFrame.Angles(0, 0, 0), CHANNEL, METAL, CYL)
	part("Chain", fr, Vector3.new(0.08, 0.9, 0.14), mc * CFrame.new(4.55, -0.55, 0), BLACK, SMOOTH)
	part("JunctionBox", fr, Vector3.new(0.7, 0.8, 0.4), mc * CFrame.new(-1.5, -0.1, 0.2), PAINT)
	rod("Cable", fr, (mc * CFrame.new(-1.5, 0.3, 0.2)).Position, (mc * CFrame.new(-1.5, 1.0, 0.25)).Position, 0.12, BLACK, SMOOTH)
	local bc = cf * CFrame.new(5.2, h + 2.4, face + 0.95)
	part("BeaconBase", fr, Vector3.new(0.9, 0.24, 0.9), bc * CFrame.new(0, 0.12, 0), DARK)
	for i = 0, 3 do
		local a = math.rad(45 + i * 90)
		part("BeaconCage", fr, Vector3.new(0.05, 0.85, 0.05), bc * CFrame.new(math.cos(a) * 0.38, 0.62, math.sin(a) * 0.38), STEEL)
	end
	part("BeaconTop", fr, Vector3.new(0.12, 0.6, 0.6), bc * CFrame.new(0, 1.06, 0) * CFrame.Angles(0, 0, math.rad(90)), STEEL, METAL, CYL)
	local fx = level:FindFirstChild("FX")
	if fx then
		local a = Instance.new("Part")
		a.Name, a.Anchored, a.CanCollide, a.CanQuery, a.CanTouch, a.Transparency, a.CastShadow = "GateBeacon", true, false, false, false, 1, false
		a.Size, a.CFrame = Vector3.new(0.6, 0.7, 0.6), bc * CFrame.new(0, 0.6, 0)
		a:SetAttribute("FX", "Beacon")
		a:SetAttribute("Zone", 7)
		a.Parent = fx
	end
	return "gate"
end

-- ===================================================================================================== Observatory glass cracks
local function cracks(root: Instance, Layout): number
	local g
	for _, b in Layout.Boxes do
		if b.n == "Obs_Glass" then
			g = b
		end
	end
	if not g then
		return 0
	end
	local m = model("ObsCracks", root)
	local cx, cy, cz = g.c[1], g.c[2], g.c[3]
	local hw, hh = g.s[1] / 2 - 0.3, g.s[2] / 2 - 0.3
	local rng = Random.new(397)
	local n = 0
	local function seg(a: Vector2, b: Vector2, t: number)
		for _, s in { -1, 1 } do
			local z = cz + s * (g.s[3] / 2 + 0.035) -- (.035 off the glass: the gate GAP is .03)
			local pa, pb = Vector3.new(cx + a.X, cy + a.Y, z), Vector3.new(cx + b.X, cy + b.Y, z)
			local c, l = (pa + pb) / 2, (pb - pa).Magnitude
			local p = part("Crack", m, Vector3.new(l, t, 0.02), CFrame.new(c) * CFrame.Angles(0, 0, math.atan2(b.Y - a.Y, b.X - a.X)), CRACK, SMOOTH)
			p.Transparency, p.CastShadow = 0.15, false
		end
		n += 1
	end
	local function clamp(v: Vector2): Vector2
		return Vector2.new(math.clamp(v.X, -hw, hw), math.clamp(v.Y, -hh, hh))
	end
	for _, hit in { Vector2.new(-15, 0.6), Vector2.new(9.5, 2.4), Vector2.new(23, -2.8) } do
		local arms = rng:NextInteger(7, 10)
		for i = 1, arms do
			local a = (i + rng:NextNumber(-0.3, 0.3)) / arms * math.pi * 2
			local p = hit
			local len = rng:NextNumber(1.6, 5.5)
			for _ = 1, 3 do
				local q = clamp(p + Vector2.new(math.cos(a), math.sin(a)) * len / 3)
				seg(p, q, 0.032)
				p = q
				a += rng:NextNumber(-0.35, 0.35)
			end
		end
		for _, r in { 0.8, 1.9 } do -- the concentric rings, broken
			local k = 10
			for i = 0, k - 1 do
				if rng:NextNumber() < 0.5 then
					local a0, a1 = i / k * math.pi * 2, (i + 1) / k * math.pi * 2
					local rr = r * rng:NextNumber(0.85, 1.15)
					seg(clamp(hit + Vector2.new(math.cos(a0), math.sin(a0)) * rr), clamp(hit + Vector2.new(math.cos(a1), math.sin(a1)) * rr), 0.022)
				end
			end
		end
	end
	return n
end

-- ===================================================================================================== services runs
-- a conduit pair on stand-off brackets from a to b along a wall face (n = out of the wall), a device every ~7 studs.
-- off = the stand-off (clear of the bays' lips + the pilasters), avoid = points the brackets must not land on (pilasters)
local function services(root: Instance, name: string, a: Vector3, b: Vector3, n: Vector3, off: number, avoid: { Vector3 }, seed: number, keep: { Vector3 }?)
	local m = model(name, root)
	local t = (b - a).Unit
	local v = n:Cross(t)
	local cf0 = CFrame.fromMatrix(a, t, v, n)
	local L = (b - a).Magnitude
	part("ConduitA", m, Vector3.new(L, 0.3, 0.3), cf0 * CFrame.new(L / 2, 0, off), STEEL, METAL, CYL)
	part("ConduitB", m, Vector3.new(L, 0.2, 0.2), cf0 * CFrame.new(L / 2, -0.46, off), Color3.fromRGB(78, 82, 86), METAL, CYL)
	for _, e in { 0, L } do
		part("EndCap", m, Vector3.new(0.3, 0.9, 0.5), cf0 * CFrame.new(e, -0.23, off), DARK)
	end
	local function clear(u: number): boolean
		local p = (cf0 * CFrame.new(u, 0, 0)).Position
		for _, q in avoid do
			local d = p - q
			if math.abs(d:Dot(t)) < 1.4 and math.abs(d:Dot(n)) < 2 and math.abs(d:Dot(v)) < 12 then
				return false
			end
		end
		return true
	end
	local u = 1.0
	while u < L - 0.5 do -- brackets: an arm from the wall to a strap round both conduits
		if clear(u) then
			part("Arm", m, Vector3.new(0.14, 0.14, off + 0.1), cf0 * CFrame.new(u, -0.23, (off + 0.1) / 2), CHANNEL)
			part("WallPlate", m, Vector3.new(0.4, 0.6, 0.08), cf0 * CFrame.new(u, -0.23, 0.04), DARK)
			part("Strap", m, Vector3.new(0.14, 1.0, 0.44), cf0 * CFrame.new(u, -0.23, off), CHANNEL)
		end
		u += 2.6
	end
	local rng = Random.new(seed)
	local kind = rng:NextInteger(0, 3)
	u = 3.0
	while u < L - 1.5 do
		local c = cf0 * CFrame.new(u, 0, off)
		local free = true
		for _, q in keep or {} do -- a wall-buy board / window bay below: no device on it
			if math.abs((c.Position - q):Dot(t)) < 4 then
				free = false
			end
		end
		if not free then
			u += 3.5
			continue
		end
		if kind % 4 == 0 then -- a junction box hung under the run on a conduit drop
			part("JBox", m, Vector3.new(1.0, 1.1, 0.5), c * CFrame.new(0, -1.55, 0), PAINT)
			part("JLid", m, Vector3.new(0.9, 1.0, 0.06), c * CFrame.new(0, -1.55, 0.28), Color3.fromRGB(82, 92, 86))
			for _, s in { -1, 1 } do
				part("Screw", m, Vector3.new(0.08, 0.08, 0.04), c * CFrame.new(s * 0.36, -1.55 + s * 0.4, 0.32), STEEL)
			end
			part("Drop", m, Vector3.new(0.7, 0.16, 0.16), c * CFrame.new(0, -0.78, 0) * CFrame.Angles(0, 0, math.rad(90)), STEEL, METAL, CYL)
		elseif kind % 4 == 1 then -- a pressure gauge on a tee
			part("Tee", m, Vector3.new(0.5, 0.18, 0.18), c * CFrame.new(0, 0, 0.3) * CFrame.Angles(0, math.rad(90), 0), STEEL, METAL, CYL)
			local d = c * CFrame.new(0, 0, 0.62)
			part("GaugeBody", m, Vector3.new(0.16, 0.66, 0.66), d * CFrame.Angles(0, math.rad(90), 0), DARK, METAL, CYL)
			part("GaugeFace", m, Vector3.new(0.02, 0.54, 0.54), d * CFrame.new(0, 0, 0.09) * CFrame.Angles(0, math.rad(90), 0), DIAL, SMOOTH, CYL)
			part("Needle", m, Vector3.new(0.04, 0.24, 0.02), d * CFrame.new(0.05, 0.06, 0.11) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-60, 60))), BLACK, SMOOTH)
		elseif kind % 4 == 2 then -- a breaker panel under the run
			part("Panel", m, Vector3.new(1.4, 1.9, 0.36), c * CFrame.new(0, -1.95, -0.1), Color3.fromRGB(62, 70, 66))
			part("PanelDoor", m, Vector3.new(1.3, 1.8, 0.05), c * CFrame.new(0, -1.95, 0.1), Color3.fromRGB(76, 86, 80))
			part("Hinge", m, Vector3.new(0.08, 1.7, 0.1), c * CFrame.new(-0.68, -1.95, 0.1), STEEL)
			part("Handle", m, Vector3.new(0.1, 0.36, 0.1), c * CFrame.new(0.5, -1.95, 0.17), STEEL)
			for i = 0, 2 do
				part("Vent", m, Vector3.new(0.8, 0.05, 0.02), c * CFrame.new(0, -1.35 - i * 0.14, 0.16), BLACK, SMOOTH)
			end
			part("Drop", m, Vector3.new(0.8, 0.16, 0.16), c * CFrame.new(0.3, -0.62, 0) * CFrame.Angles(0, 0, math.rad(90)), STEEL, METAL, CYL)
		else -- a valve: a tee, a stem, a hand wheel (painted)
			part("Tee", m, Vector3.new(0.6, 0.22, 0.22), c * CFrame.new(0, 0, 0.32) * CFrame.Angles(0, math.rad(90), 0), STEEL, METAL, CYL)
			local d = c * CFrame.new(0, 0, 0.68)
			part("Wheel", m, Vector3.new(0.08, 0.9, 0.9), d * CFrame.Angles(0, math.rad(90), 0), HAZ, SMOOTH, CYL)
			part("WheelHub", m, Vector3.new(0.14, 0.62, 0.62), d * CFrame.new(0, 0, 0.01) * CFrame.Angles(0, math.rad(90), 0), DARK, METAL, CYL)
			for i = 0, 1 do
				part("Spoke", m, Vector3.new(0.8, 0.07, 0.06), d * CFrame.new(0, 0, 0.07) * CFrame.Angles(0, 0, math.rad(i * 90 + 20)), HAZ, SMOOTH)
			end
		end
		kind += 1
		u += 7.0
	end
	return m
end

-- the kitchen's partition faces (bare plaster, 22 tall): a tiled wainscot with a steel kick strip + cap, panel seams above
local function kitchenWalls(root: Instance)
	local m = model("KitchenWalls", root)
	local F = -46
	local tile, seam = Color3.fromRGB(100, 104, 96), Color3.fromRGB(52, 54, 56)
	local function wall(a: Vector3, b: Vector3, n: Vector3)
		local t = (b - a).Unit
		local L = (b - a).Magnitude
		local cf0 = CFrame.fromMatrix(a, t, Vector3.yAxis, t:Cross(Vector3.yAxis))
		if cf0.ZVector:Dot(n) < 0 then
			cf0 = CFrame.fromMatrix(a, t, Vector3.yAxis, -t:Cross(Vector3.yAxis))
		end
		local function at(u: number, y: number, z: number): CFrame
			return CFrame.new(a + t * u + Vector3.new(0, y, 0) + n * z) * cf0.Rotation
		end
		part("Wainscot", m, Vector3.new(L, 7.0, 0.1), at(L / 2, F + 4.0, 0.05), tile, Enum.Material.CeramicTiles)
		part("KickStrip", m, Vector3.new(L, 0.5, 0.14), at(L / 2, F + 0.29, 0.07), STEEL)
		part("CapRail", m, Vector3.new(L, 0.22, 0.22), at(L / 2, F + 7.6, 0.11), STEEL)
		part("DadoBand", m, Vector3.new(L, 0.4, 0.06), at(L / 2, F + 11.2, 0.03), seam)
		local u = 4.6
		while u < L - 1 do
			part("Seam", m, Vector3.new(0.14, 14.3, 0.05), at(u, F + 7.7 + 7.15, 0.025), seam)
			u += 4.6
		end
	end
	wall(Vector3.new(136, 0, 362.05), Vector3.new(144, 0, 362.05), Vector3.new(0, 0, 1)) -- KitS, either side of the pass
	wall(Vector3.new(154, 0, 362.05), Vector3.new(164, 0, 362.05), Vector3.new(0, 0, 1))
	wall(Vector3.new(136.05, 0, 362), Vector3.new(136.05, 0, 390), Vector3.new(1, 0, 0)) -- KitE
	-- their cafe faces (the notice board, the vending machine, the counter stand against them)
	wall(Vector3.new(134, 0, 359.95), Vector3.new(144, 0, 359.95), Vector3.new(0, 0, -1))
	wall(Vector3.new(154, 0, 359.95), Vector3.new(164, 0, 359.95), Vector3.new(0, 0, -1))
	wall(Vector3.new(133.95, 0, 360), Vector3.new(133.95, 0, 390), Vector3.new(-1, 0, 0))
	-- the pass (x 144..154, to F + 10): a steel channel frame over its reveals, the dado band carried over the lintel
	for _, x in { 144.25, 153.75 } do
		part("PassJamb", m, Vector3.new(0.6, 10.3, 2.4), CFrame.new(x, F + 5.15, 361), CHANNEL) -- (2.4: its faces .1 past the wainscot both sides, Z19)
	end
	part("PassHead", m, Vector3.new(10.1, 0.6, 2.3), CFrame.new(149, F + 10.25, 361), CHANNEL)
	for _, z in { 362.08, 359.92 } do
		part("DadoBand", m, Vector3.new(10, 0.4, 0.06), CFrame.new(149, F + 11.2, z), seam)
	end
end

-- ===================================================================================================== light fixtures
local CORE = Vector3.new(0, 0, 354)
local function bulbColour(l): Color3
	return if l.group == "Main" then Color3.fromRGB(232, 238, 255) else Color3.fromRGB(255, 176, 96)
end

local hung, unheld = 0, 0
local hangRP = RaycastParams.new()
hangRP.FilterType = Enum.RaycastFilterType.Include
local function fixtures(root: Instance, DressLayout): number
	local m = model("Fixtures", root)
	local n = 0
	hung, unheld = 0, 0
	hangRP.FilterDescendantsInstances = { workspace.Map.Level1.Structure:FindFirstChild("LabShell") or workspace.Map.Level1.Structure }
	for _, l in DressLayout.Lights do
		if not l.fix then
			continue
		end
		local at = Vector3.new(l.pos[1], l.pos[2], l.pos[3])
		local main = l.group == "Main"
		if l.fix == "cage" then -- a caged lamp under a deck: base plate, stem, reflector, bulb, four guard wires
			local top = at.Y + 0.6
			part("CagePlate", m, Vector3.new(0.9, 0.1, 0.9), CFrame.new(at.X, top - 0.05, at.Z), DARK)
			part("CageStem", m, Vector3.new(0.14, 0.3, 0.14), CFrame.new(at.X, top - 0.25, at.Z), STEEL)
			part("Reflector", m, Vector3.new(0.18, 1.0, 1.0), CFrame.new(at.X, top - 0.45, at.Z) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(70, 74, 78), METAL, CYL)
			local b = part("Bulb", m, Vector3.new(0.42, 0.42, 0.42), CFrame.new(at.X, at.Y + 0.05, at.Z), bulbColour(l), SMOOTH, BALL)
			glow(b, main)
			for i = 0, 3 do
				local a = math.rad(45 + i * 90)
				part("Guard", m, Vector3.new(0.04, 0.55, 0.04), CFrame.new(at.X + math.cos(a) * 0.36, at.Y - 0.02, at.Z + math.sin(a) * 0.36), STEEL)
			end
			part("GuardRing", m, Vector3.new(0.04, 0.6, 0.6), CFrame.new(at.X, at.Y - 0.3, at.Z) * CFrame.Angles(0, 0, math.rad(90)), STEEL, METAL, CYL)
			-- what holds it (map3 fix 3, user: "above vault cell light floating"): a drop rod from its plate up to the
			-- ceiling / deck over it, a canopy where it meets it; a drop over 8 is a steel cable with a strain collar
			local up = workspace:Raycast(Vector3.new(at.X, top, at.Z), Vector3.new(0, 80, 0), hangRP)
			if up and up.Distance > 0.05 then
				local y1 = up.Position.Y
				if up.Distance > 8 then
					rod("HangCable", m, Vector3.new(at.X, top, at.Z), Vector3.new(at.X, y1, at.Z), 0.08, CHANNEL)
					part("HangCollar", m, Vector3.new(0.3, 0.3, 0.3), CFrame.new(at.X, top + 0.15, at.Z), DARK)
				else
					rod("HangRod", m, Vector3.new(at.X, top, at.Z), Vector3.new(at.X, y1, at.Z), 0.14, STEEL)
				end
				part("HangCanopy", m, Vector3.new(0.6, 0.12, 0.6), CFrame.new(at.X, y1 - 0.06, at.Z), DARK)
				hung += 1
			elseif not up then
				unheld += 1
			end
		elseif l.fix == "flood" then -- a wall floodlight: wall plate, arm, a head tilted down at the deck
			local d = Vector3.new(CORE.X - at.X, 0, CORE.Z - at.Z).Unit
			local wall, reach = at - d * 0.85, 0.85
			-- the wall it hangs on: the nearest shell face round it (map3 fix 3: the power hall's floods were set toward the
			-- core and stood .6-1.6 off their wall; two core floods had none behind them)
			local best = nil
			for _, dir in { -d, Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
				local r = workspace:Raycast(at, dir * 12, hangRP)
				if r and math.abs(r.Normal.Y) < 0.3 and (not best or r.Distance < best.Distance) then
					best = r
				end
			end
			if best then
				d = Vector3.new(best.Normal.X, 0, best.Normal.Z).Unit
				wall, reach = best.Position, math.max(0.85, best.Distance)
			else
				unheld += 1
			end
			local cf = CFrame.lookAt(wall, wall + d)
			part("FloodPlate", m, Vector3.new(0.9, 0.9, 0.12), cf * CFrame.new(0, 0.2, -0.06), DARK)
			part("FloodArm", m, Vector3.new(0.18, 0.18, reach - 0.15), cf * CFrame.new(0, 0.2, -(reach - 0.15) / 2 - 0.1), STEEL)
			local head = cf * CFrame.new(0, 0.15, -(reach + 0.1)) * CFrame.Angles(math.rad(-40), 0, 0)
			part("FloodHead", m, Vector3.new(1.1, 0.7, 0.5), head, Color3.fromRGB(52, 56, 60))
			for i = 0, 2 do
				part("FloodFin", m, Vector3.new(1.0, 0.06, 0.12), head * CFrame.new(0, 0.2 - i * 0.2, 0.28), CHANNEL)
			end
			local lens = part("Lens", m, Vector3.new(0.92, 0.52, 0.04), head * CFrame.new(0, 0, -0.28), bulbColour(l), SMOOTH) -- (.05 off the head's face, Z18)
			glow(lens, main)
			part("Visor", m, Vector3.new(1.16, 0.06, 0.34), head * CFrame.new(0, 0.37, -0.36), CHANNEL)
		elseif l.fix == "rail" then -- a lamp clamped on a bridge's handrail, its shade over the deck (CanQuery: falls with it)
			local d = Vector3.new(at.X - CORE.X, 0, at.Z - CORE.Z).Unit
			local across = Vector3.new(d.Z, 0, -d.X)
			local side = if (at - CORE):Dot(across) > 0 then 1 else -1
			local rail = at + across * side * 0.55
			local rm = model("DeckLamp", m)
			part("Clamp", rm, Vector3.new(0.34, 0.3, 0.34), CFrame.new(rail.X, at.Y + 0.02, rail.Z), DARK)
			rod("Arm", rm, Vector3.new(rail.X, at.Y + 0.12, rail.Z), Vector3.new(at.X, at.Y + 0.12, at.Z), 0.12, STEEL)
			part("Shade", rm, Vector3.new(0.36, 0.75, 0.75), CFrame.new(at + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(52, 56, 60), METAL, CYL)
			local b = part("Bulb", rm, Vector3.new(0.34, 0.34, 0.34), CFrame.new(at - Vector3.new(0, 0.02, 0)), bulbColour(l), SMOOTH, BALL)
			glow(b, main)
			part("Guard", rm, Vector3.new(0.04, 0.62, 0.62), CFrame.new(at - Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90)), STEEL, METAL, CYL)
			for _, p in rm:GetDescendants() do
				if p:IsA("BasePart") then
					p.CanQuery = true
				end
			end
		elseif l.fix == "post" then -- a lamp post on a deck: base plate, pipe, arm, a caged bulb
			local foot = Vector3.new(at.X, at.Y - 4.3, at.Z)
			part("PostBase", m, Vector3.new(0.8, 0.12, 0.8), CFrame.new(foot + Vector3.new(0, 0.06, 0)), DARK)
			rod("PostPipe", m, foot, foot + Vector3.new(0, 4.6, 0), 0.22, STEEL)
			part("PostCap", m, Vector3.new(0.5, 0.18, 0.5), CFrame.new(at + Vector3.new(0, 0.42, 0)), DARK)
			local b = part("Bulb", m, Vector3.new(0.4, 0.4, 0.4), CFrame.new(at), bulbColour(l), SMOOTH, BALL)
			glow(b, main)
			for i = 0, 3 do
				local a = math.rad(i * 90)
				part("Guard", m, Vector3.new(0.04, 0.6, 0.04), CFrame.new(at.X + math.cos(a) * 0.32, at.Y, at.Z + math.sin(a) * 0.32), STEEL)
			end
		end
		n += 1
	end
	return n
end

-- ===================================================================================================== hall troffers
-- the kit bay's troffer lens sits 3.3 off its centre (baked in the mesh): in a hall one bay wide the lights ran down one
-- side (map3 round 3: "roof lights are not centered in the hallways"). Hall bays (attr Hall, lab_dress) hide the baked
-- lens and get a part-built troffer on the hall's centre line, lit where the layout put a light (centred there too).
local function hallTroffers(level: Instance, root: Instance, DressLayout): number
	local dress = level.Structure:FindFirstChild("LabDress")
	if not dress then
		return 0
	end
	local m = model("HallTroffers", root)
	local n = 0
	for _, bay in dress:GetDescendants() do
		if not (bay:IsA("Model") and bay.Name == "CeilBay" and bay:GetAttribute("Hall")) then
			continue
		end
		local lens = bay:FindFirstChild("BwDressLabKitCeilBay_C5")
		if not (lens and lens:IsA("BasePart")) then
			continue
		end
		lens.Transparency = 1
		local cf = bay:GetPivot()
		local l = cf:ToObjectSpace(lens.CFrame)
		local c = cf * CFrame.new(l.X, 0, 0)
		local lit, main = false, false
		for _, L in DressLayout.Lights do
			local p = Vector3.new(L.pos[1], L.pos[2], L.pos[3])
			local q = (c * CFrame.new(0, -3.6, 0)).Position
			if (Vector3.new(p.X, 0, p.Z) - Vector3.new(q.X, 0, q.Z)).Magnitude < 2.5 and math.abs(p.Y - q.Y) < 1.5 then
				lit, main = true, L.group == "Main"
			end
		end
		-- housing .06 up into the ceiling (no face on the bay's underside), the lens proud of the housing
		part("TrofferHousing", m, Vector3.new(lens.Size.X + 0.5, 0.16, lens.Size.Z + 0.5), c * CFrame.new(0, -3.38, 0), DARK)
		local ln = part("TrofferLens", m, Vector3.new(lens.Size.X, 0.06, lens.Size.Z), c * CFrame.new(0, -3.48, 0), if lit then (if main then Color3.fromRGB(232, 238, 255) else Color3.fromRGB(255, 176, 96)) else lens.Color, SMOOTH)
		if lit then
			glow(ln, main)
		end
		n += 1
	end
	return n
end

-- ===================================================================================================== the antechamber's lamps
local Z1 = { LabRed = "Backup", LabRedLow = "Accent", LabFill = "Main" }
local function z1Lights(level: Instance): number
	local z1 = level.Structure:FindFirstChild("LabZ1")
	local f = z1 and z1:FindFirstChild("Lights")
	if not f then
		return 0
	end
	local n = 0
	for _, p in f:GetChildren() do
		local g = Z1[p.Name]
		if g then
			p:SetAttribute("LightGroup", g)
			p:SetAttribute("Zone", 1)
			if g == "Main" then
				CollectionService:AddTag(p, "PowerLight")
			elseif g == "Backup" then
				CollectionService:AddTag(p, "EmergencyLight")
			end
			n += 1
		end
	end
	return n
end

-- LabZ1 pieces that float over the floor (haiku detail review: debris .49, two bay feet .45, a bore pipe 1.94): settled
-- onto what is under them. Idempotent (a settled piece has no gap). Returns how many moved.
local Z1_SETTLE = { BwDressLabDebris_C9 = true, BwDressLabBay_C13 = true, BwDressLabBay_C12 = true, BwDressLabBore_C6 = true }
local function z1Settle(level: Instance): number
	local z1 = level.Structure:FindFirstChild("LabZ1")
	local n = 0
	for _, p in z1 and z1:GetDescendants() or {} do
		if p:IsA("BasePart") and Z1_SETTLE[p.Name] then
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.FilterDescendantsInstances = { p }
			local bottom = p.Position.Y - p.ExtentsSize.Y / 2
			local best = math.huge
			for _, o in { Vector3.zero, Vector3.new(p.ExtentsSize.X * 0.3, 0, 0), Vector3.new(-p.ExtentsSize.X * 0.3, 0, 0), Vector3.new(0, 0, p.ExtentsSize.Z * 0.3), Vector3.new(0, 0, -p.ExtentsSize.Z * 0.3) } do
				local r = workspace:Raycast(Vector3.new(p.Position.X, bottom + 0.05, p.Position.Z) + o, Vector3.new(0, -4, 0), rp)
				if r then
					best = math.min(best, bottom - r.Position.Y)
				end
			end
			if best > 0.05 and best < 3 then
				p.CFrame -= Vector3.new(0, best, 0)
				n += 1
			end
		end
	end
	return n
end

-- =============================================================================== the core viewports' reveals (liners)
-- (map3-leftovers: the reveals were long plain planes in the rooms' pale wall paint) steel ribs every ~3.6, a kick plate,
-- a mid band and a head channel on the inner face of each VPortSide; backs sunk into the wall by different depths
local function vportLiners(level: Instance, root: Instance): number
	local shell = level.Structure:FindFirstChild("LabShell")
	if not shell then
		return 0
	end
	local m = model("VPortLiners", root)
	local sides = {}
	for _, p in shell:GetDescendants() do
		if p:IsA("BasePart") and p.Name:find("VPortSide") then
			sides[p.Name] = p
		end
	end
	local n = 0
	for name, p in sides do
		local twin = if name:find("Side%-1$") then name:gsub("Side%-1$", "Side1") else name:gsub("Side1$", "Side-1")
		local other = sides[twin]
		if not other then
			continue
		end
		local s = p.Size
		local thinX = s.X < s.Z
		local nrm = if thinX then Vector3.new(math.sign(other.Position.X - p.Position.X), 0, 0) else Vector3.new(0, 0, math.sign(other.Position.Z - p.Position.Z))
		local along = if thinX then Vector3.zAxis else Vector3.xAxis
		local L, H, T = if thinX then s.Z else s.X, s.Y, if thinX then s.X else s.Z
		local face = p.Position + nrm * T / 2
		local cf0 = CFrame.fromMatrix(face, along, Vector3.yAxis, along:Cross(Vector3.yAxis)) -- z = +/- nrm
		local zs = if cf0.ZVector:Dot(nrm) > 0 then 1 else -1
		local bottom = -H / 2 + 1
		local function slab(nm: string, size: Vector3, u: number, y: number, sink: number, color: Color3, mat: Enum.Material?)
			part(nm, m, size, cf0 * CFrame.new(u, y, zs * (size.Z / 2 - sink)), color, mat)
		end
		-- (map3 pass 1 V6: the liner runs from .05 proud of the room wall's face (over the wall's own jamb, T 2: the joint
		-- was a coplanar seam) to .1 short of the glass end; never a plane shared with the wall or the glass)
		local glass = shell:FindFirstChild((name:gsub("Side%-?1$", "Glass")), true) :: BasePart?
		local gs = if glass then math.sign((glass.Position - p.Position):Dot(along)) else 1
		if gs == 0 then
			gs = 1
		end
		local ua, ub = -gs * (L / 2 + 2.05), gs * (L / 2 - 0.1)
		local uc, LL = (ua + ub) / 2, math.abs(ub - ua)
		local k = math.max(1, math.floor((LL - 2) / 3.6))
		for i = 0, k do
			slab("VPRib", Vector3.new(0.5, H - 1.6, 0.35), uc - LL / 2 + 1 + (LL - 2) * i / k, 0.3, 0.02, CHANNEL)
		end
		slab("VPKick", Vector3.new(LL, 0.9, 0.14), uc, bottom + 0.45, 0.04, DARK, DIAMOND)
		slab("VPBand", Vector3.new(LL, 0.3, 0.22), uc, bottom + H * 0.45, 0.03, STEEL)
		slab("VPHead", Vector3.new(LL, 0.5, 0.3), uc, H / 2 - 0.5, 0.05, CHANNEL)
		n += 1
	end
	return n
end

-- ============================================================================ varied wall devices (map3-leftovers)
-- Every kit WallLo bay carried the same baked devices at the same spots (A: a switch + the twin gauges, B: a placard; all:
-- the junction box over them). Per bay, seeded by its position, each spot keeps its device or gets one of four covers
-- built over it (a cabinet, a dead screen, a blank access plate, a grille; the junction box: a round can, a pull box, a
-- dead bulkhead lamp). Spots beside wall-buys, hooks or a prop keep theirs. Parented per zone (LabPolish.Z<n>: MapCull).
local KIT_MOD = { WallLoA = true, WallLoB = true, WallLoC = true, WallLoD = true, WallLoE = true, WallHi = true, WallHiPlain = true,
	Pilaster = true, CeilBay = true, Duct = true, Rail = true, RingBrace = true, ColBand = true, Clamp = true, AisleTile = true, CableTray = true }
-- map3 pass 1: kit L bays carry NO baked device now (a device kind on 38-66 bays map-wide read as copy-paste: "about 5 bays
-- per kind"). Every WallLo variant offers the same three spots: D (the tile field), P (a tall unit over the dado), J (on
-- the conduit). A few devices go map-wide: 9 kinds, at most CAP each, none twice in a room, the hose cabinet once per room
-- (HOSE_MAX map-wide), never within GAP of another device, never the same kind within NEIGH_R. The rest stay plain bays.
local SPOT3 = { { -2.6, 6.4, "D" }, { 1.4, 5.45, "P" }, { 2.4, 8.75, "J" } }
local SPOTS = { WallLoA = SPOT3, WallLoB = SPOT3, WallLoC = SPOT3, WallLoD = SPOT3, WallLoE = SPOT3 }
local KINDS = { { "D", 1 }, { "D", 2 }, { "D", 3 }, { "D", 4 }, { "P", 1 }, { "P", 2 }, { "J", 1 }, { "J", 2 }, { "J", 3 } }
local CAP, HOSE_MAX, GAP, NEIGH_R = 6, 6, 9, 40
local PHONES_KEPT = { Vector3.new(-116, -46, 200), Vector3.new(150, -46, 376) }
local function wallDevices(level: Instance, root: Instance, Layout): string
	local dress = level.Structure:FindFirstChild("LabDress")
	if not dress then
		return "devices 0"
	end
	local keepPhone = {}
	for _, t in PHONES_KEPT do
		local best, bd = nil, math.huge
		for _, m in dress:GetDescendants() do
			if m:IsA("Model") and m.Name == "WallLoB" then
				local d = (m:GetPivot().Position - t).Magnitude
				if d < bd then
					best, bd = m, d
				end
			end
		end
		if best then
			keepPhone[best] = true
		end
	end
	local keepOut: { Vector3 } = {}
	local ok, buys = pcall(function()
		return require(game:GetService("ReplicatedStorage").Shared.Config.WallBuysLab:Clone())
	end)
	for _, b in ok and buys or {} do
		table.insert(keepOut, b.Pos)
	end
	for _, h in (level:FindFirstChild("LabHooks") or Instance.new("Folder")):GetDescendants() do
		if h:IsA("BasePart") then
			table.insert(keepOut, h.Position)
		end
	end
	local boxes = {}
	for _, z in dress:GetChildren() do
		for _, mm in z:GetChildren() do
			if mm:IsA("Model") and not KIT_MOD[mm.Name] then
				local cf, sz = mm:GetBoundingBox()
				local r = cf.Rotation
				local h = Vector3.new(
					math.abs(r.XVector.X) * sz.X + math.abs(r.YVector.X) * sz.Y + math.abs(r.ZVector.X) * sz.Z,
					math.abs(r.XVector.Y) * sz.X + math.abs(r.YVector.Y) * sz.Y + math.abs(r.ZVector.Y) * sz.Z,
					math.abs(r.XVector.Z) * sz.X + math.abs(r.YVector.Z) * sz.Y + math.abs(r.ZVector.Z) * sz.Z) / 2
				table.insert(boxes, { c = cf.Position, h = h })
			end
		end
	end
	for _, bx in Layout.Boxes do -- (a flight + the headroom over it: no device on a bay a stair crosses, pass 1 Z16)
		if (string.match(bx.n, "Flight") or string.match(bx.n, "_T%d+$")) and (bx.yaw or 0) == 0 then
			table.insert(boxes, { c = Vector3.new(bx.c[1], bx.c[2] + 4, bx.c[3]), h = Vector3.new(bx.s[1] / 2 + 0.6, bx.s[2] / 2 + 4, bx.s[3] / 2 + 0.6) })
		end
	end
	local function blocked(c: Vector3, half: number): boolean
		for _, q in keepOut do
			if (q - c).Magnitude < 3.8 then
				return true
			end
		end
		for _, b in boxes do
			local d = b.c - c
			if math.abs(d.X) < b.h.X + half and math.abs(d.Y) < b.h.Y + half and math.abs(d.Z) < b.h.Z + half then
				return true
			end
		end
		return false
	end
	local zones: { [string]: Model } = {}
	local counts = { keep = 0, cover = 0, blocked = 0, phones = 0 }
	local placed: { { p: Vector3, z: string, key: string } } = {}
	local function near(p: Vector3, z: string, key: string, r: number): boolean
		for _, q in placed do
			if q.key == key and q.z == z and (q.p - p).Magnitude < r then
				return true
			end
		end
		return false
	end
	-- the room a spot is in: the shell floor box under it (Layout.Boxes, kind floor, top within 14 below)
	local floors = {}
	for _, bx in Layout.Boxes do
		if bx.k == "floor" and (bx.yaw or 0) == 0 then
			table.insert(floors, bx)
		end
	end
	-- stairwells (map3 fix 3, user: the obs stair's "boxes that don't fit? remove them"): no wall device anywhere round a
	-- flight in a stair room (*Stair*, *Tower*): the box round its treads + landings, 4 out, up to 12 over its top
	local wells = {}
	for _, bx in Layout.Boxes do
		if (bx.k == "stair" or string.match(bx.n, "_Land%d*$")) and (bx.yaw or 0) == 0 and (string.match(bx.room, "Stair") or string.match(bx.room, "Tower")) then
			local w = wells[bx.room] or { lo = Vector3.one * math.huge, hi = -Vector3.one * math.huge }
			w.lo = w.lo:Min(Vector3.new(bx.c[1] - bx.s[1] / 2, bx.c[2] - bx.s[2] / 2, bx.c[3] - bx.s[3] / 2))
			w.hi = w.hi:Max(Vector3.new(bx.c[1] + bx.s[1] / 2, bx.c[2] + bx.s[2] / 2, bx.c[3] + bx.s[3] / 2))
			wells[bx.room] = w
		end
	end
	local function inStairwell(p: Vector3): boolean
		for _, w in wells do
			if p.X > w.lo.X - 4 and p.X < w.hi.X + 4 and p.Z > w.lo.Z - 4 and p.Z < w.hi.Z + 4 and p.Y > w.lo.Y - 2 and p.Y < w.hi.Y + 12 then
				return true
			end
		end
		return false
	end
	local function roomOf(p: Vector3): string
		for _, bx in floors do
			local top = bx.c[2] + bx.s[2] / 2
			if math.abs(p.X - bx.c[1]) <= bx.s[1] / 2 and math.abs(p.Z - bx.c[3]) <= bx.s[3] / 2 and p.Y >= top and p.Y - top < 14 then
				return bx.room
			end
		end
		return "?"
	end
	-- candidates: every spot of every bay, in a seeded shuffle (spread map-wide, the same every build)
	local cands = {}
	for _, z in dress:GetChildren() do
		for _, wl in z:GetChildren() do
			local spots = SPOTS[wl.Name]
			if not spots or not wl:IsA("Model") then
				continue
			end
			local base = wl:FindFirstChild("BwDressLabKit" .. wl.Name .. "_C1") :: BasePart?
			local sx = if base then base.Size.X / 14 else 1
			local pv = wl:GetPivot()
			for i, sp in spots do
				local at = pv * CFrame.new(sp[1] * sx, sp[2], 0)
				local p = at.Position
				table.insert(cands, { at = at, p = p, kind = sp[3], wl = wl, z = z.Name, key = (math.floor(p.X * 7.3 + p.Z * 13.1 + p.Y * 3.7) * 7919 + i * 104729) % 1000003 })
			end
		end
	end
	table.sort(cands, function(a, b)
		return a.key < b.key
	end)
	local used: { [string]: number } = {}
	local roomKinds: { [string]: boolean } = {}
	local hoses = 0
	local chosen = {}
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	for _, c in cands do
		local p = c.p
		local close = false
		for _, q in placed do
			if (q.p - p).Magnitude < GAP then
				close = true
				break
			end
		end
		if close then
			continue
		end
		if blocked(p + c.at.LookVector * 0.4, if c.kind == "D" then 1.4 else 0.8) or inStairwell(p) then
			counts.blocked += 1
			continue
		end
		local room = roomOf(p)
		local best, bu = nil, math.huge
		for _, kv in KINDS do
			local key = kv[1] .. kv[2]
			local n = used[key] or 0
			if kv[1] ~= c.kind or n >= CAP or roomKinds[room .. key] or near(p, c.z, key, NEIGH_R) then
				continue
			end
			if key == "P1" and hoses >= HOSE_MAX then
				continue
			end
			if n < bu then
				best, bu = kv, n
			end
		end
		if not best then
			continue
		end
		-- flush: the bay's visible face behind the device (the kit face, not the shell's: "risers buried 0.4 into walls"),
		-- the median of 5 rays over its footprint; the device's back then sits .05 into it
		local parts = {}
		for _, d in c.wl:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(parts, d)
			end
		end
		local was = {}
		for i, d in parts do
			was[i] = d.CanQuery
			d.CanQuery = true
		end
		rp.FilterDescendantsInstances = { c.wl }
		local deps = {}
		for _, o in { { 0, 0 }, { -0.7, -0.7 }, { 0.7, -0.7 }, { -0.7, 0.7 }, { 0.7, 0.7 } } do
			local org = (c.at * CFrame.new(o[1], o[2], -3)).Position
			local r = workspace:Raycast(org, -c.at.LookVector * 4, rp)
			table.insert(deps, if r then 3 - (org - r.Position).Magnitude else 0)
		end
		for i, d in parts do
			d.CanQuery = was[i]
		end
		table.sort(deps)
		local key = best[1] .. best[2]
		used[key] = (used[key] or 0) + 1
		roomKinds[room .. key] = true
		if key == "P1" then
			hoses += 1
		end
		table.insert(placed, { p = p, z = c.z, key = key })
		table.insert(chosen, { at = c.at * CFrame.new(0, 0, -deps[3]), kind = best[1], v = best[2], z = c.z })
	end
	for _, ch in chosen do
		do
			do
				local at, kind, v = ch.at, ch.kind, ch.v
				local zm = zones[ch.z]
				if not zm then
					zm = model(ch.z, root)
					zones[ch.z] = zm
				end
				local dm = model("WallDevice", zm)
				dm:SetAttribute("Face", at.LookVector) -- (LabFit: the way it faces, into the room)
				local function b(nm: string, size: Vector3, x: number, yy: number, zz: number, color: Color3, mat: Enum.Material?, shape: Enum.PartType?, rot: CFrame?)
					return part(nm, dm, size, at * CFrame.new(x, yy, -zz) * (rot or CFrame.identity), color, mat, shape)
				end
				if kind == "P" then -- over the phone + its hanging handset (y -2.55 .. +2.55 round the spot)
					if v == 1 then -- a fire-hose cabinet: a muted red box, a glazed door, the hose reel's shadow behind it
						b("HoseCab", Vector3.new(1.9, 5.1, 0.82), 0, 0, 0.41 - 0.05, Color3.fromRGB(112, 44, 38))
						b("HoseDoor", Vector3.new(1.66, 4.0, 0.04), 0, 0.3, 0.79, Color3.fromRGB(128, 52, 44))
						b("HoseGlass", Vector3.new(1.2, 1.9, 0.02), 0, 0.75, 0.84, Color3.fromRGB(30, 34, 36), SMOOTH)
						b("HoseReel", Vector3.new(0.3, 1.2, 1.2), 0, 0.75, 0.6, Color3.fromRGB(150, 120, 70), SMOOTH, CYL, CFrame.Angles(0, math.rad(90), 0))
						b("HoseHandle", Vector3.new(0.08, 0.5, 0.1), 0.7, 0.2, 0.84, STEEL)
						b("HosePlate", Vector3.new(1.3, 0.4, 0.02), 0, -1.95, 0.815, Color3.fromRGB(212, 204, 180), SMOOTH)
					else -- a riser duct: a grey sheet casing floor-ward, seams + a stencilled access hatch
						b("Riser", Vector3.new(1.7, 5.1, 0.78), 0, 0, 0.39 - 0.05, Color3.fromRGB(84, 88, 88))
						for k = -1, 1 do
							b("Seam", Vector3.new(1.78, 0.06, 0.02), 0, k * 1.6, 0.76, DARK, SMOOTH)
						end
						b("Hatch", Vector3.new(1.1, 1.3, 0.04), 0, 0.6, 0.80, Color3.fromRGB(94, 98, 98))
						for _, c in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do
							b("Bolt", Vector3.new(0.06, 0.12, 0.12), c[1] * 0.45, 0.6 + c[2] * 0.55, 0.84, STEEL, METAL, CYL, CFrame.Angles(0, math.rad(90), 0))
						end
					end
				elseif kind == "D" then
					if v == 1 then -- a steel cabinet: body, inset door, handle, louvres, a small plate
						b("Cabinet", Vector3.new(2.5, 2.6, 0.72), 0, 0, 0.36 - 0.05, Color3.fromRGB(56, 60, 62))
						b("Door", Vector3.new(2.28, 2.38, 0.04), 0, 0, 0.69, Color3.fromRGB(66, 70, 72))
						b("Handle", Vector3.new(0.08, 0.5, 0.1), 0.92, 0, 0.75, STEEL)
						for k = 0, 3 do
							b("Louvre", Vector3.new(1.3, 0.06, 0.04), -0.3, -0.85 + k * 0.17, 0.73, DARK)
						end
						b("Tag", Vector3.new(0.55, 0.32, 0.02), -0.65, 0.8, 0.75, DIAL, SMOOTH)
					elseif v == 2 then -- a dead wall screen: housing, bezel, black glass, a status lamp (lit with power)
						b("Housing", Vector3.new(2.5, 1.9, 0.62), 0, 0.15, 0.31 - 0.05, Color3.fromRGB(44, 48, 52))
						b("Screen", Vector3.new(2.1, 1.4, 0.03), 0, 0.2, 0.585, Color3.fromRGB(12, 15, 17), SMOOTH)
						local led = b("Led", Vector3.new(0.1, 0.1, 0.03), 0.95, -0.62, 0.585, Color3.fromRGB(60, 200, 150), SMOOTH)
						glow(led, true)
						b("Shelf", Vector3.new(2.6, 0.12, 0.5), 0, -0.86, 0.3, CHANNEL)
					elseif v == 3 then -- a blank access plate on four bolts, a worn hazard band at its foot
						b("Plate", Vector3.new(2.5, 2.1, 0.7), 0, 0, 0.35 - 0.05, PAINT)
						b("Hazard", Vector3.new(2.5, 0.22, 0.02), 0, -0.86, 0.69, HAZ, SMOOTH)
						for _, c in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do
							b("Bolt", Vector3.new(0.06, 0.16, 0.16), c[1] * 1.05, c[2] * 0.85, 0.68, STEEL, METAL, CYL, CFrame.Angles(0, math.rad(90), 0))
						end
					else -- a return-air grille box: frame + slats
						b("GrilleBox", Vector3.new(2.5, 1.9, 0.7), 0, 0, 0.35 - 0.05, Color3.fromRGB(62, 66, 70))
						b("GrilleBack", Vector3.new(2.2, 1.6, 0.02), 0, 0, 0.69, BLACK, SMOOTH)
						for k = 0, 6 do
							b("Slat", Vector3.new(2.2, 0.08, 0.14), 0, -0.66 + k * 0.22, 0.7, STEEL, METAL, nil, CFrame.Angles(math.rad(-30), 0, 0))
						end
					end
				else
					if v == 1 then -- a round junction can on the run
						b("Can", Vector3.new(0.68, 1.3, 1.3), 0, 0, 0.34 - 0.05, Color3.fromRGB(58, 62, 66), METAL, CYL, CFrame.Angles(0, math.rad(90), 0))
						b("Lid", Vector3.new(0.05, 1.12, 1.12), 0, 0, 0.72, Color3.fromRGB(70, 74, 78), METAL, CYL, CFrame.Angles(0, math.rad(90), 0))
					elseif v == 2 then -- a bigger pull box, lid on four screws
						b("PullBox", Vector3.new(1.4, 1.5, 0.7), 0, 0, 0.35 - 0.05, Color3.fromRGB(50, 54, 56))
						b("Lid", Vector3.new(1.26, 1.36, 0.04), 0, 0, 0.73, Color3.fromRGB(60, 64, 66))
					else -- an isolator switch: a grey box, a yellow rotary handle on a red collar, a cream label
						-- (map3 round 3: the old dead bulkhead lamp - a black square + a dome under a cross cage - read as "a black
						-- box with an open lid" on the wall pipe: reworked)
						b("Isolator", Vector3.new(1.3, 1.4, 0.55), 0, 0, 0.275 - 0.05, Color3.fromRGB(104, 108, 106))
						b("IsoCollar", Vector3.new(0.08, 0.62, 0.62), 0, 0.1, 0.54, Color3.fromRGB(150, 50, 40), SMOOTH, CYL, CFrame.Angles(0, math.rad(90), 0))
						b("IsoHandle", Vector3.new(0.22, 0.7, 0.16), 0, 0.1, 0.64, HAZ, SMOOTH, nil, CFrame.Angles(0, 0, math.rad(35)))
						b("IsoLabel", Vector3.new(0.8, 0.22, 0.02), 0, -0.48, 0.55, Color3.fromRGB(212, 204, 180), SMOOTH)
					end
				end
				if kind ~= "J" then -- its feed: a conduit drop from its top up to the bay's run (y 8.75)
					local top = if kind == "D" then 1.3 else 2.55
					local yTop = 8.75 - (if kind == "D" then 6.4 else 5.45)
					if yTop - top > 0.15 then
						b("Drop", Vector3.new(0.16, yTop - top, 0.16), 0, (top + yTop) / 2, 0.14, CHANNEL, METAL)
					end
				end
				counts.cover += 1
			end
		end
	end
	local kinds = {}
	for k, n in used do
		table.insert(kinds, k .. "=" .. n)
	end
	table.sort(kinds)
	return ("devices %d (%s), blocked %d"):format(counts.cover, table.concat(kinds, " "), counts.blocked)
end

-- ======================================================================================== the core's floor-level bridges
-- posts + a hazard handrail + a mid-rail along both long edges of each Core_Bridge deck (ends open: the ring + the
-- collar). CanQuery on, under the deck's smash box (deck +1 x 6 x 1): LabCore's smashBridge collects them and they fall
-- with the deck instead of hanging in the air.
local function bridgeRails(level: Instance, root: Instance): number
	local shell = level.Structure:FindFirstChild("LabShell")
	local n = 0
	for k = 1, 4 do
		local deck = shell and shell:FindFirstChild("Core_Bridge" .. k, true)
		if deck and deck:IsA("BasePart") then
			local m = model("BridgeRail" .. k, root)
			local cf, sz = deck.CFrame, deck.Size
			local top, half = sz.Y / 2, sz.Z / 2 - 0.7
			local np = math.max(2, math.round(2 * half / 3.2) + 1)
			for side = -1, 1, 2 do
				local x = side * (sz.X / 2 - 0.2)
				for i = 0, np - 1 do
					local z = -half + 2 * half * i / (np - 1)
					part("Post", m, Vector3.new(0.18, 2.9, 0.18), cf * CFrame.new(x, top + 1.49, z), STEEL)
					part("PostFoot", m, Vector3.new(0.32, 0.08, 0.32), cf * CFrame.new(x, top + 0.04, z), DARK)
				end
				rod("Handrail", m, (cf * CFrame.new(x, top + 2.9, -half - 0.1)).Position, (cf * CFrame.new(x, top + 2.9, half + 0.1)).Position, 0.2, HAZ, SMOOTH)
				rod("MidRail", m, (cf * CFrame.new(x, top + 1.45, -half)).Position, (cf * CFrame.new(x, top + 1.45, half)).Position, 0.13, STEEL)
			end
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") then
					d.CanQuery = true
				end
			end
			n += 1
		end
	end
	return n
end

function LabPolish.apply(level: Instance, Layout, DressLayout): string
	local old = level.Structure:FindFirstChild("LabPolish")
	if old then
		old:Destroy()
	end
	local root = Instance.new("Model")
	root.Name = "LabPolish"
	local ns = stairs(level, root, Layout)
	local gate = liftGate(level, root, Layout)
	local nc = cracks(root, Layout)
	-- pilasters on the walls the runs follow (their brackets skip them)
	local pil = {}
	for _, row in DressLayout.Dress do
		if row[1] == "Pilaster" then
			table.insert(pil, Vector3.new(row[3], row[4], row[5]))
		end
	end
	local F = -46
	-- the hub's W wall (x -106, the hub on its -X side): over the door's lintel, under the ceiling bays
	services(root, "Svc_HubW", Vector3.new(-106, F + 15.5, 166.5), Vector3.new(-106, F + 15.5, 215.5), Vector3.new(-1, 0, 0), 1.45, pil, 11, { Vector3.new(-106.7, F + 5.4, 210.5) }) -- (the hub's wall-buy board)
	-- the wing piers by the S viewport (wall z 270, the wing on its -Z side): a vertical run up each pier
	local WF = -66
	services(root, "Svc_PierW", Vector3.new(-17.2, WF + 0.6, 270), Vector3.new(-17.2, WF + 26, 270), Vector3.new(0, 0, -1), 1.0, {}, 12)
	services(root, "Svc_PierE", Vector3.new(17.6, WF + 0.6, 270), Vector3.new(17.6, WF + 26, 270), Vector3.new(0, 0, -1), 1.0, {}, 13)
	-- the kitchen corner: the partitions' kitchen faces (KitS z 362 facing +Z, KitE x 136 facing +X), over the props
	-- (a run's direction x its wall normal sets which side is down: v = n x t must point up)
	services(root, "Svc_KitS", Vector3.new(136.6, F + 14.5, 362), Vector3.new(143.5, F + 14.5, 362), Vector3.new(0, 0, 1), 1.0, {}, 14)
	services(root, "Svc_KitE", Vector3.new(136, F + 14.5, 373.4), Vector3.new(136, F + 14.5, 362.6), Vector3.new(1, 0, 0), 1.0, {}, 15)
	kitchenWalls(root)
	local nsw = stairWalls(level, root, Layout)
	local nf = fixtures(root, DressLayout)
	nf += hallTroffers(level, root, DressLayout)
	local nz = z1Lights(level)
	local settled = z1Settle(level)
	local nb = bridgeRails(level, root)
	local nv = vportLiners(level, root)
	local dev = wallDevices(level, root, Layout)
	root.Parent = level.Structure
	return ("stairs %d (wall panels %d), %s, cracks %d, fixtures %d (cage lamps hung " .. hung .. ", unheld " .. unheld .. "), z1 lights %d (settled %d), bridge rails %d, viewport liners %d, %s"):format(ns, nsw, gate, nc, nf, nz, settled, nb, nv, dev)
end

return LabPolish
