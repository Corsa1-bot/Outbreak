-- Map 3 (The Lab) route gate, Edit mode, read-only (seals/shutters are switched off for the run and put back): the real
-- zombie agent (radius 1.8, no jump) paths every leg of the ring, the core's levels and the Observatory climb. Prints
-- "ROUTE ok|FAIL <from> -> <to> (waypoints, length)" and "LAB_ROUTES CLEAN|FAIL n". Run after BuildLab.build() /
-- LabDress.apply(). Points are floor points from maps/Lab/lab_layout.py (keep them in step).
local PathfindingService = game:GetService("PathfindingService")
local F, WF = -46, -66
local CORE = Vector3.new(0, 0, 354)
local function polar(r, th, y)
	local t = math.rad(th)
	return CORE + Vector3.new(r * math.sin(t), y, r * math.cos(t))
end
local P = {
	spawn = Vector3.new(0, F, 140), airlock = Vector3.new(0, F, 166), obsbay = Vector3.new(0, F, 191),
	c1 = Vector3.new(-60, F, 191), u1 = Vector3.new(-98, F, 175), c2 = Vector3.new(-70, F, 159), land = Vector3.new(-40, F, 158),
	wing = Vector3.new(-40, WF, 210), wingW = Vector3.new(84, WF, 262), rig = Vector3.new(0, WF, 268), hub = Vector3.new(-116, F, 200),
	cafeStair = Vector3.new(76, F, 308), cafe = Vector3.new(124, F, 340), kitchen = Vector3.new(150, F, 376), srvHall = Vector3.new(118, F, 413),
	server = Vector3.new(40, F, 470), t3 = Vector3.new(0, F, 442), catwalk = Vector3.new(20, F + 16, 489), rodBay = polar(95, 45, F),
	ring0 = polar(63, 45, F), ring0S = polar(63, 180, F), collar = polar(20, 45, F), bridge3 = polar(40, 225, F), corePit = polar(40, 180, -70),
	ring18 = polar(65, 180, -28), ring36 = polar(65, 180, -10), lever18 = polar(65, 59, -10), foot18 = polar(63, 140, F),
	-- the staff block + power station (map3 rework): the link, the lift room's decks, the pit by the back stair, the car top /
	-- foot (the lift ride itself is Services/LabLift's), the quarters (canteen, bunks, showers), the turbine hall + its lever
	vlink = Vector3.new(-70, F, 453), vliftW = Vector3.new(-90, F, 420), vliftN = Vector3.new(-120, F, 450), vliftS = Vector3.new(-116, F, 397),
	pit = Vector3.new(-114, WF, 425), carTop = Vector3.new(-105, F, 436), carFoot = Vector3.new(-106, WF, 426), vcell = Vector3.new(-114, WF, 418),
	quarters = Vector3.new(-117, F, 340), canteen = Vector3.new(-94, F, 352), bunks = Vector3.new(-164, F, 336), shower = Vector3.new(-170, F, 372),
	hallA = Vector3.new(-117, F, 250), power = Vector3.new(-150, F, 250), lever = Vector3.new(-174, F, 250.75), powerN = Vector3.new(-140, F, 292),
	tower = Vector3.new(-54, F, 470), towerLo = Vector3.new(-56, -34.5, 494), towerMid = Vector3.new(-48, -23, 470), towerHi = Vector3.new(-56, -11.5, 494), towerTop = Vector3.new(-50, 0, 470), p1 = Vector3.new(-30, 0, 470), obs = Vector3.new(0, 0, 410), lift = Vector3.new(0, 0, 447),
}
local LEGS = {
	{ "spawn", "airlock" }, { "airlock", "obsbay" }, { "obsbay", "c1" }, { "c1", "u1" }, { "u1", "c2" }, { "c2", "land" }, { "land", "wing" },
	{ "c1", "hub" }, { "wing", "rig" }, { "wing", "wingW" }, { "wingW", "cafeStair" }, { "cafeStair", "cafe" }, { "cafe", "kitchen" },
	{ "cafe", "srvHall" }, { "srvHall", "server" }, { "server", "t3" }, { "server", "catFoot" }, { "catFoot", "catwalk" }, { "server", "rodBay" }, { "rodBay", "ring0" },
	{ "ring0", "collar" }, { "ring0", "ring0S" }, { "ring0S", "bridge3" }, { "ring0", "corePit" }, { "ring0S", "foot18" }, { "foot18", "ring18" }, { "ring18", "foot36" }, { "foot36", "ring36" },
	{ "ring36", "lever18" }, { "server", "vlink" }, { "vlink", "vliftW" }, { "vliftW", "vliftN" }, { "vliftN", "carTop" },
	{ "pit", "carFoot" }, { "pit", "vcell" }, { "vliftW", "vliftS" }, { "vliftS", "quarters" }, { "quarters", "canteen" }, { "quarters", "bunks" },
	{ "bunks", "shower" }, { "quarters", "hallA" }, { "hallA", "hub" }, { "hallA", "power" }, { "power", "lever" }, { "power", "powerN" }, { "powerN", "hallA" },
	{ "server", "tower" }, { "tower", "towerLo" }, { "towerLo", "towerMid" }, { "towerMid", "towerHi" }, { "towerHi", "towerTop" }, { "towerTop", "p1" }, { "p1", "obs" }, { "obs", "lift" },
}
local level = workspace.Map.Level1
-- (legs that go by a flight run via its foot: the 3x length rule below measures each leg against its straight line)
P.catFoot = Vector3.new(-26, F, 449)
local f36 = level.Structure.LabShell:FindFirstChild("Core_Flight36E_L1", true) :: BasePart? -- (L1 = its landing on ring 18: L0 is the top)
P.foot36 = if f36 then f36.Position + Vector3.new(0, 0.4, 0) else P.ring18
local off = {}
for _, d in level.Structure:GetDescendants() do
	if d:IsA("BasePart") and d.CanCollide and (d.Name == "Seal" or d:FindFirstAncestor("Shutter")) then
		off[d] = true
		d.CanCollide = false
	end
end
local fails, out = 0, {}
-- every barricade window (Level1.Windows, lab_layout WIN_SPEC): its Inside point reaches the spawn room (the way a zombie
-- goes once it is through the boards), and its landing (4 studs in from the wall) is clear of solid props
local wlist = level:FindFirstChild("Windows") and level.Windows:GetChildren() or {}
for _, w in wlist do
	P[w.Name] = w.Inside.Position - Vector3.new(0, 3, 0)
	table.insert(LEGS, { w.Name, "spawn", reach = true }) -- (reachability: a window's way to the spawn is long by design)
	local face = CFrame.lookAt(w.Inside.Position, w.Outside.Position)
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Exclude
	op.FilterDescendantsInstances = { w, level.Structure:FindFirstChild("LabShell") }
	op.RespectCanCollide = true
	local hits = workspace:GetPartBoundsInBox(face * CFrame.new(0, 0, 1.5), Vector3.new(6, 4, 4), op)
	if #hits > 0 then
		table.insert(out, ("WIN_LANDING %s blocked by %s"):format(w.Name, hits[1]:GetFullName()))
		fails += 1
	end
end
for _, leg in LEGS do
	local a, b = P[leg[1]] + Vector3.new(0, 3, 0), P[leg[2]] + Vector3.new(0, 3, 0)
	local path = PathfindingService:CreatePath({ AgentRadius = 1.8, AgentHeight = 5.5, AgentCanJump = false, WaypointSpacing = 4 })
	local ok = pcall(function()
		path:ComputeAsync(a, b)
	end)
	local good = ok and path.Status == Enum.PathStatus.Success
	local wps = good and path:GetWaypoints() or {}
	local len = 0
	for i = 2, #wps do
		len += (wps[i].Position - wps[i - 1].Position).Magnitude
	end
	-- a "success" that ends far from the goal is a fail (the path snapped to another floor)
	if good and #wps > 0 and (wps[#wps].Position - (b - Vector3.new(0, 3, 0))).Magnitude > 6 then
		good = false
	end
	-- a path that exists but runs the long way round is a fail too (map3 pass 2 N1: the cafe stair's navmesh had a hole and
	-- wingW -> cafeStair "succeeded" at 888 studs round the whole map): over 3x the straight distance
	local straight = (b - a).Magnitude
	local long = good and not leg.reach and len > 3 * math.max(straight, 8)
	if not good or long then
		fails += 1
	end
	table.insert(out, ("ROUTE %s %s -> %s (%d wp, %.0f, straight %.0f)"):format(if long then "FAIL(long)" elseif good then "ok" else "FAIL", leg[1], leg[2], #wps, len, straight))
	task.wait()
end
-- round every core ring in 60 degree legs (map3 core review C1: a rail collider dipping into ring +36 split its navmesh and
-- zombies went 381 studs round a 22 stud chord; the 3x leg rule never saw it): each leg under 2x its straight chord
for _, ring in { { "pit", -70, 45 }, { "ring0", -46, 63.5 }, { "ring18", -28, 65 }, { "ring36", -10, 65 } } do
	for k = 0, 5 do
		local th0, th1 = 10 + k * 60, 10 + (k + 1) * 60
		local a, b = polar(ring[3], th0, ring[2] + 3), polar(ring[3], th1, ring[2] + 3)
		local path = PathfindingService:CreatePath({ AgentRadius = 1.8, AgentHeight = 5.5, AgentCanJump = false, WaypointSpacing = 4 })
		pcall(function()
			path:ComputeAsync(a, b)
		end)
		local wps = path.Status == Enum.PathStatus.Success and path:GetWaypoints() or {}
		local len = 0
		for i = 2, #wps do
			len += (wps[i].Position - wps[i - 1].Position).Magnitude
		end
		local straight = (b - a).Magnitude
		local good = #wps > 0 and (wps[#wps].Position - (b - Vector3.new(0, 3, 0))).Magnitude < 6 and len < 2 * straight
		if not good then
			fails += 1
		end
		table.insert(out, ("ROUTE %s %s %d -> %d (%d wp, %.0f, straight %.0f)"):format(if good then "ok" else "FAIL(ring)", ring[1], th0, th1 % 360, #wps, len, straight))
		task.wait()
	end
end
-- every flight (the shell's stair treads, Layout kind stair, grouped by name): the agent climbs it foot -> top in under 2x
-- the straight distance (each flight on its own: a hole in one stair's navmesh shows here even when a detour exists)
do
	local groups = {}
	for _, p in level.Structure.LabShell:GetDescendants() do
		local g = p:IsA("BasePart") and p:GetAttribute("Kind") == "stair" and string.match(p.Name, "^(.+)_T%d+$")
		if g then
			groups[g] = groups[g] or {}
			table.insert(groups[g], p)
		end
	end
	for g, list in groups do
		if #list < 4 then
			continue
		end
		local function top(p: BasePart): number
			return p.Position.Y + p.Size.Y / 2
		end
		table.sort(list, function(x, y)
			return top(x) < top(y)
		end)
		local lo, hi = list[1], list[#list]
		local dir = (hi.Position - lo.Position) * Vector3.new(1, 0, 1)
		dir = dir.Unit
		local a = Vector3.new(lo.Position.X, top(lo), lo.Position.Z) - dir * 3.5 + Vector3.new(0, 3, 0)
		local b = Vector3.new(hi.Position.X, top(hi), hi.Position.Z) + dir * 3.5 + Vector3.new(0, 3, 0)
		local path = PathfindingService:CreatePath({ AgentRadius = 1.8, AgentHeight = 5.5, AgentCanJump = false, WaypointSpacing = 4 })
		pcall(function()
			path:ComputeAsync(a, b)
		end)
		local wps = path.Status == Enum.PathStatus.Success and path:GetWaypoints() or {}
		local len = 0
		for i = 2, #wps do
			len += (wps[i].Position - wps[i - 1].Position).Magnitude
		end
		local straight = (b - a).Magnitude
		local good = #wps > 0 and (wps[#wps].Position - (b - Vector3.new(0, 3, 0))).Magnitude < 6 and len < 2 * straight
		if not good then
			fails += 1
		end
		table.insert(out, ("STAIR %s %s foot -> top (%d wp, %.0f, straight %.0f)"):format(if good then "ok" else "FAIL", g, #wps, len, straight))
		task.wait()
	end
end
-- (map3 published review) no way into the pit but the lift (the back stair is gone), and the power station only through
-- the staff side: from the hub it is two doors and a long walk (a direct door would make it ~40)
do
	local path = PathfindingService:CreatePath({ AgentRadius = 1.8, AgentHeight = 5.5, AgentCanJump = false, WaypointSpacing = 4 })
	pcall(function()
		path:ComputeAsync(P.vliftN + Vector3.new(0, 3, 0), P.pit + Vector3.new(0, 3, 0))
	end)
	local wps = path.Status == Enum.PathStatus.Success and path:GetWaypoints() or {}
	if #wps > 0 and (wps[#wps].Position - P.pit).Magnitude < 6 then
		fails += 1
		table.insert(out, "ROUTE FAIL the pit is walkable from the deck (the lift must be the only way)")
	else
		table.insert(out, "ROUTE ok no walk into the pit (lift only)")
	end
	local p2 = PathfindingService:CreatePath({ AgentRadius = 1.8, AgentHeight = 5.5, AgentCanJump = false, WaypointSpacing = 4 })
	pcall(function()
		p2:ComputeAsync(P.hub + Vector3.new(0, 3, 0), P.power + Vector3.new(0, 3, 0))
	end)
	local w2 = p2.Status == Enum.PathStatus.Success and p2:GetWaypoints() or {}
	local len = 0
	for i = 2, #w2 do
		len += (w2[i].Position - w2[i - 1].Position).Magnitude
	end
	local okLen = len > 90
	if not okLen then
		fails += 1
	end
	table.insert(out, ("ROUTE %s hub -> power is the long way (%.0f, needs > 90)"):format(if okLen then "ok" else "FAIL", len))
end
for d in off do
	d.CanCollide = true
end
-- every wall module stands on a shell wall (a bay laid across an opening reads as a wall you walk through; reviewer
-- 2026-12-18): a ray from its face back through its pivot must hit the shell within 2.6
local dress = level.Structure:FindFirstChild("LabDress")
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { level.Structure:FindFirstChild("LabShell") }
local loose = 0
for _, m in dress and dress:GetDescendants() or {} do
	if m:IsA("Model") and (m.Name:match("^Wall") or m.Name == "Pilaster") then
		local cf = m:GetPivot()
		local ey = m:GetExtentsSize().Y -- (probe inside the module's own height: a 2-tall top pilaster ends at the roof)
		local o = cf.Position + Vector3.new(0, math.min(2.5 * math.max(1, ey / 10), ey / 2), 0) + cf.LookVector * 0.4
		if not workspace:Raycast(o, -cf.LookVector * 2.6, rp) then
			loose += 1
			table.insert(out, ("WALL_LOOSE %s @ (%.1f, %.1f, %.1f)"):format(m.Name, cf.X, cf.Y, cf.Z))
		end
	end
end
fails += loose
table.insert(out, fails == 0 and "LAB_ROUTES CLEAN" or ("LAB_ROUTES FAIL " .. fails))
return table.concat(out, "\n")
