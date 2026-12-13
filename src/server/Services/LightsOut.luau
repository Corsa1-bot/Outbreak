-- Map 2 (Blackwell) Lights-Out rounds, the PDF's page 5 hazard (Config/Asylum.LightsOut): some rounds play in near
-- darkness, flashlights only. Before power: Chance a round from round 2 (turning the power on ends it at once, the
-- reward for fixing the generator early). After power: only the late rounds 16-19 (the generator trips). Never round 1
-- or a boss round, never more than Streak in a row. Blackwell only.
-- workspace attr LightsOut = true while it lasts (+ LightsOutAt = server time it fell): client World/LightsOut kills
-- the map lights, darkens the ambient and turns everyone's flashlight on. Boss scripts may set LightsOut themselves
-- (the R15 Patient cuts the lights): roundEnd clears it.
-- Studio: workspace attr DevLightsOut = "on" | "off" | "next" (the next round is one).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Cfg = require(ReplicatedStorage.Shared.Config.Asylum)
local BossConfig = require(ReplicatedStorage.Shared.Config.Boss)

local rng = Random.new()

local LightsOut = {}
local on = false
local streak = 0
local forceNext = false

local function set(dark: boolean, why: string)
	if (workspace:GetAttribute("LightsOut") == true) == dark then
		return
	end
	workspace:SetAttribute("LightsOut", dark or nil)
	workspace:SetAttribute("LightsOutAt", workspace:GetServerTimeNow())
	print(("[LightsOut] %s (%s)"):format(dark and "lights out" or "lights back", why))
end

-- Does this round play in the dark?
function LightsOut.roll(round: number): boolean
	local L = Cfg.LightsOut
	if round <= 1 or round % BossConfig.Every == 0 then
		return false
	end
	if forceNext then
		forceNext = false
		return true
	end
	if streak >= L.Streak then
		return false
	end
	local powered = workspace:GetAttribute("Power") == true
	local late = round >= Cfg.Late.From and round <= Cfg.Late.To
	local chance = if late then (if powered then L.LateChance else L.LatePreChance) elseif powered then 0 else L.Chance
	return rng:NextNumber() < chance
end

-- After the round card, as the horde starts (Match): decide, and go dark.
function LightsOut.roundStart(round: number)
	if not on then
		return
	end
	if LightsOut.roll(round) then
		streak += 1
		set(true, "round " .. round)
	else
		streak = 0
	end
end

-- The round is over (or a new match): the lights come back.
function LightsOut.roundEnd()
	if on then
		set(false, "round end")
	end
end

function LightsOut.reset()
	streak, forceNext = 0, false
	LightsOut.roundEnd()
end

function LightsOut.start()
	on = workspace.Map.Level1:GetAttribute("Map") == "Blackwell"
	if not on then
		return
	end
	workspace:SetAttribute("LightsOut", nil)
	-- the generator coming on during a pre-power lights-out ends it (World/Power's cascade brings the lamps up)
	workspace:GetAttributeChangedSignal("Power"):Connect(function()
		if workspace:GetAttribute("Power") == true and workspace:GetAttribute("LightsOut") then
			local round = workspace:GetAttribute("Round") or 0
			if round < Cfg.Late.From or round > Cfg.Late.To then
				set(false, "power on")
			end
		end
	end)
	workspace:GetAttributeChangedSignal("GameState"):Connect(function()
		if workspace:GetAttribute("GameState") ~= "Playing" then
			LightsOut.reset()
		end
	end)
	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("DevLightsOut"):Connect(function()
			local cmd = workspace:GetAttribute("DevLightsOut")
			if type(cmd) ~= "string" or cmd == "" then
				return
			end
			workspace:SetAttribute("DevLightsOut", nil)
			if cmd == "on" then
				set(true, "DevLightsOut")
			elseif cmd == "off" then
				set(false, "DevLightsOut")
			elseif cmd == "next" then
				forceNext = true
				print("[LightsOut] the next round will be dark")
			end
		end)
	end
end

return LightsOut
