--!nocheck
-- Navmesh-through-props scan (skill dawn-studio-test). Paste into execute_luau, SERVER, while Playing with every zone open
-- (Admin "open" from the CLIENT first: shut zones have no paths). Paths (the shared 1.8 zombie agent) from every window's
-- Inside to the player spawn and 8 floor points, plus 300 random floor-to-floor pairs; each waypoint is probed with a
-- body-sized part (GetPartsInPart, CanCollide only). A model with many waypoints inside it is one the navmesh walks
-- through (a thin-walled hollow prop, a low void under a stair): give it a NavBody box (Last Stop: BuildLevel2 NAV_BODIES).
-- 1-6 hits on a pole / an edge are paths brushing it (bodies slide off). Read: _G.scanDone, _G.scanOut. ~2 min.
-- Last Stop 2026-12-12: Concession_s1 18 before the fix, 0 after.
local GRID = { x0 = -120, x1 = 160, z0 = -60, z1 = 130, step = 14 } -- Last Stop's floor; Blackwell: x -120..180, z -160..130
_G.scanDone, _G.scanOut = false, {}
task.spawn(function()
	local path = game:GetService("PathfindingService"):CreatePath({ AgentRadius = 1.8, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 2 })
	local probe = Instance.new("Part")
	probe.Size, probe.Anchored, probe.CanCollide, probe.CanQuery, probe.Transparency = Vector3.new(0.6, 2.4, 0.6), true, false, false, 1
	probe.Parent = workspace
	local op = OverlapParams.new()
	op.RespectCanCollide = true
	op.FilterType = Enum.RaycastFilterType.Exclude
	local chars = { probe, workspace.Zombies, workspace.Terrain }
	for _, pl in game.Players:GetPlayers() do table.insert(chars, pl.Character) end
	op.FilterDescendantsInstances = chars
	local down = RaycastParams.new()
	down.CollisionGroup = "ZombieSight"
	local level = workspace.Map.Level1
	local starts, grid = {}, {}
	for _, w in level.Windows:GetChildren() do
		local i = w:FindFirstChild("Inside")
		if i then table.insert(starts, i.Position) end
	end
	for x = GRID.x0, GRID.x1, GRID.step do
		for z = GRID.z0, GRID.z1, GRID.step do
			local h = workspace:Raycast(Vector3.new(x, 30, z), Vector3.new(0, -40, 0), down)
			if h and math.abs(h.Position.Y) < 1.5 then table.insert(grid, h.Position + Vector3.new(0, 2, 0)) end
		end
	end
	local rng = Random.new(11)
	local goals = { level.PlayerSpawn.Position }
	for _ = 1, 8 do table.insert(goals, grid[rng:NextInteger(1, #grid)]) end
	local prs = {}
	for _, s in starts do for _, g in goals do table.insert(prs, { s, g }) end end
	for _ = 1, 300 do table.insert(prs, { grid[rng:NextInteger(1, #grid)], grid[rng:NextInteger(1, #grid)] }) end
	local hitBy, where, ok = {}, {}, 0
	for k, pr in prs do
		if pcall(path.ComputeAsync, path, pr[1], pr[2]) and path.Status == Enum.PathStatus.Success then
			ok += 1
			for _, w in path:GetWaypoints() do
				probe.CFrame = CFrame.new(w.Position + Vector3.new(0, 1.6, 0))
				for _, h in workspace:GetPartsInPart(probe, op) do
					local m = h:FindFirstAncestorWhichIsA("Model")
					local key = (m and m ~= level) and m.Name or h.Name
					hitBy[key] = (hitBy[key] or 0) + 1
					where[key] = where[key] or ("(%.0f,%.0f,%.0f)"):format(w.Position.X, w.Position.Y, w.Position.Z)
				end
			end
		end
		if k % 25 == 0 then task.wait() end
	end
	probe:Destroy()
	local list = {}
	for k, n in hitBy do table.insert(list, { k, n }) end
	table.sort(list, function(a, b) return a[2] > b[2] end)
	table.insert(_G.scanOut, ("paths %d found %d"):format(#prs, ok))
	for _, e in list do table.insert(_G.scanOut, ("%s %d first %s"):format(e[1], e[2], where[e[1]])) end
	_G.scanDone = true
end)
return "nav scan started"
