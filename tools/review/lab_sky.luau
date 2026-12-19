-- Map 3 (The Lab) sky / void scan, Edit mode, read-only (CanQuery is forced ON for every visible part for the run and put
-- back: the kit walls are render-only and a ray would pass them). From a grid of standing points in every Zone_* box
-- (a floor under it within 30, a roof over it, not inside a solid) rays go out in 48 directions; a ray that hits nothing
-- within 900 studs sees the sky / the void (a point that sees the void in > 35% of them stands outside the map: skipped) (map3 published review: "sky visible beside the cafe stair", "a tall slot by
-- the server room door"). Prints "SKY <zone> (x, y, z) x<n> <dirs>" per standing point that sees it (n directions)
-- and "LAB_SKY CLEAN | FAIL n". A single-ray hairline seam (rays 0.25 beside it hit) is not counted. _G.LAB_SKY = { { zone, from, dir } }.
local level = workspace.Map.Level1
local forced = {}
for _, d in level:GetDescendants() do
	if d:IsA("BasePart") and not d.CanQuery and d.Transparency < 0.95 then
		forced[d] = true
		d.CanQuery = true
	end
end
local ok, res = pcall(function()
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { level }
	rp.RespectCanCollide = false
	local solid = OverlapParams.new()
	solid.FilterType = Enum.RaycastFilterType.Include
	solid.FilterDescendantsInstances = { level.Structure }
	local dirs = {}
	local N = 48
	for i = 0, N - 1 do -- a Fibonacci sphere
		local y = 1 - (i + 0.5) / N * 2
		local r = math.sqrt(1 - y * y)
		local th = i * math.pi * (3 - math.sqrt(5))
		table.insert(dirs, Vector3.new(math.cos(th) * r, y, math.sin(th) * r))
	end
	local leaks, seen, pts = {}, {}, 0
	local function isWall(h)
		return h and h.Instance.Transparency < 0.95
	end
	-- everything in the workspace but the level, so a ghost can be added to an Exclude list (re-casting from a ghost's hit
	-- point started inside the floor under it when the ghost sat on the floor, and the ray then passed the floor)
	local base = {}
	for _, c in workspace:GetChildren() do
		if c ~= workspace.Map and not c:IsA("Terrain") and not c:IsA("Camera") then
			table.insert(base, c)
		end
	end
	for _, c in workspace.Map:GetChildren() do
		if c ~= level then
			table.insert(base, c)
		end
	end
	local function cast(o, d, len)
		local hit = workspace:Raycast(o, d * len, rp)
		local guard = 0
		local ex
		while hit and hit.Instance.Transparency >= 0.95 and guard < 40 do -- (ghosts: hook parts, zone bounds, prop colliders)
			if not ex then
				ex = RaycastParams.new()
				ex.FilterType = Enum.RaycastFilterType.Exclude
				ex.RespectCanCollide = false
				ex.FilterDescendantsInstances = table.clone(base)
			end
			ex:AddToFilter(hit.Instance)
			hit = workspace:Raycast(o, d * len, ex)
			guard += 1
		end
		return hit
	end
	-- standing points: the cells the lab_drops flood reached from the spawns (run it first: _G.LAB_DROP_SEEN), every 6 studs,
	-- at 3 and 8 over the floor; without the flood, a grid over every Zone_* box
	local spots = {}
	if _G.LAB_DROP_SEEN then
		for k in _G.LAB_DROP_SEEN do
			local ix, iz, y4 = string.match(k, "(-?%d+),(-?%d+),(-?%d+)")
			ix, iz = tonumber(ix), tonumber(iz)
			if ix % 3 == 0 and iz % 3 == 0 then
				for _, h in { 3, 8 } do
					table.insert(spots, { "flood", Vector3.new(ix * 2, tonumber(y4) / 4 + h, iz * 2) })
				end
			end
		end
	else
		for _, z in level.Structure:GetChildren() do
			local b = z.Name:match("^Zone_") and z:FindFirstChild("Bounds")
			if b then
				local sz = b.Size
				for x = -sz.X / 2 + 2, sz.X / 2 - 2, 5 do
					for zz = -sz.Z / 2 + 2, sz.Z / 2 - 2, 5 do
						for y = -sz.Y / 2 + 3, sz.Y / 2 - 1, 7 do
							table.insert(spots, { z.Name:sub(6), (b.CFrame * CFrame.new(x, y, zz)).Position })
						end
					end
				end
			end
		end
	end
	local zoneBoxes = {}
	for _, z in level.Structure:GetChildren() do
		local b = z.Name:match("^Zone_") and z:FindFirstChild("Bounds")
		if b then
			table.insert(zoneBoxes, { z.Name:sub(6), b })
		end
	end
	local function zoneOf(p)
		local best, bv = "?", math.huge
		for _, zb in zoneBoxes do
			local q = zb[2].CFrame:PointToObjectSpace(p)
			local s2 = zb[2].Size / 2
			if math.abs(q.X) <= s2.X and math.abs(q.Y) <= s2.Y + 2 and math.abs(q.Z) <= s2.Z then
				local v = s2.X * s2.Y * s2.Z
				if v < bv then
					best, bv = zb[1], v
				end
			end
		end
		return best
	end
	for i, sp in spots do
		local p = sp[2]
		local name = if sp[1] == "flood" then zoneOf(p) else sp[1]
		local down = cast(p, Vector3.new(0, -1, 0), 30)
		if not isWall(down) or (p.Y - down.Position.Y) > 12 then
			continue -- (not a standing point: no floor near under it)
		end
		local inside = false
		for _, q in workspace:GetPartBoundsInBox(CFrame.new(p), Vector3.new(0.6, 0.6, 0.6), solid) do
			if q.Transparency < 0.95 then
				inside = true
				break
			end
		end
		if inside then
			continue
		end
		local miss = {}
		for _, d in dirs do
			if not cast(p, d, 900) then
				-- a hairline seam between two touching boxes lets one exact ray by (renders shut): the leak counts only if
				-- rays 0.25 to either side of it, both ways across, escape too (a real slot / gap does; a seam doesn't)
				local a = d:Cross(if math.abs(d.Y) < 0.9 then Vector3.yAxis else Vector3.xAxis).Unit
				local b = d:Cross(a).Unit
				local open = 0
				for _, o in { a, -a, b, -b } do
					if not cast(p + o * 0.25, d, 900) then
						open += 1
					end
				end
				if open >= 2 then
					table.insert(miss, d)
				end
			end
		end
		if sp[1] ~= "flood" and #miss > N * 0.35 then
			continue -- (outside the map: on a roof / in the void round it, not a room)
		end
		pts += 1
		for _, d in miss do
			local key = ("%s:%d:%d:%d"):format(name, math.floor(p.X / 12), math.floor(p.Z / 12), math.floor((d.X + 1) * 2) * 9 + math.floor((d.Y + 1) * 2) * 3 + math.floor((d.Z + 1) * 2))
			if not seen[key] then
				seen[key] = true
				table.insert(leaks, { name, p, d })
			end
		end
		if i % 300 == 0 then
			task.wait()
		end
	end
	_G.LAB_SKY = leaks
	local out, byPt, order = {}, {}, {}
	for _, l in leaks do
		local k = ("%s (%.0f, %.0f, %.0f)"):format(l[1], l[2].X, l[2].Y, l[2].Z)
		if not byPt[k] then
			byPt[k] = {}
			table.insert(order, k)
		end
		table.insert(byPt[k], ("(%.1f %.1f %.1f)"):format(l[3].X, l[3].Y, l[3].Z))
	end
	for i, k in order do
		if i > 70 then
			table.insert(out, ("... %d more points"):format(#order - 70))
			break
		end
		table.insert(out, ("SKY %s x%d %s"):format(k, #byPt[k], table.concat(byPt[k], " ", 1, math.min(3, #byPt[k]))))
	end
	table.insert(out, ("points %d"):format(pts))
	table.insert(out, if #leaks == 0 then "LAB_SKY CLEAN" else ("LAB_SKY FAIL %d"):format(#leaks))
	return table.concat(out, "\n")
end)
for d in forced do
	d.CanQuery = false
end
return if ok then res else "LAB_SKY ERROR " .. tostring(res)
