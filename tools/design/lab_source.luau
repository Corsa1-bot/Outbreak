-- Map 3 kits -> rows for the worked-mesh pipeline, offline (Studio can't post files out):
--   lune run tools/design/lab_source.luau        hazmat zombies (Build/LabKit) -> assets/design/ZombieMesh/source.txt + joints.txt
--   lune run tools/design/lab_source.luau boss   bosses (Build/LabBossKit) -> assets/design/BossMesh/source.txt + joints.txt
--     (boss rows also carry Transparency + the kit slot, and a joint row per prop group: boss_meshes.py / boss_view.py)
-- Same layout maths as BuildModels.buildCustom / makePart / finish for these kits (no GROW / NUDGE / RECOLOR / EXACT).
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rb = require("@lune/roblox")
local process = require("@lune/process")
local CF, V3, C3 = rb.CFrame, rb.Vector3, rb.Color3
local BOSS = process.args[1] == "boss"
local DIR = BOSS and "assets/design/BossMesh/" or "assets/design/ZombieMesh/"
local kit = luau.load(fs.readFile(BOSS and "src/server/Build/LabBossKit.luau" or "src/server/Build/LabKit.luau"))()
local NAMES = BOSS and { "NightGuardBoss", "ContainmentChiefBoss", "OvergrownBoss", "DirectorBoss" } or { "SubjectZombie", "DeconZombie", "ContainmentZombie" }
local MAT = { Eye = "Neon", Hair = "Fabric", Cloth = "Fabric", Leather = "Leather", Steel = "Metal", SteelDark = "Metal",
	Glass = "Glass", Sleeve = "Fabric", Glove = "Leather", Visor = "Glass", Brass = "Metal", Rope = "Fabric", Coat = "Fabric",
	CoatWear = "Fabric", Canvas = "Fabric", CanvasDirty = "Fabric", SteelWorn = "Metal", Tape = "Fabric" }
-- (BuildModels PROP_PARENT: a prop group's Motor6D)
local PROP_PARENT = { IVStand = "LeftHand", KeyClub = "RightHand", KeyRing = "LowerTorso", Baton = "RightHand", Prod = "RightHand" }
local TINT = { ["7b7e81"] = C3.fromRGB(66, 68, 72) }
local JOINTS = { { "Root", "HumanoidRootPart", "LowerTorso", 0 }, { "Waist", "LowerTorso", "UpperTorso", -1 }, { "Neck", "UpperTorso", "Head", -1 } }
for _, side in { "Left", "Right" } do
	for _, j in { { "Shoulder", "UpperTorso", "UpperArm" }, { "Elbow", "UpperArm", "LowerArm" }, { "Wrist", "LowerArm", "Hand" },
		{ "Hip", "LowerTorso", "UpperLeg" }, { "Knee", "UpperLeg", "LowerLeg" }, { "Ankle", "LowerLeg", "Foot" } } do
		table.insert(JOINTS, { side .. j[1], j[2]:match("Torso") and j[2] or side .. j[2], side .. j[3], 1 })
	end
end
local function n(x)
	x = math.round(x * 10000) / 10000
	if x == 0 then return "0" end
	return (string.format("%.4f", x):gsub("0+$", ""):gsub("%.$", ""))
end
local function cfs(c) local t = { c:GetComponents() } for i, v in t do t[i] = n(v) end return table.concat(t, ",") end
local function v3(v) return n(v.X) .. "," .. n(v.Y) .. "," .. n(v.Z) end
local function hex(c) return string.format("%02x%02x%02x", math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255)) end

local src, joints = {}, {}
for _, name in NAMES do
	local bodies, rows = {}, {}
	for _, g in kit.Assets[name] do
		if g.at then
			local a = g.at
			local cf = CF.new(a[1], a[2], a[3], a[4], a[5], a[6], a[7])
			bodies[g.group] = { size = V3.new(g.bounds[1], g.bounds[2], g.bounds[3]), cf = cf }
			for _, e in g.parts do
				local c = e.cf
				local size = V3.new(e.size[1], e.size[2], e.size[3])
				local uniform = math.abs(size.Y - size.Z) < 0.01 and (e.shape == "Cylinder" or math.abs(size.X - size.Y) < 0.01)
				local shape, mesh = e.shape, "0"
				if e.shape ~= "Block" and not uniform then shape, mesh = "Block", "1" end
				local col = TINT[e.color] or C3.fromHex(e.color)
				local glow = e.glow and e.slot ~= "Visor"
				local mat = glow and "Neon" or MAT[e.slot] or "SmoothPlastic"
				if glow and e.slot ~= "Eye" then col = col:Lerp(C3.new(0, 0, 0), 0.3) end
				local tr = (e.slot == "Glass" or e.slot == "Visor") and 0.45 or 0
				if e.slot == "Visor" then mat, col, tr = "SmoothPlastic", C3.fromHex("1b2a33"), 0.3 end
				if e.slot == "Membrane" then mat, tr = "SmoothPlastic", 0.45 end -- (finish(): the Overgrown's see-through skin)
				table.insert(rows, { g.group, e.name, shape, mesh, size, cf * CF.new(c[1], c[2], c[3], c[4], c[5], c[6], c[7]), hex(col), mat, tr, e.slot })
			end
		end
	end
	local lt = bodies.LowerTorso
	local rootSize = V3.new(math.clamp(lt.size.X, 1.6, 3), 2, math.clamp(lt.size.Z, 1, 2))
	local root = CF.new(lt.cf.Position)
	bodies.HumanoidRootPart = { size = rootSize, cf = root }
	for b, d in bodies do
		table.insert(src, string.format("B|%s|%s|%s|%s", name, b, v3(d.size), cfs(root:ToObjectSpace(d.cf))))
	end
	for _, r in rows do
		local line = string.format("P|%s|%s|%s|%s|%s|%s|%s|%s|%s", name, r[1], r[2], r[3], r[4], v3(r[5]), cfs(root:ToObjectSpace(r[6])), r[7], r[8])
		table.insert(src, BOSS and line .. "|" .. n(r[9]) .. "|" .. r[10] or line)
	end
	for _, j in JOINTS do
		local p0, p1 = bodies[j[2]], bodies[j[3]]
		local at = j[4] == 0 and p1.cf.Position or (p1.cf * CF.new(0, j[4] * p1.size.Y / 2, 0)).Position
		local frame = CF.new(at)
		table.insert(joints, string.format("%s|%s|%s|%s|%s|%s", name, j[1], j[2], j[3], cfs(p0.cf:ToObjectSpace(frame)), cfs(p1.cf:ToObjectSpace(frame))))
	end
	for group, d in BOSS and bodies or {} do
		local p0 = PROP_PARENT[group] and bodies[PROP_PARENT[group]]
		if p0 then
			local frame = CF.new(d.cf.Position)
			table.insert(joints, string.format("%s|%s|%s|%s|%s|%s", name, group, PROP_PARENT[group], group, cfs(p0.cf:ToObjectSpace(frame)), cfs(d.cf:ToObjectSpace(frame))))
		end
	end
	print(name, #rows, "parts, hip", n(root.Position.Y - 1))
end
local mine = {}
for _, nm in NAMES do mine[nm] = true end
local function merge(file, add)
	local keep = {}
	for line in fs.readFile(DIR .. file):gmatch("[^\n]+") do
		local m = line:split("|")
		if not mine[(m[1] == "B" or m[1] == "P") and m[2] or m[1]] then table.insert(keep, line) end
	end
	for _, l in add do table.insert(keep, l) end
	fs.writeFile(DIR .. file, table.concat(keep, "\n") .. "\n")
end
merge("source.txt", src)
merge("joints.txt", joints)
