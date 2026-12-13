-- How far a zombie really walks from a spawn point to a spot (maps/Blackwell/PATHING.md). The spawn picker weighted spawns
-- by straight-line distance, so on Blackwell (floors, long corridors) a morgue spawn 80 studs under the stair hall counted as
-- "close" and its zombies walked 150+, and leash relocations were the most common stall (measured 2026-12-13: 1-9 a run).
-- Path lengths are cached per spawn point and per 16-stud cell of the target (one shared table for every zombie, like a
-- coarse flow field), computed in the background one at a time, and dropped every round (doors bought change the navmesh). Until a pair is measured the straight line x 1.4 stands in.
local PathfindingService = game:GetService("PathfindingService")
local Pits = require(script.Parent.Pits)
local Entry = require(script.Parent.Entry)

local Travel = {}

local CELL, LEVEL = 16, 8
local GUESS = 1.4 -- straight line -> walk, until measured
local WINDOW_EXTRA = 20 -- the walk up to a window, its planks and the climb, in studs of walking
local UNREACHABLE = 1e5

local cache = {} -- [spawn point] = { [cell key] = studs }
local queue, queued = {}, {}
local epoch = 0 -- bumped by clear(): a measurement started before it is thrown away
local path = PathfindingService:CreatePath({
	AgentRadius = 1.8, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 8,
	Costs = { [Pits.LABEL] = Pits.COST, BWAvoid = 20 },
})

local function key(pos: Vector3): string
	return string.format("%d,%d,%d", pos.X // CELL, pos.Y // LEVEL, pos.Z // CELL)
end

-- where this spawn's zombies start walking (the window's inside, an entry's exit, else the point's floor)
local function origin(point: BasePart): (Vector3, number)
	local win = point:GetAttribute("Window")
	if win then
		local m = workspace.Map.Level1.Windows:FindFirstChild(win)
		local inside = m and m:FindFirstChild("Inside")
		if inside then
			return inside.Position, WINDOW_EXTRA
		end
	end
	if Entry.of(point) then
		return Entry.exit(point) + Vector3.new(0, 3, 0), 0
	end
	return point.Position, 0
end

local function measure(point: BasePart, to: Vector3): number
	local from, extra = origin(point)
	local ok = pcall(path.ComputeAsync, path, from, to)
	if not ok or path.Status ~= Enum.PathStatus.Success then
		return UNREACHABLE
	end
	local way = path:GetWaypoints()
	local len, last = extra, from
	for _, w in way do
		len += (w.Position - last).Magnitude
		last = w.Position
	end
	return len
end

-- studs from point to pos along the navmesh (an estimate until it is measured)
function Travel.dist(point: BasePart, pos: Vector3): number
	local k = key(pos)
	local per = cache[point]
	local d = per and per[k]
	if d then
		return d
	end
	local id = point
	queued[id] = queued[id] or {}
	if not queued[id][k] then
		queued[id][k] = true
		table.insert(queue, { point, pos, k, epoch })
	end
	local from, extra = origin(point)
	return (from - pos).Magnitude * GUESS + extra
end

function Travel.clear()
	epoch += 1
	table.clear(cache)
	table.clear(queued)
	table.clear(queue)
end

function Travel.start()
	-- (Zombies clears the cache at every round start: a door bought mid-round only makes a known path a bit long until then)
	task.spawn(function()
		while true do
			local job = table.remove(queue, 1)
			if job then
				local point, pos, k = job[1], job[2], job[3]
				if point.Parent and job[4] == epoch then
					local d = measure(point, pos)
					if job[4] == epoch then
						cache[point] = cache[point] or {}
						cache[point][k] = d
					end
				end
				task.wait(0.03)
			else
				task.wait(0.25)
			end
		end
	end)
end

return Travel
