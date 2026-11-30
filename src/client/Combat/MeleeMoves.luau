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
	K(0.1, 0.261, -0.294, 0.401, -4.7, -10.2, 4.6), -- anticipation: a small sink
	K(0.17, 0.197, -0.140, 0.228, -4.1, -7.4, 4.3),
	K(0.24, 0.128, 0.012, 0.055, -3.5, -5.1, 4.0), -- lifting
	K(0.29, -0.049, -0.008, -0.199, -4.7, 11.1, 4.0),
	K(0.34, -0.068, 0.080, -0.288, -3.9, -0.1, 3.9), -- cocked over the right shoulder
	K(0.36, -0.062, 0.108, -0.312, -5.6, 1.2, 4.6),
	K(0.38, -0.088, 0.134, -0.331, -7.1, -0.3, 5.2), -- held: the weight creeps back
	K(0.405, -0.104, 0.133, -0.386, -13.5, -16.4, 8.5),
	K(0.43, -0.108, 0.157, -0.454, -26.4, -16.9, 12.9), -- strike straight down
	K(0.45, -0.101, -0.041, -0.425, -26.5, -15.7, 12.7),
	K(0.47, -0.064, -0.216, -0.400, -27.1, -11.2, 12.4), -- contact through the crosshair
	K(0.51, 0.056, -0.676, -0.257, -24.5, -13.0, 11.9),
	K(0.55, 0.144, -1.056, -0.128, -22.5, -7.5, 10.8), -- follow-through below the screen
	K(0.605, 0.173, -1.114, -0.115, -11.7, -0.8, 6.8),
	K(0.66, 0.245, -1.362, -0.063, -0.0, -14.8, 2.8), -- held below: the weight
	K(0.73, 0.253, -1.003, 0.112, -1.5, -14.9, 3.5),
	K(0.8, 0.234, -0.641, 0.247, -2.0, -9.9, 3.5), -- recovery rising up the right
	K(0.86, 0.220, -0.416, 0.271, -6.3, -5.2, 5.0),
	K(0.92, 0.281, -0.221, 0.348, -9.2, -5.5, 6.2), -- settle
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- a flat cleave: laid over on its side, swept from the right across to the left
MeleeMoves.AxeCleave = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): the user's video (oxlSfnAg40M ~10.9-11.5 s / 20.4-21.0 s): the haft stands up, tips back right, whips across right to left through the crosshair and is held laid out to the left, then rises back
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0964, 0.392, -0.234, 0.422, -6.4, -0.3, 4.9), -- anticipation: a small sink
	K(0.1542, 0.079, -0.114, 0.131, -11.0, 8.5, 6.3),
	K(0.212, 0.086, 0.022, 0.126, -13.7, -1.0, 7.5), -- stood up
	K(0.2602, 0.090, -0.066, 0.088, -2.0, 0.1, 3.2),
	K(0.3084, 0.072, -0.152, -0.011, 9.8, 5.2, -1.5), -- wind-up: tipped back right
	K(0.3262, 0.082, -0.084, 0.095, -1.9, -1.8, -0.6),
	K(0.344, 0.120, -0.026, 0.157, -9.9, -9.5, 6.6),
	K(0.3627, 0.142, 0.079, 0.186, -23.9, -11.0, 7.6),
	K(0.3814, 0.193, 0.171, 0.174, -35.0, -12.9, 14.5), -- strike
	K(0.4007, 0.228, 0.068, 0.120, -44.1, -13.4, 16.2),
	K(0.42, 0.178, -0.001, -0.008, -54.1, -6.4, 16.8), -- contact: across the crosshair right to left
	K(0.455, -0.065, 0.081, -0.235, -68.1, -19.8, 18.2),
	K(0.4797, -0.260, 0.001, -0.285, -68.4, -38.7, 17.3),
	K(0.5043, -0.402, -0.132, -0.341, -63.9, -56.9, 24.2),
	K(0.529, -0.465, -0.305, -0.366, -36.6, -70.6, 55.0), -- follow-through laid out left, the fist down past the bottom edge
	K(0.5815, -0.436, -0.248, -0.422, -55.0, -64.5, 38.8),
	K(0.6339, -0.507, -0.434, -0.444, -17.5, -73.9, 74.9), -- held left: the weight
	K(0.6567, -0.397, -0.336, -0.382, -53.5, -64.9, 32.2),
	K(0.6797, -0.215, -0.265, -0.276, -58.8, -49.0, 21.0),
	K(0.7024, 0.024, -0.242, -0.161, -55.8, -31.9, 20.4),
	K(0.7288, 0.141, -0.321, -0.007, -45.5, -18.2, 13.2),
	K(0.7551, 0.293, -0.455, 0.098, -31.1, -4.2, 12.8), -- recovery: the haft rises
	K(0.7989, 0.352, -0.436, 0.207, -20.2, -2.0, 9.7),
	K(0.8426, 0.210, -0.357, 0.222, -11.0, -0.7, 6.6), -- recovery
	K(0.8863, 0.116, -0.260, 0.127, -11.5, 9.3, 6.4),
	K(0.93, 0.227, -0.210, 0.322, -8.7, -10.5, 6.3), -- settle
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- one hand: a short, quick chop off the wrist (hand and forearm kept in view)
MeleeMoves.AxeJab = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): backhand (the light third swing): drawn across to the lower left, the head rising left to right through the target and out past the right edge
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0371, 0.048, -0.052, -0.002, -20.0, -3.5, 6.0),
	K(0.0742, 0.069, -0.094, -0.091, -39.3, -9.0, 11.3),
	K(0.1113, 0.062, -0.157, -0.268, -58.5, -15.8, 14.8), -- drawn across to the lower left (the fist below the edge), head up
	K(0.1397, 0.115, -0.207, -0.246, -46.0, -5.1, 15.8),
	K(0.17, 0.013, -0.321, -0.227, -30.4, -11.5, 13.3), -- accelerating
	K(0.1949, 0.037, -0.420, -0.218, -19.5, -9.3, 6.1),
	K(0.2199, 0.089, -0.530, -0.252, -5.5, -7.7, 4.8),
	K(0.2499, 0.015, -0.608, -0.331, 7.7, -4.8, -4.6, 0, -0.050, 0.000, 0.000),
	K(0.28, -0.042, -0.673, -0.470, 24.3, -3.7, -7.9, 0, -0.100, 0.000, 0.000), -- contact: head rising left to right
	K(0.34, 0.108, -0.530, -0.222, 28.1, -4.4, -9.6, 0, -0.100, 0.000, 0.000),
	K(0.4, 0.103, -0.394, -0.037, 32.1, -1.6, -11.0, 0, -0.065, 0.045, 0.000), -- follow-through out past the right edge
	K(0.525, 0.308, -0.269, 0.196, 13.0, 1.2, -2.8, 0, -0.065, 0.045, 0.000),
	K(0.65, 0.147, -0.159, 0.213, -3.1, -0.3, 3.6), -- recovery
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
	K(0.0708, 0.138, 0.056, 0.093, -11.2, 2.3, 2.3), -- anticipation
	K(0.1133, 0.123, 0.425, -0.115, -32.6, 6.6, -0.3),
	K(0.1381, 0.081, 0.653, -0.269, -45.4, 3.2, 5.0),
	K(0.1635, 0.033, 0.871, -0.459, -57.6, -1.1, 10.9), -- wind-up: raised beside the head (DI2 384.87)
	K(0.1918, 0.009, 0.715, -0.440, -54.6, -3.0, 11.3),
	K(0.2202, -0.073, 0.528, -0.402, -48.5, -10.5, 10.0), -- strike
	K(0.2546, -0.057, 0.208, -0.432, -31.5, -4.7, 5.1),
	K(0.2896, -0.024, -0.122, -0.541, -13.1, 1.3, 3.0),
	K(0.3223, -0.150, -0.404, -0.683, 2.6, -5.2, -3.3),
	K(0.355, -0.235, -0.660, -0.894, 19.7, -11.5, -3.2), -- contact
	K(0.4075, -0.052, -0.740, -0.642, 7.6, 5.7, -3.8),
	K(0.46, 0.105, -0.863, -0.398, -10.6, 5.9, 1.1), -- follow-through below the screen
	K(0.58, 0.119, -0.476, -0.227, -10.5, 5.7, 1.1),
	K(0.7, 0.158, -0.135, -0.061, -9.1, 5.6, 0.8), -- recovery
	K(0.78, 0.134, -0.045, -0.007, -7.8, 5.4, 0.5),
	K(0.86, 0.145, 0.035, 0.060, -6.6, 5.3, 0.3), -- settle
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
MeleeMoves.HawkHook = { -- authored in camera space (tools/anim/melee_clips/Hawk.json, melee_author.py): side hook right to left
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.06, 0.038, -0.079, -0.082, 14.3, 2.1, -8.5),
	K(0.12, 0.122, -0.130, -0.218, 30.6, 4.7, -10.3), -- drawn back right
	K(0.16, 0.089, -0.092, -0.226, 18.0, 7.0, -7.1),
	K(0.2, 0.080, 0.045, -0.193, -1.2, 7.5, -1.8), -- accelerating
	K(0.25, 0.098, 0.189, -0.154, -25.8, 6.4, -1.5),
	K(0.3, 0.112, 0.253, -0.234, -42.8, 5.9, 1.5), -- contact: across the centre
	K(0.35, 0.065, 0.260, -0.341, -55.3, -0.1, 7.5),
	K(0.4, 0.060, 0.192, -0.452, -63.0, -1.5, 11.3), -- carried left, the fist down past the bottom edge
	K(0.475, 0.096, 0.094, -0.304, -45.7, 0.8, 9.3),
	K(0.55, 0.045, -0.033, -0.228, -24.7, 2.3, 5.4), -- pulled back
	K(0.65, 0.131, -0.061, -0.108, -14.8, 6.0, -0.9),
	K(0.75, 0.140, -0.019, -0.022, -6.8, 6.1, 0.1), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- TRENCH KNIFE: a straight stab and a punch that turns the knuckle guard into the face, both up through the crosshair
MeleeMoves.KarambitSlash = { -- authored in camera space (tools/anim/melee_clips/Karambit.json, melee_author.py): the user's karambit video (3jTjra0vEqM ~4.8-5.4 s / 14.2-15.3 s / 23.4 s): cocked to the right, the arm drives across right to left at chest height with the claw hooked under the fist, out to the left, back
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0411, -0.043, -0.299, -0.215, 15.4, -6.4, 2.5),
	K(0.0823, -0.068, -0.567, -0.469, 31.4, -11.9, 6.6), -- wind-up: cocked right
	K(0.0945, -0.148, -0.361, -0.398, 26.4, -13.2, 6.1),
	K(0.1273, -0.054, -0.222, -0.347, 21.1, -1.0, 4.3),
	K(0.1601, 0.045, -0.073, -0.324, 16.1, 11.4, 3.9), -- strike
	K(0.1981, -0.134, -0.021, -0.259, 16.6, -4.1, 4.2),
	K(0.2351, -0.283, 0.051, -0.224, 17.2, -18.4, 8.8),
	K(0.2721, -0.157, 0.142, -0.178, 14.1, -4.4, 3.7),
	K(0.31, -0.001, 0.246, -0.163, 11.2, 10.8, 2.9), -- contact: across the centre right to left
	K(0.3513, -0.211, 0.303, -0.067, 10.7, -4.9, 3.0),
	K(0.3927, -0.367, 0.385, 0.006, 9.9, -18.7, 10.1),
	K(0.4453, -0.416, 0.545, 0.134, 5.4, -24.1, 10.6), -- follow-through out left
	K(0.5409, -0.345, 0.210, 0.031, 17.6, -15.5, 8.0),
	K(0.6366, -0.286, -0.084, -0.070, 25.9, -13.6, 6.1), -- recovery
	K(0.7322, -0.201, -0.188, -0.150, 29.3, -12.4, 9.4),
	K(0.8278, -0.195, -0.294, -0.214, 30.1, -13.0, 6.7), -- settle
	K(0.9139, -0.107, -0.161, -0.088, 14.7, -6.9, 2.5),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

MeleeMoves.KarambitStab = { -- authored in camera space (tools/anim/melee_clips/Karambit.json, melee_author.py): the user's karambit video (~26.2-27.4 s): drawn back low right, a straight drive forward into the centre, held, back
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0364, -0.079, -0.284, -0.110, 16.1, -8.2, 4.2),
	K(0.0728, -0.130, -0.536, -0.264, 33.1, -14.8, 10.8), -- drawn back low right
	K(0.1, -0.176, -0.250, -0.165, 19.9, -16.6, 11.9),
	K(0.1408, -0.149, -0.052, -0.089, 5.3, -5.1, 0.1),
	K(0.1817, -0.087, 0.151, -0.055, -6.9, 8.8, -8.4), -- drive
	K(0.2172, -0.205, 0.256, -0.014, -11.6, -7.3, -2.4),
	K(0.2534, -0.322, 0.349, -0.008, -15.0, -23.3, 4.5),
	K(0.2917, -0.266, 0.368, -0.006, -16.0, -8.5, -8.0),
	K(0.33, -0.216, 0.365, -0.020, -13.8, 6.2, -20.2), -- contact: into the centre
	K(0.3917, -0.390, 0.400, -0.018, -17.9, -17.4, -13.2),
	K(0.4515, -0.361, 0.363, -0.018, -15.0, -17.8, -12.3), -- held
	K(0.5139, -0.320, 0.155, -0.061, -0.3, -19.9, -0.6),
	K(0.5762, -0.252, -0.028, -0.130, 14.6, -19.0, 11.4),
	K(0.7008, -0.226, -0.251, -0.225, 27.7, -17.5, 10.6), -- recovery
	K(0.8504, -0.125, -0.135, -0.094, 13.3, -9.4, 4.2),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
MeleeMoves.KarambitHook = { -- authored in camera space (tools/anim/melee_clips/Karambit.json, melee_author.py): the user's karambit video (~5.8-7.0 s): the arm reaches up-left, the claw hooks in and the fist pulls back hard down to the right
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.075, -0.171, 0.119, -0.114, 11.2, -8.9, 4.2),
	K(0.15, -0.303, 0.255, -0.250, 23.3, -16.0, 12.4), -- reach up-left, claw down
	K(0.225, -0.340, 0.238, -0.222, 18.6, -18.1, 6.0),
	K(0.3, -0.290, 0.237, -0.176, 15.9, -21.8, 12.5), -- hooked in
	K(0.35, -0.272, 0.067, -0.207, 18.8, -17.3, 8.8),
	K(0.4, -0.231, -0.101, -0.232, 21.5, -13.0, 5.1), -- contact: the pull
	K(0.46, -0.168, -0.357, -0.227, 26.6, -15.7, 12.9),
	K(0.52, -0.125, -0.622, -0.219, 29.4, -15.3, 13.3), -- pulled back down right
	K(0.64, -0.157, -0.523, -0.226, 27.4, -13.4, 6.4),
	K(0.76, -0.162, -0.427, -0.253, 30.4, -16.1, 10.7), -- recovery
	K(0.88, -0.094, -0.226, -0.107, 14.7, -8.8, 4.2),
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
