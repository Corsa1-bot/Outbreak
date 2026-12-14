-- THE PATIENT (Blackwell round 15): the escaped experiment.
--   LIGHTS OUT: it shrieks (Howl pose, a soft stun close by) and every light in the map dies (workspace attr Blackout =
--     server time the lights come back; clients do the dark, Boss/Patient). Time s later they stutter back on.
--   HUNTS BY SOUND while it is dark: every shot, reload and second of sprinting makes noise (points, decaying); it goes
--     for the loudest player (switching only to someone Switch x louder) and runs at its Hunt speed; nobody loud enough
--     = it stalks the nearest slowly. Clients get a ring at whoever made the noise (Patient.Noise) and the hunted player
--     (attr Hunted) a heartbeat. Close to its prey it POUNCES (a low rush along the floor into the sweep: no leap).
-- Its death opens Sub-Level B: Services/Progress (tier 3 kill) + the warden-key agent off the BossDefeated signal.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Survivors = require(script.Parent.Parent.Parent.Services.Survivors)

local Patient = {}

function Patient.new(ctx)
	local model, root, hum, cfg = ctx.model, ctx.root, ctx.hum, ctx.cfg
	local B, H, P = cfg.Blackout, cfg.Hearing, cfg.Pounce
	local self = {}
	local noise = {} -- player -> points
	local lastRing = {}
	local dark, darkUntil = false, 0
	local lastBlackout = os.clock() - B.Every + (B.First or 4)
	local lastPounce = 0
	local prey, preyLoud = nil, false
	local lastTick = os.clock()
	local conns = {}

	local function ringAt(p: Player, why: string)
		local now = os.clock()
		if now - (lastRing[p] or 0) < H.RingEvery then
			return
		end
		lastRing[p] = now
		local _, r = Survivors.standing(p)
		if r then
			ctx.fire({ kind = "Patient.Noise", boss = model, player = p, pos = r.Position, loud = math.min(1, (noise[p] or 0) / 6), why = why })
		end
	end

	local function add(p: Player, points: number, why: string)
		if not dark or hum.Health <= 0 then
			return
		end
		noise[p] = (noise[p] or 0) + points
		ringAt(p, why)
	end

	table.insert(conns, Remotes.get("Fire").OnServerEvent:Connect(function(p)
		add(p, H.Shot, "shot")
	end))
	local function watch(p: Player)
		table.insert(conns, p:GetAttributeChangedSignal("Reloading"):Connect(function()
			if p:GetAttribute("Reloading") then
				add(p, H.Reload, "reload")
			end
		end))
	end
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	table.insert(conns, Players.PlayerAdded:Connect(watch))

	local function setHunted(p: Player?)
		for _, other in Players:GetPlayers() do
			if other ~= p and other:GetAttribute("Hunted") then
				other:SetAttribute("Hunted", nil)
			end
		end
		if p and not p:GetAttribute("Hunted") then
			p:SetAttribute("Hunted", true)
		end
	end

	local function lightsBack(why: string)
		if not dark then
			return
		end
		dark = false
		prey, preyLoud = nil, false
		table.clear(noise)
		workspace:SetAttribute("Blackout", nil)
		model:SetAttribute("Dark", nil)
		setHunted(nil)
		ctx.fire({ kind = "Patient.LightsBack", boss = model, why = why })
	end

	local function blackout()
		model:SetAttribute("HowlHold", 0.7)
		model:SetAttribute("HowlLead", 0.55)
		ctx.act("Howl", 1.8 + 0.7 + 0.55)
		ctx.fire({ kind = "Patient.Shriek", boss = model, at = ctx.now() + B.Release })
		task.delay(B.Release, function()
			if hum.Health <= 0 or not root.Parent then
				return
			end
			local time = ctx.enraged() and B.EnragedTime or B.Time
			dark, darkUntil = true, os.clock() + time
			workspace:SetAttribute("Blackout", workspace:GetServerTimeNow() + time)
			model:SetAttribute("Dark", true)
			ctx.fire({ kind = "Patient.LightsOut", boss = model, time = time })
			local head = model:FindFirstChild("Head")
			local mouth = head and head.Position or root.Position + Vector3.new(0, 4, 0)
			for _, p in Survivors.list() do
				local _, r = Survivors.standing(p)
				if r and (r.Position - mouth).Magnitude < B.Shriek then
					p:SetAttribute("StunnedMult", 1)
					p:SetAttribute("StunnedSlow", 0.7)
					p:SetAttribute("StunPower", 0.3)
					p:SetAttribute("StunTint", "Cold")
					p:SetAttribute("StunnedUntil", workspace:GetServerTimeNow() + 1.4)
				end
			end
		end)
	end

	-- the pounce (user 2026-12-14: "bosses for rounds 15 and 20 shouldn't jump"): no leap any more. It rushes low along
	-- the floor (ring at where it stops: a few studs short of you, inside its reach) and comes out of the rush in the
	-- sweep, its left arm (Zombie/Boss sweep: the rush rides the sweep's gather)
	local function pounce(target: BasePart)
		local landing = ctx.slamSpot(model, root, target, ctx.tall)
		if not landing then
			return false
		end
		local S = cfg.Sweep
		local to = (landing - root.Position) * Vector3.new(1, 0, 1)
		local stop = to.Magnitude > 6 and landing - to.Unit * 5 or nil
		local arrive = (S.RushAt or 0.15) + (S.RushTime or 0.45)
		ctx.fire({ kind = "Patient.PounceWarn", boss = model, pos = stop or root.Position, radius = P.Radius, at = ctx.now() + arrive })
		ctx.sweep(target, stop)
		if stop then
			task.delay(arrive, function()
				if hum.Health > 0 and root.Parent then
					ctx.fire({ kind = "Patient.Pounce", boss = model, pos = stop, radius = P.Radius, rush = true })
				end
			end)
		end
		ctx.moved()
		return true
	end

	function self.tick(t: number)
		local dt = math.min(t - lastTick, 0.5)
		lastTick = t
		if dark and t >= darkUntil then
			lightsBack("time")
		end
		if not dark then
			return
		end
		local keep = (1 - H.Decay) ^ dt
		for p, n in noise do
			noise[p] = n * keep
		end
		for _, p in Survivors.list() do
			local _, r = Survivors.standing(p)
			if r and (r.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude > 18.5 then
				add(p, H.Sprint * dt, "sprint")
			end
		end
	end

	-- in the dark: the loudest player it can hear (sticky), else nil (the nearest, stalked slowly)
	function self.target(_t: number)
		if not dark then
			return nil
		end
		local best, bestN, bestRoot = nil, H.Hear, nil
		for _, p in Survivors.list() do
			local _, r = Survivors.standing(p)
			local n = noise[p] or 0
			if r and (r.Position - root.Position).Magnitude < H.Range and n > bestN then
				best, bestN, bestRoot = p, n, r
			end
		end
		local _, preyRoot = nil, nil
		if prey and prey.Parent then
			_, preyRoot = Survivors.standing(prey)
		end
		if preyRoot and (noise[prey] or 0) > H.Hear * 0.4 and not (best and best ~= prey and bestN > (noise[prey] or 0) * H.Switch) then
			best, bestRoot = prey, preyRoot
		end
		prey, preyLoud = best, best ~= nil
		setHunted(best)
		if best and bestRoot then
			return best, bestRoot, ((bestRoot.Position - root.Position) * Vector3.new(1, 0, 1)).Magnitude
		end
		return nil
	end

	function self.speed(): number
		if not dark then
			return 1
		end
		return preyLoud and B.Hunt.Run / cfg.Speed.Run or 0.55
	end

	function self.pick(t: number, _player, target: BasePart, dist: number): boolean
		if not dark and t - lastBlackout >= (ctx.enraged() and B.EnragedEvery or B.Every) then
			lastBlackout = t
			ctx.holdSlam(3)
			blackout()
			return true
		end
		if dark and preyLoud and dist >= P.Min and dist <= P.Max and t - lastPounce >= P.Every then
			lastPounce = t
			ctx.holdSlam(3)
			return pounce(target)
		end
		return false
	end

	function self.died()
		for _, c in conns do
			c:Disconnect()
		end
		lightsBack("death")
	end

	-- a match that ends with it alive leaves no blackout behind
	table.insert(conns, workspace:GetAttributeChangedSignal("GameState"):Connect(function()
		if workspace:GetAttribute("GameState") ~= "Playing" then
			lightsBack("end")
		end
	end))
	if workspace:GetAttribute("Blackout") then
		workspace:SetAttribute("Blackout", nil)
	end
	-- cleared off the field without dying (a round skip, /clear)
	model.Destroying:Once(function()
		for _, c in conns do
			c:Disconnect()
		end
		lightsBack("gone")
	end)

	return self
end

return Patient
