-- Boss animation bench (lune, no Studio): rigidity numbers per clip + joint positions for frame strips.
-- lune run tools/anim/boss_anim.luau <BossPose.luau> metrics <Kind> <Clip|Move|Run> [...]
-- lune run tools/anim/boss_anim.luau <BossPose.luau> dump <Kind> <Clip|Move|Run> <out.json> [fps]
-- Kind = BossKind (Orderly, Warden, Behemoth ...; the rig is the Orderly's or the Warden's). Move/Run = 2 s of the walk /
-- run cycle at the boss's speed. Numbers (dawn-boss-anim "Measure"):
--   keys   key count (Move/Run: -)
--   moving joints that turn > 3 deg over the clip
--   maxW   fastest joint (deg/s) and which
--   stops  moments where EVERY moving joint is near still at once (< 12% of its own top speed; not the first/last
--          0.1 s): pose-to-pose dead stops
--   lock   joints whose speed dips land on the same frames as the root's (+-1 frame): lockstep, no overlap (of moving)
--   asym   mean |left - mirrored right| over arms + legs (deg): 0 = mirror-identical sides
--   twist  max |Root yaw| + |Waist yaw| (deg): does the body turn into anything
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local serde = require("@lune/serde")
local CFrame, Vector3 = roblox.CFrame, roblox.Vector3
local A = CFrame.Angles
local src = fs.readFile(process.args[1]):gsub("\nreturn BossPose%s*$", "\nBossPose._clips = BossPose._clips or CLIPS\nreturn BossPose\n")
local BossPose = luau.load(src, { environment = setmetatable({ CFrame = CFrame, Vector3 = Vector3 }, { __index = _G }) })()
local mode, kind = process.args[2], process.args[3]

local RIGS = {
	Orderly = { -- (boss_throw_bench: Models.Zombies.OrderlyBoss)
		floor = -5.69,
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
	},
	Warden = { -- (warden_bench: Models.Zombies.WardenBoss)
		floor = -6.928,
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
	},
}
local rig = RIGS[kind] or RIGS.Orderly
local ORDER = { "Root", "Waist", "Neck", "LeftShoulder", "LeftElbow", "LeftWrist", "RightShoulder", "RightElbow", "RightWrist",
	"LeftHip", "LeftKnee", "LeftAnkle", "RightHip", "RightKnee", "RightAnkle" }
local motors = {}
for _, n in ORDER do
	motors[n] = { Name = n, C0 = rig[n][3], C1 = rig[n][4], Parent = true }
end
local SPEED = { Orderly = { 8, 13 }, HeadDoctor = { 9, 14 }, Patient = { 7, 15 }, Warden = { 9, 15 }, Behemoth = { 10, 16 } }

-- the pose at t (Move/Run: the cycle at walk/run speed, phase = distance * 0.62 as the driver does)
local function poseAt(clip: string, t: number)
	local ctx = { kind = kind, rage = 0, duck = 0, shake = 0, roof = 0 }
	local anim = clip
	if clip == "Move" or clip == "Run" then
		local sp = (SPEED[kind] or SPEED.Behemoth)[clip == "Run" and 2 or 1]
		ctx.phase, ctx.move, ctx.run = t * sp * (BossPose.phaseRate and BossPose.phaseRate(kind) or 0.62), 1, clip == "Run" and 1 or 0
		anim = "Move"
	end
	local pose = BossPose.get(anim, t, ctx)
	if BossPose.solve then
		BossPose.solve(motors, pose, anim, t)
	end
	return pose
end
local function length(clip)
	return (clip == "Move" or clip == "Run") and 2 or BossPose.Length[clip]
end
local function angle(a, b) -- degrees between two rotations
	local r = (a:Inverse() * b)
	local _, _, _, r00, _, _, _, r11, _, _, _, r22 = r:GetComponents()
	return math.deg(math.acos(math.clamp((r00 + r11 + r22 - 1) / 2, -1, 1)))
end
local function eul(cf) -- x, y, z degrees (as BossPose keys them: Angles order)
	local x, y, z = cf:ToEulerAnglesXYZ()
	return math.deg(x), math.deg(y), math.deg(z)
end

local function metrics(clip)
	local len = length(clip)
	local dt = 1 / 60
	local frames = {}
	for i = 0, math.floor(len / dt) do
		frames[i + 1] = poseAt(clip, i * dt)
	end
	local speed, top, range = {}, {}, {}
	for _, j in ORDER do
		speed[j], top[j], range[j] = {}, 0, 0
		for i = 2, #frames do
			local a, b = frames[i - 1][j] or CFrame.identity, frames[i][j] or CFrame.identity
			local w = angle(a, b) / dt + (j == "Root" and (b.Position - a.Position).Magnitude / dt * 20 or 0) -- (1 stud/s ~ 20 deg/s)
			speed[j][i] = w
			top[j] = math.max(top[j], w)
			range[j] = math.max(range[j], angle(frames[1][j] or CFrame.identity, b))
		end
	end
	local moving = {}
	for _, j in ORDER do
		if range[j] > 3 then
			table.insert(moving, j)
		end
	end
	local maxW, maxJ = 0, "-"
	for _, j in moving do
		if top[j] > maxW then
			maxW, maxJ = top[j], j
		end
	end
	-- dips: local minima of speed under 25% of the joint's top
	local function dips(j)
		local d = {}
		for i = 3, #frames - 1 do
			local s = speed[j]
			if s[i] <= s[i - 1] and s[i] <= s[i + 1] and s[i] < 0.25 * top[j] then
				d[i] = true
			end
		end
		return d
	end
	local stops, inStop, stopAt = 0, false, ""
	for i = 8, #frames - 7 do -- (not the first / last 0.1 s: easing out of / into the stand is meant)
		local all = #moving > 0
		for _, j in moving do
			if speed[j][i] >= 0.12 * top[j] then
				all = false
				break
			end
		end
		if all and not inStop then
			stops += 1
			stopAt = stopAt .. string.format(" %.2f", (i - 1) * dt)
		end
		inStop = all
	end
	local lead = table.find(moving, "Root") and "Root" or moving[1]
	local lock = 0
	if lead then
		local ld = dips(lead)
		for _, j in moving do
			if j ~= lead then
				local d, n, hit = dips(j), 0, 0
				for i in d do
					n += 1
					if ld[i] or ld[i - 1] or ld[i + 1] then
						hit += 1
					end
				end
				if n > 0 and hit / n >= 0.8 then
					lock += 1
				end
			end
		end
	end
	local asym, an, twist = 0, 0, 0
	for _, f in frames do
		for _, s in { "Shoulder", "Elbow", "Hip", "Knee", "Ankle" } do
			local lx, ly, lz = eul(f["Left" .. s] or CFrame.identity)
			local rx, ry, rz = eul(f["Right" .. s] or CFrame.identity)
			asym += math.abs(lx - rx) + math.abs(ly + ry) + math.abs(lz + rz)
			an += 1
		end
		local _, ry = eul(f.Root or CFrame.identity)
		local _, wy = eul(f.Waist or CFrame.identity)
		twist = math.max(twist, math.abs(ry) + math.abs(wy))
	end
	local clipKeys = BossPose._clips and BossPose._clips[clip]
	return string.format("%-7s %-8s keys %-3s moving %2d  maxW %5.0f %-13s stops %2d  lock %2d/%-2d  asym %5.1f  twist %4.0f",
		kind, clip, clipKeys and tostring(clipKeys.n or #clipKeys) or "-", #moving, maxW, maxJ, stops, lock, math.max(0, #moving - 1), asym / math.max(an, 1), twist) .. (stopAt ~= "" and "  (stops at" .. stopAt .. ")" or "")
end

-- world positions of the parts (root at the origin, -z ahead) for strips
local PARTS = { "LowerTorso", "UpperTorso", "Head", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand",
	"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot" }
local function joints(pose)
	local P = { HumanoidRootPart = CFrame.new() }
	local J = {}
	for _, n in ORDER do
		local r = rig[n]
		local parent = P[r[1]]
		local jf = parent * r[3]
		J[n] = jf.Position
		P[r[2]] = jf * (pose[n] or CFrame.identity) * r[4]:Inverse()
	end
	-- ends: head top, hand tips, toes
	local out = {}
	for n, p in J do
		out[n] = { p.X, p.Y, p.Z }
	end
	local function tip(part, off)
		local p = P[part] * off
		return { p.X, p.Y, p.Z }
	end
	out.HeadTop = tip("Head", Vector3.new(0, 1.1, 0))
	out.LeftTip = tip("LeftHand", Vector3.new(0, -0.9, 0))
	out.RightTip = tip("RightHand", Vector3.new(0, -0.9, 0))
	out.LeftToe = tip("LeftFoot", Vector3.new(0, -0.3, -1.0))
	out.RightToe = tip("RightFoot", Vector3.new(0, -0.3, -1.0))
	return out
end

-- ik: per t, each planted ankle vs its target (studs), the knee bend (deg, + = forward), the foot sole over the floor
local function ikCheck(clip)
	local len = length(clip)
	print(" t     errL  errR  kneeL kneeR  soleL soleR  wL   wR    handL(y,z)  handR(y,z)  head y")
	for t = 0, len + 1e-6, len / 30 do
		local ctx = { kind = kind, rage = 0, duck = 0, shake = 0, roof = 0 }
		local anim = clip
		if clip == "Move" or clip == "Run" then
			local sp = (SPEED[kind] or SPEED.Behemoth)[clip == "Run" and 2 or 1]
			ctx.phase, ctx.move, ctx.run = t * sp * BossPose.phaseRate(kind), 1, clip == "Run" and 1 or 0
			anim = "Move"
		end
		local pose = BossPose.get(anim, t, ctx)
		local feet = pose._feet
		BossPose.solve(motors, pose, anim, t)
		local P = { HumanoidRootPart = CFrame.new() }
		local J = {}
		for _, n in ORDER do
			local r = rig[n]
			local jf = P[r[1]] * r[3]
			J[n] = jf
			P[r[2]] = jf * (pose[n] or CFrame.identity) * r[4]:Inverse()
		end
		local rest = BossPose.legRest and BossPose.legRest(motors) or { Left = { ankle = Vector3.zero, back = 0 }, Right = { ankle = Vector3.zero, back = 0 } }
		local out = {}
		for i, n in { "Left", "Right" } do
			local f = feet and feet[i] or { 0, 0, 0 }
			local target = rest[n].ankle + Vector3.new(f[1] or 0, f[2] or 0, (f[3] or 0) + rest[n].back * 0.75 * (feet and feet[5] or 0))
			local err = (J[n .. "Ankle"].Position - target).Magnitude
			local kx = math.deg(select(1, (pose[n .. "Knee"] or CFrame.identity):ToEulerAnglesXYZ()))
			local foot = P[n .. "Foot"]
			local sole = math.huge
			for _, cx in { -0.5, 0.5 } do
				for _, cz in { -1, 0.6 } do
					sole = math.min(sole, (foot * Vector3.new(cx, -0.3, cz)).Y - rig.floor)
				end
			end
			out[i] = { err, kx, sole, feet and feet[i + 2] or 0 }
		end
		local hl, hr = P.LeftHand * Vector3.new(0, -0.6, 0), P.RightHand * Vector3.new(0, -0.6, 0)
		print(string.format("%.2f  %5.2f %5.2f  %5.0f %5.0f  %5.2f %5.2f  %.2f %.2f  %5.2f %5.2f  %5.2f %5.2f  %5.2f", t, out[1][1], out[2][1], out[1][2], out[2][2], out[1][3], out[2][3], out[1][4], out[2][4],
			hl.Y - rig.floor, hl.Z, hr.Y - rig.floor, hr.Z, P.Head.Position.Y - rig.floor))
	end
end

-- bake: the solved Motor6D Transforms at the given times as a Luau table literal ({rx, ry, rz [, x, y, z]} radians/studs) (pasted into a Studio Edit bench: no
-- module upload needed). lune run tools/anim/boss_anim.luau <BossPose> bake <Kind> <Clip> <out.luau> t1,t2,...
local function bake(clip, out, list)
	local rows = {}
	for ts in string.gmatch(list, "[^,]+") do
		local t = tonumber(ts)
		local pose = poseAt(clip, t)
		local parts = {}
		for _, n in ORDER do
			local cf = pose[n] or CFrame.identity
			local x, y, z = cf:ToEulerAnglesXYZ()
			local p = cf.Position
			local function r(v)
				return (string.format("%.3f", v):gsub("^(%-?)0%.", "%1."):gsub("^%-?%.000$", "0"))
			end
			if p.Magnitude > 1e-3 then
				table.insert(parts, string.format("%s={%s,%s,%s,%s,%s,%s}", n, r(x), r(y), r(z), r(p.X), r(p.Y), r(p.Z)))
			elseif math.abs(x) + math.abs(y) + math.abs(z) > 1e-3 then
				table.insert(parts, string.format("%s={%s,%s,%s}", n, r(x), r(y), r(z)))
			end
		end
		table.insert(rows, string.format("{t=%.3f,J={%s}}", t, table.concat(parts, ",")))
	end
	fs.writeFile(out, "{" .. table.concat(rows, ",\n") .. "}")
	print("wrote " .. out)
end

if mode == "bake" then
	bake(process.args[4], process.args[5], process.args[6])
elseif mode == "ik" then
	ikCheck(process.args[4])
elseif mode == "metrics" then
	for i = 4, #process.args do
		print(metrics(process.args[i]))
	end
elseif mode == "dump" then
	local clip, out, fps = process.args[4], process.args[5], tonumber(process.args[6]) or 30
	local len = length(clip)
	local frames = {}
	for i = 0, math.floor(len * fps + 0.5) do
		local t = math.min(i / fps, len)
		table.insert(frames, { t = t, j = joints(poseAt(clip, t)) })
	end
	fs.writeFile(out, serde.encode("json", { kind = kind, clip = clip, floor = rig.floor, frames = frames }))
	print("wrote " .. out .. " (" .. #frames .. " frames)")
end
