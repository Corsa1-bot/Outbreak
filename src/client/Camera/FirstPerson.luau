-- First-person lock while playing, plus camera kick/shake applied on top of the default camera.
-- Pitch/yaw are applied as per-frame deltas (the default camera keeps them, so the spring
-- moves the view and brings it back); roll is applied absolutely because it never persists.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Spring = require(ReplicatedStorage.Shared.Modules.Spring)
local Aim = require(script.Parent.Parent.Combat.Aim)

local player = Players.LocalPlayer
local FOV = 80

local FirstPerson = {}

local kick = Spring.new(Vector3.zero, 16, 0.6)
local applied = Vector3.zero
local climb = 0

local function sync()
	local inMenu = player:GetAttribute("InMenu") == true
	player.CameraMode = inMenu and Enum.CameraMode.Classic or Enum.CameraMode.LockFirstPerson
	UserInputService.MouseIconEnabled = inMenu or player:GetAttribute("Choosing") == true
	workspace.CurrentCamera.FieldOfView = inMenu and 70 or FOV
end
player:GetAttributeChangedSignal("InMenu"):Connect(sync)
-- upgrade cards: free + show the mouse while choosing, lock it again after
player:GetAttributeChangedSignal("Choosing"):Connect(sync)
sync()

-- Roughly the peak offset in degrees. pitch > 0 looks up, yaw > 0 turns left, roll tilts.
-- (an impulse of 2 * speed gives a peak of about 1 with damping 0.6)
function FirstPerson.kick(pitch, yaw, roll)
	local v = Vector3.new(math.rad(pitch), math.rad(yaw), math.rad(roll or 0))
	kick:impulse(v * 2 * kick.speed)
end

-- Permanent upward drift (degrees), e.g. recoil climb.
function FirstPerson.climb(pitch)
	climb += math.rad(pitch)
end

RunService:BindToRenderStep("CameraKick", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local p = kick:update(dt)
	local d = p - applied
	applied = p
	if player:GetAttribute("InMenu") then
		climb = 0
		return
	end
	if player:GetAttribute("Choosing") then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	end
	local camera = workspace.CurrentCamera
	camera.CFrame *= CFrame.Angles(d.X + climb, d.Y, 0) * CFrame.Angles(0, 0, p.Z)
	climb = 0
	-- aim zoom: narrow the view by the sight's magnification, blended by aim amount
	local zoomed = 2 * math.deg(math.atan(math.tan(math.rad(FOV / 2)) / Aim.zoom()))
	camera.FieldOfView = FOV + (zoomed - FOV) * Aim.amount()
end)

return FirstPerson
