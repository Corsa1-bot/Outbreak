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
	breakAction = { { 0.07, "BreakOpen" }, { 0.21, "ShellsOut" }, { 0.55, "ShellIn" }, { 0.6, "ShellIn" }, { 0.83, "BreakClose" } },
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

-- Break-action (Coachgun): thumb the lever, the barrels drop, the extractor lifts the hulls and flicks them out;
-- the left hand fetches two fresh shells from below, thumbs them in, then swings the barrels shut. arg (grip space):
-- foreAt(open) = the fore-end hold at that break, hand = its rest point, breech = where the shells go in.
-- Writes arg.open (0..1 of the full break), arg.shell (studs back from seated, along the bore), arg.shown.
-- lifted, pushed out and turned side-on (muzzle left) so the dropped barrels hang down-left in full view; picked by a
-- scripted screen-projection search (barrels 230 px on screen, breech mid-left) after review: the break hid behind the receiver
local BREAK_TILT = CFrame.new(-0.034, 0.187, -0.268) * CFrame.Angles(rad(5.1), rad(50.5), rad(-2.2))
local POCKET = Vector3.new(-0.12, -0.62, 0.25)
local BREECH_BELOW = Vector3.new(-0.12, -0.25, 0.05)
local BESIDE = Vector3.new(-0.1, 0.02, 0) -- the last bit into / out of the breech comes from the left, clear of the receiver
local SHELL_OUT = 0.22 -- fresh shells start this far back from seated
local UNDER = Vector3.new(-0.04, -0.2, 0)

-- smooth hand path through keyed points { u, offset }
local function path(u, keys)
	for i = 1, #keys - 1 do
		local a, b = keys[i], keys[i + 1]
		if u <= b[1] then
			return a[2]:Lerp(b[2], smooth(a[1], b[1], u))
		end
	end
	return keys[#keys][2]
end
function Poses.breakAction(u, arg)
	local grip = ID:Lerp(BREAK_TILT, window(u, 0, 0.12, 0.84, 0.97))
	grip *= ID:Lerp(SLAM, window(u, 0.84, 0.86, 0.86, 0.94))
	local open = smooth(0.06, 0.15, u) * (1 - smooth(0.8, 0.86, u))
	-- the hand rides the fore-end down, drops away for shells, comes up into the breech from below-left (clear of
	-- the barrels), thumbs them in, goes back under the fore-end and lifts the barrels shut (clip sweep keys)
	local fore = arg.foreAt(open) - arg.hand + arg.drop * open
	local breech = arg.breech - arg.hand
	-- the thumb pushes the shells home: the hand travels with them down the open bore
	local seated = breech - arg.boreBack * SHELL_OUT
	local below = breech + BREECH_BELOW
	local pos = path(u, {
		{ 0, fore }, { 0.17, fore }, { 0.3, fore + POCKET }, { 0.38, fore + POCKET }, { 0.47, below }, { 0.5, breech + BESIDE },
		{ 0.53, breech }, { 0.62, seated }, { 0.65, seated + BESIDE }, { 0.68, below }, { 0.74, fore + UNDER }, { 0.79, fore }, { 1, fore },
	})
	local shell, shown = 0, true
	if u < 0.22 then
		shell = 0.05 * smooth(0.12, 0.2, u)
	elseif u < 0.5 then
		shown = false -- fresh shells appear once the hand is at the breech
	else
		shell = SHELL_OUT * (1 - smooth(0.53, 0.62, u))
	end
	arg.open, arg.shell, arg.shown, arg.load = open, shell, shown, window(u, 0.47, 0.53, 0.62, 0.68)
	return grip, CFrame.new(pos), 0, false, false, 0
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
