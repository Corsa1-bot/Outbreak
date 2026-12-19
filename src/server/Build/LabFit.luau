--!strict
-- Map 3 The Lab, the fit step (map3 pass 1 whole-map review: "fix it across the map where it sees"): run LAST in
-- BuildLab.dress(), over everything the build placed. Each rule covers a finding CLASS map-wide, never one spot:
--   * fit      furniture vs walls (P1-P5): wall-backed furniture touches its wall at .05, free-standing stays .2 off
--              every wall (rays at three heights x three offsets, the kit faces included).
--   * collide  one hidden collider box per furniture model that has none (C1-C7): its box less .1 a side; never on a
--              zombie spawn (2.5).
--   * devices  a wall device / service run with furniture, a bunk, a stair or a partition in front of it goes (P/Z15/Z16).
--   * clad     a shell wall face a player sees bare (nothing within 1.5 in front of it, inside a zone) gets a framed panel
--              set in the colour of the kit walls beside it (G1-G24); a window's reveal takes the frame colour (G25).
--   * tidy     an own part whose face is coplanar (< .035) with another part's same-facing face moves .05 proud (Z5-Z19).
local LabFit = {}

local F = -46
local METAL, SMOOTH = Enum.Material.Metal, Enum.Material.SmoothPlastic

local WALL_BACKED = { Lockers = true, Counter = true, Vending = true, Shelving = true, KitchenRange = true, HazmatSuits = true, FileCabinet = true }
local FREE = { Tank = true, TankBroken = true, LabBench = true, CafeTable = true, CafeTableTipped = true, Console = true, Crates = true,
	Gurney = true, Barricade = true, PrepTable = true, Rack = true, RackOpen = true, Trolley = true, ServingLine = true }
-- kit modules that ARE the walls / ceilings / fixed runs (never moved, never get a collider)
local FIXED = { WallLoA = true, WallLoB = true, WallLoC = true, WallLoD = true, WallLoE = true, WallHi = true, WallHiPlain = true,
	Pilaster = true, CeilBay = true, Duct = true, Rail = true, RingBrace = true, ColBand = true, Clamp = true, AisleTile = true,
	LiftCage = true, LiftPlatform = true, CableTray = true }
local MOVING = { VaultLiftCar = true, Shut = true, Open = true, LandingGate = true }

local function aabb(cf: CFrame, sz: Vector3): Vector3
	local r = cf.Rotation
	return Vector3.new(
		math.abs(r.XVector.X) * sz.X + math.abs(r.YVector.X) * sz.Y + math.abs(r.ZVector.X) * sz.Z,
		math.abs(r.XVector.Y) * sz.X + math.abs(r.YVector.Y) * sz.Y + math.abs(r.ZVector.Y) * sz.Z,
		math.abs(r.XVector.Z) * sz.X + math.abs(r.YVector.Z) * sz.Y + math.abs(r.ZVector.Z) * sz.Z) / 2
end

local function inMoving(p: Instance, top: Instance): boolean
	local a = p.Parent
	while a and a ~= top do
		if MOVING[a.Name] or string.match(a.Name, "^Story_") then
			return true
		end
		a = a.Parent
	end
	return false
end

-- every visible part of the Structure queryable for the run (the kit + own parts are CanQuery off: render-only),
-- the hidden ones (colliders, seals, smash boxes) not; returns the undo
local function queryAll(level: Instance): () -> ()
	local saved = {}
	local list = level.Structure:GetDescendants()
	for _, p in (level:FindFirstChild("Windows") or Instance.new("Folder")):GetDescendants() do -- (the hatches: clad keeps off them)
		table.insert(list, p)
	end
	for _, p in list do
		if p:IsA("BasePart") then
			saved[p] = p.CanQuery
			p.CanQuery = p.Transparency < 0.9
		end
	end
	return function()
		for p, v in saved do
			if p.Parent then
				p.CanQuery = v
			end
		end
	end
end

-- the furniture models: kit props of LabDress (not FIXED) + the named own furniture of LabRework / LabExtras
local function furniture(level: Instance): { Model }
	local out = {}
	for _, top in { "LabDress", "LabRework", "LabExtras", "LabFinish" } do
		local f = level.Structure:FindFirstChild(top)
		for _, m in f and f:GetDescendants() or {} do
			if m:IsA("Model") and (WALL_BACKED[m.Name] or FREE[m.Name] or m.Name == "Rack") then
				table.insert(out, m)
			end
		end
	end
	return out
end

----------------------------------------------------------------------------------------------------------- fit
local function fit(level: Instance, furn: { Model }): string
	local S = level.Structure
	local walls = { S:FindFirstChild("LabShell"), S:FindFirstChild("LabPolish") }
	for _, z in (S:FindFirstChild("LabDress") or Instance.new("Folder")):GetChildren() do
		for _, m in z:GetChildren() do
			if FIXED[m.Name] and m.Name ~= "Rail" and m.Name ~= "AisleTile" then
				table.insert(walls, m)
			end
		end
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = walls
	local pulled, pushed, worst = 0, 0, 0
	local big = {}
	for _, m in furn do
		local cf, sz = m:GetBoundingBox()
		local h = aabb(cf, sz)
		local c = cf.Position
		local y0 = c.Y - h.Y
		local gaps = {}
		for _, d in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
			local ext = math.abs(d.X) * h.X + math.abs(d.Z) * h.Z
			local side = Vector3.new(d.Z, 0, d.X) -- across the face
			local wid = math.abs(side.X) * h.X + math.abs(side.Z) * h.Z
			local g = math.huge
			for _, fy in { 0.25, 0.55, 0.85 } do
				for _, fs in { -0.8, 0, 0.8 } do
					local o = Vector3.new(c.X, y0 + math.max(0.3, h.Y * 2 * fy), c.Z) + side * wid * fs
					local r = workspace:Raycast(o, d * (ext + 2.5), rp)
					if r then
						g = math.min(g, (r.Position - o):Dot(d) - ext)
					end
				end
			end
			table.insert(gaps, { d = d, g = g })
		end
		table.sort(gaps, function(a, b)
			return a.g < b.g
		end)
		local move = Vector3.zero
		if WALL_BACKED[m.Name] then
			-- its back = the nearer wall across its depth (its shorter side): touched at .05. (Its ends are not pulled:
			-- a side ray runs along the wall it backs on and meets the pilasters - a pair of lockers pulled into each other)
			local depthX = h.X < h.Z
			local back
			for _, q in gaps do
				if (math.abs(q.d.X) > 0.5) == depthX then
					back = q
					break
				end
			end
			if back and back.g < 1.5 then
				move = back.d * (back.g - 0.05)
			end
		else
			for _, q in gaps do
				if q.g < 0.2 then
					move -= q.d * (0.2 - q.g)
				end
			end
		end
		if move.Magnitude > 0.02 and move.Magnitude < 2 then
			worst = math.max(worst, move.Magnitude)
			if move.Magnitude > 0.8 then
				table.insert(big, ("%s(%d,%d,%d)%.1f"):format(m.Name, c.X, c.Y, c.Z, move.Magnitude))
			end
			m:PivotTo(m:GetPivot() + move)
			if WALL_BACKED[m.Name] then
				pulled += 1
			else
				pushed += 1
			end
		end
	end
	return ("fit: pulled to walls %d, pushed off walls %d (worst %.2f; over .8: %s)"):format(pulled, pushed, worst, table.concat(big, " "))
end

---------------------------------------------------------------------------------------------------------- snap
-- (map3 pass 2 NP1-NP3: a kit re-export moved the wall faces and lockers / vending / a catwalk console stood .5-1 off them,
-- held off by a pilaster under one end.) The LAST step: every wall-backed piece (and a console standing within 1.2 of a
-- wall) slides along its wall (up to 3, never into another prop, a door or a stair) to where its back meets the wall's
-- main face, not a pilaster, then touches the nearest point of the actual kit face at .05 (a dense ray grid on its back).
local BACKABLE = { Console = true, LabBench = true, Shelving = true, Rack = true }
local function snap(level: Instance, Layout, furn: { Model }): string
	local S = level.Structure
	local walls = { S:FindFirstChild("LabShell"), S:FindFirstChild("LabPolish") }
	for _, z in (S:FindFirstChild("LabDress") or Instance.new("Folder")):GetChildren() do
		for _, m in z:GetChildren() do
			if FIXED[m.Name] and m.Name ~= "Rail" and m.Name ~= "AisleTile" then
				table.insert(walls, m)
			end
		end
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = walls
	local boxes = {} -- every furniture box (the free-space check)
	for _, m in furn do
		local cf, sz = m:GetBoundingBox()
		boxes[m] = { c = cf.Position, h = aabb(cf, sz) }
	end
	local doors = {}
	for _, d in Layout.Doors or {} do
		table.insert(doors, { p = Vector3.new(d.pos[1], d.pos[2], d.pos[3]), w = d.w or 12 })
	end
	local stairs = {}
	for _, b in Layout.Boxes do
		if b.k == "stair" or b.k == "ramp" then
			table.insert(stairs, { c = Vector3.new(b.c[1], b.c[2], b.c[3]), h = Vector3.new(math.max(b.s[1], b.s[3]), b.s[2], math.max(b.s[1], b.s[3])) / 2 })
		end
	end
	local function blocked(m: Model, c: Vector3, h: Vector3): boolean
		for o, b in boxes do
			if o ~= m and math.abs(b.c.X - c.X) < b.h.X + h.X - 0.1 and math.abs(b.c.Z - c.Z) < b.h.Z + h.Z - 0.1
				and math.abs(b.c.Y - c.Y) < b.h.Y + h.Y then
				return true
			end
		end
		for _, d in doors do -- (never in front of a doorway: the box clear of the opening by 1 + its half width)
			local q = Vector3.new(math.clamp(d.p.X, c.X - h.X, c.X + h.X), 0, math.clamp(d.p.Z, c.Z - h.Z, c.Z + h.Z))
			if (q - Vector3.new(d.p.X, 0, d.p.Z)).Magnitude < d.w / 2 + 1 and math.abs(d.p.Y - (c.Y - h.Y)) < 6 then
				return true
			end
		end
		for _, st in stairs do
			if math.abs(st.c.X - c.X) < st.h.X + h.X and math.abs(st.c.Z - c.Z) < st.h.Z + h.Z and math.abs(st.c.Y - c.Y) < st.h.Y + h.Y then
				return true
			end
		end
		return false
	end
	local n, slid, worst, cutPil = 0, 0, 0, 0
	local left = {}
	for _, m in furn do
		if not (WALL_BACKED[m.Name] or BACKABLE[m.Name]) then
			continue
		end
		local b = boxes[m]
		local c, h = b.c, b.h
		local depthX = h.X < h.Z
		local along = if depthX then Vector3.zAxis else Vector3.xAxis
		local wid = if depthX then h.Z else h.X
		local function gaps(at: Vector3, d: Vector3): { number }
			local ext = math.abs(d.X) * h.X + math.abs(d.Z) * h.Z
			local g = {}
			for _, fy in { 0.12, 0.3, 0.5, 0.7, 0.88 } do
				for _, fs in { -0.96, -0.66, -0.33, 0, 0.33, 0.66, 0.96 } do
					local o = Vector3.new(at.X, c.Y - h.Y + math.max(0.25, h.Y * 2 * fy), at.Z) + along * wid * fs
					local r = workspace:Raycast(o, d * (ext + 2.5), rp)
					if r then
						table.insert(g, (r.Position - o):Dot(d) - ext)
					end
				end
			end
			table.sort(g)
			return g
		end
		-- its back: the depth side whose wall is nearer (most rays hit)
		local back, bg
		for _, d in (if depthX then { Vector3.xAxis, -Vector3.xAxis } else { Vector3.zAxis, -Vector3.zAxis }) do
			local g = gaps(c, d)
			if #g >= 12 then
				local med = g[math.ceil(#g / 2)]
				if not bg or med < bg then
					back, bg = d, med
				end
			end
		end
		local limit = if WALL_BACKED[m.Name] then 2.0 else 1.2
		if not back or bg > limit then
			continue
		end
		local best, bestFloat, bestMin
		for _, s in { 0, 0.25, -0.25, 0.5, -0.5, 0.75, -0.75, 1, -1, 1.25, -1.25, 1.5, -1.5, 2, -2, 2.5, -2.5, 3, -3 } do
			local at = c + along * s
			local g = gaps(at, back)
			if #g < 12 then
				continue
			end
			local gmin, gmed = g[1], g[math.ceil(#g / 2)]
			local fl = gmed - gmin
			local to = at + back * (gmin - 0.05)
			if (s == 0 or not blocked(m, to, h)) and (not best or fl < bestFloat - 0.1) then
				best, bestFloat, bestMin = s, fl, gmin
				if fl < 0.15 then
					break
				end
			end
		end
		-- no spot along the wall clear of a joint pilaster (a bank of lockers wider than a bay): the WHOLE pilaster column
		-- behind it goes, floor to ceiling (map3 fix 3, user: a pilaster stub "just floating" - never leave a stub)
		if best and bestFloat > 0.3 then
			local at = c + along * best
			local bc = at + back * (math.abs(back.X) * h.X + math.abs(back.Z) * h.Z + 1.0)
			local bh = Vector3.new(if math.abs(back.X) > 0.5 then 1.0 else h.X - 0.1, h.Y, if math.abs(back.Z) > 0.5 then 1.0 else h.Z - 0.1)
			local cut = 0
			local hitCols = {}
			for _, z in (S:FindFirstChild("LabDress") or Instance.new("Folder")):GetChildren() do
				for _, pm in z:GetChildren() do
					if pm.Name == "Pilaster" and pm:IsA("Model") then
						local pcf, psz = pm:GetBoundingBox()
						local ph = aabb(pcf, psz)
						local d = pcf.Position - bc
						if math.abs(d.X) < ph.X + bh.X and math.abs(d.Z) < ph.Z + bh.Z and pcf.Y - ph.Y < c.Y + h.Y - 0.5 and pcf.Y + ph.Y > c.Y - h.Y + 0.5 then
							table.insert(hitCols, Vector2.new(pcf.X, pcf.Z))
						end
					end
				end
			end
			if #hitCols > 0 then
				for _, z in (S:FindFirstChild("LabDress") or Instance.new("Folder")):GetChildren() do
					for _, pm in z:GetChildren() do
						if pm.Name == "Pilaster" and pm:IsA("Model") then
							local q = pm:GetBoundingBox().Position
							for _, hc in hitCols do
								if math.abs(q.X - hc.X) < 0.5 and math.abs(q.Z - hc.Y) < 0.5 then
									pm:Destroy()
									cut += 1
									break
								end
							end
						end
					end
				end
			end
			if cut > 0 then
				cutPil += cut
				local g = gaps(at, back)
				if #g >= 12 then
					bestMin, bestFloat = g[1], g[math.ceil(#g / 2)] - g[1]
				end
			end
		end
		if best then
			local move = along * best + back * (bestMin - 0.05)
			if move.Magnitude > 0.02 then
				m:PivotTo(m:GetPivot() + move)
				b.c = c + move
				n += 1
				worst = math.max(worst, math.abs(bestMin - 0.05))
				if best ~= 0 then
					slid += 1
				end
			end
			if bestFloat > 0.3 then
				table.insert(left, ("%s(%d,%d,%d)%.2f"):format(m.Name, c.X, c.Y, c.Z, bestFloat))
			end
		end
	end
	return ("snap: %d wall-backed pieces onto the kit face (%d slid off a pilaster, %d pilaster pieces (whole columns) behind a piece dropped, worst depth move %.2f; still relief > .3: %s)"):format(
		n, slid, cutPil, worst, table.concat(left, " "))
end

------------------------------------------------------------------------------------------------------- collide
local function collide(level: Instance, Layout, furn: { Model }): string
	local n, skipped = 0, 0
	local function add(m: Instance, cf: CFrame, sz: Vector3)
		for _, s in Layout.Spawns do
			local p = Vector3.new(s.pos[1], s.pos[2], s.pos[3])
			local d = cf:PointToObjectSpace(p)
			if math.abs(d.X) < sz.X / 2 + 2.5 and math.abs(d.Z) < sz.Z / 2 + 2.5 and math.abs(d.Y) < sz.Y / 2 + 4 then
				skipped += 1
				return
			end
		end
		local p = Instance.new("Part")
		p.Name = "Collider"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, true, true, false, false
		p.Transparency = 1
		p.Size = Vector3.new(math.max(0.4, sz.X - 0.2), math.max(0.4, sz.Y), math.max(0.4, sz.Z - 0.2))
		p.CFrame = cf
		p.Parent = m
		n += 1
	end
	local function hasCollider(m: Instance): boolean
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") and d.CanCollide then
				return true
			end
		end
		return false
	end
	for _, m in furn do
		if not hasCollider(m) then
			local cf, sz = m:GetBoundingBox()
			add(m, cf, sz)
		end
	end
	-- the other own props a player walks into: every model of LabRework / LabExtras named here, one box each part-group
	local S = level.Structure
	for _, top in { "LabRework", "LabExtras" } do
		local f = S:FindFirstChild(top)
		for _, d in f and f:GetDescendants() or {} do
			if d:IsA("BasePart") and d.Name == "Cone" and not d.CanCollide then -- the turbines' nose cones
				d.CanCollide, d.CanQuery = true, true
				n += 1
			end
		end
	end
	-- LabDress kit props that stand on the floor, 1.2+ tall, no collider (chairs: LabRework.propColliders)
	for _, z in (S:FindFirstChild("LabDress") or Instance.new("Folder")):GetChildren() do
		for _, m in z:GetChildren() do
			if m:IsA("Model") and not FIXED[m.Name] and not WALL_BACKED[m.Name] and not FREE[m.Name] and m.Name ~= "Chair"
				and m.Name ~= "ChairTipped" and not hasCollider(m) then
				local cf, sz = m:GetBoundingBox()
				local h = aabb(cf, sz)
				-- (standing on a floor: a ray from its foot finds one within 1; rubble heaps stay walk-over-able, wall boards
				-- and hanging ceiling tiles are not floor props)
				local foot = Vector3.new(cf.Position.X, cf.Position.Y - h.Y + 0.3, cf.Position.Z)
				local rp = RaycastParams.new()
				rp.FilterType = Enum.RaycastFilterType.Exclude
				rp.FilterDescendantsInstances = { m }
				if h.Y * 2 >= 1.2 and h.X * h.Z * 4 >= 1 and h.Y * 2 < 12 and not string.match(m.Name, "^Debris")
					and workspace:Raycast(foot, Vector3.new(0, -1.3, 0), rp) and math.min(h.X, h.Z) > 0.4 then
					add(m, cf, sz)
				end
			end
		end
	end
	return ("colliders: added %d, skipped at spawns %d"):format(n, skipped)
end

-------------------------------------------------------------------------------------------------------- devices
local function devices(level: Instance, furn: { Model }): string
	local S = level.Structure
	local blockers = {}
	for _, m in furn do
		table.insert(blockers, m)
	end
	for _, top in { "LabRework", "LabPolish" } do
		local f = S:FindFirstChild(top)
		for _, d in f and f:GetDescendants() or {} do
			if d:IsA("Model") and (d.Name == "Bunks" or d.Name == "Showers" or string.match(d.Name, "Stair") or string.match(d.Name, "Flight")
				or string.match(d.Name, "_T%d") or d.Name == "StairWall") then
				table.insert(blockers, d)
			end
		end
	end
	local shell = S:FindFirstChild("LabShell")
	if shell then -- the flights' tread boxes (hidden colliders: LabPolish dresses them)
		for _, p in shell:GetDescendants() do
			if p:IsA("BasePart") and (string.match(p.Name, "Flight") or string.match(p.Name, "_T%d+$")) then
				table.insert(blockers, p)
			end
		end
	end
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Include
	op.FilterDescendantsInstances = blockers
	op.RespectCanCollide = false
	local gone = 0
	local polish = S:FindFirstChild("LabPolish")
	for _, m in polish and polish:GetDescendants() or {} do
		if m:IsA("Model") and m.Parent and (m.Name == "WallDevice" or string.match(m.Name, "^Svc")) then
			local cf, sz = m:GetBoundingBox()
			-- the device + the space a player stands in to see it: .8 out from its face, the box less .05
			local p0 = m:FindFirstChildWhichIsA("BasePart", true) -- (a built model's pivot has no facing: its parts do)
			local look = m:GetAttribute("Face") or (if p0 then p0.CFrame.LookVector else Vector3.zAxis)
			local h = aabb(cf, sz)
			local front = cf.Position + Vector3.new(look.X, 0, look.Z) * 0.6
			local box = h * 2 + Vector3.new(math.abs(look.X), 0, math.abs(look.Z)) * 1.0 - Vector3.one * 0.1
			for _, p in workspace:GetPartBoundsInBox(CFrame.new(front), box, op) do
				if p.Transparency < 0.95 or p.Parent and p.Parent.Name ~= "LabShell" then
					m:Destroy()
					gone += 1
					break
				end
			end
		end
	end
	return ("devices behind furniture / stairs removed %d"):format(gone)
end

----------------------------------------------------------------------------------------------------------- clad
local CELL = 1.0
local function clad(level: Instance, Layout, out: Instance): string
	local S = level.Structure
	local shell = S:FindFirstChild("LabShell")
	if not shell then
		return "clad: no shell"
	end
	local kind = {}
	for _, b in Layout.Boxes do
		kind[b.n] = b.k
	end
	local zones = {}
	for _, z in Layout.Zones do -- (a turned zone in its own frame: the Rod Bay, pass 2 G15)
		table.insert(zones, { cf = CFrame.new(z.c[1], z.c[2] + z.s[2] / 2, z.c[3]) * CFrame.Angles(0, math.rad(z.yaw or 0), 0), h = Vector3.new(z.s[1], z.s[2], z.s[3]) / 2, zone = z.zone })
	end
	local function zoneAt(p: Vector3): number?
		for _, z in zones do
			local d = z.cf:PointToObjectSpace(p)
			if math.abs(d.X) < z.h.X and math.abs(d.Y) < z.h.Y and math.abs(d.Z) < z.h.Z then
				return z.zone
			end
		end
		return nil
	end
	-- the kit wall panel colour per zone (the largest part of a WallHi bay there): a clad face matches the walls beside it
	local look = {}
	for _, z in (S:FindFirstChild("LabDress") or Instance.new("Folder")):GetChildren() do
		local zn = tonumber(string.match(z.Name, "^Z(%d+)$"))
		if zn and not look[zn] then
			for _, m in z:GetChildren() do
				if m.Name == "WallHiPlain" or m.Name == "WallHi" then
					local best, ba = nil, 0
					for _, p in m:GetDescendants() do
						if p:IsA("BasePart") and p.Transparency < 0.5 then
							local a = p.Size.X * p.Size.Y + p.Size.Y * p.Size.Z + p.Size.X * p.Size.Z
							if a > ba then
								best, ba = p, a
							end
						end
					end
					if best then
						look[zn] = { best.Color, best.Material, best.MaterialVariant }
						break
					end
				end
			end
		end
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { S }
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Include
	op.FilterDescendantsInstances = { S, level:FindFirstChild("Windows") or S }
	local panels, area, windows = 0, 0, 0
	local FRAME = Color3.fromRGB(58, 62, 66)
	for _, w in shell:GetDescendants() do
		if not w:IsA("BasePart") then
			continue
		end
		-- a window's reveal (the void box behind the glass): the frame's colour, not raw concrete (G25)
		if string.match(w.Name, "^Window_.*_V") then
			w.Color, w.Material, w.MaterialVariant = FRAME, METAL, ""
			windows += 1
			continue
		end
		if kind[w.Name] ~= "wall" or w.Transparency > 0.5 or string.match(w.Name, "^Core_") or string.match(w.Name, "VPort") then
			continue
		end
		local wcf = w.CFrame
		if math.abs(wcf.UpVector.Y) < 0.999 then
			continue -- (upright walls; any yaw since pass 2: the Rod Bay's turned walls were bare, G15)
		end
		local hs = w.Size / 2
		for _, ax in { "X", "Z" } do
			local nvec = if ax == "X" then wcf.RightVector else wcf.LookVector
			local uvec = if ax == "X" then wcf.LookVector else wcf.RightVector
			local hu = if ax == "X" then hs.Z else hs.X
			local hd = if ax == "X" then hs.X else hs.Z
			if hu < 1 then
				continue
			end
			for _, sgn in { -1, 1 } do
				local n = nvec * sgn
				local u = uvec
				local face = w.Position + n * hd
				local nu, nv = math.floor(hu * 2 / CELL), math.floor(hs.Y * 2 / CELL)
				if nu < 2 or nv < 2 then
					continue
				end
				local bare = {}
				local any = false
				local frot = CFrame.lookAt(Vector3.zero, n).Rotation
				for i = 0, nu - 1 do
					for j = 0, nv - 1 do
						local p = face + u * (-hu + (i + 0.5) * CELL) + Vector3.new(0, -hs.Y + (j + 0.5) * CELL, 0)
						local o = p + n * 1.5
						if zoneAt(o) then
							local hit = workspace:Raycast(o, -n * 1.6, rp)
							if hit and hit.Instance == w then
								-- open air in front: headroom, and nothing of the dressing in the 1.4 in front of the cell, .1 round
								-- it (a window hatch, a door frame, a pilaster's edge: the panel set never meets them, pass 2 NZ1)
								local up = workspace:Raycast(o, Vector3.new(0, 60, 0), rp)
								if up and (up.Position - o).Magnitude > 0.3 then
									local hits = workspace:GetPartBoundsInBox(CFrame.new(p + n * 0.72) * frot, Vector3.new(CELL + 0.2, CELL + 0.2, 1.4), op)
									local clear = true
									for _, q in hits do -- (the shell round it - floor, ceiling, the next wall - is no dressing)
										if q ~= w and q.CanQuery and q.Transparency < 0.9 and not q:IsDescendantOf(shell) then
											clear = false
											break
										end
									end
									if clear then
										bare[i * 100000 + j] = true
										any = true
									end
								end
							end
						end
					end
				end
				if not any then
					continue
				end
				-- the largest rectangle of bare cells first, again and again (a row-first greedy cut the stepped bare
				-- triangles beside stairs into 1-tall strips that were then dropped as too small, pass 2 G19/G20)
				local zn = zoneAt(face + n * 1.5) or 0
				local L = look[zn] or { Color3.fromRGB(64, 68, 70), METAL, "" }
				local function largest(): (number, number, number, number, number)
					local hgt = table.create(nu, 0)
					local best, bi0, bi1, bj0, bj1 = 0, 0, 0, 0, 0
					for j = 0, nv - 1 do
						for i = 0, nu - 1 do
							hgt[i + 1] = if bare[i * 100000 + j] then hgt[i + 1] + 1 else 0
						end
						-- largest rectangle in the histogram (a stack)
						local st = {}
						for i = 1, nu + 1 do
							local hcur = if i <= nu then hgt[i] else 0
							local start = i
							while #st > 0 and st[#st][2] >= hcur do
								local top = table.remove(st) :: { number }
								local a = top[2] * (i - top[1])
								if a > best then
									best, bi0, bi1, bj0, bj1 = a, top[1] - 1, i - 2, j - top[2] + 1, j
								end
								start = top[1]
							end
							table.insert(st, { start, hcur })
						end
					end
					return best, bi0, bi1, bj0, bj1
				end
				while true do
					local a, i, i1, j, j1 = largest()
					if a < 2 then
						break
					end
					for ii = i, i1 do
						for jj = j, j1 do
							bare[ii * 100000 + jj] = nil
						end
					end
					do
						do
							-- (.06 in from the rect's edges: its sides never on the plane of the pilaster / frame that ended the bare run)
							local W0, H0 = (i1 - i + 1) * CELL, (j1 - j + 1) * CELL
							local W, H = W0 - 0.12, H0 - 0.12
							if W0 * H0 < 2 or W0 < 1 or H0 < 1 then
								continue
							end
							-- the panel set: an infill .06 proud, rails top + foot, stiles every ~4.5
							local cu = -hu + (i + i1 + 1) / 2 * CELL
							local cv = -hs.Y + (j + j1 + 1) / 2 * CELL
							local base = CFrame.lookAt(face + u * cu + Vector3.new(0, cv, 0), face + u * cu + Vector3.new(0, cv, 0) + n)
							local m = Instance.new("Model")
							m.Name = "Clad"
							m:SetAttribute("Zone", zn)
							local function pp(nm: string, size: Vector3, x: number, y: number, z: number, col: Color3, mat: Enum.Material, var: string?)
								local p = Instance.new("Part")
								p.Name = nm
								p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
								p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
								p.Size, p.CFrame, p.Color, p.Material = size, base * CFrame.new(x, y, -z), col, mat
								p.MaterialVariant = var or ""
								p.Parent = m
							end
							pp("Infill", Vector3.new(W - 0.02, H - 0.02, 0.1), 0, 0, 0.06 + 0.05, L[1], L[2], L[3])
							local RAIL = Color3.new(L[1].R * 0.78, L[1].G * 0.78, L[1].B * 0.8)
							if H >= 2 then
								pp("RailTop", Vector3.new(W - 0.1, 0.3, 0.14), 0, H / 2 - 0.16, 0.06 + 0.17, RAIL, METAL)
								pp("RailFoot", Vector3.new(W - 0.1, 0.3, 0.14), 0, -H / 2 + 0.16, 0.06 + 0.17, RAIL, METAL)
							end
							if W >= 1.4 then
								local ns = math.max(1, math.floor(W / 4.5 + 0.5))
								for k = 0, ns do
									local x = -W / 2 + 0.22 + k * (W - 0.44) / ns -- (inside the infill and rail ends: no shared side plane)
									pp("Stile", Vector3.new(0.3, math.max(0.4, H - 0.66), 0.12), x, 0, 0.06 + 0.16, RAIL, METAL)
								end
							end
							local zf = if zn > 0 then (out:FindFirstChild("Z" .. zn) or Instance.new("Model")) else out
							if zf ~= out and not zf.Parent then
								zf.Name = "Z" .. zn
								zf.Parent = out
							end
							m.Parent = zf
							panels += 1
							area += W * H
						end
					end
				end
			end
		end
	end
	return ("clad: %d panel sets, %d sq; window reveals %d"):format(panels, area, windows)
end

---------------------------------------------------------------------------------------------------------- lamps
-- a lamp (an anchor part with a Light) stays .3 clear of every wall: one inside or touching a wall lights the wall's
-- back and leaks (L1-L5); its fixture parts (LabPolish.Fixtures, built at the lamp) move with it
local function lamps(level: Instance): string
	local S = level.Structure
	local inc = {}
	for _, n in { "LabShell", "LabDress", "LabZ1" } do
		local f = S:FindFirstChild(n)
		if f then
			table.insert(inc, f)
		end
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = inc
	local fixtures = {}
	local polish = S:FindFirstChild("LabPolish")
	local fx = polish and polish:FindFirstChild("Fixtures")
	for _, p in fx and fx:GetDescendants() or {} do
		if p:IsA("BasePart") then
			table.insert(fixtures, p)
		end
	end
	local list = {}
	for _, f in { level:FindFirstChild("Lights"), S:FindFirstChild("LabZ1") and S.LabZ1:FindFirstChild("Lights", true) } do
		for _, p in f and f:GetDescendants() or {} do
			if p:IsA("BasePart") and p:FindFirstChildWhichIsA("Light") then
				table.insert(list, p)
			end
		end
	end
	local n = 0
	for _, p in list do
		local moved = false
		local onWall = false -- (a wall flood is seated on its wall by LabPolish: its arm sets the reach, never pull it)
		for _, q in fixtures do
			if q.Name == "FloodPlate" and (q.Position - p.Position).Magnitude < 2.5 then
				onWall = true
			end
		end
		for _ = 1, if onWall then 0 else 3 do -- (a move can bring the lamp near the next wall: until it rests)
		local at = p.Position
		local half = math.max(p.Size.X, p.Size.Z) / 2
		local move = Vector3.zero
		for _, d in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
			local r = workspace:Raycast(at - d * 0.05, d * 1.5, rp)
			if r then
				local g = (r.Position - at):Dot(d) - half
				if g < 0.3 then
					move -= d * (0.3 - g)
				end
			end
		end
		if move.Magnitude > 0.01 and move.Magnitude < 1.5 then
			p.CFrame += move
			for _, q in fixtures do
				local d = q.Position - at
				if math.abs(d.X) < 1.0 and math.abs(d.Z) < 1.0 and math.abs(d.Y) < 1.3 then
					q.CFrame += move
				end
			end
			moved = true
		else
			break
		end
		end
		if moved then
			n += 1
		end
	end
	return ("lamps pulled off walls %d of %d"):format(n, #list)
end

----------------------------------------------------------------------------------------------------------- tidy
local function tidy(level: Instance): string
	local S = level.Structure
	local faces = {} -- bucket key -> { {part, axis, sign, plane, u0, u1, v0, v1, own} }
	local pf = {} -- part -> its faces
	local AX = { "X", "Y", "Z" }
	local function add(p: BasePart, own: boolean)
		if not p:IsA("Part") or (p :: Part).Shape ~= Enum.PartType.Block or p.Transparency >= 0.9 then
			return
		end
		local r = p.CFrame.Rotation
		for _, v in { r.XVector, r.YVector, r.ZVector } do
			if math.max(math.abs(v.X), math.abs(v.Y), math.abs(v.Z)) < 0.999 then
				return
			end
		end
		local h = aabb(p.CFrame, p.Size)
		local c = p.Position
		local cc = { c.X, c.Y, c.Z }
		local hh = { h.X, h.Y, h.Z }
		for k = 1, 3 do
			local a, b = k % 3 + 1, (k + 1) % 3 + 1
			for _, s in { -1, 1 } do
				local plane = cc[k] + s * hh[k]
				local f = { p = p, k = k, s = s, d = plane, u0 = cc[a] - hh[a], u1 = cc[a] + hh[a], v0 = cc[b] - hh[b], v1 = cc[b] + hh[b], own = own,
					area = hh[a] * hh[b] * 4 }
				local key = k * 10 + (s + 1) // 2 .. ":" .. math.floor(plane / 0.1)
				faces[key] = faces[key] or {}
				table.insert(faces[key], f)
				pf[p] = pf[p] or {}
				table.insert(pf[p], f)
			end
		end
	end
	local function eligible(p: BasePart, top: Instance): boolean
		local set = p:FindFirstAncestorWhichIsA("Model")
		if set and set:GetAttribute("NoTidy") then -- (a layered set built with its own steps: a door's hazard frame)
			return false
		end
		return p.Name ~= "Collider" and not string.match(p.Name, "Collider$") and p:GetAttribute("Home") == nil and not inMoving(p, top)
			and #p:GetJoints() == 0
	end
	for _, top in { "LabPolish", "LabRework", "LabExtras", "LabFit" } do
		local f = S:FindFirstChild(top)
		for _, p in f and f:GetDescendants() or {} do
			if p:IsA("BasePart") then
				add(p, eligible(p, f :: Instance))
			end
		end
	end
	-- every other part of the level is a fixed face (the shell, the windows' hatches, doors, buyables, kit-built parts)
	local OWN = { LabPolish = true, LabRework = true, LabExtras = true, LabFit = true }
	for _, p in level:GetDescendants() do
		if p:IsA("BasePart") then
			local a = p.Parent
			while a and a.Parent ~= S and a ~= level do
				a = a.Parent
			end
			if not (a and OWN[a.Name]) then
				add(p, false)
			end
		end
	end
	local moved: { [BasePart]: boolean } = {}
	local n = 0
	for key, list in faces do
		local k, bucket = string.match(key, "^(%d+):(-?%d+)$")
		local nxt = faces[k .. ":" .. (tonumber(bucket) :: number + 1)] or {}
		for _, A in list do
			for _, set in { list, nxt } do
				for _, B in set do
					if A.p == B.p or moved[A.p] or moved[B.p] then
						continue
					end
					if math.abs(A.d - B.d) >= 0.035 then
						continue
					end
					local ou = math.min(A.u1, B.u1) - math.max(A.u0, B.u0)
					local ov = math.min(A.v1, B.v1) - math.max(A.v0, B.v0)
					if ou <= 0.005 or ov <= 0.005 or ou * ov < 0.01 then
						continue
					end
					-- the one to move: an own part (never the shell), the smaller face; never a bottom face (a floor overlay
					-- moved down sank its top into the floor: the shower tiles, 550 sq)
					local mv, other = A, B
					if not A.own or (B.own and B.area < A.area) then
						mv, other = B, A
					end
					if not mv.own or (mv.k == 2 and mv.s == -1) then
						continue
					end
					-- .05 proud of the other face, else .05 behind it: whichever puts none of its faces on another's plane
					local function clash(delta: number): boolean
						for _, f in pf[mv.p] do
							if f.k == mv.k then
								local nd = f.d + delta
								local base = f.k * 10 + (f.s + 1) // 2 .. ":"
								local b0 = math.floor(nd / 0.1)
								for bb = b0 - 1, b0 + 1 do
									for _, g in faces[base .. bb] or {} do
										if g.p ~= mv.p and math.abs(g.d - nd) < 0.035
											and math.min(f.u1, g.u1) - math.max(f.u0, g.u0) > 0.005 and math.min(f.v1, g.v1) - math.max(f.v0, g.v0) > 0.005 then
											return true
										end
									end
								end
							end
						end
						return false
					end
					local delta = other.d + mv.s * 0.05 - mv.d
					if clash(delta) then
						delta = other.d - mv.s * 0.05 - mv.d
						if clash(delta) then
							continue
						end
					end
					local axis = if mv.k == 1 then Vector3.xAxis elseif mv.k == 2 then Vector3.yAxis else Vector3.zAxis
					mv.p.CFrame += axis * delta
					for _, f in pf[mv.p] do -- (its faces follow it)
						if f.k == mv.k then
							f.d += delta
						elseif f.k % 3 + 1 == mv.k then
							f.u0 += delta
							f.u1 += delta
						else
							f.v0 += delta
							f.v1 += delta
						end
					end
					moved[mv.p] = true
					n += 1
				end
			end
		end
	end
	return ("tidy: %d coplanar faces moved .05 proud"):format(n)
end

----------------------------------------------------------------------------------------------------- columns
-- a pilaster column runs floor (stair, landing) to ceiling or not at all (map3 fix 3, user: "a pillar here ... it's just
-- floating": a column over a window ended at the window head, its top half in mid-air). Group every Pilaster model by
-- its (x, z); a column whose lowest piece stands more than GAP over what is under it, or with a gap over GAP between two
-- of its pieces (a window / viewport / door header cut its middle bands), is dropped whole. tools/review/lab_pilasters
-- is the same test as a gate.
local function columns(level: Instance): string
	local GAP = 1.5
	local cols, order = {}, {}
	for _, d in level.Structure:GetDescendants() do
		if d:IsA("Model") and d.Name == "Pilaster" then
			local cf, size = d:GetBoundingBox()
			local key = ("%d,%d"):format(math.round(cf.X * 2), math.round(cf.Z * 2))
			if not cols[key] then
				cols[key] = {}
				table.insert(order, key)
			end
			table.insert(cols[key], { m = d, y0 = cf.Y - size.Y / 2, y1 = cf.Y + size.Y / 2, x = cf.X, z = cf.Z })
		end
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.RespectCanCollide = true
	local dropped, pieces = 0, 0
	for _, key in order do
		local list = cols[key]
		table.sort(list, function(a, b)
			return a.y0 < b.y0
		end)
		local bad = false
		for k = 2, #list do
			bad = bad or list[k].y0 - list[k - 1].y1 > GAP
		end
		if not bad then
			local ex = {}
			for _, p in list do
				table.insert(ex, p.m)
			end
			rp.FilterDescendantsInstances = ex
			local low = list[1]
			local r = workspace:Raycast(Vector3.new(low.x, low.y0 + 0.3, low.z), Vector3.new(0, -60, 0), rp)
			bad = not r or low.y0 - r.Position.Y > GAP
		end
		if bad then
			for _, p in list do
				p.m:Destroy()
				pieces += 1
			end
			dropped += 1
		end
	end
	return ("columns: %d of %d pilaster columns dropped whole (%d pieces: floating / broken)"):format(dropped, #order, pieces)
end

function LabFit.apply(level: Instance, Layout): string
	local old = level.Structure:FindFirstChild("LabFit")
	if old then
		old:Destroy()
	end
	local undo = queryAll(level)
	local out = {}
	local ok, err = pcall(function()
		local furn = furniture(level)
		table.insert(out, devices(level, furn)) -- (first: a device behind a cabinet would hold it off its wall)
		table.insert(out, fit(level, furn))
		table.insert(out, collide(level, Layout, furn))
		local root = Instance.new("Model")
		root.Name = "LabFit"
		root.Parent = level.Structure
		table.insert(out, lamps(level))
		table.insert(out, clad(level, Layout, root))
		table.insert(out, tidy(level))
		table.insert(out, snap(level, Layout, furn)) -- (last: on the faces as built, after every other move)
		table.insert(out, columns(level)) -- (after snap's pilaster drops: no stub of a column stays)
	end)
	undo()
	if not ok then
		table.insert(out, "LabFit FAILED " .. tostring(err))
	end
	return table.concat(out, ", ")
end

return LabFit
