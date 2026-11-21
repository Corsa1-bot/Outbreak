-- First-person arms + weapon. Placed each frame from the camera with sway, bob, kick and
-- the current action pose (Poses). Everything is in grip space: the point the right hand holds.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Spring = require(ReplicatedStorage.Shared.Modules.Spring)
local Models = require(script.Parent.Models)
local Rig = require(script.Parent.Rig)
local Poses = require(script.Parent.Poses)
local GunFX = require(script.Parent.Parent.FX.GunFX)
local Aim = require(script.Parent.Aim)
local Movement = require(script.Parent.Movement)
local Settings = require(script.Parent.Parent.Settings)

local player = Players.LocalPlayer
local rad = math.rad
local ID = CFrame.identity

local HIP = {
	Pistol = CFrame.new(0.32, -0.36, -0.85) * CFrame.Angles(rad(2), rad(4), rad(-2)),
	Knife = CFrame.new(0.38, -0.42, -0.75) * CFrame.Angles(rad(-30), rad(12), rad(-15)),
}
-- How each weapon turns in the right fist (grip space). The arms close around a grip raked 15 deg;
-- the knife sits a little past that axis so the blade leads forward, edge first.
local HOLD = {
	Knife = CFrame.new(0, 0, -0.01) * CFrame.Angles(rad(55), 0, 0),
}
-- Action poses rotate around the elbow (grip space), so the forearm stays low instead of
-- swinging up through the camera.
local ELBOW = CFrame.new(0.1, -0.35, 0.6)
-- sprint: gun lowered and canted in toward the centre, knife held low; crouch: a touch lower
local SPRINT = {
	Pistol = CFrame.new(-0.08, -0.22, 0.12) * CFrame.Angles(rad(-28), rad(38), rad(24)),
	Knife = CFrame.new(-0.02, -0.25, 0.1) * CFrame.Angles(rad(-35), rad(12), rad(18)),
}
local CROUCH = CFrame.new(-0.02, -0.035, 0.02) * CFrame.Angles(0, 0, rad(-3))
local LEFT_AWAY = CFrame.new(-0.3, -1.6, 0.7)
local SLIDE_BACK = 0.09
local SIGHT_DISTANCE = 0.42
local DETAIL_HAND = { Palm = true, Fingers = true, Thumb = true, BackOfHand = true, RightHand = true }

local Viewmodel = {}

local arms = Rig.arms(Models.arms())
local weapons = {}
Viewmodel.arms = arms.model

-- soft fill carried with the arms so their detail survives the dark night look
do
	local a = Instance.new("Attachment")
	a.Name = "FillLight"
	a.Position = Vector3.new(0.4, 0.5, 0.9)
	a.Parent = arms.root
	local fill = Instance.new("PointLight")
	fill.Color = Color3.fromRGB(255, 236, 214)
	fill.Brightness = 0.6
	fill.Range = 3.5
	fill.Shadows = false
	fill.Parent = a
end

-- Knife hold: a simple closed fist (Arms.RightFist) replaces the detailed right hand.
local fistParts, handParts = {}, {}
local fist = arms.model:FindFirstChild("RightFist", true)
if not fist then
	fist = Instance.new("Part")
	fist.Name = "RightFist"
	fist.Size = Vector3.new(0.2, 0.24, 0.2)
	fist.Color = Color3.fromRGB(43, 41, 38)
	fist.Material = Enum.Material.Leather
	fist.CanCollide, fist.CanQuery, fist.CanTouch, fist.CastShadow, fist.Massless = false, false, false, false, true
	fist.CFrame = (arms.grip and arms.grip.WorldCFrame or arms.hand.CFrame) * CFrame.new(0.02, -0.02, 0)
	fist.Parent = arms.model
	local m = Instance.new("Motor6D")
	m.Part0, m.Part1 = arms.hand, fist
	m.C0 = arms.hand.CFrame:ToObjectSpace(fist.CFrame)
	m.Parent = fist
end
for _, p in { fist, table.unpack(fist:GetDescendants()) } do
	if p:IsA("BasePart") then
		fistParts[p] = 0
		p.Transparency = 1
	end
end
local rightMain = arms.RightArm and arms.RightArm.Part1
if rightMain then
	for _, p in rightMain:GetDescendants() do
		if p:IsA("BasePart") and DETAIL_HAND[p.Name] then
			handParts[p] = p.Transparency
		end
	end
end

local function setFist(on)
	for p, t in fistParts do
		p.Transparency = on and t or 1
	end
	for p, t in handParts do
		p.Transparency = on and 1 or t
	end
end

local function addFlash(gun)
	local anchor = gun.muzzle.Parent
	local function piece(name, size, offset)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Material = Enum.Material.Neon
		p.Color = Color3.fromRGB(255, 196, 112)
		p.Transparency = 1
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
		p.CFrame = gun.muzzle.WorldCFrame * offset
		p.Parent = gun.model
		local m = Instance.new("Motor6D")
		m.Part0, m.Part1 = anchor, p
		m.C0 = anchor.CFrame:ToObjectSpace(p.CFrame)
		m.Parent = p
		return p, m
	end
	gun.flash = { (piece("Flash", Vector3.new(0.08, 0.08, 0.3), CFrame.new(0, 0, -0.15))) }
	local star, starMotor = piece("FlashStar", Vector3.new(0.3, 0.05, 0.02), CFrame.new(0, 0, -0.02))
	table.insert(gun.flash, star)
	gun.star, gun.starBase = starMotor, starMotor.C0
	gun.light = Instance.new("PointLight")
	gun.light.Color = Color3.fromRGB(255, 190, 120)
	gun.light.Range = 14
	gun.light.Brightness = 3
	gun.light.Enabled = false
	gun.light.Parent = star
end

for _, name in { "Pistol", "Knife" } do
	local gun = Rig.weapon(Models.weapon(name), arms, HOLD[name])
	if gun.Slide then
		gun.slideBase = gun.Slide.C0
	end
	if gun.Mag then
		gun.magBase = gun.Mag.C0
		gun.magParts = {}
		for _, p in { gun.Mag.Part1, table.unpack(gun.Mag.Part1:GetDescendants()) } do
			if p:IsA("BasePart") then
				gun.magParts[p] = p.Transparency
			end
		end
	end
	if gun.muzzle then
		addFlash(gun)
		GunFX.setup(gun)
	end
	if gun.sight then
		-- grip offset that puts the sight line on the camera axis, rear sight SIGHT_DISTANCE ahead
		local line = CFrame.lookAt(gun.sight.rear, gun.sight.front)
		gun.ads = CFrame.new(0, 0, -SIGHT_DISTANCE) * line:Inverse()
	end
	gun.model.Parent = nil
	weapons[name] = gun
end

local current
local action
local quickBack
local shotAt = -1
local slideLock = false
local magHiddenNow = false
local flashOn = false

local sway = Spring.new(Vector3.zero, 10, 0.75)
local kickPos = Spring.new(Vector3.zero, 20, 0.55)
local kickRot = Spring.new(Vector3.zero, 18, 0.5)
local bob = Spring.new(0, 8, 1)
local fall = Spring.new(0, 12, 0.45)
local strafe = Spring.new(Vector3.zero, 8, 0.8)
local bobT = 0
local lastCam
local wasGrounded = true

local function swap(name)
	if current and weapons[current] then
		weapons[current].model.Parent = nil
	end
	current = name
	weapons[name].model.Parent = arms.model
	setFist(name == "Knife")
end

local function play(pose, dur, arg, done, cues)
	action = { pose = pose, start = os.clock(), dur = dur, arg = arg, done = done, cues = cues, cue = 1 }
end

local function setMagHidden(gun, hidden)
	if hidden == magHiddenNow or not gun.magParts then
		return
	end
	magHiddenNow = hidden
	for p, t in gun.magParts do
		p.Transparency = hidden and 1 or t
	end
end

local function setFlash(gun, on)
	if on == flashOn or not gun.flash then
		return
	end
	flashOn = on
	for _, p in gun.flash do
		p.Transparency = on and 0.05 or 1
	end
	gun.light.Enabled = on
end

function Viewmodel.setShown(shown)
	arms.model.Parent = shown and workspace.CurrentCamera or nil
end

function Viewmodel.equip(name)
	quickBack = nil
	swap(name)
	play(Poses.equip, 0.32)
end

function Viewmodel.fire(empty)
	shotAt = os.clock()
	slideLock = empty
	local recoil = (player:GetAttribute("RecoilMult") or 1) * (1 - 0.45 * Aim.amount())
	kickPos:impulse(Vector3.new((math.random() - 0.5) * 0.3, 0.5, 3.2) * recoil)
	kickRot:impulse(Vector3.new(3.2, (math.random() - 0.5) * 1.4, (math.random() - 0.5) * 2) * recoil)
	local gun = weapons[current]
	GunFX.shot(gun)
	if gun.star then
		gun.star.C0 = gun.starBase * CFrame.Angles(0, 0, math.random() * math.pi)
		gun.flash[1].Size = Vector3.new(0.08, 0.08, 0.2 + math.random() * 0.18)
	end
end

function Viewmodel.dry()
	kickPos:impulse(Vector3.new(0, 0, 0.8))
	GunFX.dry()
end

function Viewmodel.reload(dur, empty)
	slideLock = false
	play(Poses.reload, dur, empty, nil, empty and Poses.cues.reloadEmpty or Poses.cues.reload)
end

function Viewmodel.stopReload()
	if action and action.pose == Poses.reload then
		slideLock = action.arg
		action = nil
	end
end

-- Knife swing (side 1 forehand, -1 backhand); from another weapon it shows the knife
-- for the swing, then swaps back.
function Viewmodel.slash(dur, side)
	quickBack = quickBack or (current ~= "Knife" and current) or nil
	local back = quickBack
	if back then
		swap("Knife")
	end
	play(Poses.slash, dur, side, back and function()
		quickBack = nil
		swap(back)
		play(Poses.equip, 0.25)
	end, Poses.cues.slash)
end

local function update(dt)
	if not arms.model.Parent or not current then
		lastCam = nil
		return
	end
	local cam = workspace.CurrentCamera.CFrame
	local now = os.clock()

	if lastCam and dt > 0 then
		local rx, ry = lastCam:ToObjectSpace(cam):ToEulerAnglesYXZ()
		sway.target = Vector3.new(math.clamp(rx / dt * 0.012, -0.12, 0.12), math.clamp(ry / dt * 0.012, -0.12, 0.12), 0)
	end
	lastCam = cam
	local gunNow = weapons[current]
	local a = Aim.update(dt, gunNow.ads ~= nil and action == nil and not Movement.sprinting())
	local sprint = Movement.sprint
	local steady = 1 - 0.75 * a
	local s = sway:update(dt) * steady
	local swayCF = CFrame.new(s.Y * 0.3, -s.X * 0.3, 0) * CFrame.Angles(-s.X, -s.Y, s.Y * 0.8)

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local vel = root and root.AssemblyLinearVelocity or Vector3.zero
	local speed = Vector3.new(vel.X, 0, vel.Z).Magnitude
	local grounded = humanoid ~= nil and humanoid.FloorMaterial ~= Enum.Material.Air
	if grounded and not wasGrounded then
		-- landing dip scales with how hard you came down
		fall:impulse(-math.clamp(math.abs(math.min(vel.Y, 0)) * 0.06, 0.6, 2.5))
		kickRot:impulse(Vector3.new(-1.5, 0, (math.random() - 0.5) * 1.5))
	end
	if wasGrounded and not grounded and vel.Y > 5 then
		-- take-off: the gun dips with the push, then swings up
		kickPos:impulse(Vector3.new(0, -1.2, 0.6))
		kickRot:impulse(Vector3.new(1.2, 0, 0))
	end
	wasGrounded = grounded
	bob.target = grounded and math.min(speed / 16, 1.5) or 0
	fall.target = grounded and 0 or math.clamp(vel.Y * 0.003, -0.08, 0.05)
	local b = bob:update(dt) * (1 - 0.85 * a) * (1 + 0.9 * sprint) * Settings.get("Bob")
	local f = fall:update(dt) * steady
	bobT += dt * speed * 0.42
	-- inertia: lean into strafes, drift back when running forward
	local relVel = cam:VectorToObjectSpace(vel)
	strafe.target = Vector3.new(
		math.clamp(-relVel.X * 0.0025, -0.05, 0.05),
		math.clamp(-relVel.Z * 0.0015, -0.03, 0.03),
		math.clamp(-relVel.X * 0.005, -0.09, 0.09)
	)
	local lean = strafe:update(dt) * steady
	local move = CFrame.new(math.cos(bobT) * 0.035 * b + lean.X, -math.abs(math.sin(bobT)) * 0.03 * b + f, 0.02 * b + lean.Y)
		* CFrame.Angles(0, 0, math.cos(bobT) * 0.025 * b + lean.Z)
	local breathe = CFrame.new(0, math.sin(now * 1.5) * 0.006 * steady, 0) * CFrame.Angles(math.sin(now * 0.8) * 0.005 * steady, 0, 0)

	local kp, kr = kickPos:update(dt), kickRot:update(dt)
	local kick = CFrame.new(kp) * CFrame.Angles(kr.X, kr.Y, kr.Z)

	local grip, left, magY, magHidden, locked = ID, ID, 0, false, false
	if action then
		local u = (now - action.start) / action.dur
		if u >= 1 then
			local done = action.done
			action = nil
			if done then
				done()
			end
		else
			local cue = action.cues and action.cues[action.cue]
			while cue and u >= cue[1] do
				action.cue += 1
				GunFX.cue(cue[2], weapons[current])
				cue = action.cues[action.cue]
			end
			grip, left, magY, magHidden, locked = action.pose(u, action.arg)
		end
	end
	if current == "Knife" then
		left = LEFT_AWAY * left
	end

	local hold = gunNow.ads and HIP[current]:Lerp(gunNow.ads, a) or HIP[current]
	hold = hold * ID:Lerp(SPRINT[current] or ID, sprint) * ID:Lerp(CROUCH, Movement.crouch * (1 - a))
	arms.root.CFrame = cam * move * breathe * swayCF * hold * kick * ELBOW * grip * ELBOW:Inverse() * arms.rootToGrip:Inverse()
	if arms.LeftArm then
		local g = arms.rootToGrip
		arms.LeftArm.C0 = g * left * g:Inverse() * arms.base.LeftArm
	end

	local gun = weapons[current]
	if gun.Slide then
		local t = now - shotAt
		local z = (slideLock or locked) and SLIDE_BACK or (t < 0.08 and SLIDE_BACK * (1 - t / 0.08) or 0)
		gun.Slide.C0 = gun.slideBase * CFrame.new(0, 0, z)
	end
	if gun.Mag then
		gun.Mag.C0 = gun.magBase * CFrame.new(0, magY, 0)
		setMagHidden(gun, magHidden)
	end
	setFlash(gun, now - shotAt < 0.045)
	if gun.sightTip then
		gun.sightTip.GroupTransparency = 0.5 * (1 - a)
	end
end

RunService:BindToRenderStep("Viewmodel", Enum.RenderPriority.Camera.Value + 2, update)

return Viewmodel
