-- Vault Cell dress gate (paste in the Studio command bar or run via execute_luau, Edit, Studio synced to the branch):
-- every piece of every Config/DressKit/<Element> gun against the REAL game model (ReplicatedStorage.Models.Weapons.<gun>,
-- after BuildModels' BoxKit / OVERRIDE / NUDGE): a piece whose centre is further from the gun than half its longest
-- side + 0.01 floats (slack 0.02: shard tips / icicle stacks hang off their own base piece). Mover groups
-- (MagT / CylinderT / PumpT...) must name a real main part. Returns one line per element + gun with problems.
local W = game.ReplicatedStorage.Models.Weapons
local SLACK = 0.02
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
		local n, worst, worstName = 0, 0, ""
		for _, g in groups do
			local mv = g.g:match("^(%a-)T%d$")
			if mv and mv ~= "" and not src:FindFirstChild(mv) then
				table.insert(out, ("%s %s mover %s MISSING"):format(mod.Name, gun, mv))
			end
			local p = g.p or {}
			for i = 1, #p, 12 do
				total += 1
				local at = Vector3.new(p[i + 5], p[i + 6], p[i + 7])
				local best = math.huge
				for _, q in parts do
					local l = q.CFrame:PointToObjectSpace(at)
					local h = q.Size / 2
					local c = Vector3.new(math.clamp(l.X, -h.X, h.X), math.clamp(l.Y, -h.Y, h.Y), math.clamp(l.Z, -h.Z, h.Z))
					best = math.min(best, (l - c).Magnitude)
				end
				local over = best - (math.max(p[i + 2], p[i + 3], p[i + 4]) / 2 + 0.01)
				if over > SLACK then
					n += 1
					if over > worst then
						worst, worstName = over, g.g
					end
				end
			end
		end
		bad += n
		if n > 2 then
			table.insert(out, ("%s %s floating %d (worst +%.3f in %s)"):format(mod.Name, gun, n, worst, worstName))
		end
	end
	table.insert(out, ("%s: %d pieces, %d floating"):format(mod.Name, total, bad))
end
table.sort(out)
return table.concat(out, "\n")
