-- Lane B: keyed camera motion through a melee swing (user 2026-11-30: "heavy ... camera movement as swinging to give
-- that heavy feel"; ref video oxlSfnAg40M). Per move: { u, pitch, yaw, roll } in degrees at that point of the swing
-- (pitch > 0 looks up, yaw > 0 turns left, roll as FirstPerson.kick's: negative leans with a leftward swing). Eased
-- (smoothstep) key to key, 0 at both ends; Settings Shake scales it. FirstPerson.path plays it over the move's Time.
-- Small on purpose (<= ~4 deg): the view leans into the wind-up, dips and rolls with the strike, comes back slowly.
local MeleeCam = {}

MeleeCam.keys = {
	-- Firebreak (the video's heavy overhead: lift, held cock over the shoulder, a fast chop, the view dragged down
	-- with it, slow recovery)
	AxeOverhead = {
		{ 0, 0, 0, 0 },
		{ 0.15, 0.8, -0.4, 0.8 },
		{ 0.38, 2.6, -0.9, 1.8 },
		{ 0.43, 1.8, -0.6, 1.2 },
		{ 0.48, -3.2, 0.3, -1.4 },
		{ 0.58, -4.0, 0.4, -1.0 },
		{ 0.75, -1.4, 0.2, -0.3 },
		{ 1, 0, 0, 0 },
	},
	-- the video's forehand: the view turns right with the wind-up, swings left and rolls with the sweep
	AxeCleave = {
		{ 0, 0, 0, 0 },
		{ 0.2, 0.6, -1.2, 1.4 },
		{ 0.34, 0.9, -2.0, 2.2 },
		{ 0.42, -0.8, 1.6, -2.6 },
		{ 0.52, -1.4, 2.6, -3.2 },
		{ 0.68, -0.8, 1.2, -1.4 },
		{ 1, 0, 0, 0 },
	},
	-- the third swing, a flat sweep (2026-12-01, replacing the rising backhand the user called "bad"): the view turns
	-- right with the draw back, then swings left and rolls with the sweep
	AxeJab = {
		{ 0, 0, 0, 0 },
		{ 0.22, 0.3, -1.6, 1.4 },
		{ 0.32, -0.4, 1.2, -2.0 },
		{ 0.45, -0.6, 2.2, -2.4 },
		{ 0.7, -0.2, 0.8, -0.8 },
		{ 1, 0, 0, 0 },
	},
	-- Hawk: a lighter version of the Firebreak's (one hand, a short haft)
	HawkChop = { -- (retimed to the 2026-12-01 arc chop: cocked at 0.16, contact 0.245)
		{ 0, 0, 0, 0 },
		{ 0.1, 1.2, -0.4, 0.8 },
		{ 0.19, 0.6, -0.2, 0.4 },
		{ 0.25, -1.8, 0.6, -1.4 },
		{ 0.34, -2.2, 0.6, -1.0 },
		{ 0.6, -0.6, 0.2, -0.2 },
		{ 1, 0, 0, 0 },
	},
	-- the plain knife (user refs 2026-11-30): the view follows the swing right, and rolls with the slash down-left (ss3
	-- shows the horizon tipped)
	KnifeSwing1 = {
		{ 0, 0, 0, 0 },
		{ 0.12, 0.3, 0.6, -0.6 },
		{ 0.34, -0.4, -1.4, 1.6 },
		{ 0.48, -0.6, -1.6, 1.8 },
		{ 0.75, -0.2, -0.4, 0.4 },
		{ 1, 0, 0, 0 },
	},
	KnifeSwing2 = {
		{ 0, 0, 0, 0 },
		{ 0.12, 0.6, -0.6, 0.8 },
		{ 0.34, -0.8, 1.0, -2.2 },
		{ 0.48, -1.2, 1.2, -3.0 },
		{ 0.75, -0.4, 0.4, -1.0 },
		{ 1, 0, 0, 0 },
	},
	-- Karambit (knife slot, the user's video Cod83-AX3WA, its timing): small: the view leans left with the dip and follows
	-- the sweep right; the stab slot's big cut across to the left; the hook held, then pulled down
	KarambitSlash = {
		{ 0, 0, 0, 0 },
		{ 0.1, 0.3, 0.8, -0.8 },
		{ 0.16, -0.3, -1, 1.2 },
		{ 0.24, -0.4, -1.2, 1.2 },
		{ 0.5, -0.1, -0.3, 0.3 },
		{ 1, 0, 0, 0 },
	},
	-- the inspect: the view tips down a touch to the hand and follows the spin a little
	KarambitInspect = {
		{ 0, 0, 0, 0 },
		{ 0.2, -1.2, 0.4, 0.4 },
		{ 0.5, -1.6, 0.8, 1.0 },
		{ 0.8, -1.2, 0.4, 0.3 },
		{ 1, 0, 0, 0 },
	},
	KarambitHook = {
		{ 0, 0, 0, 0 },
		{ 0.07, 0.6, 0.2, -0.2 },
		{ 0.35, 0.6, 0.4, -0.4 },
		{ 0.41, -0.8, -0.6, 0.8 },
		{ 0.47, -1, -0.6, 0.6 },
		{ 0.75, -0.2, -0.1, 0.1 },
		{ 1, 0, 0, 0 },
	},
	KarambitStab = {
		{ 0, 0, 0, 0 },
		{ 0.09, 0.4, -0.4, 0.4 },
		{ 0.18, 0.8, -0.6, 0.6 },
		{ 0.23, -1, 1, -1.2 },
		{ 0.31, -1, 1.2, -1 },
		{ 0.6, -0.2, 0.2, 0 },
		{ 1, 0, 0, 0 },
	},
	HawkHook = {
		{ 0, 0, 0, 0 },
		{ 0.12, 0.4, -1.2, 1.2 },
		{ 0.3, -0.4, 1.4, -2.0 },
		{ 0.45, -0.6, 1.8, -2.0 },
		{ 0.7, -0.2, 0.6, -0.6 },
		{ 1, 0, 0, 0 },
	},
}

local function ease(t)
	return t * t * (3 - 2 * t)
end

-- the offset (degrees: pitch, yaw, roll) at u in [0, 1]
function MeleeCam.sample(keys, u: number): Vector3
	if u <= 0 or u >= 1 then
		return Vector3.zero
	end
	for i = 2, #keys do
		local b = keys[i]
		if u <= b[1] then
			local a = keys[i - 1]
			local t = ease((u - a[1]) / math.max(b[1] - a[1], 1e-6))
			return Vector3.new(a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, a[4] + (b[4] - a[4]) * t)
		end
	end
	return Vector3.zero
end

return MeleeCam
