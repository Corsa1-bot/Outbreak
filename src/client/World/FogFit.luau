-- FogFit: keeps soft fog cards out of the map's geometry WITHOUT thinning the fog (2026-12-19, user: "with the fog its
-- great but u can see the cuts in the vfx which doesnt make it as clean. can we fix this across game for fog?"; lead
-- review: the first pass shrank / dropped volumes and lost most of the floor mist - same cover + density, zero cuts).
-- Roblox particles have no soft-depth fade: a card that crosses the floor, a wall or a prop shows a hard straight line
-- where they meet. Every fog volume (a Box ParticleEmitter on an invisible holder part: World/Mist, World/LabFX,
-- World/LabZ1FX) is re-laid once, before it first runs, as a set of pieces that each fit where they sit:
--   * envelope: from its emitters, the card's half width / height (Size + envelope, Squash) and how far a particle travels
--     in its life (Speed, Acceleration, SpreadAngle, Drag): a FLAT sheet (VelocityPerpendicular) lives in a thin band
--     from the box up by its climb; a camera-facing puff reaches its half height above / below its centre.
--   * a grid over the box (1.5-3 studs): the floor under each cell (ray down + render-only floor tops), whether a prop
--     stands in it (solid: no fog needed there), and its clearance = distance from the cell to the nearest visible map
--     part reaching into the card band, minus the cell's half diagonal. Parts come from an index of every visible
--     BasePart in workspace.Map: render-only props are CanQuery off and raycasts missed exactly the dressing that cut the
--     fog. A MeshPart over 6 studs is a combined kit piece whose box isn't its shape (the Lab bay's dressing is a
--     48-stud box): those are raycast on their own geometry instead, with CanQuery switched on locally for the fit.
--   * card classes, biggest first: (card scale k, life scale L). A smaller card fits closer to a prop; a shorter life
--     drifts less (drift is most of the reach). Each class takes the largest rectangles of cells where its card + drift
--     clears the geometry, on one floor level (a curb / island splits the pieces, each lifted to its own floor). Density
--     stays the same: Rate x 1 / (k^2 L) (cards per area x card area), so the alive count grows only by 1 / k^2 where
--     small cards are used.
--   * leftover open cells (too tight for any class) get a faint haze of small calm cards, capped so the whole volume's
--     load stays <= MAX_LOAD x before (the corners round props stay murky instead of going clear).
--   * sheets keep their authored height + climb, at least SHEET_LIFT over their floor, and ride over raised floor up to
--     RIDE (an island / kerb under a sheet: it lies over the top instead of crossing it); puffs keep their
--     centre >= floor + 0.85 x half height (the puff texture's rim is clear; the box rises up to `lift`, a tall box
--     clips its bottom instead).
-- Report attrs on the original holder: FogFit = "ok" (one full piece) | "split" | "off", FogCover = share of the box's
-- open floor (not inside a prop) that is still a birth area at the old density, FogDensity = covered share at full
-- density (haze counts at its rate), FogHaze = hazed share, FogLoad = alive particles vs before, FogPieces, FogMs.
-- workspace FogFitOff = true leaves every volume as authored (the before capture).
-- opts: floorOnly (forest / wall murk: only the floor rule, trees and walls may stand in it), step, lift (default 1.2),
-- maxPieces.
local FogFit = {} :: any

-- (card scale, life scale, drift scale): the drift of a long life is most of a puff's reach (Mist's GROUND_PUFF drifts
-- ~10 studs). The first NORMAL classes keep the authored motion; the CALM ones after them keep the card size + life and
-- slow the drift instead (still air between props: the murk stays as thick, it just does not travel into them)
local CLASSES = { { 1, 1, 1 }, { 0.8, 0.6, 1 }, { 0.6, 0.45, 1 }, { 0.42, 0.35, 1 }, { 0.28, 0.28, 1 },
	{ 1, 1, 0.25 }, { 0.8, 1, 0.15 }, { 0.6, 1, 0.1 } }
local NORMAL = 5
-- a sheet keeps its authored height (the layer at knee height is the look) and at least SHEET_LIFT over its floor; a
-- curb / step / plinth whose TOP lies inside the sheet's band (+ its climb) gets a straight line across that top, a lower
-- one passes under, a taller one only meets the sheet on its side (the fog line round a pump, as real ground fog does)
local SHEET_LIFT = 0.08
local SHEET_CLIMB = 3 -- the most a sheet may rise in its life (Speed is cut to it): the slow climb of the layer to
-- knee / waist height is the thick look, so it keeps its authored climb (things in the band it climbs through count)
local HAZE = 0.5 -- a haze piece's card opacity vs the source (and 1 / HAZE as many cards)
local HAZE_GAIN = 1.5 -- haze and calm pieces lay MORE murk than the cards they stand in for: the authored puffs drifted
-- ~10 studs downwind and piled up against the props (through them: the cuts); the fitted ones near a prop stay put, so
local CALM_GAIN = 1.4 -- the lee of every pump / wall read thinner (user 2026-12-19 "thicken it": knee-to-head murk)
local HAZE_MIN = 3 -- the smallest haze card class (tiny cards cost k^-2 the particles and starved the load cap:
-- a bollard top in a haze tile pulled the whole tile down to 0.28 cards, the pump islands fell to 0.39 density)
local UNDER_K = 0.42 -- the smallest card the layers under a lifted wall of murk use
local HAZE_PIECES = 16 -- the most extra haze pieces per volume
local SLICE = 0.006 -- s of fitting per frame (when the caller may yield)
local MIN_K = 0.6 -- the smallest card the solid pieces use
local MAX_LOAD = 4 -- alive cards vs the authored box at most (haze thins past it)
local HAZE_CLASS = 1 -- its card class: the full card (faint big cards keep the murk for few particles)
local RIDE = 1.5 -- a sheet piece rides over raised floor this high round it (islands, plinths, kerbs: it lies over
-- their top instead of crossing it); a higher lip is kept clear of
local BUMP = 0.3 -- floor bumps up to this (tile seams, mesh floor noise) are ridden over: a sheet lies on their top
local LONG = 4 -- a low part this long draws a straight line across a sheet (a curb, a step edge, a kerb)
local PUFF_LOW = 0.6 -- things lower than this over the floor do not cut a puff (its faint bottom rim lies there)
local PUFF_RIM = 0.85 -- a puff's centre over its floor, in half heights
local LEVEL = 0.35 -- floor heights within this share one piece
local CELL = 16
local MESH_BOX = 6 -- a MeshPart bigger than this is a combined kit piece (a whole bay's dressing): its box isn't its
-- shape, so it is met by raycasts on its own geometry (CanQuery turned on locally for the fit) instead of by its box
local RIM = 0.75 -- a card may reach into geometry by its outer quarter: the puff texture is ~0.1 alpha there

-- ---------------------------------------------------------------- the part index
type Entry = { part: BasePart, cf: CFrame, half: Vector3, lo: Vector3, hi: Vector3 }
local cells: { [number]: { Entry } } = {}
local meshCells: { [number]: { Entry } } = {}
local indexed: Instance? = nil
local function key(cx: number, cz: number): number
	return (cx + 4096) * 8192 + (cz + 4096)
end
local function addPart(d: Instance)
	if not d:IsA("BasePart") or d:IsA("Terrain") or d.Transparency >= 0.9 then
		return
	end
	local size = d.Size
	local into = if d:IsA("MeshPart") and math.max(size.X, size.Y, size.Z) > MESH_BOX then meshCells else cells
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
			local list = into[k]
			if not list then
				list = {}
				into[k] = list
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
	table.clear(meshCells)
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

-- the same, plus the horizontal vector from (x, z) to the closest point
local function closest(e: Entry, x: number, z: number, y0: number, y1: number): (number, number, number)
	local p = Vector3.new(x, math.clamp(e.cf.Position.Y, y0, y1), z)
	local l = e.cf:PointToObjectSpace(p)
	local h = e.half
	local c = Vector3.new(math.clamp(l.X, -h.X, h.X), math.clamp(l.Y, -h.Y, h.Y), math.clamp(l.Z, -h.Z, h.Z))
	local w = e.cf:PointToWorldSpace(c)
	return (l - c).Magnitude, w.X - x, w.Z - z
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

local function meanOf(ns: NumberSequence): number
	local k, sum = ns.Keypoints, 0
	for i = 1, #k - 1 do
		sum += (k[i].Value + k[i + 1].Value) / 2 * (k[i + 1].Time - k[i].Time)
	end
	return if #k == 1 then k[1].Value else sum
end

local function travel(v: number, a: number, life: number, drag: number): number
	if drag > 0.05 then
		-- terminal velocity a/drag after ~1/drag s; v decays
		return v / drag * (1 - math.exp(-drag * life)) + a / drag * life
	end
	return v * life + 0.5 * a * life * life
end

-- the card + motion envelope over the part's emitters (nil = no emitter to fit)
type Motion = { vs: number, as: number, ax: number, az: number, vu: number, au: number, life: number, drag: number }
type Env = { w: number, h: number, hm: number, flat: boolean, motion: { Motion } }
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
			local spread = math.rad(math.min(e.SpreadAngle.X, 90))
			local acc = e.Acceleration
			local m: Motion = {
				vs = e.Speed.Max * math.sin(spread),
				as = Vector3.new(acc.X, 0, acc.Z).Magnitude,
				ax = if Vector3.new(acc.X, 0, acc.Z).Magnitude > 1e-4 then acc.X / Vector3.new(acc.X, 0, acc.Z).Magnitude else 0,
				az = if Vector3.new(acc.X, 0, acc.Z).Magnitude > 1e-4 then acc.Z / Vector3.new(acc.X, 0, acc.Z).Magnitude else 0,
				vu = e.Speed.Max * math.cos(spread),
				au = math.max(acc.Y, 0),
				life = e.Lifetime.Max,
				drag = e.Drag,
			}
			local w = size / 2 * (1 - sq * 0.5)
			local h = if flat then 0.3 else size / 2 * (1 + math.min(sq, 0) * 0.5)
			local hm = h * meanOf(e.Size) / math.max(size, 1e-3) -- (the mean card's half height)
			if not env then
				env = { w = w, h = h, hm = hm, flat = flat, motion = { m } }
			else
				env.w, env.h, env.hm = math.max(env.w, w), math.max(env.h, h), math.max(env.hm, hm)
				env.flat = env.flat and flat
				table.insert(env.motion, m)
			end
		end
	end
	return env
end

-- how far up / sideways a particle can get with its life scaled by L
local function drift(env: Env, L: number): (number, number)
	local up, side = 0, 0
	for _, m in env.motion do
		up = math.max(up, travel(m.vu, m.au, m.life * L, m.drag))
		side = math.max(side, travel(m.vs, m.as, m.life * L, m.drag))
	end
	return up, side
end

-- the drift split for the obstacle test: the wind carries every particle the same way (a vector), the launch speed
-- scatters it round that (a radius)
local function windOf(env: Env, L: number): (number, number, number)
	local best, wx, wz, scatter = 0, 0, 0, 0
	for _, m in env.motion do
		local wt = travel(0, m.as, m.life * L, m.drag)
		scatter = math.max(scatter, travel(m.vs, 0, m.life * L, m.drag))
		if wt > best then
			if best > 0 then
				scatter += best -- a second emitter blown another way: count its wind as scatter
			end
			best, wx, wz = wt, m.ax * wt, m.az * wt
		elseif wt > 0 then
			scatter += wt
		end
	end
	return wx, wz, scatter
end

-- distance from point (px, pz) to the segment (0,0) -> (wx, wz)
local function segDist(px: number, pz: number, wx: number, wz: number): number
	local ll = wx * wx + wz * wz
	local t = if ll > 1e-6 then math.clamp((px * wx + pz * wz) / ll, 0, 1) else 0
	local dx, dz = px - wx * t, pz - wz * t
	return math.sqrt(dx * dx + dz * dz)
end

-- largest all-true axis rectangle in a grid (histogram method): i0, i1, j0, j1 (inclusive), area or nil
local function maxRect(ok: (number, number) -> boolean, nx: number, nz: number)
	local heights = table.create(nz, 0)
	local best, bi0, bi1, bj0, bj1 = 0, 0, 0, 0, 0
	for i = 1, nx do
		for j = 1, nz do
			heights[j] = if ok(i, j) then heights[j] + 1 else 0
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

local function emittersOf(p: Instance): { ParticleEmitter }
	local out = {}
	for _, e in p:GetChildren() do
		if e:IsA("ParticleEmitter") then
			table.insert(out, e)
		end
	end
	return out
end

-- re-lay one fog holder part as pieces that fit the map; returns the pieces now emitting (the part itself first, if
-- kept) - extra pieces are clones parented next to it
function FogFit.fit(part: BasePart, opts: { floorOnly: boolean?, step: number?, lift: number?, maxPieces: number? }?): { BasePart }
	local o = opts or {}
	local env = envelope(part)
	local cf, size = part.CFrame, part.Size
	if not env or cf.UpVector.Y < 0.98 or workspace:GetAttribute("FogFitOff") then
		return { part } -- (FogFitOff: Studio before / after captures of the authored boxes)
	end
	local clock = os.clock()
	part:SetAttribute("FogSrcCF", cf) -- (the box as authored: Studio checks re-fit it)
	part:SetAttribute("FogSrcSize", size)
	refreshFilter()
	ensureIndex()
	local found = {}
	-- (a puff may rise up to 3/4 of its half card off the floor before it shrinks: murk keeps its card size)
	local lift = o.lift or (if env.flat then 1.2 else math.max(1.2, 0.75 * env.h))
	local step = o.step or math.clamp(math.max(size.X, size.Z) / 40, 1.5, 3)
	local nx, nz = math.max(1, math.round(size.X / step)), math.max(1, math.round(size.Z / step))
	local sx, sz = size.X / nx, size.Z / nz
	local halfDiag = math.sqrt(sx * sx + sz * sz) / 2
	local base, top = cf.Position.Y - size.Y / 2, cf.Position.Y + size.Y / 2
	-- a sheet's band over a floor at fy: its bottom, and its top after the climb (the lip / low-edge test)
	local sheetClimb = drift(env, 1)
	local function sheetBand(fy: number): (number, number)
		local b = math.max(fy + SHEET_LIFT, base)
		return b - 0.02, b + (top - base) + math.min(sheetClimb, SHEET_CLIMB)
	end
	local up1, side1 = drift(env, 1)
	local bandTop = top + lift + up1 + (if env.flat then 0.3 else env.h)
	local reachMax = env.w + side1

	-- the big kit meshes round the box: raycast on their own shape (CanQuery on locally for this fit only)
	local meshes, switched = {}, {}
	do
		local r = reachMax + halfDiag
		local lo = cf * Vector3.new(-size.X / 2, 0, -size.Z / 2)
		local hi = cf * Vector3.new(size.X / 2, 0, size.Z / 2)
		local x0, x1 = math.min(lo.X, hi.X) - r, math.max(lo.X, hi.X) + r
		local z0, z1 = math.min(lo.Z, hi.Z) - r, math.max(lo.Z, hi.Z) + r
		local seen = {}
		for cx = math.floor(x0 / CELL), math.floor(x1 / CELL) do
			for cz = math.floor(z0 / CELL), math.floor(z1 / CELL) do
				for _, e in meshCells[key(cx, cz)] or {} do
					if not seen[e] and e.part.Parent and e.hi.Y > base - 2 and e.lo.Y < bandTop + 1 then
						seen[e] = true
						table.insert(meshes, e.part)
						if not e.part.CanQuery then
							e.part.CanQuery = true
							table.insert(switched, e.part)
						end
					end
				end
			end
		end
	end
	local mp = RaycastParams.new()
	mp.FilterType = Enum.RaycastFilterType.Include
	mp.FilterDescendantsInstances = meshes
	local function meshCast(from: Vector3, dir: Vector3): RaycastResult?
		if #meshes == 0 then
			return nil
		end
		return workspace:Raycast(from, dir, mp)
	end
	local DIRS = {}
	for a = 0, 7 do
		table.insert(DIRS, Vector3.new(math.cos(a * math.pi / 4), 0, math.sin(a * math.pi / 4)))
	end

	-- per cell: floor y, solid (a prop stands in it: no fog owed there), clearance
	local floor, clear, solid, vecs = {}, {}, {}, {}
	local open = 0
	-- a big box is measured over several frames when the caller can yield (SLICE s each; the switched meshes go back to
	-- CanQuery false between slices so no gun / zombie ray meets render-only dressing)
	local slice = os.clock()
	local busy = slice - clock
	local function breathe(): boolean
		if os.clock() - slice < SLICE or not coroutine.isyieldable() then
			return true
		end
		busy += os.clock() - slice
		for _, m in switched do
			m.CanQuery = false
		end
		task.wait()
		if not part.Parent then
			return false
		end
		for _, m in switched do
			m.CanQuery = true
		end
		slice = os.clock()
		return true
	end
	for i = 1, nx do
		if not breathe() then
			return { part }
		end
		floor[i], clear[i], solid[i], vecs[i] = {}, {}, {}, {}
		for j = 1, nz do
			local p = cf * Vector3.new(-size.X / 2 + (i - 0.5) * sx, 0, -size.Z / 2 + (j - 0.5) * sz)
			local down = cast(Vector3.new(p.X, top + 0.5, p.Z), Vector3.new(0, -(size.Y + 60), 0))
			local fy = if down then down.Position.Y else -math.huge
			local isSolid = fy == -math.huge
			-- render-only floor (a curb, a step, an overlay: top just over the ray's floor) / a render-only prop on it
			for _, e in near(p.X, p.Z, 0.01, fy - 0.5, bandTop, found) do
				if dist(e, p.X, p.Z, e.hi.Y - 0.05, e.hi.Y - 0.05) < 0.05 then
					if e.hi.Y <= fy + (if env.flat and e.part:IsA("MeshPart") then BUMP else 0.6) then
						fy = math.max(fy, e.hi.Y)
					else -- (a sheet over rubble / a low mesh: it is a standing thing, the sheet meets it irregularly)
						isSolid = true
					end
				end
			end
			-- the kit meshes: a floor / step surface, a prop standing here (the ray up from the floor starts inside it and
			-- meets nothing), or a slab over the cell inside the band (a desk top: clearance 0)
			local c = math.huge
			local vs = {} -- obstacle points round the cell: { dx, dz } (studs, horizontal)
			if #meshes > 0 and fy > -math.huge then
				local hit = meshCast(Vector3.new(p.X, bandTop + 0.5, p.Z), Vector3.new(0, fy - bandTop - 0.45, 0))
				if hit then
					local my = hit.Position.Y
					if my <= fy + (if env.flat then BUMP else 0.6) then
						fy = math.max(fy, my)
					else
						local under = meshCast(Vector3.new(p.X, fy + 0.05, p.Z), Vector3.new(0, my - fy - 0.1, 0))
						if not under then
							isSolid = true
						elseif env.flat then
							isSolid = true -- a sheet treats any kit mesh over its floor as a standing thing (it may be born
							-- under / inside it and meets it at the foot)
						elseif under.Position.Y < bandTop then
							table.insert(vs, { 0, 0 })
						end
					end
				end
			end
			if fy > base + lift or fy < base - 3 or (not env.flat and fy >= top) then
				-- a raised top higher than the fog may go (a crate, a counter) / no floor under the box / a top over all of
				-- a puff box's births (a bollard, a step: the authored puffs there were born inside it, nothing to keep)
				isSolid = true
			end
			if not isSolid and not o.floorOnly and env.flat then
				-- walls, props, pumps stand through a sheet and meet it on their side; only LOW LONG things whose top is
				-- inside its band cut a straight line across it
				local b0, b1 = sheetBand(fy)
				for _, e in near(p.X, p.Z, reachMax + halfDiag, b0, b1, found) do
					-- (block Parts only: a mesh this low is rubble / cable / a decal plate, its top is not one straight edge)
					if e.hi.Y > b0 and e.hi.Y <= b1 and math.max(e.hi.X - e.lo.X, e.hi.Z - e.lo.Z) >= LONG and e.part:IsA("Part") then
						local _, dx, dz = closest(e, p.X, p.Z, b0, b1)
						table.insert(vs, { dx, dz })
					end
				end
			elseif not isSolid and not o.floorOnly then
				-- (a puff's bottom rim, the faint outer part of its card, passes over curbs / kerbs / island edges this low)
				local b0 = fy + (if env.flat then SHEET_LIFT - 0.02 else PUFF_LOW)
				for _, e in near(p.X, p.Z, reachMax + halfDiag, b0, bandTop, found) do
					if e.hi.Y > b0 then
						local _, dx, dz = closest(e, p.X, p.Z, b0, bandTop)
						table.insert(vs, { dx, dz })
					end
				end
				for _, y in { b0 + 0.15, (b0 + bandTop) / 2 } do
					for _, d in DIRS do
						local hit = meshCast(Vector3.new(p.X, y, p.Z), d * (reachMax + halfDiag))
						if hit then
							table.insert(vs, { d.X * hit.Distance, d.Z * hit.Distance })
						end
					end
				end
			end
			for _, v in vs do
				c = math.min(c, math.sqrt(v[1] * v[1] + v[2] * v[2]))
			end
			floor[i][j], clear[i][j], solid[i][j], vecs[i][j] = fy, c - halfDiag, isSolid, vs
			if not isSolid then
				open += 1
			end
		end
	end

	-- a sheet near a raised lip of floor (a step / curb / mesh platform edge a little over its own floor) would cross it:
	-- the lip is found from the floor grid itself, so mesh and part floors count the same
	if env.flat and not o.floorOnly then
		local R = math.ceil((reachMax + halfDiag) / math.min(sx, sz))
		for i = 1, nx do
			for j = 1, nz do
				if not solid[i][j] then
					local fy = floor[i][j]
					for di = -R, R do
						for dj = -R, R do
							local ii, jj = i + di, j + dj
							if ii >= 1 and ii <= nx and jj >= 1 and jj <= nz and not solid[ii][jj] then
								local fn = floor[ii][jj]
								local s0, s1 = sheetBand(fy + RIDE)
								if fn > math.max(fy + RIDE, s0) and fn <= s1 then
									-- the lip's edge: half a cell short of the neighbour's centre
									local ex, ez = di * sx, dj * sz
									local l = math.sqrt(ex * ex + ez * ez)
									local f = math.max(l - 0.5 * math.min(sx, sz), 0) / l
									table.insert(vecs[i][j], { ex * f, ez * f })
									clear[i][j] = math.min(clear[i][j], l * f - halfDiag)
								end
							end
						end
					end
				end
			end
		end
	end

	-- the classes, biggest first: largest rectangles of cells their card + drift clears, one floor level each
	for _, m in switched do
		m.CanQuery = false
	end
	local maxPieces = o.maxPieces or math.clamp(math.round(math.sqrt(nx * nz) * 1.2), 8, 40)
	local taken = {}
	for i = 1, nx do
		taken[i] = table.create(nz, false)
	end
	local rects = {}
	-- per class: its need + an eligibility test; levels = the floor levels present
	local tests = {}
	local levelSet = {}
	for i = 1, nx do
		for j = 1, nz do
			if not solid[i][j] then
				levelSet[math.round(floor[i][j] / LEVEL)] = true
			end
		end
	end
	-- per class and cell: does any card (+ its wind drift segment + scatter) reach an obstacle point?
	local passes = {}
	for ci, cl in CLASSES do
		local k, L, D = cl[1], cl[2], cl[3]
		local wx, wz, scatter = windOf(env, L)
		wx, wz, scatter = wx * D, wz * D, scatter * D
		local need = RIM * env.w * k + scatter + halfDiag
		local ok = {}
		for i = 1, nx do
			ok[i] = {}
			for j = 1, nz do
				local good = not solid[i][j]
				if good then
					for _, v in vecs[i][j] do
						if segDist(v[1], v[2], wx, wz) < need then
							good = false
							break
						end
					end
				end
				ok[i][j] = good
			end
		end
		passes[ci] = ok
	end
	for ci, cl in CLASSES do
		local k = cl[1]
		local h = env.h * k
		local roof = math.max(top - 0.1, base + lift)
		local ok = passes[ci]
		tests[ci] = function(i: number, j: number, lvl: number): boolean
			if taken[i][j] then
				return false
			end
			-- a sheet may be born inside a standing prop (hidden there; it meets the prop at its foot anyway): pieces
			-- run on across tanks and pillars instead of breaking into strips round each one
			if solid[i][j] then
				return env.flat and not o.floorOnly and floor[i][j] > -math.huge
			end
			if not ok[i][j] then
				return false
			end
			local fy = floor[i][j]
			if math.round(fy / LEVEL) ~= lvl then
				return false
			end
			return env.flat or fy + PUFF_RIM * h <= roof
		end
	end
	-- greedy: each piece is the largest rectangle any class can take (bigger cards win near-ties), so open floor is
	-- covered with few pieces; a cached best per (class, level) is recomputed only when a taken piece overlaps it
	local cache = {}
	local function bestOf(ci: number, lvl: number)
		local i0, i1, j0, j1, area = maxRect(function(i, j)
			return tests[ci](i, j, lvl)
		end, nx, nz)
		return if i0 then { i0 = i0, i1 = i1, j0 = j0, j1 = j1, area = area, ci = ci } else false
	end
	while #rects < maxPieces do
		local best, bestScore, bestKey = nil, 0, nil
		for ci, cl in CLASSES do
			if cl[1] < MIN_K then
				continue -- (smaller cards cost k^-2 the particles: their spots go to the faint haze instead)
			end
			for lvl in levelSet do
				local key = ci * 100000 + lvl
				local r = cache[key]
				if r == nil then
					r = bestOf(ci, lvl)
					cache[key] = r
				end
				if r then
					local score = r.area * cl[1]
					if score > bestScore then
						best, bestScore, bestKey = r, score, key
					end
				end
			end
		end
		if not best then
			break
		end
		for i = best.i0, best.i1 do
			for j = best.j0, best.j1 do
				taken[i][j] = true
			end
		end
		table.insert(rects, best)
		for key, r in cache do
			if r and r.i0 <= best.i1 and r.i1 >= best.i0 and r.j0 <= best.j1 and r.j1 >= best.j0 then
				cache[key] = nil
			end
		end
	end

	-- haze: open floor no card clears (tight round props) still gets fog - a mid card, HAZE as opaque and HAZE^-1 as
	-- many, so the same murk builds up from faint layers and where one meets a prop the line is that faint. Laid per tile
	-- (the leftovers are scattered rims round props): one piece over each tile's leftover cells' bounds, the tile grown
	-- until there are at most HAZE_PIECES of them
	local HC = HAZE_CLASS
	local hazeAt = #rects + 1
	local hazed = 0
	local roof = math.max(top - 0.1, base + lift)
	local function fits(i: number, j: number): boolean
		return not taken[i][j] and not solid[i][j]
			and (env.flat or floor[i][j] + PUFF_RIM * env.h * CLASSES[HAZE_MIN][1] <= roof)
	end
	local T = 4
	local tiles
	repeat
		tiles = {}
		for ti = 0, math.ceil(nx / T) - 1 do
			for tj = 0, math.ceil(nz / T) - 1 do
				local b
				for i = ti * T + 1, math.min(nx, ti * T + T) do
					for j = tj * T + 1, math.min(nz, tj * T + T) do
						if fits(i, j) then
							if not b then
								b = { i0 = i, i1 = i, j0 = j, j1 = j }
							else
								b.i0, b.i1 = math.min(b.i0, i), math.max(b.i1, i)
								b.j0, b.j1 = math.min(b.j0, j), math.max(b.j1, j)
							end
						end
					end
				end
				if b then
					table.insert(tiles, b)
				end
			end
		end
		T += 2
	until #tiles <= HAZE_PIECES
	for _, b in tiles do
		for i = b.i0, b.i1 do
			for j = b.j0, b.j1 do
				if fits(i, j) then
					taken[i][j] = true
					hazed += 1
				end
			end
		end
		-- the biggest card from HAZE_CLASS down whose puff stands under the box's roof here
		local ci = HC
		if not env.flat then
			local fmax = -math.huge
			for i = b.i0, b.i1 do
				for j = b.j0, b.j1 do
					if not solid[i][j] then
						fmax = math.max(fmax, floor[i][j])
					end
				end
			end
			while ci < HAZE_MIN and fmax + PUFF_RIM * env.h * CLASSES[ci][1] > roof do
				ci += 1
			end
		end
		b.area, b.ci, b.haze = (b.i1 - b.i0 + 1) * (b.j1 - b.j0 + 1), ci, true
		table.insert(rects, b)
	end

	FogFit.last = { hazeAt = hazeAt, env = env, clear = clear, floor = floor, solid = solid, passes = passes, nx = nx, nz = nz, base = base, rects = rects } -- (Studio checks)
	if #rects == 0 then
		for _, e in emittersOf(part) do
			e.Rate = 0
		end
		part:SetAttribute("FogFit", "off")
		part:SetAttribute("FogCover", 0)
		return {}
	end

	local climb = {}
	for ci, cl in CLASSES do
		climb[ci] = drift(env, cl[2]) * cl[3]
	end
	local template = part:Clone()
	local src = emittersOf(template)
	local total = nx * nz

	-- the floor a piece stands on: the highest open cell under it (a sheet also rides the small bumps round it: its
	-- cards reach past the rect by their rim + drift)
	local function floorOf(r): number
		local fmax = -math.huge
		for i = r.i0, r.i1 do
			for j = r.j0, r.j1 do
				if not solid[i][j] then
					fmax = math.max(fmax, floor[i][j])
				end
			end
		end
		if fmax == -math.huge then
			return base - SHEET_LIFT
		end
		if env.flat then
			local R = math.ceil((reachMax + halfDiag) / math.min(sx, sz))
			local f0 = fmax
			for i = math.max(1, r.i0 - R), math.min(nx, r.i1 + R) do
				for j = math.max(1, r.j0 - R), math.min(nz, r.j1 + R) do
					local fn = floor[i][j]
					if not solid[i][j] and fn > fmax and fn <= f0 + RIDE then
						fmax = fn
					end
				end
			end
		end
		return fmax
	end
	-- a smaller card of the same family (normal / calm) that clears the props everywhere a rect's card does
	local function under(r, want: number): number?
		local cl = CLASSES[r.ci]
		local best, bestD = nil, math.huge
		for c2, c in CLASSES do
			if c[1] < cl[1] and c[1] >= UNDER_K and (c[3] < 1) == (cl[3] < 1) then
				local fitsAll = true
				for i = r.i0, r.i1 do
					for j = r.j0, r.j1 do
						if not solid[i][j] and not passes[c2][i][j] then
							fitsAll = false
						end
					end
				end
				if fitsAll and math.abs(c[1] - want) < bestD then
					best, bestD = c2, math.abs(c[1] - want)
				end
			end
		end
		return best
	end
	-- the layers a rect is laid as: { class, bottom, top, share of the authored births }. A puff box taller than its
	-- card's floor clearance (a wall of murk standing in a hollow, the forest rings over the terrain) keeps its upper
	-- part as is and lays the part it can't be born in with smaller cards from their own (lower) clearance: the same
	-- murk at the trunks / knees instead of a clear band under a lifted wall. Each layer's share is the authored births
	-- in its band, weighted by how much of an authored card born there showed above the floor.
	local function layersOf(r)
		local fy = floorOf(r)
		local k = CLASSES[r.ci][1]
		if env.flat then
			local b = math.max(fy + SHEET_LIFT, base) -- its authored height, lifted where the floor rises under it
			return { { ci = r.ci, b = b, t = b + (top - base), frac = 1, k = k, L = CLASSES[r.ci][2], D = CLASSES[r.ci][3] } }
		end
		local need = fy + PUFF_RIM * env.h * k
		local Lr, Dr = CLASSES[r.ci][2], CLASSES[r.ci][3]
		if need <= base then
			return { { ci = r.ci, b = base, t = top, frac = 1, k = k, L = Lr, D = Dr } }
		elseif need - base <= lift then
			return { { ci = r.ci, b = need, t = top + (need - base), frac = 1, k = k, L = Lr, D = Dr } } -- the whole box up a little
		end
		-- a band's share of the authored births: those born above the floor count in full, those born under it only by
		-- the part of their (mean) card that showed above it
		local H = math.max(top - base, 1e-3)
		local hm = env.hm
		local function shown(y0: number, y1: number): number
			if y1 <= y0 then
				return 0
			end
			local sum, n = 0, 8
			for s = 1, n do
				local y = y0 + (s - 0.5) / n * (y1 - y0)
				sum += if y >= fy then 1 else math.clamp((y - fy + hm) / (2 * hm), 0, 1)
			end
			return sum / n * (y1 - y0) / H
		end
		local out = { { ci = r.ci, b = need, t = math.max(top, need + 0.2), frac = shown(need, top), k = k, L = Lr, D = Dr } }
		local prev = need
		for _, c2 in { under(r, 0.6), under(r, UNDER_K) } do
			local k2 = CLASSES[c2][1]
			local n2 = fy + PUFF_RIM * env.h * k2
			if n2 < prev - 0.05 then
				-- forest / wall murk (floorOnly: nothing stands in its way) keeps the full life + drift, so it still
				-- rolls out of the trees as far; elsewhere the class's own (shorter / calmer) motion clears the props
				local L2, D2 = if o.floorOnly then 1 else CLASSES[c2][2], if o.floorOnly then 1 else CLASSES[c2][3]
				table.insert(out, { ci = c2, b = n2, t = prev, frac = 0, k = k2, L = L2, D = D2 })
				prev = n2
			end
		end
		if #out == 1 then
			out[1].frac = 1 -- (no smaller card clears here: the lifted wall keeps all its births)
			return out
		end
		-- each under layer takes the band down to the next one; the lowest also takes what was born below it
		local sum = out[1].frac
		for n = 2, #out do
			local Ly = out[n]
			Ly.frac = shown(if n == #out then base else Ly.b, Ly.t)
			sum += Ly.frac
		end
		-- the births a card under the floor hid go to the wall above (big cheap cards): the murk over head height kept
		-- its weight (user 2026-12-19: the forest edge read thinner)
		out[1].frac += math.max(0, 1 - sum)
		return out
	end

	-- haze thins (not the cards round it) when its small faint cards would cost too many particles
	local mainLoad, hazeLoad = 0, 0
	for _, r in rects do
		r.layers = layersOf(r)
		for _, L in r.layers do
			local k = L.k
			L.gain = if not env.flat and not r.haze and L.D < 1 then CALM_GAIN else 1
			local l = r.area / total * L.frac / (k * k) * L.gain
			if r.haze then
				hazeLoad += l * HAZE_GAIN / HAZE
			else
				mainLoad += l
			end
		end
	end
	-- the small cards under a lifted wall are the dear ones: past the cap they thin, the wall above keeps its births
	local underLoad = 0
	for _, r in rects do
		if not r.haze then
			for n = 2, #r.layers do
				underLoad += r.area / total * r.layers[n].frac / (r.layers[n].k ^ 2) * r.layers[n].gain
			end
		end
	end
	if mainLoad > MAX_LOAD and underLoad > 0 then
		local f = math.max(0, MAX_LOAD - (mainLoad - underLoad)) / underLoad
		for _, r in rects do
			if not r.haze then
				for n = 2, #r.layers do
					r.layers[n].frac *= f
				end
			end
		end
		mainLoad = mainLoad - underLoad * (1 - f)
	end
	local hazeCut = if hazeLoad > 0 then math.clamp((MAX_LOAD - mainLoad) / hazeLoad, 0.25, 1) else 1
	local pieces, load = {}, 0
	for _, r in rects do
		for _, L in r.layers do
			if L.frac <= 0 then
				continue
			end
			local ci = L.ci
			local k, Lf, D = L.k, L.L, L.D
			local b, t = L.b, L.t
			local piece = if #pieces == 0 then part else template:Clone()
			local x0, x1 = -size.X / 2 + (r.i0 - 1) * sx, -size.X / 2 + r.i1 * sx
			local z0, z1 = -size.Z / 2 + (r.j0 - 1) * sz, -size.Z / 2 + r.j1 * sz
			local centre = cf * Vector3.new((x0 + x1) / 2, 0, (z0 + z1) / 2)
			piece.Size = Vector3.new(x1 - x0, t - b, z1 - z0)
			piece.CFrame = cf.Rotation + Vector3.new(centre.X, (b + t) / 2, centre.Z)
			local share = r.area / total * L.frac
			for idx, e in emittersOf(piece) do
				local s0 = src[idx]
				if k < 1 then
					e.Size = scaled(s0.Size, k)
				end
				if Lf < 1 then
					e.Lifetime = NumberRange.new(s0.Lifetime.Min * Lf, s0.Lifetime.Max * Lf)
				end
				local cut = D
				if env.flat and climb[ci] > SHEET_CLIMB then
					cut *= SHEET_CLIMB / climb[ci] -- a sheet rising off its floor meets walls above the joint
				end
				if cut < 1 then
					e.Speed = NumberRange.new(s0.Speed.Min * cut, s0.Speed.Max * cut)
				end
				if D < 1 then
					e.Acceleration = s0.Acceleration * D
				end
				-- same cover per area: cards per area x card area (a shorter life comes faster to keep the count)
				e.Rate = s0.Rate * share / (k * k * Lf) * L.gain
				if r.haze then
					local ks = {}
					for _, kp in s0.Transparency.Keypoints do
						table.insert(ks, NumberSequenceKeypoint.new(kp.Time, 1 - (1 - kp.Value) * HAZE, kp.Envelope))
					end
					e.Transparency = NumberSequence.new(ks)
					e.Rate *= hazeCut * HAZE_GAIN / HAZE
				end
			end
			load += share / (k * k) * L.gain * (if r.haze then hazeCut * HAZE_GAIN / HAZE else 1)
			piece:SetAttribute("FogFaint", r.haze == true)
			piece:SetAttribute("FogK", k)
			piece:SetAttribute("FogL", Lf)
			if piece ~= part then
				piece.Parent = part.Parent
			end
			table.insert(pieces, piece)
		end
	end
	template:Destroy()

	-- cover = open cells that are birth cells of a piece (same density there: Rate per area x card area kept)
	local covered = 0
	for i = 1, nx do
		for j = 1, nz do
			if taken[i][j] and not solid[i][j] then
				covered += 1
			end
		end
	end
	local whole = #pieces == 1 and rects[1].ci == 1 and rects[1].area == total
	part:SetAttribute("FogFit", if whole then "ok" else "split")
	part:SetAttribute("FogCover", if open > 0 then math.round(covered / open * 1000) / 1000 else 1)
	-- density kept over the open floor (cards x opacity per area vs the authored box; haze thinned by the load cap)
	part:SetAttribute("FogDensity", if open > 0 then math.round((covered - hazed + hazed * hazeCut * HAZE_GAIN) / open * 1000) / 1000 else 1)
	part:SetAttribute("FogHaze", if open > 0 then math.round(hazed / open * 1000) / 1000 else 0) -- (share of cover by haze)
	part:SetAttribute("FogLoad", math.round(load * 100) / 100)
	part:SetAttribute("FogPieces", #pieces)
	part:SetAttribute("FogMs", math.round((busy + os.clock() - slice) * 10000) / 10) -- (work time, not the frames between)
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

-- the camera inside a card's reach: its near-plane cut / a card filling the screen. 1 = fully shown, 0 = gone.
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
