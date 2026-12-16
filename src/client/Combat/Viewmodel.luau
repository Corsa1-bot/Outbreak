-- First-person arms + weapon. Placed each frame from the camera with sway, bob, kick and
-- the current action pose (Poses). Everything is in grip space: the point the right hand holds.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Spring = require(ReplicatedStorage.Shared.Modules.Spring)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Models = require(script.Parent.Models)
local Rig = require(script.Parent.Rig)
local Poses = require(script.Parent.Poses)
local GunFX = require(script.Parent.Parent.FX.GunFX)
local Muzzle = require(script.Parent.Parent.FX.Muzzle)
local Aim = require(script.Parent.Aim)
local ViewLight = require(script.Parent.ViewLight)
local Strap = require(script.Parent.Strap)
local Movement = require(script.Parent.Movement)
local Settings = require(script.Parent.Parent.Settings)
local Scope = require(script.Parent.Parent.UI.Scope)
local KnifeSlot = require(ReplicatedStorage.Shared.Modules.KnifeSlot)
local MeleeMoves = require(script.Parent.MeleeMoves)

local player = Players.LocalPlayer
local rad = math.rad
local ID = CFrame.identity

local HIP = {
	Pistol = CFrame.new(0.32, -0.36, -0.85) * CFrame.Angles(rad(2), rad(4), rad(-2)),
	-- the plain knife, fitted to the user's screenshot (2026-12-01, "the position its in now is good"): blade up-left with
	-- its flat to the camera and the edge down, tip just left of and under the crosshair, guard low right, the R6 arm
	-- block (KNIFE_FORE) closing round the handle
	Knife = CFrame.new(0.460, -0.380, -0.725) * CFrame.Angles(rad(79.7), rad(123.2), rad(-98.3)),
	SMG = CFrame.new(0.32, -0.42, -0.8) * CFrame.Angles(rad(2), rad(4), rad(-3)),
	Shotgun = CFrame.new(0.36, -0.5, -0.72) * CFrame.Angles(rad(2), rad(4), rad(-3)), -- low + right: the stock runs off the corner
	MG = CFrame.new(0.3, -0.46, -0.7) * CFrame.Angles(rad(2), rad(4), rad(-3)),
	Coachgun = CFrame.new(0.34, -0.47, -0.76) * CFrame.Angles(rad(2), rad(4), rad(-3)),
	Ranger = CFrame.new(0.3, -0.46, -0.72) * CFrame.Angles(rad(2), rad(4), rad(-3)),
	Patriot = CFrame.new(0.3, -0.48, -0.74) * CFrame.Angles(rad(2), rad(4), rad(-3)),
	Speakeasy = CFrame.new(0.32, -0.44, -0.78) * CFrame.Angles(rad(2), rad(4), rad(-3)),
	Nova = CFrame.new(0.32, -0.38, -0.9) * CFrame.Angles(rad(2), rad(4), rad(-2)),
	ArcCoil = CFrame.new(0.3, -0.47, -0.74) * CFrame.Angles(rad(2), rad(4), rad(-3)),
	Gale = CFrame.new(0.3, -0.52, -0.8) * CFrame.Angles(rad(2), rad(4), rad(-3)),
	-- the revolver is one-handed: the pistol's hip, a touch lower for its longer, heavier frame (gate tunes it)
	Warden = CFrame.new(0.32, -0.38, -0.85) * CFrame.Angles(rad(2), rad(4), rad(-2)),
	-- Armoury II (first pass; Kestrel + Bulwark take the long-gun default)
	Vandal = CFrame.new(0.32, -0.4, -0.82) * CFrame.Angles(rad(2), rad(4), rad(-3)),
	-- the hand cannon: the pistol's two-handed hold, a touch lower + further out for its long slide
	-- bullpup: the action sits behind the grip, so the default hip put the stock under the eye (review: too big at the
	-- hip); held further out and lower
	Kestrel = CFrame.new(0.3, -0.56, -1.15) * CFrame.Angles(rad(3), rad(8), rad(-3)),
	Sovereign = CFrame.new(0.32, -0.38, -0.88) * CFrame.Angles(rad(2), rad(4), rad(-2)),
	Quarrel = CFrame.new(0.3, -0.48, -0.8) * CFrame.Angles(rad(2), rad(4), rad(-3)),
	-- Armoury II melee rest holds (2026-11-28, user: "holding almost all of them apart from knife super awkward" and then
	-- "why is the front of the weapons facing the player instead of outward"; Dead Island 2 viewmodels, vault/anim-study.md).
	-- The business end points OUT into the world like the plain knife's blade: grip->head . camera look 0.70-0.84 (the
	-- knife 0.92), the edge facing away; the fist low right, its forearm in from the bottom right. Solved + checked offline
	-- (tools/anim/melee_solve.py -> melee.py renders, dot check, whole-arm clip scan).
	Karambit = CFrame.new(0.303, -0.391, -0.635) * CFrame.Angles(rad(92), rad(-30), rad(75)), -- 10 % further out than the ss2 fit (user 2026-11-30: "kind of close to camera"); down and right a touch, same depth (user 2026-12-01 screenshot)
	Hawk = CFrame.new(0.600, -0.389, -0.666) * CFrame.Angles(rad(28), rad(40), rad(-33)),
	-- the katana: blade up and out ahead, the right fist low on the grip by the pommel, the left above it by the guard
	Tsukiyo = CFrame.new(0.303, -0.783, -0.981) * CFrame.Angles(rad(48), rad(60), rad(-70)),
	-- head up and out ahead, haft leaning right (DI2 fire axe / sledge), edge forward and in; right fist up the haft, the
	-- left block fist low by the knob (hands apart, DI2 two-hander)
	Firebreak = CFrame.new(0.733, -0.137, -0.895) * CFrame.Angles(rad(30), rad(57), rad(-39)),
	-- low and forward, the bar out ahead toward the centre, right hand on the rear grip, left on the side of the loop
	Ripsaw = CFrame.new(0.318, -0.970, -0.972) * CFrame.Angles(rad(101), rad(-53), rad(121)),
}
-- a gun without its own hip pose (new armoury guns before their tuning) holds like the long guns
local twistNow = 0 -- this frame's melee twist about the haft (deg)
local flexNow, flexYNow = 0, 0 -- this frame's melee wrist bend (deg, the weapon turned in the fist about its X, Y)
local spinNow, spinBlendNow = 0, 0 -- this frame's inspect ring spin (deg) and how far out on the fingertip (0-1)
local DEFAULT_HIP = CFrame.new(0.3, -0.46, -0.74) * CFrame.Angles(rad(2), rad(4), rad(-3))
-- Per-gun feel: ADS eye distance to the rear sight, kick + flash scale, reload cue set.
local FEEL = {
	Pistol = { sight = 0.42, kick = 1, flash = 1, noTip = true }, -- user 2026-11-26: no red line, the Glock aims by its white dot + U-notch
	SMG = { sight = 0.62, kick = 0.42, flash = 1.1, fullAds = true }, -- through the sights with the whole stock in view (user)
	Shotgun = { sight = 0.62, kick = 2.4, flash = 2, fullAds = true, noTip = true },
	-- punch = recoil shape { up, back, muzzle rise, roll } (default PUNCH): the coach gun bucks up and rolls off right
	Coachgun = { sight = 0.62, kick = 2.8, flash = 2.2, cues = Poses.cues.breakAction, punch = { 0.8, 3.4, 4.4, -1.8 },
		-- plain brass bead; aimed, the eye looks through the rear notch at it with the whole stock in view (user's pick);
		-- the top lever beside the notch hides while aimed
		noTip = true, fullAds = true },
	-- peep = the eye looks through the rear ring (its aperture), not over the top of it
	Ranger = { sight = 0.62, kick = 1.4, flash = 1.3, fullAds = true, noTip = true, peep = true },
	Patriot = { sight = 0.62, kick = 0.55, flash = 1.1, fullAds = true, noTip = true, peep = true },
	Speakeasy = { sight = 0.62, kick = 0.6, flash = 1.2, fullAds = true, noTip = true },
	Nova = { sight = 0.5, kick = 1.4, flash = 0.6, noTip = true, reloadCues = Poses.cues.cell },
	ArcCoil = { sight = 0.62, kick = 2.8, flash = 0.6, fullAds = true, noTip = true },
	Gale = { sight = 0.55, kick = 3.2, flash = 0.4 },
	-- box guns: iron sights with the whole stock in view, like the wall guns (user 2026-11-25); the Longbow keeps its scope
	Hammer = { sight = 0.62, kick = 0.7, flash = 1.6, fullAds = true, noTip = true },
	Brigand = { sight = 0.62, kick = 0.6, flash = 1.1, fullAds = true, noTip = true },
	Longbow = { sight = 0.4, kick = 2.6, flash = 1.6, noTip = true },
	Warden = { sight = 0.42, kick = 2, flash = 1.4 },
	Mauler = { sight = 0.62, kick = 2, flash = 2, fullAds = true, noTip = true },
	Rattler = { sight = 0.62, kick = 0.35, flash = 1, fullAds = true, noTip = true },
	Thumper = { sight = 0.62, kick = 2.6, flash = 0.8, cues = Poses.cues.breakSingle, fullAds = true, noTip = true, punch = { 0.7, 3.8, 4, -1 } },
	Lullaby = { sight = 0.62, kick = 2, flash = 0.4, cues = Poses.cues.breakSingle, fullAds = true, noTip = true, punch = { 0.5, 2.8, 3, -1 } }, -- the Thumper's frame (Build/LullabyKit)
	MG = { sight = 0.3, kick = 0.6, flash = 1.5 },
	-- Armoury II (first pass): Kestrel looks through its hollow carry optic, Bulwark through its rear aperture
	Vandal = { sight = 0.55, kick = 0.4, flash = 1, fullAds = true, noTip = true, aim = { roll = 6, dip = 0.03, settle = 0.6 } },
	-- irons (user 2026-11-27: no optics until the upgrades): the eye looks through the rear ring (peep) at the front post
	Kestrel = { sight = 0.5, kick = 0.6, flash = 1.1, noTip = true, peep = true, aim = { roll = 5, dip = 0.035, settle = 0.8 } },
	Bulwark = { sight = 0.62, kick = 1.3, flash = 1.4, fullAds = true, noTip = true, peep = true, aim = { roll = 6, dip = 0.045, settle = 1.2 } },
	-- the hand cannon bucks hard (bigger muzzle rise than the pistol); the crossbow has no flash and aims through its scope
	-- aim = the aim-in: roll (deg) + dip (studs) at mid-raise, settle = the arrival dip-and-recover
	Sovereign = { sight = 0.42, kick = 2.4, flash = 1.7, noTip = true, punch = { 0.7, 3.6, 5, -1 }, aim = { roll = 8, dip = 0.04, settle = 1.1 } },
	Quarrel = { sight = 0.4, kick = 1.2, flash = 0, noTip = true, aim = { roll = 4, dip = 0.03, settle = 0.6 } },
}
local PUNCH = { 0.5, 3.2, 3.2, 0 }
-- How each weapon turns in the right fist (grip space). The arms close around a grip raked 15 deg;
-- the knife sits a little past that axis so the blade leads forward, edge first.
local HOLD = {
	-- (turned over about its own length, edge up and saw teeth under: user 2026-12-01 picked "B: flip it over")
	Knife = CFrame.new(0, 0, -0.01) * CFrame.Angles(rad(55), 0, 0) * CFrame.Angles(0, 0, rad(180)),
	-- melee handles run along Z like the knife's: the same turn lays them along the fist; heads and blades also turn
	-- 90 deg about the haft so their flat side faces the camera (edge-on they read as a thin line)
	-- (melee rest pass 2026-11-28: the turn round the handle sets the haft-to-forearm angle, Rz turns the edge in, a
	-- CFrame.new along the haft slides the fist up it (Firebreak) or down onto the butt (no pommel in the wrist cuff))
	Karambit = CFrame.Angles(rad(-80), 0, 0) * CFrame.Angles(0, 0, rad(180)) * CFrame.new(0, 0, -0.10), -- (v2 model: the fist high on the handle, the ring at the index finger) reverse grip (user video 2026-11-30): the claw out of the pinky side curling forward, the ring at the index finger (the knife slid back so the ring meets it)
	Hawk = CFrame.Angles(rad(75), 0, 0) * CFrame.Angles(0, 0, rad(61)) * CFrame.new(0, 0, -0.05), -- in the posed hand along its pistol-grip line (Rx 75); edge in, spike back (Rz 1: the user screenshot 2026-11-30, head side-on, edge left)
	Tsukiyo = CFrame.Angles(rad(90), 0, 0) * CFrame.Angles(0, 0, rad(13)), -- right fist at the guard, the left below it by the pommel (DI2 katana)
	-- axe edges (kit -Y) turn IN toward the crosshair, pick / spike out (user 2026-11-27: "facing the wrong way";
	-- with +90 the edge pointed away to the right). Hawk above too.
	Firebreak = CFrame.Angles(rad(90), 0, 0) * CFrame.Angles(0, 0, rad(70)) * CFrame.new(0, 0, 0.55), -- the haft square across the posed hand (Rx 75 put the long haft into the wrist cuff); the right fist mid-haft, the left block fist below it on the tape (two hands apart: user 2026-11-30 "No, two hands"), the video's hold angle
	Ripsaw = CFrame.Angles(rad(54), 0, 0) * CFrame.Angles(0, 0, rad(-154)) * CFrame.new(0, 0, -0.12),
}
-- Action poses rotate around the elbow (grip space), so the forearm stays low instead of
-- swinging up through the camera.
local ELBOW = CFrame.new(0.1, -0.35, 0.6)
-- sprint: gun lowered and canted in toward the centre, knife held low; crouch: a touch lower
local SPRINT = {
	Pistol = CFrame.new(-0.08, -0.22, 0.12) * CFrame.Angles(rad(-28), rad(38), rad(24)),
	Knife = CFrame.new(-0.02, -0.25, 0.1) * CFrame.Angles(rad(-35), rad(12), rad(18)),
	-- its hip sits lower (stock off the corner), so the sprint drop is smaller or the gun leaves the screen
	Shotgun = CFrame.new(-0.12, -0.14, 0.16) * CFrame.Angles(rad(-24), rad(45), rad(16)),
	Coachgun = CFrame.new(-0.1, -0.12, 0.12) * CFrame.Angles(rad(-20), rad(30), rad(16)),
	Sovereign =CFrame.new(-0.08, -0.22, 0.12) * CFrame.Angles(rad(-28), rad(38), rad(24)), -- the pistol's sprint
}
-- melee carried at a run (user 2026-12-01, "look how other games do it": CoD / Dying Light): the arm wider and lower,
-- the weapon tipped out, pumping with the stride; camera-space offset + a turn about the fist. It replaces the gun
-- sprint tilt (which also bent every swing made at a run) and blends out fast under a swing.
local MELEE_RUN = {
	Hawk = { at = Vector3.new(0.09, -0.08, 0.02), turn = CFrame.Angles(rad(-8), rad(-4), rad(-14)) }, -- out wider right, head tipped out
	Firebreak = { at = Vector3.new(0.05, -0.1, 0.03), turn = CFrame.Angles(rad(-8), rad(5), rad(-16)) }, -- lower, tipped across, both hands on
	Tsukiyo = { at = Vector3.new(0.05, -0.09, 0.03), turn = CFrame.Angles(rad(-12), rad(4), rad(-12)) }, -- the katana carried lower, the blade tipped forward, both hands on
}
local runW = 0 -- how far into the melee run pose (eased)
-- long guns: muzzle down and across the body
local LONG_SPRINT = CFrame.new(-0.12, -0.24, 0.16) * CFrame.Angles(rad(-24), rad(45), rad(16))
local CROUCH = CFrame.new(-0.02, -0.035, 0.02) * CFrame.Angles(0, 0, rad(-3))
local GRIND_PUSH = CFrame.new(-0.046, 0.129, -0.252) * CFrame.Angles(rad(12.9), rad(3.5), rad(3.8)) -- Ripsaw grinding (grip keys space)
local LEFT_AWAY = CFrame.new(-0.3, -1.6, 0.7)
local SLIDE_BACK = 0.09
local SLIDE_COCKED = 0.13 -- cocked right back in the reload, so it reads
local BOLT_KICK, BOLT_PULL = 0.05, 0.13
local FEED_TIME = 0.07 -- belt advances one link per shot
-- a stock piece inside this box in front of the eye (camera space, studs) would smear over the near plane:
-- hidden. At the hip the stock is far below the sight line and leaves the screen at the corner on its own.
local STOCK_EYE = Vector3.new(0.3, 0.22, 0.25)
-- the shotgun tilts its loading port toward you while shells go in
local LOAD_TILT = CFrame.new(-0.15, 0.12, -0.2) * CFrame.Angles(rad(8), rad(-2), rad(-42)) -- (review: rolled more so the port under the gun shows, lower so the stock stays off the right of the screen)
-- the posed right hand the closed fist replaces: every piece of the articulated glove (it gained fingers, tips, a heel and
-- seams after this list was first written, so those stood through the fist on every melee and the knife)
local DETAIL_HAND = { Palm = true, Fingers = true, Thumb = true, BackOfHand = true, RightHand = true, Heel = true, Web = true,
	ThumbBase = true, KnucklePad = true, BackSeam = true, IndexBase = true, IndexFinger = true, MiddleFinger = true,
	MiddleTip = true, RingFinger = true, RingTip = true, PinkyFinger = true, PinkyTip = true }
-- left-hand pieces hidden per gun (Shotgun: the finger that curls up over the barrel from the pump hold)
local LEFT_HIDE = { Shotgun = { IndexFinger = true } }
local BREAK_ANGLES = { Thumper = rad(75), Lullaby = rad(75) } -- opened wide: the fat round goes in past the ladder sight, the block fist clear of the receiver face
local BREAK_DEFAULT = rad(38) -- break-action barrels fully open
local HAMMER_FALL, LEVER_SWING = rad(-32), rad(40) -- a fired hammer (forward onto the firing pin), the top lever thumbed right
local CYLINDER_SWING = rad(-90) -- revolver cylinder swung out to the left (the Warden kit seats its speed loader for 90)
local LOADER_TURN = 30 -- deg about the bore: the kit loader's rounds onto the chambers
local CYLINDER_OUT = -0.03 -- swung out this much further off the frame (grip X; Warden review A3: its rims and the loader sat
-- 0.01 in the frame); the loader and its seat go with it. A turn past 90 only slid the rear band along the frame.
-- while the bolt is worked the gun goes out and up, muzzle left, so its right side (knob + the hand) faces the eye
-- and the haul back stays on screen (review 2026-11-28: it sat low and centred, the hand behind the scope / off-screen)
-- (2026-12-03: and 0.5 further out, so the knob and the R6 glove on it stay ~1 stud from the eye instead of 0.58: there the
-- glove filled a third of the screen over the scope)
local BOLT_POSE = CFrame.new(0, -0.05, -0.5) * CFrame.Angles(rad(4), rad(10), rad(20))
local BOLT_TUG = CFrame.new(0, -0.01, 0.03) * CFrame.Angles(rad(3), 0, rad(3))
local BOLT_CYCLE, BOLT_LIFT, BOLT_TRAVEL = 0.92, rad(-60), 0.15 -- bolt-action cycle (s), handle turn, draw back
local BOLT_GRAB = Vector3.new(0.2, 0.02, 0.02) -- where the fist sits off the knob (gun right, up, back): on its outside, the glove clear of the receiver (Play scan: <=0.04 off the knob)
local BOLT_ON = 0.02 -- the block arm fades in from this c (and out by 1 - this) over BOLT_FADE of the cycle (~0.14 s)
local BOLT_FADE = 0.15
-- the cycle, keyed (u of BOLT_CYCLE): the right hand leaves the grip for the knob, lifts it, hauls it back, runs it home,
-- turns it down, goes back to the grip (user 2026-11-27: the right hand pulls the bolt after each shot, simple)
-- (2026-12-03, hand-speed gate E22 on the bolt hand: the way back to the grip, off the bottom right, took 0.18 s and ran
-- 0.41 of the screen in 0.05 s; the bolt work is tighter so the hand gets 0.22 s in and 0.28 s out)
local BOLT_KEYS = {
	reach = { { 0, 0 }, { 0.24, 1, stop = true }, { 0.7, 1, stop = true }, { 1, 0 } },
	lift = { { 0, 0 }, { 0.24, 0, stop = true }, { 0.3, 1.08 }, { 0.33, 1, stop = true }, { 0.6, 1, stop = true }, { 0.68, 0, stop = true } },
	back = { { 0, 0 }, { 0.33, 0, stop = true }, { 0.44, 1.04 }, { 0.47, 1, stop = true }, { 0.5, 1, stop = true }, { 0.58, -0.03 }, { 0.6, 0, stop = true } },
}

-- turn a set of rigged parts (hammer / lever) about their pivot
local function turn(set, angle)
	local cf = CFrame.new(set.pivot) * CFrame.fromAxisAngle(set.axis, angle) * CFrame.new(-set.pivot)
	for _, p in set.parts do
		p.motor.C0 = cf * p.base
	end
end

local function window(u, a, b, c, d)
	local function s(x, y)
		local t = math.clamp((u - x) / (y - x), 0, 1)
		return t * t * (3 - 2 * t)
	end
	return s(a, b) * (1 - s(c, d))
end
local SADDLE_SCALE = 0.7 -- shotgun side-saddle shells (length + diameter) vs the kit's: 0.85 still read big

local Viewmodel = {}

local arms = Rig.arms(ViewLight.lift(Models.arms()))
local weapons = {}
Viewmodel.arms = arms.model

ViewLight.start(arms.model)

-- Gloves: the pair you wear (attr Gloves, Config/Market.Gloves, bought in the SHOP); Standard = a lighter warm olive
-- leather (the kit's 2b2926 read as a black silhouette at night), below Neon brightness
local Market = require(game:GetService("ReplicatedStorage").Shared.Config.Market)
local GLOVE = Market.GloveByKey[Market.DefaultGlove].Color
local withRestHand -- (below: runs a function with the right hand in its rest grip + scale, then puts the grip back)
local function wearGloves()
	local g = Market.GloveByKey[Players.LocalPlayer:GetAttribute("Gloves") or ""] or Market.GloveByKey[Market.DefaultGlove]
	for _, p in arms.model:GetDescendants() do
		if p:IsA("BasePart") and p.Name == "GloveCuff" then
			-- the glove is on the hand only (user 2026-12-02: it ran down the arm): the wrist block takes the sleeve's
			-- cloth; GloveKit puts the glove's dark strap band on its hand end
			local arm = p:FindFirstAncestor("LeftArm") or p:FindFirstAncestor("RightArm")
			local sleeve = arm and (arm:FindFirstChild("SleeveRoll", true) or arm:FindFirstChild("Sleeve", true))
			if sleeve and sleeve:IsA("BasePart") then
				p.Color, p.Material, p.Reflectance = sleeve.Color, sleeve.Material, 0
			end
		elseif p:IsA("BasePart") and (p:GetAttribute("Slot") == "Glove" or p.Name == "RightFist") then
			p.Color, p.Material, p.Reflectance = g.Color, g.Material, g.Reflectance or 0
		end
	end
	-- the glove model itself (Combat/GloveKit): padded back, knuckle guard, leather tips + palm, wrist strap with a tab.
	-- Fitted on the REST hand: GloveKit sizes each piece from its host once, so a glove put on while a melee grip had
	-- resized the fingers (the Karambit's long index, 0.02 stubs) sat up to 0.1 off on every gun after (user 2026-12-14)
	local function dress()
		require(script.Parent.GloveKit).apply(arms.model, g)
	end
	if withRestHand then
		withRestHand(dress)
	else
		dress()
	end
end
-- the first-person sleeves in the glove's clean flat finish (user 2026-12-02: the arms should blend with the glove; the
-- Fabric texture read as another art style next to the smooth Claude Design glove). Colours stay.
local function cleanSleeves()
	for _, p in arms.model:GetDescendants() do
		if p:IsA("BasePart") and p.Material == Enum.Material.Fabric and not p.Name:match("^Glove_") then
			p.Material = Enum.Material.SmoothPlastic
		end
	end
end
task.defer(cleanSleeves)
local dressSleeves -- (below, once every arm block exists)
task.defer(function()
	dressSleeves()
end)
task.defer(wearGloves) -- (after the module has built the melee fist below)
Players.LocalPlayer:GetAttributeChangedSignal("Gloves"):Connect(wearGloves)

-- Melee hold: a simple closed fist (Arms.RightFist) replaces the detailed right hand (not on the plain knife: wantsFist).
local fistParts, handParts = {}, {}
local fist = arms.model:FindFirstChild("RightFist", true)
if not fist then
	fist = Instance.new("Part")
	fist.Name = "RightFist"
	fist.Size = Vector3.new(0.2, 0.24, 0.2)
	fist.Color = GLOVE
	fist.Material = Enum.Material.Leather
	fist.CanCollide, fist.CanQuery, fist.CanTouch, fist.CastShadow, fist.Massless = false, false, false, false, true
	fist.CFrame = (arms.grip and arms.grip.WorldCFrame or arms.hand.CFrame) * CFrame.new(0.02, -0.02, 0)
	fist.Parent = arms.model
	local m = Instance.new("Motor6D")
	m.Part0, m.Part1 = arms.hand, fist
	m.C0 = arms.hand.CFrame:ToObjectSpace(fist.CFrame)
	m.Parent = fist
end
for _, p in { fist, table.unpack(fist:GetDescendants()) } do
	if p:IsA("BasePart") then
		fistParts[p] = 0
		p.Transparency = 1
	end
end
local rightMain = arms.RightArm and arms.RightArm.Part1
if rightMain then
	for _, p in rightMain:GetDescendants() do
		if p:IsA("BasePart") and DETAIL_HAND[p.Name] then
			handParts[p] = p.Transparency
		end
	end
end
-- the detailed hand grown about the grip for a melee held far out (user 2026-11-29: the Firebreak's right hand read
-- too small next to the near left block fist); every other weapon keeps it at 1
local GRIPS = { -- tools/anim/grips.py (generated): per melee, the closed right-hand grip's finger boxes in Palm space
	Knife = {
		Palm = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.156, 0.184, 0.219) },
		BackOfHand = { cf = CFrame.new(0.0310, -0.0034, 0.0017, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.014, 0.154, 0.169) },
		BackSeam = { cf = CFrame.new(0.0388, -0.0023, 0.0006, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.006, 0.124, 0.010) },
		KnucklePad = { cf = CFrame.new(-0.0235, 0.0772, -0.0804, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.050, 0.174, 0.026) },
		MiddleFinger = { cf = CFrame.new(-0.1473, 0.0207, -0.0314, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.016, 0.164, 0.085) },
		Thumb = { cf = CFrame.new(-0.1513, 0.0579, 0.0277, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.026, 0.036, 0.100) },
		RingFinger = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		PinkyFinger = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		MiddleTip = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		RingTip = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		PinkyTip = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		Heel = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		Web = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		IndexBase = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		ThumbBase = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		IndexFinger = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
	},
	Firebreak = {
		Palm = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.156, 0.184, 0.219) },
		BackOfHand = { cf = CFrame.new(0.0310, -0.0034, 0.0017, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.014, 0.154, 0.169) },
		BackSeam = { cf = CFrame.new(0.0388, -0.0023, 0.0006, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.006, 0.124, 0.010) },
		KnucklePad = { cf = CFrame.new(-0.0235, 0.0772, -0.0804, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.050, 0.174, 0.026) },
		MiddleFinger = { cf = CFrame.new(-0.1473, 0.0207, -0.0314, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.016, 0.164, 0.085) },
		Thumb = { cf = CFrame.new(-0.1513, 0.0579, 0.0277, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.026, 0.036, 0.100) },
		RingFinger = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		PinkyFinger = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		MiddleTip = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		RingTip = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		PinkyTip = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		Heel = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		Web = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		IndexBase = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		ThumbBase = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		IndexFinger = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
	},
	Hawk = {
		Palm = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.156, 0.184, 0.219) },
		BackOfHand = { cf = CFrame.new(0.0310, -0.0034, 0.0017, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.014, 0.154, 0.169) },
		BackSeam = { cf = CFrame.new(0.0388, -0.0023, 0.0006, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.006, 0.124, 0.010) },
		KnucklePad = { cf = CFrame.new(-0.0235, 0.0772, -0.0804, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.050, 0.174, 0.026) },
		MiddleFinger = { cf = CFrame.new(-0.1473, 0.0207, -0.0314, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.016, 0.164, 0.085) },
		Thumb = { cf = CFrame.new(-0.1513, 0.0579, 0.0277, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.026, 0.036, 0.100) },
		RingFinger = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		PinkyFinger = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		MiddleTip = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		RingTip = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		PinkyTip = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		Heel = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		Web = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		IndexBase = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		ThumbBase = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		IndexFinger = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
	},
	Karambit = {
		Palm = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.156, 0.184, 0.219) },
		BackOfHand = { cf = CFrame.new(0.0310, -0.0034, 0.0017, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.014, 0.154, 0.169) },
		BackSeam = { cf = CFrame.new(0.0388, -0.0023, 0.0006, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.006, 0.124, 0.010) },
		KnucklePad = { cf = CFrame.new(-0.0235, 0.0772, -0.0804, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.050, 0.174, 0.026) },
		MiddleFinger = { cf = CFrame.new(-0.1473, 0.0207, -0.0314, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.016, 0.164, 0.085) },
		Thumb = { cf = CFrame.new(-0.1513, 0.0579, 0.0277, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.026, 0.036, 0.100) },
		RingFinger = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		PinkyFinger = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		MiddleTip = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		RingTip = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		PinkyTip = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		Heel = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		Web = { cf = CFrame.new(-0.0550, 0.0523, 0.0321, 1.0000, 0.0000, 0.0000, 0.0000, 0.9068, -0.4215, 0.0000, 0.4215, 0.9068), size = Vector3.new(0.070, 0.030, 0.040) },
		IndexBase = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		ThumbBase = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		IndexFinger = { cf = CFrame.new(-0.0750, 0.1269, 0.0094, 1.0000, 0.0000, 0.0000, 0.0000, 0.9068, -0.4215, 0.0000, 0.4215, 0.9068), size = Vector3.new(0.180, 0.044, 0.044) },
	},
	KarambitOpen = {
		Palm = { cf = CFrame.new(-0.0043, -0.0012, -0.0006, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.156, 0.184, 0.219) },
		BackOfHand = { cf = CFrame.new(0.0800, 0.0034, -0.0053, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.014, 0.154, 0.169) },
		BackSeam = { cf = CFrame.new(0.0879, 0.0045, -0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.006, 0.124, 0.010) },
		KnucklePad = { cf = CFrame.new(0.0255, 0.0841, -0.0874, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.050, 0.174, 0.026) },
		MiddleFinger = { cf = CFrame.new(-0.0983, 0.0275, -0.0384, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.016, 0.164, 0.085) },
		Thumb = { cf = CFrame.new(-0.1022, 0.0647, 0.0208, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.026, 0.036, 0.100) },
		RingFinger = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		PinkyFinger = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		MiddleTip = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		RingTip = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		PinkyTip = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		Heel = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		Web = { cf = CFrame.new(-0.0550, 0.0523, 0.0321, 1.0000, 0.0000, 0.0000, 0.0000, 0.9068, -0.4215, 0.0000, 0.4215, 0.9068), size = Vector3.new(0.070, 0.030, 0.040) },
		IndexBase = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		ThumbBase = { cf = CFrame.new(-0.0534, -0.0081, 0.0064, 0.9808, -0.0000, 0.1950, 0.1367, 0.7132, -0.6875, -0.1391, 0.7010, 0.6995), size = Vector3.new(0.020, 0.020, 0.020) },
		IndexFinger = { cf = CFrame.new(-0.0750, 0.1269, 0.0094, 1.0000, 0.0000, 0.0000, 0.0000, 0.9068, -0.4215, 0.0000, 0.4215, 0.9068), size = Vector3.new(0.180, 0.044, 0.044) },
	},
}
local HAND_SCALE = {} -- (Firebreak 1.35 while it sat 1.7 out; its fist is close again since 2026-11-30)
local handBase = {}
do
	local grip = arms.model:FindFirstChild("RightGrip", true)
	for p in handParts do
		local m = p:FindFirstChildOfClass("Motor6D")
		if m and m.Part0 and grip then
			handBase[p] = { size = p.Size, motor = m, c0 = m.C0, at = m.Part0.CFrame:PointToObjectSpace(grip.WorldPosition) }
		end
	end
end
local handScaleNow = 1
local function handScale(k)
	if k == handScaleNow then
		return
	end
	handScaleNow = k
	for p, b in handBase do
		p.Size = b.size * k
		b.motor.C0 = CFrame.new(b.at + (b.c0.Position - b.at) * k) * b.c0.Rotation
	end
end

-- the closed grip (GRIPS above): the detailed hand's fingers re-seated round this melee's handle, a solid fist with
-- nothing sticking out (user 2026-11-30); every other weapon gets the posed pistol hand back
local gripBase = {}
do
	-- the RIGHT hand's own palm (the left arm has a Palm too: the first one found sat the whole closed grip ~0.17 off
	-- its handle, the knife floating in front of the fist, user 2026-11-30)
	local palm = rightMain and rightMain:FindFirstChild("Palm", true)
	for p in handParts do
		local m = p:FindFirstChildOfClass("Motor6D")
		if m and m.Part0 and palm then
			gripBase[p.Name] = { part = p, motor = m, c0 = m.C0, size = p.Size, palmIn0 = m.Part0.CFrame:ToObjectSpace(palm.CFrame) }
		end
	end
end
local handGrip, handGripBlend
do -- (a block: the top level is at Luau's 200-local limit)
	local gripNow, gripName
	-- a blended hand is never "the" grip: the next handGrip always re-seats. (It was nil, which IS the guns' grip: leaving
	-- the Karambit mid-draw (the fingers half open) made the pistol's handGrip(nil) a no-op, and the gun kept the karambit's
	-- fingers + their glove pieces (long index bar, knuckle plates 0.18 off) until the next full karambit trip, user 2026-12-14)
	local BLENDED = {}
	function handGrip(name)
		local spec = name and GRIPS[name]
		gripName = name
		if spec == gripNow then
			return
		end
		gripNow = spec
		for n, b in gripBase do
			local g = spec and spec[n]
			if g then
				b.part.Size = g.size
				b.motor.C0 = b.palmIn0 * g.cf * b.motor.C1
			else
				b.part.Size = b.size
				b.motor.C0 = b.c0
			end
		end
	end

	-- a grip half-way between two (the karambit inspect's fingers easing off the handle and back: no pop)
	function handGripBlend(a, b, t)
		if t <= 0.001 then
			return handGrip(a)
		end
		gripNow = BLENDED -- (the next plain handGrip re-seats, even to the guns' nil grip)
		local sa, sb = GRIPS[a], GRIPS[b]
		for n, base in gripBase do
			local ga, gb = sa and sa[n], sb and sb[n]
			local c0a = ga and base.palmIn0 * ga.cf * base.motor.C1 or base.c0
			local c0b = gb and base.palmIn0 * gb.cf * base.motor.C1 or base.c0
			base.motor.C0 = c0a:Lerp(c0b, t)
			base.part.Size = (ga and ga.size or base.size):Lerp(gb and gb.size or base.size, t)
		end
	end

	function withRestHand(f)
		local name, k = gripName, handScaleNow
		handGrip(nil)
		handScale(1)
		f()
		handScale(k)
		gripNow = BLENDED
		handGrip(name)
	end
end

local leftParts = {}
-- The posed left arm's SurfaceGuis (the watch dial; FX/Watch adds it after this loads, and LocalTransparencyModifier
-- doesn't hide it) have ONE owner: off while the R6 arm shows (simpleArm) or the arm is away (one-handed melee), else
-- their own Enabled. Two save/restore tables used to fight: knife -> any rifle -> pistol saved "off" as the dial's own
-- state and the pistol's watch lost its dial for good (user 2026-12-04: "the watch shows fine but the dials don't,
-- mainly when holding pistol").
local leftGuis = { own = {}, r6 = false, away = false }
for _, p in arms.model:GetDescendants() do
	-- (the LeftArm part itself too: it isn't its own ancestor, and it showed at the far right of the knife's swing 1,
	-- user 2026-11-30 "part of left arm is visible on far right of screen")
	if p:IsA("BasePart") and (p.Name == "LeftArm" or p:FindFirstAncestor("LeftArm")) then
		table.insert(leftParts, p)
	end
end

-- Break-action reload: the player's own left arm (sleeve, cuff, watch), held straight, with the hand closed into one
-- plain glove block instead of posed fingers (user: no fingers, our own arm, no L shape). The arm points at a spot off
-- the bottom-left of the screen (camera space) while it loads. Studio: DevFist / DevShoulder / DevArmShift (Vector3).
local FIST_SIZE = Vector3.new(0.17, 0.17, 0.17)
local FIST_AT = CFrame.new(0, 0, 0.785) -- forearm space, just past the glove cuff
local ARM_SHOULDER = Vector3.new(-1.2, -1.1, -0.8)
local BREAK_SHOULDER = Vector3.new(-1.25, -0.8, -0.85) -- break-action loading: level, in over the top
local ARM_HOLD = Vector3.new(-0.55, -1.9, -0.9) -- R6: the arm rises steeply from the bottom left so the glove fist shows past it (was -0.75, -1.05, -0.2)
local ARM_SHIFT = Vector3.new(-0.08, 0.04, 0) -- hand off the held palm (camera space): keeps the chambers in view
local leftFist, leftSleeve, leftForeZ
-- (user 2026-12-02) the reload / guard left arm is R6 like the knife arm: one straight sleeve block with the Claude Design
-- glove fist on the end (the posed forearm, its cuff and watch are hidden while it shows)
local LEFT_R6_W = 0.24 -- (0.28 read too big, user 2026-12-02)
local leftR6
local leftR6Watch = {} -- the watch copied onto the R6 arm
do
	local forearm = arms.LeftArm and arms.LeftArm.Part1
	if forearm then
		leftForeZ = forearm.Size.Z
		leftFist = Instance.new("Part")
		leftFist.Name = "LeftFist"
		leftFist.Size = FIST_SIZE
		leftFist.Color, leftFist.Material, leftFist.Transparency = GLOVE, Enum.Material.Leather, 1
		leftFist.CanCollide, leftFist.CanQuery, leftFist.CanTouch, leftFist.CastShadow, leftFist.Massless = false, false, false, false, true
		leftFist.CFrame = forearm.CFrame * FIST_AT
		-- a block glove (Combat/GloveKit): the fingers out along the forearm, the back of the hand where the posed left hand has it
		leftFist:SetAttribute("GloveTip", Vector3.zAxis)
		leftFist:SetAttribute("GloveLeft", true)
		leftFist:SetAttribute("GloveArm", LEFT_R6_W) -- the glove sized to the R6 arm, as on the Claude Design sleeve
		-- the back of the glove on the forearm's +Y (simpleArm keeps +Y up, so the camera above sees the padded back)
		leftFist:SetAttribute("GloveBack", Vector3.yAxis)
		local m = Instance.new("Motor6D")
		m.Part0, m.Part1, m.C0 = forearm, leftFist, FIST_AT
		m.Parent = leftFist
		leftFist.Parent = arms.model
		-- more of the same sleeve straight back from the elbow, so the arm runs off the screen
		leftSleeve = Instance.new("Part")
		leftSleeve.Name = "LeftSleeve"
		leftSleeve.Size = Vector3.new(forearm.Size.X, forearm.Size.Y, 1.4)
		leftSleeve.Color, leftSleeve.Material, leftSleeve.Transparency = forearm.Color, forearm.Material, 1
		leftSleeve.CanCollide, leftSleeve.CanQuery, leftSleeve.CanTouch, leftSleeve.CastShadow, leftSleeve.Massless = false, false, false, false, true
		local back = CFrame.new(0, 0, -forearm.Size.Z / 2 - 0.7)
		leftSleeve.CFrame = forearm.CFrame * back
		local sm = Instance.new("Motor6D")
		sm.Part0, sm.Part1, sm.C0 = forearm, leftSleeve, back
		sm.Parent = leftSleeve
		leftSleeve.Parent = arms.model
		-- the R6 arm: from the fist straight back along the forearm line and off the screen, in the sleeve's cloth
		local cloth = forearm:FindFirstChild("Sleeve", true) or forearm
		leftR6 = Instance.new("Part")
		leftR6.Name = "LeftR6Arm"
		leftR6.Size = Vector3.new(LEFT_R6_W, LEFT_R6_W, 3.2)
		leftR6.Color, leftR6.Material, leftR6.Transparency = cloth.Color, cloth.Material, 1
		leftR6.CanCollide, leftR6.CanQuery, leftR6.CanTouch, leftR6.CastShadow, leftR6.Massless = false, false, false, false, true
		local r6at = FIST_AT * CFrame.new(0, 0, -(FIST_SIZE.Z / 2 + 1.6))
		leftR6.CFrame = forearm.CFrame * r6at
		local rm = Instance.new("Motor6D")
		rm.Part0, rm.Part1, rm.C0 = forearm, leftR6, r6at
		rm.Parent = leftR6
		leftR6.Parent = arms.model
		-- the wristwatch moves onto the R6 arm (user 2026-12-02 "the watch needs to be showing"): a copy of the posed
		-- arm's watch (case, bezel, face, lugs, crown, strap) on top of the R6 sleeve just behind the glove; FX/Watch puts
		-- a dial on its face too
		local face = forearm:FindFirstChild("WatchFace")
		if face then
			local faceRel = forearm.CFrame:ToObjectSpace(face.CFrame)
			local wristZ = FIST_AT.Z - FIST_SIZE.Z / 2 -- where the glove ends
			local shift = Vector3.new(0, LEFT_R6_W / 2 - forearm.Size.Y / 2, (wristZ - 0.06) - faceRel.Z)
			for _, part in forearm:GetChildren() do
				if part:IsA("BasePart") and (part.Position - face.Position).Magnitude < 0.2 and part.Name ~= "GloveCuff" and part.Name ~= "WatchGlass" then -- (the glass renders opaque over the dial)
					local c = part:Clone()
					c:ClearAllChildren()
					local rel = forearm.CFrame:ToObjectSpace(part.CFrame)
					c.CFrame = forearm.CFrame * (rel + shift)
					c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow, c.Massless, c.Anchored = false, false, false, false, true, false
					c:SetAttribute("R6Watch", part.Transparency)
					c.Transparency = 1
					if part.Name == "StrapTop" then
						c.Size = Vector3.new(LEFT_R6_W + 0.02, c.Size.Y, c.Size.Z) -- round the (narrower) R6 sleeve
					end
					local w = Instance.new("WeldConstraint")
					w.Part0, w.Part1 = leftR6, c
					w.Parent = c
					c.Parent = leftR6
					table.insert(leftR6Watch, c)
				end
			end
			-- the strap all the way round the R6 sleeve (the posed arm's strap only covered its top)
			local top = forearm:FindFirstChild("StrapTop")
			if top then
				local band = Instance.new("Part")
				band.Name = "WatchStrap"
				band.Size = Vector3.new(LEFT_R6_W + 0.012, LEFT_R6_W + 0.012, top.Size.Z)
				band.Color, band.Material = top.Color, top.Material
				band.CanCollide, band.CanQuery, band.CanTouch, band.CastShadow, band.Massless = false, false, false, false, true
				local rel = forearm.CFrame:ToObjectSpace(top.CFrame)
				local z = leftR6.CFrame:PointToObjectSpace((forearm.CFrame * (rel + shift)).Position).Z
				band.CFrame = leftR6.CFrame * CFrame.new(0, 0, z)
				band:SetAttribute("R6Watch", 0)
				band.Transparency = 1
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = leftR6, band
				w.Parent = band
				band.Parent = leftR6
				table.insert(leftR6Watch, band)
			end
		end
	end
end
-- bolt-action cycle: the right hand as the same simple straight arm + block fist (the posed right arm hides; the gun
-- rests on the left hand). Anchored, placed each frame from a shoulder off the bottom-right of the screen.
local BOLT_SHOULDER = Vector3.new(1.25, -1.2, -0.45) -- camera space (wide right, low, forward: the arm clears the stock, <10% of the screen)
local BOLT_RISE = Vector3.new(0.75, -2.4, 0.05) -- camera space: where the arm rises from as it fades in (below the screen)
local boltFist, boltArm
do
	local forearm = arms.RightArm and arms.RightArm.Part1
	if forearm then
		local function block(name, size, color, material)
			local b = Instance.new("Part")
			b.Name, b.Size, b.Color, b.Material, b.Transparency = name, size, color, material, 1
			b.Anchored, b.CanCollide, b.CanQuery, b.CanTouch, b.CastShadow = true, false, false, false, false
			b.Parent = arms.model
			return b
		end
		boltFist = block("RightBoltFist", FIST_SIZE, GLOVE, Enum.Material.Leather)
		-- placed with lookAt toward where the hand reaches: the fingers out along -Z, the back of the hand up
		boltFist:SetAttribute("GloveTip", -Vector3.zAxis)
		boltFist:SetAttribute("GloveBack", Vector3.yAxis)
		-- the R6 arm's width and its glove, like the left (user 2026-12-03: the forearm-wide arm wore a glove sized to it,
		-- a block filling half the screen at the knob)
		boltFist:SetAttribute("GloveArm", LEFT_R6_W)
		boltArm = block("RightBoltArm", Vector3.new(LEFT_R6_W, LEFT_R6_W, 1.7), forearm.Color, forearm.Material)
	end
end
local rightParts = {}
for _, p in arms.model:GetDescendants() do
	-- the forearm part itself too (it isn't its own ancestor), or it stays up beside the bolt arm
	if p:IsA("BasePart") and (p.Name == "RightArm" or p:FindFirstAncestor("RightArm")) then
		table.insert(rightParts, p)
	end
end
-- melee only: both forearm sleeves run on back past the elbow, so a swing never leaves a cut-off sleeve box floating
-- mid-view (review 2026-11-28: katana cuts, axe wind-up, Hawk); guns keep their arms exactly as before (the right
-- extension stays hidden, the left sleeve keeps its 1.4)
local SLEEVE_GUN, SLEEVE_MELEE, SLEEVE_RIGHT = 1.4, 3.2, 2.4
local rightSleeve
do
	local fore = rightMain and (rightMain.Name == "Sleeve" and rightMain or rightMain:FindFirstChild("Sleeve", true) or rightMain)
	local grip = arms.model:FindFirstChild("RightGrip", true)
	if fore and grip then
		local toGrip = fore.CFrame:PointToObjectSpace(grip.WorldPosition)
		local back = CFrame.new(0, 0, (toGrip.Z > 0 and -1 or 1) * (fore.Size.Z / 2 + SLEEVE_RIGHT / 2)) -- away from the hand
		rightSleeve = Instance.new("Part")
		rightSleeve.Name = "RightSleeve"
		rightSleeve.Size = Vector3.new(fore.Size.X, fore.Size.Y, SLEEVE_RIGHT)
		rightSleeve.Color, rightSleeve.Material, rightSleeve.Transparency = fore.Color, fore.Material, 1
		rightSleeve.CanCollide, rightSleeve.CanQuery, rightSleeve.CanTouch, rightSleeve.CastShadow, rightSleeve.Massless = false, false, false, false, true
		rightSleeve.CFrame = fore.CFrame * back
		local m = Instance.new("Motor6D")
		m.Part0, m.Part1, m.C0 = fore, rightSleeve, back
		m.Parent = rightSleeve
		rightSleeve.Parent = arms.model
	end
end
local function meleeSleeves(on)
	if leftSleeve and leftForeZ then
		local len = on and SLEEVE_MELEE or SLEEVE_GUN
		leftSleeve.Size = Vector3.new(leftSleeve.Size.X, leftSleeve.Size.Y, len)
		leftSleeve:FindFirstChildOfClass("Motor6D").C0 = CFrame.new(0, 0, -leftForeZ / 2 - len / 2)
	end
	if rightSleeve then
		rightSleeve.Transparency = on and 0 or 1
	end
end
-- The default Knife's arm, R6 style (user 2026-12-01: "remove the hand. so its the arm and hand as 1 like an R6 model",
-- then "no just the Knife not the others"): it hides the posed right arm, sleeve, glove and hand and shows ONE straight
-- block along the forearm, a glove-coloured end where the fist was, the handle through the middle of that end (its left
-- arm is already hidden: SIMPLE.Knife away). Every other melee and every gun keeps its arms and hands.
local R6_W, R6_END, R6_LEN = 0.22, 0.26, 3.6 -- (0.28 covered too much, user 2026-12-02) -- the block's cross-section, its glove end, the sleeve run off the screen
-- the block's line, sleeve -> grip, in grip space: fitted with the knife's hold (2026-12-01) so the block runs from the handle
-- down to the bottom right toward the camera like the user's screenshot (the posed forearm's line was -0.166, 0.412, -0.726)
local FORE_GRIP = Vector3.new(0.989, 0.102, 0.107).Unit
-- every R6-armed melee and its block's line (the Hawk keeps its posed forearm's line, so it sits where its arm was:
-- user 2026-12-01 "hawk needs the r6 hand holding it in its current position")
-- (the Knife's arm, user 2026-12-02 "change the hold": it ran straight back at the camera, so only the end of the fist
-- showed and the glove couldn't be seen. It now comes up from the bottom right with the back of the hand turned to the
-- camera; the knife itself doesn't move. Measured live in Play: camera-space arm (0.6, -0.5, 0.62).)
local R6_FORE = { Knife = Vector3.new(0.389, 0.906, -0.167).Unit, Hawk = Vector3.new(-0.166, 0.412, -0.726).Unit,
	Firebreak = Vector3.new(-0.166, 0.412, -0.726).Unit, Tsukiyo = Vector3.new(-0.166, 0.412, -0.726).Unit }
-- (2026-12-16) the two-handers hang from the shoulder too, so a swing turns the weapon freely and the arm follows the
-- hand (the same block glove as their left hand)
-- the back of the hand per R6 weapon (grip space; the block's +X, where Combat/GloveKit puts the glove's back)
local R6_BACK = { Knife = Vector3.new(-0.900, 0.335, -0.280) }
local R6_HANG = { Hawk = 1.6, Firebreak = 1.6, Tsukiyo = 1.6 } -- (R6_SHOULDER below) how far back along the rest line the shoulder sits
local R6_THIN = { Hawk = 0.9 } -- the block's cross-section per weapon (user 2026-12-01: the Hawk's arm ~10 % thinner)
local r6Right, r6RightEnd
local r6Line -- (fg) lays both blocks along a weapon's line
local r6Grip -- the right grip attachment the blocks hang from
-- R6 arms hung from the shoulder (the Hawk, user 2026-12-01 "defying physics"): the block runs from the fist to a fixed
-- camera-space shoulder off the bottom right every frame instead of turning with the handle, so a swing can turn the
-- weapon any way and the arm still comes up from below. The shoulder sits on the posed forearm's line at rest (1.6 back),
-- so the hold looks as it did.
local R6_SHOULDER = {}
for name, back in R6_HANG do
	R6_SHOULDER[name] = HIP[name].Position - HIP[name]:VectorToWorldSpace(R6_FORE[name]) * back
end
do
	local function block(name, size, color, material, part0, c0)
		local b = Instance.new("Part")
		b.Name, b.Size, b.Color, b.Material, b.Transparency = name, size, color, material, 1
		b.CanCollide, b.CanQuery, b.CanTouch, b.CastShadow, b.Massless = false, false, false, false, true
		b.CFrame = part0.CFrame * c0
		local m = Instance.new("Motor6D")
		m.Part0, m.Part1, m.C0 = part0, b, c0
		m.Parent = b
		b.Parent = arms.model
		return b
	end
	local grip = arms.model:FindFirstChild("RightGrip", true)
	local fore = rightMain and (rightMain:FindFirstChild("Sleeve", true) or rightMain)
	if grip and grip.Parent and fore then
		-- grip space: z back along the forearm (to the elbow), x the back of the hand square to it (tools/anim/grips.py)
		local z = -FORE_GRIP
		local x = (Vector3.xAxis - z * z.X).Unit
		local axes = CFrame.fromMatrix(Vector3.zero, x, z:Cross(x), z)
		local inHand = grip.CFrame -- grip space -> the grip's part
		r6RightEnd = block("R6RightEnd", Vector3.new(R6_W, R6_W, R6_END), GLOVE, Enum.Material.Leather, grip.Parent, inHand * axes)
		-- a block glove (Combat/GloveKit): grip space z runs back to the elbow, x is the back of the hand
		r6RightEnd:SetAttribute("GloveTip", -Vector3.zAxis)
		r6RightEnd:SetAttribute("GloveBack", Vector3.xAxis)
		r6Right = block("R6Right", Vector3.new(R6_W, R6_W, R6_LEN), fore.Color, fore.Material, grip.Parent,
			inHand * axes * CFrame.new(0, 0, R6_END / 2 + R6_LEN / 2))
		r6Grip = grip
		r6Line = function(fg, bk)
			local z2 = -fg
			local x2 = if bk then (bk - z2 * bk:Dot(z2)).Unit else (Vector3.xAxis - z2 * z2.X).Unit
			local a2 = CFrame.fromMatrix(Vector3.zero, x2, z2:Cross(x2), z2)
			r6RightEnd:FindFirstChildOfClass("Motor6D").C0 = inHand * a2
			r6Right:FindFirstChildOfClass("Motor6D").C0 = inHand * a2 * CFrame.new(0, 0, R6_END / 2 + R6_LEN / 2)
		end
	end
end
-- the army-green cloth sleeves over the blocks (Combat/SleeveKit)
function dressSleeves()
	local kit = require(script.Parent.SleeveKit)
	kit.load()
	kit.block(leftR6, 1)
	kit.block(leftSleeve, 1)
	kit.block(boltArm, -1)
	kit.block(r6Right, -1)
	if rightSleeve then
		local grip = arms.model:FindFirstChild("RightGrip", true)
		kit.block(rightSleeve, if grip and rightSleeve.CFrame:PointToObjectSpace(grip.WorldPosition).Z > 0 then 1 else -1)
	end
	for _, side in { "LeftArm", "RightArm" } do
		local main = arms[side] and arms[side].Part1
		if main then
			kit.forearm(main)
		end
	end
end
local function r6Arms(on, key)
	if on and r6Line then
		r6Line(R6_FORE[key] or FORE_GRIP, R6_BACK[key])
		local w = R6_W * (R6_THIN[key] or 1)
		r6RightEnd.Size = Vector3.new(w, w, R6_END)
		r6Right.Size = Vector3.new(w, w, R6_LEN)
	end
	for _, p in rightParts do
		p.LocalTransparencyModifier = on and 1 or 0
	end
	for p in fistParts do
		p.LocalTransparencyModifier = on and 1 or 0
	end
	if rightSleeve then
		rightSleeve.LocalTransparencyModifier = on and 1 or 0
	end
	if r6Right then
		r6Right.Transparency, r6RightEnd.Transparency = on and 0 or 1, on and 0 or 1
	end
end

local boltFade = 0
local dev -- (Studio tuning, below)
local function boltHand(gun, c, cam, scoped)
	-- the posed right hand and the block arm cross-fade as the hand leaves the grip (and back), and the block arm starts
	-- along the posed forearm, so nothing pops (review 2026-11-28: a sleeve block appeared bottom-right at the swap)
	local reach = c > 0 and c < 1 and Poses.track(c, BOLT_KEYS.reach) or 0
	local on = boltFist ~= nil and not scoped and gun.knob ~= nil
	local start = dev.boltOn or BOLT_ON
	local fade = on and math.clamp(math.min(c - start, 1 - start - c) / BOLT_FADE, 0, 1) or 0
	fade = fade * fade * (3 - 2 * fade)
	if fade ~= boltFade then
		boltFade = fade
		boltFist.Transparency, boltArm.Transparency = 1 - fade, 1 - fade
		for _, p in rightParts do
			p.LocalTransparencyModifier = fade
		end
	end
	if fade <= 0 then
		return
	end
	-- from beside the grip to over the knob's outside (the fist holds it from the right) and back
	local hand = gun.handle.CFrame
	local g = dev.boltGrab or BOLT_GRAB
	local knob = gun.knob.Position + hand:VectorToWorldSpace(Vector3.new(g.X, g.Y, g.Z))
	local grip = arms.grip and arms.grip.WorldPosition + hand.RightVector * 0.14 + hand.UpVector * 0.03 or knob
	-- the fist comes up from below the screen to its path as it reaches (and drops back as it lets go)
	-- (the drop follows the reach, not the fade, and is small: 0.5 tied to the 0.14 s fade fell 0.37 of the screen in 0.05 s;
	-- the way in peaks at 0.104 / 0.117 / 0.132 for a drop of 0 / 0.05 / 0.1, gate E22)
	local point = grip:Lerp(knob, reach) - cam.UpVector * ((dev.boltDrop or 0.05) * (1 - reach)) -- (cam is the camera CFrame)
	-- and out round the receiver's side on the way (straight, the glove cut the chassis 0.06 going in and out, Play scan)
	point += hand.RightVector * ((dev.boltArc or 0.1) * 4 * reach * (1 - reach))
	-- the shoulder: the arm rises from below the screen while it fades in (review round 3: a block slab faded in over
	-- the stock read as a pop), then swings out to the wide shoulder; back down the same way as it fades out
	local swing = math.clamp(fade * 1.4 - 0.4, 0, 1)
	local shoulder = cam:PointToWorldSpace(BOLT_RISE:Lerp(dev.boltShoulder or BOLT_SHOULDER, swing * swing * (3 - 2 * swing)))
	local dir = (point - shoulder).Unit
	-- the back of the glove (gun right, up, back): out to the gun's right, so the palm closes on the knob from the right and
	-- the glove stays beside the receiver (user 2026-12-03: with the back up it sat over the scope)
	local back = hand:VectorToWorldSpace(dev.boltBack or Vector3.xAxis)
	back = (back - dir * back:Dot(dir)).Unit
	boltFist.CFrame = CFrame.lookAt(point, point + dir, back) -- (the glove's back is the fist's +Y)
	local mid = point - dir * (FIST_SIZE.Z / 2 + boltArm.Size.Z / 2)
	boltArm.CFrame = CFrame.lookAt(mid, mid + dir, back)
end

-- a reload's right hand (Poses swapSpec o.rightOff): the posed right arm cross-fades to the same simple straight arm as
-- the bolt cycle, its fist kept beside the grip and its forearm in from the wide right shoulder, so it no longer hangs
-- down behind the grip over a bullpup's mag well (Kestrel, user 2026-11-29). Called every frame (0 restores the arm)
local gripFade = 0
local function gripHand(fade, cam, scoped)
	if not boltFist or scoped then
		fade = 0
	end
	fade = fade * fade * (3 - 2 * fade)
	if fade ~= gripFade then
		gripFade = fade
		boltFist.Transparency, boltArm.Transparency = 1 - fade, 1 - fade
		for _, p in rightParts do
			p.LocalTransparencyModifier = fade
		end
	end
	if fade <= 0 then
		return
	end
	local grip = arms.grip and arms.grip.WorldCFrame or arms.hand.CFrame
	-- (0.18 right of the grip: at 0.14 the forearm grazed the right of the mag well, 0.05)
	local point = grip.Position + grip.RightVector * 0.18 + grip.UpVector * 0.03 - cam.UpVector * (0.5 * (1 - fade))
	local swing = math.clamp(fade * 1.4 - 0.4, 0, 1)
	local shoulder = cam:PointToWorldSpace(BOLT_RISE:Lerp(BOLT_SHOULDER, swing * swing * (3 - 2 * swing)))
	local dir = (point - shoulder).Unit
	boltFist.CFrame = CFrame.lookAt(point, point + dir)
	local mid = point - dir * (FIST_SIZE.Z / 2 + boltArm.Size.Z / 2)
	boltArm.CFrame = CFrame.lookAt(mid, mid + dir)
end

local HAND_PARTS = { Palm = true, BackOfHand = true, BackSeam = true, KnucklePad = true, IndexFinger = true, MiddleFinger = true,
	RingFinger = true, Thumb = true, ThumbBase = true }
local fistShown = false -- nil = refresh
local hideLeft -- set once `current` exists
local leftGone = false -- the posed left arm hidden outright (one-handed melee)

-- the plain knife (slot 3 holding StartKnife "Knife") keeps the posed, detailed right hand on its handle (user
-- 2026-11-27: "when holding knife with right hand dont simplify it"); every other melee (Knuckler / Hawk in the slot,
-- the main-slot melees) closes into the block fist
-- the Firebreak, Hawk and Knuckler grip with the posed, detailed right hand too (user 2026-11-29: "right hand detailed ...
-- like how its gripped around the pistol"); their handles sit in its fingers along the pistol-grip line (HOLD Rx 75, raked 15)
local DETAILED_HAND = { Firebreak = true, Hawk = true, Karambit = true }
local function wantsFist(name)
	if name == "Knife" then
		local key = KnifeSlot.key(player)
		return key ~= "Knife" and not DETAILED_HAND[key]
	end
	return KnifeSlot.isMelee(name) and not DETAILED_HAND[name]
end
local function isMeleeView(name) -- a melee in the hand (the long melee sleeves), whichever right hand holds it
	if name == "Knife" then
		return KnifeSlot.key(player) ~= "Knife"
	end
	return KnifeSlot.isMelee(name)
end

local function setFist(on)
	for p, t in fistParts do
		p.Transparency = on and t or 1
	end
	for p, t in handParts do
		p.Transparency = on and 1 or t
	end
end

local function addFlash(gun)
	local anchor = gun.muzzle.Parent
	local function piece(name, size, offset)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Material = Enum.Material.Neon
		p.Color = Color3.fromRGB(255, 196, 112)
		p.Transparency = 1
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
		p.CFrame = gun.muzzle.WorldCFrame * offset
		p.Parent = gun.model
		local m = Instance.new("Motor6D")
		m.Part0, m.Part1 = anchor, p
		m.C0 = anchor.CFrame:ToObjectSpace(p.CFrame)
		m.Parent = p
		return p, m
	end
	gun.flash = { (piece("Flash", Vector3.new(0.08, 0.08, 0.3), CFrame.new(0, 0, -0.15))) }
	local star, starMotor = piece("FlashStar", Vector3.new(0.3, 0.05, 0.02), CFrame.new(0, 0, -0.02))
	table.insert(gun.flash, star)
	gun.star, gun.starBase = starMotor, starMotor.C0
end

-- Long guns: swing the rigid left forearm so the palm lands on the gun's LeftGrip (handguard / pump),
-- the elbow sitting `elbow` (grip space, unit-ish) back from the hand. A grip-space transform applied to the
-- left arm like the pose offsets. `offset` nudges the palm off the marker (under the handguard, not in it).
local LEFT = {
	SMG = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(-0.06, -0.07, 0.02) }, -- wraps the vertical foregrip from the left
	Shotgun = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(0, -0.1, 0), roll = 30 },
	-- palm flat under the wide fore-end, turned sideways so the fingers wrap the far side (user: the hand floated beside
	-- the wood); openDrop = how far it sinks as the fore-end swings down
	Coachgun = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(0.13, -0.105, 0.168), roll = 62, yaw = -80,
		openDrop = 0.05 },
	-- armoury holds from the Play clip sweep (hand points vs gun parts, max 0.005 at rest, fire and the reload's
	-- hand-on-mag frame); magDrop = where the reload hand meets the mag, from the mag centre (grip space)
	Ranger = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(0, -0.16, 0), roll = 30, -- cups the fore-stock
		magDrop = Vector3.new(0.035, -0.1, 0) },
	Patriot = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(0.02, -0.14, 0.03), roll = 30, -- cups the round handguard
		magDrop = Vector3.new(0.02, -0.14, 0.03) },
	-- the SMG's vertical-foregrip hold, fingers curled round it; the reload hand takes the drum from underneath
	Speakeasy = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(-0.08, -0.07, -0.02), curl = 10,
		magDrop = Vector3.new(0, -0.22, -0.03) },
	ArcCoil = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(0, -0.1, 0), roll = 30 }, -- cups the handguard cage
	Gale = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(-0.06, -0.07, 0.02) }, -- the vertical front grip
	-- first-pass box-gun holds (gate tunes them): Brigand cups the handguard behind the handstop, Hammer takes
	-- its vertical foregrip like the MG
	Brigand = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(0, -0.14, 0), roll = 30 },
	Hammer = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(-0.09, -0.07, 0.02) },
	Longbow = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(0, -0.14, 0), roll = 30 }, -- cups the fore-end
	Mauler = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(0, -0.14, 0), roll = 30 }, -- cups the handguard
	Rattler = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(-0.06, -0.07, 0.02) }, -- the angled foregrip
	-- Armoury II
	Vandal = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(-0.06, -0.07, 0.02) }, -- the front grip
	Kestrel = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(0, -0.12, 0), roll = 30 }, -- under the handguard
	Bulwark = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(0, -0.14, 0), roll = 30 }, -- cups the handguard
	Quarrel = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(0, -0.12, 0), roll = 30 }, -- under the fore-end
	-- the support hand of the pistol hold moved onto the kit's LeftGrip (elbow = the rest forearm's own line, so the hand
	-- only shifts); 0.035 low so the index finger rides under the trigger guard, not in it (Play search: clean)
	Sovereign = { elbow = Vector3.new(-0.451, -0.419, 0.788), offset = Vector3.new(-0.035, -0.035, -0.055) },
	-- break-action like the Coachgun (first pass from its values; the gate tunes the fat 40mm barrel's hold + breech)
	-- openDrop 0.09: with the fat fore-end tipped open the block fist sat 0.03-0.04 in its belly at 0.05 (Play scan 2026-11-27)
	Thumper = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(0, -0.14, 0), roll = 30,
		openDrop = 0.09 },
	Lullaby = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(0, -0.14, 0), roll = 30,
		openDrop = 0.09 }, -- the Thumper's frame and fore-end (Build/LullabyKit)
	-- MG: a vertical foregrip under the handguard front (GunKit, ahead of the belt, below the heat-shield cage) takes
	-- the SMG's hold: the rigid hand can't wrap the bare handguard (cage over it, fingers stand 90 deg off the palm)
	-- offset 0.03 further left than the SMG keeps the thumb off the handguard; magDrop = the reload hand meets the
	-- ammo box on its left face (the foregrip pose would put the fingers through the box from its centre)
	MG = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(-0.09, -0.07, 0.02), magDrop = Vector3.new(-0.21, -0.06, 0) },
}
-- The simple left arm (user rule 2026-11-25, every gun; the pistol, Warden and Nova keep the two-handed grip and use it to reload): our own
-- sleeve held straight with one closed block hand, no posed fingers. All grip space: fist = block centre from the
-- gun's LeftGrip; mag = block on the mag; out = the mag's way out; bolt = block from the Bolt part (slap = a spot on the
-- left of the receiver instead, for right-side bolts); boltVia = how it comes in to it; belt / port = shotgun loading spots.
-- (2026-12-02, user: "look where the grips are", then "too far in"): the glove fist sits halfway between each gun's
-- LeftGrip and clear of the gun; whatever of the glove ends
-- up inside the gun is cut off at rest (simpleArm -> GloveKit.clip)
local SIMPLE = {
	SMG = { fist = Vector3.new(-0.06, -0.09, 0), mag = Vector3.new(0, -0.27, -0.36), bolt = Vector3.new(-0.06, 0.02, 0.02), boltVia = Vector3.new(-0.1, 0.02, 0) },
	Shotgun = { fist = Vector3.new(-0.05, -0.195, 0), belt = Vector3.new(-0.3, -0.6, -0.35), port = Vector3.new(0, -0.2, -0.24) }, -- port + SHELL_IN_HAND unchanged: the shell still enters the port at the same spot (and the fist stays under the trigger guard)
	MG = { fist = Vector3.new(-0.08, -0.09, 0), mag = Vector3.new(-0.12, -0.27, -0.4), slap = Vector3.new(-0.17, 0.12, -0.2) },
	Coachgun = { fist = Vector3.new(-0.08, -0.14, 0.02), reach = BREAK_SHOULDER },
	Ranger = { fist = Vector3.new(-0.05, -0.16, -0.04), mag = Vector3.new(0, -0.17, -0.28), slap = Vector3.new(-0.15, 0.15, -0.28) },
	Patriot = { fist = Vector3.new(-0.07, -0.1, -0.04), mag = Vector3.new(0, -0.31, -0.43), slap = Vector3.new(-0.15, 0.14, -0.28) },
	Speakeasy = { fist = Vector3.new(-0.05, -0.03, 0), mag = Vector3.new(0, -0.29, -0.27), slap = Vector3.new(-0.15, 0.16, -0.28) },
	-- box guns (2026-11-25)
	Rattler = { fist = Vector3.new(-0.06, -0.13, 0), mag = Vector3.new(0, -0.3, -0.2), bolt = Vector3.new(-0.06, 0.02, 0.02), boltVia = Vector3.new(-0.1, 0.02, 0) },
	Brigand = { fist = Vector3.new(-0.06, -0.13, 0), mag = Vector3.new(0, -0.27, -0.42), slap = Vector3.new(-0.15, 0.14, -0.28) },
	Mauler = { fist = Vector3.new(-0.14, -0.145, -0.12), mag = Vector3.new(0, -0.33, -0.335), bolt = Vector3.new(-0.06, 0.02, 0.02), boltVia = Vector3.new(-0.1, 0.02, 0) }, -- 0.11 left, 0.12 fwd: the wrist sat 0.10 in the drum (E10)
	Hammer = { fist = Vector3.new(-0.11, -0.02, 0), mag = Vector3.new(-0.06, -0.26, -0.38), slap = Vector3.new(-0.175, 0.17, -0.2) },
	Longbow = { fist = Vector3.new(-0.05, -0.125, 0), mag = Vector3.new(0, -0.14, -0.33), slap = Vector3.new(-0.15, 0.14, -0.2) },
	ArcCoil = { fist = Vector3.new(-0.06, -0.145, -0.06), mag = Vector3.new(0, -0.17, -0.33), slap = Vector3.new(-0.155, 0.19, -0.25) },
	Thumper = { fist = Vector3.new(-0.06, -0.19, 0.02), reach = BREAK_SHOULDER }, -- 0.03 lower: off the fat fore-end's belly (0.021 in, E10)
	Lullaby = { fist = Vector3.new(-0.06, -0.19, 0.02), reach = BREAK_SHOULDER },
	-- Armoury II: mag spots from each kit's Mag bounds (bottom + a little up). Kestrel is a bullpup (mag behind the grip);
	-- the Vandal's long mag sits in the raked grip and drops out along it, its empty reload slaps the slide's left side
	Kestrel = { fist = Vector3.new(-0.02, -0.09, 0), mag = Vector3.new(0, -0.2, 0.26), bolt = Vector3.new(-0.05, 0, 0.02), boltVia = Vector3.new(-0.1, 0.02, 0) },
	Bulwark = { fist = Vector3.new(-0.06, -0.15, 0), mag = Vector3.new(0, -0.25, -0.23), bolt = Vector3.new(-0.05, 0, 0.02), boltVia = Vector3.new(-0.1, 0.02, 0) },
	Vandal = { fist = Vector3.new(-0.07, -0.1, -0.02), mag = Vector3.new(0, -0.43, 0.05), out = Vector3.new(0, -0.966, 0.259), slap = Vector3.new(-0.1, 0.14, -0.2) }, -- the wrist cuff sat 0.02 in the guard plate (E10)
	-- the crossbow reloads with the plain long-gun reload: the hand dips under the rail to the quiver and back; the
	-- loaded bolt (Arrow group) hides while the chamber is empty
	Quarrel = { fist = Vector3.new(-0.07, -0.14, 0) }, -- (Play scan: at -0.08 the block's corner sat in the fore-end)
	-- the fire axe's haft: the block fist on LeftGrip (the posed hand stood open beside the haft); hold = where its
	-- straight forearm comes from at rest (camera space): low left, so it crosses diagonally instead of filling the bottom
	-- (fist = grip-space offset off LeftGrip; hold = where the straight forearm comes from, camera space)
	-- the plain knife: one hand, the right (user 2026-11-30 "only show 1 hand with the knife"): the left arm away through the
	-- hold and both swings
	Knife = { fist = Vector3.zero, hold = Vector3.new(-1.0, -1.4, -0.2), away = true },
	Karambit = { fist = Vector3.zero, hold = Vector3.new(-1.0, -1.4, -0.2), away = true }, -- one hand: the left arm (glove, watch, sleeve) hidden every frame (user 2026-11-30: "when swinging you can see arm parts around screen")
	-- the Hawk: one hand; its posed left arm's watch and sleeve swung in at the far right of the second swing (user 2026-12-16)
	Hawk = { fist = Vector3.zero, hold = Vector3.new(-1.0, -1.4, -0.2), away = true },
	-- the Firebreak: two hands apart (user 2026-11-30 "No, two hands", after the one-handed video round): the left block
	-- fist on the tape below the detailed right hand, its forearm in from the bottom edge
	Firebreak = { fist = Vector3.new(-0.120, -0.450, -0.040), hold = Vector3.new(-1.6, -1.4, -0.5) },
	-- (the Knuckler shows no left hand: user 2026-11-29)
	-- every two-handed melee takes the block fist too (user 2026-11-27: the left hand is always the simplified one)
	Tsukiyo = { fist = Vector3.new(-0.078, -0.150, -0.078), hold = Vector3.new(-1.3, -1.2, -0.3) }, -- on the tsuka below the right fist (DI2 order); whole-arm clean at rest, carried through the cuts
	Ripsaw = { fist = Vector3.new(0.226, 0.162, 0.223), hold = Vector3.new(-1.3, -1.6, -0.5) }, -- the left arm in from the lower left, clear of the engine (review 2026-11-29) -- on the left side of the loop handle (on its top the cuff sat in the body)
}
local DOWN = Vector3.new(0, -1, 0)
local GRIP_MAG = { Pistol = false, Sovereign = false, Nova = Vector3.new(0, 0.963, -0.269) } -- mags inside the grip: the mag's up in grip space (false = read it off the part)
local LOADER_HAND = Vector3.new(-0.13, -0.1, 0.03) -- the block hand from the Warden's seated loader
local SHELL_IN_HAND = Vector3.new(0, 0.22, -0.18) -- (2026-12-02: up out of the Claude Design glove, which hid it at 0.1) -- brass end sunk in the fist's top (held), the red body up and ahead where the eye sees it (review: at (0.04, 0.12, -0.14) it perched on the knuckle; at (0, 0.03, -0.16) the fist hid 80 % of it)

-- the left hand + forearm in grip space, measured once from the rest pose
local restHand, restElbow, restPalm
do
	local hand = arms.model:FindFirstChild("LeftGrip", true)
	local forearm = arms.LeftArm and arms.LeftArm.Part1
	local palm = forearm and forearm:FindFirstChild("Palm")
	if hand and forearm then
		local g = arms.root.CFrame * arms.rootToGrip
		restHand, restElbow = g:PointToObjectSpace(hand.WorldPosition), g:PointToObjectSpace(forearm.Position)
		restPalm = palm and g:PointToObjectSpace(palm.Position) or restHand
	end
end

local function leftHold(gun, elbow, offset, roll, yaw, tilt)
	local mark = gun.model:FindFirstChild("LeftGrip", true)
	local grip = gun.model:FindFirstChild("Grip", true)
	if not (mark and grip and restHand) then
		return nil
	end
	local target = grip.WorldCFrame:PointToObjectSpace(mark.WorldPosition) + offset
	local from = (restHand - restElbow).Unit
	local to = -elbow.Unit
	local axis = from:Cross(to)
	local turn = axis.Magnitude > 1e-4 and CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(from:Dot(to), -1, 1))) or ID
	-- roll the hand around the barrel axis so the palm cups under the handguard (thumb along the side, not up)
	-- then tilt (about grip-space right) and yaw (about grip-space up, last) turn the finger row along the
	-- barrel for a horizontal handguard (MG): Ry(yaw) * Rx(tilt) * Rz(roll)
	turn = CFrame.fromEulerAnglesYXZ(math.rad(tilt or 0), math.rad(yaw or 0), math.rad(roll or 0)) * turn
	return CFrame.new(target) * turn * CFrame.new(-restHand)
end

-- Left-hand articulation, per gun (all optional; none = the rig's rest hand). The hand parts hang off the forearm
-- part, so each is re-posed in forearm space: LEFT[name].wrist = Vector3 deg (Euler XYZ about the glove cuff's
-- end), .curl = deg (index/middle/ring bend toward the palm at the knuckle), .thumb = Vector3 deg (Euler XYZ about
-- the thumb's root). Studio: DevWrist / DevCurl / DevThumb override live.
local HAND = { Palm = true, BackOfHand = true, KnucklePad = true, IndexFinger = true, MiddleFinger = true, RingFinger = true, Thumb = true, ThumbBase = true }
local FINGERS = { IndexFinger = true, MiddleFinger = true, RingFinger = true }
local handJoints, wristPivot, knuckleAxis = {}, nil, nil
do
	local forearm = arms.LeftArm and arms.LeftArm.Part1
	if forearm then
		for _, p in leftParts do
			local m = HAND[p.Name] and p:FindFirstChildOfClass("Motor6D")
			if m and m.Part0 == forearm then
				handJoints[p.Name] = { motor = m, rest = m.C0 * m.C1:Inverse() } -- part in forearm space
			end
		end
		local cuff = forearm:FindFirstChild("GloveCuff")
		local palm, back = handJoints.Palm, handJoints.BackOfHand
		if cuff and palm and back then
			local c = forearm.CFrame:ToObjectSpace(cuff.CFrame)
			-- the cuff end nearest the palm, on the cuff's long axis
			local axis = c.LookVector * (cuff.Size.Z / 2)
			local a, b = c.Position + axis, c.Position - axis
			wristPivot = (a - palm.rest.Position).Magnitude < (b - palm.rest.Position).Magnitude and a or b
		end
		-- curl axis = the knuckle line (the rig's fingers already stand ~90 deg off the palm, so finger x palm
		-- normal is degenerate); signed so + closes the fist (tips toward the wrist)
		local index, ring = handJoints.IndexFinger, handJoints.RingFinger
		if wristPivot and index and ring then
			knuckleAxis = (index.rest.Position - ring.rest.Position).Unit
			local d = index.rest.Position - palm.rest.Position
			if knuckleAxis:Cross(d):Dot(wristPivot - palm.rest.Position) < 0 then
				knuckleAxis = -knuckleAxis
			end
		end
	end
end

local function euler(v)
	return v and CFrame.fromEulerAnglesXYZ(rad(v.X), rad(v.Y), rad(v.Z)) or ID
end

-- a part's long-axis end nearest `toward`
local function rootOf(cf, size, toward)
	local axis = size.X >= size.Y and size.X >= size.Z and cf.RightVector * size.X / 2
		or size.Y >= size.Z and cf.UpVector * size.Y / 2
		or cf.LookVector * size.Z / 2
	local a, b = cf.Position + axis, cf.Position - axis
	return (a - toward).Magnitude < (b - toward).Magnitude and a or b
end

local function articulate(wrist, curl, thumb)
	if not wristPivot then
		return
	end
	local palmPos = handJoints.Palm.rest.Position
	local w = CFrame.new(wristPivot) * euler(wrist) * CFrame.new(-wristPivot)
	for name, j in handJoints do
		local cf = j.rest
		if FINGERS[name] and curl and curl ~= 0 and knuckleAxis then
			local root = rootOf(cf, j.motor.Part1.Size, palmPos)
			cf = CFrame.new(root) * CFrame.fromAxisAngle(knuckleAxis, rad(curl)) * CFrame.new(-root) * cf
		elseif name == "Thumb" and thumb then
			local root = rootOf(cf, j.motor.Part1.Size, handJoints.ThumbBase and handJoints.ThumbBase.rest.Position or palmPos)
			cf = CFrame.new(root) * euler(thumb) * CFrame.new(-root) * cf
		end
		j.base = w * cf * j.motor.C1
		j.motor.C0 = j.base
	end
end

-- The straight arm with the block hand: shown = in use this frame, point = the block's centre (world), load = 0 (holding
-- the gun: the arm comes up from the bottom left) .. 1 (loading: it reaches in from the side).
local current -- the weapon out (declared here so simpleArm sees it)
local GloveKit = require(script.Parent.GloveKit)
local clipCache = setmetatable({}, { __mode = "k" }) -- gun model -> { list, set }
local restFrames = 0
function leftGuis.sync()
	for _, p in leftParts do
		for _, gui in p:GetChildren() do
			if gui:IsA("SurfaceGui") then
				local own = leftGuis.own[gui]
				if own == nil then
					own = gui.Enabled -- (first seen before either hide ever ran: its real state)
					leftGuis.own[gui] = own
				end
				gui.Enabled = own and not leftGuis.r6 and not leftGuis.away
			end
		end
	end
end
-- A loading arm comes in from a shoulder out to the left. When the hand dips for a magazine it goes further back than that
-- shoulder, so the arm turned round and its cut end stood in view at the far left, like a stick (user 2026-12-16; worst at
-- a run). Camera space: the shoulder slides down and back, only as far as it takes to keep that end off the screen.
local ARM_LEN = 3.5 -- studs, fist to the sleeve's far end
function Viewmodel.hideEnd(cam, hand, shoulder)
	local view = workspace.CurrentCamera
	local tall = math.tan(rad(view.FieldOfView / 2))
	local wide = tall * view.ViewportSize.X / math.max(view.ViewportSize.Y, 1)
	local safe = hand + Vector3.new(-0.55, -1, 0.75) * 2
	local function seen(k)
		local far = hand + (shoulder:Lerp(safe, k) - hand).Unit * ARM_LEN
		local z = -far.Z + 0.35 -- (a margin for the sleeve's own width and the bob)
		return z > 0 and -far.Y < z * tall + 0.3 and -far.X < z * wide + 0.3
	end
	local k = 0
	while k < 1 and seen(k) do
		k += 0.1
	end
	local gait = Viewmodel.gait
	gait.duck = math.max(k, (gait.duck or 0) - 0.06) -- at once out of sight, eased back
	return shoulder:Lerp(safe, math.min(gait.duck, 1))
end

local function simpleArm(shown, point, load, cam, reach, holdAt, roll)
	local m = arms.LeftArm
	shown = shown and m ~= nil and leftFist ~= nil
	if shown ~= fistShown then
		fistShown = shown
		if leftFist then
			leftFist.Transparency = shown and 0 or 1
			leftR6.Transparency = shown and 0 or 1 -- (the R6 arm; the old sleeve extension stays hidden)
			for _, c in leftR6Watch do
				c.Transparency = shown and c:GetAttribute("R6Watch") or 1
				local gui = c:FindFirstChildWhichIsA("SurfaceGui")
				if gui then
					gui.Enabled = shown
				end
			end
		end
		hideLeft(shown)
		-- the watch dial is a SurfaceGui (LocalTransparencyModifier doesn't hide it): off while the R6 arm shows
		leftGuis.r6 = shown
		leftGuis.sync()
	end
	if not shown then
		restFrames = 0
		return
	end
	local hold = player:GetAttribute("DevShoulderHold") or holdAt or ARM_HOLD
	local from = hold:Lerp(player:GetAttribute("DevShoulder") or reach or ARM_SHOULDER, load)
	if load > 0.5 then
		from = Viewmodel.hideEnd(cam, cam:PointToObjectSpace(point), from)
	else
		Viewmodel.gait.duck = 0
	end
	local dir = (point - cam:PointToWorldSpace(from)).Unit
	-- forearm +Z runs to the hand; the watch side (+Y) stays up
	local x = cam.UpVector:Cross(dir).Unit
	if roll then
		x = CFrame.fromAxisAngle(dir, roll) * x -- (a melee swing: the arm turns with the haft)
	end
	m.C0 = m.Part0.CFrame:Inverse() * CFrame.fromMatrix(point - dir * FIST_AT.Z, x, dir:Cross(x), dir) * m.C1
	-- at rest on the gun, the glove pieces inside it are cut off (measured once per gun after it settles)
	local w = weapons[current]
	local model = w and w.model
	if load < 0.02 and model and model.Parent then
		restFrames += 1
		local list = GloveKit.pieces(leftFist)
		local cache = clipCache[model]
		if list and (not cache or cache.list ~= list) and restFrames > 4 then
			local parts = {}
			for _, q in model:GetDescendants() do
				if q:IsA("BasePart") and q.Transparency < 0.9 then
					table.insert(parts, q)
				end
			end
			local set = {}
			-- only the pieces on the FAR side of the fist from the camera (the ones that would poke out through the gun):
			-- the knuckle plates, pads and finger tops facing the camera always stay (user 2026-12-02 "bad cuts")
			local eye = cam.Position
			local mid = (leftFist.Position - eye).Magnitude
			for _, piece in list do
				if (piece.Position - eye).Magnitude <= mid then
					continue
				end
				for _, q in parts do
					local l = q.CFrame:PointToObjectSpace(piece.Position)
					local h = q.Size / 2
					if math.abs(l.X) < h.X and math.abs(l.Y) < h.Y and math.abs(l.Z) < h.Z then
						set[piece] = true
						break
					end
				end
			end
			cache = { list = list, set = set }
			clipCache[model] = cache
		end
		GloveKit.clip(cache and cache.set)
	else
		restFrames = 0
		GloveKit.clip(nil)
	end
end

-- Kit parts keep their palette slot as attr Slot; weapon levels recolour the Furniture (or a modelled wood body).
local function camoParts(model)
	local list = {}
	for _, p in model:GetDescendants() do
		local slot = p:IsA("BasePart") and p:GetAttribute("Slot")
		if slot == "Furniture" or slot == "WalnutDark" then
			list[p] = p.Color
		end
	end
	return list
end

local names = {}
for name, c in Weapons do
	if type(c) == "table" and (c.Mag or c.Melee or c.KnifeSlot) then
		table.insert(names, name)
	end
end
-- side-saddle shells (Shell<Part><i>): shrink each shell around its body centre, before the rig joins it
local function shrinkSaddle(model)
	for _, body in model:GetDescendants() do
		local i = body:IsA("BasePart") and body.Name:match("^ShellBody(%d)$")
		if i then
			local centre = body.Position
			for _, part in { "Body", "Brass", "Rim", "Crimp" } do
				local p = model:FindFirstChild("Shell" .. part .. i, true)
				if p then
					p.Size *= SADDLE_SCALE
					p.CFrame = CFrame.new(centre + (p.Position - centre) * SADDLE_SCALE) * p.CFrame.Rotation
				end
			end
		end
	end
	return model
end

for _, name in names do
	local model = ViewLight.lift(Models.weapon(name))
	if name == "Shotgun" then
		shrinkSaddle(model)
	end
	local gun = Rig.weapon(model, arms, HOLD[name])
	gun.name = name
	gun.feel = FEEL[name] or FEEL.Pistol
	if gun.feel.noTip and gun.sightTip then
		gun.sightTip:Destroy()
		gun.sightTip = nil
	end
	local l = LEFT[name]
	gun.left = l and leftHold(gun, l.elbow, l.offset, l.roll, l.yaw, l.tilt) or nil
	if gun.left then
		-- reload targets for the left hand, from its handguard hold (grip space)
		local grip = gun.model:FindFirstChild("Grip", true)
		local mark = gun.model:FindFirstChild("LeftGrip", true)
		local function rel(part, drop)
			return part and grip.WorldCFrame:PointToObjectSpace(part.Position) - grip.WorldCFrame:PointToObjectSpace(mark.WorldPosition) + drop or Vector3.zero
		end
		local magPart = gun.model:FindFirstChild("Mag", true)
		local bolt = gun.model:FindFirstChild("Bolt", true)
		gun.toMag = rel(magPart, l.magDrop or Vector3.new(0, -0.06, 0))
		gun.toBolt = rel(bolt, Vector3.new(-0.02, -0.02, 0))
	end
	-- the Ripsaw's chain: each link (Cutter / CutterTop / Tie, numbered round the bar) steps on to the next link's spot
	-- while the trigger is held (user 2026-11-29: "the ridges moving around when holding it down")
	local chainSets = {}
	for _, p in gun.model:GetDescendants() do
		local kind, n = p.Name:match("^(Cutter)(%d+)$")
		if not kind then
			kind, n = p.Name:match("^(CutterTop)(%d+)$")
		end
		if not kind then
			kind, n = p.Name:match("^(Tie)(%d+)$")
		end
		local m = kind and p:IsA("BasePart") and p:FindFirstChildOfClass("Motor6D")
		if m then
			chainSets[kind] = chainSets[kind] or {}
			table.insert(chainSets[kind], { n = tonumber(n), motor = m, c0 = m.C0 })
		end
	end
	for _, set in chainSets do
		table.sort(set, function(a, b)
			return a.n < b.n
		end)
		gun.chain = gun.chain or {}
		table.insert(gun.chain, set)
	end
	local simple = SIMPLE[name]
	local gripMark, leftMark = gun.model:FindFirstChild("Grip", true), gun.model:FindFirstChild("LeftGrip", true)
	-- grip space = the ARM's grip frame: a melee's Grip attachment carries its HOLD turn (weapon grip = arm grip * hold),
	-- so without taking the hold back out the Firebreak's left fist sat 0.6 off round the haft, off its LeftGrip
	local armGrip = gripMark and gripMark.WorldCFrame * (HOLD[name] or ID):Inverse()
	local function inGrip(pos)
		return armGrip:PointToObjectSpace(pos)
	end
	-- the inspect's ring spin (Karambit): the ring point and the spin frame in grip space (MeleeMoves.inspectSpin)
	local ringMark = gun.model:FindFirstChild("Ring", true)
	if ringMark and ringMark:IsA("Attachment") and armGrip and HOLD[name] then
		local h = HOLD[name]:VectorToWorldSpace(Vector3.xAxis) -- the ring's hole axis
		gun.ring = { at = inGrip(ringMark.WorldPosition), axis = h.Unit }
	end
	if simple and simple.guard then
		gun.simple = simple -- a camera-space guard fist: no LeftGrip on the weapon
	elseif simple and simple.away and not leftMark then
		gun.simple = simple -- one hand on a weapon without a LeftGrip (the plain knife): the left arm hidden every frame
	elseif simple and gripMark and leftMark then
		gun.rest = inGrip(leftMark.WorldPosition) + simple.fist
		gun.simple = simple
		gun.leftLocal = gripMark.WorldCFrame:PointToObjectSpace(leftMark.WorldPosition) -- LeftGrip in the weapon's own grip frame (DevHold)
		if Weapons[name].Melee and HIP[name] then
			-- two-handed melee: the left arm's shoulder rides with the right hand (grip space, from the rest hold), so the
			-- two-hand hold stays rigid through a swing instead of the left sleeve crossing the right (2026-11-28)
			gun.carryShoulder = HIP[name]:PointToObjectSpace(simple.hold or ARM_HOLD)
		end
		if simple.mag and gun.Mag then
			gun.swapArg = { rest = gun.rest, mag = simple.mag, out = simple.out or DOWN, bolt0 = gun.rest, boltVia = simple.boltVia or Vector3.new(-0.16, -0.02, 0.02), boltPull = BOLT_PULL, slap = simple.slap ~= nil }
			if simple.slap then
				gun.swapArg.bolt0 = simple.slap
			elseif gun.Bolt then
				gun.swapArg.bolt0 = inGrip(gun.Bolt.Part1.Position) + simple.bolt
			end
		end
		if simple.belt then
			gun.shellArg = { toPort = simple.port - simple.belt }
		end
	end
	if gun.Mag and gripMark then
		-- grip-space moves of the mag, as a joint offset
		gun.gripInHandle = gun.Mag.Part0.CFrame:ToObjectSpace(gripMark.WorldCFrame).Rotation
		if GRIP_MAG[name] ~= nil then
			local mag = gun.Mag.Part1
			local low, up = math.huge, GRIP_MAG[name] or gripMark.WorldCFrame:VectorToObjectSpace(mag.CFrame.UpVector)
			if up.Y < 0 then
				up = -up
			end
			for _, p in { mag, table.unpack(mag:GetDescendants()) } do
				if p:IsA("BasePart") then
					low = math.min(low, inGrip(p.Position).Y - p.Size.Y / 2)
				end
			end
			local bottom = inGrip(mag.Position) + up * ((low - inGrip(mag.Position).Y) / math.max(up.Y, 0.5))
			gun.pistolArg = { out = -up, seat = bottom - up * 0.05 }
		end
	end
	gun.camo = camoParts(gun.model)
	if gun.Bolt and Weapons[name].BoltAction then
		-- bolt-action: the handle turns about the bore line (through Muzzle, along gun Z) at the bolt's depth
		local frame, g = gun.Bolt.Part0.CFrame, gun.model:FindFirstChild("Grip", true).WorldCFrame
		local muzzle = gun.model:FindFirstChild("Muzzle", true)
		local boltPos = gun.Bolt.Part1.Position
		local bore = muzzle and muzzle.WorldPosition or boltPos
		local along = g.ZVector
		gun.boltAction = true
		-- the right hand takes it each cycle (the kit's Knob ball is welded into the Bolt part; its ring marks the centre)
		gun.knob = gun.model:FindFirstChild("Knob", true) or gun.model:FindFirstChild("KnobRingA", true)
		gun.boltPivot = frame:PointToObjectSpace(bore + along * (boltPos - bore):Dot(along))
		gun.boltAxis = frame:VectorToObjectSpace(along)
	end
	if gun.Cylinder then
		-- revolver: the cylinder swings out about the crane (gun Z axis), the speed loader hides until the reload
		local frame, g = gun.Cylinder.Part0.CFrame, gun.model:FindFirstChild("Grip", true).WorldCFrame
		local crane = gun.model:FindFirstChild("Crane", true)
		gun.CylinderBase = gun.Cylinder.C0
		gun.craneAt = frame:PointToObjectSpace(crane and crane.WorldPosition or gun.Cylinder.Part1.Position)
		gun.craneAxis = frame:VectorToObjectSpace(g.LookVector)
		gun.boreBack = frame:VectorToObjectSpace(g.ZVector)
		gun.boreUp = frame:VectorToObjectSpace(g.YVector)
		gun.boreRight = frame:VectorToObjectSpace(g.XVector)
		gun.loaderParts, gun.loaderRounds = {}, {}
		gun.cylRounds = {} -- the six chambered rounds: gone from the dump until the loader seats new ones
		for _, p in gun.Cylinder.Part1:GetDescendants() do
			if p:IsA("BasePart") and (p.Name:match("^BulletTip%d") or p.Name:match("^CaseRim%d") or p.Name:match("^Primer%d")) then
				table.insert(gun.cylRounds, p)
			end
		end
		gun.cylOut = CFrame.new(gun.boreRight * CYLINDER_OUT)
		-- the kit's loader holds its rounds 30 deg off the chambers (review N2: they went into the face between them, then snapped):
		-- turned about the bore through its own centre
		local loaderAt = gun.Loader and (gun.Loader.C0 * gun.Loader.C1:Inverse()).Position
		gun.loaderTurn = loaderAt and CFrame.new(loaderAt) * CFrame.fromAxisAngle(gun.craneAxis, math.rad(LOADER_TURN)) * CFrame.new(-loaderAt) or CFrame.new()
		if gun.Loader then
			gun.LoaderBase = gun.Loader.C0
			for _, p in { gun.Loader.Part1, table.unpack(gun.Loader.Part1:GetDescendants()) } do
				if p:IsA("BasePart") then
					-- its rounds stay in the cylinder when the empty loader leaves with the hand (Warden review A2)
					table.insert((p.Name:match("^RoundCase") or p.Name:match("^RoundTip")) and gun.loaderRounds or gun.loaderParts, p)
					p.LocalTransparencyModifier = 1
				end
			end
		end
		gun.revolverArg = { seat = gun.Loader and g:PointToObjectSpace(gun.Loader.Part1.Position) + LOADER_HAND + Vector3.new(CYLINDER_OUT, 0, 0) or nil }
	end
	if gun.Rings then
		-- wonder emitter rings: spin about the bore, kicked faster by each shot
		local frame, g = gun.Rings.Part0.CFrame, gun.model:FindFirstChild("Grip", true).WorldCFrame
		gun.RingsBase = gun.Rings.C0
		gun.ringAt = frame:PointToObjectSpace(gun.Rings.Part1.Position)
		gun.ringAxis = frame:VectorToObjectSpace(g.LookVector)
		gun.ringAngle = 0
	end
	if gun.Barrels then
		-- break-action: the barrels swing about the hinge pin (gun X), the shells slide along the bore in barrel space
		local g = gun.model:FindFirstChild("Grip", true).WorldCFrame
		local hinge = gun.model:FindFirstChild("Hinge", true).WorldPosition
		local frame = gun.Barrels.Part0.CFrame
		gun.hingeAt, gun.hingeAxis = frame:PointToObjectSpace(hinge), frame:VectorToObjectSpace(g.RightVector)
		gun.BarrelsBase = gun.Barrels.C0
		gun.breakAngle = BREAK_ANGLES[name] or BREAK_DEFAULT
		gun.shells = {}
		for _, n in { "Shell1", "Shell2" } do
			local m = gun[n]
			if m then
				local parts = {}
				for _, p in { m.Part1, table.unpack(m.Part1:GetDescendants()) } do
					if p:IsA("BasePart") then
						table.insert(parts, p)
					end
				end
				table.insert(gun.shells, { motor = m, base = m.C0, parts = parts, shown = true })
			end
		end
		gun.gripMark = gun.model:FindFirstChild("Grip", true)
		-- hammers (Hammer*Right / Hammer*Left parts) turn about their hub; the top lever (Lever*) about its pivot
		local h = gun.handle.CFrame
		local function turning(match, pivot, axis)
			local list = {}
			for _, p in gun.model:GetDescendants() do
				local m = p:IsA("BasePart") and match(p.Name) and p:FindFirstChildOfClass("Motor6D")
				if m and m.Part0 == gun.handle then
					table.insert(list, { motor = m, base = m.C0 })
				end
			end
			return #list > 0 and { parts = list, pivot = h:PointToObjectSpace(pivot.Position), axis = h:VectorToObjectSpace(axis), angle = 0, cocked = true } or nil
		end
		gun.hammers = {}
		for i, side in { "Right", "Left" } do -- Shell1 / the right barrel fires first
			local hub = gun.model:FindFirstChild("HammerHub" .. side, true)
			gun.hammers[i] = hub and turning(function(n)
				return n:match("^Hammer") ~= nil and n:find(side, 1, true) ~= nil
			end, hub, g.RightVector)
		end
		local leverPivot = gun.model:FindFirstChild("LeverPivot", true)
		gun.lever = leverPivot and turning(function(n)
			return n:match("^Lever") ~= nil
		end, leverPivot, g.UpVector)
		-- the pose works in grip space: where the fore-end hold goes at a given break, and where the shells go in
		local hingeG = g:PointToObjectSpace(hinge)
		local hand = g:PointToObjectSpace(gun.model:FindFirstChild("LeftGrip", true).WorldPosition)
		local function broken(open, point)
			return (CFrame.new(hingeG) * CFrame.Angles(-gun.breakAngle * open, 0, 0) * CFrame.new(-hingeG)):PointToWorldSpace(point)
		end
		local seat = {}
		for i, sh in gun.shells do
			seat[i] = broken(1, g:PointToObjectSpace(sh.motor.Part1.Position))
		end
		-- the held palm (grip space): what carries the shells
		local pivot = hand
		if gun.left and restHand then
			pivot = gun.left * restPalm
		end
		gun.breakArg = {
			hand = hand,
			seat = seat,
			single = #seat == 1,
			pivot = pivot,
			rest = gun.rest, -- the resting block fist (the single-round pose moves the fist as offsets from it)
			hinge = hingeG, -- (grip space) the single-round pose carries the pressing fist round it as the barrel shuts
			drop = Vector3.new(0, -(l and l.openDrop or 0), 0),
			-- the open bore's backward direction (grip space): fresh shells slide in along it
			boreBack = (CFrame.Angles(-gun.breakAngle, 0, 0) * Vector3.zAxis),
			foreAt = function(open)
				return broken(open, hand)
			end,
			keys = table.clone(Poses.BREAK),
		}
	end
	-- belt-fed: rounds Round<i>Case/Bullet + Link<i>, 1 = box end .. N = feed tray (their joints, rest C0s)
	if gun.model:FindFirstChild("Round1Case", true) then
		gun.belt = {}
		local i = 1
		while gun.model:FindFirstChild("Round" .. i .. "Case", true) do
			local links = {}
			for _, part in { "Round" .. i .. "Case", "Round" .. i .. "Bullet", "Link" .. i } do
				local p = gun.model:FindFirstChild(part, true)
				local joint = p and p:FindFirstChildOfClass("Motor6D")
				if joint then
					table.insert(links, { part = p, joint = joint, base = joint.C0 })
				end
			end
			gun.belt[i] = links
			i += 1
		end
	end
	for _, part in { "Bolt", "Pump" } do
		if gun[part] then
			gun[part .. "Base"] = gun[part].C0
		end
	end
	if gun.Slide then
		gun.slideBase = gun.Slide.C0
	end
	if gun.Mag then
		gun.magBase = gun.Mag.C0
		gun.magParts = {}
		for _, p in { gun.Mag.Part1, table.unpack(gun.Mag.Part1:GetDescendants()) } do
			if p:IsA("BasePart") then
				gun.magParts[p] = p.Transparency
			end
		end
	end
	-- a crossbow's loaded bolt: its parts hide while the chamber is empty (the hand brings a new one mid-reload); with an
	-- Arrow motor (Rig) the reload hand carries it from the quiver to the rail
	if gun.Arrow and gripMark then
		gun.ArrowBase = gun.Arrow.C0
		gun.arrowGrip = gun.Arrow.Part0.CFrame:ToObjectSpace(gripMark.WorldCFrame).Rotation
	end
	local arrow = name == "Quarrel" and gun.model:FindFirstChild("Arrow", true)
	if arrow then
		gun.arrowParts = {}
		for _, p in { arrow, table.unpack(arrow:GetDescendants()) } do
			if p:IsA("BasePart") then
				table.insert(gun.arrowParts, p)
			end
		end
		-- the spare the reload hand draws off the quiver (Poses.RELOAD.Quarrel SPARE: shaft 3 + its vanes)
		gun.spareParts = {}
		for _, p in gun.model:GetDescendants() do
			if p:IsA("BasePart") and (p.Name == "SpareShaft3" or p.Name:match("^SpareVane%a*3%d$")) then
				table.insert(gun.spareParts, p)
			end
		end
	end
	if gun.muzzle then
		if Muzzle.STYLE[name] then
			Muzzle.setup(gun)
		else
			addFlash(gun)
		end
		GunFX.setup(gun)
	end
	if gun.sight and gun.feel.peep then
		local hole = gun.model:FindFirstChild("RearSightAperture", true)
		gun.sight.rear = hole and gun.model:FindFirstChild("Grip", true).WorldCFrame:PointToObjectSpace(hole.Position) or gun.sight.rear
	end
	if gun.sight then
		-- grip offset that puts the sight line on the camera axis, rear sight SIGHT_DISTANCE ahead
		local line = CFrame.lookAt(gun.sight.rear, gun.sight.front)
		gun.line = line
		gun.ads = CFrame.new(0, 0, -gun.feel.sight) * line:Inverse()
		-- long guns: the stock (everything behind the rear sight) is drawn at the hip (more of it with a wider
		-- FOV), but a piece right in front of the eye (STOCK_EYE), or all of it while aimed, is hidden each frame.
		-- A drum/peep rear sight fades while aimed so you look through it at the front post.
		local grip = gun.model:FindFirstChild("Grip", true)
		local origin = grip and grip.WorldCFrame or gun.handle.CFrame
		-- full-ADS guns keep their stock in view while aimed, except a piece the camera's near plane (0.1 studs) cuts:
		-- the Brigand's cheek pad + riser sit 0.04 under the eye and drew as a loose black slab over a floating skinned
		-- sheet (user 2026-12-14 "this part at the back is glitched"). The plane's half size 0.13 x 0.07 fits FOV <= 70.
		-- (locals in here: the main chunk is at Luau's 200-register limit)
		local eye = origin * line * CFrame.new(0, 0, gun.feel.sight) -- the aimed camera (gun.ads inverted), world space
		local function nearClipped(p: BasePart): boolean
			local half = p.Size / 2 + Vector3.one * 0.012
			for i = -5, 5 do
				for j = -3, 3 do
					local q = p.CFrame:PointToObjectSpace(eye * Vector3.new(i / 5 * 0.13, j / 3 * 0.07, -0.1))
					if math.abs(q.X) <= half.X and math.abs(q.Y) <= half.Y and math.abs(q.Z) <= half.Z then
						return true
					end
				end
			end
			return false
		end
		gun.peep = {}
		gun.stock = LEFT[name] and {} or nil
		for _, p in gun.model:GetDescendants() do
			if p:IsA("BasePart") then
				local at = origin:PointToObjectSpace(p.Position)
				if p.Name:find("Aperture") then
					p.Transparency = 1 -- the hole you look through
				elseif p.Name:match("^RearSightDrum") and not gun.feel.peep or not gun.feel.fullAds and (p.Name:match("^RearEar") or p.Name:match("^RearDrum")) then -- full aim view: only the drum goes, its ears stay as the notch
					table.insert(gun.peep, p)
				-- Stock* / pistol-grip wood by name too: the shotgun's StockGripNeck + GripBody sit just behind the
				-- rear sight, right under the eye in ADS
				-- a double barrel's fences stay: they close the chambers off, without them you aim down two open tubes
				elseif gun.stock and not p.Name:match("^Fence") and (at.Z > gun.sight.rear.Z + 0.04 or p.Name:match("^Stock")
					or p.Name:match("^GripBody") or p.Name:match("^Checker") or p.Name == "GuardPost") then
					table.insert(gun.stock, { part = p, at = at, near = gun.feel.fullAds and nearClipped(p) })
				end
			end
		end
	end
	-- Nova: the specimen in the jar beats, and swells with every shot
	gun.jar = {}
	for _, p in gun.model:GetDescendants() do
		if p:IsA("BasePart") and (p.Name == "JarCore" or p.Name:match("^JarBud")) then
			gun.jar[p] = p.Size
		end
	end
	gun.strap = Strap.new(gun.model)
	gun.model.Parent = nil
	weapons[name] = gun
end

-- weapon skins (Config/Skins, Shared/Modules/Skin): player attr Skin_<gun> = the skin on that gun. Studio preview: the
-- player attr SkinPreview, or the Workspace attr SkinPreview set in Edit (so a plain Play shows it) = one skin on every gun
local Skin = require(ReplicatedStorage.Shared.Modules.Skin)
local function preview()
	return player:GetAttribute("SkinPreview") or (RunService:IsStudio() and workspace:GetAttribute("SkinPreview")) or nil
end
-- (a snapshot: the knife slot later swaps weapons.Knife for the picked knife, which would get two skins)
local skinTargets = table.clone(weapons)
local function skinAll()
	for name, gun in skinTargets do
		Skin.apply(gun.model, player:GetAttribute("Skin_" .. name) or preview(), name)
	end
end
player.AttributeChanged:Connect(function(attr)
	if attr == "SkinPreview" or attr:sub(1, 5) == "Skin_" then
		skinAll()
	end
end)
workspace:GetAttributeChangedSignal("SkinPreview"):Connect(skinAll)
skinAll()

-- Vault Cell element dressing (FX/ElementLook): player attrs Cell_<gun> (tier) + Element_<gun>. Pieces welded to the
-- mag join the mag's hide list (reloads), stale ones leave it.
do
local ElementLook = require(script.Parent.Parent.FX.ElementLook)
local function dress(name: string)
	local gun = skinTargets[name]
	if not gun or not gun.model then
		return
	end
	ElementLook.apply(gun.model, name, player:GetAttribute("Cell_" .. name), player:GetAttribute("Element_" .. name))
	if gun.magParts and gun.Mag then
		for p in gun.magParts do
			if not p:IsDescendantOf(gun.model) then
				gun.magParts[p] = nil
			end
		end
		local folder = gun.model:FindFirstChild("ElementLook")
		for _, p in folder and folder:GetChildren() or {} do
			local w = p:FindFirstChildOfClass("Weld")
			if w and w.Part0 == gun.Mag.Part1 then
				gun.magParts[p] = p.Transparency
			end
		end
	end
end
for name in skinTargets do
	dress(name)
end
player.AttributeChanged:Connect(function(attr)
	local name = attr:match("^Cell_(.+)$") or attr:match("^Element_(.+)$")
	if name then
		dress(name)
	end
end)
end

-- gunsmith parts (UI/Gunsmith, Shared/Modules/AttachModels): player attrs Att_<gun>_<slot>. An optic takes over the sight
-- line (gun.sight / line / ads) and hides the irons + the red front tip; a muzzle device moves the Muzzle attachment and
-- the flash forward; a suppressor shrinks the flash; mag pieces hide with the mag in reloads.
do
	local AttachModels = require(ReplicatedStorage.Shared.Modules.AttachModels)
	local GunsmithMod = require(ReplicatedStorage.Shared.Modules.Gunsmith)
	local Attachments = require(ReplicatedStorage.Shared.Config.Attachments)
	local function fitParts(name)
		local gun = skinTargets[name]
		if not gun or not gun.model or not Attachments.Guns[name] then
			return
		end
		if not gun.attBase then
			local flashC0 = {}
			for _, p in gun.flash or {} do
				local m = p:FindFirstChildOfClass("Motor6D")
				if m then
					flashC0[m] = m.C0
				end
			end
			gun.attBase = { sight = gun.sight, line = gun.line, ads = gun.ads, flashC0 = flashC0, starBase = gun.starBase }
		end
		local base = gun.attBase
		local ids = GunsmithMod.fitted(player, name)
		local info = AttachModels.apply(gun.model, name, ids)
		local kick = 1
		for _, id in ids do
			local item = Attachments.Items[id]
			kick *= item and item.Stats.Kick or 1
		end
		gun.attKick = kick
		if arms.scoped and gun.model:IsDescendantOf(arms.model) then
			-- (rebuilt while scoped in: the new pieces stay out of the lens view like the rest of the model; only the held
			-- gun's, since the un-scope reset walks arms.model and a stowed gun's pieces would stay hidden for good)
			local folder = gun.model:FindFirstChild("Attachments")
			for _, p in folder and folder:GetDescendants() or {} do
				if p:IsA("BasePart") then
					p.LocalTransparencyModifier = 1
				elseif p:IsA("SurfaceGui") then
					p.Enabled = false
				end
			end
		end
		if info.sight then
			gun.sight = info.sight
			gun.line = CFrame.lookAt(info.sight.rear, info.sight.front)
			gun.ads = CFrame.new(0, 0, -(info.eye or gun.feel.sight)) * gun.line:Inverse()
		else
			gun.sight, gun.line, gun.ads = base.sight, base.line, base.ads
		end
		gun.optic = info.sight ~= nil
		if gun.sightTip and gun.optic then
			gun.sightTip.Transparency = 1
		end
		-- the flash rides the device's front
		local mz = gun.muzzle
		local shift = mz and CFrame.new(mz.CFrame.LookVector * info.push) or CFrame.identity
		for m, c0 in base.flashC0 do
			m.C0 = shift * c0
		end
		if base.starBase then
			gun.starBase = shift * base.starBase
		end
		local muzzleItem = ids.Muzzle and Attachments.Items[ids.Muzzle]
		gun.attFlash = muzzleItem and muzzleItem.Flash or 1
		-- mag pieces join the mag's hide list
		if gun.magParts then
			for p in gun.magParts do
				if not p.Parent then
					gun.magParts[p] = nil
				end
			end
			local folder = gun.model:FindFirstChild("Attachments")
			for _, p in folder and folder:GetChildren() or {} do
				local w = p:FindFirstChildOfClass("Weld")
				if w and gun.Mag and w.Part0 == gun.Mag.Part1 then
					gun.magParts[p] = p.Transparency
				end
			end
		end
	end
	player.AttributeChanged:Connect(function(attr)
		local name = attr:match("^Att_(.+)_%a+$")
		if name and skinTargets[name] then
			fitParts(name)
		end
	end)
	for name in Attachments.Guns do
		fitParts(name)
	end
end


-- the shell the block hand loads into the pump shotgun
local loadShell, loadShellMotor
do
	local function piece(name, color, size, offset)
		local part = Instance.new("Part")
		part.Name, part.Shape, part.Size = name, Enum.PartType.Cylinder, size
		part.Color, part.Material = color, Enum.Material.SmoothPlastic
		part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow, part.Massless = false, false, false, false, true
		part.Transparency = 1
		local m = Instance.new("Motor6D")
		m.Part0, m.Part1, m.C0 = loadShell or arms.hand, part, offset
		m.Parent = part
		part.Parent = arms.model
		return part, m
	end
	loadShell, loadShellMotor = piece("LoadShell", Color3.fromRGB(150, 38, 32), Vector3.new(0.17, 0.066, 0.066), ID)
	piece("LoadShellBrass", Color3.fromRGB(196, 160, 84), Vector3.new(0.05, 0.072, 0.072), CFrame.new(-0.09, 0, 0))
end
local handToGrip = arms.hand.CFrame:ToObjectSpace(arms.grip and arms.grip.WorldCFrame or arms.hand.CFrame)
local shellShown = false
local function showShell(at)
	local shown = at ~= nil
	if shown ~= shellShown then
		shellShown = shown
		for _, part in { loadShell, arms.model.LoadShellBrass } do
			part.Transparency = shown and 0 or 1
		end
	end
	if at then
		-- the cylinder's long axis (X) runs to the muzzle, brass to the rear
		loadShellMotor.C0 = handToGrip * CFrame.new(at) * CFrame.Angles(0, rad(90), 0)
	end
end

function hideLeft(hand)
	local hide = LEFT_HIDE[current]
	for _, p in leftParts do
		p.LocalTransparencyModifier = (hand or hide and hide[p.Name]) and 1 or 0 -- (hand: the R6 arm shows instead)
	end
end
local action
local quickBack
local endQuick -- (below Viewmodel.slash)
local shotAt = -1
local powerAt = -9 -- Nova: the fresh cell's PowerUp swells the core
local slideLock = false
local magHiddenNow = false
local flashOn = false
local boltPullAt = -1
local loading = Spring.new(0, 9, 1)

-- the knife slot holds whichever knife StartKnife names (Knife / Karambit / Hawk); `current` stays "Knife"
local knives = { Knife = weapons.Knife }
for name, c in Weapons do
	if type(c) == "table" and c.KnifeSlot and weapons[name] then
		knives[name] = weapons[name]
	end
end
local function pickKnife()
	local k = knives[KnifeSlot.key(player)] or knives.Knife
	if weapons.Knife == k then
		return
	end
	local out = current == "Knife" and weapons.Knife.model.Parent ~= nil
	if out then
		weapons.Knife.model.Parent = nil
	end
	weapons.Knife = k
	if out then
		k.model.Parent = arms.model
		setFist(wantsFist("Knife"))
		meleeSleeves(isMeleeView("Knife"))
		r6Arms(R6_FORE[KnifeSlot.key(player)] ~= nil, KnifeSlot.key(player))
		handScale(HAND_SCALE[KnifeSlot.key(player)] or 1)
		handGrip(KnifeSlot.key(player))
	end
end
player:GetAttributeChangedSignal("StartKnife"):Connect(pickKnife)
task.defer(pickKnife)

local function paintLevel(gun)
	local level = Weapons.Levels[player:GetAttribute("Level_" .. gun.name) or 1]
	for p, base in gun.camo do
		p.Color = level and level.Camo or base
	end
end
for _, gun in weapons do
	if next(gun.camo) then
		paintLevel(gun)
		player:GetAttributeChangedSignal("Level_" .. gun.name):Connect(function()
			paintLevel(gun)
		end)
	end
end

-- Studio tuning: player attrs DevHip (CFrame), DevElbow / DevLeft (Vector3), DevRoll / DevYaw / DevTilt (deg), DevWrist / DevThumb
-- (Vector3 deg) and DevCurl (deg) override the held gun live; DevPoseU (0-1) freezes the current action there (captures,
-- clip sweeps); a break-action's DevLoadThumb (Vector3 deg) / DevLoadCurl (deg)
-- set its thumb + finger turn while it loads; DevBreakTilt (CFrame) and DevBreak_<key> (a Poses.BREAK key) retune the reload.
-- Bolt-actions: DevBoltC (0-1) freezes the cycle, DevBoltPose (CFrame) / DevBoltGrab / DevBoltShoulder (Vector3) / DevBoltOn retune it.
dev = {}
if RunService:IsStudio() then
	local function refresh()
		local gun = current and weapons[current]
		dev.hip = player:GetAttribute("DevHip")
		dev.poseU = player:GetAttribute("DevPoseU")
		dev.boltPose = player:GetAttribute("DevBoltPose") -- CFrame: the gun's pose while the bolt is worked
		dev.boltGrab = player:GetAttribute("DevBoltGrab") -- Vector3: the fist off the knob (gun right, up, back)
		dev.boltC = player:GetAttribute("DevBoltC") -- 0-1: freezes the bolt cycle there
		dev.boltOn = player:GetAttribute("DevBoltOn")
		dev.boltShoulder = player:GetAttribute("DevBoltShoulder") -- Vector3 (camera space)
		dev.boltBack = player:GetAttribute("DevBoltBack") -- Vector3: the glove's back (gun right, up, back)
		dev.boltDrop = player:GetAttribute("DevBoltDrop") -- number: how far below its way the fist comes in and goes out
		dev.boltArc = player:GetAttribute("DevBoltArc") -- number: how far out round the receiver the fist swings on its way
		-- melee: DevHold (CFrame) = the weapon's turn in the fist, DevRestFist (Vector3) = the left block fist off LeftGrip
		dev.hold = player:GetAttribute("DevHold")
		if gun and gun.leftLocal then
			gun.rest = (dev.hold or HOLD[gun.name] or ID) * gun.leftLocal + (player:GetAttribute("DevRestFist") or gun.simple.fist)
		end
		if gun and gun.breakArg then
			gun.breakArg.tilt = player:GetAttribute("DevBreakTilt")
			for key, value in Poses.BREAK do
				gun.breakArg.keys[key] = player:GetAttribute("DevBreak_" .. key) or value
			end
		end
		local sight = player:GetAttribute("DevSight")
		if gun and gun.line and sight then
			gun.ads = CFrame.new(0, 0, -sight) * gun.line:Inverse()
		end
		local l = gun and LEFT[current]
		if l then
			gun.left = leftHold(gun, player:GetAttribute("DevElbow") or l.elbow, player:GetAttribute("DevLeft") or l.offset,
				player:GetAttribute("DevRoll") or l.roll, player:GetAttribute("DevYaw") or l.yaw, player:GetAttribute("DevTilt") or l.tilt)
			articulate(player:GetAttribute("DevWrist") or l.wrist, player:GetAttribute("DevCurl") or l.curl, player:GetAttribute("DevThumb") or l.thumb)
		end
	end
	for _, a in { "DevHip", "DevElbow", "DevLeft", "DevSight", "DevRoll", "DevYaw", "DevTilt", "DevWrist", "DevCurl", "DevThumb", "DevPoseU", "DevBreakTilt", "DevBoltPose", "DevBoltGrab", "DevBoltC", "DevBoltOn", "DevBoltShoulder", "DevBoltBack", "DevBoltDrop", "DevBoltArc", "DevHold", "DevRestFist" } do
		player:GetAttributeChangedSignal(a):Connect(refresh)
	end
	for key in Poses.BREAK do
		player:GetAttributeChangedSignal("DevBreak_" .. key):Connect(refresh)
	end
end

local function still()
	return ID, ID, 0, false, false
end

local sway = Spring.new(Vector3.zero, 10, 0.75)
local kickPos = Spring.new(Vector3.zero, 20, 0.55)
local kickRot = Spring.new(Vector3.zero, 18, 0.5)
local bob = Spring.new(0, 8, 1)
local fall = Spring.new(0, 12, 0.45)
local strafe = Spring.new(Vector3.zero, 8, 0.8)
local bobT = 0 -- pi per footstep; |sin| = 1 as a boot lands
Viewmodel.gait = { t = 0, load = 0, steps = nil } -- strides taken; how far a reload has the gun up out of the run pose; World/Footsteps (required on first use: it requires Combat/Ability)
local quickW = 0 -- quick-knife: how far below the screen (0 = up)
local abilityCF = CFrame.identity -- camera space, set every frame by Combat/Ability (Viewmodel.setAbility)
local calm = 1 -- melee sway: 1 at rest, 0 under a swing (eased)
local lastCam
local wasGrounded = true

local setMagHidden, setFlash

local function swap(name)
	local old = current and weapons[current]
	if old then
		-- put the holstered gun back whole (mag in, no flash) before it leaves
		setMagHidden(old, false)
		setFlash(old, false)
		old.model.Parent = nil
	end
	current = name
	weapons[name].model.Parent = arms.model
	setFist(wantsFist(name)) -- melee handles sit in the closed fist; the plain knife keeps the posed hand
	meleeSleeves(isMeleeView(name))
	local r6Key = name == "Knife" and KnifeSlot.key(player) or name
	r6Arms(R6_FORE[r6Key] ~= nil, r6Key) -- the R6 block arm (R6_FORE: the plain Knife, the Hawk)
	handScale(HAND_SCALE[name == "Knife" and KnifeSlot.key(player) or name] or 1)
	handGrip(name == "Knife" and KnifeSlot.key(player) or name)
	fistShown = nil -- (leftGone is kept: leaving a one-handed melee, the next frame restores the watch dial)
	hideLeft(false)
	local l = LEFT[name]
	articulate(l and l.wrist, l and l.curl, l and l.thumb)
end

-- a melee swing clicked while the last one still plays starts from where the arm is, blended into the new move over
-- MELEE_BLEND (user 2026-11-30: "when swinging the animations bug a little": the combo snapped to the rest pose)
local MELEE_BLEND = 0.12
local lastGrip = CFrame.identity
local function play(pose, dur, arg, done, cues)
	local from = action and action.pose == MeleeMoves.pose and pose == MeleeMoves.pose and lastGrip or nil
	-- a quick-knife chained onto a quick-knife keeps its drop-out off (the knife stays up between them)
	local quick = action and action.quick and pose == MeleeMoves.pose
	action = { pose = pose, start = os.clock(), dur = dur, arg = arg, done = done, cues = cues, cue = 1, from = from }
	if quick then
		action.quick, action.quickIn = true, false
	end
end

function setMagHidden(gun, hidden)
	if hidden == magHiddenNow or not gun.magParts then
		return
	end
	magHiddenNow = hidden
	for p, t in gun.magParts do
		p.Transparency = hidden and 1 or t
	end
end

function setFlash(gun, on)
	if on == flashOn or not (gun.flash or gun.flashFx) then
		return
	end
	flashOn = on
	for _, p in gun.flash or {} do
		p.Transparency = on and 0.05 or 1
	end
	ViewLight.flash(on and gun.muzzle.WorldCFrame * CFrame.new(0, 0, -0.4) or nil, gun.flashColor)
end

function Viewmodel.setShown(shown)
	arms.model.Parent = shown and workspace.CurrentCamera or nil
end

-- the Karambit's pull-out: MeleeMoves.KarambitDraw rises from below on the right while the knife turns once round the
-- index finger in its ring (the hole's axis, as the inspect's flips; MeleeMoves.drawSpin), the fingers open for it.
-- (It turned flat round the camera's vertical until 2026-12-14: the claw swept left and back through the eye, z +0.03
-- behind the lens; user "the spin is wrong rotation")
local DRAW_TIME = 0.7
function Viewmodel.equip(name)
	quickBack = nil
	loading.target = 0
	swap(name)
	local key = name == "Knife" and KnifeSlot.key(player) or name
	local draw = MeleeMoves[key .. "Draw"]
	if draw and weapons[name].ring and HIP[key] then
		play(MeleeMoves.pose, DRAW_TIME, { keys = draw, side = 1, spin = MeleeMoves.drawSpin })
	else
		play(Poses.equip, weapons[name].left and 0.42 or 0.32)
	end
	GunFX.equip(weapons[name])
end

-- true while the gun can't shoot yet (shotgun pumping)
function Viewmodel.busy()
	return action ~= nil and (action.pose == Poses.pump or action.pose == Poses.pumpLoad)
end

function Viewmodel.pump(dur, afterLoad)
	endQuick()
	-- afterLoad: the shell reload's closing pump waits for the hand coming back from the belt
	play(afterLoad and Poses.pumpLoad or Poses.pump, dur, nil, nil, afterLoad and Poses.cues.pumpLoad or Poses.cues.pump)
end

-- shotgun shell-by-shell reload: tilt in, one shellIn per shell, tilt out
function Viewmodel.shellStart(dur)
	endQuick()
	loading.target, loading.speed = 1, 9
	play(still, dur)
end

function Viewmodel.shellIn(dur)
	loading.target, loading.speed = 1, 9
	play(Poses.shellIn, dur, weapons[current].shellArg or { toPort = Vector3.zero }, nil, Poses.cues.shellIn)
end

function Viewmodel.shellEnd(fast)
	loading.target, loading.speed = 0, fast and 18 or 9 -- fast: a closing pump is next, the hand hurries back to it
end

function Viewmodel.fire(empty)
	endQuick()
	shotAt = os.clock()
	slideLock = empty
	local gun = weapons[current]
	gun.feedAt = shotAt
	-- x1.3 on every gun with the camera's x1.5 (Combat/Gun, user 2026-12-05: more recoil so attachments show), times the
	-- fitted parts' Kick (a grip / compensator visibly steadies the gun too)
	local recoil = 1.3 * (player:GetAttribute("RecoilMult") or 1) * (1 - 0.45 * Aim.amount()) * gun.feel.kick * (gun.attKick or 1)
	local p = gun.feel.punch or PUNCH
	kickPos:impulse(Vector3.new((math.random() - 0.5) * 0.3, p[1], p[2]) * recoil)
	kickRot:impulse(Vector3.new(p[3], (math.random() - 0.5) * 1.4, p[4] + (math.random() - 0.5) * 2) * recoil)
	GunFX.shot(gun)
	Muzzle.shot(gun)
	for _, hammer in gun.hammers or {} do
		if hammer.cocked then
			hammer.cocked = false -- the barrel that just fired
			break
		end
	end
	if gun.star then
		local k = gun.feel.flash * (gun.attFlash or 1)
		gun.star.C0 = gun.starBase * CFrame.Angles(0, 0, math.random() * math.pi)
		gun.flash[1].Size = Vector3.new(0.08, 0.08, 0.2 + math.random() * 0.18) * k
		gun.flash[2].Size = Vector3.new(0.3, 0.05, 0.02) * k * (0.8 + math.random() * 0.4)
	end
	if gun.boltAction and not empty then
		gun.cycleAt = shotAt + 0.15
		gun.cycleEase = nil
		task.delay(0.15 + BOLT_CYCLE * 0.3, GunFX.cue, "BoltUp", gun)
		task.delay(0.15 + BOLT_CYCLE * 0.6, GunFX.cue, "BoltHome", gun)
	end
	if gun.Pump and not empty then
		task.delay(0.12, function()
			if current == gun.name then
				Viewmodel.pump(0.55)
			end
		end)
	end
end

-- a Charge gun winds up: its rings spin up and the charge whine plays
local chargeAt, chargeTime = -1, 0
function Viewmodel.charge(time)
	endQuick()
	chargeAt, chargeTime = os.clock(), time
	GunFX.charge(weapons[current])
	Muzzle.charge(weapons[current], time)
end

function Viewmodel.dry()
	endQuick()
	kickPos:impulse(Vector3.new(0, 0, 0.8))
	GunFX.dry(weapons[current])
end

function Viewmodel.reload(dur, empty)
	endQuick()
	slideLock = false
	local gun = weapons[current]
	if gun.breakArg then
		play(Poses.breakAction, dur, gun.breakArg, nil, gun.feel.cues)
		return
	end
	if gun.revolverArg then
		play(Poses.revolver, dur, gun.revolverArg, nil, Poses.cues.revolver)
		return
	end
	-- feel pass: a gun with its own keyframed reload (Poses.RELOAD) runs it through the pistol / mag-swap machinery
	local spec = Poses.RELOAD[gun.name]
	if gun.pistolArg then
		gun.pistolArg.empty = empty
		gun.pistolArg.track = spec and spec(gun.pistolArg, empty) or nil
		local cues = gun.pistolArg.track and gun.pistolArg.track.cues or gun.feel.reloadCues or Poses.cues.pistol
		play(Poses.pistol, dur, gun.pistolArg, nil, cues)
		return
	end
	if gun.swapArg then
		-- every reload plays the empty one (user 2026-11-28): the charge / slap after the mag, tac or empty
		gun.swapArg.empty = true
		if RunService:IsStudio() then -- a keyed reload's tilt / pocket to try (Poses.RELOAD.Longbow reads them)
			gun.swapArg.devT, gun.swapArg.devTR = player:GetAttribute("DevSwapT"), player:GetAttribute("DevSwapTR")
			gun.swapArg.devPocket = player:GetAttribute("DevSwapPocket")
		end
		gun.swapArg.track = spec and spec(gun.swapArg, true) or nil
		local cues = gun.swapArg.track and gun.swapArg.track.cues or Poses.cues.magSwapEmpty
		local boltAt = gun.boltAction and gun.swapArg.track and gun.swapArg.track.boltAt
		if boltAt then
			-- (the Longbow) the right hand chambers it with the bolt cycle from boltAt (the update ties the cycle to u): its
			-- sounds at the cycle's own beats, as after a shot
			table.insert(cues, { boltAt + BOLT_CYCLE * 0.3 / dur, "BoltUp" })
			table.insert(cues, { boltAt + BOLT_CYCLE * 0.6 / dur, "BoltHome" })
			table.sort(cues, function(a, b)
				return a[1] < b[1]
			end)
		end
		play(Poses.magSwap, dur, gun.swapArg, nil, cues)
		return
	end
	if spec and gun.rest then
		local arg = gun.trackArg or {}
		arg.rest, arg.empty = gun.rest, empty
		arg.track = spec(arg, empty)
		gun.trackArg = arg
		play(Poses.tracked, dur, arg, nil, arg.track.cues)
		return
	end
	if gun.left and gun.toMag then
		-- (the Gale) every reload plays the empty one too, the charge after the mag (user 2026-11-28; audit review A1)
		local cues = gun.feel.emptyCues or Poses.cues.reloadLongEmpty
		play(Poses.reloadLong, dur, { empty = true, toMag = gun.toMag, toBolt = gun.toBolt }, nil, cues)
		return
	end
	local cues = gun.feel.cues or (empty and Poses.cues.reloadEmpty or Poses.cues.reload)
	play(Poses.reload, dur, empty, nil, cues)
end

function Viewmodel.stopReload()
	loading.target = 0
	if action and (action.pose == Poses.reload or action.pose == Poses.reloadLong or action.pose == Poses.breakAction
		or action.pose == Poses.revolver or action.pose == Poses.shellIn or action.pose == Poses.magSwap or action.pose == Poses.pistol
		or action.pose == Poses.tracked
		or action.pose == still) then
		slideLock = action.pose == Poses.reload and action.arg or action.pose == Poses.pistol and action.arg.empty or false
		action = nil
	end
end

-- Knife swing (side 1 forehand, -1 backhand); from another weapon it shows the knife
-- for the swing, then swaps back.
-- Quick-knife (V from a gun, user 2026-12-01 "feels clunky"): the knife no longer pops in at the hold and the gun pops
-- back over it; it rises in from below the screen over QUICK_IN while the swing starts, and the swing's return drops
-- out below the screen instead of settling at the hold, then the gun's equip brings the gun up (camera space, QUICK_LOW)
local QUICK_IN, QUICK_OUT = 0.11, 0.32 -- s rising in; the share of the move's end spent dropping out
local QUICK_LOW = CFrame.new(0.08, -0.75, 0.15) * CFrame.Angles(rad(-35), 0, rad(-12))
local QUICK_EXIT = 0.12 -- s: the V slash thrown on off the screen after its cut (MeleeMoves.OFF)
function Viewmodel.slash(dur, side, move, ownCues, hit)
	local fresh = quickBack == nil and current ~= "Knife"
	quickBack = quickBack or (current ~= "Knife" and current) or nil
	local back = quickBack
	if fresh then
		swap("Knife")
	end
	local keys = move and MeleeMoves[move] -- knife-slot picks have their own swings (Karambit / Hawk)
	play(keys and MeleeMoves.pose or Poses.slash, dur, keys and { keys = keys, side = side } or side, back and function()
		quickBack = nil
		quickW = 0
		swap(back)
		play(Poses.equip, 0.25)
	end, (not keys or ownCues) and Poses.cues.slash or nil) -- the picks time their own whoosh (Combat/Knife); the plain knife keeps its cue
	action.hitAt = keys and hit or nil -- eases out after the hit (MeleeMoves.at)
	if back then
		action.quick = true
		-- V is a slash off the screen (user 2026-12-01: "doesnt come back up ... like a slash off screen"): the move ends
		-- where the blade has left the view (MeleeMoves.OFF) and the gun comes straight back up
		action.cut = keys and MeleeMoves.OFF[move] or nil
		if fresh then
			action.quickIn, action.from = true, nil
			quickW = 1
		end
	end
end
-- the quick-knife put away at once (a gun action while it is out: user 2026-12-01, V then R reloaded with the knife in
-- the hands because the reload replaced the swing that was going to swap the gun back)
function endQuick()
	if quickBack then
		local back = quickBack
		quickBack, quickW, action = nil, 0, nil
		swap(back)
	end
end
function Viewmodel.setAbility(cf: CFrame)
	abilityCF = cf
end
function Viewmodel.knifeOut(): boolean
	return current == "Knife"
end

-- Knife-slot inspect (Karambit): the keyed raise (MeleeMoves.KarambitInspect) with the ring spin on the index finger
function Viewmodel.inspect(move, dur)
	local keys = MeleeMoves[move]
	if not keys or action then
		return false
	end
	play(MeleeMoves.pose, dur, { keys = keys, side = 1, spin = MeleeMoves.inspectSpin })
	return true
end

-- Main-slot melee swing (Combat/Melee): a keyed move from MeleeMoves; side -1 mirrors it, oneHand lets the left go.
function Viewmodel.swing(move, dur, side, oneHand, hit)
	local keys = MeleeMoves[move] or MeleeMoves.KatanaDiag
	play(MeleeMoves.pose, dur, { keys = keys, side = side or 1, oneHand = oneHand == true })
	action.hitAt = hit -- eases out after the hit (MeleeMoves.at)
end

-- Hit-stop: the swing holds still for `sec` on contact (weight); stick = a long hold, then the blade yanks free.
local freeze, yankAt, stuckAt = { till = 0, dur = 1 }, -10, -10
local YANK_TIME = 0.42
function Viewmodel.hitstop(sec)
	local now = os.clock()
	if now + sec > freeze.till then
		freeze.till, freeze.dur = now + sec, sec
	end
end
function Viewmodel.stick(hold)
	freeze.till, freeze.dur = os.clock() + hold, hold
	stuckAt = os.clock()
	yankAt = stuckAt + hold
end
-- smoothstep / ease-out for the yank's keys
local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- Ripsaw: leans in and shakes while the chain grinds
local grindOn, grindAmt = false, 0
local chainPhase = 0
local CHAIN_SPEED = 28 -- links per second along the bar
function Viewmodel.grind(on)
	grindOn = on
end

local function update(dt)
	if not arms.model.Parent or not current then
		lastCam = nil
		return
	end
	local cam = workspace.CurrentCamera.CFrame
	local now = os.clock()

	if lastCam and dt > 0 then
		local rx, ry = lastCam:ToObjectSpace(cam):ToEulerAnglesYXZ()
		sway.target = Vector3.new(math.clamp(rx / dt * 0.012, -0.12, 0.12), math.clamp(ry / dt * 0.012, -0.12, 0.12), 0)
	end
	lastCam = cam
	local gunNow = weapons[current]
	-- the shotgun stays on the sights while it pumps
	local free = action == nil or action.pose == Poses.pump or action.pose == Poses.pumpLoad
	local a = Aim.update(dt, gunNow.ads ~= nil and free and not Movement.sprinting())
	local sprint = Movement.sprint
	local steady = 1 - 0.75 * a
	local s = sway:update(dt) * steady
	local swayCF = CFrame.new(s.Y * 0.3, -s.X * 0.3, 0) * CFrame.Angles(-s.X, -s.Y, s.Y * 0.8)

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local vel = root and root.AssemblyLinearVelocity or Vector3.zero
	local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
	local grounded = humanoid ~= nil and humanoid.FloorMaterial ~= Enum.Material.Air
	if grounded and not wasGrounded then
		-- landing dip scales with how hard you came down
		fall:impulse(-math.clamp(math.abs(math.min(vel.Y, 0)) * 0.06, 0.6, 2.5))
		kickRot:impulse(Vector3.new(-1.5, 0, (math.random() - 0.5) * 1.5))
	end
	if wasGrounded and not grounded and vel.Y > 5 then
		-- take-off: the gun dips with the push, then swings up
		kickPos:impulse(Vector3.new(0, -1.2, 0.6))
		kickRot:impulse(Vector3.new(1.2, 0, 0))
	end
	wasGrounded = grounded
	bob.target = grounded and math.min(speed / 16, 1.5) or 0
	fall.target = grounded and 0 or math.clamp(vel.Y * 0.003, -0.08, 0.05)
	local b = bob:update(dt) * (1 - 0.85 * a) * (1 + 0.9 * sprint) * Settings.get("Bob")
	local f = fall:update(dt) * steady
	-- on the beat of the footsteps (it ran on its own clock: 7.5 studs a dip against the sprint's 9 a step): lowest, and
	-- furthest to a side, as a boot lands
	local gait = Viewmodel.gait
	gait.steps = gait.steps or require(script.Parent.Parent.World.Footsteps)
	if grounded then
		gait.t = gait.steps.follow(gait.t, speed, dt)
	end
	bobT = (gait.t - 0.5) * math.pi
	-- inertia: lean into strafes, drift back when running forward
	local relVel = cam:VectorToObjectSpace(vel)
	strafe.target = Vector3.new(
		math.clamp(-relVel.X * 0.0025, -0.05, 0.05),
		math.clamp(-relVel.Z * 0.0015, -0.03, 0.03),
		math.clamp(-relVel.X * 0.005, -0.09, 0.09)
	)
	local lean = strafe:update(dt) * steady
	local move = CFrame.new(math.cos(bobT) * 0.035 * b + lean.X, -math.abs(math.sin(bobT)) * 0.03 * b + f, 0.02 * b + lean.Y)
		* CFrame.Angles(0, 0, math.cos(bobT) * 0.025 * b + lean.Z)
	local breathe = CFrame.new(0, math.sin(now * 1.5) * 0.006 * steady, 0) * CFrame.Angles(math.sin(now * 0.8) * 0.005 * steady, 0, 0)

	local kp, kr = kickPos:update(dt), kickRot:update(dt)
	local kick = CFrame.new(kp) * CFrame.Angles(kr.X, kr.Y, kr.Z)

	local grip, left, magY, magHidden, locked, pumpZ = ID, ID, 0, false, false, 0
	twistNow = 0
	flexNow, flexYNow = 0, 0
	spinNow, spinBlendNow = 0, 0
	local low = 0 -- break-action reload: how far into its lowered, tipped-down screen pose (Poses.BREAK.low)
	if action then
		if dev.poseU then
			action.start = now - dev.poseU * action.dur
		end
		if now < freeze.till then
			-- hit-stop: the blade digs in (almost still) and eases back up to speed; a lodged one (stick) holds still
			action.start += dt * (now < yankAt and 1 or 0.95 * math.sin(math.pi / 2 * math.min((freeze.till - now) / freeze.dur, 1)))
		end
		local u = action.hitAt and MeleeMoves.at(now - action.start, action.dur, action.hitAt) or (now - action.start) / action.dur
		u = dev.poseU or u
		local cutDone = false
		if action.cut and u >= action.cut.u then
			-- quick-knife exit: the pose holds at the cut while the knife is thrown on off the screen (below)
			action.exitAt = action.exitAt or now
			u = action.cut.u
			cutDone = now - action.exitAt >= QUICK_EXIT
		end
		if u >= 1 or cutDone then
			local done = action.done
			action = nil
			if done then
				done()
			end
		else
			local cue = action.cues and action.cues[action.cue]
			while cue and u >= cue[1] do
				action.cue += 1
				GunFX.cue(cue[2], weapons[current])
				if cue[2] == "PowerUp" then
					powerAt = now
				end
				if cue[2] == "Slide" and gunNow.boltAction then
					gunNow.cycleAt = now
				elseif cue[2] == "Slide" and action.pose ~= Poses.magSwap then
					boltPullAt = now
				end
				cue = action.cues[action.cue]
			end
			grip, left, magY, magHidden, locked, pumpZ = action.pose(u, action.arg)
			pumpZ = pumpZ or 0
			local boltAt = gunNow.boltAction and action.pose == Poses.magSwap and action.arg.track and action.arg.track.boltAt
			if boltAt and u >= boltAt then
				gunNow.cycleAt = action.start + boltAt * action.dur -- the reload's bolt cycle runs with u (DevPoseU freezes it)
				gunNow.cycleEase = true -- (its pose eases in slower: it rolls from the reload's tilt, the other way)
			end
			if action.from then
				local b = (now - action.start) / MELEE_BLEND
				if b < 1 then
					grip = action.from:Lerp(grip, b * b * (3 - 2 * b))
				else
					action.from = nil
				end
			end
			twistNow = action.pose == MeleeMoves.pose and MeleeMoves.twist or 0
			flexNow = action.pose == MeleeMoves.pose and MeleeMoves.flex or 0
			flexYNow = action.pose == MeleeMoves.pose and MeleeMoves.flexY or 0
			spinNow = action.pose == MeleeMoves.pose and MeleeMoves.spin or 0
			spinBlendNow = action.pose == MeleeMoves.pose and MeleeMoves.spinBlend or 0
			low = type(action.arg) == "table" and action.arg.lowAt and action.arg.low or 0 -- arg is a number for slashes, a boolean for mag reloads
		end
	end
	lastGrip = grip
	local oneHand = action ~= nil and type(action.arg) == "table" and action.arg.oneHand == true
	-- SIMPLE away: held from the rear grip alone, the left arm drops out of view (the Ripsaw: an arm on its top handle
	-- crossed the bar and body from every angle, review pass 3)
	oneHand = oneHand or (gunNow.simple ~= nil and gunNow.simple.away == true)
	if current == "Knife" or oneHand then
		left = LEFT_AWAY * left
	elseif gunNow.left and not gunNow.simple then
		left = left * gunNow.left
	end
	if gunNow.boltAction then
		-- the gun rolls and dips while the bolt is worked, so it reads
		local c = dev.boltC or (now - (gunNow.cycleAt or -10)) / BOLT_CYCLE
		if c >= 0 and c < 1 then
			grip = ID:Lerp(dev.boltPose or BOLT_POSE, window(c, 0, gunNow.cycleEase and 0.4 or 0.2, 0.72, 0.98)) * ID:Lerp(BOLT_TUG, window(c, 0.33, 0.44, 0.5, 0.58)) * grip
		end
	end
	grindAmt += ((grindOn and 1 or 0) - grindAmt) * math.min(1, dt * 10)
	if gunNow.chain and grindAmt > 0.01 then
		-- the chain runs round the bar (CHAIN_SPEED links a second at full grind), each link eased between two link spots
		chainPhase = (chainPhase + dt * CHAIN_SPEED * grindAmt) % 1000
		local step, f = math.floor(chainPhase), chainPhase % 1
		for _, set in gunNow.chain do
			local n = #set
			for i, link in set do
				local a, b = set[(i - 1 + step) % n + 1], set[(i + step) % n + 1]
				link.motor.C0 = a.c0:Lerp(b.c0, f)
			end
		end
	end
	if grindAmt > 0.01 then
		-- pushed in, buzzing (fast jitter) and bucking (a slower wobble as the chain bites)
		local j = 0.02 * grindAmt
		local wob = math.sin(now * 23) * grindAmt
		-- the push-saw (2026-11-28): driven forward and down into the target, the bar dipping (GRIND_PUSH, solved in
		-- camera space: fist (0.47, -0.74, -1.38), bar 0.25 lower), with the buzz and buck on top
		grip = CFrame.new((math.random() - 0.5) * j, (math.random() - 0.5) * j + 0.012 * wob, 0)
			* CFrame.Angles(rad((math.random() - 0.5) * 2.5 * grindAmt + 1.5 * wob), rad(1.2 * wob), rad((math.random() - 0.5) * 2 * grindAmt))
			* ID:Lerp(GRIND_PUSH, grindAmt) * grip
	end
	local stuck = now - stuckAt
	if stuck > 0 and now < yankAt then
		-- lodged: the blade won't come, the arms strain (a fine shake) and give one short tug that it resists
		local t = stuck / math.max(yankAt - stuckAt, 0.01)
		local tug = smooth((t - 0.35) / 0.25) * (1 - smooth((t - 0.6) / 0.25)) * 0.035
		local shake = 0.004 * smooth(t / 0.3)
		grip = CFrame.new(math.sin(now * 47) * shake, math.sin(now * 61) * shake, tug)
			* CFrame.Angles(rad(4 * tug / 0.035), 0, rad(math.sin(now * 53) * 0.8 * smooth(t / 0.3))) * grip
	end
	local y = (now - yankAt) / YANK_TIME
	if y > 0 and y < 1 then
		-- it tears free: a fast pull back and up (ease-out, first 40 %), then it eases home (smoothstep)
		local k = y < 0.4 and 1 - (1 - y / 0.4) ^ 3 or 1 - smooth((y - 0.4) / 0.6)
		grip = CFrame.new(0, 0.04 * k, 0.18 * k) * CFrame.Angles(rad(16 * k), 0, rad(-5 * k)) * grip
	end
	local load = math.clamp(loading:update(dt), 0, 1)
	if load > 0.001 then
		grip = ID:Lerp(LOAD_TILT, load) * grip
	end

	-- a melee swing's twist about the haft (MeleeMoves tw): C1 = grip * hold^-1, so turning the weapon about its own
	-- haft at the grip is C1 * hold * Rz(-tw) * hold^-1; the wrist bend (MeleeMoves wf) turns all of it about the fist's
	-- X then Y first (weapon = grip * Rx(wf) * Ry(wy) * hold * Rz(tw)), so C1 gains Ry(-wy) * Rx(-wf) on the right
	local holdCF = HOLD[gunNow.name]
	local turnCF = dev.hold or holdCF -- Studio DevHold retunes the turn in the fist live
	if not gunNow.ring then
		spinNow, spinBlendNow = 0, 0
	end
	if gunNow.hold and holdCF and ((gunNow.twisted or 0) ~= twistNow or (gunNow.flexed or 0) ~= flexNow or (gunNow.flexedY or 0) ~= flexYNow or gunNow.turnedBy ~= turnCF
		or (gunNow.spun or 0) ~= spinNow or (gunNow.spunOut or 0) ~= spinBlendNow) then
		gunNow.holdC1 = gunNow.holdC1 or gunNow.hold.C1
		gunNow.twisted, gunNow.flexed, gunNow.flexedY, gunNow.turnedBy = twistNow, flexNow, flexYNow, turnCF
		gunNow.spun, gunNow.spunOut = spinNow, spinBlendNow
		local c1 = gunNow.holdC1 * holdCF * CFrame.Angles(0, 0, rad(-twistNow)) * turnCF:Inverse()
			* CFrame.Angles(0, rad(-flexYNow), 0) * CFrame.Angles(rad(-flexNow), 0, 0)
		if spinBlendNow > 0 then
			-- weapon = grip * SPIN * flex * hold: the knife flips round the index finger in its ring (the hole's axis),
			-- worked 0.05 out along the finger while the hand is open (C1 gains SPIN^-1 on the right)
			local r = gunNow.ring
			-- (the pull-out turns round the CAMERA's vertical through the ring instead: a flat, horizontal flip, user
			-- 2026-12-01; MeleeMoves.spinAxis = that axis in grip space)
			local ax = MeleeMoves.spinAxis or r.axis
			local spin = CFrame.new(r.at + r.axis * (0.05 * spinBlendNow)) * CFrame.fromAxisAngle(ax, rad(spinNow))
				* CFrame.new(-r.at)
			c1 = c1 * spin:Inverse()
		end
		gunNow.hold.C1 = c1
	end
	-- the inspect opens the hand (GRIPS <name>Open) while the knife is out on the fingertip
	-- (only while it is still the weapon out: a quick-knife's end swaps the gun back inside this very update, and this put the
	-- Karambit's closed fingers back on the pistol for good, user 2026-12-15 "after pressing V ... the hand on gun glitches")
	if gunNow.ring and weapons[current] == gunNow and GRIPS[gunNow.name .. "Open"] then
		handGripBlend(gunNow.name, gunNow.name .. "Open", spinBlendNow * spinBlendNow * (3 - 2 * spinBlendNow))
	end

	local hip = dev.hip or HIP[gunNow.name] or HIP[current] or DEFAULT_HIP -- gunNow.name: the knife slot's pick
	local hold = gunNow.ads and hip:Lerp(gunNow.ads, a) or hip
	-- aim-in feel (FEEL.aim): the gun rolls in and dips a touch on its way up (an arc, zero at hip and on the sights, so
	-- the sight line stays exact), then settles on arrival (a small dip-and-recover on the kick springs)
	-- (every gun: its own FEEL.aim, else a default whose settle follows its kick; the approved Coachgun keeps its plain raise)
	local aimFeel = gunNow.feel.aim
	if not aimFeel and gunNow.feel ~= FEEL.Coachgun and gunNow.name ~= "Knife" then
		aimFeel = { roll = 6, dip = 0.035, settle = math.clamp((gunNow.feel.kick or 1) * 0.5, 0.45, 1.3) }
		gunNow.feel.aim = aimFeel
	end
	if aimFeel and gunNow.ads then
		local arc = math.sin(math.pi * a)
		hold = hold * CFrame.new(0, -aimFeel.dip * arc, 0) * CFrame.Angles(0, 0, rad(aimFeel.roll) * arc)
		local was = gunNow.aimWas or 0
		if a > 0.9 and was <= 0.9 then
			kickRot:impulse(Vector3.new(-0.5, 0, 0.3) * aimFeel.settle)
			kickPos:impulse(Vector3.new(0, -0.16, 0.12) * aimFeel.settle)
		end
		gunNow.aimWas = a
	end
	local meleeRun = MELEE_RUN[gunNow.name]
	-- reloading at a run: the run's cant swings the whole reload left, and the cut end of the left sleeve came into view
	-- out at the edge like a stick (user 2026-12-16). The gun comes up to the normal reload pose and goes back after.
	local busy = player:GetAttribute("Reloading") == true or loading.target > 0
	gait.load += ((busy and 1 or 0) - gait.load) * math.min(1, dt * (busy and 16 or 6))
	hold = hold * (meleeRun and ID or ID:Lerp(SPRINT[current] or LONG_SPRINT, sprint * (1 - gait.load))) * ID:Lerp(CROUCH, Movement.crouch * (1 - a))
	local drop, tip = ID, ID
	if low > 0.001 then
		local at = action.arg.lowAt
		drop, tip = ID:Lerp(CFrame.new(at.Position), low), ID:Lerp(at.Rotation, low)
	end
	if abilityCF ~= ID then
		drop = drop * abilityCF -- (Combat/Ability: the arms through a slide / dash / slam / scream)
	end
	local qWant = 0
	if action and action.quick then
		-- quick-knife: in from below, out below (QUICK_LOW, camera space); eased so a V chained onto the last one's
		-- drop-out rises back instead of jumping
		local el = now - action.start
		if action.quickIn then
			qWant = 1 - smooth(el / QUICK_IN)
		end
		if action.cut then
			if action.exitAt then
				-- thrown on along the swing's travel, fast first (ease-out) so it carries the swing's speed off the screen
				local e = math.clamp((now - action.exitAt) / QUICK_EXIT, 0, 1)
				local k = 1 - (1 - e) * (1 - e)
				local x = action.cut.exit
				drop = drop * CFrame.new(x * k) * CFrame.Angles(rad(x.Y * -40 * k), 0, rad(x.X * -25 * k))
			end
		else
			qWant = math.max(qWant, smooth((el / action.dur - (1 - QUICK_OUT)) / QUICK_OUT))
		end
	end
	quickW = qWant > quickW and qWant or quickW + (qWant - quickW) * math.min(1, dt * 22)
	if quickW > 0.001 then
		drop = drop * ID:Lerp(QUICK_LOW, quickW)
	end
	if meleeRun then
		-- out fast when a swing starts (0.07 s), back in gently after (0.2 s)
		local want = action == nil and sprint or 0
		runW += (want - runW) * math.min(1, dt * (want < runW and 14 or 5))
		if runW > 0.001 then
			local hp = hold.Position
			local pump = math.sin(bobT)
			local stride = CFrame.new(pump * 0.035, -math.abs(pump) * 0.03, 0)
				* CFrame.new(hp) * CFrame.Angles(rad(pump * 5), 0, rad(pump * 4)) * CFrame.new(-hp)
			local pose = CFrame.new(meleeRun.at) * CFrame.new(hp) * meleeRun.turn * CFrame.new(-hp)
			drop = drop * ID:Lerp(pose * stride, runW)
		end
	else
		runW = 0
	end
	if isMeleeView(current) or current == "Knife" then
		-- melee sway (user 2026-12-01: "a little sway ... staying still/moving"): standing, a slow figure-eight drift and
		-- roll; walking, the blade swings with the stride (bobT) on top of the bob; it fades out under a swing
		calm += ((action == nil and 1 or 0) - calm) * math.min(1, dt * (action == nil and 4 or 12))
		local k = calm * steady
		local m = math.min(speed / 16, 1.4) * Settings.get("Bob")
		local st = bobT
		drop = CFrame.new(
			(math.sin(now * 0.9) * 0.012 + math.cos(st) * 0.022 * m) * k,
			(math.sin(now * 1.8) * 0.007 - math.abs(math.sin(st)) * 0.012 * m) * k,
			0
		) * CFrame.Angles(
			rad((math.sin(now * 1.8 + 0.6) * 0.9 + math.sin(st * 2) * 1.2 * m) * k),
			rad((math.sin(now * 0.7) * 0.8 + math.cos(st) * 1.5 * m) * k),
			rad((math.sin(now * 0.9 + 1.1) * 1.4 + math.cos(st) * 2.6 * m) * k)
		) * drop
	end
	arms.root.CFrame = cam * move * breathe * swayCF * drop * hold * tip * kick * ELBOW * grip * ELBOW:Inverse() * arms.rootToGrip:Inverse()
	local shoulder = R6_SHOULDER[gunNow.name]
	if shoulder and r6Grip and r6Grip.Parent then
		-- the R6 block from the fist to the shoulder (+Z of the blocks runs fist -> shoulder)
		-- this frame's grip, worked out from the root just placed (reading the attachment's WorldPosition here returns
		-- LAST frame's: on a fast swing the 3.6-stud block then pointed where the hand had been and its far end flicked
		-- across the right of the screen, user 2026-12-01 "arm residue")
		local body = cam * move * breathe * swayCF * drop
		local gripCF = arms.root.CFrame * arms.rootToGrip
		local fist = gripCF.Position
		local to = body:PointToWorldSpace(shoulder) - fist
		local cf = CFrame.lookAt(fist, fist - to)
		local p0 = (gripCF * r6Grip.CFrame:Inverse()):Inverse()
		r6RightEnd:FindFirstChildOfClass("Motor6D").C0 = p0 * cf
		r6Right:FindFirstChildOfClass("Motor6D").C0 = p0 * cf * CFrame.new(0, 0, R6_END / 2 + R6_LEN / 2)
	end
	if arms.LeftArm then
		local g = arms.rootToGrip
		arms.LeftArm.C0 = g * left * g:Inverse() * arms.base.LeftArm
	end

	local gun = weapons[current]
	-- scoped in: the lens overlay is the view, the arms + gun get out of it
	local scoped = Scope.active()
	if scoped ~= arms.scoped then
		arms.scoped = scoped
		GloveKit.hideAll(scoped) -- (block-fist glove pieces are reset every frame by GloveKit, not by the loop below)
		for _, p in arms.model:GetDescendants() do
			if p:IsA("BasePart") then
				p.LocalTransparencyModifier = scoped and 1 or 0
			end
		end
		-- an optic's lens reticle is a SurfaceGui, which draws even on a hidden part (only the gun's Attachments: the
		-- watch dial has its own owner, leftGuis). Every weapon's, so a swap while scoped can't leave one switched off.
		for _, w in weapons do
			local fitted = w.model and w.model:FindFirstChild("Attachments")
			for _, g in fitted and fitted:GetDescendants() or {} do
				if g:IsA("SurfaceGui") then
					g.Enabled = not scoped
				end
			end
		end
		if not scoped then
			-- the blanket reset un-hid the posed left hand behind the block fist (it sat in the fore-end after scoping)
			hideLeft(fistShown == true)
		end
		gun.arrowShown = nil -- the crossbow's bolt is set again below (hidden while scoped or empty)
		gun.spareGone = nil -- (and the quiver spare it draws)
	end
	if gun.stock then
		-- aimed, the stock sits right under the eye and fills the bottom of the screen: hide it all
		local g = cam:ToObjectSpace(arms.root.CFrame * arms.rootToGrip)
		local full = gun.feel.fullAds
		local aimed = a > 0.5
		for _, piece in gun.stock do
			local c = g:PointToWorldSpace(piece.at)
			local eye = c.Z > -STOCK_EYE.Z and math.abs(c.X) < STOCK_EYE.X and math.abs(c.Y) < STOCK_EYE.Y
			local hidden = aimed or eye
			if full then
				hidden = aimed and (piece.near or piece.part.Name:match("^Lever") ~= nil)
			end
			piece.part.LocalTransparencyModifier = hidden and 1 or 0
		end
	end
	if gun.Slide then
		local t = now - shotAt
		local z = (slideLock or locked) and SLIDE_BACK or (t < 0.08 and SLIDE_BACK * (1 - t / 0.08) or 0)
		if action and action.pose == Poses.pistol then
			z = SLIDE_COCKED * action.arg.slide
		elseif action and action.pose == Poses.magSwap and action.arg.slide then
			z = SLIDE_COCKED * action.arg.slide -- a keyframed charge on the top slide (Vandal)
		end
		gun.Slide.C0 = gun.slideBase * CFrame.new(0, 0, z)
	end
	if not gun.boltAction then
		gripHand(action and action.pose == Poses.magSwap and action.arg.rightOff or 0, cam, arms.scoped)
	end
	if gun.Bolt and gun.boltAction then
		-- bolt-action: after a shot the handle turns up about the bore, draws back, runs home and turns down
		local c = dev.boltC or (now - (gun.cycleAt or -10)) / BOLT_CYCLE
		local lift = c >= 0 and c < 1 and Poses.track(c, BOLT_KEYS.lift) or 0
		local back = c >= 0 and c < 1 and Poses.track(c, BOLT_KEYS.back) or 0
		gun.Bolt.C0 = CFrame.new(gun.boltPivot) * CFrame.fromAxisAngle(gun.boltAxis, BOLT_LIFT * lift) * CFrame.new(-gun.boltPivot)
			* CFrame.new(gun.boltAxis * BOLT_TRAVEL * back) * gun.BoltBase
		boltHand(gun, c, cam, arms.scoped)
	elseif gun.Bolt then
		local t, pull = now - shotAt, now - boltPullAt
		local z = t < 0.06 and BOLT_KICK * (1 - t / 0.06) or 0
		z = math.max(z, pull < 0.3 and BOLT_PULL * math.sin(math.pi * pull / 0.3) or 0)
		if action and action.pose == Poses.magSwap then
			z = BOLT_PULL * action.arg.bolt
		end
		gun.Bolt.C0 = gun.BoltBase * CFrame.new(0, 0, z)
	end
	if gun.belt then
		-- each shot pulls the belt one link toward the tray, then it snaps back (rounds look alike);
		-- with fewer rounds left than the belt shows, it shortens from the box end
		local belt, n = gun.belt, #gun.belt
		local f = math.clamp((now - (gun.feedAt or -1)) / FEED_TIME, 0, 1)
		if f < 1 or gun.feeding then
			gun.feeding = f < 1
			local e = f * f * (3 - 2 * f)
			for i, links in belt do
				for k, l in links do
					local nextLink = belt[i + 1] and belt[i + 1][k]
					local goal = nextLink and nextLink.base or l.base * belt[i - 1][k].base:Inverse() * l.base
					l.joint.C0 = f < 1 and l.base:Lerp(goal, e) or l.base
				end
			end
		end
		local shown = math.min(player:GetAttribute("Mag") or n, n)
		if action and action.pose == Poses.magSwap and action.arg.out1 then
			shown = 0 -- the belt leaves with the box
		end
		if shown ~= gun.beltShown then
			gun.beltShown = shown
			for i, links in belt do
				for _, l in links do
					l.part.LocalTransparencyModifier = i <= n - shown and 1 or 0
				end
			end
		end
	end
	-- just after a tracked reload ends the Mag attribute catches up a frame late: hold the bolt (and the taken spare)
	-- until it does or a shot goes (review 2026-11-28: the bolt blinked out for a frame at the end)
	local justLoaded = false
	if gun.arrowParts then
		if action and action.pose == Poses.tracked then
			gun.reloadHeld = now
		end
		justLoaded = action == nil and gun.reloadHeld ~= nil and now - gun.reloadHeld < 0.3 and (gun.feedAt or -1) < gun.reloadHeld
	end
	if gun.spareParts then
		local gone = (action ~= nil and action.pose == Poses.tracked and action.arg.spare == true) or justLoaded
		if gone ~= gun.spareGone then
			gun.spareGone = gone
			for _, p in gun.spareParts do
				p.LocalTransparencyModifier = gone and 1 or 0
			end
		end
	end
	if gun.arrowParts then
		local loaded = (player:GetAttribute("Mag") or 1) > 0 or justLoaded
		if action and action.pose == Poses.tracked then
			loaded = action.arg.arrow
		elseif action and player:GetAttribute("Reloading") then
			loaded = (now - action.start) / action.dur > 0.5
		end
		loaded = loaded and not arms.scoped -- the scope overlay is the view: no bolt floating in the lens
		if loaded ~= gun.arrowShown then
			gun.arrowShown = loaded
			for _, p in gun.arrowParts do
				p.LocalTransparencyModifier = loaded and 0 or 1
			end
		end
	end
	if gun.ArrowBase then
		local at = action and action.pose == Poses.tracked and action.arg.arrowAt
		gun.Arrow.C0 = at and CFrame.new(gun.arrowGrip * at) * gun.ArrowBase or gun.ArrowBase
	end
	if gun.Pump then
		gun.Pump.C0 = gun.PumpBase * CFrame.new(0, 0, pumpZ)
	end
	if gun.Cylinder then
		local arg = action and action.pose == Poses.revolver and action.arg
		local swing = arg and arg.swing or 0
		gun.Cylinder.C0 = CFrame.new(gun.boreRight * CYLINDER_OUT * swing) * CFrame.new(gun.craneAt) * CFrame.fromAxisAngle(gun.craneAxis, CYLINDER_SWING * swing) * CFrame.new(-gun.craneAt)
			* CFrame.new(gun.boreBack * -0.04 * (arg and arg.eject or 0)) * gun.CylinderBase
		local empty = arg and arg.empty or false
		if empty ~= gun.cylEmpty then
			gun.cylEmpty = empty
			for _, p in gun.cylRounds do
				p.LocalTransparencyModifier = empty and 1 or 0
			end
		end
		if gun.Loader then
			local shown = arg and arg.loader == 1
			local full = shown and arg.loaderFull ~= false
			local off = arg and arg.loaderOffset or Vector3.zero
			gun.Loader.C0 = gun.cylOut * CFrame.new(gun.boreRight * off.X + gun.boreUp * off.Y + gun.boreBack * off.Z) * gun.loaderTurn * gun.LoaderBase
			if shown ~= gun.loaderShown or full ~= gun.loaderFull then
				gun.loaderShown, gun.loaderFull = shown, full
				for _, p in gun.loaderParts do
					p.LocalTransparencyModifier = shown and 0 or 1
				end
				for _, p in gun.loaderRounds do
					p.LocalTransparencyModifier = full and 0 or 1
				end
			end
		end
	end
	for p, size in gun.jar do
		local beat = 1 + 0.07 * math.sin(now * 3.4) + 0.05 * math.sin(now * 8.1) + 0.5 * math.exp(-(now - shotAt) * 5)
			+ 0.9 * math.exp(-(now - powerAt) * 3.5) * (0.75 + 0.25 * math.sin((now - powerAt) * 40)) -- the power-up: a big swell that hums
		p.Size = size * (p.Name == "JarCore" and beat or 2 - beat)
	end
	if gun.Rings then
		local winding = now - chargeAt < chargeTime and (now - chargeAt) / chargeTime or 0
		gun.ringAngle += dt * (2 + 16 * math.exp(-(now - shotAt) * 3) + 24 * winding)
		gun.Rings.C0 = CFrame.new(gun.ringAt) * CFrame.fromAxisAngle(gun.ringAxis, gun.ringAngle) * CFrame.new(-gun.ringAt) * gun.RingsBase
	end
	if gun.Barrels then
		local arg = action and action.pose == Poses.breakAction and action.arg
		local open = arg and arg.open or 0
		gun.Barrels.C0 = CFrame.new(gun.hingeAt) * CFrame.fromAxisAngle(gun.hingeAxis, -gun.breakAngle * open) * CFrame.new(-gun.hingeAt) * gun.BarrelsBase
		-- shells only show while the action is open (closed, their rims peeked over the receiver in ADS): the old hulls
		-- until they fly, the fresh ones from when the hand brings them up; shellAt (grip space) -> barrel space
		local shown = arg ~= nil and open > 0.02 and (arg.old or arg.fresh)
		local toBarrel = gun.Barrels.Part1.CFrame:ToObjectSpace(gun.gripMark.WorldCFrame)
		for i, sh in gun.shells do
			local at = shown and arg.shellAt[i] or Vector3.zero
			sh.motor.C0 = CFrame.new(toBarrel:VectorToWorldSpace(at)) * sh.base
			if sh.shown ~= shown then
				sh.shown = shown
				for _, p in sh.parts do
					p.LocalTransparencyModifier = shown and 0 or 1
				end
			end
		end
		-- hammers: each falls when its barrel fires (Viewmodel.fire), both cock as the action breaks open; a hammer
		-- drops in one frame, cocking takes a moment. The lever is thumbed over while the action is open.
		for _, hammer in gun.hammers do
			if arg and open > 0.5 then
				hammer.cocked = true
			end
			hammer.angle = hammer.cocked and math.max(hammer.angle - dt * 10, 0) or 1
			turn(hammer, HAMMER_FALL * hammer.angle)
		end
		if gun.lever then
			turn(gun.lever, LEVER_SWING * (arg and arg.lever or 0))
		end
	end
	if gun.Mag then
		local at = action and (action.pose == Poses.magSwap or action.pose == Poses.pistol) and action.arg.magAt
		if at then
			gun.Mag.C0 = CFrame.new(gun.gripInHandle * at) * gun.magBase
		else
			gun.Mag.C0 = gun.magBase * CFrame.new(0, magY, 0)
		end
		setMagHidden(gun, magHidden)
	end
	setFlash(gun, now - shotAt < 0.045)
	if gun.sightTip and not gun.optic then
		gun.sightTip.Transparency = 0.45 * (1 - a)
	end
	local aimed = a > 0.6
	if gun.peep and aimed ~= gun.peeping then
		gun.peeping = aimed
		for _, p in gun.peep do
			p.LocalTransparencyModifier = aimed and 1 or 0
		end
	end
	if gun.strap then
		gun.strap(dt, arms.root.CFrame * arms.rootToGrip, cam, vel)
	end
	-- last: the simple left arm
	local arg = action and type(action.arg) == "table" and action.arg
	local g = arms.root.CFrame * arms.rootToGrip
	if gun.simple and gun.simple.guard and not oneHand then
		showShell(nil)
		-- a keyed move can take the guard arm away whole (the plain knife's slash, user ref ss3: only the right arm)
		local slide = action and action.pose == MeleeMoves.pose and MeleeMoves.leftSlide or Vector3.zero
		simpleArm(true, cam:PointToWorldSpace(gun.simple.guard + slide), 0, cam, nil, (gun.simple.hold or ARM_HOLD) + slide)
	elseif gun.simple and not oneHand then
		local at, reach, shell = gun.rest, arg and arg.arm or 0, nil
		if action and action.pose == Poses.breakAction then
			-- the pose moves the palm's hold; the block hand's own rest blends into it as the arm reaches in
			reach = arg.straight or 0
			-- (the single-round pose keeps the fist in one space, offsets from rest: there straight only moves the shoulder)
			at = arg.single and gun.rest or gun.rest:Lerp(arg.pivot + g:VectorToObjectSpace(cam:VectorToWorldSpace(player:GetAttribute("DevArmShift") or ARM_SHIFT)), reach)
		elseif gun.simple.belt then
			at = at:Lerp(gun.simple.belt, load)
			reach = load
			shell = action and action.pose == Poses.shellIn and arg.shell
		end
		if action and action.pose == MeleeMoves.pose then
			-- the wrist bend turns the haft about the fist: the left hand's spot on it turns with it
			at = CFrame.Angles(rad(flexNow), 0, 0) * CFrame.Angles(0, rad(flexYNow), 0) * at
			-- a melee key's left-hand slide (MeleeMoves lx, ly, lz) is in CAMERA space: "down out of view" stays down
			at += g:VectorToObjectSpace(cam:VectorToWorldSpace(left.Position))
		else
			at += left.Position
		end
		showShell(shell and at + SHELL_IN_HAND or nil)
		local holdAt = gun.simple.hold
		local roll
		if gun.carryShoulder and action and action.pose == MeleeMoves.pose and action.arg.keys.frames then
			-- a framed swing (user 2026-12-16 "the left arm doesnt move and rotate with the swing"): the shoulder goes
			-- part of the way with the hand, and the arm rolls part of the way with the haft about its own line
			local rest = HIP[gun.name]
			local inCam = cam:ToObjectSpace(g)
			-- and the fist closes right onto the haft for the swing (at rest it sits a little off it, for the look)
			local u = action.hitAt and MeleeMoves.at(now - action.start, action.dur, action.hitAt) or 0
			u = dev.poseU or u
			local haft = HOLD[gun.name].LookVector -- (only sideways: along the haft the hands keep their distance)
			local off = gun.simple.fist - haft * gun.simple.fist:Dot(haft)
			at -= off * (smooth(u / 0.12) * (1 - smooth((u - 0.78) / 0.22)))
			local hand = inCam * at
			local d = hand - rest * at
			holdAt = Vector3.new(holdAt.X + d.X * 0.6, math.min(holdAt.Y + d.Y * 0.45, -1.15), holdAt.Z + d.Z * 0.5)
			local axis, angle = (inCam.Rotation * rest.Rotation:Inverse()):ToAxisAngle()
			-- (its sine: never more than ARM_ROLL = 0.7 rad, and no jump where the haft passes half a turn)
			roll = 0.7 * math.sin(2 * math.atan2(axis:Dot((hand - holdAt).Unit) * math.sin(angle / 2), math.cos(angle / 2)))
		elseif gun.carryShoulder then
			holdAt = cam:PointToObjectSpace(g:PointToWorldSpace(gun.carryShoulder))
			holdAt = Vector3.new(holdAt.X, math.min(holdAt.Y, -1.2), holdAt.Z) -- kept below the screen: the arm rises from the bottom
		end
		if action and action.pose == MeleeMoves.pose and holdAt then
			-- the keyed left slide moves the whole arm (shoulder too): a hand dropped below the shoulder would stand its
			-- sleeve up across the view (review 2026-11-28, katana follow-through)
			holdAt += left.Position
		end
		simpleArm(true, g:PointToWorldSpace(at), reach, cam, gun.simple.reach, holdAt, roll)
	else
		showShell(nil)
		local loading = action and (action.pose == Poses.pistol or action.pose == Poses.revolver) and arg.fist
		simpleArm(loading, loading and g:PointToWorldSpace(arg.hand), 1, cam)
	end
	-- a one-handed melee (SIMPLE away): the posed left arm rides with the swinging rig, so it rose into the lower-left
	-- corner in the Firebreak's overhead wind-up (review 2026-11-29): hide it outright while that melee is out
	-- (every frame: simpleArm's hideLeft re-shows the arm whenever a swing starts or ends)
	local leftOff = gun.simple ~= nil and gun.simple.away == true
	if leftOff then
		for _, p in leftParts do
			p.LocalTransparencyModifier = 1
		end
		if not leftGuis.away then
			leftGuis.away = true -- (review 2026-11-29: the watch dial floated alone in the Firebreak wind-up)
			leftGuis.sync()
		end
	elseif leftGone then
		hideLeft(fistShown == true)
		leftGuis.away = false
		leftGuis.sync()
	end
	leftGone = leftOff
end

RunService:BindToRenderStep("Viewmodel", Enum.RenderPriority.Camera.Value + 2, update)

return Viewmodel
