-- Procedural viewmodel actions. Each takes progress u (0..1) and returns
-- grip offset, left-hand offset (both in grip space), mag drop (studs), mag hidden, slide locked,
-- and (pump guns) how far the pump is pulled back.
local Poses = {}

-- Moments (u) where sounds/physics fire; Viewmodel calls GunFX.cue(name) when u crosses them.
Poses.cues = {
	reload = { { 0.12, "MagOut" }, { 0.68, "MagIn" } },
	reloadEmpty = { { 0.12, "MagOut" }, { 0.68, "MagIn" }, { 0.86, "Slide" } },
	pump = { { 0.05, "Pump" }, { 0.4, "Eject" } },
	reloadLong = { { 0.2, "MagOut" }, { 0.62, "MagIn" } },
	reloadLongEmpty = { { 0.2, "MagOut" }, { 0.62, "MagIn" }, { 0.82, "Slide" } },
	shellIn = { { 0.62, "ShellIn" } },
	revolver = { { 0.12, "CylinderOut" }, { 0.24, "RevolverEject" }, { 0.58, "ShellIn" }, { 0.7, "CylinderIn" } },
	breakAction = { { 0.09, "BreakOpen" }, { 0.16, "ShellsOut" }, { 0.51, "ShellIn" }, { 0.64, "ShellIn" }, { 0.81, "BreakClose" } },
	slash = { { 0.3, "Swing" } },
}

local rad = math.rad
local ID = CFrame.identity

local function smooth(a, b, u)
	local t = math.clamp((u - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

-- 0 before a, ramps to 1 by b, holds, back to 0 between c and d
local function window(u, a, b, c, d)
	return smooth(a, b, u) * (1 - smooth(c, d, u))
end

local TILT = CFrame.new(-0.05, 0.07, 0.04) * CFrame.Angles(rad(14), rad(10), rad(30))
-- left-hand moves are pure translations: rotating the arm here swings the elbow into the camera
local HAND_DOWN = CFrame.new(-0.1, -0.7, 0.15)
local HAND_MAG = CFrame.new(0.1, -0.22, 0.03)
local SLAM = CFrame.new(0, 0.03, 0.02) * CFrame.Angles(rad(-5), 0, 0)

function Poses.reload(u, empty)
	local grip = ID:Lerp(TILT, window(u, 0, 0.14, 0.84, 0.98))
	grip *= ID:Lerp(SLAM, window(u, 0.66, 0.69, 0.69, 0.78))

	local down = window(u, 0.16, 0.34, 0.5, 0.64)
	local toMag = window(u, 0.5, 0.64, 0.72, 0.84)
	local left = ID:Lerp(HAND_DOWN, down) * ID:Lerp(HAND_MAG, toMag)

	-- the old mag drops out as a physical part at the MagOut cue; the new one rides up with the hand
	local magY, magHidden = 0, u >= Poses.cues.reload[1][1]
	if u >= 0.5 then
		magY, magHidden = -0.3 * (1 - smooth(0.5, 0.68, u)), false
	end

	local locked = false
	if empty then
		locked = u < 0.86
		left *= ID:Lerp(CFrame.new(0.08, 0.25, 0.2), window(u, 0.8, 0.85, 0.86, 0.94))
		grip *= ID:Lerp(SLAM, window(u, 0.86, 0.88, 0.88, 0.95))
	end
	return grip, left, magY, magHidden, locked
end

-- Long guns (two-handed): the gun cants a little (right side down) so the mag well shows, the left hand
-- leaves the handguard for the mag, pulls it (it drops), dips out of view, comes back up with a fresh one,
-- seats it with a slap and returns; empty adds a bolt pull. arg = {empty, toMag, toBolt} (grip space,
-- from the handguard hold). The mag rides the hand while it's coming back.
local TILT_LONG = CFrame.new(-0.03, 0.05, 0.05) * CFrame.Angles(rad(8), rad(-5), rad(-12))
local DIP = Vector3.new(-0.06, -0.55, 0.12)
function Poses.reloadLong(u, arg)
	local grip = ID:Lerp(TILT_LONG, window(u, 0, 0.14, 0.86, 0.98))
	grip *= ID:Lerp(SLAM, window(u, 0.6, 0.63, 0.63, 0.72))
	local toMag = arg.toMag
	local atMag = window(u, 0.05, 0.17, 0.66, 0.78)
	-- sideways last on the way back: the hand clears the mag's front before it swings in under the gun
	local side = window(u, 0.05, 0.17, 0.74, 0.86)
	local mag = Vector3.new(toMag.X * side, toMag.Y * atMag, toMag.Z * atMag)
	local dip = window(u, 0.22, 0.34, 0.42, 0.58)
	local pos = mag + DIP * dip
	-- the old mag leaves with the hand's pull, the new one rides the hand up
	local magY, magHidden = 0, u >= Poses.cues.reloadLong[1][1] and u < 0.42
	if u >= 0.42 and u < 0.62 then
		magY = DIP.Y * dip
	end
	local locked = false
	if arg.empty then
		locked = u < 0.82
		pos += (arg.toBolt - mag) * window(u, 0.7, 0.78, 0.84, 0.92)
		grip *= ID:Lerp(SLAM, window(u, 0.82, 0.84, 0.84, 0.9))
	end
	return grip, CFrame.new(pos), magY, magHidden, locked, 0
end

-- Revolver (Warden): tip the gun in, swing the cylinder out (crane), muzzle up to dump the empties, the left hand
-- brings a speed loader up from below, seats it, lets go, the cylinder swings shut. Writes arg.swing (0..1 of the
-- swing-out), arg.loader (0 hidden .. 1 seated, offset back/down while it travels), arg.eject (0..1 rod push).
local REVOLVER_TILT = CFrame.new(-0.05, 0.06, 0.04) * CFrame.Angles(rad(10), rad(12), rad(28))
local MUZZLE_UP = CFrame.Angles(rad(38), 0, 0)
local HAND_LOADER = Vector3.new(0.04, -0.12, 0.08) -- the left hand at the cylinder face, from its rest
function Poses.revolver(u, arg)
	local grip = ID:Lerp(REVOLVER_TILT, window(u, 0, 0.1, 0.8, 0.95))
	grip *= ID:Lerp(MUZZLE_UP, window(u, 0.18, 0.24, 0.3, 0.38))
	arg.swing = smooth(0.1, 0.18, u) * (1 - smooth(0.66, 0.74, u))
	arg.eject = window(u, 0.2, 0.24, 0.27, 0.32)
	-- the loader rides the left hand: below + behind until it reaches the cylinder, pushed in, then gone
	local travel = 1 - smooth(0.42, 0.54, u)
	arg.loader = (u > 0.36 and u < 0.62) and 1 or 0
	arg.loaderOffset = Vector3.new(0, -0.35, 0.12) * travel + Vector3.new(0, 0, 0.04) * (1 - smooth(0.54, 0.6, u))
	local down = window(u, 0.3, 0.4, 0.44, 0.54)
	local at = window(u, 0.46, 0.54, 0.6, 0.68)
	local left = CFrame.new(HAND_DOWN.Position * down + HAND_LOADER * at)
	return grip, left, 0, false, false, 0
end

-- Break-action (Coachgun, Thumper), keyframed. The gun tips muzzle-down and the flip drops the barrels open (they
-- bounce on the hinge stop), a jolt throws both hulls out, the left hand drops out of view for two shells, turns
-- palm-down and comes in over the top: it slides one shell into the right chamber, shifts across and slides the
-- other into the left, goes back round the left of the barrels to under the fore-end, and an upward wrist snap
-- swings the barrels shut.
-- arg (grip space): foreAt(open) = the fore-end hold at that break, hand = its rest point, seat = { each chamber's
-- seated shell (open) }, boreBack = the open bore's backward direction, drop = how far the hand sinks with the
-- fore-end, pivot / forearm = the held palm + its forearm axis (the palm turns about it and is what holds the shells), keys / tilt = Studio
-- overrides of Poses.BREAK. Writes arg.open (0..1, overshoots on the bounce), arg.lever (0..1 top lever thumbed over),
-- arg.old / arg.fresh (which shells show), arg.shellAt = { grip-space offset of each shell from seated },
-- arg.load (0..1 thumb on the rims).
Poses.BREAK = {
	-- (grip space; the open bore runs back along (0, 0.62, 0.79), "up" off it is (0, 0.79, -0.62))
	-- squared up (only tipped down) for the load: turned side-on toward the eye the breech sat centre-left, so a left arm
	-- reaching it from the left covered both chambers; straight, the arm comes in from the left and the chambers read
	-- (Play search: right chamber 100% on every frame, the left one except while the hand is on it)
	tilt = CFrame.new(0, 0.127, -0.148) * CFrame.Angles(rad(-10), 0, 0),
	flip = CFrame.new(0, -0.03, -0.03) * CFrame.Angles(rad(-14), 0, rad(-4)), -- the flick down that drops the barrels
	jolt = CFrame.new(0, 0.015, 0.02) * CFrame.Angles(rad(4), 0, 0), -- throws the hulls out (halved: it popped the gun up 0.3, review A3)
	-- wrist snap that swings the barrels shut: 16 deg with a dip (22 deg about the elbow lifted the gun 0.12 above
	-- hip at u 0.8, review A2; this peaks 0.05 below it)
	snap = CFrame.new(0, -0.1, 0.03) * CFrame.Angles(rad(16), 0, 0),
	-- out of view below for the shells; forward too, since grip "down" leans back toward the face in the tilt
	pocket = Vector3.new(-0.35, -0.6, -0.35),
	over = Vector3.new(0, 0.07, 0.06), -- back up the bore from the lined-up spot: the hand comes in over the top
	lift = Vector3.new(0, 0.049, 0.063), -- back up the bore off the first chamber before shifting across
	-- round the left of the gun on the way up and back, LOW (review A1: higher, the forearm swept the screen centre,
	-- 13% of the screen at u 0.68; this route: <= 5% on the way in/out, 0 cells in the centre third, clip-free)
	beside = Vector3.new(-0.3, -0.25, -0.1),
	under = Vector3.new(-0.04, -0.2, 0), -- back under the fore-end before it takes hold
	hold = Vector3.new(0, -0.055, -0.071), -- first shell, from the hand: just down the bore from the palm
	gap = Vector3.new(-0.075, 0.031, 0.039), -- second shell, from the first: beside it in the fingers, a bit further back
	roll = 160, -- deg the palm turns about the forearm to come over the top
	-- while the palm is turned for the load the forearm is re-aimed about the wrist toward this camera-space direction
	-- (wrist -> elbow) with the hand held in place: down-left and away, so the arm comes in from the LEFT (user: 'the
	-- reload hand is coming from the RIGHT'). Play gate over the whole reload: every left-arm part <= 0.007 inside the gun
	reach = Vector3.new(-0.7, -0.5, -0.5),
	reachBy = 1, -- share of that re-aim (0 = the forearm follows the hand)
	-- the whole hand (+ arm) turned about the palm for the load (deg about grip X, Y, Z) and a small hand-only shift
	-- (grip space), both blended with the palm roll: what sets where the wrist sits relative to the gun
	-- turned 90 about the bore (fingers across the chambers, wrist off the gun's left side; palm-down with the fingers
	-- up the barrels hung the wrist + forearm through the action); the shift clears the sleeve off the dropped barrel
	turn = Vector3.new(-30, 0, -90),
	nudge = Vector3.new(-0.07, 0.05, 0.03),
	-- the whole gun sits lower + further out for the reload (user: the loading arm got stuck at the screen edge; on
	-- the way in and out over the gun the forearm came within 0.14 of the eye and filled the screen). Position =
	-- camera-space shift, rotation = turn about the hip pose (a tip-down brought the forearm CLOSER: 0.12); blended
	-- in with the break, out after the snap. Play trace: nearest arm point 0.29+ through the whole reload
	-- 0.04 further out (was 0.14): squared up for the load from the left, the gun sat small and the chambers edge-on
	low = CFrame.new(0, -0.15, -0.04),
}
local SHELL_OUT = 0.22 -- a fresh shell lines up this far back from seated
local PUSH = 0.1 -- how far the hand starts it in before letting go
local EXTRACT = 0.05 -- the extractor lifts the hulls this far before they fly

-- keyframe tracks: { u, value } eased in-out between keys (numbers, Vector3s, CFrames)
local function keyed(u, keys)
	for i = 2, #keys do
		local a, b = keys[i - 1], keys[i]
		if u <= b[1] then
			local t = smooth(a[1], b[1], u)
			return type(a[2]) == "number" and a[2] + (b[2] - a[2]) * t or a[2]:Lerp(b[2], t)
		end
	end
	return keys[#keys][2]
end

function Poses.breakAction(u, arg)
	local k = arg.keys or Poses.BREAK
	local tilt = arg.tilt or k.tilt
	local grip = keyed(u, {
		{ 0, ID }, { 0.08, tilt }, { 0.11, tilt * k.flip }, { 0.16, tilt }, { 0.18, tilt * k.jolt }, { 0.23, tilt },
		{ 0.76, tilt }, { 0.8, tilt * k.snap }, { 0.84, k.snap:Lerp(ID, 0.6) * SLAM }, { 0.97, ID },
	})
	-- barrels: dropped by the flip with a bounce off the stop, held open, swung shut by the snap
	local open = keyed(u, { { 0, 0 }, { 0.09, 0 }, { 0.13, 1.07 }, { 0.16, 1 }, { 0.79, 1 }, { 0.82, 0 } })
	local o = math.min(open, 1)
	local fore = arg.foreAt(o) - arg.hand + arg.drop * o

	-- hand spots (offsets from its hold): shell i lined up behind its chamber, started in by the hand, then let go
	-- (muzzle down, it slides home on its own)
	local back = arg.boreBack * SHELL_OUT
	local seat2 = arg.seat[2] or arg.seat[1]
	local h1 = arg.seat[1] + back - k.hold - arg.pivot
	local h2 = seat2 + back - k.hold - k.gap - arg.pivot
	local push = arg.boreBack * PUSH
	local in1, in2 = h1 - push, h2 - push
	local pos = keyed(u, {
		{ 0, fore }, { 0.18, fore }, { 0.29, fore + k.pocket }, { 0.33, fore + k.pocket }, { 0.38, h1 + k.over + k.beside },
		{ 0.42, h1 + k.over }, { 0.45, h1 }, { 0.49, in1 }, { 0.52, in1 + k.lift }, { 0.56, h2 + k.lift }, { 0.58, h2 },
		{ 0.62, in2 }, { 0.65, h2 + k.over }, { 0.69, h2 + k.over + k.beside }, { 0.73, fore + k.beside },
		{ 0.76, fore + k.under }, { 0.79, fore }, { 1, fore },
	})
	-- palm turned down (about the forearm) while it's out of view, back up on the way under the fore-end
	local roll = keyed(u, { { 0, 0 }, { 0.25, 0 }, { 0.35, 1 }, { 0.67, 1 }, { 0.75, 0 } })
	local tn = k.turn * roll
	local left = CFrame.new(pos + k.nudge * roll) * CFrame.new(arg.pivot) * CFrame.Angles(rad(tn.X), rad(tn.Y), rad(tn.Z))
		* CFrame.fromAxisAngle(arg.forearm, rad(k.roll) * roll) * CFrame.new(-arg.pivot)

	-- old hulls: lifted by the extractor, then flung (ShellsOut cue); fresh ones ride the hand from the pocket until
	-- each is pushed home
	local old = u < 0.16
	local shellAt = { Vector3.zero, Vector3.zero }
	if old then
		local lift = arg.boreBack * EXTRACT * smooth(0.12, 0.155, u)
		shellAt = { lift, lift }
	else
		local loose = back - push -- where a shell is when the hand lets go
		shellAt[1] = u < 0.49 and pos - h1 + back or loose * (1 - smooth(0.49, 0.51, u))
		shellAt[2] = u < 0.62 and pos - h2 + back or loose * (1 - smooth(0.62, 0.64, u))
	end
	arg.open, arg.old, arg.fresh, arg.shellAt = open, old, u >= 0.3 and open > 0.02, shellAt
	arg.lever = keyed(u, { { 0, 0 }, { 0.03, 0 }, { 0.07, 1 }, { 0.8, 1 }, { 0.82, 0 } })
	arg.reach, arg.reachDir = roll * k.reachBy, k.reach -- the Viewmodel re-aims the forearm (BREAK.reach) by this much
	arg.load = keyed(u, { { 0, 0 }, { 0.43, 0 }, { 0.47, 1 }, { 0.65, 1 }, { 0.69, 0 } })
	-- held through the snap (blending out under it lifted the gun above hip, review A2)
	arg.low, arg.lowAt = keyed(u, { { 0, 0 }, { 0.1, 1 }, { 0.86, 1 }, { 0.97, 0 } }), k.low
	return grip, left, 0, false, false, 0
end

-- Knife: anticipation (slow wind-up) -> fast arc through the centre -> follow-through -> recover.
-- side 1 = forehand right-to-left, -1 = backhand, mirrored.
local SLASH = {
	{ u = 0, pos = Vector3.zero, rot = Vector3.zero },
	{ u = 0.3, pos = Vector3.new(0.12, 0.04, -0.12), rot = Vector3.new(12, -30, -35), ease = "inout" },
	{ u = 0.37, pos = Vector3.new(0, 0, -0.32), rot = Vector3.new(-5, 18, 10), ease = "in" },
	{ u = 0.45, pos = Vector3.new(-0.1, -0.1, -0.38), rot = Vector3.new(-25, 50, 45), ease = "out" },
	{ u = 0.6, pos = Vector3.new(-0.12, -0.14, -0.34), rot = Vector3.new(-30, 58, 50), ease = "out" },
	{ u = 1, pos = Vector3.zero, rot = Vector3.zero, ease = "inout" },
}

local EASE = {
	inout = function(t)
		return t * t * (3 - 2 * t)
	end,
	["in"] = function(t)
		return t * t
	end,
	out = function(t)
		return 1 - (1 - t) * (1 - t)
	end,
}

local function slashKey(key, side)
	local p, r = key.pos, key.rot
	return CFrame.new(p.X * side, p.Y, p.Z) * CFrame.Angles(rad(r.X), rad(r.Y * side), rad(r.Z * side))
end

function Poses.slash(u, side)
	side = side or 1
	for i = 2, #SLASH do
		local a, b = SLASH[i - 1], SLASH[i]
		if u <= b.u then
			local t = EASE[b.ease]((u - a.u) / (b.u - a.u))
			return slashKey(a, side):Lerp(slashKey(b, side), t), ID, 0, false, false
		end
	end
	return ID, ID, 0, false, false
end

-- Pump-action: snap the fore-end back (the left hand rides with it), spent shell out, slam forward.
local PUMP_TRAVEL = 0.17
function Poses.pump(u)
	local back = smooth(0, 0.38, u) * (1 - smooth(0.5, 0.82, u))
	local grip = ID:Lerp(CFrame.new(0, -0.02, 0.03) * CFrame.Angles(rad(4), 0, rad(-3)), window(u, 0, 0.3, 0.6, 1))
	return grip, CFrame.new(0, 0, PUMP_TRAVEL * back), 0, false, false, PUMP_TRAVEL * back
end

-- One shell into the tube: hand drops to the belt, comes up under the loading port and thumbs it in.
local SHELL_BELT = CFrame.new(-0.12, -0.55, 0.3)
local SHELL_PORT = CFrame.new(-0.02, -0.12, 0.42)
function Poses.shellIn(u)
	local left = ID:Lerp(SHELL_BELT, window(u, 0, 0.25, 0.3, 0.5))
	left *= ID:Lerp(SHELL_PORT, window(u, 0.35, 0.55, 0.7, 0.95))
	local push = window(u, 0.55, 0.62, 0.62, 0.75)
	return CFrame.new(0, 0.01 * push, 0.015 * push), left * CFrame.new(0, 0.05 * push, -0.05 * push), 0, false, false, 0
end

local LOWERED = CFrame.new(0.05, -0.55, 0.25) * CFrame.Angles(rad(-40), 0, rad(12))

function Poses.equip(u)
	return LOWERED:Lerp(ID, 1 - (1 - u) ^ 3), ID, 0, false, false
end

return Poses
