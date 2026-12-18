-- Map 3 open-drop gate (map3 haiku fix pass, 2026-12-18; a playtest agent fell to its death off ring 0 at (40,-46,415)).
-- Run in Edit: loadstring(HttpGet(".../tools/review/lab_drops.luau"))(). On a 2-stud grid, every walkable surface
-- (CanCollide only, 5 headroom) a player can REACH from the ground spawns (flood: a step up <= UP, down <= DROP, nothing
-- across the step at knee / chest height); any reachable surface with a step that falls > DROP (or onto nothing) with
-- nothing across it = an OPEN DROP. Prints the clusters per area + height; returns "LAB_DROPS CLEAN" or the count.
-- Doors are bought: a closed door's Seal is a collider, so the flood runs as if every door is open (Seals ignored).
local DROP, UP, STEP, GRID = 6, 3.2, 2, 2
local Build = game:GetService("ServerScriptService").Server.Build
local Layout = require(Build.LabLayout:Clone())
local level = workspace.Map.Level1

local ignore = {}
for _, d in level:GetDescendants() do
	if d:IsA("BasePart") and (d.Name == "Seal" or d.Name:match("^Buy_")) then
		table.insert(ignore, d)
	end
end
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Exclude
rp.FilterDescendantsInstances = ignore
rp.RespectCanCollide = true
local op = OverlapParams.new()
op.FilterType = Enum.RaycastFilterType.Exclude
op.FilterDescendantsInstances = ignore
op.RespectCanCollide = true
local function solidAt(p: Vector3): boolean -- (a point inside a wall: a ray that starts in a part never hits it)
	for _, q in workspace:GetPartBoundsInBox(CFrame.new(p), Vector3.new(0.3, 0.3, 0.3), op) do
		if q:IsDescendantOf(level) then
			return true
		end
	end
	return false
end
local function ray(o: Vector3, d: Vector3): RaycastResult?
	local r = workspace:Raycast(o, d, rp)
	return if r and r.Instance:IsDescendantOf(level) then r else nil
end

local function areaOf(p: Vector3): string
	local best, bv = "?", math.huge
	for _, z in Layout.Zones do
		local c, s = z.c, z.s
		local q = CFrame.Angles(0, math.rad(z.yaw or 0), 0):PointToObjectSpace(Vector3.new(p.X - c[1], 0, p.Z - c[3]))
		if math.abs(q.X) <= s[1] / 2 and math.abs(q.Z) <= s[3] / 2 and p.Y >= c[2] - 1.5 and p.Y <= c[2] + s[2] then
			local v = s[1] * s[2] * s[3]
			if v < bv then
				best, bv = z.name, v
			end
		end
	end
	return best
end

-- the walkable floors in a column, top down (cached)
local cols: { [string]: { number } } = {}
local function floors(ix: number, iz: number): { number }
	local k = ix .. "," .. iz
	if cols[k] then
		return cols[k]
	end
	local x, z = ix * GRID, iz * GRID
	local out, y = {}, 80
	for _ = 1, 14 do
		local r = ray(Vector3.new(x, y, z), Vector3.new(0, -200, 0))
		if not r then
			break
		end
		local p = r.Position
		local thin = math.min(r.Instance.Size.X, r.Instance.Size.Z) < 0.6 -- (a rail's top / a post: nobody stands there)
		if r.Normal.Y > 0.7 and not thin and not ray(p + Vector3.new(0, 0.1, 0), Vector3.new(0, 5, 0)) and not solidAt(p + Vector3.new(0, 0.3, 0)) and not solidAt(p + Vector3.new(0, 1.2, 0)) then
			table.insert(out, p.Y)
		end
		y = p.Y - 0.05
	end
	cols[k] = out
	return out
end
local function open(p: Vector3, d: Vector3): boolean -- nothing across a step of 2 from p along d
	-- (knee, chest and head: a body is 5 tall; under a flight's treads 3 over the deck nobody passes)
	return not ray(p + Vector3.new(0, 1.2, 0), d * (STEP + 0.6)) and not ray(p + Vector3.new(0, 3, 0), d * (STEP + 0.6))
		and not ray(p + Vector3.new(0, 4.6, 0), d * (STEP + 0.6))
		and not solidAt(p + d * STEP + Vector3.new(0, 1.2, 0)) and not solidAt(p + d * STEP + Vector3.new(0, 3, 0))
		and not solidAt(p + d * STEP + Vector3.new(0, 4.6, 0))
end

local DIRS = {}
for k = 0, 7 do
	local t = k * math.pi / 4
	table.insert(DIRS, { math.round(math.cos(t)), math.round(math.sin(t)) })
end
-- flood from the ground spawns
local seen: { [string]: boolean } = {}
local queue = {}
local function push(ix: number, iz: number, y: number)
	local k = ("%d,%d,%d"):format(ix, iz, math.floor(y * 4 + 0.5))
	if not seen[k] then
		seen[k] = true
		table.insert(queue, { ix, iz, y })
	end
end
for _, s in Layout.Spawns do
	local ix, iz = math.round(s.pos[1] / GRID), math.round(s.pos[3] / GRID)
	for _, y in floors(ix, iz) do
		if math.abs(y - s.pos[2]) < 2 then
			push(ix, iz, y)
		end
	end
end
local hits, n, head = {}, 0, 1
while head <= #queue do
	local ix, iz, y = queue[head][1], queue[head][2], queue[head][3]
	head += 1
	local p = Vector3.new(ix * GRID, y, iz * GRID)
	for _, d in DIRS do
		local dv = Vector3.new(d[1], 0, d[2]).Unit
		if open(p, dv) then
			local best = nil
			for _, ny in floors(ix + d[1], iz + d[2]) do
				if ny - y <= UP and y - ny <= DROP and (best == nil or ny > best) then
					best = ny
				end
			end
			if best then
				push(ix + d[1], iz + d[2], best)
			else
				local below = ray(p + dv * STEP + Vector3.new(0, 1, 0), Vector3.new(0, -200, 0))
				local fall = below and (y - below.Position.Y) or 999
				if fall > DROP then
					local key = ("%d,%d,%d"):format(math.floor(p.X / 4), math.floor(y), math.floor(p.Z / 4))
					if not hits[key] then
						hits[key] = { p = p, drop = fall, area = areaOf(p) }
						n += 1
					end
				end
			end
		end
	end
	if head % 3000 == 0 then
		task.wait()
	end
end
_G.LAB_DROP_HITS = hits -- (for a closer look in the same Studio)
_G.LAB_DROP_SEEN = seen -- (reach with / without the guards: a guard across a way through shows as lost cells)
local by = {}
for _, h in hits do
	local k = ("%s @%d"):format(h.area, math.floor(h.p.Y / 4 + 0.5) * 4)
	by[k] = by[k] or { n = 0, s = {} }
	by[k].n += 1
	if #by[k].s < 6 then
		table.insert(by[k].s, ("(%.0f,%.1f,%.0f)%s"):format(h.p.X, h.p.Y, h.p.Z, if h.drop >= 999 then "~" else ("%.0f"):format(h.drop)))
	end
end
local keys = {}
for k in by do
	table.insert(keys, k)
end
table.sort(keys, function(a, b)
	return by[a].n > by[b].n
end)
local lines = {}
for _, k in keys do
	table.insert(lines, ("DROP %s: %d  %s"):format(k, by[k].n, table.concat(by[k].s, " ")))
end
print(table.concat(lines, "\n"))
return (if n == 0 then "LAB_DROPS CLEAN" else ("LAB_DROPS %d cells"):format(n)) .. (" (%d reachable points)"):format(#queue) .. "\n" .. table.concat(lines, "\n")
