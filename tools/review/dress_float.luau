-- Vault Cell dress gate (paste in the Studio command bar, Edit, with Studio synced to the branch): every piece of every
-- Config/DressKit asset against the REAL game model (ReplicatedStorage.Models.Weapons.<gun>, after BuildModels'
-- OVERRIDE / NUDGE): a piece whose centre is further from the gun than half its longest side + 0.01 floats.
-- Also: mover groups (MagT / CylinderT / PumpT...) must name a real main part. Prints one line per asset + the worst.
local DK = require(game.ReplicatedStorage.Shared.Config.DressKit:Clone())
local W = game.ReplicatedStorage.Models.Weapons
local SLACK = 0.02 -- shard tips / icicle stacks hang off their own base piece
for key, groups in DK.Assets do
	local src = W:FindFirstChild(key:match("Dress_(.+)$"))
	if not src then
		print(key, "NO MODEL")
		continue
	end
	local parts = {}
	for _, p in src:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			table.insert(parts, p)
		end
	end
	local n, bad, lines = 0, 0, {}
	for _, g in groups do
		local mv = g.group:match("^(%a-)T%d$")
		if mv and mv ~= "" and not src:FindFirstChild(mv) then
			table.insert(lines, "  mover " .. mv .. " MISSING")
		end
		for _, e in g.parts or {} do
			n += 1
			local at = Vector3.new(e.cf[1], e.cf[2], e.cf[3])
			local best = math.huge
			for _, p in parts do
				local l = p.CFrame:PointToObjectSpace(at)
				local h = p.Size / 2
				local c = Vector3.new(math.clamp(l.X, -h.X, h.X), math.clamp(l.Y, -h.Y, h.Y), math.clamp(l.Z, -h.Z, h.Z))
				best = math.min(best, (l - c).Magnitude)
			end
			local over = best - (math.max(e.size[1], e.size[2], e.size[3]) / 2 + 0.01)
			if over > SLACK then
				bad += 1
				table.insert(lines, ("  %s/%s +%.3f"):format(g.group, e.name, over))
			end
		end
	end
	print(("%s pieces %d floating %d"):format(key, n, bad))
	for _, l in lines do
		print(l)
	end
end
