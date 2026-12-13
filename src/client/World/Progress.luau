-- Map 2 progression, client side (server Services/Progress, Config/Progress):
--   workspace attr FusesFound going up: a team toast "FUSE FOUND (NAME) n/3" + the pickup ding (FuseBy = who,
--     FusesNeed = how many); a late joiner just sees the generator prompt's FUSES n/3.
--   workspace attr SealOpenAt (server time) + SealPos: the Sub-Level B hatch grinds open: the grind, a thud as it
--     stops, then the radio line through UI/RoundIntro.radio. Only for a fresh open (a late joiner gets silence).
--   E on a locked gate's prompt (Kind "Seal" = the Sub-Level B hand-wheel, "VaultDoor" = the vault door): a locked
--     rattle + a toast saying what opens it (the prompt's own two lines), so a press is never silent.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Progress)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Notice = require(script.Parent.Parent.UI.Notice)
local RoundIntro = require(script.Parent.Parent.UI.RoundIntro)

local player = Players.LocalPlayer

-- no voice clip yet: RoundIntro plays the squelch + these subtitles (Config/Sounds RadioSealOpen when one is made)
local SEAL_LINE = {
	Sound = "RadioSealOpen",
	Chunks = {
		{ 0.2, "Hear that? Something gave way under the morgue..." },
		{ 3.2, "The stairs down to Sub-Level B are open." },
		{ 5.6, "Whatever they locked away down there... go and find it." },
	},
	Words = { { 0.2, 2.9 }, { 3.2, 5.3 }, { 5.6, 8.4 } },
	VoiceEnd = 8.4,
}

local Progress = {}

function Progress.start()
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local kind = prompt:GetAttribute("Kind")
		if kind == "Seal" or kind == "VaultDoor" then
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
		if type(at) ~= "number" or workspace:GetServerTimeNow() - at > 3 then
			return
		end
		local pos = workspace:GetAttribute("SealPos")
		pos = typeof(pos) == "Vector3" and pos or nil
		if pos then
			Sfx.play("SealGrind", pos)
			task.delay(Config.SealJudder + Config.SealMove - 0.15, Sfx.play, "SealThud", pos)
		end
		task.delay(Config.RadioDelay, function()
			if workspace:GetAttribute("SealOpen") ~= false and not player:GetAttribute("InMenu") then
				RoundIntro.radio(SEAL_LINE)
			end
		end)
	end)
end

return Progress
