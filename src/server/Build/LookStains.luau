--!strict
-- PLACED stain cards + Blackwell's story blood (part of the LookLibrary pass; dawn-build look.md).
-- User 2026-12-12: stains baked into tiled maps repeat with every tile ("too much of the same stain"), so the tiled maps
-- are calm and the stains are thin cards placed where a stain would really form, each a different type and shape:
-- damp streaks from ceiling corners, mould in corners, soot above lamps, rust under pipes, scuffs at floor height,
-- rare tide marks, faint fade patches, thin splashes. Seeded (stable across builds), capped per map / room, never the
-- same image within SAME_GAP studs, cards never overlap.
-- How a card sits: the visible wall faces are read from the kit meshes (EditableMesh triangles, front-face winding),
-- grouped by plane; a card is accepted only if its 4 corners lie on that plane's triangles, then it sits 0.02 off it.
-- Blood (Blackwell only, user 2026-12-12 "introduce some of our blood spatters from map 1"): Last Stop's own decal ids,
-- story spots only (treatment rooms, morgue, theatre, cells, drags toward doors / the crashed lift, the stair heap),
-- clear of stations, buyables and spawns.
local AssetService = game:GetService("AssetService")

local M = {}

local function id(n: number): string
	return "rbxassetid://" .. n
end

-- 512 RGBA cards (tools/look/make_look_textures.py lk_stains), white so Decal.Color3 tints them
M.IMAGES = {
	tide = 75680539006186, damp = 112587427757691, mould = 139299087972365, soot = 80410532247285, rust = 118912228813602,
	scuff = 128250684808010, fade = 129881008471842, splash = 99794584734421, -- 8 x 512 RGBA: ~2.8 MB GPU (BC3 + mips)
}
-- floors only, laid by Build/GrimePass + Build/BlackwellSubB: dirt swept to a wall foot (solid along its top side), trodden
-- dirt in ragged islands (the round mould / soot images read as "circle stains" on a plain floor)
M.FLOORS = { edge = 105948291632090, trodden = 99803114854825 }
M.BLOOD = { splat = 123329288563384, pool = 113257650686403, drag = 94064921820824 } -- Last Stop's (shared ids)
M.CAP = { Blackwell = 180, LastStop = 70, Lab = 260 }
M.ROOM_CAP = { Blackwell = 8, LastStop = 6, Lab = 12 }
M.WALL_CAP = 3 -- cards per wall plane
M.BLOOD_CAP = 22
-- Blackwell interiors: dark maroon (the red texture at full tint read as bright paint under warm lamps)
M.BLOOD_TINT = Color3.fromRGB(125, 80, 75)
M.BLOOD_TR = { 0.1, 0.25 }
M.SAME_GAP = 12 -- studs between two cards of the same image
M.BLOOD_GAP = 15 -- studs between two blood cards of the same type
M.CLEAR = 6 -- studs from stations, buyables and spawns (blood)
M.SEED = { Blackwell = 4242, LastStop = 1717, Lab = 3131 }
-- share of the map cap per type: tide marks stay rare (user: "the wall circle stains wayy to many")
M.TYPE_SHARE = { tide = 0.05, fade = 0.12, splash = 0.12, scuff = 0.2, damp = 0.2, mould = 0.18, soot = 0.14, rust = 0.14 }

local TINT = {
	brown = Color3.fromRGB(86, 70, 52), green = Color3.fromRGB(74, 82, 64), soot = Color3.fromRGB(30, 28, 26),
	rust = Color3.fromRGB(96, 66, 44),
}
local DUSTY = { brown = Color3.fromRGB(112, 98, 80), green = Color3.fromRGB(100, 104, 90), soot = Color3.fromRGB(62, 58, 52),
	rust = Color3.fromRGB(110, 86, 64) } -- Last Stop: fewer, dustier

-- per type: width / height ranges (sq = square), rotate about the normal?, tints, transparency range
local TYPES: { [string]: { any } } = {
	tide = { { 2, 4.5 }, nil, true, { "brown", "green" }, { 0.2, 0.4 } },
	damp = { { 1.4, 3 }, { 3, 6 }, false, { "brown", "green" }, { 0, 0.25 } },
	mould = { { 1.5, 4 }, nil, true, { "green", "brown" }, { 0, 0.2 } },
	soot = { { 1.8, 3.2 }, { 2.5, 4.5 }, false, { "soot" }, { 0, 0.25 } },
	rust = { { 0.6, 1.3 }, { 1.5, 3.2 }, false, { "rust" }, { 0, 0.2 } },
	scuff = { { 2, 5 }, { 0.6, 1.3 }, false, { "soot", "brown" }, { 0.1, 0.35 } },
	fade = { { 5, 9 }, nil, true, { "brown" }, { 0.3, 0.5 } },
	splash = { { 1.2, 2.6 }, nil, true, { "brown", "soot" }, { 0.05, 0.3 } },
}

local WALL_MATS = { [Enum.Material.Plaster] = true, [Enum.Material.Concrete] = true, [Enum.Material.Brick] = true,
	[Enum.Material.CeramicTiles] = true }
local PIPES = { "Pipe", "Radiator", "Gutter", "Bracket", "Downpipe", "Tap", "Sink", "Boiler" }

type Tri = { a: Vector3, e1: Vector3, e2: Vector3, n: Vector3, area: number, plane: string, room: string }

local function planeKey(n: Vector3, d: number): string
	return string.format("%d,%d,%d,%d", math.round(n.X * 50), math.round(n.Y * 50), math.round(n.Z * 50), math.round(d * 20))
end

local function inTri(t: Tri, q: Vector3): boolean
	local v2 = q - t.a
	local d00, d01, d11 = t.e1:Dot(t.e1), t.e1:Dot(t.e2), t.e2:Dot(t.e2)
	local d20, d21 = v2:Dot(t.e1), v2:Dot(t.e2)
	local den = d00 * d11 - d01 * d01
	if den == 0 then return false end
	local v = (d11 * d20 - d01 * d21) / den
	local w = (d00 * d21 - d01 * d20) / den
	return v >= -0.001 and w >= -0.001 and v + w <= 1.001
end

-- every visible vertical wall triangle of the map's big wall-material MeshParts, grouped by plane
local function readWalls(scope: Instance, skip: (BasePart) -> boolean): ({ Tri }, { [string]: { Tri } })
	local parts = {}
	local blocks = {}
	for _, p in scope:GetDescendants() do
		if p:IsA("Part") and p.Shape == Enum.PartType.Block and WALL_MATS[p.Material] and p.Transparency == 0
			and math.max(p.Size.X, p.Size.Y, p.Size.Z) >= 8 and not skip(p) then
			table.insert(blocks, p)
		end
		if p:IsA("MeshPart") and WALL_MATS[p.Material] and p.Transparency == 0 and math.max(p.Size.X, p.Size.Y, p.Size.Z) >= 8
			and not skip(p) then
			table.insert(parts, p)
		end
	end
	table.sort(parts, function(a, b) return a:GetFullName() < b:GetFullName() end)
	table.sort(blocks, function(a, b) return a:GetFullName() < b:GetFullName() end)
	local tris, planes = {}, {}
	local function add(a: Vector3, b: Vector3, c: Vector3, room: string)
		local cr = (b - a):Cross(c - a)
		local area = cr.Magnitude / 2
		if area > 0.3 then
			local n = cr.Unit
			if math.abs(n.Y) < 0.15 then
				local t: Tri = { a = a, e1 = b - a, e2 = c - a, n = n, area = area, plane = planeKey(n, n:Dot(a)), room = room }
				table.insert(tris, t)
				planes[t.plane] = planes[t.plane] or {}
				table.insert(planes[t.plane], t)
			end
		end
	end
	for _, p in blocks do
		local h = p.Size / 2
		local owner = p:FindFirstAncestorWhichIsA("Model")
		local room = owner and owner.Name or p.Name
		for _, ax in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis, Vector3.yAxis, -Vector3.yAxis } do
			local n = p.CFrame:VectorToWorldSpace(ax)
			if math.abs(n.Y) < 0.15 then
				-- the face's two in-plane axes
				local u = math.abs(ax.X) > 0 and Vector3.zAxis or Vector3.xAxis
				local v = Vector3.yAxis
				if math.abs(ax.Y) > 0 then u, v = Vector3.xAxis, Vector3.zAxis end
				local c0 = ax * h
				local du, dv = u * h, v * h
				local w = function(o: Vector3): Vector3 return p.CFrame:PointToWorldSpace(o) end
				local A, B, C, D = w(c0 - du - dv), w(c0 + du - dv), w(c0 + du + dv), w(c0 - du + dv)
				if (B - A):Cross(C - A):Dot(n) < 0 then A, B, C, D = A, D, C, B end
				add(A, B, C, room)
				add(A, C, D, room)
			end
		end
	end
	for _, p in parts do
		local ok, em = pcall(function()
			return AssetService:CreateEditableMeshAsync(Content.fromUri(p.MeshId))
		end)
		if ok and em then
			local scale = p.Size / p.MeshSize
			local owner = p:FindFirstAncestorWhichIsA("Model")
			local room = owner and (string.match(owner.Name, "^Shell_(.-)_") or owner.Name) or p.Name
			for _, f in em:GetFaces() do
				local v = em:GetFaceVertices(f)
				local a = p.CFrame:PointToWorldSpace(em:GetPosition(v[1]) * scale)
				local b = p.CFrame:PointToWorldSpace(em:GetPosition(v[2]) * scale)
				local c = p.CFrame:PointToWorldSpace(em:GetPosition(v[3]) * scale)
				local cr = (b - a):Cross(c - a)
				local area = cr.Magnitude / 2
				if area > 0.3 then
					local n = cr.Unit
					if math.abs(n.Y) < 0.15 then
						local t: Tri = { a = a, e1 = b - a, e2 = c - a, n = n, area = area, plane = planeKey(n, n:Dot(a)), room = room }
						table.insert(tris, t)
						planes[t.plane] = planes[t.plane] or {}
						table.insert(planes[t.plane], t)
					end
				end
			end
			em:Destroy()
		end
		task.wait()
	end
	return tris, planes
end

local function onPlane(planes: { [string]: { Tri } }, key: string, q: Vector3): boolean
	for _, t in planes[key] or {} do
		if inTri(t, q) then return true end
	end
	return false
end

-- the plane a world point lies on (within 0.6 along the normal), snapped onto it
local function snap(planes: { [string]: { Tri } }, q: Vector3, n: Vector3): (Vector3?, string?, Vector3?)
	local best, bestD, bestKey, bestN = nil, 0.6, nil, nil
	for key, list in planes do
		local t = list[1]
		if t.n:Dot(n) > 0.95 then
			local dist = t.n:Dot(q - t.a)
			if math.abs(dist) < bestD then
				local p = q - t.n * dist
				if onPlane(planes, key, p) then best, bestD, bestKey, bestN = p, math.abs(dist), key, t.n end
			end
		end
	end
	return best, bestKey, bestN
end

local function card(folder: Instance, name: string, c: CFrame, size: Vector3, face: Enum.NormalId, tex: string, tint: Color3,
	tr: number): Part
	local p = Instance.new("Part")
	-- step each card a hair off the last so overlapping cards never share a plane (no z-fight)
	local k = #folder:GetChildren() % 5
	c += (face == Enum.NormalId.Top and c.UpVector or c.LookVector) * (k * 0.004)
	p.Name, p.Size, p.CFrame, p.Anchored, p.Transparency = name, size, c, true, 1
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	local d = Instance.new("Decal")
	d.Texture, d.Face, d.Color3, d.Transparency = tex, face, tint, tr
	d.Parent = p
	p.Parent = folder
	return p
end

-- OCCLUSION: half the kit meshes are CanQuery=false and shells use Box collision, so workspace raycasts can't tell a
-- visible face from one buried behind a pillar, a cabinet or another wall. Probe the real triangles instead: a part grid
-- picks the parts near the probe, their triangles (EditableMesh, cached per part, bucketed in 4-stud cells) are tested.
local CELL, PCELL = 4, 8
local function ckey(x: number, y: number, z: number): string
	return x .. "," .. y .. "," .. z
end

local function newOccluder(scope: Instance)
	local grid: { [string]: { BasePart } } = {}
	for _, p in scope:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.5 and math.max(p.Size.X, p.Size.Y, p.Size.Z) >= 0.8 then
			local s = p.Size / 2
			local c = p.CFrame
			local e = Vector3.new(
				math.abs(c.RightVector.X) * s.X + math.abs(c.UpVector.X) * s.Y + math.abs(c.LookVector.X) * s.Z,
				math.abs(c.RightVector.Y) * s.X + math.abs(c.UpVector.Y) * s.Y + math.abs(c.LookVector.Y) * s.Z,
				math.abs(c.RightVector.Z) * s.X + math.abs(c.UpVector.Z) * s.Y + math.abs(c.LookVector.Z) * s.Z)
			local lo, hi = (c.Position - e) // PCELL, (c.Position + e) // PCELL
			if (hi.X - lo.X + 1) * (hi.Y - lo.Y + 1) * (hi.Z - lo.Z + 1) <= 20000 then
				for x = lo.X, hi.X do
					for y = lo.Y, hi.Y do
						for z = lo.Z, hi.Z do
							local k = ckey(x, y, z)
							grid[k] = grid[k] or {}
							table.insert(grid[k], p)
						end
					end
				end
			end
		end
	end
	local cache: { [BasePart]: { [string]: { { Vector3 } } } | false } = {}
	local function trisOf(p: MeshPart): { [string]: { { Vector3 } } } | false
		local got = cache[p]
		if got ~= nil then return got end
		local ok, em = pcall(function()
			return AssetService:CreateEditableMeshAsync(Content.fromUri(p.MeshId))
		end)
		if not ok or not em then
			cache[p] = false
			return false
		end
		local scale = p.Size / p.MeshSize
		local cells: { [string]: { { Vector3 } } } = {}
		for _, f in em:GetFaces() do
			local v = em:GetFaceVertices(f)
			local a = p.CFrame:PointToWorldSpace(em:GetPosition(v[1]) * scale)
			local b = p.CFrame:PointToWorldSpace(em:GetPosition(v[2]) * scale)
			local c = p.CFrame:PointToWorldSpace(em:GetPosition(v[3]) * scale)
			local lo, hi = a:Min(b, c) // CELL, a:Max(b, c) // CELL
			if (hi.X - lo.X + 1) * (hi.Y - lo.Y + 1) * (hi.Z - lo.Z + 1) <= 600 then
				local t = { a, b - a, c - a }
				for x = lo.X, hi.X do
					for y = lo.Y, hi.Y do
						for z = lo.Z, hi.Z do
							local k = ckey(x, y, z)
							cells[k] = cells[k] or {}
							table.insert(cells[k], t)
						end
					end
				end
			end
		end
		em:Destroy()
		cache[p] = cells
		return cells
	end
	local function hitTri(t: { Vector3 }, o: Vector3, d: Vector3, len: number): number?
		local pv = d:Cross(t[3])
		local det = t[2]:Dot(pv)
		if math.abs(det) < 1e-9 then return nil end
		local inv = 1 / det
		local tv = o - t[1]
		local u = tv:Dot(pv) * inv
		if u < 0 or u > 1 then return nil end
		local qv = tv:Cross(t[2])
		local v = d:Dot(qv) * inv
		if v < 0 or u + v > 1 then return nil end
		local dist = t[3]:Dot(qv) * inv
		return if dist > 0.012 and dist < len then dist else nil
	end
	local function hitBox(p: BasePart, o: Vector3, d: Vector3, len: number): number?
		local lo = p.CFrame:PointToObjectSpace(o)
		local ld = p.CFrame:VectorToObjectSpace(d)
		local h = p.Size / 2
		local t0, t1 = 0.012, len
		for _, ax in { "X", "Y", "Z" } do
			local oo, dd, hh = (lo :: any)[ax], (ld :: any)[ax], (h :: any)[ax]
			if math.abs(dd) < 1e-9 then
				if math.abs(oo) > hh then return nil end
			else
				local a, b = (-hh - oo) / dd, (hh - oo) / dd
				if a > b then a, b = b, a end
				t0, t1 = math.max(t0, a), math.min(t1, b)
				if t0 > t1 then return nil end
			end
		end
		return t0
	end
	-- the first visible geometry along o -> o + d * len (distance), or nil; any = stop at the first hit found
	return function(o: Vector3, d: Vector3, len: number, any: boolean?): number?
		local e = o + d * len
		local seen = {}
		local best: number? = nil
		local pc = {}
		for _, q in { o, e } do
			local c = q // PCELL
			pc[ckey(c.X, c.Y, c.Z)] = true
		end
		local tc = {}
		for i = 0, 4 do
			local c = (o + d * (len * i / 4)) // CELL
			tc[ckey(c.X, c.Y, c.Z)] = true
		end
		for k in pc do
			for _, p in grid[k] or {} do
				if not seen[p] then
					seen[p] = true
					if not hitBox(p, o, d, len) then
						continue -- the segment misses the part's box: no need to load its mesh
					elseif p:IsA("MeshPart") then
						local cells = trisOf(p)
						if cells then
							for kk in tc do
								for _, t in cells[kk] or {} do
									local h = hitTri(t, o, d, len)
									if h and (not best or h < best) then
										best = h
										if any then return best end
									end
								end
							end
						end
					else
						local h = hitBox(p, o, d, len) -- a plain part's box is its shape (close enough for wedges / cylinders)
						if h and (not best or h < best) then
							best = h
							if any then return best end
						end
					end
				end
			end
		end
		return best
	end
end

type Placed = { pos: Vector3, r: number, kind: string, plane: string? }

local function far(list: { Placed }, pos: Vector3, kind: string, gap: number, r: number): boolean
	for _, e in list do
		local d = (e.pos - pos).Magnitude
		if e.kind == kind and d < gap then return false end
		if d < (e.r + r) * 0.75 then return false end -- no overlapping cards
	end
	return true
end

-- a flat floor spot (blood): colliders / statics under it, flat within 0.15 over the card footprint
local function floorAt(x: number, z: number, top: number, half: number, rp: RaycastParams): Vector3?
	local hit = workspace:Raycast(Vector3.new(x, top, z), Vector3.new(0, -14, 0), rp)
	if not hit or hit.Normal.Y < 0.95 then return nil end
	if hit.Instance:FindFirstAncestor("Props") then return nil end
	for _, o in { Vector3.new(half, 0, 0), Vector3.new(-half, 0, 0), Vector3.new(0, 0, half), Vector3.new(0, 0, -half) } do
		local h2 = workspace:Raycast(Vector3.new(x, top, z) + o, Vector3.new(0, -14, 0), rp)
		if not h2 or math.abs(h2.Position.Y - hit.Position.Y) > 0.15 then return nil end
	end
	return hit.Position
end

function M.place(level: Instance, map: string, skip: (BasePart) -> boolean): { [string]: number }
	local folder = Instance.new("Folder")
	folder.Name = "LookDecals"
	local rng = Random.new(M.SEED[map] or 99)
	local tints = map == "LastStop" and DUSTY or TINT
	-- the level that holds Structure / Buyables / Spawns (build() passes a map root inside it)
	local lvl: Instance? = level
	while lvl and not lvl:FindFirstChild("Structure") do lvl = lvl.Parent end
	if lvl then level = lvl end
	local scope = level:FindFirstChild("Structure") or level
	local old = level:FindFirstChild("LookDecals")
	if old then old:Destroy() end
	local tris, planes = readWalls(scope, skip)
	local blocked = newOccluder(scope)
	-- a wall card is seen only if nothing sits right in front of its centre and corners
	local function wallSeen(cf: CFrame, w: number, h: number): boolean
		local n = cf.LookVector
		for _, o in { Vector3.zero, Vector3.new(w * 0.4, h * 0.4, 0), Vector3.new(-w * 0.4, h * 0.4, 0), Vector3.new(w * 0.4, -h * 0.4, 0),
			Vector3.new(-w * 0.4, -h * 0.4, 0) } do
			if blocked(cf:PointToWorldSpace(o) - n * 0.02, n, 3, true) then return false end -- 3: kit walls are up to 2 thick
		end
		return true
	end
	local total = 0
	local cum = {}
	for i, t in tris do
		total += t.area
		cum[i] = total
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { folder }

	-- keep-clear points (blood): stations, buyables, spawns
	local clear = {}
	for _, f in { "Buyables", "Spawns" } do
		local c = level:FindFirstChild(f)
		for _, p in c and c:GetDescendants() or {} do
			if p:IsA("BasePart") then table.insert(clear, p.Position) end
		end
	end
	for _, n in { "PlayerSpawn", "SafeSpawn" } do
		local s = level:FindFirstChild(n)
		if s and s:IsA("BasePart") then table.insert(clear, s.Position) end
	end
	for _, m in scope:GetDescendants() do
		if m:IsA("Model") and (string.find(m.Name, "^PowerBox") or string.find(m.Name, "^Gunsmith") or string.find(m.Name, "^Vault")
			or string.find(m.Name, "^PowerLever")) then
			table.insert(clear, m:GetPivot().Position)
		end
	end
	local function isClear(pos: Vector3): boolean
		for _, c in clear do
			if (c - pos).Magnitude < M.CLEAR then return false end
		end
		return true
	end

	-- lamps and pipes (soot above lamps, rust under pipes): anchor candidates projected onto the wall behind them
	local lamps, pipes = {}, {}
	local lightRoots = { scope }
	if level:FindFirstChild("Lights") then table.insert(lightRoots, level.Lights) end
	local all = {}
	for _, r in lightRoots do
		for _, d in r:GetDescendants() do table.insert(all, d) end
	end
	for _, d in all do
		if d:IsA("Light") and d.Parent and d.Parent:IsA("BasePart") then
			table.insert(lamps, (d.Parent :: BasePart).Position)
		elseif d:IsA("BasePart") then
			for _, k in PIPES do
				if string.find(d.Name, k) or (d.Parent and string.find(d.Parent.Name, k)) then
					table.insert(pipes, d.Position - Vector3.yAxis * d.Size.Y / 2)
					break
				end
			end
		end
	end

	type Cand = { p: Vector3, n: Vector3, plane: string, room: string, kind: string?, floorY: number?, ceilY: number?, srcY: number? }
	local cands: { Cand } = {}
	local function onRoof(i: Instance): boolean
		local a: Instance? = i
		while a and a ~= scope do
			if string.find(a.Name, "Roof") or string.find(a.Name, "Canopy") or string.find(a.Name, "Concession") then return true end
			a = a.Parent
		end
		return false
	end
	local function context(p: Vector3, n: Vector3): (number?, number?, Vector3?)
		local o = p + n * 0.4
		local dn = workspace:Raycast(o, Vector3.new(0, -40, 0), rp)
		if dn and onRoof(dn.Instance) then dn = nil end -- above a roof deck: nobody walks there (no scuffs, blood, stains)
		local up = workspace:Raycast(o, Vector3.new(0, 40, 0), rp)
		local t = n:Cross(Vector3.yAxis).Unit
		local c1 = workspace:Raycast(o, t * 8, rp)
		local c2 = workspace:Raycast(o, -t * 8, rp)
		local corner: Vector3? = nil -- offset along the wall to the nearest inside corner
		if c1 and (not c2 or c1.Distance <= c2.Distance) then corner = t * c1.Distance
		elseif c2 then corner = -t * c2.Distance end
		return dn and dn.Position.Y, up and up.Position.Y, corner
	end
	-- lamp / pipe anchors first: find the wall right behind them
	local function anchorWall(src: Vector3): (Vector3?, string?, Vector3?)
		for _, dir in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
			local hit = workspace:Raycast(src, dir * 2.5, rp)
			if hit and math.abs(hit.Normal.Y) < 0.2 then
				local p, key, n = snap(planes, hit.Position, hit.Normal)
				if p then return p, key, n end
			end
		end
		return nil
	end
	for _, l in lamps do
		local p, key, n = anchorWall(l)
		if p and key and n then
			table.insert(cands, { p = p, n = n, plane = key, room = "lamp", kind = "soot", srcY = l.Y })
		end
	end
	for i, pp in pipes do
		if i % 3 == 0 then -- a third of the pipe bits: no rust on every bracket
			local p, key, n = anchorWall(pp)
			if p and key and n then
				table.insert(cands, { p = p, n = n, plane = key, room = "pipe", kind = "rust", srcY = pp.Y })
			end
		end
	end
	-- area-weighted random wall points
	local cap = M.CAP[map] or 100
	if total > 0 then
		for i = 1, cap * 25 do
			if i % 400 == 0 then task.wait() end
			local r = rng:NextNumber() * total
			local lo, hi = 1, #cum
			while lo < hi do
				local mid = (lo + hi) // 2
				if cum[mid] < r then lo = mid + 1 else hi = mid end
			end
			local t = tris[lo]
			local u, v = rng:NextNumber(), rng:NextNumber()
			if u + v > 1 then u, v = 1 - u, 1 - v end
			table.insert(cands, { p = t.a + t.e1 * u + t.e2 * v, n = t.n, plane = t.plane, room = t.room })
		end
	end

	local placed: { Placed } = {}
	local perRoom: { [string]: number } = {}
	local perWall: { [string]: number } = {}
	local counts: { [string]: number } = {}
	local function fits(key: string, c: CFrame, w: number, h: number): boolean
		for _, o in { Vector3.new(w / 2, h / 2, 0), Vector3.new(-w / 2, h / 2, 0), Vector3.new(w / 2, -h / 2, 0), Vector3.new(-w / 2, -h / 2, 0) } do
			if not onPlane(planes, key, c:PointToWorldSpace(o)) then return false end
		end
		return true
	end

	-- BLOOD first (Blackwell), so stain cards keep clear of it
	if map == "Blackwell" then
		local nBlood = 0
		local function addFloor(kind: string, pos: Vector3, w: number, l: number, yaw: number): boolean
			-- sit on the VISIBLE floor (tiles / boards can stand proud of the collider top)
			local down = blocked(pos + Vector3.new(0, 1.5, 0), -Vector3.yAxis, 2)
			if down and 1.5 - down > 0.4 then return false end -- something lies on the floor here
			if down then pos = Vector3.new(pos.X, pos.Y + 1.5 - down, pos.Z) end
			-- all four corners on that same visible floor (no card hanging over a step or threshold)
			local cy = CFrame.new(pos) * CFrame.Angles(0, math.rad(yaw), 0)
			for _, o in { Vector3.new(w / 2, 0, l / 2), Vector3.new(-w / 2, 0, l / 2), Vector3.new(w / 2, 0, -l / 2), Vector3.new(-w / 2, 0, -l / 2) } do
				local q = cy:PointToWorldSpace(o * 0.9)
				local dd = blocked(q + Vector3.new(0, 1.5, 0), -Vector3.yAxis, 2)
				if not dd or math.abs((1.5 - dd)) > 0.15 then return false end
			end
			if nBlood >= M.BLOOD_CAP or not isClear(pos) or not far(placed, pos, "blood_" .. kind, M.BLOOD_GAP, math.max(w, l) / 2)
				or blocked(pos + Vector3.new(0, 0.03, 0), Vector3.yAxis, 3, true) then
				return false
			end
			card(folder, "Blood_" .. kind, CFrame.new(pos + Vector3.new(0, 0.035, 0)) * CFrame.Angles(0, math.rad(yaw), 0),
				Vector3.new(w, 0.02, l), Enum.NormalId.Top, id(M.BLOOD[kind]), M.BLOOD_TINT, rng:NextNumber(M.BLOOD_TR[1], M.BLOOD_TR[2]))
			table.insert(placed, { pos = pos, r = math.max(w, l) / 2, kind = "blood_" .. kind })
			nBlood += 1
			counts["blood_" .. kind] = (counts["blood_" .. kind] or 0) + 1
			return true
		end
		local function zoneSpot(z: Model, half: number): Vector3?
			local cf, s = z:GetBoundingBox()
			for _ = 1, 24 do
				local x = cf.X + (rng:NextNumber() - 0.5) * math.max(s.X - 4, 1)
				local zz = cf.Z + (rng:NextNumber() - 0.5) * math.max(s.Z - 4, 1)
				local p = floorAt(x, zz, cf.Y + s.Y / 2 - 0.5, half, rp)
				if p then return p end
			end
			return nil
		end
		-- pool + splat in the rooms where it happened (2 of the 3 padded cells)
		local cells = { "Zone4_cellS0", "Zone4_cellS1", "Zone4_cellS2" }
		table.remove(cells, rng:NextInteger(1, 3))
		local rooms = { "Zone5_scrub", "Zone8_morgue", "Zone5_theatre", "Zone4_ward", cells[1], cells[2] }
		for _, zn in rooms do
			local z = scope:FindFirstChild(zn)
			if z and z:IsA("Model") then
				for _ = 1, 8 do -- a few spots per room: the first may sit on a step or under furniture
					local s = rng:NextNumber(3, 6)
					local p = zoneSpot(z, s / 2)
					if p and addFloor("pool", p, s, s * rng:NextNumber(0.8, 1), rng:NextNumber(0, 360)) then
						for _ = 1, 4 do
							local a = rng:NextNumber(0, math.pi * 2)
							local q = floorAt(p.X + math.cos(a) * 3.5, p.Z + math.sin(a) * 3.5, p.Y + 3, 1.5, rp)
							local ss = rng:NextNumber(2.5, 3.5)
							if q and addFloor("splat", q, ss, ss, rng:NextNumber(0, 360)) then break end
						end
						break
					end
				end
			end
		end
		-- drag smears toward doors and the crashed lift
		local targets = {}
		for _, m in scope:GetDescendants() do
			if m:IsA("Model") and (string.find(m.Name, "^Door%d+_Z") or string.find(m.Name, "^DoorBarricade") or m.Name == "ElevCar_terrazzo_0") then
				table.insert(targets, m)
			end
		end
		table.sort(targets, function(a, b) return a:GetFullName() < b:GetFullName() end)
		local drags = 0
		for _ = 1, 20 do
			if drags >= 5 or #targets == 0 then break end
			local m = table.remove(targets, rng:NextInteger(1, #targets)) :: Model
			local tp = m:GetPivot().Position
			local a = rng:NextNumber(0, math.pi * 2)
			local w, l = rng:NextNumber(3.5, 4.2), rng:NextNumber(6, 8)
			local d = math.max(M.CLEAR + 0.5, l / 2 + rng:NextNumber(1.5, 3)) -- ends 1.5+ studs short of the door leaf
			local p = floorAt(tp.X + math.cos(a) * d, tp.Z + math.sin(a) * d, tp.Y + 4, 1.5, rp)
			if p and addFloor("drag", p, w, l, math.deg(math.atan2(-(tp.X - p.X), -(tp.Z - p.Z)))) then drags += 1 end
		end
		-- one by the grand stair heap
		for _ = 1, 12 do
			local p = floorAt(rng:NextNumber(-6, 6), rng:NextNumber(8, 13), 6, 1.5, rp)
			local ss = rng:NextNumber(2.5, 3.5)
			if p and addFloor("splat", p, ss, ss, rng:NextNumber(0, 360)) then break end
		end
		-- wall splats beside broken doors / barricades, 3-5 studs up
		local walls = 0
		local broken = {}
		for _, m in scope:GetDescendants() do
			if m:IsA("Model") and (string.find(m.Name, "^DoorBarricade") or string.find(m.Name, "^DoorBoards")) then
				table.insert(broken, m)
			end
		end
		for _, c in cands do
			if walls >= 3 or nBlood >= M.BLOOD_CAP then break end
			if not c.kind then
				for _, m in broken do
					do
						local tp = m:GetPivot().Position
						local flat = Vector3.new(c.p.X - tp.X, 0, c.p.Z - tp.Z).Magnitude
						if flat > 2.5 and flat < 6 then
							local fy, _, _ = context(c.p, c.n)
							if fy and c.p.Y - fy > 3 and c.p.Y - fy < 5 and isClear(c.p) then
								local s = rng:NextNumber(2.5, 3.5)
								local cf = CFrame.lookAt(c.p + c.n * 0.03, c.p + c.n * 2) * CFrame.Angles(0, 0, rng:NextNumber(0, math.pi * 2))
								if fits(c.plane, cf, s, s) and far(placed, c.p, "blood_wall", M.BLOOD_GAP, s / 2) and wallSeen(cf, s, s) then
									card(folder, "Blood_wall", cf, Vector3.new(s, s, 0.02), Enum.NormalId.Front, id(M.BLOOD.splat),
										M.BLOOD_TINT, rng:NextNumber(M.BLOOD_TR[1], M.BLOOD_TR[2]))
									table.insert(placed, { pos = c.p, r = s / 2, kind = "blood_wall", plane = c.plane })
									walls += 1
									nBlood += 1
									counts.blood_wall = (counts.blood_wall or 0) + 1
								end
							end
							break
						end
					end
				end
			end
		end
	end

	-- STAINS
	local nStain = 0
	for i, c in cands do
		if nStain >= cap then break end
		if i % 300 == 0 then task.wait() end
		local room = c.room
		if ((perRoom[room] or 0) < (M.ROOM_CAP[map] or 6) or room == "lamp" or room == "pipe") and (perWall[c.plane] or 0) < M.WALL_CAP then
			local floorY, ceilY, corner = context(c.p, c.n)
			local kind = c.kind
			if kind and (counts[kind] or 0) >= math.floor(cap * M.TYPE_SHARE[kind]) then kind = nil; floorY = nil end
			if floorY and not kind then
				local h = c.p.Y - floorY
				local opts = {}
				local function typeOk(k: string): boolean
					return (counts[k] or 0) < math.max(1, math.floor(cap * M.TYPE_SHARE[k]))
				end
				if h < 1.3 and typeOk("scuff") then table.insert(opts, { "scuff", 3 }) end
				if corner and (h < 3 or (ceilY and ceilY - c.p.Y < 3)) and typeOk("mould") then table.insert(opts, { "mould", 3 }) end
				if ceilY and ceilY - c.p.Y < 2.2 and typeOk("damp") then table.insert(opts, { "damp", 3 }) end
				if h > 2 and (not ceilY or ceilY - c.p.Y > 2) and typeOk("tide") then table.insert(opts, { "tide", 0.35 }) end
				if h > 2.5 and typeOk("fade") then table.insert(opts, { "fade", 0.3 }) end
				if h > 0.8 and h < 5 and typeOk("splash") then table.insert(opts, { "splash", 0.6 }) end
				local sum = 0
				for _, o in opts do sum += o[2] end
				local r = rng:NextNumber() * sum
				for _, o in opts do
					r -= o[2]
					if r <= 0 then kind = o[1]; break end
				end
			end
			if kind and floorY then
				local ty = TYPES[kind]
				local w = rng:NextNumber(ty[1][1], ty[1][2])
				local h = ty[2] and rng:NextNumber(ty[2][1], ty[2][2]) or w * rng:NextNumber(0.8, 1.15)
				local centre = c.p
				if kind == "damp" and ceilY then centre = Vector3.new(c.p.X, ceilY - 0.1 - h / 2, c.p.Z)
				elseif kind == "scuff" then centre = Vector3.new(c.p.X, floorY + 0.15 + h / 2, c.p.Z)
				elseif kind == "soot" and c.srcY then centre = Vector3.new(c.p.X, c.srcY + 0.2 + h / 2, c.p.Z)
				elseif kind == "rust" and c.srcY then centre = Vector3.new(c.p.X, c.srcY - 0.05 - h / 2, c.p.Z)
				elseif kind == "mould" then
					local base = c.p
					if corner then base = c.p + corner - corner.Unit * (w / 2 + 0.1) end -- tucked into the corner
					centre = base
					if ceilY and ceilY - c.p.Y < 3 then centre = Vector3.new(base.X, ceilY - 0.1 - h / 2, base.Z)
					else centre = Vector3.new(base.X, floorY + 0.1 + h / 2, base.Z) end
				end
				local rot = ty[3] and rng:NextNumber(0, math.pi * 2) or 0
				local cf = CFrame.lookAt(centre + c.n * 0.03, centre + c.n * 2) * CFrame.Angles(0, 0, rot)
				local rad = math.max(w, h) / 2
				if far(placed, centre, kind, M.SAME_GAP, rad) and fits(c.plane, cf, w, h) and wallSeen(cf, w, h) then
					local tlist = ty[4]
					local tint = tints[tlist[rng:NextInteger(1, #tlist)]]
					card(folder, "Stain_" .. kind, cf, Vector3.new(w, h, 0.02), Enum.NormalId.Front, id(M.IMAGES[kind]), tint,
						rng:NextNumber(ty[5][1], ty[5][2]))
					table.insert(placed, { pos = centre, r = rad, kind = kind, plane = c.plane })
					perRoom[room] = (perRoom[room] or 0) + 1
					perWall[c.plane] = (perWall[c.plane] or 0) + 1
					counts[kind] = (counts[kind] or 0) + 1
					nStain += 1
				end
			end
		end
	end
	folder:SetAttribute("Cards", nStain)
	folder.Parent = level
	counts.total = nStain
	return counts
end

return M
