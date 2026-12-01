-- Customise screen server side (Config/Shop): buy-once unlocks paid with saved Money, the starter gun/knife picks,
-- and the one-off admin money grant. Client -> Shop:FireServer("buy", {keys}) | ("equip", "Gun"|"Knife", key).
--   ("buySkin", key, "Money"|"Credits") | ("skin", gun, key|"None") (weapon skins, Config/Skins).
-- Server -> Shop:FireClient(player, {ok, text}). State the client reads: attrs Owned ("k1,k2,...", skins as "Skin:<Key>"),
-- StartGun, StartKnife, Money, Credits, Skin_<gun>.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Shop)
local SkinConfig = require(ReplicatedStorage.Shared.Config.Skins)
local KnifeSlot = require(ReplicatedStorage.Shared.Modules.KnifeSlot)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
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
-- weapon skins: owned keys are "Skin:<Key>" (Config/Skins); Price in Money (nil = not for Money), Credits in Credits
local SKINS = {}
for _, s in SkinConfig.List do
	SKINS[s.Key] = s
end
-- every weapon with a first-person model takes a skin: guns, main-slot melee, knife-slot picks
local function skinnable(name)
	local cfg = type(name) == "string" and Weapons[name]
	return type(cfg) == "table" and (cfg.Mag or cfg.Melee or cfg.KnifeSlot) and true or false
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
	for key in SKINS do
		if PlayerData.owns(player, "Skin:" .. key) then
			table.insert(list, "Skin:" .. key)
		end
	end
	player:SetAttribute("Owned", table.concat(list, ","))
	local picks = PlayerData.loadout(player) or {}
	-- the skin on each gun (attr Skin_<gun>, Combat/Viewmodel puts it on)
	local skins = type(picks.Skins) == "table" and picks.Skins or {}
	for name in Weapons do
		if skinnable(name) then
			local k = skins[name]
			player:SetAttribute("Skin_" .. name, if k and SKINS[k] and PlayerData.owns(player, "Skin:" .. k) then k else nil)
		end
	end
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

-- a skin bought with Money or Credits (Exclusive: Credits only)
local function buySkin(player, key, currency)
	local s = type(key) == "string" and SKINS[key]
	if not s or (currency ~= "Money" and currency ~= "Credits") then
		return reply(player, false, "UNKNOWN SKIN")
	end
	if PlayerData.owns(player, "Skin:" .. key) then
		return reply(player, true, "ALREADY OWNED")
	end
	local price = if currency == "Money" then s.Price else s.Credits -- (not and/or: a nil Money price fell through to the Credits number)
	if not price then
		return reply(player, false, s.Name .. " IS CREDITS ONLY")
	end
	local have = player:GetAttribute(currency) or 0
	if price > have then
		return reply(player, false, currency == "Money" and "NOT ENOUGH MONEY" or "NOT ENOUGH CREDITS")
	end
	player:SetAttribute(currency, have - price)
	PlayerData.grant(player, "Skin:" .. key)
	publish(player)
	task.spawn(PlayerData.save, player)
	reply(player, true, s.Name .. " UNLOCKED")
end

-- put an owned skin on a gun ("None" takes it off)
local function equipSkin(player, gun, key)
	local picks = PlayerData.loadout(player)
	if not picks or not skinnable(gun) then
		return
	end
	picks.Skins = type(picks.Skins) == "table" and picks.Skins or {}
	if key == "None" then
		picks.Skins[gun] = nil
	elseif type(key) == "string" and SKINS[key] and PlayerData.owns(player, "Skin:" .. key) then
		picks.Skins[gun] = key
	else
		return
	end
	publish(player)
end

-- admin panel (Services/Admin /skin): put any skin (unlocked for them) on the weapon in their hands, or none
function Shop.adminSkin(player, key)
	local gun = player:GetAttribute("Weapon")
	if gun == "Knife" then
		gun = KnifeSlot.key(player) -- the knife slot holds the picked knife (Knife / Karambit / Hawk)
	end
	if not skinnable(gun) then
		return false, "Hold a weapon first"
	end
	if key ~= "None" and not SKINS[key] then
		return false, "Unknown skin " .. tostring(key)
	end
	if key ~= "None" then
		PlayerData.grant(player, "Skin:" .. key)
	end
	equipSkin(player, gun, key)
	return true, (key == "None" and "No skin" or SKINS[key].Name) .. " on the " .. gun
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
		elseif action == "buySkin" then
			buySkin(player, a, b)
		elseif action == "skin" then
			equipSkin(player, a, b)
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
