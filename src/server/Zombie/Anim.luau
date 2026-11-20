-- Zombie animation: Roblox zombie idle/walk/run clips, plus attack, climb and crawl posed on the joints.
local TweenService = game:GetService("TweenService")

local CLIPS = {
	Idle = "rbxassetid://616158929",
	Walk = "rbxassetid://616168032",
	Run = "rbxassetid://616163682",
}
local rad = math.rad

local Anim = {}
Anim.__index = Anim

function Anim.new(zombie: Model, running: boolean)
	local hum = zombie:FindFirstChildOfClass("Humanoid")
	local animator = hum:FindFirstChildOfClass("Animator")
	local self = setmetatable({ hum = hum, tracks = {}, motors = {}, base = {}, moving = false, crawling = false }, Anim)
	for name, id in CLIPS do
		local a = Instance.new("Animation")
		a.AnimationId = id
		self.tracks[name] = animator:LoadAnimation(a)
	end
	self.move = running and self.tracks.Run or self.tracks.Walk
	self.moveSpeed = running and 14 or 6
	for _, m in zombie:GetDescendants() do
		if m:IsA("Motor6D") then
			self.motors[m.Name] = m
			self.base[m.Name] = m.C0
		end
	end
	self.tracks.Idle:Play()
	hum.Running:Connect(function(speed)
		self:_loco(speed)
	end)
	return self
end

function Anim:_loco(speed: number)
	local moving = speed > 0.5
	if moving ~= self.moving then
		self.moving = moving
		if moving then
			self.tracks.Idle:Stop(0.25)
			self.move:Play(0.25)
		else
			self.move:Stop(0.25)
			self.tracks.Idle:Play(0.25)
		end
	end
	if moving then
		self.move:AdjustSpeed(math.clamp(speed / self.moveSpeed, 0.4, 1.6))
	end
end

-- Tween a joint to base * offset.
function Anim:pose(joint: string, offset: CFrame, time: number, style: Enum.EasingStyle?)
	local m = self.motors[joint]
	if m and m.Parent then
		local info = TweenInfo.new(time, style or Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		TweenService:Create(m, info, { C0 = self.base[joint] * offset }):Play()
	end
end

-- Overhead claw swipe with one arm. The hit should land ~0.3 s after calling.
function Anim:attack()
	local arm = math.random() < 0.5 and "Right" or "Left"
	local side = arm == "Right" and -1 or 1
	local waist = self.crawling and "Neck" or "Waist"
	self:pose(arm .. "Shoulder", CFrame.Angles(rad(155), 0, rad(-10 * side)), 0.18)
	self:pose(waist, CFrame.Angles(rad(10), rad(15 * side), 0), 0.18)
	task.delay(0.2, function()
		self:pose(arm .. "Shoulder", CFrame.Angles(rad(35), 0, rad(35 * side)), 0.1, Enum.EasingStyle.Quad)
		self:pose(waist, CFrame.Angles(rad(-18), rad(-20 * side), 0), 0.1, Enum.EasingStyle.Quad)
		task.delay(0.3, function()
			self:pose(arm .. "Shoulder", CFrame.identity, 0.35)
			self:pose(waist, CFrame.identity, 0.35)
		end)
	end)
end

-- Hunched reach while vaulting through a window.
function Anim:climb(on: boolean)
	if on then
		self.move:Stop(0.1)
		self:pose("Waist", CFrame.Angles(rad(-35), 0, 0), 0.25)
		self:pose("RightShoulder", CFrame.Angles(rad(95), 0, rad(-10)), 0.25)
		self:pose("LeftShoulder", CFrame.Angles(rad(95), 0, rad(10)), 0.25)
		self:pose("RightHip", CFrame.Angles(rad(60), 0, 0), 0.3)
		self:pose("LeftHip", CFrame.Angles(rad(20), 0, 0), 0.3)
	else
		for _, j in { "Waist", "RightShoulder", "LeftShoulder", "RightHip", "LeftHip" } do
			self:pose(j, CFrame.identity, 0.3)
		end
	end
end

-- Body flat on the floor, arms keep the walk cycle so they paddle forward.
function Anim:crawl()
	if self.crawling then
		return
	end
	self.crawling = true
	self.move:Stop(0.1)
	self.move = self.tracks.Walk
	self.moveSpeed = 3
	self.moving = false
	self:pose("Root", CFrame.new(0, -0.6, 0) * CFrame.Angles(rad(-80), 0, 0), 0.4, Enum.EasingStyle.Bounce)
	self:pose("Neck", CFrame.Angles(rad(60), 0, 0), 0.4)
	self.base.Root = self.base.Root * CFrame.new(0, -0.6, 0) * CFrame.Angles(rad(-80), 0, 0)
	self.base.Neck = self.base.Neck and self.base.Neck * CFrame.Angles(rad(60), 0, 0)
end

return Anim
