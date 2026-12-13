-- Orderly Throw bench (lune, no Studio): hand-to-push-bar, feet vs floor, gurney vs torso/head per t.
-- lune run tools/anim/boss_throw_bench.luau src/shared/Modules/BossPose.luau [t ...]
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local src = fs.readFile(process.args[1])
src = src:gsub("\nreturn BossPose%s*$", "\nBossPose._armIK = armIK\nreturn BossPose\n")
local BossPose = luau.load(src, { environment = setmetatable({ CFrame = CFrame, Vector3 = Vector3 }, { __index = _G }) })()
local A = CFrame.Angles
local R = {
	Neck = { "UpperTorso", "Head", CFrame.new(0, 0.633, -1.212), CFrame.new(0, -1.13, 0) },
	Waist = { "LowerTorso", "UpperTorso", CFrame.new(0.1, 0.606, -0.158), CFrame.new(0, -3.137, 0) },
	Root = { "HumanoidRootPart", "LowerTorso", CFrame.new(), CFrame.new() },
	LeftShoulder = { "UpperTorso", "LeftUpperArm", CFrame.new(-4.325, 0.716, 0.223), CFrame.new(0, 1.5, 0) * A(0, 0, 0.1401) },
	LeftElbow = { "LeftUpperArm", "LeftLowerArm", CFrame.new(-0.007, -1.496, 0.043) * A(0, 0, 0.1401), CFrame.new(0, 1.603, 0) * A(0, 0, 0.1401) },
	LeftWrist = { "LeftLowerArm", "LeftHand", CFrame.new(0.231, -1.651, -0.043) * A(0, 0, 0.1401), CFrame.new(0, 0.904, 0) * A(0, 0, 0.1401) },
	RightShoulder = { "UpperTorso", "RightUpperArm", CFrame.new(4.325, 0.716, 0.223), CFrame.new(0, 1.5, 0) * A(0, 0, -0.1401) },
	RightElbow = { "RightUpperArm", "RightLowerArm", CFrame.new(0.007, -1.496, 0.043) * A(0, 0, -0.1401), CFrame.new(0, 1.603, 0) * A(0, 0, -0.1401) },
	RightWrist = { "RightLowerArm", "RightHand", CFrame.new(-0.231, -1.651, -0.043) * A(0, 0, -0.1401), CFrame.new(0, 0.904, 0) * A(0, 0, -0.1401) },
	LeftHip = { "LowerTorso", "LeftUpperLeg", CFrame.new(-1.2, -0.394, 0.065), CFrame.new(0, 1.1, 0) },
	LeftKnee = { "LeftUpperLeg", "LeftLowerLeg", CFrame.new(0, -1.1, -0.076), CFrame.new(0, 1.224, 0) },
	LeftAnkle = { "LeftLowerLeg", "LeftFoot", CFrame.new(0, -1, -0.809), CFrame.new(0, 0.438, 0) },
	RightHip = { "LowerTorso", "RightUpperLeg", CFrame.new(1.4, -0.394, 0.065), CFrame.new(0, 1.1, 0) },
	RightKnee = { "RightUpperLeg", "RightLowerLeg", CFrame.new(0, -1.1, -0.018), CFrame.new(0, 1.2, 0) },
	RightAnkle = { "RightLowerLeg", "RightFoot", CFrame.new(0, -0.965, -0.545), CFrame.new(0, 0.467, 0) },
	Gurney = { "HumanoidRootPart", "Gurney", CFrame.new(), CFrame.new() },
}
local order = { "Root", "Waist", "Neck", "LeftShoulder", "LeftElbow", "LeftWrist", "RightShoulder", "RightElbow", "RightWrist",
	"LeftHip", "LeftKnee", "LeftAnkle", "RightHip", "RightKnee", "RightAnkle", "Gurney" }
local motors = {}
for n, r in R do
	motors[n] = { Name = n, C0 = r[3], C1 = r[4], Parent = true }
end
local GH = Vector3.new(4.25, 4.57, 8.13) / 2
local function inBox(cf, half, p) -- how deep p is inside the box (>0 = inside)
	local l = cf:PointToObjectSpace(p)
	return math.min(half.X - math.abs(l.X), half.Y - math.abs(l.Y), half.Z - math.abs(l.Z))
end
local ts = {}
for _, a in process.args do
	if tonumber(a) then
		table.insert(ts, tonumber(a))
	end
end
if #ts == 0 then
	for t = 0, 3.6001, 0.05 do
		table.insert(ts, t)
	end
end
print(" t     handL  handR  footL  footR  torsoIn headIn  gurneyY  barZ  elbowL")
for _, t in ts do
	local pose = BossPose.get("Throw", t, {})
	if t < BossPose.ThrowRelease + 0.2 then
		BossPose._armIK(motors, pose, t)
	end
	local P = { HumanoidRootPart = CFrame.new() }
	for _, n in order do
		local r = R[n]
		P[r[2]] = P[r[1]] * r[3] * (pose[n] or CFrame.new()) * r[4]:Inverse()
	end
	local g = P.Gurney
	local function hand(side, name)
		local h = P[name .. "Hand"].Position
		local bar = g * Vector3.new(side * 1.75, 2.115, 3.841)
		return (h - bar).Magnitude
	end
	local fl = P.LeftFoot.Position.Y - 0.44 + 5.69
	local fr = P.RightFoot.Position.Y - 0.47 + 5.69
	local tin = inBox(g, GH, P.UpperTorso.Position)
	local hin = inBox(g, GH, P.Head.Position)
	local el = P.LeftLowerArm.Position
	print(string.format("%.2f  %5.2f  %5.2f  %5.2f  %5.2f  %6.2f  %6.2f  %6.2f %6.2f  (%.1f,%.1f,%.1f)", t, hand(-1, "Left"), hand(1, "Right"), fl, fr, tin, hin, g.Position.Y, (g * Vector3.new(0, 2.115, 3.841)).Z, el.X, el.Y, el.Z))
end
