-- The SHOP (user 2026-12-02, style A "featured banner", like Valorant's store): bundles first (a big featured banner +
-- a row to scroll), then tabs CRATES / FINISHERS / GLOVES / BOOSTS; the battle pass sits on the menu's right panel.
-- Skins are never sold for Robux directly: Robux buys Credits, Credits buy bundles and crates (crates show their odds,
-- a Roblox rule for paid random items). Bundle skins are bundle-only (not in crates).
-- Robux ids: 0 = not created yet on the Creator Dashboard. Until set, the purchase is free in Studio / for admins and
-- "not on sale yet" for everyone else (Services/Market).
local rgb = Color3.fromRGB

local Market = {}

-- ── bundles: Credits, for a limited time (Until = unix seconds, UTC).
-- 2026-12-02 (user): each bundle one theme, three skins that belong together + matching gloves; GILDED kept.
-- 2026-12-10 shop redesign (user: big cards, a SALE %, a gift button):
--   Was = the old price (struck through), Credits = the price now; the SALE % is worked out from the two (Market.salePct).
--   Image = the card's backdrop picture (rbxassetid://..., the user makes them; "" = the placeholder: the bundle's colour
--     glowing behind the gun wearing its skins). With an Image the 3D gun hides (the picture has its own art) unless
--     ShowGun = true.
--   Tag = the small line under the name (nil = "ENDS IN 4D 6H").
--   Robux = the Robux side (user 2026-12-10: "bundles need to be able to be bought via robux directly"): Price, BuyId =
--     the developer product that buys it for yourself, GiftId = the one that buys it FOR another player (Services/Market
--     gift + ProcessReceipt). Id 0 = not created yet: free in Studio / for admins, "not on sale yet" for everyone else.
--     TODO(user): Creator Hub > DAWN > Monetization > Developer Products: "<NAME> BUNDLE" + "<NAME> BUNDLE GIFT" at Price.
Market.Bundles = {
	{ Key = "Gilded", Name = "GILDED", Credits = 2400, Was = 3300, Until = 1797379200, Color = rgb(255, 200, 70), Image = "",
		Robux = { Price = 399, BuyId = 0, GiftId = 0 },
		Blurb = "Polished metal that shines.", Items = { "Skin:Gold", "Skin:Chrome", "Skin:GildedTiger", "Glove:Gilded" } },
	{ Key = "Crimson", Name = "CRIMSON", Credits = 1500, Was = 2100, Until = 1797379200, Color = rgb(210, 32, 40), Image = "",
		Tag = "ONE TIME OFFER", Robux = { Price = 249, BuyId = 0, GiftId = 0 },
		Blurb = "Red web, black steel, embers.", Items = { "Skin:SpiderWeb", "Skin:Ronin", "Skin:Inferno", "Glove:Crimson" } },
	-- (user 2026-12-02: AERI replaces CRYO)
	{ Key = "Aeri", Name = "AERI", Credits = 2200, Was = 3000, Until = 1797379200, Color = rgb(255, 120, 190), Image = "",
		Robux = { Price = 349, BuyId = 0, GiftId = 0 },
		Blurb = "Pastel pink, neon hearts, kawaii.", Items = { "Skin:Kawaii", "Skin:AeriNeon", "Skin:HeartBow", "Glove:Aeri" } },
	{ Key = "Dawnbreaker", Name = "DAWNBREAKER", Credits = 2800, Was = 3900, Until = 1797379200, Color = rgb(255, 120, 60), Image = "",
		Tag = "EXCLUSIVE", Robux = { Price = 449, BuyId = 0, GiftId = 0 },
		Blurb = "First light over the dead. Exclusive.", Items = { "Skin:Outbreak", "Skin:SunsetFade", "Skin:Galaxy", "Glove:Dawn" } },
}

-- the SALE % of a bundle (0 = no sale: no Was, or Was not above the price)
function Market.salePct(b): number
	if type(b.Was) ~= "number" or b.Was <= b.Credits then
		return 0
	end
	return math.floor((1 - b.Credits / b.Was) * 100 + 0.5)
end

-- ── the SHOP page (UI/SkinShop): the tab row along the top. Icon = a square thumbnail (rbxassetid://...; "" = the
-- drawn placeholder: the featured gun, a crate, a glove, 2x, a Credit coin).
Market.Tabs = {
	{ Key = "FEATURED", Name = "FEATURED", Icon = "" },
	{ Key = "CRATES", Name = "CRATES", Icon = "" },
	{ Key = "GLOVES", Name = "GLOVES", Icon = "" },
	{ Key = "BOOSTS", Name = "XP + PASS", Icon = "" },
	{ Key = "CREDITS", Name = "CREDITS", Icon = "" },
}

-- the FEATURED tab, top to bottom: Card "Hero" = full width, "Wide" = two thirds, "Side" = one third, "Half" = half.
-- Cards fill rows left to right. { Free = true } = the free reward card. { Item = key } = a Customise item (Config/Shop,
-- bought with $ Money through Services/Shop): Lines = its strips, Tag = the line under its name, Image = its picture.
-- (user 2026-12-10: "add the karambit as a featured to buy near the top"). Every featured card gets the shine sweep;
-- Sparkle = true adds twinkling stars (user 2026-12-11: stars on "the first featured" + BEST VALUE).
Market.Featured = {
	{ Bundle = "Gilded", Card = "Hero", Sparkle = true },
	{ Item = "Karambit", Card = "Wide", Tag = "NEW MELEE", Image = "", Lines = { "HOOKED CLAW BLADE", "FAST 3-HIT COMBO", "YOURS TO KEEP" } },
	{ Free = true, Card = "Side" },
	{ Bundle = "Crimson", Card = "Half" },
	{ Bundle = "Aeri", Card = "Half" },
	{ Bundle = "Dawnbreaker", Card = "Hero" },
}

-- the free reward: Item once every Every seconds (counted in whole periods since 1970 UTC: a daily one resets at
-- 00:00 UTC). Saved as FreeDay (PlayerData). Item kinds as the battle pass ("Credits:N", "Money:N", "Boost:min"...).
Market.Free = { Name = "FREE CREDITS", Item = "Credits:25", Every = 86400, Image = "" }

-- ── crates: Credits each; Image = the SHOP card's picture slot, Tag = the line under its name, Show = the skins on its
-- card's TOP DROPS row (picked by hand: both crates draw from the same skins, so the best-first list was the same on
-- both; user 2026-12-10 "make elite crate diff drops than field crate"; never a bundle skin, they don't drop); Odds = % per rarity (shown on the card). The drop is a skin of that rarity you don't own yet
-- (bundle skins never drop); if you own every one of that rarity you get DupeBack x the price back in Credits.
Market.Crates = {
	{ Key = "Field", Name = "FIELD CRATE", Credits = 250, Color = rgb(196, 186, 152), Image = "", Tag = "EVERY RARITY CAN DROP",
		Show = { "NeonLattice", "Frostbite", "CobaltRipple", "ArcticDigital" },
		Odds = { { "Basic", 55 }, { "Uncommon", 28 }, { "Unique", 12 }, { "Epic", 4 }, { "Legendary", 1 } } },
	{ Key = "Elite", Name = "ELITE CRATE", Credits = 700, Color = rgb(186, 92, 255), Image = "", Tag = "8x THE LEGENDARY ODDS",
		Show = { "Prism", "Glitch", "Spectre", "Sentinel" }, Shine = true, -- (Shine/Sparkle: the shop card effects, see Featured)
		Odds = { { "Uncommon", 30 }, { "Unique", 40 }, { "Epic", 22 }, { "Legendary", 8 } } },
}
Market.DupeBack = 0.4

-- ── gloves: put on the first-person hands (Loadout.Gloves). Credits = 0: free; nil: not for sale (bundle / pass only).
Market.Gloves = {
	{ Key = "Standard", Name = "STANDARD", Credits = 0, Color = rgb(88, 88, 84), Material = Enum.Material.SmoothPlastic }, -- the Claude Design glove's Cloth, a clean flat finish (2026-12-02)
	{ Key = "Blackout", Name = "BLACKOUT", Credits = 150, Color = rgb(30, 31, 34), Material = Enum.Material.Leather },
	{ Key = "Desert", Name = "DESERT", Credits = 150, Color = rgb(170, 140, 98), Material = Enum.Material.Fabric },
	{ Key = "Arctic", Name = "ARCTIC", Credits = 200, Color = rgb(206, 212, 218), Material = Enum.Material.Fabric },
	{ Key = "HazardOrange", Name = "HAZARD", Credits = 300, Color = rgb(226, 110, 30), Material = Enum.Material.SmoothPlastic },
	{ Key = "Medic", Name = "MEDIC", Credits = 300, Color = rgb(70, 120, 200), Material = Enum.Material.SmoothPlastic },
	{ Key = "Nightfall", Name = "NIGHTFALL", Credits = 250, Color = rgb(60, 14, 64), Material = Enum.Material.Fabric },
	{ Key = "Bone", Name = "BONE", Credits = 250, Color = rgb(222, 214, 190), Material = Enum.Material.Leather },
	-- bundle gloves
	{ Key = "Crimson", Name = "CRIMSON", Color = rgb(120, 18, 24), Material = Enum.Material.Leather },
	{ Key = "Cryo", Name = "CRYO", Credits = 250, Color = rgb(150, 190, 214), Material = Enum.Material.Fabric },
	{ Key = "Aeri", Name = "AERI", Color = rgb(255, 176, 210), Material = Enum.Material.Fabric },
	{ Key = "Gilded", Name = "GILDED", Color = rgb(230, 180, 60), Material = Enum.Material.Metal, Reflectance = 0.25 },
	{ Key = "Dawn", Name = "DAWN", Color = rgb(150, 30, 44), Material = Enum.Material.Leather },
	-- battle pass gloves
	{ Key = "Recon", Name = "RECON", Color = rgb(70, 84, 52), Material = Enum.Material.Fabric },
	{ Key = "Frontline", Name = "FRONTLINE", Color = rgb(90, 60, 40), Material = Enum.Material.Leather },
	-- 2026-12-03 glove skins (Config/GloveSkins: patterns, leathers, accents, artwork)
	{ Key = "Viper", Name = "VIPER", Credits = 450, Color = rgb(26, 120, 70), Material = Enum.Material.SmoothPlastic },
	{ Key = "Volt", Name = "VOLT", Credits = 500, Color = rgb(20, 60, 90), Material = Enum.Material.SmoothPlastic },
}
Market.DefaultGlove = "Standard"

-- ── finishers: the kill effects come later (user: "don't add the actual effects in yet"); shown as COMING SOON
Market.Finishers = {
	{ Key = "Ash", Name = "ASH", Blurb = "They crumble into embers." },
	{ Key = "Shatter", Name = "SHATTER", Blurb = "Frozen solid, then smashed." },
	{ Key = "Volt", Name = "VOLT", Blurb = "A crack of lightning." },
	{ Key = "Void", Name = "VOID", Blurb = "Pulled into nothing." },
}

-- ── boosts (Robux). XP = the kills that count toward your level, and battle pass XP.
Market.XPPass = { Id = 0, Robux = 199, Name = "2x XP PASS", Blurb = "Double XP, forever." } -- game pass
-- Robux product: your guns back (levels kept, full ammo) after dying and coming back at a round end (Services/Restore,
-- UI/RestorePopup). Id 0 = not created yet: free in Studio / for admins, "isn't on sale yet" for everyone else.
-- TODO(user): create it in Creator Hub (DAWN > Monetization > Developer Products, 25 Robux) and paste the id here.
Market.RestoreLoadout = { Id = 0, Robux = 25, Name = "RESTORE LOADOUT", OfferTime = 20 }
Market.XPBoost = { Id = 0, Robux = 49, Name = "1 HOUR XP BOOST", Blurb = "Double XP for an hour of play.", Seconds = 3600 } -- product
-- Credit packs (developer products): Bonus = the extra shown on the card; Shine/Sparkle = the shop card effects (see
-- Featured): the two big packs shine, BEST VALUE (the last) sparkles too
Market.CreditPacks = {
	-- (Image: the user's card art 2026-12-11, a bigger find each: tokens on a crate lid / a spilled pouch / an ammo can /
	-- a supply drop; assets/ids.md)
	{ Id = 0, Robux = 99, Credits = 500, Bonus = 0, Image = "rbxassetid://113111261620090" },
	{ Id = 0, Robux = 199, Credits = 1100, Bonus = 100, Image = "rbxassetid://70536349940655" },
	{ Id = 0, Robux = 399, Credits = 2400, Bonus = 400, Shine = true, Image = "rbxassetid://135021291957965" },
	{ Id = 0, Robux = 899, Credits = 6000, Bonus = 1500, Shine = true, Sparkle = true, Image = "rbxassetid://85049421495688" },
}

-- ── battle pass. XP from play: Kill each, Round for every round you survive, Boss for a boss killed.
-- Each tier gives its Free reward to everyone and its Premium reward to pass owners (Premium.Id = the game pass).
Market.Pass = {
	Season = 1,
	Name = "FIRST LIGHT",
	Until = 1801353600, -- 2027-01-31 UTC
	TierXP = 100,
	XP = { Kill = 2, Round = 15, Boss = 100 },
	Premium = { Id = 0, Robux = 399 },
	-- tier -> { Free = item, Premium = item }; items: "Credits:N", "Money:N" ($, the saved Money), "Boost:N" (N minutes of
	-- 2x XP, stacks on the 1-hour boost), "Crate:Key" (one unopened crate), "Skin:Key", "Glove:Key". UI/PassPanel draws
	-- every kind, Services/Market gives every kind. The free row leaves only 5, 11 and 17 empty (user 2026-12-03:
	-- "only leave a few blank but 1 and 3 need a reward for sure").
	Tiers = {
		{ Free = "Money:500", Premium = "Credits:100" },
		{ Free = "Credits:50", Premium = "Glove:Recon" },
		{ Free = "Boost:15", Premium = "Skin:UrbanCamo" },
		{ Free = "Glove:Blackout", Premium = "Credits:150" },
		{ Premium = "Skin:Hazard" },
		{ Free = "Credits:75", Premium = "Credits:150" },
		{ Free = "Money:1000", Premium = "Skin:RustBucket" },
		{ Free = "Skin:Woodland", Premium = "Credits:200" },
		{ Free = "Crate:Field", Premium = "Skin:Marble" },
		{ Free = "Credits:100", Premium = "Glove:Frontline" },
		{ Premium = "Credits:200" },
		{ Free = "Skin:DesertTiger", Premium = "Skin:HeatTreated" },
		{ Free = "Money:1500", Premium = "Credits:250" },
		{ Free = "Credits:100", Premium = "Skin:OilSlick" },
		{ Free = "Boost:30", Premium = "Skin:Glitch" },
		{ Free = "Glove:Desert", Premium = "Credits:300" },
		{ Premium = "Skin:ToxicCells" },
		{ Free = "Credits:150", Premium = "Credits:300" },
		{ Free = "Money:2000", Premium = "Skin:Spectre" },
		{ Free = "Skin:CarbonFibre", Premium = "Skin:Prism" },
	},
}

-- lookups
Market.BundleByKey, Market.CrateByKey, Market.GloveByKey = {}, {}, {}
Market.BundleOnly = {} -- "Skin:Key" -> bundle key (never dropped by crates)
for _, b in Market.Bundles do
	Market.BundleByKey[b.Key] = b
	for _, item in b.Items do
		Market.BundleOnly[item] = b.Key
	end
end
for _, c in Market.Crates do
	Market.CrateByKey[c.Key] = c
end
-- each glove's finish (pattern tiles, tones, artwork, rarity) from Config/GloveSkins
local GloveSkins = require(script.Parent.GloveSkins)
for _, g in Market.Gloves do
	Market.GloveByKey[g.Key] = g
	for k, v in GloveSkins[g.Key] or {} do
		g[k] = v
	end
	g.Rarity = g.Rarity or "Basic"
end

-- the tier a total of pass XP reaches (0 = none yet)
function Market.passTier(xp: number): number
	return math.min(#Market.Pass.Tiers, math.floor(xp / Market.Pass.TierXP))
end

return Market
