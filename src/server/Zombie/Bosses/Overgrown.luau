-- THE OVERGROWN (Map 3 round 15; design assets/design/Map3/BOSS_ABILITIES.md, numbers Config/BossLab). It GROWS, on top
-- of the shared sweep:
--   BURROW: club into the grates, it sinks (model attr Under: clients hide it) and runs under the floor after its target
--     (attr Mound = where the cracking mound is), then LOCKS (the ring shows) and ERUPTS: tendrils in a ring, thrown up.
--   SPORE PODS: lobbed near every player; each ripens unless shot (Shootable), then bursts into a spore cloud.
--   ROOT FEED: club driven into the floor, a CHANNEL: a web spreads, players on it are drained + slowed, it heals; enough
--     damage in the channel tears it out (dazed, brittle: the opening).
--   P2 BLOOM (Marks[1]): it splits open, pods sprout round the arena; a faster burrow with tendril spikes along the trail.
-- Clients: Boss/Overgrown ("Overgrown.*" events). Dev: workspace DevBossAbility = "Overgrown:Burrow|Pods|Feed|Bloom".
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Survivors = require(script.Parent.Parent.Parent.Services.Survivors)
local ZombieUtil = require(ReplicatedStorage.Shared.Modules.Zombies)
local Pose = require(ReplicatedStorage.Shared.Modules.BossPose)
local LabKit = require(script.Parent.LabKit)

local Overgrown = {}
local log = LabKit.logger("Overgrown")
local flat, flatUnit = LabKit.flat, LabKit.flatUnit

function Overgrown.new(ctx)
	local model, root, hum, cfg = ctx.model, ctx.root, ctx.hum, ctx.cfg
	local B, P, F, BL = cfg.Burrow, cfg.Pods, cfg.Feed, cfg.Bloom
	local self = {}
	local phase = 1
	model:SetAttribute("Phase", 1)
	local clock = os.clock()
	local lastBurrow = clock - B.Every + B.First
	local lastPods = clock - P.Every + P.First
	local lastFeed = clock - F.Every + F.First
	local pods = {} -- model -> true
	local nextId = 0

	local function alive(): boolean
		return hum.Health > 0 and model.Parent ~= nil and root.Parent ~= nil
	end
	local function base(): Vector3
		return root.Position - Vector3.new(0, ctx.standHeight, 0)
	end
	local function params(): RaycastParams
		return ctx.worldParams(model)
	end
	local function spaced(t: number, s: number)
		lastBurrow = math.max(lastBurrow, t - (phase == 2 and B.EveryP2 or B.Every) + s)
		lastPods = math.max(lastPods, t - (phase == 2 and P.EveryP2 or P.Every) + s)
		lastFeed = math.max(lastFeed, t - F.Every + s)
	end

	-- ============================================================ SPORE PODS
	local function burst(m: Model, pos: Vector3)
		pods[m] = nil
		local id = m:GetAttribute("PodId")
		m:Destroy()
		local Cl = P.Cloud
		ctx.fire({ kind = "Overgrown.PodBurst", boss = model, id = id, pos = pos, radius = Cl.Radius, time = Cl.Time })
		log("pod ripened at %s", tostring(pos))
		local t0 = os.clock()
		task.spawn(function()
			while os.clock() - t0 < Cl.Time do
				task.wait(0.5)
				for _, s in LabKit.players() do
					local off = s.feet - pos
					if flat(off).Magnitude < Cl.Radius and off.Y > -3 and off.Y < 7 then
						Survivors.hurt(s.p, Cl.Dps * 0.5 * ctx.hit, pos, true, "boss")
						s.p:SetAttribute("SporeUntil", workspace:GetServerTimeNow() + 0.8)
					end
				end
			end
		end)
	end

	local function plant(spot: Vector3, from: Vector3, ripen: number)
		nextId += 1
		local id = nextId
		local d = (spot - from).Magnitude
		local time = math.clamp(d / 42, 0.5, 1.3)
		ctx.fire({ kind = "Overgrown.Pod", boss = model, id = id, from = from, to = spot, time = time, at = ctx.now(), ripen = ripen })
		task.delay(time, function()
			if not model.Parent then
				return
			end
			local m
			m = LabKit.shootable("OvergrownPod", Vector3.new(2.4, 2.6, 2.4), CFrame.new(spot + Vector3.new(0, 1.2, 0)), P.Hits, function(_, player)
				if pods[m] then
					pods[m] = nil
					ctx.fire({ kind = "Overgrown.PodPop", boss = model, id = id, pos = spot, by = player })
					log("pod %d shot", id)
					m:Destroy()
				end
			end)
			m:SetAttribute("PodId", id)
			m:SetAttribute("RipeAt", ctx.now() + ripen)
			pods[m] = true
			task.delay(ripen, function()
				if pods[m] then
					burst(m, spot)
				end
			end)
		end)
	end

	-- a spot Near studs from feet on its floor, clear of walls and of the other spots
	local function podSpot(feet: Vector3, taken: { Vector3 }): Vector3?
		local p = params()
		for _ = 1, 10 do
			local a = math.random() * math.pi * 2
			local dir = Vector3.new(math.cos(a), 0, math.sin(a))
			local r = P.Near[1] + math.random() * (P.Near[2] - P.Near[1])
			local o = feet + Vector3.new(0, 2.5, 0)
			local wall = workspace:Raycast(o, dir * (r + 1), p)
			if wall then
				r = wall.Distance - 1.2
			end
			if r >= 2.5 then
				local f = LabKit.floor(p, feet + dir * r, 3, 4)
				if f and math.abs(f.Y - feet.Y) < 3 then
					local apart = true
					for _, o2 in taken do
						apart = apart and (o2 - f).Magnitude > 3.5
					end
					if apart then
						return f
					end
				end
			end
		end
		return nil
	end

	local function vent(i: number): Vector3
		local a = model:FindFirstChild(i % 2 == 1 and "GasVentA" or "GasVentB", true)
		if a and a:IsA("Attachment") then
			return a.WorldPosition
		end
		local torso = model:FindFirstChild("UpperTorso")
		return torso and (torso.Position - torso.CFrame.LookVector * 1.2 + Vector3.new(0, 1, 0)) or root.Position + Vector3.new(0, 4, 0)
	end

	local function fling()
		ctx.act("Fling", Pose.Length.Fling)
		ctx.fire({ kind = "Overgrown.FlingWarn", boss = model, at = ctx.now() + P.Release })
		task.wait(P.Release)
		if not alive() then
			return
		end
		local list = LabKit.players()
		if #list == 0 then
			return
		end
		local count = math.min(P.Max, P.Count + P.PerPlayer * (#list - 1))
		local ripen = phase == 2 and P.RipenP2 or P.Ripen
		local taken = {}
		local p = params()
		for i = 1, count do
			local s = list[(i - 1) % #list + 1]
			-- (round the floor under them: a jumping / launched player still gets their pods)
			local ground = LabKit.floor(p, s.feet, 1, 24)
			if ground and (ground - root.Position).Magnitude < 90 then
				local spot = podSpot(ground, taken)
				if spot then
					table.insert(taken, spot)
					plant(spot, vent(i), ripen)
				end
			end
		end
		log("pods: %d", #taken)
	end

	-- ============================================================ BURROW
	local saved = {} -- part -> CanQuery (shots can't find it under the floor)
	local function hide(on: boolean)
		model:SetAttribute("Under", on or nil)
		if on then
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") and d ~= root then
					saved[d] = d.CanQuery
					d.CanQuery = false
				end
			end
		else
			for d, q in saved do
				if d.Parent then
					d.CanQuery = q
				end
			end
			table.clear(saved)
		end
	end

	local function burrow(target: BasePart, player: Player?)
		local p = params()
		local start = base()
		ctx.face(root, target.Position)
		ctx.act("Burrow", 30) -- (busy until it surfaces: reset below)
		ctx.fire({ kind = "Overgrown.Sink", boss = model, pos = start, at = ctx.now() + B.Sink })
		task.wait(0.45) -- the club meets the floor
		if not alive() then
			return
		end
		local depth = ctx.standHeight + B.Depth
		LabKit.glide(model, root, root.Position, root.Position - Vector3.new(0, depth, 0), 0, B.Sink - 0.45)
		if not alive() then
			return
		end
		hide(true)
		-- under: the mound runs at Speed after the target's feet for Track s, on the target's floor
		local speed = phase == 2 and B.SpeedP2 or B.Speed
		local mound = start
		local floorY = start.Y
		local t0 = os.clock()
		local lastSend, lastSpike = 0, 0
		local spikes = {}
		while alive() and os.clock() - t0 < B.Track do
			local dt = RunService.Heartbeat:Wait()
			local goal = target.Parent and LabKit.feet(target) or mound
			if math.abs(goal.Y - floorY) < 8 then
				floorY = goal.Y
			end
			local to = flat(goal - mound)
			if to.Magnitude < 1.2 then
				break
			end
			mound += to.Unit * math.min(to.Magnitude, speed * dt)
			mound = Vector3.new(mound.X, floorY, mound.Z)
			root.CFrame = CFrame.new(mound - Vector3.new(0, B.Depth, 0)) * root.CFrame.Rotation
			if os.clock() - lastSend > 0.1 then
				lastSend = os.clock()
				model:SetAttribute("Mound", mound)
			end
			if phase == 2 and os.clock() - lastSpike > B.SpikeEvery then
				lastSpike = os.clock()
				local at = mound
				table.insert(spikes, at)
				ctx.fire({ kind = "Overgrown.Spike", boss = model, pos = at, at = ctx.now() + B.SpikeDelay, radius = B.SpikeRadius })
				task.delay(B.SpikeDelay, function()
					for _, s in LabKit.players() do
						if flat(s.feet - at).Magnitude < B.SpikeRadius and math.abs(s.feet.Y - at.Y) < 4 then
							if not s.p:GetAttribute("_spiked") then
								s.p:SetAttribute("_spiked", true)
								task.delay(1.5, s.p.SetAttribute, s.p, "_spiked", nil)
								Survivors.hurt(s.p, B.Spike * ctx.hit, at, nil, "boss")
								log("SPIKE HIT %s", s.p.Name)
							end
						end
					end
				end)
			end
		end
		if not alive() then
			hide(false)
			return
		end
		-- the lock: where the mound is, on real floor the target could walk to (else under the target's feet)
		local spot = LabKit.floor(p, mound, 3, 4)
		local feet = target.Parent and LabKit.feet(target)
		if not spot or (feet and ZombieUtil.blocked(feet + Vector3.new(0, 0.5, 0), spot + Vector3.new(0, 2, 0))) then
			spot = feet and LabKit.floor(p, feet, 2, 4) or LabKit.floor(p, start, 3, 4) or start
		end
		model:SetAttribute("Mound", spot)
		root.CFrame = CFrame.new(spot - Vector3.new(0, B.Depth, 0)) * root.CFrame.Rotation
		ctx.fire({ kind = "Overgrown.Lock", boss = model, pos = spot, radius = B.Radius, at = ctx.now() + B.Lock })
		task.wait(B.Lock)
		if not alive() then
			hide(false)
			return
		end
		-- ERUPT
		local hits = {}
		for _, s in LabKit.players() do
			local off = s.feet - spot
			if flat(off).Magnitude < B.Radius and off.Y > -3 and off.Y < 6 then
				Survivors.hurt(s.p, B.Damage * ctx.hit, spot, nil, "boss")
				local away = flatUnit(off) or Vector3.new(1, 0, 0)
				table.insert(hits, { player = s.p, push = away * 14 + Vector3.new(0, B.Launch, 0) })
				log("ERUPT HIT %s at %.1f", s.p.Name, flat(off).Magnitude)
			end
		end
		local face = feet and flatUnit(feet - spot) or flatUnit(root.CFrame.LookVector) or Vector3.new(0, 0, -1)
		ctx.fire({ kind = "Overgrown.Erupt", boss = model, pos = spot, radius = B.Radius, hits = hits })
		hide(false)
		model:SetAttribute("Mound", nil)
		ctx.act("Erupt", Pose.Length.Erupt) -- (the clip's first 0.4 s = the rise)
		LabKit.glide(model, root, root.Position, spot + Vector3.new(0, ctx.standHeight, 0), 1.5, B.Rise, face)
		if hum.Health > 0 then
			root.Anchored = false
		end
		ctx.moved()
		log("burrow done (%d spikes)", #spikes)
	end

	-- ============================================================ ROOT FEED
	local function feed()
		ctx.act("Feed", F.WindUp + F.Channel + 0.2)
		ctx.fire({ kind = "Overgrown.FeedWarn", boss = model, at = ctx.now() + F.WindUp })
		task.wait(F.WindUp)
		if not alive() then
			return
		end
		local centre = base()
		local start = ctx.now()
		ctx.fire({ kind = "Overgrown.Feed", boss = model, pos = centre, at = start, grow = F.Grow, radius = F.Radius, time = F.Channel })
		local taken, last = 0, hum.Health
		local conn = hum.HealthChanged:Connect(function(h)
			if h < last then
				taken += last - h
			end
			last = h
		end)
		local broken = false
		local t0 = os.clock()
		local nextTick = t0
		while alive() and os.clock() - t0 < F.Channel do
			if taken >= hum.MaxHealth * F.Break then
				broken = true
				break
			end
			if os.clock() >= nextTick then
				nextTick += 0.25
				local r = math.min(F.Radius, F.Grow * (os.clock() - t0))
				local on = 0
				for _, s in LabKit.players() do
					local off = s.feet - centre
					if flat(off).Magnitude < r and math.abs(off.Y) < 3.5 and not ZombieUtil.blocked(centre + Vector3.new(0, 1, 0), s.root.Position) then
						on += 1
						Survivors.hurt(s.p, F.Dps * 0.25 * ctx.hit, s.feet, true, "boss")
						LabKit.legs(s.p, 0.6, F.Slow)
						s.p:SetAttribute("WebbedUntil", workspace:GetServerTimeNow() + 0.6)
					end
				end
				if alive() then
					last = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * (F.Heal + F.HealPer * on) * 0.25)
					hum.Health = last
				end
			end
			RunService.Heartbeat:Wait()
		end
		conn:Disconnect()
		if not alive() then
			return
		end
		if broken then
			local now = ctx.now()
			model:SetAttribute("Brittle", F.Brittle)
			model:SetAttribute("BrittleUntil", now + F.Stun)
			ctx.fire({ kind = "Overgrown.FeedBreak", boss = model, pos = centre })
			ctx.act("Stun", F.Stun)
			log("FEED BROKEN after %.1f s (%d damage)", os.clock() - t0, taken)
		else
			ctx.fire({ kind = "Overgrown.FeedEnd", boss = model, pos = centre })
			ctx.act("FeedOut", Pose.Length.FeedOut)
			log("feed ran out")
		end
	end

	-- ============================================================ P2 BLOOM
	local function bloom()
		phase = 2
		model:SetAttribute("Phase", 2)
		model:SetAttribute("PhaseName", cfg.PhaseNames[2])
		ctx.act("Bloom", math.max(BL.Time, Pose.Length.Bloom))
		ctx.calm(BL.Time)
		ctx.fire({ kind = "Overgrown.Bloom", boss = model, at = ctx.now() })
		log("BLOOM")
		task.delay(1.2, function()
			if not alive() then
				return
			end
			-- pods sprout round the arena: round him, out toward the players
			local list = LabKit.players()
			local taken = {}
			for i = 1, BL.Pods do
				local s = list[(i - 1) % math.max(1, #list) + 1]
				local around = s and s.feet or base()
				local spot = podSpot(around, taken)
				if spot then
					table.insert(taken, spot)
					plant(spot, vent(i), P.RipenP2)
				end
			end
		end)
		spaced(os.clock(), BL.Time + 2)
	end

	local function level(target: BasePart): boolean
		return math.abs(target.Position.Y - root.Position.Y) < 6
	end

	function self.pick(t: number, player, target: BasePart, dist: number): boolean
		if phase == 1 and hum.Health <= hum.MaxHealth * cfg.Marks[1] then
			bloom()
			return true
		end
		local dev = LabKit.dev("Overgrown")
		if dev == "Bloom" and phase == 1 then
			bloom()
			return true
		elseif dev == "Burrow" then
			lastBurrow = t
			burrow(target, player)
			return true
		elseif dev == "Pods" then
			lastPods = t
			fling()
			ctx.moved()
			return true
		elseif dev == "Feed" then
			lastFeed = t
			feed()
			ctx.moved()
			return true
		end
		if LabKit.quiet() then
			return true
		end
		local p2 = phase == 2
		if t - lastPods >= (p2 and P.EveryP2 or P.Every) then
			lastPods = t
			spaced(t, 2.5)
			fling()
			ctx.moved()
			return true
		end
		if t - lastBurrow >= (p2 and B.EveryP2 or B.Every) and dist >= B.Min and dist <= B.Max and level(target) then
			lastBurrow = t
			spaced(t, 3)
			burrow(target, player)
			return true
		end
		if t - lastFeed >= F.Every and dist <= F.Max then
			lastFeed = t
			spaced(t, 3)
			feed()
			ctx.moved()
			return true
		end
		return false
	end

	local function cleanup()
		for m in pods do
			m:Destroy()
		end
		table.clear(pods)
		if model.Parent and model:GetAttribute("Under") then
			hide(false)
		end
	end
	function self.died()
		-- the pods wither with it (no burst)
		for m in pods do
			ctx.fire({ kind = "Overgrown.PodPop", boss = model, id = m:GetAttribute("PodId"), pos = m.PrimaryPart and m.PrimaryPart.Position, wither = true })
		end
		cleanup()
		-- killed under the floor: it surfaces where its mound was (the fall plays on the floor, not under it)
		local mound = model:GetAttribute("Mound")
		if typeof(mound) == "Vector3" then
			root.CFrame = CFrame.new(mound + Vector3.new(0, ctx.standHeight, 0)) * root.CFrame.Rotation
			model:SetAttribute("Mound", nil)
		end
	end
	model.Destroying:Once(cleanup)

	return self
end

return Overgrown
