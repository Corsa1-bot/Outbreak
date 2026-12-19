-- Sweep + IV-stand bench (lune, no Studio), each boss on its own rig (tools/anim/boss_rigs.luau).
-- lune run tools/anim/sweep_bench.luau <BossPose.luau> sweep <Kind>      per frame in the live window: arm yaw (0 = dead
--   ahead, + = his left), tip height over the floor, flat reach from the root; summary: when it crosses the front
-- lune run tools/anim/sweep_bench.luau <BossPose.luau> iv [rigid]        the Head Doctor's IV stand vs his body, every
--   clip at 60 fps: worst clearance + frames inside him (rigid = the old weld, the stand fixed to the fist)
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local src = fs.readFile(process.args[1])
local BossPose = luau.load(src, { environment = setmetatable({ CFrame = CFrame, Vector3 = Vector3, IVDBG = process.env.IVDBG }, { __index = _G }) })()
local mode, kind = process.args[2], process.args[3]
if mode == "iv" or mode == "ivdbg" or mode == "ivpts" then
	kind = "HeadDoctor"
end
local rigSrc = fs.readFile((debug.info(1, "s"):match("^(.*[/\\])") or "tools/anim/") .. "boss_rigs.luau")
local RIGS = luau.load(rigSrc)()(CFrame)
local rig = RIGS[kind] or error("no rig " .. tostring(kind))
local floor = -(rig.hip + rig.rootY / 2)
local motors = {}
for n, r in rig do
	if type(r) == "table" then
		motors[n] = { Name = n, P0 = r[1], P1 = r[2], C0 = r[3], C1 = r[4], Parent = true }
	end
end
if kind == "HeadDoctor" then -- (HeadDoctorBoss.IVStand, read in Blackwell 2026-12-14)
	motors.IVStand = { Name = "IVStand", P0 = "LeftHand", P1 = "IVStand", C0 = CFrame.new(0.0475, 3.0789, -0.308), C1 = CFrame.new(), Parent = true }
end
local function V(x, y, z)
	return Vector3.new(x, y, z)
end
-- body part sizes (ReplicatedStorage.Models.Zombies, Blackwell, 2026-12-14)
local SIZES = {
	HeadDoctor = { Head = V(1.55, 2.344, 2.077), UpperTorso = V(3.833, 4.238, 3.098), LowerTorso = V(2.945, 1.29, 2.03), LeftUpperArm = V(1.04, 3, 1.04),
		LeftLowerArm = V(1.1, 3.02, 1.15), LeftHand = V(0.85, 1.035, 1.225), RightUpperArm = V(1.04, 3, 1.04), RightLowerArm = V(1.1, 3.02, 1.15),
		RightHand = V(1.057, 1.483, 1.306), LeftUpperLeg = V(1.41, 2.7, 1.4), LeftLowerLeg = V(1.42, 2.8, 1.3), LeftFoot = V(1.06, 0.72, 1.86),
		RightUpperLeg = V(1.41, 2.7, 1.36), RightLowerLeg = V(1.42, 2.8, 1.3), RightFoot = V(1.06, 0.72, 1.86) },
	ARM = { Behemoth = { V(1.98, 3.27, 1.81), V(1.72, 3.3, 1.862), V(2.211, 1.461, 1.743) }, Boulder = { V(2.169, 3.223, 2.05), V(2.399, 2.986, 2.589), V(2.55, 1.906, 2.4) },
		Bloat = { V(1.3, 2.7, 1.335), V(0.795, 2.8, 0.78), V(0.973, 0.991, 0.75) }, Abom = { V(1.55, 3, 1.55), V(2.105, 5.944, 2.953), V(1.2, 1.305, 1.05) },
		Orderly = { V(2.35, 3, 2.25), V(2.604, 3.206, 2.521), V(2.547, 1.808, 1.95) }, HeadDoctor = { V(1.04, 3, 1.04), V(1.1, 3.02, 1.15), V(1.057, 1.483, 1.306) },
		Patient = { V(1.164, 3.7, 1.125), V(1.194, 3.795, 0.905), V(1.14, 2.525, 0.979) }, Warden = { V(1.6, 3.1, 1.6), V(1.78, 3.35, 2.075), V(1.67, 1.643, 1.12) },
		-- Map 3 (LabBossKit, 2026-12-19): the sweeping arm (Overgrown mirror + Chief/Director sweepLeft = the left one)
		NightGuard = { V(1.730, 2.916, 1.605), V(1.620, 3.080, 1.780), V(1.601, 3.233, 3.921) },
		ContainmentChief = { V(1.900, 2.950, 1.955), V(1.760, 3.050, 1.760), V(1.365, 1.692, 1.666) },
		Overgrown = { V(2.782, 3.000, 1.900), V(3.100, 4.300, 2.830), V(2.897, 2.500, 2.200) },
		Director = { V(1.640, 3.100, 1.640), V(1.580, 3.300, 1.610), V(1.464, 1.528, 0.950) } },
}

local function poseAt(anim, t, phase, move, run)
	local ctx = { kind = kind, rage = 0, duck = 0, shake = 0, roof = 0, phase = phase or 0, move = move or 0, run = run or 0 }
	local pose = BossPose.get(anim, t, ctx)
	BossPose.solve(motors, pose, anim, t)
	return pose
end

if mode == "sweep" then
	local a = SIZES.ARM[kind]
	local sizes = { upper = a[1], lower = a[2], hand = a[3] }
	local info = BossPose.sweepInfo(kind)
	local w = { info.w0, info.w1 }
	local prevYaw, cross, lowH, maxReach, fastest = nil, nil, math.huge, 0, 0
	print(string.format("%s: floor %.2f, sweep side %d, clip %s, window %.2f-%.2f, cross key %.2f", kind, floor, BossPose.sweepSide(kind),
		info.clip, w[1], w[2], info.cross))
	for i = math.floor(w[1] * 60), math.ceil(w[2] * 60) do
		local t = i / 60
		local pose = poseAt("Sweep", t)
		local up, lo, hd = BossPose.sweepArm(motors, kind, pose)
		local from, tip = BossPose.sweepSegment(up, lo, hd, sizes)
		local d = tip - from
		local yaw = math.deg(math.atan2(-d.X, -d.Z)) -- (0 = ahead, + = his left)
		local h = tip.Y - floor
		local reach = Vector3.new(tip.X, 0, tip.Z).Magnitude
		if prevYaw then
			local rate = (yaw - prevYaw) * 60 * -BossPose.sweepSide(kind)
			fastest = math.max(fastest, math.abs(rate))
			if not cross and ((prevYaw < 0) ~= (yaw < 0)) then
				cross = t
			end
		end
		prevYaw = yaw
		lowH, maxReach = math.min(lowH, h), math.max(maxReach, reach)
		if i % 3 == 0 then
			print(string.format("  t %.2f  yaw %7.1f  tip h %5.2f  elbowless reach %5.2f  shoulder h %5.2f", t, yaw, h, reach, from.Y - floor))
		end
	end
	print(string.format("crosses dead ahead at %s s, lowest tip %.2f over the floor, reach %.2f, fastest %.0f deg/s", tostring(cross), lowH,
		maxReach, fastest))
elseif mode == "iv" then
	local rigid = process.args[3] == "rigid"
	local clips = { { "Move", 2.4, 9 }, { "Run", 2.4, 14 }, "Sweep", "Slash", "Summon", "Roar", "Hit", "Stun", "Charge", "Breach", "Smash", "Death" }
	local worstAll = math.huge
	for _, c in clips do
		local name, len, speed = c, BossPose.Length[c], 0
		if type(c) == "table" then
			name, len, speed = c[1], c[2], c[3]
		end
		local state = {}
		local worst, inside, frames, worstT = math.huge, 0, 0, 0
		for i = 0, math.floor(len * 60) do
			local t = i / 60
			local anim = (name == "Run" or name == "Move") and "Move" or name
			local pose = poseAt(anim, t, t * speed * BossPose.phaseRate(kind), speed > 0 and 1 or 0, name == "Run" and 1 or 0)
			local m
			if rigid then
				local memo = {}
				local hand = BossPose.partFrame(motors, pose, "LeftHand", memo)
				local stand = hand * motors.IVStand.C0
				local boxes = {}
				for _, n in BossPose.IVBody do
					table.insert(boxes, { BossPose.partFrame(motors, pose, n, memo), SIZES.HeadDoctor[n] / 2 })
				end
				m = BossPose.ivMargin(stand, boxes, stand * BossPose.IVGrip, 1)
			else
				local _, _, mm = BossPose.ivSolve(motors, pose, SIZES.HeadDoctor, floor, state, 1 / 60, 1)
				m = mm
			end
			frames += 1
			if m < 0 then
				inside += 1
			end
			if m < worst then
				worst, worstT = m, t
			end
		end
		worstAll = math.min(worstAll, worst)
		print(string.format("%-7s worst clearance %6.2f at %.2f s, frames inside him %d / %d", name, worst, worstT, inside, frames))
	end
	print(string.format("ALL worst %.2f", worstAll))
end
if mode == "ivdbg" then
	local anim, t = process.args[3], tonumber(process.args[4])
	local pose = poseAt(anim, t)
	local _, cf, m = BossPose.ivSolve(motors, pose, SIZES.HeadDoctor, floor, nil, 1 / 60, 1)
	local memo = {}
	local hand = BossPose.partFrame(motors, pose, "LeftHand", memo)
	local grip = hand * motors.IVStand.C0 * BossPose.IVGrip
	print("margin", m, "grip", grip, "stand up", cf.UpVector)
	for _, n in BossPose.IVBody do
		local b = { { BossPose.partFrame(motors, pose, n, memo), SIZES.HeadDoctor[n] / 2 } }
		print(n, string.format("%.2f", BossPose.ivMargin(cf, b, grip, 1)), b[1][1].Position)
	end
end

if mode == "ivpts" then
	local anim, t, roll = process.args[3], tonumber(process.args[4]), tonumber(process.args[5])
	local pose = poseAt(anim, t)
	local memo = {}
	local hand = BossPose.partFrame(motors, pose, "LeftHand", memo)
	local grip = hand * motors.IVStand.C0 * BossPose.IVGrip
	local cf = BossPose._ivFrame(grip, roll, 0, floor, 1)
	local fa = BossPose.partFrame(motors, pose, "LeftLowerArm", memo)
	print("forearm", fa.Position, "up", fa.UpVector, "grip", grip, "standpos", cf.Position)
	for _, pt in BossPose.IVPoints do
		local p = cf * pt[1]
		local q = fa:PointToObjectSpace(p)
		local h = SIZES.HeadDoctor.LeftLowerArm / 2
		if math.abs(q.X) < h.X + 0.2 and math.abs(q.Y) < h.Y + 0.2 and math.abs(q.Z) < h.Z + 0.2 then
			print("in", pt[1], "dist to grip", (p - grip).Magnitude, q)
		end
	end
end
