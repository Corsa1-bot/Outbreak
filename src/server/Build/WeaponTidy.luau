-- Build-time clean-up of a weapon model's primitive parts, by class (user 2026-11-29: "extended edges", z-fighting
-- and parts poking out on the knife, Firebreak, Sovereign, Knuckler, Pistol, Ripsaw, Rattler, Vandal, Warden, Grinder
-- (MG), Hammer). Runs on every weapon BuildModels makes; the kits stay as authored.
--  1. Trims: a thin strip (bevel, edge, spine, rail, band) laid on a bigger part is cut back at each end to where the
--     part under it ends, so it never sticks out past the body as a loose lip or spike.
--  2. Z-fighting: two parts with a same-facing face in the same plane and overlapping: the smaller one is made a hair
--     thicker along that face's axis so it sits proud instead of flickering.
local WeaponTidy = {}

local THIN = 0.04 -- a trim's thinnest side is at most this (studs, gun space)
local LONG = 2.5 -- and its longest at least this many times its thinnest
local REACH = 0.0035 -- how far past its host a trim may end (a bevel's own lip)
local STEPS = 40
local COPLANAR = 0.0015
local PROUD = 0.004 -- total thickness added to the smaller of two z-fighting parts

local function block(p: BasePart): boolean
	return p:IsA("Part") and p.Shape == Enum.PartType.Block and p:FindFirstChildOfClass("SpecialMesh") == nil
end

local function volume(p: BasePart): number
	return p.Size.X * p.Size.Y * p.Size.Z
end

-- point x inside part q's box grown by g on every side?
local function inside(q: BasePart, x: Vector3, g: number): boolean
	local l = q.CFrame:PointToObjectSpace(x)
	local h = q.Size / 2
	if q:IsA("Part") and (q.Shape == Enum.PartType.Cylinder or q:FindFirstChildOfClass("SpecialMesh")) then
		-- round parts: a cylinder along X (Roblox) or a ball; test the round cross-section, not the box corners
		local mesh = q:FindFirstChildOfClass("SpecialMesh")
		local ball = q.Shape == Enum.PartType.Ball or (mesh and mesh.MeshType == Enum.MeshType.Sphere)
		if ball then
			return (l / h).Magnitude <= 1 + g / math.min(h.X, h.Y, h.Z)
		end
		local r = math.min(h.Y, h.Z)
		return math.abs(l.X) <= h.X + g and Vector2.new(l.Y, l.Z).Magnitude <= r + g
	end
	return math.abs(l.X) <= h.X + g and math.abs(l.Y) <= h.Y + g and math.abs(l.Z) <= h.Z + g
end

local function axes(p: BasePart)
	local cf, s = p.CFrame, p.Size
	return {
		{ dir = cf.RightVector, size = s.X, key = "X" },
		{ dir = cf.UpVector, size = s.Y, key = "Y" },
		{ dir = cf.LookVector, size = s.Z, key = "Z" },
	}
end

local function setSize(p: BasePart, key: string, value: number)
	p.Size = Vector3.new(key == "X" and value or p.Size.X, key == "Y" and value or p.Size.Y, key == "Z" and value or p.Size.Z)
end

-- 1. trims
local function clipTrims(parts: { BasePart }): number
	local n = 0
	for _, p in parts do
		if block(p) then
			local ax = axes(p)
			table.sort(ax, function(a, b)
				return a.size < b.size
			end)
			local thin, long = ax[1], ax[3]
			-- edge highlights count however short (the Hawk's bit edge is a chain of 0.05 strips whose end ones overhung the
			-- bit's corners; user 2026-11-30: the white edge must follow the blade's outline)
			local edgeStrip = p:GetAttribute("Slot") == "BladeEdge" and long.size > 0.03
			-- a guard bar is a body of its own, not a strip laid on one: cut back to the handle it left the knife's ball
			-- tips floating off both ends (user 2026-12-01: "floating balls without the connection on each side")
			local guard = p.Name == "CrossGuard"
			if not guard and thin.size <= THIN and long.size >= LONG * thin.size and (long.size > 0.06 or edgeStrip) then
				local hosts = {}
				for _, q in parts do
					if q ~= p and volume(q) > volume(p) then
						table.insert(hosts, q)
					end
				end
				local g = thin.size / 2 + REACH
				local function covered(x: Vector3): boolean
					for _, q in hosts do
						if inside(q, x, g) then
							return true
						end
					end
					return false
				end
				-- a trim at all: most of its centre line lies on a bigger part
				local on = 0
				for k = 0, STEPS do
					if covered(p.Position + long.dir * long.size * (k / STEPS - 0.5)) then
						on += 1
					end
				end
				if on >= STEPS * 0.5 and on <= STEPS then
					-- walk in from each end to the first covered point
					local cut = { 0, 0 }
					for e, sgn in { 1, -1 } do
						for k = 0, STEPS // 2 do
							local t = long.size / 2 - long.size * k / STEPS
							if covered(p.Position + long.dir * sgn * t) then
								cut[e] = long.size * k / STEPS
								break
							end
						end
					end
					if cut[1] + cut[2] > 0 and cut[1] + cut[2] < long.size * 0.5 then
						local cf = p.CFrame
						setSize(p, long.key, long.size - cut[1] - cut[2])
						p.CFrame = cf + long.dir * (cut[2] - cut[1]) / 2
						n += 1
					end
				end
			end
		end
	end
	return n
end

-- 2. z-fighting
local function unfight(parts: { BasePart }): number
	local n = 0
	for i = 1, #parts do
		local a = parts[i]
		if block(a) then
			for j = i + 1, #parts do
				local b = parts[j]
				if block(b) and (a.Color ~= b.Color or a.Material ~= b.Material)
					and (a.Position - b.Position).Magnitude < (a.Size.Magnitude + b.Size.Magnitude) / 2 then
					local done = false
					for _, fa in axes(a) do
						for _, fb in axes(b) do
							if not done and math.abs(fa.dir:Dot(fb.dir)) > 0.9995 then
								for _, sa in { 1, -1 } do
									for _, sb in { 1, -1 } do
										if not done and fa.dir:Dot(fb.dir) * sa * sb > 0 then
											local pa = a.Position + fa.dir * sa * fa.size / 2
											local pb = b.Position + fb.dir * sb * fb.size / 2
											if math.abs((pa - pb):Dot(fa.dir)) < COPLANAR then
												-- the faces overlap in their plane?
												local overlap = true
												for _, other in axes(a) do
													if math.abs(other.dir:Dot(fa.dir)) < 0.5 then
														local ext = 0
														for _, bb in axes(b) do
															ext += math.abs(bb.dir:Dot(other.dir)) * bb.size / 2
														end
														if other.size / 2 + ext - math.abs((b.Position - a.Position):Dot(other.dir)) < 0.004 then
															overlap = false
														end
													end
												end
												if overlap then
													local small, f = a, fa
													if volume(b) < volume(a) then
														small, f = b, fb
													end
													setSize(small, f.key, f.size + PROUD)
													done = true
													n += 1
												end
											end
										end
									end
								end
							end
						end
					end
				end
			end
		end
	end
	return n
end

-- Shapes boxes can't make cleanly, per weapon (run before the class passes). Model space = gun space (built at identity).
local function wedge(name: string, like: BasePart, a: Vector3, b: Vector3, c: Vector3, thick: Vector3): WedgePart
	-- right triangle a (the right angle), b, c in a plane; thick = the plane's normal * thickness
	local w = Instance.new("WedgePart")
	w.Name = name
	local vy, vz = (b - a), (a - c)
	w.Size = Vector3.new(thick.Magnitude, vy.Magnitude, vz.Magnitude)
	local uy, uz = vy.Unit, vz.Unit
	w.CFrame = CFrame.fromMatrix(a + (c - a) / 2 + (b - a) / 2, uy:Cross(uz), uy, uz)
	w.Color, w.Material, w.Transparency = like.Color, like.Material, like.Transparency
	w.CanCollide, w.CanQuery, w.CanTouch, w.Massless = false, false, false, true
	w.TopSurface, w.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	w:SetAttribute("Slot", like:GetAttribute("Slot"))
	w.Parent = like.Parent
	return w
end

-- a triangle p, q, r in a plane as two right-angled wedges (split at the foot of r on p-q)
local function triangle(name: string, like: BasePart, p: Vector3, q: Vector3, r: Vector3, thick: Vector3)
	local pq = q - p
	local f = p + pq * math.clamp((r - p):Dot(pq) / pq:Dot(pq), 0.02, 0.98)
	wedge(name .. "A", like, f, p, r, thick)
	wedge(name .. "B", like, f, q, r, thick)
end

-- an edge highlight that runs ON the cutting edge from `from` to the point `to` and tapers to nothing there: a thin
-- right-angled wedge, `width` wide at `from`, lying inside the blade (toward `inside`)
local function edgeStrip(name: string, like: BasePart, from: Vector3, to: Vector3, inside: Vector3, width: number, thick: Vector3)
	local dir = (to - from).Unit
	local perp = inside - from
	perp = (perp - dir * perp:Dot(dir)).Unit
	return wedge(name, like, from, from + perp * width, to, thick)
end

local FIX = {}

-- Knife: the clip point was two thin bars crossing in an X, each poking past the other (the "extended edges" at the
-- tip). Now one clean triangle from the blade's end to the point (two wedges), with the edge highlight laid inside it.
function FIX.Knife(model: Instance)
	local blade = model:FindFirstChild("Blade", true)
	local clip, belly, bevel = model:FindFirstChild("BladeClip", true), model:FindFirstChild("BladeBelly", true), model:FindFirstChild("BellyBevel", true)
	if not (blade and clip and belly) then
		return
	end
	local cf, h = blade.CFrame, blade.Size / 2
	local along = cf.LookVector -- the blade's long axis (Z), towards the handle or the tip
	local across = cf.UpVector -- its width (Y)
	local normal = cf.RightVector -- its thickness (X)
	-- the tip: the far end of the two old bars from the blade
	local function farEnd(p: BasePart): Vector3
		local best, bd = nil, -math.huge
		for _, s in { 1, -1 } do
			local e = p.Position + p.CFrame.LookVector * s * p.Size.Z / 2
			local d = (e - blade.Position).Magnitude
			if d > bd then
				best, bd = e, d
			end
		end
		return best
	end
	local tip = (farEnd(clip) + farEnd(belly)) / 2
	-- the blade's end nearest the tip, its centre and its two corners (on the blade's mid-plane)
	local s = (tip - cf.Position):Dot(along) > 0 and 1 or -1
	local base = cf.Position + along * s * h.Z
	local tipC = base + along * s * (tip - base):Dot(along * s) -- the point, centred on the blade's axis
	local up, down = base + across * h.Y, base - across * h.Y
	local thick = normal * blade.Size.X
	wedge("TipUpper", blade, base, up, tipC, thick)
	wedge("TipLower", blade, base, down, tipC, thick)
	-- the edge highlight: one strip ON the cutting edge from the blade's end to the point, tapering to nothing there
	-- (user 2026-11-30: the old bar stuck out square past the tip and didn't cover the edge)
	local edge = model:FindFirstChild("EdgeBevel", true)
	local side = edge and ((edge.Position - cf.Position):Dot(across) > 0 and up or down) or up
	if edge then
		-- the straight edge bevel stops at the blade's end, where the tip strip takes over
		local e = edge.CFrame
		local axis = e.LookVector
		local far = (tipC - e.Position):Dot(axis) > 0 and 1 or -1
		local over = (e.Position + axis * far * edge.Size.Z / 2 - base):Dot(along * s)
		if over > 0 and over < edge.Size.Z * 0.5 then
			edge.Size = Vector3.new(edge.Size.X, edge.Size.Y, edge.Size.Z - over)
			edge.CFrame = e - axis * far * over / 2
		end
	end
	local like = edge or bevel
	if like then
		local width = edge and math.min(edge.Size.X, edge.Size.Y) or 0.012
		-- start a hair OUTSIDE the edge and a little back (under the straight bevel's end): lying exactly on the edge its
		-- outer face shared the tip wedge's slanted face and z-fought along the whole tip (user 2026-11-30, after #423);
		-- tilted like this it only meets that face at the point
		local along2 = (tipC - side).Unit
		local out = (side - base) - along2 * (side - base):Dot(along2)
		out = out.Magnitude > 1e-6 and out.Unit or across
		local from = side + out * 0.0012 - along2 * 0.004
		-- a touch thinner than the straight bevel (blade + 0.004) so their flats don't share a plane where they overlap
		edgeStrip("TipEdge", like, from, tipC, base, math.max(width, 0.01), normal * (blade.Size.X + 0.0034))
	end
	if bevel then
		bevel:Destroy()
	end
	clip:Destroy()
	belly:Destroy()
	local fill = model:FindFirstChild("BladeFill", true)
	if fill then
		fill:Destroy() -- inside the new tip now
	end
end

-- Karambit (user 2026-11-30, Claude Design kit from brief-12-karambit.md): the design colours the fade itself (recoloured
-- BladeSteel / Hamon / Silver / Gold bands, purple -> magenta -> violet); here every fade-coloured part of the blade and
-- the ring gets our own smoky ribbon overlay (assets/ids.md: procedural, made with ffmpeg) on its two flat faces (the
-- ones facing the knife's sides, model X), at a random offset per part so the wisps don't repeat.
local FADE_SMOKE = "rbxassetid://101323368417873"
local FADE_SLOTS = { BladeSteel = true, Hamon = true, Silver = true, Gold = true, Accent = true, Brass = true }
local function isFade(p: BasePart): boolean
	local c = p.Color
	-- purple / magenta / violet: red and blue both well above green
	return FADE_SLOTS[p:GetAttribute("Slot") or ""] == true and c.R > c.G + 0.12 and c.B > c.G + 0.08
end
local FACES = {
	{ Enum.NormalId.Right, Vector3.xAxis }, { Enum.NormalId.Left, -Vector3.xAxis },
	{ Enum.NormalId.Top, Vector3.yAxis }, { Enum.NormalId.Bottom, -Vector3.yAxis },
	{ Enum.NormalId.Back, Vector3.zAxis }, { Enum.NormalId.Front, -Vector3.zAxis },
}
function FIX.Karambit(model: Instance)
	local rng = Random.new(7)
	-- the edge: each segment's white strip narrower and flush inside the blade's cutting edge (it was 0.019 tall, half the
	-- blade near the tip, and stood out past the edge); then one clean point: the design's three loose point pieces go,
	-- a triangle from the last blade segment's end to the Tip marker takes their place, with the edge strip run to the point
	local blades, edges = {}, {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local b = tonumber(d.Name:match("^Blade(%d+)$"))
			local e = tonumber(d.Name:match("^Edge(%d+)$"))
			if b then
				blades[b] = d
			elseif e then
				edges[e] = d
			end
		end
	end
	local last, lastE = -1, nil
	for i, e in edges do
		local b = blades[i]
		if b then
			local up = b.CFrame.UpVector
			local sgn = (e.Position - b.Position):Dot(up) >= 0 and 1 or -1
			local d = up * sgn
			-- straddles the edge a hair (0.0035 past the blade's face) so the segments' chord corners never show as teeth
			-- beyond the white, and runs a little longer so neighbours overlap at the joints
			local he = math.clamp(b.Size.Y * 0.4, 0.006, 0.012)
			local off = (e.Position - b.Position):Dot(d)
			e.Size = Vector3.new(b.Size.X + 0.0012, he, e.Size.Z + 0.006)
			e.CFrame = e.CFrame + d * ((b.Size.Y / 2 + 0.0035 - he / 2) - off)
		end
	end
	for i in blades do
		last = math.max(last, i)
	end
	local tipAt
	for _, d in model:GetDescendants() do
		if d:IsA("Attachment") and d.Name == "Tip" then
			tipAt = d.WorldPosition
		end
	end
	local lb = blades[last]
	lastE = edges[last]
	if lb and tipAt and lastE then
		for _, n in { "PointSpine", "PointEdge", "PointCore" } do
			local p = model:FindFirstChild(n, true)
			if p then
				p:Destroy()
			end
		end
		local cf, h = lb.CFrame, lb.Size / 2
		local far = (tipAt - cf.Position):Dot(cf.LookVector) > 0 and 1 or -1
		local endC = cf.Position + cf.LookVector * far * (h.Z - 0.003)
		local toEdge = cf.UpVector * ((lastE.Position - cf.Position):Dot(cf.UpVector) >= 0 and 1 or -1)
		local spine, edgeC = endC - toEdge * h.Y, endC + toEdge * h.Y
		local thick = cf.RightVector * lb.Size.X
		triangle("Point", lb, spine, edgeC, tipAt, thick)
		edgeStrip("PointEdge", lastE, edgeC + toEdge * 0.0035, tipAt, spine, math.min(lastE.Size.Y, (spine - edgeC).Magnitude * 0.45), cf.RightVector * (lb.Size.X + 0.0012))
	end
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p:IsA("Part") and p.Shape == Enum.PartType.Block and isFade(p) then
			-- one finish for the whole fade (Metal rendered the purples near black at night; Accent came out plastic)
			p.Material = Enum.Material.SmoothPlastic
			p.Reflectance = 0.08
			-- the two faces whose normals run closest to the knife's side (model X)
			for _, f in FACES do
				local n = p.CFrame:VectorToWorldSpace(f[2])
				if math.abs(n.X) > 0.7 then
					local tx = Instance.new("Texture")
					tx.Texture = FADE_SMOKE
					tx.Face = f[1]
					tx.StudsPerTileU, tx.StudsPerTileV = 0.42, 0.42
					tx.OffsetStudsU, tx.OffsetStudsV = rng:NextNumber(0, 0.42), rng:NextNumber(0, 0.42)
					tx.Transparency = 0.15
					tx.Parent = p
				end
			end
		end
	end
end

-- Firebreak: the white edge ran past the blade's slanted ends and its corner caps jutted out diagonally. The caps go,
-- and each edge bevel ends where the slanted end bars cross it.
function FIX.Firebreak(model: Instance)
	for _, n in { "Edge_CornerToe", "Edge_CornerHeel" } do
		local p = model:FindFirstChild(n, true)
		if p then
			p:Destroy()
		end
	end
	local bars = {}
	for _, n in { "Blade_EndToe", "Blade_EndHeel" } do
		local p = model:FindFirstChild(n, true)
		if p then
			table.insert(bars, p)
		end
	end
	for _, n in { "Edge_BevelL", "Edge_BevelR" } do
		local e = model:FindFirstChild(n, true)
		if e and #bars == 2 then
			local axis = e.CFrame.LookVector
			-- where the bevel's centre line meets each bar's mid-plane (the bar's thin side faces along its RightVector
			-- or LookVector; use the axis most aligned with the bevel)
			local ends = {}
			for _, bar in bars do
				local n2 = bar.CFrame.LookVector
				for _, v in { bar.CFrame.RightVector, bar.CFrame.UpVector } do
					if math.abs(v:Dot(axis)) > math.abs(n2:Dot(axis)) then
						n2 = v
					end
				end
				local t = (bar.Position - e.Position):Dot(n2) / axis:Dot(n2)
				table.insert(ends, t)
			end
			table.sort(ends)
			local a, b = ends[1], ends[2]
			if b - a > 0.1 and b - a < e.Size.Z + 0.05 then
				local cf = e.CFrame
				e.Size = Vector3.new(e.Size.X, e.Size.Y, b - a)
				e.CFrame = cf.Rotation + (cf.Position + axis * (a + b) / 2)
			end
		end
	end
end

function WeaponTidy.run(model: Instance): (number, number)
	if FIX[model.Name] then
		-- a cosmetic fix must never stop the server booting (a karambit fade bug took down Main, 2026-11-30)
		local ok, err = pcall(FIX[model.Name], model)
		if not ok then
			warn("[WeaponTidy] FIX." .. model.Name .. " failed:", err)
		end
	end
	local parts = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.5 then
			table.insert(parts, d)
		end
	end
	local trims = clipTrims(parts)
	-- making one part proud can line it up with a third: repeat until none are left (up to 8 passes; most settle in 3-5)
	local fights = 0
	for _ = 1, 8 do
		local n = unfight(parts)
		fights += n
		if n == 0 then
			break
		end
	end
	return trims, fights
end

return WeaponTidy
