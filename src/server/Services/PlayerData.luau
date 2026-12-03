-- Saved progression: Money, Level, Kills (+ KillsGoal attr), redeemed codes, and the Customise screen's unlocks:
-- Owned (keys bought in Config/Shop), Loadout {Gun, Knife, Ability} and one-off Flags (AdminGrant). No session lock yet;
-- unlocks are merged on every save so they are never lost (see PlayerData.save).
local RENAMED = { Knuckler = "Karambit" } -- old weapon key -> new (saves keep working)
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Levels = require(ReplicatedStorage.Shared.Config.Levels)
local Market = require(ReplicatedStorage.Shared.Config.Market)

local store = DataStoreService:GetDataStore("PlayerData_v1")
local PlayerData = {}
local codes = {} -- player -> { [code] = true }
local owned = {} -- player -> { [key] = true }
local loadout = {} -- player -> { Gun = key?, Knife = key? }
local flags = {} -- player -> { [name] = true }
local skills = {} -- player -> { [node key] = true } (Services/Skills)
local pass = {} -- player -> { Season, Got } (battle pass; its XP lives in attr PassXP)
local crates = {} -- player -> { [crate key] = count } (bought / won crates waiting to be opened)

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

-- Saving (user 2026-12-01: "all ability/weapon/customise unlocks need to be permanent ... once bought its theirs"):
-- UpdateAsync merges with what is stored, so an unlock is never dropped (a late save from another server, or an old
-- copy, can only add to Owned / Codes / Flags, never take away); retried with backoff; one save at a time per player
-- (a second request while one runs saves again straight after it); every 60 s in the background, on every buy, on
-- leave, and at shutdown (BindToClose waits for them).
local saving = {} -- player -> true while a save runs; "again" if another was asked for meanwhile
local pending = 0

local function union(old, new)
	local out = {}
	if type(old) == "table" then
		for k, v in old do
			out[k] = v
		end
	end
	if type(new) == "table" then
		for k, v in new do
			out[k] = v
		end
	end
	return out
end

local function snapshot(player)
	return {
		Money = player:GetAttribute("Money"),
		Credits = player:GetAttribute("Credits"),
		Level = player:GetAttribute("Level"),
		Kills = player:GetAttribute("Kills"),
		Codes = codes[player],
		Owned = owned[player],
		Loadout = loadout[player],
		Flags = flags[player],
		Skills = skills[player],
		-- the shop (Services/Market): battle pass progress + the 1-hour XP boost's end (unix)
		Pass = pass[player] and { Season = pass[player].Season, XP = player:GetAttribute("PassXP") or 0, Got = pass[player].Got } or nil,
		BoostUntil = player:GetAttribute("XPBoostUntil"),
		Crates = crates[player],
		SkillBonus = player:GetAttribute("SkillBonus"), -- extra skill points an admin gave (Services/Admin gift)
	}
end

local function write(player, data)
	for i = 1, 4 do
		local ok, err = pcall(store.UpdateAsync, store, key(player), function(old)
			old = type(old) == "table" and old or {}
			local out = table.clone(data)
			out.Owned = union(old.Owned, data.Owned)
			out.Codes = union(old.Codes, data.Codes)
			out.Flags = union(old.Flags, data.Flags)
			return out
		end)
		if ok then
			return true
		end
		warn("[PlayerData] save failed for", player.Name, err)
		if i < 4 then
			task.wait(1.5 * i)
		end
	end
	return false
end

function PlayerData.save(player)
	if not player:GetAttribute("Loaded") or player:GetAttribute("NoSave") or not owned[player] then
		return
	end
	if saving[player] then
		saving[player] = "again"
		return
	end
	saving[player] = true
	pending += 1
	repeat
		saving[player] = true
		write(player, snapshot(player))
	until saving[player] ~= "again"
	saving[player] = nil
	pending -= 1
end

-- XP multiplier: 2 with the 2x XP pass or while the 1-hour boost runs (Services/Market sets the attrs)
function PlayerData.xpMult(player): number
	return (player:GetAttribute("XPPass") or (player:GetAttribute("XPBoostUntil") or 0) > os.time()) and 2 or 1
end

-- battle pass XP (x the XP multiplier); Services/Market watches PassXP and hands out the tier rewards
function PlayerData.addPassXP(player, amount: number)
	if pass[player] then
		player:SetAttribute("PassXP", (player:GetAttribute("PassXP") or 0) + amount * PlayerData.xpMult(player))
	end
end

-- the battle pass record { Season, Got = { ["F3"] = true, ["P3"] = true } } (a table you may write)
function PlayerData.pass(player)
	return pass[player]
end

-- crates you own: count, add (n may be negative), and the attr the SHOP reads
function PlayerData.publishCrates(player)
	local list = {}
	for key, n in crates[player] or {} do
		if n > 0 then
			table.insert(list, key .. "=" .. n)
		end
	end
	table.sort(list)
	player:SetAttribute("Crates", table.concat(list, ","))
end

function PlayerData.crates(player, key: string): number
	return crates[player] and crates[player][key] or 0
end

function PlayerData.addCrates(player, key: string, n: number)
	if crates[player] then
		crates[player][key] = math.max(0, (crates[player][key] or 0) + n)
		PlayerData.publishCrates(player)
	end
end

function PlayerData.addKill(player)
	local kills = player:GetAttribute("Kills") + PlayerData.xpMult(player)
	local level = player:GetAttribute("Level")
	while kills >= Levels.killsGoal(level) do
		kills -= Levels.killsGoal(level)
		level += 1
		player:SetAttribute("Level", level)
		player:SetAttribute("KillsGoal", Levels.killsGoal(level))
	end
	player:SetAttribute("Kills", kills)
	PlayerData.addPassXP(player, Market.Pass.XP.Kill)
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

-- the learned skill-tree nodes (a table you may write)
function PlayerData.skills(player)
	return skills[player]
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
	player:SetAttribute("Credits", type(data.Credits) == "number" and data.Credits or 0) -- premium currency (Robux later; skins)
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
	skills[player] = type(data.Skills) == "table" and data.Skills or {}
	-- battle pass: a new season starts from zero
	local p = type(data.Pass) == "table" and data.Pass or {}
	if p.Season ~= Market.Pass.Season then
		p = { Season = Market.Pass.Season, XP = 0, Got = {} }
	end
	pass[player] = { Season = p.Season, Got = type(p.Got) == "table" and p.Got or {} }
	player:SetAttribute("PassXP", type(p.XP) == "number" and p.XP or 0)
	player:SetAttribute("XPBoostUntil", type(data.BoostUntil) == "number" and data.BoostUntil or 0)
	crates[player] = type(data.Crates) == "table" and data.Crates or {}
	PlayerData.publishCrates(player)
	player:SetAttribute("SkillBonus", type(data.SkillBonus) == "number" and data.SkillBonus > 0 and data.SkillBonus or nil)
	player:SetAttribute("Loaded", true)
end

function PlayerData.start()
	Players.PlayerAdded:Connect(onJoin)
	for _, p in Players:GetPlayers() do
		task.spawn(onJoin, p)
	end
	Players.PlayerRemoving:Connect(function(player)
		if saving[player] then
			-- a save is running: the leave save goes after it (with this snapshot)
			local data = owned[player] and player:GetAttribute("Loaded") and not player:GetAttribute("NoSave") and snapshot(player)
			if data then
				pending += 1
				while saving[player] do
					task.wait(0.1)
				end
				write(player, data)
				pending -= 1
			end
		else
			PlayerData.save(player)
		end
		codes[player] = nil
		owned[player] = nil
		loadout[player] = nil
		flags[player] = nil
		skills[player] = nil
		pass[player] = nil
		crates[player] = nil
	end)
	game:BindToClose(function()
		for _, p in Players:GetPlayers() do
			task.spawn(PlayerData.save, p)
		end
		local t0 = os.clock()
		task.wait(0.5)
		while pending > 0 and os.clock() - t0 < 25 do
			task.wait(0.2)
		end
	end)
	-- background autosave
	task.spawn(function()
		while true do
			task.wait(60)
			for _, p in Players:GetPlayers() do
				task.spawn(PlayerData.save, p)
			end
		end
	end)
end

return PlayerData
