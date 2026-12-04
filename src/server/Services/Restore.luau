-- RESTORE LOADOUT (user 2026-12-04: "lose guns when reviving back into the round if your teammate wins the round ->
-- have option pop up to give back guns as a robux micro transaction, cheap low robux cost (25)").
-- A survivor who dies mid-match has their guns noted (slots, levels, kills) and loses them all. When the next round brings them back
-- (Match.spawnPlayer), the starter gun + knife always come back free; if any other gun from that note is missing, the
-- player gets an offer for OfferTime s (player attr RestoreOffer = server time it ends, RestoreGuns = "A, B"; the
-- client's UI/RestorePopup shows it). Buying (Robux product Config/Market.RestoreLoadout, through Services/Receipts:
-- granted once per PurchaseId and saved first) puts every noted gun back in its slot at its level, full ammo.
-- Studio / admins get it free while the product id is 0 (like Market's other products).
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local MarketConfig = require(ReplicatedStorage.Shared.Config.Market)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Survivors = require(script.Parent.Survivors)
local Combat = require(script.Parent.Combat)
local Receipts = require(script.Parent.Receipts)
local Gunsmith = require(script.Parent.Gunsmith)

local Restore = {}
local notes = {} -- player -> { slots = { [i] = key }, levels = { [key] = n }, kills = { [key] = n }, atts = { [key] = gunsmith attrs }, weapon = key }

local function cfg()
	return MarketConfig.RestoreLoadout
end

local function now()
	return workspace:GetServerTimeNow()
end

local function reply(player, ok: boolean, text: string)
	Remotes.get("Market"):FireClient(player, { ok = ok, text = text })
end

-- what they carry right now
function Restore.note(player)
	local n = { slots = {}, levels = {}, kills = {}, atts = {}, weapon = player:GetAttribute("Weapon") }
	for i = 1, Weapons.GunSlots do
		local key = player:GetAttribute("Slot" .. i)
		if type(key) == "string" and key ~= "" and type(Weapons[key]) == "table" then
			n.slots[i] = key
			n.levels[key] = player:GetAttribute("Level_" .. key)
			n.kills[key] = player:GetAttribute("Kills_" .. key)
			n.atts[key] = Gunsmith.read(player, key) -- its bench attachments come back with it
		end
	end
	notes[player] = n
end

-- noted guns they no longer carry
local function missing(player): { string }
	local n = notes[player]
	local list = {}
	for _, key in n and n.slots or {} do
		if not Combat.owns(player, key) then
			table.insert(list, key)
		end
	end
	return list
end

local function clearOffer(player)
	player:SetAttribute("RestoreOffer", nil)
	player:SetAttribute("RestoreGuns", nil)
end

-- Back in the round after dying: starter gun + knife always (free); an offer for anything else that was lost.
function Restore.respawned(player)
	-- (user 2026-12-04: "the revive still gives the players gun back") dying loses every gun: the slots kept the guns
	-- through the respawn, so nothing was ever missing and the offer never showed. Back to the starter only; the note
	-- (taken on death) is what RESTORE LOADOUT gives back.
	if notes[player] then
		Combat.loadout(player)
	end
	local start = player:GetAttribute("Starter")
	start = if type(start) == "string" and Weapons[start] then start else Combat.startGun(player)
	if not Combat.owns(player, start) then
		local slot = 1
		for i = 1, Weapons.GunSlots do
			local key = player:GetAttribute("Slot" .. i)
			if not key or key == "" then
				slot = i
				break
			end
		end
		Combat.give(player, start, slot)
	end
	local lost = missing(player)
	if #lost == 0 then
		notes[player] = nil
		clearOffer(player)
		return
	end
	local names = {}
	for _, key in lost do
		table.insert(names, string.upper(Weapons[key].Name or key))
	end
	player:SetAttribute("RestoreGuns", table.concat(names, ", "))
	local untilAt = now() + cfg().OfferTime
	player:SetAttribute("RestoreOffer", untilAt)
	task.delay(cfg().OfferTime + 0.5, function()
		if player.Parent and player:GetAttribute("RestoreOffer") == untilAt then
			clearOffer(player) -- not bought: the note stays until they die again or the match ends
		end
	end)
end

-- Put the noted guns back (slot, level, kill count), full ammo. False if there is nothing to give.
function Restore.apply(player): boolean
	local n = notes[player]
	if not n or not Survivors.isPlaying(player) then
		return false
	end
	local noted = {}
	for _, key in n.slots do
		noted[key] = true
	end
	local function free(j)
		local k = player:GetAttribute("Slot" .. j)
		return not k or k == ""
	end
	local function spare(j) -- holds something that isn't part of the note (the free starter, a gun bought since)
		return not free(j) and not noted[player:GetAttribute("Slot" .. j)]
	end
	local gave = false
	for i, key in n.slots do
		if not Combat.owns(player, key) then
			-- its old slot if open, else any empty slot, else over a gun that isn't part of the note
			local slot = if free(i) then i else nil
			for j = 1, Weapons.GunSlots do
				slot = slot or (free(j) and j or nil)
			end
			slot = slot or (spare(i) and i or nil)
			for j = 1, Weapons.GunSlots do
				slot = slot or (spare(j) and j or nil)
			end
			if slot then
				Combat.give(player, key, slot)
				gave = true
			end
		end
		if Combat.owns(player, key) then
			player:SetAttribute("Level_" .. key, n.levels[key])
			player:SetAttribute("Kills_" .. key, n.kills[key])
			Gunsmith.write(player, key, n.atts[key])
			if Weapons[key].Mag then
				Combat.fill(player, key) -- (after the level: its mag size)
			end
		end
	end
	if n.weapon and Combat.owns(player, n.weapon) then
		Combat.equip(player, n.weapon)
	end
	notes[player] = nil
	clearOffer(player)
	return gave
end

-- The popup's button (Market action "restore").
function Restore.buy(player)
	local offer = player:GetAttribute("RestoreOffer")
	if not offer or offer < now() or #missing(player) == 0 then
		return reply(player, false, "NOTHING TO RESTORE")
	end
	local id = cfg().Id
	if id ~= 0 then
		MarketplaceService:PromptProductPurchase(player, id)
	elseif RunService:IsStudio() or require(script.Parent.Admin).is(player) then -- (lazy: Admin -> Match -> Restore)
		Restore.apply(player)
		reply(player, true, "LOADOUT RESTORED (FREE IN STUDIO / ADMIN)")
	else
		reply(player, false, "RESTORE LOADOUT ISN'T ON SALE YET")
	end
end

function Restore.start()
	-- a purchase can land after the offer ran out (the Roblox dialog stays open): it still restores what was noted (the
	-- note lives until it is used or the next death replaces it)
	Receipts.on(cfg().Id, function(player)
		if Restore.apply(player) then
			reply(player, true, "LOADOUT RESTORED")
		else
			warn("[Restore] receipt with nothing to restore for", player.Name)
		end
		return true
	end)
	local function watch(player)
		player.CharacterAdded:Connect(function(char)
			local hum = char:WaitForChild("Humanoid", 10)
			if hum then
				hum.Died:Connect(function()
					if Survivors.isPlaying(player) and workspace:GetAttribute("GameState") == "Playing" then
						Restore.note(player)
					end
				end)
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		notes[p] = nil
	end)
end

-- New match: no offer carries over (Match.join).
function Restore.reset(player)
	clearOffer(player)
end

return Restore
