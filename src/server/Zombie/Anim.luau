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

-- Posture styles (user 2026-12-02: "heads are all tilting the same way / same walking movement, make another style and
-- mix ... head tilt to the other side"). Offsets on the joints' rest pose (C0), so the walk clip plays on top of them:
-- each zombie leans its own way. Mirrored pairs keep it even; Pace / Phase stop the horde walking in step.
local STYLES = {
	{ -- the original lean, head over to the right
		Neck = CFrame.Angles(rad(6), rad(-8), rad(-16)),
	},
	{ -- mirrored: head lolls to the left, the left shoulder hangs
		Neck = CFrame.Angles(rad(8), rad(10), rad(18)),
		LeftShoulder = CFrame.Angles(rad(-6), 0, rad(-10)),
		Waist = CFrame.Angles(0, rad(6), rad(4)),
	},
	{ -- hunched: head down and forward, the back bent, the arms reaching
		Neck = CFrame.Angles(rad(-14), 0, rad(6)),
		Waist = CFrame.Angles(rad(16), 0, 0),
		RightShoulder = CFrame.Angles(rad(22), 0, 0),
		LeftShoulder = CFrame.Angles(rad(18), 0, 0),
	},
	{ -- the limp: hip dropped to one side, head the other way, one arm dragging
		Neck = CFrame.Angles(rad(4), rad(-6), rad(14)),
		Waist = CFrame.Angles(rad(6), rad(-8), rad(-7)),
		RightHip = CFrame.Angles(rad(-6), 0, rad(4)),
		RightShoulder = CFrame.Angles(rad(-8), 0, rad(12)),
	},
	{ -- head thrown back and to the right, chest out, arms low
		Neck = CFrame.Angles(rad(16), rad(-12), rad(-10)),
		Waist = CFrame.Angles(rad(-6), rad(4), 0),
		RightShoulder = CFrame.Angles(rad(-10), 0, rad(-8)),
		LeftShoulder = CFrame.Angles(rad(-10), 0, rad(8)),
	},
}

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
	local style = STYLES[math.random(#STYLES)]
	self.pace = 0.88 + math.random() * 0.24 -- this one's own walking pace
	for _, m in zombie:GetDescendants() do
		if m:IsA("Motor6D") then
			if style[m.Name] then
				m.C0 = m.C0 * style[m.Name]
			end
			self.motors[m.Name] = m
			self.base[m.Name] = m.C0
		end
	end
	self.tracks.Idle:Play()
	self.tracks.Idle.TimePosition = math.random() * math.max(self.tracks.Idle.Length, 0.1)
	hum.Running:Connect(function(speed)
		self:_loco(speed)
	end)
	return self
end

-- Walk / idle (user 2026-12-19: "slight animations that dont sync/reset on the zombie like its not smooth"). Every
-- stop used to restart the walk at a RANDOM point of its cycle when it moved again, so each short stall (a hit, a
-- crowd shove, a path swap) popped the legs to a new pose. Now: a stop only counts after STOP_HOLD s under STOP_SPEED
-- (a blip keeps the stride going), and the walk picks up from the phase it left off at; the random phase is for the
-- first step only (keeps a horde out of step).
local STOP_SPEED, STOP_HOLD = 0.3, 0.3
function Anim:_loco(speed: number)
	if self.crawling or self.leaping then
		return -- the client drives the crawl cycle (World/Crawlers) / the pounce (World/Leaps)
	end
	if speed > 0.5 then
		self.stillAt = nil
		if not self.moving then
			self.moving = true
			self.tracks.Idle:Stop(0.25)
			self.move:Play(0.25)
			if self.move.Length > 0 then
				self.move.TimePosition = self.phase or math.random() * self.move.Length
			end
		end
		self.move:AdjustSpeed(math.clamp(speed / self.moveSpeed * self.pace, 0.4, 1.7))
	elseif self.moving and speed < STOP_SPEED and not self.stillAt then
		local mark = os.clock()
		self.stillAt = mark
		self.move:AdjustSpeed(0.4) -- (the slowest stride while it decides)
		task.delay(STOP_HOLD, function()
			if self.stillAt ~= mark or not self.moving or self.crawling or self.leaping then
				return
			end
			self.moving = false
			self.phase = self.move.TimePosition -- picked up from here on the next step
			self.move:Stop(0.25)
			self.tracks.Idle:Play(0.25)
		end)
	end
end

-- Tween a joint to base * offset.
function Anim:pose(joint: string, offset: CFrame, time: number, style: Enum.EasingStyle?)
	local m = self.motors[joint]
	if m and m.Parent and not self.leaping then -- (the clients pose a leap / vault: a late swing would fight them)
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
	if self.noArms then
		-- Straitjacket (arms bound, Zombie/Kinds): a headbutt - rears back, then snaps the head and chest forward
		self:pose("Waist", CFrame.Angles(rad(-20), 0, 0), 0.18)
		self:pose("Neck", CFrame.Angles(rad(-25), 0, 0), 0.18)
		task.delay(0.2, function()
			self:pose("Waist", CFrame.Angles(rad(28), 0, 0), 0.09, Enum.EasingStyle.Quad)
			self:pose("Neck", CFrame.Angles(rad(30), 0, 0), 0.09, Enum.EasingStyle.Quad)
			task.delay(0.3, function()
				self:pose("Waist", CFrame.identity, 0.35)
				self:pose("Neck", CFrame.identity, 0.35)
			end)
		end)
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

-- The pounce (Brain + Modules/LeapPath): the clients pose every joint from the shared keyframes, so here the clips just stop
-- (and stay stopped) for its length.
function Anim:leap(on: boolean)
	if on then
		-- a swing still under way (the last plank torn) settles now; its later poses are dropped while `leaping`
		for _, j in { "Waist", "Neck", "RightShoulder", "LeftShoulder" } do
			self:pose(j, CFrame.identity, 0.08)
		end
	end
	self.leaping = on
	if on then
		for _, track in self.tracks do
			track:Stop(0.2) -- the clients' keys fade in over the same time
		end
	else
		-- straight back into the walk (the last keys are its stride), faded in under the stumble's end
		self.moving = true
		self.tracks.Idle:Stop(0.1)
		self.move:Play(0.3)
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
