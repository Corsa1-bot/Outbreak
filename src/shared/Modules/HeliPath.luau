-- The evac helicopter's flight as ONE shared function of time (Config/EvacHeli): the server pivots the anchored model to
-- it at stage keys, every client draws it per frame from the same curve off ReplicatedStorage.EvacHeli T0 (lessons
-- zombies: only anchored roots are drawn from a shared curve) = smooth in co-op, late joiners land on the right frame.
--   HeliPath.pose(hover, t, goneT?) -> Root CFrame, t = s since the call. hover = the Root CFrame at the hover.
--   Fly-in: a cubic Bezier from Config.From (hover-local) with a cruise -> cosine deceleration speed profile; heading
--   follows the velocity, nose down at speed, a nose-up FLARE while it brakes, banks into the turn (from the curve's own
--   numeric velocity / acceleration, so it is smooth everywhere). Hover: a slow bob + yaw drift faded in over 4 s.
--   Gone: from goneT it pitches nose down, climbs and accelerates away forward.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.EvacHeli)

local HeliPath = {}

local FLY = Config.FlyTime
local P0, P1, P2, P3 = Config.From, Config.Ctrl1, Config.Ctrl2, Vector3.zero

-- speed profile: cruise, then a cosine brake to a stop with zero slope (a gentle settle); integrated once
local N = 400
local sTab = table.create(N + 1, 0)
do
	local function f(u: number): number
		if u < Config.Cruise then
			return 1
		end
		return 0.5 * (1 + math.cos(math.pi * (u - Config.Cruise) / (1 - Config.Cruise)))
	end
	local acc = 0
	for i = 1, N do
		acc += (f((i - 1) / N) + f(i / N)) * 0.5 / N
		sTab[i + 1] = acc
	end
	for i = 1, N + 1 do
		sTab[i] /= acc
	end
end

local function sOf(u: number): number
	u = math.clamp(u, 0, 1) * N
	local i = math.floor(u)
	if i >= N then
		return 1
	end
	local a = u - i
	return sTab[i + 1] + (sTab[i + 2] - sTab[i + 1]) * a
end

local function bez(s: number): Vector3
	local m = 1 - s
	return P0 * (m * m * m) + P1 * (3 * m * m * s) + P2 * (3 * m * s * s) + P3 * (s * s * s)
end

-- arc length table: the speed profile is in studs, so the cruise really is constant speed (a raw Bezier parameter
-- speeds up and slows down by itself = a flare in the middle of the cruise)
local arc = table.create(N + 1, 0)
do
	local prev = bez(0)
	for i = 1, N do
		local p = bez(i / N)
		arc[i + 1] = arc[i] + (p - prev).Magnitude
		prev = p
	end
end
local LENGTH = arc[N + 1]

local function sAtLength(d: number): number
	d = math.clamp(d, 0, LENGTH)
	local lo, hi = 1, N + 1
	while hi - lo > 1 do
		local mid = (lo + hi) // 2
		if arc[mid] <= d then
			lo = mid
		else
			hi = mid
		end
	end
	local span = arc[hi] - arc[lo]
	return ((lo - 1) + (if span > 0 then (d - arc[lo]) / span else 0)) / N
end

-- hover-local position during the fly-in
local function flyPos(t: number): Vector3
	return bez(sAtLength(sOf(t / FLY) * LENGTH))
end

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function hoverLocal(t: number): CFrame
	local tau = t - FLY
	local amp = smooth(tau / 4)
	local p = Vector3.new(math.sin(tau * 0.83) * 0.55, math.sin(tau * 1.21 + 1) * 0.4, math.sin(tau * 0.57) * 0.6) * amp
	local yaw = math.rad(math.sin(tau * 0.19) * 3.2 + math.sin(tau * 0.47) * 0.8) * amp
	local pitch = math.rad(math.sin(tau * 0.51) * 1.1) * amp
	local roll = math.rad(math.sin(tau * 0.73 + 2) * 1.3) * amp
	return CFrame.new(p) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, roll)
end

local function flyLocal(t: number): CFrame
	local h = 0.05
	local p = flyPos(t)
	local v = (flyPos(t + h) - flyPos(t - h)) / (2 * h)
	local a = (flyPos(t + h) - 2 * p + flyPos(t - h)) / (h * h)
	local vh = Vector3.new(v.X, 0, v.Z)
	local speed = vh.Magnitude
	-- heading along the velocity while moving, blending to the hover heading (0) as it stops
	local w = math.clamp(speed / 14, 0, 1)
	local yaw = if speed > 1e-3 then math.atan2(-vh.X, -vh.Z) * w else 0
	local fwd = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
	local right = Vector3.new(math.cos(yaw), 0, -math.sin(yaw))
	local af = a:Dot(fwd)
	local al = a:Dot(right)
	-- nose down at speed (-), nose up while braking (the flare), banked into the turn
	local pitch = math.clamp(-speed * 0.17 - af * 2.2, -11, 15)
	local roll = math.clamp(-al * 2.6, -16, 16)
	return CFrame.new(p) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.rad(pitch), 0, math.rad(roll))
end

local function localPose(t: number): CFrame
	if t < FLY then
		return flyLocal(math.max(t, 0))
	end
	return hoverLocal(t)
end

function HeliPath.pose(hover: CFrame, t: number, goneT: number?): CFrame
	if goneT and t > goneT then
		local base = localPose(goneT)
		local tau = t - goneT
		-- climb + accelerate along the nose, the nose dipping into it (zero speed at tau 0: no jump)
		local up = 1.5 * tau * tau
		local fwd = 1.7 * tau * tau * smooth(tau / 3)
		local dip = math.rad(-math.min(tau * 4.5, 13))
		local turn = math.rad(math.min(tau * 2.2, 18))
		local cf = base * CFrame.new(0, 0, -fwd) * CFrame.Angles(0, turn, 0) * CFrame.Angles(dip, 0, math.rad(-turn * 0.4))
		return hover * (cf + Vector3.new(0, up, 0))
	end
	return hover * localPose(t)
end

return HeliPath
