-- Edit check after a re-dump (tools/map/gunsmith_dump.luau): builds the kit bench (Build/GunsmithBench, Rojo-synced)
-- beside nothing (unparented, at the original's frame), matches it part-by-part against the place bench in the Last
-- Stop Garage and returns the worst errors. Changes nothing in the place (the copy is never parented, then destroyed).
local Bench = require(game.ServerScriptService.Server.Build.GunsmithBench:Clone())
local orig = workspace.Map.Level1.Structure.LastStop.Garage.Gunsmith
local frame = Bench.frameOf(orig)
local copy = Bench.place(frame, nil)

local function key(p: Instance): string
	return p:GetFullName():gsub("^.-Gunsmith%.?", "") -- path inside the bench
end
local function list(root)
	local byKey, n = {}, {}
	for _, d in root:GetDescendants() do
		if d.Name == "PerchCap" then
			continue -- the kit's invisible perch cap (GunsmithBench.place), not part of the dumped bench
		end
		local k = d.ClassName .. ":" .. (d:IsA("BasePart") and key(d) or (d.Parent and d.Parent.Name or "") .. "/" .. d.Name)
		byKey[k] = byKey[k] or {}
		table.insert(byKey[k], d)
		n[d.ClassName] = (n[d.ClassName] or 0) + 1
	end
	return byKey, n
end
local a, na = list(orig)
local b, nb = list(copy)
local out = {}
for cls, c in na do
	if nb[cls] ~= c then
		table.insert(out, ("COUNT %s place %d kit %s"):format(cls, c, tostring(nb[cls])))
	end
end
local maxPos, maxRot, maxSize, colour, other, matched = 0, 0, 0, 0, 0, 0
for k, ps in a do
	local qs = b[k]
	if not qs or #qs ~= #ps then
		table.insert(out, "MISSING " .. k)
		continue
	end
	if ps[1]:IsA("BasePart") then
		-- same-named siblings: pair each with the nearest unused copy
		local used = {}
		for _, p in ps do
			local best, bd = nil, math.huge
			for j, q in qs do
				local d = (q.Position - p.Position).Magnitude
				if not used[j] and d < bd then
					best, bd = j, d
				end
			end
			used[best] = true
			local q = qs[best]
			matched += 1
			maxPos = math.max(maxPos, bd)
			-- turn error as stud error at the part's corners (an angle reads ~0.07 deg of float32 noise on tiny parts)
			local h = p.Size / 2
			for _, c in { Vector3.new(h.X, h.Y, h.Z), Vector3.new(-h.X, h.Y, h.Z), Vector3.new(h.X, -h.Y, h.Z), Vector3.new(h.X, h.Y, -h.Z) } do
				maxRot = math.max(maxRot, ((p.CFrame * c) - (q.CFrame * c)).Magnitude)
			end
			maxSize = math.max(maxSize, (p.Size - q.Size).Magnitude)
			if p.Color:ToHex() ~= q.Color:ToHex() then
				colour += 1
			end
			for _, prop in { "Material", "Shape", "Transparency", "Reflectance", "CanCollide", "CanQuery", "CastShadow", "TopSurface" } do
				local pv, qv = (p :: any)[prop], (q :: any)[prop]
				if (type(pv) == "number" and math.abs(pv - qv) > 0.001) or (type(pv) ~= "number" and pv ~= qv) then
					other += 1
					table.insert(out, ("PROP %s %s %s ~= %s"):format(k, prop, tostring(pv), tostring(qv)))
				end
			end
			if p:GetAttribute("Slot") ~= q:GetAttribute("Slot") then
				other += 1
			end
		end
	end
end
copy:Destroy()
table.insert(out, 1, ("parts matched %d  maxPos %.4f  maxCorner %.4f  maxSize %.4f  colour diffs %d  prop diffs %d"):format(
	matched, maxPos, maxRot, maxSize, colour, other))
return table.concat(out, "\n")
