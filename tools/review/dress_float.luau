-- Vault Cell dress gate (paste in the Studio command bar or run via execute_luau, Edit, Studio synced to the branch):
-- every piece of every Config/DressKit/<Element> gun against the REAL game model (ReplicatedStorage.Models.Weapons.<gun>,
-- after BuildModels' BoxKit / OVERRIDE / NUDGE): a piece whose centre is further from the gun than half its longest
-- side + 0.01 is off the gun; it floats unless it touches a piece that is on (icicle stacks, drips, cluster tips). Mover groups
-- (MagT / CylinderT / PumpT...) must name a real main part. Returns one line per element + gun with problems.
local W = game.ReplicatedStorage.Models.Weapons
local SLACK = 0.02

-- distance from a point to a box (CFrame + Size), and the closest point on it
local function toBox(cf, size, at)
	local l = cf:PointToObjectSpace(at)
	local h = size / 2
	local c = Vector3.new(math.clamp(l.X, -h.X, h.X), math.clamp(l.Y, -h.Y, h.Y), math.clamp(l.Z, -h.Z, h.Z))
	return (l - c).Magnitude, cf:PointToWorldSpace(c)
end
-- pieces of one gun: attached = touching the gun, or touching an attached piece (icicle stacks, drips, cluster tips)
local function attach(parts, groups)
	local list = {}
	for _, g in groups do
		local p = g.p or {}
		for i = 1, #p, 12 do
			local size = Vector3.new(p[i + 2], p[i + 3], p[i + 4])
			local cf = CFrame.new(p[i + 5], p[i + 6], p[i + 7], p[i + 8], p[i + 9], p[i + 10], p[i + 11])
			local reach = math.max(size.X, size.Y, size.Z) / 2 + 0.01 + SLACK
			local best, near = math.huge, cf.Position
			for _, q in parts do
				local d, c = toBox(q.CFrame, q.Size, cf.Position)
				if d < best then best, near = d, c end
			end
			table.insert(list, { key = g.g .. "_" .. (i // 12 + 1), group = g.g, cf = cf, size = size, reach = reach, gun = best, near = near, on = best <= reach })
		end
	end
	local grew = true
	while grew do
		grew = false
		for _, a in list do
			if a.on then continue end
			for _, b in list do
				if b.on and toBox(b.cf, b.size, a.cf.Position) <= a.reach then
					a.on, grew = true, true
					break
				end
			end
		end
	end
	return list
end
local out = {}
for _, mod in game.ReplicatedStorage.Shared.Config.DressKit:GetChildren() do
	local kit = require(mod:Clone())
	local total, bad = 0, 0
	for gun, groups in kit.Guns do
		local src = W:FindFirstChild(gun)
		if not src then
			table.insert(out, mod.Name .. " " .. gun .. " NO MODEL")
			continue
		end
		local parts = {}
		for _, p in src:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 then
				table.insert(parts, p)
			end
		end
		for _, g in groups do
			local mv = g.g:match("^(%a-)T%d$")
			if mv and mv ~= "" and not src:FindFirstChild(mv) then
				table.insert(out, ("%s %s mover %s MISSING"):format(mod.Name, gun, mv))
			end
		end
		local n, worst, worstName = 0, 0, ""
		for _, a in attach(parts, groups) do
			total += 1
			if not a.on then
				n += 1
				if a.gun - a.reach > worst then
					worst, worstName = a.gun - a.reach, a.key
				end
			end
		end
		bad += n
		if n > 0 then
			table.insert(out, ("%s %s floating %d (worst +%.3f %s)"):format(mod.Name, gun, n, worst, worstName))
		end
	end
	table.insert(out, ("%s: %d pieces, %d floating"):format(mod.Name, total, bad))
end
table.sort(out)
return table.concat(out, "\n")
