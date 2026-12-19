-- Smooth walking for zombies and the boss. The brain sets a goal (go / stop / face); every frame this steers the
-- Humanoid with Humanoid:Move along a path, aiming at the furthest point of it that is in plain sight, so nobody
-- overshoots a waypoint and turns back. A new path replaces the old one only once it is ready.
local PathfindingService = game:GetService("PathfindingService")
local RunService = game:GetService("RunService")
local Pits = require(script.Parent.Pits)

local THINK = 0.15 -- how often a zombie re-checks what it can see
local PLAN_NEAR, PLAN_FAR = 0.6, 1.6 -- seconds between plans (goal within 30 studs / further)
local RETRY = 1 -- after no path was found
local ALT_KEEP = 3 -- after a path that only gets close
local GOAL_MOVED = 5 -- a plan this far off its goal is redone early (not faster than 0.35 s)
local LOOK_AHEAD = 24 -- studs of path looked along for a straight line
local TURN = 9 -- how fast the walking direction follows the wanted one
local MAX_PLANS = 3 -- path computations started per frame, all zombies together
local SPACE, PUSH = 3, 0.55 -- keep this far from each other; how hard
local STEP_OVER = 1 -- lower than this is stepped over, not an obstacle
local MAX_RISE = 0.9 -- steepest leg (rise per stud of run) walked straight: stairs are ~0.7
local NARROW = 1.2 -- the fallback path agent: the motel stairs (4.5 wide between rails) have no path for the 1.8 one
local HOLD_UP = 3 -- goal this far above with no path yet: wait for one instead of walking under it
local CLAW_UP = 6.5 -- ...unless no path exists and it's at most this high (a car roof): walk up to it and claw
local JUMPED = 4 -- the root moved this far in one frame (a leap, a hop, a relocate): the old path is behind it

local Mover = {}
local active = {}
local plansThisFrame = 0
-- Studio numbers (tools/review/entry_bench.luau, skill dawn-studio-test "Zombie pathing"): running totals, published as
-- the workspace attr MoverStats once a second while workspace DevAI is on. planMs is wall time round findPath (it
-- yields in ComputeAsync, so it is an upper bound on its cost); stepMs is the per-frame steering loop (all movers).
local stats = { plans = 0, computes = 0, planMs = 0, noPath = 0, stepMs = 0, frames = 0, unsticks = 0 }
Mover.stats = stats

local params = RaycastParams.new()
params.CollisionGroup = "ZombieSight" -- the world + the props zombies may brush through (Modules/ZombiePass): sight still sees them
params.RespectCanCollide = true

local function flatten(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- Room for a body to walk straight from a to b (both at standing height `stand` above the floor)?
-- Every floor under the line a -> b (root heights) lies on the straight slope between their floors: one stair or ramp,
-- not a drop, a ledge, the floor under a walkway or the flight beside this one (a ray from inside a balustrade misses
-- it: the sweep in clear catches those).
local function onSlope(a: Vector3, b: Vector3, stand: number): boolean
	local fa, fb = a.Y - stand, b.Y - stand
	local n = math.clamp(math.ceil(flatten(b - a).Magnitude / 1.5), 2, 10)
	for k = 1, n - 1 do
		local s = k / n
		local p = a:Lerp(b, s)
		local want = fa + (fb - fa) * s
		local hit = workspace:Raycast(Vector3.new(p.X, want + 2.5, p.Z), Vector3.new(0, -5, 0), params)
		if not hit or math.abs(hit.Position.Y - want) > 1.4 then
			return false
		end
	end
	return true
end

local function clear(a: Vector3, b: Vector3, stand: number, radius: number): boolean
	local d = flatten(b - a)
	local rise = math.abs(b.Y - a.Y)
	-- (motel stairs 2026-12-11) a height gap used to fail outright, so zombies never cut a corner or passed a waypoint on
	-- a stair; now a straight flight counts, while another floor (a player on the walkway overhead) still needs a path
	if rise > 2.5 and (rise > d.Magnitude * MAX_RISE + 1 or not onSlope(a, b, stand)) then
		return false
	end
	if Pits.crosses(a, b, stand) then
		return false -- straight over the drained pool's edge (no way back up but the steps): the path goes round
	end
	if d.Magnitude < 0.2 then
		return true
	end
	local tall = math.max(stand * 1.5 - STEP_OVER, 1)
	if rise > 2.5 then
		-- up or down a flight: the box rides the slope one step over the treads (a balustrade or wall still stops it)
		local dir = b - a
		local back = dir.Unit * radius
		local at = a - back + Vector3.new(0, STEP_OVER - stand + tall / 2, 0)
		return workspace:Blockcast(CFrame.lookAt(at, at + dir), Vector3.new(radius * 2, tall, 0.2), dir + back, params) == nil
	end
	-- the sweep starts one radius BEHIND the walker: a Blockcast ignores whatever its first box already overlaps, so one
	-- pressed against a wall corner saw straight through it and kept aiming into it (the boss wedged on the diner's
	-- corner post 5 times in a minute, 2026-12-03)
	local back = d.Unit * radius
	local at = a - back + Vector3.new(0, STEP_OVER - stand + tall / 2, 0)
	return workspace:Blockcast(CFrame.lookAt(at, at + d), Vector3.new(radius * 2, tall, 0.2), d + back, params) == nil
end
Mover.clear = clear

-- Paths onto a flight of stairs. The navmesh counts a flight's low side (its first treads, the stringer) as floor, so
-- a path climbs onto the flight from beside it and a body on that line walks into the stringer, then keeps re-pathing
-- through it from where it stands (Last Stop motel, measured 2026-12-11: zombies pinned beside the stair's foot for
-- the rest of the round). Line the walker up first: the corner the path cut becomes the flight's foot on its centre
-- line plus a run-up APPROACH studs straight out from it, with one more point round the foot's corner when the run-up
-- can't be walked to straight. Both ways (a flight's foot going up, its top going down) and on a landing between two.
local APPROACH = 2.5
local LIFT = Vector3.new(0, 2, 0) -- a waypoint (~1 over its floor) to root height for clear(..., 3, NARROW)
local function floorBelow(p: Vector3, above: number): number?
	local hit = workspace:Raycast(p + Vector3.new(0, above, 0), Vector3.new(0, -(above + 3), 0), params)
	return hit and hit.Position.Y
end
local function sloped(a: Vector3, b: Vector3): boolean
	local rise = math.abs(b.Y - a.Y)
	return rise >= 1.5 and rise <= flatten(b - a).Magnitude * 1.1 + 0.5
end
local function walkable(a: Vector3, b: Vector3): boolean
	return clear(a + LIFT, b + LIFT, 3, 1)
end
local function point(p: Vector3)
	return PathWaypoint.new(p, Enum.PathWaypointAction.Walk)
end
-- the middle of a flight at p (floor f) across `side`: between its rails / stringers, or clear of the one there is
local function centred(p: Vector3, f: number, side: Vector3): Vector3
	local at = Vector3.new(p.X, f + 0.4, p.Z) -- a stringer stands only ~0.7 over its treads
	local r = workspace:Raycast(at, side * 4, params)
	local l = workspace:Raycast(at, -side * 4, params)
	local dr, dl = r and r.Distance, l and l.Distance
	if dr and dl then
		return p + side * (dr - dl) / 2
	elseif dr and dr < 1.8 then
		return p - side * (1.8 - dr)
	elseif dl and dl < 1.8 then
		return p + side * (1.8 - dl)
	end
	return p
end
local function alignFlights(way)
	local k = 1
	while k < #way do
		local a, b = way[k].Position, way[k + 1].Position
		-- the walker's own start counts as the point before when the path climbs from right where it stands
		local prev = k == 1 and a or way[k - 1].Position
		local ground = sloped(a, b) and (k == 1 or not sloped(prev, a)) and floorBelow(prev, 2)
		if ground then
			-- the flight's line: from b along the legs that keep climbing (or dropping) the same way
			local sign = b.Y > a.Y and 1 or -1
			local top = b
			for j = k + 1, math.min(#way - 1, k + 8) do
				local p, q = way[j].Position, way[j + 1].Position
				local run, rise = flatten(q - p).Magnitude, (q.Y - p.Y) * sign
				if rise >= 0.35 * run and rise > 0.2 then
					top = q
				elseif run >= 1.5 or rise < -0.2 then
					break
				end
			end
			local axis = flatten(top - b)
			local side = axis.Magnitude >= 2.5 and Vector3.new(-axis.Z, 0, axis.X).Unit
			local foot
			if side then
				axis = axis.Unit
				-- back down (or up) the line from b, a stud a step following the treads, to the walker's level
				local last = b.Y
				for step = 1, 16 do
					local q = flatten(b) - axis * step
					local f = floorBelow(Vector3.new(q.X, last, q.Z), 3)
					if not f then
						break
					end
					last = f
					if math.abs(f - ground) < 0.6 then
						-- (a path hugs one rail: the foot goes in the middle, measured a stud up the flight)
						local mid = centred(q + axis, floorBelow(q + axis + Vector3.new(0, f, 0), 3) or f, side)
						foot = Vector3.new(mid.X, f + 1, mid.Z) - axis
						break
					end
				end
			end
			-- already in line with the flight (a start mid-climb, a path straight up it): nothing to do
			if foot and k == 1 and math.abs((flatten(prev) - flatten(foot)):Dot(side)) < 1.5 then
				foot = nil
			end
			if foot then
				local list = { point(foot) }
				local run = foot - axis * APPROACH
				local rf = floorBelow(run, 2)
				if rf and math.abs(rf - ground) < 0.6 and walkable(Vector3.new(run.X, rf + 1, run.Z), foot) then
					run = Vector3.new(run.X, rf + 1, run.Z)
					table.insert(list, 1, point(run))
				else
					run = foot
				end
				-- coming from beside the flight: first out past its foot alongside it, then across to the run-up
				local lateral = (flatten(prev) - flatten(run)):Dot(side)
				if math.abs(lateral) > 1.5 and not walkable(prev, run) then
					local c = run + side * lateral
					local cf = floorBelow(c, 2)
					if cf and math.abs(cf - ground) < 0.6 and walkable(Vector3.new(c.X, cf + 1, c.Z), run) then
						table.insert(list, 1, point(Vector3.new(c.X, cf + 1, c.Z)))
					end
				end
				if k > 1 then
					table.remove(way, k) -- the corner the navmesh cut
					k -= 1
				end
				for j = #list, 1, -1 do
					table.insert(way, k + 1, list[j])
				end
				k += #list
			end
		end
		k += 1
	end
	return way
end
Mover.alignFlights = alignFlights -- (Studio: check a path's flight entries from execute_luau)

-- A way to `goal`, or to the nearest floor around it when it can't be reached (a player up on a counter).
-- Agents in order: m.wide (the boss: sized to him), the shared door-sized one, then the narrow one (stairs between rails).
-- Returns waypoints, alt (only leads next to the goal), narrow (only the narrow agent found it).
local function findPath(m, from: Vector3, goal: Vector3)
	local wide, path = m.wide, m.path
	if wide then
		local ok = pcall(wide.ComputeAsync, wide, from, goal)
		if ok and wide.Status == Enum.PathStatus.Success then
			return wide:GetWaypoints(), false, false
		end
	end
	local function run(agent, a: Vector3, b: Vector3)
		stats.computes += 1
		local ok = pcall(agent.ComputeAsync, agent, a, b)
		return ok and agent.Status == Enum.PathStatus.Success and agent:GetWaypoints() or nil
	end
	local function narrow()
		if not m.narrow then
			m.narrow = PathfindingService:CreatePath({
				AgentRadius = NARROW, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 4,
				Costs = { [Pits.LABEL] = Pits.COST },
			})
		end
		return m.narrow
	end
	-- (Last Stop motel, measured 2026-12-11: the 1.8 agent had NoPath up either stair, so the old fallback below sent
	-- the whole horde to the floor right under a player on the walkway.) The narrow agent finds the stairs, but on open
	-- ground it also threads gaps no body fits (it led through the drive-in's concession stand), so it only keeps the
	-- part from its first flight on: the way to that flight's foot is the shared agent's. Once only the narrow one found
	-- the way it goes first for a while, so a chase up there costs two paths a plan, not three.
	local narrowFirst = os.clock() < (m.narrowUntil or 0)
	local way = not narrowFirst and run(path, from, goal)
	if way then
		return way, false, false
	end
	way = run(narrow(), from, goal)
	if way then
		local e = nil
		for i = 1, #way - 1 do
			if sloped(way[i].Position, way[i + 1].Position) then
				e = i
				break
			end
		end
		local head = e and e > 2 and run(path, from, way[e].Position)
		if head then
			for i = e + 1, #way do
				table.insert(head, way[i])
			end
			return head, false, true
		end
		-- no flight on it while the narrow agent went first: the shared agent's own path, if it has one
		local shared = not e and narrowFirst and run(path, from, goal)
		return shared or way, false, not shared
	end
	if narrowFirst then
		way = run(path, from, goal)
		if way then
			return way, false, false
		end
	end
	-- pressed up against furniture we are off the navmesh: start from a step to the side
	local spin = math.random() * 360
	for k = 0, 3 do
		local near = from + CFrame.Angles(0, math.rad(spin + k * 90), 0) * Vector3.new(0, 0, 2.5)
		way = run(path, near, goal)
		if way then
			return way, false, false
		end
	end
	local back = flatten(from - goal)
	back = back.Magnitude > 0.1 and back.Unit or Vector3.xAxis
	-- the floor round the goal: first at the goal's own height when it is a floor up (the walkway beside the player),
	-- then from just above the walker's own height (from the player's height this found the roof of the car they stand
	-- on; for a walkway it found the ground under it, where the horde then crowded)
	local heights = { math.min(goal.Y, from.Y + 1.5) + 1 }
	if goal.Y - from.Y > CLAW_UP then
		table.insert(heights, 1, goal.Y + 1)
	end
	for h, y in heights do
		for s, spot in { { 4, 0 }, { 5.5, 0 }, { 5, 70 }, { 5, -70 }, { 7.5, 0 }, { 6, 180 }, { 10, 0 }, { 8, 60 }, { 8, -60 }, { 9, 120 }, { 9, -120 } } do
			if h == 1 and #heights == 2 and s > 5 then
				break -- a few spots up there are enough to tell if that floor can be reached at all
			end
			local at = goal + CFrame.Angles(0, math.rad(spot[2]), 0) * back * spot[1]
			local floor = workspace:Raycast(Vector3.new(at.X, y, at.Z), Vector3.new(0, -12, 0), params)
			way = floor and run(h == 1 and #heights == 2 and narrow() or path, from, floor.Position)
			if way then
				return way, true, false
			end
		end
	end
	return nil, true, false
end

-- opts (the boss): { agent = { AgentRadius, AgentHeight } tried before the shared agent, solo = true: not pushed apart by
-- the walkers round it; turn = how fast its walking direction swings round (default TURN); maxTurn (deg/s) + slowest
-- = steer heading and pace apart, the heading capped, the pace down to `slowest` in a hard turn (the boss) }
function Mover.new(hum: Humanoid, root: BasePart, radius: number?, opts: { agent: { [string]: number }?, solo: boolean?, turn: number?, maxTurn: number?, slowest: number? }?)
	local m = {
		hum = hum, root = root, radius = radius or math.clamp(root.Size.X / 2 + 0.25, 1.2, 1.7), goal = nil, moving = false,
		way = nil, index = 1, direct = false, seen = 0, lost = -10, dir = Vector3.zero, aim = nil,
		planning = false, planned = -10, plannedGoal = nil, failed = false, thinkAt = os.clock() + math.random() * THINK,
		sideUntil = 0, side = 1, solo = opts and opts.solo or false, turnRate = opts and opts.turn or TURN,
		maxTurn = opts and opts.maxTurn and math.rad(opts.maxTurn) or nil,
		slowest = opts and opts.slowest or 0.25,
	}
	m.path = PathfindingService:CreatePath({
		-- doors are ~4 wide: wider agents (the boss) found no way out of rooms
		AgentRadius = 1.8, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 4,
		Costs = { [Pits.LABEL] = Pits.COST }, -- round the pool's rim, not down into it (Zombie/Pits)
	})
	if opts and opts.agent then
		m.wide = PathfindingService:CreatePath({
			AgentRadius = opts.agent.AgentRadius, AgentHeight = opts.agent.AgentHeight, AgentCanJump = false, WaypointSpacing = 4,
			Costs = { [Pits.LABEL] = Pits.COST },
		})
	end
	local turn = Instance.new("AlignOrientation")
	turn.Mode = Enum.OrientationAlignmentMode.OneAttachment
	turn.Responsiveness, turn.MaxTorque = 14, 1e6
	turn.Enabled = false
	local att = Instance.new("Attachment")
	att.Name = "TurnAttachment"
	att.Parent = root
	turn.Attachment0 = att
	turn.Parent = root
	m.turn = turn

	-- Studio debugging (workspace DevAI): what it is doing, one line
	function m.debug(): string
		local w = m.way
		local at = w and w[m.index] and w[m.index].Position
		return string.format("%s way=%s/%s aim=%s alt=%s failed=%s narrow=%s side=%s", m.direct and "DIRECT" or "path", w and m.index or "-", w and #w or "-",
			at and string.format("(%.0f,%.0f,%.0f)", at.X, at.Y, at.Z) or "-", tostring(m.alt), tostring(m.failed),
			tostring(os.clock() < (m.narrowUntil or 0)), tostring(os.clock() < m.sideUntil))
	end
	function m.reset()
		m.way, m.direct, m.seen, m.planned, m.aim = nil, false, 0, -10, nil
	end
	-- walk to goal (call as often as it moves)
	function m.go(goal: Vector3)
		m.goal, m.moving, m.straight = goal, true, false
		if turn.Enabled then
			turn.Enabled = false
			hum.AutoRotate = true
		end
	end
	-- walk straight at goal, no path (the pool steps: the navmesh has no way up them, a body walks up fine)
	function m.walk(goal: Vector3)
		m.go(goal)
		m.straight, m.direct, m.aim = true, true, nil
	end
	function m.stop()
		m.moving = false
	end
	-- stand and turn smoothly toward pos
	function m.face(pos: Vector3)
		m.moving = false
		local look = flatten(pos - root.Position)
		if look.Magnitude > 0.2 then
			turn.CFrame = CFrame.lookAt(Vector3.zero, look)
			if not turn.Enabled then
				turn.Enabled = true
				hum.AutoRotate = false
			end
		end
	end
	-- wedged: slide off sideways for a moment and plan afresh
	function m.unstick()
		stats.unsticks += 1
		m.sideUntil = os.clock() + 0.7
		m.side = -m.side
		m.reset()
	end

	function m.plan(now: number)
		m.planning, m.planned, m.plannedGoal = true, now, m.goal
		local goal = m.goal
		task.spawn(function()
			local t0 = os.clock()
			local way, alt, narrow = findPath(m, root.Position, goal)
			stats.plans += 1
			stats.planMs += (os.clock() - t0) * 1000
			if not way then
				stats.noPath += 1
			end
			if narrow then
				m.narrowUntil = os.clock() + 4
			end
			m.alt = alt -- it only leads next to the goal: kept a while (a new try from here would pick another spot)
			m.planning = false
			m.failed = way == nil
			if not way then
				return
			end
			way = alignFlights(way)
			-- join it where we are now, never behind: the first leg we haven't already passed. Stop at the first leg NOT
			-- passed, and only skip ahead to a point we can walk straight to (Blackwell review 2026-12-11: on a 180-degree
			-- stair the two flights run side by side, so a zombie on one flight "passed" the landing leg on the flat check
			-- and joined at a return-flight point through the balustrade, stuck up to 25 s)
			local pos, i = flatten(root.Position), 1
			local stand = math.max(hum.HipHeight + root.Size.Y / 2, 1)
			local feet = root.Position.Y - stand
			if feet - way[1].Position.Y > 3.5 then
				-- the navmesh put the start on the floor UNDER us (mid-flight it snaps to the ground below the stair), so the
				-- path starts down there and loops back up past us: join it where it passes at our level. Its first point
				-- was the spot under our feet, never "reached" from up here: zombies stood on the motel stair 25 s.
				local best, bestD = nil, 6
				for k = 2, #way do
					local w = way[k].Position
					local d = flatten(w - root.Position).Magnitude
					if math.abs(w.Y - feet) < 2.5 and d < bestD and clear(root.Position, w + Vector3.new(0, stand, 0), stand, m.radius) then
						best, bestD = k, d
					end
				end
				if not best then
					m.failed = true
					return
				end
				if best < #way then
					local a, b = flatten(way[best].Position), flatten(way[best + 1].Position)
					if (pos - a):Dot(b - a) > 0 then
						best += 1
					end
				end
				m.way, m.index, m.aim = way, best, nil
				return
			end
			for k = 1, math.min(#way - 1, 5) do
				local a, b = flatten(way[k].Position), flatten(way[k + 1].Position)
				if (pos - a):Dot(b - a) > 0 and clear(root.Position, way[k + 1].Position + Vector3.new(0, stand, 0), stand, m.radius) then
					i = k + 1
				else
					break
				end
			end
			m.way, m.index, m.aim = way, i, nil
		end)
	end

	active[m] = true
	root.Destroying:Once(function()
		active[m] = nil
	end)
	return m
end

local function think(m, now: number)
	local pos, goal = m.root.Position, m.goal
	local stand = math.max(m.hum.HipHeight + m.root.Size.Y / 2, 1)
	local goalAt = Vector3.new(goal.X, goal.Y, goal.Z)
	if m.straight then
		m.direct, m.aim = true, nil
		return
	end
	-- straight at it: seen twice running before we leave the path, dropped at once when blocked
	if clear(pos, goalAt, stand, m.radius) then
		m.seen += 1
		if m.seen >= 2 and now - m.lost > 1.5 then
			m.direct = true
		end
	else
		if m.direct then
			m.lost = now -- no flip-flopping between the straight line and the path
		end
		m.seen, m.direct = 0, false
	end
	if m.direct then
		m.aim = nil
		return
	end
	local far = flatten(goal - pos).Magnitude > 30
	local every = m.failed and RETRY or m.alt and ALT_KEEP or far and PLAN_FAR or PLAN_NEAR
	local moved = m.plannedGoal and (goal - m.plannedGoal).Magnitude > GOAL_MOVED
	if not m.planning and plansThisFrame < MAX_PLANS and (now - m.planned > every or (moved or not m.way) and now - m.planned > 0.35) then
		plansThisFrame += 1
		m.plan(now)
	end
	-- cut the corner: the furthest point of the path we can walk straight to
	local way = m.way
	if not way then
		return
	end
	local pick, run, last = m.index, 0, pos
	for i = m.index, #way do
		run += (way[i].Position - last).Magnitude
		last = way[i].Position
		if run > LOOK_AHEAD then
			break
		end
		if i > m.index then
			if not clear(pos, last + Vector3.new(0, stand, 0), stand, m.radius) then
				break
			end
			pick = i
		end
	end
	m.index = pick
	m.aim = nil
end

local function separation(m, list): Vector3
	local push, pos = Vector3.zero, m.root.Position
	for other in list do
		if other ~= m and other.hum.Health > 0 then
			local d = flatten(pos - other.root.Position)
			local n = d.Magnitude
			if n < SPACE and math.abs(pos.Y - other.root.Position.Y) < 4 then
				push += (n > 0.05 and d / n or Vector3.new(math.random() - 0.5, 0, math.random() - 0.5)) * (1 - n / SPACE)
			end
		end
	end
	return push
end

local function step(dt: number)
	plansThisFrame = 0
	local now = os.clock()
	for m in active do
		local hum, root = m.hum, m.root
		if hum.Health <= 0 or not root.Parent then
			active[m] = nil
			m.turn.Enabled = false
			continue
		end
		-- a leap, hop, vault or relocate put it somewhere new: the old path is behind it (after every boss slam he walked
		-- back toward a waypoint he had leapt past, up to 1.6 s, measured 2026-12-11), and the assembly just went back to
		-- automatic ownership: claim it now, not up to 0.5 s later
		local at3 = root.Position
		if m.wasAnchored and not root.Anchored or m.lastAt and (at3 - m.lastAt).Magnitude > JUMPED then
			m.reset()
		end
		m.wasAnchored, m.lastAt = root.Anchored, at3
		-- keep the server the owner (user 2026-12-02: "zombie movement feels choppy"): Roblox hands an assembly back to
		-- automatic ownership whenever it changes (anchoring, welds, gore), and near a player it then went to that
		-- player's client, which fought the server's steering. Measured: every zombie at a player was client-owned.
		-- EVERY frame, not every 0.5 s (user 2026-12-19: "the zombie freezes for a split second when shooting it"): each hit
		-- that changed the body left it client-owned ~0.3 s, standing still on every screen (hit_bench: 174 owned frames
		-- in 20 s). The read is cheap; Zombie/Gore also claims it the moment it cuts.
		if not root.Anchored and root:GetNetworkOwnershipAuto() then
			pcall(root.SetNetworkOwner, root, nil)
		end
		if not m.moving or root.Anchored or not m.goal then
			if m.dir ~= Vector3.zero then
				m.dir = Vector3.zero
				hum:Move(Vector3.zero)
			end
			continue
		end
		if now >= m.thinkAt then
			m.thinkAt = now + THINK
			think(m, now)
		end

		local pos = flatten(root.Position)
		local way, aim = m.way, nil
		local up = m.goal.Y - root.Position.Y
		if not m.direct and not way and up > HOLD_UP and not (m.failed and up < CLAW_UP) then
			aim = pos -- the goal is a floor up and no path yet: wait for one (walking straight went under the walkway)
		elseif m.direct or not way then
			aim = flatten(m.goal)
		else
			-- passed a corner: within reach of it, or beyond it along the next leg AND with a clear straight walk to the
			-- next point (Blackwell review 2026-12-11: at a 180-degree stair landing a crowd shoved zombies "past" the
			-- corner on the flat check, and they then walked into the balustrade at the next waypoint for 25 s)
			-- Both need it on the waypoint's level: a waypoint on the walkway overhead is not reached from the ground under it.
			local stand = math.max(hum.HipHeight + root.Size.Y / 2, 1)
			local feet = root.Position.Y - stand
			while m.index < #way do
				local at, nextAt = flatten(way[m.index].Position), flatten(way[m.index + 1].Position)
				local level = math.abs(way[m.index].Position.Y - feet) < 3.5
				local reached = level and (pos - at).Magnitude < 1.4
				local beyond = level and not reached and (pos - at):Dot(nextAt - at) > 0 and (pos - at).Magnitude < 3
				if beyond then
					beyond = clear(root.Position, way[m.index + 1].Position + Vector3.new(0, stand, 0), stand, m.radius)
				end
				if reached or beyond then
					m.index += 1
				else
					break
				end
			end
			aim = flatten(way[m.index].Position)
			if m.alt and m.index == #way and (pos - aim).Magnitude < 2.2 and up < CLAW_UP then
				aim = flatten(m.goal) -- as close as the path gets: press on up to whatever they stand on
			end
		end
		local d = aim - pos
		local want = d.Magnitude > 0.4 and d.Unit or Vector3.zero
		if now < m.sideUntil and want ~= Vector3.zero then
			want = (want * 0.3 + Vector3.new(-want.Z, 0, want.X) * m.side).Unit
		end
		if want ~= Vector3.zero and not m.solo then
			want += separation(m, active) * PUSH
			want = want.Magnitude > 0.05 and want.Unit or Vector3.zero
		end
		-- Heavy movers (maxTurn): heading and pace are steered apart: the heading turns toward `want` (eased, at most
		-- maxTurn a second) and the pace drops while it turns hard. Blending the move vector (below) passes through zero
		-- on a turn-round, where its direction flips in a frame: the boss's root swung up to 1400 deg/s each time you
		-- doubled back past him (measured 2026-12-11).
		local k = 1 - math.exp(-m.turnRate * dt)
		if not m.maxTurn then
			-- walkers blend the move vector: it shrinks through a sharp turn, so they slow and pick a new line. Heading
			-- steering made them smoother (yaw > 720 deg/s 0.30% -> 0.03% of walking frames) but slower to the motel
			-- east walkway (median 4.2 s -> 8.6-9.1 s, 2026-12-11); the stairs won.
			m.dir = m.dir:Lerp(want, k)
			if want == Vector3.zero and m.dir.Magnitude < 0.05 then
				m.dir = Vector3.zero
			end
			hum:Move(m.dir.Magnitude > 1 and m.dir.Unit or m.dir)
			continue -- (a return here would stop every mover after this one: this is a loop over all of them)
		end
		local speed = m.dir.Magnitude
		local heading = speed > 0.05 and m.dir / speed or flatten(root.CFrame.LookVector)
		heading = heading.Magnitude > 0.1 and heading.Unit or Vector3.zAxis
		if want ~= Vector3.zero then
			local off = math.atan2(heading:Cross(want).Y, heading:Dot(want))
			local turn = math.clamp(off * k, -m.maxTurn * dt, m.maxTurn * dt)
			heading = CFrame.Angles(0, turn, 0) * heading
			local left = math.abs(off - turn)
			local floor = m.slowest
			speed += ((left < math.pi / 2 and math.max(floor, math.cos(left)) or floor) - speed) * (1 - math.exp(-8 * dt))
		else
			speed -= speed * k
		end
		m.dir = speed > 0.03 and heading * math.min(speed, 1) or Vector3.zero
		hum:Move(m.dir)
	end
end

RunService.Heartbeat:Connect(function(dt: number)
	local t0 = os.clock()
	step(dt)
	stats.stepMs += (os.clock() - t0) * 1000
	stats.frames += 1
end)
task.spawn(function()
	while true do
		task.wait(1)
		if workspace:GetAttribute("DevAI") then
			workspace:SetAttribute("MoverStats", string.format("plans=%d computes=%d planMs=%.1f noPath=%d stepMs=%.2f frames=%d unsticks=%d",
				stats.plans, stats.computes, stats.planMs, stats.noPath, stats.stepMs, stats.frames, stats.unsticks))
		end
	end
end)

return Mover
