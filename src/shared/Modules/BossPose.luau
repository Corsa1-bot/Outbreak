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
	Throw = 3.6, ThrowBaton = 3.6, Lunge = 1.9, Hook = 3.0, Haul = 2.3, Recall = 1.4, Quake = 2.35, Sweep = 1.6,
	-- the Map 3 bosses' own (Ground holds its last key until the server plays Rise)
	ChiefDeploy = 1.6, ChiefSpray = 3.1, ChiefVent = 1.9, ChiefRupture = 2.4, Burrow = 1.0, Erupt = 1.3, Fling = 1.4, Feed = 5.4,
	FeedOut = 1.0, Bloom = 2.6, Command = 1.4, Ground = 1.2, Rise = 0.8, Record = 1.3, Rip = 2.6 }
-- THE SWEEP's live window (s into the clip): the server tests the free arm's real segment every frame inside it
-- (Zombie/Boss sweep: what the arm passes through is hit, nothing else)
BossPose.SweepWindow = { 0.6, 1.04 }
-- Per boss (user 2026-12-14: the Map 1 round 15 / 20 sweeps "customise it to fit them"): the clip, its length, the
-- live window, the foot plant and where it crosses dead ahead, the client's breath / whoosh cue times (seconds from
-- AnimAt). Server (Zombie/Boss sweep) and client (Boss/Sweep) both read this.
local SWEEPS = {
	Default = { clip = "Sweep", len = 1.6, w0 = 0.6, w1 = 1.04, plant = 0.64, cross = 0.8, breath = 0.38, whoosh = 0.56 },
	Bloat = { clip = "SweepSwell", len = 2.0, w0 = 0.84, w1 = 1.34, plant = 0.86, cross = 1.04, breath = 0.2, whoosh = 0.78 },
	Abom = { clip = "SweepHollow", len = 1.3, w0 = 0.4, w1 = 0.76, plant = 0.42, cross = 0.6, breath = 0.02, whoosh = 0.34 },
}
function BossPose.sweepInfo(kind: string?)
	return SWEEPS[kind or ""] or SWEEPS.Default
end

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
		for i = 1, math.max(6, #v) do
			o[i] = (o[i] or 0) + (v[i] or 0) * (k or 1)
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
local REWORK_BASE = { Root = { 0, 0, 0, 0, 0.3, 0 } }

-- ============================================================== THE REWORK (user 2026-12-14: "all bosses movements are
-- wayyy too rigid and identical ... the hook was AMAZING ... the general animations (smash, jump) are so rigid").
-- What the hook / gurney throw have and the old clips lacked (tools/anim/boss_anim.luau metrics): the body turns into the
-- move (twist 44-50 deg vs 0), the sides differ (asym 15-60 vs 0: weight on one foot), the hands follow a keyed path,
-- 8-12 keys. What every old clip had: an eased stop at EVERY key for EVERY joint at once (pose-to-pose dead stops).
-- Reworked clips (spline{}) and the walk get, on top of the keys:
--   * a spline through the keys (monotone cubic per channel): the body flows through a key unless that channel turns
--     round there, so no whole-body stop mid-move; `stop = true` on a key holds it on purpose;
--   * per-joint overlap (LAG): hips lead, spine, shoulders, elbows, wrists follow a few hundredths later (successive
--     breaking of joints), wrists also drag behind the shoulder's swing (follow-through);
--   * planted feet (leg IK): clips key the PELVIS (Root) and where each foot goes (FootL/FootR = x, y, z offset from the
--     rest ankle in root space + pitch, toe up +); hips/knees/ankles are solved so the feet stay on the floor at any crouch
--     depth (Air = { l, r }: 1 = that leg free, its Hip/Knee/Ankle keys used as they are: jumps);
--   * a per-boss STYLE (below): posture, mass (crouch depth x, slower recovery after the hit), overlap, gait, idle, quirks;
--   * secondary motion: breathing, the head held on the target against the body's turn and bob (Neck stabilised).
-- The hook, the throw, the quake (and the clips not reworked yet) run exactly as they did (keys(), no style).

-- Per-boss style. gait (studs / deg): cycle = studs per full stride (both feet); stance = share of it a foot is down
-- (run*); lift = foot clearance; drop = knees-soft pelvis drop while moving; bob = the dip after each footfall; roll = hip
-- drop over the swing leg; shift = pelvis over the stance foot (sideways studs); yaw = pelvis turn with the swinging
-- leg; chest = the chest's counter-turn; lean = extra forward lean moving (run*); arm = arm swing (run*), armFwd = arms
-- carried forward, armOut = out to the side, armLag = how far the arms trail the legs (rad); elbow = bend, elbowSwing =
-- extra on the forward swing; wrist = hand drag; headStab = share of the body's turn/roll the neck takes out; width =
-- feet apart (studs); limp = 0..1 (the right leg: shorter, lower, the body drops on it).
-- mass: crouch/absorb depth x (pelvis only: the feet stay planted); recover > 1: stays down longer after the hit, then
-- rises; lag: overlap x; posture: added to BASE in the reworked clips + the walk; idle: breath rate/depth, weight shift;
-- twitch: 0..1 jerks of the head / a shoulder (deterministic on time: server and clients agree); mirror: the clips
-- lead with the left side; bend: x the clips' forward waist bend, so the fists of the smash / slam meet the floor on
-- this rig (measured in Play: tall straight-legged rigs bend more, long-armed hunched ones less).
local GAIT = {
	cycle = 8, stance = 0.6, runStance = 0.45, lift = 0.6, runLift = 1.0, drop = 0.12, bob = 0.15, runBob = 0.3,
	roll = 5, shift = 0.15, yaw = 8, chest = 10, lean = -4, runLean = -14, arm = 20, runArm = 36, armFwd = 4, armOut = 5,
	armLag = 0.35, elbow = 14, elbowSwing = 16, wrist = 10, headStab = 0.75, width = 0, limp = 0,
}
local function style(s)
	local g = table.clone(GAIT)
	for k, v in s.gait or {} do
		g[k] = v
	end
	s.gait = g
	s.mass, s.recover, s.lag = s.mass or 1, s.recover or 1, s.lag or 1
	s.posture = s.posture or {}
	s.idle = s.idle or { rate = 1.6, depth = 1, shift = 0.08 }
	s.twitch = s.twitch or 0
	s.bend = s.bend or 1
	return s
end
local STYLE = {
	-- the Last Stop bosses (user 2026-12-14: "improve the map 1 bosses' movement individually ... to the quality now on
	-- map 2"): one personality each, like the Map 2 set.
	-- THE BEHEMOTH: the lumbering brute: shoulders rolled forward, knuckles low, the whole chest swinging round each step
	Behemoth = style({ mass = 1.2, recover = 1.2, lag = 1.05,
		posture = pair(pair({ Waist = { -4, 0, 0 }, Neck = { 4, 0, 0 } }, "Shoulder", 6, 0, 6), "Elbow", 10, 0, 0),
		idle = { rate = 1.3, depth = 1.5, shift = 0.1 },
		gait = { cycle = 8.5, stance = 0.62, lift = 0.55, drop = 0.14, bob = 0.22, runBob = 0.34, roll = 6, shift = 0.2, yaw = 10, chest = 13,
			lean = -5, runLean = -16, arm = 22, runArm = 38, armFwd = 6, armOut = 8, armLag = 0.45, elbow = 20, elbowSwing = 18, wrist = 12,
			headStab = 0.7, width = 0.1 } }),
	-- THE BOULDER: crusted stiff: slow wide plodding steps that land hard, the rock-heavy arms hanging out from the body
	-- and barely swinging, the torso hardly twisting (the crust), a deep settle after each footfall
	Boulder = style({ mass = 1.35, recover = 1.35, lag = 1.15,
		posture = pair(pair({ Waist = { -2, 0, 0 }, Neck = { 2, 0, 0 } }, "Shoulder", 4, 0, 10), "Elbow", 16, 0, 0),
		idle = { rate = 1.0, depth = 1.2, shift = 0.06 },
		gait = { cycle = 8, stance = 0.66, runStance = 0.5, lift = 0.45, runLift = 0.75, drop = 0.18, bob = 0.3, runBob = 0.4, roll = 6, shift = 0.24,
			yaw = 4, chest = 4, lean = -3, runLean = -10, arm = 10, runArm = 18, armFwd = 4, armOut = 14, armLag = 0.55, elbow = 18,
			elbowSwing = 8, wrist = 6, headStab = 0.9, width = 0.3 } }),
	-- THE SWELL: a waddle: short steps, the whole weight rolling from side to side over the gut, arms held out round it,
	-- everything jiggling late (lag), the belly heaving with each breath
	Bloat = style({ mass = 1.25, recover = 1.3, lag = 1.35, -- (his own sweep clip: SweepSwell)
		posture = pair(pair({ Waist = { 6, 0, 0 }, Neck = { 2, 0, 0 } }, "Shoulder", 2, 0, 14), "Elbow", 24, 0, 0),
		idle = { rate = 1.3, depth = 1.9, shift = 0.16 },
		gait = { cycle = 6, stance = 0.64, runStance = 0.5, lift = 0.4, runLift = 0.7, drop = 0.1, bob = 0.26, runBob = 0.34, roll = 11, shift = 0.36,
			yaw = 4, chest = 6, lean = 2, runLean = -6, arm = 10, runArm = 16, armFwd = 2, armOut = 18, armLag = 0.7, elbow = 24,
			elbowSwing = 10, wrist = 16, headStab = 0.55, width = 0.35 } }),
	-- THE HOLLOW: a predator: low and pitched forward, long reaching strides, the scythes carried up in front, the head
	-- locked on its prey while the body twists under it, small jerks
	Abom = style({ mass = 0.9, recover = 0.9, lag = 0.8, twitch = 0.35,
		posture = pair(pair({ Waist = { -10, 0, 0 }, Neck = { 10, 0, 0 } }, "Shoulder", 18, 0, 2), "Elbow", 30, 0, 0),
		idle = { rate = 2.0, depth = 0.8, shift = 0.08 },
		gait = { cycle = 10, stance = 0.52, runStance = 0.4, lift = 0.8, runLift = 1.2, drop = 0.12, bob = 0.12, runBob = 0.26, roll = 5, shift = 0.14,
			yaw = 10, chest = 14, lean = -12, runLean = -24, arm = 10, runArm = 18, armFwd = 22, armOut = 4, armLag = 0.3, elbow = 30,
			elbowSwing = 12, wrist = 8, headStab = 0.95, width = -0.05 } }),
	-- THE ORDERLY: a lurching heavy pusher: pitched forward over his hands as if still behind the gurney, the whole body
	-- rolling over each planted foot, arms carried low in front, slow to come up out of a hit
	Orderly = style({ mass = 1.2, recover = 1.3, lag = 1.15, bend = 0.9,
		posture = pair(pair({ Waist = { -5, 0, 0 }, Neck = { 5, 0, 0 } }, "Shoulder", 10, 0, -2), "Elbow", 12, 0, 0),
		idle = { rate = 1.4, depth = 1.4, shift = 0.12 },
		gait = { cycle = 7, stance = 0.6, runStance = 0.44, lift = 0.55, runLift = 0.9, drop = 0.12, bob = 0.15, runBob = 0.3,
			roll = 8, shift = 0.24, yaw = 10, chest = 12, lean = -6, runLean = -16, arm = 14, runArm = 30, armFwd = 16, armOut = 3,
			armLag = 0.5, elbow = 24, elbowSwing = 18, wrist = 14, headStab = 0.85, width = 0.1 } }),
	-- THE HEAD DOCTOR: upright, precise, stalking: long smooth steps, a still chest and head, little arm swing
	HeadDoctor = style({ mass = 0.85, recover = 0.9, lag = 0.65, bend = 1.45,
		posture = pair({ Waist = { 12, 0, 0 }, Neck = { -10, 0, 0 } }, "Elbow", 8, 0, 0),
		idle = { rate = 1.1, depth = 0.6, shift = 0.05 },
		gait = { cycle = 9, stance = 0.62, lift = 0.75, drop = 0.05, bob = 0.08, runBob = 0.2, roll = 3, shift = 0.08, yaw = 6, chest = 5,
			lean = 0, runLean = -10, arm = 8, runArm = 20, armFwd = 0, armOut = 2, armLag = 0.25, elbow = 10, elbowSwing = 8,
			wrist = 6, headStab = 1, width = -0.05 } }),
	-- THE PATIENT: twitchy, broken, asymmetric: a dragged right leg, the left shoulder hiked, the head tipped, jerks
	Patient = style({ mass = 0.95, recover = 1.1, lag = 1.35, twitch = 1, mirror = true, bend = 0.6, sweepLow = 16,
		posture = { Waist = { -14, 0, -6 }, Neck = { 12, 0, 14 }, LeftShoulder = { 14, 0, -10 }, RightShoulder = { -4, 0, 4 },
			LeftElbow = { 30, 0, 0 }, RightElbow = { 6, 0, 0 } },
		idle = { rate = 2.4, depth = 1.2, shift = 0.14 },
		gait = { cycle = 7, stance = 0.6, lift = 0.6, drop = 0.25, bob = 0.2, roll = 9, shift = 0.22, yaw = 12, chest = 14, lean = -8,
			runLean = -20, arm = 16, runArm = 34, armLag = 0.7, elbow = 16, wrist = 18, headStab = 0.4, limp = 0.7 } }),
	-- THE WARDEN: slow armoured authority: wide, measured steps, the chest up, the club arm (right) barely swings
	Warden = style({ mass = 1.3, recover = 1.15, lag = 0.9, bend = 1.15, sweepLeft = true, -- (the club stays in his right)
		posture = { Waist = { 6, 0, 0 }, Neck = { -4, 0, 0 } },
		idle = { rate = 1.2, depth = 1, shift = 0.06 },
		gait = { cycle = 8.5, stance = 0.64, lift = 0.5, drop = 0.15, bob = 0.15, runBob = 0.3, roll = 4, shift = 0.14, yaw = 6, chest = 7,
			lean = -2, runLean = -10, arm = 14, runArm = 24, armLag = 0.4, elbow = 16, wrist = 8, headStab = 0.9, width = 0.25 } }),
}
-- Map 3 (The Lab, Config/BossLab): the Night Guard borrows the Orderly's clips (its brain); the Chief, the Overgrown and
-- the Director have their own ability clips (below CLIPS: ChiefDeploy ... Rip) and share the sweep / smash / roar / death
-- / stun; each moves as itself, judged on its own rig (assets/design/Map3Bosses):
-- THE NIGHT GUARD: on patrol: upright in the heavy riot armour, measured steps, the torch arm held out in front (left),
-- the baton arm hanging loose, the head scanning steady over the bob
-- (holds, tools/anim/prop_bench.luau, review 2026-12-19: the torch's tail went 1.0 into the floor on the Lunge landing
-- and 0.5 on the throw follow-through: the torch forearm stays raised on those beats)
STYLE.NightGuard = style({ holds = { { "Lunge", 0.75, 0.95, 1.25, 1.6, { LeftElbow = { 40, 0, 0 } } },
	{ "ThrowBaton", 2.8, 3.0, 3.4, 3.8, { LeftElbow = { 35, 0, 0 } } } }, mass = 1.15, recover = 1.1, lag = 0.8, bend = 1.1,
	posture = { Waist = { 2, 0, 0 }, Neck = { -2, 0, 0 }, LeftShoulder = { 34, 0, -4 }, LeftElbow = { 38, 0, 0 },
		RightShoulder = { 4, 0, 6 }, RightElbow = { 10, 0, 0 } },
	idle = { rate = 1.3, depth = 0.9, shift = 0.07 },
	gait = { cycle = 8, stance = 0.62, lift = 0.55, drop = 0.1, bob = 0.14, runBob = 0.3, roll = 5, shift = 0.16, yaw = 8, chest = 8,
		lean = -3, runLean = -14, arm = 6, runArm = 22, armFwd = 4, armOut = 4, armLag = 0.4, elbow = 14, elbowSwing = 10, wrist = 6,
		headStab = 0.95, width = 0.15 } })
-- THE CONTAINMENT CHIEF: the inflated suit: a wide, rolling, careful walk, arms held out from the puffed body, the hood
-- (and so the head) turning with the chest, the air pack's weight pulling him upright
-- (sweepLow 18: with the arms held out the sweep tip passed 6.5 over the floor, over a player's head; sweep_bench 3.46)
-- (sweepLeft: the prod hand swept the prod through his own shoulders, review 2026-12-19; the free hand sweeps)
STYLE.ContainmentChief = style({ mass = 1.25, recover = 1.2, lag = 1.1, bend = 0.9, sweepLow = 18, sweepLeft = true,
	posture = pair(pair({ Waist = { 4, 0, 0 }, Neck = { -2, 0, 0 } }, "Shoulder", 4, 0, 16), "Elbow", 18, 0, 0),
	idle = { rate = 1.2, depth = 1.6, shift = 0.14 },
	gait = { cycle = 7.5, stance = 0.64, lift = 0.45, drop = 0.12, bob = 0.2, runBob = 0.3, roll = 9, shift = 0.3, yaw = 5, chest = 5,
		lean = 0, runLean = -8, arm = 8, runArm = 16, armFwd = 4, armOut = 16, armLag = 0.6, elbow = 18, elbowSwing = 8, wrist = 8,
		headStab = 0.55, width = 0.35 } })
-- THE OVERGROWN: a hunched mass too heavy for itself: the head low and forward, the overgrown left club arm hanging
-- low and swinging late, the body dropping onto each step, a twitch through it; it leads (and sweeps) with the club
STYLE.Overgrown = style({ mass = 1.35, recover = 1.3, lag = 1.3, twitch = 0.5, mirror = true, bend = 0.8, sweepLow = -6, -- (12 drove the long club arm into the floor: -6 = tip 3.0)
	posture = { Waist = { -20, 0, -4 }, Neck = { 16, 0, 6 }, LeftShoulder = { 8, 0, -12 }, RightShoulder = { 6, 0, 8 },
		LeftElbow = { 12, 0, 0 }, RightElbow = { 30, 0, 0 } },
	idle = { rate = 1.7, depth = 1.8, shift = 0.16 },
	gait = { cycle = 7, stance = 0.62, lift = 0.5, drop = 0.22, bob = 0.22, runBob = 0.36, roll = 10, shift = 0.28, yaw = 10, chest = 12,
		lean = -10, runLean = -22, arm = 10, runArm = 26, armLag = 0.8, elbow = 18, wrist = 14, headStab = 0.5, limp = 0.35, width = 0.2 } })
-- THE DIRECTOR: cold and exact: tall, chest up, chin up, small precise steps, the cable hand barely moving, the free
-- hand loose at his side; he looks down at you (club in the right: sweeps with the left)
-- (holds, prop_bench, review 2026-12-19: on the Warden's clips the cable's head + prongs went into the floor (Hook bend
-- 2.0, Recall 0.8, Haul hit 1.1, Smash 0.6) and its tail into his jacket / head on the Quake (1.2 / 0.55): the club
-- forearm stays bent up on those beats, the Quake carries the club further out in front and to his right)
STYLE.Director = style({ holds = { { "Hook", 0, 0.25, 0.65, 0.95, { RightElbow = { 70, 0, 0 } } },
	{ "Recall", 0, 0.15, 1.3, 1.6, { RightElbow = { 40, 0, 0 } } }, { "Haul", 1.1, 1.3, 1.75, 2.2, { RightElbow = { 25, 0, 0 } } },
	{ "Smash", 0.55, 0.8, 1.05, 1.5, { RightElbow = { 25, 0, 0 } } },
	{ "Quake", 0, 0.18, 0.4, 0.6, { Club = { 0, 0, 0, 0.3, 0, -2.0 } } }, { "Quake", 0.85, 1.02, 1.2, 1.4, { Club = { 0, 0, 0, 1.0, 0, -0.9 } } } },
	mass = 1.05, recover = 1.0, lag = 0.7, bend = 1.3, sweepLeft = true,
	posture = { Waist = { 10, 0, 0 }, Neck = { -8, 0, 0 }, LeftElbow = { 10, 0, 0 } },
	idle = { rate = 1.0, depth = 0.7, shift = 0.04 },
	gait = { cycle = 9, stance = 0.62, lift = 0.6, drop = 0.06, bob = 0.08, runBob = 0.22, roll = 3, shift = 0.08, yaw = 5, chest = 4,
		lean = 1, runLean = -10, arm = 6, runArm = 18, armLag = 0.3, elbow = 10, wrist = 4, headStab = 1, width = 0.05 } })
STYLE.Default = STYLE.Behemoth
BossPose.Style = STYLE
local function styleOf(kind): any
	return STYLE[kind] or STYLE.Default
end
-- THE SWEEP is keyed with the right arm; a boss whose right hand is full (the Warden's club) or whose set leads left
-- (the Patient) sweeps with the left: the clip plays mirrored
function BossPose.sweepSide(kind): number
	local st = styleOf(kind)
	return (st.sweepLeft or st.mirror) and -1 or 1
end
local function sweepStyle(st)
	if not st._sweep then
		local s = table.clone(st)
		s.mirror = (st.sweepLeft or st.mirror) and true or nil
		st._sweep = s
	end
	return st._sweep
end
-- radians of stride phase per stud walked (the driver advances phase by this x distance)
function BossPose.phaseRate(kind: string?): number
	return 2 * math.pi / styleOf(kind).gait.cycle
end

-- overlap: how far behind the hips each joint runs in a reworked clip (s, x style.lag). Legs 0 (the feet are planted).
local LAG = { Root = 0, Waist = 0.03, Neck = 0.07, LeftShoulder = 0.05, RightShoulder = 0.05, LeftElbow = 0.085, RightElbow = 0.085,
	LeftWrist = 0.12, RightWrist = 0.12 }

-- spline{ hit = s, feet = true, { t, pose, stop? }, ... }: a reworked clip. Per channel and value: a monotone cubic through
-- the keys (Fritsch-Butland tangents; 0 at a turn-round, at the ends and on stop keys). Missing values are 0 (as add()).
local function spline(def)
	local times, chans = {}, {}
	for i, k in ipairs(def) do
		times[i] = k[1]
		for name, v in k[2] do
			chans[name] = math.max(chans[name] or 0, #v)
		end
	end
	local n = #times
	local out = { spline = true, hit = def.hit, feet = def.feet, noMass = def.noMass, times = times, ch = {}, n = n }
	for name, width in chans do
		local c = {}
		for i = 1, width do
			local v, m = {}, {}
			for k = 1, n do
				local val = def[k][2][name]
				v[k] = val and val[i] or 0
			end
			for k = 1, n do
				if k == 1 or k == n or def[k][3] then
					m[k] = 0
				else
					local h0, h1 = times[k] - times[k - 1], times[k + 1] - times[k]
					local d0, d1 = (v[k] - v[k - 1]) / h0, (v[k + 1] - v[k]) / h1
					m[k] = (d0 * d1 <= 0) and 0 or 3 * (h0 + h1) / ((2 * h1 + h0) / d0 + (h1 + 2 * h0) / d1)
				end
			end
			c[i] = { v, m }
		end
		out.ch[name] = c
	end
	return out
end
-- value + slope (per s) of one channel value at t
local function seval(clip, c, t): (number, number)
	local times, v, m = clip.times, c[1], c[2]
	if t <= times[1] then
		return v[1], 0
	elseif t >= times[clip.n] then
		return v[clip.n], 0
	end
	local k = 1
	while times[k + 1] < t do
		k += 1
	end
	local h = times[k + 1] - times[k]
	local s = (t - times[k]) / h
	local s2, s3 = s * s, s * s * s
	local val = (2 * s3 - 3 * s2 + 1) * v[k] + (s3 - 2 * s2 + s) * h * m[k] + (-2 * s3 + 3 * s2) * v[k + 1] + (s3 - s2) * h * m[k + 1]
	local d = ((6 * s2 - 6 * s) * v[k] + (3 * s2 - 4 * s + 1) * h * m[k] + (-6 * s2 + 6 * s) * v[k + 1] + (3 * s2 - 2 * s) * h * m[k + 1]) / h
	return val, d
end
local SWAP = { FootL = "FootR", FootR = "FootL" }
local function mirrorName(name: string): string
	if SWAP[name] then
		return SWAP[name]
	elseif name:sub(1, 4) == "Left" then
		return "Right" .. name:sub(5)
	elseif name:sub(1, 5) == "Right" then
		return "Left" .. name:sub(6)
	end
	return name
end
-- a reworked clip's pose at t for this boss (offsets on BASE + posture)
local function splinePose(clip, t: number, st)
	-- recovery: after the hit a heavier boss stays down longer, then comes up (the clip still ends on time)
	local hit, len = clip.hit, clip.times[clip.n]
	if hit and st.recover ~= 1 and t > hit and t < len then
		local u = (t - hit) / (len - hit)
		t = hit + (len - hit) * u ^ st.recover
	end
	local p = {}
	for name, c in clip.ch do
		local tj = t - (LAG[name] or 0) * st.lag
		local vals = {}
		for i, ci in c do
			vals[i] = (seval(clip, ci, tj))
		end
		if st.mirror then
			if name == "Air" then
				vals[1], vals[2] = vals[2] or 0, vals[1]
			elseif name == "FootL" or name == "FootR" then
				vals[1] = -(vals[1] or 0)
			else
				vals[2], vals[3], vals[4] = vals[2] and -vals[2], vals[3] and -vals[3], vals[4] and -vals[4]
			end
			name = mirrorName(name)
		end
		p[name] = vals
	end
	-- mass: the pelvis sinks deeper / lunges further (the feet stay planted: leg IK)
	local w = p.Waist
	if w and st.bend ~= 1 and not clip.noMass and (w[1] or 0) < 0 then
		w[1] *= st.bend
	end
	local r = p.Root
	if r and st.mass ~= 1 and not clip.noMass then
		r[5] = (r[5] or 0) * st.mass
		r[6] = (r[6] or 0) * (1 + (st.mass - 1) * 0.5)
	end
	-- follow-through: the hands trail the shoulders' swing (a fast swing forward cocks the wrist back, then it snaps)
	for _, side in { "Left", "Right" } do
		local c = clip.ch[(st.mirror and (side == "Left" and "Right" or "Left") or side) .. "Shoulder"]
		if c then
			local _, d = seval(clip, c[1], t - LAG.LeftShoulder * st.lag - 0.04)
			local w = p[side .. "Wrist"] or {}
			w[1] = (w[1] or 0) + math.clamp(-d * 0.035 * st.lag, -35, 35)
			p[side .. "Wrist"] = w
		end
	end
	return p
end

-- THE SMASH (Smash.WindUp 0.85 = the hit; Length 1.7): a gather back onto the right foot, both arms swept up by the
-- side and over, the body coiling right and arching under them (the tell, 0.42-0.69, a last hitch at the top), then he
-- steps in on the left foot and drives both fists down through the hips: hips land first (0.77), the shoulders (lag)
-- and the fists meet the floor on the server's hit (0.85, measured in Play on each Map 2 rig: 0.83-0.87); he sinks into it (0.92), holds low on the front foot, and draws the foot back as he comes up.
local SMASH = spline({ hit = 0.85, feet = true,
	{ 0, REST },
	-- gather: weight back, a small dip, arms drawn back and down, eyes on you
	{ 0.14, pair(pair({ Root = { 0, 6, 0, 0, -0.3, 0.12 }, Waist = { -6, 6, 0 }, Neck = { 4, 0, 0 } }, "Shoulder", -18, 0, 6), "Elbow", 18, 0, 0) },
	-- rise: arms up by the side, coiling right, the front heel lifting
	{ 0.42, { Root = { 0, 9, -2, 0.15, 0.12, 0.3 }, Waist = { 14, 8, 0 }, Neck = { -6, 0, 0 },
		RightShoulder = { 132, 0, 26 }, LeftShoulder = { 120, 0, -30 }, RightElbow = { 30, 0, 0 }, LeftElbow = { 26, 0, 0 },
		FootL = { 0, 0.15, -0.1, -14 } } },
	-- top: fists behind his head, arched back, the front foot off the floor
	{ 0.62, { Root = { 0, 11, -3, 0.2, 0.32, 0.45 }, Waist = { 20, 9, 2 }, Neck = { -12, 0, 0 },
		RightShoulder = { 196, 0, 2 }, LeftShoulder = { 190, 0, -4 }, RightElbow = { 40, 0, 0 }, LeftElbow = { 36, 0, 0 },
		RightWrist = { -20, 0, 0 }, LeftWrist = { -20, 0, 0 }, FootL = { 0, 0.6, -0.7, 12 } } },
	-- the hitch: a last stretch up, the foot reaching for the step
	{ 0.69, { Root = { 0, 12, -3, 0.2, 0.4, 0.5 }, Waist = { 23, 10, 2 }, Neck = { -14, 0, 0 },
		RightShoulder = { 203, 0, 0 }, LeftShoulder = { 197, 0, -2 }, RightElbow = { 46, 0, 0 }, LeftElbow = { 42, 0, 0 },
		RightWrist = { -26, 0, 0 }, LeftWrist = { -26, 0, 0 }, FootL = { 0, 0.4, -1.1, 12 } } },
	-- IMPACT (hips): stepped in on the left foot, unwound past square, the back heel up
	{ 0.77, { Root = { 0, -2, 0, 0, -0.6, -0.75 }, Waist = { -45, -3, 0 }, Neck = { 34, 0, 0 },
		RightShoulder = { 70, 0, 4 }, LeftShoulder = { 74, 0, -4 }, RightElbow = { -4, 0, 0 }, LeftElbow = { -4, 0, 0 },
		RightWrist = { 18, 0, 0 }, LeftWrist = { 18, 0, 0 }, FootL = { 0, 0, -1.3, 0 }, FootR = { 0, 0.2, 0.3, -18 } } },
	-- absorb: sinks into it past the hit
	{ 0.92, { Root = { 0, -3, 0, 0, -0.8, -0.85 }, Waist = { -50, -4, 0 }, Neck = { 36, 0, 0 },
		RightShoulder = { 71, 0, 6 }, LeftShoulder = { 77, 0, -6 }, RightElbow = { 6, 0, 0 }, LeftElbow = { 4, 0, 0 },
		RightWrist = { 26, 0, 0 }, LeftWrist = { 24, 0, 0 }, FootL = { 0, 0, -1.3, 0 }, FootR = { 0, 0.25, 0.3, -22 } } },
	-- held low on the front foot, a small rebound
	{ 1.12, { Root = { 0, -2, 0, 0, -0.68, -0.7 }, Waist = { -44, -3, 0 }, Neck = { 30, 0, 0 },
		RightShoulder = { 66, 0, 8 }, LeftShoulder = { 69, 0, -8 }, RightElbow = { 12, 0, 0 }, LeftElbow = { 10, 0, 0 },
		RightWrist = { 12, 0, 0 }, LeftWrist = { 10, 0, 0 }, FootL = { 0, 0, -1.3, 0 }, FootR = { 0, 0.15, 0.3, -12 } } },
	-- coming up, the front foot drawn back
	{ 1.42, { Root = { 0, -2, 0, 0, -0.5, -0.3 }, Waist = { -28, -4, 0 }, Neck = { 20, 0, 0 },
		RightShoulder = { 30, 0, 8 }, LeftShoulder = { 26, 0, -6 }, RightElbow = { 22, 0, 0 }, LeftElbow = { 20, 0, 0 },
		FootL = { 0, 0.35, -0.8, 6 } } },
	{ 1.7, REST },
})

-- THE SLAM (the jump; Slam.Crouch 0.6 = take-off, the root rides the server's arc for Air 0.85, lands 1.45 = the hit;
-- Length 2.35): up before down, a deep load with the arms swung back (deepest 0.56), the push-off throws the arms up and
-- the legs straight (feet off at 0.62), tucked at the top with both fists cocked behind his head, the legs reach for the
-- floor, the landing absorbs deep on staggered feet with the fists driven down after the body, winded, then up.
local SLAM = spline({ hit = 1.45, feet = true,
	{ 0, REST },
	{ 0.12, pair({ Root = { 0, 0, 0, 0, 0.1, 0 }, Waist = { 6, 0, 0 }, Neck = { -4, 0, 0 } }, "Shoulder", 22, 0, 10) },
	-- load: deep, arms swung back, head up at you
	{ 0.42, pair(pair(pair({ Root = { 0, -4, 0, 0, -1.15, 0.3 }, Waist = { -32, 4, 0 }, Neck = { 30, 0, 0 },
		FootL = { -0.15, 0, -0.1, 0 }, FootR = { 0.15, 0, 0.1, 0 } }, "Shoulder", -46, 0, 18), "Elbow", 22, 0, 0), "Wrist", -18, 0, 0) },
	{ 0.56, pair(pair(pair({ Root = { 0, -5, 0, 0, -1.38, 0.4 }, Waist = { -38, 5, 0 }, Neck = { 34, 0, 0 },
		FootL = { -0.15, 0, -0.1, 0 }, FootR = { 0.15, 0, 0.1, 0 } }, "Shoulder", -60, 0, 20), "Elbow", 26, 0, 0), "Wrist", -28, 0, 0) },
	-- push-off: the legs straighten off the floor, arms thrown up
	{ 0.66, pair(pair(pair(pair(pair({ Root = { 0, 0, 0, 0, 0.1, -0.15 }, Waist = { -6, 0, 0 }, Neck = { 18, 0, 0 },
		Air = { 1, 1 } }, "Shoulder", 150, 0, -6), "Elbow", 30, 0, 0), "Hip", -12, 0, 0), "Knee", 8, 0, 0), "Ankle", -30, 0, 0) },
	-- rising, the tuck coming in
	{ 0.84, pair(pair(pair(pair(pair({ Root = { 0, 2, 0, 0, 0.2, 0 }, Waist = { 10, 0, 0 }, Neck = { 6, 0, 0 },
		Air = { 1, 1 } }, "Shoulder", 186, 0, -10), "Elbow", 42, 0, 0), "Hip", 34, 0, 0), "Knee", -60, 0, 0), "Ankle", 8, 0, 0) },
	-- apex: tucked, fists cocked behind his head
	{ 1.02, pair(pair(pair(pair(pair(pair({ Root = { 0, 3, 0, 0, 0.15, 0 }, Waist = { 16, 0, 0 }, Neck = { -2, 0, 0 },
		Air = { 1, 1 } }, "Shoulder", 204, 0, -12), "Elbow", 58, 0, 0), "Wrist", -24, 0, 0), "Hip", 52, 0, 2), "Knee", -88, 0, 0), "Ankle", 16, 0, 0) },
	-- reaching for the floor, the fists already coming down (they land just after the feet: the arms trail)
	{ 1.27, pair(pair(pair(pair(pair({ Root = { 0, 0, 0, 0, 0.05, 0 }, Waist = { -10, 0, 0 }, Neck = { 18, 0, 0 },
		Air = { 1, 1 } }, "Shoulder", 140, 0, -8), "Elbow", 30, 0, 0), "Hip", 22, 0, 0), "Knee", -26, 0, 0), "Ankle", -6, 0, 0) },
	{ 1.4, pair(pair({ Root = { 0, -2, 0, 0, -0.5, -0.15 }, Waist = { -30, 0, 0 }, Neck = { 26, 0, 0 },
		Air = { 0.5, 0.5 }, FootL = { -0.25, 0, -0.35, 0 }, FootR = { 0.25, 0, 0.2, 0 } }, "Shoulder", 88, 0, -2), "Elbow", 4, 0, 0) },
	-- LAND: deep on staggered feet, the fists driven down after the body
	{ 1.45, { Root = { 0, -6, 0, 0, -1.15, -0.5 }, Waist = { -52, 4, 0 }, Neck = { 36, 0, 0 },
		RightShoulder = { 90, 0, 10 }, LeftShoulder = { 84, 0, -8 }, RightElbow = { -6, 0, 0 }, LeftElbow = { -4, 0, 0 },
		RightWrist = { 20, 0, 0 }, LeftWrist = { 20, 0, 0 }, FootL = { -0.25, 0, -0.35, 0 }, FootR = { 0.25, 0, 0.2, 0 } } },
	-- absorb past it
	{ 1.58, { Root = { 0, -8, 0, 0, -1.4, -0.6 }, Waist = { -57, 5, 0 }, Neck = { 38, 0, 0 },
		RightShoulder = { 88, 0, 12 }, LeftShoulder = { 80, 0, -10 }, RightElbow = { 4, 0, 0 }, LeftElbow = { 6, 0, 0 },
		RightWrist = { 30, 0, 0 }, LeftWrist = { 28, 0, 0 }, FootL = { -0.25, 0, -0.35, 0 }, FootR = { 0.25, 0, 0.2, 0 } } },
	-- winded, low (he is open here)
	{ 1.85, { Root = { 0, -5, 0, 0, -1.15, -0.5 }, Waist = { -50, 3, 0 }, Neck = { 32, 0, 0 },
		RightShoulder = { 81, 0, 12 }, LeftShoulder = { 72, 0, -10 }, RightElbow = { 12, 0, 0 }, LeftElbow = { 14, 0, 0 },
		RightWrist = { 10, 0, 0 }, LeftWrist = { 12, 0, 0 }, FootL = { -0.25, 0, -0.35, 0 }, FootR = { 0.25, 0, 0.2, 0 } } },
	-- up, the feet shuffled back under him
	{ 2.12, { Root = { 0, -2, 0, 0, -0.5, -0.25 }, Waist = { -28, 3, 0 }, Neck = { 22, 0, 0 },
		RightShoulder = { 30, 0, 8 }, LeftShoulder = { 26, 0, -6 }, RightElbow = { 20, 0, 0 }, LeftElbow = { 20, 0, 0 },
		FootL = { -0.1, 0.3, -0.15, 4 }, FootR = { 0.1, 0, 0.05, 0 } } },
	{ 2.35, REST },
})

-- THE SWEEP (user 2026-12-14: no slam, no jump on the round 10-20 bosses: "an arm sweep across with the free arm to hit
-- the player, with a leg movement as it happens"; Length 1.6, live window SweepWindow). Keyed for the RIGHT arm (mirrored
-- for a left sweeper, BossPose.sweepSide). Shoulder keys: Rz lays the arm out to the side (90 = level, less = angled
-- down), then Ry carries it round the torso (0 = out to his right, 90 = straight ahead, 150 = across to his left); the
-- body's own turn (Root + Waist yaw) adds to that. Beats: weight back onto the right foot, chest wound right, the arm
-- drawn out and back with the elbow cocked and the other hand reaching at you (the tell, 0.2-0.55, a hitch at the top);
-- the LEFT foot steps out forward-left and plants (0.64) as the hips fire, the arm whips across low and level through the
-- front (dead ahead at 0.8, elbow nearly straight), the right heel pivots up off the floor as the body unwinds past
-- square, the arm carries through to his left and overshoots, he settles on the front foot, then draws it back.
local SWEEP = spline({ hit = 0.8, feet = true,
	{ 0, REST },
	-- gather: a small dip back onto the right foot, the chest starting to wind, the front heel light
	{ 0.2, { Root = { 0, -10, 3, 0.25, -0.22, 0.12 }, Waist = { -4, -12, 2 }, Neck = { 4, 0, 0 },
		RightShoulder = { -10, -18, 46 }, RightElbow = { 38, 0, 0 }, RightWrist = { -8, 0, 0 },
		LeftShoulder = { 30, 0, -12 }, LeftElbow = { 36, 0, 0 }, FootL = { 0, 0.1, 0, -10 } } },
	-- wound: chest turned right, the arm out wide and back, elbow cocked, the other hand out at you; the front foot lifts
	{ 0.48, { Root = { 2, -18, 5, 0.32, -0.32, 0.2 }, Waist = { -8, -22, 3 }, Neck = { 8, 0, 0 },
		RightShoulder = { -4, -30, 44 }, RightElbow = { 52, 0, 0 }, RightWrist = { -18, 0, 0 },
		LeftShoulder = { 46, 0, -16 }, LeftElbow = { 26, 0, 0 }, LeftWrist = { 8, 0, 0 }, FootL = { 0.1, 0.45, -0.45, 8 } } },
	-- the hitch at the top: a last stretch back, the foot reaching forward-left
	{ 0.56, { Root = { 2, -20, 5, 0.3, -0.3, 0.16 }, Waist = { -9, -24, 3 }, Neck = { 8, 0, 0 },
		RightShoulder = { -4, -34, 44 }, RightElbow = { 56, 0, 0 }, RightWrist = { -22, 0, 0 },
		LeftShoulder = { 48, 0, -18 }, LeftElbow = { 22, 0, 0 }, LeftWrist = { 8, 0, 0 }, FootL = { -0.15, 0.4, -1.0, 6 } } },
	-- PLANT: the front foot down forward-left, the hips fire first (the arm still back: lag + the keys)
	{ 0.64, { Root = { -2, -8, 0, -0.05, -0.42, -0.25 }, Waist = { -18, -18, 1 }, Neck = { 12, 0, 0 },
		RightShoulder = { 0, 6, 46 }, RightElbow = { 44, 0, 0 }, RightWrist = { -24, 0, 0 },
		LeftShoulder = { 26, 0, -20 }, LeftElbow = { 20, 0, 0 }, FootL = { -0.4, 0, -1.5, 0 } } },
	-- whipping round, still low (bent forward, an arm pointing back rides UP: it comes round angled down)
	{ 0.72, { Root = { -3, 0, -1.5, -0.14, -0.52, -0.38 }, Waist = { -20, -4, -0.5 }, Neck = { 14, 0, 0 },
		RightShoulder = { 0, 36, 54 }, RightElbow = { 30, 0, 0 }, RightWrist = { -8, 0, 0 },
		LeftShoulder = { 4, 0, -22 }, LeftElbow = { 19, 0, 0 }, FootL = { -0.4, 0, -1.5, 0 } } },
	-- dead ahead (the server's hits come from the arm itself; this is where it crosses the front): low, level, near straight
	{ 0.8, { Root = { -4, 8, -3, -0.22, -0.6, -0.5 }, Waist = { -22, 10, -2 }, Neck = { 16, 0, 0 },
		RightShoulder = { 0, 70, 62 }, RightElbow = { 16, 0, 0 }, RightWrist = { 10, 0, 0 },
		LeftShoulder = { -18, 0, -24 }, LeftElbow = { 18, 0, 0 }, FootL = { -0.4, 0, -1.5, 0 }, FootR = { 0, 0.12, 0.15, -10 } } },
	-- carried through to his left, the body unwound past square, the back heel pivoted up
	{ 0.93, { Root = { -4, 18, -5, -0.28, -0.66, -0.55 }, Waist = { -26, 22, -3 }, Neck = { 18, 0, 0 },
		RightShoulder = { 0, 112, 50 }, RightElbow = { 24, 0, 0 }, RightWrist = { 18, 0, 0 },
		LeftShoulder = { -30, 0, -26 }, LeftElbow = { 20, 0, 0 }, FootL = { -0.4, 0, -1.5, 0 }, FootR = { 0.1, 0.28, 0.35, -22 } } },
	-- overshoot: the arm's weight drags him a touch further round and down
	{ 1.04, { Root = { -5, 22, -5, -0.3, -0.72, -0.55 }, Waist = { -26, 26, -3 }, Neck = { 18, 0, 0 },
		RightShoulder = { 4, 124, 46 }, RightElbow = { 32, 0, 0 }, RightWrist = { 14, 0, 0 },
		LeftShoulder = { -28, 0, -24 }, LeftElbow = { 24, 0, 0 }, FootL = { -0.4, 0, -1.5, 0 }, FootR = { 0.12, 0.3, 0.38, -24 } } },
	-- settle on the front foot, the arm falling
	{ 1.24, { Root = { -3, 14, -3, -0.2, -0.55, -0.4 }, Waist = { -18, 16, -2 }, Neck = { 14, 0, 0 },
		RightShoulder = { 14, 96, 26 }, RightElbow = { 30, 0, 0 }, RightWrist = { 6, 0, 0 },
		LeftShoulder = { -10, 0, -14 }, LeftElbow = { 22, 0, 0 }, FootL = { -0.4, 0, -1.5, 0 }, FootR = { 0.05, 0.1, 0.2, -8 } } },
	-- the front foot drawn back under him, turning back to square
	{ 1.42, { Root = { 0, 4, 0, -0.05, -0.3, -0.1 }, Waist = { -8, 4, 0 }, Neck = { 6, 0, 0 },
		RightShoulder = { 14, 30, 8 }, RightElbow = { 24, 0, 0 }, LeftShoulder = { 4, 0, -4 }, LeftElbow = { 18, 0, 0 },
		FootL = { -0.15, 0.35, -0.6, 6 } } },
	{ 1.6, REST },
})

-- THE SWELL'S SWEEP (user 2026-12-14: "round 15 and 20 ... need the sweep attack but you need to customise it to fit
-- them"): a heavy open-handed backhand slap driven by the gut. Slow and readable (2.0 s, crosses ahead at 1.04): he
-- rocks BACK over his belly to load it (the arm lifted wide and back, the front foot light), the front foot slaps down
-- with a deep pelvis drop (0.86: the weight landing), the hips fire and the loose arm comes round LATE behind them,
-- low and level, the hand flat; the mass drags him past square, then the gut rocks back and forward again (the wobble)
-- before he draws the foot back in.
local SWEEP_SWELL = spline({ hit = 1.04, feet = true,
	{ 0, REST },
	{ 0.3, { Root = { 0, -8, 2, 0.2, -0.3, 0.15 }, Waist = { 6, -10, 2 }, Neck = { -4, 0, 0 },
		RightShoulder = { -6, -20, 50 }, RightElbow = { 30, 0, 0 }, RightWrist = { -8, 0, 0 },
		LeftShoulder = { 20, 0, -20 }, LeftElbow = { 30, 0, 0 }, FootL = { 0, 0.1, 0, -8 } } },
	-- loaded: leaning back over the gut, chest wound right, the arm up and back, the front foot lifting
	{ 0.62, { Root = { 2, -20, 6, 0.35, -0.25, 0.25 }, Waist = { 10, -26, 4 }, Neck = { -6, 0, 0 },
		RightShoulder = { -8, -38, 52 }, RightElbow = { 40, 0, 0 }, RightWrist = { -20, 0, 0 },
		LeftShoulder = { 30, 0, -24 }, LeftElbow = { 20, 0, 0 }, LeftWrist = { 8, 0, 0 }, FootL = { 0.15, 0.5, -0.3, 8 } } },
	-- the hitch at the top: a last lean back, the foot reaching
	{ 0.74, { Root = { 2, -22, 6, 0.35, -0.22, 0.22 }, Waist = { 11, -28, 4 }, Neck = { -6, 0, 0 },
		RightShoulder = { -8, -42, 50 }, RightElbow = { 44, 0, 0 }, RightWrist = { -22, 0, 0 },
		LeftShoulder = { 32, 0, -24 }, LeftElbow = { 20, 0, 0 }, FootL = { -0.2, 0.45, -0.9, 6 } } },
	-- PLANT: the foot slaps down, the whole weight drops into it, the hips fire; the arm still back (it trails the gut)
	{ 0.86, { Root = { -3, -8, 0, -0.1, -0.62, -0.35 }, Waist = { -12, -18, 1 }, Neck = { 8, 0, 0 },
		RightShoulder = { 0, 0, 46 }, RightElbow = { 46, 0, 0 }, RightWrist = { -24, 0, 0 },
		LeftShoulder = { 24, 0, -24 }, LeftElbow = { 20, 0, 0 }, FootL = { -0.5, 0, -1.4, 0 } } },
	{ 0.95, { Root = { -4, 2, -2, -0.18, -0.7, -0.45 }, Waist = { -16, -2, -1 }, Neck = { 10, 0, 0 },
		RightShoulder = { 0, 36, 40 }, RightElbow = { 30, 0, 0 }, RightWrist = { -6, 0, 0 },
		LeftShoulder = { 6, 0, -24 }, LeftElbow = { 20, 0, 0 }, FootL = { -0.5, 0, -1.4, 0 } } },
	-- dead ahead: low and level, the hand flat (the slap)
	{ 1.04, { Root = { -5, 10, -4, -0.24, -0.74, -0.55 }, Waist = { -22, 12, -3 }, Neck = { 12, 0, 0 },
		RightShoulder = { 0, 72, 40 }, RightElbow = { 18, 0, 0 }, RightWrist = { 14, 0, 0 },
		LeftShoulder = { -14, 0, -26 }, LeftElbow = { 20, 0, 0 }, FootL = { -0.5, 0, -1.4, 0 }, FootR = { 0, 0.12, 0.15, -10 } } },
	{ 1.18, { Root = { -5, 20, -6, -0.3, -0.78, -0.6 }, Waist = { -22, 24, -4 }, Neck = { 14, 0, 0 },
		RightShoulder = { 0, 116, 36 }, RightElbow = { 26, 0, 0 }, RightWrist = { 18, 0, 0 },
		LeftShoulder = { -26, 0, -26 }, LeftElbow = { 22, 0, 0 }, FootL = { -0.5, 0, -1.4, 0 }, FootR = { 0.1, 0.26, 0.32, -20 } } },
	-- the mass drags him on round and down
	{ 1.32, { Root = { -6, 26, -7, -0.32, -0.82, -0.6 }, Waist = { -24, 30, -5 }, Neck = { 14, 0, 0 },
		RightShoulder = { 6, 128, 38 }, RightElbow = { 36, 0, 0 }, RightWrist = { 14, 0, 0 },
		LeftShoulder = { -26, 0, -24 }, LeftElbow = { 24, 0, 0 }, FootL = { -0.5, 0, -1.4, 0 }, FootR = { 0.12, 0.3, 0.36, -22 } } },
	-- the gut rocks back ... and forward again
	{ 1.52, { Root = { -2, 16, 3, -0.2, -0.62, -0.4 }, Waist = { -8, 18, 4 }, Neck = { 6, 0, 0 },
		RightShoulder = { 16, 98, 24 }, RightElbow = { 32, 0, 0 }, LeftShoulder = { -10, 0, -16 }, LeftElbow = { 22, 0, 0 },
		FootL = { -0.5, 0, -1.4, 0 }, FootR = { 0.05, 0.1, 0.2, -8 } } },
	{ 1.64, { Root = { -4, 12, -3, -0.16, -0.6, -0.38 }, Waist = { -15, 14, -2 }, Neck = { 10, 0, 0 },
		RightShoulder = { 16, 86, 22 }, RightElbow = { 30, 0, 0 }, LeftShoulder = { -8, 0, -14 }, LeftElbow = { 22, 0, 0 },
		FootL = { -0.5, 0, -1.4, 0 } } },
	{ 1.82, { Root = { 0, 4, 0, -0.05, -0.3, -0.1 }, Waist = { -4, 4, 0 }, Neck = { 4, 0, 0 },
		RightShoulder = { 14, 30, 10 }, RightElbow = { 24, 0, 0 }, LeftShoulder = { 4, 0, -4 }, LeftElbow = { 18, 0, 0 },
		FootL = { -0.15, 0.35, -0.6, 6 } } },
	{ 2.0, REST },
})

-- THE HOLLOW'S SWEEP: a predator's backhand REAP with the right scythe, fast (1.3 s, crosses ahead at ~0.6) and the
-- other way round from the rest: it coils low with the scythe folded across its chest to its LEFT (the tell, very
-- short), the right foot lunges forward-right and plants (0.42: the server slides it forward on the floor meanwhile,
-- Config Sweep.Lunge), and the blade whips OUT across the front to its right, elbow snapping straight, then it freezes
-- in the follow-through, head locked on you, before it gathers back.
local SWEEP_HOLLOW = spline({ hit = 0.55, feet = true,
	{ 0, REST },
	{ 0.12, { Root = { 0, 14, 0, -0.1, -0.35, 0.1 }, Waist = { -14, 20, 0 }, Neck = { 12, 0, 0 },
		RightShoulder = { 10, 120, 40 }, RightElbow = { 70, 0, 0 }, RightWrist = { 20, 0, 0 },
		LeftShoulder = { 30, 0, -10 }, LeftElbow = { 40, 0, 0 }, FootR = { 0, 0.15, 0, -8 } } },
	-- coiled: low, chest turned left, the scythe folded across, the right foot lifting to lunge
	{ 0.3, { Root = { 0, 26, 0, -0.15, -0.55, 0.15 }, Waist = { -20, 30, 0 }, Neck = { 16, 0, 0 },
		RightShoulder = { 14, 148, 46 }, RightElbow = { 86, 0, 0 }, RightWrist = { 30, 0, 0 },
		LeftShoulder = { 40, 0, -14 }, LeftElbow = { 30, 0, 0 }, FootR = { 0.2, 0.45, -0.6, 10 } } },
	{ 0.36, { Root = { 0, 28, 0, -0.15, -0.58, 0.12 }, Waist = { -21, 32, 0 }, Neck = { 16, 0, 0 },
		RightShoulder = { 14, 152, 46 }, RightElbow = { 88, 0, 0 }, RightWrist = { 30, 0, 0 },
		LeftShoulder = { 40, 0, -14 }, LeftElbow = { 30, 0, 0 }, FootR = { 0.45, 0.4, -1.2, 6 } } },
	-- PLANT: the lunge lands, the hips fire right, the blade starts out
	{ 0.42, { Root = { -2, 16, 0, -0.05, -0.75, -0.5 }, Waist = { -26, 20, 0 }, Neck = { 18, 0, 0 },
		RightShoulder = { 6, 130, 52 }, RightElbow = { 60, 0, 0 }, RightWrist = { 10, 0, 0 },
		LeftShoulder = { 20, 0, -16 }, LeftElbow = { 30, 0, 0 }, FootR = { 0.5, 0, -1.9, 0 } } },
	{ 0.48, { Root = { -3, 6, 1, -0.05, -0.8, -0.7 }, Waist = { -28, 8, 1 }, Neck = { 18, 0, 0 },
		RightShoulder = { 0, 110, 56 }, RightElbow = { 30, 0, 0 }, RightWrist = { 0, 0, 0 },
		LeftShoulder = { 10, 0, -18 }, LeftElbow = { 30, 0, 0 }, FootR = { 0.5, 0, -1.9, 0 } } },
	-- dead ahead, the elbow snapped straight
	{ 0.55, { Root = { -4, -4, 2, 0, -0.82, -0.8 }, Waist = { -28, -6, 2 }, Neck = { 18, 0, 0 },
		RightShoulder = { 0, 86, 58 }, RightElbow = { 10, 0, 0 }, RightWrist = { -10, 0, 0 },
		LeftShoulder = { -6, 0, -18 }, LeftElbow = { 30, 0, 0 }, FootR = { 0.5, 0, -1.9, 0 }, FootL = { 0, 0.1, 0.15, -10 } } },
	{ 0.64, { Root = { -4, -14, 3, 0, -0.8, -0.8 }, Waist = { -26, -20, 3 }, Neck = { 18, 0, 0 },
		RightShoulder = { 0, 40, 56 }, RightElbow = { 14, 0, 0 }, RightWrist = { -14, 0, 0 },
		LeftShoulder = { -10, 0, -18 }, LeftElbow = { 30, 0, 0 }, FootR = { 0.5, 0, -1.9, 0 }, FootL = { -0.05, 0.24, 0.3, -18 } } },
	-- the follow-through, held: a predator's freeze
	{ 0.74, { Root = { -4, -20, 3, 0, -0.78, -0.78 }, Waist = { -24, -28, 3 }, Neck = { 18, 0, 0 },
		RightShoulder = { 4, 10, 54 }, RightElbow = { 24, 0, 0 }, RightWrist = { -10, 0, 0 },
		LeftShoulder = { -10, 0, -16 }, LeftElbow = { 32, 0, 0 }, FootR = { 0.5, 0, -1.9, 0 }, FootL = { -0.05, 0.28, 0.35, -20 } } },
	{ 0.92, { Root = { -4, -19, 3, 0, -0.76, -0.76 }, Waist = { -24, -27, 3 }, Neck = { 18, 0, 0 },
		RightShoulder = { 4, 12, 52 }, RightElbow = { 26, 0, 0 }, RightWrist = { -8, 0, 0 },
		LeftShoulder = { -10, 0, -16 }, LeftElbow = { 32, 0, 0 }, FootR = { 0.5, 0, -1.9, 0 }, FootL = { -0.05, 0.28, 0.35, -20 } } },
	{ 1.1, { Root = { -1, -6, 0, 0, -0.4, -0.3 }, Waist = { -12, -6, 0 }, Neck = { 8, 0, 0 },
		RightShoulder = { 16, 10, 20 }, RightElbow = { 30, 0, 0 }, LeftShoulder = { 6, 0, -6 }, LeftElbow = { 24, 0, 0 },
		FootR = { 0.2, 0.3, -0.8, 6 } } },
	{ 1.3, REST },
})

-- THE ROAR (Length 2.2; the driver's shake runs 0.35-1.9): a breath drawn in, hunching over it (the anticipation), then he
-- rears up and throws the arms wide (chest first, the head and hands after), holds it sweeping the head across the room,
-- and slumps out of it past standing before he settles.
local ROAR = spline({ feet = true,
	{ 0, REST },
	-- the breath in: hunched, shoulders up and in, chin down
	{ 0.28, pair(pair(pair({ Root = { -4, 0, 0, 0, -0.28, 0.2 }, Waist = { -18, 0, 0 }, Neck = { 20, 0, 0 } }, "Shoulder", -8, 0, 12),
		"Elbow", 34, 0, 0), "Wrist", 14, 0, 0) },
	-- the burst: chest up and back, arms flung wide, fingers splayed back
	{ 0.5, { Root = { 6, 0, 0, 0, 0.05, 0.3 }, Waist = { 26, -3, 0 }, Neck = { 30, 0, 0 },
		RightShoulder = { 48, 0, 70 }, LeftShoulder = { 40, 0, -62 }, RightElbow = { 32, 0, 0 }, LeftElbow = { 38, 0, 0 },
		RightWrist = { -24, 0, 0 }, LeftWrist = { -20, 0, 0 } } },
	-- full voice, the head sweeping left ...
	{ 1.0, { Root = { 7, 4, 0, 0, 0.12, 0.38 }, Waist = { 31, 5, 2 }, Neck = { 42, -10, 0 },
		RightShoulder = { 52, 0, 74 }, LeftShoulder = { 44, 0, -66 }, RightElbow = { 28, 0, 0 }, LeftElbow = { 34, 0, 0 },
		RightWrist = { -28, 0, 0 }, LeftWrist = { -24, 0, 0 } } },
	-- ... and right
	{ 1.6, { Root = { 7, -4, 0, 0, 0.1, 0.4 }, Waist = { 30, -5, -2 }, Neck = { 44, 10, 0 },
		RightShoulder = { 50, 0, 72 }, LeftShoulder = { 46, 0, -68 }, RightElbow = { 30, 0, 0 }, LeftElbow = { 32, 0, 0 },
		RightWrist = { -26, 0, 0 }, LeftWrist = { -26, 0, 0 } } },
	-- spent: slumps forward past standing, arms swinging in
	{ 1.95, pair(pair(pair({ Root = { -3, 0, 0, 0, -0.35, 0.05 }, Waist = { -16, 0, 0 }, Neck = { 18, 0, 0 } }, "Shoulder", 10, 0, 14),
		"Elbow", 26, 0, 0), "Wrist", 10, 0, 0) },
	{ 2.2, REST },
})

-- THE FLINCH (Length 0.45, crossfades in over 0.07): knocked back off line, the head snapping after the chest, the arms
-- flung and trailing, then he leans back into it past standing.
local HIT = spline({ hit = 0.06, feet = true,
	{ 0, REST },
	{ 0.08, { Root = { 6, 8, 3, 0, -0.1, 0.5 }, Waist = { 14, 10, 4 }, Neck = { 22, -6, 6 },
		RightShoulder = { -16, 0, 22 }, LeftShoulder = { -8, 0, -14 }, RightElbow = { 30, 0, 0 }, LeftElbow = { 20, 0, 0 } } },
	{ 0.2, { Root = { 3, 5, 2, 0, -0.25, 0.35 }, Waist = { 8, 6, 2 }, Neck = { 16, -4, 2 },
		RightShoulder = { -10, 0, 18 }, LeftShoulder = { -4, 0, -10 }, RightElbow = { 26, 0, 0 }, LeftElbow = { 18, 0, 0 } } },
	{ 0.33, pair({ Root = { -2, -1, 0, 0, -0.15, -0.1 }, Waist = { -8, -2, 0 }, Neck = { 6, 0, 0 } }, "Shoulder", 8, 0, 4) },
	{ 0.45, REST },
})

-- DAZED (Stun, after ramming a wall; 1.8-2.2 s): thrown back off the wall (a step back to catch himself), sagging, the
-- head lolling round, then he shakes it off and comes up.
local STUN = spline({ feet = true,
	{ 0, REST },
	{ 0.16, { Root = { 8, 0, 0, 0, 0, 1.0 }, Waist = { 24, 0, 0 }, Neck = { 32, 0, 0 },
		RightShoulder = { 20, 0, 44 }, LeftShoulder = { 26, 0, -40 }, RightElbow = { 30, 0, 0 }, LeftElbow = { 26, 0, 0 },
		FootR = { 0, 0.5, 0.6, 0 } } },
	-- caught on the back foot, sagging
	{ 0.42, { Root = { -4, 4, 4, 0, -0.8, 0.8 }, Waist = { -26, 6, 6 }, Neck = { 12, 18, 10 },
		RightShoulder = { 30, 0, 10 }, LeftShoulder = { 36, 0, -6 }, RightElbow = { 22, 0, 0 }, LeftElbow = { 30, 0, 0 },
		RightWrist = { 18, 0, 0 }, LeftWrist = { 20, 0, 0 }, FootR = { 0, 0, 1.0, 0 } } },
	{ 0.8, { Root = { -6, -3, -3, 0, -1.0, 0.6 }, Waist = { -34, -6, -6 }, Neck = { 8, -22, -8 },
		RightShoulder = { 38, 0, 6 }, LeftShoulder = { 32, 0, -8 }, RightElbow = { 28, 0, 0 }, LeftElbow = { 24, 0, 0 },
		RightWrist = { 24, 0, 0 }, LeftWrist = { 22, 0, 0 }, FootR = { 0, 0, 1.0, 0 } } },
	{ 1.15, { Root = { -5, 3, 2, 0, -0.95, 0.55 }, Waist = { -32, 6, 4 }, Neck = { 14, 20, 8 },
		RightShoulder = { 34, 0, 8 }, LeftShoulder = { 36, 0, -8 }, RightElbow = { 26, 0, 0 }, LeftElbow = { 26, 0, 0 },
		RightWrist = { 20, 0, 0 }, LeftWrist = { 20, 0, 0 }, FootR = { 0, 0, 1.0, 0 } } },
	-- shakes it off: a quick head shake, the back foot drawn in
	{ 1.42, { Root = { 0, 0, 0, 0, -0.5, 0.3 }, Waist = { -18, -4, 0 }, Neck = { 16, -16, 0 },
		RightShoulder = { 20, 0, 12 }, LeftShoulder = { 22, 0, -10 }, RightElbow = { 24, 0, 0 }, LeftElbow = { 24, 0, 0 },
		FootR = { 0, 0.4, 0.5, 4 } } },
	{ 1.55, { Root = { 0, 0, 0, 0, -0.35, 0.2 }, Waist = { -14, 4, 0 }, Neck = { 14, 14, 0 } } },
	{ 1.8, REST },
})

-- THE CHARGE WIND-UP (Charge.WindUp 0.85-1.0, then the run): drops low, rakes the ground twice with the right foot, the
-- right arm swinging back with each rake, head down on you; then sets, coiled forward, the back foot loaded.
local CHARGE = spline({ feet = true,
	{ 0, REST },
	{ 0.18, { Root = { -6, 8, 0, 0, -0.9, 0.3 }, Waist = { -34, 8, 0 }, Neck = { 38, -6, 0 },
		RightShoulder = { -6, 0, 20 }, LeftShoulder = { 30, 0, -14 }, RightElbow = { 30, 0, 0 }, LeftElbow = { 34, 0, 0 },
		FootR = { 0, 0.5, 0.3, -10 } } },
	{ 0.34, { Root = { -6, 12, 0, 0, -1.0, 0.45 }, Waist = { -38, 12, 0 }, Neck = { 42, -10, 0 },
		RightShoulder = { -30, 0, 24 }, LeftShoulder = { 34, 0, -12 }, RightElbow = { 22, 0, 0 }, LeftElbow = { 36, 0, 0 },
		FootR = { 0, 0, 1.1, -24 } } },
	{ 0.5, { Root = { -6, 8, 0, 0, -0.9, 0.35 }, Waist = { -36, 8, 0 }, Neck = { 40, -6, 0 },
		RightShoulder = { -4, 0, 20 }, LeftShoulder = { 28, 0, -14 }, RightElbow = { 32, 0, 0 }, LeftElbow = { 34, 0, 0 },
		FootR = { 0, 0.5, 0.35, -8 } } },
	{ 0.66, { Root = { -7, 12, 0, 0, -1.05, 0.5 }, Waist = { -40, 12, 0 }, Neck = { 44, -10, 0 },
		RightShoulder = { -34, 0, 24 }, LeftShoulder = { 36, 0, -12 }, RightElbow = { 22, 0, 0 }, LeftElbow = { 36, 0, 0 },
		FootR = { 0, 0, 1.2, -26 } } },
	-- set: coiled square, both arms back, chin down on you
	{ 0.85, pair(pair({ Root = { -10, 0, 0, 0, -1.1, -0.2 }, Waist = { -46, 0, 0 }, Neck = { 50, 0, 0 },
		FootL = { 0, 0, -0.4, 0 }, FootR = { 0, 0, 0.9, -16 } }, "Shoulder", -34, 0, 18), "Elbow", 30, 0, 0) },
})

-- OVER THE TOP (Breach: a vault, a window clamber, the fence; the server leaps him 0.2-0.25 s in over 0.55-1.1 s): drops
-- and reaches for the sill, springs with the legs tucking up under him and the arms pushing him over, the legs reach
-- down for the floor, lands deep and comes up. (Legs: planted until the spring, then FK through the air.)
local BREACH = spline({ feet = true,
	{ 0, REST },
	{ 0.18, pair(pair({ Root = { 0, 0, 0, 0, -0.9, 0.2 }, Waist = { -40, 0, 0 }, Neck = { 38, 0, 0 } }, "Shoulder", 70, 0, 14),
		"Elbow", 20, 0, 0) },
	{ 0.3, pair(pair(pair(pair(pair({ Root = { 0, 0, 0, 0, 0.1, -0.2 }, Waist = { -30, 0, 0 }, Neck = { 32, 0, 0 }, Air = { 1, 1 } },
		"Shoulder", 112, 0, 12), "Elbow", 26, 0, 0), "Hip", 40, 0, 0), "Knee", -70, 0, 0), "Ankle", 20, 0, 0) },
	{ 0.5, pair(pair(pair(pair(pair(pair({ Root = { 0, 0, 0, 0, 0.1, 0 }, Waist = { -38, 0, 0 }, Neck = { 36, 0, 0 }, Air = { 1, 1 } },
		"Shoulder", 92, 0, 20), "Elbow", 8, 0, 0), "Wrist", 26, 0, 0), "Hip", 62, 0, 2), "Knee", -96, 0, 0), "Ankle", 18, 0, 0) },
	{ 0.72, pair(pair(pair(pair(pair({ Root = { 0, 0, 0, 0, 0, 0 }, Waist = { -30, 0, 0 }, Neck = { 30, 0, 0 }, Air = { 0.7, 0.7 } },
		"Shoulder", 72, 0, 18), "Elbow", 14, 0, 0), "Hip", 18, 0, 0), "Knee", -22, 0, 0), "Ankle", -8, 0, 0) },
	{ 0.86, pair(pair({ Root = { 0, 0, 0, 0, -0.85, -0.2 }, Waist = { -36, 0, 0 }, Neck = { 32, 0, 0 } }, "Shoulder", 58, 0, 18),
		"Elbow", 10, 0, 0) },
	{ 1.0, pair(pair({ Root = { 0, 0, 0, 0, -0.95, -0.15 }, Waist = { -32, 0, 0 }, Neck = { 30, 0, 0 } }, "Shoulder", 40, 0, 16),
		"Elbow", 20, 0, 0) },
	{ 1.2, REST },
})

-- THE FALL (Death 3.2; DeadAt drives it, the driver sinks a taller model's extra height through 0.5-2.3 s so the hips land
-- on the floor: keep the Root drop keys = the old clip's (each 0.3 lower here: the reworked set stands 0.3 up)): the shot
-- jolts him back, he staggers on a buckling right knee, folds onto both knees, tips forward with the arms coming out late,
-- lands face down with a small bounce and settles, the head rolling over last.
local DEATH = spline({ noMass = true,
	{ 0, REST },
	{ 0.2, pair(pair({ Root = { 5, 0, 0, 0, -0.25, 0.45 }, Waist = { 18, 0, 0 }, Neck = { 30, 0, 0 } }, "Shoulder", 34, 0, 46), "Elbow", 34, 0, 0) },
	{ 0.5, { Root = { 0, 0, -3, 0, -0.3, 0.8 }, Waist = { 24, 0, 4 }, Neck = { 30, 10, 0 },
		RightShoulder = { 26, 0, 44 }, LeftShoulder = { 36, 0, -34 }, RightElbow = { 34, 0, 0 }, LeftElbow = { 26, 0, 0 },
		LeftHip = { 12, 0, -3 }, RightHip = { 24, 0, 3 }, LeftKnee = { -18, 0, 0 }, RightKnee = { -40, 0, 0 } } },
	{ 1.3, { Root = { 0, 0, 4, 0, -3.5, 0.4 }, Waist = { -10, 0, 0 }, Neck = { 10, 0, 0 },
		RightShoulder = { 4, 0, 24 }, LeftShoulder = { 8, 0, -20 }, RightElbow = { 14, 0, 0 }, LeftElbow = { 18, 0, 0 },
		LeftHip = { 78, 0, -10 }, RightHip = { 84, 0, 10 }, LeftKnee = { -106, 0, 0 }, RightKnee = { -112, 0, 0 } } },
	{ 1.8, pair(pair(pair({ Root = { -42, 0, 5, 0, -4.05, -1.0 }, Waist = { -24, 0, 0 }, Neck = { 34, 0, 0 } }, "Shoulder", 70, 0, 26),
		"Hip", 58, 0, 10), "Knee", -80, 0, 0) },
	{ 2.3, pair(pair(pair({ Root = { -82, 0, 6, 0, -4.7, -2.4 }, Waist = { -20, 0, 0 }, Neck = { 40, 0, 0 } }, "Shoulder", 160, 0, 30),
		"Hip", 30, 0, 10), "Knee", -40, 0, 0) },
	{ 2.48, pair(pair(pair({ Root = { -79, 0, 6, 0, -4.55, -2.45 }, Waist = { -15, 0, 0 }, Neck = { 33, 6, 0 } }, "Shoulder", 152, 0, 33),
		"Hip", 26, 0, 10), "Knee", -36, 0, 0) },
	{ 3.2, pair(pair(pair({ Root = { -86, 0, 8, 0, -4.9, -2.6 }, Waist = { -14, 0, 0 }, Neck = { 30, 18, 0 } }, "Shoulder", 150, 0, 34),
		"Hip", 22, 0, 10), "Knee", -30, 0, 0) },
})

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
-- THE NIGHT GUARD's baton throw (Config BossLab NightGuard: Throw.Clip; same server timing as the gurney: release 2.75 =
-- Throw.WindUp, length 3.6). One-handed and overhand, the torch doing the aiming: he squares up and raises the torch
-- (0.5), sweeps it across the lane with his chest (0.95 left, 1.5 right), steadies it on you (1.95 = the Commit lock),
-- draws the baton back behind his head with his weight on the back foot (2.4), coils deeper (2.6), whips it over
-- the top and lets go in front of him (2.75), follows through onto the front foot, and comes back up.
local THROW_BATON = {
	{ 0, REST },
	{ 0.5, legs({ Waist = { 4, 0, 0 }, Neck = { -4, 0, 0 }, Root = { 0, 0, 0, 0, -0.2, 0 }, LeftShoulder = { 82, 0, -6 },
		LeftElbow = { 18, 0, 0 }, RightShoulder = { 10, 0, 10 }, RightElbow = { 24, 0, 0 } }, { 14, -18, 4 }, { 14, -18, 4 }) },
	{ 0.95, legs({ Waist = { 4, -22, 0 }, Neck = { -4, 12, 0 }, Root = { 0, -6, 0, 0, -0.25, 0 }, LeftShoulder = { 84, 0, -14 },
		LeftElbow = { 12, 0, 0 }, RightShoulder = { 14, 0, 10 }, RightElbow = { 30, 0, 0 } }, { 16, -20, 4 }, { 12, -16, 4 }) },
	{ 1.5, legs({ Waist = { 4, 20, 0 }, Neck = { -4, -10, 0 }, Root = { 0, 6, 0, 0, -0.25, 0 }, LeftShoulder = { 86, 0, 4 },
		LeftElbow = { 12, 0, 0 }, RightShoulder = { 14, 0, 10 }, RightElbow = { 30, 0, 0 } }, { 12, -16, 4 }, { 16, -20, 4 }) },
	{ 1.95, legs({ Waist = { 2, 0, 0 }, Neck = { -2, 0, 0 }, Root = { 0, 0, 0, 0, -0.3, 0 }, LeftShoulder = { 88, 0, -4 },
		LeftElbow = { 8, 0, 0 }, RightShoulder = { 40, 0, 20 }, RightElbow = { 60, 0, 0 } }, { 18, -24, 6 }, { 18, -24, 6 }) },
	{ 2.4, legs({ Waist = { 12, 30, 0 }, Neck = { -6, -22, 0 }, Root = { 0, 14, 0, 0, -0.35, 0.45 }, LeftShoulder = { 80, 0, -10 },
		LeftElbow = { 14, 0, 0 }, RightShoulder = { 158, 0, 34 }, RightElbow = { 105, 0, 0 } }, { 36, -40, 8 }, { 4, -24, 6 }) },
	{ 2.6, legs({ Waist = { 16, 38, 0 }, Neck = { -8, -28, 0 }, Root = { 0, 18, 0, 0, -0.4, 0.6 }, LeftShoulder = { 72, 0, -16 },
		LeftElbow = { 20, 0, 0 }, RightShoulder = { 168, 0, 36 }, RightElbow = { 120, 0, 0 } }, { 40, -44, 10 }, { 2, -26, 6 }), function(u) return u ^ 2.2 end },
	{ 2.75, legs({ Waist = { -26, -30, 0 }, Neck = { 20, 18, 0 }, Root = { 0, -14, 0, 0, -0.75, -0.8 }, LeftShoulder = { 30, 0, -26 },
		LeftElbow = { 30, 0, 0 }, RightShoulder = { 96, 0, -18 }, RightElbow = { 8, 0, 0 } }, { 48, -55, 10 }, { -14, -48, 22 }) },
	{ 3.1, legs({ Waist = { -34, -36, 0 }, Neck = { 26, 22, 0 }, Root = { 0, -18, 0, 0, -0.95, -1.1 }, LeftShoulder = { 20, 0, -30 },
		LeftElbow = { 36, 0, 0 }, RightShoulder = { 54, 0, -30 }, RightElbow = { 12, 0, 0 } }, { 52, -62, 12 }, { -18, -60, 26 }), function(u) return 1 - (1 - u) * (1 - u) end },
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
-- another club on the same clips (the Director's reactor cable, Map 3) carries KeyGrip / KeyTip / KeyBit attachments:
-- its own grip + frame from them (KeyBit = the side the Warden key's teeth are on), so the Quake keys hold it the same
-- way; without KeyBit (the Warden) the measured constants above
local clubFrames = setmetatable({}, { __mode = "k" })
local function clubOf(km): (Vector3, CFrame)
	local part = typeof(km) == "Instance" and km.Part1
	if not part then
		return CLUB_GRIP, CLUB_F
	end
	local f = clubFrames[part]
	if not f then
		local g, tip, bit = part:FindFirstChild("KeyGrip"), part:FindFirstChild("KeyTip"), part:FindFirstChild("KeyBit")
		if g and tip and bit and g:IsA("Attachment") and tip:IsA("Attachment") and bit:IsA("Attachment") then
			local axis = (tip.Position - g.Position).Unit
			local side = bit.Position - g.Position
			local up = -(side - axis * side:Dot(axis)).Unit
			f = { g.Position, CFrame.fromMatrix(Vector3.zero, up:Cross(-axis), up, -axis) }
		else
			f = { CLUB_GRIP, CLUB_F }
		end
		clubFrames[part] = f
	end
	return f[1], f[2]
end

-- ============================================================== THE MAP 3 BOSSES' OWN CLIPS (user 2026-12-19: "the others
-- have such low quality copied abilities": each ability its own move; design assets/design/Map3/BOSS_ABILITIES.md).
-- Server timings (Config/BossLab) sit on these keys: ChiefDeploy release 0.95, ChiefVent blast 1.0, Fling release 0.8,
-- Burrow club in 0.45, Feed club in 0.9, Command snap 1.2, Ground cable in 0.75, Record scan 0.9.

-- THE CHIEF: PYLON THROW (ChiefDeploy 1.6, release 0.95): the free LEFT hand reaches back to the belt rack, the body
-- winds left onto the back foot, then a wide side-arm fling across the chest stepping onto the left foot, the prod
-- arm held tucked out of the way; follow-through and back to his careful stance.
local CHIEF_DEPLOY = spline({ hit = 0.95, feet = true,
	{ 0, REST },
	{ 0.3, { Root = { -2, 10, 0, 0, -0.35, 0.25 }, Waist = { -10, 14, 0 }, Neck = { 10, -14, 0 },
		LeftShoulder = { -30, 0, -34 }, LeftElbow = { 40, 0, 0 }, LeftWrist = { 20, 0, 0 },
		RightShoulder = { 20, 0, 10 }, RightElbow = { 50, 0, 0 }, FootL = { 0, 0, 0.3, 0 } } },
	-- the wind: hand back low by the hip, chest turned away, weight on the back (right) foot
	{ 0.7, { Root = { -4, 24, -2, 0, -0.55, 0.4 }, Waist = { -14, 26, -4 }, Neck = { 14, -26, 0 },
		LeftShoulder = { -50, 0, -58 }, LeftElbow = { 24, 0, 0 }, LeftWrist = { 30, 0, 0 },
		RightShoulder = { 24, 0, 14 }, RightElbow = { 56, 0, 0 }, FootL = { 0, 0.4, -0.2, 4 } }, true },
	-- the fling: the chest whips round, the arm sweeps across and up, the left foot lands forward
	{ 0.95, { Root = { 2, -14, 2, 0, -0.45, -0.35 }, Waist = { -6, -20, 2 }, Neck = { 12, 16, 0 },
		LeftShoulder = { 78, 0, 28 }, LeftElbow = { 10, 0, 0 }, LeftWrist = { -10, 0, 0 },
		RightShoulder = { 18, 0, 22 }, RightElbow = { 48, 0, 0 }, FootL = { 0, 0, -0.9, 0 } } },
	{ 1.2, { Root = { 1, -18, 2, 0, -0.4, -0.3 }, Waist = { -8, -22, 2 }, Neck = { 10, 18, 0 },
		LeftShoulder = { 60, 0, 40 }, LeftElbow = { 18, 0, 0 },
		RightShoulder = { 14, 0, 18 }, RightElbow = { 40, 0, 0 }, FootL = { 0, 0, -0.9, 0 } } },
	{ 1.6, REST },
})

-- THE CHIEF: DECON FOAM (ChiefSpray 3.1: aim 0-0.75, spray 0.75-1.65, the foam setting to ~2.75): feet wide and
-- braced, the prod levelled at hip height like a hose nozzle with the left hand under it, the body leaning into the
-- stream's kick (a shudder through the spray), then he lowers it.
local CHIEF_SPRAY = spline({ hit = 0.75, feet = true,
	{ 0, REST },
	{ 0.4, { Root = { -4, 6, 0, 0, -0.5, 0.15 }, Waist = { -12, 6, 0 }, Neck = { 12, -6, 0 },
		RightShoulder = { 62, 0, 8 }, RightElbow = { 30, 0, 0 }, RightWrist = { -10, 0, 0 },
		LeftShoulder = { 48, 0, 24 }, LeftElbow = { 52, 0, 0 }, FootL = { 0, 0, -0.8, 0 }, FootR = { 0, 0, 0.5, 0 } } },
	{ 0.75, { Root = { -6, 4, 0, 0, -0.65, 0.1 }, Waist = { -14, 4, 0 }, Neck = { 14, -4, 0 },
		RightShoulder = { 74, 0, 6 }, RightElbow = { 16, 0, 0 }, RightWrist = { -14, 0, 0 },
		LeftShoulder = { 58, 0, 26 }, LeftElbow = { 46, 0, 0 }, FootL = { 0, 0, -0.9, 0 }, FootR = { 0, 0, 0.6, 0 } }, true },
	-- the kick of the stream pushes him back onto the rear foot, a shudder through it
	{ 0.95, { Root = { -2, 3, 0, 0, -0.6, 0.35 }, Waist = { -8, 3, 0 }, Neck = { 10, -3, 0 },
		RightShoulder = { 70, 0, 6 }, RightElbow = { 22, 0, 0 }, RightWrist = { -10, 0, 0 },
		LeftShoulder = { 56, 0, 26 }, LeftElbow = { 50, 0, 0 }, FootL = { 0, 0, -0.9, 0 }, FootR = { 0, 0, 0.6, 0 } } },
	{ 1.2, { Root = { -5, 5, 0, 0, -0.68, 0.2 }, Waist = { -13, 5, 0 }, Neck = { 13, -5, 0 },
		RightShoulder = { 75, 0, 5 }, RightElbow = { 16, 0, 0 }, RightWrist = { -14, 0, 0 },
		LeftShoulder = { 58, 0, 26 }, LeftElbow = { 46, 0, 0 }, FootL = { 0, 0, -0.9, 0 }, FootR = { 0, 0, 0.6, 0 } } },
	{ 1.45, { Root = { -2, 2, 0, 0, -0.6, 0.38 }, Waist = { -8, 2, 0 }, Neck = { 10, -2, 0 },
		RightShoulder = { 70, 0, 6 }, RightElbow = { 22, 0, 0 }, RightWrist = { -10, 0, 0 },
		LeftShoulder = { 56, 0, 26 }, LeftElbow = { 50, 0, 0 }, FootL = { 0, 0, -0.9, 0 }, FootR = { 0, 0, 0.6, 0 } } },
	-- the stream cuts: he holds it on the lane, watching it set
	{ 1.7, { Root = { -4, 4, 0, 0, -0.55, 0.2 }, Waist = { -10, 4, 0 }, Neck = { 16, -4, 0 },
		RightShoulder = { 64, 0, 8 }, RightElbow = { 24, 0, 0 },
		LeftShoulder = { 46, 0, 24 }, LeftElbow = { 50, 0, 0 }, FootL = { 0, 0, -0.9, 0 }, FootR = { 0, 0, 0.6, 0 } } },
	{ 2.6, { Root = { -2, 2, 0, 0, -0.4, 0.1 }, Waist = { -6, 2, 0 }, Neck = { 12, -2, 0 },
		RightShoulder = { 30, 0, 10 }, RightElbow = { 36, 0, 0 },
		LeftShoulder = { 16, 0, 10 }, LeftElbow = { 30, 0, 0 }, FootL = { 0, 0, -0.5, 0 }, FootR = { 0, 0, 0.3, 0 } } },
	{ 3.1, REST },
})

-- THE CHIEF: DECOMPRESSION (ChiefVent 1.9, the blast at 1.0): he hunches in round the pack as the valves draw in
-- (shoulders up, arms pulled in, chin down, trembling), then the pack blows: he is jolted upright, arms flung out by
-- the air, the head snapping back, and settles.
local CHIEF_VENT = spline({ hit = 1.0, feet = true,
	{ 0, REST },
	{ 0.35, pair(pair({ Root = { -4, 6, 0, 0, -0.6, 0.1 }, Waist = { -24, 6, 0 }, Neck = { 22, 0, 0 } }, "Shoulder", 14, 0, -2),
		"Elbow", 70, 0, 0) },
	{ 0.7, pair(pair({ Root = { -6, 10, 0, 0, -0.85, 0.15 }, Waist = { -32, 10, 2 }, Neck = { 26, -3, 0 } }, "Shoulder", 18, 0, -6),
		"Elbow", 84, 0, 0) },
	{ 0.92, pair(pair({ Root = { -7, 8, 0, 0, -0.95, 0.15 }, Waist = { -36, 6, -2 }, Neck = { 30, 3, 0 } }, "Shoulder", 20, 0, -8),
		"Elbow", 88, 0, 0), true },
	-- BLOW: upright, arms out
	{ 1.06, pair(pair(pair({ Root = { 6, -8, 0, 0, 0.1, -0.2 }, Waist = { 20, -10, 0 }, Neck = { -10, 0, 0 } }, "Shoulder", 24, 0, 62),
		"Elbow", 16, 0, 0), "Wrist", -20, 0, 0) },
	{ 1.35, pair(pair({ Root = { 3, -4, 0, 0, -0.15, -0.1 }, Waist = { 10, -4, 0 }, Neck = { 0, 0, 0 } }, "Shoulder", 18, 0, 40),
		"Elbow", 24, 0, 0) },
	{ 1.9, REST },
})

-- THE CHIEF: RUPTURE (ChiefRupture 2.4, the P2 stagger): the left tank bursts behind him: thrown forward a step, the
-- left hand flying back to the pack, the body twisting to look over the shoulder, then he rights himself.
local CHIEF_RUPTURE = spline({ feet = true,
	{ 0, REST },
	{ 0.14, { Root = { -10, -10, -4, 0, -0.5, -0.8 }, Waist = { -26, -10, -6 }, Neck = { -6, 10, 0 },
		LeftShoulder = { 30, 0, -40 }, RightShoulder = { 36, 0, 30 }, LeftElbow = { 20, 0, 0 }, RightElbow = { 40, 0, 0 },
		FootR = { 0, 0.5, -0.6, 0 } } },
	{ 0.45, { Root = { -8, -16, -4, 0, -0.8, -1.0 }, Waist = { -30, -16, -6 }, Neck = { 20, 24, 0 },
		LeftShoulder = { -40, 0, -50 }, LeftElbow = { 90, 0, 0 }, RightShoulder = { 40, 0, 30 }, RightElbow = { 44, 0, 0 },
		FootR = { 0, 0, -1.2, 0 } } },
	-- clutching at the pack, looking back at it
	{ 1.1, { Root = { -4, -22, -2, 0, -0.7, -0.9 }, Waist = { -16, -24, -4 }, Neck = { 12, 40, 0 },
		LeftShoulder = { -56, 0, -46 }, LeftElbow = { 100, 0, 0 }, RightShoulder = { 26, 0, 24 }, RightElbow = { 50, 0, 0 },
		FootR = { 0, 0, -1.2, 0 } } },
	{ 1.6, { Root = { -3, -10, 0, 0, -0.55, -0.6 }, Waist = { -12, -10, 0 }, Neck = { 14, 10, 0 },
		LeftShoulder = { -20, 0, -30 }, LeftElbow = { 60, 0, 0 }, RightShoulder = { 30, 0, 20 }, RightElbow = { 40, 0, 0 },
		FootR = { 0, 0, -0.8, 0 } } },
	{ 2.4, REST },
})

-- THE OVERGROWN (mirrored: keyed for the RIGHT, it plays on its left club arm). BURROW (1.0, club in 0.45; the server
-- glides it under 0.45-0.9): the club goes up, it hammers the grates and folds down after the club into the hole.
local BURROW = spline({ hit = 0.45, feet = true,
	{ 0, REST },
	{ 0.25, { Root = { 4, 0, 0, 0, -0.2, 0.2 }, Waist = { 14, -8, 0 }, Neck = { 6, 6, 0 },
		RightShoulder = { 150, 0, 14 }, RightElbow = { 40, 0, 0 }, LeftShoulder = { 20, 0, -20 }, LeftElbow = { 30, 0, 0 } } },
	{ 0.45, { Root = { -14, 0, 0, 0, -1.4, -0.4 }, Waist = { -48, 8, 0 }, Neck = { 30, -4, 0 },
		RightShoulder = { 70, 0, 6 }, RightElbow = { 6, 0, 0 }, LeftShoulder = { 60, 0, -14 }, LeftElbow = { 40, 0, 0 },
		FootL = { 0, 0, -0.5, 0 } } },
	{ 1.0, { Root = { -20, 0, 0, 0, -2.4, -0.6 }, Waist = { -60, 0, 0 }, Neck = { 40, 0, 0 },
		RightShoulder = { 90, 0, 6 }, RightElbow = { 10, 0, 0 }, LeftShoulder = { 90, 0, -10 }, LeftElbow = { 20, 0, 0 },
		FootL = { 0, 0, -0.5, 0 } } },
})

-- ERUPT (1.3; the server lifts it out 0-0.4): it bursts up out of the floor arms thrown wide, rears up, the head back,
-- and drops onto all its weight.
local ERUPT = spline({ hit = 0.15, feet = true,
	{ 0, { Root = { -16, 0, 0, 0, -1.6, -0.3 }, Waist = { -50, 0, 0 }, Neck = { 36, 0, 0 },
		RightShoulder = { 80, 0, 10 }, LeftShoulder = { 80, 0, -10 }, RightElbow = { 20, 0, 0 }, LeftElbow = { 20, 0, 0 } } },
	{ 0.3, pair(pair({ Root = { 8, 0, 0, 0, 0.2, 0.3 }, Waist = { 28, 0, 0 }, Neck = { 30, 0, 0 } }, "Shoulder", 110, 0, 60), "Elbow", 30, 0, 0) },
	{ 0.6, pair(pair({ Root = { 6, 4, 0, 0, 0.1, 0.3 }, Waist = { 24, 4, 0 }, Neck = { 36, -6, 0 } }, "Shoulder", 96, 0, 70), "Elbow", 34, 0, 0) },
	{ 0.9, pair(pair({ Root = { -4, 0, 0, 0, -0.7, 0 }, Waist = { -22, 0, 0 }, Neck = { 18, 0, 0 } }, "Shoulder", 30, 0, 20), "Elbow", 30, 0, 0) },
	{ 1.3, REST },
})

-- SPORE FLING (1.4, release 0.8): it rears up and back, the back vents swelling (chest arched, arms out low and back),
-- a coil down, then a convulsive heave forward that throws the pods off its back.
local FLING = spline({ hit = 0.8, feet = true,
	{ 0, REST },
	{ 0.35, pair(pair({ Root = { 6, -8, 0, 0, 0, 0.3 }, Waist = { 26, -8, 0 }, Neck = { -14, 0, 0 } }, "Shoulder", -30, 0, 30), "Elbow", 20, 0, 0) },
	{ 0.6, pair(pair({ Root = { 8, -12, 0, 0, 0.1, 0.4 }, Waist = { 32, -10, 0 }, Neck = { -18, 0, 0 } }, "Shoulder", -40, 0, 36), "Elbow", 16, 0, 0), true },
	{ 0.8, pair(pair({ Root = { -10, 10, 0, 0, -0.9, -0.3 }, Waist = { -40, 12, 0 }, Neck = { 34, 0, 0 } }, "Shoulder", 40, 0, 20), "Elbow", 40, 0, 0) },
	{ 1.05, pair(pair({ Root = { -6, 6, 0, 0, -0.6, -0.1 }, Waist = { -26, 6, 0 }, Neck = { 22, 0, 0 } }, "Shoulder", 24, 0, 16), "Elbow", 30, 0, 0) },
	{ 1.4, REST },
})

-- ROOT FEED (5.4: the club in at 0.9, the channel to 5.4): the club arm high, then driven into the floor, it kneels into
-- it, and the body heaves with each draw (gulps every 0.9 s: shoulders up, the head dropping) while the web spreads.
local function feedKey(t, k)
	return { t, { Root = { -14, 4 * k, 0, 0, -1.8 - 0.15 * k, -0.5 }, Waist = { -44 - 6 * k, 3 * k, 0 }, Neck = { 30 + 8 * k, -3 * k, 0 },
		RightShoulder = { 72, 0, 6 }, RightElbow = { 6, 0, 0 }, LeftShoulder = { 46 - 8 * k, 0, -22 - 8 * k }, LeftElbow = { 40 + 10 * k, 0, 0 },
		FootL = { 0, 0, -0.6, 0 } } }
end
local FEED = spline({ hit = 0.9, feet = true,
	{ 0, REST },
	{ 0.5, { Root = { 4, 0, 0, 0, -0.2, 0.2 }, Waist = { 16, -8, 0 }, Neck = { 4, 6, 0 },
		RightShoulder = { 160, 0, 10 }, RightElbow = { 30, 0, 0 }, LeftShoulder = { 14, 0, -20 }, LeftElbow = { 30, 0, 0 } }, true },
	{ 0.9, { Root = { -14, 0, 0, 0, -1.7, -0.5 }, Waist = { -46, 4, 0 }, Neck = { 30, -2, 0 },
		RightShoulder = { 72, 0, 6 }, RightElbow = { 4, 0, 0 }, LeftShoulder = { 46, 0, -22 }, LeftElbow = { 40, 0, 0 },
		FootL = { 0, 0, -0.6, 0 } } },
	feedKey(1.5, 1), feedKey(2.0, 0), feedKey(2.5, 1), feedKey(3.0, 0), feedKey(3.5, 1), feedKey(4.0, 0), feedKey(4.5, 1),
	feedKey(5.0, 0), feedKey(5.4, 0.5),
})
-- the club pulled out of the floor when the channel runs out (FeedOut 1.0)
local FEED_OUT = spline({ feet = true,
	feedKey(0, 0.5),
	{ 0.35, { Root = { 4, 0, 0, 0, -0.3, 0.3 }, Waist = { 10, -6, 0 }, Neck = { 10, 4, 0 },
		RightShoulder = { 110, 0, 14 }, RightElbow = { 40, 0, 0 }, LeftShoulder = { 14, 0, -16 }, LeftElbow = { 30, 0, 0 } } },
	{ 1.0, REST },
})

-- BLOOM (2.6, the P2 burst): it curls in on itself shuddering, then splits open: arms flung wide and back, the chest
-- thrown up, the head back, holding the spread while it quivers, and slumps forward, grown.
local BLOOM = spline({ feet = true,
	{ 0, REST },
	{ 0.3, pair(pair({ Root = { -8, 0, 0, 0, -1.0, 0 }, Waist = { -40, 0, 0 }, Neck = { 30, 0, 0 } }, "Shoulder", 30, 0, -10), "Elbow", 90, 0, 0) },
	{ 0.55, pair(pair({ Root = { -9, 3, 0, 0, -1.15, 0 }, Waist = { -46, 4, 0 }, Neck = { 34, -4, 0 } }, "Shoulder", 34, 0, -14), "Elbow", 96, 0, 0) },
	{ 0.7, pair(pair({ Root = { -9, -3, 0, 0, -1.2, 0 }, Waist = { -48, -4, 0 }, Neck = { 36, 4, 0 } }, "Shoulder", 36, 0, -14), "Elbow", 98, 0, 0), true },
	{ 0.95, pair(pair(pair({ Root = { 8, 0, 0, 0, 0.1, 0.4 }, Waist = { 34, 0, 0 }, Neck = { -30, 0, 0 } }, "Shoulder", -10, 0, 84),
		"Elbow", 10, 0, 0), "Wrist", -30, 0, 0) },
	{ 1.3, pair(pair({ Root = { 9, 3, 0, 0, 0.15, 0.45 }, Waist = { 36, 3, 0 }, Neck = { -36, -4, 0 } }, "Shoulder", -14, 0, 88), "Elbow", 14, 0, 0) },
	{ 1.8, pair(pair({ Root = { 8, -3, 0, 0, 0.1, 0.4 }, Waist = { 34, -3, 0 }, Neck = { -34, 4, 0 } }, "Shoulder", -12, 0, 86), "Elbow", 12, 0, 0) },
	{ 2.2, pair(pair({ Root = { -6, 0, 0, 0, -0.8, -0.1 }, Waist = { -30, 0, 0 }, Neck = { 22, 0, 0 } }, "Shoulder", 30, 0, 24), "Elbow", 30, 0, 0) },
	{ 2.6, REST },
})

-- THE DIRECTOR: COMMAND (1.4, the lamps come at the snap 1.2): the free left hand rises slowly overhead, chin up, the
-- crown lighting; a sharp snap of the hand down to point at you.
local COMMAND = spline({ hit = 1.2, feet = true,
	{ 0, REST },
	{ 0.5, { Root = { 2, -6, 0, 0, 0, 0.1 }, Waist = { 8, -6, 0 }, Neck = { -12, 6, 0 },
		LeftShoulder = { 120, 0, -20 }, LeftElbow = { 40, 0, 0 }, LeftWrist = { -20, 0, 0 } } },
	{ 1.05, { Root = { 3, -8, 0, 0, 0.05, 0.15 }, Waist = { 12, -8, 0 }, Neck = { -18, 8, 0 },
		LeftShoulder = { 168, 0, -10 }, LeftElbow = { 14, 0, 0 }, LeftWrist = { -30, 0, 0 } }, true },
	{ 1.2, { Root = { -2, -4, 0, 0, -0.1, -0.1 }, Waist = { -2, -4, 0 }, Neck = { -4, 4, 0 },
		LeftShoulder = { 92, 0, -6 }, LeftElbow = { 0, 0, 0 }, LeftWrist = { 0, 0, 0 } } },
	{ 1.4, { Root = { 0, -2, 0, 0, -0.05, 0 }, Waist = { 2, -2, 0 }, Neck = { -6, 2, 0 },
		LeftShoulder = { 80, 0, -6 }, LeftElbow = { 6, 0, 0 } } },
})

-- GROUND (1.2, cable in at 0.75, held until RISE): he drops onto one knee and drives the reactor cable down into the
-- floor with both hands (the left on the right wrist), and stays there, the cable buried, while the grid fires.
local GROUND = spline({ hit = 0.75, feet = true,
	{ 0, REST },
	{ 0.4, { Root = { 4, 0, 0, 0, 0.1, 0.2 }, Waist = { 14, 0, 0 }, Neck = { -6, 0, 0 },
		RightShoulder = { 150, 0, 6 }, RightElbow = { 30, 0, 0 }, LeftShoulder = { 140, 0, 10 }, LeftElbow = { 40, 0, 0 } }, true },
	{ 0.75, { Root = { -10, 0, 0, 0, -1.9, -0.3 }, Waist = { -34, 0, 0 }, Neck = { 26, 0, 0 },
		RightShoulder = { 66, 0, 4 }, RightElbow = { 10, 0, 0 }, LeftShoulder = { 44, 0, 18 }, LeftElbow = { 40, 0, 0 },
		FootL = { 0, 0, -0.8, 0 }, FootR = { 0, 0.2, 1.3, 30 } } },
	{ 1.2, { Root = { -8, 0, 0, 0, -1.8, -0.3 }, Waist = { -26, 0, 0 }, Neck = { 30, 0, 0 },
		RightShoulder = { 64, 0, 4 }, RightElbow = { 14, 0, 0 }, LeftShoulder = { 40, 0, 18 }, LeftElbow = { 44, 0, 0 },
		FootL = { 0, 0, -0.8, 0 }, FootR = { 0, 0.2, 1.3, 30 } } },
})
-- RISE (0.8): the cable pulled out, he stands
local RISE = spline({ feet = true,
	{ 0, { Root = { -8, 0, 0, 0, -1.8, -0.3 }, Waist = { -26, 0, 0 }, Neck = { 30, 0, 0 },
		RightShoulder = { 64, 0, 4 }, RightElbow = { 14, 0, 0 }, LeftShoulder = { 40, 0, 18 }, LeftElbow = { 44, 0, 0 },
		FootL = { 0, 0, -0.8, 0 }, FootR = { 0, 0.2, 1.3, 30 } } },
	{ 0.4, { Root = { -2, 0, 0, 0, -0.6, 0 }, Waist = { -6, 0, 0 }, Neck = { 6, 0, 0 },
		RightShoulder = { 40, 0, 8 }, RightElbow = { 50, 0, 0 }, FootR = { 0, 0, 0.4, 0 } } },
	{ 0.8, REST },
})

-- RECORD (1.3, the scan ends 0.9): his head and chest sweep slowly across the room like a camera, the left hand raised
-- flat in front as the lens, a still beat on each side; then the hand drops.
local RECORD = spline({ hit = 0.9, feet = true,
	{ 0, REST },
	{ 0.25, { Root = { 0, 14, 0, 0, 0, 0 }, Waist = { 6, 14, 0 }, Neck = { -8, 18, 0 },
		LeftShoulder = { 84, 0, 10 }, LeftElbow = { 20, 0, 0 }, LeftWrist = { -10, 0, 0 } }, true },
	{ 0.75, { Root = { 0, -14, 0, 0, 0, 0 }, Waist = { 6, -14, 0 }, Neck = { -8, -18, 0 },
		LeftShoulder = { 84, 0, -26 }, LeftElbow = { 20, 0, 0 }, LeftWrist = { -10, 0, 0 } }, true },
	{ 0.9, { Root = { 0, 0, 0, 0, -0.05, 0 }, Waist = { 4, 0, 0 }, Neck = { -6, 0, 0 },
		LeftShoulder = { 70, 0, -4 }, LeftElbow = { 24, 0, 0 } } },
	{ 1.3, REST },
})

-- RIP (2.6, MELTDOWN): the left hand climbs to the crown and grips the cables, a pull that bends him over, then the tear:
-- the arm ripped out wide, the chest thrown back, the head back; he staggers and comes forward, colder.
local RIP = spline({ feet = true,
	{ 0, REST },
	{ 0.5, { Root = { 0, 6, 0, 0, -0.1, 0 }, Waist = { 4, 6, 0 }, Neck = { 8, -6, 0 },
		LeftShoulder = { 160, 0, 28 }, LeftElbow = { 110, 0, 0 }, RightShoulder = { 20, 0, 30 }, RightElbow = { 30, 0, 0 } } },
	{ 1.0, { Root = { -8, 10, 0, 0, -0.7, 0 }, Waist = { -30, 10, 0 }, Neck = { 30, -10, 0 },
		LeftShoulder = { 150, 0, 30 }, LeftElbow = { 120, 0, 0 }, RightShoulder = { 30, 0, 36 }, RightElbow = { 30, 0, 0 },
		FootL = { 0, 0, -0.5, 0 } }, true },
	{ 1.2, { Root = { 8, -6, 0, 0, 0.1, 0.5 }, Waist = { 30, -6, 0 }, Neck = { -26, 6, 0 },
		LeftShoulder = { 30, 0, -86 }, LeftElbow = { 10, 0, 0 }, LeftWrist = { -20, 0, 0 }, RightShoulder = { 20, 0, 50 }, RightElbow = { 24, 0, 0 },
		FootR = { 0, 0, 0.7, 0 } } },
	{ 1.7, { Root = { 6, -4, 0, 0, 0, 0.5 }, Waist = { 24, -4, 0 }, Neck = { -20, 4, 0 },
		LeftShoulder = { 26, 0, -80 }, LeftElbow = { 16, 0, 0 }, RightShoulder = { 20, 0, 44 }, RightElbow = { 26, 0, 0 },
		FootR = { 0, 0, 0.7, 0 } } },
	{ 2.2, { Root = { -4, 0, 0, 0, -0.5, 0 }, Waist = { -14, 0, 0 }, Neck = { 12, 0, 0 },
		LeftShoulder = { 20, 0, -20 }, LeftElbow = { 30, 0, 0 }, RightShoulder = { 16, 0, 16 }, RightElbow = { 30, 0, 0 } } },
	{ 2.6, REST },
})

local CLIPS = { Summon = SUMMON, Howl = HOWL, Spit = SPIT, Slash = SLASH, Charge = CHARGE, Stun = STUN, Smash = SMASH, Slam = SLAM, Roar = ROAR, Hit = HIT, Death = DEATH, Breach = BREACH,
	Throw = THROW, ThrowBaton = THROW_BATON, Lunge = LUNGE, Hook = HOOK, Haul = HAUL, Recall = RECALL, Quake = QUAKE, Sweep = SWEEP, SweepSwell = SWEEP_SWELL, SweepHollow = SWEEP_HOLLOW,
	ChiefDeploy = CHIEF_DEPLOY, ChiefSpray = CHIEF_SPRAY, ChiefVent = CHIEF_VENT, ChiefRupture = CHIEF_RUPTURE,
	Burrow = BURROW, Erupt = ERUPT, Fling = FLING, Feed = FEED, FeedOut = FEED_OUT, Bloom = BLOOM,
	Command = COMMAND, Ground = GROUND, Rise = RISE, Record = RECORD, Rip = RIP }

local function smooth(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
-- Idle + walk/run (reworked, planted feet). phase = stride phase (rad: the LEFT foot lands at 2k*pi, the right at
-- (2k+1)*pi), move = 0..1 (standing -> moving), run = 0..1. Each foot: stance = on the floor, sliding back under him at
-- exactly the speed he walks (phase advances per stud walked: no skating), then swung forward on an arc (toe-off,
-- toe up for the heel strike). The pelvis dips after each footfall (the weight), shifts and rolls over the stance foot,
-- turns with the swinging leg; the chest counter-turns; the head is held steady on the target; the arms swing opposite
-- the legs, trailing them, the hands trailing the arms.
local function loco2(t: number, phase: number, move: number, run: number, rage: number, st)
	local g = st.gait
	local p = {}
	local walk = 1 - run
	local idle = 1 - move
	-- idle: breathing (rate per style, faster enraged), a slow weight shift from foot to foot, the head scanning
	local id = st.idle
	local br = sin(t * (id.rate + rage))
	local sh = sin(t * 0.55)
	add(p, { Waist = { 3 * br * id.depth, 0, -1.5 * sh }, Neck = { -2 * br * id.depth, 12 * sin(t * 0.45), 1.5 * sh },
		Root = { 0, 2 * sin(t * 0.3), 2.5 * sh, -id.shift * sh, 0.06 * br * id.depth, 0 } }, idle)
	add(p, pair({}, "Shoulder", 4 * sin(t * 1.1 - 0.4) + 2 * br, 0, 2 * sin(t * 0.9 - 0.3)), idle)
	add(p, pair({}, "Elbow", 3 * sin(t * 1.1 - 0.9), 0, 0), idle)
	if move <= 0.001 then
		p.FootL, p.FootR = { -g.width, 0, 0, 0 }, { g.width, 0, 0, 0 }
		return p
	end
	local beta = g.stance * walk + g.runStance * run
	local lift = (g.lift * walk + g.runLift * run) * move
	local cycle = g.cycle
	local reach = beta * cycle * move -- (studs the foot slides back under him while down = what he walks meanwhile)
	for _, side in { -1, 1 } do
		local limp = side > 0 and g.limp or 0
		local o = side < 0 and 0 or math.pi
		local u = ((phase - o) / (2 * math.pi)) % 1
		local b = beta * (1 - 0.25 * limp) -- (the bad leg is down for less of the stride)
		local x, y, z, pitch, land, lw
		-- (swing weight for the knee: 1 while the foot is off the floor, handed over at toe-off / heel strike)
		-- (across the heel strike over ~0.1 of the stride: the knee eases from the bent swing onto the straight stance leg,
		-- the foot missing by < ~0.15 stud meanwhile)
		local hs = u > 0.8 and (1 - smooth((u - 0.94) / 0.12)) or (1 - smooth((u + 0.06) / 0.12))
		local sw = u >= b - 0.06 and math.min(smooth((u - b + 0.04) / 0.14), u > 0.8 and hs or 1) or hs
		if u < b then
			local s = u / b
			z = -reach / 2 + reach * s * (1 - 0.15 * limp)
			local off = smooth((s - 0.72) / 0.28) -- toe-off: the heel comes up, the foot pitches toe down
			y = 0.25 * off * move
			pitch = -22 * off * move
		else
			local v = (u - b) / (1 - b)
			local e = v * v * v * (v * (v * 6 - 15) + 10) -- (smootherstep: the foot settles in before it lands)
			z = reach / 2 * (1 - 0.15 * limp) - reach * (1 - 0.15 * limp) * e
			y = lift * (1 - 0.65 * limp) * sin(math.pi * math.min(1, v * 1.08)) + 0.25 * (1 - smooth(v / 0.3)) * move
			-- (where it will land: the pelvis starts down for it before the heel strikes, not in the frame it does)
			land, lw = -reach / 2 * (1 - 0.15 * limp), smooth((v - 0.3) / 0.6)
			pitch = (-22 * (1 - smooth(v / 0.35)) + 16 * smooth((v - 0.45) / 0.4) * (1 - smooth((v - 0.92) / 0.08))) * move
			if limp > 0 then
				pitch -= 14 * limp * move -- (dragged: the toe scuffs)
			end
		end
		x = side * g.width
		-- (the stance span sits so the two feet straddle the hips evenly at each heel strike: both legs reach alike)
		local c = (beta - 0.5) * cycle * move / 2
		p[side < 0 and "FootL" or "FootR"] = { x, y, z + c, pitch, land and land + c, lw, sw * move }
	end
	-- pelvis: drop (soft knees), the dip after each footfall (twice a stride), over the stance foot, turning
	local w = (phase / math.pi) % 1 -- 0 at each footfall
	local bob = (g.bob * walk + g.runBob * run) * (0.5 + 0.5 * cos(2 * math.pi * (w - 0.2)))
	local onBad = math.max(0, -sin(phase)) -- (the right foot is down round 3pi/2)
	local drop = g.drop * (1 + 0.4 * run) + bob + 0.3 * g.limp * onBad
	local roll = -g.roll * sin(phase - 0.25)
	local yaw = g.yaw * sin(phase - 0.3) * (1 + 0.3 * run)
	local lean = g.lean * walk + g.runLean * run
	add(p, { Root = { lean * 0.35 - 2 * run, yaw, roll + 4 * g.limp * onBad, -g.shift * sin(phase - 0.25) * walk, -drop, 0 } }, move)
	-- chest: counter-turn + counter-roll, the lean, a nod with the dip
	local cyaw = -g.chest * sin(phase - 0.4) * (1 + 0.4 * run)
	local croll = 0.5 * g.roll * sin(phase - 0.45)
	add(p, { Waist = { lean * 0.65 - 3 * bob, cyaw, croll } }, move)
	-- head: takes out most of the body's turn, roll and nod (held on the target)
	local hs = g.headStab
	add(p, { Neck = { -lean * 0.6 * hs + 4 * bob, -(yaw + cyaw) * hs, -(roll + croll) * hs } }, move)
	-- arms: opposite the legs (the right arm forward as the left foot lands), trailing them, heavier on the way back
	local arm = g.arm * walk + g.runArm * run
	for _, side in { -1, 1 } do
		local name = side < 0 and "Left" or "Right"
		local a = phase - g.armLag + (side < 0 and math.pi or 0)
		local swing = cos(a) -- (+ = this arm forward)
		local k = (side > 0 and st == STYLE.Warden) and 0.35 or 1 -- (the Warden's club arm barely swings)
		add(p, { [name .. "Shoulder"] = { g.armFwd + 6 * run + k * arm * swing, 0, side * (g.armOut + 3 * max(0, -swing)) },
			[name .. "Elbow"] = { g.elbow + 14 * run + g.elbowSwing * max(0, cos(a - 0.5)), 0, 0 },
			[name .. "Wrist"] = { -g.wrist * sin(a - 0.9), 0, 0 } }, move)
	end
	-- legs (FK fallback for rigs without the leg chain; the IK replaces these)
	for _, side in { -1, 1 } do
		local name = side < 0 and "Left" or "Right"
		local ph = phase + (side < 0 and 0 or math.pi) + math.pi / 2
		add(p, { [name .. "Hip"] = { 26 * sin(ph), 0, 0 }, [name .. "Knee"] = { -(8 + 40 * max(0, cos(ph))), 0, 0 } }, move)
	end
	return p
end

-- Patient-style jerks: every so often (deterministic on t) the head snaps over and a shoulder hitches, then eases back
local function twitch(p, t: number, amount: number)
	if amount <= 0 then
		return
	end
	local e = sin(t * 1.7) * sin(t * 2.9 + 1) * sin(t * 0.7 + 2)
	local k = math.max(0, (e - 0.55) / 0.45)
	k = k * k
	if k > 0 then
		local dir = sin(t * 0.37) > 0 and 1 or -1
		add(p, { Neck = { -10 * k, 18 * dir * k, 22 * dir * k }, LeftShoulder = { 8 * k, 0, -14 * k }, Waist = { 0, 0, -6 * dir * k } }, amount)
	end
	-- and a constant small tremor
	add(p, { Neck = { 1.5 * sin(t * 23), 2 * sin(t * 17), 0 }, RightShoulder = { 2 * sin(t * 19), 0, 0 } }, amount)
end

-- ctx = { phase, move, run, rage (0/1), duck (0..1), shake (0..1) }
function BossPose.get(anim: string, t: number, ctx): { [string]: CFrame }
	local p = add({}, BASE)
	local clip = CLIPS[anim]
	local st = styleOf(ctx.kind)
	if anim == "Sweep" then
		st = sweepStyle(st)
		clip = CLIPS[BossPose.sweepInfo(ctx.kind).clip] or clip
	end
	local feet = false
	if clip and not clip.spline then
		add(p, keys(clip, t))
	else
		-- (planted legs: the pelvis height IS the knee bend, and these rigs' legs are near straight at rest: BASE's 0.3
		-- drop alone bent the knees ~46 deg, so the reworked set cancels it: the stance leg is straight at rest and mid-stance,
		-- the knee bends only where a key or the walk lowers the pelvis: weight, not a crouch)
		add(p, REWORK_BASE)
		add(p, st.posture)
		if clip then
			local c = splinePose(clip, t, st)
			-- the head held on the target against the body's turn (the clip keys its nod)
			local r, w = c.Root or {}, c.Waist or {}
			local hs = st.gait.headStab * 0.8
			c.Neck = c.Neck or {}
			c.Neck[2] = (c.Neck[2] or 0) - hs * ((r[2] or 0) + (w[2] or 0))
			c.Neck[3] = (c.Neck[3] or 0) - hs * ((r[3] or 0) + (w[3] or 0))
			if anim == "Sweep" and st.sweepLow then
				-- a tall rig sweeps lower (the arm angled down, the waist folded) so it meets a player's chest
				local env = smooth((t - 0.3) / 0.3) * (1 - smooth((t - 1.05) / 0.35))
				-- (the sweeping arm: sweepLeft too, not only mirror)
				local left = st.mirror or st.sweepLeft
				local arm = left and c.LeftShoulder or c.RightShoulder
				if arm then
					arm[3] = (arm[3] or 0) - st.sweepLow * env * (left and -1 or 1)
				end
				c.Waist = c.Waist or {}
				c.Waist[1] = (c.Waist[1] or 0) - st.sweepLow * 0.5 * env
			end
			add(p, c)
			-- still breathing through it
			add(p, { Waist = { 1.5 * sin(t * (st.idle.rate + 1)) } })
			feet = clip.feet
		else
			add(p, loco2(t, ctx.phase or 0, ctx.move or 0, ctx.run or 0, ctx.rage or 0, st))
			feet = true
		end
		if anim ~= "Death" then
			twitch(p, t, st.twitch)
		end
	end
	-- held-prop clearance per boss (a Map 3 boss on a Map 2 boss's clips holds a different prop: tools/anim/prop_bench.luau
	-- scans every clip): st.holds = { { anim, t0, t1, t2, t3, add } }, the add ramped in t0..t1 and out t2..t3
	for _, h in st.holds or {} do
		if h[1] == anim and t > h[2] and t < h[5] then
			local k = smooth((t - h[2]) / math.max(1e-3, h[3] - h[2])) * (1 - smooth((t - h[4]) / math.max(1e-3, h[5] - h[4])))
			add(p, h[6], k)
		end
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
	if feet then
		-- planted feet for BossPose.solve: where each ankle goes (offset from its rest spot, root space) + pitch, how planted
		local air = p.Air or {}
		-- (5th: walking, the stride centred under the hips: x move)
		extra._feet = { p.FootL or { 0, 0, 0, 0 }, p.FootR or { 0, 0, 0, 0 }, 1 - math.clamp(air[1] or 0, 0, 1), 1 - math.clamp(air[2] or 0, 0, 1),
			clip == nil and (ctx.move or 0) or 0 }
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

-- Planted feet (the walk + reworked clips): the rig's rest legs (all transforms identity = standing on the floor, which
-- is what HipHeight is measured from), cached per motor table. nil = no full leg chain (keys only).
local legCache = setmetatable({}, { __mode = "k" })
local function legRest(motors)
	local c = legCache[motors]
	if c ~= nil then
		return c or nil
	end
	local rootM = motors.Root
	c = rootM and {} or false
	if rootM then
		local lt = rootM.C0 * rootM.C1:Inverse()
		for _, n in { "Left", "Right" } do
			local hip, knee, ank = motors[n .. "Hip"], motors[n .. "Knee"], motors[n .. "Ankle"]
			if not (hip and knee and ank) then
				c = false
				break
			end
			local shin = lt * hip.C0 * hip.C1:Inverse() * knee.C0 * knee.C1:Inverse()
			local aj = shin * ank.C0
			local ba, bb = knee.C0.Position - hip.C1.Position, ank.C0.Position - knee.C1.Position
			-- (rest = the legs straight; on most of these rigs the ankle joint sits forward in the shin, so at rest the knee
			-- point is BEHIND the hip-ankle line and the rest reach d0 is a little short of a + b: a pelvis at or above rest
			-- height keeps the knee on that side (straight), only a lower one folds it forward)
			local hp, kp = (lt * hip.C0).Position, (lt * hip.C0 * hip.C1:Inverse() * knee.C0).Position
			local line = (aj.Position - hp).Unit
			local off = (kp - hp) - line * (kp - hp):Dot(line)
			c[n] = { ankle = aj.Position, foot = (aj * ank.C1:Inverse()).Rotation, a = ba.Magnitude, b = bb.Magnitude, boneA = ba.Unit, boneB = bb.Unit,
				back = hp.Z - aj.Position.Z, -- (how far the rest ankle sits ahead of the hip)
				d0 = (aj.Position - hp).Magnitude, side = off.Z > 0.02 and -1 or 1 } -- (-1: the rest knee sits behind the line)
		end
	end
	legCache[motors] = c
	return c or nil
end
-- the rotation laying a part's own bone (part space) along `bone` (root space) with its X axis on `hinge`
local function boneRot(bonePart: Vector3, bone: Vector3, hinge: Vector3): CFrame
	local function frame(b: Vector3, h: Vector3): CFrame
		local x = (h - b * h:Dot(b)).Unit
		return CFrame.fromMatrix(Vector3.zero, x, b, x:Cross(b))
	end
	return frame(bone, hinge) * frame(bonePart, Vector3.xAxis):Inverse()
end
-- one leg: hip + knee onto the ankle target (the knee forward, a little out), the foot turned to footRot; blended in by w
local function solveLeg(motors, pose, n: string, side: number, r, target: Vector3, footRot: CFrame, w: number, swing: number)
	local hip, knee, ank = motors[n .. "Hip"], motors[n .. "Knee"], motors[n .. "Ankle"]
	local rootM = motors.Root
	local lt = rootM.C0 * pose.Root * rootM.C1:Inverse()
	local jh = lt * hip.C0
	local ps = jh.Position
	local a, b = r.a, r.b
	local to = target - ps
	local d = math.clamp(to.Magnitude, math.abs(a - b) + 0.05, a + b - 0.02)
	if swing > 0 then
		-- a swinging leg reaches out softly (soft IK): the last 0.2 stud of reach eases in, so the knee doesn't snap straight
		-- as the foot comes through (the foot falls < 0.08 short meanwhile, in the air)
		local L, soft = a + b - 0.02, 0.2
		if d > L - soft then
			d += ((L - soft * math.exp(-(d - L + soft) / soft)) - d) * swing
		end
	end
	local along = to.Magnitude > 1e-4 and to.Unit or Vector3.new(0, -1, 0)
	local cosA = math.clamp((a * a + d * d - b * b) / (2 * a * d), -1, 1)
	local pole = lt.Rotation * Vector3.new(0.15 * side, 0, -1)
	local perp = pole - along * pole:Dot(along)
	perp = perp.Magnitude > 1e-4 and perp.Unit or lt.LookVector
	-- the knee's side of the hip-ankle line: the rest side while the reach is at or past rest (a straight leg), forward
	-- once the pelvis comes lower (a bent knee); blended over a short span (the foot misses by < ~0.1 stud meanwhile)
	local side = r.side
	if side < 0 then
		local k = math.clamp((r.d0 - to.Magnitude) / 0.3, 0, 1)
		k = k * k * (3 - 2 * k)
		k += (1 - k) * swing -- (a swinging leg always folds forward; it hands over while the leg is at full reach)
		side = -1 + 2 * k
	end
	local kneeP = ps + along * a * cosA + perp * side * a * math.sqrt(1 - cosA * cosA)
	local up, fore = (kneeP - ps).Unit, (ps + along * d - kneeP).Unit
	-- (the leg plane's normal: fore x up flips when the knee crosses the hip-ankle line)
	local hinge = along:Cross(perp)
	hinge = hinge.Magnitude > 1e-4 and hinge.Unit or lt.RightVector
	local th = (jh:Inverse() * CFrame.new(ps) * boneRot(r.boneA, up, hinge) * CFrame.new(-hip.C1.Position) * hip.C1).Rotation
	local jk = jh * th * hip.C1:Inverse() * knee.C0
	local tk = (jk:Inverse() * CFrame.new(jk.Position) * boneRot(r.boneB, fore, hinge) * CFrame.new(-knee.C1.Position) * knee.C1).Rotation
	local ja = jk * tk * knee.C1:Inverse() * ank.C0
	local ta = ja.Rotation:Inverse() * footRot * ank.C1.Rotation
	pose[n .. "Hip"] = (pose[n .. "Hip"] or CFrame.identity):Lerp(th, w)
	pose[n .. "Knee"] = (pose[n .. "Knee"] or CFrame.identity):Lerp(tk, w)
	pose[n .. "Ankle"] = (pose[n .. "Ankle"] or CFrame.identity):Lerp(ta, w)
end
local function plantFeet(motors, pose, feet, turn: CFrame?)
	local rest = pose.Root and legRest(motors)
	if not rest then
		return
	end
	-- the pelvis comes down as far as the planted legs need to reach their feet (a long step = lower between the feet,
	-- highest over the stance foot: the walk's natural rise and fall), softened so it never kinks
	local rootM = motors.Root
	local needs = {}
	for i, n in { "Left", "Right" } do
		local f, w = feet[i], feet[i + 2]
		if w > 0.001 then
			local r = rest[n]
			local ps = (rootM.C0 * pose.Root * rootM.C1:Inverse() * motors[n .. "Hip"].C0).Position
			local len = r.a + r.b - 0.01
			local function needFor(y: number, z: number): number
				local target = r.ankle + Vector3.new(f[1] or 0, y, z + r.back * 0.75 * (feet[5] or 0))
				if turn then
					target = turn * target
				end
				local to = target - ps
				local h2 = len * len - to.X * to.X - to.Z * to.Z
				return (ps.Y - target.Y) - (h2 > 0 and math.sqrt(h2) or 0)
			end
			local nd = needFor(f[2] or 0, f[3] or 0)
			if f[5] and (f[6] or 0) > 0 then
				-- a swinging foot: the drop its landing spot will need, eased in before it lands
				nd = math.max(nd, needFor(0, f[5]) * f[6])
			end
			table.insert(needs, nd * w)
		end
	end
	-- (a soft max over the legs: the pelvis hands over from one leg to the other without a kink)
	local need = -math.huge
	if #needs == 2 then
		local k = 10
		local m = math.max(needs[1], needs[2])
		need = m + math.log(math.exp(k * (needs[1] - m)) + math.exp(k * (needs[2] - m))) / k - math.log(2) / k
	elseif #needs == 1 then
		need = needs[1]
	end
	if need > -0.5 then
		local e = 0.05
		local s = 0.5 * (need + math.sqrt(need * need + e * e)) - 0.5 * math.sqrt(0.25 + e * e) + 0.25 -- (soft max(0, need))
		if s > 0 then
			pose.Root = rootM.C0:Inverse() * CFrame.new(0, -s, 0) * rootM.C0 * pose.Root
		end
	end
	for i, n in { "Left", "Right" } do
		local f, w = feet[i], feet[i + 2]
		if w > 0.001 then
			local r = rest[n]
			local target = r.ankle + Vector3.new(f[1] or 0, f[2] or 0, (f[3] or 0) + r.back * 0.75 * (feet[5] or 0))
			local rot = CFrame.Angles(rad(f[4] or 0), 0, 0) * r.foot
			if turn then
				target, rot = turn * target, turn.Rotation * rot
			end
			-- (a foot lifted off the floor in a clip bends its knee, as a swinging one does)
			local lifted = math.clamp((f[2] or 0) / 0.3, 0, 1)
			solveLeg(motors, pose, n, i == 1 and -1 or 1, r, target, rot, w, math.max(f[7] or 0, lifted * lifted * (3 - 2 * lifted)))
		end
	end
end
BossPose.legRest = legRest

-- After get(): plant the feet (the walk + reworked clips), solve the arms onto whatever the clip keys them to (the
-- Orderly's gurney bar, the Warden's left fist and club) and turn his club onto its keyed grip. motors = name -> Motor6D
-- (or { C0, C1 } tables in the lune benches). pose._turn = the driver's ease-round turn (the feet turn with the body).
function BossPose.solve(motors, pose, anim: string, t: number)
	local feet, turn = pose._feet, pose._turn
	pose._feet, pose._turn = nil, nil
	if feet then
		plantFeet(motors, pose, feet, turn)
	end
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
			local grip, frame = clubOf(km)
			local part = club * frame:Inverse() * CFrame.new(-grip)
			pose.KeyClub = CFrame.identity:Lerp(km.C0:Inverse() * fist:Inverse() * part * km.C1, clubW)
		end
	elseif hand and ikl > 0 then
		solveArm(motors, pose, ut, -1, hand, ikl, nil, 0.85, true)
	end
end

-- Forward kinematics: any body part's frame in ROOT space for a pose (joint name -> Transform CFrame; a missing joint =
-- identity). motors = name -> Motor6D, or bench tables { C0, C1, P0, P1 } (part names). memo caches one pose's frames.
local linkCache = setmetatable({}, { __mode = "k" })
local function partFrame(motors, pose, part: string, memo): CFrame?
	if part == "HumanoidRootPart" then
		return CFrame.identity
	end
	if memo[part] then
		return memo[part]
	end
	local links = linkCache[motors]
	if not links then
		links = {}
		for name, m in motors do
			if type(m) == "table" then
				if m.P1 then
					links[m.P1] = { name, m.P0 }
				end
			elseif m.Part0 and m.Part1 then
				links[m.Part1.Name] = { name, m.Part0.Name }
			end
		end
		linkCache[motors] = links
	end
	local l = links[part]
	if not l then
		return nil
	end
	local parent = partFrame(motors, pose, l[2], memo)
	if not parent then
		return nil
	end
	local m = motors[l[1]]
	local cf = parent * m.C0 * (pose[l[1]] or CFrame.identity) * m.C1:Inverse()
	memo[part] = cf
	return cf
end
BossPose.partFrame = partFrame

-- THE SWEEP's live arm for the server's hit test: the free arm's upper arm, forearm and hand frames in root space, from
-- the Transforms the driver is showing right now (crossfades included, so the test is what everyone sees). pose = a
-- pose table instead (benches).
function BossPose.sweepArm(motors, kind, pose): (CFrame?, CFrame?, CFrame?)
	local n = BossPose.sweepSide(kind) < 0 and "Left" or "Right"
	local memo = {}
	if not pose then
		pose = {}
		for name, m in motors do
			if type(m) ~= "table" and m:IsA("Motor6D") then
				pose[name] = m.Transform
			end
		end
	end
	return partFrame(motors, pose, n .. "UpperArm", memo), partFrame(motors, pose, n .. "LowerArm", memo), partFrame(motors, pose, n .. "Hand", memo)
end
-- the arm as a segment for the sweep test (root space): from the shoulder joint to the farthest end of the forearm or
-- hand (the Hollow's scythe IS its forearm), + the thickness to count (the hand's half width)
function BossPose.sweepSegment(upper: CFrame, lower: CFrame, hand: CFrame, sizes): (Vector3, Vector3, number)
	local from = upper * Vector3.new(0, sizes.upper.Y / 2, 0)
	local a = lower * Vector3.new(0, -sizes.lower.Y / 2, 0)
	local b = hand * Vector3.new(0, -sizes.hand.Y / 2, 0)
	local tip = (a - from).Magnitude > (b - from).Magnitude and a or b
	return from, tip, math.max(sizes.hand.X, sizes.hand.Z) / 2
end

-- ============================================================== THE HEAD DOCTOR's IV STAND (user 2026-12-14: "the pole he
-- holds gets stuck on his arm ... in every frame the pole never gets stuck in or collides with him; use the hands'
-- movement each frame"). The stand (Motor6D IVStand, Part0 = LeftHand) was welded rigid to his fist, so every swing of
-- the hand swung the 14-stud pole through his arm, chest and head. Now, each frame, after the pose (and the crossfade) is
-- final: the stand's GRIP follows the fist, the pole stands upright in his root space, leaning a little against the
-- hand's motion (it trails, a heavy thing being carried); it slides up through the fist rather than sink into the floor;
-- and it is tested against every body part box (OBBs from the pose's own FK, the gripping hand excluded): touching
-- anywhere = it tilts out away from his body about the grip, the smallest tilt that clears. The smoothed lean is used
-- only when it clears too, so no frame ever shows it inside him.
local IV_GRIP = Vector3.new(-0.44, -3.252, 0) -- the rubber grip on the pole (IVStand part space; AsylumKit HeadDoctorBoss)
local IV_LOW = -7.05 -- the castors' bottom (part space)
local IV_PTS = {} -- what must clear him: the pole every 0.45 stud, the crossbar, both bags, the castors (+ clearance)
do
	for y = -6.75, 6.95, 0.45 do
		table.insert(IV_PTS, { Vector3.new(-0.44, y, 0), 0.2 })
	end
	for _, p in { { 0.88, 6.7 }, { -1.06, 6.7 }, { 0.31, 5.2 }, { 1.21, 5.2 }, { 0.31, 6.4 }, { 1.21, 6.4 }, { 0.762, 4.75 }, { -0.56, 5.7 },
		{ -1.16, 5.7 }, { 0.182, -6.9 }, { -1.062, -6.9 } } do
		table.insert(IV_PTS, { Vector3.new(p[1], p[2], 0), 0.18 })
	end
	table.insert(IV_PTS, { Vector3.new(0.182, -6.9, 0.622), 0.18 })
	table.insert(IV_PTS, { Vector3.new(-1.062, -6.9, -0.622), 0.18 })
end
BossPose.IVPoints, BossPose.IVGrip = IV_PTS, IV_GRIP
-- tilt directions in preference order: { outward share, back share } (+1 = away from his body / back)
local IV_DIRS = { { 1, 0 }, { 0.71, -0.71 }, { 0.71, 0.71 }, { 0, -1 }, { 0, 1 }, { -0.71, -0.71 }, { -0.71, 0.71 }, { -1, 0 } }
local IV_BODY = { "Head", "UpperTorso", "LowerTorso", "LeftUpperArm", "LeftLowerArm", "RightUpperArm", "RightLowerArm", "RightHand",
	"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot" }
BossPose.IVBody = IV_BODY
local function ivFrame(grip: Vector3, roll: number, pitch: number, floorY: number, sc: number): CFrame
	local cf = CFrame.new(grip) * CFrame.Angles(rad(pitch), 0, rad(roll)) * CFrame.new(-IV_GRIP * sc)
	local low = math.min((cf * (Vector3.new(0.182, IV_LOW, 0) * sc)).Y, (cf * (Vector3.new(-1.062, IV_LOW, 0) * sc)).Y,
		(cf * (Vector3.new(-0.44, IV_LOW, 0.62) * sc)).Y, (cf * (Vector3.new(-0.44, IV_LOW, -0.62) * sc)).Y)
	if low < floorY + 0.03 then
		cf = CFrame.new(0, floorY + 0.03 - low, 0) * cf -- (it slides up through his fist)
	end
	return cf
end
-- the worst clearance (studs; < 0 = inside him) of the stand at cf against the body boxes
local function ivMargin(cf: CFrame, boxes, grip: Vector3, sc: number): number
	local worst = math.huge
	for _, pt in IV_PTS do
		local p = cf * (pt[1] * sc)
		if (p - grip).Magnitude > 1.35 * sc then -- (the fist's own reach round the grip)
			for _, b in boxes do
				local q = b[1]:PointToObjectSpace(p)
				local h = b[2]
				local dx, dy, dz = math.max(abs(q.X) - h.X, 0), math.max(abs(q.Y) - h.Y, 0), math.max(abs(q.Z) - h.Z, 0)
				local d = math.sqrt(dx * dx + dy * dy + dz * dz) - pt[2]
				if d < worst then
					worst = d
				end
			end
		end
	end
	return worst
end
BossPose.ivMargin, BossPose._ivFrame = ivMargin, ivFrame
-- pose = the joints as shown this frame; sizes = body part name -> Size; floorY = the floor in root space; state = this
-- driver's memory (nil = no smoothing: benches); sc = the model's scale (ScaleTo). Returns the IVStand Transform, and the
-- stand's frame + its clearance.
function BossPose.ivSolve(motors, pose, sizes, floorY: number, state, dt: number, sc: number?): (CFrame?, CFrame?, number?)
	sc = sc or 1
	local iv = motors.IVStand
	if not iv then
		return nil
	end
	local memo = {}
	local hand = partFrame(motors, pose, "LeftHand", memo)
	if not hand then
		return nil
	end
	local grip = hand * iv.C0 * (IV_GRIP * sc)
	-- the grip sits inside the forearm's own column (the fist is under it): with the arm hanging, an upright pole ran
	-- straight up through the forearm whatever the tilt. Out of the column (its corner + the clearance), away from his
	-- body, eased in as the grip nears the column: the pole held at the outside of the fist
	local fa, faSize = partFrame(motors, pose, "LeftLowerArm", memo), sizes.LeftLowerArm
	if fa and faSize then
		local q = fa:PointToObjectSpace(grip)
		local r = Vector3.new(q.X, 0, q.Z)
		local need = math.sqrt(faSize.X * faSize.X + faSize.Z * faSize.Z) / 2 + 0.22 * sc
		if r.Magnitude < need then
			local o = fa:VectorToObjectSpace(Vector3.new(grip.X < 0 and -1 or 1, 0, 0))
			o = Vector3.new(o.X, 0, o.Z)
			o = o.Magnitude > 0.05 and o.Unit or Vector3.new(-1, 0, 0)
			local dir = r.Magnitude > 0.05 and (r.Unit * 0.4 + o) or o
			dir = dir.Magnitude > 0.05 and dir.Unit or o
			local k = math.clamp((need - r.Magnitude) / (0.3 * sc), 0, 1)
			k = k * k * (3 - 2 * k)
			grip = fa * (Vector3.new(0, q.Y, 0) + r:Lerp(dir * need, k))
		end
	end
	local boxes = {}
	for _, n in IV_BODY do
		local cf, size = partFrame(motors, pose, n, memo), sizes[n]
		if cf and size then
			table.insert(boxes, { cf, size / 2 })
		end
	end
	-- the lean it would have on its own: against the hand's motion (studs/s -> deg), a little, eased
	local roll, pitch = 0, 0
	if state then
		local v = state.grip and (grip - state.grip) / math.max(dt, 1 / 240) or Vector3.zero
		state.grip = grip
		state.v = (state.v or Vector3.zero):Lerp(v, math.min(1, dt * 10))
		roll = math.clamp(state.v.X * 1.4, -9, 9) -- (moving right: the top lags left = +roll)
		pitch = math.clamp(-state.v.Z * 1.2, -9, 9) -- (moving ahead (-z): the top lags back)
	end
	local out = grip.X < 0 and 1 or -1 -- (+roll tips the top toward -x: away from his body for a stand on his left)
	local function try(r: number, p: number)
		local cf = ivFrame(grip, r, p, floorY, sc)
		return cf, ivMargin(cf, boxes, grip, sc)
	end
	-- the smallest tilt that clears: rings of 2.5 deg out to 45, eight ways round, away from his body first
	local bestCf, bestM = try(roll, pitch)
	local bestR, bestP = roll, pitch
	if bestM < 0 and state and state.r then
		-- last frame's lean first (it usually still clears: no search)
		local c2, m2 = try(state.r, state.p)
		if m2 >= 0 then
			bestCf, bestM, bestR, bestP = c2, m2, state.r, state.p
		end
	end
	if bestM < 0 then
		for k = 1, 18 do
			local rho = 2.5 * k
			for _, d in IV_DIRS do
				local r, p = roll + out * d[1] * rho, pitch + d[2] * rho
				local c2, m2 = try(r, p)
				if m2 > bestM then
					bestCf, bestM, bestR, bestP = c2, m2, r, p
				end
				if m2 >= 0 then
					break
				end
			end
			if bestM >= 0 then
				break
			end
		end
	end
	if IVDBG then
		print("grip", grip, "best", bestR, bestP, bestM)
		for _, b in boxes do
			print(string.format("  box %.2f", ivMargin(bestCf, { b }, grip, sc)), b[1].Position)
		end
	end
	if state then
		-- smoothed toward the chosen lean; shown smoothed only while that is clear as well
		local k = math.min(1, dt * 14)
		state.r = (state.r or bestR) + (bestR - (state.r or bestR)) * k
		state.p = (state.p or bestP) + (bestP - (state.p or bestP)) * k
		local sc, sm = try(state.r, state.p)
		if sm >= 0 or sm >= bestM then
			bestCf, bestM = sc, sm
		else
			state.r, state.p = bestR, bestP
		end
	end
	-- Part1 = hand * C0 * Transform * C1^-1  =>  Transform = C0^-1 * hand^-1 * stand * C1
	return iv.C0:Inverse() * hand:Inverse() * bestCf * iv.C1, bestCf, bestM
end

-- the Behemoth's stand height (root centre over the floor) the Death clip's Root drop was keyed for
local DEATH_STAND = 5.25

-- crossfade into a clip (s): a flinch must snap, the walk takes over softly
local FADE = { Default = 0.18, Hit = 0.07, Move = 0.3, Death = 0.2 }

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
	local kind = model:GetAttribute("BossKind")
	local rate = BossPose.phaseRate(kind)
	local ctx = { phase = 0, move = 0, run = 0, rage = 0, duck = 0, shake = 0, kind = kind }
	local function blend(cur, goal, dt, rate)
		return cur + (goal - cur) * math.min(1, dt * rate)
	end
	-- crossfade: a new clip (or the walk after one, or the fall) eases in from the pose he was in, so a hit flinch, a
	-- clip cut short or the first frame of an ability never pops (the old clips all started from a standing REST)
	local shown, fromPose, fadeAt, fadeLen, playing = {}, nil, 0, 0, nil
	-- the Head Doctor's IV stand (clients: looks only, the server keeps it on the fist): body part sizes for its clearance
	local ivSizes, ivState, frameDt, ivScale = nil, {}, 1 / 60, 1
	if motors.IVStand and not (game and game:GetService("RunService"):IsServer()) then
		ivSizes, ivScale = {}, model:GetScale()
		for _, n in BossPose.IVBody do
			local part = model:FindFirstChild(n, true)
			if part and part:IsA("BasePart") then
				ivSizes[n] = part.Size
			end
		end
	end
	local function apply(pose, which: string, anim: string)
		local now = os.clock()
		if which ~= playing then
			playing = which
			fromPose, fadeAt, fadeLen = table.clone(shown), now, FADE[anim] or FADE.Default
		end
		local k = fromPose and math.clamp((now - fadeAt) / fadeLen, 0, 1) or 1
		if k >= 1 then
			fromPose = nil
		else
			k = k * k * (3 - 2 * k)
		end
		for name, cf in pose do
			local m = motors[name]
			if m and m.Parent then
				local from = fromPose and fromPose[name]
				if from then
					cf = from:Lerp(cf, k)
				end
				m.Transform = cf
				shown[name] = cf
			end
		end
		if ivSizes and motors.IVStand.Parent then
			-- after the crossfade: the stand follows the hand as it is SHOWN this frame
			local tf = BossPose.ivSolve(motors, shown, ivSizes, -stand, ivState, frameDt, ivScale)
			if tf then
				motors.IVStand.Transform = tf
			end
		end
	end
	return function(dt: number)
		if not root.Parent then
			return
		end
		frameDt = dt
		local d = ((root.Position - last) * Vector3.new(1, 0, 1)).Magnitude
		last = root.Position
		if root.Anchored then
			d = 0 -- leaping / vaulting: no stride
		end
		local before = ctx.phase
		-- one full left-right stride every style gait.cycle studs (the stance foot slides back under him at what he walks)
		ctx.phase += math.min(d, 3) * rate
		-- a footfall each half stride: the LEFT foot lands at 2k*pi, the right at (2k+1)*pi (loco2's foot paths)
		local k0, k1 = math.floor(before / math.pi), math.floor(ctx.phase / math.pi)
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
			apply(pose, "Death", "Death")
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
			pose._turn = turn -- (the planted feet turn with him)
		end
		BossPose.solve(motors, pose, anim, t)
		apply(pose, anim .. tostring(model:GetAttribute("AnimAt")), anim)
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
	local ground = e.floor + (e.height or up + 0.15) -- (height: a prop that flies level, the Night Guard's baton)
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
