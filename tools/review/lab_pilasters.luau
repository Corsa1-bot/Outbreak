-- Map 3 (The Lab) pilaster gate, Edit mode, read-only (map3 fix 3, user: "a pillar here ... it's just floating" - a
-- pilaster over a window, ending at the window head, its top half in mid-air). Every pilaster column (the LabDress
-- Pilaster models + any PilasterStub, grouped by their (x, z)) must stand on a floor / stair / landing (a ray down from its
-- lowest piece meets something solid within GAP) and run unbroken (no gap over GAP between two pieces of the column).
-- Prints "PILASTER <why> (x, y, z) gap" and "LAB_PILASTERS CLEAN|FAIL n (columns)".
local GAP = 1.5
local S = workspace.Map.Level1.Structure
local cols, order = {}, {}
local function add(inst: Instance, cf: CFrame, size: Vector3)
	local key = ("%d,%d"):format(math.round(cf.X * 2), math.round(cf.Z * 2))
	if not cols[key] then
		cols[key] = {}
		table.insert(order, key)
	end
	table.insert(cols[key], { inst = inst, y0 = cf.Y - size.Y / 2, y1 = cf.Y + size.Y / 2, x = cf.X, z = cf.Z })
end
for _, d in S:GetDescendants() do
	if d:IsA("Model") and d.Name == "Pilaster" then
		local cf, size = d:GetBoundingBox()
		add(d, cf, size)
	elseif d:IsA("BasePart") and d.Name == "PilasterStub" then
		add(d, d.CFrame, d.Size)
	end
end
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
rp.RespectCanCollide = true -- (floors, treads, landings collide; the NavRamp ramps and render-only kit do not)
local fails, out = 0, {}
for i, key in order do
	local list = cols[key]
	table.sort(list, function(a, b)
		return a.y0 < b.y0
	end)
	local why, gap = nil, 0
	for k = 2, #list do
		if list[k].y0 - list[k - 1].y1 > GAP then
			why, gap = "broken", list[k].y0 - list[k - 1].y1
			break
		end
	end
	if not why then
		local low = list[1]
		local ex = {}
		for _, p in list do
			table.insert(ex, p.inst)
		end
		rp.FilterDescendantsInstances = ex
		local r = workspace:Raycast(Vector3.new(low.x, low.y0 + 0.3, low.z), Vector3.new(0, -60, 0), rp)
		gap = if r then low.y0 - r.Position.Y else math.huge
		if gap > GAP then
			why = if r then "floating" else "no-floor"
		end
	end
	if why then
		fails += 1
		table.insert(out, ("PILASTER %s (%.1f, %.1f, %.1f) gap %.1f"):format(why, list[1].x, list[1].y0, list[1].z, math.min(gap, 999)))
	end
	if i % 200 == 0 then
		task.wait()
	end
end
table.insert(out, ("LAB_PILASTERS %s %d (%d columns)"):format(if fails == 0 then "CLEAN" else "FAIL", fails, #order))
return table.concat(out, "\n")
