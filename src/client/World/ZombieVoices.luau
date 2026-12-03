-- Zombies heard by everyone: each one keeps its own pitch and a handful of takes of its type (Config/Voices), groans on its
-- own clock (more often close to you), screams when it first gets near, shouts as it swings, yelps when hit and dies loudly.
-- One coming up behind you is always heard.
-- 2026-11-25 (user: too loud, too many at once): two idle voices at most, three in all, never two starting together, long
-- gaps between them, through a compressor so nothing jumps out. A horde is heard one throat at a time.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Voices = require(ReplicatedStorage.Shared.Config.Voices)
local Sfx = require(script.Parent.Parent.FX.Sfx)

local HEAR = 60 -- studs
local NEAR = 26 -- from here they are on to you
local MAX_IDLE = 2
local MAX_ALL = 3 -- a mob swinging at you: not every swing is a shout
local SHOUT_EVERY = 1.6 -- seconds between two shouts, over all zombies
local VOLUME = { idle = 0.26, alert = 0.4, attack = 0.36, hurt = 0.2, death = 0.34 }
local GAP = 0.55 -- seconds between any two voices starting
local TAKES = 6 -- idle takes one zombie draws from
local BEHIND = 15 -- studs: a zombie this close at your back gives itself away
local BEHIND_EVERY = 7 -- seconds between those, over all zombies
local FADE = 0.12

local rng = Random.new()
local live = {} -- zombie -> record
local group = Instance.new("SoundGroup")
local shoutAt, lastSaid, hurtSaid = 0, 0, 0
local lastTake = {} -- id -> when it last played anywhere (the same take is never heard twice close together)

local function now()
	return os.clock()
end

local function talking()
	local n, t = 0, now()
	for _, rec in live do
		if rec.busy > t then
			n += 1
		end
	end
	return n
end

local function set(rec)
	local crawling = rec.model:GetAttribute("Crawler")
	return crawling and Voices.Crawler or Voices[rec.kind] or Voices.Walker
end

local function choose(list)
	local best, bestAt = nil, math.huge
	for _ = 1, 4 do
		local take = list[rng:NextInteger(1, #list)]
		local at = lastTake[take[1]] or 0
		if at < bestAt then
			best, bestAt = take, at
		end
	end
	lastTake[best[1]] = now()
	return best
end

local function say(rec, kind, list, volume, pitch)
	local head = rec.head
	if not head or not head.Parent or not list or #list == 0 or now() - lastSaid < GAP then
		return nil
	end
	lastSaid = now()
	for _, key in { "sound", "under" } do
		if rec[key] then
			rec[key]:Destroy()
			rec[key] = nil
		end
	end
	local v = set(rec)
	local function play(take, loud, speed)
		local s = Instance.new("Sound")
		s.Name = "Voice"
		s.SoundId = "rbxassetid://" .. take[1]
		s.Volume = math.min(loud * take[4] * rng:NextNumber(0.92, 1.05), 3)
		s.PlaybackSpeed = speed
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance, s.RollOffMaxDistance = 6, HEAR
		s.SoundGroup = group
		local d = Instance.new("DistortionSoundEffect") -- the torn throat
		d.Level = (v.Rough or 0) * 0.45
		d.Priority = 2
		d.Parent = s
		local eq = Instance.new("EqualizerSoundEffect") -- chest + rasp forward, rumble and hiss back
		eq.LowGain, eq.MidGain, eq.HighGain = -2, 0, -6
		if rec.kind == "Armoured" and rec.model:GetAttribute("Helmet") then -- behind the visor
			eq.LowGain, eq.MidGain, eq.HighGain = 3, -2, -14
		end
		eq.Parent = s
		s.Parent = head
		s.TimePosition = take[2]
		s:Play()
		local len = (take[3] - take[2]) / speed
		task.delay(len - FADE, function()
			if s.Parent then
				TweenService:Create(s, TweenInfo.new(FADE), { Volume = 0 }):Play()
				task.wait(FADE)
				s:Destroy()
			end
		end)
		return s, len
	end
	local speed = pitch * rec.pitch * rng:NextNumber(0.985, 1.015)
	local s, len = play(choose(list), volume, speed)
	if kind == "alert" then
		rec.under = play(choose(v.under), volume * 0.6, speed * rng:NextNumber(0.78, 0.9))
	end
	rec.sound, rec.busy = s, now() + len
	return s
end

local function add(model)
	local hum = model:FindFirstChildOfClass("Humanoid") or model:WaitForChild("Humanoid", 4)
	local head = model:FindFirstChild("Head") or model:WaitForChild("Head", 4)
	if not hum or not head or model:GetAttribute("Boss") or live[model] then
		return
	end
	local rec = {
		model = model, hum = hum, head = head, kind = model:GetAttribute("Type") or model.Name, pitch = rng:NextNumber(0.9, 1.08),
		nextAt = now() + rng:NextNumber(0.5, 4), hurtAt = 0, health = hum.Health, busy = 0, conns = {},
	}
	-- its own few takes, so two zombies side by side do not share a voice
	local all = (Voices[rec.kind] or Voices.Walker).idle
	rec.idle = {}
	local pool = table.clone(all)
	for _ = 1, math.min(TAKES, #pool) do
		table.insert(rec.idle, table.remove(pool, rng:NextInteger(1, #pool)))
	end
	live[model] = rec
	table.insert(rec.conns, model:GetAttributeChangedSignal("Swing"):Connect(function()
		if rec.busy > now() or now() - shoutAt < SHOUT_EVERY or talking() >= MAX_ALL or rng:NextNumber() < 0.5 then
			return
		end
		shoutAt = now()
		local v = set(rec)
		say(rec, "attack", v.attack, VOLUME.attack, v.Pitch)
		rec.nextAt = now() + rng:NextNumber(2, 4)
	end))
	table.insert(rec.conns, hum.HealthChanged:Connect(function(h)
		local drop = rec.health - h
		rec.health = h
		if drop > 0 and h > 0 and now() - rec.hurtAt > 2 and now() - hurtSaid > 1.5 and talking() < MAX_ALL and rng:NextNumber() < 0.25 then
			rec.hurtAt, hurtSaid = now(), now()
			local v = set(rec)
			say(rec, "hurt", v.hurt, VOLUME.hurt, v.Low)
		end
	end))
	table.insert(rec.conns, hum.Died:Connect(function()
		local v = set(rec)
		if talking() < MAX_ALL and rng:NextNumber() < 0.6 then
			say(rec, "death", v.death, VOLUME.death, v.Low)
		end
		live[model] = nil
		for _, c in rec.conns do
			c:Disconnect()
		end
	end))
	model.Destroying:Once(function()
		live[model] = nil
	end)
end

local ZombieVoices = {}

function ZombieVoices.start()
	group.Name = "Voices"
	group.Volume = 1
	local squash = Instance.new("CompressorSoundEffect") -- nothing jumps out of the mix
	squash.Threshold, squash.Ratio, squash.Attack, squash.Release, squash.GainMakeup = -22, 8, 0.02, 0.35, 0
	squash.Parent = group
	group.Parent = Sfx.groups.SFX
	local folder = workspace:WaitForChild("Zombies")
	folder.ChildAdded:Connect(function(m)
		task.spawn(add, m)
	end)
	for _, m in folder:GetChildren() do
		task.spawn(add, m)
	end
	-- every take ready before the first groan (a background job after the priority set; round 1 starts ~19 s in)
	require(script.Parent.Parent.Preload).later("voices", function()
		local list = {}
		for _, v in Voices do
			for _, kind in { "idle", "alert", "attack", "under", "hurt", "death" } do
				for _, take in v[kind] do
					local s = Instance.new("Sound")
					s.SoundId = "rbxassetid://" .. take[1]
					table.insert(list, s)
				end
			end
		end
		game:GetService("ContentProvider"):PreloadAsync(list)
	end, 3)
	local acc, behindAt, alertAt = 0, 0, 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.15 then
			return
		end
		acc = 0
		local cam, t = workspace.CurrentCamera.CFrame, now()
		local at, back = cam.Position, nil
		local due, speaking, count = {}, 0, 0
		for model, rec in live do
			if not rec.head.Parent then
				live[model] = nil
				continue
			end
			count += 1
			rec.d = (rec.head.Position - at).Magnitude
			if rec.d < BEHIND and rec.busy <= t and t - behindAt > BEHIND_EVERY and t - (rec.backAt or 0) > 15
				and cam.LookVector:Dot(rec.head.Position - at) < -0.35 * rec.d and (not back or rec.d < back.d) then
				back = rec
			end
			if rec.busy > t then
				speaking += 1
			elseif rec.d < HEAR and t >= rec.nextAt then
				table.insert(due, rec)
			end
		end
		if back then
			behindAt, back.backAt, back.alerted = t, t, true
			say(back, "alert", set(back).alert, VOLUME.alert, set(back).Pitch)
			back.nextAt = t + rng:NextNumber(6, 10)
			speaking += 1
		end
		table.sort(due, function(a, b)
			return a.d < b.d
		end)
		for _, rec in due do
			if rec == back then
				continue
			end
			if speaking >= MAX_IDLE then
				rec.nextAt = t + rng:NextNumber(0.4, 1.5)
				continue
			end
			local v = set(rec)
			local close = rec.d < NEAR
			if close and not rec.alerted and t - alertAt > 4 then
				rec.alerted, alertAt = true, t
				say(rec, "alert", v.alert, VOLUME.alert, v.Pitch)
			else
				say(rec, "idle", rec.model:GetAttribute("Crawler") and v.idle or rec.idle, VOLUME.idle, v.Pitch)
			end
			speaking += 1
			rec.nextAt = t + (close and rng:NextNumber(6, 11) or rng:NextNumber(10, 18)) * (1 + count / 12)
		end
	end)
end

return ZombieVoices
