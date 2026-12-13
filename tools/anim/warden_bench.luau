-- Warden Hook / Haul / Recall / Quake bench (lune, no Studio): rig C0/C1 pasted from Models.Zombies.WardenBoss (Edit
-- dump 2026-12-13). Per t: left fist vs its HandL target, right fist vs the club grip, club tip (height over the floor,
-- ahead), the whirling ring vs his head + torso boxes, feet vs the floor.
-- lune run tools/anim/warden_bench.luau src/shared/Modules/BossPose.luau <Clip|rest> [t ...]
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local BossPose = luau.load(fs.readFile(process.args[1]), { environment = setmetatable({ CFrame = CFrame, Vector3 = Vector3 }, { __index = _G }) })()
local A = CFrame.Angles
local R = {
	Neck = { "UpperTorso", "Head", CFrame.new(0, 1.229, -0.41), CFrame.new(0, -1.24, 0) },
	Waist = { "LowerTorso", "UpperTorso", CFrame.new(0, 0.443, -0.153), CFrame.new(0, -2.47, 0) },
	Root = { "HumanoidRootPart", "LowerTorso", CFrame.new(), CFrame.new() },
	LeftShoulder = { "UpperTorso", "LeftUpperArm", CFrame.new(-3.5, 1.51, 0.22), CFrame.new(0, 1.55, 0) * A(0, 0, 0.1) },
	LeftElbow = { "LeftUpperArm", "LeftLowerArm", CFrame.new(-0.01, -1.4, 0.157) * A(0, 0, 0.1), CFrame.new(0, 1.675, 0) * A(0, 0, 0.1) },
	LeftWrist = { "LeftLowerArm", "LeftHand", CFrame.new(0.156, -1.674, -0.197) * A(0, 0, 0.1), CFrame.new(0, 0.822, 0) * A(0, 0, 0.1) },
	RightShoulder = { "UpperTorso", "RightUpperArm", CFrame.new(3.5, 1.51, 0.22), CFrame.new(0, 1.55, 0) * A(0, 0, -0.1) },
	RightElbow = { "RightUpperArm", "RightLowerArm", CFrame.new(0.01, -1.4, 0.157) * A(0, 0, -0.1), CFrame.new(0, 1.675, 0) * A(0, 0, -0.1) },
	RightWrist = { "RightLowerArm", "RightHand", CFrame.new(-0.022, -1.624, -0.44) * A(0, 0, -0.1), CFrame.new(0, 0.897, 0) * A(0, 0, -0.1) },
	LeftHip = { "LowerTorso", "LeftUpperLeg", CFrame.new(-1.005, -0.628, 0.042), CFrame.new(0, 1.35, 0) },
	LeftKnee = { "LeftUpperLeg", "LeftLowerLeg", CFrame.new(-0.082, -1.345, 0.024), CFrame.new(0, 1.518, 0) },
	LeftAnkle = { "LeftLowerLeg", "LeftFoot", CFrame.new(0.087, -1.441, -0.276), CFrame.new(0, 0.32, 0) },
	RightHip = { "LowerTorso", "RightUpperLeg", CFrame.new(1.005, -0.628, 0.042), CFrame.new(0, 1.35, 0) },
	RightKnee = { "RightUpperLeg", "RightLowerLeg", CFrame.new(0.082, -1.345, 0.024), CFrame.new(0, 1.518, 0) },
	RightAnkle = { "RightLowerLeg", "RightFoot", CFrame.new(-0.087, -1.441, -0.276), CFrame.new(0, 0.32, 0) },
	KeyClub = { "RightHand", "KeyClub", CFrame.new(-0.126, -0.154, -0.244) * A(0, 0, -0.1), CFrame.new() },
}
local order = { "Root", "Waist", "Neck", "LeftShoulder", "LeftElbow", "LeftWrist", "RightShoulder", "RightElbow", "RightWrist",
	"LeftHip", "LeftKnee", "LeftAnkle", "RightHip", "RightKnee", "RightAnkle", "KeyClub" }
local motors = {}
for n, r in R do
	motors[n] = { Name = n, C0 = r[3], C1 = r[4], Parent = true }
end
local FLOOR = -6.928
local HEAD, TORSO = Vector3.new(2, 2.48, 2.58) / 2, Vector3.new(5.86, 4.94, 3.9) / 2
local function inBox(cf, half, p)
	local l = cf:PointToObjectSpace(p)
	return math.min(half.X - math.abs(l.X), half.Y - math.abs(l.Y), half.Z - math.abs(l.Z))
end
local function frame(anim, t)
	local pose = BossPose.get(anim, t, { roof = tonumber(process.env.ROOF) or 0 })
	local hand, club = pose._handL, pose._club
	BossPose.solve(motors, pose, anim, t)
	local P = { HumanoidRootPart = CFrame.new() }
	for _, n in order do
		local r = R[n]
		P[r[2]] = P[r[1]] * r[3] * (pose[n] or CFrame.new()) * r[4]:Inverse()
	end
	return P, hand, club
end
local function v(p)
	return string.format("(%5.2f,%5.2f,%5.2f)", p.X, p.Y, p.Z)
end

local clip = process.args[2] or "Hook"
if clip == "rest" then
	local P = frame("Hook", 0)
	print("left fist at BASE", v(P.LeftHand.Position))
	local K = P.KeyClub * CFrame.new(BossPose.ClubGrip) * BossPose.ClubFrame
	local rx, ry, rz = K:ToEulerAnglesXYZ()
	print(string.format("club at BASE: { %.0f, %.0f, %.0f, %.2f, %.2f, %.2f }", math.deg(rx), math.deg(ry), math.deg(rz), K.Position.X, K.Position.Y, K.Position.Z))
	print("tip", v(P.KeyClub * Vector3.new(-1.23, -2.204, -0.516)))
	return
end
local ts = {}
for i = 3, #process.args do
	table.insert(ts, tonumber(process.args[i]))
end
if #ts == 0 then
	for t = 0, BossPose.Length[clip] + 0.001, 0.05 do
		table.insert(ts, t)
	end
end
print(" t     fistL  fistR  tipY   tipZ   footL  footR  ringHead ringTorso  ring")
for _, t in ts do
	local P, hand, club = frame(clip, t)
	local fl = hand and (P.LeftHand.Position - hand).Magnitude or 0
	local fr, tipY, tipZ = 0, 0, 0
	local tip = P.KeyClub * Vector3.new(-1.23, -2.204, -0.516)
	tipY, tipZ = tip.Y - FLOOR, tip.Z
	if club then
		fr = (P.RightHand.Position - club.Position).Magnitude
		fl = (P.LeftHand.Position - club * Vector3.new(0, 0, 1.2)).Magnitude
	end
	local ringH, ringT, ring = 0, 0, ""
	local off = clip == "Hook" and BossPose.hookRing(t, tonumber(process.env.ROOF) or 0)
	if off and hand then
		local rp = P.LeftHand.Position + off
		ringH, ringT, ring = inBox(P.Head, HEAD, rp) + 0.9, inBox(P.UpperTorso, TORSO, rp) + 0.9, v(rp)
	end
	-- the highest point over the floor (club box corners, both fists, the ring's top): a 14.4-stud room's ceiling is 14.4
	local top = math.max(P.LeftHand.Position.Y, P.RightHand.Position.Y)
	local half = Vector3.new(2.886, 4.77, 2.913) / 2
	for _, sx in { -1, 1 } do
		for _, sy in { -1, 1 } do
			for _, sz in { -1, 1 } do
				top = math.max(top, (P.KeyClub * Vector3.new(half.X * sx, half.Y * sy, half.Z * sz)).Y)
			end
		end
	end
	if off and hand then
		top = math.max(top, (P.LeftHand.Position + off).Y + 1.75)
	end
	print(string.format("%.2f  %5.2f  %5.2f  %5.2f %6.2f  %5.2f  %5.2f  %6.2f  %6.2f  top %5.2f  %s", t, fl, fr, tipY, tipZ,
		P.LeftFoot.Position.Y - 0.32 - FLOOR, P.RightFoot.Position.Y - 0.32 - FLOOR, ringH, ringT, top - FLOOR, ring))
end
