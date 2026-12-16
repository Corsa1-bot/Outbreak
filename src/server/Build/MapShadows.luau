-- Last Stop: who casts a shadow (perf pass 2026-12-16, user: "we want to save fps as much as we can ... we dont want to
-- ruin the look"). Measured: shadows were ~80% of all draw calls (4,600 a view beside 1,000 for the picture itself).
-- Off where no eye can tell: under a roof (the roof casts already), flat trim on a wall, floors, below ground, past the
-- edge of the playable map, thin or small things. Run by hand in Edit after adding props:
--   require(Build.MapShadows).apply(workspace.Map.Level1)  -- only writes CastShadow
local Rooms = require(game:GetService("ReplicatedStorage").Shared.Config.LastStopRooms)

local MapShadows = {}

local EDGE = { -75, 172, -72, 126 } -- x0, x1, z0, z1: nobody walks past these
local SMALL, THIN = 4, 0.5
local FLUSH = { "MotelUnit", "DoorFrame", "WinFrame", "Planks", "StringLights", "PoolFacing", "TerraceFloor" } -- flat on a wall or the ground

local function roofed(a: Vector3, b: Vector3): boolean
	for _, r in Rooms do
		local x = r.Box
		if a.X > x[1] - 0.3 and b.X < x[2] + 0.3 and a.Z > x[3] - 0.3 and b.Z < x[4] + 0.3 and b.Y < x[5] + 0.6 then
			return true
		end
	end
	return false
end

local function keeps(p: BasePart, path: string): boolean
	if path:find("Static_Roofs") or path:find("Static_Walls") then
		return true -- the buildings themselves
	elseif path:find("Static") then
		return false
	end
	for _, f in FLUSH do
		if path:find(f) then
			return false
		end
	end
	local s, c = p.ExtentsSize, p.ExtentsCFrame.Position
	if c.Y < -2 or roofed(c - s / 2, c + s / 2) then
		return false
	elseif path:find("Dress") and not path:find("PumpsDress") then
		return false
	elseif c.X < EDGE[1] or c.X > EDGE[2] or c.Z < EDGE[3] or c.Z > EDGE[4] then
		return false
	end
	local big = math.max(s.X, s.Y, s.Z)
	local thin = math.min(s.X, s.Y, s.Z)
	return big >= SMALL and s.X + s.Y + s.Z - big - thin >= THIN
end

function MapShadows.apply(level: Instance): string
	local off, on = 0, 0
	for _, p in level:GetDescendants() do
		if p:IsA("BasePart") and p.CastShadow then
			if keeps(p, p:GetFullName()) then
				on += 1
			else
				p.CastShadow = false
				off += 1
			end
		end
	end
	return ("%d parts stop casting, %d still cast"):format(off, on)
end

return MapShadows
