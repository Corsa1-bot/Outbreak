-- Co-op spawn formation (user 2026-12-03: "spawn next to each other but not parallel, looking different ways in a grid
-- ... 2 players back to back, 3 in a triangle"). Slots live in the spawn's own frame (forward = -Z):
--   1 = the spawn and its facing; 2 = back to back on the facing axis; 3 = a triangle round the spawn, each facing
--   out (120 deg apart, slot 1 forward); 4+ = a grid, the front row facing forward and the back row backward, so each
--   column is a back-to-back pair (more players add columns: rows past the pair would stand face to face).
-- place() drops each spot onto the floor and pulls it toward the centre if a wall, prop or ledge is in the way.
local Players = game:GetService("Players")

local PAIR = 0.8 -- half the gap between the two rows of a back-to-back pair (1.6 studs)
local COL = 2.2 -- between grid columns
local RING = 2.0 -- triangle: centre to each player
local BODY = Vector3.new(1.8, 4.2, 1.1) -- the clear box a standing player needs (the Operator at 0.85 is ~5.2 tall)
local LIFT = 0.6 -- the box starts this far off the floor (kerbs and floor trim under it don't count)
local STEP = 1.5 -- a spot whose floor is more than this off the centre's is a ledge / counter, not floor
local TRIES = 8 -- steps toward the centre when a spot is blocked

local BACK = CFrame.Angles(0, math.pi, 0)

local SpawnFormation = {}

-- slot i (1-based) of an n-player formation, as a CFrame in the spawn's frame (position on the floor plane + facing)
function SpawnFormation.offset(n: number, i: number): CFrame
	if n <= 1 then
		return CFrame.identity
	elseif n == 2 then
		return if i == 1 then CFrame.new(0, 0, -PAIR) else CFrame.new(0, 0, PAIR) * BACK
	elseif n == 3 then
		return CFrame.Angles(0, (i - 1) * math.pi * 2 / 3, 0) * CFrame.new(0, 0, -RING)
	end
	local cols = math.ceil(n / 2)
	local front = i <= cols
	local c = if front then i else i - cols
	local x = (c - (cols + 1) / 2) * COL
	return if front then CFrame.new(x, 0, -PAIR) else CFrame.new(x, 0, PAIR) * BACK
end

local function characters()
	local list = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	local zombies = workspace:FindFirstChild("Zombies")
	if zombies then
		table.insert(list, zombies)
	end
	return list
end

local function floorAt(pos: Vector3, params: RaycastParams): number?
	local hit = workspace:Raycast(pos + Vector3.new(0, 1, 0), Vector3.new(0, -12, 0), params)
	return hit and hit.Position.Y
end

-- World CFrame for the root of the player in slot i of n. `rootHeight` = floor to root centre (HipHeight + root/2).
function SpawnFormation.place(spawn: CFrame, n: number, i: number, rootHeight: number): CFrame
	local ignore = characters()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true -- ghost markers, triggers and the see-through lattice ceilings don't block
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = ignore
	overlap.RespectCanCollide = true

	local centre = spawn.Position
	local look = Vector3.new(spawn.LookVector.X, 0, spawn.LookVector.Z)
	local frame = CFrame.lookAt(centre, centre + (if look.Magnitude > 0.01 then look.Unit else -Vector3.zAxis))
	local base = floorAt(centre, params)
	if not base then
		return frame -- no floor under the marker: the old behaviour (drop from the marker)
	end
	local slot = SpawnFormation.offset(n, i)
	local chest = Vector3.new(0, base + 2.5 - centre.Y, 0)
	for k = TRIES, 0, -1 do
		local cf = frame * CFrame.new(slot.Position * (k / TRIES)) * slot.Rotation
		local pos = cf.Position
		local floor = floorAt(pos, params)
		local ok = k == 0
		if not ok and floor and math.abs(floor - base) <= STEP then
			-- nothing between the centre and the spot (thin walls), and room to stand there
			local from = centre + chest
			local to = Vector3.new(pos.X, from.Y, pos.Z)
			local wall = (to - from).Magnitude > 0.05 and workspace:Raycast(from, to - from, params)
			if not wall then
				local box = (cf - pos) + Vector3.new(pos.X, floor + LIFT + BODY.Y / 2, pos.Z)
				ok = #workspace:GetPartBoundsInBox(box, BODY, overlap) == 0
			end
		end
		if ok then
			return (cf - pos) + Vector3.new(pos.X, (floor or base) + rootHeight + 0.05, pos.Z)
		end
	end
	return frame
end

return SpawnFormation
