-- One zombie's mind: walk to its window, tear the planks off, climb in, then hunt the nearest survivor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Zombies)
local Mover = require(script.Parent.Mover)
local Kinds = require(script.Parent.Kinds) -- Map 2 types (Straitjacket / Nurse / Vent Crawler / Sleeper)
local Pits = require(script.Parent.Pits)
local LeapPath = require(ReplicatedStorage.Shared.Modules.LeapPath)
local Services = script.Parent.Parent.Services
local Survivors = require(Services.Survivors)
local Windows = require(Services.Windows)
local Physics = require(Services.Physics)
local Reach = require(script.Parent.Reach)
local VaultShow = require(script.Parent.VaultShow)

local TICK = 0.1
local HIT_DELAY = 0.3
-- studs between your root and theirs that they can still claw at (a car roof is ~5). Was 9: a player on the motel
-- walkway (root ~9.5 over a zombie's on the deck, ~7 over one a few steps up) counted as "in reach", so zombies stood
-- under the walkway clawing at the air instead of taking the stairs (user 2026-12-11)
local REACH_UP = Reach.UP

local Brain = {}

local function flat(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

-- the survivor it goes for and its claw distance (Zombie/Reach: flat root to root; over a desk, or up onto the crate,
-- counter or car you stand on, Reach.OVER less; through a floor or a roof the height gap counts double)
local function nearest(from: Vector3, stand: number?, reach: number?)
	-- (the watchdog and the bosses call it with the position only: a walker's stand and claw)
	local st, r = stand or 3, reach or Config.AttackRange
	local best, bestRoot, bestDist = nil, nil, math.huge
	for _, p in Survivors.list() do
		local _, root = Survivors.standing(p) -- downed players are left alone
		if root and not p:GetAttribute("Aboard") then -- (nor the evac heli's climbers: Services/EvacHeli)
			local d = Reach.dist(from, root.Position, st, r)
			if d < bestDist then
				best, bestRoot, bestDist = p, root, d
			end
		end
	end
	return best, bestRoot, bestDist
end

-- Over the sill along Modules/VaultPath (hands on the sill, a foot up, down inside); some trip and land on their face.
-- The clients draw it every frame from the same curve (World/Vaults).
local function vault(zombie: Model, root: BasePart, w, anim)
	local hum = zombie:FindFirstChildOfClass("Humanoid")
	w.climbing = true
	w.climbStarted = os.clock() -- a vault that never finished (zombie removed mid-climb) frees the window after 4 s
	Physics.set(zombie, "Climbing")
	root.Anchored = true
	local V, S = Config.Vault, Config.Speeds
	local stand = hum.HipHeight + root.Size.Y / 2
	local mid = (w.outside.Position + w.inside.Position) / 2
	local into = (w.inside.Position - w.outside.Position) * Vector3.new(1, 0, 1)
	local floor = Vector3.new(mid.X, w.inside.Position.Y - 3, mid.Z) -- (the spots sit 3 over their floor)
	local gait = "Walk"
	for _, g in { "Jog", "Sprint", "Feral" } do
		if hum.WalkSpeed >= S[g] then
			gait = g
		end
	end
	local trip = workspace:GetAttribute("DevTrip") -- Studio: true = all trip, false = none
	if trip == nil then
		trip = math.random() < V.TripShare
	end
	VaultShow.run(zombie, root, hum, anim, {
		Kind = trip and not anim.crawling and "trip" or "vault",
		Frame = CFrame.lookAt(floor, floor + into),
		Sill = 3, Stand = stand, From = root.Position, Reach = into.Magnitude / 2,
		Pace = V.Pace[gait] * (1 + (math.random() * 2 - 1) * V.PaceVary), Mirror = math.random() < 0.5,
	})
	if root.Parent then
		root.Anchored = false
		Physics.set(zombie, "Zombies")
	end
	w.climbing = false
end

local function swing(zombie: Model, root: BasePart, anim, damage: number, reach: number)
	anim:attack()
	zombie:SetAttribute("Swing", (zombie:GetAttribute("Swing") or 0) + 1) -- client: attack voice
	task.delay(HIT_DELAY, function()
		local hum = zombie:FindFirstChildOfClass("Humanoid")
		if not zombie.Parent or not hum or hum.Health <= 0 then
			return
		end
		local player, target, dist = nearest(root.Position, hum.HipHeight + root.Size.Y / 2, reach)
		if player and dist <= reach + 1 then
			Survivors.hurt(player, damage, root.Position)
		end
	end)
end

-- A pounce (Modules/LeapPath): it stumbles forward as if tripping, throws itself low at you, claws, lands crouched. One
-- timeline: the server moves the anchored root along LeapPath.root, every client draws the root and the joints from the
-- same curve each frame (World/Leaps, attrs LeapFrom / LeapTo / LeapApex / LeapDive / LeapAir / LeapAt), so it is smooth.
local function pounce(zombie: Model, root: BasePart, hum: Humanoid, anim, move, target: BasePart, damage: number, reach: number)
	local L = Config.Leap
	local params = RaycastParams.new()
	params.CollisionGroup = "ZombieSight"
	local from = root.Position
	-- where they will be when it lands: led by their run over the wind-up
	local lead = target.AssemblyLinearVelocity * Vector3.new(1, 0, 1) * (LeapPath.Launch + 0.3)
	local to = target.Position + (lead.Magnitude > 5 and lead.Unit * 5 or lead)
	local run = (to - from) * Vector3.new(1, 0, 1)
	local dir = run.Magnitude > 0.1 and run.Unit or root.CFrame.LookVector
	-- lands ~3 studs short of them (the claw reaches, the stumble carries it in), after the stride before take-off
	local reachAt = math.max(run.Magnitude - 2.5, LeapPath.PreFwd + 2)
	local stand = hum.HipHeight + root.Size.Y / 2
	local floor = workspace:Raycast(from + dir * reachAt + Vector3.new(0, 4, 0), Vector3.new(0, -14, 0), params)
	if not floor then
		return
	end
	local landAt = floor.Position + Vector3.new(0, stand, 0)
	local air = math.clamp((reachAt - LeapPath.PreFwd) / 26, 0.18, 0.38)
	-- the stumble after landing stops short of a wall
	local wall = workspace:Raycast(landAt, dir * (LeapPath.PostFwd + 1.5), params)
	local post = wall and math.clamp((wall.Distance - 1.5) / LeapPath.PostFwd, 0, 1) or 1
	-- the leap is drawn (anchored), so nothing stops it: the run is aimed at where they WILL be (up to 5 studs off the line
	-- the brain checked), so check the real line to the landing too, and never land in a zone that isn't open (a player
	-- running at a shut door led the landing past its seal, 2026-12-14)
	local stop = landAt + dir * LeapPath.PostFwd * post
	if not Mover.clear(from, landAt, stand, 1.2) or Kinds.lockedAt(landAt) or Kinds.lockedAt(stop) then
		return
	end
	move.stop()
	anim:leap(true)
	root.Anchored = true
	local t0 = workspace:GetServerTimeNow()
	zombie:SetAttribute("LeapFrom", from)
	zombie:SetAttribute("LeapTo", landAt)
	zombie:SetAttribute("LeapApex", L.Apex)
	zombie:SetAttribute("LeapAir", air)
	zombie:SetAttribute("LeapPost", post)
	zombie:SetAttribute("LeapAt", t0)
	local shrieked, hit = false, false
	local length = LeapPath.length(air)
	local last = root.CFrame
	while root.Parent and hum.Health > 0 do
		local t = workspace:GetServerTimeNow() - t0
		last = LeapPath.root(from, landAt, dir, L.Apex, air, math.min(t, length), post)
		root.CFrame = last
		if not shrieked and t >= LeapPath.Launch then
			shrieked = true
			zombie:SetAttribute("Swing", (zombie:GetAttribute("Swing") or 0) + 1) -- the attack voice as it launches
		end
		-- the claws only strike what is in front of them NOW (user 2026-11-26: dodge it by getting out of the spot it
		-- dived at): a box ahead of the zombie, checked against where each player actually is during the rake
		local strikeAt = LeapPath.Launch + air
		if not hit and t >= strikeAt - 0.04 and t <= strikeAt + (L.StrikeTime or 0.14) then
			local fwd = root.CFrame.LookVector * Vector3.new(1, 0, 1)
			fwd = fwd.Magnitude > 0.1 and fwd.Unit or dir
			local side = Vector3.new(-fwd.Z, 0, fwd.X)
			for _, p in Survivors.list() do
				local _, r = Survivors.standing(p)
				local off = r and r.Position - root.Position
				if off then
					local f, s = off:Dot(fwd), math.abs(off:Dot(side))
					if f > -0.8 and f < reach + (L.StrikeReach or 0.6) and s < (L.StrikeWidth or 1.9) and math.abs(off.Y) < 3.5 then
						hit = true
						Survivors.hurt(p, damage * L.DamageMult, root.Position)
					end
				end
			end
		end
		if t >= length then
			break
		end
		RunService.Heartbeat:Wait()
	end
	if root.Parent then
		root.CFrame = CFrame.lookAt(last.Position, last.Position + dir)
		root.Anchored = false
		root.AssemblyLinearVelocity = dir * hum.WalkSpeed -- walking on, not standing still
	end
	anim:leap(false)
	move.reset()
end

-- shared with the boss brain
Brain.flat = flat
Brain.nearest = nearest
Brain.mover = Mover.new
Brain.clear = Mover.clear

-- stats = { damage, tearTime, crawlSpeed?, crawlDamage?, relocate = function() -> spawnCFrame, window? }
function Brain.run(zombie: Model, w, stats, anim)
	local hum = zombie:FindFirstChildOfClass("Humanoid")
	local root = zombie:FindFirstChild("HumanoidRootPart")
	local state = w and "Approach" or "Chase" -- ground spawns come straight for you
	local lastSwing = 0
	local move = Mover.new(hum, root)
	-- each zombie closes in from its own side so a crowd surrounds you instead of stacking
	local angle = math.random() * math.pi * 2
	local slot = Vector3.new(math.cos(angle), 0, math.sin(angle)) * 2.4
	local lastPos, lastMoved = root.Position, os.clock()
	local lastStep = 0
	local lastLeap = os.clock() - Config.Leap.Cooldown * 0.5
	local farSince = nil -- when this zombie first got > 120 studs from every player (leash)
	-- Map 2 types: a Sleeper sleeps / a Vent Crawler drops in here (yields); special.tick = the Straitjacket's charge
	local special = Kinds.prepare(zombie, stats, anim, move)
	lastPos, lastMoved = root.Position, os.clock()

	local function relocate(now: number, why: string?)
		if workspace:GetAttribute("DevAI") then
			zombie:SetAttribute("AIReloc", (zombie:GetAttribute("AIReloc") or "") .. (why or "?") .. " ")
		end
		local cf, window = stats.relocate()
		root.CFrame = cf
		root.AssemblyLinearVelocity = Vector3.zero
		w, state = window, window and "Approach" or "Chase"
		move.reset()
		lastPos, lastMoved = root.Position, now
	end

	-- Down in the drained pool with its target up on the deck (Zombie/Pits). The navmesh has no way up the steps
	-- (measured: NoPath from the pool floor to the deck), so once its path fails or only gets near (alt), or after 3 s
	-- without getting closer to the steps' top, it walks straight to the foot of the steps and up them; 6 s without
	-- progress -> put on the deck behind them (like relocate, but next to where it was)
	local pitBest, pitAt, pitSteer = math.huge, os.clock(), false
	local function pitTurn(now: number, target: BasePart?, dist: number, reach: number): boolean
		local stand = hum.HipHeight + root.Size.Y / 2
		local p = state == "Chase" and target and not root.Anchored and Pits.at(root.Position, stand)
		local th = p and target.Parent and target.Parent:FindFirstChildOfClass("Humanoid")
		if not p or Pits.at(target.Position, th and th.HipHeight + target.Size.Y / 2 or 3) == p then
			pitBest, pitAt, pitSteer = math.huge, now, false
			return false
		end
		local out = p.exit.to + Vector3.new(0, stand, 0)
		local d = (root.Position - out).Magnitude
		if d < pitBest - 1 or dist <= reach then
			pitBest, pitAt = math.min(d, pitBest), now
		end
		if dist <= reach then
			return false -- clawing at them from down here: the swing goes first
		end
		if now - pitAt > 6 then
			local spot = p.rim[math.random(#p.rim)] + Vector3.new(0, stand, 0)
			root.CFrame = CFrame.lookAt(spot, Vector3.new(target.Position.X, spot.Y, target.Position.Z))
			root.AssemblyLinearVelocity = Vector3.zero
			move.reset()
			lastPos, lastMoved = root.Position, now
			pitBest, pitAt, pitSteer = math.huge, now, false
			return true
		end
		if not pitSteer and now - pitAt <= 3 and not move.failed and not (move.alt and move.way) then
			return false -- its own path may still be taking it to the steps
		end
		if not pitSteer then
			pitSteer = true
			move.reset()
		end
		local foot = p.exit.from
		local onSteps = flat(root.Position, foot) < 2.5 or math.abs(root.Position.X - foot.X) < 2.5 and (root.Position.Z - foot.Z) * (p.exit.to.Z - foot.Z) > 0
		move.walk((onSteps and p.exit.to or foot) + Vector3.new(0, stand, 0))
		lastMoved = now -- the pit clock above is in charge while it heads for the steps
		return true
	end

	while zombie.Parent and hum.Health > 0 do
		local now = os.clock()
		if zombie:GetAttribute("Crawler") and not anim.crawling then
			anim:crawl()
			hum.HipHeight = 0.1
			hum.WalkSpeed = stats.crawlSpeed or Config.Speeds.Crawl
			stats.damage = stats.crawlDamage or Config.CrawlerDamage
			-- the upright root box would still eat shots fired over the body; the lying parts are the hitbox now
			root.CanQuery = false
			-- the lying torso held the root off the floor, so the Humanoid never left Freefall and went nowhere: only the
			-- root box touches the world now (bullets still hit the Ghost body)
			Physics.set(zombie, "Ghost")
			root.CollisionGroup, root.CanCollide = "Zombies", true
			hum:ChangeState(Enum.HumanoidStateType.Running)
			move.reset()
		end

		-- staggered by a player's ground slam / scream (Services/Abilities): stands, no swings, until it wears off
		local stunned = zombie:GetAttribute("StunnedUntil")
		if workspace:GetAttribute("Frozen") or stunned and workspace:GetServerTimeNow() < stunned then -- Frozen: admin (Services/Freeze)
			move.stop()
			lastMoved, lastSwing = now, now
			task.wait(TICK)
			continue
		end

		if w and w.sealed and (state == "Approach" or state == "Tear") then
			w, state = nil, "Chase" -- sheeted over while it was outside: that outside is open ground now
			move.reset()
		end
		zombie:SetAttribute("State", state)
		if workspace:GetAttribute("DevAI") then -- Studio: the mover's state on the model (dawn-studio-test)
			zombie:SetAttribute("AI", move.debug())
		end
		if (root.Position - lastPos).Magnitude > 1 then
			lastPos, lastMoved = root.Position, now
		end
		local still = now - lastMoved

		local reach = Config.AttackRange * (stats.reach or 1)
		local stand = hum.HipHeight + root.Size.Y / 2
		local player, target, dist = nearest(root.Position, stand, reach)
		local way = move.way
		if target and dist <= reach and target.Position.Y - root.Position.Y > 3 and way and not move.alt and not move.failed
			and way[#way].Position.Y > target.Position.Y - stand - 2 then
			-- "in reach" of someone above only counts when no path leads up there (a car roof, a counter): with a real
			-- path (the stairs) it climbs on instead of stopping a few steps short to claw at the air. Only a path that
			-- ENDS up at their level counts: the goal beside someone on a crate snaps to the floor next to it, and that
			-- "path" kept every zombie out of swing range for good (user 2026-12-14: "when standing on things the zombies
			-- take a long time to actually land a hit if at all")
			dist = reach + 0.5
		end
		local walking = state == "Approach" or (state == "Chase" and target and dist > reach * 0.8)
		if target and dist > 120 then
			farSince = farSince or now
		else
			farSince = nil
		end

		if zombie:GetAttribute("Unstick") and stats.relocate and not root.Anchored then
			-- the round watchdog (Services/Zombies) saw no progress for a long while, or a fall out of the map
			zombie:SetAttribute("Unstick", nil)
			relocate(now, zombie:GetAttribute("UnstickWhy") or "watchdog") -- ("locked": the locked-zone guard)
			zombie:SetAttribute("UnstickWhy", nil)
		elseif walking and stats.relocate and not root.Anchored and target and dist > 120 and now - (farSince or now) > 6 then
			-- leash: a zombie left far behind (players moved to another zone) comes back in from a spawn near them
			farSince = nil
			relocate(now, "leash")
		elseif pitTurn(now, target, dist, reach) then
			-- heading for the pool steps, or put back on the deck (pitTurn did it)
		elseif walking and (still > 8 or still > 2.5 and move.failed and target and math.abs(target.Position.Y - root.Position.Y) > 4)
			and stats.relocate and not root.Anchored and not (target and flat(target.Position, root.Position) < 14 and math.abs(target.Position.Y - root.Position.Y) <= REACH_UP) then
			-- properly wedged: come back in from a spawn point instead (spawns are out of sight)
			relocate(now, "wedged")
		elseif walking and still > 2.5 and not (target and dist <= reach and now - lastSwing >= Config.AttackCooldown) then
			-- stuck on something: slide off it and plan a fresh path, once a second. `still` keeps counting
			-- toward the relocate above (resetting it here once left zombies side-stepping forever).
			if now - lastStep > 1 then
				lastStep = now
				move.unstick()
			end
		elseif special and special.tick(now, target, dist, reach, state) then
			lastSwing, lastPos, lastMoved = now, root.Position, os.clock() -- (Zombie/Kinds: a charge just ran)
		elseif stats.leaper and state == "Chase" and player and target and not anim.crawling and not root.Anchored and now - lastLeap >= Config.Leap.Cooldown
			and dist >= Config.Leap.Min and dist <= Config.Leap.Max and math.abs(target.Position.Y - root.Position.Y) < 3
			and hum:GetState() == Enum.HumanoidStateType.Running
			and Mover.clear(root.Position, Vector3.new(target.Position.X, root.Position.Y, target.Position.Z), hum.HipHeight + root.Size.Y / 2, 1.2) then
			lastLeap, lastSwing = now, now
			pounce(zombie, root, hum, anim, move, target, stats.damage, reach)
			lastLeap, lastPos, lastMoved = os.clock() + math.random() * 2, root.Position, os.clock()
		elseif target and dist <= reach and now - lastSwing >= Config.AttackCooldown and not root.Anchored then
			lastSwing, lastMoved = now, now
			move.face(target.Position)
			swing(zombie, root, anim, stats.damage, reach)
		elseif state == "Approach" then
			move.go(w.outside.Position)
			if flat(root.Position, w.outside.Position) < 2.5 then
				state = "Tear"
			end
		elseif state == "Tear" then
			lastMoved = now
			move.face(root.Position + w.outside.LookVector * 5)
			if w.count > 0 then
				Windows.tearing(w)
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
			move.face(target.Position)
		elseif state == "Chase" and target then
			move.go(target.Position + (dist > 8 and Vector3.zero or slot))
		else
			lastMoved = now -- nobody to chase (everyone down): wait
			move.stop()
		end
		task.wait(TICK)
	end
	move.stop()
end

return Brain
