-- The Behemoth's animation set as poses on its Motor6Ds (Transform). Shared so the server can hold the same pose
-- (its hit boxes line up with what players see) while every client plays it smoothly.
-- Angles in degrees: x+ swings a limb forward / bends the waist back / tips the head up, z+ = right arm out.
-- Root also takes an offset in studs (HumanoidRootPart frame: y up, z back).
local BossPose = {}

local rad, sin, cos, abs, max = math.rad, math.sin, math.cos, math.abs, math.max
local STUDIO = game ~= nil and game:GetService("RunService"):IsStudio() -- (nil under lune: tools/anim benches)

local JOINTS = {
	"Root", "Waist", "Neck", "LeftShoulder", "LeftElbow", "LeftWrist", "RightShoulder", "RightElbow", "RightWrist",
	"LeftHip", "LeftKnee", "LeftAnkle", "RightHip", "RightKnee", "RightAnkle",
	"Gurney", -- (the Orderly's gurney while he holds it for a throw: a Motor6D off his root, keyed in root space)
	"KeyClub", -- (the Warden's club on its RightHand motor: turned so it sits where the Quake keys put it, else at rest)
}
BossPose.Joints = JOINTS

-- Length of each one-shot (seconds). Server timings in Config/Boss match these.
BossPose.Length = { Smash = 1.7, Slam = 2.35, Roar = 2.2, Hit = 0.45, Death = 3.2, Breach = 1.2, Charge = 0.85, Stun = 1.8, Spit = 1.15, Slash = 1.0, Summon = 2.0, Howl = 1.8,
	Throw = 3.6, Lunge = 1.9, Hook = 3.0, Haul = 2.3, Recall = 1.4, Quake = 2.35 }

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

-- keys = { {time, pose, easing?}, ... } in order; returns the blend at t (easing = the curve INTO that key, default ease)
local function keys(list, t)
	if t <= list[1][1] then
		return add({}, list[1][2])
	end
	for i = 1, #list - 1 do
		local a, b = list[i], list[i + 1]
		if t <= b[1] then
			local k = (b[3] or ease)((t - a[1]) / (b[1] - a[1]))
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
-- the upper torso in root space for this pose
local function torso(motors, pose): CFrame?
	local rootM, waist = motors.Root, motors.Waist
	if not (rootM and waist) then
		return nil
	end
	return rootM.C0 * pose.Root * rootM.C1:Inverse() * waist.C0 * pose.Waist * waist.C1:Inverse()
end
-- one arm (side -1 left / 1 right) onto a root-space point: `grip` = where the hand closes (the wrist goal sits `back`
-- studs short of it toward the shoulder), blended in by w; pole = which way the elbow bends out (root space)
-- refine: a second pass lays the wrist on the FOREARM's line to the grip (the fist's centre lands on it; the first pass
-- alone left it ~1 stud off on the Warden's big hands)
local function solveArm(motors, pose, ut: CFrame, side: number, grip: Vector3, w: number, pole: Vector3?, back: number?, refine: boolean?)
	local n = side < 0 and "Left" or "Right"
	local sh, el, wr = motors[n .. "Shoulder"], motors[n .. "Elbow"], motors[n .. "Wrist"]
	if not (sh and el and wr) or w <= 0 then
		return
	end
	local js = ut * sh.C0
	local ps = js.Position
	local a = (el.C0.Position - sh.C1.Position).Magnitude
	local b = (wr.C0.Position - el.C1.Position).Magnitude
	local goal = grip + (ps - grip).Unit * (back or 0.7)
	pole = pole or Vector3.new(side, -0.3, 0.45)
	local to, d, along, elbow
	for pass = 1, refine and 2 or 1 do
		to = goal - ps
		d = math.clamp(to.Magnitude, math.abs(a - b) + 0.05, a + b - 0.05)
		along = to.Unit
		local cosA = (a * a + d * d - b * b) / (2 * a * d)
		local perp = pole - along * pole:Dot(along)
		perp = perp.Magnitude > 1e-3 and perp.Unit or Vector3.new(side, 0, 0)
		elbow = ps + along * a * cosA + perp * a * math.sqrt(math.max(0, 1 - cosA * cosA))
		if pass == 1 and refine then
			goal = grip - (grip - elbow).Unit * (back or 0.7)
		end
	end
	local up, fore = (elbow - ps).Unit, (ps + along * d - elbow).Unit
	local hinge = up:Cross(fore)
	hinge = hinge.Magnitude > 1e-3 and hinge.Unit or Vector3.new(side, 0, 0)
	local ts = limb(js, sh.C1, ps, up, hinge)
	local upper = js * ts * sh.C1:Inverse()
	local te = limb(upper * el.C0, el.C1, elbow, fore, hinge)
	pose[n .. "Shoulder"] = pose[n .. "Shoulder"]:Lerp(ts, w)
	pose[n .. "Elbow"] = pose[n .. "Elbow"]:Lerp(te, w)
end
local function armIK(motors, pose, t: number)
	local ut = torso(motors, pose)
	if not (ut and pose.Gurney) then
		return
	end
	local w = t <= BossPose.ThrowRelease and 1 or 1 - (t - BossPose.ThrowRelease) / IK_FADE
	if w <= 0 then
		return
	end
	local gm = motors.Gurney
	local gcf = (gm and gm.Parent) and gm.C0 * pose.Gurney * gm.C1:Inverse() or pose.Gurney
	for _, side in { -1, 1 } do
		solveArm(motors, pose, ut, side, gcf * Vector3.new(side * GURNEY_HALF, GURNEY_BAR.Y, GURNEY_BAR.Z), w)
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

-- ============================================================== THE WARDEN (round 20; server Zombie/Bosses/Warden)
-- His left hand is keyed by WHERE IT GOES (HandL = the hand's grip point in root space, IKL = how much the arm is solved
-- onto it), so the keys ease the hand's path and the arm follows (the Orderly lesson: keyed joint angles swept the prop
-- through his head). His club is keyed the same way in the Quake: Club = { rx, ry, rz, x, y, z } = where his right fist
-- holds it (x y z, root space) and where its tip points (rx = up from level, ry = turn to his left, rz = roll), ClubW =
-- how much; both arms are solved onto it (right fist on the grip, left hand on the handle by the bow) and the KeyClub
-- motor turns the club to match. Root space: -z ahead, y 0 = root height, his floor ~ -6.93.
--
-- CHAIN HOOK (HOOK_RELEASE = Config Warden.Hook.WindUp): he reaches down to the ring of keys on his left hip (0.45), pulls
-- it free (0.8), raises it over his head (1.15) and whirls it on its chain, sunk low with the weight in his hips, the
-- body swaying with each turn (BossPose.hookRing: the ring's path, shared with the clients); coils back with his hips and
-- spine wound left (2.42), whips the arm down and through (release 2.6, stepping onto the right foot), and holds the
-- chain out down the line (3.0) until the server picks Haul (hooked), Recall (missed) or Stun (snapped).
local HOOK_RELEASE = 2.6
BossPose.HookRelease = HOOK_RELEASE
local WHIRL_AT, WHIRL_OPEN, WHIRL_R = 1.0, 0.45, 4.2 -- the whirl starts, opens out over, chain radius (studs)
local WHIRL_REV = { 0.8, 2.2 } -- turns per second at the start / the release (it winds up)
-- the whirl angle at t (radians, round his hand from his right; -pi/2 = straight ahead): the release lands ahead of him
local function whirlAngle(t: number): number
	local w0, w1 = WHIRL_REV[1] * 2 * math.pi, WHIRL_REV[2] * 2 * math.pi
	if t >= HOOK_RELEASE then
		return -math.pi / 2 + (t - HOOK_RELEASE) * w1
	end
	local s = math.clamp((t - WHIRL_AT) / (HOOK_RELEASE - WHIRL_AT), 0, 1)
	local w = w0 + (w1 - w0) * s
	return -math.pi / 2 - (HOOK_RELEASE - math.max(t, WHIRL_AT)) * (w + w1) / 2 - (WHIRL_AT - math.min(t, WHIRL_AT)) * w0
end
-- 0..1: how far the whirl has opened out (0 = the ring hangs off his fist)
local function whirlOpen(t: number): number
	local u = math.clamp((t - WHIRL_AT) / WHIRL_OPEN, 0, 1)
	return u * u * (3 - 2 * u)
end
-- The ring's centre relative to his left hand's grip point (root space) at t in the Hook clip; nil before he takes it
-- off his hip (0.45). It hangs off his fist, then swings out into a tilted circle over his head (dipping in front).
function BossPose.hookRing(t: number, roof: number?): Vector3?
	if t < 0.45 then
		return nil
	end
	local hang = Vector3.new(0, -2.3, 0)
	local open = whirlOpen(t)
	if open <= 0 then
		return hang
	end
	local a = whirlAngle(t)
	local r = WHIRL_R * (0.4 + 0.6 * open) * (1 - 0.3 * math.min(1, (roof or 0) * 1.6)) -- (smaller under a low ceiling)
	local orbit = Vector3.new(r * math.cos(a), -0.6 + 0.3 * r * math.sin(a), r * math.sin(a))
	return hang:Lerp(orbit, open)
end
BossPose.whirlAngle = whirlAngle

local ROOF_HAND = 5.0 -- under a full Roof the left fist (the whirl) comes down to this height (root space)
local ROOF_CLUB = { 3.0, 125 } -- and the raised club's grip to this height, its pitch to this (laid back over the shoulder)
local function warden(p, keys) -- keys = { HandL = {x,y,z}, IKL = w, Club = {...}, ClubW = w }
	for k, v in keys do
		p[k] = type(v) == "number" and { v } or v
	end
	return p
end
local function stance(p, l, r) -- l / r = { hip, knee, ankle, out }: his legs (out = splayed sideways, deg)
	p.LeftHip, p.LeftKnee, p.LeftAnkle = { l[1], 0, -(l[4] or 4) }, { l[2], 0, 0 }, { l[3] or 0, 0, 0 }
	p.RightHip, p.RightKnee, p.RightAnkle = { r[1], 0, r[4] or 4 }, { r[2], 0, 0 }, { r[3] or 0, 0, 0 }
	return p
end
local HAND_REST = { -5.0, -2.9, -0.92 } -- (his left fist's grip point at BASE: IKL 0 there, so nothing pops)
local HOLD_OUT = stance(warden({ Waist = { -30, -18, 0 }, Neck = { 28, 14, 0 }, Root = { 0, -10, 0, 0, -0.95, -0.9 },
	RightShoulder = { -10, 0, 22 }, RightElbow = { 20, 0, 0 } }, { HandL = { -1.3, 3.6, -5.6 }, IKL = 1 }), { -12, -32, 6, 6 }, { 52, -62, 14, 6 })
local HOOK = {
	{ 0, warden({}, { HandL = HAND_REST, IKL = 0 }) },
	-- grab: bends and turns to his left hip, knees giving, eyes on you
	{ 0.45, stance(warden({ Waist = { -26, 18, -8 }, Neck = { 20, -12, 0 }, Root = { 0, 4, 0, 0, -0.9, 0.2 },
		RightShoulder = { 6, 0, 16 } }, { HandL = { -2.45, -0.15, -1.6 }, IKL = 1 }), { 34, -52, 18, 6 }, { 30, -46, 16, 6 }) },
	-- pull it free and up, rising out of the bend
	{ 0.8, stance(warden({ Waist = { -8, 8, 0 }, Neck = { 14, -4, 0 }, Root = { 0, 2, 0, 0, -0.45, 0.1 },
		RightShoulder = { 12, 0, 22 } }, { HandL = { -3.7, 5.6, -2.6 }, IKL = 1 }), { 16, -26, 8, 8 }, { 16, -26, 8, 8 }) },
	-- overhead: sinks into a wide braced stance under the whirl, the club arm out for balance
	{ 1.15, stance(warden({ Waist = { 6, 0, 4 }, Neck = { 12, 0, 0 }, Root = { 0, 0, 0, 0, -0.55, 0 },
		RightShoulder = { 22, 0, 32 }, RightElbow = { 16, 0, 0 } }, { HandL = { -1.5, 9.4, -0.1 }, IKL = 1 }), { 24, -38, 12, 9 }, { 24, -38, 12, 9 }) },
	-- the last of the whirl: lower still, leaning into it
	{ 2.25, stance(warden({ Waist = { 8, 0, 6 }, Neck = { 10, 0, 0 }, Root = { 0, 0, 0, 0, -0.75, 0.1 },
		RightShoulder = { 24, 0, 34 }, RightElbow = { 18, 0, 0 } }, { HandL = { -1.4, 9.5, 0.1 }, IKL = 1 }), { 28, -44, 14, 10 }, { 28, -44, 14, 10 }) },
	-- coil: hips and spine wound back to his left, the fist back over his shoulder, weight on the back (left) leg
	{ 2.42, stance(warden({ Waist = { 14, 26, 0 }, Neck = { 6, -22, 0 }, Root = { 0, 14, 0, 0, -0.6, 0.35 },
		RightShoulder = { 34, 0, 20 }, RightElbow = { 22, 0, 0 } }, { HandL = { -2.7, 8.4, 2.0 }, IKL = 1 }), { 6, -36, 12, 8 }, { 34, -42, 14, 6 }) },
	-- whip: the arm comes down and through, the body unwinding onto the front (right) foot: the ring leaves his hand
	{ HOOK_RELEASE, stance(warden({ Waist = { -24, -20, 0 }, Neck = { 24, 16, 0 }, Root = { 0, -12, 0, 0, -0.85, -0.8 },
		RightShoulder = { -16, 0, 26 }, RightElbow = { 18, 0, 0 } }, { HandL = { -1.7, 6.2, -4.9 }, IKL = 1 }), { -10, -30, 6, 6 }, { 50, -60, 14, 6 }) },
	-- follow-through: chain held out down the line (held until the server's next clip)
	{ 3.0, HOLD_OUT },
}
-- HAUL (hooked; Config Hook.Catch 0.3 + Yank 0.55): braces back on the taut chain, hauls it in hand over hip, the yank
-- twisting him open, the club already rising; the club at the top (1.05), driven down onto whoever he reeled in (1.35 =
-- HAUL_HIT = Catch + Yank + the swing), held low, then up.
BossPose.HaulHit = 1.35
local HAUL = {
	{ 0, HOLD_OUT },
	{ 0.3, stance(warden({ Waist = { -6, -10, 0 }, Neck = { 22, 10, 0 }, Root = { 0, -6, 0, 0, -0.9, 0.25 },
		RightShoulder = { 40, 0, 26 }, RightElbow = { 30, 0, 0 } }, { HandL = { -1.6, 4.2, -4.7 }, IKL = 1 }), { 12, -44, 10, 6 }, { 42, -62, 14, 6 }) },
	{ 0.85, stance(warden({ Waist = { 14, 26, 0 }, Neck = { -2, -22, 0 }, Root = { 0, 16, 0, 0, -0.7, 0.75 },
		RightShoulder = { 150, 0, 18 }, RightElbow = { 40, 0, 0 } }, { HandL = { -3.6, 0.4, 2.0 }, IKL = 1 }), { -8, -32, 8, 6 }, { 44, -56, 14, 6 }) },
	{ 1.05, stance(warden({ Waist = { 16, 8, 0 }, Neck = { 2, -8, 0 }, Root = { 0, 6, 0, 0, -0.4, 0.5 },
		RightShoulder = { 182, 0, 12 }, RightElbow = { 32, 0, 0 } }, { HandL = { -3.4, 1.2, 1.2 }, IKL = 1 }), { 4, -30, 8, 6 }, { 30, -44, 12, 6 }) },
	{ BossPose.HaulHit, stance(warden({ Waist = { -50, -8, 0 }, Neck = { 30, 4, 0 }, Root = { 0, -6, 0, 0, -1.4, -0.5 },
		RightShoulder = { 76, 0, 6 }, RightElbow = { -4, 0, 0 } }, { HandL = { -3.6, -0.6, 0.8 }, IKL = 1 }), { 32, -72, 18, 6 }, { 58, -92, 22, 6 }) },
	{ 1.7, stance(warden({ Waist = { -44, -6, 0 }, Neck = { 28, 4, 0 }, Root = { 0, -5, 0, 0, -1.2, -0.4 },
		RightShoulder = { 72, 0, 8 }, RightElbow = { 4, 0, 0 } }, { HandL = { -3.6, -0.4, 0.6 }, IKL = 1 }), { 28, -64, 16, 6 }, { 52, -84, 20, 6 }) },
	{ 2.3, warden({}, { HandL = HAND_REST, IKL = 0 }) },
}
-- RECALL (missed): two hauls on the chain, the ring dragged back to his fist (0.7), hooked back on his belt (1.0)
local RECALL = {
	{ 0, HOLD_OUT },
	{ 0.25, stance(warden({ Waist = { -12, 12, 0 }, Neck = { 20, -6, 0 }, Root = { 0, 6, 0, 0, -0.55, 0.3 } },
		{ HandL = { -2.6, 2.4, -1.2 }, IKL = 1 }), { 14, -36, 10, 6 }, { 34, -50, 12, 6 }) },
	{ 0.42, stance(warden({ Waist = { -18, -6, 0 }, Neck = { 22, 4, 0 }, Root = { 0, -4, 0, 0, -0.6, -0.2 } },
		{ HandL = { -1.7, 3.6, -4.2 }, IKL = 1 }), { 10, -34, 8, 6 }, { 40, -56, 14, 6 }) },
	{ 0.7, stance(warden({ Waist = { -8, 16, 0 }, Neck = { 16, -8, 0 }, Root = { 0, 8, 0, 0, -0.45, 0.35 } },
		{ HandL = { -2.9, 1.0, -0.2 }, IKL = 1 }), { 16, -36, 10, 6 }, { 30, -46, 12, 6 }) },
	{ 1.0, stance(warden({ Waist = { -14, 14, -6 }, Neck = { 18, -8, 0 }, Root = { 0, 4, 0, 0, -0.6, 0.15 } },
		{ HandL = { -2.45, -0.15, -1.6 }, IKL = 1 }), { 22, -40, 12, 6 }, { 20, -36, 10, 6 }) },
	{ 1.4, warden({}, { HandL = HAND_REST, IKL = 0 }) },
}
-- KEY QUAKE (QUAKE_SLAM = Config Warden.Quake.WindUp; reworked 2026-12-14, user: "too slow"): ONE explosive beat. He
-- snaps the club across his body and drops into a crouch (0.16, the anticipation dip), drives up out of it with the club
-- swinging overhead while his spine and head lag (0.5), overshoots: laid back past vertical, arched under its weight, on
-- the back foot (0.78), pumps it back up over his head (the glowing bit in view from the front) with the knees
-- loading and the head snapping onto you (0.98, the charge peak),
-- then drives it down accelerating INTO the floor (1.2: the tip in the floor, the cracks start there), compresses past
-- it (1.3), stays down in it, breathing (1.75), and straightens. Raise to impact ~1.0 s (was 1.95 of a 2.4 wind-up).
local QUAKE_SLAM = 1.2
BossPose.QuakeSlam = QUAKE_SLAM
local function easeIn(u)
	return u ^ 2.2
end
local function easeOut(u)
	return 1 - (1 - u) * (1 - u)
end
local CLUB_REST = { -71, 22, -173, 5.18, -2.93, -1.13 } -- (where the club hangs at BASE, measured by the bench: ClubW 0)
local QUAKE = {
	{ 0, warden({}, { Club = CLUB_REST, ClubW = 0, HandL = HAND_REST, IKL = 0 }) },
	{ 0.16, stance(warden({ Waist = { -24, 12, 0 }, Neck = { 26, -8, 0 }, Root = { 0, 8, 0, 0, -1.05, 0.15 } },
		{ Club = { -36, 24, -180, 0.5, -1.0, -3.4 }, ClubW = 1, IKL = 1 }), { 38, -68, 18, 8 }, { 38, -68, 18, 8 }), easeOut },
	{ 0.5, stance(warden({ Waist = { 2, -4, 0 }, Neck = { 16, 4, 0 }, Root = { 0, -2, 0, 0, 0.05, 0.05 } },
		{ Club = { 92, 0, -180, 0.3, 7.4, -1.6 }, ClubW = 1, IKL = 1 }), { 6, -10, 0, 8 }, { 6, -10, 0, 8 }) },
	{ 0.78, stance(warden({ Waist = { 21, 0, 0 }, Neck = { 2, 0, 0 }, Root = { 0, 0, 0, 0, -0.1, 0.45 } },
		{ Club = { 142, 0, -180, 0.2, 9.5, 0.7 }, ClubW = 1, IKL = 1 }), { 22, -22, 6, 9 }, { 2, -8, 2, 9 }), easeOut },
	{ 0.98, stance(warden({ Waist = { 15, 0, 0 }, Neck = { 14, 0, 0 }, Root = { 0, 0, 0, 0, -0.35, 0.3 } },
		{ Club = { 108, 0, -180, 0.3, 9.9, -0.3 }, ClubW = 1, IKL = 1 }), { 24, -32, 8, 9 }, { 12, -28, 8, 9 }) },
	{ QUAKE_SLAM, stance(warden({ Waist = { -56, 0, 0 }, Neck = { 34, 0, 0 }, Root = { 0, 0, 0, 0, -2.1, -0.6 } },
		{ Club = { -64, 0, -180, 0.0, -4.1, -6.0 }, ClubW = 1, IKL = 1 }), { 44, -100, 32, 9 }, { 62, -100, 28, 9 }), easeIn },
	{ 1.3, stance(warden({ Waist = { -62, 0, 0 }, Neck = { 40, 0, 0 }, Root = { 0, 0, 0, 0, -2.42, -0.65 } },
		{ Club = { -62, 0, -180, 0.0, -3.85, -6.0 }, ClubW = 1, IKL = 1 }), { 48, -108, 34, 9 }, { 66, -108, 30, 9 }), easeOut },
	{ 1.75, stance(warden({ Waist = { -50, 0, 0 }, Neck = { 30, 0, 0 }, Root = { 0, 0, 0, 0, -1.95, -0.5 } },
		{ Club = { -63, 0, -180, 0.0, -3.9, -5.9 }, ClubW = 1, IKL = 1 }), { 40, -92, 30, 9 }, { 58, -94, 26, 9 }) },
	{ 2.35, warden({}, { Club = CLUB_REST, ClubW = 0, HandL = HAND_REST, IKL = 0 }) },
}

-- the club's own frame (part space of the KeyClub group: WardenBoss markers KeyGrip / KeyTip, the bit teeth): -Z toward
-- the tip, -Y toward the teeth, origin on the grip
local CLUB_GRIP = Vector3.new(0.127, 0.114, 0.277)
local CLUB_F
do
	local axis = (Vector3.new(-1.23, -2.204, -0.516) - CLUB_GRIP).Unit
	local bit = Vector3.new(-0.956, -1.537, -0.816) - CLUB_GRIP
	local up = -(bit - axis * bit:Dot(axis)).Unit
	CLUB_F = CFrame.fromMatrix(Vector3.zero, up:Cross(-axis), up, -axis)
end
BossPose.ClubGrip, BossPose.ClubFrame = CLUB_GRIP, CLUB_F

local CLIPS = { Summon = SUMMON, Howl = HOWL, Spit = SPIT, Slash = SLASH, Charge = CHARGE, Stun = STUN, Smash = SMASH, Slam = SLAM, Roar = ROAR, Hit = HIT, Death = DEATH, Breach = BREACH,
	Throw = THROW, Lunge = LUNGE, Hook = HOOK, Haul = HAUL, Recall = RECALL, Quake = QUAKE }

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
	-- the Warden's hand / club targets (solved onto by BossPose.solve)
	local extra = {}
	local hl = p.HandL
	if hl then
		local hand = Vector3.new(hl[1], hl[2], hl[3])
		if roof > 0 and hand.Y > ROOF_HAND then
			-- a low ceiling (a 14-stud asylum room reads Roof ~0.8): the ring whirls at head height, not through the roof
			-- (and out to his left + forward, so the circle clears his shoulder and chest)
			local k = math.clamp((hand.Y - ROOF_HAND) / 3, 0, 1) * roof
			hand = Vector3.new(hand.X - 0.8 * k, hand.Y - (hand.Y - ROOF_HAND) * roof, hand.Z - 4.2 * k)
		end
		if anim == "Hook" and t < HOOK_RELEASE + 0.15 then
			-- whirling: the fist circles opposite the ring (the counterweight) and his body sways round with it
			local open = whirlOpen(t) * math.clamp((HOOK_RELEASE + 0.15 - t) / 0.3, 0, 1)
			local a = whirlAngle(t)
			hand += Vector3.new(-0.55 * cos(a), 0, -0.55 * sin(a)) * open
			p.Waist[2] += 5 * sin(a) * open
			p.Waist[3] += 3 * cos(a) * open
			p.Root[5] += 0.12 * sin(2 * a) * open
		end
		extra._handL, extra._ikL = hand, p.IKL and p.IKL[1] or 0
	end
	local cl = p.Club
	if cl then
		local cx, cy, px = cl[1], cl[5], cl[4]
		if roof > 0 then
			-- under a low ceiling the club comes up over his shoulder, laid back flat, instead of straight up
			if cy > ROOF_CLUB[1] then
				cy -= (cy - ROOF_CLUB[1]) * roof
			end
			if cx > ROOF_CLUB[2] then
				local k = math.min(1, (cx - ROOF_CLUB[2]) / 25) * roof
				cx -= (cx - ROOF_CLUB[2]) * roof
				px += 1.6 * k -- (out over his right shoulder, so it still shows from the front)
			end
		end
		extra._club = CFrame.new(px, cy, cl[6]) * CFrame.Angles(rad(cx), rad(cl[2]), rad(cl[3]))
		extra._clubW = math.clamp(p.ClubW and p.ClubW[1] or 0, 0, 1)
	end
	local out = extra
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

-- After get(): solve the arms onto whatever the clip keys them to (the Orderly's gurney bar, the Warden's left fist and
-- club) and turn his club onto its keyed grip. motors = name -> Motor6D (or { C0, C1 } tables in the lune benches).
function BossPose.solve(motors, pose, anim: string, t: number)
	if anim == "Throw" and t < BossPose.ThrowRelease + IK_FADE then
		armIK(motors, pose, t)
	end
	local hand, ikl, club, clubW = pose._handL, pose._ikL or 0, pose._club, pose._clubW or 0
	pose._handL, pose._ikL, pose._club, pose._clubW = nil, nil, nil, nil
	if not (hand or club) then
		return
	end
	local ut = torso(motors, pose)
	if not ut then
		return
	end
	if club and clubW > 0 then
		-- right fist on the grip, left hand on the handle by the bow, elbows out and down
		solveArm(motors, pose, ut, 1, club.Position, clubW, Vector3.new(1, -0.5, 0.25), 0.85, true)
		solveArm(motors, pose, ut, -1, club * Vector3.new(0, 0, 1.2), clubW, Vector3.new(-1, -0.5, 0.25), 0.85, true)
		local km, rs, re, rw = motors.KeyClub, motors.RightShoulder, motors.RightElbow, motors.RightWrist
		if km and rs and re and rw then
			local fist = ut * rs.C0 * pose.RightShoulder * rs.C1:Inverse() * re.C0 * pose.RightElbow * re.C1:Inverse()
				* rw.C0 * pose.RightWrist * rw.C1:Inverse()
			local part = club * CLUB_F:Inverse() * CFrame.new(-CLUB_GRIP)
			pose.KeyClub = CFrame.identity:Lerp(km.C0:Inverse() * fist:Inverse() * part * km.C1, clubW)
		end
	elseif hand and ikl > 0 then
		solveArm(motors, pose, ut, -1, hand, ikl, nil, 0.85, true)
	end
end

-- the Behemoth's stand height (root centre over the floor) the Death clip's Root drop was keyed for
local DEATH_STAND = 5.25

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
	local hum = model:FindFirstChildOfClass("Humanoid")
	-- (only their own models: the Last Stop rigs keep the fall they were keyed with)
	local key = model:GetAttribute("ModelKey")
	local stand = (hum and type(key) == "string" and key:sub(1, 6) ~= "stand:") and hum.HipHeight + root.Size.Y / 2 or DEATH_STAND
	local diedAt: number? = nil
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
		-- dead (server attr DeadAt, or his Humanoid already at 0 before it lands): the fall, whatever Anim says. Nothing
		-- may hold him up: no late ability write, no DevFxFreeze, no turn (user 2026-12-14, the Orderly "stayed up")
		local deadAt = model:GetAttribute("DeadAt")
		if not deadAt and hum and hum.Health <= 0 then
			diedAt = diedAt or workspace:GetServerTimeNow()
			deadAt = diedAt
		end
		if type(deadAt) == "number" then
			local dt0 = workspace:GetServerTimeNow() - deadAt
			local pose = BossPose.get("Death", dt0, ctx)
			-- a taller own model than the Behemoth (the Map 2 models stand 5.7-6.9 over the floor, he 5.25) sinks the extra
			-- through the fall, so the hips land on the floor as his do (not floating ~1.5 up, feet in the air)
			local extra = stand - DEATH_STAND
			if extra > 0 and pose.Root then
				local k = math.clamp((dt0 - 0.5) / 1.8, 0, 1)
				pose.Root = CFrame.new(0, -extra * 0.8 * k * k * (3 - 2 * k), 0) * pose.Root
			end
			for name, cf in pose do
				local m = motors[name]
				if m and m.Parent then
					m.Transform = cf
				end
			end
			return
		end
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
		-- Studio stills: workspace attr DevFxFreeze = s holds a clip at that moment too (as the boss VFX timelines do)
		local freeze = STUDIO and workspace:GetAttribute("DevFxFreeze")
		if type(freeze) == "number" and anim ~= "Move" and t > freeze then
			t = freeze
		end
		local pose = BossPose.get(anim, anim == "Move" and os.clock() or t, ctx)
		local turn = turnOf and turnOf(root, dt)
		if turn and motors.Root then
			-- Part1 = root * C0 * Transform * C1^-1: turning about the root's own axis = C0^-1 * turn * C0 first
			pose.Root = motors.Root.C0:Inverse() * turn * motors.Root.C0 * pose.Root
		end
		BossPose.solve(motors, pose, anim, t)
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

-- The Warden's hurled key ring t s after it left the whirl (server: the hook test; clients: draw it). e = { from (the
-- ring at the release), dir (flat unit), speed (studs/s), floor (y), height (studs over the floor it flies at) }: it
-- dives from the whirl down to chest height over DIVE s, then flies level down the line.
local DIVE = 0.3
function BossPose.hookAt(e, t: number): Vector3
	local y = e.floor + e.height
	if t < DIVE then
		local k = t / DIVE
		y = e.from.Y + (y - e.from.Y) * (1 - (1 - k) * (1 - k))
	end
	local at = e.from + e.dir * e.speed * t
	return Vector3.new(at.X, y, at.Z)
end

-- How long a one-shot runs, nil for the looping locomotion.
function BossPose.length(anim: string): number?
	return BossPose.Length[anim]
end

return BossPose
