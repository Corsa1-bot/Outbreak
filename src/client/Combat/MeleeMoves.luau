-- Melee swing poses (feel pass 2026-11-27, Dead Island-style TIMING only): every move eases into a wind-up, snaps
-- through a fast strike, follows through past the target, recovers and overshoots a touch before it settles.
-- Keys are { u (0..1 of the move's Time), pos (grip space, studs), rot (deg: X pitch +tip up, Y yaw +left, Z roll) }
-- and are joined by a time-scaled Hermite spline (C1-smooth, no linear snaps), rotated about Viewmodel's ELBOW.
-- Config/Weapons <weapon>.Moves names the move per swing; Hit there is when contact lands (here: the key after the
-- fast strike segment). side = -1 mirrors a move (left-to-right instead of right-to-left).
local rad = math.rad

-- tw (deg, optional) twists the weapon about its own haft at the grip, on top of the hold: the arm path stays the
-- same while the edge turns to lead the cut (Viewmodel applies MeleeMoves.twist to the held melee each frame)
-- lx, ly, lz (optional, grip space) shift the two-hander's left block fist off its rest hold for the move (its straight
-- forearm comes from a fixed shoulder, so a weapon laid on its side would run the wrist cuff into the butt)
local function K(u, px, py, pz, rx, ry, rz, tw, lx, ly, lz)
	return { u = u, p = Vector3.new(px, py, pz), r = Vector3.new(rx, ry, rz), t = Vector3.new(tw or 0, 0, 0),
		l = Vector3.new(lx or 0, ly or 0, lz or 0) }
end

local MeleeMoves = {}

-- FIRE AXE: hauled up over the right shoulder (a little dip first), a heavy chop down through the target, the head
-- carries on low, then comes back up and settles. Every strike spends 3+ frames in view (review: a strike that
-- crossed the screen in one frame read as a pop): the peak sits ~0.08 before contact with a key between.
MeleeMoves.AxeOverhead = { -- from the upright rest (2026-11-28): edge twisted +40 into the down-left cut at contact;
	-- the wind-up stays in frame (review: the head left the top right) and contact comes in close so the head reads big
	K(0, 0, 0, 0, 0, 0, 0),
	K(0.12, 0.02, -0.03, 0.02, -4, 0, 2), -- a little dip
	K(0.3, 0.08, 0.07, -0.06, 6, -4, -10), -- hauled up and back over the right shoulder
	K(0.38, 0.1, 0.1, -0.07, 8, -5, -12), -- the top: a beat of weight, head inside the top right
	K(0.43, 0.05, 0.2, -0.05, -10, 0, 2, 20),
	K(0.47, 0, 0.18, -0.02, -26, 8, 18, 40), -- contact: the head on the crosshair, edge leading down-left
	K(0.55, -0.08, -0.2, -0.06, -50, 12, 26, 40), -- carries on down to the low left
	K(0.74, 0, -0.06, -0.04, -14, 3, 7, 10),
	K(0.88, 0, 0.01, 0.01, 3, 0, -1),
	K(1, 0, 0, 0, 0, 0, 0),
}
-- a flat cleave: laid over on its side, swept from the right across to the left
MeleeMoves.AxeCleave = { -- (rest pass 2026-11-28: the left fist shifts 0.22 off its knob hold while the axe lies on its
	-- side, or the wrist cuff ran into the knob from the wind-up to the recovery; offline sweep tools/anim/melee.py)
	K(0, 0, 0, 0, 0, 0, 0),
	K(0.1, 0.03, -0.02, 0.02, -3, -3, 2),
	K(0.27, 0.02, 0.42, -0.02, -5, 30, -72, 40, 0.156, -0.156, 0), -- drawn back to the right, high (the pick stays off the HUD weapon panel)
	K(0.33, 0.03, 0.44, -0.02, -5, 26, -75, 50, 0.156, -0.156, 0),
	K(0.38, 0.03, 0.38, -0.04, -5, 52, -75, 60, 0.156, -0.156, 0),
	K(0.42, 0, 0.3, -0.05, -5, 74, -75, 80, 0.156, -0.156, 0), -- contact: the head crosses the crosshair, edge leading left (probed 2026-11-28)
	K(0.5, -0.45, 0.2, -0.3, -8, 125, -75, 80, 0.156, -0.156, 0), -- out past the left
	K(0.66, -0.25, 0.1, -0.1, -5, 60, -40, 30, 0.156, -0.156, 0),
	K(0.86, 0.015, 0, 0.01, 2, -3, 3),
	K(1, 0, 0, 0, 0, 0, 0),
}
-- one hand: a short, quick chop off the wrist (hand and forearm kept in view)
MeleeMoves.AxeJab = { -- from the upright rest (2026-11-28): a short two-handed chop, edge leading down-left (tw 40),
	-- cocked low enough to stay in frame, contact in close
	K(0, 0, 0, 0, 0, 0, 0),
	K(0.12, 0.06, 0.0, 0.05, 4, -4, -8),
	K(0.17, 0.07, 0.02, 0.05, 6, -4, -9), -- cocked, low enough to clear the top edge
	K(0.23, 0.04, 0.18, -0.02, -14, 4, 4, 20),
	K(0.28, 0, 0.16, -0.04, -30, 16, 16, 40), -- contact: on the crosshair
	K(0.4, -0.04, -0.12, -0.06, -56, 22, 22, 40),
	K(0.68, 0, -0.03, -0.03, -10, 2, 4, 10),
	K(0.85, 0, 0.01, 0.01, 2, 0, 0),
	K(1, 0, 0, 0, 0, 0, 0),
}

-- KATANA: a fast diagonal draw from high right to low left (twice in the combo, round a flat cut)
MeleeMoves.KatanaDiag = {
	K(0, 0, 0, 0, 0, 0, 0),
	K(0.1, 0, 0.04, 0, 4, -4, -4),
	K(0.22, -0.12, 0.32, -0.22, 9, -9, -32), -- raised up-right, held in toward centre (clear of the HUD weapon panel)
	K(0.28, -0.11, 0.35, -0.23, 11, -11, -36),
	K(0.33, -0.05, 0.31, -0.19, -12, 2, -3),
	K(0.37, 0, 0.25, -0.15, -35, 15, 30), -- contact: across the crosshair
	K(0.46, -0.3, 0.12, -0.15, -50, 30, 50), -- out low to the left
	K(0.6, -0.28, 0.08, -0.12, -48, 28, 48),
	K(0.82, 0.01, 0, 0, 3, -2, -2),
	K(1, 0, 0, 0, 0, 0, 0),
}
-- a flat horizontal cut across the view, the blade laid on its side (the Firebreak's cleave path)
MeleeMoves.KatanaFlat = {
	K(0, 0, 0, 0, 0, 0, 0),
	K(0.12, 0.03, -0.02, 0.02, -3, -3, 2),
	K(0.26, 0.18, 0.28, 0.0, -5, 15, -75),
	K(0.31, 0.19, 0.3, 0.0, -5, 12, -78),
	K(0.36, 0.09, 0.32, -0.03, -5, 48, -76),
	K(0.4, 0, 0.32, -0.05, -5, 80, -75), -- contact
	K(0.48, -0.45, 0.05, -0.5, -8, 105, -95), -- out to the left, pushed out and laid flat (the tip had left the top edge)
	K(0.66, -0.25, 0.06, -0.15, -5, 60, -50),
	K(0.86, 0.015, 0, 0.01, 2, -3, 3),
	K(1, 0, 0, 0, 0, 0, 0),
}
-- one hand: a straight thrust, the left hand off the grip
MeleeMoves.KatanaThrust = {
	K(0, 0, 0, 0, 0, 0, 0),
	K(0.15, 0.06, 0.06, 0.12, 6, 0, 0),
	K(0.24, 0.07, 0.06, 0.14, 7, 0, 0),
	K(0.31, -0.06, 0.18, -0.55, -30, 8, 4), -- contact
	K(0.42, -0.07, 0.17, -0.57, -32, 9, 4),
	K(0.7, 0, 0.02, -0.08, -5, 1, 0),
	K(0.85, 0, 0, 0.01, 1, 0, 0),
	K(1, 0, 0, 0, 0, 0, 0),
}

-- TOMAHAWK: a quick overhead chop (the Firebreak's, shorter, the head in view all the way down), and a hook that
-- bites side-on, carries through to the left and pulls back toward you
MeleeMoves.HawkChop = { -- edge leads down-left (tw 40), contact on the crosshair (2026-11-28 probe: it landed low right)
	K(0, 0, 0, 0, 0, 0, 0),
	K(0.1, 0.02, -0.02, 0.02, -4, 0, 2),
	K(0.22, 0.15, 0.13, -0.06, 4, -4, -12),
	K(0.27, 0.16, 0.15, -0.07, 6, -5, -14), -- cocked, head just inside the top right
	K(0.31, 0.06, 0.3, -0.1, -14, 6, 2, 20),
	K(0.355, 0, 0.38, -0.12, -32, 22, 18, 40), -- contact
	K(0.46, -0.06, -0.3, -0.14, -55, 14, 22, 40),
	K(0.7, 0, -0.08, -0.04, -14, 3, 6),
	K(0.86, 0, 0.02, 0.01, 3, 0, -1),
	K(1, 0, 0, 0, 0, 0, 0),
}
MeleeMoves.HawkHook = {
	K(0, 0, 0, 0, 0, 0, 0),
	K(0.12, 0.2, 0.16, 0.02, -12, -5, -12), -- drawn back to the right
	K(0.19, 0.22, 0.18, 0.03, -13, -8, -13),
	K(0.25, 0.11, 0.15, -0.16, -18, 24, -11),
	K(0.3, 0, 0.12, -0.3, -22, 55, -10), -- contact: the beard bites, blade side-on at the crosshair
	K(0.4, -0.2, 0.08, -0.28, -24, 80, -10), -- carries through to the left
	K(0.55, -0.08, 0.06, 0.1, -10, 45, -8), -- the pull back toward you
	K(0.7, -0.02, 0.03, 0.04, -3, 15, -3),
	K(0.88, 0, 0, 0, 1, -1, 0),
	K(1, 0, 0, 0, 0, 0, 0),
}

-- TRENCH KNIFE: a straight stab and a punch that turns the knuckle guard into the face, both up through the crosshair
MeleeMoves.KnuckleStab = {
	K(0, 0, 0, 0, 0, 0, 0),
	K(0.12, 0.02, -0.02, 0.1, 8, 0, -4),
	K(0.22, 0.03, -0.02, 0.14, 10, 0, -5),
	K(0.27, -0.03, 0.08, -0.16, 3, 3, -2),
	K(0.31, -0.1, 0.18, -0.42, -2, 8, 0), -- contact
	K(0.42, -0.11, 0.18, -0.44, -3, 8, 0),
	K(0.7, -0.01, 0.03, -0.06, -1, 1, 0),
	K(0.86, 0, 0, 0.01, 1, 0, 0),
	K(1, 0, 0, 0, 0, 0, 0),
}
MeleeMoves.KnucklePunch = {
	K(0, 0, 0, 0, 0, 0, 0),
	K(0.12, 0.06, -0.05, 0.12, 25, 10, -35),
	K(0.22, 0.07, -0.06, 0.15, 28, 10, -40),
	K(0.28, -0.14, 0.16, -0.15, 32, 7, -48),
	K(0.33, -0.32, 0.32, -0.42, 38, 5, -55), -- contact: on the crosshair, the knuckle guard turned to face it
	K(0.43, -0.33, 0.32, -0.44, 40, 5, -57),
	K(0.7, -0.06, 0.06, -0.06, 8, 1, -12),
	K(0.87, 0, 0, 0.01, -1, 0, 2),
	K(1, 0, 0, 0, 0, 0, 0),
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

-- Studio tuning: LocalPlayer attr DevKeys = "Name|u,px,py,pz,rx,ry,rz[,tw[,lx,ly,lz]];..." replaces that move live (with DevPoseU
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
