-- Own jump + landing sounds + a jump cooldown after landing (Config/Movement.JumpCooldown).
-- Own jump + landing sounds (user 2026-11-25: "custom sound for jumping, not roblox default").
-- The default character sounds stay for footsteps; their Jumping / Landing ids are blanked and ours play instead.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sfx = require(script.Parent.Parent.FX.Sfx)
local COOLDOWN = require(ReplicatedStorage.Shared.Config.Movement).JumpCooldown

local JumpSounds = {}

local MIN_FALL = 0.28 -- seconds in the air before a landing is heard (no thud on every stair)

local function mute(s)
	if s:IsA("Sound") and (s.Name == "Jumping" or s.Name == "Landing") then
		s.SoundId = ""
		s:GetPropertyChangedSignal("SoundId"):Connect(function()
			if s.SoundId ~= "" then
				s.SoundId = ""
			end
		end)
	end
end

local function hook(character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not humanoid or not root then
		return
	end
	for _, s in root:GetChildren() do
		mute(s)
	end
	root.ChildAdded:Connect(mute)
	local airSince
	humanoid.StateChanged:Connect(function(_, new)
		if new == Enum.HumanoidStateType.Jumping then
			Sfx.play("Jump")
			airSince = os.clock()
		elseif new == Enum.HumanoidStateType.Freefall then
			airSince = airSince or os.clock()
		elseif new == Enum.HumanoidStateType.Landed then
			if airSince and os.clock() - airSince > MIN_FALL then
				Sfx.play("Land")
			end
			airSince = nil
			-- jump cooldown: no new jump until COOLDOWN after touching down
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
			local token = {}
			JumpSounds.lock = token
			task.delay(COOLDOWN, function()
				if JumpSounds.lock == token and humanoid.Parent then
					humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
				end
			end)
		end
	end)
end

function JumpSounds.start()
	local player = Players.LocalPlayer
	if player.Character then
		task.spawn(hook, player.Character)
	end
	player.CharacterAdded:Connect(hook)
end

return JumpSounds
