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
	K(0.06, -0.157, -0.196, -0.030, -7.1, 12.3, -10.8),
	K(0.12, -0.301, -0.403, -0.080, -12.0, 25.6, -20.8), -- a small sink, the head tips back
	K(0.21, -0.289, -0.475, -0.088, -4.5, 24.1, -4.5),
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
	K(0.665, -0.310, -0.345, -0.123, -9.3, 41.6, -150.3),
	K(0.71, -0.800, -0.646, 0.049, -6.7, 14.0, -100.8), -- carried back across low, out of view
	K(0.765, -1.150, -0.598, -0.231, -6.4, -41.3, -92.8),
	K(0.82, -0.616, -0.529, 0.356, -6.8, 5.5, -69.3), -- recovery: hauled back up from below on the right
	K(0.88, -0.414, -0.576, 0.143, 7.6, -6.6, -24.9),
	K(0.94, -0.213, -0.254, 0.106, -0.5, -0.1, -18.7),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- a flat cleave: laid over on its side, swept from the right across to the left
MeleeMoves.AxeCleave = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): arc model (tools/anim/melee_arcs.py, user 2026-12-01 'angles dont make sense'): the arm turns about the chest in one plane, the haft out along it (trailing on the wind-up, snapping past after contact), the edge facing the travel; follow-through down-left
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
	K(0.4617, 0.144, -0.702, -0.643, 125.8, 74.4, -211.0),
	K(0.4809, 0.029, -0.739, -0.514, 72.9, 73.2, -165.8),
	K(0.5, -0.116, -0.747, -0.411, 41.9, 64.0, -142.7), -- follow-through down-left
	K(0.55, -0.127, -0.769, -0.424, 56.3, 66.4, -173.7),
	K(0.6, -0.146, -0.816, -0.467, 72.0, 65.3, -206.0), -- off the bottom left
	K(0.6275, -0.242, -0.815, -0.269, 48.2, 57.8, -176.7),
	K(0.655, -0.325, -0.786, -0.128, 39.1, 45.6, -173.2),
	K(0.6825, -0.614, -0.594, 0.011, 16.8, 19.0, -163.3),
	K(0.71, -0.892, -0.962, -0.046, 25.5, 6.0, -106.6), -- carried back across low, out of view
	K(0.765, -1.053, -0.936, -0.328, 37.2, -34.2, -65.1),
	K(0.82, -0.514, -0.867, 0.205, 29.0, 16.7, -76.4), -- recovery: back up from below on the right
	K(0.865, -0.291, -0.788, 0.019, 26.3, 10.5, -30.3),
	K(0.91, -0.180, -0.521, 0.041, 15.0, 11.2, -24.8),
	K(0.955, -0.104, -0.244, 0.043, 4.6, 7.5, -17.8),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- one hand: a short, quick chop off the wrist (hand and forearm kept in view)
MeleeMoves.AxeJab = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): arc model (tools/anim/melee_arcs.py, user 2026-12-01 'angles dont make sense'): the arm turns about the chest in one plane, the haft out along it (trailing on the wind-up, snapping past after contact), the edge facing the travel; carried on across
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0333, -0.021, -0.324, -0.083, 12.9, 15.6, -14.0),
	K(0.0667, -0.110, -0.630, -0.201, 30.7, 27.0, -32.9),
	K(0.1, -0.269, -0.899, -0.328, 53.3, 31.7, -56.3), -- drawn back to the right
	K(0.14, -0.270, -0.926, -0.352, 56.1, 28.8, -40.5),
	K(0.18, -0.273, -0.936, -0.379, 61.5, 25.3, -26.3),
	K(0.22, -0.279, -0.929, -0.407, 69.3, 21.6, -13.6), -- wound back out right, the head trailing
	K(0.24, -0.268, -0.937, -0.398, 61.4, 25.4, -26.5),
	K(0.26, -0.260, -0.928, -0.390, 55.9, 29.0, -40.9),
	K(0.28, -0.255, -0.901, -0.384, 53.1, 31.9, -57.1), -- the sweep: the arms lead
	K(0.2933, -0.228, -0.895, -0.383, 50.0, 39.1, -70.5),
	K(0.3067, -0.203, -0.875, -0.390, 48.7, 44.8, -85.6),
	K(0.32, -0.183, -0.843, -0.406, 49.2, 48.5, -102.5), -- contact: level through the crosshair
	K(0.3333, -0.005, -0.811, -0.519, 71.8, 66.3, -134.5),
	K(0.3467, 0.111, -0.770, -0.714, 129.3, 68.8, -200.9),
	K(0.3733, 0.006, -0.827, -0.642, 105.0, 62.4, -196.8),
	K(0.4, -0.154, -0.846, -0.519, 70.4, 60.7, -168.8), -- carried on across
	K(0.45, -0.171, -0.865, -0.532, 83.7, 60.2, -198.7),
	K(0.5, -0.204, -0.906, -0.576, 94.4, 56.7, -225.9), -- off the left
	K(0.528, -0.290, -0.899, -0.345, 66.3, 56.4, -188.1),
	K(0.556, -0.330, -0.905, -0.228, 57.6, 48.9, -180.8),
	K(0.584, -0.412, -0.850, -0.092, 45.4, 37.3, -176.1),
	K(0.612, -0.736, -0.608, 0.017, 19.1, 8.8, -163.7),
	K(0.64, -0.919, -1.030, -0.099, 33.7, 3.5, -107.3), -- carried back across low, out of view
	K(0.71, -0.997, -1.017, -0.386, 48.3, -29.1, -59.2),
	K(0.78, -0.495, -0.956, 0.105, 42.1, 19.2, -80.5), -- recovery: back up from below on the right
	K(0.835, -0.233, -0.823, -0.049, 32.7, 17.2, -32.3),
	K(0.89, -0.143, -0.554, -0.003, 19.4, 15.7, -26.4),
	K(0.945, -0.079, -0.267, 0.022, 7.0, 9.9, -17.9),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- KATANA: a fast diagonal draw from high right to low left (twice in the combo, round a flat cut)
MeleeMoves.KatanaDiag = { -- authored in camera space (tools/anim/melee_clips/Tsukiyo.json, melee_author.py): DI2 katana (623 rest, 632.4 mid-cut)
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0932, -0.002, 0.193, -0.444, -8.1, -1.0, 11.5), -- anticipation
	K(0.1491, -0.216, 0.250, -0.432, 11.7, -8.5, 4.6),
	K(0.205, -0.301, 0.397, -0.464, 26.4, -8.4, -2.7), -- raised high right
	K(0.2422, -0.201, 0.387, -0.557, 26.3, -8.5, 0.9),
	K(0.2795, -0.210, 0.332, -0.631, 24.8, -3.0, 1.5), -- strike
	K(0.3114, -0.340, 0.259, -0.770, 26.7, -18.6, 0.7),
	K(0.3377, -0.349, 0.214, -0.786, 25.4, -11.1, -3.0, 0, 0.000, -0.025, 0.000, 0.0, -20.0),
	K(0.364, -0.321, 0.149, -0.844, 28.5, -3.7, -0.3, 0, 0.000, -0.050, 0.000, 0.0, -40.0), -- contact (DI2 632.4)
	K(0.4109, -0.345, -0.084, -1.037, 40.5, -9.5, -11.1, 0, 0.000, -0.050, 0.000, 0.0, -20.0),
	K(0.4579, -0.354, -0.263, -1.269, 54.7, -17.5, -16.1, 0, 0.000, -0.050, 0.000),
	K(0.4929, -0.383, -0.406, -1.417, 66.2, -16.2, -26.1, 0, -0.350, -0.725, 0.150),
	K(0.527, -0.414, -0.505, -1.584, 80.6, -18.0, -31.5, 0, -0.700, -1.400, 0.300), -- follow-through: the blade swings down through the cut and out the bottom
	K(0.5883, -0.341, -0.715, -1.639, 82.9, -19.5, -32.9, 0, -0.700, -1.400, 0.300),
	K(0.6496, -0.233, -0.994, -1.596, 76.7, -15.4, -36.9, 0, -0.700, -1.400, 0.300, 10.0, 0.0), -- held low
	K(0.6978, -0.119, -0.907, -1.185, 61.0, -8.4, -28.3, 0, -0.700, -1.400, 0.300, 10.0, 0.0),
	K(0.746, -0.017, -0.748, -0.770, 45.9, -5.5, -15.8, 0, -0.700, -1.400, 0.300, 10.0, 0.0),
	K(0.7942, 0.102, -0.566, -0.375, 31.1, -3.4, -11.6, 0, -0.350, -0.700, 0.150, 10.0, 0.0),
	K(0.8423, 0.223, -0.358, -0.027, 19.5, -4.6, -1.7, 0, 0.000, 0.000, 0.000, 10.0, 0.0), -- recovery from below, the blade kept low on the right (2026-12-01: it swept up the whole right side)
	K(0.9212, 0.111, -0.186, -0.005, 9.8, -2.2, -1.0, 0, 0.000, 0.000, 0.000, 5.0, 0.0),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- a flat horizontal cut across the view, the blade laid on its side (the Firebreak's cleave path)
MeleeMoves.KatanaFlat = { -- authored in camera space (tools/anim/melee_clips/Tsukiyo.json, melee_author.py): flat cut right to left
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0352, -0.017, 0.200, -0.317, 12.3, 1.6, 7.0), -- anticipation (a smaller dip, 2026-12-01: the start jerked)
	K(0.0579, -0.183, 0.229, -0.306, 20.6, -7.2, 3.7),
	K(0.0799, -0.176, 0.327, -0.291, 27.3, -16.5, 0.4), -- drawn out right
	K(0.0872, -0.122, 0.255, -0.297, 25.5, -16.0, 1.4),
	K(0.1071, -0.134, 0.161, -0.313, 23.0, -5.4, -0.9, 0, -0.050, 0.000, 0.000), -- accelerating
	K(0.1512, -0.111, 0.334, -0.204, 1.6, -7.5, 8.7, 0, -0.050, 0.000, 0.000),
	K(0.1753, -0.114, 0.459, -0.179, -10.4, -10.8, 12.4, 0, -0.025, 0.000, 0.000),
	K(0.2001, -0.110, 0.584, -0.190, -20.4, -14.7, 19.2), -- sweep
	K(0.2321, -0.458, 0.620, -0.278, -22.4, -46.9, 25.1, 0, 0.000, 0.000, 0.000, 0.0, 20.0),
	K(0.2501, -0.587, 0.587, -0.363, -14.1, -62.3, 39.3, 0, 0.000, 0.000, 0.000, 0.0, 30.0),
	K(0.2681, -0.672, 0.518, -0.453, 17.8, -72.8, 77.2, 0, 0.000, 0.000, 0.000, 0.0, 40.0),
	K(0.2841, -0.705, 0.427, -0.531, 63.7, -69.5, 128.0, 0, 0.000, 0.000, 0.000, 0.0, 50.0),
	K(0.3, -0.660, 0.326, -0.560, 77.2, -55.2, 146.9, 0, 0.000, 0.000, 0.000, 0.0, 60.0),
	K(0.335, -0.752, 0.319, -0.724, 97.0, -49.0, 179.4, 0, 0.000, 0.000, 0.000, 13.3, 60.0),
	K(0.369, -0.779, 0.296, -0.851, 102.6, -39.2, 198.1, 0, 0.000, 0.000, 0.000, 26.7, 60.0),
	K(0.403, -0.783, 0.267, -0.976, 103.9, -29.1, 213.9, 0, 0.000, 0.000, 0.000, 40.0, 60.0), -- contact: level across the centre
	K(0.437, -0.628, 0.171, -0.821, 86.5, -18.0, 199.3, 0, 0.000, 0.000, 0.000, 26.7, 60.0),
	K(0.471, -0.430, 0.147, -0.699, 73.1, -3.8, 189.2, 0, 0.000, 0.000, 0.000, 13.3, 60.0),
	K(0.5049, -0.216, 0.193, -0.632, 62.1, 12.2, 182.4, 0, 0.000, 0.000, 0.000, 0.0, 60.0),
	K(0.5331, -0.206, -0.037, -0.818, 73.8, 6.3, 171.5, 0, -0.050, -1.400, 0.300, 0.0, 60.0), -- out left
	K(0.5824, -0.206, -0.099, -0.815, 71.8, 11.4, 172.5, 0, -0.050, -1.400, 0.300, 0.0, 60.0),
	K(0.6317, -0.179, -0.161, -0.835, 67.5, 15.7, 180.1, 0, -0.050, -1.400, 0.300, 0.0, 60.0), -- held left, low
	K(0.6762, -0.123, -0.358, -0.896, 91.6, 9.2, 170.4, 0, -0.050, -1.400, 0.300, 0.0, 60.0),
	K(0.7207, -0.120, -0.459, -1.005, 114.0, -0.6, 164.2, 0, -0.050, -1.400, 0.300, 0.0, 60.0),
	K(0.7651, -0.159, -0.448, -1.113, 135.8, -12.0, 162.2, 0, -0.050, -1.400, 0.300, 0.0, 60.0),
	K(0.8003, -0.378, -0.369, -0.852, 131.0, -45.4, 156.9, 0, -0.038, -1.050, 0.225, 0.0, 45.0),
	K(0.8215, -0.431, -0.301, -0.682, 122.8, -62.8, 145.4, 0, -0.031, -0.875, 0.188, 0.0, 37.5),
	K(0.8427, -0.423, -0.240, -0.492, 86.1, -75.7, 104.9, 0, -0.025, -0.700, 0.150, 0.0, 30.0),
	K(0.8644, -0.352, -0.200, -0.299, 24.6, -70.4, 39.1, 0, -0.019, -0.525, 0.113, 0.0, 22.5),
	K(0.8861, -0.224, -0.190, -0.125, 8.2, -54.3, 17.9, 0, -0.012, -0.350, 0.075, 0.0, 15.0),
	K(0.9233, 0.157, -0.234, 0.098, 7.7, -20.2, 11.2), -- recovery from below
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
	K(0.03, 0.049, -0.034, -0.034, 0.1, 18.2, -11.0),
	K(0.06, 0.095, -0.056, -0.087, 0.3, 36.7, -21.5),
	K(0.09, 0.132, -0.066, -0.160, 0.7, 55.2, -32.1), -- the elbow lifts, the head tips back
	K(0.16, 0.124, -0.212, -0.195, 22.9, 53.9, -29.8), -- wind-up: cocked high, the fist kept in view at the right (user 2026-12-01: arm residue)
	K(0.2, 0.133, -0.094, -0.212, 10.0, 54.6, -31.3), -- the drive starts: the elbow leads
	K(0.225, 0.139, -0.010, -0.218, -8.9, 56.0, -32.9), -- the head still behind
	K(0.245, 0.147, 0.095, -0.246, -32.4, 57.8, -33.7), -- contact: the head through the crosshair, arm out
	K(0.265, 0.165, 0.155, -0.287, -51.8, 60.3, -31.5),
	K(0.285, 0.159, 0.209, -0.355, -69.1, 60.5, -32.1), -- follow-through: the wrist snaps over
	K(0.3125, 0.290, 0.155, -0.578, -127.9, 65.5, 9.9),
	K(0.34, 0.162, 0.183, -0.451, -101.8, 62.0, -28.3), -- off the bottom left
	K(0.5, 0.161, 0.205, -0.401, -115.7, 62.2, -26.2), -- below the screen
	K(0.544, 0.295, 0.117, -0.336, -128.9, 66.2, 3.2),
	K(0.588, 0.371, 0.034, -0.230, -117.6, 65.2, 20.4),
	K(0.632, 0.384, -0.085, -0.062, -72.8, 64.2, 10.5),
	K(0.676, 0.313, -0.253, 0.095, -23.1, 56.2, -15.0),
	K(0.72, 0.152, -0.367, 0.218, 4.1, 42.9, -39.0), -- recovery: back up from below on the right
	K(0.8133, 0.101, -0.249, 0.154, 1.0, 28.5, -25.2),
	K(0.9067, 0.050, -0.126, 0.080, -0.2, 14.1, -12.6),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
MeleeMoves.HawkHook = { -- authored in camera space (tools/anim/melee_clips/Hawk.json, melee_author.py): arc model (tools/anim/melee_arcs.py, user 2026-12-01 'angles dont make sense'): the arm turns about the right shoulder in one plane, the haft out along it (trailing on the wind-up, snapping past after contact), the edge facing the travel; carried on, the wrist rolls over
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.02, 0.078, -0.112, -0.055, 8.4, 16.7, -15.6),
	K(0.04, 0.101, -0.226, -0.134, 22.6, 30.1, -35.7),
	K(0.06, 0.066, -0.325, -0.221, 43.3, 37.3, -61.6),
	K(0.08, -0.020, -0.397, -0.294, 66.5, 35.8, -90.0), -- drawn back out right
	K(0.115, -0.076, -0.452, -0.352, 72.9, 28.7, -76.7),
	K(0.15, -0.133, -0.468, -0.413, 80.3, 20.0, -64.3), -- the body turns: the fist kept in view at the right, the head trails
	K(0.17, -0.080, -0.447, -0.391, 72.4, 29.6, -77.7),
	K(0.19, -0.028, -0.379, -0.374, 65.7, 37.3, -92.0), -- accelerating
	K(0.2003, 0.025, -0.363, -0.363, 64.5, 47.8, -104.8),
	K(0.2107, 0.069, -0.320, -0.366, 64.2, 56.7, -119.2),
	K(0.221, 0.098, -0.253, -0.385, 64.6, 64.0, -135.2), -- contact: across the crosshair
	K(0.2455, 0.136, -0.226, -0.454, 95.9, 72.8, -184.0),
	K(0.27, 0.123, -0.175, -0.553, 133.5, 72.7, -241.7), -- carried on, the wrist rolls over
	K(0.3, 0.104, -0.195, -0.599, 148.5, 64.3, -269.7),
	K(0.33, 0.053, -0.212, -0.649, 154.3, 56.5, -289.9), -- off the left
	K(0.5, 0.077, -0.197, -0.620, 154.0, 48.7, -302.2), -- below the screen
	K(0.5367, 0.156, -0.288, -0.548, 154.8, 46.6, -280.2),
	K(0.5733, 0.208, -0.378, -0.469, 154.4, 48.5, -257.3),
	K(0.61, 0.230, -0.463, -0.386, 149.6, 53.4, -231.6),
	K(0.6467, 0.224, -0.536, -0.304, 136.1, 59.0, -199.6),
	K(0.6833, 0.191, -0.590, -0.225, 111.4, 60.9, -159.1),
	K(0.72, 0.137, -0.619, -0.152, 84.9, 55.0, -119.6), -- recovery: back up from below on the right
	K(0.776, 0.199, -0.489, -0.109, 51.8, 58.6, -80.6),
	K(0.832, 0.213, -0.353, -0.059, 23.3, 50.3, -46.3),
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

MeleeMoves.KarambitDraw = { -- authored in camera space (tools/anim/melee_clips/Karambit.json, melee_author.py): the pull-out (melee_draw.py, user 2026-12-01): up from below on the right into the hold, one flip round the index finger in the ring on the way (MeleeMoves.drawSpin)
	K(0, 0.270, -0.363, 0.328, 0.0, 0.0, -0.0), -- below the screen on the right
	K(0.18, 0.071, -0.096, 0.073, 0.0, 0.0, -0.0), -- up into view, the fingers opening
	K(0.5, -0.002, 0.005, -0.009, 0.0, 0.0, -0.0), -- the flip right to left round the ring, in view
	K(0.8, -0.005, 0.007, -0.004, 0.0, 0.0, -0.0), -- caught, a touch past the hold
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
MeleeMoves.spinAxis = nil -- a move's own spin axis (grip space), else the ring's hole axis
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
-- the Karambit's pull-out: one turn round the index finger in the ring (the hole's axis, like the inspect's flips) as it
-- rises (MeleeMoves.KarambitDraw), the fingers off the handle while it turns, closed again for the catch.
-- -360 (user 2026-12-14 "spin is wrong rotation"): with the rise, the claw flicks up and over the top, round the far side
-- and comes up from below into the reverse grip, always in front of the lens (tip z -0.43..-0.80); +360 (the inspect's
-- way) dropped it first and landed it from above. Was a flat turn round the camera's vertical: the claw came back
-- THROUGH the eye (camera z +0.03).
local DRAW_SPIN = { 0.22, 0.72, -360 }
function MeleeMoves.drawSpin(u: number): (number, number)
	local a, b, deg = DRAW_SPIN[1], DRAW_SPIN[2], DRAW_SPIN[3]
	local spin = deg * smooth01((u - a) / (b - a))
	local open = smooth01((u - (a - 0.06)) / 0.06) * (1 - smooth01((u - b) / 0.08))
	return spin % 360, open
end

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
	MeleeMoves.spinAxis = arg.spinAxis -- (grip space; nil = the ring's own hole axis)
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
