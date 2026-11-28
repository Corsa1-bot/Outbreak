-- Melee swing poses (feel pass 2026-11-27, Dead Island-style TIMING only): every move eases into a wind-up, snaps
-- through a fast strike, follows through past the target, recovers and overshoots a touch before it settles.
-- Keys are { u (0..1 of the move's Time), pos (grip space, studs), rot (deg: X pitch +tip up, Y yaw +left, Z roll) }
-- and are joined by a time-scaled Hermite spline (C1-smooth, no linear snaps), rotated about Viewmodel's ELBOW.
-- Config/Weapons <weapon>.Moves names the move per swing; Hit there is when contact lands (here: the key after the
-- fast strike segment). side = -1 mirrors a move (left-to-right instead of right-to-left).
local rad = math.rad

-- tw (deg, optional) twists the weapon about its own haft at the grip, on top of the hold: the arm path stays the
-- same while the edge turns to lead the cut (Viewmodel applies MeleeMoves.twist to the held melee each frame)
-- lx, ly, lz (optional, grip space) shift a two-hander's left block fist off its rest spot for the key (its straight
-- forearm comes from a fixed shoulder, so a wind-up can run the wrist cuff into the grip)
local function K(u, px, py, pz, rx, ry, rz, tw, lx, ly, lz)
	return { u = u, p = Vector3.new(px, py, pz), r = Vector3.new(rx, ry, rz), t = Vector3.new(tw or 0, 0, 0),
		l = Vector3.new(lx or 0, ly or 0, lz or 0) }
end

local MeleeMoves = {}

-- FIRE AXE: hauled up over the right shoulder (a little dip first), a heavy chop down through the target, the head
-- carries on low, then comes back up and settles. Every strike spends 3+ frames in view (review: a strike that
-- crossed the screen in one frame read as a pop): the peak sits ~0.08 before contact with a key between.
MeleeMoves.AxeOverhead = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): DI2 fire axe heavy: lifted over the right shoulder, down through the centre, out the bottom, rises back
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.1, 0.318, -0.043, -0.051, -1.6, 23.3, 2.6), -- anticipation: a small dip
	K(0.27, 0.005, 0.169, 0.116, -6.0, 26.5, 38.8), -- lifting
	K(0.38, -0.035, -0.014, 0.004, 28.4, 28.0, 54.6), -- wind-up peak: head up and back over the right shoulder
	K(0.43, -0.562, 0.084, 0.201, -15.4, -25.7, 27.3), -- strike: coming over
	K(0.47, -0.474, 0.038, 0.052, -30.6, -25.1, 14.6), -- contact: head on the crosshair
	K(0.56, 0.032, -0.027, -0.224, -56.4, 14.4, -0.6), -- follow-through: down out of the bottom
	K(0.72, 0.178, -0.202, -0.051, -19.8, 12.3, -7.3), -- recovery: rising from below
	K(0.87, 0.181, -0.042, -0.051, 0.6, 15.6, -0.6), -- settle
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- a flat cleave: laid over on its side, swept from the right across to the left
MeleeMoves.AxeCleave = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): DI2 fire axe side swing: laid over to the right, swept across the centre to the left
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.1, 0.215, -0.043, -0.006, 2.3, 18.0, -0.7), -- anticipation
	K(0.27, -0.391, -0.398, 0.069, 46.5, 8.8, -27.6), -- drawn back: laid over to the right
	K(0.36, -0.259, -0.115, 0.241, 3.1, 30.0, -26.5), -- accelerating
	K(0.42, -0.082, 0.192, 0.016, -44.5, 13.9, 13.1), -- contact: head on the crosshair
	K(0.5, -0.343, 0.443, -0.178, -61.1, -19.5, 29.8), -- follow-through to the left
	K(0.64, -0.395, 0.407, -0.192, -60.1, -31.4, 32.3), -- carried left, low
	K(0.8, 0.042, 0.088, 0.006, -22.9, 8.4, 3.2), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- one hand: a short, quick chop off the wrist (hand and forearm kept in view)
MeleeMoves.AxeJab = { -- authored in camera space (tools/anim/melee_clips/Firebreak.json, melee_author.py): short two-handed chop: cocked up, down onto the crosshair
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.12, 0.181, 0.046, 0.007, 2.0, 21.9, 26.1), -- cocked
	K(0.2, -0.242, 0.062, 0.149, -15.7, -5.4, 21.7), -- strike
	K(0.28, -0.397, 0.064, 0.055, -32.6, -17.8, 14.2), -- contact
	K(0.4, 0.049, 0.067, -0.151, -53.1, 15.3, 2.3), -- follow-through
	K(0.65, 0.083, -0.086, -0.068, -3.3, 13.6, -5.5), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- KATANA: a fast diagonal draw from high right to low left (twice in the combo, round a flat cut)
MeleeMoves.KatanaDiag = { -- authored in camera space (tools/anim/melee_clips/Tsukiyo.json, melee_author.py): DI2 katana diagonal: raised high right, cut down across the centre to the low left
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.1, 0.074, -0.112, -0.024, 4.9, 11.8, -8.6), -- anticipation
	K(0.22, -0.078, -0.201, -0.121, 44.7, 22.4, -20.9, 0, 0.000, -0.100, 0.000), -- raised high right
	K(0.3, -0.098, -0.080, -0.040, 29.8, 46.0, -53.2, 0, 0.000, -0.100, 0.000), -- strike
	K(0.364, -0.068, 0.089, -0.107, -11.5, 44.1, -16.8), -- contact: blade across the crosshair
	K(0.46, 0.100, 0.172, -0.277, -49.3, 56.6, -1.0), -- follow-through low left
	K(0.6, 0.130, 0.171, -0.270, -51.8, 54.8, -0.7), -- held low left
	K(0.82, 0.011, -0.109, -0.041, 4.5, 9.4, -7.7), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- a flat horizontal cut across the view, the blade laid on its side (the Firebreak's cleave path)
MeleeMoves.KatanaFlat = { -- authored in camera space (tools/anim/melee_clips/Tsukiyo.json, melee_author.py): DI2 katana flat cut: drawn out right, swept level across, out left
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.12, 0.053, -0.076, 0.017, 3.6, 9.9, -10.0), -- anticipation
	K(0.26, -0.667, -0.029, 0.069, 3.7, -38.2, -31.0, 0, -0.070, -0.070, -0.035), -- drawn out right
	K(0.31, -0.173, -0.258, -0.106, 47.4, 33.4, -69.0, 0, -0.070, -0.070, -0.035), -- accelerating
	K(0.36, -0.161, -0.162, -0.056, 41.9, 44.9, -78.3, 0, -0.035, -0.035, -0.018), -- sweep
	K(0.403, 0.054, 0.002, -0.232, 7.5, 69.3, -47.9), -- contact: level across the crosshair
	K(0.48, 0.079, 0.283, -0.239, -48.0, 47.7, 12.9), -- out to the left
	K(0.66, 0.149, 0.251, -0.238, -50.7, 48.2, 12.5), -- held left
	K(0.86, 0.001, -0.069, -0.016, 2.9, 10.1, -9.1), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
-- one hand: a straight thrust, the left hand off the grip
MeleeMoves.KatanaThrust = { -- authored in camera space (tools/anim/melee_clips/Tsukiyo.json, melee_author.py): one-hand thrust straight down the centre line
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.15, 0.136, -0.131, 0.183, -5.5, 47.7, -33.2), -- drawn back
	K(0.24, 0.146, -0.168, 0.161, -0.5, 52.0, -39.0), -- held
	K(0.311, 0.028, 0.075, -0.237, 10.2, 64.5, -40.5), -- contact: point on the crosshair
	K(0.42, -0.178, 0.260, 0.022, -13.5, 20.2, -5.4), -- hold
	K(0.7, -0.098, 0.045, 0.042, -1.8, 16.9, -13.2), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- TOMAHAWK: a quick overhead chop (the Firebreak's, shorter, the head in view all the way down), and a hook that
-- bites side-on, carries through to the left and pulls back toward you
MeleeMoves.HawkChop = { -- authored in camera space (tools/anim/melee_clips/Hawk.json, melee_author.py): DI2 axe chop: raised beside the head, diagonal down onto the crosshair, low left, back up
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.1, 0.163, -0.170, -0.083, 18.0, 43.6, -54.6), -- anticipation
	K(0.22, -0.169, 0.066, -0.373, 65.0, 0.8, -17.4), -- wind-up: raised beside the head, head up and back
	K(0.3, -0.333, 0.383, 0.156, 3.3, -24.8, 26.1), -- strike
	K(0.355, -0.364, 0.262, 0.096, -8.3, -12.7, 22.1), -- contact: head on the crosshair
	K(0.46, -0.241, 0.166, 0.034, -42.2, 27.3, 6.2), -- follow-through low left
	K(0.7, 0.022, -0.236, -0.131, 10.3, 45.2, -51.8), -- recovery
	K(0.86, 0.157, -0.132, -0.141, 18.8, 44.0, -53.5), -- settle
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
MeleeMoves.HawkHook = { -- authored in camera space (tools/anim/melee_clips/Hawk.json, melee_author.py): DI2 axe side hook: drawn back right, beard bites across the centre, carried left, pulled back
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.12, -0.396, 0.086, 0.041, 2.3, -43.7, -18.5), -- drawn back to the right
	K(0.2, -0.246, 0.259, 0.169, -12.4, -8.7, -23.4), -- accelerating
	K(0.3, -0.046, 0.119, -0.063, -0.2, 48.5, -38.8), -- contact: side-on at the crosshair
	K(0.4, -0.041, 0.249, -0.131, -23.9, 42.1, 16.1), -- carried left
	K(0.55, -0.012, 0.116, 0.142, -16.8, 34.9, -2.5), -- pulled back toward you
	K(0.75, 0.034, 0.001, 0.034, -3.8, 20.4, -19.2), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}

-- TRENCH KNIFE: a straight stab and a punch that turns the knuckle guard into the face, both up through the crosshair
MeleeMoves.KnuckleStab = { -- authored in camera space (tools/anim/melee_clips/Knuckler.json, melee_author.py): DI2 knife jab: a short cock, the arm drives straight out, the tip on the crosshair
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.12, 0.078, -0.052, 0.151, -3.3, 3.8, 2.4), -- cocked back
	K(0.22, 0.096, -0.047, 0.112, -2.1, 15.1, -14.3), -- held
	K(0.27, -0.115, 0.004, -0.184, 12.8, 18.7, -41.2), -- drive
	K(0.31, -0.160, 0.061, -0.309, 19.7, 19.5, -49.6), -- contact: arm out, tip on the crosshair
	K(0.42, -0.147, 0.162, -0.249, 9.6, -14.4, 15.3), -- hold
	K(0.7, -0.002, 0.166, -0.017, -4.4, -9.4, 17.6), -- recovery
	K(1, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
}
MeleeMoves.KnucklePunch = { -- authored in camera space (tools/anim/melee_clips/Knuckler.json, melee_author.py): guard punch: the knuckle guard driven into the crosshair
	K(0, 0.000, 0.000, 0.000, 0.0, 0.0, 0.0), -- rest
	K(0.12, -0.338, -0.095, 0.163, -5.8, -11.0, -30.5), -- cocked low
	K(0.22, -0.328, -0.091, 0.192, -6.7, -10.1, -30.5), -- held
	K(0.28, -0.453, 0.182, -0.165, -6.6, -29.8, -17.7), -- drive
	K(0.333, -0.408, 0.495, -0.459, -6.4, -31.0, -18.3), -- contact: knuckle guard on the crosshair
	K(0.43, -0.401, 0.491, -0.440, -6.3, -30.1, -17.8), -- hold
	K(0.7, -0.037, 0.190, -0.044, -4.3, -12.1, 16.2), -- recovery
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
