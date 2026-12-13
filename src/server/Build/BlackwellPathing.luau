-- Blackwell zombie ways in + collision fixes for zombie paths (maps/Blackwell/PATHING.md). Edit-time only, idempotent,
-- touches nothing the user placed by hand. Runs alone in Studio Edit:
--   require(game.ServerScriptService.Server.Build.BlackwellPathing:Clone()).apply()
-- and BuildBlackwell.build() calls it last (after UserEdits).
-- What it does:
--   1. Column sets kept as ONE Box-fidelity mesh each (HallColumns, TheatreColumns, ChapelColumns: collision_rules.json
--      sent them to ".*": "box") were solid invisible blocks: 24 x 18 round the lift in front of the player spawn, the whole
--      theatre pit up to y 13.4, a 17-wide wall across the chapel nave. Their meshes stop colliding and every column gets
--      its own invisible post. The morgue drawer banks (Box too, their two open drawers made the box reach 6 studs past
--      the drawer faces) get a body box + one box per open drawer.
--   2. Story ways in (Zombie/Entry): 3 padded-cell bursts (replace CellSpawn_*), 4 morgue body drawers (replace the two
--      plain Ground_Z8 spawns that appeared in plain sight), the dead lift in the stair hall, and steam-tunnel hatches
--      (the asylum's heating tunnels = the "vents") in zones that had one way in or none.
--   3. Spawns attr Walk: Services/Zombies weighs spawns by walked distance (Zombie/Travel).
local Here = script.Parent or game:GetService("ServerScriptService").Server.Build
local Hooks = require((Here :: any).BlackwellHooks:Clone())

local M = {}

local GHOST = { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false }
local POST = { Transparency = 1, CanCollide = true, CanQuery = true, CanTouch = false }
local IRON = Color3.fromHex("3b3e41")

-- ---------------------------------------------------------------- 1. colliders
-- (Build numbers from maps/Blackwell/bw_hall.py column() + bw_zones.py: plinth 1.8 square, F2 16, slab 1.4, GD 2.2)
local function columns()
	local c = {}
	for _, fy in { { 0, 13.6 }, { 16, 29.6 } } do -- stair hall, both floors (2nd: bullets)
		for _, x in { -11.1, 11.1 } do
			for _, z in { -17.1, -1.0 } do
				table.insert(c, { "Hall", Vector3.new(x, fy[1], z), fy[2] - fy[1] })
			end
		end
	end
	for _, z in { 59, 73, 87 } do -- theatre pit, under the gallery edge girders
		for _, x in { -28.1, 28.1 } do
			table.insert(c, { "Theatre", Vector3.new(x, 0, z), 13.6 })
		end
	end
	for _, x in { 147, 152, 162 } do -- chapel, under the organ loft girder
		table.insert(c, { "Chapel", Vector3.new(x, 0, 29.1), 13.6 })
	end
	return c
end
local OFF = { "^HallColumns_", "^TheatreColumns_", "^ChapelColumns_", "^DrawerBank4x3" }

local function part(name, parent, size, cf, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in props or {} do
		p[k] = v
	end
	p.Parent = parent
	return p
end

local function matches(name: string, list): boolean
	for _, pat in list do
		if string.find(name, pat) then
			return true
		end
	end
	return false
end

local function colliders(structure: Instance, banks)
	local n = 0
	for _, p in structure:GetDescendants() do
		if p:IsA("MeshPart") and (matches(p.Name, OFF) or (p.Parent and matches(p.Parent.Name, OFF))) then
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
			p:SetAttribute("PathingOff", true) -- (BlackwellPathing: its posts in Structure.PathingColliders collide instead)
			n += 1
		end
	end
	local f = Instance.new("Model")
	f.Name = "PathingColliders"
	for i, c in columns() do
		part(c[1] .. "Post" .. i, f, Vector3.new(1.8, c[3], 1.8), CFrame.new(c[2] + Vector3.new(0, c[3] / 2, 0)), POST)
	end
	for i, b in banks do
		-- the closed bank body, and its drawers the mesh has standing open
		part("DrawerBank" .. i, f, b.body.Size, b.body.CFrame, POST)
		for k, o in b.open do
			part("DrawerOpen" .. i .. k, f, o.Size, o.CFrame, POST)
		end
	end
	f.Parent = structure
	return n
end

-- ---------------------------------------------------------------- 2. ways in
-- The morgue drawer banks (DrawerBank4x3, 4 columns x 3 rows, faces +z). Read off the kit mesh in Studio 2026-12-13.
local BANK = {
	face = 56.75, back = 49.05, top = -8.64, -- z of the drawer faces, z of the back, y of the top
	cols = { -5.0, -1.65, 1.75, 5.1 }, -- column centres, x from the bank centre
	rowY = -16.14, -- bottom row centre
	front = Vector3.new(3.05, 2.5, 0.2),
	open = { 3 }, -- columns whose bottom drawer the mesh has standing open
	openTo = 62.75, -- z the open drawers reach
}
local BANKS = { -4, 14 } -- bank centres, x
-- drawers that open: { bank index, column, side to roll off (-1 west / 1 east) }
local DRAWERS = { { 1, 1, -1 }, { 1, 4, 1 }, { 2, 1, -1 }, { 2, 4, 1 } }

-- steam-tunnel hatches: { name, zone, floor point, facing (into the room) }
local HATCHES = {
	{ "Hatch_HallSE", 1, Vector3.new(31, 0, 23), Vector3.new(-1, 0, -1) },
	{ "Hatch_RecW", 3, Vector3.new(46, 0, 20), Vector3.new(1, 0, 0) },
	{ "Hatch_Chapel", 3, Vector3.new(150, 0, 40), Vector3.new(0, 0, -1) },
	{ "Hatch_RearW", 5, Vector3.new(-74, 0, 42), Vector3.new(1, 0, 0) },
	{ "Hatch_RearE", 5, Vector3.new(90, 0, 42), Vector3.new(-1, 0, 0) },
	{ "Hatch_Suite", 5, Vector3.new(-96, 0, 88), Vector3.new(1, 0, -1) },
	{ "Hatch_Gen", 8, Vector3.new(56, -18, 86), Vector3.new(0, 0, -1) },
}
-- the dead lift: crouched in the wrecked car, over its crumpled front into the stair hall
local LIFT = { start = Vector3.new(0, 0, -4.5), exit = Vector3.new(0, 0, -11.5) }
-- spawns these replace
local REMOVE = { "^CellSpawn_", "^Ground_Z8_" }

local function floorAt(pos: Vector3, structure): number?
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { structure }
	local hit = workspace:Raycast(pos + Vector3.new(0, 4, 0), Vector3.new(0, -10, 0), rp)
	return hit and hit.Position.Y
end

-- a clear floor point near pos (a 3 x 5 x 3 body fits), searched out to `out` studs. Real geometry (GetPartsInPart):
-- the hall's precise walls have bounding boxes over the whole hall, so a bounds test found no room anywhere in it.
local function clearSpot(pos: Vector3, structure, out: number?): Vector3?
	local half = Vector3.new(1.5, 2.5, 1.5)
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Include
	op.FilterDescendantsInstances = { structure }
	op.RespectCanCollide = true
	local probe = Instance.new("Part")
	probe.Anchored, probe.CanCollide, probe.CanQuery, probe.CanTouch, probe.Transparency = true, false, false, false, 1
	probe.Size = half * 2
	probe.Parent = workspace
	local found
	for r = 0, out or 6, 1 do
		local n = r == 0 and 1 or math.floor(r * 4)
		for i = 1, n do
			local a = i / n * math.pi * 2
			local at = pos + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			local y = floorAt(at, structure)
			if y and math.abs(y - pos.Y) <= 1.5 then
				probe.CFrame = CFrame.new(at.X, y + half.Y + 0.3, at.Z)
				if #workspace:GetPartsInPart(probe, op) == 0 then
					found = Vector3.new(at.X, y, at.Z)
					break
				end
			end
		end
		if found then
			break
		end
	end
	probe:Destroy()
	return found
end

local function spawnPoint(spawns, name, at: Vector3, zone: number, attrs)
	local sp = part(name, spawns, Vector3.one, CFrame.new(at + Vector3.yAxis * 3), GHOST)
	sp:SetAttribute("Zone", zone)
	sp:SetAttribute("Ground", true)
	sp:SetAttribute("Pathing", true) -- (made by BlackwellPathing: removed + remade on every apply)
	for k, v in attrs do
		sp:SetAttribute(k, v)
	end
	return sp
end

local function drawer(entries, name, bx: number, col: number)
	local m = Instance.new("Model")
	m.Name = name
	m:SetAttribute("Reach", 5)
	local x = bx + BANK.cols[col]
	local y = BANK.rowY
	local steel = { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Material = Enum.Material.Metal, MaterialVariant = "LK_WallMetal" }
	local function with(t, extra)
		local c = table.clone(t)
		for k, v in extra do
			c[k] = v
		end
		return c
	end
	-- dark opening over the mesh's own drawer front, shown while the tray is out
	part("Hole", m, Vector3.new(BANK.front.X - 0.1, BANK.front.Y - 0.1, 0.04), CFrame.new(x, y, BANK.face + 0.03),
		with(steel, { Color = Color3.fromHex("141516"), Material = Enum.Material.SmoothPlastic, MaterialVariant = "", Transparency = 1 }))
	local fz = BANK.face + 0.06 + BANK.front.Z / 2
	-- (matches the kit's own fronts: its front chunk colour + the look pass's LK_WallMetal, a pull bar high up, the card
	-- label low right)
	part("Front", m, BANK.front, CFrame.new(x, y, fz), with(steel, { Color = Color3.fromHex("788088") }))
	part("Handle", m, Vector3.new(1.1, 0.14, 0.12), CFrame.new(x - 0.1, y + 0.55, fz + 0.15), with(steel, { Color = Color3.fromHex("8d959d") }))
	part("Label", m, Vector3.new(0.55, 0.32, 0.03), CFrame.new(x + 0.8, y - 0.35, fz + 0.11),
		with(steel, { Color = Color3.fromHex("afa995"), Material = Enum.Material.Plaster, MaterialVariant = "" }))
	-- the slab the body lies on, inside the bank behind the front (LookVector = out of the bank)
	local depth = 6
	part("Slot", m, Vector3.new(2.7, 0.12, depth), CFrame.lookAt(Vector3.new(x, y - 1.1, BANK.face - depth / 2 + 0.05),
		Vector3.new(x, y - 1.1, BANK.face + 10)), with(steel, { Color = Color3.fromHex("8d949b") }))
	m.Parent = entries
	return m
end

local function hatch(entries, name, at: Vector3, face: Vector3)
	local m = Instance.new("Model")
	m.Name = name
	local look = Vector3.new(face.X, 0, face.Z).Unit
	-- the lid hinges on the edge behind the zombie (it climbs out facing `face`, the lid stands up at its back)
	local cf = CFrame.lookAt(at, at + look)
	local deco = { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Material = Enum.Material.Metal, Color = IRON }
	local hole = table.clone(deco)
	hole.Color, hole.Material, hole.Transparency = Color3.fromHex("0e0f10"), Enum.Material.SmoothPlastic, 1
	part("Hole", m, Vector3.new(3.6, 0.02, 3.6), cf + Vector3.new(0, 0.02, 0), hole)
	for i, o in { { 0, 2.05, 4.5, 0.4 }, { 0, -2.05, 4.5, 0.4 }, { 2.05, 0, 0.4, 3.7 }, { -2.05, 0, 0.4, 3.7 } } do
		part("Rim" .. i, m, Vector3.new(o[3], 0.1, o[4]), cf * CFrame.new(o[1], 0.05, o[2]), deco)
	end
	local lid = part("Lid", m, Vector3.new(3.7, 0.14, 3.7), cf + Vector3.new(0, 0.09, 0),
		{ Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Material = Enum.Material.DiamondPlate, Color = IRON })
	-- hinge on the lid's back edge (+Z of the lid frame = behind the zombie): Entry turns the lid about its X axis.
	-- (cf looks along `look`; its +Z axis points back, so the back edge is at local +Z, the lid runs toward -Z from it)
	local hinge = Instance.new("Attachment")
	hinge.Name = "Hinge"
	hinge.CFrame = CFrame.new(0, 0, 1.85) * CFrame.Angles(0, math.pi, 0)
	hinge.Parent = lid
	m.Parent = entries
	return m
end

local STATION = { box = true, perk = true, vaultcell = true, power = true, powerbox = true, spawn = true, gunsmith = true, fuse = true, file = true, keypart = true }
local function stations(level)
	local t = {}
	for _, h in Hooks do
		if STATION[h.kind] then
			table.insert(t, { h.name, h.pos })
		end
	end
	for _, b in level.Buyables:GetChildren() do
		if b:IsA("BasePart") then
			table.insert(t, { b.Name, b.Position })
		end
	end
	for _, w in require(game:GetService("ReplicatedStorage").Shared.Config.WallBuysBlackwell) do
		table.insert(t, { "Wall_" .. w.Weapon, w.Pos })
	end
	return t
end

function M.apply()
	local level = workspace.Map.Level1
	local structure, spawns = level.Structure, level.Spawns
	for _, n in { "Entries" } do
		local old = level:FindFirstChild(n)
		if old then
			old:Destroy()
		end
	end
	local oldCol = structure:FindFirstChild("PathingColliders")
	if oldCol then
		oldCol:Destroy()
	end
	local removed = 0
	for _, s in spawns:GetChildren() do
		if s:GetAttribute("Pathing") or matches(s.Name, REMOVE) then
			s:Destroy()
			removed += 1
		end
	end

	-- 1. colliders (the drawer banks: body + the drawers the mesh has open)
	local banks = {}
	for i, bx in BANKS do
		local h = BANK.top - (-18)
		local b = { open = {} }
		b.body = { Size = Vector3.new(13, h, BANK.face - BANK.back), CFrame = CFrame.new(bx, -18 + h / 2, (BANK.face + BANK.back) / 2) }
		for _, c in BANK.open do
			local len = BANK.openTo - BANK.face
			table.insert(b.open, { Size = Vector3.new(BANK.front.X, BANK.front.Y, len), CFrame = CFrame.new(bx + BANK.cols[c], BANK.rowY, BANK.face + len / 2) })
		end
		banks[i] = b
	end
	local off = colliders(structure, banks)

	-- 2. ways in
	local entries = Instance.new("Folder")
	entries.Name = "Entries"
	entries.Parent = level
	local made, warns = {}, {}
	local function exitAt(pos: Vector3, name: string): Vector3
		local at = clearSpot(pos, structure, 4)
		if not at then
			table.insert(warns, name .. " no clear exit")
			return pos
		end
		return at
	end
	-- padded cells: start at the back of the cell, burst out through the door
	for _, h in Hooks do
		if h.kind == "zspawn" then
			local look = (CFrame.Angles(0, math.rad(h.yaw or 0), 0)).LookVector
			local start = clearSpot(h.pos - look * 9, structure, 3) or (h.pos - look * 9)
			local exit = exitAt(h.pos + look * 4, h.name)
			local name = string.gsub(h.name, "^CellSpawn_", "Cell_")
			table.insert(made, spawnPoint(spawns, name, start, h.attrs.Zone or 4, { Entry = "cell", Exit = exit, Burst = true }))
		end
	end
	-- morgue drawers
	for i, d in DRAWERS do
		local bx = BANKS[d[1]]
		local name = "Drawer_" .. i
		drawer(entries, name, bx, d[2])
		local x = bx + BANK.cols[d[2]]
		local exit = exitAt(Vector3.new(x + d[3] * 2.9, -18, BANK.face + 3.2), name)
		table.insert(made, spawnPoint(spawns, name, exit, 8, { Entry = "drawer", Exit = exit, Tray = name }))
	end
	-- the lift
	do
		local y = floorAt(LIFT.start, structure) or 0
		local exit = exitAt(LIFT.exit, "Lift")
		table.insert(made, spawnPoint(spawns, "Lift_Hall", Vector3.new(LIFT.start.X, y, LIFT.start.Z), 1, { Entry = "lift", Exit = exit }))
	end
	-- hatches
	for _, h in HATCHES do
		local at = clearSpot(h[3], structure, 4)
		if not at then
			table.insert(warns, h[1] .. " no clear floor")
		else
			hatch(entries, h[1], at, h[4])
			table.insert(made, spawnPoint(spawns, h[1], at, h[2], { Entry = "hatch", Exit = at, Tray = h[1], Face = Vector3.new(h[4].X, 0, h[4].Z).Unit }))
		end
	end
	spawns:SetAttribute("Walk", true)

	-- 8-stud rule: no way in near a station, a wall buy, a buyable or the player spawn
	local near = {}
	local st = stations(level)
	table.insert(st, { "PlayerSpawn", level.PlayerSpawn.Position - Vector3.new(0, 3, 0) })
	for _, sp in made do
		local e = sp:GetAttribute("Exit")
		for _, s in st do
			local d = Vector3.new(e.X - s[2].X, 0, e.Z - s[2].Z).Magnitude
			if d < 8 and math.abs(e.Y - s[2].Y) < 8 then
				table.insert(near, string.format("%s %.1f from %s", sp.Name, d, s[1]))
			end
		end
	end
	return string.format("BlackwellPathing: %d ways in, %d old spawns removed, %d meshes off collision | warn: %s | near: %s",
		#made, removed, off, #warns > 0 and table.concat(warns, "; ") or "-", #near > 0 and table.concat(near, "; ") or "-")
end

return M
