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
	K(0.042, 0.129, 0.038, 0.119, -1.8, 22.7, -6.5),
	K(0.0839, 0.220, 0.050, 0.171, -0.5, 45.4, -14.2), -- anticipation
	K(0.1552, 0.197, 0.276, 0.278, -4.7, 54.9, 2.2),
	K(0.2266, 0.139, 0.542, 0.376, -15.9, 63.1, 24.9), -- lifting
	K(0.2449, 0.043, 0.556, 0.674, -9.0, 42.4, 13.0),
	K(0.2633, -0.134, 0.586, 0.916, -8.1, 21.4, 6.1),
	K(0.2816, -0.363, 0.635, 1.075, -9.8, 0.4, 0.0),
	K(0.2999, -0.611, 0.697, 1.136, -13.9, -20.3, -7.1),
	K(0.3183, -0.838, 0.769, 1.100, -22.2, -40.1, -17.8),
	K(0.3366, -1.011, 0.844, 0.981, -40.8, -57.4, -38.4), -- wind-up: hands up high, haft across the top (DI2 607.33)
	K(0.3566, -0.837, 0.647, 1.085, -21.6, -37.8, -18.3),
	K(0.3765, -0.604, 0.447, 1.089, -13.2, -15.8, -8.8),
	K(0.3965, -0.355, 0.251, 0.978, -8.7, 7.1, -2.8),
	K(0.4164, -0.138, 0.069, 0.756, -6.3, 30.3, 2.0),
	K(0.4364, 0.004, -0.095, 0.446, -5.9, 53.6, 7.4), -- strike (DI2 607.43)
	K(0.4532, -0.157, -0.512, 0.198, -16.7, 37.7, 19.6),
	K(0.47, -0.373, -0.936, -0.068, -22.1, 20.9, 26.8), -- contact (DI2 607.48)
	K(0.515, -0.426, -2.095, -1.609, -21.4, 20.7, 13.0),
	K(0.56, -0.487, -3.213, -3.149, -22.7, 20.1, -0.0), -- follow-through below the screen
	K(0.72, 0.009, -0.830, -0.483, -19.1, 14.8, 21.2), -- recovery rising from the bottom left (DI2 616)
	K(0.87, 0.127, 0.197, 0.315, -11.8, 22.5, 21.5), -- settle
	K(0.935, 0.075, 0.086, 0.178, -4.7, 11.8, 9.9),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- a flat cleave: laid over on its side, swept from the right across to the left
MeleeMoves.AxeCleave = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): side cleave right to left
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0437, 0.003, 0.178, 0.142, -9.3, 9.1, -6.1),
	K(0.0873, 0.020, 0.352, 0.259, -18.0, 19.1, -10.9), -- anticipation
	K(0.2356, 0.281, 0.934, 0.388, -5.1, 19.5, -17.1), -- drawn back right
	K(0.2748, 0.320, 0.726, 0.312, -7.8, 35.8, -12.0),
	K(0.3141, 0.326, 0.525, 0.188, -13.6, 51.7, -4.1), -- accelerating
	K(0.3353, 0.362, 0.614, -0.092, -31.0, 47.9, 27.4),
	K(0.3565, 0.333, 0.731, -0.355, -42.1, 39.2, 53.2),
	K(0.3776, 0.234, 0.852, -0.596, -46.8, 28.1, 74.0),
	K(0.3988, 0.071, 0.949, -0.810, -46.9, 16.2, 92.1),
	K(0.42, -0.141, 0.999, -0.997, -43.2, 5.0, 109.5), -- contact: head across the centre
	K(0.44, -0.138, 0.777, -0.548, -24.7, 5.8, 111.0),
	K(0.46, -0.114, 0.525, -0.160, -6.4, 9.6, 114.4),
	K(0.48, -0.064, 0.266, 0.161, 10.9, 16.2, 117.0),
	K(0.5, 0.015, 0.035, 0.408, 27.0, 25.9, 117.2), -- follow-through left
	K(0.57, 0.123, -0.145, 0.283, 49.6, 34.4, 108.2),
	K(0.64, 0.212, -0.252, 0.085, 75.4, 41.3, 92.7), -- carried left
	K(0.6667, 0.132, -0.343, 0.119, 62.1, 24.7, 88.5),
	K(0.6933, 0.050, -0.357, 0.153, 47.1, 12.5, 78.2),
	K(0.72, -0.009, -0.320, 0.165, 31.7, 6.3, 63.7),
	K(0.7467, -0.054, -0.259, 0.163, 16.8, 4.5, 48.0),
	K(0.7733, -0.106, -0.145, 0.178, -0.1, 4.0, 33.4),
	K(0.8, -0.131, 0.000, 0.162, -16.6, 7.7, 19.3), -- recovery
	K(0.9, -0.057, -0.008, 0.093, -8.0, 4.5, 9.3),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- one hand: a short, quick chop off the wrist (hand and forearm kept in view)
MeleeMoves.AxeJab = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): short chop, contact = DI2 607.48
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.06, 0.100, 0.245, 0.184, -2.1, 22.1, 7.4),
	K(0.12, 0.143, 0.517, 0.277, -8.7, 43.6, 18.0), -- cocked
	K(0.2, -0.107, 0.067, 0.313, -20.2, 39.9, 16.4), -- strike
	K(0.28, -0.332, -0.924, -0.104, -24.7, 25.4, 28.0), -- contact (DI2 607.48)
	K(0.4, -0.649, -2.614, -2.445, -21.3, 19.7, 11.2), -- follow-through
	K(0.65, 0.104, -0.041, 0.223, -15.0, 21.0, 26.6), -- recovery
	K(0.825, 0.067, -0.037, 0.134, -6.1, 11.3, 12.3),
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- KATANA: a fast diagonal draw from high right to low left (twice in the combo, round a flat cut)
MeleeMoves.KatanaDiag = { -- authored in camera space (tools/anim/melee_clips/Tsukiyo.json, melee_author.py): DI2 katana (623 rest, 632.4 mid-cut)
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.1, -0.470, 0.090, -0.529, -7.8, -15.5, 3.7), -- anticipation
	K(0.16, -0.558, 0.408, -0.401, -1.2, -19.1, -11.9),
	K(0.22, -0.656, 0.776, -0.298, 4.4, -24.2, -27.4), -- raised high right
	K(0.3, -0.731, 0.676, -0.374, 1.5, -9.9, -28.0), -- strike
	K(0.364, -0.828, 0.484, -0.663, 3.2, -3.2, -31.6), -- contact (DI2 632.4)
	K(0.3975, -0.636, 0.546, -0.653, -8.0, -5.2, -13.5, 0, -0.007, -0.200, 0.043),
	K(0.431, -0.485, 0.645, -0.670, -18.2, -10.7, 4.1, 0, -0.014, -0.400, 0.086),
	K(0.4645, -0.383, 0.758, -0.719, -26.4, -18.9, 20.9, 0, -0.021, -0.600, 0.129),
	K(0.4981, -0.331, 0.862, -0.803, -32.2, -29.0, 37.5, 0, -0.029, -0.800, 0.171),
	K(0.5316, -0.320, 0.936, -0.918, -34.8, -40.2, 55.1, 0, -0.036, -1.000, 0.214),
	K(0.5651, -0.339, 0.962, -1.056, -32.4, -51.5, 75.8, 0, -0.043, -1.200, 0.257),
	K(0.5986, -0.369, 0.931, -1.206, -21.2, -61.1, 104.1, 0, -0.050, -1.400, 0.300), -- follow-through down-left
	K(0.6401, -0.361, 0.758, -1.128, 2.9, -57.8, 126.5, 0, -0.050, -1.400, 0.300),
	K(0.6816, -0.328, 0.580, -1.060, 20.7, -50.6, 142.7, 0, -0.050, -1.400, 0.300), -- held low
	K(0.7169, -0.216, 0.587, -0.856, 4.4, -47.8, 109.7, 0, -0.042, -1.167, 0.250),
	K(0.7522, -0.102, 0.538, -0.672, -6.3, -40.0, 81.7, 0, -0.033, -0.933, 0.200),
	K(0.7874, -0.020, 0.442, -0.514, -11.5, -30.7, 57.8, 0, -0.025, -0.700, 0.150),
	K(0.8227, 0.031, 0.315, -0.381, -11.9, -20.0, 36.8, 0, -0.017, -0.467, 0.100),
	K(0.858, 0.049, 0.159, -0.280, -6.9, -8.9, 18.0, 0, -0.008, -0.233, 0.050),
	K(0.8933, 0.007, 0.007, -0.205, 1.4, -0.5, -1.3), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- a flat horizontal cut across the view, the blade laid on its side (the Firebreak's cleave path)
MeleeMoves.KatanaFlat = { -- authored in camera space (tools/anim/melee_clips/Tsukiyo.json, melee_author.py): flat cut right to left
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0805, -0.475, 0.076, -0.589, -7.4, -13.4, 2.4), -- anticipation
	K(0.1118, -0.470, 0.268, -0.469, -5.9, -17.8, -15.4),
	K(0.143, -0.464, 0.510, -0.368, -5.8, -22.4, -33.7),
	K(0.1743, -0.440, 0.801, -0.278, -7.3, -26.9, -52.6), -- drawn out right
	K(0.2078, -0.519, 0.673, -0.260, 1.1, -12.4, -47.9, 0, -0.050, 0.000, 0.000), -- accelerating
	K(0.2414, 0.540, 0.582, -1.333, 1.3, 2.1, -36.8), -- sweep
	K(0.2737, 0.726, 0.601, -1.386, -7.7, 11.4, -16.5),
	K(0.306, 0.918, 0.786, -1.496, -29.0, 20.7, 6.9),
	K(0.3384, 0.969, 1.027, -1.698, -56.4, 20.4, 24.8),
	K(0.3707, 0.914, 1.188, -1.948, -77.2, 12.7, 36.4),
	K(0.403, 0.802, 1.282, -2.263, -93.5, 0.3, 51.1), -- contact: level across the centre
	K(0.433, 0.543, 1.292, -1.989, -78.5, -16.4, 52.0, 0, -0.010, -0.280, 0.060),
	K(0.4631, 0.293, 1.215, -1.734, -60.7, -32.3, 60.9, 0, -0.020, -0.560, 0.120),
	K(0.4931, 0.093, 1.061, -1.500, -35.7, -43.1, 79.5, 0, -0.030, -0.840, 0.180),
	K(0.5232, -0.029, 0.858, -1.295, -4.9, -44.1, 104.5, 0, -0.040, -1.120, 0.240),
	K(0.5532, -0.085, 0.631, -1.136, 22.4, -36.5, 125.1, 0, -0.050, -1.400, 0.300), -- out left
	K(0.7071, 0.154, 0.398, -1.268, 30.8, -29.7, 134.1, 0, -0.050, -1.400, 0.300), -- held left, low
	K(0.736, 0.112, 0.359, -1.074, 24.5, -36.0, 111.5, 0, -0.042, -1.167, 0.250),
	K(0.7648, 0.064, 0.328, -0.881, 13.1, -39.4, 84.9, 0, -0.033, -0.933, 0.200),
	K(0.7937, 0.041, 0.292, -0.687, 0.9, -35.5, 57.3, 0, -0.025, -0.700, 0.150),
	K(0.8226, 0.035, 0.224, -0.503, -5.1, -25.8, 34.4, 0, -0.017, -0.467, 0.100),
	K(0.8514, 0.014, 0.118, -0.342, -3.8, -14.9, 16.0, 0, -0.008, -0.233, 0.050),
	K(0.8803, -0.055, 0.008, -0.198, 1.3, -6.3, -1.3), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- one hand: a straight thrust, the left hand off the grip
MeleeMoves.KatanaThrust = { -- authored in camera space (tools/anim/melee_clips/Tsukiyo.json, melee_author.py): one-hand thrust
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.15, 1.023, -0.145, -1.113, -7.3, -2.8, 12.4), -- drawn back
	K(0.24, 1.062, -0.163, -1.152, -7.0, -3.8, 12.3), -- held
	K(0.311, 1.193, 0.547, -3.210, -23.0, -2.9, 2.4), -- contact: point driven in
	K(0.42, 1.199, 0.547, -3.211, -23.1, -2.4, 2.4), -- hold
	K(0.7, 0.133, 0.072, -1.117, -8.5, 4.2, 7.5), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- TOMAHAWK: a quick overhead chop (the Firebreak's, shorter, the head in view all the way down), and a hook that
-- bites side-on, carries through to the left and pulls back toward you
MeleeMoves.HawkChop = { -- authored in camera space (tools/anim/melee_clips/Hawk.json, melee_author.py): DI2 axe (387 rest, 384.87 raised) + fire axe contact 607.48
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0898, 0.110, -0.005, -0.014, -11.9, 17.9, -10.6), -- anticipation
	K(0.1257, 0.317, 0.235, -0.130, -1.2, 37.3, -13.5),
	K(0.1616, 0.456, 0.492, -0.305, 15.8, 55.6, -23.9),
	K(0.1975, 0.514, 0.782, -0.509, 53.7, 68.9, -55.8), -- wind-up: raised beside the head (DI2 384.87)
	K(0.2334, 0.251, 0.767, -0.352, 11.8, 55.4, -9.6),
	K(0.2693, -0.107, 0.751, -0.198, -1.6, 34.3, 8.6), -- strike
	K(0.2979, -0.579, 0.757, 0.174, -7.0, 15.3, 2.7),
	K(0.3264, -1.073, 0.877, 0.484, -20.7, -3.0, -1.8),
	K(0.355, -1.504, 1.045, 0.690, -38.5, -14.7, -6.3), -- contact
	K(0.46, -5.889, -1.586, 0.906, -48.6, -19.2, -7.8), -- follow-through low
	K(0.58, -3.210, -0.768, 0.608, -31.0, -20.1, 3.7),
	K(0.7, -0.489, 0.067, 0.263, -14.3, -16.8, 15.6), -- recovery
	K(0.86, -0.093, 0.074, 0.059, -6.2, -13.5, 17.1), -- settle
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
MeleeMoves.HawkHook = { -- authored in camera space (tools/anim/melee_clips/Hawk.json, melee_author.py): side hook right to left
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.04, -0.008, 0.192, 0.008, -15.0, -11.5, -5.3),
	K(0.08, -0.013, 0.402, -0.060, -31.8, -21.1, -13.9),
	K(0.12, 0.002, 0.612, -0.202, -51.1, -27.6, -25.7), -- drawn back right
	K(0.1467, 0.032, 0.544, -0.169, -41.6, -10.1, -27.8),
	K(0.1733, 0.053, 0.430, -0.177, -31.6, 6.8, -32.8),
	K(0.2, 0.048, 0.281, -0.230, -19.2, 22.5, -41.2), -- accelerating
	K(0.225, -0.005, 0.159, -0.287, -5.5, 34.0, -41.0),
	K(0.25, -0.021, 0.078, -0.430, 8.5, 51.5, -43.1),
	K(0.275, -0.054, 0.093, -0.619, 21.0, 71.6, -48.6),
	K(0.3, -0.144, 0.181, -0.781, 79.3, 88.7, -104.4), -- contact: across the centre
	K(0.3333, -0.111, 0.409, -0.637, -17.2, 84.4, 10.9),
	K(0.3667, -0.076, 0.658, -0.477, -14.2, 78.4, 26.7),
	K(0.4, -0.042, 0.920, -0.295, -6.8, 72.8, 38.3), -- carried left
	K(0.45, -0.113, 0.697, -0.232, 2.1, 56.8, 33.6),
	K(0.5, -0.230, 0.463, -0.179, 6.8, 40.6, 33.4),
	K(0.55, -0.388, 0.218, -0.150, 10.7, 24.5, 34.7), -- pulled back
	K(0.65, -0.273, 0.119, -0.027, 3.7, 6.0, 24.4),
	K(0.75, -0.167, 0.146, 0.038, -10.5, -10.0, 14.8), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- TRENCH KNIFE: a straight stab and a punch that turns the knuckle guard into the face, both up through the crosshair
MeleeMoves.KnuckleStab = { -- authored in camera space (tools/anim/melee_clips/Knuckler.json, melee_author.py): DI2 hunting knife (268.6 rest, 272.8 contact)
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.0845, -0.149, 0.022, 0.345, -8.5, 5.7, 21.8), -- cocked back
	K(0.1549, -0.223, 0.000, 0.376, -8.3, 7.7, 17.1), -- held
	K(0.192, -0.173, -0.031, 0.147, 2.7, 10.2, 0.3),
	K(0.2291, -0.127, -0.053, -0.137, 17.5, 12.8, -16.1),
	K(0.2662, -0.065, -0.030, -0.452, 33.2, 15.6, -30.5), -- drive
	K(0.31, 0.088, 0.020, -0.952, 55.2, 12.4, -31.1), -- contact (DI2 272.8)
	K(0.365, 0.102, 0.023, -0.925, 51.7, 4.4, -15.4),
	K(0.42, 0.106, 0.028, -0.895, 50.5, -4.2, -0.3), -- hold
	K(0.5133, 0.087, 0.011, -0.575, 33.4, -4.7, 4.7),
	K(0.6067, 0.104, 0.065, -0.287, 16.5, -3.3, 12.8),
	K(0.7, 0.141, 0.153, -0.073, 1.8, -0.5, 22.6), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
MeleeMoves.KnucklePunch = { -- authored in camera space (tools/anim/melee_clips/Knuckler.json, melee_author.py): guard punch
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.12, -0.175, 0.026, 0.408, -8.1, 5.5, 21.8), -- cocked low
	K(0.22, -0.249, 0.004, 0.440, -7.9, 7.5, 17.1), -- held
	K(0.28, 0.161, 0.295, -0.230, 2.1, 8.5, 3.8), -- drive
	K(0.333, 0.579, 0.493, -0.551, 0.2, 9.2, 4.6), -- contact: knuckle guard forward, blade leaning up-left
	K(0.43, 0.532, 0.501, -0.549, 1.1, 8.8, 4.3), -- hold
	K(0.7, 0.145, 0.123, -0.091, -0.7, 9.3, 5.2), -- recovery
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
