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
	if math.abs(to.Y - from.Y) > 4 then
		return false -- another floor (motel gallery, stairs): only a path gets there
	end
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
	w.climbStarted = os.clock() -- a vault that never finished (zombie removed mid-climb) frees the window after 4 s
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
		local hum = zombie:FindFirstChildOfClass("Humanoid")
		if not zombie.Parent or not hum or hum.Health <= 0 then
			return
		end
		local player, target, dist = nearest(root.Position)
		if player and dist <= reach + 1 then
			Survivors.hurt(player, damage, root.Position)
		end
	end)
end

-- Gets a zombie to a point: straight line when it's clear (body width), else a path that is re-planned
-- every second or when the goal moves. Returns nothing; the caller watches progress.
local function mover(hum: Humanoid, root: BasePart)
	local path = PathfindingService:CreatePath({ AgentRadius = 1.8, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 3 })
	local m = { waypoints = nil, index = 0, planned = 0, goal = nil }
	function m.reset()
		m.waypoints = nil
	end
	function m.go(goal: Vector3, ignore, now: number)
		if clearLine(root.Position, goal, ignore) then
			m.waypoints = nil
			hum:MoveTo(goal)
			return
		end
		if not m.waypoints or now - m.planned > 1 or (goal - m.goal).Magnitude > 4 then
			m.planned, m.goal = now, goal
			local ok = pcall(path.ComputeAsync, path, root.Position, goal)
			m.waypoints = ok and path.Status == Enum.PathStatus.Success and path:GetWaypoints() or nil
			m.index = 2
		end
		local wp = m.waypoints and m.waypoints[m.index]
		while wp and flat(root.Position, wp.Position) < 2 do
			m.index += 1
			wp = m.waypoints[m.index]
		end
		hum:MoveTo(wp and wp.Position or goal)
	end
	return m
end

-- shared with the boss brain
Brain.flat = flat
Brain.nearest = nearest
Brain.clearLine = clearLine
Brain.mover = mover

-- stats = { damage, tearTime, crawlSpeed?, crawlDamage?, relocate = function() -> spawnCFrame, window? }
function Brain.run(zombie: Model, w, stats, anim)
	local hum = zombie:FindFirstChildOfClass("Humanoid")
	local root = zombie:FindFirstChild("HumanoidRootPart")
	local state = w and "Approach" or "Chase" -- ground spawns come straight for you
	local lastSwing = 0
	local move = mover(hum, root)
	-- each zombie closes in from its own side so a crowd surrounds you instead of stacking
	local angle = math.random() * math.pi * 2
	local slot = Vector3.new(math.cos(angle), 0, math.sin(angle)) * 2.4
	local lastPos, lastMoved = root.Position, os.clock()
	local lastStep = 0
	local farSince = nil -- when this zombie first got > 120 studs from every player (leash)

	local function relocate(now: number)
		local cf, window = stats.relocate()
		root.CFrame = cf
		root.AssemblyLinearVelocity = Vector3.zero
		w, state = window, window and "Approach" or "Chase"
		move.reset()
		lastPos, lastMoved = root.Position, now
	end

	while zombie.Parent and hum.Health > 0 do
		local now = os.clock()
		if zombie:GetAttribute("Crawler") and not anim.crawling then
			anim:crawl()
			hum.HipHeight = 0
			hum.WalkSpeed = stats.crawlSpeed or Config.Speeds.Crawl
			stats.damage = stats.crawlDamage or Config.CrawlerDamage
			-- the upright root box would still eat shots fired over the body; the lying parts are the hitbox now
			root.CanQuery = false
			move.reset()
		end

		if w and w.sealed and (state == "Approach" or state == "Tear") then
			w, state = nil, "Chase" -- sheeted over while it was outside: that outside is open ground now
			move.reset()
		end
		zombie:SetAttribute("State", state)
		if (root.Position - lastPos).Magnitude > 1 then
			lastPos, lastMoved = root.Position, now
		end
		local still = now - lastMoved

		local player, target, dist = nearest(root.Position)
		local reach = Config.AttackRange * (stats.reach or 1)
		local ignore = { zombie, workspace.Zombies, target and target.Parent, workspace:FindFirstChild("Gibs"), workspace.Map.Level1.PlayerWalls }
		local walking = state == "Approach" or (state == "Chase" and target and dist > reach * 0.8)
		if target and dist > 120 then
			farSince = farSince or now
		else
			farSince = nil
		end

		if zombie:GetAttribute("Unstick") and stats.relocate and not root.Anchored then
			-- the round watchdog (Services/Zombies) saw no progress for a long while, or a fall out of the map
			zombie:SetAttribute("Unstick", nil)
			relocate(now)
		elseif walking and stats.relocate and not root.Anchored and target and dist > 120 and now - (farSince or now) > 6 then
			-- leash: a zombie left far behind (players moved to another zone) comes back in from a spawn near them
			farSince = nil
			relocate(now)
		elseif walking and still > 8 and stats.relocate and not root.Anchored then
			-- properly wedged: come back in from a spawn point instead (spawns are out of sight)
			relocate(now)
		elseif walking and still > 2.5 then
			-- stuck on something: side-step and plan a fresh path, once a second. `still` keeps counting
			-- toward the relocate above (resetting it here once left zombies side-stepping forever).
			if now - lastStep > 1 then
				lastStep = now
				move.reset()
				hum:MoveTo(root.Position + Vector3.new(math.random(-5, 5), 0, math.random(-5, 5)))
			end
		elseif target and dist <= reach and now - lastSwing >= Config.AttackCooldown and not root.Anchored then
			lastSwing, lastMoved = now, now
			hum:MoveTo(root.Position)
			swing(zombie, root, anim, stats.damage, reach)
		elseif state == "Approach" then
			move.go(w.outside.Position, ignore, now)
			if flat(root.Position, w.outside.Position) < 2.5 then
				state = "Tear"
			end
		elseif state == "Tear" then
			lastMoved = now
			root.CFrame = CFrame.lookAt(root.Position, root.Position + w.outside.LookVector * Vector3.new(1, 0, 1))
			if w.count > 0 then
				if now - lastSwing >= stats.tearTime then
					lastSwing = now
					anim:attack()
					local win = w -- w turns nil if the window is sealed (or the zombie moved) before the hit lands
					task.delay(HIT_DELAY, function()
						if hum.Health > 0 then
							Windows.tear(win)
						end
					end)
				end
			elseif not w.climbing or now - (w.climbStarted or 0) > 4 then
				vault(zombie, root, w, anim)
				state = "Chase"
				lastPos, lastMoved = root.Position, os.clock()
			end
		elseif state == "Chase" and target and dist <= reach * 0.8 then
			lastMoved = now
			hum:MoveTo(root.Position)
			root.CFrame = CFrame.lookAt(root.Position, Vector3.new(target.Position.X, root.Position.Y, target.Position.Z))
		elseif state == "Chase" and target then
			move.go(target.Position + (dist > 8 and Vector3.zero or slot), ignore, now)
		else
			lastMoved = now -- nobody to chase (everyone down): wait
			hum:MoveTo(root.Position)
		end
		task.wait(TICK)
	end
end

return Brain
