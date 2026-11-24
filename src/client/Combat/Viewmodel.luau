-- First-person arms + weapon. Placed each frame from the camera with sway, bob, kick and
-- the current action pose (Poses). Everything is in grip space: the point the right hand holds.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Spring = require(ReplicatedStorage.Shared.Modules.Spring)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Models = require(script.Parent.Models)
local Rig = require(script.Parent.Rig)
local Poses = require(script.Parent.Poses)
local GunFX = require(script.Parent.Parent.FX.GunFX)
local Aim = require(script.Parent.Aim)
local ViewLight = require(script.Parent.ViewLight)
local Movement = require(script.Parent.Movement)
local Settings = require(script.Parent.Parent.Settings)
local Scope = require(script.Parent.Parent.UI.Scope)

local player = Players.LocalPlayer
local rad = math.rad
local ID = CFrame.identity

local HIP = {
	Pistol = CFrame.new(0.32, -0.36, -0.85) * CFrame.Angles(rad(2), rad(4), rad(-2)),
	Knife = CFrame.new(0.38, -0.42, -0.75) * CFrame.Angles(rad(-30), rad(12), rad(-15)),
	SMG = CFrame.new(0.32, -0.42, -0.8) * CFrame.Angles(rad(2), rad(4), rad(-3)),
	Shotgun = CFrame.new(0.36, -0.5, -0.72) * CFrame.Angles(rad(2), rad(4), rad(-3)), -- low + right: the stock runs off the corner
	MG = CFrame.new(0.3, -0.46, -0.7) * CFrame.Angles(rad(2), rad(4), rad(-3)),
	Coachgun = CFrame.new(0.34, -0.47, -0.76) * CFrame.Angles(rad(2), rad(4), rad(-3)),
	Ranger = CFrame.new(0.3, -0.46, -0.72) * CFrame.Angles(rad(2), rad(4), rad(-3)),
	Patriot = CFrame.new(0.3, -0.48, -0.74) * CFrame.Angles(rad(2), rad(4), rad(-3)),
	Speakeasy = CFrame.new(0.32, -0.44, -0.78) * CFrame.Angles(rad(2), rad(4), rad(-3)),
	Nova = CFrame.new(0.32, -0.38, -0.9) * CFrame.Angles(rad(2), rad(4), rad(-2)),
	ArcCoil = CFrame.new(0.3, -0.47, -0.74) * CFrame.Angles(rad(2), rad(4), rad(-3)),
	Gale = CFrame.new(0.3, -0.52, -0.8) * CFrame.Angles(rad(2), rad(4), rad(-3)),
	-- the revolver is one-handed: the pistol's hip, a touch lower for its longer, heavier frame (gate tunes it)
	Warden = CFrame.new(0.32, -0.38, -0.85) * CFrame.Angles(rad(2), rad(4), rad(-2)),
}
-- a gun without its own hip pose (new armoury guns before their tuning) holds like the long guns
local DEFAULT_HIP = CFrame.new(0.3, -0.46, -0.74) * CFrame.Angles(rad(2), rad(4), rad(-3))
-- Per-gun feel: ADS eye distance to the rear sight, kick + flash scale, reload cue set.
local FEEL = {
	Pistol = { sight = 0.42, kick = 1, flash = 1 },
	SMG = { sight = 0.45, kick = 0.42, flash = 1.1 },
	Shotgun = { sight = 0.4, kick = 2.4, flash = 2 },
	-- punch = recoil shape { up, back, muzzle rise, roll } (default PUNCH): the coach gun bucks up and rolls off right
	Coachgun = { sight = 0.55, kick = 2.8, flash = 2.2, cues = Poses.cues.breakAction, punch = { 0.8, 3.4, 4.4, -1.8 } },
	Ranger = { sight = 0.5, kick = 1.4, flash = 1.3 },
	Patriot = { sight = 0.45, kick = 0.55, flash = 1.1 },
	Speakeasy = { sight = 0.45, kick = 0.6, flash = 1.2 },
	Nova = { sight = 0.5, kick = 1.2, flash = 0.6 },
	ArcCoil = { sight = 0.5, kick = 1.6, flash = 0.6 },
	Gale = { sight = 0.55, kick = 3.2, flash = 0.4 },
	-- box guns, first pass (the gates tune them): optic guns sit the eye ~0.45 behind the rear lens
	Hammer = { sight = 0.45, kick = 0.7, flash = 1.6 },
	Brigand = { sight = 0.45, kick = 0.6, flash = 1.1 },
	Longbow = { sight = 0.4, kick = 2.6, flash = 1.6 },
	Warden = { sight = 0.42, kick = 2, flash = 1.4 },
	Mauler = { sight = 0.45, kick = 2, flash = 2 },
	Rattler = { sight = 0.45, kick = 0.35, flash = 1 },
	Thumper = { sight = 0.55, kick = 2.4, flash = 0.8, cues = Poses.cues.breakAction },
	MG = { sight = 0.3, kick = 0.6, flash = 1.5,
		cues = { { 0.2, "MagOut" }, { 0.62, "MagIn" }, { 0.7, "Belt" } }, emptyCues = { { 0.2, "MagOut" }, { 0.62, "MagIn" }, { 0.7, "Belt" }, { 0.82, "Slide" } } },
}
local PUNCH = { 0.5, 3.2, 3.2, 0 }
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
	-- its hip sits lower (stock off the corner), so the sprint drop is smaller or the gun leaves the screen
	Shotgun = CFrame.new(-0.12, -0.14, 0.16) * CFrame.Angles(rad(-24), rad(45), rad(16)),
	Coachgun = CFrame.new(-0.1, -0.12, 0.12) * CFrame.Angles(rad(-20), rad(30), rad(16)),
}
-- long guns: muzzle down and across the body
local LONG_SPRINT = CFrame.new(-0.12, -0.24, 0.16) * CFrame.Angles(rad(-24), rad(45), rad(16))
local CROUCH = CFrame.new(-0.02, -0.035, 0.02) * CFrame.Angles(0, 0, rad(-3))
local LEFT_AWAY = CFrame.new(-0.3, -1.6, 0.7)
local SLIDE_BACK = 0.09
local BOLT_KICK, BOLT_PULL = 0.05, 0.13
local FEED_TIME = 0.07 -- belt advances one link per shot
-- a stock piece inside this box in front of the eye (camera space, studs) would smear over the near plane:
-- hidden. At the hip the stock is far below the sight line and leaves the screen at the corner on its own.
local STOCK_EYE = Vector3.new(0.3, 0.22, 0.25)
-- the shotgun tilts its loading port toward you while shells go in
local LOAD_TILT = CFrame.new(-0.06, 0.06, 0.05) * CFrame.Angles(rad(10), rad(-8), rad(-32))
local DETAIL_HAND = { Palm = true, Fingers = true, Thumb = true, BackOfHand = true, RightHand = true }
-- left-hand pieces hidden per gun (Shotgun: the finger that curls up over the barrel from the pump hold)
local LEFT_HIDE = { Shotgun = { IndexFinger = true }, Coachgun = { IndexFinger = true } }
local BREAK_ANGLE = rad(38) -- break-action barrels fully open
local HAMMER_FALL, LEVER_SWING = rad(-32), rad(40) -- a fired hammer (forward onto the firing pin), the top lever thumbed right
local CYLINDER_SWING = rad(90) -- revolver cylinder swung out to the left (the Warden kit seats its speed loader for 90)
local BOLT_CYCLE, BOLT_LIFT, BOLT_TRAVEL = 0.78, rad(-60), 0.15 -- bolt-action cycle (s), handle turn, draw back

-- turn a set of rigged parts (hammer / lever) about their pivot
local function turn(set, angle)
	local cf = CFrame.new(set.pivot) * CFrame.fromAxisAngle(set.axis, angle) * CFrame.new(-set.pivot)
	for _, p in set.parts do
		p.motor.C0 = cf * p.base
	end
end

local function window(u, a, b, c, d)
	local function s(x, y)
		local t = math.clamp((u - x) / (y - x), 0, 1)
		return t * t * (3 - 2 * t)
	end
	return s(a, b) * (1 - s(c, d))
end
local SADDLE_SCALE = 0.7 -- shotgun side-saddle shells (length + diameter) vs the kit's: 0.85 still read big

local Viewmodel = {}

local arms = Rig.arms(ViewLight.lift(Models.arms()))
local weapons = {}
Viewmodel.arms = arms.model

ViewLight.start(arms.model)

-- Gloves: a lighter warm olive leather (the kit's 2b2926 read as a black silhouette at night), below Neon brightness
local GLOVE = Color3.fromRGB(104, 97, 80)
for _, p in arms.model:GetDescendants() do
	if p:IsA("BasePart") and p:GetAttribute("Slot") == "Glove" then
		p.Color = GLOVE
	end
end

-- Knife hold: a simple closed fist (Arms.RightFist) replaces the detailed right hand.
local fistParts, handParts = {}, {}
local fist = arms.model:FindFirstChild("RightFist", true)
if not fist then
	fist = Instance.new("Part")
	fist.Name = "RightFist"
	fist.Size = Vector3.new(0.2, 0.24, 0.2)
	fist.Color = GLOVE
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

local leftParts = {}
for _, p in arms.model:GetDescendants() do
	if p:IsA("BasePart") and p:FindFirstAncestor("LeftArm") then
		table.insert(leftParts, p)
	end
end

-- Upper arm: the rig stops at the elbow, so a forearm whose elbow end comes on screen (the break-action load from the
-- left) read as a floating stump. A sleeve from the forearm's elbow end to a shoulder point just behind and off the
-- bottom-left of the eye, placed every frame, so the arm always runs off the screen edge. Studio: DevShoulder (Vector3,
-- camera space) moves the shoulder live.
local SHOULDER = Vector3.new(-0.45, -0.55, 0.05)
local upperArm
do
	local forearm = arms.LeftArm and arms.LeftArm.Part1
	if forearm then
		upperArm = Instance.new("Part")
		upperArm.Name = "UpperArm"
		upperArm.Anchored, upperArm.CanCollide, upperArm.CanQuery, upperArm.CanTouch = true, false, false, false
		upperArm.CastShadow, upperArm.Massless = false, true
		upperArm.Material, upperArm.Color = forearm.Material, forearm.Color
		upperArm.Size = Vector3.new(forearm.Size.X, forearm.Size.Y, 1)
		upperArm.Parent = arms.model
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
end

-- Long guns: swing the rigid left forearm so the palm lands on the gun's LeftGrip (handguard / pump),
-- the elbow sitting `elbow` (grip space, unit-ish) back from the hand. A grip-space transform applied to the
-- left arm like the pose offsets. `offset` nudges the palm off the marker (under the handguard, not in it).
local LEFT = {
	SMG = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(-0.06, -0.07, 0.02) }, -- wraps the vertical foregrip from the left
	Shotgun = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(0, -0.1, 0), roll = 30 },
	-- cups under the wide fore-end, thumb along the near (left) cheek, fingers wrapping the far side out of view (hold
	-- optimiser in Play: palm 0.017 off the wood, nothing visible sunk past 0.003); openDrop = how far it sinks as the
	-- fore-end swings down; loadThumb / loadCurl = the thumb + fingers while it pushes shells in
	Coachgun = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(-0.015, -0.176, 0.08), roll = 39,
		wrist = Vector3.new(-9.5, 23, 13), curl = 10, thumb = Vector3.new(14, 1.4, 15.5),
		openDrop = 0.05, loadThumb = Vector3.new(40, -40, -40), loadCurl = 40 },
	-- armoury holds from the Play clip sweep (hand points vs gun parts, max 0.005 at rest, fire and the reload's
	-- hand-on-mag frame); magDrop = where the reload hand meets the mag, from the mag centre (grip space)
	Ranger = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(0, -0.16, 0), roll = 30, -- cups the fore-stock
		magDrop = Vector3.new(0.035, -0.1, 0) },
	Patriot = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(0.02, -0.14, 0.03), roll = 30, -- cups the round handguard
		magDrop = Vector3.new(0.02, -0.14, 0.03) },
	-- the SMG's vertical-foregrip hold, fingers curled round it; the reload hand takes the drum from underneath
	Speakeasy = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(-0.08, -0.07, -0.02), curl = 10,
		magDrop = Vector3.new(0, -0.22, -0.03) },
	ArcCoil = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(0, -0.1, 0), roll = 30 }, -- cups the handguard cage
	Gale = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(-0.06, -0.07, 0.02) }, -- the vertical front grip
	-- first-pass box-gun holds (gate tunes them): Brigand cups the handguard behind the handstop, Hammer takes
	-- its vertical foregrip like the MG
	Brigand = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(0, -0.14, 0), roll = 30 },
	Hammer = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(-0.09, -0.07, 0.02) },
	Longbow = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(0, -0.14, 0), roll = 30 }, -- cups the fore-end
	Mauler = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(0, -0.14, 0), roll = 30 }, -- cups the handguard
	Rattler = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(-0.06, -0.07, 0.02) }, -- the angled foregrip
	-- break-action like the Coachgun (first pass from its values; the gate tunes the fat 40mm barrel's hold + breech)
	Thumper = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(0, -0.14, 0), roll = 30,
		openDrop = 0.05, loadThumb = Vector3.new(40, -40, -40), loadCurl = 40 },
	-- MG: a vertical foregrip under the handguard front (GunKit, ahead of the belt, below the heat-shield cage) takes
	-- the SMG's hold: the rigid hand can't wrap the bare handguard (cage over it, fingers stand 90 deg off the palm)
	-- offset 0.03 further left than the SMG keeps the thumb off the handguard; magDrop = the reload hand meets the
	-- ammo box on its left face (the foregrip pose would put the fingers through the box from its centre)
	MG = { elbow = Vector3.new(-0.35, -0.85, 0.45), offset = Vector3.new(-0.09, -0.07, 0.02), magDrop = Vector3.new(-0.21, -0.06, 0) },
}
-- the left hand + forearm in grip space, measured once from the rest pose
local restHand, restElbow, restPalm
do
	local hand = arms.model:FindFirstChild("LeftGrip", true)
	local forearm = arms.LeftArm and arms.LeftArm.Part1
	local palm = forearm and forearm:FindFirstChild("Palm")
	if hand and forearm then
		local g = arms.root.CFrame * arms.rootToGrip
		restHand, restElbow = g:PointToObjectSpace(hand.WorldPosition), g:PointToObjectSpace(forearm.Position)
		restPalm = palm and g:PointToObjectSpace(palm.Position) or restHand
	end
end

local function leftHold(gun, elbow, offset, roll, yaw, tilt)
	local mark = gun.model:FindFirstChild("LeftGrip", true)
	local grip = gun.model:FindFirstChild("Grip", true)
	if not (mark and grip and restHand) then
		return nil
	end
	local target = grip.WorldCFrame:PointToObjectSpace(mark.WorldPosition) + offset
	local from = (restHand - restElbow).Unit
	local to = -elbow.Unit
	local axis = from:Cross(to)
	local turn = axis.Magnitude > 1e-4 and CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(from:Dot(to), -1, 1))) or ID
	-- roll the hand around the barrel axis so the palm cups under the handguard (thumb along the side, not up)
	-- then tilt (about grip-space right) and yaw (about grip-space up, last) turn the finger row along the
	-- barrel for a horizontal handguard (MG): Ry(yaw) * Rx(tilt) * Rz(roll)
	turn = CFrame.fromEulerAnglesYXZ(math.rad(tilt or 0), math.rad(yaw or 0), math.rad(roll or 0)) * turn
	return CFrame.new(target) * turn * CFrame.new(-restHand)
end

-- Left-hand articulation, per gun (all optional; none = the rig's rest hand). The hand parts hang off the forearm
-- part, so each is re-posed in forearm space: LEFT[name].wrist = Vector3 deg (Euler XYZ about the glove cuff's
-- end), .curl = deg (index/middle/ring bend toward the palm at the knuckle), .thumb = Vector3 deg (Euler XYZ about
-- the thumb's root). Studio: DevWrist / DevCurl / DevThumb override live.
local HAND = { Palm = true, BackOfHand = true, KnucklePad = true, IndexFinger = true, MiddleFinger = true, RingFinger = true, Thumb = true, ThumbBase = true }
local FINGERS = { IndexFinger = true, MiddleFinger = true, RingFinger = true }
local handJoints, wristPivot, knuckleAxis = {}, nil, nil
do
	local forearm = arms.LeftArm and arms.LeftArm.Part1
	if forearm then
		for _, p in leftParts do
			local m = HAND[p.Name] and p:FindFirstChildOfClass("Motor6D")
			if m and m.Part0 == forearm then
				handJoints[p.Name] = { motor = m, rest = m.C0 * m.C1:Inverse() } -- part in forearm space
			end
		end
		local cuff = forearm:FindFirstChild("GloveCuff")
		local palm, back = handJoints.Palm, handJoints.BackOfHand
		if cuff and palm and back then
			local c = forearm.CFrame:ToObjectSpace(cuff.CFrame)
			-- the cuff end nearest the palm, on the cuff's long axis
			local axis = c.LookVector * (cuff.Size.Z / 2)
			local a, b = c.Position + axis, c.Position - axis
			wristPivot = (a - palm.rest.Position).Magnitude < (b - palm.rest.Position).Magnitude and a or b
		end
		-- curl axis = the knuckle line (the rig's fingers already stand ~90 deg off the palm, so finger x palm
		-- normal is degenerate); signed so + closes the fist (tips toward the wrist)
		local index, ring = handJoints.IndexFinger, handJoints.RingFinger
		if wristPivot and index and ring then
			knuckleAxis = (index.rest.Position - ring.rest.Position).Unit
			local d = index.rest.Position - palm.rest.Position
			if knuckleAxis:Cross(d):Dot(wristPivot - palm.rest.Position) < 0 then
				knuckleAxis = -knuckleAxis
			end
		end
	end
end

local function euler(v)
	return v and CFrame.fromEulerAnglesXYZ(rad(v.X), rad(v.Y), rad(v.Z)) or ID
end

-- a part's long-axis end nearest `toward`
local function rootOf(cf, size, toward)
	local axis = size.X >= size.Y and size.X >= size.Z and cf.RightVector * size.X / 2
		or size.Y >= size.Z and cf.UpVector * size.Y / 2
		or cf.LookVector * size.Z / 2
	local a, b = cf.Position + axis, cf.Position - axis
	return (a - toward).Magnitude < (b - toward).Magnitude and a or b
end

local function articulate(wrist, curl, thumb)
	if not wristPivot then
		return
	end
	local palmPos = handJoints.Palm.rest.Position
	local w = CFrame.new(wristPivot) * euler(wrist) * CFrame.new(-wristPivot)
	for name, j in handJoints do
		local cf = j.rest
		if FINGERS[name] and curl and curl ~= 0 and knuckleAxis then
			local root = rootOf(cf, j.motor.Part1.Size, palmPos)
			cf = CFrame.new(root) * CFrame.fromAxisAngle(knuckleAxis, rad(curl)) * CFrame.new(-root) * cf
		elseif name == "Thumb" and thumb then
			local root = rootOf(cf, j.motor.Part1.Size, handJoints.ThumbBase and handJoints.ThumbBase.rest.Position or palmPos)
			cf = CFrame.new(root) * euler(thumb) * CFrame.new(-root) * cf
		end
		j.base = w * cf * j.motor.C1 -- reachArm counter-turns the hand from here
		j.motor.C0 = j.base
	end
end

local function placeUpperArm(cam)
	local m = arms.LeftArm
	local palm = handJoints.Palm
	if not (upperArm and m and palm) then
		return
	end
	local forearm = m.Part1
	local F = m.Part0.CFrame * m.C0 * m.C1:Inverse()
	local palmAt = palm.rest.Position
	local half = Vector3.new(0, 0, forearm.Size.Z / 2)
	local elbow = F:PointToWorldSpace((half - palmAt).Magnitude > (-half - palmAt).Magnitude and half or -half)
	local shoulder = cam:PointToWorldSpace(player:GetAttribute("DevShoulder") or SHOULDER)
	local span = shoulder - elbow
	local length = span.Magnitude
	if length < 0.05 then
		upperArm.Transparency = 1
		return
	end
	local dir = span / length
	-- tucks 0.04 into the forearm so the joint never gaps; rolled like the forearm so the faces line up
	upperArm.Size = Vector3.new(upperArm.Size.X, upperArm.Size.Y, length + 0.04)
	upperArm.CFrame = CFrame.lookAt(elbow + dir * (length / 2 - 0.02), shoulder, F.UpVector)
	upperArm.Transparency = forearm.Transparency
	upperArm.LocalTransparencyModifier = forearm.LocalTransparencyModifier
end

-- Break-action load: re-aim the left forearm about the wrist toward camera-space `dir` (wrist -> elbow) by weight w,
-- turning the hand parts back the other way so the hand stays exactly where the pose put it (the wrist bends). About
-- the wrist, not the palm: turning about the palm swung the wrist end (+ watch) 0.05 into the stock.
-- w = 0 puts the hand back on its articulated base.
local function reachArm(w, dir)
	local m = arms.LeftArm
	local palm = handJoints.Palm
	if not (m and palm and palm.base) then
		return
	end
	if w <= 0.001 then
		for _, j in handJoints do
			if j.base then
				j.motor.C0 = j.base
			end
		end
		return
	end
	local forearm = m.Part1
	local F = m.Part0.CFrame * m.C0 * m.C1:Inverse()
	local palmAt = (palm.base * palm.motor.C1:Inverse()).Position
	local half = Vector3.new(0, 0, forearm.Size.Z / 2)
	local elbowAt = (half - palmAt).Magnitude > (-half - palmAt).Magnitude and half or -half
	local P = F:PointToWorldSpace(wristPivot or palmAt)
	local d = (F:PointToWorldSpace(elbowAt) - P).Unit
	local t = workspace.CurrentCamera.CFrame:VectorToWorldSpace(dir).Unit
	local axis = d:Cross(t)
	if axis.Magnitude < 1e-4 then
		return
	end
	local turn = CFrame.new(P) * CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(d:Dot(t), -1, 1)) * w) * CFrame.new(-P)
	m.C0 = m.Part0.CFrame:Inverse() * turn * F * m.C1
	local back = F:Inverse() * turn:Inverse() * F
	for _, j in handJoints do
		if j.base then
			j.motor.C0 = back * j.base
		end
	end
end

-- Kit parts keep their palette slot as attr Slot; weapon levels recolour the Furniture (or a modelled wood body).
local function camoParts(model)
	local list = {}
	for _, p in model:GetDescendants() do
		local slot = p:IsA("BasePart") and p:GetAttribute("Slot")
		if slot == "Furniture" or slot == "WalnutDark" then
			list[p] = p.Color
		end
	end
	return list
end

local names = {}
for name, c in Weapons do
	if type(c) == "table" and (c.Mag or name == "Knife") then
		table.insert(names, name)
	end
end
-- side-saddle shells (Shell<Part><i>): shrink each shell around its body centre, before the rig joins it
local function shrinkSaddle(model)
	for _, body in model:GetDescendants() do
		local i = body:IsA("BasePart") and body.Name:match("^ShellBody(%d)$")
		if i then
			local centre = body.Position
			for _, part in { "Body", "Brass", "Rim", "Crimp" } do
				local p = model:FindFirstChild("Shell" .. part .. i, true)
				if p then
					p.Size *= SADDLE_SCALE
					p.CFrame = CFrame.new(centre + (p.Position - centre) * SADDLE_SCALE) * p.CFrame.Rotation
				end
			end
		end
	end
	return model
end

for _, name in names do
	local model = ViewLight.lift(Models.weapon(name))
	if name == "Shotgun" then
		shrinkSaddle(model)
	end
	local gun = Rig.weapon(model, arms, HOLD[name])
	gun.name = name
	gun.feel = FEEL[name] or FEEL.Pistol
	local l = LEFT[name]
	gun.left = l and leftHold(gun, l.elbow, l.offset, l.roll, l.yaw, l.tilt) or nil
	if gun.left then
		-- reload targets for the left hand, from its handguard hold (grip space)
		local grip = gun.model:FindFirstChild("Grip", true)
		local mark = gun.model:FindFirstChild("LeftGrip", true)
		local function rel(part, drop)
			return part and grip.WorldCFrame:PointToObjectSpace(part.Position) - grip.WorldCFrame:PointToObjectSpace(mark.WorldPosition) + drop or Vector3.zero
		end
		local magPart = gun.model:FindFirstChild("Mag", true)
		local bolt = gun.model:FindFirstChild("Bolt", true)
		gun.toMag = rel(magPart, l.magDrop or Vector3.new(0, -0.06, 0))
		gun.toBolt = rel(bolt, Vector3.new(-0.02, -0.02, 0))
	end
	gun.camo = camoParts(gun.model)
	if gun.Bolt and Weapons[name].BoltAction then
		-- bolt-action: the handle turns about the bore line (through Muzzle, along gun Z) at the bolt's depth
		local frame, g = gun.Bolt.Part0.CFrame, gun.model:FindFirstChild("Grip", true).WorldCFrame
		local muzzle = gun.model:FindFirstChild("Muzzle", true)
		local boltPos = gun.Bolt.Part1.Position
		local bore = muzzle and muzzle.WorldPosition or boltPos
		local along = g.ZVector
		gun.boltAction = true
		gun.boltPivot = frame:PointToObjectSpace(bore + along * (boltPos - bore):Dot(along))
		gun.boltAxis = frame:VectorToObjectSpace(along)
	end
	if gun.Cylinder then
		-- revolver: the cylinder swings out about the crane (gun Z axis), the speed loader hides until the reload
		local frame, g = gun.Cylinder.Part0.CFrame, gun.model:FindFirstChild("Grip", true).WorldCFrame
		local crane = gun.model:FindFirstChild("Crane", true)
		gun.CylinderBase = gun.Cylinder.C0
		gun.craneAt = frame:PointToObjectSpace(crane and crane.WorldPosition or gun.Cylinder.Part1.Position)
		gun.craneAxis = frame:VectorToObjectSpace(g.LookVector)
		gun.boreBack = frame:VectorToObjectSpace(g.ZVector)
		gun.boreUp = frame:VectorToObjectSpace(g.YVector)
		gun.loaderParts = {}
		if gun.Loader then
			gun.LoaderBase = gun.Loader.C0
			for _, p in { gun.Loader.Part1, table.unpack(gun.Loader.Part1:GetDescendants()) } do
				if p:IsA("BasePart") then
					table.insert(gun.loaderParts, p)
					p.LocalTransparencyModifier = 1
				end
			end
		end
		gun.revolverArg = {}
	end
	if gun.Rings then
		-- wonder emitter rings: spin about the bore, kicked faster by each shot
		local frame, g = gun.Rings.Part0.CFrame, gun.model:FindFirstChild("Grip", true).WorldCFrame
		gun.RingsBase = gun.Rings.C0
		gun.ringAt = frame:PointToObjectSpace(gun.Rings.Part1.Position)
		gun.ringAxis = frame:VectorToObjectSpace(g.LookVector)
		gun.ringAngle = 0
	end
	if gun.Barrels then
		-- break-action: the barrels swing about the hinge pin (gun X), the shells slide along the bore in barrel space
		local g = gun.model:FindFirstChild("Grip", true).WorldCFrame
		local hinge = gun.model:FindFirstChild("Hinge", true).WorldPosition
		local frame = gun.Barrels.Part0.CFrame
		gun.hingeAt, gun.hingeAxis = frame:PointToObjectSpace(hinge), frame:VectorToObjectSpace(g.RightVector)
		gun.BarrelsBase = gun.Barrels.C0
		gun.shells = {}
		for _, n in { "Shell1", "Shell2" } do
			local m = gun[n]
			if m then
				local parts = {}
				for _, p in { m.Part1, table.unpack(m.Part1:GetDescendants()) } do
					if p:IsA("BasePart") then
						table.insert(parts, p)
					end
				end
				table.insert(gun.shells, { motor = m, base = m.C0, parts = parts, shown = true })
			end
		end
		gun.gripMark = gun.model:FindFirstChild("Grip", true)
		-- hammers (Hammer*Right / Hammer*Left parts) turn about their hub; the top lever (Lever*) about its pivot
		local h = gun.handle.CFrame
		local function turning(match, pivot, axis)
			local list = {}
			for _, p in gun.model:GetDescendants() do
				local m = p:IsA("BasePart") and match(p.Name) and p:FindFirstChildOfClass("Motor6D")
				if m and m.Part0 == gun.handle then
					table.insert(list, { motor = m, base = m.C0 })
				end
			end
			return #list > 0 and { parts = list, pivot = h:PointToObjectSpace(pivot.Position), axis = h:VectorToObjectSpace(axis), angle = 0, cocked = true } or nil
		end
		gun.hammers = {}
		for i, side in { "Right", "Left" } do -- Shell1 / the right barrel fires first
			local hub = gun.model:FindFirstChild("HammerHub" .. side, true)
			gun.hammers[i] = hub and turning(function(n)
				return n:match("^Hammer") ~= nil and n:find(side, 1, true) ~= nil
			end, hub, g.RightVector)
		end
		local leverPivot = gun.model:FindFirstChild("LeverPivot", true)
		gun.lever = leverPivot and turning(function(n)
			return n:match("^Lever") ~= nil
		end, leverPivot, g.UpVector)
		-- the pose works in grip space: where the fore-end hold goes at a given break, and where the shells go in
		local hingeG = g:PointToObjectSpace(hinge)
		local hand = g:PointToObjectSpace(gun.model:FindFirstChild("LeftGrip", true).WorldPosition)
		local function broken(open, point)
			return (CFrame.new(hingeG) * CFrame.Angles(-BREAK_ANGLE * open, 0, 0) * CFrame.new(-hingeG)):PointToWorldSpace(point)
		end
		local seat = {}
		for i, sh in gun.shells do
			seat[i] = broken(1, g:PointToObjectSpace(sh.motor.Part1.Position))
		end
		-- the held palm and the forearm axis (grip space): the palm turns over in place to load from the top
		local pivot, forearm = hand, Vector3.zAxis
		if gun.left and restHand then
			pivot, forearm = gun.left * restPalm, gun.left:VectorToWorldSpace(restHand - restElbow).Unit
		end
		gun.breakArg = {
			hand = hand,
			seat = seat,
			pivot = pivot,
			forearm = forearm,
			drop = Vector3.new(0, -(l and l.openDrop or 0), 0),
			-- the open bore's backward direction (grip space): fresh shells slide in along it
			boreBack = (CFrame.Angles(-BREAK_ANGLE, 0, 0) * Vector3.zAxis),
			foreAt = function(open)
				return broken(open, hand)
			end,
			keys = table.clone(Poses.BREAK),
		}
	end
	-- belt-fed: rounds Round<i>Case/Bullet + Link<i>, 1 = box end .. N = feed tray (their joints, rest C0s)
	if gun.model:FindFirstChild("Round1Case", true) then
		gun.belt = {}
		local i = 1
		while gun.model:FindFirstChild("Round" .. i .. "Case", true) do
			local links = {}
			for _, part in { "Round" .. i .. "Case", "Round" .. i .. "Bullet", "Link" .. i } do
				local p = gun.model:FindFirstChild(part, true)
				local joint = p and p:FindFirstChildOfClass("Motor6D")
				if joint then
					table.insert(links, { part = p, joint = joint, base = joint.C0 })
				end
			end
			gun.belt[i] = links
			i += 1
		end
	end
	for _, part in { "Bolt", "Pump" } do
		if gun[part] then
			gun[part .. "Base"] = gun[part].C0
		end
	end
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
		gun.line = line
		gun.ads = CFrame.new(0, 0, -gun.feel.sight) * line:Inverse()
		-- long guns: the stock (everything behind the rear sight) is drawn at the hip (more of it with a wider
		-- FOV), but a piece right in front of the eye (STOCK_EYE), or all of it while aimed, is hidden each frame.
		-- A drum/peep rear sight fades while aimed so you look through it at the front post.
		local grip = gun.model:FindFirstChild("Grip", true)
		local origin = grip and grip.WorldCFrame or gun.handle.CFrame
		gun.peep = {}
		gun.stock = LEFT[name] and {} or nil
		for _, p in gun.model:GetDescendants() do
			if p:IsA("BasePart") then
				local at = origin:PointToObjectSpace(p.Position)
				if p.Name:find("Aperture") then
					p.Transparency = 1 -- the hole you look through
				elseif p.Name:match("^RearSightDrum") or p.Name:match("^RearEar") or p.Name:match("^RearDrum") then
					table.insert(gun.peep, p)
				-- Stock* / pistol-grip wood by name too: the shotgun's StockGripNeck + GripBody sit just behind the
				-- rear sight, right under the eye in ADS
				elseif gun.stock and (at.Z > gun.sight.rear.Z + 0.04 or p.Name:match("^Stock") or p.Name:match("^GripBody")
					or p.Name:match("^Checker")) then
					table.insert(gun.stock, { part = p, at = at })
				end
			end
		end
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
local boltPullAt = -1
local loading = Spring.new(0, 9, 1)

local function paintLevel(gun)
	local level = Weapons.Levels[player:GetAttribute("Level_" .. gun.name) or 1]
	for p, base in gun.camo do
		p.Color = level and level.Camo or base
	end
end
for _, gun in weapons do
	if next(gun.camo) then
		paintLevel(gun)
		player:GetAttributeChangedSignal("Level_" .. gun.name):Connect(function()
			paintLevel(gun)
		end)
	end
end

-- Studio tuning: player attrs DevHip (CFrame), DevElbow / DevLeft (Vector3), DevRoll / DevYaw / DevTilt (deg), DevWrist / DevThumb
-- (Vector3 deg) and DevCurl (deg) override the held gun live; DevPoseU (0-1) freezes the current action there (captures,
-- clip sweeps); a break-action's DevLoadThumb (Vector3 deg) / DevLoadCurl (deg)
-- set its thumb + finger turn while it loads; DevBreakTilt (CFrame) and DevBreak_<key> (a Poses.BREAK key) retune the reload.
local dev = {}
if RunService:IsStudio() then
	local function refresh()
		local gun = current and weapons[current]
		dev.hip = player:GetAttribute("DevHip")
		dev.poseU = player:GetAttribute("DevPoseU")
		dev.loadThumb, dev.loadCurl = player:GetAttribute("DevLoadThumb"), player:GetAttribute("DevLoadCurl")
		if gun and gun.breakArg then
			gun.breakArg.tilt = player:GetAttribute("DevBreakTilt")
			for key, value in Poses.BREAK do
				gun.breakArg.keys[key] = player:GetAttribute("DevBreak_" .. key) or value
			end
		end
		local sight = player:GetAttribute("DevSight")
		if gun and gun.line and sight then
			gun.ads = CFrame.new(0, 0, -sight) * gun.line:Inverse()
		end
		local l = gun and LEFT[current]
		if l then
			gun.left = leftHold(gun, player:GetAttribute("DevElbow") or l.elbow, player:GetAttribute("DevLeft") or l.offset,
				player:GetAttribute("DevRoll") or l.roll, player:GetAttribute("DevYaw") or l.yaw, player:GetAttribute("DevTilt") or l.tilt)
			articulate(player:GetAttribute("DevWrist") or l.wrist, player:GetAttribute("DevCurl") or l.curl, player:GetAttribute("DevThumb") or l.thumb)
			gun.loadShown = nil -- a break-action mid-load re-applies its loading hand next frame
		end
	end
	for _, a in { "DevHip", "DevElbow", "DevLeft", "DevSight", "DevRoll", "DevYaw", "DevTilt", "DevWrist", "DevCurl", "DevThumb", "DevPoseU", "DevLoadThumb", "DevLoadCurl", "DevBreakTilt" } do
		player:GetAttributeChangedSignal(a):Connect(refresh)
	end
	for key in Poses.BREAK do
		player:GetAttributeChangedSignal("DevBreak_" .. key):Connect(refresh)
	end
end

local function still()
	return ID, ID, 0, false, false
end

local sway = Spring.new(Vector3.zero, 10, 0.75)
local kickPos = Spring.new(Vector3.zero, 20, 0.55)
local kickRot = Spring.new(Vector3.zero, 18, 0.5)
local bob = Spring.new(0, 8, 1)
local fall = Spring.new(0, 12, 0.45)
local strafe = Spring.new(Vector3.zero, 8, 0.8)
local bobT = 0
local lastCam
local wasGrounded = true

local setMagHidden, setFlash

local function swap(name)
	local old = current and weapons[current]
	if old then
		-- put the holstered gun back whole (mag in, no flash) before it leaves
		setMagHidden(old, false)
		setFlash(old, false)
		old.model.Parent = nil
	end
	current = name
	weapons[name].model.Parent = arms.model
	setFist(name == "Knife")
	local hide = LEFT_HIDE[name]
	for _, p in leftParts do
		p.LocalTransparencyModifier = hide and hide[p.Name] and 1 or 0
	end
	local l = LEFT[name]
	articulate(l and l.wrist, l and l.curl, l and l.thumb)
end

local function play(pose, dur, arg, done, cues)
	action = { pose = pose, start = os.clock(), dur = dur, arg = arg, done = done, cues = cues, cue = 1 }
end

function setMagHidden(gun, hidden)
	if hidden == magHiddenNow or not gun.magParts then
		return
	end
	magHiddenNow = hidden
	for p, t in gun.magParts do
		p.Transparency = hidden and 1 or t
	end
end

function setFlash(gun, on)
	if on == flashOn or not gun.flash then
		return
	end
	flashOn = on
	for _, p in gun.flash do
		p.Transparency = on and 0.05 or 1
	end
	ViewLight.flash(on and gun.muzzle.WorldCFrame * CFrame.new(0, 0, -0.4) or nil)
end

function Viewmodel.setShown(shown)
	arms.model.Parent = shown and workspace.CurrentCamera or nil
end

function Viewmodel.equip(name)
	quickBack = nil
	loading.target = 0
	swap(name)
	play(Poses.equip, weapons[name].left and 0.42 or 0.32)
	GunFX.equip(weapons[name])
end

-- true while the gun can't shoot yet (shotgun pumping)
function Viewmodel.busy()
	return action ~= nil and action.pose == Poses.pump
end

function Viewmodel.pump(dur)
	play(Poses.pump, dur, nil, nil, Poses.cues.pump)
end

-- shotgun shell-by-shell reload: tilt in, one shellIn per shell, tilt out
function Viewmodel.shellStart(dur)
	loading.target = 1
	play(still, dur)
end

function Viewmodel.shellIn(dur)
	loading.target = 1
	play(Poses.shellIn, dur, nil, nil, Poses.cues.shellIn)
end

function Viewmodel.shellEnd()
	loading.target = 0
end

function Viewmodel.fire(empty)
	shotAt = os.clock()
	slideLock = empty
	local gun = weapons[current]
	gun.feedAt = shotAt
	local recoil = (player:GetAttribute("RecoilMult") or 1) * (1 - 0.45 * Aim.amount()) * gun.feel.kick
	local p = gun.feel.punch or PUNCH
	kickPos:impulse(Vector3.new((math.random() - 0.5) * 0.3, p[1], p[2]) * recoil)
	kickRot:impulse(Vector3.new(p[3], (math.random() - 0.5) * 1.4, p[4] + (math.random() - 0.5) * 2) * recoil)
	GunFX.shot(gun)
	for _, hammer in gun.hammers or {} do
		if hammer.cocked then
			hammer.cocked = false -- the barrel that just fired
			break
		end
	end
	if gun.star then
		local k = gun.feel.flash
		gun.star.C0 = gun.starBase * CFrame.Angles(0, 0, math.random() * math.pi)
		gun.flash[1].Size = Vector3.new(0.08, 0.08, 0.2 + math.random() * 0.18) * k
		gun.flash[2].Size = Vector3.new(0.3, 0.05, 0.02) * k * (0.8 + math.random() * 0.4)
	end
	if gun.boltAction and not empty then
		gun.cycleAt = shotAt + 0.15
		task.delay(0.15, GunFX.cue, "BoltUp", gun)
		task.delay(0.15 + BOLT_CYCLE * 0.55, GunFX.cue, "BoltHome", gun)
	end
	if gun.Pump and not empty then
		task.delay(0.12, function()
			if current == gun.name then
				Viewmodel.pump(0.55)
			end
		end)
	end
end

-- a Charge gun winds up: its rings spin up and the charge whine plays
local chargeAt, chargeTime = -1, 0
function Viewmodel.charge(time)
	chargeAt, chargeTime = os.clock(), time
	GunFX.charge(weapons[current])
end

function Viewmodel.dry()
	kickPos:impulse(Vector3.new(0, 0, 0.8))
	GunFX.dry()
end

function Viewmodel.reload(dur, empty)
	slideLock = false
	local gun = weapons[current]
	if gun.breakArg then
		play(Poses.breakAction, dur, gun.breakArg, nil, gun.feel.cues)
		return
	end
	if gun.revolverArg then
		play(Poses.revolver, dur, gun.revolverArg, nil, Poses.cues.revolver)
		return
	end
	if gun.left and gun.toMag then
		local cues = empty and (gun.feel.emptyCues or Poses.cues.reloadLongEmpty) or (gun.feel.cues or Poses.cues.reloadLong)
		play(Poses.reloadLong, dur, { empty = empty, toMag = gun.toMag, toBolt = gun.toBolt }, nil, cues)
		return
	end
	local cues = gun.feel.cues or (empty and Poses.cues.reloadEmpty or Poses.cues.reload)
	play(Poses.reload, dur, empty, nil, cues)
end

function Viewmodel.stopReload()
	loading.target = 0
	if action and (action.pose == Poses.reload or action.pose == Poses.reloadLong or action.pose == Poses.breakAction
		or action.pose == Poses.revolver or action.pose == Poses.shellIn or action.pose == still) then
		slideLock = action.pose == Poses.reload and action.arg or false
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
	-- the shotgun stays on the sights while it pumps
	local free = action == nil or action.pose == Poses.pump
	local a = Aim.update(dt, gunNow.ads ~= nil and free and not Movement.sprinting())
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

	local grip, left, magY, magHidden, locked, pumpZ = ID, ID, 0, false, false, 0
	local low = 0 -- break-action reload: how far into its lowered, tipped-down screen pose (Poses.BREAK.low)
	if action then
		if dev.poseU then
			action.start = now - dev.poseU * action.dur
		end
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
				if cue[2] == "Slide" then
					boltPullAt = now
				end
				cue = action.cues[action.cue]
			end
			grip, left, magY, magHidden, locked, pumpZ = action.pose(u, action.arg)
			pumpZ = pumpZ or 0
			low = (action.arg and action.arg.lowAt) and action.arg.low or 0
		end
	end
	if current == "Knife" then
		left = LEFT_AWAY * left
	elseif gunNow.left then
		left = left * gunNow.left
	end
	local load = math.clamp(loading:update(dt), 0, 1)
	if load > 0.001 then
		grip = ID:Lerp(LOAD_TILT, load) * grip
	end

	local hip = dev.hip or HIP[current] or DEFAULT_HIP
	local hold = gunNow.ads and hip:Lerp(gunNow.ads, a) or hip
	hold = hold * ID:Lerp(SPRINT[current] or LONG_SPRINT, sprint) * ID:Lerp(CROUCH, Movement.crouch * (1 - a))
	local drop, tip = ID, ID
	if low > 0.001 then
		local at = action.arg.lowAt
		drop, tip = ID:Lerp(CFrame.new(at.Position), low), ID:Lerp(at.Rotation, low)
	end
	arms.root.CFrame = cam * move * breathe * swayCF * drop * hold * tip * kick * ELBOW * grip * ELBOW:Inverse() * arms.rootToGrip:Inverse()
	if arms.LeftArm then
		local g = arms.rootToGrip
		arms.LeftArm.C0 = g * left * g:Inverse() * arms.base.LeftArm
	end

	local gun = weapons[current]
	-- scoped in: the lens overlay is the view, the arms + gun get out of it
	local scoped = Scope.active()
	if scoped ~= arms.scoped then
		arms.scoped = scoped
		for _, p in arms.model:GetDescendants() do
			if p:IsA("BasePart") then
				p.LocalTransparencyModifier = scoped and 1 or 0
			end
		end
	end
	if gun.stock then
		-- aimed, the stock sits right under the eye and fills the bottom of the screen: hide it all
		local g = cam:ToObjectSpace(arms.root.CFrame * arms.rootToGrip)
		local aimed = a > 0.5
		for _, piece in gun.stock do
			local c = g:PointToWorldSpace(piece.at)
			local eye = c.Z > -STOCK_EYE.Z and math.abs(c.X) < STOCK_EYE.X and math.abs(c.Y) < STOCK_EYE.Y
			piece.part.LocalTransparencyModifier = (aimed or eye) and 1 or 0
		end
	end
	if gun.Slide then
		local t = now - shotAt
		local z = (slideLock or locked) and SLIDE_BACK or (t < 0.08 and SLIDE_BACK * (1 - t / 0.08) or 0)
		gun.Slide.C0 = gun.slideBase * CFrame.new(0, 0, z)
	end
	if gun.Bolt and gun.boltAction then
		-- bolt-action: after a shot the handle turns up about the bore, draws back, runs home and turns down
		local c = (now - (gun.cycleAt or -10)) / BOLT_CYCLE
		local lift = c >= 0 and c < 1 and window(c, 0, 0.15, 0.78, 0.92) or 0
		local back = c >= 0 and c < 1 and window(c, 0.15, 0.38, 0.52, 0.74) or 0
		gun.Bolt.C0 = CFrame.new(gun.boltPivot) * CFrame.fromAxisAngle(gun.boltAxis, BOLT_LIFT * lift) * CFrame.new(-gun.boltPivot)
			* CFrame.new(gun.boltAxis * BOLT_TRAVEL * back) * gun.BoltBase
	elseif gun.Bolt then
		local t, pull = now - shotAt, now - boltPullAt
		local z = t < 0.06 and BOLT_KICK * (1 - t / 0.06) or 0
		z = math.max(z, pull < 0.3 and BOLT_PULL * math.sin(math.pi * pull / 0.3) or 0)
		gun.Bolt.C0 = gun.BoltBase * CFrame.new(0, 0, z)
	end
	if gun.belt then
		-- each shot pulls the belt one link toward the tray, then it snaps back (rounds look alike);
		-- with fewer rounds left than the belt shows, it shortens from the box end
		local belt, n = gun.belt, #gun.belt
		local f = math.clamp((now - (gun.feedAt or -1)) / FEED_TIME, 0, 1)
		if f < 1 or gun.feeding then
			gun.feeding = f < 1
			local e = f * f * (3 - 2 * f)
			for i, links in belt do
				for k, l in links do
					local nextLink = belt[i + 1] and belt[i + 1][k]
					local goal = nextLink and nextLink.base or l.base * belt[i - 1][k].base:Inverse() * l.base
					l.joint.C0 = f < 1 and l.base:Lerp(goal, e) or l.base
				end
			end
		end
		local shown = math.min(player:GetAttribute("Mag") or n, n)
		if shown ~= gun.beltShown then
			gun.beltShown = shown
			for i, links in belt do
				for _, l in links do
					l.part.LocalTransparencyModifier = i <= n - shown and 1 or 0
				end
			end
		end
	end
	if gun.Pump then
		gun.Pump.C0 = gun.PumpBase * CFrame.new(0, 0, pumpZ)
	end
	if gun.Cylinder then
		local arg = action and action.pose == Poses.revolver and action.arg
		local swing = arg and arg.swing or 0
		gun.Cylinder.C0 = CFrame.new(gun.craneAt) * CFrame.fromAxisAngle(gun.craneAxis, CYLINDER_SWING * swing) * CFrame.new(-gun.craneAt)
			* CFrame.new(gun.boreBack * -0.04 * (arg and arg.eject or 0)) * gun.CylinderBase
		if gun.Loader then
			local shown = arg and arg.loader == 1
			local off = arg and arg.loaderOffset or Vector3.zero
			gun.Loader.C0 = CFrame.new(gun.boreUp * off.Y + gun.boreBack * off.Z) * gun.LoaderBase
			if shown ~= gun.loaderShown then
				gun.loaderShown = shown
				for _, p in gun.loaderParts do
					p.LocalTransparencyModifier = shown and 0 or 1
				end
			end
		end
	end
	if gun.Rings then
		local winding = now - chargeAt < chargeTime and (now - chargeAt) / chargeTime or 0
		gun.ringAngle += dt * (2 + 16 * math.exp(-(now - shotAt) * 3) + 24 * winding)
		gun.Rings.C0 = CFrame.new(gun.ringAt) * CFrame.fromAxisAngle(gun.ringAxis, gun.ringAngle) * CFrame.new(-gun.ringAt) * gun.RingsBase
	end
	if gun.Barrels then
		local arg = action and action.pose == Poses.breakAction and action.arg
		local open = arg and arg.open or 0
		-- the thumb turns onto the shell rims while the hand loads the breech
		local l = LEFT[current]
		local load = arg and arg.load or 0
		if l and l.loadThumb and load ~= gun.loadShown then
			gun.loadShown = load
			local thumb, curl = dev.loadThumb or l.loadThumb, dev.loadCurl or l.loadCurl or 0
			articulate(l.wrist, (l.curl or 0) + curl * load, (l.thumb or Vector3.zero) + thumb * load)
		end
		-- the loading forearm comes in from the left (re-aimed about the palm, hand held in place)
		local reach = arg and arg.reach or 0
		if reach > 0.001 or gun.reached then
			reachArm(reach, arg and arg.reachDir)
			gun.reached = reach > 0.001
		end
		gun.Barrels.C0 = CFrame.new(gun.hingeAt) * CFrame.fromAxisAngle(gun.hingeAxis, -BREAK_ANGLE * open) * CFrame.new(-gun.hingeAt) * gun.BarrelsBase
		-- shells only show while the action is open (closed, their rims peeked over the receiver in ADS): the old hulls
		-- until they fly, the fresh ones from when the hand brings them up; shellAt (grip space) -> barrel space
		local shown = arg ~= nil and open > 0.02 and (arg.old or arg.fresh)
		local toBarrel = gun.Barrels.Part1.CFrame:ToObjectSpace(gun.gripMark.WorldCFrame)
		for i, sh in gun.shells do
			local at = shown and arg.shellAt[i] or Vector3.zero
			sh.motor.C0 = CFrame.new(toBarrel:VectorToWorldSpace(at)) * sh.base
			if sh.shown ~= shown then
				sh.shown = shown
				for _, p in sh.parts do
					p.LocalTransparencyModifier = shown and 0 or 1
				end
			end
		end
		-- hammers: each falls when its barrel fires (Viewmodel.fire), both cock as the action breaks open; a hammer
		-- drops in one frame, cocking takes a moment. The lever is thumbed over while the action is open.
		for _, hammer in gun.hammers do
			if arg and open > 0.5 then
				hammer.cocked = true
			end
			hammer.angle = hammer.cocked and math.max(hammer.angle - dt * 10, 0) or 1
			turn(hammer, HAMMER_FALL * hammer.angle)
		end
		if gun.lever then
			turn(gun.lever, LEVER_SWING * (arg and arg.lever or 0))
		end
	end
	if gun.Mag then
		gun.Mag.C0 = gun.magBase * CFrame.new(0, magY, 0)
		setMagHidden(gun, magHidden)
	end
	setFlash(gun, now - shotAt < 0.045)
	if gun.sightTip then
		gun.sightTip.Transparency = 0.45 * (1 - a)
	end
	local aimed = a > 0.6
	if gun.peep and aimed ~= gun.peeping then
		gun.peeping = aimed
		for _, p in gun.peep do
			p.LocalTransparencyModifier = aimed and 1 or 0
		end
	end
	placeUpperArm(workspace.CurrentCamera.CFrame) -- last: after every change to the left arm this frame
end

RunService:BindToRenderStep("Viewmodel", Enum.RenderPriority.Camera.Value + 2, update)

return Viewmodel
