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
	K(0.1, 0.095, -0.212, -0.128, 19.3, 16.4, -29.0), -- anticipation
	K(0.27, -0.124, 0.365, 0.058, 13.4, 17.0, 2.7), -- lifting
	K(0.38, -0.473, 0.322, 0.327, 33.3, 18.9, -27.5), -- wind-up: hands up high, haft across the top (DI2 607.33)
	K(0.43, -0.351, -0.270, -0.218, 15.3, 10.6, -6.7), -- strike (DI2 607.43)
	K(0.47, -0.564, -0.981, -1.214, -11.1, -30.5, -0.0), -- contact (DI2 607.48)
	K(0.56, 1.526, -2.968, -4.554, -16.4, -7.8, -30.4), -- follow-through below the screen
	K(0.72, 0.692, -0.987, -1.272, -8.2, 19.7, -3.5), -- recovery rising from the bottom left (DI2 616)
	K(0.87, 0.214, 0.011, -0.077, -3.7, 19.7, -0.1), -- settle
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- a flat cleave: laid over on its side, swept from the right across to the left
MeleeMoves.AxeCleave = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): side cleave right to left
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.1, 0.022, -0.127, -0.040, 17.2, 8.0, -26.1), -- anticipation
	K(0.27, 0.322, 0.312, 0.290, 30.5, 16.3, -25.2), -- drawn back right
	K(0.36, 0.060, 0.297, 0.140, 4.3, 3.3, -25.2), -- accelerating
	K(0.42, 0.866, 0.993, -1.178, -33.1, -18.7, 71.8), -- contact: head across the centre
	K(0.5, -0.437, 0.019, -0.149, 21.2, -31.9, 120.9), -- follow-through left
	K(0.64, -0.278, -0.209, -0.212, 35.9, -18.5, 131.5), -- carried left
	K(0.8, -0.265, -0.147, -0.172, -7.6, -22.5, 2.2), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- one hand: a short, quick chop off the wrist (hand and forearm kept in view)
MeleeMoves.AxeJab = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): short chop, contact = DI2 607.48
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.12, -0.045, 0.302, 0.087, 6.2, 7.4, -1.2), -- cocked
	K(0.2, -0.454, -0.019, -0.176, -5.4, -6.2, -9.6), -- strike
	K(0.28, -0.565, -0.981, -1.215, -11.1, -30.7, -0.0), -- contact (DI2 607.48)
	K(0.4, 1.276, -2.458, -3.970, -6.8, 20.8, -17.3), -- follow-through
	K(0.65, 0.195, -0.175, -0.193, -11.3, 20.4, 1.1), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- KATANA: a fast diagonal draw from high right to low left (twice in the combo, round a flat cut)
MeleeMoves.KatanaDiag = { -- authored in camera space (tools/anim/melee_clips/Tsukiyo.json, melee_author.py): DI2 katana (623 rest, 632.4 mid-cut)
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.1, 0.096, -0.129, -0.570, 17.7, -25.4, 3.3), -- anticipation
	K(0.22, 0.156, 0.382, -0.034, 29.7, -15.3, -29.2), -- raised high right
	K(0.3, 0.179, 0.283, -0.199, 33.5, 9.7, -30.1), -- strike
	K(0.364, -0.090, 0.278, -0.459, 28.0, 3.3, -33.6), -- contact (DI2 632.4)
	K(0.46, 0.320, 0.860, -0.804, 14.2, -52.4, 113.1, 0, -0.050, -1.400, 0.300), -- follow-through down-left
	K(0.6, 0.409, 0.455, -0.837, 49.3, -37.8, 142.5, 0, -0.050, -1.400, 0.300), -- held low
	K(0.82, 0.500, -0.047, -0.944, 17.0, 1.6, 7.4), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- a flat horizontal cut across the view, the blade laid on its side (the Firebreak's cleave path)
MeleeMoves.KatanaFlat = { -- authored in camera space (tools/anim/melee_clips/Tsukiyo.json, melee_author.py): flat cut right to left
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.12, 0.064, -0.114, -0.627, 17.8, -25.1, 1.9), -- anticipation
	K(0.26, 0.310, 0.465, -0.017, 11.8, -23.6, -55.3), -- drawn out right
	K(0.31, 0.427, 0.162, -0.197, 43.6, 9.6, -50.2), -- accelerating
	K(0.36, 0.791, 0.332, -0.667, 38.1, 29.4, -51.2), -- sweep
	K(0.403, 1.329, 1.694, -1.700, -63.2, -2.1, 57.8), -- contact: level across the centre
	K(0.48, 0.583, 0.665, -0.899, 40.4, -32.9, 118.3, 0, -0.050, -1.400, 0.300), -- out left
	K(0.66, 0.809, 0.481, -1.152, 52.4, -25.2, 128.6, 0, -0.050, -1.400, 0.300), -- held left, low
	K(0.86, 0.455, -0.055, -0.939, 17.6, -2.6, 7.4), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- one hand: a straight thrust, the left hand off the grip
MeleeMoves.KatanaThrust = { -- authored in camera space (tools/anim/melee_clips/Tsukiyo.json, melee_author.py): one-hand thrust
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.15, 1.451, -0.111, -1.348, 22.0, -17.7, 12.2), -- drawn back
	K(0.24, 1.737, -0.056, -1.393, 17.3, 5.3, 11.6), -- held
	K(0.311, 1.301, 1.267, -2.274, -6.8, 9.0, -1.4), -- contact: point driven in
	K(0.42, 1.405, 1.259, -2.320, -6.5, 19.7, -1.5), -- hold
	K(0.7, 0.896, 0.140, -1.192, 15.0, 20.8, 7.2), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- TOMAHAWK: a quick overhead chop (the Firebreak's, shorter, the head in view all the way down), and a hook that
-- bites side-on, carries through to the left and pulls back toward you
MeleeMoves.HawkChop = { -- authored in camera space (tools/anim/melee_clips/Hawk.json, melee_author.py): DI2 axe (387 rest, 384.87 raised) + fire axe contact 607.48
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.1, 0.168, -0.075, -0.071, -4.5, 35.6, -30.6), -- anticipation
	K(0.22, 0.514, 0.782, -0.511, 54.5, 69.1, -56.8), -- wind-up: raised beside the head (DI2 384.87)
	K(0.3, -0.168, 0.754, -0.137, 2.6, 19.5, 20.0), -- strike
	K(0.355, -1.281, 1.128, 0.704, -40.8, -7.2, -0.2), -- contact
	K(0.46, -5.961, -1.581, 0.889, -50.9, -24.8, 9.6), -- follow-through low
	K(0.7, -0.411, 0.212, 0.307, -19.4, -15.3, 19.1), -- recovery
	K(0.86, -0.095, 0.074, 0.059, -6.1, -13.7, 17.3), -- settle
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
	K(0.12, -0.198, -0.112, 0.026, -5.9, -7.0, 19.1), -- cocked back
	K(0.22, -0.232, -0.156, 0.010, -7.8, 3.3, 0.9), -- held
	K(0.27, -1.377, -0.195, -1.125, 89.9, 41.2, -59.0), -- drive
	K(0.31, -0.102, 0.220, -1.191, 127.1, 47.5, -92.3), -- contact (DI2 272.8)
	K(0.42, -0.001, 0.191, -1.097, 94.5, 16.0, 7.5), -- hold
	K(0.7, -0.105, 0.084, -0.016, 2.2, -7.1, 19.6), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
MeleeMoves.KnucklePunch = { -- authored in camera space (tools/anim/melee_clips/Knuckler.json, melee_author.py): guard punch
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.12, -0.149, -0.004, 0.072, -15.7, -3.8, 22.6), -- cocked low
	K(0.22, -0.185, -0.077, 0.057, -18.0, 15.8, -11.8), -- held
	K(0.28, -0.149, 0.138, -0.140, 11.2, 13.0, 3.6), -- drive
	K(0.333, 0.125, 0.473, -0.068, 12.0, 6.9, 0.1), -- contact: knuckle guard on the crosshair
	K(0.43, 0.078, 0.489, -0.069, 12.0, 6.8, 0.3), -- hold
	K(0.7, -0.039, 0.159, 0.025, -2.4, -5.0, 19.3), -- recovery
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
