-- Post-round upgrades (see vault/game.md "Upgrades"). Each tier applies its effects once more.
-- Effect = { stat, op, value }: op "mul" multiplies, "add" adds, "set" overwrites (strings).
-- Stats ending in Mult/Add are read by the server; the client-facing ones are copied to player attrs.
local Upgrades = {}

Upgrades.OfferCount = 3
Upgrades.PickTime = 15

-- rarity weight at round r = Base * (1 + Grow * (r - 1)), never below Min
Upgrades.Rarity = {
	Common = { Base = 55, Grow = -0.03, Min = 12, Rank = 1 },
	Uncommon = { Base = 25, Grow = 0.02, Rank = 2 },
	Rare = { Base = 14, Grow = 0.06, Rank = 3 },
	Epic = { Base = 5, Grow = 0.10, Rank = 4 },
	Legendary = { Base = 1.5, Grow = 0.15, Rank = 5 },
}

-- player attrs the client reads (contract); everything else stays on the server
Upgrades.ClientStats = { "ReloadMult", "FireRateMult", "SpreadMult", "RecoilMult", "AimSpeedMult", "MoveSpeedMult", "KnifeRangeMult", "Sight", "MagAdd" }

Upgrades.Defaults = {
	-- client
	ReloadMult = 1, FireRateMult = 1, SpreadMult = 1, RecoilMult = 1, AimSpeedMult = 1, MoveSpeedMult = 1, KnifeRangeMult = 1, Sight = "",
	-- server
	DamageMult = 1, HeadMultAdd = 0, LastRoundMult = 1, RefundChance = 0, MagAdd = 0, ReserveAdd = 0,
	LimbDamageMult = 1, LegDamageMult = 1, KnifeDamageMult = 1, KnifeSever = 0, KnifeHeal = 0,
	SplatterChance = 0, CrawlerPointsAdd = 0,
	KillPointsMult = 1, HeadPointsAdd = 0, RepairPointsMult = 1, RepairTimeMult = 1, Interest = 0,
	MaxHealthAdd = 0, RegenDelayAdd = 0, RegenRateMult = 1, KillHeal = 0, LastStand = 0, DamageTakenMult = 1,
	-- skill tree (Services/Skills)
	BossDamageTakenMult = 1, BossWeakMult = 1, SecondWind = 0, FieldMedic = 0, Overkill = 0, Headhunter = 0,
}

local function up(id, name, category, rarity, maxTier, desc, effects, group)
	return { Id = id, Name = name, Category = category, Rarity = rarity, MaxTier = maxTier, Desc = desc, Effects = effects, Group = group, Icon = category }
end

Upgrades.List = {
	-- Weapon
	up("HotLoads", "Hot Loads", "Weapon", "Common", 3, "+15% gun damage", { { "DamageMult", "mul", 1.15 } }),
	up("HairTrigger", "Hair Trigger", "Weapon", "Uncommon", 3, "+12% fire rate", { { "FireRateMult", "mul", 1.12 } }),
	up("SpeedLoader", "Speed Loader", "Weapon", "Uncommon", 3, "Reload 15% faster", { { "ReloadMult", "mul", 0.85 } }),
	up("DeepPockets", "Deep Pockets", "Weapon", "Common", 3, "+50% reserve ammo", { { "ReserveAdd", "add", 40 } }),
	up("SteadyHands", "Steady Hands", "Weapon", "Common", 3, "-20% bullet spread", { { "SpreadMult", "mul", 0.8 } }),
	up("ExtendedMag", "Extended Mag", "Weapon", "Rare", 3, "+35% magazine size", { { "MagAdd", "add", 3 } }),
	up("Compensator", "Compensator", "Weapon", "Rare", 2, "-25% recoil", { { "RecoilMult", "mul", 0.75 } }),
	up("Scavenger", "Scavenger", "Weapon", "Rare", 3, "Kills have a 15% chance to put a round back in the mag", { { "RefundChance", "add", 0.15 } }),
	up("LastRound", "Last Round", "Weapon", "Epic", 1, "The last bullet in a magazine deals triple damage", { { "LastRoundMult", "mul", 3 } }),
	up("Executioner", "Executioner", "Weapon", "Epic", 3, "Headshots deal +75% more", { { "HeadMultAdd", "add", 0.75 } }),

	-- Sights / attachments (one sight at a time)
	up("ReflexSight", "Reflex Sight", "Sight", "Rare", 1, "Red-dot sight, aim 10% faster", { { "Sight", "set", "Reflex" }, { "AimSpeedMult", "mul", 1.1 } }, "Sight"),
	up("HoloSight", "Holo Sight", "Sight", "Epic", 1, "Holographic sight, -10% spread", { { "Sight", "set", "Holo" }, { "SpreadMult", "mul", 0.9 } }, "Sight"),
	up("LaserModule", "Laser Module", "Sight", "Rare", 1, "-30% hip-fire spread", { { "SpreadMult", "mul", 0.7 } }),
	up("QuickHolster", "Quick Holster", "Sight", "Uncommon", 2, "Aim down sights 20% faster", { { "AimSpeedMult", "mul", 1.2 } }),

	-- Melee
	up("SharpEdge", "Sharp Edge", "Melee", "Common", 3, "+40% knife damage", { { "KnifeDamageMult", "mul", 1.4 } }),
	up("LongReach", "Long Reach", "Melee", "Rare", 2, "+20% knife reach", { { "KnifeRangeMult", "mul", 1.2 } }),
	up("Butcher", "Butcher", "Melee", "Rare", 3, "Knife kills heal 15 HP", { { "KnifeHeal", "add", 15 } }),
	up("BoneSaw", "Bone Saw", "Melee", "Epic", 1, "Every knife hit takes off the limb it lands on", { { "KnifeSever", "add", 1 } }),

	-- Gore
	up("HollowPoints", "Hollow Points", "Gore", "Common", 3, "Limbs break 35% faster", { { "LimbDamageMult", "mul", 1.35 } }),
	up("Kneecapper", "Kneecapper", "Gore", "Uncommon", 2, "Leg hits deal +50% to legs: more crawlers", { { "LegDamageMult", "mul", 1.5 } }),
	up("Splatter", "Splatter", "Gore", "Uncommon", 3, "Kills have a 25% chance to blow off an extra limb", { { "SplatterChance", "add", 0.25 } }),
	up("GutterRat", "Gutter Rat", "Gore", "Uncommon", 2, "+30 points for killing a crawler", { { "CrawlerPointsAdd", "add", 30 } }),
	up("Deadeye", "Deadeye", "Gore", "Legendary", 1, "Headshots deal triple and headshot kills give +100 points", { { "HeadMultAdd", "add", 8 }, { "HeadPointsAdd", "add", 100 } }),

	-- Economy
	up("Bounty", "Bounty", "Economy", "Common", 3, "+20% kill points", { { "KillPointsMult", "mul", 1.2 } }),
	up("Carpenter", "Carpenter", "Economy", "Uncommon", 2, "Repair 20% faster for +50% points", { { "RepairTimeMult", "mul", 0.8 }, { "RepairPointsMult", "mul", 1.5 } }),
	up("Interest", "Interest", "Economy", "Rare", 3, "Earn 5% of your points at the start of each round (max 500)", { { "Interest", "add", 0.05 } }),
	up("Jackpot", "Jackpot", "Economy", "Rare", 2, "+50 points per headshot kill", { { "HeadPointsAdd", "add", 50 } }),

	-- Survival
	up("ThickSkin", "Thick Skin", "Survival", "Common", 3, "+25 max health", { { "MaxHealthAdd", "add", 25 } }),
	up("Adrenaline", "Adrenaline", "Survival", "Uncommon", 3, "+8% move speed", { { "MoveSpeedMult", "mul", 1.08 } }),
	up("SecondWind", "Second Wind", "Survival", "Rare", 2, "Health regen starts 1 s sooner and 25% faster", { { "RegenDelayAdd", "add", -1 }, { "RegenRateMult", "mul", 1.25 } }),
	up("Bloodthirst", "Bloodthirst", "Survival", "Rare", 3, "Every kill heals 4 HP", { { "KillHeal", "add", 4 } }),
	up("Juggernaut", "Juggernaut", "Survival", "Epic", 3, "Take 12% less damage", { { "DamageTakenMult", "mul", 0.88 } }),
	up("LastStand", "Last Stand", "Survival", "Legendary", 1, "Once per round, a killing blow leaves you at 1 HP", { { "LastStand", "add", 1 } }),
}

-- ammo upgrades show the cartridge instead of their category's icon
local BULLETS = { HotLoads = true, DeepPockets = true, ExtendedMag = true, Scavenger = true, LastRound = true }
Upgrades.ById = {}
for _, u in Upgrades.List do
	Upgrades.ById[u.Id] = u
	if BULLETS[u.Id] then
		u.Icon = "Bullet"
	end
end

return Upgrades
