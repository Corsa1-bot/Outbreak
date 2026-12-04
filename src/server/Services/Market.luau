-- The SHOP's purchases (Config/Market): bundles and crates for Credits, gloves for Credits, and the Robux side
-- (Credit packs, 2x XP pass, 1-hour XP boost, battle pass premium). Plus the battle pass tiers: PassXP (PlayerData)
-- reaching a tier hands out its Free reward, and its Premium reward to pass owners (once each: Pass.Got).
-- Client -> Market:FireServer(action, arg):
--   "bundle" key | "buyCrate" key | "crate" key (open one you own) | "glove" key (buy) | "wearGlove" key | "credits" i | "xpPass" | "xpBoost" | "premium"
-- Server -> Market:FireClient(player, { ok, text, crate = { item, rarity, dupe, back } })
-- Robux ids still 0 (not created on the Creator Dashboard): free in Studio / for admins, "not on sale yet" otherwise.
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

local ACTIONS = {
	restore = Restore.buy, -- RESTORE LOADOUT popup after a round brought you back (Services/Restore)
	bundle = buyBundle,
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
	end)
end

return Market
