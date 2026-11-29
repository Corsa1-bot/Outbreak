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
	K(0.0937, -0.184, 0.004, 0.031, 5.6, 9.9, -9.6), -- anticipation
	K(0.1733, -0.265, 0.342, 0.011, -0.2, 19.8, 4.0),
	K(0.253, -0.358, 0.738, -0.101, -9.0, 28.3, 15.9), -- lifting
	K(0.2787, -0.461, 0.766, 0.006, -5.1, 29.5, 5.1, 0, 0.000, 0.000, 0.000, 0.0, -10.0),
	K(0.3045, -0.564, 0.757, 0.071, 4.6, 30.0, -4.0, 0, 0.000, 0.000, 0.000, 0.0, -20.0),
	K(0.356, -0.689, 0.998, 0.011, 14.4, 28.8, -18.3, 0, 0.000, 0.000, 0.000, 0.0, -20.0), -- wind-up: hands up high, haft across the top (DI2 607.33)
	K(0.3795, -0.570, 0.382, -0.007, 7.8, 31.3, -8.3, 0, 0.000, 0.000, 0.000, 0.0, -20.0),
	K(0.4029, -0.388, -0.127, -0.285, -2.2, 26.3, 6.6), -- strike (DI2 607.43)
	K(0.4216, -0.482, -0.536, -0.113, -3.7, 14.5, 11.4),
	K(0.4458, -0.498, -0.826, -0.271, -6.0, 2.6, 13.4, 0, 0.000, 0.000, 0.000, 0.0, -10.0),
	K(0.47, -0.490, -1.194, -0.489, -0.5, -7.6, 17.8, 0, 0.000, 0.000, 0.000, 0.0, -20.0), -- contact (DI2 607.48)
	K(0.515, 0.052, -1.634, -0.321, 4.1, -20.2, 23.0),
	K(0.56, 0.982, -2.279, -0.409, 4.5, -20.2, 28.1), -- follow-through below the screen
	K(0.64, 0.975, -1.798, -0.398, -0.2, -11.2, 26.0),
	K(0.72, 0.644, -1.155, -0.153, -2.3, -6.6, 25.0), -- recovery rising from the bottom left (DI2 616)
	K(0.795, 0.239, -0.464, -0.072, -4.0, -1.8, 23.4),
	K(0.87, -0.232, 0.132, 0.020, -1.8, -6.2, 22.0), -- settle
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- a flat cleave: laid over on its side, swept from the right across to the left
MeleeMoves.AxeCleave = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): side cleave right to left
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0716, 0.056, 0.197, -0.327, 5.1, 5.0, -10.8), -- anticipation
	K(0.1324, 0.047, 0.594, -0.001, 7.1, 9.9, -13.4),
	K(0.1932, -0.013, 0.891, 0.273, 7.9, 9.8, -15.5), -- drawn back right
	K(0.2181, 0.330, 0.951, 0.094, -2.3, 17.6, 1.3),
	K(0.243, 0.641, 1.028, -0.137, -11.2, 22.5, 20.8),
	K(0.2665, 0.512, 0.963, -0.012, -24.8, 16.2, 36.2),
	K(0.2899, 0.361, 0.870, 0.066, -32.5, 9.5, 52.8), -- accelerating
	K(0.3123, 0.202, 0.767, 0.073, -16.7, -14.4, 64.5, 0, 0.000, 0.000, 0.000, 0.0, 20.0),
	K(0.3369, 0.157, 0.539, -0.019, 11.3, -23.8, 91.0, 0, 0.000, 0.000, 0.000, 0.0, 40.0),
	K(0.3593, 0.316, 0.310, -0.191, 36.8, -11.2, 113.4, 0, 0.000, 0.000, 0.000, 0.0, 60.0),
	K(0.3896, 0.065, 0.278, 0.021, 34.1, -5.3, 135.4, 0, 0.000, 0.000, 0.000, 0.0, 60.0),
	K(0.42, -0.183, 0.277, 0.205, 25.2, 2.5, 155.2, 0, 0.000, 0.000, 0.000, 0.0, 60.0), -- contact: head across the centre
	K(0.4587, -0.243, 0.024, 0.165, 37.3, 12.4, 144.3, 0, 0.000, 0.000, 0.000, 0.0, 60.0),
	K(0.4973, -0.427, -0.141, 0.056, 38.2, 4.7, 136.3, 0, 0.000, 0.000, 0.000, 0.0, 40.0), -- follow-through left
	K(0.565, -0.409, -0.161, 0.072, 37.0, 5.8, 139.0, 0, 0.000, 0.000, 0.000, 0.0, 40.0),
	K(0.6327, -0.394, -0.179, 0.093, 35.8, 6.9, 141.7, 0, 0.000, 0.000, 0.000, 0.0, 40.0), -- carried left
	K(0.6713, -0.339, -0.250, -0.094, 38.5, -8.8, 125.0, 0, 0.000, 0.000, 0.000, 0.0, 30.0),
	K(0.71, -0.219, -0.259, -0.292, 32.6, -17.2, 103.0, 0, 0.000, 0.000, 0.000, 0.0, 20.0),
	K(0.7423, -0.275, -0.251, -0.316, 22.6, -28.2, 77.0, 0, 0.000, 0.000, 0.000, 0.0, 13.3),
	K(0.7744, -0.274, -0.222, -0.345, 9.3, -28.1, 46.9, 0, 0.000, 0.000, 0.000, 0.0, 6.7),
	K(0.8067, -0.250, -0.235, -0.397, 3.9, -20.3, 20.1), -- recovery
	K(0.9033, -0.134, -0.079, -0.175, -2.4, -10.8, 8.8),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- one hand: a short, quick chop off the wrist (hand and forearm kept in view)
MeleeMoves.AxeJab = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): short chop, contact = DI2 607.48
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0583, -0.117, 0.284, 0.064, -5.1, 11.8, 7.5),
	K(0.1167, -0.243, 0.558, 0.073, -9.0, 23.3, 17.3), -- cocked
	K(0.1555, -0.238, 0.292, -0.144, -8.9, 28.6, 15.7),
	K(0.2022, -0.565, -0.077, -0.012, -2.3, 8.7, 10.5), -- strike
	K(0.2411, -0.475, -0.609, -0.365, -2.2, 1.2, 14.2),
	K(0.28, -0.462, -1.182, -0.489, -1.4, -5.3, 18.4), -- contact (DI2 607.48)
	K(0.34, -0.384, -1.316, -0.467, 0.7, -10.4, 14.6),
	K(0.4, -0.274, -1.503, -0.537, 1.9, -15.0, 7.9), -- follow-through
	K(0.525, 0.006, -0.835, -0.488, -3.2, -1.3, 20.1),
	K(0.65, -0.189, -0.171, -0.061, -2.5, -6.5, 25.6), -- recovery
	K(0.825, -0.098, -0.064, -0.016, -4.2, -3.7, 12.1),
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
	K(0.0345, 0.337, -0.211, -0.354, 15.4, 21.0, 2.4, 0, 0.000, 0.000, 0.000, -10.0, 0.0), -- anticipation
	K(0.0553, 0.348, 0.120, -0.231, 5.4, 28.3, 13.0, 0, 0.000, 0.000, 0.000, -10.0, 0.0),
	K(0.0762, 0.350, 0.439, -0.170, -1.9, 35.5, 26.0, 0, 0.000, 0.000, 0.000, -10.0, 0.0),
	K(0.1088, 0.004, 0.440, 0.064, 13.0, -1.2, 31.1, 0, 0.000, 0.000, 0.000, -10.0, 20.0),
	K(0.1419, -0.313, 0.383, 0.015, 40.5, -30.0, 51.1, 0, 0.000, 0.000, 0.000, -10.0, 40.0),
	K(0.1745, -0.473, 0.372, -0.263, 88.3, -40.3, 86.1, 0, 0.000, 0.000, 0.000, -10.0, 60.0), -- wind-up: raised beside the head (DI2 384.87)
	K(0.1845, -0.664, 0.295, -0.374, 81.3, -43.4, 79.6, 0, 0.000, 0.000, 0.000, -10.0, 60.0),
	K(0.2, -0.775, 0.280, -0.339, 39.1, -32.6, 41.5, 0, 0.000, 0.000, 0.000, -10.0, 20.0), -- strike
	K(0.2287, -0.858, 0.283, -0.258, 20.0, -21.5, 20.6, 0, 0.000, 0.000, 0.000, -10.0, 13.3),
	K(0.2585, -0.891, 0.218, -0.270, 13.8, -4.0, 3.3, 0, 0.000, 0.000, 0.000, -10.0, 6.7),
	K(0.2872, -0.936, 0.077, -0.380, 20.1, 13.2, -12.0, 0, 0.000, 0.000, 0.000, -10.0, 0.0),
	K(0.3199, -1.061, -0.034, -0.360, 23.4, 26.7, -30.3, 0, 0.000, 0.000, 0.000, -5.0, -30.0),
	K(0.355, -1.252, -0.209, -0.429, 40.7, 32.8, -50.3, 0, 0.000, 0.000, 0.000, 0.0, -60.0), -- contact
	K(0.4075, -1.468, -0.380, -0.485, 25.0, 18.5, -44.7, 0, 0.000, 0.000, 0.000, 0.0, -40.0),
	K(0.4337, -1.543, -0.454, -0.509, 17.5, 15.2, -45.2, 0, 0.000, 0.000, 0.000, 0.0, -20.0),
	K(0.46, -1.667, -0.564, -0.588, 14.8, 7.3, -45.5), -- follow-through low
	K(0.52, -1.095, -0.500, -0.461, 17.9, 23.4, -32.3, 0, 0.000, 0.000, 0.000, 0.0, -10.0),
	K(0.58, -0.547, -0.372, -0.397, 19.1, 38.9, -18.0, 0, 0.000, 0.000, 0.000, 0.0, -20.0),
	K(0.7, -0.045, -0.325, -0.438, 9.4, 25.3, -4.7, 0, 0.000, 0.000, 0.000, 0.0, -20.0), -- recovery
	K(0.78, 0.182, -0.193, -0.383, 6.5, 30.3, 1.1, 0, 0.000, 0.000, 0.000, 0.0, -20.0),
	K(0.86, 0.320, -0.159, -0.363, 15.1, 30.8, 0.8, 0, 0.000, 0.000, 0.000, -10.0, -20.0), -- settle
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
MeleeMoves.HawkHook = { -- authored in camera space (tools/anim/melee_clips/Hawk.json, melee_author.py): side hook right to left
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0354, 0.213, -0.038, -0.040, 9.3, 18.2, -16.3, 0, 0.000, 0.000, 0.000, 0.0, -13.3),
	K(0.0708, 0.356, -0.090, -0.125, 27.6, 32.5, -39.6, 0, 0.000, 0.000, 0.000, 0.0, -26.7),
	K(0.1062, 0.380, -0.138, -0.274, 56.8, 32.9, -65.3, 0, 0.000, 0.000, 0.000, 0.0, -40.0), -- drawn back right
	K(0.1416, 0.446, -0.051, -0.353, 27.1, 24.0, -41.0, 0, 0.000, 0.000, 0.000, 0.0, -20.0),
	K(0.1669, 0.413, 0.015, -0.302, 21.5, 30.6, -32.0, 0, 0.000, 0.000, 0.000, 0.0, -10.0),
	K(0.1922, 0.352, 0.059, -0.296, 19.9, 33.8, -21.3), -- accelerating
	K(0.2202, 0.237, 0.142, -0.263, 11.0, 26.8, -5.9, 0, 0.000, 0.000, 0.000, -5.0, 0.0),
	K(0.2481, 0.107, 0.161, -0.297, 13.4, 18.6, 8.4, 0, 0.000, 0.000, 0.000, -10.0, 0.0),
	K(0.275, -0.238, 0.177, -0.232, 18.7, -11.4, 30.2, 0, 0.000, 0.000, 0.000, -10.0, 30.0),
	K(0.3, -0.499, 0.067, -0.381, 47.0, -28.1, 59.8, 0, 0.000, 0.000, 0.000, -10.0, 60.0), -- contact: across the centre
	K(0.35, -0.672, 0.015, -0.407, 68.6, -19.6, 80.3, 0, 0.000, 0.000, 0.000, -10.0, 60.0),
	K(0.4, -0.838, 0.053, -0.419, 68.5, -10.2, 86.3, 0, 0.000, 0.000, 0.000, -10.0, 60.0), -- carried left
	K(0.475, -0.783, -0.094, -0.447, 73.3, -21.2, 82.3, 0, 0.000, 0.000, 0.000, -10.0, 60.0),
	K(0.55, -0.761, -0.182, -0.482, 59.5, -33.4, 64.6, 0, 0.000, 0.000, 0.000, -10.0, 40.0), -- pulled back
	K(0.65, -0.569, -0.173, -0.442, 34.0, -38.0, 35.3, 0, 0.000, 0.000, 0.000, -10.0, 20.0),
	K(0.75, -0.400, -0.196, -0.453, 24.9, -43.6, 15.6, 0, 0.000, 0.000, 0.000, -10.0, 20.0), -- recovery
	K(0.875, -0.224, -0.102, -0.182, 9.9, -22.5, 4.6, 0, 0.000, 0.000, 0.000, -5.0, 10.0),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- TRENCH KNIFE: a straight stab and a punch that turns the knuckle guard into the face, both up through the crosshair
MeleeMoves.KnuckleStab = { -- authored in camera space (tools/anim/melee_clips/Knuckler.json, melee_author.py): DI2 hunting knife (268.6 rest, 272.8 contact)
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0676, -0.324, -0.248, -0.099, -5.8, 0.8, -12.8), -- cocked back
	K(0.0958, -0.345, -0.263, -0.110, -5.4, 0.7, -12.8),
	K(0.1488, -0.173, -0.328, -0.191, -0.4, 20.1, -13.5), -- held
	K(0.1957, -0.041, -0.153, -0.133, 13.8, 12.3, -9.3),
	K(0.2442, 0.014, -0.015, -0.166, 29.3, 5.5, -4.0), -- drive
	K(0.2767, 0.069, 0.053, -0.274, 39.5, 10.2, -0.3),
	K(0.31, 0.085, 0.131, -0.346, 49.9, 5.5, 3.8), -- contact (DI2 272.8)
	K(0.365, 0.085, 0.132, -0.346, 49.9, 5.5, 3.8),
	K(0.42, 0.085, 0.132, -0.346, 49.9, 5.6, 3.8), -- hold
	K(0.49, -0.001, 0.071, -0.227, 36.3, 2.8, 2.3),
	K(0.56, -0.114, 0.026, -0.147, 24.9, 1.1, -5.3),
	K(0.7, -0.145, 0.023, -0.015, 2.5, 4.5, -11.5), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
MeleeMoves.KnucklePunch = { -- authored in camera space (tools/anim/melee_clips/Knuckler.json, melee_author.py): guard punch
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.12, -0.343, -0.282, -0.078, -5.8, 0.7, -12.8), -- cocked low
	K(0.17, -0.364, -0.298, -0.090, -5.3, 0.7, -12.7),
	K(0.22, -0.192, -0.364, -0.170, -0.3, 20.1, -13.5), -- held
	K(0.25, -0.150, -0.104, -0.088, 3.2, 19.4, -12.7),
	K(0.28, 0.061, 0.207, 0.090, 5.6, 13.8, -11.5), -- drive
	K(0.3065, -0.068, 0.381, 0.129, 3.8, 14.5, -12.0),
	K(0.333, 0.004, 0.579, 0.234, 1.9, 14.6, -12.4), -- contact: knuckle guard forward, blade leaning up-left
	K(0.3815, -0.014, 0.576, 0.226, 2.3, 14.5, -12.3),
	K(0.43, -0.034, 0.574, 0.219, 2.8, 14.5, -12.2), -- hold
	K(0.565, -0.040, 0.279, 0.080, 3.7, 14.4, -12.0),
	K(0.7, -0.047, 0.005, -0.050, 4.6, 14.3, -11.8), -- recovery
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
