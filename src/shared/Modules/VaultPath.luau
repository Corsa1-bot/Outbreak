-- How a zombie comes over a window sill / out of a floor hatch (user 2026-12-16: "have their arms actually go on as if
-- they are really vaulting over in 60fps ... make some fall while coming over"). One timeline shared by both sides, like
-- LeapPath: the server moves the anchored root along VaultPath.root, every client draws the root AND the limbs from the
-- same curve each frame (World/Vaults). Hands and feet are IK'd onto real spots (the sill, the floor), so they grip and
-- stand instead of waving.
--
-- Frame: on the floor under the middle of the sill, looking in. f = studs in from the sill's centre line (the wall is
-- 1 thick: -0.5 .. 0.5), y = height. Keys are for a Walker (stands 3 over the floor) at a 3-stud sill; u = how much a key
-- belongs to the sill (1) rather than the floor (0), so other sizes and sills fit.
--   "vault" over a window; "trip" = the foot catches, it falls on its face inside and pushes itself up; "hatch" = up out
--   of a hole in the floor (f measured from where it ends up standing).
local VaultPath = {}

local rad = math.rad
local SILL, STAND, REACH = 3, 3, 3.5

-- root = { t, f, y, u, pitch (deg forward), roll, waist (extra bend), head (deg up) }
-- hands = { t, f, y, u, w } (w: 1 = planted there, 0 = hanging free); feet = { t, f, y, u }; free = { t, shoulder, elbow }
local PATHS = {
	vault = {
		Length = 1.9,
		root = {
			{ 0, -3.5, 3, 0, 4, 0, 0, 0 },
			{ 0.3, -1.5, 2.95, 0, 12, 0, 4, 8 },
			{ 0.48, -1.25, 2.6, 0, 20, 0, 10, 22 },
			{ 0.78, -0.7, 4.1, 1, 48, 5, 8, 42 },
			{ 1.04, 0, 4.5, 1, 66, 8, 6, 50 },
			{ 1.28, 1.15, 4.1, 1, 50, 4, 8, 34 },
			{ 1.5, 2.25, 2.75, 0, 28, 0, 16, 8 },
			{ 1.63, 2.55, 2.4, 0, 26, -2, 20, 4 },
			{ 1.9, 3.5, 3, 0, 4, 0, 0, 0 },
		},
		handL = {
			{ 0.08, -0.4, 3.1, 1, 0 }, { 0.34, -0.3, 3.02, 1, 1 }, { 0.82, -0.3, 3.02, 1, 1 }, { 0.91, 0.1, 3.4, 1, 1 },
			{ 1, 0.4, 3.02, 1, 1 }, { 1.16, 0.4, 3.02, 1, 1 }, { 1.36, 1.2, 3.3, 1, 0 },
		},
		handR = {
			{ 0.14, -0.4, 3.1, 1, 0 }, { 0.42, -0.3, 3.02, 1, 1 }, { 0.94, -0.3, 3.02, 1, 1 }, { 1.03, 0.1, 3.35, 1, 1 },
			{ 1.12, 0.4, 3.02, 1, 1 }, { 1.26, 0.4, 3.02, 1, 1 }, { 1.46, 1.2, 3.3, 1, 0 },
		},
		footR = {
			{ 0, -3.5, 0, 0 }, { 0.14, -2.4, 0.4, 0 }, { 0.28, -1.5, 0, 0 }, { 0.54, -1.5, 0, 0 }, { 0.74, -1.3, 2.3, 1 },
			{ 0.92, -0.2, 3, 1 }, { 1.18, 0.05, 3, 1 }, { 1.34, 0.8, 3.3, 1 }, { 1.52, 1.7, 1, 0 }, { 1.64, 2.1, 0, 0 },
			{ 1.72, 2.3, 0, 0 }, { 1.82, 3, 0.25, 0 }, { 1.9, 3.5, 0, 0 },
		},
		footL = {
			{ 0, -3.5, 0, 0 }, { 0.18, -3.2, 0, 0 }, { 0.32, -2, 0.4, 0 }, { 0.44, -1.4, 0, 0 }, { 0.62, -1.45, 0, 0 },
			{ 0.8, -1.5, 1.7, 1 }, { 0.98, -1.1, 3.1, 1 }, { 1.14, 0.2, 3.5, 1 }, { 1.32, 1.5, 2, 0 }, { 1.46, 2.5, 0, 0 },
			{ 1.74, 2.6, 0, 0 }, { 1.82, 3.1, 0.2, 0 }, { 1.9, 3.5, 0, 0 },
		},
		free = { { 0, 20, 12 }, { 1.2, 40, 20 }, { 1.5, 70, 35 }, { 1.65, 30, 30 }, { 1.9, 20, 12 } },
	},
	trip = {
		Length = 3.2,
		Thud = 1.66,
		root = {
			{ 0, -3.5, 3, 0, 4, 0, 0, 0 },
			{ 0.3, -1.5, 2.95, 0, 12, 0, 4, 8 },
			{ 0.48, -1.25, 2.6, 0, 20, 0, 10, 22 },
			{ 0.78, -0.7, 4.1, 1, 48, -5, 8, 42 },
			{ 1.04, 0.1, 4.45, 1, 68, -10, 4, 46 },
			{ 1.26, 1.3, 3.9, 1, 88, -14, -4, 30 },
			{ 1.48, 2.5, 2, 0, 100, -8, -8, 36 },
			{ 1.66, 3.05, 0.62, 0, 91, 0, -6, 30 },
			{ 1.78, 3.15, 0.8, 0, 87, 2, 0, 12 },
			{ 1.92, 3.2, 0.6, 0, 90, 0, 0, 4 },
			{ 2.2, 3.2, 0.6, 0, 90, 0, 0, 10 },
			{ 2.55, 3, 1.35, 0, 62, 3, 4, 40 },
			{ 2.85, 3.1, 2.1, 0, 40, 2, 12, 26 },
			{ 3.2, 3.5, 3, 0, 4, 0, 0, 0 },
		},
		handL = {
			{ 0.08, -0.4, 3.1, 1, 0 }, { 0.34, -0.3, 3.02, 1, 1 }, { 0.82, -0.3, 3.02, 1, 1 }, { 0.91, 0.1, 3.4, 1, 1 },
			{ 1, 0.4, 3.02, 1, 1 }, { 1.12, 0.4, 3.02, 1, 1 }, { 1.3, 2, 3.4, 1, 0 }, { 1.44, 4.2, 0.6, 0, 0 },
			{ 1.6, 4.4, 0.02, 0, 1 }, { 2.6, 4.4, 0.02, 0, 1 }, { 2.85, 4, 0.6, 0, 0 },
		},
		handR = {
			{ 0.14, -0.4, 3.1, 1, 0 }, { 0.42, -0.3, 3.02, 1, 1 }, { 1.06, -0.1, 3.02, 1, 1 }, { 1.26, 2, 3.2, 1, 0 },
			{ 1.5, 4, 0.6, 0, 0 }, { 1.66, 4.2, 0.02, 0, 1 }, { 2.68, 4.2, 0.02, 0, 1 }, { 2.92, 4, 0.6, 0, 0 },
		},
		footR = {
			{ 0, -3.5, 0, 0 }, { 0.14, -2.4, 0.4, 0 }, { 0.28, -1.5, 0, 0 }, { 0.54, -1.5, 0, 0 }, { 0.74, -1.3, 2.3, 1 },
			{ 0.92, -0.2, 3, 1 }, { 1.26, 0.15, 3.02, 1 }, { 1.46, 0.8, 3, 1 }, { 1.62, 0.95, 1.7, 0 }, { 1.8, 1, 0.3, 0 },
			{ 2.25, 1, 0.2, 0 }, { 2.55, 2, 0.3, 0 }, { 2.7, 2.9, 0, 0 }, { 3.05, 3.1, 0, 0 }, { 3.2, 3.5, 0, 0 },
		},
		footL = {
			{ 0, -3.5, 0, 0 }, { 0.18, -3.2, 0, 0 }, { 0.32, -2, 0.4, 0 }, { 0.44, -1.4, 0, 0 }, { 0.62, -1.45, 0, 0 },
			{ 0.8, -1.5, 1.7, 1 }, { 0.98, -1.1, 3.1, 1 }, { 1.16, -0.1, 3.5, 1 }, { 1.38, 0.7, 3.7, 1 }, { 1.58, 0.95, 2.2, 0 },
			{ 1.74, 1, 0.3, 0 }, { 2.4, 1.1, 0.2, 0 }, { 2.72, 2.1, 0.2, 0 }, { 2.95, 2.6, 0, 0 }, { 3.08, 3.1, 0.25, 0 },
			{ 3.2, 3.5, 0, 0 },
		},
		free = { { 0, 20, 12 }, { 1.1, 60, 20 }, { 1.3, 150, 15 }, { 1.6, 160, 25 }, { 2.7, 60, 25 }, { 3.2, 20, 12 } },
	},
	hatch = {
		Length = 1.6,
		root = {
			{ 0, 0, -2.5, 0, 0, 0, 0, 20 },
			{ 0.28, 0.05, -1.45, 0, 4, 0, 0, 30 },
			{ 0.42, 0.05, -1.6, 0, 6, 0, 4, 30 },
			{ 0.78, 0.3, 0.75, 0, 30, 5, 10, 34 },
			{ 1.02, 0.35, 2, 0, 42, 5, 14, 30 },
			{ 1.3, 0.15, 2.6, 0, 22, 0, 8, 10 },
			{ 1.6, 0, 3, 0, 4, 0, 0, 0 },
		},
		handL = { { 0.06, 1.1, 0.5, 0, 0 }, { 0.22, 1.2, 0.02, 0, 1 }, { 0.84, 1.2, 0.02, 0, 1 }, { 1.06, 1.4, 0.6, 0, 0 } },
		handR = { { 0.12, 1.1, 0.5, 0, 0 }, { 0.3, 1.2, 0.02, 0, 1 }, { 0.96, 1.2, 0.02, 0, 1 }, { 1.18, 1.4, 0.6, 0, 0 } },
		footR = {
			{ 0, 0, -5.5, 0 }, { 0.45, 0, -4.4, 0 }, { 0.74, 0, -1.6, 0 }, { 0.92, 0.6, 0.3, 0 }, { 1.02, 0.9, 0, 0 },
			{ 1.4, 0.9, 0, 0 }, { 1.5, 0.45, 0.2, 0 }, { 1.6, 0, 0, 0 },
		},
		footL = { { 0, 0, -5.5, 0 }, { 0.5, -0.2, -4.4, 0 }, { 0.9, -0.3, -1.7, 0 }, { 1.16, -0.1, 0.4, 0 }, { 1.28, 0, 0, 0 }, { 1.6, 0, 0, 0 } },
		free = { { 0, 165, 20 }, { 0.8, 80, 25 }, { 1.1, 45, 35 }, { 1.6, 20, 12 } },
	},
}

-- smooth through every key, never past one (monotone cubic): a planted hand stays planted, nothing dips through a floor
local function track(keys, t: number): { number }
	local n = #keys
	if t <= keys[1][1] then
		return keys[1]
	elseif t >= keys[n][1] then
		return keys[n]
	end
	local i = 1
	while keys[i + 1][1] < t do
		i += 1
	end
	local a, b = keys[i], keys[i + 1]
	local h = b[1] - a[1]
	local x = (t - a[1]) / h
	local out = { t }
	local function slope(j: number, c: number): number
		if j <= 1 or j >= n then
			return 0
		end
		local p, q, r = keys[j - 1], keys[j], keys[j + 1]
		local s0, s1 = (q[c] - p[c]) / (q[1] - p[1]), (r[c] - q[c]) / (r[1] - q[1])
		return if s0 * s1 <= 0 then 0 else 2 * s0 * s1 / (s0 + s1)
	end
	local x2, x3 = x * x, x * x * x
	for c = 2, #a do
		local m0, m1 = slope(i, c) * h, slope(i + 1, c) * h
		out[c] = (2 * x3 - 3 * x2 + 1) * a[c] + (x3 - 2 * x2 + x) * m0 + (3 * x2 - 2 * x3) * b[c] + (x3 - x2) * m1
	end
	return out
end

-- v = { Kind, Frame, Sill (its height), Stand (root over the floor), From (root position at the start), Reach (studs in it
-- ends), Pace (1 = as keyed), Mirror }
function VaultPath.length(v): number
	return PATHS[v.Kind].Length / v.Pace
end

function VaultPath.thud(v): number?
	local at = PATHS[v.Kind].Thud
	return at and at / v.Pace
end

local function height(v, y: number, u: number): number
	local k = v.Stand / STAND
	return y * k + (v.Sill - SILL * k) * math.clamp(u, 0, 1)
end

-- short of the sill the keys stretch back to where it really started, past it on to where it really ends
local function along(v, f: number): number
	if v.Kind == "hatch" then
		return f
	elseif f > 0 then
		return f * v.Reach / REACH
	elseif f > -1.5 then
		return f
	end
	local from = math.max(1.6, v.Frame:PointToObjectSpace(v.From).Z)
	return -1.5 - (-f - 1.5) / (REACH - 1.5) * (from - 1.5)
end

function VaultPath.root(v, t: number): CFrame
	local r = track(PATHS[v.Kind].root, t * v.Pace)
	-- it starts wherever it stood along the window and lines up with the middle on the way in
	local start = v.Kind == "hatch" and 0 or v.Frame:PointToObjectSpace(v.From).X
	local side = start * (1 - math.clamp(t * v.Pace / 0.42, 0, 1)) ^ 2
	return v.Frame * CFrame.new(side, height(v, r[3], r[4]), -along(v, r[2])) * CFrame.Angles(-rad(r[5]), 0, rad(v.Mirror and -r[6] or r[6]))
end

-- the body's joints as they rest: call once per zombie, before anything poses it. A fresh zombie's joints can reach a
-- client after its model does (arms left hanging on 1 climb in 4, measured 2026-12-16), so late ones are added as they come.
function VaultPath.rig(zombie: Model)
	local joints = {}
	local tied = zombie.Name == "StraitjacketZombie" -- its arms stay strapped: legs and body only
	local function add(m: Instance)
		if m:IsA("Motor6D") and not (tied and (m.Name:find("Shoulder") or m.Name:find("Elbow") or m.Name:find("Wrist"))) then
			joints[m.Name] = { motor = m, c0 = m.C0, c1 = m.C1 }
		end
	end
	zombie.DescendantAdded:Connect(add)
	for _, m in zombie:GetDescendants() do
		add(m)
	end
	return joints
end

local function basis(x: Vector3, down: Vector3): CFrame
	local y = -down
	x = (x - y * x:Dot(y)).Unit
	return CFrame.fromMatrix(Vector3.zero, x, y)
end

-- two bones from `host` to `goal` (the wrist / ankle), bending toward `pole`; turn = which way round the hinge sits
local function limb(out, rig, host: CFrame, names, goal: Vector3, pole: Vector3, turn: number, flat: CFrame, w: number)
	local a, b, c = rig[names[1]], rig[names[2]], rig[names[3]]
	if not (a and b) or not a.motor.Parent or not b.motor.Parent then
		return -- (shot off)
	end
	local from = host * a.c0.Position
	local v1 = b.c0.Position - a.c1.Position
	local v2 = (c and c.c0.Position or b.c1.Position - Vector3.new(0, 1, 0)) - b.c1.Position
	local l1, l2 = v1.Magnitude, v2.Magnitude
	local line = goal - from
	local dist = math.clamp(line.Magnitude, math.abs(l1 - l2) + 0.05, (l1 + l2) * 0.995)
	local dir = line.Magnitude > 0.01 and line.Unit or -host.UpVector
	local bend = pole - dir * pole:Dot(dir)
	bend = bend.Magnitude > 0.01 and bend.Unit or host.LookVector
	local cos = math.clamp((l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist), -1, 1)
	local knee = from + dir * cos * l1 + bend * math.sqrt(1 - cos * cos) * l1
	local tip = from + dir * dist
	local hinge = dir:Cross(bend) * turn
	local upper = basis(hinge, (knee - from).Unit) * basis(Vector3.xAxis, v1.Unit):Inverse()
	upper = upper + (from - upper * a.c1.Position)
	local lower = basis(hinge, (tip - knee).Unit) * basis(Vector3.xAxis, v2.Unit):Inverse()
	lower = lower + (knee - lower * b.c1.Position)
	out[names[1]] = host:Inverse() * upper * a.c1
	out[names[2]] = upper:Inverse() * lower * b.c1
	if c and c.motor.Parent then
		-- planted: the palm / sole lies flat on what it holds
		local level = (lower:Inverse() * flat).Rotation * c.c1.Rotation
		out[names[3]] = c.c0.Rotation:Lerp(level, w) + c.c0.Position
	end
end

local ARMS = { L = { "LeftShoulder", "LeftElbow", "LeftWrist" }, R = { "RightShoulder", "RightElbow", "RightWrist" } }
local LEGS = { L = { "LeftHip", "LeftKnee", "LeftAnkle" }, R = { "RightHip", "RightKnee", "RightAnkle" } }

-- every joint's C0 at t (faded in from / out to its rest pose, so it flows out of the walk and back into it)
function VaultPath.joints(v, rig, t: number, root: CFrame): { [string]: CFrame }
	local path = PATHS[v.Kind]
	local at = t * v.Pace
	local k = v.Stand / STAND
	local body = track(path.root, at)
	local out = {}
	local hips, waist, neck = rig.Root, rig.Waist, rig.Neck
	if not hips or not waist then
		return out
	end
	local lower = root * hips.c0 * hips.c1:Inverse()
	out.Waist = waist.c0 * CFrame.Angles(-rad(body[7]), 0, 0)
	local chest = lower * out.Waist * waist.c1:Inverse()
	if neck then
		out.Neck = neck.c0 * CFrame.Angles(rad(body[8]), 0, 0)
	end
	local free = track(path.free, at)
	for _, side in { "L", "R" } do
		local sign = side == "L" and -1 or 1
		local key = if v.Mirror then (side == "L" and "R" or "L") else side
		-- feet: always somewhere (a walk up to the wall, up on the sill, down inside)
		local f = track(path["foot" .. key], at)
		local spot = v.Frame * Vector3.new(sign * 0.5 * k, height(v, f[3], f[4]) + 0.25 * k, -along(v, f[2]))
		local planted = math.clamp(1 - math.abs(f[3] - (f[4] > 0.5 and SILL or 0)) * 2, 0, 1)
		limb(out, rig, lower, LEGS[side], spot, root.LookVector + v.Frame.LookVector * 0.4 + root.UpVector * 0.2, 1, v.Frame.Rotation, planted)
		-- hands: hanging free, or on the sill / floor
		local h = track(path["hand" .. key], at)
		local arm = rig[ARMS[side][1]]
		if arm then
			local w = math.clamp(h[5], 0, 1)
			local swing = chest * CFrame.new(arm.c0.Position) * CFrame.Angles(rad(free[2]), 0, rad(8 * sign))
			local fore = swing * CFrame.new(0, -0.8 * k, 0) * CFrame.Angles(rad(free[3]), 0, 0)
			local loose = fore * Vector3.new(sign * 0.5 * k, -0.7 * k, 0)
			local grip = v.Frame * Vector3.new(sign * 1.15 * k, height(v, h[3], h[4]) + 0.27 * k, -along(v, h[2]))
			local pole = -chest.LookVector - chest.UpVector * 0.3 + chest.RightVector * sign * 0.5
			limb(out, rig, chest, ARMS[side], loose:Lerp(grip, w), pole, -1, v.Frame.Rotation, w)
		end
	end
	local length = VaultPath.length(v)
	local blend = math.clamp(math.min(t / 0.14, (length - t) / 0.18), 0, 1)
	blend = blend * blend * (3 - 2 * blend)
	for name, c in out do
		out[name] = rig[name].c0:Lerp(c, blend)
	end
	return out
end

return VaultPath
