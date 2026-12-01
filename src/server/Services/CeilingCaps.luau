-- Solid ceilings (user 2026-12-01: "players can jump up and noclip through certain ceilings"). The suspended ceiling
-- grids (models CeilGrid*) are see-through lattices with no collision, so a jump, a slam hop or a pad launch carried
-- the head up through them. At start, each room's grid tiles (thin parts) get one invisible solid slab over their
-- whole footprint, its underside DROP below the grid (the head mesh pokes ~0.7 past a character's collision, and the
-- eye must stay under the grid), 2 studs thick. Invisible; it does stop rays (CanQuery can't be off on a colliding
-- part), which is only the ceiling a shot straight up would hit anyway. Folder workspace.Map.CeilingCaps.
local CeilingCaps = {}

local THICK = 2
local DROP = 0.9

function CeilingCaps.start()
	local map = workspace:FindFirstChild("Map")
	if not map then
		return
	end
	local rooms = {}
	for _, d in map:GetDescendants() do
		if d:IsA("Model") and d.Name:find("^CeilGrid") then
			local r = rooms[d.Parent]
			if not r then
				r = { minX = math.huge, maxX = -math.huge, minZ = math.huge, maxZ = -math.huge, top = -math.huge }
				rooms[d.Parent] = r
			end
			for _, p in d:GetChildren() do
				if p:IsA("BasePart") and p.Size.Y < 0.2 then
					r.minX, r.maxX = math.min(r.minX, p.Position.X - p.Size.X / 2), math.max(r.maxX, p.Position.X + p.Size.X / 2)
					r.minZ, r.maxZ = math.min(r.minZ, p.Position.Z - p.Size.Z / 2), math.max(r.maxZ, p.Position.Z + p.Size.Z / 2)
					r.top = math.max(r.top, p.Position.Y + p.Size.Y / 2)
				end
			end
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = "CeilingCaps"
	for room, r in rooms do
		if r.top > -math.huge then
			local slab = Instance.new("Part")
			slab.Name = "Cap_" .. room.Name
			slab.Size = Vector3.new(r.maxX - r.minX, THICK, r.maxZ - r.minZ)
			slab.CFrame = CFrame.new((r.minX + r.maxX) / 2, r.top - DROP + THICK / 2, (r.minZ + r.maxZ) / 2)
			slab.Anchored, slab.CanCollide, slab.CanQuery, slab.CanTouch, slab.CastShadow = true, true, false, false, false
			slab.Transparency = 1
			slab.Parent = folder
		end
	end
	folder.Parent = map
end

return CeilingCaps
