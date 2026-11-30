-- Saved progression: Money, Level, Kills (+ KillsGoal attr), redeemed codes, and the Customise screen's unlocks:
-- Owned (keys bought in Config/Shop), Loadout {Gun, Knife} and one-off Flags (AdminGrant). No session lock yet (phase 1).
local RENAMED = { Knuckler = "Karambit" } -- old weapon key -> new (saves keep working)
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Levels = require(ReplicatedStorage.Shared.Config.Levels)

local store = DataStoreService:GetDataStore("PlayerData_v1")
local PlayerData = {}
local codes = {} -- player -> { [code] = true }
local owned = {} -- player -> { [key] = true }
local loadout = {} -- player -> { Gun = key?, Knife = key? }
local flags = {} -- player -> { [name] = true }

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
		Owned = owned[player],
		Loadout = loadout[player],
		Flags = flags[player],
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

function PlayerData.owns(player, key: string): boolean
	return owned[player] ~= nil and owned[player][key] == true
end

function PlayerData.grant(player, key: string)
	if owned[player] then
		owned[player][key] = true
	end
end

-- the saved Customise picks (a table you may write: Gun/Knife keys)
function PlayerData.loadout(player)
	return loadout[player]
end

function PlayerData.flag(player, name: string): boolean
	return flags[player] ~= nil and flags[player][name] == true
end

function PlayerData.setFlag(player, name: string)
	if flags[player] then
		flags[player][name] = true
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
	owned[player] = type(data.Owned) == "table" and data.Owned or {}
	loadout[player] = type(data.Loadout) == "table" and data.Loadout or {}
	-- renamed weapons (2026-11-30: the Knuckler became the Karambit): an old save owns / carries the new key
	for old, new in RENAMED do
		local o = owned[player]
		if o[old] ~= nil then
			o[new], o[old] = o[old], nil
		end
		for i, k in o do
			if k == old then
				o[i] = new
			end
		end
		for slot, k in loadout[player] do
			if k == old then
				loadout[player][slot] = new
			end
		end
	end
	flags[player] = type(data.Flags) == "table" and data.Flags or {}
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
		owned[player] = nil
		loadout[player] = nil
		flags[player] = nil
	end)
	game:BindToClose(function()
		for _, p in Players:GetPlayers() do
			task.spawn(PlayerData.save, p)
		end
		task.wait(2)
	end)
end

return PlayerData
