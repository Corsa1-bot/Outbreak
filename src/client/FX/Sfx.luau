-- One-shot sounds from Config.Sounds, each in its volume group (SFX/Ambience/UI/Music). 2D when no position is given.
-- An entry may list several takes (Ids = {...}): each play picks one, never the same take twice in a row, with
-- pitch +-Vary and volume +-VolVary, so sustained fire never repeats. Delay = seconds before it starts (echoes).
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sounds = require(ReplicatedStorage.Shared.Config.Sounds)
local Skips = require(ReplicatedStorage.Shared.Config.SoundSkips)
local Fx = require(script.Parent.Fx)
local Quality = require(script.Parent.Quality)
local Settings = require(script.Parent.Parent.Settings)
local Preload = require(script.Parent.Parent.Preload)

local MAX_VARY = 0.03 -- pitch changes stay subtle (user)
local VOICES = 10 -- copies of one sound playing at once, at most (fewer on a low device budget)
local playing = {} -- name -> { Sound } oldest first

local Sfx = {}

-- One SoundGroup per volume slider; Master multiplies into each. Body = our own heartbeat + breathing (FX/LowHealth):
-- on the SFX slider but outside the world group, so the room's reverb (FX/Space) and the muffles never touch it.
local groups = {}
local SLIDERS = { SFX = "Sfx", Ambience = "Ambience", UI = "Ui", Music = "Music", Body = "Sfx" }
local ducked = {} -- group name -> 0..1 multiplier while something talks over it (Sfx.duck)
local function setVolumes()
	for name, g in groups do
		g.Volume = Settings.get(SLIDERS[name]) * Settings.get("Master") * (ducked[name] or 1)
	end
end
for name in SLIDERS do
	local g = SoundService:FindFirstChild(name) or Instance.new("SoundGroup")
	g.Name = name
	g.Parent = SoundService
	groups[name] = g
end
Settings.onAny(function(id)
	if id == "Master" or id == "Sfx" or id == "Ambience" or id == "Ui" or id == "Music" then
		setVolumes()
	end
end)
setVolumes()
Sfx.groups = groups

local skip = {} -- template -> seconds of silence at its start
local templates = {} -- name -> { Sound, ... } (one per take)
local lastTake = {}
for name, s in Sounds do
	local group = groups[s.Group or "SFX"]
	local ids = s.Ids or { s.Id }
	if #ids == 0 or ids[1] == 0 then
		continue -- a placeholder (Id = 0: not uploaded yet): Sfx.play returns nil
	end
	templates[name] = {}
	for i, id in ids do
		local sound = Instance.new("Sound")
		sound.Name = name .. i
		sound.SoundId = "rbxassetid://" .. id
		sound.Volume = s.Volume or 0.5
		sound.SoundGroup = group
		sound.RollOffMinDistance = s.Loop and 6 or (s.Near or 4)
		sound.RollOffMaxDistance = s.Loop and (s.Far or 40) or (s.Far or 60)
		sound.Looped = s.Loop == true
		skip[sound] = Skips[id]
		table.insert(templates[name], sound)
	end
end
-- the templates go into their groups (and start loading) after the priority set (Client/Preload): ~400 takes asked
-- for at once at boot queued in front of the arms, the equipped gun and its sounds. A take played before then loads
-- on its own clone.
Preload.later("sfx", function()
	local list = {}
	for _, takes in templates do
		for _, sound in takes do
			sound.Parent = sound.SoundGroup
			table.insert(list, sound)
		end
	end
	pcall(function()
		game:GetService("ContentProvider"):PreloadAsync(list)
	end)
end, 1)

local function pick(name)
	local takes = templates[name]
	if not takes then
		return nil
	end
	local i = math.random(#takes)
	if #takes > 1 and i == lastTake[name] then
		i = i % #takes + 1
	end
	lastTake[name] = i
	return takes[i]
end

-- one take of `name` (template Sound, its Config/Sounds entry, the start offset) for a caller that plays it on its own
-- Sound (FX/DistantShot's pooled distant layer); nil when the sound has no upload
function Sfx.take(name)
	local template = pick(name)
	if not template then
		return nil
	end
	local cfg = Sounds[name]
	return template, cfg, cfg.StartAt or skip[template] or 0
end

-- at: nil (2D), a Vector3 or an Instance (BasePart/Attachment) to play from.
function Sfx.play(name, at)
	local template, cfg = pick(name), Sounds[name]
	if not template then
		return nil
	end
	if cfg.Delay then
		task.delay(cfg.Delay * (0.85 + math.random() * 0.3), function()
			Sfx.now(name, template, cfg, at)
		end)
		return template
	end
	return Sfx.now(name, template, cfg, at)
end

function Sfx.now(name, template, cfg, at)
	local sound = template:Clone()
	sound.PlaybackSpeed = (cfg.Pitch or 1) + (math.random() * 2 - 1) * math.min(cfg.Vary or 0, MAX_VARY)
	sound.Volume = template.Volume * (1 + (math.random() * 2 - 1) * (cfg.VolVary or 0))
	local holder
	if typeof(at) == "Vector3" then
		holder = Instance.new("Attachment")
		holder.Parent = Fx.host
		holder.WorldPosition = at
		sound.Parent = holder
	else
		sound.Parent = at or template.SoundGroup
	end
	sound.TimePosition = cfg.StartAt or skip[template] or 0
	sound:Play()
	-- voices per sound (perf pass 2026-12-03): sustained fire kept ~40 copies of each shot layer playing (3 s each); the
	-- oldest copy of a name goes once more than VOICES of it play. Its tail is long under the newer shots by then.
	local list = playing[name]
	if not list then
		list = {}
		playing[name] = list
	end
	table.insert(list, sound)
	local max = Quality.cap(VOICES, 4)
	while #list > max do
		local old = table.remove(list, 1)
		if old.Parent then
			old:Destroy()
		end
	end
	local function gone()
		local i = table.find(list, sound)
		if i then
			table.remove(list, i)
		end
	end
	sound.Destroying:Once(gone)
	-- gone as soon as it ends (not after the 3 s minimum below): fewer live sounds in a fight
	sound.Ended:Once(function()
		task.defer(function()
			if sound.Parent then
				sound:Destroy()
			end
		end)
	end)
	if cfg.Length then
		-- clips with several shots in a row: keep only the first
		task.delay(cfg.Length / sound.PlaybackSpeed, function()
			if sound.Parent then
				sound:Stop()
			end
		end)
	end
	-- clean-up after its length; a take still loading has TimeLength 0, so wait for it (a 6 s radio call would stop at 3 s)
	local function bury()
		task.delay(math.max(sound.TimeLength, 3) / sound.PlaybackSpeed + 0.2, function()
			sound:Destroy()
			if holder then
				holder:Destroy()
			end
		end)
	end
	if sound.IsLoaded then
		bury()
	else
		local done = false
		sound.Loaded:Once(function()
			if not done then
				done = true
				bury()
			end
		end)
		task.delay(20, function()
			if not done then
				done = true
				bury()
			end
		end)
	end
	return sound
end

-- Duck a volume group (e.g. "Music") to `to` x its slider level over `fade` s; Sfx.duck(group, 1, fade) restores it.
local duckToken = {}
function Sfx.duck(group: string, to: number, fade: number?)
	local from = ducked[group] or 1
	duckToken[group] = (duckToken[group] or 0) + 1
	local mine = duckToken[group]
	local time = fade or 0.3
	task.spawn(function()
		local t0 = os.clock()
		repeat
			local k = math.clamp((os.clock() - t0) / time, 0, 1)
			ducked[group] = from + (to - from) * k
			setVolumes()
			task.wait()
		until k >= 1 or duckToken[group] ~= mine
		if duckToken[group] == mine and to >= 1 then
			ducked[group] = nil
			setVolumes()
		end
	end)
end

-- The world holds its breath before a scare (user pick 2026-12-14 "silence before events"): the ambient bed + its
-- one-shots and the zombie voices dip for `seconds`, then come back fast as the event's own sound hits (that one is in
-- SFX, never dipped). Calls overlap by extending the hush. The vent tell, lights-out, a Sleeper stirring, boss tells.
local HUSH = { Ambience = 0.12, Voices = 0.35 }
local hushUntil, hushing = 0, false
local function voices()
	return groups.SFX:FindFirstChild("Voices")
end
function Sfx.hush(seconds: number)
	hushUntil = math.max(hushUntil, os.clock() + seconds)
	if hushing then
		return
	end
	hushing = true
	Sfx.duck("Ambience", HUSH.Ambience, 0.25)
	local v = voices()
	if v then
		v.Volume = HUSH.Voices
	end
	task.spawn(function()
		while os.clock() < hushUntil do
			task.wait()
		end
		hushing = false
		Sfx.duck("Ambience", 1, 0.15)
		local g = voices()
		if g then
			g.Volume = 1
		end
	end)
end
-- for the quick check: true while the world is hushed
function Sfx.hushed(): boolean
	return hushing
end

-- Looping sound (ambience/hums). at = Instance to play from, nil = 2D. Returns the Sound.
function Sfx.loop(name, at)
	local template, cfg = pick(name), Sounds[name]
	if not template then
		return nil
	end
	local sound = template:Clone()
	sound.PlaybackSpeed = cfg.Pitch or 1
	-- always loop: entries without Loop = true (VaultHum, BossGrowl, GasHiss) started at a random point and stopped at
	-- the clip's end (review 2026-12-07)
	sound.Looped = true
	sound.Parent = at or template.SoundGroup
	-- start at a random point so identical hums don't phase
	sound.Loaded:Once(function()
		sound.TimePosition = math.random() * sound.TimeLength
	end)
	sound:Play()
	return sound
end

return Sfx
