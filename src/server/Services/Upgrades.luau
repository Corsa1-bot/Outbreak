-- Post-round upgrades: three weighted cards per player, picks applied as stats.
-- Other services read Upgrades.stat(player, name); client-facing stats are mirrored to player attrs.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Upgrades)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local BASE_HEALTH, BASE_SPEED = 100, require(game:GetService("ReplicatedStorage").Shared.Config.Survival).WalkSpeed
local rng = Random.new()

local Upgrades = {}
local tiers = {} -- [player] = { [id] = tier }
local stats = {} -- [player] = merged stats
local offers = {} -- [player] = { options = {upgrade}, picked = id? }
local boosts = {} -- [player] = { effect } from drops, kept until death / a new run
local lostBoosts = {} -- [player] = the boosts their last death took (a paid revive gives them back: Services/Revive)

local function applyEffect(s, e)
	local stat, op, value = e[1], e[2], e[3]
	if op == "mul" then
		s[stat] *= value
	elseif op == "add" then
		s[stat] += value
	else
		s[stat] = value
	end
end

local function compute(player)
	local s = table.clone(Config.Defaults)
	for id, tier in tiers[player] or {} do
		for _ = 1, tier do
			for _, e in Config.ById[id].Effects do
				applyEffect(s, e)
			end
		end
	end
	for _, e in boosts[player] or {} do
		applyEffect(s, e)
	end
	-- the skill tree's effects (Services/Skills sets this)
	for _, e in Upgrades.extra(player) do
		applyEffect(s, e)
	end
	stats[player] = s
	return s
end

-- extra stat effects for a player (the skill tree fills this in; none by default)
function Upgrades.extra(_player): { any }
	return {}
end

function Upgrades.stat(player, name: string)
	return (stats[player] or Config.Defaults)[name]
end

-- Push stats to attrs + the character (max health, walk speed).
function Upgrades.apply(player)
	local s = compute(player)
	for _, k in Config.ClientStats do
		player:SetAttribute(k, s[k])
	end
	player:SetAttribute("Upgrades", HttpService:JSONEncode(tiers[player] or {}))
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		local max = BASE_HEALTH + s.MaxHealthAdd
		local gained = math.max(0, max - hum.MaxHealth)
		hum.MaxHealth = max
		hum.Health = math.min(max, hum.Health + gained)
	end
	-- client turns this into WalkSpeed (sprint/crouch/crawl multipliers on top)
	player:SetAttribute("BaseWalkSpeed", BASE_SPEED * s.MoveSpeedMult)
end

-- Drop boosts: one more effect on top of the upgrades.
function Upgrades.addBoost(player, effect)
	boosts[player] = boosts[player] or {}
	table.insert(boosts[player], effect)
	Upgrades.apply(player)
end

function Upgrades.clearBoosts(player)
	lostBoosts[player] = boosts[player]
	boosts[player] = nil
end

-- Services/Revive: the boosts the death took come back
function Upgrades.restoreBoosts(player)
	if lostBoosts[player] and not boosts[player] then
		boosts[player] = lostBoosts[player]
	end
	lostBoosts[player] = nil
	Upgrades.apply(player)
end

function Upgrades.reset(player)
	tiers[player] = {}
	boosts[player] = nil
	lostBoosts[player] = nil
	offers[player] = nil
	Upgrades.apply(player)
end

local function rarityWeight(rarity: string, round: number): number
	local r = Config.Rarity[rarity]
	return math.max(r.Min or 0, r.Base * (1 + r.Grow * (round - 1)))
end

-- Roll a rarity first (so many commons don't crowd out the rest), then an upgrade inside it.
local function roll(player, round: number)
	local owned = tiers[player] or {}
	local groups = {}
	for id in owned do
		local g = Config.ById[id].Group
		if g then
			groups[g] = true
		end
	end
	local byRarity = {}
	for _, u in Config.List do
		local t = owned[u.Id] or 0
		if t < u.MaxTier and not (u.Group and groups[u.Group] and t == 0) then
			byRarity[u.Rarity] = byRarity[u.Rarity] or {}
			table.insert(byRarity[u.Rarity], u)
		end
	end
	local picks = {}
	for _ = 1, Config.OfferCount do
		local total = 0
		for rarity, list in byRarity do
			if #list > 0 then
				total += rarityWeight(rarity, round)
			end
		end
		if total <= 0 then
			break
		end
		local x = rng:NextNumber(0, total)
		for rarity, list in byRarity do
			if #list > 0 then
				x -= rarityWeight(rarity, round)
				if x <= 0 then
					table.insert(picks, table.remove(list, rng:NextInteger(1, #list)))
					break
				end
			end
		end
	end
	return picks
end

local function card(player, u)
	return {
		id = u.Id, name = u.Name, rarity = u.Rarity, rarityRank = Config.Rarity[u.Rarity].Rank, category = u.Category, icon = u.Icon,
		tier = ((tiers[player] or {})[u.Id] or 0) + 1, maxTier = u.MaxTier, desc = u.Desc,
	}
end

local function choose(player, id: string)
	local offer = offers[player]
	if not offer or offer.picked then
		return
	end
	for _, u in offer.options do
		if u.Id == id then
			offer.picked = id
			tiers[player] = tiers[player] or {}
			tiers[player][id] = (tiers[player][id] or 0) + 1
			Upgrades.apply(player)
			Remotes.get("UpgradeChosen"):FireClient(player, { id = id, name = u.Name, tier = tiers[player][id] })
			return
		end
	end
end

-- Offer cards to everyone, wait for picks (random pick on timeout). Yields.
-- A player with the Vault Cell cards up (attr VaultChoosing, Services/VaultCell) gets theirs once those close, never
-- both at once (user 2026-12-09); attr UpgradeOffer marks a pending offer (the Vault Cell won't open meanwhile).
local HOLD_MAX = 30 -- s an offer waits on the Vault Cell at most (its cards close after ChooseTime 25)
function Upgrades.offerAll(players: { Player }, round: number)
	local due = {} -- player -> os.clock() deadline, once offered
	local held = {} -- players still waiting on the Vault Cell
	local freeAt = {} -- player -> os.clock() their Vault Cell cards closed
	local function offer(player)
		if player:GetAttribute("RunEnded") then
			return -- left with END GAME while held on the Vault Cell
		end
		local options = roll(player, round)
		if #options > 0 then
			offers[player] = { options = options }
			player:SetAttribute("UpgradeOffer", true)
			local cards = {}
			for _, u in options do
				table.insert(cards, card(player, u))
			end
			Remotes.get("UpgradeOffer"):FireClient(player, { options = cards, timeout = Config.PickTime })
			due[player] = os.clock() + Config.PickTime + 0.5
		end
	end
	for _, player in players do
		if player:GetAttribute("VaultChoosing") then
			held[player] = true
		else
			offer(player)
		end
	end
	local holdUntil = os.clock() + HOLD_MAX
	while true do
		local waiting = false
		for player in held do
			if not player.Parent then
				held[player] = nil
			elseif os.clock() > holdUntil
				or (not player:GetAttribute("VaultChoosing") and os.clock() - (freeAt[player] or math.huge) >= 1.2) then
				held[player] = nil
				offer(player)
			else
				-- (the cards play their pick and close 0.75 s after the machine frees: a gap so the two never overlap)
				if not player:GetAttribute("VaultChoosing") and not freeAt[player] then
					freeAt[player] = os.clock()
				end
				waiting = true
			end
		end
		for _, player in players do
			local o = offers[player]
			if o and not o.picked and player.Parent and os.clock() < (due[player] or 0) then
				waiting = true
			end
		end
		if not waiting then
			break
		end
		task.wait(0.1)
	end
	for _, player in players do
		local o = offers[player]
		if o and not o.picked and player.Parent then
			choose(player, o.options[rng:NextInteger(1, #o.options)].Id)
		end
		offers[player] = nil
		player:SetAttribute("UpgradeOffer", nil)
	end
end

-- END GAME (Match.endEarly): the player left the run, so offerAll stops waiting on their pick
function Upgrades.drop(player)
	offers[player] = nil
	player:SetAttribute("UpgradeOffer", nil)
end

function Upgrades.start()
	Remotes.get("UpgradePick").OnServerEvent:Connect(function(player, id)
		if typeof(id) == "string" then
			choose(player, id)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		tiers[player], stats[player], offers[player], boosts[player], lostBoosts[player] = nil, nil, nil, nil, nil
	end)
end

return Upgrades
