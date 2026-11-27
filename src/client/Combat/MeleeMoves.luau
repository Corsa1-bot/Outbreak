-- Melee swing poses (feel pass 2026-11-27, Dead Island-style TIMING only): every move eases into a wind-up, snaps
-- through a fast strike, follows through past the target, recovers and overshoots a touch before it settles.
-- Keys are { u (0..1 of the move's Time), pos (grip space, studs), rot (deg: X pitch +tip up, Y yaw +left, Z roll) }
-- and are joined by a time-scaled Hermite spline (C1-smooth, no linear snaps), rotated about Viewmodel's ELBOW.
-- Config/Weapons <weapon>.Moves names the move per swing; Hit there is when contact lands (here: the key after the
-- fast strike segment). side = -1 mirrors a move (left-to-right instead of right-to-left).
local rad = math.rad

local function K(u, px, py, pz, rx, ry, rz)
	return { u = u, p = Vector3.new(px, py, pz), r = Vector3.new(rx, ry, rz) }
end

local MeleeMoves = {}

-- FIRE AXE: hauled up overhead (a little dip first), a heavy chop down through the target, the head carries on low,
-- then comes back up and settles.
MeleeMoves.AxeOverhead = {
	K(0, 0, 0, 0, 0, 0, 0),
	K(0.12, 0, -0.035, 0.03, -7, 0, 2),
	K(0.3, 0.02, 0.24, 0.17, 52, -6, -6),
	K(0.4, 0.02, 0.29, 0.2, 60, -7, -7), -- the top: a beat of weight
	K(0.44, 0.01, 0.12, -0.04, 18, -2, -2),
	K(0.47, 0, -0.18, -0.3, -55, 4, 5), -- contact
	K(0.57, 0, -0.32, -0.3, -76, 6, 8),
	K(0.74, 0, -0.13, -0.11, -26, 3, 3),
	K(0.88, 0, 0.025, 0.015, 5, 0, -1),
	K(1, 0, 0, 0, 0, 0, 0),
}
-- a flat cleave from the right across the body
MeleeMoves.AxeCleave = {
	K(0, 0, 0, 0, 0, 0, 0),
	K(0.1, 0.02, -0.02, 0.02, -3, -4, 2),
	K(0.3, 0.25, 0.02, 0.12, -10, -55, -50),
	K(0.37, 0.27, 0.03, 0.14, -10, -61, -56),
	K(0.42, 0, -0.04, -0.2, -20, 10, -60), -- contact
	K(0.5, -0.28, -0.08, -0.12, -20, 65, -55),
	K(0.66, -0.2, -0.08, -0.05, -14, 44, -35),
	K(0.86, 0.015, 0, 0.01, 2, -3, 3),
	K(1, 0, 0, 0, 0, 0, 0),
}
-- one hand: a short, quick chop off the wrist
MeleeMoves.AxeJab = {
	K(0, 0, 0, 0, 0, 0, 0),
	K(0.14, 0.05, 0.06, 0.1, 18, -8, -6),
	K(0.22, 0.05, 0.07, 0.11, 20, -8, -6),
	K(0.28, -0.02, -0.08, -0.3, -35, 6, 6), -- contact
	K(0.4, -0.03, -0.1, -0.28, -40, 7, 7),
	K(0.68, 0, -0.02, -0.05, -6, 1, 1),
	K(0.85, 0, 0.01, 0.01, 2, 0, 0),
	K(1, 0, 0, 0, 0, 0, 0),
}

-- KATANA: a fast diagonal draw from high right to low left (mirrored for the return cut)
MeleeMoves.KatanaDiag = {
	K(0, 0, 0, 0, 0, 0, 0),
	K(0.1, 0.03, 0.02, 0.03, 4, -5, -4),
	K(0.28, 0.18, 0.2, 0.1, 35, -30, -40),
	K(0.33, 0.2, 0.22, 0.11, 38, -33, -43),
	K(0.37, -0.05, -0.05, -0.25, -25, 25, 35), -- contact
	K(0.46, -0.25, -0.2, -0.22, -48, 52, 58),
	K(0.6, -0.26, -0.22, -0.18, -50, 55, 60),
	K(0.82, 0.01, 0, 0, 3, -2, -2),
	K(1, 0, 0, 0, 0, 0, 0),
}
-- a flat horizontal cut across the view, the blade laid on its side
MeleeMoves.KatanaFlat = {
	K(0, 0, 0, 0, 0, 0, 0),
	K(0.12, 0.02, 0, 0.02, 0, -5, 0),
	K(0.3, 0.28, 0, 0.1, -15, -65, -85),
	K(0.36, 0.3, 0.01, 0.11, -15, -70, -88),
	K(0.4, 0, -0.05, -0.22, -20, 0, -88), -- contact
	K(0.48, -0.3, -0.06, -0.12, -15, 70, -85),
	K(0.66, -0.28, -0.05, -0.08, -12, 65, -80),
	K(0.86, 0.01, 0, 0, 2, -2, 3),
	K(1, 0, 0, 0, 0, 0, 0),
}
-- one hand: a straight thrust, the left hand off the grip
MeleeMoves.KatanaThrust = {
	K(0, 0, 0, 0, 0, 0, 0),
	K(0.15, 0.06, 0.04, 0.12, 10, 0, 0),
	K(0.24, 0.07, 0.04, 0.14, 11, 0, 0),
	K(0.31, -0.04, -0.02, -0.38, -20, 8, 4), -- contact
	K(0.42, -0.05, -0.03, -0.4, -22, 9, 4),
	K(0.7, 0, 0, -0.06, -4, 1, 0),
	K(0.85, 0, 0, 0.01, 1, 0, 0),
	K(1, 0, 0, 0, 0, 0, 0),
}

-- TOMAHAWK: a quick overhead chop, and a hook that bites then pulls back toward you
MeleeMoves.HawkChop = {
	K(0, 0, 0, 0, 0, 0, 0),
	K(0.1, 0, -0.02, 0.02, -4, 0, 0),
	K(0.27, 0.04, 0.2, 0.12, 50, -8, -8),
	K(0.32, 0.04, 0.22, 0.13, 55, -8, -9),
	K(0.36, 0, -0.08, -0.25, -45, 4, 4), -- contact
	K(0.46, 0, -0.16, -0.24, -60, 5, 6),
	K(0.7, 0, -0.04, -0.06, -12, 1, 1),
	K(0.86, 0, 0.01, 0.01, 3, 0, 0),
	K(1, 0, 0, 0, 0, 0, 0),
}
MeleeMoves.HawkHook = {
	K(0, 0, 0, 0, 0, 0, 0),
	K(0.16, 0.18, 0.05, 0.05, 10, -40, -30),
	K(0.24, 0.19, 0.05, 0.06, 11, -42, -31),
	K(0.3, -0.05, 0, -0.3, -20, 25, 10), -- contact: the beard bites
	K(0.4, -0.1, -0.02, -0.32, -25, 30, 12),
	K(0.55, -0.05, -0.05, 0.12, -5, 20, 10), -- the pull
	K(0.7, -0.02, -0.03, 0.05, 0, 8, 4),
	K(0.88, 0, 0, 0, 1, -1, 0),
	K(1, 0, 0, 0, 0, 0, 0),
}

-- TRENCH KNIFE: a straight stab, and a punch that turns the knuckle guard into the face
MeleeMoves.KnuckleStab = {
	K(0, 0, 0, 0, 0, 0, 0),
	K(0.12, 0.02, -0.02, 0.1, 8, 0, -4),
	K(0.24, 0.03, -0.03, 0.14, 10, 0, -5),
	K(0.31, -0.04, 0.02, -0.4, -8, 6, 0), -- contact
	K(0.42, -0.05, 0.02, -0.42, -9, 6, 0),
	K(0.7, 0, 0, -0.06, -2, 1, 0),
	K(0.86, 0, 0, 0.01, 1, 0, 0),
	K(1, 0, 0, 0, 0, 0, 0),
}
MeleeMoves.KnucklePunch = {
	K(0, 0, 0, 0, 0, 0, 0),
	K(0.14, 0.06, -0.05, 0.12, 25, 10, -35),
	K(0.26, 0.07, -0.06, 0.15, 28, 10, -40),
	K(0.33, -0.1, 0.06, -0.42, 40, 5, -80), -- contact
	K(0.43, -0.11, 0.06, -0.44, 42, 5, -82),
	K(0.7, -0.02, 0.01, -0.06, 8, 1, -15),
	K(0.87, 0, 0, 0.01, -1, 0, 2),
	K(1, 0, 0, 0, 0, 0, 0),
}

-- Hermite through the keys with finite-difference tangents scaled by time (still at both ends)
local function tangent(keys, i, field)
	local a, b = keys[i - 1], keys[i + 1]
	if not a or not b then
		return Vector3.zero
	end
	return (b[field] - a[field]) / (b.u - a.u)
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
			return p, r
		end
	end
	local last = keys[#keys]
	return last.p, last.r
end

-- Viewmodel action pose: arg = { keys, side }
function MeleeMoves.pose(u: number, arg)
	local p, r = MeleeMoves.sample(arg.keys, u)
	local side = arg.side or 1
	local grip = CFrame.new(p.X * side, p.Y, p.Z) * CFrame.Angles(rad(r.X), rad(r.Y * side), rad(r.Z * side))
	return grip, CFrame.identity, 0, false, false
end

return MeleeMoves
