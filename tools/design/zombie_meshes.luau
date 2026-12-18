-- The approved zombie previews (walker_sample.luau = Walker1, zombie_upgrade.luau = the rest) as game data, offline:
--   lune run tools/design/zombie_meshes.luau      reads assets/design/ZombieMesh/source.txt (the kit models' own parts)
-- writes assets/design/ZombieMesh/out/geo.json (triangles per mesh) + kit.json (where everything goes, per body part).
-- Then: python tools/design/zombie_glb.py -> GLB for Open Cloud + Build/ZombieMeshKit.luau. The builders run unchanged
-- on stand-ins for the few engine calls they use; the only difference to the preview is the random wrinkles.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local net = require("@lune/serde")
local rb = require("@lune/roblox")
local DIR = "assets/design/ZombieMesh/"
local CF, V3 = rb.CFrame, rb.Vector3

-- arms whose hit box + joint move in with the look (studs towards the body)
local ARM_IN = { Runner = 0.2, Armoured = 0.24, SleeperZombie = 0.16, Feral = 0.16, Bloater = 0.14, Brute = 0.305 }
local NECK = { Brute = { 0, -0.24, -0.1 } } -- head, its hit box and the neck joint move by this
local PLAIN = { Walker2 = true, Walker3 = true, Runner = true, Brute = true }
local ORDER = { "Walker1", "Walker2", "Walker3", "Runner", "Brute", "Feral", "Armoured", "Bloater", "Skeleton", "VentCrawlerZombie", "SleeperZombie", "NurseZombie", "StraitjacketZombie", "SubjectZombie", "DeconZombie", "ContainmentZombie" }

local function nums(s)
	local t = {}
	for n in s:gmatch("[^,]+") do
		table.insert(t, tonumber(n))
	end
	return t
end
local models = {}
for line in fs.readFile(DIR .. "source.txt"):gmatch("[^\n]+") do
	local f = line:split("|")
	local m = models[f[2]] or { parts = {}, bodies = {} }
	models[f[2]] = m
	if f[1] == "B" then
		local s = nums(f[4])
		m.bodies[f[3]] = { size = V3.new(s[1], s[2], s[3]), cf = CF.new(table.unpack(nums(f[5]))) }
	else
		local s = nums(f[7])
		table.insert(m.parts, { limb = f[3], name = f[4], shape = f[5], mesh = f[6] == "1", size = V3.new(s[1], s[2], s[3]),
			cf = CF.new(table.unpack(nums(f[8]))), color = rb.Color3.fromHex(f[9]), mat = rb.Enum.Material[f[10]] })
	end
end

local function randomNew(seed)
	local s = (seed * 2654435 + 12345) % 2147483647
	local r = {}
	function r:NextNumber(a, b)
		s = (s * 48271) % 2147483647
		local u = s / 2147483647
		return a and a + (b - a) * u or u
	end
	for _ = 1, 8 do
		r:NextNumber()
	end
	return r
end

local function run(file, name)
	local model = models[name]
	local out = { meshes = {}, keeps = {} }
	-- the kit model
	local src = { Name = name }
	local root = { Name = "HumanoidRootPart", CFrame = CF.new(), Transparency = 1, IsA = function(_, c) return c == "BasePart" or c == "Part" end }
	root.Parent = src
	local all, seen = { root }, {}
	for _, p in model.parts do
		local key = p.limb .. "/" .. p.name
		seen[key] = (seen[key] or 0) + 1
		local occ = seen[key]
		local function make(kept)
			local o = { Name = p.name, Parent = { Name = p.limb }, Size = p.size, Color = p.color, Material = p.mat, CFrame = p.cf, Transparency = 0, Shape = rb.Enum.PartType[p.shape == "Part" and "Block" or p.shape] }
			function o:IsA(c) return c == "BasePart" or c == "Part" end
			function o:FindFirstChildWhichIsA() return p.mesh and {} or nil end
			function o:GetChildren() return {} end
			function o:Clone()
				local c = make(true)
				table.insert(out.keeps, { limb = p.limb, name = p.name, n = occ, o = c })
				return c
			end
			return o
		end
		table.insert(all, make(false))
	end
	function src:FindFirstChild() return root end
	function src:GetDescendants() return all end
	function src:Clone() return { GetDescendants = function() return {} end, PivotTo = function() end } end
	local AS = {}
	function AS:CreateEditableMesh()
		local e = { v = {}, c = {}, n = {}, t = {} }
		function e:AddNormal(n) table.insert(e.n, n) return #e.n end
		function e:AddVertex(p) table.insert(e.v, p) return #e.v end
		function e:AddColor(c) table.insert(e.c, c.R) return #e.c end
		function e:AddTriangle(a, b, c) table.insert(e.t, { a, b, c }) return #e.t end
		function e:SetFaceColors(f, t) e.t[f][4], e.t[f][5], e.t[f][6] = t[1], t[2], t[3] end
		function e:SetFaceNormals(f, t) e.t[f][7] = t[1] end
		function e:GetVertices() local ids = {} for i = 1, #e.v do ids[i] = i end return ids end
		function e:GetPosition(i) return e.v[i] end
		function e:SetPosition(i, p) e.v[i] = p end
		return e
	end
	function AS:CreateMeshPartAsync(e) local p = {} table.insert(out.meshes, { e = e, p = p }) return p end
	local ws = { GetAttribute = function() return nil end, FindFirstChild = function() return nil end }
	local env = {
		game = { GetService = function() return AS end, ReplicatedStorage = { Models = { Zombies = { Walker = { Walker1 = src } } } } },
		workspace = ws, Vector3 = V3, CFrame = CF, Color3 = rb.Color3, Enum = rb.Enum, Random = { new = randomNew },
		Content = { fromObject = function(e) return e end }, Instance = { new = function() return {} end }, typeof = typeof,
	}
	local fn = luau.load(fs.readFile(file), { debugName = file, environment = env, injectGlobals = true })()
	-- Walker1's builder stands its copy at (0,503,0) - 2.25: put it back on the root
	local shift = CF.new()
	if name == "Walker1" then
		shift = CF.new(2.25, -503, 0)
		print(fn())
	else
		print(fn(src, CF.new(), {}, PLAIN[name] or false))
	end
	return out, shift
end

local function cfList(cf)
	local t = { cf:GetComponents() }
	for i, v in t do
		t[i] = math.round(v * 10000) / 10000
	end
	return t
end
local function v3(v) return { math.round(v.X * 1e4) / 1e4, math.round(v.Y * 1e4) / 1e4, math.round(v.Z * 1e4) / 1e4 } end

local kit, geo, total = {}, {}, 0
for _, name in ORDER do
	local out, shift = run(name == "Walker1" and "tools/design/walker_sample.luau" or "tools/design/zombie_upgrade.luau", name)
	local bodies = models[name].bodies
	local dx = ARM_IN[name] or 0
	local function bodyCf(limb)
		local b = assert(bodies[limb], name .. " has no body part " .. limb)
		local k = (limb:find("Arm") or limb:find("Hand")) and (limb:find("^Left") and 1 or -1) or 0
		local n = limb == "Head" and NECK[name] or { 0, 0, 0 }
		return CF.new(k * dx + n[1], n[2], n[3]) * b.cf
	end
	local row = { armIn = dx, neck = NECK[name], meshes = {}, keeps = {} }
	table.sort(out.meshes, function(a, b) return a.p.Name < b.p.Name end)
	for i, m in out.meshes do
		local e, p = m.e, m.p
		local limb
		for l in bodies do
			if p.Name:sub(1, #l) == l and (not limb or #l > #limb) then
				limb = l
			end
		end
		assert(limb, name .. " " .. p.Name)
		local id = ("%s_%02d"):format(name, i)
		local pos, nor, col, vol = {}, {}, {}, 0
		-- turned into the body part's own frame: a tight box on tilted arms and heads, so bullet marks sit on the surface
		local turn = bodies[limb].cf.Rotation:Inverse()
		local lo, hi = V3.new(1, 1, 1) * 1e9, V3.new(1, 1, 1) * -1e9
		for _, t in e.t do
			for k = 1, 3 do
				local q = turn * e.v[t[k]]
				lo, hi = lo:Min(q), hi:Max(q)
			end
		end
		local mid = (lo + hi) / 2
		for _, t in e.t do
			for k = 1, 3 do
				local q = turn * e.v[t[k]] - mid
				table.insert(pos, { math.round(q.X * 1e4) / 1e4, math.round(q.Y * 1e4) / 1e4, math.round(q.Z * 1e4) / 1e4 })
				table.insert(col, math.round(e.c[t[3 + k]] * 255))
			end
			local n = turn * e.n[t[7]]
			table.insert(nor, { math.round(n.X * 1e4) / 1e4, math.round(n.Y * 1e4) / 1e4, math.round(n.Z * 1e4) / 1e4 })
			vol += e.v[t[1]]:Dot(e.v[t[2]]:Cross(e.v[t[3]])) / 6
		end
		total += #e.t
		geo[id] = { pos = pos, nor = nor, col = col }
		local s = hi - lo
		local at = bodyCf(limb):ToObjectSpace(shift * p.CFrame).Position + mid
		-- fill: how much of its box the mesh really takes (a rib cage is mostly air: no bullet marks on its box)
		table.insert(row.meshes, { id = id, limb = limb, name = p.Name:sub(#limb + 1), size = v3(s), at = v3(at),
			color = p.Color:ToHex(), mat = p.Material.Name, fill = math.round(math.abs(vol) / (s.X * s.Y * s.Z) * 100) / 100 })
	end
	for _, k in out.keeps do
		table.insert(row.keeps, { limb = k.limb, name = k.name, n = k.n, size = v3(k.o.Size), color = k.o.Color:ToHex(), cf = cfList(bodyCf(k.limb):ToObjectSpace(shift * k.o.CFrame)) })
	end
	kit[name] = row
	print(("%s: %d meshes, %d kept parts"):format(name, #row.meshes, #row.keeps))
end
if not fs.isDir(DIR .. "out") then
	fs.writeDir(DIR .. "out")
end
fs.writeFile(DIR .. "out/geo.json", net.encode("json", geo))
fs.writeFile(DIR .. "out/kit.json", net.encode("json", kit))
print("triangles", total)
