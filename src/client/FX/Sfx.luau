-- One-shot sounds from Config.Sounds, all in the SFX SoundGroup. 2D when no position is given.
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sounds = require(ReplicatedStorage.Shared.Config.Sounds)
local Fx = require(script.Parent.Fx)

local Sfx = {}

local group = SoundService:FindFirstChild("SFX") or Instance.new("SoundGroup")
group.Name = "SFX"
group.Parent = SoundService

local templates = {}
for name, s in Sounds do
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
		return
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
		sound.Parent = at or group
	end
	sound:Play()
	task.delay(math.max(sound.TimeLength, 3) / sound.PlaybackSpeed + 0.2, function()
		sound:Destroy()
		if holder then
			holder:Destroy()
		end
	end)
end

-- Looping sound (ambience/hums). at = Instance to play from, nil = 2D. Returns the Sound.
function Sfx.loop(name, at)
	local template, cfg = templates[name], Sounds[name]
	if not template then
		return nil
	end
	local sound = template:Clone()
	sound.PlaybackSpeed = cfg.Pitch or 1
	sound.Parent = at or group
	-- start at a random point so identical hums don't phase
	sound.Loaded:Once(function()
		sound.TimePosition = math.random() * sound.TimeLength
	end)
	sound:Play()
	return sound
end

return Sfx
