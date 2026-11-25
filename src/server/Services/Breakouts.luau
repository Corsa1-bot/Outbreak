-- Breakout spawns (Config/Breakouts): parts in Level1.Spawns with attrs Zone, Breakout (kind). Clients play the dust and
-- debris when a part's Burst attr changes (client/World/Breakouts).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config.Breakouts)
local Unlocks = require(script.Parent.Unlocks)
local Physics = require(script.Parent.Physics)

local Breakouts = {}
local opens = {}

function Breakouts.active(spot: BasePart): boolean
	for _, zone in opens[spot] or {} do
		if Unlocks.isOpen(zone) then
			return true
		end
	end
	return false
end

-- Brings an already-parented zombie in through `spot`. Yields until it is standing (or gone).
function Breakouts.enter(spot: BasePart, zombie: Model, root: BasePart, anim, height: number)
	local up = spot:GetAttribute("Breakout") == "Crack"
	local ceiling = spot:GetAttribute("Ceiling")
	local stand = spot.CFrame + Vector3.new(0, height, 0)
	Physics.set(zombie, "Climbing")
	root.Anchored = true
	root.CFrame = up and stand - Vector3.new(0, 7, 0) or spot.CFrame + Vector3.new(0, ceiling + 4, 0)
	anim:climb(true)
	spot:SetAttribute("Burst", workspace:GetServerTimeNow())
	task.wait(Config.Warn)
	if not root.Parent then
		return
	end
	local goal = up and stand or spot.CFrame + Vector3.new(0, ceiling - 3.5, 0)
	local info = TweenInfo.new(up and Config.Rise or 0.35, Enum.EasingStyle.Quad, up and Enum.EasingDirection.Out or Enum.EasingDirection.In)
	local tw = TweenService:Create(root, info, { CFrame = goal })
	tw:Play()
	tw.Completed:Wait()
	anim:climb(false)
	if root.Parent then
		root.Anchored = false -- from a ceiling: drops the rest of the way
		Physics.set(zombie, "Zombies")
	end
end

function Breakouts.start()
	local level = workspace.Map.Level1
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { level.Structure }
	for i, s in Config.Spots do
		local mid = Vector3.new(s.X, 5, s.Z)
		local floor = workspace:Raycast(mid, Vector3.new(0, -12, 0), params)
		local roof = workspace:Raycast(mid, Vector3.new(0, 40, 0), params)
		local y = floor and floor.Position.Y or 0
		local part = Instance.new("Part")
		part.Name = "Breakout_" .. i
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.Transparency = true, false, false, false, 1
		part.Size = Vector3.new(2, 0.2, 2)
		part.CFrame = CFrame.new(s.X, y, s.Z) * CFrame.Angles(0, math.rad(s.Yaw), 0)
		part:SetAttribute("Zone", s.Zone)
		part:SetAttribute("Breakout", s.Kind)
		part:SetAttribute("Ceiling", (roof and roof.Position.Y or 12) - y)
		opens[part] = s.Opens
		part.Parent = level.Spawns
	end
end

return Breakouts
