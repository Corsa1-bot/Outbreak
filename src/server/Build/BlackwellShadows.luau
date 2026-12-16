-- Blackwell: who casts a shadow. The moon is the only light that casts across the map, and it draws every caster again for
-- each of its shadow layers, so casters were most of the frame (2026-12-16: 1,500-2,100 draws beside 460-1,000 for the
-- picture). The building's shadow now comes from one hidden mesh a room, sunk inside its walls, floor and roof (BwShadowCore,
-- maps/Blackwell/bw_core.py); the ~390 visible wall pieces, every colour of every room, cast nothing.
--   core (asset 106188565982920): rebuild when a wall, window or roof moves:  .placeCore(workspace.Map.Level1, imported)
--   props: after adding any, by hand in Edit:            BlackwellShadows.apply(workspace.Map.Level1)  -- only writes CastShadow
-- Props: only in the garden and the loggia, where the moon falls, and only the pieces that shape a prop's shadow.
local BlackwellShadows = {}

local Centres = require(script.Parent.BlackwellCore)

local CORE = "BwShadowCore"
local GARDEN = { 36, 141, -93, -35 } -- x0, x1, z0, z1
local LOGGIA = { 36, 140, -36, -10 } -- open arches: the moon reaches in
local SHAPERS, BIG_SHAPERS = 2, 4 -- pieces a prop / a landmark casts with
local BIG = { "Gazebo", "Fountain", "GrandArch", "Colonnade", "DeadTree", "IronGate" }

local function within(c: Vector3, b: { number }): boolean
	return c.X > b[1] and c.X < b[2] and c.Z > b[3] and c.Z < b[4]
end

local function keeps(p: BasePart, path: string): boolean
	local c, s = p.ExtentsCFrame.Position, p.ExtentsSize
	if p.Name:find(CORE) then
		return true
	elseif path:find("BlackwellDress") then
		return path:find("Facade") ~= nil and s.Magnitude > 8
	elseif c.Y + s.Y / 2 < 0.3 then
		return false -- floors and everything underground
	elseif path:find("Roof_") or path:find("Shell_") or path:find("HallWalls") then
		return false -- the core's job
	elseif path:find("CageBay") or path:find("HallColumns_iron") then
		return true
	elseif within(c, GARDEN) and c.Z < LOGGIA[3] then
		return math.max(s.X, s.Y, s.Z) > 3
	elseif within(c, LOGGIA) and c.Y < 14 then
		return s.Magnitude > 3 and not path:find("Pendant")
	end
	return false
end

-- the few pieces that shape each prop's shadow: its biggest ones (the colours of one prop lie over each other)
local function shapers(level: Instance): { [BasePart]: boolean }
	local groups: { [Instance]: { BasePart } } = {}
	for _, p in level:GetDescendants() do
		if p:IsA("BasePart") and p.CastShadow and p.Parent:IsA("Model") and not p:GetFullName():find("Static") then
			local g = groups[p.Parent] or {}
			groups[p.Parent] = g
			table.insert(g, p)
		end
	end
	local drop = {}
	for m, g in groups do
		local n = SHAPERS
		for _, name in BIG do
			n = if m.Name:find(name) then BIG_SHAPERS else n
		end
		table.sort(g, function(a, b)
			return a.ExtentsSize.Magnitude > b.ExtentsSize.Magnitude
		end)
		for i = n + 1, #g do
			drop[g[i]] = true
		end
	end
	return drop
end

function BlackwellShadows.apply(level: Instance): string
	assert(level:FindFirstChild(CORE, true), "no shadow core placed: the moon would shine through the walls")
	local off, on = 0, 0
	local drop = shapers(level)
	for _, p in level:GetDescendants() do
		if p:IsA("BasePart") and p.CastShadow then
			if not drop[p] and keeps(p, p:GetFullName()) then
				on += 1
			else
				p.CastShadow = false
				off += 1
			end
		end
	end
	return ("%d parts stop casting, %d still cast"):format(off, on)
end

-- `imported` = the uploaded BlackwellCore model
function BlackwellShadows.placeCore(level: Instance, imported: Instance): string
	local static = level:FindFirstChild("Blackwell", true):FindFirstChild("Static")
	local brick, n = nil, 0 -- (worn as the outer walls: one old gap in the theatre's back wall shows it)
	for _, p in static:GetDescendants() do
		if p:IsA("BasePart") and p.Name:find("Shell_theatre_brick") and (not brick or p.Size.Magnitude > brick.Size.Magnitude) then
			brick = p
		end
	end
	local old = level:FindFirstChild(CORE, true)
	if old then
		old:Destroy()
	end
	local holder = Instance.new("Model")
	holder.Name = CORE
	holder.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- never streamed out: without it every room glows
	for _, mesh in imported:GetDescendants() do
		local at = mesh:IsA("MeshPart") and Centres[mesh.Name:gsub("^" .. CORE .. "_", "")]
		if at then
			local p = mesh:Clone()
			p:ClearAllChildren()
			p.CFrame = CFrame.new(at) * mesh.CFrame.Rotation
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, true
			p.Material, p.Color = brick.Material, brick.Color
			p.RenderFidelity = Enum.RenderFidelity.Precise
			p.Parent = holder
			n += 1
		end
	end
	for name in Centres do
		assert(holder:FindFirstChild(CORE .. "_" .. name), "no core for " .. name)
	end
	holder.Parent = static.Parent
	return ("core placed: %d rooms"):format(n)
end

return BlackwellShadows
