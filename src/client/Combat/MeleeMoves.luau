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
MeleeMoves.AxeOverhead = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): arc model (tools/anim/melee_arcs.py, user 2026-12-01 'angles dont make sense'): the arm turns about the chest in one plane, the haft out along it (trailing on the wind-up, snapping past after contact), the edge facing the travel; contact: through the crosshair
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.06, -0.151, -0.204, -0.035, -6.3, 12.8, -10.7),
	K(0.12, -0.301, -0.403, -0.080, -12.0, 25.6, -20.8), -- a small sink, the head tips back
	K(0.21, -0.278, -0.459, -0.086, -6.0, 24.5, -3.3),
	K(0.3, -0.264, -0.504, -0.111, 3.2, 24.5, 11.8), -- lifted and cocked over the right shoulder
	K(0.38, -0.242, -0.502, -0.133, 5.9, 25.1, 17.4), -- held: the weight at the top
	K(0.405, -0.244, -0.484, -0.119, -2.8, 24.3, 3.1),
	K(0.43, -0.255, -0.455, -0.122, -8.7, 24.7, -13.4), -- the drive down: the arms lead, the head trails
	K(0.45, -0.243, -0.403, -0.118, -18.5, 29.1, -30.5),
	K(0.47, -0.238, -0.347, -0.143, -23.8, 33.0, -50.5), -- contact: through the crosshair
	K(0.485, 0.045, -0.300, -0.282, -47.5, 53.2, -29.0),
	K(0.5, 0.238, -0.276, -0.538, -94.8, 60.7, 16.5),
	K(0.515, 0.066, -0.331, -0.311, -52.1, 60.2, -42.2),
	K(0.53, -0.188, -0.329, -0.192, -30.3, 44.2, -80.7), -- follow-through down
	K(0.5525, -0.043, -0.312, -0.268, -28.2, 60.5, -100.5),
	K(0.575, 0.094, -0.374, -0.372, -3.7, 74.3, -141.5),
	K(0.62, -0.172, -0.375, -0.206, -29.3, 53.4, -107.1), -- the weight carries it below the screen
	K(0.66, 0.123, -0.440, -0.281, -0.3, 80.5, -138.6),
	K(0.68, 0.185, -0.455, -0.297, -101.4, 82.5, -16.5),
	K(0.7, 0.236, -0.438, -0.334, -116.8, 69.8, 20.1),
	K(0.74, 0.124, -0.473, -0.023, -49.8, 44.3, 3.8),
	K(0.78, 0.018, -0.578, 0.156, -25.1, 33.0, -5.3),
	K(0.82, -0.083, -0.611, 0.281, -14.2, 28.4, -19.8), -- recovery: hauled back up from below on the right
	K(0.91, -0.041, -0.309, 0.148, -7.1, 14.3, -10.4),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- a flat cleave: laid over on its side, swept from the right across to the left
MeleeMoves.AxeCleave = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): arc model (tools/anim/melee_arcs.py, user 2026-12-01 'angles dont make sense'): the arm turns about the chest in one plane, the haft out along it (trailing on the wind-up, snapping past after contact), the edge facing the travel; contact: through the crosshair
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0333, -0.075, -0.285, -0.062, 9.5, 12.0, -14.8),
	K(0.0667, -0.154, -0.552, -0.145, 21.6, 24.0, -30.6),
	K(0.1, -0.238, -0.799, -0.246, 37.5, 35.1, -48.9), -- anticipation
	K(0.15, -0.234, -0.833, -0.274, 40.8, 32.6, -33.8),
	K(0.2, -0.234, -0.853, -0.307, 46.8, 29.7, -20.6),
	K(0.25, -0.238, -0.857, -0.344, 55.0, 26.8, -9.0), -- wound up high right, the head trailing
	K(0.285, -0.229, -0.853, -0.323, 45.1, 30.3, -24.9),
	K(0.32, -0.226, -0.822, -0.310, 39.3, 33.5, -43.8), -- the drive
	K(0.3545, -0.069, -0.787, -0.376, 28.3, 43.0, -31.1),
	K(0.389, 0.078, -0.705, -0.451, 11.4, 58.2, -25.5),
	K(0.4235, -0.158, -0.744, -0.318, 29.7, 49.6, -87.7), -- contact: through the crosshair
	K(0.4426, 0.023, -0.712, -0.431, 45.8, 70.7, -117.8),
	K(0.4522, 0.094, -0.703, -0.527, 80.2, 77.2, -158.7),
	K(0.4617, 0.144, -0.702, -0.643, 125.8, 74.4, -211.0),
	K(0.4809, 0.029, -0.739, -0.514, 72.9, 73.2, -165.8),
	K(0.5, -0.116, -0.747, -0.411, 41.9, 64.0, -142.7), -- follow-through down-left
	K(0.55, -0.123, -0.782, -0.432, 59.5, 66.2, -176.2),
	K(0.6, -0.146, -0.816, -0.467, 72.0, 65.3, -206.0), -- off the bottom left
	K(0.644, -0.097, -0.834, -0.350, 76.7, 68.7, -190.3),
	K(0.688, 0.020, -0.849, -0.362, 110.7, 72.3, -205.0),
	K(0.732, 0.123, -0.807, -0.362, 153.8, 79.3, -221.5),
	K(0.776, 0.186, -0.769, -0.268, 130.9, 93.0, -171.1),
	K(0.787, 0.176, -0.790, -0.217, 4.9, 83.6, -41.5),
	K(0.798, 0.163, -0.810, -0.171, 18.7, 78.8, -51.8),
	K(0.82, 0.128, -0.849, -0.093, 29.5, 68.7, -55.4), -- recovery: back up from below on the right
	K(0.865, 0.112, -0.661, -0.043, 15.5, 51.7, -34.9),
	K(0.91, 0.083, -0.456, -0.009, 8.7, 34.2, -21.8),
	K(0.955, 0.044, -0.235, 0.006, 3.9, 16.8, -10.7),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- one hand: a short, quick chop off the wrist (hand and forearm kept in view)
MeleeMoves.AxeJab = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): arc model (tools/anim/melee_arcs.py, user 2026-12-01 'angles dont make sense'): the arm turns about the chest in one plane, the haft out along it (trailing on the wind-up, snapping past after contact), the edge facing the travel; out to the upper right
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0243, -0.241, -0.046, 0.033, -8.8, -20.4, 9.4),
	K(0.0486, -0.476, -0.071, 0.006, -19.0, -39.0, 18.1),
	K(0.0729, -0.692, -0.089, -0.079, -32.4, -55.1, 24.6),
	K(0.0971, -0.876, -0.111, -0.219, -53.1, -67.5, 25.4),
	K(0.1093, -0.948, -0.122, -0.304, -68.0, -71.1, 22.0),
	K(0.1214, -1.019, -0.150, -0.404, -86.8, -74.3, 14.7),
	K(0.1336, -1.068, -0.174, -0.507, -104.6, -74.4, 8.9),
	K(0.1457, -1.114, -0.218, -0.621, -122.3, -74.1, 3.3),
	K(0.17, -1.158, -0.324, -0.855, -140.8, -69.8, 9.3), -- drawn across to the lower left
	K(0.1781, -1.162, -0.323, -0.856, -148.2, -69.7, -3.2),
	K(0.1863, -1.164, -0.324, -0.860, -155.3, -69.0, -15.3),
	K(0.2025, -1.165, -0.332, -0.877, -166.9, -66.3, -37.1),
	K(0.2188, -1.156, -0.340, -0.882, 4.6, -118.6, 111.6),
	K(0.235, -1.141, -0.354, -0.900, 2.9, -127.9, 89.5), -- rising
	K(0.2591, -1.130, -0.352, -0.937, 4.6, -133.7, 68.7),
	K(0.2833, -1.090, -0.350, -0.970, 0.6, -135.6, 17.6), -- contact: up through the crosshair
	K(0.3216, -0.999, -0.544, -1.006, 17.0, -145.6, 34.0),
	K(0.36, -1.034, -0.283, -1.006, 22.1, -147.9, 23.3), -- out to the upper right
	K(0.43, -1.032, -0.263, -0.995, 27.6, -149.4, 12.6),
	K(0.5, -1.027, -0.222, -0.974, 15.3, -137.6, 23.1), -- past the right edge
	K(0.63, -1.034, -0.461, -0.742, 3.3, -124.3, 32.0),
	K(0.76, -0.995, -0.628, -0.460, -10.0, -105.9, 8.2), -- recovery: back down and up from below on the right
	K(0.8, -0.924, -0.598, -0.339, -18.8, -101.2, -2.8),
	K(0.81, -0.900, -0.583, -0.306, 140.4, -82.7, 154.4),
	K(0.815, -0.887, -0.576, -0.291, 121.1, -83.8, 134.0),
	K(0.82, -0.873, -0.570, -0.275, 109.2, -84.1, 121.6),
	K(0.825, -0.857, -0.563, -0.261, 96.9, -84.0, 108.8),
	K(0.8275, -0.849, -0.560, -0.254, 85.3, -83.7, 96.7),
	K(0.83, -0.841, -0.557, -0.247, 75.2, -83.2, 86.1),
	K(0.8325, -0.832, -0.554, -0.240, 60.2, -81.6, 70.1),
	K(0.835, -0.824, -0.550, -0.233, 48.2, -79.8, 57.3),
	K(0.84, -0.805, -0.544, -0.221, 40.1, -77.7, 48.5),
	K(0.845, -0.788, -0.533, -0.205, 30.8, -72.9, 37.6),
	K(0.85, -0.771, -0.522, -0.190, 23.1, -62.8, 26.8),
	K(0.86, -0.732, -0.501, -0.162, 14.2, -41.8, 13.7),
	K(0.88, -0.644, -0.460, -0.116, 7.5, -20.7, 5.5),
	K(0.92, -0.448, -0.342, -0.038, 0.0, 0.0, 0.0),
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
MeleeMoves.HawkChop = { -- authored in camera space (tools/anim/melee_clips/Hawk.json, melee_author.py): arc model (tools/anim/melee_arcs.py, user 2026-12-01 'angles dont make sense'): the arm turns about the right shoulder in one plane, the haft out along it (trailing on the wind-up, snapping past after contact), the edge facing the travel; contact: the head through the crosshair, arm out
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.03, 0.049, -0.051, -0.054, 3.8, 18.5, -14.3),
	K(0.06, 0.094, -0.089, -0.129, 9.6, 37.6, -29.5),
	K(0.09, 0.133, -0.112, -0.223, 20.4, 56.4, -49.4), -- the elbow lifts, the head tips back
	K(0.125, 0.118, -0.175, -0.244, 33.0, 53.3, -47.2),
	K(0.16, 0.109, -0.210, -0.283, 45.0, 50.5, -44.1), -- wind-up: cocked high at the upper right, the head trailing
	K(0.2, 0.118, -0.174, -0.246, 29.8, 54.1, -47.9), -- the drive starts: the elbow leads
	K(0.225, 0.138, -0.089, -0.246, 9.3, 59.2, -50.2), -- the head still behind
	K(0.235, 0.156, -0.041, -0.254, -4.6, 63.0, -49.2),
	K(0.245, 0.162, 0.015, -0.276, -19.1, 65.2, -48.0), -- contact: the head through the crosshair, arm out
	K(0.265, 0.189, 0.068, -0.325, -46.7, 70.2, -38.5),
	K(0.285, 0.183, 0.119, -0.404, -74.9, 70.7, -29.4), -- follow-through: the wrist snaps over
	K(0.3125, 0.190, 0.101, -0.454, -105.5, 71.2, -14.4),
	K(0.34, 0.170, 0.070, -0.517, -128.4, 68.5, -8.0), -- off the bottom left
	K(0.5, 0.175, 0.089, -0.482, -147.5, 65.8, -2.8), -- below the screen
	K(0.544, 0.242, 0.065, -0.277, -128.8, 70.5, -0.5),
	K(0.588, 0.338, -0.033, -0.192, -129.1, 72.3, 23.7),
	K(0.632, 0.384, -0.144, -0.096, -94.6, 74.2, 21.6),
	K(0.676, 0.348, -0.294, 0.024, -23.5, 69.2, -20.4),
	K(0.72, 0.184, -0.431, 0.143, 16.0, 51.1, -50.9), -- recovery: back up from below on the right
	K(0.8133, 0.149, -0.266, 0.117, 3.4, 35.6, -28.7),
	K(0.9067, 0.084, -0.121, 0.073, -0.8, 18.0, -13.3),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
MeleeMoves.HawkHook = { -- authored in camera space (tools/anim/melee_clips/Hawk.json, melee_author.py): arc model (tools/anim/melee_arcs.py, user 2026-12-01 'angles dont make sense'): the arm turns about the right shoulder in one plane, the haft out along it (trailing on the wind-up, snapping past after contact), the edge facing the travel; carried on, the wrist rolls over
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.02, 0.002, -0.130, -0.046, 11.3, 10.0, -19.3),
	K(0.04, 0.003, -0.237, -0.116, 26.6, 19.6, -39.2),
	K(0.06, 0.002, -0.319, -0.208, 46.0, 27.2, -60.6),
	K(0.08, 0.001, -0.369, -0.315, 69.2, 31.6, -83.8), -- drawn back out right
	K(0.1033, -0.018, -0.403, -0.366, 75.3, 26.7, -71.4),
	K(0.1267, -0.038, -0.406, -0.417, 82.4, 20.8, -59.8),
	K(0.15, -0.056, -0.378, -0.460, 90.6, 13.9, -48.9), -- the body turns: the elbow leads, the head trails
	K(0.1633, -0.047, -0.416, -0.437, 81.7, 21.9, -60.9),
	K(0.1767, -0.037, -0.416, -0.406, 74.0, 28.7, -73.6),
	K(0.19, -0.029, -0.379, -0.376, 67.6, 34.0, -87.4), -- accelerating
	K(0.2003, 0.027, -0.371, -0.362, 65.6, 46.1, -101.4),
	K(0.2107, 0.072, -0.327, -0.363, 64.7, 56.1, -117.4),
	K(0.221, 0.098, -0.253, -0.385, 64.6, 64.0, -135.2), -- contact: across the crosshair
	K(0.2373, 0.129, -0.245, -0.433, 88.1, 71.3, -171.5),
	K(0.2537, 0.132, -0.221, -0.499, 119.2, 72.8, -216.9),
	K(0.27, 0.102, -0.187, -0.578, 141.8, 70.2, -255.3), -- carried on, the wrist rolls over
	K(0.3, 0.075, -0.221, -0.627, 151.3, 59.0, -280.4),
	K(0.33, 0.001, -0.253, -0.676, 154.2, 49.7, -300.7), -- off the left
	K(0.5, 0.017, -0.243, -0.660, 151.4, 40.4, -313.7), -- below the screen
	K(0.5367, 0.111, -0.327, -0.594, 153.0, 36.8, -289.4),
	K(0.5733, 0.177, -0.412, -0.514, 154.5, 38.5, -264.6),
	K(0.61, 0.212, -0.491, -0.426, 152.2, 44.8, -238.2),
	K(0.6467, 0.215, -0.557, -0.332, 141.6, 53.2, -206.9),
	K(0.6833, 0.188, -0.602, -0.238, 117.0, 58.8, -165.3),
	K(0.72, 0.138, -0.619, -0.152, 84.9, 55.0, -119.5), -- recovery: back up from below on the right
	K(0.776, 0.199, -0.489, -0.109, 51.8, 58.6, -80.6),
	K(0.832, 0.213, -0.353, -0.058, 23.3, 50.3, -46.3),
	K(0.888, 0.180, -0.221, -0.014, 8.6, 35.5, -25.2),
	K(0.944, 0.105, -0.101, 0.009, 2.0, 18.2, -11.3),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- TRENCH KNIFE: a straight stab and a punch that turns the knuckle guard into the face, both up through the crosshair
MeleeMoves.KarambitSlash = { -- authored in camera space (tools/anim/melee_clips/Karambit.json, melee_author.py): the user's video Cod83-AX3WA 10.20-10.90 s: dips below the screen, comes up low left with the claw out left, rises across to the right and off, back up from the bottom right (its key poses, smooth)
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.055, 0.051, -0.335, 0.224, 15.3, 1.6, 1.7),
	K(0.11, 0.103, -0.633, 0.415, 30.6, 3.7, 3.0), -- video 0.11 s: dipped below the screen (lowered over ~6 frames, not dropped)
	K(0.117, 0.061, -0.456, 0.621, 11.3, -1.6, 5.7),
	K(0.124, -0.000, -0.225, 0.762, -8.0, -7.5, 6.6),
	K(0.131, -0.073, 0.035, 0.824, -27.5, -13.3, 5.4),
	K(0.138, -0.149, 0.296, 0.799, -47.7, -18.4, 2.2),
	K(0.145, -0.219, 0.529, 0.692, -68.8, -22.1, -2.8), -- video 0.14 s: below: the claw turning through down (unseen)
	K(0.15, -0.077, 0.571, 0.707, -70.0, -2.5, -11.8),
	K(0.155, 0.136, 0.600, 0.665, -75.2, 18.6, -11.2),
	K(0.16, 0.340, 0.536, 0.601, -82.1, 46.4, -16.8),
	K(0.165, 0.396, 0.371, 0.661, -51.4, 72.4, -61.7),
	K(0.17, 0.266, 0.252, 0.801, 12.5, 61.2, -133.2),
	K(0.175, 0.084, 0.178, 0.889, 25.0, 42.2, -145.7),
	K(0.18, -0.029, 0.114, 0.910, 38.2, 25.6, -164.7), -- video 0.18 s: below: the claw turned over to the left (unseen)
	K(0.285, -0.154, 0.451, 0.199, 27.0, 30.0, -157.0), -- video 0.28 s: contact: rising across, the claw out left
	K(0.36, -0.183, 0.291, -0.258, 5.9, 24.7, -144.9), -- video 0.36 s: up right, the claw trailing
	K(0.3875, 0.118, 0.128, -0.509, -9.8, 42.5, -141.8),
	K(0.415, 0.391, -0.080, -0.844, -31.6, 60.0, -129.6),
	K(0.4425, 0.612, -0.348, -1.240, -79.8, 72.4, -89.5),
	K(0.47, 0.765, -0.683, -1.663, -145.0, 66.6, -31.4), -- video 0.47 s: off right, the claw still trailing
	K(0.4786, 0.646, -0.583, -1.478, -116.1, 53.9, -44.9),
	K(0.4871, 0.634, -0.597, -1.337, -110.0, 45.8, -32.5),
	K(0.4957, 0.578, -0.613, -1.172, -99.2, 31.8, -20.8),
	K(0.5043, 0.466, -0.699, -0.934, -79.6, 14.1, -12.7),
	K(0.5129, 0.363, -0.917, -0.711, -55.9, 0.3, -8.4),
	K(0.5214, 0.317, -1.175, -0.596, -34.7, -6.3, -6.4),
	K(0.53, 0.350, -1.402, -0.564, -16.0, -8.2, 0.2), -- video 0.53 s: off right, the claw turning through down (unseen)
	K(0.555, 0.331, -1.537, -0.268, 6.5, -3.3, 2.7),
	K(0.58, 0.305, -1.605, -0.060, 28.8, 2.1, 3.1), -- video 0.58 s: off bottom right, the claw back right (unseen)
	K(0.74, 0.099, -0.722, -0.307, 38.5, 5.1, 1.5), -- video 0.74 s: back up
	K(0.87, 0.015, -0.589, -0.371, 47.3, 5.2, 2.3), -- video 0.87 s: settling
	K(0.935, 0.009, -0.343, -0.152, 23.7, 2.4, 1.7),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

MeleeMoves.KarambitStab = { -- authored in camera space (tools/anim/melee_clips/Karambit.json, melee_author.py): the user's video Cod83-AX3WA 11.20-11.95 s: dips below the screen, rises at the centre, a big cut up past the top left and out the left, back from the bottom right (its key poses, smooth)
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.03, 0.034, -0.283, -0.044, 19.3, 2.5, 3.0),
	K(0.06, 0.048, -0.508, -0.138, 38.8, 4.2, 4.2), -- video 0.06 s: dipped
	K(0.105, -0.038, -0.309, -0.425, 51.9, 8.2, -1.3),
	K(0.15, -0.135, -0.072, -0.717, 65.3, 11.4, -7.4), -- video 0.15 s: up at the centre
	K(0.22, -0.140, 0.079, -0.754, 67.9, 14.4, -10.6), -- video 0.22 s: contact: the big cut up left
	K(0.27, -0.201, 0.400, -0.377, 67.6, 9.3, -2.5), -- video 0.27 s: across to the left
	K(0.34, -0.406, 1.005, 0.028, 71.4, 10.0, -3.5), -- video 0.34 s: off left
	K(0.445, -0.187, 0.281, 0.204, 58.2, 8.4, -3.6),
	K(0.55, 0.051, -0.403, 0.377, 46.2, 4.8, 2.5), -- video 0.55 s: under the screen
	K(0.75, 0.070, -0.739, -0.280, 38.4, 2.3, 1.0), -- video 0.75 s: back from the bottom right
	K(0.875, 0.035, -0.399, -0.115, 19.2, 1.1, 0.7),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- The plain knife's two swings (Blender: tools/anim/melee_clips/Knife.json -> melee_author.py, reviewed with melee.py).
-- 2026-12-01 (user: "smoother", "swift", "remember for anims we use blender"): re-solved on the R6 hold, retimed so the
-- cut lands early and the return is the long soft part, no solved in-between keys (their independent rolls wobbled the
-- blade), the edge-lead capped so the R6 arm stays below the hand. Each move outlasts the knife's Cooldown: the next
-- click starts during the return and blends out of it (Combat/Knife), so slashes chain instead of settling first.
MeleeMoves.KnifeSwing1 = { -- authored in camera space (tools/anim/melee_clips/Knife.json, melee_author.py): the user's knife refs (2026-11-30, knife_hold_ss1 -> knife_swing1_end_ss2): cocked a touch left, a smooth swing right across the screen and out the bottom right, back to the hold | 2026-12-01 retimed swift (user: "needs to be swift"): the cut lands early, the return is the long soft part
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.035, -0.049, 0.223, 0.001, -3.9, -13.8, 13.3),
	K(0.07, -0.138, 0.418, -0.029, -3.9, -29.2, 25.8), -- cocked left
	K(0.15, -0.178, 0.254, 0.173, 2.4, -27.6, 26.6), -- swinging right
	K(0.185, -0.054, 0.079, 0.219, 5.6, -16.7, 20.8),
	K(0.22, 0.042, -0.108, 0.239, 10.5, -7.2, 13.8), -- contact: right of centre
	K(0.265, 0.193, -0.588, 0.160, 31.4, -4.9, 14.8),
	K(0.31, 0.345, -0.986, 0.040, 52.3, -2.9, 16.9), -- out the bottom right (ss2)
	K(0.42, 0.517, -1.143, 0.052, 49.4, 13.8, 5.2), -- held off screen
	K(0.5, 0.453, -0.830, 0.172, 29.0, 5.3, 18.8),
	K(0.58, 0.271, -0.475, 0.231, 13.1, -10.5, 26.7),
	K(0.66, -0.001, -0.114, 0.181, -0.3, -30.1, 27.8), -- back up
	K(0.83, 0.015, -0.043, 0.105, -2.3, -14.6, 13.9),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

MeleeMoves.KnifeSwing2 = { -- authored in camera space (tools/anim/melee_clips/Knife.json, melee_author.py): the user's knife refs + game study (2026-11-30: CS / CoD / Valorant backhand): the knife cocked tip-up at the upper right, the wrist rolls it through a diagonal cut down to the bottom left so the blade turns ~120 deg and the edge leads the cut, one hand, back | 2026-12-01 retimed swift (user: "needs to be swift"): the cut lands early, the return is the long soft part
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.05, 0.016, -0.025, 0.086, 13.1, -5.3, 8.6),
	K(0.1, 0.057, -0.029, 0.151, 27.0, -8.4, 18.3), -- cocked at the upper right, tip up-left
	K(0.145, -0.065, 0.128, 0.120, 13.6, -13.4, 14.7),
	K(0.19, -0.117, 0.329, 0.068, -0.2, -14.3, 15.6), -- cutting: the wrist rolls, edge leading
	K(0.27, -0.069, 0.619, -0.174, -20.6, -17.8, 11.1), -- contact: blade sweeping left through the centre
	K(0.36, -0.168, 0.916, -0.749, -44.0, -21.3, 1.3), -- follow-through: blade down-left at the bottom left
	K(0.47, -0.093, 0.914, -0.860, -44.9, -21.0, 0.8), -- held
	K(0.595, -0.100, 0.640, -0.523, -29.7, -19.9, 5.4),
	K(0.72, -0.101, 0.367, -0.229, -14.6, -18.2, 9.9), -- back
	K(0.86, -0.034, 0.187, -0.102, -7.8, -8.3, 6.0),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

MeleeMoves.KarambitInspect = { -- authored in camera space (tools/anim/melee_clips/Karambit.json, melee_author.py): the user's inspect video PoLxoSm76P0 0.5-4.3 s (Blender): up with a flip, a flip at the top, sways right and down, back up, a flip, presented, the wrist turns it over for a long look (handle up, claw lower left), turned away, swung low left with a spin, caught claw up, back to rest
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0263, -0.102, -0.024, -0.035, 3.4, -4.7, 5.9), -- video 0.60 s: rising
	K(0.0526, -0.157, -0.033, -0.340, 6.0, 0.7, -2.5), -- video 0.70 s: up, flip
	K(0.0658, -0.108, -0.193, -0.438, 19.0, 1.7, 1.7),
	K(0.0789, -0.051, -0.323, -0.557, 31.9, 3.6, 5.7), -- video 0.80 s: flip
	K(0.1052, -0.092, -0.164, -0.355, 18.6, -0.8, 6.2),
	K(0.1316, -0.144, 0.024, -0.180, 5.3, -5.5, 5.6), -- video 1.00 s: at the top
	K(0.1579, -0.094, -0.132, -0.601, 23.6, 1.5, 4.0), -- video 1.10 s: flip
	K(0.1974, -0.051, -0.156, 0.005, 5.3, -3.6, 5.8), -- video 1.25 s: sways right and down
	K(0.2368, -0.146, -0.036, -0.424, 16.4, -1.2, 4.8), -- video 1.40 s: back up
	K(0.2632, -0.150, -0.086, -0.396, 7.5, -6.0, 8.2), -- video 1.50 s: flip
	K(0.2895, -0.142, 0.183, -0.250, -15.3, -8.9, 9.0), -- video 1.60 s: presented, claw down right
	K(0.297, -0.037, 0.189, -0.231, -18.3, 7.5, -3.2),
	K(0.3045, 0.138, 0.248, -0.248, -25.3, 23.4, -0.8),
	K(0.312, 0.320, 0.313, -0.337, -40.8, 45.2, 1.3),
	K(0.3196, 0.423, 0.226, -0.447, -55.9, 75.4, -5.2),
	K(0.3233, 0.391, 0.121, -0.427, 20.7, 84.4, -90.3),
	K(0.3271, 0.334, 0.030, -0.392, 75.1, 73.1, -153.2),
	K(0.3346, 0.169, -0.086, -0.294, 74.3, 51.3, -158.7),
	K(0.3421, 0.030, -0.150, -0.248, 76.4, 35.4, -162.7), -- video 1.80 s: turned over for a look (handle up, claw down left)
	K(0.5, 0.047, -0.089, -0.227, 74.7, 37.5, -162.4), -- video 2.40 s: look
	K(0.6579, 0.034, -0.133, -0.231, 76.4, 35.4, -162.7), -- video 3.00 s: look
	K(0.7974, 0.044, -0.121, -0.281, 84.2, 36.0, -165.1), -- video 3.53 s: look
	K(0.8102, 0.198, 0.032, -0.227, 73.5, 57.7, -153.6),
	K(0.8229, 0.286, 0.243, -0.169, 32.5, 74.8, -111.9),
	K(0.8293, 0.298, 0.361, -0.142, -12.4, 75.0, -66.6),
	K(0.8357, 0.289, 0.482, -0.115, -41.7, 68.0, -36.9),
	K(0.8485, 0.204, 0.714, -0.071, -62.0, 47.6, -15.9),
	K(0.8613, 0.042, 0.906, -0.040, -68.9, 25.4, -8.2),
	K(0.874, -0.175, 1.029, -0.025, -72.1, 2.8, -3.9),
	K(0.8868, -0.415, 1.069, -0.025, -73.8, -20.0, -0.6), -- video 3.87 s: swung low left, spinning
	K(0.8932, -0.326, 0.795, 0.081, -50.0, -15.3, 4.3),
	K(0.8996, -0.234, 0.479, 0.082, -27.3, -9.2, 6.8),
	K(0.906, -0.152, 0.165, -0.029, -5.0, -2.6, 6.7),
	K(0.9124, -0.092, -0.104, -0.243, 17.2, 3.5, 4.1),
	K(0.9188, -0.062, -0.293, -0.532, 40.0, 8.2, -0.7),
	K(0.9252, -0.064, -0.380, -0.855, 63.2, 10.6, -6.9),
	K(0.9316, -0.096, -0.357, -1.169, 86.7, 10.3, -13.6), -- video 4.04 s: caught, claw up
	K(0.9368, -0.093, -0.364, -1.159, 86.7, 10.6, -13.6), -- video 4.06 s: settles on the catch, then eases out into the exact rest (0.32 s, smoothstep)
	K(0.9425, -0.086, -0.372, -1.131, 84.6, 10.7, -13.1),
	K(0.9483, -0.068, -0.390, -1.055, 79.0, 11.0, -11.8),
	K(0.954, -0.043, -0.406, -0.936, 70.6, 11.1, -9.8),
	K(0.9598, -0.018, -0.407, -0.784, 60.1, 10.8, -7.5),
	K(0.9655, 0.002, -0.382, -0.615, 48.6, 9.8, -5.1),
	K(0.9713, 0.015, -0.329, -0.445, 36.8, 8.1, -3.0),
	K(0.977, 0.019, -0.253, -0.290, 25.4, 6.1, -1.4),
	K(0.9828, 0.015, -0.165, -0.164, 15.4, 3.8, -0.5),
	K(0.9885, 0.009, -0.083, -0.073, 7.3, 1.9, -0.1),
	K(0.9943, 0.003, -0.023, -0.019, 2.0, 0.5, 0.0),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
MeleeMoves.KarambitHook = { -- authored in camera space (tools/anim/melee_clips/Karambit.json, melee_author.py): the user's video Cod83-AX3WA 12.27-13.20 s: raised centre right, the ring on top and the claw hanging down left, hooking with a small wobble, turned over and pulled down off the bottom, back from the bottom right (its key poses, smooth)
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.045, 0.067, -0.398, 0.226, 12.2, 2.8, 1.1),
	K(0.09, 0.132, -0.772, 0.429, 24.4, 5.8, 1.6), -- video 0.09 s: dipped below the screen (lowered over ~6 frames, not dropped)
	K(0.1, 0.088, -0.585, 0.633, 2.8, 0.9, 3.4),
	K(0.11, 0.020, -0.345, 0.753, -18.6, -4.9, 2.8),
	K(0.12, -0.063, -0.087, 0.771, -40.2, -10.6, -0.5),
	K(0.13, -0.150, 0.151, 0.688, -62.4, -15.3, -6.2), -- video 0.13 s: below: the claw turning through down (unseen)
	K(0.1357, 0.050, 0.166, 0.680, -63.1, 5.7, -9.1),
	K(0.1414, 0.270, 0.140, 0.614, -67.3, 27.9, -8.2),
	K(0.1471, 0.438, 0.027, 0.535, -70.8, 52.5, -11.6),
	K(0.1529, 0.491, -0.162, 0.513, -50.5, 76.0, -38.8),
	K(0.1557, 0.467, -0.262, 0.529, 4.1, 79.4, -95.3),
	K(0.1586, 0.421, -0.354, 0.544, 44.4, 72.4, -137.4),
	K(0.1643, 0.279, -0.509, 0.561, 63.2, 53.0, -156.0),
	K(0.17, 0.144, -0.615, 0.529, 75.3, 33.3, -171.5), -- video 0.17 s: below: the claw turned down left (unseen)
	K(0.24, -0.020, -0.157, -0.271, 72.5, 32.1, -170.6), -- video 0.24 s: risen: ring up, claw down left
	K(0.31, -0.053, 0.093, -0.189, 53.1, 26.9, -168.0), -- video 0.31 s: hooking
	K(0.36, -0.096, 0.034, -0.228, 51.7, 31.2, -162.1), -- video 0.36 s: held
	K(0.41, 0.021, -0.028, -0.196, 53.0, 31.0, -168.5), -- video 0.41 s: contact: pulled
	K(0.5, 0.101, -0.502, 0.616, 40.4, 27.2, -162.3), -- video 0.50 s: off the bottom
	K(0.5086, 0.194, -0.453, 0.612, 30.2, 41.0, -147.0),
	K(0.5171, 0.356, -0.397, 0.554, 22.9, 58.1, -139.1),
	K(0.5257, 0.504, -0.300, 0.441, -24.4, 75.3, -83.6),
	K(0.53, 0.512, -0.217, 0.411, -63.7, 66.9, -36.0),
	K(0.5343, 0.492, -0.134, 0.392, -75.4, 53.3, -15.4),
	K(0.5429, 0.306, -0.072, 0.496, -65.8, 24.7, -8.0),
	K(0.5514, 0.109, -0.114, 0.580, -57.1, 4.6, -8.0),
	K(0.56, -0.048, -0.157, 0.599, -54.0, -11.1, -6.8), -- video 0.56 s: below: the claw turning through down (unseen)
	K(0.575, -0.003, -0.404, 0.642, -33.0, -9.5, -2.7),
	K(0.59, 0.052, -0.654, 0.594, -12.2, -6.6, 0.5),
	K(0.605, 0.109, -0.875, 0.460, 8.2, -2.8, 2.5),
	K(0.62, 0.161, -1.040, 0.255, 28.5, 1.5, 3.1), -- video 0.62 s: below: the claw back right (unseen)
	K(0.78, 0.073, -0.738, -0.281, 38.3, 2.6, 1.1), -- video 0.78 s: back from the bottom right
	K(0.89, 0.037, -0.399, -0.116, 19.2, 1.2, 0.8),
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

-- V (quick-knife from a gun, user 2026-12-01: "swings across ... then doesnt come back up ... a slash off screen"): where
-- each knife-slot swing stops (u, just past the cut while it still travels) and the camera-space throw that carries it off
-- the screen from there (Viewmodel QUICK_EXIT); the knife slot itself still plays the whole move, return included
MeleeMoves.OFF = {
	KnifeSwing1 = { u = 0.3, exit = Vector3.new(0.8, -0.9, 0.15) }, -- travelling right: on off the right edge and down
	KnifeSwing2 = { u = 0.32, exit = Vector3.new(-0.6, -1.0, 0.15) }, -- travelling down-left: on off the bottom left
	KarambitSlash = { u = 0.46, exit = Vector3.new(0.75, -0.55, 0.1) }, -- whipping out the right edge
	KarambitHook = { u = 0.47, exit = Vector3.new(0.3, -1.0, 0.1) }, -- ripping down off the bottom
	KarambitStab = { u = 0.5, exit = Vector3.new(0.4, -0.95, 0.1) }, -- pulled out down to the bottom right
	HawkChop = { u = 0.3, exit = Vector3.new(-0.4, -1.0, 0.1) }, -- chopped on down off the bottom left
	HawkHook = { u = 0.29, exit = Vector3.new(-0.9, -0.45, 0.1) }, -- hooked on off the left
}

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
local SPINS = { { 0.045, 0.09, 360 }, { 0.125, 0.17, 360 }, { 0.24, 0.285, 360 }, { 0.885, 0.935, 360 } } -- (u from, u to, degrees:
-- the video PoLxoSm76P0's flips at 0.67-0.84 s, 0.98-1.15 s, 1.41-1.58 s and the spin as it swings low left, 3.86-4.05 s)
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
