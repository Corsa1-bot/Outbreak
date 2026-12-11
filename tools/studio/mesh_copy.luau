-- Copy MeshPart models between places without an upload (CreateAssetAsync is not available to the MCP).
-- 1. SOURCE place, Edit: run SERIALISE with the roots you want (prints one line per instance).
-- 2. TARGET place, Edit: run REBUILD with DATA = that text. Meshes are re-created with AssetService:CreateMeshPartAsync.
-- Line format: R|<dest: SS.<folder> or RS>|<class>|<name>[|pivot]  M|<parent idx>|<name>|<pivot>  F|<parent idx>|<name>
--   P|<parent idx>|<name>|<meshId>|<textureId>|sx,sy,sz|cf (3 or 12 numbers)|hex|Material|MaterialVariant|transp|refl|
--     <CanCollide CanQuery CanTouch CastShadow Anchored as 0/1>|CollisionFidelity|RenderFidelity
-- Used 2026-12-10 to bring the Last Stop door/debris kit, mystery box, crow and boss meshes into Map 2 (place 101407940904614).

-- REBUILD (target place)
local DATA = [[PASTE]]
local AS = game:GetService("AssetService")
local function nums(s) local t = {} for v in string.gmatch(s, "[^,]+") do table.insert(t, tonumber(v)) end return t end
local function cf(s) local t = nums(s) return #t == 3 and CFrame.new(t[1], t[2], t[3]) or CFrame.new(table.unpack(t)) end
local idx, made, fails = {}, 0, {}
for line in string.gmatch(DATA, "[^\n]+") do
	local f = string.split(line, "|")
	if f[1] == "R" then
		local dest = f[2] == "RS" and game.ReplicatedStorage or game.ServerStorage
		local sub = string.match(f[2], "^SS%.(.+)$")
		if sub then
			dest = game.ServerStorage:FindFirstChild(sub) or Instance.new("Folder", game.ServerStorage)
			dest.Name = sub
		end
		local old = dest:FindFirstChild(f[4]); if old then old:Destroy() end
		local r = Instance.new(f[3]); r.Name = f[4]
		if f[5] then (r :: Model).WorldPivot = cf(f[5]) end
		r.Parent = dest
		idx = { [0] = r }
	elseif f[1] == "M" or f[1] == "F" then
		local m = Instance.new(f[1] == "M" and "Model" or "Folder"); m.Name = f[3]
		if f[4] then (m :: Model).WorldPivot = cf(f[4]) end
		m.Parent = idx[tonumber(f[2])]; table.insert(idx, m)
	elseif f[1] == "P" then
		local ok, p = pcall(AS.CreateMeshPartAsync, AS, "rbxassetid://" .. f[4], {
			CollisionFidelity = Enum.CollisionFidelity[f[14]], RenderFidelity = Enum.RenderFidelity[f[15]] })
		if not ok then table.insert(fails, f[3] .. ": " .. tostring(p)); p = Instance.new("MeshPart") end
		p.Name = f[3]
		if f[5] ~= "" then p.TextureID = "rbxassetid://" .. f[5] end
		local s = nums(f[6]); p.Size = Vector3.new(s[1], s[2], s[3])
		p.CFrame = cf(f[7]); p.Color = Color3.fromHex(f[8]); p.Material = Enum.Material[f[9]]
		if f[10] ~= "" then p.MaterialVariant = f[10] end
		p.Transparency = tonumber(f[11]); p.Reflectance = tonumber(f[12])
		local b = f[13]
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Anchored =
			b:sub(1, 1) == "1", b:sub(2, 2) == "1", b:sub(3, 3) == "1", b:sub(4, 4) == "1", b:sub(5, 5) == "1"
		p.Parent = idx[tonumber(f[2])]; table.insert(idx, p)
		made += 1
	end
end
return ("made %d parts, %d failed %s"):format(made, #fails, table.concat(fails, "; "))
