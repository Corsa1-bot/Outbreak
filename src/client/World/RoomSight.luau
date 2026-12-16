-- Blackwell draws only the rooms in sight (2026-12-16; Last Stop's way is World/MapCull). Which rooms show is worked out
-- from the plan (Config/BlackwellRooms): from the camera through every opening, and on through the openings seen in it,
-- all the way round, so turning your head never finds an empty room. Doors count as open, outside walls as glass.
-- Looks only, all local: a hidden thing keeps its collision, prompts and scripts. Walls that cast (they keep the sky's
-- light out, Build/BlackwellShadows), the outside and whatever stands in no room are never hidden.
-- Studio: workspace attr DevNoCull = true draws everything, to compare.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Plan = require(ReplicatedStorage.Shared.Config.BlackwellRooms)

local RoomSight = {}

local STEP = 0.1 -- s between looks
local AHEAD = 0.3 -- s: also looked at from where you will be
local AT_DOOR = 5 -- studs: this close to an opening you see the whole room behind it
local LINGER = 1.5 -- s a room stays after it was last in sight
local DEEP = 9 -- openings in a row

type Port = { to: string, a: Vector2, b: Vector2, side: number, x: boolean } -- side: which side of its line its room is on
type Unit = { root: Instance, rooms: { string } }

local ports: { [string]: { Port } } = { out = {} }
local units: { [string]: { Unit } } = {}
local shown: { [string]: boolean } = {}
local last: { [string]: number } = {}

for name in Plan.Rooms do
	ports[name] = {}
end
for _, p in Plan.Ports do
	local a, b = Vector2.new(p[3], p[4]), Vector2.new(p[5], p[6])
	local x = p[3] == p[5]
	if not (p[7] and p[1] ~= "out") then
		table.insert(ports[p[1]], { to = p[2], a = a, b = b, side = -1, x = x })
	end
	if not (p[7] and p[2] ~= "out") then
		table.insert(ports[p[2]], { to = p[1], a = a, b = b, side = 1, x = x })
	end
end

local function cross(a: Vector2, b: Vector2): number
	return a.X * b.Y - a.Y * b.X
end

-- what of a..b (seen from the origin) lies between the rays l and r (r counter-clockwise of l); nil = nothing
local function clip(a: Vector2, b: Vector2, l: Vector2?, r: Vector2?): (Vector2?, Vector2?)
	if cross(a, b) < 0 then
		a, b = b, a
	end
	if not l or not r then
		return a, b
	end
	local la, lb = cross(l, a), cross(l, b)
	if la < 0 then
		if lb <= 0 then
			return nil, nil
		end
		a = a:Lerp(b, la / (la - lb))
	end
	local ra, rb = cross(a, r), cross(b, r)
	if rb < 0 then
		if ra <= 0 then
			return nil, nil
		end
		b = a:Lerp(b, ra / (ra - rb))
	end
	return a, b
end

local function look(room: string, at: Vector2, l: Vector2?, r: Vector2?, seen: { [string]: boolean }, path: { [string]: boolean }, deep: number)
	seen[room] = true
	if deep >= DEEP then
		return
	end
	path[room] = true
	for _, p in ports[room] do
		if path[p.to] then
			continue
		end
		local off = (if p.x then at.X - p.a.X else at.Y - p.a.Y) * p.side -- studs in front of the opening
		local near = math.clamp(if p.x then at.Y else at.X, if p.x then p.a.Y else p.a.X, if p.x then p.b.Y else p.b.X)
		local gap = Vector2.new(off, (if p.x then at.Y else at.X) - near).Magnitude
		if not l and gap < AT_DOOR then
			look(p.to, at, nil, nil, seen, path, deep + 1)
		elseif off > 0 then
			local a, b = clip(p.a - at, p.b - at, l, r)
			if a and b then
				look(p.to, at, a, b, seen, path, deep + 1)
			end
		end
	end
	path[room] = nil
end

local function inside(v: Vector3, b: { number }): boolean
	return v.X >= b[1] and v.X <= b[2] and v.Z >= b[3] and v.Z <= b[4] and v.Y >= b[5] and v.Y <= b[6]
end

-- the rooms in sight from a point; nil = all (under the ground and in no room: cutscenes)
function RoomSight.from(v: Vector3): { [string]: boolean }?
	local seen, any = {}, false
	local at = Vector2.new(v.X, v.Z)
	for name, b in Plan.Rooms do
		if inside(v, b) then
			any = true
			look(name, at, nil, nil, seen, {}, 0)
		end
	end
	if not any then
		if v.Y < -2 then
			return nil
		end
		look("out", at, nil, nil, seen, {}, 0)
	end
	for _, l in Plan.Links do
		if seen[l[1]] or seen[l[2]] then
			seen[l[1]], seen[l[2]] = true, true
		end
	end
	return seen
end

local function add(root: Instance)
	local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
	local function one(p: Instance)
		if p:IsA("BasePart") and p.Transparency < 1 then
			local c, h = p.ExtentsCFrame.Position, p.ExtentsSize / 2
			lo, hi = lo:Min(c - h), hi:Max(c + h)
		end
	end
	one(root)
	for _, d in root:GetDescendants() do
		one(d)
	end
	if lo.X > hi.X then -- only see-through cards: by their box
		if root:IsA("BasePart") then
			lo, hi = root.Position, root.Position
		else
			return
		end
	end
	local c = (lo + hi) / 2
	local unit: Unit = { root = root, rooms = {} }
	for name, b in Plan.Rooms do
		-- in every room it reaches into (a stud's grace: things hang in the walls)
		local function over(x0: number, x1: number, y0: number, y1: number): boolean
			return math.min(x1, y1) - math.max(x0, y0) > math.min(1, (x1 - x0) * 0.4)
		end
		if inside(c, b) or over(lo.X, hi.X, b[1], b[2]) and over(lo.Z, hi.Z, b[3], b[4]) and over(lo.Y, hi.Y, b[5] + 1, b[6] - 1) then
			table.insert(unit.rooms, name)
		end
	end
	if #unit.rooms == 0 or lo.Z < -47 and hi.Z > -30 then
		return
	end
	for _, name in unit.rooms do
		units[name] = units[name] or {}
		table.insert(units[name], unit)
	end
end

local SKIN = { "plaster", "paint", "tile", "oak", "canvas" } -- a room's own inside; its brick and stone face outdoors too

local function collect(structure: Instance)
	local bw = structure:WaitForChild("Blackwell")
	for _, name in { "Fixtures", "Props" } do
		for _, m in bw:WaitForChild(name):GetChildren() do
			add(m)
		end
	end
	local dress = structure:FindFirstChild("BlackwellDress")
	for _, m in dress and dress:GetChildren() or {} do
		if not m.Name:find("Facade") then
			add(m)
		end
	end
	for _, m in bw:WaitForChild("Static"):GetChildren() do
		local skin = false
		for _, s in SKIN do
			skin = skin or m.Name:find(s, 1, true) ~= nil
		end
		if skin and m.Name:find("^Shell_") then
			for _, p in if m:IsA("BasePart") then { m } else m:GetChildren() do
				if p:IsA("BasePart") and not p.CastShadow then
					add(p)
				end
			end
		end
	end
end

local function show(want: { [string]: boolean }?, paint: (Instance, boolean) -> ())
	local now = os.clock()
	local changed = {}
	for name in units do
		if not want or want[name] then
			last[name] = now
		end
		local on = now - (last[name] or -math.huge) < LINGER
		if on ~= shown[name] then
			shown[name] = on
			table.insert(changed, name)
		end
	end
	local done: { [Unit]: boolean } = {}
	for _, name in changed do
		for _, u in units[name] do
			if not done[u] then
				done[u] = true
				local on = false
				for _, r in u.rooms do
					on = on or shown[r]
				end
				paint(u.root, on)
			end
		end
	end
end

function RoomSight.start(structure: Instance, paint: (Instance, boolean) -> ())
	collect(structure)
	for name in units do
		shown[name] = true
	end
	local acc, was, speed = STEP, workspace.CurrentCamera.CFrame.Position, Vector3.zero
	RunService:BindToRenderStep("RoomSight", Enum.RenderPriority.Last.Value, function(dt)
		acc += dt
		local at = workspace.CurrentCamera.CFrame.Position
		local moved = at - was
		was = at
		local cut = moved.Magnitude > 10 -- a camera cut: at once
		speed = if cut then Vector3.zero else speed:Lerp(moved / math.max(dt, 0.001), 0.3)
		if acc < STEP and not cut then
			return
		end
		acc = 0
		local want = if workspace:GetAttribute("DevNoCull") then nil else RoomSight.from(at)
		if want then
			local more = RoomSight.from(at + speed * AHEAD)
			for name in more or {} do
				want[name] = true
			end
		end
		show(want, paint)
	end)
end

return RoomSight
