-- Light motion blur: a BlurEffect that swells on fast camera turns and pulses on each shot.
-- Off with the MotionBlur setting and in performance mode.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local Settings = require(script.Parent.Parent.Settings)
local Quality = require(script.Parent.Quality)

local player = Players.LocalPlayer
local MAX = 5

local MotionBlur = {}

local blur = Instance.new("BlurEffect")
blur.Name = "MotionBlur"
blur.Size = 0
blur.Parent = Lighting

local pulse = 0
local level = 0
local lastLook

function MotionBlur.pulse(amount)
	pulse = math.min(pulse + amount, 2)
end

RunService.RenderStepped:Connect(function(dt)
	if not Settings.get("MotionBlur") or Quality.perf() or player:GetAttribute("InMenu") then -- (off in performance mode)
		blur.Size, level, pulse, lastLook = 0, 0, 0, nil
		return
	end
	local look = workspace.CurrentCamera.CFrame.LookVector
	local turn = 0
	if lastLook and dt > 0 then
		turn = math.acos(math.clamp(look:Dot(lastLook), -1, 1)) / dt
	end
	lastLook = look
	-- only fast flicks blur (above ~3 rad/s)
	local target = math.clamp((turn - 3) * 0.6, 0, MAX - 1) + pulse
	level += (target - level) * math.min(dt * 18, 1)
	pulse = math.max(0, pulse - dt * 10)
	local size = math.floor(level * 4 + 0.5) / 4
	if blur.Size ~= size then
		blur.Size = size
	end
end)

return MotionBlur
