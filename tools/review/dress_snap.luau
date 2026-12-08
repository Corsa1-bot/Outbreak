-- Vault Cell dress snap (execute_luau, Edit, Studio synced to the branch): every DressKit piece that floats (same test as
-- dress_float.luau: off the real game gun and not touching an attached piece) gets the move that sets it on the nearest surface (centre = half its thinnest
-- side out). Returns JSON { Element = { Gun = { ["<group>_<n>"] = {dx,dy,dz} } } }: save it as
-- assets/design/VaultDress/snap.json, then `node tools/design/dress_compact.mjs` applies it on every regeneration.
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
local round = function(x) return math.round(x * 1e4) / 1e4 end
local out = {}
for _, mod in game.ReplicatedStorage.Shared.Config.DressKit:GetChildren() do
	local kit = require(mod:Clone())
	local el = {}
	for gun, groups in kit.Guns do
		local src = W:FindFirstChild(gun)
		if not src then continue end
		local parts = {}
		for _, p in src:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 then table.insert(parts, p) end
		end
		local moves = {}
		for _, a in attach(parts, groups) do
			if not a.on then
				local d = (a.near - a.cf.Position).Unit * (a.gun - math.min(a.size.X, a.size.Y, a.size.Z) / 2)
				moves[a.key] = { round(d.X), round(d.Y), round(d.Z) }
			end
		end
		if next(moves) then el[gun] = moves end
	end
	out[mod.Name] = el
end
return game:GetService("HttpService"):JSONEncode(out)
