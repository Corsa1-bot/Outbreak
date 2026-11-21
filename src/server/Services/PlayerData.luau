-- Saved progression: Money, Level, Kills (+ KillsGoal attr), redeemed codes. No session lock yet (phase 1).
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Levels = require(ReplicatedStorage.Shared.Config.Levels)

local store = DataStoreService:GetDataStore("PlayerData_v1")
local PlayerData = {}
local codes = {} -- player -> { [code] = true }

local function key(player)
	return "u" .. player.UserId
end

local function load(player)
	for i = 1, 4 do
		local ok, data = pcall(store.GetAsync, store, key(player))
		if ok then
			return data or { Money = 0, Level = 1, Kills = 0 }
		end
		if RunService:IsStudio() then
			break
		end
		task.wait(2 ^ i)
	end
	return nil
end

function PlayerData.save(player)
	if not player:GetAttribute("Loaded") or player:GetAttribute("NoSave") then
		return
	end
	local data = {
		Money = player:GetAttribute("Money"),
		Level = player:GetAttribute("Level"),
		Kills = player:GetAttribute("Kills"),
		Codes = codes[player],
	}
	pcall(store.SetAsync, store, key(player), data)
end

function PlayerData.addKill(player)
	local kills = player:GetAttribute("Kills") + 1
	local level = player:GetAttribute("Level")
	if kills >= Levels.killsGoal(level) then
		kills -= Levels.killsGoal(level)
		level += 1
		player:SetAttribute("Level", level)
		player:SetAttribute("KillsGoal", Levels.killsGoal(level))
	end
	player:SetAttribute("Kills", kills)
end

function PlayerData.hasCode(player, code: string): boolean
	return codes[player] ~= nil and codes[player][code] == true
end

function PlayerData.addCode(player, code: string)
	if codes[player] then
		codes[player][code] = true
	end
end

function PlayerData.addMoney(player, amount: number)
	player:SetAttribute("Money", player:GetAttribute("Money") + amount)
end

local function onJoin(player)
	local data = load(player)
	if not data then
		if not RunService:IsStudio() then
			player:Kick("Couldn't load your data. Please rejoin.")
			return
		end
		data = { Money = 0, Level = 1, Kills = 0 }
		player:SetAttribute("NoSave", true)
		warn("[PlayerData] Studio NoSave session for", player.Name)
	end
	player:SetAttribute("Money", data.Money)
	player:SetAttribute("Level", data.Level)
	player:SetAttribute("Kills", data.Kills)
	player:SetAttribute("KillsGoal", Levels.killsGoal(data.Level))
	codes[player] = type(data.Codes) == "table" and data.Codes or {}
	player:SetAttribute("Loaded", true)
end

function PlayerData.start()
	Players.PlayerAdded:Connect(onJoin)
	for _, p in Players:GetPlayers() do
		task.spawn(onJoin, p)
	end
	Players.PlayerRemoving:Connect(function(player)
		PlayerData.save(player)
		codes[player] = nil
	end)
	game:BindToClose(function()
		for _, p in Players:GetPlayers() do
			task.spawn(PlayerData.save, p)
		end
		task.wait(2)
	end)
end

return PlayerData
