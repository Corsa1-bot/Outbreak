-- Customise screen server side (Config/Shop): buy-once unlocks paid with saved Money, the starter gun/knife picks,
-- and the one-off admin money grant. Client -> Shop:FireServer("buy", {keys}) | ("equip", "Gun"|"Knife", key).
-- Server -> Shop:FireClient(player, {ok, text}). State the client reads: attrs Owned ("k1,k2,..."), StartGun, StartKnife, Money.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Shop)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local Admin = require(script.Parent.Admin)

local Shop = {}

local ITEMS = {} -- key -> item (starters + abilities)
for _, it in Config.Starters do
	ITEMS[it.Key] = it
end
for _, it in Config.Abilities do
	ITEMS[it.Key] = it
end

local last = {}

local function commas(n: number): string
	local s = tostring(math.floor(n))
	repeat
		local k
		s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
	until k == 0
	return s
end

local function owns(player, key: string): boolean
	local it = ITEMS[key]
	return it ~= nil and (it.Price == 0 or PlayerData.owns(player, key))
end

-- attrs the Customise screen draws from
local function publish(player)
	local list = {}
	for key in ITEMS do
		if owns(player, key) then
			table.insert(list, key)
		end
	end
	table.sort(list)
	player:SetAttribute("Owned", table.concat(list, ","))
	local picks = PlayerData.loadout(player) or {}
	for slot, default in Config.Defaults do
		local key = picks[slot]
		local it = key and ITEMS[key]
		player:SetAttribute("Start" .. slot, if it and it.Slot == slot and owns(player, key) then key else default)
	end
end

local function reply(player, ok: boolean, text: string)
	Remotes.get("Shop"):FireClient(player, { ok = ok, text = text })
end

local function buy(player, keys)
	if type(keys) ~= "table" or #keys == 0 or #keys > 16 then
		return
	end
	local total, wanted, seen = 0, {}, {}
	for _, key in keys do
		local it = type(key) == "string" and ITEMS[key]
		if not it or seen[key] then
			return reply(player, false, "UNKNOWN ITEM")
		end
		seen[key] = true
		if it.Soon then
			return reply(player, false, it.Name .. " IS COMING SOON")
		end
		if not owns(player, key) then
			total += it.Price
			table.insert(wanted, key)
		end
	end
	if #wanted == 0 then
		return reply(player, true, "ALREADY OWNED")
	end
	local money = player:GetAttribute("Money") or 0
	if total > money then
		return reply(player, false, "NOT ENOUGH MONEY")
	end
	player:SetAttribute("Money", money - total)
	for _, key in wanted do
		PlayerData.grant(player, key)
	end
	-- a fresh gun/knife buy is equipped straight away (the last one of each slot wins)
	local picks = PlayerData.loadout(player)
	for _, key in wanted do
		if picks and ITEMS[key].Slot then
			picks[ITEMS[key].Slot] = key
		end
	end
	publish(player)
	task.spawn(PlayerData.save, player)
	reply(player, true, "UNLOCKED FOR $" .. commas(total))
end

local function equip(player, slot, key)
	local it = type(key) == "string" and ITEMS[key]
	local picks = PlayerData.loadout(player)
	if picks and slot == "Ability" and key == "None" then
		picks.Ability = nil -- nothing on the ability key
		publish(player)
		return
	end
	if not picks or not Config.Defaults[slot] or not it or it.Slot ~= slot or not owns(player, key) then
		return
	end
	picks[slot] = key
	publish(player)
end

local function onLoaded(player)
	if not player:GetAttribute("Loaded") then
		return
	end
	if Admin.is(player) and not PlayerData.flag(player, "AdminGrant") then
		PlayerData.setFlag(player, "AdminGrant")
		PlayerData.addMoney(player, Config.AdminGrant)
		task.spawn(PlayerData.save, player)
	end
	publish(player)
end

function Shop.start()
	local remote = Remotes.get("Shop")
	remote.OnServerEvent:Connect(function(player, action, a, b)
		if not player:GetAttribute("Loaded") then
			return
		end
		local now = os.clock()
		if last[player] and now - last[player] < 0.25 then
			return
		end
		last[player] = now
		if action == "buy" then
			buy(player, a)
		elseif action == "equip" then
			equip(player, a, b)
		end
	end)
	local function watch(player)
		player:GetAttributeChangedSignal("Loaded"):Connect(function()
			onLoaded(player)
		end)
		onLoaded(player)
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		task.spawn(watch, p)
	end
	Players.PlayerRemoving:Connect(function(player)
		last[player] = nil
	end)
end

return Shop
