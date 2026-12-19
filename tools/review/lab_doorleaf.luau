-- Map 3 (The Lab) door-leaf gate, Edit mode, read-only (map3 published review: "the first door stays there when opened",
-- "can run through them"): no render-only part that is not the door's own moving leaf stands across a door opening.
-- Openings: every buy door (Structure.Door_*: its Seal) and story door (Structure.Story_*: its Seal), the opening's box
-- = the Seal's, 3 studs thick. A part counts if it crosses the opening's middle plane, covers >= 15 % of the opening's
-- face and is not part of the door model (its Shutter / LeafL / LeafR / Seal move away when it opens). Prints
-- "LEAF <door> <part> (share)" and "LAB_DOORLEAF CLEAN|FAIL n". A leaf baked inside a big mesh chunk (LabZ1's decon doors
-- were in a 50-stud chunk) is past a box test: every door also gets a Play capture once bought (review A16).
local level = workspace.Map.Level1
local S = level.Structure
local fails, out, n = 0, {}, 0
local candidates = {}
for _, d in S:GetDescendants() do
	if d:IsA("BasePart") and not d.CanCollide and d.Transparency < 0.5 and d.Size.Magnitude > 2 then
		table.insert(candidates, d)
	end
end
-- the share of the opening's face (its local X x Y rectangle) a part's box covers, if it crosses the mid plane
local function share(open: CFrame, w: number, h: number, p: BasePart): number
	local cf, s = open:ToObjectSpace(p.CFrame), p.Size
	local hx = math.abs(cf.XVector.X) * s.X + math.abs(cf.YVector.X) * s.Y + math.abs(cf.ZVector.X) * s.Z
	local hy = math.abs(cf.XVector.Y) * s.X + math.abs(cf.YVector.Y) * s.Y + math.abs(cf.ZVector.Y) * s.Z
	local hz = math.abs(cf.XVector.Z) * s.X + math.abs(cf.YVector.Z) * s.Y + math.abs(cf.ZVector.Z) * s.Z
	local c = cf.Position
	if math.abs(c.Z) > hz / 2 + 1.5 then -- (off the opening's 3-thick slab)
		return 0
	end
	if hx > 1.4 * w and hz > 0.8 * w then -- (a room-size kit piece round the opening: a cage / shell module, not a leaf in it;
		return 0 --  a box test can't see its hole: those are checked by Play captures of the open door)
	end
	if c.Y + hy / 2 < -h / 2 + 2.5 then -- (a sill / the car's step: under knee height, walked over, not a leaf)
		return 0
	end
	local x0, x1 = c.X - hx / 2, c.X + hx / 2
	local ax = math.abs(cf.XVector.X)
	if ax > 0.1 and ax < 0.9 and math.abs(cf.YVector.Y) > 0.99 then
		-- (a panel turned to the opening, e.g. the Rod Bay's 45-degree side walls by its door: its box's AABB is far
		-- wider than the panel; clip the panel's long centre line to the opening's slab and take its real x span)
		local long = if s.X >= s.Z then cf.XVector * s.X / 2 else cf.ZVector * s.Z / 2
		local thin = math.min(s.X, s.Z) / 2
		local a, b = c - long, c + long
		local lim = 1.5 + thin
		local t0, t1 = 0, 1
		local dz = b.Z - a.Z
		if math.abs(dz) > 1e-4 then
			local ta, tb = (-lim - a.Z) / dz, (lim - a.Z) / dz
			t0, t1 = math.max(0, math.min(ta, tb)), math.min(1, math.max(ta, tb))
		end
		if t1 <= t0 then
			return 0
		end
		local pa, pb = a:Lerp(b, t0), a:Lerp(b, t1)
		x0, x1 = math.min(pa.X, pb.X) - thin, math.max(pa.X, pb.X) + thin
	end
	local ox = math.max(0, math.min(x1, w / 2) - math.max(x0, -w / 2))
	local oy = math.max(0, math.min(c.Y + hy / 2, h / 2) - math.max(c.Y - hy / 2, -h / 2))
	return ox * oy / (w * h)
end
for _, m in S:GetChildren() do
	if not (m:IsA("Model") and (m.Name:match("^Door_") or m.Name:match("^Story_"))) then
		continue
	end
	local seal = m:FindFirstChild("Seal")
	if not (seal and seal:IsA("BasePart")) then
		continue
	end
	n += 1
	local s = seal.Size
	local w, h = math.max(s.X, s.Z), s.Y
	local open = if s.X >= s.Z then seal.CFrame else seal.CFrame * CFrame.Angles(0, math.rad(90), 0)
	for _, p in candidates do
		if p:IsDescendantOf(m) or (p.Position - open.Position).Magnitude > w + h then
			continue
		end
		local f = share(open, w, h, p)
		if f >= 0.15 then
			fails += 1
			table.insert(out, ("LEAF %s %s (%d%% of the opening)"):format(m.Name, p:GetFullName():gsub("Workspace.Map.Level1.Structure.", ""), math.floor(f * 100)))
		end
	end
end
table.insert(out, ("LAB_DOORLEAF %s %d (%d openings)"):format(if fails == 0 then "CLEAN" else "FAIL", fails, n))
local text = table.concat(out, "\n")
print(text)
_G.LAB_DOORLEAF = fails
return text
