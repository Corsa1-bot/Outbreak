-- Build-time clean-up of an optic kit's part specs (Shared/Modules/AttachModels.kitOptic), by class (user 2026-12-08:
-- "the scopes have mesh glitches ... mainly on the edges of the scope"). The kits stay as authored.
--  1. Faceted rings: a bell rim, eye cup or tube ring authored as 6-12 flat staves read as a hexagon / octagon with
--     corners standing off the round tube. Every CLOSED ring of equal block staves round one axis is rebuilt with
--     RING_SEGS staves on the same radius, thickness and length (an arc of staves gets the same step).
--  2. Z-fighting: two parts of a different look with a same-facing face in one plane (within COPLANAR) and overlapping,
--     or two concentric cylinder walls on one radius. The smaller part (never the glass) is made proud by PROUD.
-- Spec = { name, size, cf, color, material?, transparency?, shape? (Enum.PartType; nil = block), mesh? }
local OpticTidy = {}

local RING_SEGS = 24
local MAX_STEP = math.rad(15) -- (an arc's staves get at most this step)
local COPLANAR = 0.0018 -- (kit studs, times k; screw heads sat 0.0012 off the base top)
local PROUD = 0.0025

local function isBlock(s): boolean
	return s.shape == nil and s.mesh == nil
end
local function isCyl(s): boolean
	return s.shape == Enum.PartType.Cylinder and s.mesh == nil
end
local function vol(s): number
	return s.size.X * s.size.Y * s.size.Z
end
local function axes(s)
	local cf, z = s.cf, s.size
	return { { dir = cf.RightVector, size = z.X, key = "X" }, { dir = cf.UpVector, size = z.Y, key = "Y" },
		{ dir = cf.LookVector, size = z.Z, key = "Z" } }
end
local function withSize(v: Vector3, key: string, value: number): Vector3
	return Vector3.new(key == "X" and value or v.X, key == "Y" and value or v.Y, key == "Z" and value or v.Z)
end
local function copy(s)
	local t = {}
	for key, v in s do
		t[key] = v
	end
	return t
end

-- 1. rings ------------------------------------------------------------------------------------------------------
-- circumcentre of three points (nil when they are in a line)
local function circumcentre(a: Vector3, b: Vector3, c: Vector3): Vector3?
	local ab, ac = b - a, c - a
	local n = ab:Cross(ac)
	local nn = n:Dot(n)
	if nn < 1e-14 then
		return nil
	end
	return a + (n:Cross(ab) * ac:Dot(ac) + ac:Cross(n) * ab:Dot(ab)) / (2 * nn)
end

local function ringOf(group)
	local n = #group
	local s1 = group[1]
	for _, s in group do
		if (s.size - s1.size).Magnitude > 1e-4 then
			return nil
		end
	end
	local pts = {}
	for i, s in group do
		pts[i] = s.cf.Position
	end
	-- the ring axis: one of the first stave's axes that every stave shares, with the centres in one plane across it
	local axis, axisKey
	for _, a in axes(s1) do
		local ok = true
		for _, s in group do
			local shared = false
			for _, b in axes(s) do
				if math.abs(b.dir:Dot(a.dir)) > 0.999 then
					shared = true
				end
			end
			if not shared or math.abs((s.cf.Position - pts[1]):Dot(a.dir)) > 0.002 then
				ok = false
				break
			end
		end
		if ok then
			axis, axisKey = a.dir, a.key
			break
		end
	end
	if not axis then
		return nil
	end
	-- centre from three spread staves; all staves on one radius
	local centre = circumcentre(pts[1], pts[1 + n // 3], pts[1 + (2 * n) // 3])
	if not centre then
		return nil
	end
	local r = (pts[1] - centre).Magnitude
	if r < 1e-4 then
		return nil
	end
	for _, p in pts do
		if math.abs((p - centre).Magnitude - r) > r * 0.06 then
			return nil
		end
	end
	-- the stave's radial (thinnest-to-centre) and tangential axes
	local out = (pts[1] - centre).Unit
	local radial, tangential
	for _, a in axes(s1) do
		if a.key ~= axisKey then
			if math.abs(a.dir:Dot(out)) > 0.9 then
				radial = a
			elseif math.abs(a.dir:Dot(out)) < 0.2 then
				tangential = a
			end
		end
	end
	if not radial or not tangential then
		return nil
	end
	-- angles round the axis
	local u = out
	local v = axis:Cross(u)
	local ang = {}
	for i, p in pts do
		local d = p - centre
		ang[i] = math.atan2(d:Dot(v), d:Dot(u)) % (2 * math.pi)
	end
	table.sort(ang)
	local gap, gapAt = 0, n
	for i = 1, n do
		local nxt = i == n and ang[1] + 2 * math.pi or ang[i + 1]
		if nxt - ang[i] > gap then
			gap, gapAt = nxt - ang[i], i
		end
	end
	local full = gap <= 1.6 * (2 * math.pi / n)
	return { centre = centre, axis = axis, u = u, r = r, radial = radial, tangential = tangential, full = full,
		start = full and 0 or ang[gapAt % n + 1], span = full and 2 * math.pi or 2 * math.pi - gap }
end

function OpticTidy.roundRings(specs)
	local groups, order = {}, {}
	for i, s in specs do
		local base = isBlock(s) and s.name:match("^(.-)%d+$")
		if base and base ~= "" then
			if not groups[base] then
				groups[base] = {}
				table.insert(order, base)
			end
			table.insert(groups[base], i)
		end
	end
	local drop, add = {}, {}
	for _, base in order do
		local idx = groups[base]
		if #idx >= 5 then
			local group = {}
			for _, i in idx do
				table.insert(group, specs[i])
			end
			local ring = ringOf(group)
			if ring then
				local n = #group
				local outerR = ring.r + ring.radial.size / 2
				-- closed: the staves meet (spaced ridges keep their look)
				local need = 2 * outerR * math.tan(ring.span / (ring.full and n or math.max(n - 1, 1)) / 2)
				local m = if ring.full then RING_SEGS else math.ceil(ring.span / MAX_STEP) + 1
				if ring.tangential.size >= need * 0.85 and m > n then
					local step = ring.full and 2 * math.pi / m or ring.span / (m - 1)
					local width = 2 * outerR * math.tan(step / 2) * 1.02
					-- stave 1 turned into each slot: same depth, length and look, the new width
					local s1 = group[1]
					local v = ring.axis:Cross(ring.u)
					local d1 = s1.cf.Position - ring.centre
					local a1 = math.atan2(d1:Dot(v), d1:Dot(ring.u))
					for j = 0, m - 1 do
						local a = ring.start + step * j
						local turn = CFrame.new(ring.centre) * CFrame.fromAxisAngle(ring.axis, a - a1) * CFrame.new(-ring.centre)
						local t = copy(s1)
						t.name = base .. (j + 1)
						t.ring = base -- (a ring moves as one: OpticTidy.unfight)
						t.cf = turn * s1.cf
						t.size = withSize(s1.size, ring.tangential.key, width)
						table.insert(add, t)
					end
					for _, i in idx do
						drop[i] = true
					end
				end
			end
		end
	end
	local out = {}
	for i, s in specs do
		if not drop[i] then
			table.insert(out, s)
		end
	end
	for _, t in add do
		table.insert(out, t)
	end
	return out
end

-- 2. z-fighting ---------------------------------------------------------------------------------------------------
local function faces(s)
	local out = {}
	for i, a in axes(s) do
		if isBlock(s) or (isCyl(s) and i == 1) then
			for _, sg in { 1, -1 } do
				table.insert(out, { n = a.dir * sg, c = s.cf.Position + a.dir * sg * a.size / 2, key = a.key, sg = sg })
			end
		end
	end
	return out
end
local function ext(s, dir: Vector3): number
	local cf, z = s.cf, s.size
	return math.abs(cf.RightVector:Dot(dir)) * z.X / 2 + math.abs(cf.UpVector:Dot(dir)) * z.Y / 2
		+ math.abs(cf.LookVector:Dot(dir)) * z.Z / 2
end
local function look(s): string
	return tostring(s.color) .. tostring(s.material) .. tostring(s.transparency or 0)
end

-- grow s on one face (key, sign) by d, the opposite face staying put
local function grow(s, key: string, sg: number, d: number)
	local dir = key == "X" and s.cf.RightVector or key == "Y" and s.cf.UpVector or s.cf.LookVector
	local cur = key == "X" and s.size.X or key == "Y" and s.size.Y or s.size.Z
	s.size = withSize(s.size, key, cur + d)
	s.cf = s.cf + dir * sg * d / 2
end

-- grow s, or every stave of its ring by the same amount (the box overlap test hits only some staves of a ring: growing
-- just those notched the RedDot eye ring like a castle wall, review 2026-12-08)
local function growAll(specs, s, key: string, sg: number, d: number)
	if not s.ring then
		grow(s, key, sg, d)
		return
	end
	for _, o in specs do
		if o.ring == s.ring then
			grow(o, key, sg, d)
		end
	end
end

local function pass(specs, k: number, tol: number, proud: number): number
	local fixed = 0
	for i = 1, #specs do
		for j = i + 1, #specs do
			local a, b = specs[i], specs[j]
			if (a.transparency or 0) >= 1 or (b.transparency or 0) >= 1 or look(a) == look(b) then
				continue
			end
			if (a.cf.Position - b.cf.Position).Magnitude > (a.size.Magnitude + b.size.Magnitude) / 2 then
				continue
			end
			local ga, gb = (a.transparency or 0) > 0, (b.transparency or 0) > 0
			for _, fa in faces(a) do
				for _, fb in faces(b) do
					if fa.n:Dot(fb.n) < 0.9995 then
						continue
					end
					local off = (fa.c - fb.c):Dot(fa.n) -- (a's face ahead of b's by this)
					if math.abs(off) >= tol then
						continue
					end
					local overlap = true
					for _, ax in axes(a) do
						if math.abs(ax.dir:Dot(fa.n)) < 0.5
							and ext(a, ax.dir) + ext(b, ax.dir) - math.abs((b.cf.Position - a.cf.Position):Dot(ax.dir)) < 0.0008 * k then
							overlap = false
						end
					end
					if overlap then
						-- the part that moves: never the glass (a lens between two gaskets would only swap fights), else the smaller
						local moveA = if ga ~= gb then gb else vol(a) <= vol(b)
						if moveA then
							growAll(specs, a, fa.key, fa.sg, proud - off)
						else
							growAll(specs, b, fb.key, fb.sg, proud + off)
						end
						fixed += 1
					end
				end
			end
			-- concentric cylinder walls on one radius: the smaller one's wall goes out by PROUD
			if isCyl(a) and isCyl(b) and math.abs(a.cf.RightVector:Dot(b.cf.RightVector)) > 0.9995 then
				local off = b.cf.Position - a.cf.Position
				local axial = off:Dot(a.cf.RightVector)
				local radial = (off - a.cf.RightVector * axial).Magnitude
				local ra, rb = math.min(a.size.Y, a.size.Z) / 2, math.min(b.size.Y, b.size.Z) / 2
				if radial < 0.0005 * k and math.abs(ra - rb) < tol and math.abs(axial) < (a.size.X + b.size.X) / 2 - 0.001 * k then
					local small, other = if vol(a) <= vol(b) then a else b, if vol(a) <= vol(b) then rb else ra
					local dia = (other + proud) * 2
					small.size = Vector3.new(small.size.X, dia, dia)
					fixed += 1
				end
			end
		end
	end
	return fixed
end

-- passes until nothing fights (a fix can line a part up with a third one)
function OpticTidy.unfight(specs, k: number): number
	local total = 0
	for _ = 1, 4 do
		local n = pass(specs, k, COPLANAR * k, PROUD * k)
		total += n
		if n == 0 then
			break
		end
	end
	return total
end

return OpticTidy
