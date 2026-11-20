-- One zombie's mind: walk to its window, tear the planks off, climb in, then hunt the nearest survivor.
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config.Zombies)
local Services = script.Parent.Parent.Services
local Survivors = require(Services.Survivors)
local Windows = require(Services.Windows)
local Physics = require(Services.Physics)

local TICK = 0.2
local HIT_DELAY = 0.3

local Brain = {}

local function flat(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

local function nearest(from: Vector3)
	local best, bestRoot, bestDist = nil, nil, math.huge
	for _, p in Survivors.list() do
		local _, root = Survivors.standing(p) -- downed players are left alone
		if root then
			-- flat distance; height gaps count double so nobody gets clawed through a floor
			local dy = math.abs(root.Position.Y - from.Y)
			local d = flat(root.Position, from) + math.max(0, dy - 3) * 2
			if d < bestDist then
				best, bestRoot, bestDist = p, root, d
			end
		end
	end
	return best, bestRoot, bestDist
end

-- Walkable straight line? Checked at body width so zombies don't clip door corners.
local function clearLine(from: Vector3, to: Vector3, ignore: { Instance }): boolean
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	local side = (to - from) * Vector3.new(1, 0, 1)
	if side.Magnitude < 0.1 then
		return true
	end
	side = side.Unit:Cross(Vector3.yAxis) * 1.6
	for _, offset in { Vector3.zero, side, -side } do
		if workspace:Raycast(from + offset, to - from, params) then
			return false
		end
	end
	return true
end

local function vault(zombie: Model, root: BasePart, w, anim)
	w.climbing = true
	Physics.set(zombie, "Climbing")
	root.Anchored = true
	anim:climb(true)
	local mid = (w.outside.Position + w.inside.Position) / 2
	local lift = Vector3.new(0, 2.6, 0)
	local facing = w.inside.LookVector
	local over = CFrame.lookAt(mid + lift, mid + lift + facing)
	local down = CFrame.lookAt(w.inside.Position + Vector3.new(0, root.Position.Y - w.inside.Position.Y, 0), w.inside.Position + facing * 5)
	local up = TweenService:Create(root, TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { CFrame = over })
	up:Play()
	up.Completed:Wait()
	local drop = TweenService:Create(root, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = down })
	drop:Play()
	drop.Completed:Wait()
	anim:climb(false)
	if root.Parent then
		root.Anchored = false
		Physics.set(zombie, "Zombies")
	end
	w.climbing = false
end

local function swing(zombie: Model, root: BasePart, anim, damage: number, reach: number)
	anim:attack()
	task.delay(HIT_DELAY, function()
		if zombie:FindFirstChildOfClass("Humanoid").Health <= 0 then
			return
		end
		local player, target, dist = nearest(root.Position)
		if player and dist <= reach + 1 then
			Survivors.hurt(player, damage, root.Position)
		end
	end)
end

-- stats = { damage, tearTime }
function Brain.run(zombie: Model, w, stats, anim)
	local hum = zombie:FindFirstChildOfClass("Humanoid")
	local root = zombie:FindFirstChild("HumanoidRootPart")
	local state = w and "Approach" or "Chase" -- ground spawns come straight for you
	local lastSwing, lastPath = 0, 0
	local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = false })
	local waypoints, index = nil, 0
	-- each zombie closes in from its own side so a crowd surrounds you instead of stacking
	local angle = math.random() * math.pi * 2
	local slot = Vector3.new(math.cos(angle), 0, math.sin(angle)) * 2.4
	local lastPos, lastMoved = root.Position, os.clock()

	while zombie.Parent and hum.Health > 0 do
		local now = os.clock()
		if zombie:GetAttribute("Crawler") and not anim.crawling then
			anim:crawl()
			hum.HipHeight = 0
			hum.WalkSpeed = Config.Speeds.Crawl
			stats.damage = Config.CrawlerDamage
		end

		zombie:SetAttribute("State", state)
		if (root.Position - lastPos).Magnitude > 1 then
			lastPos, lastMoved = root.Position, now
		end
		local stuck = state == "Chase" and now - lastMoved > 2.5

		local player, target, dist = nearest(root.Position)
		local reach = Config.AttackRange * (zombie.Name == "Brute" and 1.3 or 1)
		if target and dist <= reach and now - lastSwing >= Config.AttackCooldown and not root.Anchored then
			lastSwing = now
			hum:MoveTo(root.Position)
			swing(zombie, root, anim, stats.damage, reach)
		elseif state == "Approach" then
			hum:MoveTo(w.outside.Position)
			if flat(root.Position, w.outside.Position) < 2.5 then
				state = "Tear"
			end
		elseif state == "Tear" then
			root.CFrame = CFrame.lookAt(root.Position, root.Position + w.outside.LookVector * Vector3.new(1, 0, 1))
			if w.count > 0 then
				if now - lastSwing >= stats.tearTime then
					lastSwing = now
					anim:attack()
					task.delay(HIT_DELAY, function()
						if hum.Health > 0 then
							Windows.tear(w)
						end
					end)
				end
			elseif not w.climbing then
				vault(zombie, root, w, anim)
				state = "Chase"
			end
		elseif state == "Chase" and target and dist <= reach * 0.8 then
			hum:MoveTo(root.Position)
			root.CFrame = CFrame.lookAt(root.Position, Vector3.new(target.Position.X, root.Position.Y, target.Position.Z))
		elseif state == "Chase" and target then
			local goal = target.Position + (dist > 8 and Vector3.zero or slot)
			if stuck then
				-- wedged on something: fresh path next, and a side-step to get loose
				waypoints, lastMoved = nil, now
				hum:MoveTo(root.Position + Vector3.new(math.random(-4, 4), 0, math.random(-4, 4)))
			elseif clearLine(root.Position, goal, { zombie, workspace.Zombies, target.Parent, workspace:FindFirstChild("Gibs"), workspace.Map.Level1.PlayerWalls }) then
				waypoints = nil
				hum:MoveTo(goal)
			else
				if not waypoints or now - lastPath > 1 then
					lastPath = now
					local ok = pcall(path.ComputeAsync, path, root.Position, goal)
					waypoints = ok and path.Status == Enum.PathStatus.Success and path:GetWaypoints() or nil
					index = 2
				end
				local wp = waypoints and waypoints[index]
				if wp then
					hum:MoveTo(wp.Position)
					if flat(root.Position, wp.Position) < 2.5 then
						index += 1
					end
				else
					hum:MoveTo(goal)
				end
			end
		end
		task.wait(TICK)
	end
end

return Brain
