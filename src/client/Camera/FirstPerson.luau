-- First-person lock while playing, plus camera kick/shake applied on top of the default camera.
-- Pitch/yaw are applied as per-frame deltas (the default camera keeps them, so the spring
-- moves the view and brings it back); roll is applied absolutely because it never persists.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Spring = require(ReplicatedStorage.Shared.Modules.Spring)
local Aim = require(script.Parent.Parent.Combat.Aim)
local Settings = require(script.Parent.Parent.Settings)

local player = Players.LocalPlayer
local MAX_PITCH = math.rad(80)

-- extraFov (deg, added to the FOV) and extraRoll (rad, absolute tilt) are driven every frame by Combat/Ability (the
-- slide's lean and speed push, the dash's punch)
-- extraPitch (rad, down < 0): the ground slam pulls the view down at the floor it hits. Render-only: added after the
-- camera has updated and taken off again before it updates next frame, so the camera never keeps any of it (as a
-- per-frame change like the kicks, a 38 deg dip came back ~20 deg off: the camera doesn't hand big pitch moves back)
-- bob (Camera/SprintCam, the sprint head bob): pos = camera-space studs, rot = (pitch, yaw, roll) rad, fov = deg.
-- Render-only like extraPitch: drawn last and taken off before the camera updates, so it never steers the aim.
local FirstPerson = {
	extraFov = 0, extraRoll = 0, extraPitch = 0,
	bossFov = 0, -- (deg) boss blasts punch the FOV (Boss/Kit.fov); Ability owns extraFov every frame
	bob = { pos = Vector3.zero, rot = Vector3.zero, fov = 0 },
}

local kick = Spring.new(Vector3.zero, 16, 0.6)
local applied = Vector3.zero
local climb = 0
local lastPitch

-- the mouse is free while choosing upgrades, in the settings panel, or voting ESCAPE / ENDLESS (UI/EndChoice InVote)
local function mouseFree()
	return player:GetAttribute("Choosing") == true or player:GetAttribute("InSettings") == true
		or player:GetAttribute("InResults") == true or player:GetAttribute("InAdmin") == true
		or player:GetAttribute("InGunsmith") == true or player:GetAttribute("InVote") == true
		or player:GetAttribute("InRevive") == true -- (UI/ReviveOffer: its buttons are up)
		or player:GetAttribute("InCard") == true -- (World/EvacCutscene: the ESCAPED card's SKIP)
end

local function sync()
	local inMenu = player:GetAttribute("InMenu") == true
	player.CameraMode = inMenu and Enum.CameraMode.Classic or Enum.CameraMode.LockFirstPerson
	UserInputService.MouseIconEnabled = inMenu or mouseFree()
	workspace.CurrentCamera.FieldOfView = inMenu and 70 or Settings.get("Fov")
end
for _, name in { "InMenu", "Choosing", "InSettings", "InResults", "InAdmin", "InGunsmith", "InVote", "InRevive", "InCard" } do
	player:GetAttributeChangedSignal(name):Connect(sync)
end
sync()

-- Roughly the peak offset in degrees. pitch > 0 looks up, yaw > 0 turns left, roll tilts.
-- (an impulse of 2 * speed gives a peak of about 1 with damping 0.6)
function FirstPerson.kick(pitch, yaw, roll)
	local v = Vector3.new(math.rad(pitch), math.rad(yaw), math.rad(roll or 0)) * Settings.get("Shake")
	kick:impulse(v * 2 * kick.speed)
end

-- A keyed offset played over `duration` s (melee swings: Combat/MeleeCam): sampler(u) -> Vector3 degrees (pitch, yaw,
-- roll) on top of the kick spring, applied the same way (pitch / yaw as deltas, so the view returns when it ends at 0).
-- A new path replaces the old one where it stands (the old one's offset blends out over 0.12 s).
local path, pathT0, pathDur, pathFrom, pathLast = nil, 0, 1, Vector3.zero, Vector3.zero
function FirstPerson.path(sampler, duration: number)
	pathFrom = pathLast
	path, pathT0, pathDur = sampler, os.clock(), math.max(duration, 0.05)
end

local function pathOffset(): Vector3
	if not path then
		pathLast = pathLast * 0.8 -- an interrupted path settles back
		return pathLast
	end
	local t = os.clock() - pathT0
	local u = t / pathDur
	if u >= 1 then
		path = nil
		pathLast = Vector3.zero
		return pathLast
	end
	local v = path(u) * math.rad(1) * Settings.get("Shake")
	local blend = math.clamp(t / 0.12, 0, 1)
	pathLast = pathFrom:Lerp(v, blend) -- (a fresh swing starts where the last one was)
	return pathLast
end

-- Permanent upward drift (degrees), e.g. recoil climb.
function FirstPerson.climb(pitch)
	climb += math.rad(pitch)
end

local appliedPitch = 0
local appliedBob = CFrame.identity
RunService:BindToRenderStep("CameraPitchUndo", Enum.RenderPriority.Camera.Value - 1, function()
	if appliedBob ~= CFrame.identity then
		workspace.CurrentCamera.CFrame *= appliedBob:Inverse()
		appliedBob = CFrame.identity
	end
	if appliedPitch ~= 0 then
		workspace.CurrentCamera.CFrame *= CFrame.Angles(-appliedPitch, 0, 0)
		appliedPitch = 0
	end
end)
RunService:BindToRenderStep("CameraKick", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local p = kick:update(dt) + pathOffset()
	local d = p - applied
	applied = p
	-- sensitivity: hip x the ADS multiplier, blended by aim amount
	UserInputService.MouseDeltaSensitivity = Settings.get("Sens") * (1 + (Settings.get("AdsSens") - 1) * Aim.amount())
	-- menu / results / settings / upgrade pick: the mouse is always free and visible, every frame
	-- (the first-person lock or a scripted camera can leave it locked otherwise)
	local inMenu = player:GetAttribute("InMenu") == true
	if inMenu or mouseFree() then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		UserInputService.MouseIconEnabled = true
	end
	-- CamOverride: the death screen drives the camera (spectate / results orbit)
	if inMenu or player:GetAttribute("CamOverride") then
		climb, lastPitch, path, appliedPitch, appliedBob = 0, nil, nil, 0, CFrame.identity
		return
	end
	local camera = workspace.CurrentCamera
	-- invert Y: undo the default camera's pitch change since last frame and apply it the other way
	local extra = 0
	local pitch = math.asin(math.clamp(camera.CFrame.LookVector.Y, -1, 1))
	if Settings.get("InvertY") and lastPitch and math.abs(pitch - lastPitch) < 0.5 then
		local target = math.clamp(lastPitch - (pitch - lastPitch), -MAX_PITCH, MAX_PITCH)
		extra = target - pitch
	end
	camera.CFrame *= CFrame.Angles(d.X + climb + extra, d.Y, 0) * CFrame.Angles(0, 0, p.Z + FirstPerson.extraRoll * Settings.get("Shake"))
	lastPitch = math.asin(math.clamp(camera.CFrame.LookVector.Y, -1, 1))
	if FirstPerson.extraPitch ~= 0 then
		appliedPitch = FirstPerson.extraPitch
		camera.CFrame *= CFrame.Angles(appliedPitch, 0, 0)
	end
	local bob = FirstPerson.bob
	if bob.pos ~= Vector3.zero or bob.rot ~= Vector3.zero then
		appliedBob = CFrame.new(bob.pos) * CFrame.Angles(bob.rot.X, bob.rot.Y, bob.rot.Z)
		camera.CFrame *= appliedBob
	end
	climb = 0
	-- aim zoom: narrow the view by the sight's magnification, blended by aim amount
	local fov = Settings.get("Fov")
	local zoomed = 2 * math.deg(math.atan(math.tan(math.rad(fov / 2)) / Aim.zoom()))
	camera.FieldOfView = fov + (zoomed - fov) * Aim.amount() + FirstPerson.extraFov + FirstPerson.bossFov + bob.fov
end)

return FirstPerson
