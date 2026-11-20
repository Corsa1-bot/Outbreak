-- Damped spring for numbers or Vector3s. speed = stiffness (rad/s), damping 1 = no overshoot.
local Spring = {}
Spring.__index = Spring

local STEP = 1 / 120

function Spring.new(init, speed, damping)
	return setmetatable({
		p = init,
		v = init * 0,
		target = init,
		speed = speed or 12,
		damping = damping or 0.7,
	}, Spring)
end

function Spring:impulse(v)
	self.v += v
end

function Spring:update(dt)
	local k = self.speed * self.speed
	local c = 2 * self.damping * self.speed
	local steps = math.ceil(math.min(dt, 0.1) / STEP)
	for _ = 1, steps do
		local a = (self.target - self.p) * k - self.v * c
		self.v += a * STEP
		self.p += self.v * STEP
	end
	return self.p
end

return Spring
