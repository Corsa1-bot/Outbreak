--!nocheck
-- Studio sweep (vault/preship.md section 2). Edit mode, Server/Edit datamodel, READ-ONLY. Paste the whole file into one
-- execute_luau call after a map rebuild and BEFORE the walking review. It prints every hit with name + position and
-- returns a summary. Zero hits, then call the reviewer.
--
-- Checks: thin phantom-collision parts, float/sink (every foot corner), prop clips (GetPartsInPart, other models), wall-buy boards on clear wall and
-- off every door, rail ends, window sockets, terrain poking through floors, Pathfinding routes (real agent) from each
-- zone's inside to its doors / buyables / windows. Coordinates are Roblox studs.
--
-- Settings: edit CFG below (the defaults are Last Stop's; other maps change the regexes / folders / bounds).

local CFG = {
	level = function() return workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Level1") end,
	propsRoot = "Structure", -- under Level1; prop models are Models below it
	staticPrefix = "^Static_",
	floorStatics = { "^Static_Ground", "^Static_Floors", "^Static_Pool" },
	-- items that hang / mount on purpose (no floor contact check), same list the offline gate uses
	hanging = { "hang", "Poster", "CeilGrid", "Troffer", "Pendant", "AisleSign", "ConvexMirror", "ShopLight", "PowerBox", "PowerLever",
		"FuseGlow", "WallPack", "NeonOwl", "Glow", "MotelUnit", "Rail", "Stair", "WinFrame", "BoardedGlass", "rope", "Flyers",
		"Clipboard", "Pane", "Tape", "Billboard", "SignTower", "WashArch", "Canopy", "Screen", "HazeBox", "PoolLadder", "VendGlass",
		"DivingBoard", "Pine", "Bush", "DeadTree", "Lift_car", "Planks", "Seal" },
	floatTol = 0.15, sinkTol = 0.6, clipMin = 0.35,
	clipOk = { "Canopy", "Chainlink", "Barrier", "Brace", "Static_", "Rail", "Stair", "Frame", "Pane", "Glass", "Decal", "Planks", "Seal", "Shards", "Spill", "Blood", "Pine", "Bush", "Debris" },
	rails = { "^Rail" }, railJoin = 0.35,
	windowFrame = "^WinFrame", windowSill = 2.7, windowTol = 0.15,
	bounds = { -75, 172, -74, 125 }, terrainStep = 4,
	agent = { AgentRadius = 1.8, AgentHeight = 5, AgentCanJump = false, AgentCanClimb = false, WaypointSpacing = 4 },
	pathTargets = { "Buyables" }, -- folders whose parts are route targets (prompts stand 2 off the door/board)
	maxPrint = 200,
}

local Hits, nHits = {}, 0
local function hit(check, name, pos, detail)
	nHits += 1
	local line = string.format("HIT %-9s %s @ (%.1f, %.1f, %.1f) %s", check, name, pos.X, pos.Y, pos.Z, detail or "")
	Hits[check] = (Hits[check] or 0) + 1
	if nHits <= CFG.maxPrint then print(line) end
end
local function anyMatch(name, pats)
	for _, p in pats do if string.find(name, p) then return true end end
	return false
end
local level = CFG.level()
assert(level, "sweep: no workspace.Map.Level1 (rebuild first)")
local struct = level:FindFirstChild(CFG.propsRoot)

-- prop models = Models whose parts are its own MeshParts (group folders hold them)
local models, statics, floors = {}, {}, {}
for _, m in struct:GetDescendants() do
	local holder = m:IsA("Model") and (m:GetAttribute("Zone") ~= nil or m:GetAttribute("Kind") ~= nil)
	if m:IsA("Model") and not holder and m:FindFirstChildWhichIsA("BasePart") and not m:FindFirstChildWhichIsA("Model") then
		if string.match(m.Name, CFG.staticPrefix) then
			table.insert(statics, m)
			if anyMatch(m.Name, CFG.floorStatics) then table.insert(floors, m) end
		else
			table.insert(models, m)
		end
	end
end
local function partsOf(m)
	local t = {}
	for _, p in m:GetDescendants() do if p:IsA("BasePart") then table.insert(t, p) end end
	return t
end

-- ---------------------------------------------------------------- 0. thin MeshParts: a prop part under 0.01 thick with
-- Hull/Precise collision can collide metres off its mesh (Blackwell r5: hedge cap ledge at y 9.05). Any left colliding or
-- queryable fails. Box fidelity keeps exact bounds; statics (floors / roofs, folder "Static" or CFG.staticPrefix) are skipped.
for _, p in level:GetDescendants() do
	if p:IsA("MeshPart") and (p.CanCollide or p.CanQuery) and p.CollisionFidelity ~= Enum.CollisionFidelity.Box
		and math.min(p.Size.X, p.Size.Y, p.Size.Z) < 0.01 and not p:FindFirstAncestor("Static")
		and not (p.Parent and string.match(p.Parent.Name, CFG.staticPrefix)) then
		hit("thin", p.Parent.Name .. "/" .. p.Name, p.Position, string.format("min size %.4f, %s", math.min(p.Size.X, p.Size.Y, p.Size.Z), p.CollisionFidelity.Name))
	end
end

-- ---------------------------------------------------------------- 1. float / sink at every foot corner
local rpAll = RaycastParams.new(); rpAll.FilterType = Enum.RaycastFilterType.Exclude
local function cornersLow(p, band)
	local cf, s = p.CFrame, p.Size / 2
	local out, ymin = {}, math.huge
	for _, sx in { -1, 1 } do for _, sy in { -1, 1 } do for _, sz in { -1, 1 } do
		local w = (cf * CFrame.new(sx * s.X, sy * s.Y, sz * s.Z)).Position
		table.insert(out, w); ymin = math.min(ymin, w.Y)
	end end end
	local low = {}
	for _, w in out do if w.Y <= ymin + band then table.insert(low, w) end end
	return low, ymin
end
for _, m in models do
	if anyMatch(m.Name, CFG.hanging) then continue end
	local ps = partsOf(m); local ymin = math.huge
	for _, p in ps do if p.CanCollide or p.Transparency < 1 then local _, y = cornersLow(p, 0); ymin = math.min(ymin, y) end end
	rpAll.FilterDescendantsInstances = { m }
	local worst, wpos, sunk = 0, nil, 0
	for _, p in ps do
		local low, py = cornersLow(p, 0.05)
		if py > ymin + 0.12 then continue end -- only the parts that form the footprint
		for _, w in low do
			-- inset toward the part centre so a corner on an edge doesn't read as floating off it
			local c = p.Position; local q = w:Lerp(Vector3.new(c.X, w.Y, c.Z), 0.08)
			local r = workspace:Raycast(q + Vector3.new(0, 0.6, 0), Vector3.new(0, -8, 0), rpAll)
			if r then
				local gap = q.Y - r.Position.Y
				if gap > worst then worst, wpos = gap, q end
				if gap < -sunk then sunk = -gap end
			end
		end
	end
	local bb = CFG.bounds
	if wpos and (wpos.X < bb[1] or wpos.X > bb[2] or wpos.Z < bb[3] or wpos.Z > bb[4]) then continue end -- outskirts: terrain voxels, the gate checks them
	if worst > CFG.floatTol and wpos then hit("float", m:GetFullName():gsub("^Workspace%.Map%.Level1%.Structure%.LastStop%.", ""), wpos, string.format("foot %.2f over the surface", worst)) end
end

-- ---------------------------------------------------------------- 2. clips between props (collision geometry)
local op = OverlapParams.new(); op.FilterType = Enum.RaycastFilterType.Exclude
local seenPair = {}
for _, m in models do
	if anyMatch(m.Name, CFG.clipOk) then continue end
	op.FilterDescendantsInstances = { m, workspace.Terrain }
	for _, p in partsOf(m) do
		if not p.CanCollide then continue end
		for _, o in workspace:GetPartsInPart(p, op) do
			local om = o:FindFirstAncestorWhichIsA("Model")
			if not om or om == m or not o.CanCollide or anyMatch(om.Name, CFG.clipOk) or not om:IsDescendantOf(struct) or om:GetAttribute("Kind") or om:GetAttribute("Zone") then continue end
			local key = (m:GetDebugId() < om:GetDebugId()) and (m:GetDebugId() .. om:GetDebugId()) or (om:GetDebugId() .. m:GetDebugId())
			if seenPair[key] then continue end
			-- overlap of the two parts' world AABBs: report only real interpenetration, not touching
			local a0, a1 = p.Position - p.Size / 2, p.Position + p.Size / 2
			local b0, b1 = o.Position - o.Size / 2, o.Position + o.Size / 2
			local d = Vector3.new(math.min(a1.X, b1.X) - math.max(a0.X, b0.X), math.min(a1.Y, b1.Y) - math.max(a0.Y, b0.Y), math.min(a1.Z, b1.Z) - math.max(a0.Z, b0.Z))
			if math.min(d.X, d.Y, d.Z) >= CFG.clipMin then
				seenPair[key] = true
				hit("clip", m.Name .. " x " .. om.Name, (p.Position + o.Position) / 2, string.format("overlap %.2f", math.min(d.X, d.Y, d.Z)))
			end
		end
	end
end

-- ---------------------------------------------------------------- 3. wall-buy boards: on clear wall, off every door
local okWB, WB = pcall(function() return require(game.ReplicatedStorage.Shared.Config.WallBuys:Clone()) end)
if okWB and type(WB) == "table" then
	local doors = {}
	for _, d in struct:GetChildren() do if d:IsA("Model") and (d:GetAttribute("Kind") == "Door" or d:GetAttribute("Kind") == "Debris") then table.insert(doors, d) end end
	local list = WB.Spots or WB.List or WB
	for key, w in list do
		local pos = typeof(w) == "table" and (w.Position or w.Pos or w.pos) or nil
		local nrm = typeof(w) == "table" and (w.Normal or w.Facing or w.normal) or nil
		if typeof(pos) ~= "Vector3" then continue end
		local name = tostring(typeof(w) == "table" and (w.Name or w.Gun or w.Weapon) or key)
		-- flush: the wall must be right behind the board
		if typeof(nrm) == "Vector3" then
			rpAll.FilterDescendantsInstances = {}
			local r = workspace:Raycast(pos + nrm * 0.5, -nrm * 2, rpAll)
			if not r then hit("wallbuy", name, pos, "no wall behind the board")
			elseif r.Distance - 0.5 > 0.1 then hit("wallbuy", name, pos, string.format("%.2f off the wall", r.Distance - 0.5)) end
		end
		for _, d in doors do
			local cf, s = d:GetBoundingBox()
			local l = cf:PointToObjectSpace(pos)
			if math.abs(l.X) < s.X / 2 + 3 and math.abs(l.Z) < s.Z / 2 + 3 and math.abs(l.Y) < s.Y / 2 + 1 then hit("wallbuy", name, pos, "within 3 of " .. d.Name) end
		end
	end
end

-- ---------------------------------------------------------------- 4. rail ends meet a post / wall / rail
for _, m in models do
	if not anyMatch(m.Name, CFG.rails) then continue end
	local cf, s = m:GetBoundingBox()
	local ax = (s.X >= s.Z) and cf.RightVector or cf.LookVector
	local L = math.max(s.X, s.Z) / 2
	local opR = OverlapParams.new(); opR.FilterType = Enum.RaycastFilterType.Exclude; opR.FilterDescendantsInstances = { m, workspace.Terrain }
	for _, sd in { -1, 1 } do
		local e = cf.Position + ax * sd * L + Vector3.new(0, s.Y / 2 - 0.2, 0)
		local near = workspace:GetPartBoundsInRadius(e, CFG.railJoin, opR)
		local ok = false
		for _, o in near do if o.Transparency < 1 then ok = true break end end
		if not ok then
			-- its own end post counts
			for _, p in partsOf(m) do if (p.Position - e).Magnitude < 0.5 and p.Size.Y > 1 then ok = true end end
		end
		if not ok then hit("rail", m.Name, e, "rail end meets nothing within " .. CFG.railJoin) end
	end
end

-- ---------------------------------------------------------------- 5. window sockets: frame on the sill, centred
local frames = {}
for _, m in models do if string.match(m.Name, CFG.windowFrame) then table.insert(frames, m) end end
for _, w in (level:FindFirstChild("Windows") or Instance.new("Folder")):GetChildren() do
	local wp = w:IsA("Model") and w:GetPivot().Position or (w:IsA("BasePart") and w.Position)
	if not wp then continue end
	local best, bd = nil, math.huge
	for _, f in frames do
		local fp = f:GetPivot()
		local off = fp.Position - wp
		local d = math.abs(off:Dot(fp.RightVector)) -- along the wall
		local depth = math.abs(off:Dot(fp.LookVector))
		if depth < 3 and d < bd then best, bd = f, d end
	end
	if best and bd < 3 then
		local cf, s = best:GetBoundingBox(); local bottom = cf.Position.Y - s.Y / 2
		if bd > CFG.windowTol + 0.3 then hit("window", w.Name, wp, string.format("frame %.2f off the socket centre", bd)) end
		if math.abs(bottom - CFG.windowSill) > CFG.windowTol and bottom > 0.5 then hit("window", w.Name, wp, string.format("frame bottom %.2f (sill %.2f)", bottom, CFG.windowSill)) end
	end
end

-- ---------------------------------------------------------------- 5b. window landing: a zombie (radius 1.8) can path from each
-- window's landing point (3.5 inside) into the room: NoPath = a prop crowds the landing
do
	local PFS = game:GetService("PathfindingService")
	for _, w in (level:FindFirstChild("Windows") or Instance.new("Folder")):GetChildren() do
		local cf = w:IsA("Model") and w:GetPivot() or (w:IsA("BasePart") and w.CFrame)
		if not cf then continue end
		local inside = w:FindFirstChild("Inside", true)
		local land = inside and (inside:IsA("BasePart") and inside.Position or inside:IsA("Attachment") and inside.WorldPosition) or nil
		if not land then continue end
		local inward = Vector3.new(land.X - cf.Position.X, 0, land.Z - cf.Position.Z)
		if inward.Magnitude < 0.1 then continue end
		-- several goals into the room (one may sit on furniture): any success = the landing is usable
		local f, side = inward.Unit, Vector3.new(-inward.Unit.Z, 0, inward.Unit.X)
		local ok = false
		for _, g in { f * 6, f * 6 + side * 4, f * 6 - side * 4, f * 10, f * 4 + side * 6, f * 4 - side * 6 } do
			local path = PFS:CreatePath(CFG.agent)
			pcall(function() path:ComputeAsync(land, land + g) end)
			if path.Status == Enum.PathStatus.Success then ok = true break end
		end
		if not ok then hit("landing", w.Name, land, "no path for a zombie (r" .. CFG.agent.AgentRadius .. ") from the landing point into the room") end
	end
end

-- ---------------------------------------------------------------- 6. terrain poking through floors
local rpF = RaycastParams.new(); rpF.FilterType = Enum.RaycastFilterType.Include; rpF.FilterDescendantsInstances = floors
local rpT = RaycastParams.new(); rpT.FilterType = Enum.RaycastFilterType.Include; rpT.FilterDescendantsInstances = { workspace.Terrain }
local b = CFG.bounds
for x = b[1], b[2], CFG.terrainStep do
	for z = b[3], b[4], CFG.terrainStep do
		local f = workspace:Raycast(Vector3.new(x, 3, z), Vector3.new(0, -10, 0), rpF)
		if f and f.Position.Y > -1 then
			local t = workspace:Raycast(Vector3.new(x, 30, z), Vector3.new(0, -60, 0), rpT)
			if t and t.Position.Y > f.Position.Y + 0.05 then hit("terrain", "Terrain", t.Position, string.format("%.2f above %s", t.Position.Y - f.Position.Y, f.Instance.Name)) end
		end
	end
end

-- ---------------------------------------------------------------- 7. routes: real agent, zone inside -> its targets
local PFS = game:GetService("PathfindingService")
local zones = {}
for _, z in struct:GetChildren() do
	if z:IsA("Model") and z:GetAttribute("Zone") and z.PrimaryPart == nil then
		local cf, s = z:GetBoundingBox(); table.insert(zones, { m = z, cf = cf, s = s, id = z:GetAttribute("Zone") })
	end
end
local function zoneAt(p)
	for _, z in zones do
		local l = z.cf:PointToObjectSpace(p)
		if math.abs(l.X) <= z.s.X / 2 and math.abs(l.Z) <= z.s.Z / 2 then return z end
	end
end
local spawn = level:FindFirstChild("PlayerSpawn")
local targets = {}
for _, fname in CFG.pathTargets do
	for _, t in (level:FindFirstChild(fname) or Instance.new("Folder")):GetChildren() do if t:IsA("BasePart") then table.insert(targets, t) end end
end
local nRoutes = 0
if spawn then
	for _, t in targets do
		-- start from the buyer's side: buy prompts stand on the side away from the zone they open
		local goal = Vector3.new(t.Position.X, t.Position.Y - 4.5 + 0.5, t.Position.Z)
		if goal.Y < -2 then goal = Vector3.new(goal.X, 0.5, goal.Z) end
		local path = PFS:CreatePath(CFG.agent)
		local ok = pcall(function() path:ComputeAsync(spawn.Position, goal) end)
		nRoutes += 1
		if not ok or path.Status ~= Enum.PathStatus.Success then
			-- a target behind a closed paid door is fine; flag only targets in the spawn's own zone or with no zone
			local z, zs = zoneAt(goal), zoneAt(spawn.Position)
			if z == nil or z == zs or t:GetAttribute("Opens") == (zs and zs.id) then
				hit("route", t.Name, goal, "no path for agent r" .. CFG.agent.AgentRadius .. " (" .. tostring(path.Status) .. ")")
			end
		end
	end
end

local parts = {}
for k, v in Hits do table.insert(parts, k .. "=" .. v) end
local summary = string.format("SWEEP %s: %d hits (%s); %d props, %d statics, %d routes", nHits == 0 and "CLEAN" or "HITS", nHits, table.concat(parts, " "), #models, #statics, nRoutes)
print(summary)
return summary
