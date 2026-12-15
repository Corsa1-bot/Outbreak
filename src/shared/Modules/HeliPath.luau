-- The evac helicopter's flight as ONE shared function of time (Config/EvacHeli): the server pivots the anchored model to
-- it at stage keys, every client draws it per frame from the same curve off ReplicatedStorage.EvacHeli T0 (lessons
-- zombies: only anchored roots are drawn from a shared curve) = smooth in co-op, late joiners land on the right frame.
--   HeliPath.pose(hover, t, goneT?) -> Root CFrame, t = s since the call. hover = the Root CFrame at the hover.
--   Fly-in = the arrival cinematic's flight (Config.Keys, client World/EvacArrival films it): a Hermite through the keys
--   (finite-difference tangents, C1), heading along the velocity, nose down at speed, nose up braking, banked into the
--   turn (attitude averaged over +-0.3 s: the joins are only C1), blended level over the last 0.6 s into the hover.
--   Hover: a slow bob + yaw drift faded in over 4 s.
--   Gone: from goneT it pitches nose down, climbs and accelerates away forward.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.EvacHeli)

local HeliPath = {}

local FLY = Config.FlyTime

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local KEYS = Config.Keys
local rad = math.rad

-- hover-local position during the fly-in
local function flyPos(t: number): Vector3
	t = math.clamp(t, KEYS[2][1], KEYS[#KEYS - 1][1])
	for i = 2, #KEYS - 2 do
		local t1, t2 = KEYS[i][1], KEYS[i + 1][1]
		if t <= t2 then
			local p0, p1, p2, p3 = KEYS[i - 1][2], KEYS[i][2], KEYS[i + 1][2], KEYS[i + 2][2]
			local dt = t2 - t1
			local m1 = (p2 - p0) / (t2 - KEYS[i - 1][1]) * dt
			local m2 = (p3 - p1) / (KEYS[i + 2][1] - t1) * dt
			local u = (t - t1) / dt
			local u2, u3 = u * u, u * u * u
			return p1 * (2 * u3 - 3 * u2 + 1) + m1 * (u3 - 2 * u2 + u) + p2 * (-2 * u3 + 3 * u2) + m2 * (u3 - u2)
		end
	end
	return KEYS[#KEYS - 1][2]
end

local function vel(x: number): Vector3
	return (flyPos(x + 0.04) - flyPos(x - 0.04)) / 0.08
end

local function attitude(t: number): (number, number, number)
	local v = vel(t)
	local a = (vel(t + 0.22) - vel(t - 0.22)) / 0.44
	local vh = Vector3.new(v.X, 0, v.Z)
	local speed = vh.Magnitude
	local w = math.clamp((speed - 3) / 14, 0, 1)
	local yaw = if speed > 1e-3 then math.atan2(-vh.X, -vh.Z) * w else 0
	local fwd = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
	local right = Vector3.new(math.cos(yaw), 0, -math.sin(yaw))
	local pitch = math.clamp(-speed * 0.15 - a:Dot(fwd) * 0.6, -14, 16)
	local roll = math.clamp(-a:Dot(right) * 1.15, -30, 30)
	return yaw, pitch, roll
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
	local yaw = attitude(t)
	local pitch, roll = 0, 0
	for _, o in { -0.3, -0.15, 0, 0.15, 0.3 } do
		local _, pt, rl = attitude(t + o)
		pitch += pt / 5
		roll += rl / 5
	end
	local cf = CFrame.new(flyPos(t)) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(rad(pitch), 0, rad(roll))
	local level = smooth((t - (FLY - 0.6)) / 0.6) -- (settles level into the hover pose: no attitude snap at FLY)
	return if level > 0 then cf:Lerp(CFrame.new(cf.Position), level) else cf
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
