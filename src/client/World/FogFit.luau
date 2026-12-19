-- FogFit: keeps big soft fog cards out of the map's geometry (2026-12-19, user: "with the fog its great but u can see the
-- cuts in the vfx which doesnt make it as clean. can we fix this across game for fog?").
-- Roblox particles have no soft-depth fade: a card that crosses the floor, a wall or a prop shows a hard straight line
-- where they meet. So every fog volume (a Box ParticleEmitter on an invisible holder part: World/Mist, World/LabFX,
-- World/LabZ1FX) is checked against the map once, before it first runs, and changed until no card can reach geometry:
--   * envelope: from its emitters, the card's half width / height (Size + envelope, Squash) and how far a particle travels
--     in its life (Speed, Acceleration, SpreadAngle): a FLAT sheet (VelocityPerpendicular) lives in a thin band from the
--     box up by its rise; a camera-facing puff reaches its half height above / below.
--   * a grid over the box (2-4 studs): the floor under each point (ray down + the highest visible part top under it), the
--     clearance round it = the distance to the nearest visible map part reaching into the card's band. Parts come from
--     an index of every visible BasePart in workspace.Map (grid hash, built once, kept up to date): raycasts alone
--     missed the render-only props (CanQuery off, Build/LabRework) - exactly the ones that cut the fog. Mesh bounds
--     over 80 studs (combined shell walls) are left out: their box isn't their shape.
--   * a point is a valid birth spot if the card + its drift can't reach geometry from it; for a flat sheet also if the
--     floor stays under the sheet (a raised curb / island pokes through it); for a puff the box's bottom is raised so no
--     card dips into the floor (centre >= floor + 0.8 x half height: the puff texture's rim is clear).
--   * the card size is scaled (x1 / x0.75 / x0.55, Rate up a little to keep the cover) to whatever keeps the most of the
--     box; the box shrinks to the largest clear rectangle; `pieces` > 1 adds clones over the next clear rectangles.
--     Nothing clear: the emitters' Rate goes to 0.
-- opts: pieces (default 1), floorOnly (big forest / wall puffs: only the floor rule, trees and walls are allowed),
-- step (grid spacing), lift (max studs a puff's whole box may rise, default 1.2; beyond it the bottom is clipped instead).
-- The result's attrs on each piece: FogFit = "ok" | "shrunk" | "off", FogK = the card scale.
local FogFit = {} :: any

local KS = { 1, 0.75, 0.55 }
local CELL = 16
local BIG = 80

-- ---------------------------------------------------------------- the part index
type Entry = { part: BasePart, cf: CFrame, half: Vector3, lo: Vector3, hi: Vector3 }
local cells: { [number]: { Entry } } = {}
local indexed: Instance? = nil
local function key(cx: number, cz: number): number
	return (cx + 4096) * 8192 + (cz + 4096)
end
local function addPart(d: Instance)
	if not d:IsA("BasePart") or d:IsA("Terrain") or d.Transparency >= 0.9 then
		return
	end
	local size = d.Size
	if d:IsA("MeshPart") and math.max(size.X, size.Y, size.Z) > BIG then
		return
	end
	local cf = d.CFrame
	local r = cf.Rotation
	-- world AABB of the OBB
	local ext = Vector3.new(
		math.abs(r.XVector.X) * size.X + math.abs(r.YVector.X) * size.Y + math.abs(r.ZVector.X) * size.Z,
		math.abs(r.XVector.Y) * size.X + math.abs(r.YVector.Y) * size.Y + math.abs(r.ZVector.Y) * size.Z,
		math.abs(r.XVector.Z) * size.X + math.abs(r.YVector.Z) * size.Y + math.abs(r.ZVector.Z) * size.Z
	) / 2
	local e: Entry = { part = d, cf = cf, half = size / 2, lo = cf.Position - ext, hi = cf.Position + ext }
	for cx = math.floor(e.lo.X / CELL), math.floor(e.hi.X / CELL) do
		for cz = math.floor(e.lo.Z / CELL), math.floor(e.hi.Z / CELL) do
			local k = key(cx, cz)
			local list = cells[k]
			if not list then
				list = {}
				cells[k] = list
			end
			table.insert(list, e)
		end
	end
end
local function ensureIndex()
	local map = workspace:FindFirstChild("Map")
	if map == indexed then
		return
	end
	indexed = map
	table.clear(cells)
	if map then
		for _, d in map:GetDescendants() do
			addPart(d)
		end
		map.DescendantAdded:Connect(function(d)
			if indexed == map then
				addPart(d)
			end
		end)
	end
end
-- the visible parts whose AABB is within r of (x, z) horizontally and overlaps [y0, y1]
local function near(x: number, z: number, r: number, y0: number, y1: number, out: { Entry }): { Entry }
	table.clear(out)
	local seen = {}
	for cx = math.floor((x - r) / CELL), math.floor((x + r) / CELL) do
		for cz = math.floor((z - r) / CELL), math.floor((z + r) / CELL) do
			for _, e in cells[key(cx, cz)] or {} do
				if not seen[e] and e.hi.Y > y0 and e.lo.Y < y1 and e.lo.X < x + r and e.hi.X > x - r and e.lo.Z < z + r and e.hi.Z > z - r
					and e.part.Parent then
					seen[e] = true
					table.insert(out, e)
				end
			end
		end
	end
	return out
end
-- distance from the vertical segment (x, y0..y1, z) to the part's box
local function dist(e: Entry, x: number, z: number, y0: number, y1: number): number
	local p = Vector3.new(x, math.clamp(e.cf.Position.Y, y0, y1), z)
	local l = e.cf:PointToObjectSpace(p)
	local h = e.half
	local c = Vector3.new(math.clamp(l.X, -h.X, h.X), math.clamp(l.Y, -h.Y, h.Y), math.clamp(l.Z, -h.Z, h.Z))
	return (l - c).Magnitude
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.IgnoreWater = true
local function refreshFilter()
	local map = workspace:FindFirstChild("Map")
	params.FilterDescendantsInstances = if map then { map, workspace.Terrain } else { workspace.Terrain }
end

-- a ray that passes through invisible parts (colliders, FX anchors) and our own holders
local function cast(from: Vector3, dir: Vector3): RaycastResult?
	for _ = 1, 4 do
		local hit = workspace:Raycast(from, dir, params)
		if not hit then
			return nil
		end
		local inst = hit.Instance
		if inst:IsA("Terrain") or (inst :: BasePart).Transparency < 0.9 then
			return hit
		end
		local gone = (hit.Position - from).Magnitude + 0.05
		if gone >= dir.Magnitude then
			return nil
		end
		from += dir.Unit * gone
		dir = dir.Unit * (dir.Magnitude - gone)
	end
	return nil
end

local function maxOf(ns: NumberSequence): number
	local m = 0
	for _, k in ns.Keypoints do
		m = math.max(m, k.Value + k.Envelope)
	end
	return m
end

local function travel(v: number, a: number, life: number, drag: number): number
	if drag > 0.05 then
		-- terminal velocity a/drag after ~1/drag s; v decays
		return v / drag * (1 - math.exp(-drag * life)) + a / drag * life
	end
	return v * life + 0.5 * a * life * life
end

-- the card + motion envelope over the part's emitters (nil = no emitter to fit)
type Env = { w: number, h: number, up: number, side: number, flat: boolean }
local function envelope(part: BasePart): Env?
	local env: Env? = nil
	for _, e in part:GetChildren() do
		if e:IsA("ParticleEmitter") and e.Rate > 0 then
			local size = maxOf(e.Size)
			local sq = 0
			for _, k in e.Squash.Keypoints do
				sq = math.min(sq, k.Value)
			end
			local flat = e.Orientation == Enum.ParticleOrientation.VelocityPerpendicular
			local life = e.Lifetime.Max
			local spread = math.rad(math.min(e.SpreadAngle.X, 90))
			local acc = e.Acceleration
			local accH = Vector3.new(acc.X, 0, acc.Z).Magnitude
			local v = e.Speed.Max
			local w = size / 2 * (1 - sq * 0.5)
			local h = if flat then 0.3 else size / 2 * (1 + math.min(sq, 0) * 0.5)
			local up = math.max(0, travel(v * math.cos(spread), math.max(acc.Y, 0), life, e.Drag))
			local side = travel(v * math.sin(spread), accH, life, e.Drag)
			if not env then
				env = { w = w, h = h, up = up, side = side, flat = flat }
			else
				env.w, env.h = math.max(env.w, w), math.max(env.h, h)
				env.up, env.side = math.max(env.up, up), math.max(env.side, side)
				env.flat = env.flat and flat
			end
		end
	end
	return env
end

-- largest all-true axis rectangle in a grid (histogram method): i0, i1, j0, j1 (inclusive) or nil
local function maxRect(ok: { { boolean } }, nx: number, nz: number)
	local heights = table.create(nz, 0)
	local best, bi0, bi1, bj0, bj1 = 0, 0, 0, 0, 0
	for i = 1, nx do
		for j = 1, nz do
			heights[j] = if ok[i][j] then heights[j] + 1 else 0
		end
		for j = 1, nz do
			local hgt = heights[j]
			if hgt > 0 then
				local minH = hgt
				for k = j, nz do
					minH = math.min(minH, heights[k])
					if minH == 0 then
						break
					end
					local area = minH * (k - j + 1)
					if area > best then
						best, bi0, bi1, bj0, bj1 = area, i - minH + 1, i, j, k
					end
				end
			end
		end
	end
	if best == 0 then
		return nil
	end
	return bi0, bi1, bj0, bj1, best
end

local function scaled(ns: NumberSequence, k: number): NumberSequence
	local out = {}
	for _, kp in ns.Keypoints do
		table.insert(out, NumberSequenceKeypoint.new(kp.Time, kp.Value * k, kp.Envelope * k))
	end
	return NumberSequence.new(out)
end

local function setAll(part: BasePart, state: string, k: number)
	part:SetAttribute("FogFit", state)
	part:SetAttribute("FogK", k)
end

-- fit one fog holder part (its ParticleEmitter children); returns the pieces now emitting (the part itself first, if
-- kept) - extra pieces are clones parented next to it
function FogFit.fit(part: BasePart, opts: { pieces: number?, floorOnly: boolean?, step: number?, lift: number? }?): { BasePart }
	local o = opts or {}
	local env = envelope(part)
	local cf, size = part.CFrame, part.Size
	if not env or cf.UpVector.Y < 0.98 then
		return { part }
	end
	refreshFilter()
	ensureIndex()
	local found = {}
	local step = o.step or math.clamp(math.max(size.X, size.Z) / 6, 2, 4)
	local nx, nz = math.max(1, math.round(size.X / step)), math.max(1, math.round(size.Z / step))
	local sx, sz = size.X / nx, size.Z / nz
	local base, top = cf.Position.Y - size.Y / 2, cf.Position.Y + size.Y / 2
	local reach = env.w + env.side
	-- per grid point: floor y, clearance (studs to the nearest geometry in the card band)
	local floor, clear = {}, {}
	for i = 1, nx do
		floor[i], clear[i] = {}, {}
		for j = 1, nz do
			local p = cf * Vector3.new(-size.X / 2 + (i - 0.5) * sx, 0, -size.Z / 2 + (j - 0.5) * sz)
			local down = cast(Vector3.new(p.X, top + 0.5, p.Z), Vector3.new(0, -(size.Y + 60), 0))
			local fy = if down then down.Position.Y else -math.huge
			-- a render-only floor / step (no query) under the point: its top counts too
			for _, e in near(p.X, p.Z, 0.01, fy - 0.5, top + 0.5, found) do
				if e.hi.Y <= top + 0.5 and e.hi.Y > fy and dist(e, p.X, p.Z, e.hi.Y - 0.05, e.hi.Y - 0.05) < 0.05 then
					fy = e.hi.Y
				end
			end
			floor[i][j] = fy
			local c = reach
			if not o.floorOnly then
				local b0 = if env.flat then math.max(fy + 0.1, base - 0.2) else math.max(fy + 0.25, base - env.h)
				local b1 = top + env.up + (if env.flat then 0.3 else env.h)
				for _, e in near(p.X, p.Z, reach, b0, b1, found) do
					-- (the floor slab itself stays under the band; a FLAT sheet only minds raised FLOOR: low and long
					-- things whose top is in or just over its band - a curb, step, slab, kerb, island: they draw a long
					-- straight line across the sheet. Walls / pillars / pumps / debris stand through it and the sheet
					-- meets them at their foot, like real ground mist)
					if e.hi.Y > b0 + 0.05
						and not (env.flat and (e.hi.Y > b1 + 1.5 or math.max(e.hi.X - e.lo.X, e.hi.Z - e.lo.Z) < 8)) then
						c = math.min(c, dist(e, p.X, p.Z, b0, b1))
					end
				end
			end
			clear[i][j] = c
		end
	end

	FogFit.last = { env = env, clear = clear, floor = floor, nx = nx, nz = nz, base = base } -- (Studio checks)
	-- best card scale: the one keeping the most cover (area x scale^2), the full size unless it loses > 15%
	local best
	for _, k in KS do
		local ok = {}
		for i = 1, nx do
			ok[i] = {}
			for j = 1, nz do
				local fy = floor[i][j]
				local good = o.floorOnly or clear[i][j] >= env.w * k + env.side - 0.05
				if env.flat and fy > base + 0.05 then
					good = false -- the floor (a curb, an island, a step) pokes through the sheet
				end
				ok[i][j] = good
			end
		end
		local i0, i1, j0, j1, area = maxRect(ok, nx, nz)
		if i0 then
			local cover = area * k * k
			if not best or cover > best.cover * 1.15 then
				best = { k = k, ok = ok, cover = cover }
			end
		end
		if best and best.k == 1 and area == nx * nz then
			break -- all clear at full size
		end
	end
	if not best then
		for _, e in part:GetChildren() do
			if e:IsA("ParticleEmitter") then
				e.Rate = 0
			end
		end
		setAll(part, "off", 0)
		return {}
	end

	local k = best.k
	local pieces = {}
	local total = nx * nz
	for n = 1, o.pieces or 1 do
		local i0, i1, j0, j1, area = maxRect(best.ok, nx, nz)
		if not i0 or (n > 1 and area < total * 0.12) then
			break
		end
		for i = i0, i1 do
			for j = j0, j1 do
				best.ok[i][j] = false
			end
		end
		-- the piece's box in the part's space
		local x0, x1 = -size.X / 2 + (i0 - 1) * sx, -size.X / 2 + i1 * sx
		local z0, z1 = -size.Z / 2 + (j0 - 1) * sz, -size.Z / 2 + j1 * sz
		local b, t = base, top
		if not env.flat then
			-- no puff dips into the floor: its centre at least 0.8 x half height over the highest floor under it
			local fmax = -math.huge
			for i = i0, i1 do
				for j = j0, j1 do
					fmax = math.max(fmax, floor[i][j])
				end
			end
			local need = fmax + 0.8 * env.h * k - b
			if need > 0 then
				if need <= (o.lift or 1.2) then
					b, t = b + need, t + need -- the whole box up a little
				else
					b = b + need -- clip the bottom (a tall wall of murk keeps its top)
					t = math.max(t, b + 0.2)
				end
			end
		end
		local piece = if n == 1 then part else part:Clone()
		local centre = cf * Vector3.new((x0 + x1) / 2, 0, (z0 + z1) / 2)
		piece.Size = Vector3.new(x1 - x0, t - b, z1 - z0)
		piece.CFrame = cf.Rotation + Vector3.new(centre.X, (b + t) / 2, centre.Z)
		local share = area / total
		for _, e in piece:GetChildren() do
			if e:IsA("ParticleEmitter") then
				if k < 1 then
					e.Size = scaled(e.Size, k)
				end
				-- keep the density per area; smaller cards come a little faster to keep the cover
				e.Rate = e.Rate * share / k
			end
		end
		setAll(piece, if k < 1 or area < total then "shrunk" else "ok", k)
		if n > 1 then
			piece.Parent = part.Parent
		end
		table.insert(pieces, piece)
	end
	return pieces
end

-- Studio check: what the index sees round a point (name, top y, distance), nearest first
function FogFit.probe(x: number, z: number, r: number, y0: number, y1: number): { string }
	ensureIndex()
	local out = {}
	local list = near(x, z, r, y0, y1, {})
	table.sort(list, function(a, b)
		return dist(a, x, z, y0, y1) < dist(b, x, z, y0, y1)
	end)
	for i, e in list do
		if i > 12 then
			break
		end
		table.insert(out, ("%s top %.2f d %.2f"):format(e.part:GetFullName():sub(-50), e.hi.Y, dist(e, x, z, y0, y1)))
	end
	return out
end

-- the camera inside a big card's reach: its near-plane cut / a card filling the screen. 1 = fully shown, 0 = gone.
-- dist = camera to the piece's box; reach = the card half width (+ a margin)
function FogFit.nearK(piece: BasePart, cam: Vector3, reach: number): number
	local rel = piece.CFrame:PointToObjectSpace(cam)
	local half = piece.Size / 2
	local d = Vector3.new(math.max(math.abs(rel.X) - half.X, 0), math.max(math.abs(rel.Y) - half.Y, 0), math.max(math.abs(rel.Z) - half.Z, 0)).Magnitude
	return math.clamp((d - reach * 0.15) / (reach * 0.45), 0, 1)
end

-- the half width of a piece's biggest card (for nearK) and whether its cards lie flat
function FogFit.reach(piece: BasePart): (number, boolean)
	local env = envelope(piece)
	return if env then env.w else 0, if env then env.flat else true
end

return FogFit
