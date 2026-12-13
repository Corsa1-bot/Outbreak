-- The Behemoth's animation set as poses on its Motor6Ds (Transform). Shared so the server can hold the same pose
-- (its hit boxes line up with what players see) while every client plays it smoothly.
-- Angles in degrees: x+ swings a limb forward / bends the waist back / tips the head up, z+ = right arm out.
-- Root also takes an offset in studs (HumanoidRootPart frame: y up, z back).
local BossPose = {}

local rad, sin, cos, abs, max = math.rad, math.sin, math.cos, math.abs, math.max

local JOINTS = {
	"Root", "Waist", "Neck", "LeftShoulder", "LeftElbow", "LeftWrist", "RightShoulder", "RightElbow", "RightWrist",
	"LeftHip", "LeftKnee", "LeftAnkle", "RightHip", "RightKnee", "RightAnkle",
	"Gurney", -- (the Orderly's gurney while he holds it for a throw: a Motor6D off his root, keyed in root space)
}
BossPose.Joints = JOINTS

-- Length of each one-shot (seconds). Server timings in Config/Boss match these.
BossPose.Length = { Smash = 1.7, Slam = 2.35, Roar = 2.2, Hit = 0.45, Death = 3.2, Breach = 1.2, Charge = 0.85, Stun = 1.8, Spit = 1.15, Slash = 1.0, Summon = 2.0, Howl = 1.8,
	Throw = 3.6, Lunge = 1.9 }

-- arms/legs as a pair: x same both sides, y/z mirrored
local function pair(p, joint, x, y, z)
	p["Left" .. joint] = { x, -(y or 0), -(z or 0) }
	p["Right" .. joint] = { x, y or 0, z or 0 }
	return p
end

local function add(a, b, k)
	for j, v in b do
		local o = a[j]
		if not o then
			o = { 0, 0, 0, 0, 0, 0 }
			a[j] = o
		end
		for i = 1, 6 do
			o[i] += (v[i] or 0) * (k or 1)
		end
	end
	return a
end

local function ease(t)
	return t < 0.5 and 2 * t * t or 1 - (-2 * t + 2) ^ 2 / 2
end

-- keys = { {time, pose}, ... } in order; returns the blend at t
local function keys(list, t)
	if t <= list[1][1] then
		return add({}, list[1][2])
	end
	for i = 1, #list - 1 do
		local a, b = list[i], list[i + 1]
		if t <= b[1] then
			local k = ease((t - a[1]) / (b[1] - a[1]))
			return add(add({}, a[2], 1 - k), b[2], k)
		end
	end
	return add({}, list[#list][2])
end

-- Standing posture every animation starts from: hunched, head pushed out, knees soft, knuckles low.
local BASE = pair(pair(pair(pair({
	Root = { 0, 0, 0, 0, -0.3, 0 },
	Waist = { -20, 0, 0 },
	Neck = { 22, 0, 0 },
}, "Shoulder", 8, 0, 8), "Elbow", 14, 0, 0), "Hip", 10, 0, 3), "Knee", -14, 0, 0)

local REST = {}

local SMASH = {
	{ 0, REST },
	{ 0.75, pair(pair(pair({ Waist = { 18, 0, 0 }, Neck = { 12, 0, 0 }, Root = { 0, 0, 0, 0, 0.35, 0.3 } }, "Shoulder", 190, 0, -6), "Elbow", 45, 0, 0), "Knee", 4, 0, 0) },
	{ 0.9, pair(pair(pair(pair({ Waist = { -48, 0, 0 }, Neck = { 30, 0, 0 }, Root = { 0, 0, 0, 0, -0.9, -0.6 } }, "Shoulder", 62, 0, 4), "Elbow", -5, 0, 0), "Hip", 28, 0, 0), "Knee", -32, 0, 0) },
	{ 1.2, pair(pair(pair({ Waist = { -42, 0, 0 }, Neck = { 28, 0, 0 }, Root = { 0, 0, 0, 0, -0.8, -0.5 } }, "Shoulder", 68, 0, 6), "Hip", 24, 0, 0), "Knee", -28, 0, 0) },
	{ 1.7, REST },
}

local SLAM = {
	{ 0, REST },
	{ 0.6, pair(pair(pair(pair({ Waist = { -30, 0, 0 }, Neck = { 28, 0, 0 }, Root = { 0, 0, 0, 0, -1.3, 0 } }, "Shoulder", -35, 0, 14), "Hip", 52, 0, 4), "Knee", -85, 0, 0), "Ankle", 30, 0, 0) },
	{ 0.75, pair(pair(pair({ Waist = { 8, 0, 0 }, Neck = { 10, 0, 0 }, Root = { 0, 0, 0, 0, 0.2, 0 } }, "Shoulder", 175, 0, -10), "Hip", -12, 0, 0), "Knee", -6, 0, 0) },
	{ 1.3, pair(pair(pair(pair({ Waist = { 12, 0, 0 }, Neck = { 6, 0, 0 } }, "Shoulder", 205, 0, -14), "Elbow", 35, 0, 0), "Hip", 45, 0, 0), "Knee", -70, 0, 0) },
	{ 1.45, pair(pair(pair(pair({ Waist = { -55, 0, 0 }, Neck = { 34, 0, 0 }, Root = { 0, 0, 0, 0, -1.7, -0.4 } }, "Shoulder", 72, 0, 10), "Elbow", -6, 0, 0), "Hip", 62, 0, 8), "Knee", -100, 0, 0) },
	{ 1.75, pair(pair(pair({ Waist = { -48, 0, 0 }, Neck = { 30, 0, 0 }, Root = { 0, 0, 0, 0, -1.4, -0.3 } }, "Shoulder", 78, 0, 10), "Hip", 52, 0, 8), "Knee", -84, 0, 0) },
	{ 2.35, REST },
}

local ROAR = {
	{ 0, REST },
	{ 0.4, pair(pair({ Waist = { 26, 0, 0 }, Neck = { 38, 0, 0 }, Root = { 0, 0, 0, 0, 0.25, 0.4 } }, "Shoulder", 40, 0, 62), "Elbow", 38, 0, 0) },
	{ 1.8, pair(pair({ Waist = { 30, 0, 0 }, Neck = { 44, 0, 0 }, Root = { 0, 0, 0, 0, 0.3, 0.5 } }, "Shoulder", 46, 0, 70), "Elbow", 30, 0, 0) },
	{ 2.2, REST },
}

local HIT = {
	{ 0, REST },
	{ 0.12, pair({ Waist = { 16, 0, 0 }, Neck = { 18, 0, 0 }, Root = { 0, 0, 0, 0, 0, 0.5 } }, "Shoulder", -14, 0, 18) },
	{ 0.45, REST },
}

local DEATH = {
	{ 0, REST },
	{ 0.5, pair(pair({ Waist = { 24, 0, 0 }, Neck = { 30, 0, 0 }, Root = { 0, 0, 0, 0, 0, 0.8 } }, "Shoulder", 30, 0, 40), "Elbow", 30, 0, 0) },
	{ 1.3, pair(pair(pair({ Waist = { -10, 0, 0 }, Neck = { 10, 0, 0 }, Root = { 0, 0, 0, 0, -3.2, 0.4 } }, "Shoulder", 6, 0, 22), "Hip", 80, 0, 10), "Knee", -110, 0, 0) },
	{ 2.3, pair(pair(pair({ Waist = { -20, 0, 0 }, Neck = { 40, 0, 0 }, Root = { -82, 0, 6, 0, -4.4, -2.4 } }, "Shoulder", 160, 0, 30), "Hip", 30, 0, 10), "Knee", -40, 0, 0) },
	{ 3.2, pair(pair(pair({ Waist = { -14, 0, 0 }, Neck = { 30, 18, 0 }, Root = { -86, 0, 8, 0, -4.6, -2.6 } }, "Shoulder", 150, 0, 34), "Hip", 22, 0, 10), "Knee", -30, 0, 0) },
}

local BREACH = {
	{ 0, REST },
	{ 0.35, pair(pair(pair({ Waist = { -55, 0, 0 }, Neck = { 40, 0, 0 }, Root = { 0, 0, 0, 0, -1.8, 0 } }, "Shoulder", 105, 0, 22), "Hip", 40, 0, 0), "Knee", -60, 0, 0) },
	{ 0.9, pair(pair(pair({ Waist = { -50, 0, 0 }, Neck = { 38, 0, 0 }, Root = { 0, 0, 0, 0, -1.6, 0 } }, "Shoulder", 95, 0, 26), "Hip", 30, 0, 0), "Knee", -50, 0, 0) },
	{ 1.2, REST },
}

-- pawing the ground: low, one arm raking back twice, head down on the target
local CHARGE = {
	{ 0, REST },
	{ 0.22, pair(pair(pair({ Waist = { -40, 10, 0 }, Neck = { 44, -8, 0 }, Root = { 0, 0, 0, 0, -1.2, 0.5 } }, "Shoulder", -20, 0, 20), "Hip", 46, 0, 4), "Knee", -72, 0, 0) },
	{ 0.45, pair(pair(pair({ Waist = { -46, -12, 0 }, Neck = { 48, 10, 0 }, Root = { 0, 0, 0, 0, -1.4, 0.9 } }, "Shoulder", 10, 0, 24), "Hip", 52, 0, 4), "Knee", -80, 0, 0) },
	{ 0.85, pair(pair(pair({ Waist = { -52, 0, 0 }, Neck = { 52, 0, 0 }, Root = { 0, 0, 0, 0, -1.3, 1.1 } }, "Shoulder", -40, 0, 18), "Hip", 50, 0, 4), "Knee", -76, 0, 0) },
}
-- dazed after ramming a wall: thrown back, sagging, head swaying
local STUN = {
	{ 0, REST },
	{ 0.18, pair(pair({ Waist = { 26, 0, 0 }, Neck = { 34, 0, 0 }, Root = { 0, 0, 0, 0, 0, 1.2 } }, "Shoulder", 20, 0, 44), "Elbow", 30, 0, 0) },
	{ 0.6, pair(pair(pair({ Waist = { -34, 8, 6 }, Neck = { 10, 22, 8 }, Root = { 0, 0, 0, 0, -1.1, 0.6 } }, "Shoulder", 34, 0, 6), "Hip", 30, 0, 6), "Knee", -48, 0, 0) },
	{ 1.1, pair(pair(pair({ Waist = { -36, -8, -6 }, Neck = { 6, -24, -8 }, Root = { 0, 0, 0, 0, -1.2, 0.5 } }, "Shoulder", 36, 0, 8), "Hip", 32, 0, 6), "Knee", -50, 0, 0) },
	{ 1.8, REST },
}

-- spit (Bloat, Abomination): rears back with the throat swelling, then thrusts the head forward and down at 0.62 (the glob)
local SPIT = {
	{ 0, REST },
	{ 0.5, pair(pair({ Waist = { 24, 0, 0 }, Neck = { 40, 0, 0 }, Root = { 0, 0, 0, 0, 0.15, 0.45 } }, "Shoulder", -18, 0, 26), "Elbow", 26, 0, 0) },
	{ 0.62, pair(pair({ Waist = { -34, 0, 0 }, Neck = { -6, 0, 0 }, Root = { 0, 0, 0, 0, -0.4, -0.6 } }, "Shoulder", 10, 0, 14), "Elbow", 18, 0, 0) },
	{ 0.85, pair(pair({ Waist = { -28, 0, 0 }, Neck = { 2, 0, 0 }, Root = { 0, 0, 0, 0, -0.3, -0.45 } }, "Shoulder", 8, 0, 12), "Elbow", 18, 0, 0) },
	{ 1.15, REST },
}
-- slash (Abomination): the right scythe comes across from high right to low left, the body twisting into it; hit at 0.45
local SLASH = {
	{ 0, REST },
	{ 0.3, { Waist = { 6, 34, 0 }, Neck = { 10, -20, 0 }, RightShoulder = { 150, 0, 50 }, RightElbow = { 40, 0, 0 }, LeftShoulder = { 30, 0, -20 }, Root = { 0, 0, 0, 0, 0.1, 0.3 } } },
	{ 0.45, { Waist = { -26, -36, 0 }, Neck = { 22, 18, 0 }, RightShoulder = { 70, 0, -30 }, RightElbow = { 6, 0, 0 }, LeftShoulder = { -10, 0, -18 }, Root = { 0, 0, 0, 0, -0.5, -0.7 },
		RightHip = { 30, 0, 0 }, RightKnee = { -40, 0, 0 } } },
	{ 0.7, { Waist = { -24, -30, 0 }, Neck = { 20, 14, 0 }, RightShoulder = { 60, 0, -28 }, RightElbow = { 8, 0, 0 }, Root = { 0, 0, 0, 0, -0.45, -0.6 }, RightHip = { 26, 0, 0 }, RightKnee = { -34, 0, 0 } } },
	{ 1.0, REST },
}

-- summon (Hollow): rears up tall with both scythes raised and the head thrown back (the call), then drives both blades
-- into the ground at 1.15 (the skeletons rise) and stays bowed over them a moment
local SUMMON = {
	{ 0, REST },
	{ 0.75, pair(pair(pair({ Waist = { 34, 0, 0 }, Neck = { 46, 0, 0 }, Root = { 0, 0, 0, 0, 0.45, 0.5 } }, "Shoulder", 168, 0, 36), "Elbow", 22, 0, 0), "Knee", -4, 0, 0) },
	{ 0.95, pair(pair(pair({ Waist = { 38, 0, 0 }, Neck = { 50, 0, 0 }, Root = { 0, 0, 0, 0, 0.55, 0.6 } }, "Shoulder", 178, 0, 30), "Elbow", 16, 0, 0), "Knee", -2, 0, 0) },
	{ 1.15, pair(pair(pair(pair({ Waist = { -58, 0, 0 }, Neck = { 30, 0, 0 }, Root = { 0, 0, 0, 0, -1.6, -0.5 } }, "Shoulder", 92, 0, 18), "Elbow", -4, 0, 0), "Hip", 50, 0, 6), "Knee", -82, 0, 0) },
	{ 1.6, pair(pair(pair(pair({ Waist = { -52, 0, 0 }, Neck = { 26, 0, 0 }, Root = { 0, 0, 0, 0, -1.4, -0.4 } }, "Shoulder", 86, 0, 20), "Elbow", -2, 0, 0), "Hip", 44, 0, 6), "Knee", -72, 0, 0) },
	{ 2.0, REST },
}
-- howl (Hollow's roar): draws in, hunched with the arms pulled in, then bursts up and open at 0.75 (the blast),
-- chest out, head thrown forward-up, arms flung back; holds it while the air shakes
local HOWL = {
	{ 0, REST },
	{ 0.55, pair(pair(pair({ Waist = { -36, 0, 0 }, Neck = { -8, 0, 0 }, Root = { 0, 0, 0, 0, -0.8, -0.2 } }, "Shoulder", 30, 0, -6), "Elbow", 70, 0, 0), "Knee", -30, 0, 0) },
	{ 0.75, pair(pair(pair({ Waist = { 30, 0, 0 }, Neck = { 30, 0, 0 }, Root = { 0, 0, 0, 0, 0.3, 0.7 } }, "Shoulder", -32, 0, 66), "Elbow", 20, 0, 0), "Knee", -4, 0, 0) },
	{ 1.4, pair(pair(pair({ Waist = { 34, 0, 0 }, Neck = { 34, 0, 0 }, Root = { 0, 0, 0, 0, 0.35, 0.8 } }, "Shoulder", -36, 0, 72), "Elbow", 24, 0, 0), "Knee", -2, 0, 0) },
	{ 1.8, REST },
}

-- THE ORDERLY's gurney throw (user 2026-12-13: "the throw is great but his animation of doing it is terrible and is too
-- fast"): a heavy two-handed heave, every key eased. He bends and grips the push-bar of the gurney in front of him (0.45),
-- sinks into a deep squat with his back flat (0.95), drives up out of it and stands the gurney on end against his chest
-- (1.45), presses it up past his face (1.75) and overhead (2.0), holds it there a beat (2.2), coils back with his hips and
-- spine twisted away (2.45), whips it over the top (2.6) and lets go in front of him (2.75 = THROW_RELEASE = Config
-- Orderly.Throw.WindUp), then the follow-through carries his weight onto the front foot. His hands stay ON the push-bar
-- the whole way: the arms are solved onto its handles each frame (armIK below), the keys only place the gurney.
-- GurneyBar = { rx, ry, rz, x, y, z }: the gurney's turn and where its push-bar (GURNEY_BAR = the handles' midpoint in
-- its own space) is, in his ROOT's space (-z ahead, y 0 = root height, floor ~ -5.7); get() turns it into the Gurney joint.
-- Keyed by the bar, the keys ease the HANDS' path and the gurney pivots round them (keyed by its centre it swept
-- through his head between keys).
BossPose.ThrowRelease = 2.75
local GURNEY_BAR = Vector3.new(0, 2.115, 3.841) -- (OrderlyBoss.Gurney attachments GurneyHandleL/R at x -1.75 / +1.75)
local GURNEY_HALF = 1.75
local function legs(p, l, r) -- l / r = { hip, knee, ankle } (the throw steps onto the left foot)
	p.LeftHip, p.LeftKnee, p.LeftAnkle = { l[1], 0, -3 }, { l[2], 0, 0 }, { l[3] or 0, 0, 0 }
	p.RightHip, p.RightKnee, p.RightAnkle = { r[1], 0, 3 }, { r[2], 0, 0 }, { r[3] or 0, 0, 0 }
	return p
end
local THROW = {
	{ 0, { GurneyBar = { 0, 0, 0, 0, -1.285, -2.359 } } }, -- (= the Gurney centre 0, -3.4, -6.2 the server puts it at)
	-- grip: bent at the hips, knees giving, head up at you
	{ 0.45, legs({ Waist = { -50, 0, 0 }, Neck = { 34, 0, 0 }, Root = { 0, 0, 0, 0, -0.8, 0.3 },
		GurneyBar = { 0, 0, 0, 0, -1.285, -2.359 } }, { 42, -62, 18 }, { 42, -62, 18 }) },
	-- squat: hips low and back, back flat, the bar comes off the floor
	{ 0.95, legs({ Waist = { -30, 0, 0 }, Neck = { 28, 0, 0 }, Root = { 0, 0, 0, 0, -2.35, 0.6 },
		GurneyBar = { -6, 0, 0, 0, -0.6, -2.5 } }, { 80, -118, 36 }, { 80, -118, 36 }) },
	-- lift: drives up, the gurney stood on end against his chest
	{ 1.45, legs({ Waist = { 4, 0, 0 }, Neck = { 8, 0, 0 }, Root = { 0, 0, 0, 0, -0.15, 0.1 },
		GurneyBar = { 80, 0, 0, 0, 1.6, -3.8 } }, { 14, -20, 4 }, { 14, -20, 4 }) },
	-- press: up past his face, leaning back under it
	{ 1.75, legs({ Waist = { 10, 0, 0 }, Neck = { -4, 0, 0 }, Root = { 0, 0, 0, 0, -0.1, 0.2 },
		GurneyBar = { 120, 0, 0, 0, 5.6, -3.6 } }, { 10, -12, 2 }, { 10, -12, 2 }) },
	-- top: overhead, the far end over his back
	{ 2.0, legs({ Waist = { 14, 0, 0 }, Neck = { 6, 0, 0 }, Root = { 0, 0, 0, 0, 0, 0.2 },
		GurneyBar = { 150, 0, 0, 0, 8.4, 0.4 } }, { 22, -20, 0 }, { 2, -8, 0 }) },
	-- the beat at the top (it sags him a little)
	{ 2.2, legs({ Waist = { 16, 4, 0 }, Neck = { 4, -2, 0 }, Root = { 0, 0, 0, 0, -0.05, 0.3 },
		GurneyBar = { 155, 4, 0, 0.2, 8.1, 0.7 } }, { 24, -26, 2 }, { 4, -14, 0 }) },
	-- coil: hips and spine wound back to his right, the gurney tipped down behind him
	{ 2.45, legs({ Waist = { 22, 24, 0 }, Neck = { -2, -20, 0 }, Root = { 0, 16, 0, 0, -0.15, 0.6 },
		GurneyBar = { 168, 16, 0, 0.8, 7.8, 1.4 } }, { 30, -30, 4 }, { -4, -22, 0 }) },
	-- whip: over the top, the body unwinding into it
	{ 2.6, legs({ Waist = { -6, -4, 0 }, Neck = { 14, 2, 0 }, Root = { 0, 2, 0, 0, -0.3, -0.2 },
		GurneyBar = { 80, 4, 0, 0.2, 8.2, -3.2 } }, { 40, -56, 10 }, { -10, -18, 0 }) },
	-- release: it leaves his hands out in front of him, nose down
	{ 2.75, pair(pair(legs({ Waist = { -30, -26, 0 }, Neck = { 22, 18, 0 }, Root = { 0, -14, 0, 0, -1.0, -1.0 },
		GurneyBar = { -25, -10, 0, -0.6, 3.0, -7.2 } }, { 48, -55, 10 }, { -14, -48, 22 }), "Shoulder", 88, 0, -12), "Elbow", 8, 0, 0) },
	-- follow-through: his weight carried onto the front foot, arms flung after it
	{ 3.1, pair(pair(legs({ Waist = { -50, -32, 0 }, Neck = { 32, 22, 0 }, Root = { 0, -18, 0, 0, -1.15, -1.4 },
		GurneyBar = { -25, -10, 0, -0.6, 3.0, -7.2 } }, { 52, -62, 12 }, { -18, -60, 26 }), "Shoulder", 72, 0, -14), "Elbow", 14, 0, 0) },
	{ 3.6, REST },
}
-- the arms on the push-bar while the Throw clip runs (solved after the keys, fading out over IK_FADE after the release).
-- Two-bone IK in root space from the rig's own joints: the shoulder from Root + Waist, the elbow bent out to the side
-- (pole), each limb's -Y laid along its bone and its X on the hinge axis, so the elbow folds the way it does in the keys.
local IK_FADE = 0.2
local function limb(jointFrame: CFrame, c1: CFrame, from: Vector3, dir: Vector3, hinge: Vector3): CFrame
	local r = CFrame.fromMatrix(Vector3.zero, hinge, -dir)
	local part = CFrame.new(from) * r * CFrame.new(-c1.Position)
	return (jointFrame:Inverse() * part * c1).Rotation
end
local function armIK(motors, pose, t: number)
	local rootM, waist = motors.Root, motors.Waist
	if not (rootM and waist and pose.Gurney) then
		return
	end
	local w = t <= BossPose.ThrowRelease and 1 or 1 - (t - BossPose.ThrowRelease) / IK_FADE
	if w <= 0 then
		return
	end
	local ut = rootM.C0 * pose.Root * rootM.C1:Inverse() * waist.C0 * pose.Waist * waist.C1:Inverse()
	local gm = motors.Gurney
	local gcf = (gm and gm.Parent) and gm.C0 * pose.Gurney * gm.C1:Inverse() or pose.Gurney
	for _, side in { -1, 1 } do
		local n = side < 0 and "Left" or "Right"
		local sh, el, wr = motors[n .. "Shoulder"], motors[n .. "Elbow"], motors[n .. "Wrist"]
		if sh and el and wr then
			local js = ut * sh.C0
			local ps = js.Position
			local a = (el.C0.Position - sh.C1.Position).Magnitude
			local b = (wr.C0.Position - el.C1.Position).Magnitude
			local bar = gcf * Vector3.new(side * GURNEY_HALF, GURNEY_BAR.Y, GURNEY_BAR.Z)
			local goal = bar + (ps - bar).Unit * 0.7 -- (the wrist: the hand closes round the bar past it)
			local to = goal - ps
			local d = math.clamp(to.Magnitude, math.abs(a - b) + 0.05, a + b - 0.05)
			local along = to.Unit
			local cosA = (a * a + d * d - b * b) / (2 * a * d)
			local pole = Vector3.new(side, -0.3, 0.45)
			local perp = pole - along * pole:Dot(along)
			perp = perp.Magnitude > 1e-3 and perp.Unit or Vector3.new(side, 0, 0)
			local elbow = ps + along * a * cosA + perp * a * math.sqrt(math.max(0, 1 - cosA * cosA))
			local up, fore = (elbow - ps).Unit, (ps + along * d - elbow).Unit
			local hinge = up:Cross(fore)
			hinge = hinge.Magnitude > 1e-3 and hinge.Unit or Vector3.new(side, 0, 0)
			local ts = limb(js, sh.C1, ps, up, hinge)
			local upper = js * ts * sh.C1:Inverse()
			local te = limb(upper * el.C0, el.C1, elbow, fore, hinge)
			pose[n .. "Shoulder"] = pose[n .. "Shoulder"]:Lerp(ts, w)
			pose[n .. "Elbow"] = pose[n .. "Elbow"]:Lerp(te, w)
		end
	end
end
-- ...and straight after it his LUNGE (Orderly.Throw.Lunge: Crouch 0.45, Air 0.6 -> lands at 1.05): a deep crouch with
-- the arms swept back, launch reaching forward, both fists raised over his head at the top, driven into the floor on
-- the landing, then he stays low, winded (the opening) and straightens.
local LUNGE = {
	{ 0, REST },
	{ 0.4, pair(pair(pair(pair(pair({ Waist = { -42, 0, 0 }, Neck = { 34, 0, 0 }, Root = { 0, 0, 0, 0, -1.8, 0 } },
		"Shoulder", -40, 0, 20), "Elbow", 25, 0, 0), "Hip", 62, 0, 4), "Knee", -100, 0, 0), "Ankle", 32, 0, 0) },
	{ 0.55, pair(pair(pair(pair({ Waist = { 12, 0, 0 }, Neck = { 10, 0, 0 }, Root = { 0, 0, 0, 0, 0.4, 0 } },
		"Shoulder", 150, 0, -10), "Elbow", 25, 0, 0), "Hip", -20, 0, 0), "Knee", -8, 0, 0) },
	{ 0.85, pair(pair(pair(pair({ Waist = { 18, 0, 0 }, Neck = { 8, 0, 0 }, Root = { 0, 0, 0, 0, 0.2, 0 } },
		"Shoulder", 200, 0, -14), "Elbow", 40, 0, 0), "Hip", 50, 0, 4), "Knee", -75, 0, 0) },
	{ 1.05, pair(pair(pair(pair({ Waist = { -58, 0, 0 }, Neck = { 34, 0, 0 }, Root = { 0, 0, 0, 0, -1.8, -0.5 } },
		"Shoulder", 75, 0, 10), "Elbow", -6, 0, 0), "Hip", 64, 0, 8), "Knee", -104, 0, 0) },
	{ 1.4, pair(pair(pair(pair({ Waist = { -50, 0, 0 }, Neck = { 30, 0, 0 }, Root = { 0, 0, 0, 0, -1.5, -0.4 } },
		"Shoulder", 70, 0, 12), "Elbow", 4, 0, 0), "Hip", 50, 0, 6), "Knee", -84, 0, 0) },
	{ 1.9, REST },
}

local CLIPS = { Summon = SUMMON, Howl = HOWL, Spit = SPIT, Slash = SLASH, Charge = CHARGE, Stun = STUN, Smash = SMASH, Slam = SLAM, Roar = ROAR, Hit = HIT, Death = DEATH, Breach = BREACH,
	Throw = THROW, Lunge = LUNGE }

-- Idle breathing / walk-run cycle. phase = stride phase (radians), run = 0..1, move = 0..1 (standing -> moving).
local function loco(t: number, phase: number, move: number, run: number, rage: number)
	local p = {}
	-- idle: heavy breathing, arms swaying, head scanning
	local br = sin(t * (1.6 + rage))
	add(p, { Waist = { 3 * br }, Neck = { -2 * br, 12 * sin(t * 0.45), 0 }, Root = { 0, 0, 0, 0, 0.08 * br, 0 } }, 1 - move)
	add(p, pair({}, "Shoulder", 5 * sin(t * 1.1), 0, 3 * sin(t * 0.9)), 1 - move)
	if move > 0 then
		local a = 26 + 12 * run
		local gait = {}
		for side, name in { [1] = "Right", [-1] = "Left" } do
			local ph = phase + (side > 0 and 0 or math.pi)
			gait[name .. "Hip"] = { a * sin(ph), 0, 0 }
			gait[name .. "Knee"] = { -(8 + (34 + 20 * run) * max(0, cos(ph))), 0, 0 }
			gait[name .. "Ankle"] = { 12 * sin(ph - 0.6), 0, 0 }
			-- long arms swing opposite the legs and drag low
			gait[name .. "Shoulder"] = { -(0.75 * a) * sin(ph) - 6 * run, 0, side * 4 }
			gait[name .. "Elbow"] = { 10 + 14 * max(0, -sin(ph)), 0, 0 }
		end
		gait.Root = { 0, 7 * sin(phase), 0, 0, -0.35 * abs(cos(phase)) - 0.15 * run, 0 }
		gait.Waist = { -14 * run + 3 * cos(2 * phase), -9 * sin(phase), 4 * cos(phase) }
		gait.Neck = { 8 * run - 4 * cos(2 * phase), 4 * sin(phase), 0 }
		add(p, gait, move)
	end
	return p
end

-- ctx = { phase, move, run, rage (0/1), duck (0..1), shake (0..1) }
function BossPose.get(anim: string, t: number, ctx): { [string]: CFrame }
	local p = add({}, BASE)
	local clip = CLIPS[anim]
	if clip then
		add(p, keys(clip, t))
	else
		add(p, loco(t, ctx.phase or 0, ctx.move or 0, ctx.run or 0, ctx.rage or 0))
	end
	-- under a low roof (server attr Roof 0..1) raised arms come down to ~45 deg forward (the scythes reach ~4 studs past
	-- the hands) and the back doesn't arch up
	local roof = math.min(1, (ctx.roof or 0) * 1.6) -- a shop ceiling reads ~0.8: that already needs the arms all the way down
	if roof > 0 then
		for _, j in { "LeftShoulder", "RightShoulder" } do
			local v = p[j]
			if v and v[1] > 45 then
				v[1] -= (v[1] - 45) * roof
			end
		end
		local w = p.Waist
		if w and w[1] > 0 then
			w[1] -= w[1] * roof
		end
	end
	local duck = ctx.duck or 0
	if duck > 0 and anim ~= "Death" then
		add(p, pair(pair({ Waist = { -22 }, Neck = { 16 }, Root = { 0, 0, 0, 0, -1.4, 0 } }, "Hip", 24), "Knee", -38), duck)
	end
	local shake = ctx.shake or 0
	if shake > 0 then
		local n = t * 37
		add(p, { Waist = { sin(n) * 2.5, cos(n * 1.3) * 2.5, 0 }, Neck = { cos(n * 0.9) * 4, sin(n * 1.1) * 4, 0 } }, shake)
	end
	local gb = p.GurneyBar
	if gb then
		local c = Vector3.new(gb[4], gb[5], gb[6]) - CFrame.Angles(rad(gb[1]), rad(gb[2]), rad(gb[3])) * GURNEY_BAR
		p.Gurney, p.GurneyBar = { gb[1], gb[2], gb[3], c.X, c.Y, c.Z }, nil
	end
	local out = {}
	for _, j in JOINTS do
		local v = p[j]
		if v then
			out[j] = CFrame.new(v[4] or 0, v[5] or 0, v[6] or 0) * CFrame.Angles(rad(v[1]), rad(v[2] or 0), rad(v[3] or 0))
		else
			out[j] = CFrame.identity
		end
	end
	return out
end

-- Per-frame pose driver for one boss model (server and client both run one). Reads the model's attrs:
-- Anim/AnimAt (server time), Running, Rage, Duck. onStep(side) fires on each footfall (client sounds/shake).
-- turnOf(root, dt) (client: World/ZombieSmooth.bossTurn): an extra turn in root space laid on the Root joint, so the body
-- eases round while the replicated root snaps (the server faces him at you before a smash or slam).
function BossPose.driver(model: Model, onStep: ((number) -> ())?, turnOf: ((BasePart, number) -> CFrame?)?)
	local motors = {}
	for _, m in model:GetDescendants() do
		if m:IsA("Motor6D") then
			motors[m.Name] = m
		end
	end
	-- joints added later (the Orderly's gurney, made for each throw)
	model.DescendantAdded:Connect(function(m)
		if m:IsA("Motor6D") then
			motors[m.Name] = m
		end
	end)
	local root = model:FindFirstChild("HumanoidRootPart")
	local last = root.Position
	local ctx = { phase = 0, move = 0, run = 0, rage = 0, duck = 0, shake = 0 }
	local function blend(cur, goal, dt, rate)
		return cur + (goal - cur) * math.min(1, dt * rate)
	end
	return function(dt: number)
		if not root.Parent then
			return
		end
		local d = ((root.Position - last) * Vector3.new(1, 0, 1)).Magnitude
		last = root.Position
		if root.Anchored then
			d = 0 -- leaping / vaulting: no stride
		end
		local before = ctx.phase
		-- a stride is ~5 studs, so one full left-right cycle every ~10
		ctx.phase += math.min(d, 3) * 0.62
		-- a footfall each half stride. Measured on a posed rig (2026-12-02, foot height over phase, walk and run): the LEFT
		-- foot touches down at ~2k*pi - 0.06*pi, the right at ~(2k+1)*pi - 0.06*pi. (Before: fired at k*pi and named the
		-- wrong foot, so the dust and the camera roll were on the other side.)
		local q = -0.06 * math.pi
		local k0, k1 = math.floor((before - q) / math.pi), math.floor((ctx.phase - q) / math.pi)
		if onStep and k1 ~= k0 then
			onStep(k1 % 2 == 0 and -1 or 1)
		end
		ctx.move = blend(ctx.move, math.clamp(d / math.max(dt, 1e-3) / 3, 0, 1), dt, 6)
		ctx.run = blend(ctx.run, model:GetAttribute("Running") and 1 or 0, dt, 3)
		ctx.rage = model:GetAttribute("Rage") and 1 or 0
		ctx.duck = blend(ctx.duck, model:GetAttribute("Duck") or 0, dt, 4)
		ctx.roof = blend(ctx.roof or 0, model:GetAttribute("Roof") or 0, dt, 4)
		local anim = model:GetAttribute("Anim") or "Move"
		local t = workspace:GetServerTimeNow() - (model:GetAttribute("AnimAt") or 0)
		local lead = anim == "Howl" and (model:GetAttribute("HowlLead") or 0) or 0
		if lead > 0 then
			-- a longer drawn-in breath (Config Howl.Lead): the rear-back (0 -> 0.55) is stretched over 0.55 + lead s
			t = t < 0.55 + lead and 0.55 * t / (0.55 + lead) or t - lead
		end
		ctx.shake = anim == "Roar" and (t > 0.35 and t < 1.9 and 1 or 0) or anim == "Howl" and (t > 0.72 and t < 1.45 and 1 or 0) or 0.25 * ctx.rage
		local hold = anim == "Howl" and (model:GetAttribute("HowlHold") or 0) or 0
		if hold > 0 then
			-- the scream held (THE HOLLOW, user 2026-12-01: 5 s standing screaming): the clip runs to its blast pose, drifts
			-- slowly through the blast keys (0.85 -> 1.3) for `hold` s with the tremble on, then plays out its recovery
			ctx.shake = (t > 0.72 and t < 1.45 + hold) and 1 or 0
			if t > 0.85 and t < 0.85 + hold then
				local f = (t - 0.85) / hold
				t = 0.85 + 0.45 * f * f * (3 - 2 * f)
			elseif t >= 0.85 + hold then
				t = 1.3 + (t - 0.85 - hold)
			end
		end
		local pose = BossPose.get(anim, anim == "Move" and os.clock() or t, ctx)
		local turn = turnOf and turnOf(root, dt)
		if turn and motors.Root then
			-- Part1 = root * C0 * Transform * C1^-1: turning about the root's own axis = C0^-1 * turn * C0 first
			pose.Root = motors.Root.C0:Inverse() * turn * motors.Root.C0 * pose.Root
		end
		if anim == "Throw" and t < BossPose.ThrowRelease + IK_FADE then
			armIK(motors, pose, t)
		end
		for name, cf in pose do
			local m = motors[name]
			if m and m.Parent then
				m.Transform = cf
			end
		end
	end
end

-- The thrown gurney's CFrame t s after it left his hands (server: its hit test; client: draws it). e = { from = CFrame
-- (release), dir = flat unit, speed (studs/s), floor (y), spin (deg/s), half = box half size }. It drops to the floor
-- over the first LOB s, then tumbles end over end down the lane on its corners (the centre rides at the rotated box's
-- half height, so it bounds and never sinks in).
local LOB = 0.25
function BossPose.thrown(e, t: number): CFrame
	local dir = e.dir
	local rot = CFrame.fromAxisAngle(Vector3.yAxis:Cross(dir), rad(e.spin) * t) * e.from.Rotation
	local h = e.half
	local up = abs(rot.RightVector.Y) * h.X + abs(rot.UpVector.Y) * h.Y + abs(rot.LookVector.Y) * h.Z
	local ground = e.floor + up + 0.15
	local y = ground
	if t < LOB then
		local k = t / LOB
		y = e.from.Y + (ground - e.from.Y) * k * k
	end
	local at = Vector3.new(e.from.X, y, e.from.Z) + dir * e.speed * t
	return CFrame.new(at) * rot
end

-- How long a one-shot runs, nil for the looping locomotion.
function BossPose.length(anim: string): number?
	return BossPose.Length[anim]
end

return BossPose
