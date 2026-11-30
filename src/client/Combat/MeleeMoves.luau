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
MeleeMoves.AxeOverhead = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): the user's video (oxlSfnAg40M ~2.0-3.0 s / 6.0-7.0 s): a dip, the axe lifted and cocked over the right shoulder, held, a fast chop straight down through the crosshair, the follow-through held below the screen (the weight), a slow recovery up the right edge
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.1, 0.333, -0.400, 0.302, -1.5, -0.1, -1.3), -- anticipation: a small sink
	K(0.17, 0.237, -0.227, 0.153, -0.7, -0.1, -1.7),
	K(0.24, 0.140, -0.055, 0.004, -0.0, -0.2, -2.1), -- lifting
	K(0.29, -0.013, -0.017, -0.185, 0.3, 9.8, -2.1),
	K(0.34, -0.037, 0.056, -0.319, 0.3, 9.7, -2.1), -- cocked over the right shoulder
	K(0.36, -0.012, 0.046, -0.305, -1.0, 9.8, -1.4),
	K(0.38, -0.054, 0.013, -0.304, -2.2, 14.8, -0.8), -- held: the weight creeps back
	K(0.405, 0.115, 0.015, -0.378, -11.5, 14.8, 0.7),
	K(0.43, 0.127, 0.064, -0.466, -26.7, 13.3, 10.3), -- strike straight down
	K(0.45, 0.090, -0.084, -0.479, -26.6, 13.3, 10.2),
	K(0.47, 0.053, -0.223, -0.490, -26.3, 13.4, 10.1), -- contact through the crosshair
	K(0.51, 0.010, -0.706, -0.346, -21.6, -1.1, 8.9),
	K(0.55, 0.017, -1.106, -0.243, -18.6, -0.7, 7.5), -- follow-through below the screen
	K(0.605, 0.040, -1.166, -0.234, -7.5, 5.2, 1.9),
	K(0.66, 0.142, -1.425, -0.215, 2.6, -5.0, -3.7), -- held below: the weight
	K(0.73, 0.211, -1.082, -0.022, 1.2, -5.0, -2.8),
	K(0.8, 0.249, -0.730, 0.133, 1.2, -0.0, -2.7), -- recovery rising up the right
	K(0.86, 0.166, -0.469, 0.111, -2.6, 10.1, -0.6),
	K(0.92, 0.404, -0.326, 0.234, -5.7, 10.0, 0.9), -- settle
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- a flat cleave: laid over on its side, swept from the right across to the left
MeleeMoves.AxeCleave = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): the user's video (oxlSfnAg40M ~10.9-11.5 s / 20.4-21.0 s): the haft stands up, tips back right, whips across right to left through the crosshair and is held laid out to the left, then rises back
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0794, 0.197, -0.320, 0.206, -2.3, 10.0, -0.8), -- anticipation: a small sink
	K(0.1271, 0.183, -0.188, 0.140, -6.0, 10.0, 1.0),
	K(0.1747, 0.110, -0.047, 0.083, -9.5, 4.9, 2.8), -- stood up
	K(0.2144, 0.099, -0.131, 0.039, 2.0, 4.9, -3.0),
	K(0.2541, 0.061, -0.207, -0.060, 14.2, 8.6, -9.1), -- wind-up: tipped back right
	K(0.283, 0.284, -0.101, 0.069, -6.9, 10.0, 1.5),
	K(0.3097, 0.458, -0.015, 0.035, -22.6, 23.8, 5.0),
	K(0.3364, 0.629, 0.061, -0.083, -41.9, 35.5, 16.3), -- strike
	K(0.3576, 0.490, 0.034, -0.000, -42.2, 19.8, 12.4),
	K(0.3788, 0.363, -0.007, 0.026, -42.6, 4.1, 16.5),
	K(0.3994, 0.404, -0.050, -0.076, -50.9, 17.3, 14.9),
	K(0.42, 0.462, -0.117, -0.225, -60.6, 30.1, 21.7), -- contact: across the crosshair right to left
	K(0.4434, 0.178, 0.018, -0.226, -63.2, 13.0, 17.7),
	K(0.4669, -0.096, 0.124, -0.291, -66.1, -4.2, 22.0),
	K(0.5005, -0.167, 0.034, -0.469, -73.4, -23.6, 24.9), -- follow-through laid out left, the fist down past the bottom edge
	K(0.551, -0.188, 0.008, -0.516, -74.1, -23.9, 25.0),
	K(0.5776, -0.396, -0.101, -0.479, -66.1, -42.9, 26.7),
	K(0.6037, -0.540, -0.268, -0.459, -48.5, -59.8, 40.9),
	K(0.6303, -0.592, -0.474, -0.436, -5.0, -67.1, 81.5), -- held left: the weight
	K(0.6724, -0.370, -0.660, -0.267, -3.5, -65.4, 59.0),
	K(0.7027, -0.275, -0.530, -0.160, -30.2, -50.7, 24.3),
	K(0.734, -0.083, -0.497, -0.043, -31.5, -29.0, 13.4),
	K(0.7644, 0.154, -0.553, 0.021, -24.9, -7.1, 10.9), -- recovery: the haft rises
	K(0.8065, 0.226, -0.542, 0.120, -15.0, -5.6, 6.0),
	K(0.8485, 0.200, -0.443, 0.139, -6.9, 4.9, 1.5), -- recovery
	K(0.8906, 0.195, -0.354, 0.127, -6.4, 9.9, 1.2),
	K(0.9327, 0.298, -0.307, 0.234, -5.6, -0.0, 0.9), -- settle
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- one hand: a short, quick chop off the wrist (hand and forearm kept in view)
MeleeMoves.AxeJab = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): backhand (the light third swing): drawn across to the lower left, the head rising left to right through the target and out past the right edge
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0358, 0.050, -0.064, -0.035, -19.5, 2.1, 3.9),
	K(0.0708, 0.100, -0.122, -0.154, -37.7, 2.3, 11.4),
	K(0.1061, 0.120, -0.188, -0.346, -56.4, 0.6, 17.3), -- drawn across to the lower left (the fist below the edge), head up
	K(0.1381, -0.004, -0.261, -0.279, -39.6, -4.7, 16.3),
	K(0.1635, -0.014, -0.354, -0.286, -27.0, -1.7, 11.3), -- accelerating
	K(0.1896, -0.025, -0.456, -0.282, -16.0, -2.5, 2.4),
	K(0.2156, -0.016, -0.567, -0.326, -2.2, -4.4, -0.9),
	K(0.2478, -0.080, -0.628, -0.401, 10.8, -0.4, -11.9, 0, -0.050, 0.000, 0.000),
	K(0.28, -0.135, -0.681, -0.541, 28.0, 0.8, -16.7, 0, -0.100, 0.000, 0.000), -- contact: head rising left to right
	K(0.34, 0.011, -0.562, -0.293, 30.1, -5.1, -18.7, 0, -0.100, 0.000, 0.000),
	K(0.4, 0.059, -0.445, -0.103, 34.9, -1.6, -20.3, 0, -0.065, 0.045, 0.000), -- follow-through out past the right edge
	K(0.525, 0.297, -0.360, 0.109, 16.7, 3.4, -10.7, 0, -0.065, 0.045, 0.000),
	K(0.65, 0.217, -0.241, 0.133, 1.2, 10.2, -2.5), -- recovery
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
	K(0.0292, 0.179, -0.002, -0.013, -5.4, 14.7, -3.9),
	K(0.0583, 0.387, -0.036, -0.094, -7.9, 30.8, -2.2), -- anticipation
	K(0.1, 0.248, 0.414, -0.293, -34.5, 29.6, 15.1),
	K(0.1436, 0.099, 0.879, -0.582, -56.9, 17.4, 29.2), -- wind-up: raised beside the head (DI2 384.87)
	K(0.1608, 0.080, 0.702, -0.571, -54.6, 18.8, 27.9),
	K(0.1779, 0.067, 0.492, -0.553, -50.9, 22.9, 22.2), -- strike
	K(0.2115, -0.005, 0.166, -0.589, -33.5, 31.8, 8.2),
	K(0.2451, -0.135, -0.153, -0.668, -12.7, 36.2, -9.5),
	K(0.2817, -0.376, -0.305, -0.653, -3.1, 17.6, -13.5),
	K(0.3184, -0.624, -0.455, -0.714, 4.7, -1.3, -14.3),
	K(0.355, -0.856, -0.595, -0.849, 12.7, -20.2, -12.5), -- contact
	K(0.3975, -0.582, -0.746, -0.750, 11.2, 3.3, -15.9),
	K(0.4401, -0.296, -0.907, -0.769, 13.0, 26.9, -16.3),
	K(0.4897, -0.168, -0.864, -0.512, -7.0, 31.3, -3.0), -- follow-through below the screen
	K(0.6031, 0.073, -0.620, -0.380, -7.0, 27.3, -1.9),
	K(0.7165, 0.222, -0.236, -0.240, -3.9, 31.8, -8.3), -- recovery
	K(0.7921, 0.279, -0.127, -0.160, -4.0, 28.2, -4.3),
	K(0.8677, 0.270, -0.026, -0.075, -3.1, 23.8, -3.9), -- settle
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
MeleeMoves.HawkHook = { -- authored in camera space (tools/anim/melee_clips/Hawk.json, melee_author.py): side hook right to left
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.06, 0.065, -0.065, -0.100, 12.0, 7.1, -16.8),
	K(0.12, 0.137, -0.139, -0.288, 31.6, 11.2, -27.6), -- drawn back right
	K(0.16, 0.142, -0.119, -0.349, 24.6, 26.0, -24.4),
	K(0.2, 0.214, -0.024, -0.369, 7.4, 36.4, -17.4), -- accelerating
	K(0.225, 0.222, 0.035, -0.331, -8.5, 36.4, -9.3),
	K(0.25, 0.214, 0.109, -0.320, -24.2, 34.5, -1.6),
	K(0.3, 0.205, 0.178, -0.464, -47.3, 38.5, 19.4), -- contact: across the centre
	K(0.35, 0.091, 0.163, -0.484, -55.2, 19.2, 25.0),
	K(0.4, -0.038, 0.114, -0.551, -60.1, 12.2, 31.9), -- carried left, the fist down past the bottom edge
	K(0.475, 0.077, -0.012, -0.441, -43.7, 18.9, 23.3),
	K(0.55, 0.067, -0.110, -0.361, -23.1, 27.7, 8.8), -- pulled back
	K(0.65, 0.237, -0.154, -0.281, -12.0, 31.3, -2.6),
	K(0.75, 0.296, -0.098, -0.188, -2.7, 30.7, -5.9), -- recovery
	K(0.875, 0.133, -0.031, -0.060, -3.3, 14.6, -5.5),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- TRENCH KNIFE: a straight stab and a punch that turns the knuckle guard into the face, both up through the crosshair
MeleeMoves.KarambitSlash = { -- authored in camera space (tools/anim/melee_clips/Karambit.json, melee_author.py): the user's karambit video + flair (user 2026-11-30 'fancy move set'): a wrist flick up, cocked high right, a fast diagonal cut down-left through the centre, a small back-flick, back
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.033, -0.032, -0.184, -0.217, 18.0, -2.6, 1.3),
	K(0.0658, -0.057, -0.319, -0.482, 36.1, -4.6, 2.6),
	K(0.099, -0.066, -0.392, -0.772, 54.4, -6.0, 5.8), -- flick up
	K(0.1122, -0.030, -0.399, -0.911, 51.8, 0.6, 4.1),
	K(0.1145, -0.007, -0.374, -1.022, 51.0, -0.4, 4.0), -- cocked high right
	K(0.1462, -0.101, -0.164, -0.627, 34.4, -6.0, 2.9),
	K(0.1749, -0.031, -0.005, -0.425, 21.6, 3.4, 3.2),
	K(0.2039, 0.050, 0.191, -0.259, 8.1, 12.0, 7.1), -- strike
	K(0.2299, -0.119, 0.249, -0.111, 3.8, 0.2, 0.6),
	K(0.2559, -0.264, 0.350, 0.013, -2.4, -12.7, 0.8),
	K(0.283, -0.139, 0.462, 0.115, -9.7, 0.2, -1.7),
	K(0.31, 0.012, 0.591, 0.179, -18.1, 12.2, 2.5), -- contact: diagonal through the centre
	K(0.348, -0.200, 0.657, 0.324, -23.3, 1.0, -4.3),
	K(0.3861, -0.385, 0.755, 0.428, -31.0, -11.2, -4.4),
	K(0.4305, -0.405, 0.879, 0.514, -41.3, -3.9, -17.0),
	K(0.4749, -0.396, 0.998, 0.582, -49.7, 5.3, -28.1), -- follow-through low left
	K(0.54, -0.412, 0.731, 0.570, -29.7, -5.0, -18.1),
	K(0.6021, -0.394, 0.455, 0.461, -7.5, -11.2, -9.5),
	K(0.6654, -0.308, 0.225, 0.270, 15.6, -13.1, 3.3),
	K(0.7112, -0.280, 0.072, 0.051, 31.7, -7.5, 2.0),
	K(0.7561, -0.242, -0.026, -0.194, 48.0, -2.5, 3.7), -- back-flick
	K(0.813, -0.191, -0.126, -0.172, 37.0, -7.4, 5.7),
	K(0.8699, -0.159, -0.222, -0.174, 26.7, -7.3, 5.2), -- recovery
	K(0.935, -0.090, -0.125, -0.075, 13.3, -3.8, 1.1),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

MeleeMoves.KarambitStab = { -- authored in camera space (tools/anim/melee_clips/Karambit.json, melee_author.py): the user's karambit video (~26.2-27.4 s) + flair: drawn back, a short feint, pulled back, the real drive into the centre, held, back
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0263, -0.042, -0.295, -0.158, 14.0, -4.6, 1.0),
	K(0.053, -0.064, -0.560, -0.346, 28.3, -8.9, 5.1), -- drawn back low right
	K(0.072, -0.142, -0.326, -0.208, 17.7, -8.9, 1.3),
	K(0.1001, -0.202, -0.005, -0.041, 2.1, -9.8, 2.1), -- feint
	K(0.1223, -0.179, -0.279, -0.183, 14.0, -6.6, 1.3),
	K(0.137, -0.126, -0.439, -0.280, 22.1, -8.4, 1.8), -- pulled back
	K(0.1645, -0.202, -0.075, -0.098, 7.9, -14.3, 2.1),
	K(0.1979, -0.117, 0.170, 0.006, -6.1, -1.8, -1.4),
	K(0.2313, -0.003, 0.435, 0.050, -20.4, 10.2, 1.6), -- drive
	K(0.2546, -0.176, 0.469, 0.089, -21.2, -1.5, -4.2),
	K(0.278, -0.324, 0.523, 0.097, -23.8, -14.2, -3.4),
	K(0.304, -0.232, 0.526, 0.102, -22.5, -0.7, -8.6),
	K(0.33, -0.147, 0.511, 0.086, -19.9, 12.6, -14.1), -- contact: into the centre
	K(0.39, -0.334, 0.534, 0.108, -22.4, -6.9, -16.8),
	K(0.45, -0.302, 0.492, 0.106, -19.6, -7.5, -16.4), -- held
	K(0.5125, -0.294, 0.263, 0.044, -6.0, -11.2, -7.3),
	K(0.575, -0.261, 0.053, -0.048, 8.2, -12.7, 2.4),
	K(0.7, -0.164, -0.178, -0.173, 22.2, -11.1, 4.2), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

MeleeMoves.KnifeSwing1 = { -- authored in camera space (tools/anim/melee_clips/Knife.json, melee_author.py): the user's knife refs (2026-11-30, knife_hold_ss1 -> knife_swing1_end_ss2): cocked a touch left, a smooth swing right across the screen and out the bottom right, back to the hold
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.12, -0.053, 0.126, -0.182, -1.0, -4.4, -0.0), -- cocked left
	K(0.19, 0.027, -0.045, -0.151, -2.4, 10.8, -10.9),
	K(0.26, -0.070, -0.256, -0.079, -2.6, 21.5, -19.6), -- swinging right
	K(0.3, -0.035, -0.278, 0.100, -10.2, 19.1, -17.4),
	K(0.34, -0.124, -0.406, 0.318, -14.5, 28.0, -25.3), -- contact: right of centre
	K(0.395, -0.198, -0.345, 0.780, -34.3, 20.1, -16.6),
	K(0.4225, -0.215, -0.278, 0.976, -49.0, 18.7, -9.4),
	K(0.45, -0.306, -0.216, 1.155, -62.3, 12.9, -7.6), -- out the bottom right (ss2)
	K(0.535, -0.308, -0.277, 1.293, -61.5, 18.1, -11.5),
	K(0.62, -0.336, -0.318, 1.432, -61.7, 18.1, -11.5), -- held off screen
	K(0.67, -0.245, -0.294, 1.211, -42.8, 10.9, -4.5),
	K(0.72, -0.228, -0.296, 0.938, -23.2, -0.5, -2.4),
	K(0.82, -0.220, -0.202, 0.486, -3.4, -9.6, 3.6), -- back up
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

MeleeMoves.KnifeSwing2 = { -- authored in camera space (tools/anim/melee_clips/Knife.json, melee_author.py): the user's knife refs (knife_swing2_slash_ss3): raised up right, a slash down to the bottom left, the right forearm crossing from the bottom centre down-left, back
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.06, -0.024, -0.100, 0.001, -10.6, 8.8, -5.1),
	K(0.12, -0.097, -0.209, -0.010, -19.8, 15.3, -14.0), -- raised up right
	K(0.19, -0.149, -0.135, -0.142, -5.5, 6.6, -7.8),
	K(0.225, -0.112, -0.073, -0.228, 1.5, 0.2, 1.0, 0, -0.075, -0.350, 0.050),
	K(0.26, -0.153, -0.022, -0.326, 9.6, -10.1, 4.3, 0, -0.150, -0.700, 0.100), -- slashing
	K(0.3, -0.202, 0.141, -0.405, 20.7, -18.2, 10.9, 0, -0.150, -0.700, 0.100),
	K(0.34, -0.181, 0.314, -0.509, 32.0, -22.0, 14.9, 0, -0.150, -0.700, 0.100), -- contact: down-left through the centre
	K(0.395, -0.132, 0.644, -0.497, 36.0, -17.8, 12.1, 0, -0.150, -0.700, 0.100),
	K(0.45, 0.044, 0.837, -0.519, 40.0, -17.5, 12.4, 0, -0.150, -0.700, 0.100), -- at the bottom left (ss3)
	K(0.535, 0.051, 0.869, -0.512, 40.1, -17.5, 12.4, 0, -0.150, -0.700, 0.100),
	K(0.62, 0.059, 0.900, -0.505, 40.1, -17.4, 12.3, 0, -0.150, -0.700, 0.100), -- held
	K(0.72, -0.142, 0.694, -0.189, 22.9, -14.0, 7.9, 0, -0.150, -0.700, 0.100),
	K(0.82, -0.204, 0.396, 0.082, 3.0, -4.9, 0.4), -- back
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

MeleeMoves.KarambitInspect = { -- authored in camera space (tools/anim/melee_clips/Karambit.json, melee_author.py): the user's inspect video (PoLxoSm76P0, Blender; one cycle 0.5-4.3 s): the arm rises with three flips round the ring finger, sways left and back, the knife presented, the wrist turns it over for a look and drifts, lowers with a flat whip spin, caught at rest (MeleeMoves.inspectSpin)
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.025, -0.069, -0.145, -0.144, 13.6, -3.8, 1.1),
	K(0.05, -0.118, -0.261, -0.315, 27.3, -7.4, 5.2), -- rising
	K(0.09, -0.111, -0.204, -0.368, 27.8, -6.7, 5.4),
	K(0.13, -0.136, -0.150, -0.423, 28.5, -8.8, 5.1), -- up, flipping
	K(0.155, -0.186, -0.078, -0.284, 28.0, -8.7, 5.1),
	K(0.18, -0.238, -0.001, -0.139, 27.6, -8.6, 5.1), -- sway left
	K(0.215, -0.191, -0.054, -0.275, 28.1, -8.4, 5.1),
	K(0.25, -0.157, -0.106, -0.407, 28.6, -9.3, 5.0), -- back right
	K(0.27, -0.118, -0.163, -0.445, 30.0, -2.6, 3.3),
	K(0.29, -0.107, -0.210, -0.467, 32.0, -2.8, 6.3), -- presented
	K(0.3175, -0.182, -0.084, -0.293, 14.5, -8.1, 0.5),
	K(0.345, -0.240, 0.096, -0.165, -3.6, -12.0, -5.1),
	K(0.3542, -0.062, 0.107, -0.164, -4.4, 7.5, -11.4),
	K(0.3633, 0.172, 0.171, -0.211, -11.0, 30.3, -11.3),
	K(0.3725, 0.362, 0.174, -0.358, -14.9, 60.7, -22.3),
	K(0.3771, 0.384, 0.106, -0.433, 6.7, 74.0, -51.6),
	K(0.3817, 0.342, 0.010, -0.478, 64.1, 73.1, -116.1),
	K(0.3908, 0.171, -0.136, -0.507, 89.3, 50.1, -147.5),
	K(0.4, 0.007, -0.200, -0.546, 96.4, 31.3, -155.1), -- turned over for a look
	K(0.48, -0.001, -0.177, -0.533, 96.1, 30.8, -155.0),
	K(0.56, -0.010, -0.155, -0.521, 95.8, 30.2, -154.9), -- drift
	K(0.64, 0.130, -0.117, -0.453, 88.4, 43.5, -152.8),
	K(0.72, 0.134, -0.147, -0.466, 89.2, 43.5, -152.9), -- drift back
	K(0.7267, 0.256, -0.058, -0.411, 76.5, 60.1, -139.1),
	K(0.7333, 0.359, 0.086, -0.361, 29.7, 74.4, -87.1),
	K(0.74, 0.337, 0.226, -0.251, -22.3, 57.5, -24.3),
	K(0.7467, 0.159, 0.247, -0.116, -20.6, 30.4, -14.1),
	K(0.7533, -0.071, 0.191, -0.054, -14.4, 7.8, -13.3),
	K(0.76, -0.273, 0.156, -0.056, -12.3, -10.8, -12.4),
	K(0.78, -0.216, -0.060, -0.137, 9.0, -12.0, -3.6),
	K(0.8, -0.127, -0.216, -0.280, 30.2, -10.0, 5.0), -- lowering
	K(0.84, -0.151, -0.247, -0.238, 28.1, -5.1, 5.7),
	K(0.88, -0.191, -0.226, -0.176, 27.0, -10.0, 4.8), -- whip spin
	K(0.91, -0.174, -0.260, -0.202, 27.0, -9.8, 4.8),
	K(0.94, -0.158, -0.294, -0.228, 26.9, -9.7, 4.8), -- caught
	K(0.97, -0.089, -0.161, -0.100, 13.3, -5.0, 0.9),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
MeleeMoves.KarambitHook = { -- authored in camera space (tools/anim/melee_clips/Karambit.json, melee_author.py): the user's karambit video (~5.8-7.0 s) + flair: a reach up-left, the claw turns in, a ripping pull down to the right, a flourish back
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.15, -0.207, 0.181, -0.163, 20.9, -9.9, 4.3), -- reach up-left
	K(0.215, -0.269, 0.262, -0.074, 7.6, -10.8, 2.7),
	K(0.28, -0.287, 0.437, 0.022, -11.7, -10.4, -3.3), -- the claw turns in
	K(0.34, -0.209, 0.184, -0.060, 3.7, -14.6, 1.5),
	K(0.4, -0.227, -0.082, -0.195, 15.1, -9.9, 3.7), -- contact: the pull
	K(0.45, -0.136, -0.358, -0.269, 19.8, -9.6, 1.3),
	K(0.5, -0.065, -0.713, -0.378, 24.2, -4.9, 5.5), -- ripped down right
	K(0.6, -0.097, -0.609, -0.420, 30.7, -7.2, 5.5),
	K(0.7, -0.111, -0.491, -0.461, 36.8, -8.7, 5.5), -- flourish back
	K(0.85, -0.066, -0.271, -0.207, 18.3, -4.7, 1.5),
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
MeleeMoves.leftSlide = Vector3.zero -- the current move's keyed left slide (camera space)
MeleeMoves.spin = 0 -- the inspect's ring spin (deg about the extended index finger), read by Viewmodel
MeleeMoves.spinBlend = 0 -- 0 = in the grip, 1 = out on the fingertip, its hole along the finger

local function smooth01(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
-- the Karambit inspect, frame-stepped from the user's video (PoLxoSm76P0, one cycle 0.5-4.3 s): as the arm rises the
-- knife flips round the index finger in the ring three times (fast, eased), lands presented, the wrist turns it over
-- for a look, and on the way down one flat whip spin before the catch. Returns the spin (deg about the ring's own hole
-- axis) and how open the hand is (0 = the closed grip, 1 = the fingers off the handle while it spins).
local SPINS = { { 0.06, 0.28, 1080 }, { 0.845, 0.915, 360 } } -- (u from, u to, degrees)
function MeleeMoves.inspectSpin(u: number): (number, number)
	local spin, open = 0, 0
	for _, s in SPINS do
		local a, b, deg = s[1], s[2], s[3]
		spin += deg * smooth01((u - a) / (b - a))
		open = math.max(open, smooth01((u - (a - 0.03)) / 0.03) * (1 - smooth01((u - b) / 0.03)))
	end
	return spin % 360, open
end

-- Viewmodel action pose: arg = { keys, side }
function MeleeMoves.pose(u: number, arg)
	local p, r, tw, l, wf, wy = MeleeMoves.sample(arg.keys, u)
	local side = arg.side or 1
	if arg.spin then
		MeleeMoves.spin, MeleeMoves.spinBlend = arg.spin(u)
	else
		MeleeMoves.spin, MeleeMoves.spinBlend = 0, 0
	end
	MeleeMoves.twist = tw * side
	MeleeMoves.flex = wf
	MeleeMoves.flexY = wy * side
	local grip = CFrame.new(p.X * side, p.Y, p.Z) * CFrame.Angles(rad(r.X), rad(r.Y * side), rad(r.Z * side))
	MeleeMoves.leftSlide = Vector3.new(l.X * side, l.Y, l.Z) -- camera space (a guard fist moves by it whole, Viewmodel)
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
