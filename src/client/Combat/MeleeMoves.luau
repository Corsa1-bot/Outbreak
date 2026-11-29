-- Melee swing poses (feel pass 2026-11-27, Dead Island-style TIMING only): every move eases into a wind-up, snaps
-- through a fast strike, follows through past the target, recovers and overshoots a touch before it settles.
-- Keys are { u (0..1 of the move's Time), pos (grip space, studs), rot (deg: X pitch +tip up, Y yaw +left, Z roll) }
-- and are joined by a time-scaled Hermite spline (C1-smooth, no linear snaps), rotated about Viewmodel's ELBOW.
-- Config/Weapons <weapon>.Moves names the move per swing; Hit there is when contact lands (here: the key after the
-- fast strike segment). side = -1 mirrors a move (left-to-right instead of right-to-left).
local rad = math.rad

-- tw (deg, optional) twists the weapon about its own haft at the grip, on top of the hold: the arm path stays the
-- same while the edge turns to lead the cut (Viewmodel applies MeleeMoves.twist to the held melee each frame)
-- lx, ly, lz (optional, CAMERA space, studs) slide a two-hander's left block fist off its rest spot for the key (the
-- katana's left hand slips off the tsuka and down out of view through a cut, its straight forearm can't follow)
-- wf, wy (deg, optional) bend the wrist: the weapon turns in the fist about the fist's X then Y axis (on top of HOLD),
-- so an edge can lead a sideways cut while the forearm still rises from below (2026-11-28)
local function K(u, px, py, pz, rx, ry, rz, tw, lx, ly, lz, wf, wy)
	return { u = u, p = Vector3.new(px, py, pz), r = Vector3.new(rx, ry, rz), t = Vector3.new(tw or 0, wf or 0, wy or 0),
		l = Vector3.new(lx or 0, ly or 0, lz or 0) }
end

local MeleeMoves = {}

-- FIRE AXE: hauled up over the right shoulder (a little dip first), a heavy chop down through the target, the head
-- carries on low, then comes back up and settles. Every strike spends 3+ frames in view (review: a strike that
-- crossed the screen in one frame read as a pop): the peak sits ~0.08 before contact with a key between.
MeleeMoves.AxeOverhead = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): DI2 fire axe heavy (597.5 rest, 607.33 wind-up, 607.43 strike, 607.48 contact, 616 recovery)
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0983, -0.183, -0.103, -0.161, 9.9, 4.5, -6.4), -- anticipation
	K(0.1818, -0.436, 0.217, -0.133, 0.4, 9.8, 3.9),
	K(0.2653, -0.536, 0.643, -0.328, -5.4, -1.0, 11.7), -- lifting
	K(0.3194, -0.746, 0.675, -0.280, 5.7, 5.1, -1.6),
	K(0.3734, -0.834, 0.915, -0.392, 14.4, 4.1, -11.6), -- wind-up: hands up high, haft across the top (DI2 607.33)
	K(0.398, -0.733, 0.300, -0.348, 8.3, 5.0, -4.5),
	K(0.4225, -0.664, -0.212, -0.297, -0.3, 0.3, 5.5), -- strike (DI2 607.43)
	K(0.446, -0.699, -0.640, -0.406, -0.3, -20.2, 10.4),
	K(0.47, -0.503, -1.302, -0.761, 4.1, -39.8, 20.9), -- contact (DI2 607.48)
	K(0.515, 0.112, -1.655, -0.259, -0.9, -30.6, 21.9),
	K(0.56, 0.673, -2.000, 0.169, -4.4, -26.5, 25.0), -- follow-through below the screen
	K(0.64, 0.551, -1.596, 0.139, -4.1, -26.3, 24.0),
	K(0.72, 0.488, -1.214, 0.092, -3.9, -26.1, 23.2), -- recovery rising from the bottom left (DI2 616)
	K(0.795, 0.045, -0.544, -0.034, -3.4, -25.9, 21.9),
	K(0.87, -0.369, 0.072, -0.147, -3.0, -25.6, 20.7), -- settle
	K(0.935, -0.193, 0.066, -0.052, -5.2, -13.1, 8.3),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- a flat cleave: laid over on its side, swept from the right across to the left
MeleeMoves.AxeCleave = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): diagonal chop off the right shoulder (the overhead lower and from the side), down-left through the centre and out the bottom (user 2026-11-29: the level sweep left read as a weird left motion)
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0753, -0.128, 0.055, -0.010, 5.6, -0.0, -1.6), -- anticipation
	K(0.1396, -0.365, 0.280, 0.061, 3.3, 0.1, 1.2),
	K(0.2039, -0.589, 0.528, 0.058, 2.3, -14.9, 3.6), -- drawn back to the right shoulder
	K(0.2458, -0.249, 0.824, -0.044, 7.0, 5.1, -3.1),
	K(0.2877, -0.413, 0.911, 0.013, 12.1, 4.6, -8.9), -- wind-up: haft across the right shoulder
	K(0.3063, -0.259, 0.522, -0.131, 9.4, 5.2, -5.8),
	K(0.3326, -0.191, -0.005, -0.212, 6.9, 25.0, -2.3), -- strike
	K(0.3591, -0.388, -0.174, -0.128, 2.5, 5.2, -3.1),
	K(0.3856, -0.578, -0.385, -0.151, 4.1, -14.8, 0.3),
	K(0.4028, -0.638, -0.569, -0.234, -0.1, -27.3, -0.5),
	K(0.42, -0.660, -0.827, -0.380, 4.3, -39.7, 4.1), -- contact: chopping down-left through the centre
	K(0.469, 0.246, -1.471, -0.193, 2.0, -29.9, 10.1),
	K(0.518, 0.934, -1.983, 0.160, -3.7, -20.9, 17.7), -- follow-through below the screen
	K(0.606, 0.608, -1.413, 0.204, -6.7, -16.5, 19.6),
	K(0.694, 0.612, -1.090, 0.153, -7.9, -16.8, 21.5), -- recovery rising from the bottom left
	K(0.776, 0.203, -0.444, 0.021, -7.0, -16.4, 20.0),
	K(0.858, -0.239, 0.148, -0.106, -4.5, -20.8, 19.0), -- settle
	K(0.929, -0.126, 0.099, -0.036, -5.3, -10.6, 7.8),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- one hand: a short, quick chop off the wrist (hand and forearm kept in view)
MeleeMoves.AxeJab = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): short chop, contact = DI2 607.48
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.1194, -0.403, 0.485, -0.143, -8.0, 4.1, 13.3), -- cocked
	K(0.1592, -0.407, 0.197, -0.313, -5.4, -0.4, 11.5),
	K(0.199, -0.333, -0.127, -0.526, -4.0, 2.6, 9.4), -- strike
	K(0.2388, -0.261, -0.646, -0.604, -5.7, -3.4, 12.6),
	K(0.28, -0.320, -1.237, -0.692, -3.2, -21.3, 17.1), -- contact (DI2 607.48)
	K(0.34, -0.198, -1.361, -0.611, -2.0, -20.1, 13.9),
	K(0.4, 0.032, -1.552, -0.592, -0.2, -14.7, 8.1), -- follow-through
	K(0.525, -0.063, -0.773, -0.339, -7.4, -11.1, 17.5),
	K(0.65, -0.248, -0.206, -0.189, -6.4, -21.3, 22.9), -- recovery
	K(0.825, -0.129, -0.078, -0.077, -6.6, -10.8, 9.7),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- KATANA: a fast diagonal draw from high right to low left (twice in the combo, round a flat cut)
MeleeMoves.KatanaDiag = { -- authored in camera space (tools/anim/melee_clips/Tsukiyo.json, melee_author.py): DI2 katana (623 rest, 632.4 mid-cut)
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0929, -0.003, 0.193, -0.444, -8.0, -1.1, 11.5), -- anticipation
	K(0.1487, -0.218, 0.250, -0.432, 11.7, -8.6, 4.6),
	K(0.2044, -0.303, 0.397, -0.464, 26.4, -8.6, -2.7), -- raised high right
	K(0.2416, -0.204, 0.387, -0.557, 26.3, -8.7, 0.9),
	K(0.2788, -0.210, 0.332, -0.631, 24.8, -3.0, 1.5), -- strike
	K(0.3113, -0.344, 0.260, -0.770, 26.7, -18.9, 0.7),
	K(0.3377, -0.353, 0.214, -0.786, 25.4, -11.4, -3.0, 0, 0.000, -0.025, 0.000, 0.0, -20.0),
	K(0.364, -0.324, 0.149, -0.843, 28.5, -4.0, -0.3, 0, 0.000, -0.050, 0.000, 0.0, -40.0), -- contact (DI2 632.4)
	K(0.4109, -0.349, -0.083, -1.036, 40.4, -9.8, -11.1, 0, 0.000, -0.050, 0.000, 0.0, -20.0),
	K(0.4578, -0.358, -0.262, -1.268, 54.6, -17.9, -16.1, 0, 0.000, -0.050, 0.000),
	K(0.4928, -0.387, -0.404, -1.415, 66.0, -16.6, -26.2, 0, -0.350, -0.725, 0.150),
	K(0.5269, -0.418, -0.504, -1.582, 80.4, -18.3, -31.6, 0, -0.700, -1.400, 0.300), -- follow-through: the blade swings down through the cut and out the bottom
	K(0.5843, -0.346, -0.714, -1.636, 82.6, -20.0, -33.0, 0, -0.700, -1.400, 0.300),
	K(0.6417, -0.238, -0.992, -1.592, 76.3, -15.8, -37.1, 0, -0.700, -1.400, 0.300, 10.0, 0.0), -- held low
	K(0.6819, -0.089, -0.975, -1.268, 61.2, -8.6, -29.2, 0, -0.700, -1.400, 0.300, 10.0, 0.0),
	K(0.722, 0.051, -0.884, -0.923, 45.4, -3.6, -19.7, 0, -0.700, -1.400, 0.300, 10.0, 0.0),
	K(0.7622, 0.169, -0.721, -0.582, 29.0, -1.5, -9.3, 0, -0.700, -1.400, 0.300, 10.0, 0.0),
	K(0.8073, 0.255, -0.475, -0.220, 15.9, -1.6, -0.7, 0, -0.350, -0.700, 0.150, 5.0, 0.0),
	K(0.8524, 0.329, -0.203, 0.109, 4.5, -4.0, 10.5), -- recovery from below
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- a flat horizontal cut across the view, the blade laid on its side (the Firebreak's cleave path)
MeleeMoves.KatanaFlat = { -- authored in camera space (tools/anim/melee_clips/Tsukiyo.json, melee_author.py): flat cut right to left
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0201, 0.129, 0.059, -0.041, 4.9, 1.1, 10.0), -- anticipation
	K(0.0607, -0.082, 0.160, -0.148, 17.5, -16.9, 5.9),
	K(0.0832, -0.170, 0.326, -0.291, 27.3, -16.0, 0.4), -- drawn out right
	K(0.0872, -0.122, 0.255, -0.297, 25.5, -16.0, 1.4),
	K(0.107, -0.134, 0.161, -0.313, 23.0, -5.4, -0.9, 0, -0.050, 0.000, 0.000), -- accelerating
	K(0.1511, -0.105, 0.335, -0.204, 1.5, -7.0, 8.7, 0, -0.050, 0.000, 0.000),
	K(0.1752, -0.112, 0.459, -0.179, -10.4, -10.6, 12.4, 0, -0.025, 0.000, 0.000),
	K(0.2001, -0.110, 0.584, -0.190, -20.4, -14.7, 19.2), -- sweep
	K(0.2321, -0.458, 0.620, -0.278, -22.4, -46.9, 25.1, 0, 0.000, 0.000, 0.000, 0.0, 20.0),
	K(0.2501, -0.587, 0.587, -0.363, -14.1, -62.3, 39.3, 0, 0.000, 0.000, 0.000, 0.0, 30.0),
	K(0.2681, -0.672, 0.518, -0.453, 17.8, -72.8, 77.2, 0, 0.000, 0.000, 0.000, 0.0, 40.0),
	K(0.2841, -0.705, 0.427, -0.531, 63.7, -69.5, 128.0, 0, 0.000, 0.000, 0.000, 0.0, 50.0),
	K(0.3, -0.660, 0.326, -0.560, 77.2, -55.2, 146.9, 0, 0.000, 0.000, 0.000, 0.0, 60.0),
	K(0.335, -0.752, 0.319, -0.724, 97.0, -49.0, 179.4, 0, 0.000, 0.000, 0.000, 13.3, 60.0),
	K(0.369, -0.779, 0.296, -0.851, 102.6, -39.2, 198.1, 0, 0.000, 0.000, 0.000, 26.7, 60.0),
	K(0.403, -0.783, 0.267, -0.976, 103.9, -29.1, 213.9, 0, 0.000, 0.000, 0.000, 40.0, 60.0), -- contact: level across the centre
	K(0.4365, -0.624, 0.149, -0.851, 90.0, -17.6, 199.4, 0, 0.000, 0.000, 0.000, 30.0, 60.0),
	K(0.4699, -0.424, 0.092, -0.756, 79.9, -3.5, 188.6, 0, 0.000, 0.000, 0.000, 20.0, 60.0),
	K(0.5034, -0.205, 0.098, -0.706, 72.3, 12.0, 180.3, 0, 0.000, 0.000, 0.000, 10.0, 60.0),
	K(0.5315, -0.210, -0.037, -0.818, 73.7, 6.0, 171.5, 0, -0.050, -1.400, 0.300, 0.0, 60.0), -- out left
	K(0.5813, -0.206, -0.099, -0.815, 71.8, 11.4, 172.5, 0, -0.050, -1.400, 0.300, 0.0, 60.0),
	K(0.6311, -0.182, -0.161, -0.835, 67.5, 15.5, 180.1, 0, -0.050, -1.400, 0.300, 0.0, 60.0), -- held left, low
	K(0.6756, -0.125, -0.358, -0.896, 91.5, 8.9, 170.4, 0, -0.050, -1.400, 0.300, 0.0, 60.0),
	K(0.7201, -0.122, -0.459, -1.004, 114.0, -0.8, 164.2, 0, -0.050, -1.400, 0.300, 0.0, 60.0),
	K(0.7645, -0.161, -0.448, -1.113, 135.8, -12.1, 162.2, 0, -0.050, -1.400, 0.300, 0.0, 60.0),
	K(0.7996, -0.379, -0.368, -0.850, 130.9, -45.6, 156.8, 0, -0.038, -1.050, 0.225, 0.0, 45.0),
	K(0.8208, -0.431, -0.300, -0.681, 122.6, -63.0, 145.2, 0, -0.031, -0.875, 0.188, 0.0, 37.5),
	K(0.842, -0.423, -0.240, -0.490, 85.5, -75.8, 104.4, 0, -0.025, -0.700, 0.150, 0.0, 30.0),
	K(0.8637, -0.352, -0.200, -0.297, 24.3, -70.3, 38.8, 0, -0.019, -0.525, 0.113, 0.0, 22.5),
	K(0.8854, -0.223, -0.190, -0.124, 8.2, -54.1, 17.8, 0, -0.012, -0.350, 0.075, 0.0, 15.0),
	K(0.9225, 0.158, -0.234, 0.099, 7.7, -20.1, 11.2), -- recovery from below
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- one hand: a straight thrust, the left hand off the grip
MeleeMoves.KatanaThrust = { -- authored in camera space (tools/anim/melee_clips/Tsukiyo.json, melee_author.py): one-hand thrust
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0679, 0.077, 0.337, 0.027, -19.7, -2.0, 10.9),
	K(0.1358, 0.104, 0.690, -0.035, -38.8, -7.5, 20.5), -- drawn back
	K(0.1765, 0.115, 0.691, -0.034, -38.9, -7.5, 20.5),
	K(0.2172, 0.072, 0.676, -0.021, -37.0, -12.8, 20.9), -- held
	K(0.2579, -0.055, 0.655, 0.091, -39.4, -29.1, 20.3),
	K(0.311, 0.044, 0.747, 0.135, -55.2, -1.6, -0.6, 0, 0.000, 0.000, 0.000, 0.0, -20.0), -- contact: point driven in toward the crosshair
	K(0.3655, 0.044, 0.747, 0.135, -55.2, -1.7, -0.6, 0, 0.000, 0.000, 0.000, 0.0, -20.0),
	K(0.42, 0.043, 0.747, 0.135, -55.2, -1.7, -0.6), -- hold
	K(0.49, 0.079, 0.653, 0.018, -44.5, -3.4, 9.5),
	K(0.56, 0.131, 0.563, -0.122, -33.6, -3.2, 19.8),
	K(0.63, -0.051, 0.402, -0.264, -19.8, -11.7, 14.8),
	K(0.7, -0.203, 0.238, -0.472, -4.3, -20.2, 16.0), -- recovery
	K(0.85, -0.096, 0.123, -0.229, -2.8, -10.0, 8.1),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- TOMAHAWK: a quick overhead chop (the Firebreak's, shorter, the head in view all the way down), and a hook that
-- bites side-on, carries through to the left and pulls back toward you
MeleeMoves.HawkChop = { -- authored in camera space (tools/anim/melee_clips/Hawk.json, melee_author.py): DI2 axe (387 rest, 384.87 raised) + fire axe contact 607.48
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0281, 0.290, 0.110, -0.078, -1.2, 11.0, 18.4),
	K(0.0561, 0.538, 0.284, -0.194, -6.1, 21.1, 38.0),
	K(0.0842, 0.720, 0.505, -0.336, -14.9, 28.8, 60.0), -- anticipation
	K(0.102, 0.476, 0.651, -0.296, -12.6, 21.1, 70.1),
	K(0.1198, 0.279, 0.762, -0.323, -7.2, 21.7, 80.7),
	K(0.1419, 0.014, 0.738, -0.046, 6.0, 17.0, 86.6),
	K(0.164, -0.176, 0.702, 0.133, 20.2, 21.8, 90.8), -- wind-up: raised beside the head (DI2 384.87)
	K(0.1912, -0.217, 0.414, 0.055, 41.0, 17.8, 89.3),
	K(0.2184, -0.229, 0.155, -0.139, 62.6, 17.1, 84.1),
	K(0.2404, -0.280, 0.090, -0.096, 46.2, 13.0, 84.8),
	K(0.2624, -0.277, 0.039, -0.148, 32.0, 14.7, 78.7), -- strike
	K(0.2866, -0.423, -0.303, -0.073, 31.1, 1.2, 66.3),
	K(0.3109, -0.565, -0.633, -0.054, 30.3, -7.9, 50.3),
	K(0.3329, -0.700, -0.856, 0.005, 19.6, -14.4, 36.7),
	K(0.355, -0.811, -1.114, 0.007, 13.8, -15.8, 19.4), -- contact
	K(0.4075, -0.659, -1.213, 0.025, 13.1, -16.4, 18.0),
	K(0.46, -0.472, -1.457, -0.109, 10.4, -12.8, 13.3), -- follow-through low
	K(0.52, -0.209, -1.127, -0.116, 12.7, -8.2, 28.8),
	K(0.58, 0.062, -0.821, -0.176, 18.9, -0.3, 41.6),
	K(0.7, 0.392, -0.249, -0.237, 19.9, 4.0, 50.1), -- recovery
	K(0.74, 0.502, 0.019, -0.220, 2.4, 14.7, 51.0),
	K(0.78, 0.626, 0.238, -0.317, -12.8, 29.4, 54.6),
	K(0.86, 0.654, 0.492, -0.305, -19.7, 31.1, 61.1), -- settle
	K(0.9067, 0.501, 0.277, -0.166, -8.8, 23.2, 38.2),
	K(0.9533, 0.274, 0.106, -0.060, -2.3, 12.3, 18.2),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
MeleeMoves.HawkHook = { -- authored in camera space (tools/anim/melee_clips/Hawk.json, melee_author.py): side hook right to left
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0546, 0.333, 0.294, -0.105, 2.9, 22.8, -3.1),
	K(0.1093, 0.611, 0.585, -0.283, 8.5, 45.3, -8.8), -- drawn back right
	K(0.1473, 0.535, 0.571, -0.348, 2.2, 28.8, 11.7),
	K(0.1837, 0.555, 0.594, -0.501, -11.7, 38.4, 34.6), -- accelerating
	K(0.2096, 0.419, 0.599, -0.358, -16.6, 29.6, 50.4),
	K(0.2355, 0.295, 0.554, -0.272, -14.5, 26.9, 65.4),
	K(0.2678, 0.135, 0.497, -0.214, -8.0, 18.4, 80.4),
	K(0.3, 0.037, 0.405, -0.235, 0.7, 21.4, 95.8), -- contact: across the centre
	K(0.325, -0.072, 0.254, -0.214, 9.1, 20.8, 104.1),
	K(0.35, -0.115, 0.119, -0.274, 15.7, 29.0, 110.7),
	K(0.375, -0.180, -0.018, -0.163, 27.1, 32.7, 114.5),
	K(0.4, -0.197, -0.112, -0.138, 37.3, 43.2, 113.3), -- carried left
	K(0.475, -0.077, -0.066, -0.252, 20.8, 30.1, 108.4),
	K(0.55, 0.084, -0.051, -0.286, 16.2, 19.6, 93.8), -- pulled back
	K(0.65, 0.272, 0.015, -0.258, 20.7, 14.2, 72.4),
	K(0.75, 0.407, 0.114, -0.272, 21.2, 7.2, 57.8), -- recovery
	K(0.8333, 0.267, 0.058, -0.164, 12.7, 0.8, 39.8),
	K(0.9167, 0.137, 0.004, -0.088, 6.8, -0.3, 19.7),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- TRENCH KNIFE: a straight stab and a punch that turns the knuckle guard into the face, both up through the crosshair
MeleeMoves.KnuckleStab = { -- authored in camera space (tools/anim/melee_clips/Knuckler.json, melee_author.py): DI2 hunting knife (268.6 rest, 272.8 contact)
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0741, -0.360, -0.263, -0.009, -6.4, -2.5, -12.6), -- cocked back
	K(0.105, -0.381, -0.280, -0.018, -6.0, -2.6, -12.5),
	K(0.158, -0.246, -0.354, -0.076, -0.4, 16.0, -18.3), -- held
	K(0.203, -0.052, -0.165, -0.135, 14.9, 14.1, -13.9),
	K(0.2498, 0.069, -0.001, -0.260, 30.5, 13.5, -8.6), -- drive
	K(0.2794, 0.082, 0.066, -0.383, 40.2, 14.0, -4.9),
	K(0.31, 0.156, 0.170, -0.496, 50.1, 15.3, -1.1), -- contact (DI2 272.8)
	K(0.365, 0.156, 0.170, -0.497, 50.1, 15.3, -1.1),
	K(0.42, 0.157, 0.170, -0.497, 50.1, 15.3, -1.1), -- hold
	K(0.49, 0.056, 0.091, -0.341, 36.5, 10.1, -1.0),
	K(0.56, -0.092, 0.031, -0.222, 25.3, 4.2, -7.2),
	K(0.7, -0.183, 0.028, -0.022, 2.1, 1.4, -12.4), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
MeleeMoves.KnucklePunch = { -- authored in camera space (tools/anim/melee_clips/Knuckler.json, melee_author.py): guard punch
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.12, -0.379, -0.292, 0.020, -6.3, -2.6, -12.6), -- cocked low
	K(0.17, -0.400, -0.309, 0.011, -5.9, -2.6, -12.5),
	K(0.22, -0.265, -0.383, -0.046, -0.3, 16.0, -18.2), -- held
	K(0.25, -0.218, -0.109, -0.045, 3.2, 15.5, -17.4),
	K(0.28, 0.046, 0.225, 0.010, 6.8, 15.0, -16.4), -- drive
	K(0.3065, -0.076, 0.399, 0.006, 5.3, 16.6, -17.4),
	K(0.333, -0.010, 0.616, 0.066, 3.0, 15.5, -17.4), -- contact: knuckle guard forward, blade leaning up-left
	K(0.3815, -0.029, 0.613, 0.058, 3.5, 15.5, -17.3),
	K(0.43, -0.048, 0.609, 0.050, 4.0, 15.5, -17.2), -- hold
	K(0.565, -0.057, 0.290, -0.011, 4.9, 15.4, -17.0),
	K(0.7, -0.066, -0.007, -0.067, 5.7, 15.4, -16.8), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- Hermite through the keys with monotone tangents (Fritsch-Carlson style, per axis): a key where an axis turns
-- round stops dead, otherwise the harmonic mean of the two slopes, so a fast strike never swings past its keys
-- (overshoot / settle are keys of their own). Still at both ends.
local function mono(d0, d1)
	if d0 * d1 <= 0 then
		return 0
	end
	return 2 * d0 * d1 / (d0 + d1)
end
local function tangent(keys, i, field)
	local a, k, b = keys[i - 1], keys[i], keys[i + 1]
	if not a or not b then
		return Vector3.zero
	end
	local d0 = (k[field] - a[field]) / (k.u - a.u)
	local d1 = (b[field] - k[field]) / (b.u - k.u)
	return Vector3.new(mono(d0.X, d1.X), mono(d0.Y, d1.Y), mono(d0.Z, d1.Z))
end

function MeleeMoves.sample(keys, u: number): (Vector3, Vector3)
	u = math.clamp(u, 0, 1)
	for i = 2, #keys do
		local a, b = keys[i - 1], keys[i]
		if u <= b.u then
			local h = b.u - a.u
			local t = h > 0 and (u - a.u) / h or 1
			local t2, t3 = t * t, t * t * t
			local h00, h10, h01, h11 = 2 * t3 - 3 * t2 + 1, t3 - 2 * t2 + t, -2 * t3 + 3 * t2, t3 - t2
			local p = a.p * h00 + tangent(keys, i - 1, "p") * (h10 * h) + b.p * h01 + tangent(keys, i, "p") * (h11 * h)
			local r = a.r * h00 + tangent(keys, i - 1, "r") * (h10 * h) + b.r * h01 + tangent(keys, i, "r") * (h11 * h)
			local tw = a.t * h00 + tangent(keys, i - 1, "t") * (h10 * h) + b.t * h01 + tangent(keys, i, "t") * (h11 * h)
			local l = a.l * h00 + tangent(keys, i - 1, "l") * (h10 * h) + b.l * h01 + tangent(keys, i, "l") * (h11 * h)
			return p, r, tw.X, l, tw.Y, tw.Z
		end
	end
	local last = keys[#keys]
	return last.p, last.r, last.t.X, last.l, last.t.Y, last.t.Z
end

MeleeMoves.twist = 0 -- the current swing's twist about the haft (deg), read by Viewmodel
MeleeMoves.flex = 0 -- the current swing's wrist bend (deg, about the fist's X), read by Viewmodel
MeleeMoves.flexY = 0 -- and about the fist's Y (deg; mirrored swings flip it)

-- Viewmodel action pose: arg = { keys, side }
function MeleeMoves.pose(u: number, arg)
	local p, r, tw, l, wf, wy = MeleeMoves.sample(arg.keys, u)
	local side = arg.side or 1
	MeleeMoves.twist = tw * side
	MeleeMoves.flex = wf
	MeleeMoves.flexY = wy * side
	local grip = CFrame.new(p.X * side, p.Y, p.Z) * CFrame.Angles(rad(r.X), rad(r.Y * side), rad(r.Z * side))
	return grip, CFrame.new(l.X * side, l.Y, l.Z), 0, false, false -- left = the simple fist's shift (Viewmodel)
end

-- Studio tuning: LocalPlayer attr DevKeys = "Name|u,px,py,pz,rx,ry,rz[,tw[,lx,ly,lz[,wf[,wy]]]]];..." replaces that move live (with DevPoseU
-- freezing a swing at one u, a pose can be shaped without restarting Play)
local RunService = game:GetService("RunService")
if RunService:IsStudio() and RunService:IsClient() then
	local player = game:GetService("Players").LocalPlayer
	player:GetAttributeChangedSignal("DevKeys"):Connect(function()
		local s = player:GetAttribute("DevKeys")
		if type(s) ~= "string" then
			return
		end
		local name, body = s:match("^(%w+)|(.+)$")
		if not name then
			return
		end
		local keys = {}
		for row in body:gmatch("[^;]+") do
			local n = {}
			for v in row:gmatch("[^,]+") do
				table.insert(n, tonumber(v) or 0)
			end
			table.insert(keys, K(n[1], n[2], n[3], n[4], n[5], n[6], n[7], n[8], n[9], n[10], n[11], n[12], n[13]))
		end
		MeleeMoves[name] = keys
	end)
end

return MeleeMoves
