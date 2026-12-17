-- Blackwell's floors had hard-edged seven-sided patches baked into the shell meshes; they read as sheets of paper lying about
-- (review 2026-12-17, and the user's "debris need fixing on floor"). maps/Blackwell/bw_floor_strip.py took exactly those
-- triangles out; this swaps the cleaned meshes in. Only MeshId, Size and Position change: colours, materials and hand edits stay.
-- By hand in Edit: load the BlackwellFloors asset (assets/ids.md), then BlackwellFloors.apply(level, imported). The old id stays
-- in the attribute OldMesh. A part the user has moved or removed is left alone.
local Kit = require(script.Parent.BlackwellFloorsKit)

-- parts that held nothing but patches
local ONLY_PATCHES = { "Shell_great_lino_0_C1", "Shell_loggia_tile_0_C2", "HallFloor_plaster_0_C0" }

local BlackwellFloors = {}

function BlackwellFloors.apply(level: Instance, imported: Instance): string
	local static = level.Structure.Blackwell.Static
	local n, gone, skipped = 0, 0, {}
	for name, row in Kit :: any do
		local found = imported:FindFirstChild("F_" .. name, true) -- the import wraps each mesh in a Model of the same name
		local new = if found and not found:IsA("MeshPart") then found:FindFirstChildWhichIsA("MeshPart", true) else found :: MeshPart?
		local part = static:FindFirstChild(name, true) :: MeshPart?
		if not new or not part or part:GetAttribute("OldMesh") then
			table.insert(skipped, name)
			continue
		end
		-- the cleaned floor lies inside the old one's box: anything else means another mesh or a moved part
		local off, room = row[1] - part.Position, (part.Size - row[2]) / 2 + Vector3.one * 0.05
		if (new.Size - row[2]).Magnitude > 0.05 or math.abs(off.X) > room.X or math.abs(off.Y) > room.Y or math.abs(off.Z) > room.Z then
			table.insert(skipped, name .. " (differs)")
			continue
		end
		local collide, query = part.CanCollide, part.CanQuery
		part:SetAttribute("OldMesh", part.MeshId)
		part:ApplyMesh(new)
		part.Size, part.CFrame = row[2], CFrame.new(row[1])
		part.CanCollide, part.CanQuery = collide, query
		n += 1
	end
	for _, name in ONLY_PATCHES do
		local part = static:FindFirstChild(name, true)
		if part then
			part:Destroy()
			gone += 1
		end
	end
	return ("%d floors swapped, %d patch-only parts out, left alone: %s"):format(n, gone, if #skipped > 0 then table.concat(skipped, ", ") else "none")
end

return BlackwellFloors
