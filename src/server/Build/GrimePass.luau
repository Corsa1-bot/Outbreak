-- The vault hall's worn look carried over the rest of both maps (user 2026-12-17: "the bunker run down and dark vibe with the
-- textures post apocalyptic stains baked are great, can we implement it across the whole map nicely and map 1 aswell ...
-- dont do too much so its not over the top but just on point").
-- It adds no props and no lights. Three things, all in Structure.GrimePass (plus second decals on cards already there):
--   * edges: dirt swept against the foot of every indoor wall, on the floor: the dark line that gives a room its depth
--   * wide:  broad soft patches on the open floor, where people walked and water stood. On Blackwell they lie over the hard-edged
--     patches baked into its floors (BlackwellFloorPatches), which read as sheets of paper
--   * deeper: the wall stains the maps already have get a faint second layer (one soft layer vanishes in the dark). Never the
--     rings, fades or blood, and lightly: a heavy drooping stain reads as a bat (lessons/map.md)
-- Looks only: nothing collides, casts or answers a ray. Safe to run again; GrimePass.remove(level) takes all of it out.
-- By hand in Edit, last of the look steps (dawn-build dress.md): GrimePass.apply(workspace.Map.Level1)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LookStains = require(script.Parent.LookStains)

local EDGE, FLOOR = LookStains.FLOORS.edge, LookStains.FLOORS.trodden

local GrimePass = {}

local SEED = 1712
local STEP = 2 -- studs between the probes that find the walls
local REACH = 2.3
local FLAT = 0.3 -- a floor is this close to its area's level
local CLEAR = 4.5 -- studs from a buyable, a window landing or floor writing

-- x0, x1, z0, z1, floor: areas under a roof. Walls inside them are found, so one box may hold many rooms.
-- wide = studs of floor area per broad patch
-- Lift = the lowest card above the floor: over the floor's own flat overlays, under the top of a patient file (.13)
type Map = { Areas: { { number } }, Wide: number, Lift: number, Edge: Color3, EdgeTr: number, Floor: { Color3 }, FloorTr: number, Deeper: { [string]: number } }
local MAPS: { [string]: Map } = {
	-- damp, plaster dust and mould: greyer, a little green
	Blackwell = {
		Areas = {
			{ -61, -37, 73, 99, 0 }, { -109, -63, 49, 99, 0 }, { -35, 35, 49, 99, 0 }, { 141, 169, -35, 47, 0 }, { 37, 139, -35, -11, 0 },
			{ 37, 139, -9, 35, 0 }, { -109, -37, -3, 35, 0 }, { 37, 71, 49, 83, 0 }, { -61, -37, -31, -5, 0 }, { -79, 95, 37, 47, 0 },
			{ 37, 71, 49, 95, -18 }, { -35, 35, 49, 99, -18 }, { -35, 35, -31, 35, 0 }, { -61, -37, 49, 71, 0 },
			{ 37, 139, -35, 35, 16 }, { 37, 85, 49, 83, 16 }, { -61, -37, 37, 47, 16 }, { -35, 35, 37, 47, 16 }, -- upstairs
		},
		Wide = 330, Lift = 0.084, Edge = Color3.fromRGB(27, 25, 20), EdgeTr = 0.18,
		Floor = { Color3.fromRGB(30, 26, 20), Color3.fromRGB(32, 35, 25), Color3.fromRGB(22, 21, 19) }, FloorTr = 0.15,
		Deeper = { damp = 0.5, mould = 0.45, rust = 0.4, scuff = 0.45 }, -- no soot: on white tile it turns into a black smear
	},
	-- road dust, oil and soot: browner, nothing green
	LastStop = {
		Areas = {}, -- Config/LastStopRooms
		Wide = 260, Lift = 0.035, Edge = Color3.fromRGB(30, 24, 17), EdgeTr = 0.18,
		Floor = { Color3.fromRGB(34, 27, 18), Color3.fromRGB(20, 18, 16) }, FloorTr = 0.15,
		Deeper = { damp = 0.5, mould = 0.45, soot = 0.5, rust = 0.4, scuff = 0.45 },
	},
}

local function mapOf(level: Instance): string
	return if level.Structure:FindFirstChild("LastStop") then "LastStop" else "Blackwell"
end

local function card(f: Instance, name: string, pos: Vector3, up: Vector3, w: number, h: number, image: number, color: Color3, tr: number, layers: number, base: number)
	local p = Instance.new("Part")
	-- each card a hair higher than the last few, so two that cross never share a plane
	local lift = base + (#f:GetChildren() % 9) * 0.004
	p.Name, p.Size, p.Transparency = name, Vector3.new(w, h, 0.02), 1
	p.CFrame = CFrame.lookAlong(pos + Vector3.yAxis * lift, Vector3.yAxis, up)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	for k = 1, layers do
		local d = Instance.new("Decal")
		d.Texture, d.Face, d.Color3, d.Transparency, d.ZIndex = "rbxassetid://" .. image, Enum.NormalId.Front, color, tr, k
		d.Parent = p
	end
	p.Parent = f
end

-- what the probes may hit: the building's own walls and floors, never furniture or our own cards
local function solids(level: Instance): { Instance }
	local list = {}
	local colliders = level:FindFirstChild("Colliders", true)
	if colliders then
		table.insert(list, colliders)
	end
	local base = level.Structure:FindFirstChild("LastStop") or level.Structure:FindFirstChild("Blackwell")
	local static = base and base:FindFirstChild("Static")
	if static then
		table.insert(list, static)
	end
	return list
end

local function keepClear(level: Instance): { Vector3 }
	local clear = {}
	for _, name in { "Buyables", "Windows", "Decals" } do
		local g = level:FindFirstChild(name)
		for _, d in if g then g:GetChildren() else {} do
			if name ~= "Decals" or d.Name:find("Graffiti") or d.Name:find("Sign") or d.Name:find("Arrow") then
				table.insert(clear, if d:IsA("BasePart") then d.Position else (d :: Model):GetPivot().Position)
			end
		end
	end
	return clear
end

local DIRS = { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis }

function GrimePass.remove(level: Instance)
	local old = level.Structure:FindFirstChild("GrimePass")
	if old then
		old:Destroy()
	end
	for _, d in level:GetDescendants() do
		if d:IsA("Decal") and d.Name == "SecondLayer" then
			d:Destroy()
		end
	end
end

local function edges(f: Instance, areas: { { number } }, spec: Map, params: RaycastParams, rng: Random): number
	local n = 0
	for _, a in areas do
		local floor = a[5]
		-- wall plane -> the probes that met it, along the wall
		local runs: { [string]: { dir: Vector3, plane: number, y: number, at: { number } } } = {}
		for x = a[1] + 1, a[2] - 1, STEP do
			for z = a[3] + 1, a[4] - 1, STEP do
				local eye = Vector3.new(x, floor + 2.6, z)
				local down = workspace:Raycast(eye, Vector3.new(0, -3.4, 0), params)
				if not down or math.abs(down.Position.Y - floor) > FLAT then
					continue -- a stair, a hole (by height: rays meet the bevels of tiled floors at any angle)
				end
				for k, dir in DIRS do
					local low = workspace:Raycast(eye, dir * REACH, params)
					local high = low and workspace:Raycast(eye + Vector3.yAxis * 4.4, dir * (REACH + 0.6), params)
					if low and high and math.abs(low.Distance - high.Distance) < 0.6 and low.Normal:Dot(dir) < -0.95 then
						local plane = low.Position:Dot(dir)
						local key = k .. ":" .. math.round(plane * 2)
						local run = runs[key] or { dir = dir, plane = plane, y = down.Position.Y, at = {} }
						runs[key] = run
						run.y = math.max(run.y, down.Position.Y) -- on the highest tile, or the card sinks into it
						table.insert(run.at, if math.abs(dir.X) > 0.5 then z else x)
					end
				end
			end
			task.wait()
		end
		for _, run in runs do
			table.sort(run.at)
			local from = 1
			for i = 1, #run.at do
				if run.at[i + 1] and run.at[i + 1] - run.at[i] <= STEP + 0.1 then
					continue
				end
				local u0, u1 = run.at[from] - 0.8, run.at[i] + 0.8
				from = i + 1
				local long = u1 - u0
				if long < 4 then
					continue
				end
				local parts = math.ceil(long / 13)
				for k = 1, parts do
					local w = long / parts
					local u, deep = u0 + w * (k - 0.5), rng:NextNumber(2.2, 3.3)
					local along = if math.abs(run.dir.X) > 0.5 then Vector3.zAxis else Vector3.xAxis
					local pos = along * u + run.dir * (run.plane - deep / 2 + 0.05) + Vector3.yAxis * run.y
					card(f, "Grime_edge", pos, run.dir, w + 2.2, deep, EDGE, spec.Edge, spec.EdgeTr, 1, spec.Lift)
					n += 1
				end
			end
		end
	end
	return n
end

local function wide(f: Instance, areas: { { number } }, spec: Map, params: RaycastParams, clear: { Vector3 }, rng: Random): number
	local n, placed = 0, {}
	for _, a in areas do
		local want = math.round((a[2] - a[1]) * (a[4] - a[3]) / spec.Wide)
		for _ = 1, want * 4 do
			if want <= 0 then
				break
			end
			local s = rng:NextNumber(7, 11.5)
			local eye = Vector3.new(rng:NextNumber(a[1] + s / 2, a[2] - s / 2), a[5] + 2.6, rng:NextNumber(a[3] + s / 2, a[4] - s / 2))
			local hit = workspace:Raycast(eye, Vector3.new(0, -3.4, 0), params)
			if not hit or math.abs(hit.Position.Y - a[5]) > FLAT then
				continue
			end
			local ok, top = true, hit.Position.Y
			for _, c in clear do
				ok = ok and (c - hit.Position).Magnitude > CLEAR + s / 3
			end
			for _, c in placed do
				ok = ok and (c - hit.Position).Magnitude > 13
			end
			for _, dir in DIRS do -- flat all the way and not through a wall
				local h2 = ok and workspace:Raycast(eye + dir * s * 0.4, Vector3.new(0, -3.4, 0), params)
				ok = h2 and math.abs((h2 :: RaycastResult).Position.Y - a[5]) < FLAT and not workspace:Raycast(eye, dir * s * 0.42, params) or false
				if h2 then
					top = math.max(top, (h2 :: RaycastResult).Position.Y)
				end
			end
			if ok then
				local t = rng:NextNumber(0, math.tau)
				card(f, "Grime_floor", Vector3.new(hit.Position.X, top, hit.Position.Z), Vector3.new(math.sin(t), 0, math.cos(t)), s, s * rng:NextNumber(0.75, 1), FLOOR,
					spec.Floor[rng:NextInteger(1, #spec.Floor)], spec.FloorTr, 1, spec.Lift)
				table.insert(placed, hit.Position)
				n += 1
				want -= 1
			end
		end
		task.wait()
	end
	return n
end

-- one ragged card over each baked patch, wide enough to swallow its straight edges, cut off at the walls round it
local function cover(f: Instance, spec: Map, params: RaycastParams, rng: Random, areas: { { number } }): number
	local n = 0
	for _, b in require(script.Parent.BlackwellFloorPatches) :: any do
		local x, floor, z, r, pale = b[1], b[2], b[3], b[4], b[5]
		local inside = false
		for _, a in areas do
			inside = inside or (a[5] == floor and x > a[1] - 1 and x < a[2] + 1 and z > a[3] - 1 and z < a[4] + 1)
		end
		local eye = Vector3.new(x, floor + 2.6, z)
		local down = inside and workspace:Raycast(eye, Vector3.new(0, -3.4, 0), params)
		if not down or math.abs((down :: RaycastResult).Position.Y - floor) > FLAT then
			continue
		end
		local out = {}
		for k, dir in DIRS do
			local want = r * rng:NextNumber(1.7, 2.1)
			local low = workspace:Raycast(eye, dir * want, params)
			local high = low and workspace:Raycast(eye + Vector3.yAxis * 4.4, dir * (want + 0.6), params) -- both: a wall, not furniture
			out[k] = if low and high then math.min(want, low.Distance + 0.1) else want
		end
		local w, h = out[1] + out[2], out[3] + out[4]
		local pos = Vector3.new(x + (out[1] - out[2]) / 2, floor, z + (out[3] - out[4]) / 2)
		local up, turned = DIRS[rng:NextInteger(1, 4)], false
		turned = math.abs(up.X) > 0.5
		card(f, "Grime_floor", pos, up, if turned then h else w, if turned then w else h, FLOOR, spec.Floor[rng:NextInteger(1, #spec.Floor)], if pale then 0 else 0.1,
			if pale then 2 else 1, spec.Lift)
		n += 1
	end
	return n
end

local function deeper(level: Instance, spec: Map): number
	local n, folders = 0, { level:FindFirstChild("LookDecals") }
	for _, name in { "BlackwellDress", "Ruin" } do
		local m = level.Structure:FindFirstChild(name)
		table.insert(folders, m and m:FindFirstChild("Stains"))
	end
	for _, f in folders do
		for _, p in f:GetChildren() do
			local tr = spec.Deeper[p.Name:match("_(%a+)$") or ""]
			local d = tr and not p.Name:find("^Blood") and p:FindFirstChildOfClass("Decal")
			if d then
				local c = d:Clone()
				c.Name, c.Transparency, c.ZIndex = "SecondLayer", math.max(tr, d.Transparency), d.ZIndex + 1
				c.Color3 = d.Color3:Lerp(Color3.new(), 0.25)
				c.Parent = p
				n += 1
			end
		end
	end
	return n
end

-- areas: only these instead of the whole map (a pilot room)
function GrimePass.apply(level: Instance, areas: { { number } }?): string
	GrimePass.remove(level)
	local name = mapOf(level)
	local spec = MAPS[name]
	local list = areas or spec.Areas
	if #list == 0 then
		list = {}
		for _, r in require(ReplicatedStorage.Shared.Config.LastStopRooms) :: any do
			if r.Dress then -- (nobody enters the motel rooms)
				table.insert(list, { r.Box[1], r.Box[2], r.Box[3], r.Box[4], 0 })
			end
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = solids(level)
	local m, f, rng = Instance.new("Model"), Instance.new("Folder"), Random.new(SEED)
	m.Name, f.Name, f.Parent = "GrimePass", "Stains", m
	local e = edges(f, list, spec, params, rng)
	local w = if name == "Blackwell" then cover(f, spec, params, rng, list) else wide(f, list, spec, params, keepClear(level), rng)
	m.Parent = level.Structure
	return ("%s: %d wall edges, %d floor patches, %d stains deeper"):format(name, e, w, deeper(level, spec))
end

return GrimePass
