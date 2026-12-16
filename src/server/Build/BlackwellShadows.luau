-- Blackwell: what MAY cast a shadow (CastShadow in the place). The client (World/Shadows) then lets a prop cast only while
-- a light that throws visible shadows reaches it: the flashlight, a lamp, a boss or cutscene light.
-- The walls and roofs always cast: not for shadows you see, but they keep the sky's light out of the rooms. Of each wall's
-- colour pieces only the WALL biggest solid ones (no thin trims): the rooms look the same (2026-12-16, seven rooms compared).
-- Don't swap them for one simple or merged hidden mesh: same shape, yet the engine lights the rooms 6-16% darker.
--   after adding props, by hand in Edit: require(Build.BlackwellShadows).apply(workspace.Map.Level1)  -- only writes CastShadow
local BlackwellShadows = {}

local WALL, SOLID = 3, 1.2 -- pieces a wall or roof; studs through
local SKIN = { "brick", "plaster", "concrete", "paint", "tile" }
local SHAPERS, BIG_SHAPERS = 2, 4 -- pieces a prop / a landmark or a dressed wall casts with (its colours lie over each other)
local BIG = { "Gazebo", "Fountain", "GrandArch", "Colonnade", "DeadTree", "IronGate", "BwDress", "Cage" }
local SMALL = 2 -- studs

local function may(p: BasePart, path: string): boolean
	local s, top = p.ExtentsSize, p.ExtentsCFrame.Position.Y + p.ExtentsSize.Y / 2
	if p.Transparency == 1 or p.Material == Enum.Material.Neon or p.Material == Enum.Material.Glass then
		return false
	elseif path:find("Shell_") or path:find("Roof_") or path:find("HallWalls") or path:find("Ground") then
		return top < 0.3 and s.Y > 4 and path:find("Shell_") ~= nil -- (below ground: they stop the flashlight)
	elseif s.Y < 0.3 or path:find("Decal") or path:find("Collider") or path:find("WardenSecret") then
		return false -- flat on the floor
	end
	return math.max(s.X, s.Y, s.Z) > SMALL
end

-- the walls and roofs that keep the sky out
local function walls(level: Instance, yes: { [BasePart]: boolean })
	local of: { [string]: { BasePart } } = {}
	for _, p in level:GetDescendants() do
		if not p:IsA("BasePart") or p.Transparency == 1 then
			continue
		end
		local c, s, n = p.ExtentsCFrame.Position, p.ExtentsSize, p.Name
		if c.Y + s.Y / 2 < 0.3 or math.min(s.X, s.Y, s.Z) < SOLID then
			continue
		end
		local wall = n:find("^Roof_") ~= nil
		if not wall and (n:find("^Shell_") or n:find("^HallWalls")) and c.Y >= -3 and math.max(s.X, s.Z) > 6 then
			for _, m in SKIN do
				wall = wall or n:find(m, 1, true) ~= nil
			end
		end
		if wall then
			local k = n:gsub("_C%d+$", "")
			of[k] = of[k] or {}
			table.insert(of[k], p)
		end
	end
	for _, g in of do
		table.sort(g, function(a, b)
			local x, y = a.ExtentsSize, b.ExtentsSize
			return x.X * x.Y * x.Z > y.X * y.Y * y.Z
		end)
		for i = 1, math.min(WALL, #g) do
			yes[g[i]] = true
		end
	end
end

-- per prop, its biggest pieces
local function shapers(level: Instance): { [BasePart]: boolean }
	local groups: { [Instance]: { BasePart } } = {}
	local yes = {}
	for _, p in level:GetDescendants() do
		if p:IsA("BasePart") and may(p, p:GetFullName()) then
			local m = p.Parent
			if p:FindFirstAncestor("Static") or not m:IsA("Model") then
				yes[p] = true
			else
				groups[m] = groups[m] or {}
				table.insert(groups[m], p)
			end
		end
	end
	for m, g in groups do
		local n = SHAPERS
		for _, name in BIG do
			n = if m.Name:find(name) then BIG_SHAPERS else n
		end
		table.sort(g, function(a, b)
			return a.ExtentsSize.Magnitude > b.ExtentsSize.Magnitude
		end)
		for i = 1, math.min(n, #g) do
			yes[g[i]] = true
		end
	end
	return yes
end

function BlackwellShadows.apply(level: Instance): string
	local yes = shapers(level)
	walls(level, yes)
	local off, on = 0, 0
	for _, p in level:GetDescendants() do
		if p:IsA("BasePart") then
			local cast = yes[p] == true
			if p.CastShadow ~= cast then
				p.CastShadow = cast
			end
			on += cast and 1 or 0
			off += cast and 0 or 1
		end
	end
	return ("%d parts may cast, %d never"):format(on, off)
end

return BlackwellShadows
