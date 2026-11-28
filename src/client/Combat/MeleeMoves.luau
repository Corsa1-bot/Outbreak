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
	K(0.1, 0.248, 0.037, 0.127, 1.4, 50.2, -15.4), -- anticipation
	K(0.27, 0.139, 0.542, 0.375, -15.9, 63.1, 25.0), -- lifting
	K(0.38, -1.010, 0.844, 0.982, -40.7, -57.4, -38.3), -- wind-up: hands up high, haft across the top (DI2 607.33)
	K(0.43, 0.003, -0.095, 0.448, -5.9, 53.4, 7.4), -- strike (DI2 607.43)
	K(0.47, -0.502, -0.927, 0.051, -18.4, 6.1, 25.8), -- contact (DI2 607.48)
	K(0.56, -0.503, -3.051, -3.087, -34.1, 17.2, 1.1), -- follow-through below the screen
	K(0.72, 0.002, -0.779, -0.435, -22.3, 13.5, 21.4), -- recovery rising from the bottom left (DI2 616)
	K(0.87, -0.363, 0.030, 0.400, 5.4, -24.6, 20.0), -- settle
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- a flat cleave: laid over on its side, swept from the right across to the left
MeleeMoves.AxeCleave = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): side cleave right to left
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.1, 0.013, 0.354, 0.262, -18.2, 18.3, -10.9), -- anticipation
	K(0.27, 0.390, 0.889, 0.313, -0.7, 31.8, -18.6), -- drawn back right
	K(0.36, 0.326, 0.525, 0.188, -13.6, 51.7, -4.1), -- accelerating
	K(0.42, -0.093, 0.904, -0.904, -30.7, 9.1, 107.5), -- contact: head across the centre
	K(0.46, -0.333, 0.749, -0.226, -37.0, -8.1, 119.9), -- tip-look fill
	K(0.5, 0.114, -0.140, 0.249, 53.0, 34.3, 103.1), -- follow-through left
	K(0.64, 0.212, -0.252, 0.085, 75.4, 41.3, 92.7), -- carried left
	K(0.7, -0.145, -0.114, -0.764, 14.0, 18.6, 103.6), -- tip-look fill
	K(0.8, -0.007, 0.111, 0.289, -27.6, 17.2, 20.9), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- one hand: a short, quick chop off the wrist (hand and forearm kept in view)
MeleeMoves.AxeJab = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): short chop, contact = DI2 607.48
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.12, 0.143, 0.517, 0.277, -8.7, 43.6, 18.0), -- cocked
	K(0.2, -0.109, 0.067, 0.315, -20.1, 39.7, 16.3), -- strike
	K(0.28, -0.502, -0.927, 0.051, -18.4, 6.1, 25.8), -- contact (DI2 607.48)
	K(0.4, -0.668, -2.479, -2.398, -31.5, 16.1, 13.0), -- follow-through
	K(0.65, -0.322, -0.225, 0.322, 4.1, -19.9, 24.7), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- KATANA: a fast diagonal draw from high right to low left (twice in the combo, round a flat cut)
MeleeMoves.KatanaDiag = { -- authored in camera space (tools/anim/melee_clips/Tsukiyo.json, melee_author.py): DI2 katana (623 rest, 632.4 mid-cut)
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.1, -0.612, 0.077, -0.560, -6.8, -29.3, 4.0), -- anticipation
	K(0.22, -0.640, 0.768, -0.295, 5.2, -22.6, -27.0), -- raised high right
	K(0.3, -0.591, 0.605, -0.399, 8.5, 3.4, -27.6), -- strike
	K(0.364, -0.828, 0.484, -0.663, 3.2, -3.2, -31.6), -- contact (DI2 632.4)
	K(0.46, -0.355, 0.803, -1.118, 4.1, -54.8, 125.6, 0, -0.050, -1.400, 0.300), -- follow-through down-left
	K(0.6, -0.202, 0.395, -0.979, 36.5, -31.3, 153.2, 0, -0.050, -1.400, 0.300), -- held low
	K(0.65, 2.063, -0.179, -2.837, 18.8, -36.6, 105.6, 0, -0.038, -1.082, 0.232), -- tip-look fill
	K(0.665, 2.484, -0.246, -3.054, 1.9, -37.1, 79.8, 0, -0.035, -0.986, 0.211), -- tip-look fill
	K(0.68, 2.681, -0.234, -2.992, -16.0, -25.8, 54.0, 0, -0.032, -0.891, 0.191), -- tip-look fill
	K(0.7, 2.656, -0.125, -2.611, -33.2, 10.5, 36.1, 0, -0.027, -0.764, 0.164), -- tip-look fill
	K(0.715, 2.282, -0.139, -2.152, -26.7, 18.9, 29.0, 0, -0.024, -0.668, 0.144), -- tip-look fill
	K(0.73, 1.854, -0.143, -1.718, -18.7, 20.9, 22.1, 0, -0.020, -0.573, 0.123), -- tip-look fill
	K(0.82, 0.267, 0.004, -0.312, 2.1, 26.3, -1.5), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- a flat horizontal cut across the view, the blade laid on its side (the Firebreak's cleave path)
MeleeMoves.KatanaFlat = { -- authored in camera space (tools/anim/melee_clips/Tsukiyo.json, melee_author.py): flat cut right to left
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.12, -0.619, 0.067, -0.616, -6.8, -27.3, 2.7), -- anticipation
	K(0.26, -0.493, 0.870, -0.305, -15.3, -31.8, -56.5), -- drawn out right
	K(0.31, -0.347, 0.502, -0.319, 18.5, 3.8, -46.6, 0, -0.050, 0.000, 0.000), -- accelerating
	K(0.36, 0.072, 0.471, -0.771, 11.9, 23.3, -47.8), -- sweep
	K(0.403, 0.737, 1.295, -2.183, -85.9, -5.8, 51.5), -- contact: level across the centre
	K(0.44, 0.597, 1.283, -2.125, -99.9, -6.7, 48.5, 0, -0.024, -0.673, 0.144), -- tip-look fill
	K(0.46, 0.851, 0.906, -2.296, -147.5, 28.3, 54.9, 0, -0.037, -1.037, 0.222), -- tip-look fill
	K(0.48, -0.095, 0.659, -1.141, 19.5, -38.1, 123.4, 0, -0.050, -1.400, 0.300), -- out left
	K(0.66, 0.144, 0.415, -1.270, 29.2, -30.9, 133.3, 0, -0.050, -1.400, 0.300), -- held left, low
	K(0.71, 1.539, 0.067, -2.294, 5.1, -37.7, 83.8, 0, -0.038, -1.050, 0.225), -- tip-look fill
	K(0.725, 1.807, 0.040, -2.342, -10.1, -30.9, 61.1, 0, -0.034, -0.945, 0.203), -- tip-look fill
	K(0.74, 2.027, 0.112, -2.244, -29.0, -6.9, 42.0, 0, -0.030, -0.840, 0.180), -- tip-look fill
	K(0.76, 1.759, -0.019, -1.823, -19.4, -1.2, 30.8, 0, -0.025, -0.700, 0.150), -- tip-look fill
	K(0.86, 0.195, 0.004, -0.268, 1.9, 18.3, -1.4), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- one hand: a straight thrust, the left hand off the grip
MeleeMoves.KatanaThrust = { -- authored in camera space (tools/anim/melee_clips/Tsukiyo.json, melee_author.py): one-hand thrust
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.15, 1.023, -0.145, -1.113, -7.3, -2.8, 12.4), -- drawn back
	K(0.24, 1.087, -0.158, -1.156, -7.5, -1.4, 12.3), -- held
	K(0.311, 0.786, 0.665, -2.552, -31.3, 2.5, -3.5), -- contact: point driven in
	K(0.42, 0.938, 0.629, -2.594, -30.3, 17.8, -3.7), -- hold
	K(0.7, 0.279, 0.083, -1.176, -10.5, 18.9, 7.9), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- TOMAHAWK: a quick overhead chop (the Firebreak's, shorter, the head in view all the way down), and a hook that
-- bites side-on, carries through to the left and pulls back toward you
MeleeMoves.HawkChop = { -- authored in camera space (tools/anim/melee_clips/Hawk.json, melee_author.py): DI2 axe (387 rest, 384.87 raised) + fire axe contact 607.48
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.1, 0.168, -0.074, -0.070, -4.5, 35.6, -30.6), -- anticipation
	K(0.22, 0.514, 0.782, -0.510, 54.3, 69.0, -56.5), -- wind-up: raised beside the head (DI2 384.87)
	K(0.235, 0.106, 0.657, -0.247, 48.0, -15.4, 48.9), -- tip-look fill
	K(0.25, 0.161, 0.677, -0.299, 28.2, 14.0, 15.6), -- tip-look fill
	K(0.3, -0.160, 0.754, -0.143, 2.0, 21.2, 18.7), -- strike
	K(0.355, -1.281, 1.128, 0.704, -40.8, -7.2, -0.2), -- contact
	K(0.46, -5.959, -1.581, 0.890, -50.9, -24.6, 9.4), -- follow-through low
	K(0.7, -0.410, 0.212, 0.307, -19.4, -15.2, 18.9), -- recovery
	K(0.86, -0.094, 0.074, 0.059, -6.1, -13.6, 17.2), -- settle
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
MeleeMoves.HawkHook = { -- authored in camera space (tools/anim/melee_clips/Hawk.json, melee_author.py): side hook right to left
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.12, 0.000, 0.613, -0.203, -51.3, -28.0, -25.5), -- drawn back right
	K(0.2, 0.111, 0.306, -0.167, -5.2, 35.6, -66.8), -- accelerating
	K(0.3, 0.029, 0.386, -0.612, 52.2, 94.7, -88.4), -- contact: across the centre
	K(0.4, -0.044, 0.901, -0.241, 9.4, 64.3, 32.1), -- carried left
	K(0.55, -0.161, 0.502, -0.039, -3.4, 29.1, 42.0), -- pulled back
	K(0.75, -0.171, 0.225, 0.078, -11.2, -15.6, 22.4), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- TRENCH KNIFE: a straight stab and a punch that turns the knuckle guard into the face, both up through the crosshair
MeleeMoves.KnuckleStab = { -- authored in camera space (tools/anim/melee_clips/Knuckler.json, melee_author.py): DI2 hunting knife (268.6 rest, 272.8 contact)
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.12, 0.640, 0.563, -0.040, -44.3, 9.6, 41.2), -- cocked back
	K(0.22, 0.616, 0.500, -0.005, -53.3, 27.5, 9.1), -- held
	K(0.27, -0.906, 0.079, -0.318, 66.3, 38.0, -89.7), -- drive
	K(0.31, 0.228, -0.023, -1.086, 86.8, 32.8, -91.9), -- contact (DI2 272.8)
	K(0.42, 0.334, -0.011, -0.992, 55.8, 3.3, -0.1), -- hold
	K(0.7, 0.700, 0.655, -0.230, -36.3, 9.4, 38.4), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
MeleeMoves.KnucklePunch = { -- authored in camera space (tools/anim/melee_clips/Knuckler.json, melee_author.py): guard punch
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.12, 0.697, 0.657, -0.106, -53.4, 12.1, 49.5), -- cocked low
	K(0.22, 0.682, 0.600, -0.068, -65.5, 28.4, 19.2), -- held
	K(0.28, 0.621, 0.629, -0.331, -28.9, 27.7, 18.3), -- drive
	K(0.333, 0.889, 0.840, -0.608, -29.3, 21.5, 15.3), -- contact: knuckle guard on the crosshair
	K(0.43, 0.845, 0.864, -0.604, -29.2, 21.3, 15.5), -- hold
	K(0.7, 0.774, 0.717, -0.280, -40.7, 11.3, 40.6), -- recovery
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
