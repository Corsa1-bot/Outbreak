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

local C = require(script.Parent.EvacCine)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Fx = require(script.Parent.Parent.FX.Fx)
local GloveKit = require(script.Parent.Parent.Combat.GloveKit)
local SleeveKit = require(script.Parent.Parent.Combat.SleeveKit)
local Models = require(script.Parent.Parent.Combat.Models)
local new = require(script.Parent.Parent.UI.New)
local LabFX = require(script.Parent.LabZ1FX)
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
	burst = 10.6, land = 11.22, rise = 11.9, dash = 12.15, hit = 12.55,
	stop = 13.3,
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
	return {
		model = m,
		left = attOff("LeftGrip"), muzzle = attOff("Muzzle"),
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
					local u = math.clamp((k - SUBJ_LUNGE) / (T.hit - T.dash), 0, 1)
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

		RunService:BindToRenderStep("VaultEnding", Enum.RenderPriority.Camera.Value + 2, function(dt)
			-- scene time: real time, slowed through the drop
			local rate = 1 - (1 - SLOW.k) * math.min(span(tScene, SLOW.a - SLOW.ramp, SLOW.a + SLOW.ramp), 1 - span(tScene, SLOW.b - SLOW.ramp, SLOW.b + SLOW.ramp))
			tScene += dt * rate
			local t = tScene
			if holdAt then
				frozen = frozen or holdAt
				t = frozen :: number
				tScene = t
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
			camera.FieldOfView = 70 - 9 * easeIn(span(t, T.dash, T.hit))
			camera.CFrame = camCf
			-- ---- the Subject
			if subject then
				local cf, phase = subjectAt(t, pos)
				subject.root.CFrame = cf or CFrame.new(0, -500, 0)
				-- every joint off its own track (SUBJ), a hair of tremor on the head + hands once it's down (alive, not posed)
				local k = t - T.burst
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
			local off = gp + gunO + gbob + breathO
			local gripCf = camCf * CFrame.new(off) * CFrame.lookAt(Vector3.zero, aimV, Vector3.yAxis)
				* CFrame.Angles(gunA.X + (chest - 0.5) * 2 * rad(M.breathRot) + math.cos(2 * gph) * rad(M.gunPitch) * walkK,
					gunA.Y + math.sin(gph) * rad(M.gunYaw) * walkK,
					rad(rollD) + gunA.Y * 0.6 + math.sin(gph) * rad(M.gunRoll) * walkK)
			rifle.place(gripCf)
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
			black.BackgroundTransparency = if t >= T.hit then 0 else ease(span(t, 0, T.fadeIn)) -- (hard cut to black on the hit)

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
			once("hit", T.hit, t, function()
				Sfx.play("HeavyImpact")
				Sfx.play("BodyThud")
				Sfx.play("LowHeart")
				for _, s in loops do
					s.Volume *= 0.35
				end
			end)
			once("scrape", T.scrape, t, function()
				local s = Sfx.play("MetalCreak")
				if s then
					s.Volume *= 1.3
				end
			end)
			local _ = torchOn
		end)
		while not stopReq and (holdAt or tScene < T.stop) do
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
