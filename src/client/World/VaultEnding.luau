-- Map 2 END, part 2 (user 2026-12-18 "Go, build it"; shots: assets/design/VaultEnding/SHOTLIST.md): after the vault door
-- (World/VaultCutscene) the first-person walk INTO Map 3's Vault Antechamber (Build/LabZ1, maps/Lab/lab_z1.py), the
-- Subject dropping from the airlock vent, the floor fight, the pistol shot, getting up, the lab beyond the window.
-- Built like Map 1's climb (World/EvacCutscene): the game's own R6 block arms in the player's glove, a real gun model
-- (Patriot, at low ready: diagonal, muzzle down-left), letterbox + vignette + a cold grade, HUD + prompts held, the
-- player's own character hidden, everything local and restored at the end.
-- Timeline (s, from the cut in; the shot list's 6.0):
--   0-0.9 black -> in, already walking inside the bay | 0-9.5 one smooth glide + a continuous left-right scan of the room
--   (the rifle up at ready the whole way, leading the look; slow cold breaths every 4.6 s with the vapour on the exhale;
--   motion blur on the turns; the red lamps pulsing) | 6.8 the rifle torch clicks on (two flickers) by the airlock door |
--   10.2-11.6 stop under the vent: grit falls through the beam, a scrape overhead, the view drifts up to the open vent |
--   (the drop, floor fight, shot, get up, the lab: next slice) | END fade.
-- Studio: workspace attr DevVaultEnd = "play" | "hold:<s>" (plays, freezes at s for stills) | "" stops.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local C = require(script.Parent.EvacCine)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Fx = require(script.Parent.Parent.FX.Fx)
local GloveKit = require(script.Parent.Parent.Combat.GloveKit)
local SleeveKit = require(script.Parent.Parent.Combat.SleeveKit)
local Models = require(script.Parent.Parent.Combat.Models)
local new = require(script.Parent.Parent.UI.New)
local Theme = require(script.Parent.Parent.UI.Theme)
local LabFX = require(script.Parent.LabZ1FX)
local VaultTube = require(script.Parent.VaultTube)
local activeTube: any = nil -- the Specimen Wing centrepiece while the last shot runs (released in the clean-up)
local SubjectDress = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Modules"):WaitForChild("SubjectDress"))

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local rad = math.rad
local ease, easeIn, easeOut, span = C.ease, C.easeIn, C.easeOut, C.span

-- ---------------------------------------------------------------- the set (Build/LabZ1: ANCHOR (0,-46,121))
local F = -46 -- the floor
local EYE = 4.85 -- eye over the floor
local VENT = Vector3.new(1, -28.2, 166) -- the airlock's open vent (lab_z1 VENT, AC -28)
-- the walk (user 2026-12-18: start further in the room, no skip): one smooth glide from inside the bay to the stop under
-- the vent: a steady pace, then a linear slow-down over the last DECEL s (position + speed continuous: nothing jumps)
local Z0, Z1 = 126, 160.6
local WALK_T, DECEL = 10.6, 1.8
local V0 = (Z1 - Z0) / (WALK_T - DECEL / 2)
-- the look: one continuous scan of the room (t, yaw, pitch in degrees; yaw + = left), Catmull-Rom through the keys, then
-- up to the vent: the crates + hook on the left, across to the lockers on the right, ahead into the airlock as the torch
-- clicks, a last check left
local SCAN = {
	{ 0, -10, -5 }, { 1.5, 8, -4 }, { 3.3, 30, -6 }, { 4.4, 23, -4 }, { 6.0, -32, -5 }, { 7.1, -2, -3 }, { 8.4, 10, -4 }, { 9.5, 0, -2 },
}
local T = {
	fadeIn = 1.6, -- (eased: was a linear 0.9 s)
	torch = 6.8, -- the click (flickers to 7.2), as we near the airlock door
	grit = 10.2, scrape = 10.45, lookUp = 10.35, -- the tell
	-- the Subject (user 2026-12-18 "add the zombie dashing into screen"): it bursts the vent, drops in slow motion, lands in
	-- a crouch, looks up, dashes at the lens; hard cut to black on the hit (the floor fight: next slice)
	-- (user 2026-12-18 "as player looks up the zombie is already jumping down the vent ... lands, then repositions body and
	-- lunges"): it drops while the view is still rising; times = SUBJ keys below from burst (contact +0.62, head snap
	-- +1.30, lunge +1.55, hit +1.95)
	-- (user 2026-12-18 "a little bit faster the landing and then the landing to dash ... as zombie dashes player POV
	-- starts going down fast ... zombie is on top then the rest of it all plays out as we planned"): the land -> lunge
	-- runs 0.7x the authored keys (SUBJ_T); the fall starts mid-lunge, the rest (floor, shot, up, the lab) is phase 2
	burst = 10.6, land = 11.22, rise = 11.7, dash = 11.87, fall = 12.0,
	sparkBulb = 0.6, sparkConduit = 5.55, -- (LabZ1FX sources fired on cue so they land in shot)
}
-- slow motion: scene time runs at SLOW.k between a and b (eased in + out over `ramp`), real time elsewhere
local SLOW = { a = 10.75, b = 11.32, k = 0.35, ramp = 0.08 } -- (the drop + the impact)
local SUBJECT_LAND = Vector3.new(1, 0, 166.8) -- (x, -, z) on the floor under the vent
-- The Subject's drop as key poses (s from T.burst; joint x, y, z in degrees, R15: +X shoulder = arm forward/up, +Z =
-- right arm out (left: -Z), +X elbow = bend, +X hip = thigh up, -X knee = bend, -X waist = lean in, +X neck = look up).
-- Every channel is a non-uniform Catmull-Rom through its keys, evaluated every rendered frame (smooth at any rate).
-- Reference (2026-12-18): anticipation before the effort, a lean back before contact, the landing squash deeper and
-- longer the bigger the drop, overlap = limbs on their own timing (keys offset 0.04-0.1 s), never twinned (left and
-- right never share a pose). Beats: 0 out of the vent (right hand still on the lip) | 0.12 lets go | 0.3 airborne,
-- arms flared for balance | 0.5 legs reach for the floor, leaning back | 0.62 contact | 0.74 three-point squash (right
-- hand planted, left arm back) | 0.95 rebound | 1.15-1.3 repositions: weight shifts, it turns square, the head snaps up
-- at us | 1.45 coils | 1.55 lunges, the right arm leading | 1.95 at the lens.
local SUBJ = {
	RightShoulder = { { 0, 172, 0, 14 }, { 0.14, 176, 8, 20 }, { 0.32, 112, 0, 42 }, { 0.5, 44, 0, 26 }, { 0.62, 30, 0, 28 }, { 0.72, 62, 0, 14 }, { 0.95, 46, -4, 12 }, { 1.17, 20, -10, 22 }, { 1.32, 30, 14, 26 }, { 1.45, -24, 0, 34 }, { 1.58, 150, 0, 24 }, { 1.95, 166, 0, 18 } },
	LeftShoulder = { { 0, 118, 0, -30 }, { 0.1, 62, 0, -46 }, { 0.28, 18, 6, -62 }, { 0.47, 72, 0, -34 }, { 0.6, 84, 0, -24 }, { 0.78, -42, 0, -56 }, { 1.0, -18, 0, -44 }, { 1.2, 16, 0, -30 }, { 1.34, 36, -10, -28 }, { 1.47, -36, 0, -30 }, { 1.56, 92, 0, -30 }, { 1.66, 150, 6, -16 }, { 1.95, 160, 10, -24 } },
	RightElbow = { { 0, 38 }, { 0.14, 14 }, { 0.32, 36 }, { 0.5, 24 }, { 0.72, 8 }, { 0.95, 22 }, { 1.17, 36 }, { 1.45, 62 }, { 1.6, 14 }, { 1.95, 10 } },
	LeftElbow = { { 0, 72 }, { 0.12, 50 }, { 0.3, 18 }, { 0.5, 14 }, { 0.78, 32 }, { 1.0, 46 }, { 1.2, 56 }, { 1.47, 72 }, { 1.62, 46 }, { 1.72, 18 }, { 1.95, 14 } },
	RightWrist = { { 0, 30 }, { 0.3, -10 }, { 0.72, 40 }, { 1.0, 20 }, { 1.45, -15 }, { 1.95, 10 } },
	LeftWrist = { { 0, 10 }, { 0.32, 15 }, { 0.78, -20 }, { 1.2, 5 }, { 1.5, -20 }, { 1.95, 12 } },
	RightHip = { { 0, 58 }, { 0.14, 72 }, { 0.32, 56 }, { 0.5, 28 }, { 0.62, 56 }, { 0.74, 102 }, { 0.95, 90 }, { 1.17, 86 }, { 1.45, 102 }, { 1.56, 22 }, { 1.95, 66 } },
	LeftHip = { { 0, 86 }, { 0.16, 96 }, { 0.34, 82 }, { 0.53, 44 }, { 0.64, 60 }, { 0.77, 40 }, { 0.98, 46 }, { 1.2, 72 }, { 1.47, 96 }, { 1.58, 112 }, { 1.95, 40 } },
	RightKnee = { { 0, -82 }, { 0.14, -102 }, { 0.32, -70 }, { 0.5, -30 }, { 0.62, -80 }, { 0.74, -136 }, { 0.95, -120 }, { 1.17, -116 }, { 1.45, -136 }, { 1.56, -22 }, { 1.95, -62 } },
	LeftKnee = { { 0, -100 }, { 0.16, -122 }, { 0.34, -106 }, { 0.53, -56 }, { 0.64, -72 }, { 0.77, -116 }, { 0.98, -110 }, { 1.2, -126 }, { 1.47, -130 }, { 1.58, -62 }, { 1.95, -90 } },
	RightAnkle = { { 0, -20 }, { 0.5, -30 }, { 0.62, 0 }, { 0.74, 22 }, { 1.45, 26 }, { 1.56, -30 }, { 1.95, 0 } },
	LeftAnkle = { { 0, -10 }, { 0.53, -34 }, { 0.66, 4 }, { 0.77, -12 }, { 1.2, 18 }, { 1.5, 24 }, { 1.6, -24 }, { 1.95, 0 } },
	Waist = { { 0, -30, 0, 0 }, { 0.14, -36, 4, 8 }, { 0.32, -20, -8, -5 }, { 0.5, -12, 0, 0 }, { 0.62, -22, 0, 2 }, { 0.74, -32, 4, 6 }, { 0.95, -26, 0, 4 }, { 1.17, -20, 10, -4 }, { 1.32, -22, 4, -2 }, { 1.45, -30, 0, 0 }, { 1.56, -12, -6, 0 }, { 1.95, -22, 0, 0 } },
	Neck = { { 0, -36, 0, 0 }, { 0.14, -26, 10, 0 }, { 0.32, 0, -6, 4 }, { 0.5, 10, 0, 0 }, { 0.64, 4, 0, 0 }, { 0.78, 28, -6, 0 }, { 0.97, 36, 10, 6 }, { 1.17, 38, -8, 12 }, { 1.3, 48, 0, -10 }, { 1.45, 50, 0, -4 }, { 1.58, 34, 0, 0 }, { 1.95, 22, 0, 0 } },
}
-- the root: drop + squash (studs under standing), its pitch (deg, - = pitched forward), its turn off square to us (deg),
-- a shuffle sideways as it repositions (studs, + = its right)
local SUBJ_ROOT = {
	sink = { { 0.62, -0.2 }, { 0.74, -1.7 }, { 0.95, -1.22 }, { 1.17, -1.36 }, { 1.3, -1.26 }, { 1.45, -1.56 }, { 1.55, -1.1 } },
	pitch = { { 0, -34 }, { 0.3, -8 }, { 0.5, 6 }, { 0.62, 0 }, { 0.74, -5 }, { 0.95, -2 }, { 1.17, 0 }, { 1.45, -8 }, { 1.55, -20 }, { 1.95, -28 } },
	yaw = { { 0, 30 }, { 0.74, 26 }, { 0.95, 22 }, { 1.2, 6 }, { 1.32, 0 }, { 1.95, 0 } },
	side = { { 0.62, 0 }, { 0.95, 0 }, { 1.2, -0.38 }, { 1.55, -0.32 } },
}
local SUBJ_LAND, SUBJ_LUNGE = 0.62, 1.55
-- real s after the burst -> the authored key time (contact as authored, then land -> lunge at 0.7x, the lunge at 0.75x)
local function SUBJ_T(k: number): number
	if k <= SUBJ_LAND then
		return k
	elseif k <= 1.27 then
		return SUBJ_LAND + (k - SUBJ_LAND) / 0.7
	end
	return SUBJ_LUNGE + (k - 1.27) / 0.75
end
-- PHASE 2 (s from T.fall; shot list B "DROP" .. "THE LAB"). FALL: the view goes over backwards (0.42 s, accelerating,
-- motion blur, a heavy shake + flash on the floor), the rifle knocked away right (it skids, its torch still on, lighting the
-- fight sideways), the Subject rides us down and pins us. FLOOR: on our back, our left forearm in its chest, the head
-- snapping at us; CLICK / TAP pulls the pistol a bit further each time (never fails: 6 clicks or 5 s), the heart speeds up,
-- the vignette closes. SHOT: the pistol under its jaw, one shot in slow motion, the head bursts into chunks + dark mist to
-- the left (no red), the body slumps right, ringing. UP: shove, roll, get up, grab the rifle (the beam swings across the
-- room). THE LAB: on to the inner door, the Specimen Wing's lights clack on bank by bank, cut to the window: the last banks,
-- then in the nearest tank a Tank Born opens its eyes. Black, thud.
local P2 = { fall = 0.42, floorIn = 0.35, floorMax = 5, clicks = 6, up = 1.4, lab = 3.6 }
-- the Subject pinning us: keys from T.fall (joint x, y, z as SUBJ), then the struggle is procedural round the last key
local SUBJ2 = {
	-- (arms come down onto our shoulders, toward the lens: not spread out to the sides, user 2026-12-18)
	RightShoulder = { { 0, 150, 0, 16 }, { 0.24, 110, 0, 14 }, { 0.42, 70, 0, 7 } },
	LeftShoulder = { { 0, 142, 6, -18 }, { 0.3, 104, 0, -14 }, { 0.47, 76, 0, -5 } },
	RightElbow = { { 0, 12 }, { 0.28, 26 }, { 0.42, 34 } },
	LeftElbow = { { 0, 18 }, { 0.32, 22 }, { 0.47, 28 } },
	RightWrist = { { 0, 10 }, { 0.42, 30 } },
	LeftWrist = { { 0, 0 }, { 0.47, 24 } },
	RightHip = { { 0, 66 }, { 0.3, 72 }, { 0.42, 58 } },
	LeftHip = { { 0, 40 }, { 0.34, 64 }, { 0.48, 52 } },
	RightKnee = { { 0, -62 }, { 0.3, -82 }, { 0.42, -96 } },
	LeftKnee = { { 0, -90 }, { 0.34, -88 }, { 0.48, -104 } },
	RightAnkle = { { 0, 0 }, { 0.42, 20 } },
	LeftAnkle = { { 0, 0 }, { 0.48, 14 } },
	Waist = { { 0, -22, 0, 0 }, { 0.42, -14, 4, 0 } },
	Neck = { { 0, 22, 0, 0 }, { 0.28, 0, 0, 0 }, { 0.44, -26, 0, 0 } },
}
-- the body after the shot (it goes limp as it slumps)
local LIMP = {
	-- (lying on its left side facing us: limbs reach forward along the floor, nothing points down into it)
	RightShoulder = { 62, 0, 6 }, LeftShoulder = { 38, 0, -4 }, RightElbow = { 30 }, LeftElbow = { 14 },
	RightHip = { 46 }, LeftHip = { 22 }, RightKnee = { -58 }, LeftKnee = { -30 }, Waist = { -12, 0, 0 }, Neck = { -18, 0, 6 },
}
-- the Specimen Wing (maps/Lab/lab_z1.py wing(): f = F - 20, tanks at x +-11, z 208.2 + 8k; the window ZE 202, y F+4..F+13)
local WING_F, WING_TOP, WING_Z = F - 20, -20, 208.2
-- the Tank Born: the 2nd tank on the right (x -11; the 1st is straight under the window, the 3rd hides behind the 2nd from
-- the glass), its eyes on the murk's side (r 2.3 < 2.37 < glass 2.5) turned to the window camera WINCAM
local WINCAM = Vector3.new(0.4, F + 6.4, 201.55)
local TANK_C = Vector3.new(-11, F - 20 + 9, 216.2)
local TANK_FACE = ((WINCAM - TANK_C) * Vector3.new(1, 0, 1)).Unit
local TANKBORN = TANK_C + TANK_FACE * 2.37

-- non-uniform Catmull-Rom through keys { t, v... } (channel c = 2, 3, 4), held flat past the ends
local function track(keys: { { number } }, t: number, c: number): number
	local n = #keys
	if t <= keys[1][1] then
		return keys[1][c] or 0
	elseif t >= keys[n][1] then
		return keys[n][c] or 0
	end
	local i = 1
	while keys[i + 1][1] < t do
		i += 1
	end
	local k0, k1 = keys[i], keys[i + 1]
	local km, kp = keys[i - 1], keys[i + 2]
	local t0, t1 = k0[1], k1[1]
	local p0, p1 = k0[c] or 0, k1[c] or 0
	local m0 = if km then ((p1 - (km[c] or 0)) / (t1 - km[1])) else 0
	local m1 = if kp then (((kp[c] or 0) - p0) / (kp[1] - t0)) else 0
	local h = t1 - t0
	local u = (t - t0) / h
	local u2, u3 = u * u, u * u * u
	return (2 * u3 - 3 * u2 + 1) * p0 + (u3 - 2 * u2 + u) * h * m0 + (-2 * u3 + 3 * u2) * p1 + (u3 - u2) * h * m1
end
local STRIDE = 2.3 -- studs a step (user 2026-12-18: longer, slower paces, less bop)
-- the motion (studs, degrees, spring k/c per unit mass). Reference pass (2026-12-18: MW2019 'heft' + Active Idle, Ready or
-- Not low ready, Valve/Opsive bob): a figure-8 (lateral = step rate, vertical 2x), the gun 1.5-2x the head's bob and
-- ~90 deg of the dip behind it, springs at zeta 0.7, sway clamped, step kicks recovering in ~150 ms, the gun pivoting
-- on the chest on a look up (it slides out of frame). Values est., tuned by eye in Play.
local M = {
	speed = 3.5, -- the walk's pace (bob amplitudes are scaled to this)
	headV = 0.04, headH = 0.03, headRoll = 0.4, headNod = 0.25, drift = 0.75, kick = 0.2,
	gunV = 0.06, gunH = 0.06, gunLag = 0.8, gunPitch = 1.2, gunYaw = 1.6, gunRoll = 2.0,
	gunKick = 0.35, gunKickRot = 0.5,
	k = 150, c = 17, inertia = 0.026, -- position spring (w ~12 rad/s, zeta 0.7: c = 2*0.7*sqrt k) + how hard the head's accel throws it
	kr = 160, cr = 18, lagRot = 0.45, maxRot = 5, lead = 0.16, -- (+ the gun LEADS the look by `lead` s: the camera follows the muzzle) -- rotation spring, how far it trails the look, its clamp (deg)
	breathY = 0.022, breathRot = 0.5,
}
-- the rifle at low ready in view space (grip point; angles: pitch, yaw, roll in degrees) + the shoulders the arms run from
-- (placed from the frame: grip at ~(0.5, -0.3) of the screen, the muzzle toward ~(-0.35, -0.6): the gun reads diagonal,
-- its stock out of frame bottom right, the barrel down-left)
local GRIP = Vector3.new(1.3, -0.62, -1.8)
local AIM = Vector3.new(-0.88, -0.22, -0.43)
local ROLL = -10
local RIFLE_SCALE = 1.6 -- (the viewmodel model next to world-size R6 fists: 1.05 made the gloves bigger than the gun)
local R_SHOULDER = Vector3.new(1.45, -2.0, 0.2)
local L_SHOULDER = Vector3.new(-0.7, -2.1, -0.7)
local BREATH = 4.6 -- s a breath: a slow exhale (0-45%), a slow draw in (user: chilled, ice-cold-room breathing)
local EXHALE = 0.45
local BREATH_OFF = 3.7 -- (the first exhale lands at 0.9 s, just after the fade in)
-- ready: the rifle up off low ready, the muzzle where we look (scanning on the glances, up for good once the torch clicks)
local READY_GRIP = Vector3.new(0.62, -0.66, -1.5)
local LOW_GRIP = Vector3.new(0.55, -0.95, -1.25) -- the vault ending's lowered carry after the pick-up
local READY_AIM = Vector3.new(-0.04, -0.05, -1)
local READY_ROLL = -3
-- the hands as the game's viewmodel holds the Patriot (Combat/Viewmodel LEFT.Patriot: palm cupped under the handguard)
local LEFT_OFF = Vector3.new(0.02, -0.14, 0.03)
local LEFT_ROLL = 30

local VaultEnding = {}
local running = false
local holdAt: number? = nil
local stopReq = false -- (the Dev hook's stop: the run ends at its next frame)
local tScene = 0 -- the scene clock (slowed through the drop)

-- ---------------------------------------------------------------- UI: letterbox, vignette (Map 1's), black
local gui = new("ScreenGui", {
	Name = "VaultEnding", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 56,
	ScreenInsets = Enum.ScreenInsets.None, Enabled = false, Parent = player:WaitForChild("PlayerGui"),
})
-- (user 2026-12-18 "fix vignette ... way smoothened out ... too choppy ... darker on outsides"): 12 rings of ~0.1 each
-- read as hard steps; now 40 thin steps, each ring's opacity solved so the stacked darkness follows a smooth curve
-- from nothing at `radius` to near black (EDGE) past the corners
local RINGS, SPREAD, EDGE = 40, 1.0, 0.97
local rings = {}
for i = 1, RINGS do
	local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 1, Parent = gui })
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = f })
	local s = new("UIStroke", { Color = Color3.fromRGB(4, 3, 4), Thickness = 2500, Transparency = 1, Parent = f })
	rings[i] = { f = f, s = s }
end
local function vignette(radius: number, strength: number)
	local half = (gui.AbsoluteSize / 2).Magnitude
	local top = math.clamp(strength * 1.2, 0, EDGE)
	local prev = 0
	for i, r in rings do
		local x = (i - 1) / (RINGS - 1)
		local d = 2 * half * radius * (1 + x * SPREAD)
		r.f.Size = UDim2.fromOffset(d, d)
		-- the darkness outside this ring: eased in (no line at the inner edge), steepest toward the corners
		local want = top * (x * x * (3 - 2 * x)) ^ 1.15
		local a = if prev < 1 then math.clamp(1 - (1 - want) / (1 - prev), 0, 1) else 0
		r.s.Transparency = 1 - a
		prev = want
	end
end
local flashF = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 4, Parent = gui })
-- the CLICK / TAP ring (user 2026-12-18 "a more wow looking design to click that shows the progress ... a circle expanding
-- in it"): a ring, a warm disc that grows inside it with each click, 6 pips round it, a shock ring per click
local RING = 132
local ringBox = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.7), Size = UDim2.fromOffset(RING, RING),
	BackgroundTransparency = 1, ZIndex = 5, Parent = gui,
})
local ringScale = new("UIScale", { Parent = ringBox })
local ringBack = new("Frame", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, ZIndex = 5, Parent = ringBox,
}, { new("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
local ringEdge = new("Frame", {
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 7, Parent = ringBox,
}, { new("UICorner", { CornerRadius = UDim.new(0.5, 0) }), new("UIStroke", { Color = Color3.fromRGB(255, 244, 228), Thickness = 4, Transparency = 1 }) })
local ringFill = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0, 0),
	BackgroundColor3 = Color3.fromRGB(255, 214, 150), BackgroundTransparency = 1, ZIndex = 6, Parent = ringBox,
}, { new("UICorner", { CornerRadius = UDim.new(0.5, 0) }), new("UIGradient", {
	Color = ColorSequence.new(Color3.fromRGB(255, 250, 236), Color3.fromRGB(255, 176, 92)), Rotation = 90,
}) })
local ringShock = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1, ZIndex = 7, Parent = ringBox,
}, { new("UICorner", { CornerRadius = UDim.new(0.5, 0) }), new("UIStroke", { Color = Color3.fromRGB(255, 226, 170), Thickness = 3, Transparency = 1 }) })
local pips = {}
for i = 1, 6 do
	local a = math.rad(-90 + (i - 1) * 60)
	table.insert(pips, new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, math.cos(a) * (RING / 2 + 16), 0.5, math.sin(a) * (RING / 2 + 16)),
		Size = UDim2.fromOffset(11, 11), BackgroundColor3 = Color3.fromRGB(255, 244, 228), BackgroundTransparency = 1, ZIndex = 7, Parent = ringBox,
	}, { new("UICorner", { CornerRadius = UDim.new(0.5, 0) }) }))
end
local hint = new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 26), Size = UDim2.fromOffset(300, 34),
	BackgroundTransparency = 1, Text = "CLICK", TextSize = 28, FontFace = Theme.Font, TextColor3 = Color3.new(1, 1, 1),
	TextTransparency = 1, ZIndex = 7, Parent = ringBox,
}, { new("UIStroke", { Color = Theme.Ink, Thickness = 2, Transparency = 1 }) })
local hintScale = ringScale
local black = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 2, Parent = gui })
local bars = {}
for _, y in { 0, 1 } do
	table.insert(bars, new("Frame", {
		AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.new(1, 0, 0.09, 0),
		BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 3, Parent = gui,
	}))
end

-- ---------------------------------------------------------------- helpers
local function part(name: string, size: Vector3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Transparency = 1
	C.quiet(p, true)
	p.CastShadow = false
	p.Parent = parent
	return p
end

-- the path at t: position + the distance walked (drives the steps)
local function pathAt(t: number): (Vector3, number)
	local tc = math.clamp(t, 0, WALK_T)
	local ta = WALK_T - DECEL
	local d = if tc <= ta then V0 * tc else V0 * ta + V0 * ((tc - ta) - (tc - ta) ^ 2 / (2 * DECEL))
	local z = Z0 + d
	local x = 0.35 * math.sin(d / 11) + 0.3 * d / (Z1 - Z0) -- a gentle drift, ending under the vent
	return Vector3.new(x, F + EYE, z), d
end

-- the scan at t: yaw, pitch (deg), a Catmull-Rom spline through SCAN (velocity continuous: no stop-start)
local function scanAt(t: number): (number, number)
	local n = #SCAN
	if t <= SCAN[1][1] then
		return SCAN[1][2], SCAN[1][3]
	elseif t >= SCAN[n][1] then
		return SCAN[n][2], SCAN[n][3]
	end
	local i = 1
	while SCAN[i + 1][1] <= t do
		i += 1
	end
	local a, b = SCAN[i], SCAN[i + 1]
	local p0, p3 = SCAN[i - 1], SCAN[i + 2]
	local h = b[1] - a[1]
	local u = (t - a[1]) / h
	local u2, u3 = u * u, u * u * u
	local out = {}
	for k = 2, 3 do
		local m0 = if p0 then (b[k] - p0[k]) / (b[1] - p0[1]) else 0
		local m1 = if p3 then (p3[k] - a[k]) / (p3[1] - a[1]) else 0
		out[k] = (2 * u3 - 3 * u2 + 1) * a[k] + (u3 - 2 * u2 + u) * h * m0 + (-2 * u3 + 3 * u2) * b[k] + (u3 - u2) * h * m1
	end
	return out[2], out[3]
end

local function gloveOf(key: string?)
	local Market = require(ReplicatedStorage.Shared.Config.Market)
	return Market.GloveByKey[key or ""] or Market.GloveByKey[Market.DefaultGlove]
end

-- the R6 block arms in the player's glove + sleeve (Map 1's climb arms): fist + sleeve, placed by the fist + dir (from the
-- fist back up the arm, toward the shoulder) + the back of the hand
local function blockArms(folder: Instance)
	local clothCol, clothMat = Color3.fromRGB(70, 74, 60), Enum.Material.Fabric
	local ok, Viewmodel = pcall(require, script.Parent.Parent.Combat.Viewmodel)
	local src = ok and Viewmodel and (Viewmodel :: any).arms
	local cloth = src and src:FindFirstChild("Sleeve", true)
	if cloth and cloth:IsA("BasePart") then
		clothCol, clothMat = cloth.Color, cloth.Material
	end
	local W6, END6, REACH = 0.36, 0.38, 2.5
	local out = {}
	for _, side in { "RightArm", "LeftArm" } do
		local function blk(name: string, size: Vector3): BasePart
			local q = Instance.new("Part")
			q.Name = name
			q.Size = size
			q.Color, q.Material = clothCol, clothMat
			C.quiet(q, true)
			q.CastShadow = false
			q.CFrame = CFrame.new(0, -500, 0)
			return q
		end
		local fist = blk(side .. "Glove", Vector3.new(W6, W6, END6))
		fist:SetAttribute("GloveTip", -Vector3.zAxis)
		fist:SetAttribute("GloveBack", Vector3.yAxis)
		fist:SetAttribute("GloveLeft", side == "LeftArm")
		fist:SetAttribute("GloveArm", W6)
		fist.Parent = folder
		GloveKit.wear(fist, gloveOf(player:GetAttribute("Gloves")))
		local sleeve = blk(side .. "Sleeve", Vector3.new(W6, W6, REACH - END6 / 2))
		sleeve.Parent = folder
		SleeveKit.block(sleeve, -1)
		local parts, offs = { fist, sleeve }, { CFrame.identity, CFrame.new(0, 0, END6 / 2 + sleeve.Size.Z / 2 - 0.02) }
		for _, d in fist:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(parts, d)
				table.insert(offs, fist.CFrame:ToObjectSpace(d.CFrame))
			end
		end
		out[side] = { parts = parts, offs = offs, cfs = table.create(#parts) }
	end
	return function(side: string, at: Vector3?, dir: Vector3?, up: Vector3?)
		local bk = out[side]
		local cf = if at and dir then CFrame.lookAt(at, at - dir, up or Vector3.yAxis) else CFrame.new(0, -500, 0)
		for i, off in bk.offs do
			bk.cfs[i] = cf * off
		end
		workspace:BulkMoveTo(bk.parts, bk.cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- a gun model as a rigid body moved by one CFrame (its grip attachment), every part anchored, no shadow
local function rigidGun(name: string, folder: Instance, scale: number)
	local m = Models.weapon(name)
	pcall(function()
		m:ScaleTo(scale)
	end)
	C.strip(m)
	local grip = m:FindFirstChild("Grip", true) :: Attachment?
	local base = (grip and grip.WorldCFrame) or m:GetPivot()
	local function attOff(n: string): CFrame?
		local a = m:FindFirstChild(n, true) :: Attachment?
		return a and base:ToObjectSpace(a.WorldCFrame)
	end
	local parts, offs = {}, {}
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			C.quiet(d, true)
			d.CastShadow = false
			table.insert(parts, d)
			table.insert(offs, base:ToObjectSpace(d.CFrame))
		end
	end
	m.Parent = folder
	local cfs = table.create(#parts)
	-- no Muzzle attachment (the Pistol): the front-most part's nose along the grip's -Z
	local front, fy = 0, 0
	for i, off in offs do
		local z = -off.Position.Z + parts[i].Size.Z / 2
		if z > front then
			front, fy = z, off.Position.Y
		end
	end
	return {
		model = m,
		left = attOff("LeftGrip"), muzzle = attOff("Muzzle") or CFrame.new(0, fy, -front),
		place = function(gripCf: CFrame)
			for i, off in offs do
				cfs[i] = gripCf * off
			end
			workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end,
	}
end

-- ---------------------------------------------------------------- the play
local function play()
	if running then
		return
	end
	running = true
	local folder = Instance.new("Folder")
	folder.Name = "VaultEnding"
	folder.Parent = Fx.folder
	local conns = {}
	local release: (() -> ())? = nil
	local lit = {} -- [Light] = { Brightness, Color }
	local hiddenChar = {}
	local faded = {} -- [Decal] = its Transparency
	local stopped = {} -- [ParticleEmitter] = its Rate
	local cc, blur
	local loops = {}
	local function body()
		player:SetAttribute("CamOverride", true)
		ProximityPromptService.Enabled = false
		C.controls(false)
		release = C.holdGuis(gui)
		gui.Enabled = true
		black.BackgroundTransparency = 0
		vignette(0.62, 0.75)
		local char = player.Character
		if char then
			for _, d in char:GetDescendants() do
				if d:IsA("BasePart") or d:IsA("Decal") then
					hiddenChar[d] = d.LocalTransparencyModifier
				end
			end
		end
		-- the grade: cold + hard, a breath blur
		cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "VaultEndingGrade"
		cc.TintColor, cc.Saturation, cc.Contrast, cc.Brightness = Color3.fromRGB(226, 232, 255), -0.22, 0.2, -0.02
		cc.Parent = Lighting
		blur = Instance.new("BlurEffect")
		blur.Name = "VaultEndingBlur"
		blur.Size = 0
		blur.Parent = Lighting
		-- the room's lamps: fills down (dark), reds pulse
		local lab = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Level1")
		lab = lab and lab:FindFirstChild("LabZ1", true)
		if lab then
			for _, l in lab:GetDescendants() do
				if l:IsA("Light") then
					lit[l] = { l.Brightness, l.Color }
				elseif l:IsA("Decal") and l.Parent and l.Parent:IsA("BasePart") and math.abs(l.Parent.CFrame.LookVector.Y) > 0.9 then
					-- the floor stains read as blood under the pulsing red (lessons/vfx): fainter while we own the light
					faded[l] = l.Transparency
					l.Transparency = 1 - (1 - l.Transparency) * 0.4
				end
			end
		end
		-- the room's ambient dust reads as snow this close to the lens: off while we play (the torch has its own motes)
		local fx = Fx.folder:FindFirstChild("LabZ1FX") or workspace:FindFirstChild("LabZ1FX", true)
		local dust = fx and fx:FindFirstChild("Dust")
		if dust then
			for _, e in dust:GetDescendants() do
				if e:IsA("ParticleEmitter") then -- (Rate, not Enabled: LabZ1FX toggles Enabled with its culling)
					stopped[e] = e.Rate
					e.Rate = 0
					e:Clear()
				end
			end
		end

		-- the rifle (low ready) + the arms on it
		local rifle = rigidGun("Patriot", folder, workspace:GetAttribute("VEScale") or RIFLE_SCALE)
		local placeArm = blockArms(folder)
		-- the Subject: Map 3's hazmat zombie (its baked model, Build/LabKit; until a place has it baked: Modules/SubjectDress
		-- over the Runner body), posable, hidden in the vent
		local subject
		do
			local zs = ReplicatedStorage:FindFirstChild("Models") and ReplicatedStorage.Models:FindFirstChild("Zombies")
			local own = zs and zs:FindFirstChild("SubjectZombie")
			local base = own or (zs and (zs:FindFirstChild("Runner") or zs:FindFirstChild("Feral")))
			if base and base:IsA("Model") then
				local body = base:Clone()
				if not own then
					SubjectDress.apply(body)
				end
				subject = C.posable(body, "Subject")
				body:Destroy()
			end
			if subject then
				subject.model.Parent = folder
				subject.root.CFrame = CFrame.new(0, -500, 0)
				local head = subject.head
				if head then
					local g = Instance.new("PointLight") -- the eyes throw a little green on the visor + the hood
					g.Color, g.Range, g.Brightness, g.Shadows = Color3.fromRGB(150, 255, 90), 4, 1.6, false
					g.Parent = head
				end
			end
		end
		-- the subject's root at scene time tt (+ its phase): in the vent, falling, crouched, dashing at the lens
		local lift = subject and subject.lift or 3.1
		local function subjectAt(tt: number, camPos: Vector3): (CFrame?, string)
			local land = Vector3.new(SUBJECT_LAND.X, F + lift, SUBJECT_LAND.Z)
			local face = Vector3.new(camPos.X, land.Y, camPos.Z)
			local k = tt - T.burst
			if k < 0 then
				return nil, "hidden"
			end
			k = SUBJ_T(k)
			local pitch, yaw = rad(track(SUBJ_ROOT.pitch, k, 2)), rad(track(SUBJ_ROOT.yaw, k, 2))
			local p
			if k < SUBJ_LAND then
				-- out of the vent and down: a push-off, then gravity (y eases in: 0.1 u + 0.9 u^2), to just above the floor
				local u = k / SUBJ_LAND
				local top = Vector3.new(VENT.X, VENT.Y - lift * 0.45, VENT.Z)
				local to = land + Vector3.new(0, -0.2, 0)
				p = Vector3.new(top.X + (to.X - top.X) * u, top.Y + (to.Y - top.Y) * (0.1 * u + 0.9 * u * u), top.Z + (to.Z - top.Z) * u)
			else
				local sq = CFrame.lookAt(land, face)
				p = (sq * CFrame.new(track(SUBJ_ROOT.side, k, 2), track(SUBJ_ROOT.sink, k, 2), 0)).Position
				if k > SUBJ_LUNGE then
					-- the lunge: low and fast at the lens, a short leap up off the coil
					local u = math.clamp((k - SUBJ_LUNGE) / 0.4, 0, 1)
					local to = camPos + (land - camPos).Unit * 1.9 -- (the visor stops ~1.6 off the lens: it fills the frame, no clipping)
					local flat = p:Lerp(Vector3.new(to.X, p.Y, to.Z), easeIn(u) * 0.55 + u * 0.45)
					p = flat + Vector3.new(0, (land.Y - 0.3 - p.Y) * ease(math.min(u * 2.2, 1)) + 0.9 * math.sin(u * math.pi * 0.6) * u, 0)
				end
			end
			local cf = CFrame.lookAt(p, Vector3.new(face.X, p.Y, face.Z)) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
			return cf, if k < SUBJ_LAND then "fall" elseif k < SUBJ_LUNGE then "crouch" else "dash"
		end
		local function subjectHead(tt: number, camPos: Vector3): Vector3?
			local cf = subjectAt(tt, camPos)
			return cf and (cf * CFrame.new(0, 1.3, -0.3)).Position
		end
		-- the torch: a host part off the rifle's front, a spot + its glow
		local torchHost = part("Torch", Vector3.one * 0.1, folder)
		local spot = Instance.new("SpotLight")
		spot.Angle, spot.Range, spot.Brightness, spot.Shadows = 52, 48, 0, true
		spot.Color = Color3.fromRGB(255, 240, 214)
		spot.Face = Enum.NormalId.Front
		spot.Parent = torchHost
		local spill = Instance.new("PointLight") -- the torch's own spill round the gun (the hands read in the dark)
		spill.Range, spill.Brightness, spill.Color, spill.Shadows = 5, 0, Color3.fromRGB(255, 236, 205), false
		spill.Parent = torchHost
		-- a soft cool fill on the hands only (range 3, no shadow): under the red alarm the gloves went black on the gun
		local handFill = Instance.new("PointLight")
		handFill.Range, handFill.Brightness, handFill.Color, handFill.Shadows = 3, 0.9, Color3.fromRGB(205, 215, 235), false
		local handHost = part("HandFill", Vector3.one * 0.1, folder)
		handFill.Parent = handHost
		-- dust that only shows in the beam (LightInfluence 1: unlit = unseen)
		local motesHost = part("Motes", Vector3.new(9, 6, 14), folder)
		local motes = Fx.emitter({
			Texture = "rbxassetid://74722404292384", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random,
			LightEmission = 0, LightInfluence = 1, Brightness = 2.2, Color = ColorSequence.new(Color3.fromRGB(235, 230, 220)),
			Size = NumberSequence.new(0.05, 0.035), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.35), NumberSequenceKeypoint.new(1, 1) }),
			Lifetime = NumberRange.new(4, 6), Rate = 0, Speed = NumberRange.new(0.1, 0.3), SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -0.05, 0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-30, 30),
			Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		})
		motes.Parent = motesHost
		-- the breath (cold vapour off the mouth; LightInfluence low: lesson vfx cold vapour <= 0.15)
		local mouth = part("Breath", Vector3.one * 0.1, folder)
		local breath = Fx.emitter({
			Texture = "rbxassetid://80766095500800", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random,
			LightEmission = 0.25, LightInfluence = 0.12, Color = ColorSequence.new(Color3.fromRGB(220, 228, 240)),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22), NumberSequenceKeypoint.new(1, 1.3) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.5), NumberSequenceKeypoint.new(1, 1) }),
			Lifetime = NumberRange.new(1.8, 2.6), Rate = 0, Speed = NumberRange.new(0.9, 1.4), SpreadAngle = Vector2.new(12, 8),
			Drag = 0.5, Acceleration = Vector3.new(0, 0.25, 0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40),
			EmissionDirection = Enum.NormalId.Front,
		})
		breath.Parent = mouth
		-- grit out of the vent (lit by the torch)
		local gritHost = part("Grit", Vector3.new(2.2, 0.2, 2.2), folder)
		gritHost.CFrame = CFrame.new(VENT - Vector3.new(0, 0.3, 0))
		local grit = Fx.emitter({
			Texture = "rbxassetid://74722404292384", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random,
			LightInfluence = 1, Brightness = 1.6, Color = ColorSequence.new(Color3.fromRGB(190, 180, 165)),
			Size = NumberSequence.new(0.09, 0.06), Transparency = NumberSequence.new(0.1, 0.5),
			Lifetime = NumberRange.new(1.2, 1.8), Rate = 0, Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(25, 25),
			EmissionDirection = Enum.NormalId.Bottom, Acceleration = Vector3.new(0, -26, 0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200),
			Shape = Enum.ParticleEmitterShape.Box,
		})
		grit.Parent = gritHost

		-- sound beds
		for _, k in { "RoomTone", "AsylumAir" } do
			local s = Sfx.play(k)
			if s then
				s.Looped = true
				table.insert(loops, s)
			end
		end

		local t0 = os.clock()
		tScene = 0
		local fired = {}
		local function once(key: string, at: number, t: number, fn: () -> ())
			if t >= at and not fired[key] then
				fired[key] = true
				fn()
			end
		end
		local lastStep, lastBreath = 0, -1
		local gunO, gunV = Vector3.zero, Vector3.zero -- the rifle's spring offset (view space) + its velocity
		local gunA, gunAV = Vector3.zero, Vector3.zero -- its spring rotation (pitch, yaw, roll rad) + angular velocity
		local kick = 0
		local lastCamPos: Vector3?, lastCamVel: Vector3? = nil, nil
		local lastLook: Vector3? = nil
		local lastLook2: Vector3? = nil
		local mblur = 0
		local torchOn = 0
		local frozen: number? = nil
		local phase2: (number, number, number) -> ()
		local lastCamCf: CFrame = camera.CFrame
		local lastGrip: CFrame = CFrame.identity
		local shotAt: number? = nil
		local finished = false

		-- ================================================================ PHASE 2 (see P2 at the top)
		local p2: any = nil -- set on its first frame
		local clicks, pull = 0, 0
		local shockAge, ringAlpha, doneAge = 9, 1, -1
		local fovKick = 0
		local pistolCf = CFrame.new(0, -500, 0)
		local floorEnd: number? = nil
		local push, pushV = 0, 0
		local nextHeart = 0
		local shake2 = 0
		local headSet: { BasePart } = {}
		local chunks = {}
		local pistol = rigidGun("Pistol", folder, workspace:GetAttribute("VEScale") or RIFLE_SCALE)
		pistol.place(CFrame.new(0, -500, 0))
		-- a faint cold fill on its face from below (the floor torch's bounce), else it's a black shape
		local faceFill = Instance.new("PointLight")
		faceFill.Color, faceFill.Range, faceFill.Brightness, faceFill.Shadows = Color3.fromRGB(190, 205, 225), 7, 0, false
		local fillHost = part("FaceFill", Vector3.one * 0.1, folder)
		faceFill.Parent = fillHost
		local flashPart = part("MuzzleFlash", Vector3.one * 0.7, folder)
		flashPart.Shape = Enum.PartType.Ball
		flashPart.Material = Enum.Material.Neon
		flashPart.Color = Color3.fromRGB(255, 226, 170)
		local flashLight = Instance.new("PointLight")
		flashLight.Color, flashLight.Range, flashLight.Brightness, flashLight.Shadows = Color3.fromRGB(255, 214, 160), 16, 0, false
		flashLight.Parent = flashPart
		local mistHost = part("Mist", Vector3.one * 0.1, folder)
		local mist = Fx.emitter({
			Color = ColorSequence.new(Color3.fromRGB(110, 22, 18), Color3.fromRGB(40, 30, 28)), LightInfluence = 0.4,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 3.6) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) }),
			Lifetime = NumberRange.new(0.9, 1.7), Speed = NumberRange.new(5, 12), SpreadAngle = Vector2.new(38, 38), Drag = 3,
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60), Rate = 0, EmissionDirection = Enum.NormalId.Right,
		})
		mist.Parent = mistHost
		-- the Specimen Wing's light banks (dark until they clack on) + the Tank Born's eyes
		local banks = {}
		for k = 0, 5 do
			local z = WING_Z + 8 * k
			local bar = part("WingBank", Vector3.new(5, 0.25, 0.7), folder)
			bar.Transparency = 0
			bar.Material = Enum.Material.SmoothPlastic
			bar.Color = Color3.fromRGB(40, 42, 44)
			bar.CFrame = CFrame.new(0, WING_TOP - 1.2, z)
			local sl = Instance.new("SpotLight")
			sl.Face, sl.Angle, sl.Range, sl.Brightness, sl.Shadows = Enum.NormalId.Bottom, 130, 52, 0, false
			sl.Color = Color3.fromRGB(226, 236, 255)
			sl.Parent = bar
			banks[k] = { bar = bar, light = sl }
		end
		local eyes = {}
		for _, dx in { -0.36, 0.36 } do
			local e = part("TankBornEye", Vector3.new(0.42, 0.16, 0.04), folder)
			e.Transparency = 1
			e.Material = Enum.Material.Neon
			e.Color = Color3.fromRGB(170, 255, 110)
			local side = TANK_FACE:Cross(Vector3.yAxis)
			e.CFrame = CFrame.lookAt(TANKBORN + side * dx, TANKBORN + side * dx + TANK_FACE)
			table.insert(eyes, e)
		end
		local shape = part("TankBornShape", Vector3.new(1.5, 3.4, 0.03), folder) -- a dark shape pressed in the murk
		shape.Color, shape.Material = Color3.fromRGB(26, 30, 28), Enum.Material.SmoothPlastic
		shape.CFrame = CFrame.lookAt(TANKBORN + Vector3.new(0, -0.9, 0) - TANK_FACE * 0.02, TANKBORN + Vector3.new(0, -0.9, 0) + TANK_FACE)
		local eyeLight = Instance.new("PointLight")
		eyeLight.Color, eyeLight.Range, eyeLight.Brightness, eyeLight.Shadows = Color3.fromRGB(170, 255, 110), 7, 0, false
		eyeLight.Parent = eyes[1]

		-- CLICK / TAP while pinned
		table.insert(conns, UserInputService.InputBegan:Connect(function(input)
			if not p2 or floorEnd or not p2.floorAt or tScene < p2.floorAt or holdAt then -- (dev holds: time only, repeatable)
				return
			end
			local u = input.UserInputType
			if u == Enum.UserInputType.MouseButton1 or u == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.ButtonR2
				or input.KeyCode == Enum.KeyCode.ButtonA or input.KeyCode == Enum.KeyCode.Space then
				clicks += 1
				pushV += 3.2
				shake2 += 0.35
				hintScale.Scale = 1.14
				shockAge = 0
				local g = Sfx.play("BodyHit")
				if g then
					g.Volume *= 0.5
				end
			end
		end))

		-- the head's own parts (everything welded on past the neck), for the burst
		local function collectHead()
			local head = subject.head
			if not head then
				return
			end
			local body = {}
			for _, j in subject.model:GetDescendants() do
				if j:IsA("Motor6D") then
					body[j.Part0 :: BasePart] = true
					body[j.Part1 :: BasePart] = true
				end
			end
			local adj = {}
			local function link(a: BasePart?, b: BasePart?)
				if a and b then
					adj[a] = adj[a] or {}
					adj[b] = adj[b] or {}
					table.insert(adj[a], b)
					table.insert(adj[b], a)
				end
			end
			for _, j in subject.model:GetDescendants() do
				if (j:IsA("JointInstance") and j.Name ~= "Neck" and not j:IsA("Motor6D")) or j:IsA("WeldConstraint") then
					link((j :: any).Part0, (j :: any).Part1)
				end
			end
			local seen, q = { [head] = true }, { head }
			while #q > 0 do
				local p = table.remove(q) :: BasePart
				table.insert(headSet, p)
				for _, n in adj[p] or {} do
					if not seen[n] and (not body[n] or n == head) then
						seen[n] = true
						table.insert(q, n)
					end
				end
			end
		end

		local function jointsFrom(tab, k: number, extra: ((string, number, number, number) -> (number, number, number))?)
			for name, keys in tab do
				local j = subject.joints[name]
				if j then
					local x, y, z = track(keys, k, 2), track(keys, k, 3), track(keys, k, 4)
					if extra then
						x, y, z = extra(name, x, y, z)
					end
					j.Transform = CFrame.Angles(rad(x), rad(y), rad(z))
				end
			end
		end

		local function armsOnGun(camCf: CFrame, gripCf: CFrame)
			local sc: number = workspace:GetAttribute("VEScale") or RIFLE_SCALE
			local rShoulder = camCf * R_SHOULDER
			local lShoulder = camCf * L_SHOULDER
			local rAt = gripCf * Vector3.new(0, -0.08 * sc, 0.02 * sc)
			local lAt = gripCf * ((rifle.left or CFrame.new(0, 0.09 * sc, -0.62 * sc)).Position + LEFT_OFF * sc)
			local lr = rad(LEFT_ROLL)
			placeArm("RightArm", rAt, (rShoulder - rAt).Unit, gripCf.RightVector)
			placeArm("LeftArm", lAt, (lShoulder - lAt).Unit, -gripCf.UpVector * math.cos(lr) - gripCf.RightVector * math.sin(lr))
		end

		-- every arm in phase 2 goes through here (user 2026-12-18 "arms glitch when trying to pick up ... natural and 60fps"):
		-- hand + shoulder points ride a critically damped spring and the up vector eases, so switching from one pose source
		-- to another (floor fight -> getting up -> grab -> walk) can never pop. smooth=false snaps (the pistol hand)
		-- every phase-2 arm goes through here (user 2026-12-18 "arms glitch when trying to pick up ... natural and 60fps"):
		-- the hand sits EXACTLY on its target (a spring lagged off the grip while the rifle moved); when the target jumps
		-- (a pose source switch), the old place is kept as an offset that fades out (~0.15 s), so nothing ever pops. The
		-- up vector eases. smooth=false snaps (the pistol hand)
		local armState = {}
		local function arm(side: string, at: Vector3?, shoulder: Vector3, up: Vector3, smooth: boolean, dt: number)
			if not at then
				armState[side] = nil
				placeArm(side, nil)
				return
			end
			local st = armState[side]
			local h = math.min(dt, 1 / 30)
			if not st or not smooth then
				st = { off = Vector3.zero, last = at, u = up }
				armState[side] = st
			else
				if (at - st.last).Magnitude > 0.3 then
					st.off += st.last - at
				end
				st.off *= math.exp(-h * 14)
				st.last = at
				local nu = st.u:Lerp(up, 1 - math.exp(-h * 24))
				st.u = if nu.Magnitude > 1e-3 then nu.Unit else up
			end
			local p = at + st.off
			placeArm(side, p, (shoulder - p).Unit, st.u)
		end

		local function torchFrom(gripCf: CFrame, aim: Vector3)
			local front = if rifle.muzzle then (gripCf * rifle.muzzle).Position else gripCf * Vector3.new(0, 0.1, -1.8)
			torchHost.CFrame = CFrame.lookAt(front - gripCf.LookVector * 0.3, front + aim)
			spot.Brightness, spill.Brightness = 4.2, 0.5
		end

		phase2 = function(t: number, dt: number, sdt: number)
			local f = t - T.fall
			if not p2 then
				local eye0 = lastCamCf.Position
				local eye = Vector3.new(eye0.X - 0.15, F + 0.95, eye0.Z - 1.7)
				local pinPos = eye + Vector3.new(0.15, 3.1, 2.3) -- (user: "too close": its head ~3 off the lens) -- (its root over our chest: the head ~2 over the lens)
				p2 = {
					cam0 = lastCamCf, grip0 = lastGrip, subj0 = subject.root.CFrame, eye = eye,
					pin = CFrame.lookAt(pinPos, pinPos - Vector3.zAxis) * CFrame.Angles(rad(-66), 0, 0), -- (face down at us, propped on its arms)
					rifleEnd = CFrame.lookAt(eye + Vector3.new(-3.7, 0.22 - 0.95, 3.4), eye + Vector3.new(-3.2, 0.22 - 0.95, 4.4)) * CFrame.Angles(0, 0, rad(88)),
					floorAt = T.fall + P2.fall + P2.floorIn,
				}
				collectHead()
				breath.Rate = 0
				local hh = Sfx.play("MeleeWhooshHeavy")
				if hh then
					hh.PlaybackSpeed *= 0.8
				end
			end
			local E: Vector3 = p2.eye
			if holdAt then
				folder:SetAttribute("Dbg", ("pull %.2f clicks %d shot %s"):format(pull, clicks, tostring(shotAt)))
			end
			local land = T.fall + P2.fall
			local camCf: CFrame
			local head = subject.head :: BasePart
			-- ---- FLOOR progress (clicks or time; never fails)
			local floorAt = p2.floorAt
			if not floorEnd then
				local want = math.max(clicks / P2.clicks, span(t, floorAt, floorAt + P2.floorMax))
				pull += (want - pull) * math.min(1, sdt * 7)
				if pull > 0.985 and t > floorAt then
					floorEnd = t
					shotAt = t + 0.5 -- (the draw, in slow-mo)
				end
			end
			local shot = shotAt
			local U0 = if shot then shot + P2.up else math.huge
			local L0 = U0 + P2.lab
			-- ---- the camera
			local roll = 0
			if t < U0 then
				local u = span(t, T.fall, land)
				local eyeNow = p2.cam0.Position:Lerp(E, u * u) + Vector3.new(0, 0, -0.6 * math.sin(u * math.pi))
				-- looking: at its head the whole way down (up hint goes from the sky to our own head's direction, -Z)
				local tgt = head.Position
				if shot and t > shot + 0.05 then -- after the shot: up at where it was, then after the body
					tgt = tgt:Lerp(E + Vector3.new(-1.6, 1.6, 2.2), ease(span(t, shot + 0.05, shot + 0.9)))
				end
				local upHint = Vector3.yAxis:Lerp(-Vector3.zAxis, ease(u)).Unit
				local lying = CFrame.lookAt(eyeNow, tgt, upHint)
				camCf = if u < 1 then p2.cam0.Rotation:Lerp(lying.Rotation, ease(math.min(u * 1.4, 1))) + eyeNow else lying
				-- the bounce off the floor, the struggle's sway
				local b = t - land
				if b > 0 then
					camCf += Vector3.new(0, 0.16 * math.exp(-b * 10) * math.sin(b * 38), 0)
					camCf *= CFrame.Angles((math.noise(t * 1.7, 3.3)) * rad(2.5), (math.noise(t * 1.5, 7.7)) * rad(3), 0)
				end
				-- motion blur through the fall, a pop on the floor
				blur.Size = 14 * math.sin(math.pi * u) * (if u < 1 then 1 else 0) + 9 * math.exp(-math.max(b, 0) * 5) * (if b > 0 then 1 else 0)
				camera.FieldOfView = 64 + 14 * ease(u)
			else
				-- UP: shove, roll left onto a hand, knees, stand, the rifle on the floor to the right, grab it, look ahead
				local k = t - U0
				local R0 = p2.rifleEnd.Position
				local P = {
					{ 0, 0, 0, 0 }, { 0.35, 0.25, 0.15, 0.1 }, { 0.8, 0.7, 0.5, 0.4 }, { 1.3, 0.8, 2.2, 0.9 }, { 1.9, 0.4, 3.9, 1.4 },
					{ 2.4, -0.6, 3.6, 2.0 }, { 2.8, -1.2, 2.9, 2.4 }, { 3.4, -1.0, 3.9, 2.6 },
				}
				local L = {
					{ 0, 0, 5, 1.2 }, { 0.35, -2.5, 1.5, 2.0 }, { 0.8, 2.5, -0.6, 1.5 }, { 1.3, 0.5, 0.6, 6 }, { 1.9, -3, 0.8, 5 },
					{ 2.4, R0.X - E.X, R0.Y - E.Y, R0.Z - E.Z }, { 2.8, R0.X - E.X, R0.Y - E.Y + 0.3, R0.Z - E.Z }, { 3.4, -1, 3.4, 12 },
				}
				local ROLL = { { 0, 0 }, { 0.45, 6 }, { 0.8, -18 }, { 1.3, -5 }, { 1.9, 0 } }
				local pos = E + Vector3.new(track(P, k, 2), track(P, k, 3), track(P, k, 4))
				local tgt = E + Vector3.new(track(L, k, 2), track(L, k, 3), track(L, k, 4))
				if t >= L0 then
					-- THE LAB: on toward the inner door, then (through black) at the window
					local l = t - L0
					if l < 2.5 then
						local w = ease(span(l, 0, 2.5))
						local from = E + Vector3.new(-1.0, 3.9, 2.6)
						pos = from:Lerp(Vector3.new(0, F + EYE, 171), w)
						local wk = ease(span(l, 0, 0.6)) * (1 - ease(span(l, 1.9, 2.4))) -- (steps ease in and out)
						pos += Vector3.new(math.sin(l * 5.2) * 0.03, (math.cos(l * 10.4) - 1) * 0.03, 0) * wk
						tgt = tgt:Lerp(Vector3.new(0, F + 4.2, 202), ease(span(l, 0, 0.9)))
					else
						local hd: Vector3 = if activeTube then activeTube.head else Vector3.new(0, -36, 227)
						local lk = { { 2.5, 0, -47, 227 }, { 3.8, 0, -41, 227 }, { 4.6, hd.X, hd.Y, hd.Z } }
						pos = WINCAM + Vector3.new(0, 0, 0.12 * ease(span(l, 5.4, 7.3)))
						tgt = Vector3.new(track(lk, l, 2), track(lk, l, 3), track(lk, l, 4))
					end
				end
				local upHint = (-Vector3.zAxis):Lerp(Vector3.yAxis, ease(span(k, 0.3, 1.3))).Unit
				roll = track(ROLL, k, 2)
				camCf = CFrame.lookAt(pos, tgt, upHint) * CFrame.Angles(0, 0, rad(roll))
				camCf *= CFrame.Angles(math.noise(t * 0.6, 3) * rad(0.6), math.noise(t * 0.5, 9) * rad(0.7), 0)
				blur.Size = math.max(0, blur.Size - dt * 20)
				-- two pushes: onto the glass (the eyes come through), then onto it (its outline)
				camera.FieldOfView = 70 - (if t >= L0 + 2.5 then 18 * ease(span(t, L0 + 2.7, L0 + 4.6)) + 22 * ease(span(t, L0 + 5.4, L0 + 7.3)) else 0)
					- (if activeTube then 7 * activeTube.punch else 0) -- (the wake: a hard punch-in)
			end
			-- shakes: the floor, each click, the shot
			if t >= land then
				shake2 = math.max(shake2, 0)
			end
			once("thud", land, t, function()
				shake2 += 1.7
				flashF.BackgroundTransparency = 0.35
				Sfx.play("HeavyImpact")
				Sfx.play("BodyThud")
				Sfx.play("LowHeart")
				local s2 = Sfx.play("EarRing")
				if s2 then
					s2.Volume *= 0.45
				end
				for _, s in loops do
					s.Volume *= 0.3
				end
			end)
			shake2 *= math.exp(-dt * 6)
			if shake2 > 0.01 then
				camCf *= CFrame.Angles(math.noise(t * 23, 1.7) * rad(2.4) * shake2, math.noise(t * 21, 5.3) * rad(2.4) * shake2, math.noise(t * 19, 9.1) * rad(1.4) * shake2)
			end
			flashF.BackgroundTransparency = math.min(1, flashF.BackgroundTransparency + dt * 5)
			camera.CameraType = Enum.CameraType.Scriptable
			camera.CFrame = camCf
			camera.FieldOfView += fovKick
			fovKick *= math.exp(-dt * 4)
			fillHost.CFrame = camCf * CFrame.new(-0.8, -1.2, 0.4)
			faceFill.Brightness = if t < U0 then 0.9 * span(t, T.fall, land) else 0

			if shot and not p2.atShot and t >= shot - 0.02 then
				p2.pinAtShot = subject.root.CFrame
				p2.jawAtShot = head.CFrame * Vector3.new(0, -0.95, -0.25)
				p2.faceAtShot = head.CFrame * Vector3.new(0, -0.25, -0.75)
				p2.headAtShot = head.Position
				local at = {}
				for name in LIMP do
					local j = subject.joints[name]
					if j then
						local x, y, z = j.Transform:ToEulerAnglesXYZ()
						at[name] = { math.deg(x), math.deg(y), math.deg(z) }
					end
				end
				p2.atShot = at
			end
			-- ---- the Subject
			local pinNow: CFrame = p2.pin
			push += pushV * sdt
			pushV += (-push * 60 - pushV * 9) * sdt
			local tt = t - T.fall
			local snapPh = (tt * 1.15) % 1
			local snap = if snapPh < 0.34 then math.sin(snapPh / 0.34 * math.pi) ^ 2 else 0
			if t < (shot or math.huge) then
				-- rides us down: from where the lunge left it to on top (follows the falling eye)
				local u = ease(span(t, T.fall, T.fall + P2.fall * 0.85))
				local pin: CFrame = p2.pin
				local struggle = CFrame.new(0.06 * math.sin(tt * 1.3), -0.35 * snap + 0.05 * math.sin(tt * 2.4), 0.2 * snap) -- (it lunges down at the snaps)
				pinNow = pin * struggle * CFrame.new(0, 0, math.max(push, 0) * 0.35) * CFrame.Angles(-rad(4) * snap + rad(6) * math.max(push, 0), 0, 0)
				local from: CFrame = p2.subj0
				local cf = from:Lerp(pinNow, u)
				subject.root.CFrame = cf + Vector3.new(0, 0.7 * math.sin(math.pi * u) * (1 - u), 0)
				-- the keys, then the struggle round them (arms clawing out of step, the head snapping)
				-- the press (user 2026-12-18 "arms flailing too much", "head glitching"): arms braced down on us with a slow
				-- heave, the head lunging in on the snaps (eased, no fast noise)
				local heave = math.sin(tt * 2.4)
				jointsFrom(SUBJ2, tt, function(name, x, y, z)
					if tt < 0.45 then
						return x, y, z
					end
					local q = math.min((tt - 0.45) / 0.3, 1)
					if name == "RightShoulder" then
						x += q * (3 * heave - 5 * snap)
					elseif name == "LeftShoulder" then
						x += q * (-2.5 * heave - 4 * snap)
					elseif name == "RightElbow" then
						x += q * (4 * heave + 6 * snap)
					elseif name == "LeftElbow" then
						x += q * (-3 * heave + 5 * snap)
					elseif name == "Neck" then
						x += q * (-12 * snap)
						y += q * 7 * math.sin(tt * 0.9 + 1)
						z += q * 4 * math.sin(tt * 0.7)
					elseif name == "Waist" then
						x += q * (-5 * snap + 2 * heave)
					end
					return x, y, z
				end)
				once("snarl", land + 0.15, t, function()
					local g = Sfx.play("PatientShriek")
					if g then
						g.PlaybackSpeed *= 0.78
						g.Volume *= 0.8
					end
				end)
			else
				-- the shot (user 2026-12-18 "falls to the right shoulder without clipping", "should kind of ragdoll as it
				-- drops"): a jolt away from the muzzle while the slow-mo holds, then a real ragdoll (joints -> ball sockets),
				-- shoved off us to our right (-X); our own body is a collider so it rolls off, never through us
				local sh = shot :: number
				local slumpPos = Vector3.new(E.X - 3.0, F + 1.0, E.Z + 2.2)
				local slump = CFrame.lookAt(slumpPos, slumpPos + Vector3.new(1, 0, 0.15), -Vector3.zAxis)
				if not p2.rag and t >= sh + 0.3 then
					p2.rag = true
					local me = part("MeCollider", Vector3.new(2.4, 1.1, 5.5), folder)
					me.CFrame = CFrame.new(E + Vector3.new(0, -0.4, 2.3))
					me.CanCollide = true
					local ground = part("RagFloor", Vector3.new(30, 2, 40), folder) -- (LabZ1 is a cutscene set: nothing in it collides)
					ground.CFrame = CFrame.new(E.X, F - 1, E.Z + 4)
					ground.CanCollide = true
					local hum = subject.model:FindFirstChildOfClass("Humanoid")
					if hum then -- (no getting up, no dying on the disabled neck)
						hum.BreakJointsOnDeath = false
						hum.RequiresNeck = false
						hum.PlatformStand = true
						hum:ChangeState(Enum.HumanoidStateType.Physics)
					end
					local body = {}
					for _, j in subject.model:GetDescendants() do
						if j:IsA("Motor6D") then
							body[j.Part0 :: BasePart] = true
							body[j.Part1 :: BasePart] = true
							if j.Name ~= "Root" then
								local a0 = Instance.new("Attachment")
								a0.CFrame = j.C0
								a0.Parent = j.Part0
								local a1 = Instance.new("Attachment")
								a1.CFrame = j.C1
								a1.Parent = j.Part1
								local bs = Instance.new("BallSocketConstraint")
								bs.Attachment0, bs.Attachment1 = a0, a1
								bs.LimitsEnabled = true
								bs.UpperAngle = if j.Name == "Neck" then 35 elseif j.Name:find("Shoulder") then 95 elseif j.Name:find("Hip") then 75 else 55
								bs.TwistLimitsEnabled = true
								bs.TwistLowerAngle, bs.TwistUpperAngle = -35, 35
								bs.Parent = j.Parent
								j.Enabled = false
							end
						end
					end
					for _, d in subject.model:GetDescendants() do
						if d:IsA("BasePart") then
							d.Anchored = false
							local isBody = body[d] and d ~= subject.root
							d.CanCollide = isBody == true
							d.Massless = not isBody
						end
					end
					for bp in body do
						bp.AssemblyLinearVelocity = Vector3.new(-11, 4, 0.6)
					end
					head.AssemblyLinearVelocity = Vector3.new(-15, 6, 0)
					subject.root.AssemblyAngularVelocity = Vector3.new(0, 0, 4)
					p2.ragAt = t
				end
				if not p2.rag then
					-- the jolt: snapped away from the shot, rolling right, the neck thrown
					local k = ease(span(t, sh, sh + 0.3))
					subject.root.CFrame = (p2.pinAtShot :: CFrame) * CFrame.Angles(rad(10) * k, 0, rad(-16) * k) + Vector3.new(-0.45 * k, 0.25 * k, 0)
					local lw = 0.6 * k
					for name, v in LIMP do
						local j = subject.joints[name]
						if j then
							local a0 = p2.atShot[name] or { 0, 0, 0 }
							local nk = if name == "Neck" then math.min(1, k * 2) else lw
							j.Transform = CFrame.Angles(rad(a0[1] + ((v[1] or 0) - a0[1]) * nk), rad(a0[2] + ((v[2] or 0) - a0[2]) * nk), rad(a0[3] + ((v[3] or 0) - a0[3]) * nk))
						end
					end
				elseif not p2.ragDone and subject.root.Position.Y < F - 2.5 then
					-- (fell through something: put it down where it should be, still)
					p2.ragDone = true
					for _, d in subject.model:GetDescendants() do
						if d:IsA("BasePart") then
							d.Anchored = true
						end
					end
					subject.root.CFrame = slump
				end
			end

			-- ---- the rifle: in our hands until it hits us, then knocked away right; on the floor (torch on) until we grab it
			local knock = T.fall + 0.16
			local grab0, grab1 = U0 + 2.75, U0 + 3.5
			local gripCf: CFrame
			if t < knock then
				gripCf = p2.grip0
				armsOnGun(p2.cam0, gripCf)
			else
				local u = span(t, knock, knock + 0.6)
				local eu = 1 - (1 - u) ^ 2.4
				local from: CFrame = p2.grip0
				local to: CFrame = p2.rifleEnd
				local spin = CFrame.Angles(0, (1 - eu) * rad(230), 0)
				gripCf = from.Rotation:Lerp(to.Rotation, ease(u)) * spin + from.Position:Lerp(to.Position, eu) + Vector3.new(0, 1.2 * math.sin(math.pi * math.min(u * 1.6, 1)) * (1 - u), 0)
				once("skid", knock + 0.3, t, function()
					local g = Sfx.play("MetalClank")
					if g then
						g.Volume *= 0.7
					end
				end)
				if t >= grab0 then
					-- (user 2026-12-18 "pick up with 1 arm smoothly put other on it, walk forward with it lowered"): the right hand
					-- lifts it on an arc past the hip into a low carry (muzzle down, a touch inward), the left joins as it settles
					local function smoother(x: number): number
						return x * x * x * (x * (6 * x - 15) + 10)
					end
					local g = smoother(span(t, grab0, grab1))
					local lw = if t >= L0 then ease(span(t, L0, L0 + 0.6)) * (1 - ease(span(t, L0 + 1.9, L0 + 2.4))) else 0
					local ll = t - L0
					local sway = Vector3.new(0.04 * math.sin(ll * 5.2), 0.035 * (math.cos(ll * 10.4) - 1), 0) * lw
					local carry = camCf * CFrame.new(LOW_GRIP + Vector3.new(0, -0.04 * math.sin(t * 1.4), 0) + sway)
						* CFrame.Angles(0, 0, rad(1.5) * math.sin(ll * 5.2) * lw)
						* CFrame.Angles(rad(-24), rad(6), 0)
						* CFrame.lookAt(Vector3.zero, READY_AIM.Unit, Vector3.yAxis) * CFrame.Angles(0, 0, rad(READY_ROLL - 8))
					local p0, p2 = to.Position, carry.Position
					local p1 = (p0 + p2) / 2 + camCf.RightVector * 0.6 + Vector3.yAxis * 0.35
					local at = p0 * (1 - g) ^ 2 + p1 * 2 * g * (1 - g) + p2 * g * g
					gripCf = CFrame.new(at) * to.Rotation:Lerp(carry.Rotation, smoother(span(t, grab0 + 0.08, grab1)))
					once("grab", grab0 + 0.1, t, function()
						Sfx.play("GunGrab")
					end)
				end
			end
			local atGlass = t >= L0 + 2.5 -- (at the glass: the rifle lowered out of the shot)
			if atGlass then
				gripCf = CFrame.new(0, -500, 0)
			end
			rifle.place(gripCf)
			torchFrom(gripCf, if t >= grab1 then (camCf.LookVector * 0.6 + gripCf.LookVector * 0.4).Unit else gripCf.LookVector)
			motesHost.CFrame = CFrame.lookAt(camCf.Position + camCf.LookVector * 8, camCf.Position + camCf.LookVector * 16)

			-- ---- our arms: the left forearm in its chest, the right bringing the pistol up under its jaw
			if t >= knock and t < U0 then
				-- both forearms hold it off (left in its chest, right at its shoulder), each click a shove; then the right
				-- drops away and comes back up from the right with the pistol, in slow-mo, into its face
				local push2 = math.max(push, 0) * 0.25
				local chestPt = subject.root.CFrame * Vector3.new(0.15, 0.9, -0.6) + camCf.UpVector * 0 + (camCf.Position - subject.root.Position).Unit * -push2
				if shot and t > shot then
					chestPt = chestPt:Lerp(camCf * Vector3.new(-0.9, -0.8, -1.4), ease(span(t, shot, shot + 0.5)))
				end
				local lSh = camCf * Vector3.new(-1.25, -1.7, 0.6)
				arm("LeftArm", chestPt, lSh, camCf.UpVector, t > (shot or math.huge), dt)
				local rSh = camCf * Vector3.new(1.3, -1.7, 0.7)
				local brace = subject.root.CFrame * Vector3.new(-0.7, 1.25, -0.55)
				local holster = camCf * Vector3.new(2.6, -1.9, -0.9)
				local fe = floorEnd
				local face = (if shot and t > shot then p2.faceAtShot else head.CFrame * Vector3.new(0, -0.25, -0.75)) :: Vector3
				local aimPt = (if shot and t > shot then p2.headAtShot else head.Position) :: Vector3
				local handAt: Vector3
				local showGun = false
				if not fe then
					handAt = brace
				else
					local d = span(t, fe, (shot or fe + 0.5))
					if d < 0.3 then
						handAt = brace:Lerp(holster, ease(d / 0.3))
					else
						local e = ease((d - 0.3) / 0.7)
						-- the hand ends low right of centre (the gun reaches in at an angle, its muzzle at the visor)
						local muzzleAt = camCf.Position + (face - camCf.Position) * 0.5 + camCf.RightVector * 0.55 - camCf.UpVector * 0.45
						handAt = holster:Lerp(muzzleAt, e) + camCf.UpVector * -0.5 * math.sin(math.pi * e)
						showGun = true
					end
				end
				if shot and t > shot + 0.25 then -- (the arm drops, spent)
					handAt = handAt:Lerp(camCf * Vector3.new(1.7, -2.3, -0.9), ease(span(t, shot + 0.25, shot + 1.0)))
				end
				arm("RightArm", handAt, rSh, camCf.UpVector, false, dt)
				if showGun or (shot and t >= shot) then
					local recoil = if shot and t > shot then CFrame.new(0, 0, 0.35 * math.exp(-(t - shot) * 7)) * CFrame.Angles(rad(28) * math.exp(-(t - shot) * 6), 0, 0) else CFrame.identity
					local sag = if shot and t > shot + 0.25 then CFrame.Angles(rad(-50) * ease(span(t, shot + 0.25, shot + 1.0)), 0, 0) else CFrame.identity
					pistolCf = CFrame.lookAt(handAt, aimPt, camCf.UpVector) * CFrame.Angles(0, 0, rad(-14)) * recoil * sag
				else
					pistolCf = CFrame.new(0, -500, 0)
				end
				pistol.place(pistolCf)
			elseif t >= U0 then
				pistol.place(CFrame.new(0, -500, 0))
				if atGlass then
					arm("RightArm", nil, Vector3.zero, Vector3.yAxis, false, dt)
					arm("LeftArm", nil, Vector3.zero, Vector3.yAxis, false, dt)
				else
					-- right: low at rest -> down to the rifle on the floor -> on its grip as it comes up (one path, no switch)
					-- left: plants on the floor to push up -> back -> onto the handguard as the rifle rises
					local k = t - U0
					local sc: number = workspace:GetAttribute("VEScale") or RIFLE_SCALE
					local reach = ease(span(k, 2.2, 2.75))
					local rAt = (camCf * Vector3.new(1.2, -2.6, -0.4)):Lerp(gripCf * Vector3.new(0, -0.08 * sc, 0.02 * sc), reach)
					local rUp = camCf.RightVector:Lerp(gripCf.RightVector, reach)
					local plant = ease(math.min(span(k, 0.45, 0.7), 1 - span(k, 1.35, 1.6)))
					local lAt = (camCf * Vector3.new(-1.4, -2.8, -0.6)):Lerp(E + Vector3.new(1.2, -0.85, 0.7), plant)
					local lGrip = gripCf * ((rifle.left or CFrame.new(0, 0.09 * sc, -0.62 * sc)).Position + LEFT_OFF * sc)
					local lr = rad(LEFT_ROLL)
					local lGripUp = -gripCf.UpVector * math.cos(lr) - gripCf.RightVector * math.sin(lr)
					local lg = ease(span(t, grab1 - 0.12, grab1 + 0.38)) -- (the left joins once it is up)
					lAt = lAt:Lerp(lGrip, lg)
					local lUp = (-Vector3.yAxis):Lerp(lGripUp, lg)
					arm("RightArm", rAt, camCf * R_SHOULDER, if rUp.Magnitude > 1e-3 then rUp.Unit else camCf.RightVector, true, dt)
					arm("LeftArm", lAt, camCf * L_SHOULDER, if lUp.Magnitude > 1e-3 then lUp.Unit else -Vector3.yAxis, true, dt)
				end
			else
				placeArm("LeftArm", camCf * Vector3.new(-0.4, -0.5, -1.5), camCf:VectorToWorldSpace(Vector3.new(-0.4, -0.6, 0.7)).Unit, camCf.UpVector)
				placeArm("RightArm", nil)
			end

			-- ---- the shot
			if shot then
				once("fire", shot, t, function()
					local muzzle = if pistol.muzzle then (pistolCf * pistol.muzzle).Position else pistolCf.Position
					flashPart.CFrame = CFrame.new(muzzle)
					flashPart.Size = Vector3.one * 0.55
					flashLight.Brightness = 12
					flashLight.Range = 22
					flashF.BackgroundTransparency = 0.15
					shake2 += 3
					fovKick = 8
					Sfx.play("PistolFire")
					local r = Sfx.play("EarRing")
					if r then
						r.Volume *= 1.1
					end
					Sfx.play("BloaterPop")
					local hp = head.Position
					mistHost.CFrame = CFrame.new(hp)
					mist:Emit(34)
					-- half the head rips off (user 2026-12-18 "just half rips off and half stays there"): split along the head's
					-- own axis nearest the burst (+X, our left); that side's real pieces fly, the rest stays on, with a dark cut
					-- face and a half-size stand-in for the hood block. No red.
					local hc = head.CFrame
					local dl = hc:VectorToObjectSpace(Vector3.xAxis)
					local ax = if math.abs(dl.X) >= math.abs(dl.Y) and math.abs(dl.X) >= math.abs(dl.Z) then Vector3.xAxis
						elseif math.abs(dl.Y) >= math.abs(dl.Z) then Vector3.yAxis else Vector3.zAxis
					local sgn = if dl:Dot(ax) >= 0 then 1 else -1
					local rng = Random.new(7)
					local cols = {}
					local function fly(q: BasePart, base: number)
						table.insert(chunks, {
							p = q, base = base, v = Vector3.new(rng:NextNumber(6, 13), rng:NextNumber(2, 8), rng:NextNumber(-4, 4)),
							w = Vector3.new(rng:NextNumber(-10, 10), rng:NextNumber(-10, 10), rng:NextNumber(-10, 10)), age = 0,
						})
					end
					local burstW = hc:VectorToWorldSpace(ax * sgn)
					local function copyOf(p: BasePart): BasePart
						local q = p:Clone()
						q:ClearAllChildren()
						for _, d in p:GetChildren() do
							if d:IsA("Decal") or d:IsA("Texture") or d:IsA("SpecialMesh") or d:IsA("SurfaceAppearance") then
								d:Clone().Parent = q
							end
						end
						q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch = true, false, false, false
						q.LocalTransparencyModifier = 0
						q.Parent = folder
						return q
					end
					local stays = {}
					for _, p in headSet do
						if p.Transparency >= 0.95 then
							continue -- (the invisible hit box: leave it)
						end
						-- (uneven, user 2026-12-18 "dont make it even": the cut wanders per piece)
						local c = hc:PointToObjectSpace(p.Position):Dot(ax) * sgn + rng:NextNumber(-0.22, 0.22)
						local dlp = p.CFrame:VectorToObjectSpace(burstW)
						local ap = if math.abs(dlp.X) >= math.abs(dlp.Y) and math.abs(dlp.X) >= math.abs(dlp.Z) then Vector3.xAxis
							elseif math.abs(dlp.Y) >= math.abs(dlp.Z) then Vector3.yAxis else Vector3.zAxis
						local sp = if dlp:Dot(ap) >= 0 then 1 else -1
						local e = p.Size:Dot(ap) / 2
						if e > 0.3 and math.abs(c) < e * 0.8 then
							-- straddles the cut: a random share stays (riding p, which the joint still moves), the rest flies
							local k = rng:NextNumber(0.35, 0.68) -- the share that stays
							local keepSize = p.Size - ap * (2 * e * (1 - k))
							local goSize = p.Size - ap * (2 * e * k)
							local stay = copyOf(p)
							stay.Size = keepSize
							local goSide = copyOf(p)
							goSide.Size = goSize
							goSide.CFrame = p.CFrame * CFrame.new(ap * sp * (e - goSize:Dot(ap) / 2))
							fly(goSide, p.Transparency)
							local plane = ap * sp * (-e + 2 * e * k) -- the torn face, in p's space
							local tilt = CFrame.Angles(rad(rng:NextNumber(-14, 14)), rad(rng:NextNumber(-14, 14)), rad(rng:NextNumber(-14, 14)))
							local cut = part("Cut", keepSize * (Vector3.one - ap) * 0.92 + ap * 0.05, folder)
							cut.Transparency = 0
							cut.Color, cut.Material, cut.Reflectance = Color3.fromRGB(78, 12, 10), Enum.Material.SmoothPlastic, 0.12
							local st = { src = p, part = stay, off = CFrame.new(-ap * sp * (e - keepSize:Dot(ap) / 2)), cut = cut, cutOff = CFrame.new(plane) * tilt, gore = {} }
							-- the torn edge: bone shards poking out, meat, dark blood
							local face = keepSize * (Vector3.one - ap)
							for _ = 1, 9 do
								local kind = rng:NextInteger(1, 3)
								local g = part("Gore", if kind == 1 then Vector3.new(0.09, 0.09, rng:NextNumber(0.3, 0.6))
									else Vector3.one * rng:NextNumber(0.14, 0.3), folder)
								g.Transparency = 0
								if kind == 1 then
									g.Color, g.Material = Color3.fromRGB(226, 216, 192), Enum.Material.SmoothPlastic -- bone
								elseif kind == 2 then
									g.Color, g.Material, g.Reflectance = Color3.fromRGB(96, 16, 14), Enum.Material.SmoothPlastic, 0.1 -- blood
								else
									g.Color, g.Material = Color3.fromRGB(120, 54, 50), Enum.Material.Slate -- meat
								end
								local onFace = Vector3.new(rng:NextNumber(-0.5, 0.5) * face.X, rng:NextNumber(-0.5, 0.5) * face.Y, rng:NextNumber(-0.5, 0.5) * face.Z)
								local outV = ap * sp * rng:NextNumber(0, 0.12)
								local rot = CFrame.Angles(rad(rng:NextNumber(-50, 50)), rad(rng:NextNumber(0, 360)), rad(rng:NextNumber(-50, 50)))
								table.insert(st.gore, { part = g, off = CFrame.new(plane + onFace + outV) * rot })
							end
							table.insert(stays, st)
						elseif c > 0 then
							fly(copyOf(p), p.Transparency)
						else
							continue
						end
						if p.Transparency < 0.5 then
							table.insert(cols, { p.Color, p.Material })
						end
						p.LocalTransparencyModifier = 1
						p.Transparency = 1
					end
					p2.stays = stays
					table.insert(cols, { Color3.fromRGB(96, 16, 14), Enum.Material.SmoothPlastic })
					table.insert(cols, { Color3.fromRGB(226, 216, 192), Enum.Material.SmoothPlastic })
					table.insert(cols, { Color3.fromRGB(120, 54, 50), Enum.Material.Slate })
					table.insert(cols, { Color3.fromRGB(150, 255, 90), Enum.Material.Neon })
					for i = 1, 12 do
						local c = cols[(i % #cols) + 1]
						local sz = rng:NextNumber(0.15, 0.4)
						local q = part("Chunk", Vector3.new(sz, sz * rng:NextNumber(0.6, 1.2), sz), folder)
						q.Transparency = 0
						q.Color, q.Material = c[1], c[2]
						q.CFrame = CFrame.new(hp + Vector3.new(rng:NextNumber(0, 0.4), rng:NextNumber(-0.2, 0.3), rng:NextNumber(-0.3, 0.3)))
						fly(q, 0)
					end
				end)
				flashLight.Brightness = math.max(0, flashLight.Brightness - sdt * 50)
				flashPart.Transparency = if t >= shot and t < shot + 0.06 then 0 else 1
			end
			for _, c in chunks do
				c.age += sdt
				c.v += Vector3.new(0, -60, 0) * sdt
				local np = c.p.Position + c.v * sdt
				if np.Y < F + c.p.Size.Y / 2 then
					np = Vector3.new(np.X, F + c.p.Size.Y / 2, np.Z)
					c.v = Vector3.new(c.v.X * 0.5, math.abs(c.v.Y) * 0.25, c.v.Z * 0.5)
					c.w *= 0.5
				end
				c.p.CFrame = CFrame.new(np) * c.p.CFrame.Rotation * CFrame.Angles(c.w.X * sdt, c.w.Y * sdt, c.w.Z * sdt)
				c.p.Transparency = math.max(c.base or 0, math.clamp((c.age - 2.6) / 0.8, 0, 1))
			end
			for _, st in p2.stays or {} do -- (the halves that stay ride the head's joint as the body slumps)
				st.part.CFrame = st.src.CFrame * st.off
				st.cut.CFrame = st.src.CFrame * st.cutOff
				for _, g in st.gore do
					g.part.CFrame = st.src.CFrame * g.off
				end
			end

			-- ---- the click hint + the heart + the vignette while pinned
			local pinned = t >= floorAt and not floorEnd
			hint.Text = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "TAP" else "CLICK"
			-- in while pinned, a bright pop when it fills, then gone
			if floorEnd and doneAge < 0 then
				doneAge = 0
				hintScale.Scale = 1.35
			end
			if doneAge >= 0 then
				doneAge += dt
			end
			local want = if pinned then 0 elseif doneAge >= 0 then math.clamp(doneAge / 0.35, 0, 1) else 1
			ringAlpha += (want - ringAlpha) * math.min(1, dt * (if pinned then 8 else 14))
			local beat = 0.5 + 0.5 * math.sin(t * 9)
			local prog = math.clamp(if doneAge >= 0 then 1 else pull, 0, 1)
			ringFill.Size = UDim2.fromScale(0.08 + 0.92 * prog, 0.08 + 0.92 * prog)
			ringFill.BackgroundTransparency = ringAlpha + (1 - ringAlpha) * (0.12 + 0.12 * beat * (1 - prog))
			ringBack.BackgroundTransparency = 0.55 + 0.45 * ringAlpha
			ringEdge:FindFirstChildOfClass("UIStroke").Transparency = ringAlpha + (1 - ringAlpha) * 0.1 * beat
			for i, pip in pips do
				local lit = clicks >= i or prog >= i / 6 - 0.01
				pip.BackgroundTransparency = ringAlpha + (1 - ringAlpha) * (if lit then 0 else 0.7)
			end
			shockAge += dt
			local sh = math.clamp(shockAge / 0.35, 0, 1)
			ringShock.Size = UDim2.fromScale(1 + 0.7 * sh, 1 + 0.7 * sh)
			ringShock:FindFirstChildOfClass("UIStroke").Transparency = math.max(ringAlpha, sh)
			hint.TextTransparency = ringAlpha + (1 - ringAlpha) * 0.2 * beat
			hint:FindFirstChildOfClass("UIStroke").Transparency = hint.TextTransparency
			hintScale.Scale += (1 - hintScale.Scale) * math.min(1, dt * 12)
			if pinned and t >= nextHeart then
				Sfx.play("LowHeart")
				nextHeart = t + 0.8 - 0.4 * pull
			end
			if t < U0 then
				vignette(0.56 - 0.1 * (if pinned then pull else 0), 0.95)
			elseif t < L0 then
				vignette(0.6, 0.85)
			else
				vignette(0.62, 0.78)
			end
			-- breathing hard once up
			once("gasp1", U0 + 0.5, t, function()
				Sfx.play("LowBreath")
			end)
			once("gasp2", U0 + 2.1, t, function()
				Sfx.play("LowBreath")
			end)

			-- ---- the room: the reds keep pulsing
			local pulse = 0.55 + 0.45 * math.sin(t * 4.2)
			for l, v in lit do
				if l.Parent then
					local n = l.Parent.Name
					if n:find("Fill") then
						l.Brightness = v[1] * 0.25
					elseif n:find("Red") then
						l.Brightness = v[1] * (0.3 + 0.7 * pulse)
					end
				end
			end
			for d, _ in hiddenChar do
				d.LocalTransparencyModifier = 1
			end

			-- ---- THE LAB: the banks clack on, near to far; black between the door and the window; the eyes; black
			if t >= L0 then
				local l = t - L0
				for k = 0, 5 do
					local at = if k < 2 then 0.9 + 0.55 * k else 2.9 + 0.42 * (k - 2)
					once("bank" .. k, at + L0, t, function()
						local g = Sfx.play("BreakerClunk")
						if g then
							g.Volume *= 0.9 - 0.08 * k
						end
						if k == 0 then
							Sfx.play("PowerOn")
						end
					end)
					local on = l >= at
					local flick = if on and l < at + 0.25 then (if (l - at) % 0.1 < 0.05 then 0.3 else 1) else 1
					banks[k].light.Brightness = if on then 2.6 * flick else 0
					banks[k].bar.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
					banks[k].bar.Color = if on then Color3.fromRGB(220, 232, 250) else Color3.fromRGB(40, 42, 44)
				end
				black.BackgroundTransparency = 1 - math.min(span(l, 2.2, 2.45), 1 - span(l, 2.55, 2.85))
				-- the tube (built in the black before the window cut), then its eyes open (a slow lid, a blink), then hold
				if l >= 2.3 and not activeTube then
					activeTube = VaultTube.build(folder)
				end
				-- the eyes: a flicker in the murk, dark, a slow slit, then WIDE (the scream); then the outline comes up behind it
				local flick = math.max(math.max(0, 1 - math.abs(l - 4.0) / 0.12) * 0.18, math.max(0, 1 - math.abs(l - 4.24) / 0.05) * 0.1)
				local o = math.max(flick, ease(span(l, 4.5, 4.95)) * 0.35 + ease(span(l, 5.4, 5.75)) * 0.65)
				if activeTube then
					activeTube.update(l - 2.3, dt, { zoom = span(l, 2.5, 7.3), eyes = o, outline = ease(span(l, 5.7, 7.2)) })
				end
				once("wake", L0 + 5.45, t, function()
					shake2 += 1.3
				end)
				for _, e in eyes do
					e.Transparency = 1
				end
				shape.Transparency = 1
				eyeLight.Brightness = 0
				if l >= 7.6 then
					black.BackgroundTransparency = 0
					once("end", L0 + 7.6, t, function()
						local g = Sfx.play("HeavyImpact")
						if g then
							g.Volume *= 0.8
						end
						for _, s in loops do
							s.Volume = 0
						end
					end)
				end
				if l >= 8.4 then
					finished = true
				end
			else
				shape.Transparency = 1
				black.BackgroundTransparency = 1
			end
		end

		RunService:BindToRenderStep("VaultEnding", Enum.RenderPriority.Camera.Value + 2, function(dt)
			-- scene time: real time, slowed through the drop
			local rate = 1 - (1 - SLOW.k) * math.min(span(tScene, SLOW.a - SLOW.ramp, SLOW.a + SLOW.ramp), 1 - span(tScene, SLOW.b - SLOW.ramp, SLOW.b + SLOW.ramp))
			local sa = shotAt
			if sa then -- (the shot: 0.3x for half a second)
				rate *= 1 - 0.72 * math.min(span(tScene, sa - 0.5, sa - 0.42), 1 - span(tScene, sa + 0.45, sa + 0.65))
			end
			tScene += dt * rate
			local t = tScene
			if holdAt and tScene >= holdAt then -- (plays up to the hold, then freezes: phase 2 carries state from the frames before)
				t = holdAt :: number
				tScene = t
			end
			if t >= T.fall and subject then
				phase2(t, dt, dt * rate)
				return
			end
			-- ---- the body: where we are, how fast, the step cycle (everything below reads these)
			local pos, dist = pathAt(t)
			local pos2 = pathAt(t + 0.05)
			local speed = (pos2 - pos).Magnitude / 0.05
			local walkK = math.clamp(speed / M.speed, 0, 1.15) -- bob amplitudes scale with the pace (start/stop inertia)
			local ph = dist / STRIDE * math.pi -- one step = half a turn: sin(ph) = left/right, cos(2ph) = the dip per step
			-- ---- the head: a figure-8 (vertical at 2x the step rate, lateral at 1x), roll with the sway, a dip on the
			-- footfall, the stride's pitch nod, a slow handheld drift; the step kick decays
			local bobY = (math.cos(2 * ph) - 1) * 0.5 * M.headV * walkK
			local bobX = math.sin(ph) * M.headH * walkK
			local roll = math.sin(ph - 0.35) * rad(M.headRoll) * walkK
			local nod = math.cos(2 * ph + 0.6) * rad(M.headNod) * walkK
			-- the look: the room scan (SCAN, a spline), then up to the vent
			local function lookAt(tt: number): Vector3
				local p = pathAt(tt)
				local yd, pd = scanAt(tt)
				local l = (CFrame.Angles(0, rad(yd), 0) * CFrame.Angles(rad(pd), 0, 0)):VectorToWorldSpace(-Vector3.zAxis)
				l = Vector3.new(-l.X, l.Y, -l.Z) -- (facing +Z)
				l = l:Lerp((VENT - p).Unit, ease(span(tt, T.lookUp, T.lookUp + 1.3))).Unit
				-- then onto the Subject as it falls, lands, comes at us
				local hd = subjectHead(tt, p)
				if hd then
					l = l:Lerp((hd - p).Unit, ease(span(tt, T.burst + 0.05, T.burst + 0.75))).Unit -- (picked up as the view rises: no snap)
				end
				return l
			end
			local up = ease(span(t, T.lookUp, T.lookUp + 1.3))
			local look = lookAt(t)
			local ready = 1 -- (user: the gun never goes down; up at ready the whole walk)
			-- the step kick: each footfall knocks the head down a touch (decays)
			local step = math.floor(dist / STRIDE)
			if step > lastStep then
				lastStep = step
				kick += M.kick * walkK
				gunV += Vector3.new(0, -M.gunKick, 0.25 * M.gunKick) * walkK
				gunAV += Vector3.new(-M.gunKickRot, (if step % 2 == 0 then 1 else -1) * M.gunKickRot * 0.6, 0) * walkK
				local snd = Sfx.play(if pos.Z > 152 then "StepGear" else "StepBoots")
				if snd then
					snd.Volume *= 0.7
				end
			end
			kick *= math.exp(-dt * 14)
			local drift = CFrame.Angles(
				(math.noise(t * 0.33, 3) + 0.5 * math.noise(t * 0.9, 13)) * rad(M.drift),
				(math.noise(t * 0.29, 7) + 0.5 * math.noise(t * 0.8, 17)) * rad(M.drift * 1.2), 0)
			local camCf = CFrame.lookAt(pos, pos + look) * CFrame.new(bobX, bobY - kick * 0.05, 0)
				* CFrame.Angles(nod - kick * rad(0.8), 0, roll) * drift
			-- hits shake the frame (the burst, the landing), decaying; the dash punches the lens in
			local shake = 0
			for _, e in { { T.burst, 0.6 }, { T.land, 1.2 }, { T.dash, 0.4 } } do
				if t >= e[1] then
					shake += e[2] * math.exp(-(t - e[1]) * 7)
				end
			end
			if shake > 0.01 then
				camCf *= CFrame.Angles(math.noise(t * 23, 1.7) * rad(2.2) * shake, math.noise(t * 21, 5.3) * rad(2.2) * shake, math.noise(t * 19, 9.1) * rad(1.2) * shake)
			end
			camera.CameraType = Enum.CameraType.Scriptable
			camera.FieldOfView = 70 - 6 * easeIn(span(t, T.dash, T.fall))
			camera.CFrame = camCf
			lastCamCf = camCf
			-- ---- the Subject
			if subject then
				local cf, phase = subjectAt(t, pos)
				subject.root.CFrame = cf or CFrame.new(0, -500, 0)
				-- every joint off its own track (SUBJ), a hair of tremor on the head + hands once it's down (alive, not posed)
				local k = SUBJ_T(t - T.burst)
				local tremor = if k > SUBJ_LAND then 1 else 0
				for name, keys in SUBJ do
					local j = subject.joints[name]
					if j then
						local x, y, z = track(keys, k, 2), track(keys, k, 3), track(keys, k, 4)
						if name == "Neck" then
							x += 2.5 * math.noise(t * 9, 1.3) * tremor
							y += 4 * math.noise(t * 7, 4.1) * tremor
						elseif name == "RightWrist" or name == "LeftWrist" then
							x += 6 * math.noise(t * 11, if name == "RightWrist" then 2.2 else 6.6) * tremor
						end
						j.Transform = CFrame.Angles(rad(x), rad(y), rad(z))
					end
				end
			end
			for d, _ in hiddenChar do
				d.LocalTransparencyModifier = 1
			end

			-- ---- the rifle: its own body on springs. Target = the low-ready pose in view space + its own figure-8 (a
			-- beat behind the head's), breathing; the springs are driven by the head's acceleration (it swings forward
			-- when we stop, sags when we start) and its turning (it trails the look), plus the step kicks. Sub-stepped
			-- so it stays smooth at any frame rate.
			local camVel = (camCf.Position - (lastCamPos or camCf.Position)) / math.max(dt, 1e-3)
			local camAcc = (camVel - (lastCamVel or camVel)) / math.max(dt, 1e-3)
			lastCamPos, lastCamVel = camCf.Position, camVel
			local localAcc = camCf:VectorToObjectSpace(camAcc)
			local rx, ry = 0, 0
			if lastLook then
				ry = math.atan2(-look.X, -look.Z) - math.atan2(-lastLook.X, -lastLook.Z)
				ry = (ry + math.pi) % (2 * math.pi) - math.pi
				rx = math.asin(math.clamp(look.Y, -1, 1)) - math.asin(math.clamp(lastLook.Y, -1, 1))
			end
			lastLook = look
			local angRate = Vector3.new(rx, ry, 0) / math.max(dt, 1e-3)
			local n = math.max(1, math.ceil(dt / (1 / 240)))
			local h = dt / n
			for _ = 1, n do
				local fa = -gunO * M.k - gunV * M.c - localAcc * M.inertia
				gunV += fa * h
				gunO += gunV * h
				local fr = -gunA * M.kr - gunAV * M.cr - angRate * M.lagRot
				gunAV += fr * h
				gunA += gunAV * h
			end
			local mr = rad(M.maxRot)
			gunA = Vector3.new(math.clamp(gunA.X, -mr, mr), math.clamp(gunA.Y, -mr, mr), 0)
			local gph = ph - M.gunLag -- the gun's own figure-8, a beat behind
			local gbob = Vector3.new(math.sin(gph) * M.gunH, (math.cos(2 * gph) - 1) * 0.5 * M.gunV, 0) * walkK
			-- the chest: falls on the exhale, rises on the slow draw in (the gun rides it)
			local bp = ((t + BREATH_OFF) % BREATH) / BREATH
			local chest = if bp < EXHALE then 1 - ease(bp / EXHALE) else ease((bp - EXHALE) / (1 - EXHALE))
			local breathO = Vector3.new(0, (chest - 0.5) * 2 * M.breathY, 0)
			-- (Studio tuning: workspace attrs VEGrip (view-space grip point) / VEAim (view-space muzzle direction) / VERoll
			-- (deg) / VERs / VELs override the constants)
			local gp: Vector3 = workspace:GetAttribute("VEGrip") or GRIP
			local aimV: Vector3 = (workspace:GetAttribute("VEAim") or AIM).Unit
			local rollD: number = workspace:GetAttribute("VERoll") or ROLL
			-- low ready -> ready, then the lead: the muzzle turns toward where the look is going a beat before the head
			gp = gp:Lerp(READY_GRIP, ready)
			aimV = aimV:Lerp(READY_AIM.Unit, ready).Unit
			rollD += (READY_ROLL - rollD) * ready
			local ahead = camCf:VectorToObjectSpace(lookAt(t + M.lead))
			local lead = ahead - Vector3.new(0, 0, -1)
			lead = Vector3.new(lead.X, math.clamp(lead.Y, -0.12, 0.12), lead.Z) -- (a steep look up at the drop swung the stock into the lens)
			aimV = (aimV + lead * (0.35 + 0.65 * ready)).Unit
			-- panic (user 2026-12-18 "a panic gun movement from player that looks natural and subtle"): from the landing
			-- the muzzle snaps toward the Subject (never quite on it), a fine shaking hand, pulled in a touch to the chest
			local panic = ease(span(t, T.land + 0.04, T.land + 0.3))
			local tremX, tremY = 0, 0
			if panic > 0 and subject and subject.head then
				local hv = camCf:VectorToObjectSpace((subject.head.Position - camCf.Position).Unit)
				aimV = aimV:Lerp(hv, 0.4 * panic).Unit
				tremX = (math.noise(t * 13, 2.7) + 0.4 * math.noise(t * 31, 8.1)) * rad(1.1) * panic
				tremY = (math.noise(t * 11, 5.9) + 0.4 * math.noise(t * 29, 1.3)) * rad(1.0) * panic
				gp += Vector3.new(-0.05, 0.04, 0.12) * panic
			end
			local off = gp + gunO + gbob + breathO
			local gripCf = camCf * CFrame.new(off) * CFrame.lookAt(Vector3.zero, aimV, Vector3.yAxis)
				* CFrame.Angles(gunA.X + tremX + (chest - 0.5) * 2 * rad(M.breathRot) + math.cos(2 * gph) * rad(M.gunPitch) * walkK,
					gunA.Y + tremY + math.sin(gph) * rad(M.gunYaw) * walkK,
					rad(rollD) + gunA.Y * 0.6 + math.sin(gph) * rad(M.gunRoll) * walkK)
			rifle.place(gripCf)
			lastGrip = gripCf
			handHost.CFrame = camCf * CFrame.new(0.2, -0.25, -1.2)
			-- the arms: the right fist on the grip, the left on the handguard; shoulders below + behind the eye
			local rShoulder = camCf * (workspace:GetAttribute("VERs") or R_SHOULDER)
			local lShoulder = camCf * (workspace:GetAttribute("VELs") or L_SHOULDER)
			-- right: the fist round the pistol grip, the back of the hand out to the right; left: the palm cupped under the
			-- handguard (LEFT_OFF below LeftGrip), rolled 30 deg so the back of the hand faces down-left
			local sc: number = workspace:GetAttribute("VEScale") or RIFLE_SCALE
			local rAt = gripCf * Vector3.new(0, -0.08 * sc, 0.02 * sc)
			local lAt = gripCf * ((rifle.left or CFrame.new(0, 0.09 * sc, -0.62 * sc)).Position + LEFT_OFF * sc)
			local lr = rad(LEFT_ROLL)
			placeArm("RightArm", rAt, (rShoulder - rAt).Unit, gripCf.RightVector)
			placeArm("LeftArm", lAt, (lShoulder - lAt).Unit, -gripCf.UpVector * math.cos(lr) - gripCf.RightVector * math.sin(lr))

			-- ---- the torch: off the rifle's front, aimed mostly where we look
			local front = if rifle.muzzle then (gripCf * rifle.muzzle).Position else gripCf * Vector3.new(0, 0.1, -1.8)
			local aim = (look * (0.62 - 0.27 * ready) + gripCf.LookVector * (0.38 + 0.27 * ready)).Unit -- (rides the muzzle more once it's up)
			torchHost.CFrame = CFrame.lookAt(front - gripCf.LookVector * 0.3, front + aim)
			local tk = 0
			if t >= T.torch then
				local f = t - T.torch
				tk = if f < 0.08 then 1 elseif f < 0.2 then 0 elseif f < 0.3 then 0.7 elseif f < 0.4 then 0.1 else 1
			end
			torchOn = tk
			spot.Brightness = (4.2 - 1.6 * span(t, T.burst, T.land)) * tk -- (down a touch once it's close: the suit blew out)
			spill.Brightness = 0.5 * tk
			motesHost.CFrame = CFrame.lookAt(pos + aim * 8, pos + aim * 16)
			motes.Rate = if tk > 0 then 26 else 0
			once("click", T.torch, t, function()
				Sfx.play("DryFire")
				task.delay(0.05, function()
					Sfx.play("LightFlicker")
				end)
			end)

			-- ---- breath
			mouth.CFrame = camCf * CFrame.new(-0.1, -0.42, -0.8) * CFrame.Angles(-rad(10), 0, 0) -- (low centre of frame, ahead of the lens)
			-- motion blur: the turn rate (deg/s) softens the frame a touch, eased so it never pops
			local turn = if lastLook2 then math.deg(math.acos(math.clamp(look:Dot(lastLook2), -1, 1))) / math.max(dt, 1e-3) else 0
			lastLook2 = look
			mblur += (math.clamp((turn - 6) * 0.07, 0, 2.6) - mblur) * math.min(1, dt * 10)
			blur.Size = mblur
			local b = math.floor((t + BREATH_OFF) / BREATH)
			if b > lastBreath then
				lastBreath = b
				if t > 0.5 then
					Sfx.play("ColdBreath")
				end
			end
			-- the vapour rolls out over the first part of the exhale (a long slow plume, not a puff)
			-- the vapour rides the exhale sound: a puff on its attack (~0.08 s), then a fading plume while the tail runs
			-- (~1.4 s). It leaves at our walking speed + a bit, so we see it roll out ahead instead of walking through it.
			local es = bp * BREATH -- s into this breath
			once("puff" .. b, b * BREATH - BREATH_OFF + 0.08, t, function()
				if t > 0.5 then
					breath:Emit(6)
				end
			end)
			breath.Rate = if t > 0.5 and es >= 0.08 and es < 1.5 then 22 * (1 - (es - 0.08) / 1.42) ^ 1.4 + 2 else 0
			breath.Speed = NumberRange.new(speed + 0.6, speed + 1.1)

			-- ---- the room: reds pulse (the alarm), fills down to a glow
			local pulse = 0.55 + 0.45 * math.sin(t * 4.2)
			for l, v in lit do
				if l.Parent then
					local n = l.Parent.Name
					if n:find("Fill") then
						l.Brightness = v[1] * 0.25
					elseif n:find("Red") then
						l.Brightness = v[1] * (0.3 + 0.7 * pulse)
					end
				end
			end
			-- the vignette tightens on the tell
			local open = ease(span(t, 0, T.fadeIn + 1.2)) -- (the eyes open: tight + dark at the cut in, easing out to the walk's)
			vignette(0.62 - 0.2 * (1 - open) - 0.08 * up - 0.02 * (1 - chest), 0.75 + 0.2 * (1 - open) + 0.15 * up + 0.05 * (1 - chest)) -- (breathes with the chest, tightens on the tell)
			black.BackgroundTransparency = ease(span(t, 0, T.fadeIn))

			-- ---- the tell
			once("grit", T.grit, t, function()
				grit:Emit(40)
				Sfx.play("DustFall")
			end)
			once("sparkBulb", T.sparkBulb, t, function()
				LabFX.burst("bulb")
			end)
			once("sparkConduit", T.sparkConduit, t, function()
				LabFX.burst("conduit")
			end)
			once("burst", T.burst, t, function()
				grit:Emit(90)
				local s = Sfx.play("ClubClank")
				if s then
					s.Volume *= 0.8
				end
				Sfx.play("DustFall")
				gunV += Vector3.new(0, 0.6, 0.4)
			end)
			once("heart1", T.burst + 0.12, t, function()
				Sfx.play("LowHeart")
			end)
			once("heart2", T.burst + 0.36, t, function()
				Sfx.play("LowHeart")
			end)
			once("land", T.land, t, function()
				Sfx.play("OrderlyWallHit")
				Sfx.play("BodyThud")
				gunV += Vector3.new(0, -2.2, 0.8)
				gunAV += Vector3.new(-3, 1, 0)
			end)
			once("shriek", T.rise, t, function()
				local s = Sfx.play("PatientShriek")
				if s then
					s.PlaybackSpeed *= 1.25
				end
			end)
			once("dash", T.dash, t, function()
				Sfx.play("MeleeWhooshHeavy")
			end)
			-- the flinch as it comes: the rifle jerks back + up (it never gets a shot off)
			once("flinch", T.dash + 0.03, t, function()
				gunV += Vector3.new(0.1, 0.5, 0.9)
				gunAV += Vector3.new(4.5, -2, 0)
			end)
			once("scrape", T.scrape, t, function()
				local s = Sfx.play("MetalCreak")
				if s then
					s.Volume *= 1.3
				end
			end)
			local _ = torchOn
		end)
		while not stopReq and (holdAt or not finished) and os.clock() - t0 < 90 do
			task.wait()
		end
	end
	local ok, err = pcall(body)
	if not ok then
		warn("[VaultEnding] " .. tostring(err))
	end
	-- ---- hand everything back
	RunService:UnbindFromRenderStep("VaultEnding")
	for _, c in conns do
		c:Disconnect()
	end
	for _, s in loops do
		s:Destroy()
	end
	for l, v in lit do
		if l.Parent then
			l.Brightness, l.Color = v[1], v[2]
		end
	end
	for d, v in faded do
		if d.Parent then
			d.Transparency = v
		end
	end
	for e, r in stopped do
		if e.Parent then
			e.Rate = r
		end
	end
	for d, v in hiddenChar do
		if d.Parent then
			d.LocalTransparencyModifier = v
		end
	end
	if cc then
		cc:Destroy()
	end
	if blur then
		blur:Destroy()
	end
	if activeTube then
		activeTube.release()
		activeTube = nil
	end
	folder:Destroy()
	gui.Enabled = false
	if release then
		release()
	end
	C.controls(true)
	ProximityPromptService.Enabled = true
	camera.CameraType = Enum.CameraType.Custom
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		camera.CameraSubject = hum
	end
	camera.FieldOfView = 70
	player:SetAttribute("CamOverride", nil)
	running = false
end

-- World/VaultCutscene hands over here after the door (user 2026-12-18 "after opening vault it just ends the game
-- instead of showing the cinematic"): plays it through and returns once everything is handed back
VaultEnding.play = function()
	task.spawn(play)
end
function VaultEnding.run()
	if running then
		return
	end
	stopReq, holdAt = false, nil
	play()
end

function VaultEnding.start()
	local function dev()
		local v = workspace:GetAttribute("DevVaultEnd")
		if type(v) ~= "string" or v == "" then
			holdAt = nil
			stopReq = true
			return
		end
		local h = v:match("^hold:([%d%.]+)$")
		task.spawn(function()
			-- (a restart waits for the running one to hand everything back: its cleanup unbinds the shared render step)
			if running then
				stopReq = true
				while running do
					task.wait()
				end
			end
			stopReq = false
			holdAt = if h then tonumber(h) else nil
			play()
		end)
	end
	workspace:GetAttributeChangedSignal("DevVaultEnd"):Connect(dev)
	local _ = TweenService
end

return VaultEnding
