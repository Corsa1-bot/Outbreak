-- Blackwell: what MAY cast a shadow (CastShadow in the place). The client (World/Shadows) then lets a thing cast only while
-- a light that throws visible shadows reaches it: the flashlight, a lamp, a boss or cutscene light.
-- The building's own shadow comes from one hidden mesh a room, sunk inside its walls, floor and roof (BwShadowCore,
-- maps/Blackwell/bw_core.py; asset 136467525775974), always on: it keeps the sky's light out of the rooms. The ~390
-- visible wall pieces (every colour of every room) were each drawn again per shadow layer; they cast nothing now.
--   core: rebuild it when a wall, window or roof moves:  BlackwellShadows.placeCore(workspace.Map.Level1, imported)
--   after adding props, by hand in Edit:                 BlackwellShadows.apply(workspace.Map.Level1)  -- only writes CastShadow
local Centres = require(script.Parent.BlackwellCore)

local BlackwellShadows = {}

local CORE = "BwShadowCore"
local SHAPERS, BIG_SHAPERS = 2, 4 -- pieces a prop / a landmark or a dressed wall casts with (its colours lie over each other)
local BIG = { "Gazebo", "Fountain", "GrandArch", "Colonnade", "DeadTree", "IronGate", "BwDress", "Cage" }
local SMALL = 2 -- studs

local function may(p: BasePart, path: string): boolean
	local s, top = p.ExtentsSize, p.ExtentsCFrame.Position.Y + p.ExtentsSize.Y / 2
	if p.Name:find(CORE) then
		return true
	elseif p.Transparency == 1 or p.Material == Enum.Material.Neon or p.Material == Enum.Material.Glass then
		return false
	elseif path:find("Shell_") or path:find("Roof_") or path:find("HallWalls") or path:find("Ground") then
		-- the core's job; below ground it has none, so there the rooms' own walls stop the flashlight
		return top < 0.3 and s.Y > 4 and path:find("Shell_") ~= nil
	elseif s.Y < 0.3 or path:find("Decal") or path:find("Collider") or path:find("WardenSecret") then
		return false -- flat on the floor
	end
	return math.max(s.X, s.Y, s.Z) > SMALL
end

-- per prop, its biggest pieces
local function shapers(level: Instance): { [BasePart]: boolean }
	local groups: { [Instance]: { BasePart } } = {}
	local yes = {}
	for _, p in level:GetDescendants() do
		if p:IsA("BasePart") and may(p, p:GetFullName()) then
			local m = p.Parent
			if p:FindFirstAncestor("Static") or not m:IsA("Model") or p.Name:find(CORE) then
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
	assert(level:FindFirstChild(CORE, true), "no shadow core placed: the sky would light the rooms through the walls")
	local yes = shapers(level)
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
