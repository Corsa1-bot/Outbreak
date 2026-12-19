-- tools/review/lab_stairtop.luau: every flight's top ends flush with its landing (map3 fix 3, user: the Wing stair had
-- "a grey wedge sticking up out of the floor near the top"). Per flight (Layout boxes <name>_T<i>, kind stair): no
-- visible member of a flight (tread, stringer, cladding, wainscot ...) rises more than .12 over the landing in the
-- 1.5 strip beyond its head, across its width + .8 a side.
-- Run in Studio (Edit) after a rebuild: loadstring this file's source. Prints LAB_STAIRTOP CLEAN | FAIL n.
local Layout = require(game.ServerScriptService.Server.Build.LabLayout:Clone())
local L = workspace.Map.Level1
local groups = {}
for _, b in Layout.Boxes do
	local nm = b.k == "stair" and string.match(b.n, "^(.+)_T%d+$")
	if nm then
		groups[nm] = groups[nm] or {}
		table.insert(groups[nm], b)
	end
end
local parts = {}
for _, p in L:GetDescendants() do
	if p:IsA("BasePart") and p.Transparency < 0.95 then
		table.insert(parts, p)
	end
end
local function hits(region: CFrame, half: Vector3): { BasePart }
	local out = {}
	for _, p in parts do
		if (p.Position - region.Position).Magnitude < half.Magnitude + p.Size.Magnitude / 2 then
			local rel = region:ToObjectSpace(p.CFrame)
			local s = p.Size / 2
			local r = rel.Rotation
			local h = Vector3.new(
				math.abs(r.XVector.X) * s.X + math.abs(r.YVector.X) * s.Y + math.abs(r.ZVector.X) * s.Z,
				math.abs(r.XVector.Y) * s.X + math.abs(r.YVector.Y) * s.Y + math.abs(r.ZVector.Y) * s.Z,
				math.abs(r.XVector.Z) * s.X + math.abs(r.YVector.Z) * s.Y + math.abs(r.ZVector.Z) * s.Z)
			local c = rel.Position
			if math.abs(c.X) < half.X + h.X and math.abs(c.Y) < half.Y + h.Y and math.abs(c.Z) < half.Z + h.Z then
				table.insert(out, p)
			end
		end
	end
	return out
end
local fails, n = 0, 0
for name, list in groups do
	if #list < 2 then
		continue
	end
	n += 1
	table.sort(list, function(a, b)
		return a.c[2] + a.s[2] / 2 < b.c[2] + b.s[2] / 2
	end)
	local lo, hi = list[1], list[#list]
	local topY = hi.c[2] + hi.s[2] / 2
	local cHi, cLo = Vector3.new(hi.c[1], 0, hi.c[3]), Vector3.new(lo.c[1], 0, lo.c[3])
	local dir = (cHi - cLo).Unit
	local cf = CFrame.new(Vector3.zero) * CFrame.Angles(0, math.rad(hi.yaw or 0), 0)
	-- the tread's run + width in its own axes: the one along dir is the run
	local ax = cf.RightVector
	local run, width
	if math.abs(ax:Dot(dir)) > 0.7 then
		run, width = hi.s[1], hi.s[3]
	else
		run, width = hi.s[3], hi.s[1]
	end
	-- the landing strip beyond the head: 1.5 deep, the flight's width + .8 a side (its stringers, cladding), from .12 over
	-- the landing floor up 2; only the flight's own members count (rails, posts, walls, props are other gates' job)
	local mid = cHi + dir * (run / 2 + 0.8)
	local region = CFrame.lookAt(Vector3.new(mid.X, topY + 1.06, mid.Z), Vector3.new(mid.X, topY + 1.06, mid.Z) + dir)
	local half = Vector3.new(width / 2 + 0.8, 0.94, 0.7)
	local bad = {}
	for _, p in hits(region, half) do
		local model = p:FindFirstAncestorWhichIsA("Model")
		local mn = model and model.Name or ""
		-- (this flight's own: its shell boxes, its LabPolish model or its _Walls; the next flight's foot is not its head)
		local own = mn == name or mn == name .. "_Walls" or string.find(p.Name, name, 1, true) == 1
		local member = p:GetAttribute("Kind") == "stair" or p:GetAttribute("Kind") == "ramp"
		for _, k in { "Stringer", "Cladding", "Wedge", "Tread", "Nosing", "Riser", "Stiffener", "BaseAngle", "FootShoe", "Wainscot", "DadoCap" } do
			if string.find(p.Name, k) then
				member = true
			end
		end
		if member and own then
			table.insert(bad, ("%s/%s"):format(mn, p.Name))
		end
	end
	if #bad > 0 then
		fails += 1
		print(("STAIRTOP %s top %.1f at (%.1f, %.1f): %s"):format(name, topY, cHi.X, cHi.Z, table.concat(bad, ", ", 1, math.min(#bad, 6))))
	end
end
print(if fails == 0 then ("LAB_STAIRTOP CLEAN (%d flights)"):format(n) else ("LAB_STAIRTOP FAIL %d of %d flights"):format(fails, n))
