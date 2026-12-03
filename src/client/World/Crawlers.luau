-- Crawlers (a zombie that lost a leg). The server lays the body face down (replicated Motor6D C0s); this plays
-- the arm-over-arm pull, the leg drag, the breathing when still and the floor lunge on top, as Motor6D
-- Transforms, for crawlers near the camera.
local RunService = game:GetService("RunService")

local Fx = require(script.Parent.Parent.FX.Fx)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Quality = require(script.Parent.Parent.FX.Quality)

local RANGE = 110
local NEAR_ALWAYS = 20 -- studs: crawlers this close are posed even off screen (their arms can reach into view)
local SWIPE = 0.6 -- lunge length; the server's hit lands 0.3 s in
local rad, sin, cos, max = math.rad, math.sin, math.cos, math.max

local Crawlers = {}
local live = {}

local dust = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(96, 90, 80), Color3.fromRGB(70, 66, 60)),
	LightInfluence = 1,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 3.2) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(0.8, 1.5),
	Speed = NumberRange.new(4, 8),
	SpreadAngle = Vector2.new(85, 85),
	Drag = 5,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-40, 40),
	Acceleration = Vector3.new(0, 1.5, 0),
})
local grit = Fx.emitter({
	Texture = "rbxasset://textures/particles/sparkles_main.dds",
	Color = ColorSequence.new(Color3.fromRGB(60, 54, 46)),
	LightInfluence = 1,
	Size = NumberSequence.new(0.12, 0.05),
	Lifetime = NumberRange.new(0.4, 0.7),
	Speed = NumberRange.new(6, 11),
	SpreadAngle = Vector2.new(70, 70),
	Acceleration = Vector3.new(0, -50, 0),
})

local function lerp(a, b, t)
	return a + (b - a) * t
end

local function set(s, name, cf)
	local m = s.joints[name]
	if m and m.Parent then
		m.Transform = cf
	end
end

local function start(z: Model)
	if live[z] then
		return
	end
	local root = z:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local joints = {}
	for _, m in z:GetDescendants() do
		if m:IsA("Motor6D") then
			joints[m.Name] = m
		end
	end
	local s = { joints = joints, root = root, phase = math.random() * 6.28, move = 0, last = root.Position, swipeAt = -9, swipeSide = 1 }
	live[z] = s
	s.conn = z:GetAttributeChangedSignal("Swipe"):Connect(function()
		s.swipeAt = os.clock()
		s.swipeSide = math.random() < 0.5 and 1 or -1
	end)
	-- the body hits the floor (the server's drop tween takes ~0.3 s)
	task.delay(0.3, function()
		if root.Parent and (root.Position - workspace.CurrentCamera.CFrame.Position).Magnitude < RANGE then
			local floor = root.Position - Vector3.new(0, root.Size.Y / 2, 0)
			Fx.burst(dust, floor, Vector3.yAxis, 10)
			Fx.burst(grit, floor, Vector3.yAxis, 14)
			Sfx.play("BodyThud", floor)
		end
	end)
end

local function stop(z)
	local s = live[z]
	live[z] = nil
	if s then
		s.conn:Disconnect()
	end
end

-- One arm: reach far ahead (over the head, since the body is face down), slap down, pull back under the chest.
local function arm(s, side: number, p: number, move: number, t: number, swipe: number)
	local reach, lift = sin(p), max(0, cos(p))
	local x = lerp(rad(142 + 5 * sin(t * 1.3 + side)), rad(134 + 40 * reach), move)
	local z = lerp(rad(-14), rad(-12 - 22 * lift), move) * -side
	local elbow = lerp(rad(18), rad(8 + 60 * max(0, -reach) + 28 * lift), move)
	if swipe > 0 then
		-- up high, then hammer down in front of the face
		local up = swipe < 0.5 and swipe / 0.5 or 1 - (swipe - 0.5) / 0.5
		local strike = swipe >= 0.5 and math.min(1, (swipe - 0.5) / 0.12) or 0
		x = lerp(x, lerp(rad(182), rad(96), strike), up)
		elbow = lerp(elbow, lerp(rad(55), 0, strike), up)
	end
	local name = side > 0 and "Right" or "Left"
	set(s, name .. "Shoulder", CFrame.Angles(x, 0, z))
	set(s, name .. "Elbow", CFrame.Angles(elbow, 0, 0))
	set(s, name .. "Wrist", CFrame.Angles(lerp(rad(-10), rad(-30) * lift, move), 0, 0))
end

local function step(dt: number)
	local camera = workspace.CurrentCamera
	local cam = camera.CFrame.Position
	local view = camera.ViewportSize
	local t = os.clock()
	for z, s in live do
		local root = s.root
		if not z.Parent or not root.Parent or not z:GetAttribute("Crawler") then
			stop(z)
			continue
		end
		local d = (root.Position - cam).Magnitude
		if d > RANGE * Quality.distanceScale() then -- (x0.6 in Performance mode)
			continue
		end
		-- (zombie LOD 2026-12-03) off screen and not right beside you: not posed this frame (nobody sees it; the cycle
		-- carries on from its phase when it comes back into view). A margin of a third of the screen covers the limbs.
		if d > NEAR_ALWAYS then
			local p = camera:WorldToViewportPoint(root.Position)
			if p.Z < 0 or p.X < -view.X / 3 or p.X > view.X * 4 / 3 or p.Y < -view.Y / 3 or p.Y > view.Y * 4 / 3 then
				s.last = root.Position
				continue
			end
		end
		local d = (root.Position - s.last) * Vector3.new(1, 0, 1)
		s.last = root.Position
		local speed = dt > 0 and d.Magnitude / dt or 0
		s.move = lerp(s.move, math.clamp(speed / 1.6, 0, 1), math.min(1, dt * 6))
		s.phase += dt * (0.4 + 1.9 * speed)
		local p, move = s.phase, s.move

		local since = t - s.swipeAt
		local swipe = since < SWIPE and since / SWIPE or 0
		local lunge = swipe > 0 and sin(swipe * math.pi) or 0

		arm(s, 1, p, move, t, s.swipeSide > 0 and swipe or 0)
		arm(s, -1, p + math.pi, move, t, s.swipeSide < 0 and swipe or 0)
		-- shoulders roll toward the reaching arm; the body surges on each pull (C0 frame: +Y = ahead)
		set(s, "Waist", CFrame.Angles(rad(2 * sin(t * 1.7)) - rad(14) * lunge, rad(11) * sin(p) * move, rad(5) * cos(p) * move))
		set(s, "Root", CFrame.new(0, 0.14 * max(0, sin(2 * p)) * move + 0.45 * lunge, 0))
		set(s, "Neck", CFrame.Angles(rad(7 * sin(2 * p)) * move + rad(10) * lunge, rad(8) * sin(t * 0.9), 0))
		-- whatever leg is left drags, knee scraping
		for side, name in { [1] = "Right", [-1] = "Left" } do
			set(s, name .. "Hip", CFrame.Angles(rad(-4 + 7 * sin(p + side)) * move, 0, rad(6) * side))
			set(s, name .. "Knee", CFrame.Angles(rad(-12 - 14 * max(0, sin(p + side))), 0, 0))
		end
	end
end

function Crawlers.start()
	local function watch(z)
		if not z:IsA("Model") then
			return
		end
		if z:GetAttribute("Crawler") then
			start(z)
		end
		z:GetAttributeChangedSignal("Crawler"):Connect(function()
			if z:GetAttribute("Crawler") then
				start(z)
			end
		end)
	end
	local folder = workspace:WaitForChild("Zombies")
	folder.ChildAdded:Connect(watch)
	folder.ChildRemoved:Connect(stop)
	for _, z in folder:GetChildren() do
		watch(z)
	end
	RunService.PreSimulation:Connect(step)
end

return Crawlers
