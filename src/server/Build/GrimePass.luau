-- The vault hall's worn look carried over the rest of both maps (user 2026-12-17: "the bunker run down and dark vibe with the
-- textures post apocalyptic stains baked are great, can we implement it across the whole map nicely and map 1 aswell ...
-- dont do too much so its not over the top but just on point").
-- It adds no props and no lights. Four things, all in Structure.GrimePass (plus second decals on cards already there):
--   * edges: dirt swept against the foot of every indoor wall, on the floor: the dark line that gives a room its depth
--   * rise:  the same dirt climbing the wall from the skirting, knee high, two layers. Never over a buy, a window, a door, a
--     station or wall writing (keepClear: boxes)
--   * wide:  broad soft patches on the open floor, where people walked and water stood.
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
-- Deep = how far the edge reaches into the room; Out = how far the rise stands off the wall collider (over tile and panelling)
-- Lift = the lowest card above the floor: over the floor's own flat overlays, under the top of a patient file (.13)
type Map = { Areas: { { number } }, Wide: number, Lift: number, Deep: { number }, Edge: Color3, Rise: Color3, Out: number, Floor: { Color3 }, FloorTr: number, Deeper: { [string]: number }, Buys: string, DryBlood: Color3? }
local MAPS: { [string]: Map } = {
	-- damp, plaster dust and mould: greyer, a little green
	Blackwell = {
		Areas = {
			{ -61, -37, 73, 99, 0 }, { -109, -63, 49, 99, 0 }, { -35, 35, 49, 99, 0 }, { 141, 169, -35, 47, 0 }, { 37, 139, -35, -11, 0 },
			{ 37, 139, -9, 35, 0 }, { -109, -37, -3, 35, 0 }, { 37, 71, 49, 83, 0 }, { -61, -37, -31, -5, 0 }, { -79, 95, 37, 47, 0 },
			{ 37, 71, 49, 95, -18 }, { -35, 35, 49, 99, -18 }, { -35, 35, -31, 35, 0 }, { -61, -37, 49, 71, 0 },
			{ -61, -37, 37, 47, 16 }, { -35, 35, 37, 47, 16 }, -- the Warden's floor (the rest up there is closed)
		},
		Wide = 330, Lift = 0.084, Deep = { 4, 5.4 }, Edge = Color3.fromRGB(27, 25, 20), Rise = Color3.fromRGB(18, 17, 13), Out = 0.19, Buys = "WallBuysBlackwell", -- near black: the image fades upward, mid brown vanished on brick
		Floor = { Color3.fromRGB(58, 49, 38), Color3.fromRGB(54, 55, 42), Color3.fromRGB(48, 45, 40) }, FloorTr = 0.5, -- darker = black blots on the pale tile
		Deeper = { damp = 0.5, mould = 0.45, rust = 0.4, scuff = 0.45 }, -- no soot: on white tile it turns into a black smear
		DryBlood = Color3.fromRGB(62, 36, 27), -- the bright drag marks under the lamps read as red streaks (user taste: none)
	},
	-- Map 3 The Lab: dust, coolant damp, soot from the dead lamps; grey with a little green. Areas from Build/LabDressLayout
	Lab = {
		Areas = {}, -- BuildLab.dress passes LabDressLayout.GrimeAreas
		Wide = 260, Lift = 0.06, Deep = { 3.6, 5 }, Edge = Color3.fromRGB(24, 24, 20), Rise = Color3.fromRGB(17, 17, 14), Out = 0.19, Buys = "WallBuysLab", -- (none yet)
		Floor = { Color3.fromRGB(52, 52, 44), Color3.fromRGB(46, 48, 42), Color3.fromRGB(44, 42, 38) }, FloorTr = 0.5,
		Deeper = { damp = 0.5, mould = 0.45, rust = 0.4, scuff = 0.45 },
	},
	-- road dust, oil and soot: browner, nothing green
	LastStop = {
		Areas = {}, -- Config/LastStopRooms
		Wide = 180, Lift = 0.035, Deep = { 3.4, 4.6 }, Edge = Color3.fromRGB(30, 24, 17), Rise = Color3.fromRGB(20, 16, 12), Out = 0.19, Buys = "WallBuys", -- the shop's boards stand .12 off its wall
		Floor = { Color3.fromRGB(56, 46, 34), Color3.fromRGB(40, 36, 32) }, FloorTr = 0.4, -- shelves, machines and boards cover most walls here: the floor carries it
		Deeper = { damp = 0.5, mould = 0.45, soot = 0.5, rust = 0.4, scuff = 0.45 },
	},
}

local function mapOf(level: Instance): string
	if level:GetAttribute("Map") == "Lab" then
		return "Lab"
	end
	return if level.Structure:FindFirstChild("LastStop") then "LastStop" else "Blackwell"
end

-- trs: one decal per entry
local function plate(f: Instance, name: string, cf: CFrame, w: number, h: number, image: number, color: Color3, trs: { number })
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency, p.CFrame = name, Vector3.new(w, h, 0.02), 1, cf
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	for k, tr in trs do
		local d = Instance.new("Decal")
		d.Texture, d.Face, d.Color3, d.Transparency, d.ZIndex = "rbxassetid://" .. image, Enum.NormalId.Front, color, tr, k
		d.Parent = p
	end
	p.Parent = f
end

local function card(f: Instance, name: string, pos: Vector3, up: Vector3, w: number, h: number, image: number, color: Color3, trs: { number }, base: number)
	-- each card a hair higher than the last few, so two that cross never share a plane
	local lift = base + (#f:GetChildren() % 9) * 0.004
	plate(f, name, CFrame.lookAlong(pos + Vector3.yAxis * lift, Vector3.yAxis, up), w, h, image, color, trs)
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
	local shell = level.Structure:FindFirstChild("LabShell") -- Map 3: the shell boxes are the walls and floors
	if shell then
		table.insert(list, shell)
	end
	return list
end

-- what dirt never covers, as boxes (centre, half size): buyables, windows, doors, rubble in doorways, wall writing, the
-- gunsmith bench, and the wall-buy boards (built on the client at run time, so taken from their config)
type Box = { c: Vector3, h: Vector3 }
local CLEAR_NAMES = { "^Graffiti", "^Sign", "^Arrow", "^Window", "^Door", "^ZWindow", "^Debris%d", "^Gunsmith$" }
local function keepClear(level: Instance, spec: Map): { Box }
	local clear: { Box } = {}
	local function add(d: Instance)
		local cf, size
		if d:IsA("BasePart") then
			cf, size = d.ExtentsCFrame, d.ExtentsSize
		elseif d:IsA("Model") then
			cf, size = d:GetBoundingBox()
		else
			return
		end
		if size.Magnitude < 40 then
			table.insert(clear, { c = cf.Position, h = size / 2 })
		end
	end
	for _, name in { "Buyables", "Windows" } do
		local g = level:FindFirstChild(name)
		for _, d in if g then g:GetChildren() else {} do
			add(d)
		end
	end
	for _, d in level:GetDescendants() do
		for _, pat in CLEAR_NAMES do
			if d.Name:find(pat) and (d:IsA("BasePart") or d:IsA("Model")) and not (d.Parent and d.Parent:IsA("Model") and d.Parent.Name:find(pat)) then
				add(d)
				break
			end
		end
	end
	local ok, buys = pcall(function()
		return require(ReplicatedStorage.Shared.Config[spec.Buys]) :: any
	end)
	for _, b in ok and buys or {} do -- the board: 5 wide, 4 high, flat on the wall
		local n = b.Normal
		table.insert(clear, { c = b.Pos, h = Vector3.new(math.abs(n.X) * 0.6 + math.abs(n.Z) * 2.6, 2.2, math.abs(n.Z) * 0.6 + math.abs(n.X) * 2.6) })
	end
	return clear
end

local function touches(c: Vector3, h: Vector3, clear: { Box }, margin: number): boolean
	for _, b in clear do
		local d = (c - b.c)
		if math.abs(d.X) < h.X + b.h.X + margin and math.abs(d.Y) < h.Y + b.h.Y + margin and math.abs(d.Z) < h.Z + b.h.Z + margin then
			return true
		end
	end
	return false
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
		elseif d:IsA("Decal") and d:GetAttribute("WetColor") then
			d.Color3 = d:GetAttribute("WetColor")
			d:SetAttribute("WetColor", nil)
		end
	end
end

local function edges(f: Instance, areas: { { number } }, spec: Map, params: RaycastParams, clear: { Box }, rng: Random): (number, number)
	local n, risen = 0, 0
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
					local u, deep = u0 + w * (k - 0.5), rng:NextNumber(spec.Deep[1], spec.Deep[2])
					local along = if math.abs(run.dir.X) > 0.5 then Vector3.zAxis else Vector3.xAxis
					local pos = along * u + run.dir * (run.plane - deep / 2 + 0.05) + Vector3.yAxis * run.y
					local floored = true -- floor under the whole card, or it hangs over a stair well (review 2026-12-17, morgue)
					for _, e in { -0.5, 0.5 } do
						for _, k2 in { 0.15, 0.9 } do
							local p = along * (u + e * w) + run.dir * (run.plane - deep * k2) + Vector3.yAxis * (floor + 2.6)
							local hit = workspace:Raycast(p, Vector3.new(0, -3.4, 0), params)
							floored = floored and hit ~= nil and math.abs(hit.Position.Y - floor) < FLAT
						end
					end
					if not floored then
						continue
					end
					card(f, "Grime_edge", pos, run.dir, w + 2.2, deep, EDGE, spec.Edge, { 0.1, 0.35 }, spec.Lift)
					n += 1
					local high = rng:NextNumber(3, 4.4)
					local at = along * u + run.dir * (run.plane - spec.Out - 0.004 * (risen % 4)) + Vector3.yAxis * (run.y + 0.66 + high / 2)
					local half = (along * (w + 1.2) / 2 + Vector3.yAxis * high / 2 + run.dir * 0.3)
					if not touches(at, Vector3.new(math.abs(half.X), half.Y, math.abs(half.Z)), clear, 0.4) then
						-- two layers, the second darker: one soft layer vanished on brick and painted boards (review 2026-12-17)
						plate(f, "Grime_rise", CFrame.lookAlong(at, -run.dir, -Vector3.yAxis), w + 1.2, high, EDGE, spec.Rise, { 0.25, 0.5 })
						risen += 1
					end
				end
			end
		end
	end
	return n, risen
end

local function wide(f: Instance, areas: { { number } }, spec: Map, params: RaycastParams, clear: { Box }, rng: Random): number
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
			ok = ok and not touches(hit.Position, Vector3.new(s / 3, 1, s / 3), clear, CLEAR - 3)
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
					spec.Floor[rng:NextInteger(1, #spec.Floor)], { spec.FloorTr }, spec.Lift + 0.002) -- (+.002: never in an edge card's plane)
				table.insert(placed, hit.Position)
				n += 1
				want -= 1
			end
		end
		task.wait()
	end
	return n
end

local function deeper(level: Instance, spec: Map): number
	local n, folders = 0, { level:FindFirstChild("LookDecals") }
	for _, p in if spec.DryBlood then level:GetDescendants() else {} do
		if p:IsA("Decal") and p.Parent and p.Parent.Name:find("^Blood_drag") and not p:GetAttribute("WetColor") then
			p:SetAttribute("WetColor", p.Color3)
			p.Color3 = spec.DryBlood :: Color3
		end
	end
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
	local clear = keepClear(level, spec)
	local e, up = edges(f, list, spec, params, clear, rng)
	local w = wide(f, list, spec, params, clear, rng)
	m.Parent = level.Structure
	return ("%s: %d wall edges, %d of them up the wall, %d floor patches, %d stains deeper"):format(name, e, up, w, deeper(level, spec))
end

return GrimePass
