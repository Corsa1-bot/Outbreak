-- Edit check for R2.3 (wall fixtures flush on the VISIBLE face): rays against the rendered triangles of the meshes
-- (EditableMesh), not the colliders. Blackwell's render shells have CanQuery off and box colliders, so
-- workspace:Raycast reads the collider (or nothing) while the paint / trim you see can sit elsewhere.
-- Set FRAME (a wall station's frame: back-centre on the wall at floor height, LookVector into the room) and the grid
-- (local x across, y up); each ray starts IN metres into the room and runs back to the wall. Returns per row the
-- visible-face offset from the frame plane (0 = flush; + = the face is in front of the frame, the fixture is buried
-- that deep; - = a gap). SKIP = models to ignore (the fixture itself). Changes nothing.
local AssetService = game:GetService("AssetService")
local level = workspace.Map.Level1
local box = level.Structure:FindFirstChild("PowerBox", true)
local FRAME = box.WorldPivot
local SKIP = { box, level.Structure:FindFirstChild("PowerLever", true) }
local XS = { -4.5, -3, -1.5, 0, 1.5, 3, 4.5, 5.8 }
local YS = { 0.3, 0.6, 1, 2, 4, 5, 6, 8, 10, 11.5 }
local IN = 1.5

local function skipped(d: Instance): boolean
	for _, m in SKIP do
		if m and d:IsDescendantOf(m) then
			return true
		end
	end
	return false
end
-- candidate parts: anything whose bounds touch the slab of wall behind the grid
local slabCf = FRAME * CFrame.new((XS[1] + XS[#XS]) / 2, (YS[1] + YS[#YS]) / 2, -IN / 2 + 0.5)
local slabSize = Vector3.new(XS[#XS] - XS[1] + 1, YS[#YS] - YS[1] + 1, IN + 2)
local tris = {}
for _, d in workspace:GetDescendants() do
	if d:IsA("BasePart") and d.Transparency < 1 and not skipped(d) then
		local rel = slabCf:ToObjectSpace(d.CFrame)
		local h = d.Size / 2
		local ext = Vector3.new(
			math.abs(rel.XVector.X) * h.X + math.abs(rel.YVector.X) * h.Y + math.abs(rel.ZVector.X) * h.Z,
			math.abs(rel.XVector.Y) * h.X + math.abs(rel.YVector.Y) * h.Y + math.abs(rel.ZVector.Y) * h.Z,
			math.abs(rel.XVector.Z) * h.X + math.abs(rel.YVector.Z) * h.Y + math.abs(rel.ZVector.Z) * h.Z
		)
		local gap = (rel.Position:Abs() - ext - slabSize / 2)
		if gap.X < 0 and gap.Y < 0 and gap.Z < 0 then
			if d:IsA("MeshPart") then
				local ok, em = pcall(function()
					return AssetService:CreateEditableMeshAsync(Content.fromUri(d.MeshId), { FixedSize = true })
				end)
				if ok then
					local mn, mx = Vector3.one * 1e9, -Vector3.one * 1e9
					for _, v in em:GetVertices() do
						local p = em:GetPosition(v)
						mn, mx = mn:Min(p), mx:Max(p)
					end
					local sc, ctr = d.Size / (mx - mn):Max(Vector3.one * 1e-6), (mn + mx) / 2
					for _, f in em:GetFaces() do
						local vs = em:GetFaceVertices(f)
						local w = {}
						for i, v in vs do
							w[i] = d.CFrame * ((em:GetPosition(v) - ctr) * sc)
						end
						table.insert(tris, { w[1], w[2], w[3], d })
					end
					em:Destroy()
				end
			else -- a box part: its 6 faces as 12 triangles
				local c = {}
				for i, s in { { -1, -1, -1 }, { 1, -1, -1 }, { 1, 1, -1 }, { -1, 1, -1 }, { -1, -1, 1 }, { 1, -1, 1 }, { 1, 1, 1 }, { -1, 1, 1 } } do
					c[i] = d.CFrame * Vector3.new(h.X * s[1], h.Y * s[2], h.Z * s[3])
				end
				for _, q in { { 1, 2, 3, 4 }, { 5, 6, 7, 8 }, { 1, 2, 6, 5 }, { 4, 3, 7, 8 }, { 1, 4, 8, 5 }, { 2, 3, 7, 6 } } do
					table.insert(tris, { c[q[1]], c[q[2]], c[q[3]], d })
					table.insert(tris, { c[q[1]], c[q[3]], c[q[4]], d })
				end
			end
		end
	end
end
-- Moller-Trumbore, both sides
local function hit(o: Vector3, dir: Vector3, t): number?
	local e1, e2 = t[2] - t[1], t[3] - t[1]
	local p = dir:Cross(e2)
	local det = e1:Dot(p)
	if math.abs(det) < 1e-9 then
		return nil
	end
	local s = o - t[1]
	local u = s:Dot(p) / det
	if u < 0 or u > 1 then
		return nil
	end
	local q = s:Cross(e1)
	local v = dir:Dot(q) / det
	if v < 0 or u + v > 1 then
		return nil
	end
	local d = e2:Dot(q) / det
	return if d > 0 then d else nil
end
local out = { ("%d triangles; offset of the first visible face from the frame plane (+ in front = buried)"):format(#tris) }
local worst = 0
for _, y in YS do
	local row = {}
	for _, x in XS do
		local o = (FRAME * CFrame.new(x, y, -IN)).Position
		local dir = -FRAME.LookVector
		local best, by = math.huge, nil
		for _, t in tris do
			local d = hit(o, dir, t)
			if d and d < best then
				best, by = d, t[4]
			end
		end
		if by then
			local off = IN - best
			worst = math.max(worst, math.abs(off))
			table.insert(row, ("%.3f"):format(off) .. (if math.abs(off) > 0.02 then "(" .. by.Name .. ")" else ""))
		else
			table.insert(row, "none")
		end
	end
	table.insert(out, ("y %4.1f: %s"):format(y, table.concat(row, " ")))
end
table.insert(out, ("worst |offset| %.3f (x %s)"):format(worst, table.concat(XS, ",")))
return table.concat(out, "\n")
