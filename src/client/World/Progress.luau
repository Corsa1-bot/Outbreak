-- Map 2 progression, client side (server Services/Progress, Config/Progress):
--   workspace attr FusesFound going up: a team toast "FUSE FOUND (NAME) n/3" + the pickup ding (FuseBy = who,
--     FusesNeed = how many); a late joiner just sees the generator prompt's FUSES n/3.
--   workspace attr SealOpenAt (server time) + SealPos: the Sub-Level B hatch grinds open: World/SealFX (wheel, jets,
--     sparks, dust up the stair, sounds; the radio call after it: server Services/Radio "SubB"). Only for a fresh open (a late joiner gets silence).
--   E on a locked gate's prompt (Kind "Seal" = the Sub-Level B hand-wheel, "VaultDoor" = the vault door): a locked
--     rattle + a toast saying what opens it (the prompt's own two lines), so a press is never silent.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Progress)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Notice = require(script.Parent.Parent.UI.Notice)
local SealFX = require(script.Parent.SealFX)

local player = Players.LocalPlayer

local Progress = {}

function Progress.start()
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local kind = prompt:GetAttribute("Kind")
		if (kind == "Seal" or kind == "VaultDoor") and not prompt:GetAttribute("Open") then
			Sfx.play("LockRattle")
			Notice.toast(("%s: %s"):format(tostring(prompt:GetAttribute("Label") or prompt.ActionText), prompt.ObjectText), true)
		end
	end)
	local last = workspace:GetAttribute("FusesFound") or 0
	workspace:GetAttributeChangedSignal("FusesFound"):Connect(function()
		local n = workspace:GetAttribute("FusesFound") or 0
		local need = workspace:GetAttribute("FusesNeed") or Config.Fuses
		if n > last and not player:GetAttribute("InMenu") then
			local who = tostring(workspace:GetAttribute("FuseBy") or ""):upper()
			if n >= need then
				Notice.toast(("ALL %d FUSES FOUND: THROW THE POWER SWITCH"):format(need), false)
			else
				Notice.toast(("FUSE FOUND%s  %d/%d"):format(if who ~= "" then " (" .. who .. ")" else "", n, need), false)
			end
			Sfx.play("PickupDing")
		end
		last = n
	end)
	workspace:GetAttributeChangedSignal("SealOpenAt"):Connect(function()
		local at = workspace:GetAttribute("SealOpenAt")
		if type(at) ~= "number" then
			SealFX.stop() -- a new match: the hatch is back
			return
		end
		if workspace:GetServerTimeNow() - at > 3 then
			return
		end
		local home, size = workspace:GetAttribute("SealFrame"), workspace:GetAttribute("SealSize")
		if typeof(home) == "CFrame" and typeof(size) == "Vector3" then
			SealFX.play(home, size, at)
		end
	end)
end

return Progress
