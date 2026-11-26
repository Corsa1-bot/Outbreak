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
	if self.crawling then
		return -- the client drives the crawl cycle (World/Crawlers)
	end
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
	if self.crawling then
		-- crawlers lunge from the floor; the client plays it so it sits on top of the crawl cycle
		self.hum.Parent:SetAttribute("Swipe", (self.hum.Parent:GetAttribute("Swipe") or 0) + 1)
		return
	end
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

-- The pounce (Brain): "crouch" coils down (the tell), "air" throws the arms out ahead with the legs tucked, "land" settles.
-- Joint tweens replicate smoothly with the physics arc.
function Anim:leap(phase: string)
	if phase == "crouch" then
		self.move:Stop(0.1)
		self:pose("Waist", CFrame.Angles(rad(-32), 0, 0), 0.3, Enum.EasingStyle.Quad)
		self:pose("Neck", CFrame.Angles(rad(28), 0, 0), 0.3)
		self:pose("RightShoulder", CFrame.Angles(rad(-25), 0, rad(-20)), 0.3)
		self:pose("LeftShoulder", CFrame.Angles(rad(-25), 0, rad(20)), 0.3)
		self:pose("RightHip", CFrame.Angles(rad(45), 0, 0), 0.3)
		self:pose("LeftHip", CFrame.Angles(rad(45), 0, 0), 0.3)
		self:pose("RightKnee", CFrame.Angles(rad(-70), 0, 0), 0.3)
		self:pose("LeftKnee", CFrame.Angles(rad(-70), 0, 0), 0.3)
	elseif phase == "air" then
		-- a forward dive: body stretched out (the root pitches forward too), arms reaching ahead, legs trailing behind
		self:pose("Waist", CFrame.Angles(rad(-8), 0, 0), 0.12, Enum.EasingStyle.Quad)
		self:pose("Neck", CFrame.Angles(rad(30), 0, 0), 0.12)
		self:pose("RightShoulder", CFrame.Angles(rad(105), 0, rad(-12)), 0.12, Enum.EasingStyle.Quad)
		self:pose("LeftShoulder", CFrame.Angles(rad(115), 0, rad(12)), 0.12, Enum.EasingStyle.Quad)
		self:pose("RightElbow", CFrame.Angles(rad(15), 0, 0), 0.12)
		self:pose("LeftElbow", CFrame.Angles(rad(25), 0, 0), 0.12)
		self:pose("RightHip", CFrame.Angles(rad(-20), 0, 0), 0.15)
		self:pose("LeftHip", CFrame.Angles(rad(-5), 0, 0), 0.15)
		self:pose("RightKnee", CFrame.Angles(rad(-35), 0, 0), 0.15)
		self:pose("LeftKnee", CFrame.Angles(rad(-55), 0, 0), 0.15)
	else
		for _, j in { "Waist", "Neck", "RightShoulder", "LeftShoulder", "RightElbow", "LeftElbow", "RightHip", "LeftHip", "RightKnee", "LeftKnee" } do
			self:pose(j, CFrame.identity, 0.28, Enum.EasingStyle.Quad)
		end
		if self.moving then
			self.move:Play(0.2)
		end
	end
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

-- Drop flat on the floor, face down, head up. Only the pose lives here (it replicates, so hits line up);
-- the arm-over-arm pull, the leg drag and the lunge are played on top by the client (World/Crawlers).
function Anim:crawl()
	if self.crawling then
		return
	end
	self.crawling = true
	for _, track in self.tracks do
		track:Stop(0.15)
	end
	local zombie = self.hum.Parent
	local root = zombie:FindFirstChild("HumanoidRootPart")
	local chest = zombie:FindFirstChild("UpperTorso")
	-- HipHeight ~0 puts the root's centre half its height off the floor; lower the body so the chest rests on it
	local drop = root.Size.Y / 2 - (chest and chest.Size.Z / 2 or 0.5) - 0.05
	local prone = CFrame.new(0, -drop, 0) * CFrame.Angles(rad(-84), 0, 0)
	self.base.Root = self.base.Root * prone
	self:pose("Root", CFrame.identity, 0.45, Enum.EasingStyle.Bounce)
	if self.base.Neck then
		self.base.Neck = self.base.Neck * CFrame.Angles(rad(62), 0, 0)
		self:pose("Neck", CFrame.identity, 0.4)
	end
	for _, j in { "Waist", "RightShoulder", "LeftShoulder", "RightHip", "LeftHip", "RightKnee", "LeftKnee" } do
		self:pose(j, CFrame.identity, 0.3)
	end
end

return Anim
