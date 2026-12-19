-- Real boss poses for boss_view.py (no Studio): lune run tools/design/boss_poses.luau
-- every joint's Transform at chosen moments of the clips players see -> assets/design/BossMesh/poses.json
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local BossPose = luau.load(fs.readFile("src/shared/Modules/BossPose.luau"), { environment = setmetatable({ CFrame = CFrame, Vector3 = Vector3 }, { __index = _G }) })()
local KIND = { Boss = "Behemoth", BossBoulder = "Boulder", BossBloat = "Bloat", BossAbom = "Abom", OrderlyBoss = "Orderly", HeadDoctorBoss = "HeadDoctor", PatientBoss = "Patient", WardenBoss = "Warden",
	NightGuardBoss = "NightGuard", ContainmentChiefBoss = "ContainmentChief", OvergrownBoss = "Overgrown", DirectorBoss = "Director" }
local SHOTS = { Rest = { "Move", 0, 0, 0 }, Walk = { "Move", 0.35, 1, 0 }, Run = { "Move", 0.2, 1, 1 }, Run2 = { "Move", 0.5, 1, 1 }, Smash = { "Smash", 0.72 }, SmashHit = { "Smash", 0.95 }, Slam = { "Slam", 0.56 }, SlamUp = { "Slam", 1.0 }, Roar = { "Roar", 1.0 }, Sweep = { "Sweep", 0.6 }, Sweep2 = { "Sweep", 1.0 } }
local motors = {}
local function cf(s)
	local t = {}
	for n in s:gmatch("[^,]+") do
		table.insert(t, tonumber(n))
	end
	return CFrame.new(table.unpack(t))
end
for line in fs.readFile("assets/design/BossMesh/joints.txt"):gmatch("[^\n]+") do
	local f = line:split("|")
	motors[f[1]] = motors[f[1]] or {}
	motors[f[1]][f[2]] = { Name = f[2], C0 = cf(f[5]), C1 = cf(f[6]), Parent = true }
end
local out = {}
for model, kind in KIND do
	out[model] = {}
	for name, s in SHOTS do
		local ctx = { kind = kind, rage = 0, duck = 0, shake = 0, roof = 0, move = s[3] or 0, run = s[4] or 0 }
		ctx.phase = s[2] * 14 * BossPose.phaseRate(kind)
		local pose = BossPose.get(s[1], s[2], ctx)
		if BossPose.solve then
			BossPose.solve(motors[model], pose, s[1], s[2])
		end
		local p = {}
		for j, c in pose do
			if typeof(c) == "CFrame" then
				p[j] = { c:GetComponents() }
			end
		end
		out[model][name] = p
	end
end
fs.writeFile("assets/design/BossMesh/poses.json", serde.encode("json", out))
print("ok")
