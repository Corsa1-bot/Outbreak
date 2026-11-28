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
	K(0.0945, -0.184, 0.004, 0.031, 5.6, 9.9, -9.6), -- anticipation
	K(0.1749, -0.265, 0.342, 0.011, -0.2, 19.8, 4.0),
	K(0.2552, -0.446, 0.717, -0.040, -6.1, 18.6, 14.4), -- lifting
	K(0.3072, -0.799, 0.765, 0.191, 2.9, 5.1, -3.7),
	K(0.3592, -1.018, 1.079, 0.157, 3.9, -4.7, -16.6), -- wind-up: hands up high, haft across the top (DI2 607.33)
	K(0.3828, -0.853, 0.408, 0.133, 3.6, 1.6, -7.4),
	K(0.4064, -0.529, -0.143, -0.208, -0.5, 11.4, 5.6), -- strike (DI2 607.43)
	K(0.4253, -0.482, -0.536, -0.113, -3.7, 14.5, 11.4),
	K(0.4477, -0.591, -0.872, -0.267, -1.5, -6.6, 14.1),
	K(0.47, -0.690, -1.258, -0.517, 6.2, -26.5, 19.7), -- contact (DI2 607.48)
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
	K(0.0627, -0.051, 0.215, -0.308, 3.2, -5.0, -11.1), -- anticipation
	K(0.116, -0.059, 0.616, 0.029, 4.7, -0.2, -13.5),
	K(0.1692, -0.068, 0.904, 0.291, 6.4, 4.5, -15.5), -- drawn back right
	K(0.1904, 0.194, 0.984, 0.099, -0.6, 12.4, -0.7),
	K(0.2115, 0.429, 1.106, -0.122, -9.7, 18.2, 15.4),
	K(0.2358, 0.358, 1.102, -0.103, -22.2, 15.9, 34.8),
	K(0.2601, 0.221, 1.108, -0.109, -33.0, 9.8, 52.9), -- accelerating
	K(0.2864, 0.057, 1.104, -0.086, -28.7, -7.6, 64.7),
	K(0.3135, -0.094, 1.030, -0.090, -18.2, -20.4, 82.1),
	K(0.3398, -0.194, 0.915, -0.116, -4.1, -25.0, 104.1),
	K(0.3665, -0.464, 0.976, -0.130, -18.2, -39.2, 108.1),
	K(0.3933, -0.715, 0.978, -0.225, -34.9, -53.8, 107.5),
	K(0.42, -0.925, 0.905, -0.372, -61.5, -67.2, 95.6), -- contact: head across the centre
	K(0.4458, -0.922, 0.773, -0.151, -19.8, -57.9, 129.9),
	K(0.4717, -0.848, 0.609, 0.032, 1.6, -42.0, 143.2),
	K(0.4975, -0.715, 0.429, 0.152, 14.9, -24.3, 147.4),
	K(0.5234, -0.544, 0.253, 0.193, 25.9, -6.3, 147.1),
	K(0.5492, -0.360, 0.097, 0.150, 37.1, 11.3, 143.3),
	K(0.5802, -0.430, -0.142, 0.056, 37.9, 3.7, 135.1), -- follow-through left
	K(0.6343, -0.411, -0.162, 0.073, 36.8, 4.9, 137.8),
	K(0.6885, -0.396, -0.181, 0.093, 35.7, 6.0, 140.4), -- carried left
	K(0.7194, -0.316, -0.239, -0.097, 37.0, -7.6, 122.7),
	K(0.7503, -0.220, -0.258, -0.292, 32.1, -17.5, 102.1),
	K(0.7739, -0.245, -0.260, -0.313, 25.6, -24.7, 83.0),
	K(0.7978, -0.250, -0.247, -0.336, 16.5, -27.0, 61.5),
	K(0.8217, -0.250, -0.233, -0.361, 8.1, -25.1, 39.9),
	K(0.8453, -0.246, -0.234, -0.396, 3.7, -19.9, 20.1), -- recovery
	K(0.9227, -0.125, -0.102, -0.187, -0.1, -10.3, 9.5),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- one hand: a short, quick chop off the wrist (hand and forearm kept in view)
MeleeMoves.AxeJab = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): short chop, contact = DI2 607.48
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.12, -0.383, 0.521, 0.145, -4.6, 8.9, 15.5), -- cocked
	K(0.16, -0.456, 0.241, -0.028, -2.8, 5.8, 13.1),
	K(0.2, -0.531, -0.083, -0.230, -1.4, 3.8, 10.2), -- strike
	K(0.24, -0.393, -0.588, -0.387, -4.2, 9.0, 14.7),
	K(0.28, -0.411, -1.165, -0.496, -3.0, -0.5, 18.5), -- contact (DI2 607.48)
	K(0.34, -0.332, -1.303, -0.469, -0.6, -5.5, 14.6),
	K(0.4, -0.221, -1.495, -0.534, 1.2, -10.0, 7.9), -- follow-through
	K(0.525, 0.056, -0.817, -0.499, -5.0, 3.4, 20.3),
	K(0.65, -0.189, -0.171, -0.061, -2.5, -6.5, 25.6), -- recovery
	K(0.825, -0.090, -0.086, -0.028, -2.0, -3.2, 12.7),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- KATANA: a fast diagonal draw from high right to low left (twice in the combo, round a flat cut)
MeleeMoves.KatanaDiag = { -- authored in camera space (tools/anim/melee_clips/Tsukiyo.json, melee_author.py): DI2 katana (623 rest, 632.4 mid-cut)
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0924, 0.002, 0.194, -0.445, -8.1, -0.7, 11.5), -- anticipation
	K(0.1202, -0.093, 0.219, -0.428, 1.6, -6.6, 6.0),
	K(0.1479, -0.192, 0.263, -0.442, 10.9, -13.4, 1.6),
	K(0.2033, -0.253, 0.444, -0.453, 24.2, -9.1, -8.7), -- raised high right
	K(0.2403, -0.209, 0.387, -0.557, 26.3, -9.2, 0.9),
	K(0.2773, -0.282, 0.354, -0.608, 21.2, -7.2, -7.0), -- strike
	K(0.3069, -0.240, 0.257, -0.762, 26.6, -9.1, 0.7),
	K(0.3354, -0.448, 0.224, -0.820, 26.2, -24.1, -1.3),
	K(0.364, -0.644, 0.215, -0.914, 25.0, -39.0, -3.8), -- contact (DI2 632.4)
	K(0.388, -0.450, -0.077, -1.000, 27.1, -26.6, -1.8, 0, -0.013, -0.350, 0.075),
	K(0.412, -0.248, -0.353, -1.111, 28.6, -14.0, -0.4, 0, -0.025, -0.700, 0.150),
	K(0.46, -0.207, -0.849, -1.313, 25.8, -13.8, -6.3, 0, -0.050, -1.400, 0.300), -- follow-through down-left, off the bottom-left edge
	K(0.53, -0.138, -0.971, -1.349, 29.1, -3.9, -0.6, 0, -0.050, -1.400, 0.300),
	K(0.6, -0.009, -1.252, -1.525, 29.3, -4.9, -0.7, 0, -0.050, -1.400, 0.300), -- held low
	K(0.71, 0.102, -0.662, -0.636, 11.5, -4.2, 4.4, 0, -0.025, -0.700, 0.150),
	K(0.82, 0.164, -0.233, 0.100, 7.5, -19.6, 11.2), -- recovery from below
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- a flat horizontal cut across the view, the blade laid on its side (the Firebreak's cleave path)
MeleeMoves.KatanaFlat = { -- authored in camera space (tools/anim/melee_clips/Tsukiyo.json, melee_author.py): flat cut right to left
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0342, -0.193, 0.132, -0.489, -2.7, -20.2, 11.8), -- anticipation
	K(0.0532, -0.176, 0.132, -0.445, 7.5, -16.1, 7.1),
	K(0.0722, -0.173, 0.148, -0.424, 17.9, -12.8, 1.7),
	K(0.0921, -0.177, 0.184, -0.435, 29.7, -13.0, -3.1),
	K(0.112, -0.190, 0.253, -0.462, 41.6, -14.1, -7.9), -- drawn out right
	K(0.1204, -0.237, 0.253, -0.491, 38.1, -13.4, -13.4, 0, -0.025, 0.000, 0.000),
	K(0.1403, -0.113, 0.218, -0.564, 40.2, -1.7, -6.1, 0, -0.050, 0.000, 0.000), -- accelerating
	K(0.1602, -0.124, 0.268, -0.453, 26.3, -1.2, -6.0, 0, -0.038, 0.000, 0.000),
	K(0.1802, -0.134, 0.352, -0.364, 12.5, -0.7, -5.8, 0, -0.025, 0.000, 0.000),
	K(0.2123, -0.074, 0.543, -0.276, -6.3, -2.4, 5.6, 0, -0.013, 0.000, 0.000),
	K(0.2445, -0.064, 0.770, -0.264, -24.5, -7.6, 15.9), -- sweep
	K(0.272, -0.175, 0.959, -0.302, -43.2, -11.1, 9.6),
	K(0.2987, -0.252, 1.138, -0.411, -62.1, -12.3, 5.1),
	K(0.3274, -0.338, 1.277, -0.578, -81.5, -11.2, -4.8),
	K(0.3526, -0.365, 1.361, -0.773, -96.8, -17.5, -1.7),
	K(0.3778, -0.408, 1.389, -0.983, -112.4, -24.2, -0.4),
	K(0.403, -0.461, 1.360, -1.193, -128.8, -31.1, -1.2), -- contact: level across the centre
	K(0.4326, -0.664, 1.221, -1.172, -134.4, -53.1, -5.6, 0, -0.005, -0.140, 0.030),
	K(0.4623, -0.805, 1.026, -1.106, -152.9, -74.1, -23.1, 0, -0.010, -0.280, 0.060),
	K(0.4697, -0.828, 0.971, -1.085, -167.4, -78.6, -37.3, 0, -0.011, -0.315, 0.068),
	K(0.4734, -0.838, 0.944, -1.073, -179.2, -80.4, -49.0, 0, -0.012, -0.332, 0.071),
	K(0.4771, -0.846, 0.915, -1.061, -195.3, -81.6, -65.0, 0, -0.013, -0.350, 0.075),
	K(0.4808, -0.853, 0.887, -1.048, -214.7, -82.0, -84.3, 0, -0.013, -0.367, 0.079),
	K(0.4845, -0.858, 0.858, -1.036, -233.8, -81.4, -103.3, 0, -0.014, -0.385, 0.082),
	K(0.4882, -0.862, 0.829, -1.023, 99.6, -78.3, -129.6, 0, -0.014, -0.402, 0.086),
	K(0.4919, -0.864, 0.800, -1.009, 78.3, -68.7, -150.4, 0, -0.015, -0.420, 0.090),
	K(0.5067, -0.859, 0.685, -0.955, 70.3, -58.1, -157.8, 0, -0.018, -0.490, 0.105),
	K(0.5215, -0.830, 0.574, -0.899, 63.5, -36.2, -163.5, 0, -0.020, -0.560, 0.120),
	K(0.5512, -0.706, 0.377, -0.796, 56.9, -14.5, -167.2, 0, -0.025, -0.700, 0.150),
	K(0.581, -0.522, 0.262, -0.700, 51.8, 7.4, -168.2, 0, -0.031, -0.875, 0.188),
	K(0.6108, -0.300, 0.220, -0.650, 46.4, 29.3, -167.3, 0, -0.038, -1.050, 0.225),
	K(0.6407, -0.075, 0.251, -0.658, 38.5, 51.0, -162.8, 0, -0.044, -1.225, 0.262),
	K(0.6705, 0.116, 0.347, -0.727, 36.1, 45.2, -159.2, 0, -0.050, -1.400, 0.300), -- out left
	K(0.6789, 0.061, 0.240, -0.735, 33.9, 57.9, -160.8, 0, -0.050, -1.400, 0.300),
	K(0.6964, 0.214, 0.263, -0.827, 31.3, 70.7, -161.8, 0, -0.050, -1.400, 0.300),
	K(0.714, 0.344, 0.293, -0.945, -15.5, 76.0, -104.2, 0, -0.050, -1.400, 0.300), -- held left, low
	K(0.7389, 0.365, 0.357, -0.872, -49.6, 77.9, -65.5, 0, -0.046, -1.283, 0.275),
	K(0.7514, 0.412, 0.381, -0.877, -77.4, 74.2, -32.8, 0, -0.044, -1.225, 0.262),
	K(0.764, 0.445, 0.413, -0.876, -89.5, 56.2, -3.0, 0, -0.042, -1.167, 0.250),
	K(0.7988, 0.466, 0.488, -0.835, -73.4, 35.5, 4.8, 0, -0.038, -1.050, 0.225),
	K(0.8392, 0.402, 0.519, -0.666, -54.3, 18.4, 6.1, 0, -0.033, -0.933, 0.200),
	K(0.8738, 0.293, 0.446, -0.448, -41.1, 4.9, 2.4, 0, -0.029, -0.817, 0.175),
	K(0.8985, 0.166, 0.338, -0.279, -25.4, -3.9, 3.6, 0, -0.025, -0.700, 0.150),
	K(0.9224, 0.150, 0.148, -0.095, -9.5, -12.2, 5.8, 0, -0.017, -0.467, 0.100),
	K(0.9459, 0.144, -0.048, 0.031, 7.5, -19.4, 11.1, 0, -0.008, -0.233, 0.050),
	K(0.9696, 0.166, -0.233, 0.100, 0.0, 0.0, 0.0), -- recovery from below
}
-- one hand: a straight thrust, the left hand off the grip
MeleeMoves.KatanaThrust = { -- authored in camera space (tools/anim/melee_clips/Tsukiyo.json, melee_author.py): one-hand thrust
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.1493, 0.052, 0.307, -0.177, -14.5, -1.4, 10.3), -- drawn back
	K(0.1941, 0.068, 0.305, -0.178, -14.4, -1.4, 10.3),
	K(0.2389, 0.084, 0.303, -0.178, -14.3, -1.5, 10.2), -- held
	K(0.2742, -0.206, 0.409, -0.334, -14.4, -11.6, 7.7),
	K(0.311, -0.333, 0.582, -0.563, -21.8, -21.8, -4.3), -- contact: point driven in
	K(0.3655, -0.334, 0.582, -0.563, -21.8, -21.9, -4.3),
	K(0.42, -0.334, 0.582, -0.563, -21.8, -21.9, -4.3), -- hold
	K(0.56, -0.247, 0.357, -0.512, -7.2, -20.9, 13.5),
	K(0.7, -0.204, 0.237, -0.472, -4.2, -20.3, 16.0), -- recovery
	K(0.85, -0.096, 0.123, -0.229, -2.8, -10.0, 8.1),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- TOMAHAWK: a quick overhead chop (the Firebreak's, shorter, the head in view all the way down), and a hook that
-- bites side-on, carries through to the left and pulls back toward you
MeleeMoves.HawkChop = { -- authored in camera space (tools/anim/melee_clips/Hawk.json, melee_author.py): DI2 axe (387 rest, 384.87 raised) + fire axe contact 607.48
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0186, 0.225, -0.059, -0.144, 2.2, 14.5, 3.5),
	K(0.0372, 0.429, -0.104, -0.328, 3.6, 29.1, 6.7), -- anticipation
	K(0.061, 0.267, 0.057, -0.223, 2.8, 10.7, 12.9),
	K(0.0849, 0.090, 0.175, -0.184, 7.1, -6.8, 19.8),
	K(0.1084, -0.087, 0.276, -0.196, 14.1, -23.3, 28.3),
	K(0.1254, -0.155, 0.729, -0.071, 20.1, -19.4, 42.5), -- wind-up: raised beside the head (DI2 384.87)
	K(0.1302, -0.443, 0.547, 0.046, 19.2, -20.2, 38.5),
	K(0.1496, -0.699, 0.420, -0.130, 27.2, -33.8, 38.7),
	K(0.169, -0.936, 0.311, -0.355, 38.0, -46.7, 41.6), -- strike
	K(0.1943, -0.957, 0.333, -0.246, 17.8, -34.2, 22.5),
	K(0.2208, -0.927, 0.322, -0.201, 8.2, -16.7, 9.3),
	K(0.2472, -0.880, 0.264, -0.228, 6.0, 2.4, -0.6),
	K(0.2725, -0.850, 0.157, -0.329, 11.0, 20.6, -9.8),
	K(0.3, -1.199, 0.143, -0.194, 4.3, 2.1, -19.3),
	K(0.3275, -1.548, 0.190, -0.146, -5.5, -14.8, -31.2),
	K(0.355, -1.860, 0.280, -0.186, -20.2, -28.8, -47.6), -- contact
	K(0.3914, -1.719, 0.060, -0.194, -4.9, -12.5, -42.0),
	K(0.4279, -1.579, -0.168, -0.297, 9.4, 3.9, -41.4),
	K(0.4643, -1.464, -0.382, -0.489, 25.4, 18.9, -44.8),
	K(0.5118, -1.596, -0.628, -0.644, 22.5, 14.6, -47.0), -- follow-through low
	K(0.566, -1.064, -0.532, -0.511, 22.7, 27.0, -33.5),
	K(0.6203, -0.545, -0.372, -0.400, 19.3, 39.2, -18.1),
	K(0.7288, -0.043, -0.325, -0.440, 9.4, 25.5, -4.7), -- recovery
	K(0.8011, 0.142, -0.197, -0.353, 6.6, 25.5, 1.1),
	K(0.8734, 0.347, -0.065, -0.292, 3.5, 30.3, 6.7), -- settle
	K(0.9367, 0.185, -0.040, -0.124, 2.1, 15.1, 3.5),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
MeleeMoves.HawkHook = { -- authored in camera space (tools/anim/melee_clips/Hawk.json, melee_author.py): side hook right to left
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0388, 0.100, -0.016, 0.007, 6.5, 7.1, -16.4),
	K(0.0776, 0.176, -0.012, 0.015, 14.5, 12.3, -33.7),
	K(0.1164, 0.226, 0.008, 0.022, 24.5, 14.2, -51.9), -- drawn back right
	K(0.1552, 0.412, -0.030, -0.317, 23.7, 20.2, -39.6),
	K(0.194, 0.352, 0.059, -0.296, 19.9, 33.8, -21.3), -- accelerating
	K(0.2183, 0.270, 0.171, -0.261, 8.0, 29.2, -3.8),
	K(0.2425, 0.157, 0.267, -0.246, 1.9, 22.2, 12.0),
	K(0.2714, -0.033, 0.365, -0.202, -1.0, 9.5, 27.2),
	K(0.3, -0.246, 0.433, -0.180, 1.0, -2.5, 42.1), -- contact: across the centre
	K(0.3365, -0.487, 0.271, -0.175, 20.0, -17.7, 50.4),
	K(0.3734, -0.686, 0.116, -0.259, 43.6, -28.4, 65.2),
	K(0.4102, -0.802, -0.009, -0.428, 71.8, -30.2, 82.1),
	K(0.4555, -0.960, 0.005, -0.442, 72.5, -20.4, 87.8), -- carried left
	K(0.5236, -0.920, -0.076, -0.468, 65.7, -31.4, 84.7),
	K(0.5917, -0.875, -0.151, -0.453, 54.5, -42.7, 61.6), -- pulled back
	K(0.6824, -0.728, -0.124, -0.468, 30.8, -52.4, 34.0),
	K(0.7731, -0.502, -0.107, -0.429, 12.0, -50.8, 6.5), -- recovery
	K(0.8488, -0.357, -0.074, -0.238, 6.5, -34.0, 2.5),
	K(0.9244, -0.184, -0.038, -0.093, 2.9, -17.0, 0.7),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- TRENCH KNIFE: a straight stab and a punch that turns the knuckle guard into the face, both up through the crosshair
MeleeMoves.KnuckleStab = { -- authored in camera space (tools/anim/melee_clips/Knuckler.json, melee_author.py): DI2 hunting knife (268.6 rest, 272.8 contact)
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0771, -0.324, -0.248, -0.099, -5.8, 0.8, -12.8), -- cocked back
	K(0.1092, -0.345, -0.263, -0.110, -5.4, 0.7, -12.8),
	K(0.1589, -0.173, -0.328, -0.191, -0.4, 20.1, -13.5), -- held
	K(0.2028, -0.041, -0.153, -0.133, 13.8, 12.3, -9.3),
	K(0.2483, 0.014, -0.015, -0.166, 29.3, 5.5, -4.0), -- drive
	K(0.2788, 0.069, 0.053, -0.274, 39.5, 10.2, -0.3),
	K(0.31, 0.085, 0.131, -0.346, 49.9, 5.5, 3.8), -- contact (DI2 272.8)
	K(0.365, 0.085, 0.132, -0.346, 49.9, 5.5, 3.8),
	K(0.42, 0.085, 0.132, -0.346, 49.9, 5.6, 3.8), -- hold
	K(0.49, -0.014, 0.063, -0.239, 37.2, 2.8, 0.2),
	K(0.56, -0.114, 0.026, -0.147, 24.9, 1.1, -5.3),
	K(0.7, -0.145, 0.023, -0.015, 2.5, 4.5, -11.5), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
MeleeMoves.KnucklePunch = { -- authored in camera space (tools/anim/melee_clips/Knuckler.json, melee_author.py): guard punch
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.12, -0.343, -0.282, -0.078, -5.8, 0.7, -12.8), -- cocked low
	K(0.17, -0.364, -0.298, -0.090, -5.3, 0.7, -12.7),
	K(0.22, -0.192, -0.364, -0.170, -0.3, 20.1, -13.5), -- held
	K(0.25, -0.151, -0.104, -0.088, 3.2, 19.3, -12.7),
	K(0.28, -0.033, 0.211, 0.018, 3.0, 19.4, -6.0), -- drive
	K(0.3065, -0.024, 0.372, 0.106, 4.8, 19.1, -12.3),
	K(0.333, 0.051, 0.568, 0.210, 3.0, 19.5, -12.7), -- contact: knuckle guard forward, blade leaning up-left
	K(0.3815, 0.032, 0.566, 0.202, 3.5, 19.5, -12.6),
	K(0.43, 0.013, 0.564, 0.195, 3.9, 19.4, -12.5), -- hold
	K(0.565, 0.007, 0.269, 0.056, 4.9, 19.3, -12.3),
	K(0.7, 0.000, -0.004, -0.074, 5.7, 19.2, -12.1), -- recovery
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
