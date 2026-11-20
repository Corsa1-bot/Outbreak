-- Procedural viewmodel actions. Each takes progress u (0..1) and returns
-- grip offset, left-hand offset (both in grip space), mag drop (studs), mag hidden, slide locked.
local Poses = {}

local rad = math.rad
local ID = CFrame.identity

local function smooth(a, b, u)
	local t = math.clamp((u - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

-- 0 before a, ramps to 1 by b, holds, back to 0 between c and d
local function window(u, a, b, c, d)
	return smooth(a, b, u) * (1 - smooth(c, d, u))
end

local function track(keys, u)
	for i = 2, #keys do
		local a, b = keys[i - 1], keys[i]
		if u <= b[1] then
			local t = (u - a[1]) / (b[1] - a[1])
			return a[2]:Lerp(b[2], t * t * (3 - 2 * t))
		end
	end
	return keys[#keys][2]
end

local TILT = CFrame.new(-0.08, 0.1, 0.05) * CFrame.Angles(rad(14), rad(10), rad(30))
local HAND_DOWN = CFrame.new(-0.15, -0.95, 0.4) * CFrame.Angles(rad(-35), 0, rad(-10))
local HAND_MAG = CFrame.new(0.08, -0.42, 0.08)
local SLAM = CFrame.new(0, 0.03, 0.02) * CFrame.Angles(rad(-5), 0, 0)

function Poses.reload(u, empty)
	local grip = ID:Lerp(TILT, window(u, 0, 0.14, 0.84, 0.98))
	grip *= ID:Lerp(SLAM, window(u, 0.66, 0.69, 0.69, 0.78))

	local down = window(u, 0.16, 0.34, 0.5, 0.64)
	local toMag = window(u, 0.5, 0.64, 0.72, 0.84)
	local left = ID:Lerp(HAND_DOWN, down) * ID:Lerp(HAND_MAG, toMag)

	local magY, magHidden
	if u < 0.32 then
		local t = math.clamp((u - 0.08) / 0.18, 0, 1)
		magY, magHidden = -1.6 * t * t, u > 0.26
	elseif u < 0.5 then
		magY, magHidden = -0.5, true
	else
		magY, magHidden = -0.5 * (1 - smooth(0.5, 0.68, u)), false
	end

	local locked = false
	if empty then
		locked = u < 0.86
		left *= ID:Lerp(CFrame.new(0.05, 0.42, 0.25), window(u, 0.8, 0.85, 0.86, 0.94))
		grip *= ID:Lerp(SLAM, window(u, 0.86, 0.88, 0.88, 0.95))
	end
	return grip, left, magY, magHidden, locked
end

local SLASH = {
	{ 0, ID },
	{ 0.18, CFrame.new(0.2, 0.15, 0.2) * CFrame.Angles(rad(28), rad(-18), rad(-40)) },
	{ 0.36, CFrame.new(-0.6, -0.22, -0.5) * CFrame.Angles(rad(-22), rad(60), rad(55)) },
	{ 0.55, CFrame.new(-0.68, -0.3, -0.38) * CFrame.Angles(rad(-28), rad(66), rad(60)) },
	{ 1, ID },
}

function Poses.slash(u)
	return track(SLASH, u), ID, 0, false, false
end

local LOWERED = CFrame.new(0.05, -0.55, 0.25) * CFrame.Angles(rad(-40), 0, rad(12))

function Poses.equip(u)
	return LOWERED:Lerp(ID, 1 - (1 - u) ^ 3), ID, 0, false, false
end

return Poses
