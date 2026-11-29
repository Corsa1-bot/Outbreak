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
MeleeMoves.AxeOverhead = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): vertical overhead chop: the head lifted high above the crosshair, straight down through it, out the bottom (user 2026-11-29: more swing angles than just from the right)
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0967, 0.209, 0.260, -0.015, -9.3, 3.8, 14.8), -- anticipation
	K(0.179, 0.020, 0.570, -0.136, -24.4, 3.2, 28.3),
	K(0.2612, -0.382, 0.793, -0.171, -35.3, -4.0, 38.1), -- lifting
	K(0.3144, -0.587, 0.882, -0.258, -39.7, -7.6, 41.7),
	K(0.3676, -0.793, 0.958, -0.332, -43.9, -10.8, 44.7), -- wind-up: head high above the crosshair
	K(0.3918, -0.726, 0.737, -0.279, -32.0, -21.3, 47.6),
	K(0.416, -0.519, 0.592, -0.294, -31.6, -21.0, 47.2), -- strike straight down
	K(0.4354, -0.429, 0.424, -0.170, -30.5, -19.8, 45.7),
	K(0.4527, -0.414, 0.234, -0.162, -20.0, -31.8, 47.2),
	K(0.47, -0.318, 0.005, -0.189, -2.6, -38.2, 56.8), -- contact through the crosshair
	K(0.515, 0.602, -0.524, 0.171, -2.9, -38.0, 56.6),
	K(0.56, 1.262, -1.018, 0.654, -3.0, -38.0, 56.6), -- follow-through below the screen
	K(0.64, 1.066, -0.818, 0.497, -12.2, -24.7, 37.1),
	K(0.72, 0.776, -0.681, 0.333, -10.8, -18.0, 27.5), -- recovery rising from below
	K(0.795, 0.386, -0.262, 0.149, -9.8, -12.1, 21.7),
	K(0.87, -0.158, 0.078, -0.021, -3.6, -20.5, 17.8), -- settle
	K(0.935, -0.087, 0.064, 0.007, -4.9, -10.5, 7.2),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- a flat cleave: laid over on its side, swept from the right across to the left
MeleeMoves.AxeCleave = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): diagonal chop off the right shoulder (the overhead lower and from the side), down-left through the centre and out the bottom (user 2026-11-29: the level sweep left read as a weird left motion)
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.075, -0.170, 0.143, 0.059, 3.7, 0.1, 0.3), -- anticipation
	K(0.1391, -0.266, 0.425, 0.048, 1.5, -0.7, 3.2),
	K(0.2032, -0.174, 0.787, -0.048, -0.9, 5.0, 5.5), -- drawn back to the right shoulder
	K(0.2449, -0.320, 0.906, 0.002, 4.9, 5.2, -1.2),
	K(0.2867, -0.485, 0.989, 0.059, 10.0, 4.9, -7.1), -- wind-up: haft across the right shoulder
	K(0.3052, -0.311, 0.601, -0.077, 7.4, 6.2, -3.9),
	K(0.3315, -0.226, 0.074, -0.142, 4.1, 25.9, -0.2), -- strike
	K(0.3586, -0.420, -0.099, -0.049, 0.5, 5.6, -1.1),
	K(0.3856, -0.608, -0.317, -0.065, 2.8, -14.7, 2.3),
	K(0.4028, -0.661, -0.506, -0.143, -0.9, -27.4, 1.8),
	K(0.42, -0.676, -0.769, -0.281, 4.2, -39.7, 6.7), -- contact: chopping down-left through the centre
	K(0.469, 0.254, -1.377, -0.085, 1.5, -29.9, 12.5),
	K(0.518, 0.965, -1.854, 0.277, -4.5, -21.0, 20.0), -- follow-through below the screen
	K(0.606, 1.005, -1.495, 0.220, -7.6, -16.8, 21.9),
	K(0.694, 0.612, -0.974, 0.246, -8.8, -17.1, 23.8), -- recovery rising from the bottom left
	K(0.776, 0.178, -0.346, 0.099, -7.9, -16.7, 22.2),
	K(0.858, -0.286, 0.226, -0.041, -5.2, -21.0, 21.3), -- settle
	K(0.929, -0.149, 0.139, -0.003, -6.0, -10.7, 8.9),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- one hand: a short, quick chop off the wrist (hand and forearm kept in view)
MeleeMoves.AxeJab = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): backhand: drawn across to the lower left, the head rising left-to-right through the target and out past the right edge (user 2026-11-29)
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0346, -0.003, 0.053, 0.036, -11.7, -7.4, 15.5),
	K(0.0696, -0.061, 0.099, 0.032, -19.8, -17.9, 30.8),
	K(0.1048, -0.159, 0.119, -0.010, -24.1, -29.7, 46.8),
	K(0.1401, -0.245, 0.099, -0.074, -22.1, -38.3, 67.9), -- drawn across to the left, head up
	K(0.1613, -0.212, 0.037, -0.090, -13.8, -36.4, 61.8),
	K(0.1825, -0.219, 0.069, -0.088, -15.6, -30.1, 49.5), -- accelerating
	K(0.2097, -0.217, 0.110, -0.076, -15.1, -25.9, 33.6),
	K(0.2368, -0.179, 0.105, -0.090, -7.4, -18.8, 23.1),
	K(0.2584, -0.351, 0.148, -0.033, -5.5, -18.0, 10.6),
	K(0.28, -0.501, 0.149, -0.013, 2.8, -16.8, 2.5), -- contact: head rising left to right
	K(0.34, -0.338, 0.670, 0.044, 3.9, -17.0, 0.1),
	K(0.4, -0.413, 1.021, 0.238, 5.0, -12.3, -1.9), -- follow-through out past the right edge
	K(0.525, -0.118, 0.864, 0.206, 3.8, -17.8, 0.3),
	K(0.65, -0.261, 0.424, 0.340, 2.4, -17.1, 3.3), -- recovery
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
	K(0.0267, 0.404, -0.008, -0.121, -2.9, 13.6, 14.7),
	K(0.0534, 0.769, 0.032, -0.294, -9.8, 25.9, 31.4), -- anticipation
	K(0.0825, 0.349, 0.687, -0.200, -25.9, 25.2, 54.7),
	K(0.1103, 0.116, 0.744, -0.048, -12.4, 10.6, 57.8),
	K(0.138, -0.084, 0.747, 0.030, 3.8, 1.4, 65.5),
	K(0.1658, -0.227, 0.713, 0.029, 22.7, -1.1, 73.7), -- wind-up: raised beside the head (DI2 384.87)
	K(0.1886, -0.210, 0.358, -0.345, 38.7, -6.7, 77.0),
	K(0.221, -0.212, 0.419, -0.192, 15.6, -4.0, 67.9),
	K(0.2533, -0.120, 0.440, -0.167, -2.8, 8.8, 59.4), -- strike
	K(0.2788, -0.347, 0.124, -0.180, -2.0, 6.3, 40.4),
	K(0.3042, -0.571, -0.219, -0.244, 3.8, 7.4, 21.6),
	K(0.3296, -0.945, -0.482, -0.230, 3.8, -4.1, 6.5),
	K(0.355, -1.327, -0.728, -0.282, 4.8, -15.4, -8.6), -- contact
	K(0.4075, -1.238, -0.882, -0.230, 4.4, -15.7, -10.2),
	K(0.46, -1.182, -1.188, -0.335, 3.6, -16.4, -13.4), -- follow-through low
	K(0.52, -0.831, -0.959, -0.268, 3.8, -15.1, 2.7),
	K(0.58, -0.478, -0.770, -0.252, 10.7, -12.9, 19.0),
	K(0.7, 0.055, -0.371, -0.208, 11.8, -9.8, 28.2), -- recovery
	K(0.74, 0.217, -0.188, -0.172, 2.0, 2.3, 26.6),
	K(0.78, 0.401, -0.062, -0.218, -2.2, 17.2, 26.5),
	K(0.86, 0.526, 0.159, -0.189, -6.8, 21.7, 31.1), -- settle
	K(0.93, 0.279, 0.056, -0.076, -1.8, 11.3, 14.9),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
MeleeMoves.HawkHook = { -- authored in camera space (tools/anim/melee_clips/Hawk.json, melee_author.py): side hook right to left
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0566, 0.245, 0.154, -0.051, 6.0, 9.0, -13.3),
	K(0.1131, 0.459, 0.296, -0.123, 16.0, 15.8, -27.9), -- drawn back right
	K(0.1509, 0.504, 0.268, -0.280, 10.7, 16.1, -13.7),
	K(0.1886, 0.441, 0.296, -0.261, 2.7, 30.7, 3.7), -- accelerating
	K(0.2131, 0.373, 0.345, -0.238, -8.2, 26.3, 20.3),
	K(0.2377, 0.302, 0.350, -0.267, -10.9, 23.5, 36.5),
	K(0.2688, 0.132, 0.357, -0.236, -11.3, 11.6, 52.2),
	K(0.3, 0.010, 0.300, -0.266, -4.3, 8.4, 69.1), -- contact: across the centre
	K(0.3342, -0.158, 0.160, -0.182, 12.5, 0.4, 78.9),
	K(0.3686, -0.253, 0.001, -0.180, 31.3, 0.9, 89.4),
	K(0.4028, -0.280, -0.144, -0.255, 50.5, 8.0, 94.8),
	K(0.4487, -0.448, -0.189, -0.282, 47.1, 16.8, 102.1), -- carried left
	K(0.5177, -0.355, -0.128, -0.289, 30.4, 4.9, 94.4),
	K(0.5866, -0.277, -0.248, -0.272, 43.4, -5.3, 81.2), -- pulled back
	K(0.6325, -0.188, -0.168, -0.233, 30.3, -11.5, 70.5),
	K(0.6784, -0.015, -0.120, -0.261, 20.7, -8.5, 55.3),
	K(0.7703, 0.219, -0.037, -0.224, 12.9, -7.9, 36.6), -- recovery
	K(0.8852, 0.105, -0.017, -0.108, 4.8, -5.3, 18.0),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- TRENCH KNIFE: a straight stab and a punch that turns the knuckle guard into the face, both up through the crosshair
MeleeMoves.KnuckleStab = { -- authored in camera space (tools/anim/melee_clips/Knuckler.json, melee_author.py): DI2 hunting knife (268.6 rest, 272.8 contact)
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0632, -0.275, -0.291, -0.028, -4.0, 7.3, -15.4), -- cocked back
	K(0.0896, -0.300, -0.307, -0.035, -3.7, 6.8, -15.2),
	K(0.116, -0.321, -0.324, -0.044, -3.2, 6.8, -15.1), -- held
	K(0.1629, -0.172, -0.142, -0.088, 11.9, -0.1, -9.7),
	K(0.2165, 0.030, -0.002, -0.241, 29.8, 8.8, -7.2), -- drive
	K(0.249, 0.082, 0.066, -0.383, 40.2, 14.0, -4.9),
	K(0.31, -0.010, 0.134, -0.461, 50.6, -4.1, 4.1), -- contact (DI2 272.8)
	K(0.365, -0.010, 0.134, -0.461, 50.6, -4.0, 4.1),
	K(0.42, 0.043, 0.142, -0.467, 50.3, 1.9, 2.5), -- hold
	K(0.49, -0.046, 0.078, -0.315, 36.6, -1.7, 2.1),
	K(0.56, -0.181, 0.037, -0.201, 24.3, -5.9, -4.5),
	K(0.7, -0.256, 0.047, -0.011, 0.4, -6.9, -10.2), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
MeleeMoves.KnucklePunch = { -- authored in camera space (tools/anim/melee_clips/Knuckler.json, melee_author.py): guard punch
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.12, -0.266, -0.330, -0.009, -2.9, 10.6, -16.5), -- cocked low
	K(0.17, -0.280, -0.350, -0.020, -2.2, 11.4, -16.7),
	K(0.22, -0.265, -0.383, -0.046, -0.3, 16.0, -18.2), -- held
	K(0.25, -0.218, -0.109, -0.045, 3.2, 15.5, -17.4),
	K(0.28, 0.046, 0.225, 0.010, 6.8, 15.0, -16.4), -- drive
	K(0.3065, -0.086, 0.402, 0.012, 4.8, 15.3, -16.9),
	K(0.333, -0.010, 0.616, 0.066, 3.0, 15.5, -17.4), -- contact: knuckle guard forward, blade leaning up-left
	K(0.3815, -0.029, 0.613, 0.058, 3.5, 15.5, -17.3),
	K(0.43, -0.048, 0.609, 0.050, 4.0, 15.5, -17.2), -- hold
	K(0.565, -0.057, 0.290, -0.011, 4.9, 15.4, -17.0),
	K(0.7, -0.085, -0.001, -0.058, 5.0, 13.1, -16.0), -- recovery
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
