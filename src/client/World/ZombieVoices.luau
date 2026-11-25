-- Zombies heard by everyone: each one keeps its own pitch and a handful of takes of its type (Config/Voices), groans on its
-- own clock (more often close to you), snarls when it first gets near, shouts as it swings, yelps when hit and dies loudly.
-- Only a few idle voices at once, nearest first, so a horde is a crowd of separate throats and not noise.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Voices = require(ReplicatedStorage.Shared.Config.Voices)
local Sfx = require(script.Parent.Parent.FX.Sfx)

local HEAR = 95 -- studs
local NEAR = 26 -- from here they are on to you
local MAX_IDLE = 6
local MAX_ALL = 9 -- a mob swinging at you: not every swing is a shout
local VOLUME = { idle = 0.62, alert = 0.85, attack = 0.95, hurt = 0.6, death = 0.95 }
local TAKES = 5 -- idle takes one zombie draws from

local rng = Random.new()
local live = {} -- zombie -> record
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
	if not head or not head.Parent or not list or #list == 0 then
		return nil
	end
	if rec.sound then
		rec.sound:Destroy()
		rec.sound = nil
	end
	local take = choose(list)
	local s = Instance.new("Sound")
	s.Name = "Voice"
	s.SoundId = "rbxassetid://" .. take[1]
	s.Volume = math.min(volume * take[4] * rng:NextNumber(0.92, 1.05), 2)
	s.PlaybackSpeed = pitch * rec.pitch * rng:NextNumber(0.985, 1.015)
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance, s.RollOffMaxDistance = kind == "idle" and 7 or 10, HEAR
	s.SoundGroup = Sfx.groups.SFX
	if rec.kind == "Armoured" and rec.model:GetAttribute("Helmet") then
		local eq = Instance.new("EqualizerSoundEffect") -- behind the visor
		eq.HighGain, eq.MidGain, eq.LowGain = -16, -3, 3
		eq.Parent = s
	end
	s.Parent = head
	s.TimePosition = take[2]
	s:Play()
	rec.sound, rec.busy = s, now() + (take[3] - take[2]) / s.PlaybackSpeed
	task.delay((take[3] - take[2]) / s.PlaybackSpeed + 0.1, function()
		if s.Parent then
			s:Destroy()
		end
		if rec.sound == s then
			rec.sound = nil
		end
	end)
	return s
end

local function add(model)
	local hum = model:FindFirstChildOfClass("Humanoid") or model:WaitForChild("Humanoid", 4)
	local head = model:FindFirstChild("Head") or model:WaitForChild("Head", 4)
	if not hum or not head or model:GetAttribute("Boss") or live[model] then
		return
	end
	local rec = {
		model = model, hum = hum, head = head, kind = model:GetAttribute("Type") or model.Name, pitch = rng:NextNumber(0.94, 1.06),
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
		if rec.busy > now() or talking() >= MAX_ALL or rng:NextNumber() < 0.35 then
			return
		end
		local v = set(rec)
		say(rec, "attack", v.attack, VOLUME.attack, v.Pitch)
		rec.nextAt = now() + rng:NextNumber(2, 4)
	end))
	table.insert(rec.conns, hum.HealthChanged:Connect(function(h)
		local drop = rec.health - h
		rec.health = h
		if drop > 0 and h > 0 and now() - rec.hurtAt > 0.7 and rng:NextNumber() < 0.45 then
			rec.hurtAt = now()
			local v = set(rec)
			say(rec, "hurt", v.hurt, VOLUME.hurt, v.Low)
		end
	end))
	table.insert(rec.conns, hum.Died:Connect(function()
		local v = set(rec)
		say(rec, "death", v.death, VOLUME.death, v.Low)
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
	local folder = workspace:WaitForChild("Zombies")
	folder.ChildAdded:Connect(function(m)
		task.spawn(add, m)
	end)
	for _, m in folder:GetChildren() do
		task.spawn(add, m)
	end
	-- every take ready before the first groan
	task.spawn(function()
		local list = {}
		for _, v in Voices do
			for _, kind in { "idle", "attack", "hurt", "death" } do
				for _, take in v[kind] do
					local s = Instance.new("Sound")
					s.SoundId = "rbxassetid://" .. take[1]
					table.insert(list, s)
				end
			end
		end
		game:GetService("ContentProvider"):PreloadAsync(list)
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.15 then
			return
		end
		acc = 0
		local at, t = workspace.CurrentCamera.CFrame.Position, now()
		local due, speaking, count = {}, 0, 0
		for model, rec in live do
			if not rec.head.Parent then
				live[model] = nil
				continue
			end
			count += 1
			rec.d = (rec.head.Position - at).Magnitude
			if rec.busy > t then
				speaking += 1
			elseif rec.d < HEAR and t >= rec.nextAt then
				table.insert(due, rec)
			end
		end
		table.sort(due, function(a, b)
			return a.d < b.d
		end)
		for _, rec in due do
			if speaking >= MAX_IDLE then
				rec.nextAt = t + rng:NextNumber(0.4, 1.5)
				continue
			end
			local v = set(rec)
			local close = rec.d < NEAR
			if close and not rec.alerted then
				rec.alerted = true
				say(rec, "alert", v.attack, VOLUME.alert, v.Pitch)
			else
				say(rec, "idle", rec.model:GetAttribute("Crawler") and v.idle or rec.idle, VOLUME.idle, v.Pitch)
			end
			speaking += 1
			rec.nextAt = t + (close and rng:NextNumber(2.5, 5) or rng:NextNumber(4.5, 9)) * (1 + count / 16)
		end
	end)
end

return ZombieVoices
