-- How far a walker's claws reach (Zombie/Brain: who it goes for, when it swings, whether the swing lands).
-- (user 2026-12-14, Blackwell: "glitch spots where players cant get hit": a player behind the Warden's office desk, a
-- zombie across it never swung; "when standing on things the zombies take a long time to land a hit if at all")
-- Open floor: the flat distance root to root, reach = Config.AttackRange (4), as before. Over furniture: when something
-- LOW lies between them (a line at knee height meets a map part) and nothing CHEST-high does (a line from its head to
-- your chest meets no wall, bars, locker or closed door), the claws reach OVER studs further: across a desk, up onto a
-- crate / counter / bed you stand on (at most UP higher). Rays never see Blackwell's CanQuery-false props, so both lines
-- are tested against the boxes of every colliding map part (any CanQuery, invisible colliders included), from an
-- 8-stud grid built once and again after the map changes (doors opening, debris cleared).
local PhysicsService = game:GetService("PhysicsService")

local Reach = {}

Reach.OVER = 2.2 -- extra flat reach over something low: a desk is ~2.5-3.5 deep, a body radius ~1 each side
Reach.UP = 6.5 -- your root at most this far over theirs (a car roof ~5; a walkway ~9.5 stays out of reach)
Reach.DOWN = 3.5 -- and at most this far under it
local KNEE = 1.2 -- the low line, over the zombie's floor
local HEAD = 4.4 -- the high line starts here over its floor (its shoulders / head) and ends at your shoulders
local SHOULDER = 1.5 -- over your root: a claw over a 3.6 counter lands on the shoulders, not through the counter
local CELL = 8
local BIG = 256 -- parts wider than this (a whole-map ground slab) sit in one list tested every time

local grid: { [string]: { BasePart } }? = nil
local big: { BasePart } = {}
local dirtyAt = 0
local builtAt = -1

local function key(cx: number, cz: number): string
	return cx .. ":" .. cz
end

local THROUGH = { PlayerWall = true, PassAll = true, ZombiePass = true } -- groups a zombie's body (so its claws) passes

local function solid(p: Instance, windows: Instance?): boolean
	-- what a body meets: colliding map parts, not the player-only walls / caps, the props zombies slip through, nor a
	-- window's barricade block (a zombie tearing the planks claws whoever stands at the window, as always)
	return p:IsA("BasePart") and p.CanCollide and not THROUGH[p.CollisionGroup] and not p:IsA("Terrain")
		and not (windows and p:IsDescendantOf(windows))
end

local function build()
	local map = workspace:FindFirstChild("Map")
	local g = {}
	big = {}
	if map then
		local level = map:FindFirstChild("Level1")
		local windows = level and level:FindFirstChild("Windows")
		for _, p in map:GetDescendants() do
			if solid(p, windows) then
				local cf, h = p.CFrame, p.Size / 2
				local ex = math.abs(cf.XVector.X) * h.X + math.abs(cf.YVector.X) * h.Y + math.abs(cf.ZVector.X) * h.Z
				local ez = math.abs(cf.XVector.Z) * h.X + math.abs(cf.YVector.Z) * h.Y + math.abs(cf.ZVector.Z) * h.Z
				if ex > BIG or ez > BIG then
					table.insert(big, p)
				else
					for cx = math.floor((cf.X - ex) / CELL), math.floor((cf.X + ex) / CELL) do
						for cz = math.floor((cf.Z - ez) / CELL), math.floor((cf.Z + ez) / CELL) do
							local k = key(cx, cz)
							g[k] = g[k] or {}
							table.insert(g[k], p)
						end
					end
				end
			end
		end
		if not Reach.watching then
			Reach.watching = true
			local function dirty()
				dirtyAt = os.clock()
			end
			map.DescendantAdded:Connect(dirty)
			map.DescendantRemoving:Connect(dirty)
		end
	end
	grid = g
	builtAt = os.clock()
end

-- does the segment a -> b pass through part p's box (shrunk by `pad`)? (slab test in the part's frame)
local function crosses(p: BasePart, a: Vector3, b: Vector3, pad: number): boolean
	local la, lb = p.CFrame:PointToObjectSpace(a), p.CFrame:PointToObjectSpace(b)
	local h = p.Size / 2 - Vector3.one * pad
	if h.X <= 0 or h.Y <= 0 or h.Z <= 0 then
		return false
	end
	local d = lb - la
	local t0, t1 = 0, 1
	for _, axis in { "X", "Y", "Z" } do
		local s, e, half = (la :: any)[axis], (d :: any)[axis], (h :: any)[axis]
		if math.abs(e) < 1e-6 then
			if s < -half or s > half then
				return false
			end
		else
			local u, v = (-half - s) / e, (half - s) / e
			if u > v then
				u, v = v, u
			end
			t0, t1 = math.max(t0, u), math.min(t1, v)
			if t0 > t1 then
				return false
			end
		end
	end
	return true
end

-- A mesh's box is not its shape: Last Stop's floor is ONE mesh 201 x 10 x 78 with everybody inside its box, so every
-- zombie there read "a wall between" (+8 studs) and only hit from inside you (user 2026-12-16 "zombies really dont
-- attack"). Meshes a ray can see are asked for real, after the cheap box test.
local one = RaycastParams.new()
one.FilterType = Enum.RaycastFilterType.Include
one.RespectCanCollide = true
local function meets(p: BasePart, a: Vector3, b: Vector3): boolean
	if not crosses(p, a, b, 0.05) then
		return false
	elseif p:IsA("Part") or not p.CanQuery then
		return true
	end
	one.CollisionGroup = p.CollisionGroup
	if not PhysicsService:CollisionGroupsAreCollidable(p.CollisionGroup, p.CollisionGroup) then
		return true
	end
	one.FilterDescendantsInstances = { p }
	return workspace:Raycast(a, b - a, one) ~= nil
end

-- any colliding map part across the segment a -> b (not counting `ignore`'s parts)? `overFills`: the zombie-only
-- fillers (Zombie/RowFill, knee-high between pew rows) don't count: the claws go over them
function Reach.blocked(a: Vector3, b: Vector3, ignore: Instance?, overFills: boolean?): boolean
	-- a door that opened or debris that went: rebuild (at most every 2 s, never mid-frame for every zombie)
	if not grid or dirtyAt > builtAt and os.clock() - builtAt > 2 then
		build()
	end
	local seen = {}
	local function test(p: BasePart): boolean
		if seen[p] then
			return false
		end
		seen[p] = true
		return p.Parent ~= nil and p.CanCollide and not (ignore and p:IsDescendantOf(ignore))
			and not (overFills and p.CollisionGroup == "ZombieOnly") and meets(p, a, b)
	end
	for cx = math.floor(math.min(a.X, b.X) / CELL), math.floor(math.max(a.X, b.X) / CELL) do
		for cz = math.floor(math.min(a.Z, b.Z) / CELL), math.floor(math.max(a.Z, b.Z) / CELL) do
			for _, p in (grid :: any)[key(cx, cz)] or {} do
				if test(p) then
					return true
				end
			end
		end
	end
	for _, p in big do
		if test(p) then
			return true
		end
	end
	return false
end

-- The claw distance from a zombie root at `from` (standing `stand` over its floor) to a survivor's root `to`, and
-- whether it reaches over furniture (the OVER studs are already taken off). Out of reach up or down = far (the height
-- gap counts double, so a player a floor up is never "nearest" over one on this floor).
function Reach.dist(from: Vector3, to: Vector3, stand: number, reach: number): (number, boolean)
	local d = Vector2.new(to.X - from.X, to.Z - from.Z).Magnitude
	local dy = to.Y - from.Y
	if dy > Reach.UP or dy < -Reach.DOWN then
		return d + (math.abs(dy) - 3) * 2, false
	end
	if d <= reach + Reach.OVER and d > 0.5 then
		local feet = from.Y - math.max(stand, 1)
		local knee = feet + KNEE
		local dir = Vector3.new(to.X - from.X, 0, to.Z - from.Z).Unit
		-- low: from just in front of it to just short of you (their own bodies are not map parts anyway)
		local low = Reach.blocked(Vector3.new(from.X, knee, from.Z) + dir * 0.6, Vector3.new(to.X, knee, to.Z) - dir * 0.4)
		if low or dy > 3 then
			-- high: head to chest, nothing in the way (a wall, the cell bars, a locker, a closed door)
			if not Reach.blocked(Vector3.new(from.X, feet + HEAD, from.Z), to + Vector3.new(0, SHOULDER, 0), nil, true) then
				return math.max(0, d - Reach.OVER), true
			end
			-- both lines blocked: a wall, bars or a closed door between them, never a hit through it (it paths round)
			return d + 8 + (dy > 3 and (dy - 3) * 2 or 0), false
		end
	end
	if dy > 3 then
		return d + (dy - 3) * 2, false
	end
	return d, false
end

return Reach
