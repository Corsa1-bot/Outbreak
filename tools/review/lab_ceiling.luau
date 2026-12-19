-- Map 3 (The Lab) ceiling gate, Edit mode, read-only (map3 fix 3, user: "by staff quarters there's a gap in the roof":
-- from HallA, over the Staff door, the hub's N wall stopped at the hub's lower ceiling and the strip above it looked into
-- the dark void over the hub's roof. lab_sky passed: the void is dark, not sky).
-- Per room (its `<Room>_Floor` + `<Room>_Roof*` / `_Ceil` shell boxes): (1) rays UP from a 4-stud grid over the floor must meet
-- something within REACH over the roof's underside; (2) rays OUT at the top of every wall (just under the roof), every 4
-- studs along each side, from 4 inside the floor's edge, must meet something within REACH past the edge. Only the shell
-- (collide / query parts) is hit: no CanQuery is forced. One side / one grid row per frame (task.wait).
-- Prints "CEIL <room> up|wall (x, y, z)" (capped) and "LAB_CEILING CLEAN|FAIL n (rays)".
local REACH = 3
local Build = game:GetService("ServerScriptService").Server.Build
local Layout = require(Build.LabLayout:Clone())
local level = workspace.Map.Level1
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { level.Structure, level:FindFirstChild("Windows") or level.Structure }
local byName = {}
for _, b in Layout.Boxes do
	byName[b.n] = b
end
local fails, rays, out, shown = 0, 0, {}, {}
local function fail(room: string, kind: string, p: Vector3)
	fails += 1
	local key = ("%s %s %d,%d"):format(room, kind, math.floor(p.X / 8), math.floor(p.Z / 8))
	if not shown[key] then
		shown[key] = true
		table.insert(out, ("CEIL %s %s (%.0f, %.1f, %.0f)"):format(room, kind, p.X, p.Y, p.Z))
	end
end
local rooms, roofY = {}, {}
for _, b in Layout.Boxes do
	local room = string.match(b.n, "^(.+)_Floor$")
	if room and b.k == "floor" and (b.yaw or 0) == 0 then
		-- its ceiling: the lowest underside of its own `_Roof*` / `_Ceil` boxes (the cafe + server roofs come in parts)
		for _, c in Layout.Boxes do
			if c.k == "ceil" and (c.yaw or 0) == 0 and (string.match(c.n, "^" .. room .. "_Roof") or string.match(c.n, "^" .. room .. "_%a*Ceil$")) then
				roofY[room] = roofY[room] or {}
				table.insert(roofY[room], c)
			end
		end
		if roofY[room] then
			table.insert(rooms, room)
		end
	end
end
table.sort(rooms)
for _, room in rooms do
	local f = byName[room .. "_Floor"]
	local fy = f.c[2] + f.s[2] / 2
	-- the ceiling over a point: the lowest underside of the room's roof boxes covering it (nil: none of them does)
	local function roofAt(x: number, z: number): number?
		local best = nil
		for _, c in roofY[room] do
			if math.abs(x - c.c[1]) <= c.s[1] / 2 + 0.6 and math.abs(z - c.c[3]) <= c.s[3] / 2 + 0.6 then
				best = math.min(best or math.huge, c.c[2] - c.s[2] / 2)
			end
		end
		return best
	end
	local x0, x1, z0, z1 = f.c[1] - f.s[1] / 2, f.c[1] + f.s[1] / 2, f.c[3] - f.s[3] / 2, f.c[3] + f.s[3] / 2
	-- (1) up rays
	for x = x0 + 2, x1 - 2, 4 do
		for z = z0 + 2, z1 - 2, 4 do
			local o = Vector3.new(x, fy + 3, z)
			local ry = roofAt(x, z)
			local hit = workspace:Raycast(o, Vector3.new(0, 120, 0), rp)
			rays += 1
			if not hit or (ry and hit.Position.Y > ry + REACH) then
				-- (a floor cell under something else: an upper room's floor in the way is no gap; only no-hit / far-hit)
				fail(room, "up", o)
			end
		end
		task.wait()
	end
	-- (2) wall-top rays, just under the roof over each edge point
	do
		for _, side in { { "N", Vector3.zAxis }, { "S", -Vector3.zAxis }, { "W", Vector3.xAxis }, { "E", -Vector3.xAxis } } do
			local d = side[2]
			local alongX = math.abs(d.Z) > 0.5
			local a0, a1 = if alongX then x0 else z0, if alongX then x1 else z1
			for u = a0 + 2, a1 - 2, 4 do
				local ex, ez = if alongX then u else (if d.X > 0 then x1 else x0), if alongX then (if d.Z > 0 then z1 else z0) else u
				local ry = roofAt(ex - d.X * 4, ez - d.Z * 4)
				if not ry or ry - fy < 2.5 then
					continue
				end
				local y = ry - 0.4
				local edge = Vector3.new(ex, y, ez)
				local o = edge - d * 4 -- (4 in: a floor slab can run under its walls; a ray born inside a wall never hits it)
				local hit = workspace:Raycast(o, d * (4 + REACH + 1), rp)
				rays += 1
				if not hit or (hit.Position - o).Magnitude > 4 + REACH then
					-- open past the edge: a room / hall / stair beyond (walkable space: a ray down from there meets a floor
					-- 3+ under this one's ceiling, not a roof) is a doorway or a mouth; anything else (the dark void over a lower
					-- roof, a plenum, nothing) is a see-through strip
					local beyond = edge + d * 1.0
					local down = workspace:Raycast(beyond, Vector3.new(0, -(y - fy) - 8, 0), rp)
					local kind = down and down.Instance:GetAttribute("Kind")
					if not down or beyond.Y - down.Position.Y < 4 or kind == "ceil" or down.Instance.Name:match("Roof") then
						fail(room, "wall" .. side[1], o)
					end
				end
			end
			task.wait()
		end
	end
end
if #out > 60 then
	local n = #out
	out = table.move(out, 1, 60, 1, {})
	table.insert(out, ("... %d more"):format(n - 60))
end
table.insert(out, ("LAB_CEILING %s %d (%d rays, %d rooms)"):format(if fails == 0 then "CLEAN" else "FAIL", fails, rays, #rooms))
return table.concat(out, "\n")
