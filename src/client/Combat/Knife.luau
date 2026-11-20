-- Knife: slash with a short lunge toward the zombie in front, then a sphere cast -> Knife remote.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local cfg = require(ReplicatedStorage.Shared.Config.Weapons).Knife
local Net = require(script.Parent.Parent.Net)
local Viewmodel = require(script.Parent.Viewmodel)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Fx = require(script.Parent.Parent.FX.Fx)
local Impact = require(script.Parent.Parent.FX.Impact)

local player = Players.LocalPlayer
local STOP_SHORT = 2.5

local Knife = {}
local last = -math.huge

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local function target(root)
	local folder = workspace:FindFirstChild("Zombies")
	if not folder then
		return nil
	end
	local look = workspace.CurrentCamera.CFrame.LookVector
	local best, bestDist = nil, cfg.Range
	for _, zombie in folder:GetChildren() do
		local humanoid = zombie:FindFirstChildOfClass("Humanoid")
		local part = zombie:FindFirstChild("HumanoidRootPart")
		if humanoid and humanoid.Health > 0 and part then
			local offset = part.Position - root.Position
			local dist = offset.Magnitude
			if dist < bestDist and offset.Unit:Dot(look) > 0.55 then
				best, bestDist = part, dist
			end
		end
	end
	return best
end

local function lunge(root, goal)
	local flat = (goal.Position - root.Position) * Vector3.new(1, 0, 1)
	local distance = math.min(cfg.Lunge, flat.Magnitude - STOP_SHORT)
	if distance <= 0.05 then
		return
	end
	local dir = flat.Unit
	params.FilterDescendantsInstances = { player.Character, workspace.CurrentCamera, Fx.folder, workspace:FindFirstChild("Zombies") }
	local wall = workspace:Raycast(root.Position, dir * (distance + 1), params)
	if wall then
		distance = math.min(distance, wall.Distance - 1)
	end
	if distance <= 0.05 then
		return
	end
	local moved = 0
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		local step = math.min(distance - moved, distance * dt / 0.1)
		moved += step
		if root.Parent then
			root.CFrame += dir * step
		end
		if moved >= distance - 1e-3 or not root.Parent then
			conn:Disconnect()
		end
	end)
end

function Knife.slash()
	local now = os.clock()
	if now - last < cfg.Cooldown then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	last = now
	Viewmodel.slash(cfg.Swing)
	FirstPerson.kick(-0.8, 1.6, -1.5)

	local goal = target(root)
	if goal then
		lunge(root, goal)
	end

	task.delay(cfg.HitDelay, function()
		local cam = workspace.CurrentCamera.CFrame
		params.FilterDescendantsInstances = { player.Character, workspace.CurrentCamera, Fx.folder }
		local result = workspace:Spherecast(cam.Position, 0.9, cam.LookVector * cfg.Range, params)
		local hit = result and result.Instance or (goal and goal.Parent and goal)
		local pos = result and result.Position or (hit and hit.Position)
		Net.fire("Knife", hit, pos)
		if result then
			Impact.hit(result, true)
			FirstPerson.kick(-0.6, 0.8, 0)
		end
	end)
end

return Knife
