-- Map 3 (The Lab) barricade window gate, Edit mode, read-only (map3 fix 3, user: "this zombie way is partly stuck in
-- wall": Window_Quarters_2's frame sat in the corner bay, the side wall's kit panels over its stile + plate). Every
-- Windows.* barricade's frame span (its stiles, plates, planks, rails), widened MARGIN each way along its wall, must be
-- clear of every other wall: a shell wall or a LabDress wall panel / pilaster standing ACROSS it (its thin side along the
-- window's wall), from the window's face to DEPTH into the room, between its kick and its head.
-- Prints "WINDOW <name> <part> (overlap)" and "LAB_WINDOWS CLEAN|FAIL n (windows)".
local MARGIN, DEPTH = 0.5, 1.4
local L = workspace.Map.Level1
local S = L.Structure
local SKIP = { Block = true, Outside = true, Inside = true, Repair = true }
local dressModels = {}
for _, top in { "LabDress", "LabFit", "LabFinish", "LabExtras", "LabRework" } do
	local f = S:FindFirstChild(top)
	for _, m in f and f:GetDescendants() or {} do
		if m:IsA("Model") and (m.Name == "Pilaster" or m.Name:match("^Wall")) then
			table.insert(dressModels, m)
		end
	end
end
local fails, out, n = 0, {}, 0
for _, w in (L:FindFirstChild("Windows") or Instance.new("Folder")):GetChildren() do
	if not w:IsA("Model") then
		continue
	end
	local inside, plank = w:FindFirstChild("Inside", true), w:FindFirstChild("Plank1", true)
	if not (inside and plank and inside:IsA("BasePart") and plank:IsA("BasePart")) then
		continue
	end
	n += 1
	local along = if plank.Size.X >= plank.Size.Z then plank.CFrame.RightVector else plank.CFrame.LookVector
	along = Vector3.new(along.X, 0, along.Z).Unit
	local into = Vector3.new(-along.Z, 0, along.X)
	if into:Dot(inside.Position - plank.Position) < 0 then
		into = -into
	end
	-- the frame's span along its wall + its height
	local a0, a1, y0, y1, d0 = math.huge, -math.huge, math.huge, -math.huge, math.huge
	local origin = plank.Position
	for _, p in w:GetDescendants() do
		if p:IsA("BasePart") and not SKIP[p.Name] and p.Transparency < 1 then
			local rel = p.Position - origin
			local ha = (math.abs(p.CFrame.RightVector:Dot(along)) * p.Size.X + math.abs(p.CFrame.UpVector:Dot(along)) * p.Size.Y + math.abs(p.CFrame.LookVector:Dot(along)) * p.Size.Z) / 2
			local hd = (math.abs(p.CFrame.RightVector:Dot(into)) * p.Size.X + math.abs(p.CFrame.UpVector:Dot(into)) * p.Size.Y + math.abs(p.CFrame.LookVector:Dot(into)) * p.Size.Z) / 2
			a0, a1 = math.min(a0, rel:Dot(along) - ha), math.max(a1, rel:Dot(along) + ha)
			d0 = math.min(d0, rel:Dot(into) - hd)
			y0, y1 = math.min(y0, p.Position.Y - p.Size.Y / 2), math.max(y1, p.Position.Y + p.Size.Y / 2)
		end
	end
	-- the test region: the frame span + MARGIN, from the frame's back to DEPTH into the room, kick top to head
	local ra0, ra1, rd0, rd1, ry0, ry1 = a0 - MARGIN, a1 + MARGIN, d0, d0 + DEPTH, y0 + 1.0, y1 - 0.3
	local function hits(cf: CFrame, size: Vector3): (boolean, number)
		local rel = cf.Position - origin
		local ha = (math.abs(cf.RightVector:Dot(along)) * size.X + math.abs(cf.UpVector:Dot(along)) * size.Y + math.abs(cf.LookVector:Dot(along)) * size.Z) / 2
		local hd = (math.abs(cf.RightVector:Dot(into)) * size.X + math.abs(cf.UpVector:Dot(into)) * size.Y + math.abs(cf.LookVector:Dot(into)) * size.Z) / 2
		local ca, cd = rel:Dot(along), rel:Dot(into)
		if ha >= hd then
			return false, 0 -- (a part along the window's own wall: beside or behind it, not across it)
		end
		local oa = math.min(ca + ha, ra1) - math.max(ca - ha, ra0)
		local od = math.min(cd + hd, rd1) - math.max(cd - hd, rd0)
		local oy = math.min(cf.Y + size.Y / 2, ry1) - math.max(cf.Y - size.Y / 2, ry0)
		return oa > 0.02 and od > 0.02 and oy > 0.02, oa
	end
	local found = {}
	for _, p in S:GetDescendants() do
		if p:IsA("BasePart") and p.CanCollide and p:GetAttribute("Kind") == "wall" and (p.Position - origin).Magnitude < 40 then
			local ok, oa = hits(p.CFrame, p.Size)
			if ok then
				table.insert(found, ("%s %.2f"):format(p.Name, oa))
			end
		end
	end
	for _, m in dressModels do
		if (m:GetPivot().Position - origin).Magnitude < 25 then
			local cf, size = m:GetBoundingBox()
			local ok, oa = hits(cf, size)
			if ok then
				table.insert(found, ("%s.%s %.2f"):format(m.Parent and m.Parent.Name or "?", m.Name, oa))
			end
		end
	end
	if #found > 0 then
		fails += 1
		table.insert(out, ("WINDOW %s (%.1f, %.1f, %.1f): %s"):format(w.Name, origin.X, origin.Y, origin.Z, table.concat(found, ", ")))
	end
end
table.insert(out, ("LAB_WINDOWS %s %d (%d windows)"):format(if fails == 0 then "CLEAN" else "FAIL", fails, n))
return table.concat(out, "\n")
