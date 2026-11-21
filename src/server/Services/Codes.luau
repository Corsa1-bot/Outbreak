-- Redeem codes from Config/Codes: one use per player (saved in PlayerData), money paid on the server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Codes = require(ReplicatedStorage.Shared.Config.Codes)
local PlayerData = require(script.Parent.PlayerData)

local Service = {}
local last = {}

local function redeem(player, raw)
	if type(raw) ~= "string" or #raw > 32 or not player:GetAttribute("Loaded") then
		return false, "INVALID CODE"
	end
	local code = raw:gsub("%s", ""):upper()
	local reward = Codes[code]
	if not reward or (reward.Expires and os.time() > reward.Expires) then
		return false, "INVALID OR EXPIRED CODE"
	end
	if PlayerData.hasCode(player, code) then
		return false, "ALREADY REDEEMED"
	end
	PlayerData.addCode(player, code)
	PlayerData.addMoney(player, reward.Money or 0)
	task.spawn(PlayerData.save, player)
	return true, ("REDEEMED: +$%d"):format(reward.Money or 0)
end

function Service.start()
	Remotes.get("RedeemCode").OnServerEvent:Connect(function(player, raw)
		if os.clock() - (last[player] or 0) < 1 then
			return
		end
		last[player] = os.clock()
		local ok, text = redeem(player, raw)
		Remotes.get("CodeResult"):FireClient(player, { ok = ok, text = text })
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		last[player] = nil
	end)
end

return Service
