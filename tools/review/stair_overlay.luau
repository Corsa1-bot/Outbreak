--!nocheck
-- Stair overlay scan (user 2026-12-14, "AGAIN": a Blackwell stair read as "duplicated and lifted"). READ-ONLY. Paste the
-- whole file into one execute_luau call: in Edit (the saved place), and in a Play Client while the thing you test is up
-- (a boss telegraph, a client FX layer, a service-built part). For every flight it finds the real tread line (down-rays
-- onto the tread meshes only), then lists every OTHER visible surface 0.15..LIFT over those treads: a doubled / lifted
-- slab, a ramp or collider left visible or textured, a level FX strip or disc laid from the top of a flight (the boss
-- charge / throw lanes were one level strip: fixed in Boss/Kit.groundLine), a floor sheet, a stray copy. Meshes are read
-- with EditableMesh (render triangles, centroids of faces that face up or down); queryable parts by ray; the rest by box.
-- Rails, balusters and newels are the flight's own models and are skipped. Prints "STAIR CLEAN" or one line per hit.
local CFG = {
	-- one row per flight family: model name prefix + the tread model's pattern (Blackwell kit: <Name>_terrazzo_0)
	flights = {
		{ prefix = "GrandStair_", tread = "_terrazzo_" },
		{ prefix = "GrandDescent_", tread = "_terrazzo_" },
		{ prefix = "SubBStair_", tread = "_terrazzo_" },
	},
	own = { "^DescentBands_" }, -- extra models that belong to a flight (the wall bands beside the descent)
	lift = 2.5, -- a surface this far above the tread line is a hit
	minLift = 0.15, -- below this it is the tread's own nosing / a decal
	minHits = 3, -- face centroids (or columns) before a part counts: one stray wall-edge face is not a slab
	skip = { "Zombies", "Gibs", "Characters" }, -- live actors (Play)
}

local AssetService = game:GetService("AssetService")
local hits = {}
local function hit(s)
	table.insert(hits, s)
	print("[stair] " .. s)
end

local function visible(p: BasePart): (boolean, string)
	if p.Transparency < 0.95 then
		return true, "solid"
	end
	for _, c in p:GetChildren() do
		if (c:IsA("Texture") or c:IsA("Decal")) and c.Transparency < 0.95 then
			return true, "textured-invisible"
		end
		if c:IsA("SurfaceAppearance") then
			return true, "surfaceappearance-invisible"
		end
	end
	return false, ""
end

local function aabb(cf: CFrame, size: Vector3): (Vector3, Vector3)
	local s = size / 2
	local r, u, l = cf.RightVector * s.X, cf.UpVector * s.Y, cf.LookVector * s.Z
	local e = Vector3.new(
		math.abs(r.X) + math.abs(u.X) + math.abs(l.X),
		math.abs(r.Y) + math.abs(u.Y) + math.abs(l.Y),
		math.abs(r.Z) + math.abs(u.Z) + math.abs(l.Z)
	)
	return cf.Position - e, cf.Position + e
end

local function skipped(inst: Instance): boolean
	local cam = workspace.CurrentCamera
	if cam and inst:IsDescendantOf(cam) then
		return true
	end
	for _, name in CFG.skip do
		local f = workspace:FindFirstChild(name)
		if f and inst:IsDescendantOf(f) then
			return true
		end
	end
	local m = inst:FindFirstAncestorWhichIsA("Model")
	return m ~= nil and m:FindFirstChildOfClass("Humanoid") ~= nil
end

-- render triangles of a mesh in world space (nil if EditableMesh can't read it, e.g. on a client)
local meshCache = {}
local function triangles(p: MeshPart)
	local c = meshCache[p.MeshId]
	if c == nil then
		local ok, em = pcall(function()
			return AssetService:CreateEditableMeshAsync(Content.fromUri(p.MeshId))
		end)
		if ok and em then
			local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
			for _, v in em:GetVertices() do
				local q = em:GetPosition(v)
				lo, hi = lo:Min(q), hi:Max(q)
			end
			local list = {}
			for _, f in em:GetFaces() do
				local t = em:GetFaceVertices(f)
				if #t >= 3 then
					table.insert(list, { em:GetPosition(t[1]), em:GetPosition(t[2]), em:GetPosition(t[3]) })
				end
			end
			c = { lo = lo, ext = (hi - lo):Max(Vector3.one * 1e-3), t = list }
			em:Destroy()
		else
			c = false
		end
		meshCache[p.MeshId] = c
	end
	return c or nil
end

local map = workspace:FindFirstChild("Map") or workspace
local all = {}
for _, d in workspace:GetDescendants() do
	if d:IsA("BasePart") and not d:IsA("Terrain") and not skipped(d) then
		table.insert(all, d)
	end
end

local nFlights, nCols = 0, 0
for _, fam in CFG.flights do
	local treads, own = {}, {}
	for _, m in map:GetDescendants() do
		if m:IsA("Model") then
			local mine = string.sub(m.Name, 1, #fam.prefix) == fam.prefix
			for _, pat in CFG.own do
				mine = mine or string.find(m.Name, pat) ~= nil
			end
			if mine then
				for _, p in m:GetDescendants() do
					if p:IsA("BasePart") then
						own[p] = true
						if string.sub(m.Name, 1, #fam.prefix) == fam.prefix and string.find(m.Name, fam.tread, 1, true) then
							table.insert(treads, p)
						end
					end
				end
			end
		end
	end
	if #treads == 0 then
		continue
	end
	nFlights += 1
	local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, p in treads do
		local a, b = aabb(p.CFrame, p.Size)
		lo, hi = lo:Min(a), hi:Max(b)
	end
	-- tread line: the top tread surface per 1-stud column (rays onto the tread meshes only)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = treads
	local grid = {}
	for x = math.floor(lo.X), math.ceil(hi.X) do
		for z = math.floor(lo.Z), math.ceil(hi.Z) do
			local r = workspace:Raycast(Vector3.new(x + 0.5, hi.Y + 5, z + 0.5), Vector3.new(0, -(hi.Y - lo.Y + 10), 0), rp)
			if r then
				grid[x * 100000 + z] = r.Position.Y
				nCols += 1
			end
		end
	end
	-- interior columns only (all 8 neighbours are tread too): walls, portals and decals that hug the
	-- flight's edge give a few stray upward faces there; a lifted copy covers the flight itself
	local function tread(x: number, z: number): number?
		local cx, cz = math.floor(x), math.floor(z)
		for dx = -1, 1 do
			for dz = -1, 1 do
				if grid[(cx + dx) * 100000 + cz + dz] == nil then
					return nil
				end
			end
		end
		return grid[cx * 100000 + cz]
	end
	for _, p in all do
		if own[p] then
			continue
		end
		local vis, why = visible(p)
		if not vis then
			continue
		end
		local a, b = aabb(p.CFrame, p.Size)
		if a.X > hi.X or b.X < lo.X or a.Z > hi.Z or b.Z < lo.Z or a.Y > hi.Y + CFG.lift or b.Y < lo.Y then
			continue
		end
		local n, worst, how = 0, 0, "box"
		local T = p:IsA("MeshPart") and triangles(p)
		if T then
			how = "mesh"
			local function at(q)
				return p.CFrame * (((q - T.lo) / T.ext - Vector3.one * 0.5) * p.Size)
			end
			for _, t in T.t do
				local A, B, C = at(t[1]), at(t[2]), at(t[3])
				local nrm = (B - A):Cross(C - A)
				if nrm.Magnitude > 1e-6 and math.abs(nrm.Unit.Y) > 0.3 then
					local q = (A + B + C) / 3
					local y = tread(q.X, q.Z)
					if y and q.Y - y > CFG.minLift and q.Y - y < CFG.lift then
						n += 1
						worst = math.max(worst, q.Y - y)
					end
				end
			end
		else
			local one = RaycastParams.new()
			one.FilterType = Enum.RaycastFilterType.Include
			one.FilterDescendantsInstances = { p }
			how = p.CanQuery and "ray" or "box"
			for x = math.floor(math.max(a.X, lo.X)), math.floor(math.min(b.X, hi.X)) do
				for z = math.floor(math.max(a.Z, lo.Z)), math.floor(math.min(b.Z, hi.Z)) do
					local y = tread(x, z)
					if y then
						local dy
						if p.CanQuery then
							local r = workspace:Raycast(Vector3.new(x + 0.5, y + CFG.lift, z + 0.5), Vector3.new(0, -(CFG.lift - CFG.minLift), 0), one)
							dy = r and r.Position.Y - y
						elseif a.Y < y + CFG.lift and b.Y > y + CFG.minLift then
							dy = math.max(CFG.minLift, a.Y - y)
						end
						if dy then
							n += 1
							worst = math.max(worst, dy)
						end
					end
				end
			end
		end
		if n >= CFG.minHits then
			hit(string.format("%s flight: %s %s size %.1f,%.1f,%.1f @ %.1f,%.1f,%.1f T=%.2f %s, %d %s samples up to %.2f over the treads",
				fam.prefix, p:GetFullName(), p.ClassName, p.Size.X, p.Size.Y, p.Size.Z, p.Position.X, p.Position.Y, p.Position.Z,
				p.Transparency, why, n, how, worst))
		end
	end
	-- flat particle sheets laid over the flight (a mist / haze sheet cuts the treads with a hard straight edge)
	for _, e in workspace:GetDescendants() do
		if e:IsA("ParticleEmitter") and e.Orientation == Enum.ParticleOrientation.VelocityPerpendicular and e.Parent:IsA("BasePart") then
			local h = e.Parent
			local reach = 0
			for _, k in e.Size.Keypoints do
				reach = math.max(reach, (k.Value + k.Envelope) / 2)
			end
			local a, b = aabb(h.CFrame, h.Size + Vector3.new(2 * reach, 0, 2 * reach))
			local rise = e.Speed.Max * e.Lifetime.Max
			local over = 0
			for x = math.floor(math.max(a.X, lo.X)), math.floor(math.min(b.X, hi.X)) do
				for z = math.floor(math.max(a.Z, lo.Z)), math.floor(math.min(b.Z, hi.Z)) do
					local y = tread(x, z)
					if y and b.Y + rise > y + CFG.minLift and a.Y < y + CFG.lift then
						over += 1
					end
				end
			end
			if over >= CFG.minHits then
				hit(string.format("%s flight: flat particle sheet %s (%s) box y %.1f..%.1f + rise %.1f over %d tread columns",
					fam.prefix, h:GetFullName(), e.Name, a.Y, b.Y, rise, over))
			end
		end
	end
	task.wait()
end

local summary = string.format("STAIR %s: %d hits over %d flights (%d tread columns)", #hits == 0 and "CLEAN" or "HITS", #hits,
	nFlights, nCols)
print(summary)
return summary .. (#hits > 0 and ("\n" .. table.concat(hits, "\n")) or "")
