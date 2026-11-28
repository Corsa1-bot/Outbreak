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
local function K(u, px, py, pz, rx, ry, rz, tw, lx, ly, lz)
	return { u = u, p = Vector3.new(px, py, pz), r = Vector3.new(rx, ry, rz), t = Vector3.new(tw or 0, 0, 0),
		l = Vector3.new(lx or 0, ly or 0, lz or 0) }
end

local MeleeMoves = {}

-- FIRE AXE: hauled up over the right shoulder (a little dip first), a heavy chop down through the target, the head
-- carries on low, then comes back up and settles. Every strike spends 3+ frames in view (review: a strike that
-- crossed the screen in one frame read as a pop): the peak sits ~0.08 before contact with a key between.
MeleeMoves.AxeOverhead = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): DI2 fire axe heavy (597.5 rest, 607.33 wind-up, 607.43 strike, 607.48 contact, 616 recovery)
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.1, -0.291, 0.028, 0.183, 1.0, 10.2, -13.3), -- anticipation
	K(0.185, -0.383, 0.261, 0.247, -2.6, 20.0, 0.5),
	K(0.27, -0.499, 0.533, 0.282, -9.1, 28.5, 16.0), -- lifting
	K(0.325, -0.681, 0.487, 0.444, 1.7, 27.7, -1.1),
	K(0.38, -0.891, 0.461, 0.589, 12.6, 24.1, -17.0), -- wind-up: hands up high, haft across the top (DI2 607.33)
	K(0.43, -0.671, -0.115, 0.272, -3.4, 14.4, 4.8), -- strike (DI2 607.43)
	K(0.45, -0.631, -0.528, -0.025, -12.5, -0.5, 10.3),
	K(0.47, -0.622, -0.949, -0.373, -20.6, -16.1, 13.6), -- contact (DI2 607.48)
	K(0.515, 0.468, -2.096, -1.614, -18.2, -4.3, 1.2),
	K(0.56, 1.536, -3.223, -2.858, -15.9, 7.0, -12.3), -- follow-through below the screen
	K(0.72, 0.344, -0.784, -0.519, -25.7, 16.1, 10.4), -- recovery rising from the bottom left (DI2 616)
	K(0.87, -0.150, 0.257, 0.167, -19.6, 17.0, 16.3), -- settle
	K(0.935, -0.068, 0.121, 0.103, -9.1, 9.2, 7.3),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- a flat cleave: laid over on its side, swept from the right across to the left
MeleeMoves.AxeCleave = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): side cleave right to left
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0399, -0.081, 0.097, 0.053, -2.4, 9.0, -10.1),
	K(0.0799, -0.161, 0.189, 0.101, -3.2, 18.2, -20.1), -- anticipation
	K(0.2157, -0.045, 0.799, 0.347, 8.1, 17.9, -17.7), -- drawn back right
	K(0.2876, -0.271, 0.513, 0.282, -8.3, 13.0, -11.6), -- accelerating
	K(0.3141, -0.068, 0.608, 0.089, -20.3, 11.9, 9.1),
	K(0.3406, 0.073, 0.730, -0.133, -31.1, 6.7, 28.9),
	K(0.3671, 0.146, 0.855, -0.381, -39.5, -1.7, 47.4),
	K(0.3935, 0.153, 0.955, -0.649, -44.9, -12.2, 64.8),
	K(0.42, 0.106, 1.006, -0.927, -47.0, -23.9, 82.3), -- contact: head across the centre
	K(0.4503, -0.167, 0.719, -0.540, -20.2, -29.2, 97.6),
	K(0.4815, -0.352, 0.391, -0.222, 7.0, -24.3, 116.5),
	K(0.5128, -0.439, 0.078, 0.019, 28.2, -10.2, 129.7),
	K(0.5431, -0.448, -0.165, 0.181, 43.3, 9.0, 134.3), -- follow-through left
	K(0.6521, -0.274, -0.265, 0.119, 52.8, 24.4, 135.0), -- carried left
	K(0.6778, -0.362, -0.329, 0.118, 52.1, 5.7, 125.7),
	K(0.7065, -0.448, -0.316, 0.116, 44.3, -11.7, 111.5),
	K(0.7366, -0.486, -0.243, 0.110, 29.4, -22.9, 90.4),
	K(0.7657, -0.449, -0.160, 0.089, 11.9, -23.8, 65.9),
	K(0.7921, -0.363, -0.114, 0.045, -0.1, -16.3, 45.0),
	K(0.8175, -0.322, -0.051, 0.013, -11.4, -9.5, 26.2),
	K(0.8442, -0.287, 0.039, -0.017, -22.3, -0.9, 8.3), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- one hand: a short, quick chop off the wrist (hand and forearm kept in view)
MeleeMoves.AxeJab = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): short chop, contact = DI2 607.48
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.12, -0.426, 0.512, 0.221, -6.9, 8.7, 13.9), -- cocked
	K(0.2, -0.676, 0.048, 0.100, -14.9, 2.1, 4.9), -- strike
	K(0.28, -0.567, -0.936, -0.374, -21.8, -11.1, 13.5), -- contact (DI2 607.48)
	K(0.4, 0.960, -2.591, -2.422, -19.6, 6.9, -0.6), -- follow-through
	K(0.65, -0.108, 0.032, 0.076, -24.4, 15.5, 19.0), -- recovery
	K(0.825, -0.044, 0.007, 0.063, -11.4, 8.7, 8.6),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- KATANA: a fast diagonal draw from high right to low left (twice in the combo, round a flat cut)
MeleeMoves.KatanaDiag = { -- authored in camera space (tools/anim/melee_clips/Tsukiyo.json, melee_author.py): DI2 katana (623 rest, 632.4 mid-cut)
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.05, 0.163, 0.052, -0.274, -3.8, -11.4, 3.5),
	K(0.1, 0.319, 0.098, -0.571, -7.2, -23.1, 6.3), -- anticipation
	K(0.16, 0.140, 0.316, -0.506, 9.2, -23.6, 1.5),
	K(0.22, -0.050, 0.581, -0.491, 25.5, -25.4, -3.0), -- raised high right
	K(0.3, -0.210, 0.527, -0.696, 15.0, -31.8, -11.5), -- strike
	K(0.364, -0.139, 0.366, -1.017, 14.0, -31.2, -16.2), -- contact (DI2 632.4)
	K(0.3778, 0.048, 0.309, -0.977, 14.5, -23.6, -20.8, 0, -0.007, -0.200, 0.043),
	K(0.3896, 0.268, 0.229, -0.953, 17.5, -16.4, -19.9, 0, -0.014, -0.400, 0.086),
	K(0.452, 0.827, 0.380, -0.782, -4.1, 15.9, -6.6, 0, -0.021, -0.600, 0.129),
	K(0.4954, 1.080, 0.619, -0.817, -32.6, 36.3, 0.3, 0, -0.023, -0.650, 0.139),
	K(0.5387, 1.233, 0.727, -0.930, -61.0, 54.9, 1.7, 0, -0.025, -0.700, 0.150),
	K(0.5821, 1.291, 0.697, -0.954, -70.7, 74.1, -16.1, 0, -0.027, -0.750, 0.161),
	K(0.6038, 1.277, 0.671, -0.906, -34.7, 80.1, -64.7, 0, -0.028, -0.775, 0.166),
	K(0.6255, 1.225, 0.661, -0.830, 7.2, 73.6, -118.0, 0, -0.029, -0.800, 0.171),
	K(0.6392, 1.327, 0.545, -0.777, 25.8, 67.2, -137.1, 0, -0.036, -1.000, 0.214),
	K(0.6509, 1.445, 0.413, -0.752, 39.2, 62.4, -147.7, 0, -0.043, -1.200, 0.257),
	K(0.683, 1.668, 0.276, -0.834, 72.1, 57.8, -189.1, 0, -0.050, -1.400, 0.300), -- follow-through down-left
	K(0.7084, 1.119, 0.215, -0.596, 53.1, 46.4, -170.2, 0, -0.050, -1.400, 0.300), -- held low
	K(0.7317, 1.108, 0.225, -0.543, 47.1, 55.9, -154.2, 0, -0.043, -1.200, 0.257),
	K(0.7584, 1.184, 0.249, -0.563, 49.6, 71.6, -148.7, 0, -0.036, -1.000, 0.214),
	K(0.7853, 1.239, 0.276, -0.613, 34.3, 84.4, -121.8, 0, -0.032, -0.900, 0.193),
	K(0.8121, 1.253, 0.318, -0.622, -66.5, 80.8, -8.0, 0, -0.029, -0.800, 0.171),
	K(0.8847, 1.143, 0.311, -0.464, -37.4, 51.8, 1.3, 0, -0.021, -0.600, 0.129),
	K(0.9284, 0.941, 0.168, -0.298, -13.3, 32.2, -3.9, 0, -0.014, -0.400, 0.086),
	K(0.9507, 0.770, 0.089, -0.194, -4.9, 19.7, -6.3, 0, -0.007, -0.200, 0.043),
	K(0.9802, 0.714, 0.062, -0.133, 0.0, 9.9, 8.4), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- a flat horizontal cut across the view, the blade laid on its side (the Firebreak's cleave path)
MeleeMoves.KatanaFlat = { -- authored in camera space (tools/anim/melee_clips/Tsukiyo.json, melee_author.py): flat cut right to left
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0209, 0.166, 0.042, -0.306, -3.2, -12.0, 3.2),
	K(0.0419, 0.326, 0.077, -0.638, -5.9, -24.2, 5.9), -- anticipation
	K(0.0717, 0.255, 0.167, -0.518, 6.6, -25.3, -3.3),
	K(0.1015, 0.167, 0.302, -0.434, 19.0, -28.2, -12.1),
	K(0.1314, 0.072, 0.492, -0.372, 31.2, -32.7, -20.3), -- drawn out right
	K(0.1418, -0.087, 0.468, -0.487, 24.0, -31.5, -25.4, 0, -0.050, 0.000, 0.000), -- accelerating
	K(0.1673, 1.382, 0.649, -0.716, 13.9, -21.1, -22.3), -- sweep
	K(0.1955, 1.579, 0.658, -0.688, 6.9, -10.0, -12.6),
	K(0.2417, 1.847, 0.839, -0.660, -13.4, 7.9, -3.8),
	K(0.2985, 2.083, 1.100, -0.796, -44.2, 26.8, 1.5),
	K(0.3417, 2.207, 1.189, -0.987, -66.5, 40.3, 0.3),
	K(0.3681, 2.274, 1.182, -1.124, -78.1, 48.7, -2.7),
	K(0.403, 2.402, 1.179, -1.420, -111.6, 51.8, 21.4), -- contact: level across the centre
	K(0.4349, 2.287, 0.976, -1.323, -121.8, 69.6, 25.8, 0, -0.013, -0.350, 0.075),
	K(0.4508, 2.209, 0.874, -1.268, -134.8, 78.1, 36.0, 0, -0.019, -0.525, 0.112),
	K(0.4588, 2.165, 0.824, -1.238, -150.1, 81.9, 50.0, 0, -0.022, -0.612, 0.131),
	K(0.4628, 2.142, 0.800, -1.223, -163.6, 83.4, 62.8, 0, -0.023, -0.656, 0.141),
	K(0.4668, 2.118, 0.775, -1.208, -183.4, 84.4, 81.9, 0, -0.025, -0.700, 0.150),
	K(0.4708, 2.093, 0.751, -1.192, -27.6, 95.4, -74.6, 0, -0.027, -0.744, 0.159),
	K(0.4748, 2.067, 0.728, -1.177, -49.5, 96.1, -53.3, 0, -0.028, -0.787, 0.169),
	K(0.4828, 2.013, 0.682, -1.145, -75.7, 99.2, -28.6, 0, -0.031, -0.875, 0.188),
	K(0.4987, 1.897, 0.595, -1.080, -94.6, 107.5, -12.4, 0, -0.038, -1.050, 0.225),
	K(0.5306, 1.631, 0.449, -0.948, -106.7, 125.2, -6.0, 0, -0.050, -1.400, 0.300), -- out left
	K(0.634, 2.094, 0.388, -0.973, -107.8, 120.4, -9.3, 0, -0.050, -1.400, 0.300), -- held left, low
	K(0.6712, 1.906, 0.393, -0.829, -130.0, 110.8, 28.4, 0, -0.043, -1.200, 0.257),
	K(0.6996, 1.822, 0.412, -0.796, -147.5, 97.7, 55.5, 0, -0.036, -1.000, 0.214),
	K(0.7053, 1.813, 0.417, -0.797, -160.8, 95.8, 71.1, 0, -0.035, -0.975, 0.209),
	K(0.711, 1.803, 0.422, -0.796, -184.3, 94.7, 96.9, 0, -0.034, -0.950, 0.204),
	K(0.7167, 1.792, 0.427, -0.793, -32.2, 85.0, -52.8, 0, -0.033, -0.925, 0.198),
	K(0.7225, 1.779, 0.433, -0.789, -51.6, 83.7, -30.9, 0, -0.032, -0.900, 0.193),
	K(0.7453, 1.712, 0.456, -0.753, -69.1, 75.3, -3.3, 0, -0.029, -0.800, 0.171),
	K(0.8055, 1.497, 0.436, -0.572, -46.0, 53.1, 2.3, 0, -0.021, -0.600, 0.129),
	K(0.8544, 1.198, 0.283, -0.362, -20.9, 34.2, -2.0, 0, -0.014, -0.400, 0.086),
	K(0.8847, 0.897, 0.146, -0.217, -8.2, 20.3, -5.3, 0, -0.007, -0.200, 0.043),
	K(0.9195, 0.711, 0.061, -0.132, 0.1, 9.5, 8.4), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- one hand: a straight thrust, the left hand off the grip
MeleeMoves.KatanaThrust = { -- authored in camera space (tools/anim/melee_clips/Tsukiyo.json, melee_author.py): one-hand thrust
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.075, 0.904, 0.056, -0.092, -5.3, -10.2, 7.4),
	K(0.15, 1.792, 0.107, -0.204, -9.4, -21.1, 14.2), -- drawn back
	K(0.24, 1.857, 0.099, -0.205, -9.3, -21.0, 14.2), -- held
	K(0.311, 3.025, 0.931, -1.778, -22.3, -27.0, -4.5), -- contact: point driven in
	K(0.42, 3.026, 0.931, -1.778, -22.3, -26.9, -4.5), -- hold
	K(0.7, 1.122, 0.160, -0.809, -6.0, -20.7, 13.1), -- recovery
	K(0.85, 0.566, 0.083, -0.396, -3.6, -10.2, 6.7),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- TOMAHAWK: a quick overhead chop (the Firebreak's, shorter, the head in view all the way down), and a hook that
-- bites side-on, carries through to the left and pulls back toward you
MeleeMoves.HawkChop = { -- authored in camera space (tools/anim/melee_clips/Hawk.json, melee_author.py): DI2 axe (387 rest, 384.87 raised) + fire axe contact 607.48
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0358, 0.224, -0.050, -0.137, 1.1, 15.0, 2.5),
	K(0.0716, 0.427, -0.091, -0.316, 1.5, 30.1, 5.0), -- anticipation
	K(0.1098, 0.146, 0.167, 0.020, 2.1, 10.3, 15.9),
	K(0.1487, -0.156, 0.380, 0.298, 8.3, -8.6, 27.8),
	K(0.1869, -0.442, 0.552, 0.512, 20.6, -24.3, 42.8), -- wind-up: raised beside the head (DI2 384.87)
	K(0.2441, -0.768, 0.397, -0.445, 22.3, -30.0, 31.8), -- strike
	K(0.2811, -1.188, 0.326, -0.394, 4.2, -34.0, 6.8),
	K(0.318, -1.561, 0.307, -0.350, -14.2, -31.1, -18.6),
	K(0.355, -1.871, 0.318, -0.319, -28.8, -22.1, -40.5), -- contact
	K(0.39, -2.255, -0.494, -1.491, -17.4, -4.7, -40.5),
	K(0.425, -2.643, -1.331, -2.731, -5.8, 12.4, -43.9),
	K(0.46, -3.057, -2.177, -4.037, 8.3, 28.3, -51.5), -- follow-through low
	K(0.58, -1.561, -1.253, -2.219, 6.0, 27.0, -28.9),
	K(0.7, -0.059, -0.287, -0.394, 4.4, 25.0, -6.7), -- recovery
	K(0.86, 0.384, -0.057, -0.325, 2.8, 35.1, 7.1), -- settle
	K(0.93, 0.208, -0.037, -0.135, 1.9, 17.5, 3.6),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
MeleeMoves.HawkHook = { -- authored in camera space (tools/anim/melee_clips/Hawk.json, melee_author.py): side hook right to left
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0397, 0.096, -0.014, 0.009, 6.2, 6.7, -16.4),
	K(0.0794, 0.168, -0.008, 0.020, 14.0, 11.5, -33.7),
	K(0.1191, 0.218, 0.016, 0.031, 23.4, 13.4, -51.6), -- drawn back right
	K(0.1588, 0.271, 0.072, -0.145, 13.6, 16.4, -39.2),
	K(0.1985, 0.309, 0.154, -0.327, 3.2, 17.3, -26.4), -- accelerating
	K(0.2323, 0.219, 0.215, -0.465, -0.7, 15.5, -2.9),
	K(0.2662, 0.103, 0.320, -0.595, -3.6, 12.4, 20.1),
	K(0.3, -0.053, 0.456, -0.717, -4.9, 8.4, 42.7), -- contact: across the centre
	K(0.3357, -0.370, 0.346, -0.497, 10.1, -9.3, 49.2),
	K(0.3726, -0.633, 0.201, -0.382, 31.3, -21.2, 62.4),
	K(0.4096, -0.821, 0.065, -0.354, 57.2, -24.8, 79.0),
	K(0.4453, -0.933, -0.019, -0.389, 82.7, -20.5, 91.3), -- carried left
	K(0.4915, -0.904, -0.056, -0.449, 62.2, -28.3, 79.0),
	K(0.5377, -0.808, -0.058, -0.542, 39.7, -28.8, 60.7),
	K(0.584, -0.636, -0.065, -0.687, 21.7, -20.6, 43.7), -- pulled back
	K(0.6764, -0.592, -0.115, -0.529, 19.1, -37.7, 27.7),
	K(0.7689, -0.530, -0.076, -0.418, 8.1, -53.2, 4.9), -- recovery
	K(0.8459, -0.376, -0.052, -0.226, 4.2, -35.5, 1.9),
	K(0.923, -0.194, -0.026, -0.085, 1.8, -17.8, 0.6),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- TRENCH KNIFE: a straight stab and a punch that turns the knuckle guard into the face, both up through the crosshair
MeleeMoves.KnuckleStab = { -- authored in camera space (tools/anim/melee_clips/Knuckler.json, melee_author.py): DI2 hunting knife (268.6 rest, 272.8 contact)
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0891, -0.314, -0.220, -0.094, -9.1, 0.7, -7.5), -- cocked back
	K(0.1633, -0.178, -0.327, -0.188, -0.5, 19.6, -13.5), -- held
	K(0.2083, -0.079, -0.189, -0.236, 14.1, 22.1, -7.0),
	K(0.2533, 0.025, -0.001, -0.313, 28.7, 26.0, -1.3), -- drive
	K(0.31, 0.121, 0.226, -0.441, 46.3, 26.9, 7.5), -- contact (DI2 272.8)
	K(0.42, 0.079, 0.201, -0.425, 47.0, 22.0, 7.2), -- hold
	K(0.5133, 0.042, 0.087, -0.295, 33.3, 19.6, 1.0),
	K(0.6067, 0.014, 0.021, -0.173, 19.5, 18.6, -5.5),
	K(0.7, -0.001, -0.004, -0.074, 5.7, 19.2, -12.1), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
MeleeMoves.KnucklePunch = { -- authored in camera space (tools/anim/melee_clips/Knuckler.json, melee_author.py): guard punch
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.12, -0.337, -0.258, -0.076, -8.9, 0.7, -7.4), -- cocked low
	K(0.22, -0.193, -0.347, -0.169, -2.8, 20.1, -10.6), -- held
	K(0.28, -0.070, 0.189, 0.008, 4.8, 18.9, -8.9), -- drive
	K(0.333, 0.099, 0.583, 0.221, 1.3, 19.5, -9.7), -- contact: knuckle guard forward, blade leaning up-left
	K(0.43, 0.011, 0.564, 0.196, 3.9, 19.2, -12.5), -- hold
	K(0.7, -0.001, -0.004, -0.073, 5.7, 19.1, -12.1), -- recovery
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
			return p, r, tw.X, l
		end
	end
	local last = keys[#keys]
	return last.p, last.r, last.t.X, last.l
end

MeleeMoves.twist = 0 -- the current swing's twist about the haft (deg), read by Viewmodel

-- Viewmodel action pose: arg = { keys, side }
function MeleeMoves.pose(u: number, arg)
	local p, r, tw, l = MeleeMoves.sample(arg.keys, u)
	local side = arg.side or 1
	MeleeMoves.twist = tw * side
	local grip = CFrame.new(p.X * side, p.Y, p.Z) * CFrame.Angles(rad(r.X), rad(r.Y * side), rad(r.Z * side))
	return grip, CFrame.new(l.X * side, l.Y, l.Z), 0, false, false -- left = the simple fist's shift (Viewmodel)
end

-- Studio tuning: LocalPlayer attr DevKeys = "Name|u,px,py,pz,rx,ry,rz[,tw];..." replaces that move live (with DevPoseU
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
			table.insert(keys, K(n[1], n[2], n[3], n[4], n[5], n[6], n[7], n[8], n[9], n[10], n[11]))
		end
		MeleeMoves[name] = keys
	end)
end

return MeleeMoves
