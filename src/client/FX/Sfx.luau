-- One-shot sounds from Config.Sounds, each in its volume group (SFX/Ambience/UI/Music). 2D when no position is given.
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sounds = require(ReplicatedStorage.Shared.Config.Sounds)
local Fx = require(script.Parent.Fx)
local Settings = require(script.Parent.Parent.Settings)

local Sfx = {}

-- One SoundGroup per volume slider; Master multiplies into each.
local groups = {}
local SLIDERS = { SFX = "Sfx", Ambience = "Ambience", UI = "Ui", Music = "Music" }
local function setVolumes()
	for name, g in groups do
		g.Volume = Settings.get(SLIDERS[name]) * Settings.get("Master")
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

local templates = {}
for name, s in Sounds do
	local group = groups[s.Group or "SFX"]
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = "rbxassetid://" .. s.Id
	sound.Volume = s.Volume or 0.5
	sound.SoundGroup = group
	sound.RollOffMinDistance = s.Loop and 6 or 4
	sound.RollOffMaxDistance = s.Loop and 40 or 60
	sound.Looped = s.Loop == true
	sound.Parent = group
	templates[name] = sound
end

-- at: nil (2D), a Vector3 or an Instance (BasePart/Attachment) to play from.
function Sfx.play(name, at)
	local template, cfg = templates[name], Sounds[name]
	if not template then
		return nil
	end
	local sound = template:Clone()
	sound.PlaybackSpeed = (cfg.Pitch or 1) + (math.random() * 2 - 1) * (cfg.Vary or 0)
	local holder
	if typeof(at) == "Vector3" then
		holder = Instance.new("Attachment")
		holder.Parent = Fx.host
		holder.WorldPosition = at
		sound.Parent = holder
	else
		sound.Parent = at or template.SoundGroup
	end
	sound.TimePosition = cfg.StartAt or 0
	sound:Play()
	if cfg.Length then
		-- clips with several shots in a row: keep only the first
		task.delay(cfg.Length / sound.PlaybackSpeed, function()
			if sound.Parent then
				sound:Stop()
			end
		end)
	end
	task.delay(math.max(sound.TimeLength, 3) / sound.PlaybackSpeed + 0.2, function()
		sound:Destroy()
		if holder then
			holder:Destroy()
		end
	end)
	return sound
end

-- Looping sound (ambience/hums). at = Instance to play from, nil = 2D. Returns the Sound.
function Sfx.loop(name, at)
	local template, cfg = templates[name], Sounds[name]
	if not template then
		return nil
	end
	local sound = template:Clone()
	sound.PlaybackSpeed = cfg.Pitch or 1
	sound.Parent = at or template.SoundGroup
	-- start at a random point so identical hums don't phase
	sound.Loaded:Once(function()
		sound.TimePosition = math.random() * sound.TimeLength
	end)
	sound:Play()
	return sound
end

return Sfx
