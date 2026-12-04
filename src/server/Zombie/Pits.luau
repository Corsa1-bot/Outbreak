-- Sunken floors zombies must not drop into by accident (Last Stop's drained pool, maps/LastStop/ls_map.py POOL). Zombies
-- can't jump (Modules/Zombies.UNUSED_STATES, AgentCanJump = false), so the only way out is the shallow-end steps.
--   Pits.crosses(a, b, stand)  a straight walk a -> b (root heights) drops into a pit or climbs out of one: use a path
--   Pits.at(pos, stand)        the pit whose floor these feet stand on, or nil
--   Pits.setup()               a costly PathfindingModifier volume over each pit: paths go round the rim, not through
-- (user 2026-12-03, after #511 opened the pool: zombies fell in and stayed there)
local Pits = {}

Pits.LABEL = "ZombiePit"
Pits.COST = 12 -- path cost per stud inside a pit (1 = open floor): a walk round the rim is always cheaper

local MARGIN = 0.6 -- a body this far over the edge already slips in

-- x0 x1 z0 z1 = the hole, top = the deck's floor height. exit = the foot of the steps -> the deck just past them;
-- rim = where a zombie that never found the steps is put back (the deck behind the steps, clear of props).
local LIST = {
	{
		name = "Pool", x0 = 96, x1 = 124, z0 = 2, z1 = 26, top = 0.1, deep = -8.5,
		exit = { from = Vector3.new(99, -3, 9.5), to = Vector3.new(99, 0.1, -1.2) },
		rim = { Vector3.new(97.5, 0.1, -1.6), Vector3.new(99, 0.1, -2.4), Vector3.new(100.5, 0.1, -1.6), Vector3.new(99, 0.1, -0.9) },
		needs = { "Map", "Level1", "Structure", "LastStop", "Pool" },
	},
}
local pits = {}

local function find(path: { string }): Instance?
	local at: Instance? = workspace
	for _, name in path do
		at = at and at:FindFirstChild(name)
	end
	return at
end

function Pits.setup()
	table.clear(pits)
	for _, p in LIST do
		local host = find(p.needs)
		if not host then
			continue
		end
		table.insert(pits, p)
		if host:FindFirstChild("ZombiePitCost") then
			continue
		end
		local v = Instance.new("Part")
		v.Name = "ZombiePitCost"
		v.Anchored, v.CanCollide, v.CanQuery, v.CanTouch, v.CastShadow = true, false, false, false, false
		v.Transparency = 1
		local h = p.top + 1 - p.deep
		v.Size = Vector3.new(p.x1 - p.x0, h, p.z1 - p.z0)
		v.CFrame = CFrame.new((p.x0 + p.x1) / 2, p.deep + h / 2, (p.z0 + p.z1) / 2)
		local modifier = Instance.new("PathfindingModifier")
		modifier.Label = Pits.LABEL
		modifier.Parent = v
		v.Parent = host
	end
end

local function over(p, x: number, z: number, m: number): boolean
	return x > p.x0 - m and x < p.x1 + m and z > p.z0 - m and z < p.z1 + m
end

function Pits.at(pos: Vector3, stand: number)
	for _, p in pits do
		if pos.Y - stand < p.top - 0.25 and over(p, pos.X, pos.Z, 0) then
			return p
		end
	end
	return nil
end

-- does the flat segment a -> b pass over the pit's footprint (grown by m)? (Liang-Barsky clip)
local function hits(p, a: Vector3, b: Vector3, m: number): boolean
	local t0, t1 = 0, 1
	local dx, dz = b.X - a.X, b.Z - a.Z
	for _, c in { { -dx, a.X - (p.x0 - m) }, { dx, (p.x1 + m) - a.X }, { -dz, a.Z - (p.z0 - m) }, { dz, (p.z1 + m) - a.Z } } do
		local q, r = c[1], c[2]
		if q == 0 then
			if r < 0 then
				return false
			end
		else
			local t = r / q
			if q < 0 then
				t0 = math.max(t0, t)
			else
				t1 = math.min(t1, t)
			end
			if t0 > t1 then
				return false
			end
		end
	end
	return true
end

function Pits.crosses(a: Vector3, b: Vector3, stand: number): boolean
	for _, p in pits do
		local ina = a.Y - stand < p.top - 0.25 and over(p, a.X, a.Z, 0)
		local inb = b.Y - stand < p.top - 0.25 and over(p, b.X, b.Z, 0)
		if not (ina and inb) and hits(p, a, b, MARGIN) then
			return true
		end
	end
	return false
end

return Pits
