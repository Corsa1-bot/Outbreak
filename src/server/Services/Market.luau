-- The SHOP's purchases (Config/Market): bundles and crates for Credits, gloves for Credits, and the Robux side
-- (Credit packs, 2x XP pass, 1-hour XP boost, battle pass premium). Plus the battle pass tiers: PassXP (PlayerData)
-- reaching a tier hands out its Free reward, and its Premium reward to pass owners (once each: Pass.Got).
-- Client -> Market:FireServer(action, arg):
--   "bundle" key | "buyCrate" key | "crate" key (open one you own) | "glove" key (buy) | "wearGlove" key | "credits" i | "xpPass" | "xpBoost" | "premium"
--   | "bundleRobux" key (Robux, for yourself) | "gift" { bundle = key, to = userId } (Robux, for another player: see gifts below) | "free" (the free reward, Config/Market Free)
-- Server -> Market:FireClient(player, { ok, text, crate = { item, rarity, dupe, back }, gift = { bundle, from } })
-- Robux ids still 0 (not created on the Creator Dashboard): free in Studio / for admins, "not on sale yet" otherwise.
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Market)
local SkinConfig = require(ReplicatedStorage.Shared.Config.Skins)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local Admin = require(script.Parent.Admin)
local Shop = require(script.Parent.Shop)
local Receipts = require(script.Parent.Receipts)
local Restore = require(script.Parent.Restore)
local Core = require(script.Parent.ProfileCore)

local Market = {}

local remote
local last = {}

local SKIN = {}
for _, s in SkinConfig.List do
	SKIN[s.Key] = s
end

local function reply(player, ok, text, extra)
	local msg = extra or {}
	msg.ok, msg.text = ok, text
	remote:FireClient(player, msg)
end

local function credits(player): number
	return player:GetAttribute("Credits") or 0
end

local function spend(player, n: number): boolean
	if credits(player) < n then
		return false
	end
	player:SetAttribute("Credits", credits(player) - n)
	return true
end

-- hand over one item string ("Credits:N" | "Money:N" | "Boost:minutes" | "Crate:Key" | "Skin:Key" | "Glove:Key")
local function give(player, item: string)
	local kind, key = string.match(item, "^(%a+):(.+)$")
	if kind == "Credits" then
		player:SetAttribute("Credits", credits(player) + (tonumber(key) or 0))
	elseif kind == "Money" then
		PlayerData.addMoney(player, tonumber(key) or 0)
	elseif kind == "Boost" then
		-- N minutes of 2x XP, added on top of any boost still running (same clock as the 1-hour XP boost)
		local now = os.time()
		player:SetAttribute("XPBoostUntil", math.max(player:GetAttribute("XPBoostUntil") or 0, now) + (tonumber(key) or 0) * 60)
	elseif kind == "Skin" or kind == "Glove" then
		PlayerData.grant(player, item)
	elseif kind == "Crate" and Config.CrateByKey[key] then
		PlayerData.addCrates(player, key, 1)
	end
end

local function done(player)
	Shop.publish(player)
	task.spawn(PlayerData.save, player)
end

-- ── bundles
local function buyBundle(player, key)
	local b = Config.BundleByKey[key]
	if not b then
		return
	end
	if os.time() > b.Until then
		return reply(player, false, "THIS BUNDLE HAS LEFT THE SHOP")
	end
	local missing = false
	for _, item in b.Items do
		if not PlayerData.owns(player, item) then
			missing = true
		end
	end
	if not missing then
		return reply(player, false, "YOU OWN EVERYTHING IN " .. b.Name)
	end
	if not spend(player, b.Credits) then
		return reply(player, false, "NOT ENOUGH CREDITS")
	end
	for _, item in b.Items do
		give(player, item)
	end
	done(player)
	reply(player, true, b.Name .. " BUNDLE UNLOCKED")
end

-- ── crates: a rarity by the odds, then a skin of it you don't own (never a bundle skin); all owned = Credits back
local function rollRarity(crate): string
	local total = 0
	for _, o in crate.Odds do
		total += o[2]
	end
	local r = math.random() * total
	for _, o in crate.Odds do
		r -= o[2]
		if r <= 0 then
			return o[1]
		end
	end
	return crate.Odds[#crate.Odds][1]
end

-- BUY puts a crate in your stash (the client asked CONFIRM first); OPEN uses one you own
local function buyCrate(player, key)
	local crate = Config.CrateByKey[key]
	if not crate then
		return
	end
	if not spend(player, crate.Credits) then
		return reply(player, false, "NOT ENOUGH CREDITS")
	end
	PlayerData.addCrates(player, key, 1)
	done(player)
	reply(player, true, crate.Name .. " ADDED  ·  YOU HAVE " .. PlayerData.crates(player, key))
end

local function openCrate(player, key)
	local crate = Config.CrateByKey[key]
	if not crate then
		return
	end
	if PlayerData.crates(player, key) < 1 then
		return reply(player, false, "YOU HAVE NO " .. crate.Name .. "S")
	end
	PlayerData.addCrates(player, key, -1)
	local rarity = rollRarity(crate)
	-- Studio test hook: workspace attr DevCrateRarity forces the rarity (checking the reveal effects)
	if RunService:IsStudio() and workspace:GetAttribute("DevCrateRarity") then
		rarity = workspace:GetAttribute("DevCrateRarity")
	end
	local pool, all = {}, {}
	for _, s in SkinConfig.List do
		local item = "Skin:" .. s.Key
		if s.Rarity == rarity and not Config.BundleOnly[item] then
			table.insert(all, s.Key)
			if not PlayerData.owns(player, item) then
				table.insert(pool, s.Key)
			end
		end
	end
	local dupe = #pool == 0
	local pick = dupe and all[math.random(math.max(#all, 1))] or pool[math.random(#pool)]
	local back = 0
	if dupe then
		back = math.floor(crate.Credits * Config.DupeBack)
		player:SetAttribute("Credits", credits(player) + back)
	elseif pick then
		PlayerData.grant(player, "Skin:" .. pick)
	end
	done(player)
	reply(player, true, dupe and ("DUPLICATE  ·  +" .. back .. " CREDITS") or (SKIN[pick] and SKIN[pick].Name or "?"), {
		crate = { crate = key, item = pick, rarity = rarity, dupe = dupe, back = back },
	})
end

-- ── gloves
local function buyGlove(player, key)
	local g = Config.GloveByKey[key]
	if not g or g.Credits == nil then
		return reply(player, false, "NOT FOR SALE")
	end
	if g.Credits == 0 or PlayerData.owns(player, "Glove:" .. key) then
		return reply(player, false, "ALREADY OWNED")
	end
	if not spend(player, g.Credits) then
		return reply(player, false, "NOT ENOUGH CREDITS")
	end
	PlayerData.grant(player, "Glove:" .. key)
	done(player)
	reply(player, true, g.Name .. " GLOVES UNLOCKED")
end

local function wearGlove(player, key)
	local g = Config.GloveByKey[key]
	if not g or not (g.Credits == 0 or PlayerData.owns(player, "Glove:" .. key)) then
		return
	end
	local picks = PlayerData.loadout(player)
	if picks then
		picks.Gloves = key
		done(player)
	end
end

-- ── battle pass: hand out every reached tier not given yet
local function passRewards(player)
	local rec = PlayerData.pass(player)
	if not rec then
		return
	end
	local tier = Config.passTier(player:GetAttribute("PassXP") or 0)
	local premium = player:GetAttribute("PassPremium") == true
	local gave = false
	for t = 1, tier do
		local row = Config.Pass.Tiers[t]
		if row.Free and not rec.Got["F" .. t] then
			rec.Got["F" .. t] = true
			give(player, row.Free)
			gave = true
		end
		if premium and row.Premium and not rec.Got["P" .. t] then
			rec.Got["P" .. t] = true
			give(player, row.Premium)
			gave = true
		end
	end
	player:SetAttribute("PassTier", tier)
	if gave then
		done(player)
	end
end

-- ── Robux
local function free(player): boolean
	return RunService:IsStudio() or Admin.is(player)
end

local function setPass(player, attr: string, flag: string)
	player:SetAttribute(attr, true)
	PlayerData.setFlag(player, flag)
	if attr == "PassPremium" then
		passRewards(player)
	end
	done(player)
end

local PASS_FLAG = "PassPremiumS" .. Config.Pass.Season
local function gamePass(player, id: number, attr: string, flag: string, name: string)
	if player:GetAttribute(attr) then
		return reply(player, false, "ALREADY OWNED")
	end
	if id ~= 0 then
		MarketplaceService:PromptGamePassPurchase(player, id)
	elseif free(player) then
		setPass(player, attr, flag)
		reply(player, true, name .. " (FREE IN STUDIO / ADMIN)")
	else
		reply(player, false, name .. " ISN'T ON SALE YET")
	end
end

local function boost(player)
	local now = os.time()
	player:SetAttribute("XPBoostUntil", math.max(player:GetAttribute("XPBoostUntil") or 0, now) + Config.XPBoost.Seconds)
	task.spawn(PlayerData.save, player)
end

local function product(player, id: number, grant, name: string)
	if id ~= 0 then
		MarketplaceService:PromptProductPurchase(player, id)
	elseif free(player) then
		grant(player)
		reply(player, true, name .. " (FREE IN STUDIO / ADMIN)")
	else
		reply(player, false, name .. " ISN'T ON SALE YET")
	end
end

-- ── gifts (2026-12-10, user: "a gift button that gifts the bundle to another player"): a bundle bought with Robux FOR
-- another player in this server. "gift" { bundle, to } is checked, remembered (pendingGift[buyer]), then Roblox's
-- purchase prompt for that bundle's gift product (Robux.GiftId) opens. Nothing is given before ProcessReceipt (Services/Receipts) runs
-- the product's handler: the recipient gets every item and is SAVED before the receipt counts as granted. Recipient
-- gone by then: the gift waits in the GiftInbox_v1 store and is handed over on their next join. No pending pick (the
-- server restarted before Roblox retried the receipt): the bundle goes to the buyer, who paid for it.
-- Studio: GiftId 0 products answer to dev ids -(100 + bundle index) (BuyId 0: -(200 + index)); with DevMockSave the free Studio gift runs
-- through Receipts.process with that id (the real receipt path). Workspace attr
-- DevGiftSelf = true lets you gift yourself (one player in Play), DevMockSave = true gives the inbox an in-memory store.
local pendingGift = {} -- buyer -> { bundle = key, to = userId }
local inbox -- GiftInbox_v1 (nil in Studio without DevMockSave: no DataStore there)

local function giftStore()
	if inbox == nil then
		local studio = RunService:IsStudio()
		if studio and workspace:GetAttribute("DevMockSave") == true then
			inbox = Core.mockStore()
		elseif not studio then
			inbox = DataStoreService:GetDataStore("GiftInbox_v1")
		else
			inbox = false
		end
	end
	return inbox or nil
end

local function ownsAll(player, b): boolean
	for _, item in b.Items do
		if not PlayerData.owns(player, item) then
			return false
		end
	end
	return true
end

-- a gift handed to a player who is here. save = wait for their save (the receipt path); false = the free Studio path
local function handGift(to, b, from: string, save: boolean): boolean
	for _, item in b.Items do
		give(to, item)
	end
	Shop.publish(to)
	if save then
		if not PlayerData.save(to) then
			return false
		end
	else
		task.spawn(PlayerData.save, to)
	end
	reply(to, true, string.upper(from) .. " GIFTED YOU THE " .. b.Name .. " BUNDLE", { gift = { bundle = b.Key, from = from } })
	return true
end

local function mailGift(toId: number, b, from: string, purchaseId: string): boolean
	local store = giftStore()
	if not store then
		return false
	end
	local ok, err = pcall(function()
		store:UpdateAsync("u" .. toId, function(old)
			local list = if type(old) == "table" then old else {}
			for _, g in list do
				if g.Id == purchaseId then
					return nil -- already in (a retried receipt)
				end
			end
			table.insert(list, { Id = purchaseId, Bundle = b.Key, From = from, At = os.time() })
			return list
		end)
	end)
	if not ok then
		warn("[Market] gift inbox write:", err)
	end
	return ok
end

-- the delivery: the gift product's receipt handler (info = the receipt) and the free Studio / admin path (info nil)
local function deliverGift(buyer, b, info): boolean
	local p = pendingGift[buyer]
	local lost = not (p and p.bundle == b.Key)
	local toId = if lost then buyer.UserId else p.to
	local to = Players:GetPlayerByUserId(toId)
	local ok
	if to and to:GetAttribute("Loaded") then
		ok = handGift(to, b, buyer.DisplayName, info ~= nil)
	else
		local pid = if info then tostring(info.PurchaseId) else game:GetService("HttpService"):GenerateGUID(false)
		ok = mailGift(toId, b, buyer.DisplayName, pid)
	end
	if not ok then
		return false
	end
	pendingGift[buyer] = nil
	if lost then
		reply(buyer, true, "THE GIFT COULDN'T BE DELIVERED: THE " .. b.Name .. " BUNDLE IS YOURS")
	elseif to ~= buyer then
		reply(buyer, true, "GIFT SENT: " .. b.Name .. " BUNDLE TO " .. string.upper(to and to.DisplayName or "THEM") .. (if info then "" else " (FREE IN STUDIO / ADMIN)"))
	end
	return true
end

local function gift(player, arg)
	if type(arg) ~= "table" then
		return
	end
	local b = Config.BundleByKey[arg.bundle]
	local toId = tonumber(arg.to)
	if not b or not b.Robux or not toId then
		return
	end
	if os.time() > b.Until then
		return reply(player, false, "THIS BUNDLE HAS LEFT THE SHOP")
	end
	local to = Players:GetPlayerByUserId(toId)
	if not to or not to:GetAttribute("Loaded") then
		return reply(player, false, "THAT PLAYER ISN'T HERE ANY MORE")
	end
	if to == player and not (RunService:IsStudio() and workspace:GetAttribute("DevGiftSelf") == true) then
		return reply(player, false, "PICK ANOTHER PLAYER")
	end
	if ownsAll(to, b) then
		return reply(player, false, string.upper(to.DisplayName) .. " ALREADY OWNS " .. b.Name)
	end
	pendingGift[player] = { bundle = b.Key, to = toId }
	if b.Robux.GiftId ~= 0 then
		MarketplaceService:PromptProductPurchase(player, b.Robux.GiftId)
	elseif free(player) then
		if RunService:IsStudio() and workspace:GetAttribute("DevMockSave") == true then
			-- Studio with the in-memory save: the whole receipt path, as Roblox would call it after a purchase
			local decision = Receipts.process({
				PlayerId = player.UserId, ProductId = -(100 + (table.find(Config.Bundles, b) or 0)),
				PurchaseId = "dev-gift-" .. game:GetService("HttpService"):GenerateGUID(false), CurrencySpent = 0,
			})
			print("[Market] dev gift receipt:", b.Key, "->", toId, decision)
		else
			deliverGift(player, b, nil)
		end
	else
		pendingGift[player] = nil
		reply(player, false, b.Name .. " GIFTS AREN'T ON SALE YET")
	end
end

-- a bundle bought with Robux for yourself (Robux.BuyId): given in ProcessReceipt only (bundleRobuxGrant)
local function bundleRobuxGrant(player, b): boolean
	for _, item in b.Items do
		give(player, item)
	end
	Shop.publish(player)
	reply(player, true, b.Name .. " BUNDLE UNLOCKED")
	return true
end

local function buyBundleRobux(player, key)
	local b = Config.BundleByKey[key]
	if not b or not b.Robux then
		return
	end
	if os.time() > b.Until then
		return reply(player, false, "THIS BUNDLE HAS LEFT THE SHOP")
	end
	if ownsAll(player, b) then
		return reply(player, false, "YOU OWN EVERYTHING IN " .. b.Name)
	end
	if b.Robux.BuyId ~= 0 then
		MarketplaceService:PromptProductPurchase(player, b.Robux.BuyId)
	elseif free(player) then
		if RunService:IsStudio() and workspace:GetAttribute("DevMockSave") == true then
			local decision = Receipts.process({
				PlayerId = player.UserId, ProductId = -(200 + (table.find(Config.Bundles, b) or 0)),
				PurchaseId = "dev-buy-" .. game:GetService("HttpService"):GenerateGUID(false), CurrencySpent = 0,
			})
			print("[Market] dev bundle receipt:", b.Key, decision)
		else
			bundleRobuxGrant(player, b)
			done(player)
		end
	else
		reply(player, false, b.Name .. " ISN'T ON SALE FOR ROBUX YET")
	end
end

-- gifts mailed while you were away: given, saved, then taken out of the inbox (a failed removal only re-gives a bundle
-- you already own)
local function claimGifts(player)
	local store = giftStore()
	if not store then
		return
	end
	local key = "u" .. player.UserId
	local ok, list = pcall(store.GetAsync, store, key)
	if not ok or type(list) ~= "table" or #list == 0 then
		return
	end
	local ids = {}
	for _, g in list do
		local b = Config.BundleByKey[g.Bundle]
		if b then
			for _, item in b.Items do
				give(player, item)
			end
			reply(player, true, string.upper(tostring(g.From)) .. " GIFTED YOU THE " .. b.Name .. " BUNDLE", { gift = { bundle = b.Key, from = g.From } })
		end
		ids[g.Id] = true
	end
	Shop.publish(player)
	if PlayerData.save(player) then
		pcall(store.UpdateAsync, store, key, function(old)
			local keep = {}
			for _, g in if type(old) == "table" then old else {} do
				if not ids[g.Id] then
					table.insert(keep, g)
				end
			end
			return keep
		end)
	end
end

-- ── the free reward (Config/Market Free): once per period, saved as FreeDay
local function freeText(item: string): string
	local kind, n = string.match(item, "^(%a+):(.+)$")
	if kind == "Credits" then
		return "+" .. n .. " CREDITS"
	elseif kind == "Money" then
		return "+$" .. n
	elseif kind == "Boost" then
		return n .. " MIN 2x XP"
	end
	return item
end

local function claimFree(player)
	local f = Config.Free
	local period = os.time() // f.Every
	if (player:GetAttribute("FreeDay") or 0) >= period then
		local left = (period + 1) * f.Every - os.time()
		return reply(player, false, ("CLAIMED  ·  BACK IN %dH %dM"):format(left // 3600, (left % 3600) // 60))
	end
	player:SetAttribute("FreeDay", period)
	give(player, f.Item)
	done(player)
	reply(player, true, freeText(f.Item))
end

local ACTIONS = {
	restore = Restore.buy, -- RESTORE LOADOUT popup after a round brought you back (Services/Restore)
	bundle = buyBundle,
	bundleRobux = buyBundleRobux,
	gift = gift,
	free = claimFree,
	crate = openCrate,
	buyCrate = buyCrate,
	glove = buyGlove,
	wearGlove = wearGlove,
	credits = function(player, i)
		local pack = Config.CreditPacks[tonumber(i) or 0]
		if pack then
			product(player, pack.Id, function(p)
				p:SetAttribute("Credits", credits(p) + pack.Credits)
				task.spawn(PlayerData.save, p)
			end, pack.Credits .. " CREDITS")
		end
	end,
	xpPass = function(player)
		gamePass(player, Config.XPPass.Id, "XPPass", "XPPass", Config.XPPass.Name)
	end,
	xpBoost = function(player)
		product(player, Config.XPBoost.Id, boost, Config.XPBoost.Name)
	end,
	premium = function(player)
		gamePass(player, Config.Pass.Premium.Id, "PassPremium", PASS_FLAG, "BATTLE PASS")
	end,
}

local function ownsPass(player, id: number, flag: string): boolean
	if PlayerData.flag(player, flag) then
		return true
	end
	if id == 0 then
		return false
	end
	local ok, has = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, id)
	return ok and has
end

local function onLoaded(player)
	if not player:GetAttribute("Loaded") then
		return
	end
	player:SetAttribute("XPPass", ownsPass(player, Config.XPPass.Id, "XPPass") or nil)
	player:SetAttribute("PassPremium", ownsPass(player, Config.Pass.Premium.Id, PASS_FLAG) or nil)
	passRewards(player)
	Shop.publish(player)
	task.spawn(claimGifts, player)
end

function Market.start()
	remote = Remotes.get("Market")
	remote.OnServerEvent:Connect(function(player, action, arg)
		local fn = type(action) == "string" and ACTIONS[action]
		if not fn or not player:GetAttribute("Loaded") then
			return
		end
		local now = os.clock()
		if last[player] and now - last[player] < 0.35 then
			return
		end
		last[player] = now
		fn(player, arg)
	end)
	-- Robux products (Services/Receipts grants each PurchaseId once and saves before telling Roblox it's granted)
	for _, pack in Config.CreditPacks do
		Receipts.on(pack.Id, function(player)
			player:SetAttribute("Credits", credits(player) + pack.Credits)
			reply(player, true, "+" .. pack.Credits .. " CREDITS")
			return true
		end)
	end
	-- bundle products: gifts (the recipient gets it, deliverGift) and Robux buys for yourself; Studio answers dev ids
	-- for products not created yet
	for i, b in Config.Bundles do
		if b.Robux then
			local studio = RunService:IsStudio()
			local gid = if b.Robux.GiftId ~= 0 then b.Robux.GiftId elseif studio then -(100 + i) else 0
			Receipts.on(gid, function(player, info)
				return deliverGift(player, b, info or {})
			end)
			local bid = if b.Robux.BuyId ~= 0 then b.Robux.BuyId elseif studio then -(200 + i) else 0
			Receipts.on(bid, function(player)
				return bundleRobuxGrant(player, b)
			end)
		end
	end
	Receipts.on(Config.XPBoost.Id, function(player)
		boost(player)
		reply(player, true, "XP BOOST ON FOR AN HOUR")
		return true
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, id, bought)
		if not bought then
			return
		end
		if id == Config.XPPass.Id and id ~= 0 then
			setPass(player, "XPPass", "XPPass")
			reply(player, true, "2x XP PASS UNLOCKED")
		elseif id == Config.Pass.Premium.Id and id ~= 0 then
			setPass(player, "PassPremium", PASS_FLAG)
			reply(player, true, "BATTLE PASS UNLOCKED")
		end
	end)
	-- teammates see your gloves: the Operator's hand parts take the equipped glove's tones (Shared/Modules/GloveSkin:
	-- the patterned cloth, the leather palm + tips, plates, strap, its emblem on the back). Standard keeps the kit's own
	-- look, the exact Claude Design copy. A glove without Tones only recolours the cloth (the look before skins).
	local GloveSkin = require(game:GetService("ReplicatedStorage").Shared.Modules.GloveSkin)
	local SLOT_TONE = { Ranger = "Fabric", RangerDark = "FabricDark", Glove = "Leather", Leather = "Leather", Polymer = "Plate", Webbing = "FabricDark" }
	local function paintGloves(player)
		local char = player.Character
		local g = Config.GloveByKey[player:GetAttribute("Gloves") or ""]
		if not char or not g then
			return
		end
		for _, side in { "LeftHand", "RightHand" } do
			local hand = char:FindFirstChild(side)
			if not (hand and hand:IsA("BasePart")) then
				continue
			end
			local back = hand:FindFirstChild(side:gsub("Hand", "") .. "GloveBack")
			local unit = if back and back:IsA("BasePart") then math.max(back.Size.X, back.Size.Y, back.Size.Z) else 0.34
			for _, p in hand:GetChildren() do
				if p:IsA("BasePart") and not p.Name:match("^Glove_") then
					local slot = p:GetAttribute("Slot")
					local orig = p:GetAttribute("KitColor")
					if not orig then
						p:SetAttribute("KitColor", p.Color)
						p:SetAttribute("KitMaterial", p.Material.Name)
						orig = p.Color
					end
					local tone = SLOT_TONE[slot]
					local t = tone and GloveSkin.tone(g, tone)
					GloveSkin.clear(p)
					if t then
						GloveSkin.paint(p, t, hand.CFrame, unit)
					elseif tone then
						-- (Standard / no tones: the kit's own colour + material, the cloth tinted to the glove colour)
						p.Color = orig
						p.Material = Enum.Material[p:GetAttribute("KitMaterial") or p.Material.Name]
						p.Reflectance = 0
						if g.Key ~= Config.DefaultGlove and (slot == "Ranger" or slot == "RangerDark") then
							p.Color = if slot == "Ranger" then g.Color else g.Color:Lerp(Color3.new(0, 0, 0), 0.25)
						end
					end
				end
			end
			-- the emblem on the back pad (the pad's outer face, away from the palm; its top towards the fingers)
			local pad = hand:FindFirstChild(side:gsub("Hand", "") .. "GloveBackPad")
			local palm = hand:FindFirstChild(side:gsub("Hand", "") .. "GlovePalm")
			if pad and palm and back and (g.Art or g.Badge) then
				local out = pad.Position - palm.Position
				local tip = hand:FindFirstChild(side:gsub("Hand", "") .. "TipsFront")
				local up = if tip then palm.Position - tip.Position else hand.CFrame.UpVector
				out = out.Unit
				up = (up - out * up:Dot(out)).Unit
				local thick = math.min(pad.Size.X, pad.Size.Y, pad.Size.Z)
				local pos = pad.Position + out * (thick / 2 + 0.004)
				-- (the fingers point down the hand: the emblem's top is towards the wrist, -up flips it to the fingers)
				local u = -up
				GloveSkin.emblem(back, g, CFrame.fromMatrix(pos, u:Cross(-out), u, -out), 0.2)
			elseif back then
				GloveSkin.art(back, nil, CFrame.identity, 0)
			end
		end
	end
	local function watch(player)
		player:GetAttributeChangedSignal("Gloves"):Connect(function()
			paintGloves(player)
		end)
		player.CharacterAdded:Connect(function()
			task.defer(paintGloves, player)
		end)
		player:GetAttributeChangedSignal("Loaded"):Connect(function()
			onLoaded(player)
		end)
		player:GetAttributeChangedSignal("PassXP"):Connect(function()
			if Config.passTier(player:GetAttribute("PassXP") or 0) ~= (player:GetAttribute("PassTier") or 0) then
				passRewards(player)
			end
		end)
		onLoaded(player)
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		task.spawn(watch, p)
	end
	Players.PlayerRemoving:Connect(function(player)
		last[player] = nil
		pendingGift[player] = nil
	end)
end

return Market
