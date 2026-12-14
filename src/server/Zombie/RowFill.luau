-- Zombie-only fillers in the gaps between rows of seating (user 2026-12-14, Blackwell chapel: "another glitch spot,
-- zombies get stuck here": a walker wedged between two pew rows, only its head over the pew back, and never got out).
-- A gap narrower than GAP between two parallel seats (pews, benches) gets an invisible box in group "ZombieOnly"
-- (Services/Physics: it stops zombies and their sight casts, nothing else: players walk the rows, bullets, items and
-- gibs pass). The navmesh treats it as solid too, so paths never lead in. It is a colliding map part, so Zombie/Reach
-- counts it as something low between: a zombie at the row's end claws over it at a player standing in the row.
-- Built at server start from where the seats stand now (the user moves props by hand: nothing is saved in the place).
local RowFill = {}

RowFill.SEATS = { "^Pew", "^Bench" } -- prop model names (any map's Props folder, or Structure models)
local GAP = 3.2 -- gaps up to this wide are filled (a zombie body is ~2.2; the shared path agent needs 3.6)
local OVERLAP = 2 -- the two seats must face each other along at least this much of their width
local HEIGHT = 3.4 -- the filler's top over the seat bottom: over a zombie's step, under the claw line (Zombie/Reach)
local YAW = math.rad(12)

local function seats(root: Instance)
	local list = {}
	for _, m in root:GetDescendants() do
		if m:IsA("Model") then
			local hit = false
			for _, pat in RowFill.SEATS do
				hit = hit or m.Name:match(pat) ~= nil
			end
			if hit then
				local cf, size = m:GetBoundingBox()
				-- depth = the short horizontal side; turn the frame so it is local Z
				if size.X < size.Z then
					cf, size = cf * CFrame.Angles(0, math.rad(90), 0), Vector3.new(size.Z, size.Y, size.X)
				end
				local look = cf.LookVector
				local flat = Vector3.new(look.X, 0, look.Z)
				if flat.Magnitude > 0.5 then
					cf = CFrame.lookAt(cf.Position, cf.Position + flat)
					table.insert(list, { m = m, cf = cf, size = size })
				end
			end
		end
	end
	return list
end

function RowFill.build(root: Instance, parent: Instance): number
	local old = parent:FindFirstChild("ZombieFill")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "ZombieFill"
	local list = seats(root)
	local n = 0
	for i, a in list do
		for j = i + 1, #list do
			local b = list[j]
			local rel = a.cf:ToObjectSpace(b.cf)
			local _, yaw = rel:ToEulerAnglesYXZ()
			yaw = math.abs(yaw) % math.pi
			yaw = math.min(yaw, math.pi - yaw)
			local p = rel.Position
			local faces = (a.size.Z + b.size.Z) / 2
			local gap = math.abs(p.Z) - faces
			local x0 = math.max(-a.size.X / 2, p.X - b.size.X / 2)
			local x1 = math.min(a.size.X / 2, p.X + b.size.X / 2)
			if yaw < YAW and gap > 0.2 and gap <= GAP and x1 - x0 >= OVERLAP and math.abs(p.Y - b.size.Y / 2 + a.size.Y / 2) < 1 then
				local bottom = -a.size.Y / 2
				local zMid = math.sign(p.Z) * (a.size.Z / 2 + gap / 2)
				local box = Instance.new("Part")
				box.Name = "ZombieFill"
				box.Anchored, box.CanCollide, box.CanTouch, box.CastShadow = true, true, false, false
				box.Transparency = 1
				box.CollisionGroup = "ZombieOnly"
				box.Size = Vector3.new(x1 - x0 - 0.2, HEIGHT, gap + 0.1)
				box.CFrame = a.cf * CFrame.new((x0 + x1) / 2, bottom + HEIGHT / 2, zMid)
				box:SetAttribute("Between", a.m.Name .. "|" .. b.m.Name)
				box.Parent = folder
				n += 1
			end
		end
	end
	folder.Parent = parent
	return n
end

return RowFill
