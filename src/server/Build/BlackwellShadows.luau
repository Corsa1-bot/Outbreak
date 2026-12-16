-- Blackwell: what MAY cast a shadow (CastShadow in the place). The client (World/Shadows) then lets a prop cast only while
-- a light that throws visible shadows reaches it: the flashlight, a lamp, a boss or cutscene light.
-- The walls and roofs always cast: not for shadows you see, but they keep the sky's light out of the rooms. Of each wall's
-- colour pieces only the WALL biggest solid ones (no thin trims): the rooms look the same (2026-12-16, seven rooms compared).
-- Don't swap them for one simple or merged hidden mesh: same shape, yet the engine lights the rooms 6-16% darker.
--   after adding props, by hand in Edit: require(Build.BlackwellShadows).apply(workspace.Map.Level1)  -- only writes CastShadow
local BlackwellShadows = {}

local WALL, SOLID = 3, 1.2 -- pieces a wall or roof; studs through
local SKIN = { "brick", "plaster", "concrete", "paint", "tile" }
local GARDEN = { 36, 141, -93, -36 } -- x0, x1, z0, z1
local LOGGIA = { 36, 140, -36, -10 } -- open arches

local function within(c: Vector3, b: { number }): boolean
	return c.X > b[1] and c.X < b[2] and c.Z > b[3] and c.Z < b[4]
end

-- props: the cages, the hall's columns, the garden side; nothing that stands under a roof
local function prop(p: BasePart, path: string): boolean
	local c, s = p.ExtentsCFrame.Position, p.ExtentsSize
	if p.Transparency == 1 or c.Y + s.Y / 2 < 0.3 or path:find("Shell_") or path:find("Roof_") or path:find("HallWalls") then
		return false
	elseif path:find("BlackwellDress") then
		return path:find("Facade") ~= nil and s.Magnitude > 8
	elseif path:find("CageBay") or path:find("Columns_iron") then
		return true
	elseif within(c, GARDEN) then
		return math.max(s.X, s.Y, s.Z) > 3
	end
	return within(c, LOGGIA) and c.Y < 14 and s.Magnitude > 3 and not path:find("Pendant")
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

function BlackwellShadows.apply(level: Instance): string
	local yes = {}
	walls(level, yes)
	local off, on = 0, 0
	for _, p in level:GetDescendants() do
		if p:IsA("BasePart") then
			local cast = yes[p] == true or prop(p, p:GetFullName())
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
