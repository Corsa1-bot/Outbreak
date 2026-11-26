-- The zombie pounce as one timeline (user 2026-11-26: "like the zombie trips and dashes forward at the player, precise
-- and smooth keyframes"). Shared: the server moves the anchored root with `root()` (Zombie/Brain), every client poses the
-- root AND the joints each frame with `root()` + `joints()` (World/Leaps), so the motion is frame-smooth on screen.
-- t = seconds since LeapAt. 0 .. Trip: stumbles forward (a foot catches, the body pitches, arms flail out), Trip .. Trip+Air:
-- dives low at you, arms reaching, legs trailing; then lands crouched and comes back up over Recover.
local LeapPath = {}

LeapPath.Trip = 0.42
LeapPath.Recover = 0.38
LeapPath.TripStep = 1.6 -- studs the stumble carries it before the dive

local rad = math.rad

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- root CFrame at t. from / to: standing positions; dir: flat unit direction; apex: arc height; dive: pitch (deg)
function LeapPath.root(from: Vector3, to: Vector3, dir: Vector3, apex: number, dive: number, air: number, t: number): CFrame
	local trip, step = LeapPath.Trip, LeapPath.TripStep
	local start = from + dir * step
	if t < trip then
		-- the stumble: lurches ahead, dips as the knee buckles, pitches forward
		local u = t / trip
		local pos = from + dir * step * u ^ 1.5 - Vector3.new(0, 0.25 * math.sin(math.pi * math.min(u * 1.15, 1)), 0)
		return CFrame.lookAt(pos, pos + dir) * CFrame.Angles(-rad(22) * smooth(u), 0, 0)
	end
	local a = math.min((t - trip) / air, 1)
	local pos = start:Lerp(to, 0.25 * a + 0.75 * a * a) + Vector3.new(0, 4 * apex * a * (1 - a), 0) -- picks up the stumble's speed, arrives hard
	-- pitch: from the stumble's lean into the dive, then level for the landing
	local pitch = rad(22) + (rad(dive) - rad(22)) * math.sin(math.pi * math.min(a * 1.4, 1) / 2) * (1 - smooth((a - 0.7) / 0.3))
	if a >= 1 then
		local r = math.clamp((t - trip - air) / LeapPath.Recover, 0, 1)
		pitch = rad(22) * (1 - smooth(r))
		pos -= Vector3.new(0, 0.55 * math.sin(math.pi * math.min(r * 1.6, 1)) * (1 - smooth(r)), 0) -- sinks into the landing, rises
	end
	return CFrame.lookAt(pos, pos + dir) * CFrame.Angles(-pitch, 0, 0)
end

-- joint offsets (applied as C0 = base * offset). x+ = arm forward / leg forward / waist back
local function A(x, y, z)
	return CFrame.Angles(rad(x), rad(y or 0), rad(z or 0))
end
local KEYS = { -- { time key, { joint = offset } }; times in "phase units" resolved below
	{ "start", {} },
	{ "catch", { -- a foot catches: right leg dragged back, body jack-knifes forward, arms fly out
		Waist = A(-28, 6), Neck = A(-10), RightShoulder = A(55, 0, -35), LeftShoulder = A(30, 0, 40), RightElbow = A(25), LeftElbow = A(10),
		RightHip = A(-35), RightKnee = A(-55), LeftHip = A(30), LeftKnee = A(-25),
	} },
	{ "push", { -- caught low on the left foot, coiled to throw itself forward
		Waist = A(-38, -4), Neck = A(25), RightShoulder = A(20, 0, -25), LeftShoulder = A(10, 0, 25), RightElbow = A(40), LeftElbow = A(40),
		RightHip = A(10), RightKnee = A(-45), LeftHip = A(55), LeftKnee = A(-80),
	} },
	{ "reach", { -- the dive: arms thrown ahead, head up, legs trailing out behind
		Waist = A(-6), Neck = A(38), RightShoulder = A(118, 0, -10), LeftShoulder = A(110, 0, 12), RightElbow = A(12), LeftElbow = A(20),
		RightHip = A(-22), RightKnee = A(-30), LeftHip = A(-8), LeftKnee = A(-55),
	} },
	{ "claw", { -- claws come down as it arrives
		Waist = A(-18), Neck = A(30), RightShoulder = A(85, 0, -18), LeftShoulder = A(95, 0, 20), RightElbow = A(35), LeftElbow = A(30),
		RightHip = A(25), RightKnee = A(-40), LeftHip = A(15), LeftKnee = A(-35),
	} },
	{ "land", { -- lands crouched, hands forward
		Waist = A(-30), Neck = A(28), RightShoulder = A(55, 0, -20), LeftShoulder = A(60, 0, 20), RightElbow = A(30), LeftElbow = A(25),
		RightHip = A(45), RightKnee = A(-70), LeftHip = A(35), LeftKnee = A(-60),
	} },
	{ "up", {} },
}
LeapPath.JOINTS = { "Waist", "Neck", "RightShoulder", "LeftShoulder", "RightElbow", "LeftElbow", "RightHip", "LeftHip", "RightKnee", "LeftKnee" }

local function times(air: number)
	local trip = LeapPath.Trip
	return { start = 0, catch = trip * 0.45, push = trip, reach = trip + air * 0.3, claw = trip + air * 0.8, land = trip + air + 0.06,
		up = trip + air + LeapPath.Recover }
end

-- { joint = offset CFrame } at t, eased key to key
function LeapPath.joints(air: number, t: number)
	local at = times(air)
	local out = {}
	local prev = KEYS[1]
	for i = 2, #KEYS do
		local key = KEYS[i]
		local t0, t1 = at[prev[1]], at[key[1]]
		if t <= t1 or i == #KEYS then
			local u = smooth((t - t0) / math.max(t1 - t0, 1e-3))
			for _, j in LeapPath.JOINTS do
				local a, b = prev[2][j] or CFrame.identity, key[2][j] or CFrame.identity
				out[j] = a:Lerp(b, u)
			end
			return out
		end
		prev = key
	end
	return out
end

function LeapPath.length(air: number): number
	return LeapPath.Trip + air + LeapPath.Recover
end

return LeapPath
