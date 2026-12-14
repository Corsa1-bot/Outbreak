--!nocheck
-- Safe-spot + zombie-pocket scan (skill dawn-studio-test "Safe spots"). Paste into execute_luau, EDIT (or a Play Server:
-- then it also sees the runtime-built pieces: the gunsmith bench, zombie-only fillers). READ-ONLY on the map: every
-- colliding map part is cloned into a WorldModel under the camera (Edit; not replicated in Team Create) or ServerStorage
-- (Play), with CanQuery on, so the casts see Blackwell's CanQuery-false props too; terrain is cast in workspace.
-- Read _G.safeDone / _G.safeOut (lines) / _G.safeSpots (table). ~1-3 min.
-- What it does (1.5-stud grid, every floor layer):
--   surfaces   down-rays through every layer; a player fits on one with 4.6 head room (1.4 box), a zombie with 2.2 x 3.8
--              over its 1.1 step;
--   players    flood from PlayerSpawn: a hop up <= CFG.jump, any drop, nothing chest-high between (doors/debris/shutters
--              counted OPEN: every zone bought);
--   zombies    flood from every Spawns part, window Inside and Entries Exit: steps <= CFG.step, drops <= 12;
--   hits       a player node is hittable when some zombie node meets the claw rule (CFG.rule "new" = Zombie/Reach: flat
--              <= 4 on the level; over something low or onto a top <= UP: flat <= 4 + OVER with the head-to-chest line
--              clear; "old" = the pre-2026-12-14 rule: flat <= 4 within 3 up, 6.2 within 6.5 up);
--   SAFE       = player-reachable, no zombie can hit; clusters with their class: TOP (a prop top over the zombie floor),
--              POCKET (on the floor, zombies can't get in);
--   STUCK      zombie nodes in a slot (walled in within 2.4 on two opposite sides, no 3.6 box) from which neither Mover
--              path agent (1.8, then 1.2) finds a way to a roomy zombie node 6-15 away: CFG.paths = false skips.
local CFG = {
	step = 1.5, jump = 6.2, zstep = 1.8, reach = 4, over = 2.2, up = 6.5, down = 3.5, rule = "new", paths = true,
	open = { "^Door%d", "^Door_", "^Debris%d", "^Debris_", "^Shutter_", "^SubLevelSeal$" }, -- bought doors (never DoorHead fills)
	skip = { "Spawns", "Lights", "Decals", "LookDecals", "FX", "BoxSpots", "Pickups" },
	margin = 4, minCluster = 2, maxPaths = 1500,
}
for k, v in _G.safeCfg or {} do -- overrides: _G.safeCfg = { rule = "old", paths = false, ... } before running
	CFG[k] = v
end
_G.safeDone, _G.safeOut, _G.safeSpots = false, {}, {}
local function log(s)
	table.insert(_G.safeOut, s)
end
task.spawn(function()
	local ok, err = pcall(function()
		local RS = game:GetService("RunService")
		local PS = game:GetService("PathfindingService")
		local level = workspace.Map.Level1
		local edit = not RS:IsRunning()
		local wm = Instance.new("WorldModel")
		wm.Name = "SafeSpotScan"
		local fB, fP, fZ = Instance.new("Folder"), Instance.new("Folder"), Instance.new("Folder")
		fB.Name, fP.Name, fZ.Name = "B", "P", "Z"
		fB.Parent, fP.Parent, fZ.Parent = wm, wm, wm
		wm.Parent = edit and workspace.CurrentCamera or game:GetService("ServerStorage")
		local function matches(name, list)
			for _, pat in list do
				if name:match(pat) then
					return true
				end
			end
			return false
		end
		local function skipped(p)
			local a = p
			while a and a ~= workspace.Map do
				if matches(a.Name, CFG.open) or table.find(CFG.skip, a.Name) or a.Name:match("^Zone%d") then
					return true
				end
				a = a.Parent
			end
			return false
		end
		-- zones: the union of the Zone* boxes is the scan area
		local lo, hi = Vector3.one * 1e9, -Vector3.one * 1e9
		local n = 0
		for _, d in workspace.Map:GetDescendants() do
			if d:IsA("BasePart") and (d.Name:match("^Zone%d") or d.Parent.Name:match("^Zone%d")) then
				local c, h = d.CFrame, d.Size / 2
				for _, sx in { -1, 1 } do
					for _, sy in { -1, 1 } do
						for _, sz in { -1, 1 } do
							local w = c * Vector3.new(sx * h.X, sy * h.Y, sz * h.Z)
							lo, hi = lo:Min(w), hi:Max(w)
						end
					end
				end
			end
		end
		if CFG.box then -- { Vector3 lo, Vector3 hi }: scan only there (one room)
			lo, hi = CFG.box[1], CFG.box[2]
		end
		local count = 0
		local fills = {}
		local all = workspace.Map:GetDescendants()
		for _, e in CFG.extra or {} do -- runtime pieces built for the scan (Edit: Zombie/RowFill + PerchCaps into a folder)
			for _, d in e:GetDescendants() do
				table.insert(all, d)
			end
		end
		for _, d in all do
			if d:IsA("BasePart") and d.CanCollide and not skipped(d) then
				local c = d:Clone()
				c:ClearAllChildren()
				c.Anchored, c.CanQuery, c.CanTouch = true, true, false
				local g = d.CollisionGroup
				-- player-only: map-edge walls and the barricade windows' Block (zombies vault in anchored)
				-- (PassAll: invisible player caps, bullets + zombies through)
				local playerOnly = g == "PlayerWall" or g == "PassAll" or g == "ZombiePass" or d:IsDescendantOf(level:FindFirstChild("Windows") or d)
				c.Parent = (playerOnly and fP) or ((g == "ZombieOnly" or d.Name == "ZombieFill") and fZ) or fB
				if d.Name == "PerchCap" or d.Name == "ZombieFill" then
					-- shape casts miss a part they start inside: a node under a cap / in a filler is tested by box
					local h = d.Size / 2
					local ex = math.abs(d.CFrame.XVector.X) * h.X + math.abs(d.CFrame.YVector.X) * h.Y + math.abs(d.CFrame.ZVector.X) * h.Z
					local ez = math.abs(d.CFrame.XVector.Z) * h.X + math.abs(d.CFrame.YVector.Z) * h.Y + math.abs(d.CFrame.ZVector.Z) * h.Z
					table.insert(fills, { lo = d.Position - Vector3.new(ex, h.Y, ez), hi = d.Position + Vector3.new(ex, h.Y, ez), f = c.Parent })
				end
				count += 1
				if count % 400 == 0 then
					task.wait()
				end
			end
		end
		log(string.format("cloned %d colliding parts; area x %.0f..%.0f z %.0f..%.0f y %.0f..%.0f", count, lo.X, hi.X, lo.Z, hi.Z, lo.Y, hi.Y))
		local function params(list)
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Include
			rp.FilterDescendantsInstances = list
			return rp
		end
		local rpAll, rpP, rpZ, rpB = params({ fB, fP, fZ }), params({ fB, fP }), params({ fB, fZ }), params({ fB })
		local rpT = params({ workspace.Terrain })
		local opIn = OverlapParams.new()
		opIn.FilterType = Enum.RaycastFilterType.Include
		opIn.FilterDescendantsInstances = { fB, fP, fZ }
		local function cast(o, d, rp)
			local a = wm:Raycast(o, d, rp)
			local t = workspace:Raycast(o, d, rpT)
			if a and t then
				return (a.Position - o).Magnitude <= (t.Position - o).Magnitude and a or t
			end
			return a or t
		end
		-- 1. surfaces
		local S = CFG.step
		local x0, x1 = math.floor((lo.X - CFG.margin) / S), math.ceil((hi.X + CFG.margin) / S)
		local z0, z1 = math.floor((lo.Z - CFG.margin) / S), math.ceil((hi.Z + CFG.margin) / S)
		local top, bottom = hi.Y + 4, lo.Y - 4
		local nodes, cols = {}, {}
		local boxP, boxZ, boxW = Vector3.new(1.4, 0.2, 1.4), Vector3.new(2.2, 0.2, 2.2), Vector3.new(3.6, 0.2, 3.6)
		local up = Vector3.yAxis
		local rows = 0
		for ix = x0, x1 do
			for iz = z0, z1 do
				local x, z = ix * S, iz * S
				local o = Vector3.new(x, top, z)
				local list = nil
				for _ = 1, 14 do
					local h = cast(o, Vector3.new(0, bottom - o.Y, 0), rpAll)
					if not h then
						break
					end
					if h.Normal.Y > 0.6 then
						local y = h.Position.Y
						local base = Vector3.new(x, y, z)
						local pOK = not wm:Blockcast(CFrame.new(base + up * 0.25), boxP, up * 4.4, rpP)
						local zOK = not wm:Blockcast(CFrame.new(base + up * 1.1), boxZ, up * 3.6, rpZ)
						-- nobody stands on what they pass through: players on a zombie-only filler, zombies on a player cap
						pOK = pOK and h.Instance.Parent ~= fZ
						zOK = zOK and h.Instance.Parent ~= fP
						-- shape casts miss a part they start inside: a surface inside a plain axis-aligned block (the down
						-- rays go on through every layer: a sill under a wall band) is no floor either
						if pOK or zOK then
							for _, q in wm:GetPartBoundsInBox(CFrame.new(base + up * 0.6), Vector3.new(0.05, 0.05, 0.05), opIn) do
								if q.ClassName == "Part" and q.Shape == Enum.PartType.Block and math.abs(q.CFrame.YVector.Y) > 0.999
									and (math.abs(q.CFrame.XVector.X) > 0.999 or math.abs(q.CFrame.XVector.Z) > 0.999) then
									if q.Parent ~= fZ then
										pOK = false
									end
									if q.Parent ~= fP then
										zOK = false
									end
								end
							end
						end
						for _, f in fills do
							if x + 0.7 > f.lo.X and x - 0.7 < f.hi.X and z + 0.7 > f.lo.Z and z - 0.7 < f.hi.Z then
								if f.f ~= fZ and y + 0.25 < f.hi.Y and y + 4.65 > f.lo.Y then
									pOK = false
								end
								if f.f ~= fP and y + 1.1 < f.hi.Y and y + 4.7 > f.lo.Y then
									zOK = false
								end
							end
						end
						if pOK or zOK then
							local nd = { x = x, y = y, z = z, ix = ix, iz = iz, p = pOK, zz = zOK, part = h.Instance }
							nd.wide = zOK and not wm:Blockcast(CFrame.new(base + up * 1.1), boxW, up * 3.6, rpZ)
							table.insert(nodes, nd)
							list = list or {}
							table.insert(list, nd)
						end
					end
					o = h.Position - up * 0.05
					if o.Y < bottom then
						break
					end
				end
				if list then
					cols[ix .. ":" .. iz] = list
				end
			end
			rows += 1
			if rows % 6 == 0 then
				task.wait()
			end
		end
		log(string.format("surfaces %d", #nodes))
		-- 2. floods
		local function nearestNode(pos, needP)
			local ix, iz = math.floor(pos.X / S + 0.5), math.floor(pos.Z / S + 0.5)
			local best, bd = nil, 7
			for dx = -3, 3 do -- (a spawn inside its drawer bank / hatch: the floor beside it)
				for dz = -3, 3 do
					for _, nd in cols[(ix + dx) .. ":" .. (iz + dz)] or {} do
						local dy = pos.Y - nd.y
						if dy > -1 and dy < bd and (needP and nd.p or not needP and nd.zz) then
							best, bd = nd, dy
						end
					end
				end
			end
			return best
		end
		local function clearBetween(a, b, rp, heights)
			local hy = math.max(a.y, b.y)
			-- a hop up or a drop: the column over the lower one is open up to the higher one (a drop through a floor slab
			-- or a ceiling between the two read as a move before: "perches" under the theatre floor)
			if math.abs(b.y - a.y) > 1 then
				local low = a.y < b.y and a or b
				if wm:Raycast(Vector3.new(low.x, low.y + 0.5, low.z), Vector3.new(0, hy - low.y + 1.5, 0), rp) then
					return false
				end
			end
			for _, hh in heights do
				local o = Vector3.new(a.x, hy + hh, a.z)
				if wm:Raycast(o, Vector3.new(b.x - a.x, 0, b.z - a.z), rp) then
					return false
				end
			end
			return true
		end
		local par = {} -- player flood: how each node was first reached (the climb chain of a safe top)
		local function flood(seeds, kind)
			local seen, queue, head = {}, {}, 1
			for _, s in seeds do
				if s and not seen[s] then
					seen[s] = true
					table.insert(queue, s)
				end
			end
			local steps = 0
			while head <= #queue do
				local a = queue[head]
				head += 1
				for dx = -1, 1 do
					for dz = -1, 1 do
						if dx ~= 0 or dz ~= 0 then
							for _, b in cols[(a.ix + dx) .. ":" .. (a.iz + dz)] or {} do
								if not seen[b] then
									local rise = b.y - a.y
									local okMove
									if kind == "p" then
										okMove = b.p and rise <= CFG.jump and rise >= -30 and clearBetween(a, b, rpP, { 1.2, 3.6 })
									else
										okMove = b.zz and rise <= CFG.zstep and rise >= -12 and clearBetween(a, b, rpZ, { 1.6, 3.8 })
									end
									if okMove then
										if kind == "p" then
											par[b] = a
										end
										seen[b] = true
										table.insert(queue, b)
									end
								end
							end
						end
					end
				end
				steps += 1
				if steps % 3000 == 0 then
					task.wait()
				end
			end
			return seen
		end
		local pSeen = flood({ nearestNode(level.PlayerSpawn.Position, true) }, "p")
		local zSeeds = {}
		for _, folder in { level:FindFirstChild("Spawns"), level:FindFirstChild("Windows"), level:FindFirstChild("Entries") } do
			for _, d in (folder and folder:GetDescendants() or {}) do
				if d:IsA("BasePart") and (folder.Name == "Spawns" or d.Name == "Inside" or d.Name == "Exit") then
					table.insert(zSeeds, nearestNode(d.Position + Vector3.new(0, 1, 0), false))
				end
			end
		end
		local zSeen = flood(zSeeds, "z")
		local np, nz = 0, 0
		for _ in pSeen do np += 1 end
		for _ in zSeen do nz += 1 end
		log(string.format("player-reachable %d, zombie-reachable %d (seeds %d)", np, nz, #zSeeds))
		-- 3. hits
		local R = CFG.reach
		local cr = math.ceil((R + CFG.over) / S)
		local function hittable(p, rule)
			for dx = -cr, cr do
				for dz = -cr, cr do
					for _, z in cols[(p.ix + dx) .. ":" .. (p.iz + dz)] or {} do
						if zSeen[z] then
							local d = Vector2.new(p.x - z.x, p.z - z.z).Magnitude
							local dy = p.y - z.y
							if d <= R + CFG.over and dy <= CFG.up and dy >= -CFG.down then
								if rule == "old" then
									if (math.abs(dy) <= 3 and d <= R) then
										return true
									end
									if dy > 3 and d <= R + 2.2 and not wm:Raycast(Vector3.new(z.x, z.y + 4.5, z.z), Vector3.new(p.x, p.y + 3, p.z) - Vector3.new(z.x, z.y + 4.5, z.z), rpZ) then
										return true
									end
								else -- as Zombie/Reach.dist
									if d <= 0.5 then
										if dy <= 3 then
											return true
										end
									else
										local knee = z.y + 1.2
										local u = Vector3.new(p.x - z.x, 0, p.z - z.z).Unit
										local a = Vector3.new(z.x, knee, z.z) + u * 0.6
										local b = Vector3.new(p.x, knee, p.z) - u * 0.4
										local low = (b - a):Dot(u) > 0 and wm:Raycast(a, b - a, rpZ) ~= nil
										if low or dy > 3 then
											local h0 = Vector3.new(z.x, z.y + 4.4, z.z)
											-- (the high line goes over the zombie-only fillers: rpB)
											if d - CFG.over <= R and not wm:Raycast(h0, Vector3.new(p.x, p.y + 4.5, p.z) - h0, rpB) then
												return true
											end
										elseif d <= R then
											return true
										end
									end
								end
							end
						end
					end
				end
			end
			return false
		end
		-- the old rule first (counts only), then CFG.rule (listed)
		local unsafe = {}
		for _, rule in { "old", CFG.rule } do
			unsafe = {}
			local k, nu = 0, 0
			for nd in pSeen do
				if not hittable(nd, rule) then
					unsafe[nd] = true
					nu += 1
				end
				k += 1
				if k % 1500 == 0 then
					task.wait()
				end
			end
			log(string.format("rule %s: unhittable player nodes %d", rule, nu))
		end
		-- 4. clusters of unsafe nodes (player moves between them)
		local done, clusters = {}, {}
		for nd in unsafe do
			if not done[nd] then
				local c, q, h = {}, { nd }, 1
				done[nd] = true
				while h <= #q do
					local a = q[h]
					h += 1
					table.insert(c, a)
					for dx = -1, 1 do
						for dz = -1, 1 do
							for _, b in cols[(a.ix + dx) .. ":" .. (a.iz + dz)] or {} do
								if unsafe[b] and not done[b] and math.abs(b.y - a.y) <= 1.5 then
									done[b] = true
									table.insert(q, b)
								end
							end
						end
					end
				end
				table.insert(clusters, c)
			end
		end
		local function floorUnder(c)
			-- the highest zombie floor within 8 studs under the cluster's lowest node
			local a = c[1]
			local ylo = math.huge
			for _, nd in c do
				ylo = math.min(ylo, nd.y)
			end
			local best = nil
			for dx = -6, 6 do
				for dz = -6, 6 do
					for _, z in cols[(a.ix + dx) .. ":" .. (a.iz + dz)] or {} do
						if zSeen[z] and z.y <= ylo + 0.5 and z.y > ylo - 14 and (not best or z.y > best) then
							best = z.y
						end
					end
				end
			end
			return best, ylo
		end
		table.sort(clusters, function(a, b)
			return #a > #b
		end)
		local tops, pockets, tall = 0, 0, 0
		for _, c in clusters do
			if #c >= CFG.minCluster then
				local sx, sz = 0, 0
				local names = {}
				local bx0, bx1, bz0, bz1 = math.huge, -math.huge, math.huge, -math.huge
				for _, nd in c do
					sx += nd.x
					sz += nd.z
					bx0, bx1, bz0, bz1 = math.min(bx0, nd.x), math.max(bx1, nd.x), math.min(bz0, nd.z), math.max(bz1, nd.z)
					local m = nd.part
					local nm = m and (m.Parent and m.Parent:IsA("Model") and m.Parent.Name or m.Name) or "?"
					names[nm] = (names[nm] or 0) + 1
				end
				local zf, ylo = floorUnder(c)
				local rise = zf and (ylo - zf) or nil
				local class = rise == nil and "NOZOMBIEFLOOR" or rise > 1.5 and "TOP" or "POCKET"
				if class == "TOP" then
					tops += 1
					if rise > CFG.up then
						tall += 1
					end
				elseif class == "POCKET" then
					pockets += 1
				end
				local nl = {}
				for nm, v in names do
					table.insert(nl, nm .. "x" .. v)
				end
				table.sort(nl)
				-- box = the nodes' rect + half a cell: a PerchCaps { box = { cx, y, cz, sx, sz } } entry covers it
				local spot = { class = class, n = #c, x = sx / #c, z = sz / #c, y = ylo, rise = rise, on = table.concat(nl, " "),
					box = { (bx0 + bx1) / 2, ylo, (bz0 + bz1) / 2, bx1 - bx0 + S, bz1 - bz0 + S } }
				table.insert(_G.safeSpots, spot)
				-- the climb up to it: each change of level on the way from the spawn (stepping stones to cap)
				local chain, cur, lastY = {}, c[1], nil
				while cur and #chain < 6 do
					if not lastY or math.abs(cur.y - lastY) > 0.4 then
						local pt = cur.part
						table.insert(chain, string.format("%.1f %s", cur.y, pt and (pt.Parent and pt.Parent:IsA("Model") and pt.Parent.Name or pt.Name) or "?"))
						lastY = cur.y
					end
					cur = par[cur]
				end
				spot.chain = chain
				log(string.format("SAFE %s n=%d at (%.1f, %.1f, %.1f) rise=%s box={%.2f,%.2f,%.2f,%.1f,%.1f} on %s | via %s", class, #c, spot.x, ylo, spot.z,
					rise and string.format("%.1f", rise) or "-", spot.box[1], spot.box[2], spot.box[3], spot.box[4], spot.box[5], spot.on:sub(1, 60), table.concat(chain, " < ")))
			end
		end
		log(string.format("SAFE clusters (>= %d nodes): %d  (TOP %d of which over UP %d, POCKET %d)  rule=%s", CFG.minCluster, #_G.safeSpots, tops, tall, pockets, CFG.rule))
		-- 5. zombie pockets: narrow nodes the shared path agent can't leave
		if CFG.paths then
			local path = PS:CreatePath({ AgentRadius = 1.8, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 4 })
			local narrow = PS:CreatePath({ AgentRadius = 1.2, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 4 })
			local stuck, tested = {}, 0
			local function slot(nd)
				-- walled in close on two opposite sides at knee height (between two pew rows, a prop and a wall)
				local o = Vector3.new(nd.x, nd.y + 1.6, nd.z)
				for _, axis in { Vector3.xAxis, Vector3.zAxis } do
					if wm:Raycast(o, axis * 2.4, rpZ) and wm:Raycast(o, -axis * 2.4, rpZ) then
						return true
					end
				end
				return false
			end
			for nd in zSeen do
				if not nd.wide and slot(nd) and tested < CFG.maxPaths then
					-- a roomy zombie node 6..16 away
					local goal = nil
					for r = 4, 10 do
						for _, o in { { r, 0 }, { -r, 0 }, { 0, r }, { 0, -r } } do
							for _, g in cols[(nd.ix + o[1]) .. ":" .. (nd.iz + o[2])] or {} do
								if zSeen[g] and g.wide and math.abs(g.y - nd.y) < 1.5 then
									goal = g
									break
								end
							end
							if goal then break end
						end
						if goal then break end
					end
					if goal then
						tested += 1
						local from, to = Vector3.new(nd.x, nd.y + 3, nd.z), Vector3.new(goal.x, goal.y + 3, goal.z)
						local okp = pcall(path.ComputeAsync, path, from, to)
						if not okp or path.Status ~= Enum.PathStatus.Success then
							okp = pcall(narrow.ComputeAsync, narrow, from, to) -- Zombie/Mover's fallback agent
						end
						if not okp or path.Status ~= Enum.PathStatus.Success and narrow.Status ~= Enum.PathStatus.Success then
							table.insert(stuck, nd)
						end
					end
				end
			end
			-- cluster the stuck nodes
			local sdone, sclusters = {}, {}
			local sset = {}
			for _, nd in stuck do sset[nd] = true end
			for _, nd in stuck do
				if not sdone[nd] then
					local c, q, h = {}, { nd }, 1
					sdone[nd] = true
					while h <= #q do
						local a = q[h]
						h += 1
						table.insert(c, a)
						for dx = -1, 1 do
							for dz = -1, 1 do
								for _, b in cols[(a.ix + dx) .. ":" .. (a.iz + dz)] or {} do
									if sset[b] and not sdone[b] then
										sdone[b] = true
										table.insert(q, b)
									end
								end
							end
						end
					end
					table.insert(sclusters, c)
				end
			end
			table.sort(sclusters, function(a, b) return #a > #b end)
			_G.stuckSpots = {}
			for _, c in sclusters do
				local sx, sz, names = 0, 0, {}
				local bx0, bx1, bz0, bz1 = math.huge, -math.huge, math.huge, -math.huge
				for _, nd in c do
					sx += nd.x
					sz += nd.z
					bx0, bx1, bz0, bz1 = math.min(bx0, nd.x), math.max(bx1, nd.x), math.min(bz0, nd.z), math.max(bz1, nd.z)
				end
				local nl = {}
				local x, z = sx / #c, sz / #c
				-- what is round it: models of colliding parts within 3 studs at knee height
				local hitm = {}
				for _, nd in c do
					for _, dir in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
						local h = wm:Raycast(Vector3.new(nd.x, nd.y + 1.6, nd.z), dir * 3, rpZ)
						if h then
							local m = h.Instance.Parent and h.Instance.Parent:IsA("Model") and h.Instance.Parent.Name or h.Instance.Name
							hitm[m] = true
						end
					end
				end
				for m in hitm do table.insert(nl, m) end
				table.sort(nl)
				-- box: a PerchCaps { kind = "zombie", box = ... } entry over the slot's nodes
				local box = { (bx0 + bx1) / 2, c[1].y, (bz0 + bz1) / 2, bx1 - bx0 + S, bz1 - bz0 + S }
				table.insert(_G.stuckSpots, { n = #c, x = x, z = z, y = c[1].y, by = nl, box = box })
				log(string.format("STUCK n=%d at (%.1f, %.1f, %.1f) box={%.2f,%.2f,%.2f,%.1f,%.1f} by %s", #c, x, c[1].y, z,
					box[1], box[2], box[3], box[4], box[5], table.concat(nl, " "):sub(1, 100)))
			end
			log(string.format("STUCK clusters %d (narrow zombie nodes tested %d, no path out %d)", #sclusters, tested, #stuck))
		end
		_G.safeState = { cols = cols, pSeen = pSeen, zSeen = zSeen, par = par, wm = wm, S = S, rpP = rpP, rpZ = rpZ }
		if not CFG.keep then
			wm:Destroy()
		end
	end)
	if not ok then
		log("ERROR " .. tostring(err))
		local wm = workspace.CurrentCamera and workspace.CurrentCamera:FindFirstChild("SafeSpotScan") or game:GetService("ServerStorage"):FindFirstChild("SafeSpotScan")
		if wm then wm:Destroy() end
	end
	_G.safeDone = true
end)
return "started"
