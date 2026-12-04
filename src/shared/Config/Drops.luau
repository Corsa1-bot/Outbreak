-- Zombie drops (see vault/game.md "Drops"). Two kinds:
--   Boosts: small permanent stat bumps for the picker, kept until they die or the run ends.
--   PowerUps: team-wide, instant or timed.
-- Rarity names/ranks/colours match the upgrade cards (Config.Upgrades.Rarity).
local Drops = {}

Drops.BoostChance = 0.03 -- per kill
Drops.PowerUpChance = 0.025
Drops.MaxPerRound = 5
Drops.Lifetime = 25 -- seconds on the ground
Drops.BlinkAt = 6 -- blink for the last N seconds
Drops.PickupRadius = 4
Drops.Height = 2.2 -- floats this far above the floor

Drops.Rarities = { "Common", "Uncommon", "Rare", "Epic", "Legendary" }
Drops.RarityWeight = { Common = 50, Uncommon = 27, Rare = 15, Epic = 6, Legendary = 2 }
Drops.RarityColor = {
	Common = Color3.fromHex("9A9A9A"),
	Uncommon = Color3.fromHex("4CAF50"),
	Rare = Color3.fromHex("3D8BFF"),
	Epic = Color3.fromHex("A64DFF"),
	Legendary = Color3.fromHex("FFB52E"),
}

-- Boost: one upgrade stat; Values[rank] is the % (or flat amount) for that rarity.
-- op "mul" raises the stat by Values %, "less" lowers it by Values %, "add" adds Values.
Drops.Boosts = {
	Speed = { Stat = "MoveSpeedMult", Op = "mul", Values = { 1, 2, 3, 4, 6 }, Text = "+%d%% move speed permanently" },
	Reload = { Stat = "ReloadMult", Op = "less", Values = { 2, 3, 5, 7, 10 }, Text = "+%d%% reload speed permanently" },
	Health = { Stat = "MaxHealthAdd", Op = "add", Values = { 5, 10, 15, 20, 30 }, Text = "+%d max health permanently" },
	Damage = { Stat = "DamageMult", Op = "mul", Values = { 2, 3, 5, 7, 10 }, Text = "+%d%% damage permanently" },
	Points = { Stat = "KillPointsMult", Op = "mul", Values = { 3, 5, 8, 12, 20 }, Text = "+%d%% points per kill permanently" },
	FireRate = { Stat = "FireRateMult", Op = "mul", Values = { 2, 3, 4, 6, 8 }, Text = "+%d%% fire rate permanently" },
	Accuracy = { Stat = "SpreadMult", Op = "less", Values = { 3, 5, 7, 10, 15 }, Text = "-%d%% bullet spread permanently" },
	Armor = { Stat = "DamageTakenMult", Op = "less", Values = { 2, 3, 4, 6, 8 }, Text = "-%d%% damage taken permanently" },
	Blade = { Stat = "KnifeDamageMult", Op = "mul", Values = { 5, 8, 12, 16, 25 }, Text = "+%d%% knife damage permanently" },
}

-- PowerUp: Duration 0 = instant. Weight = how often it's picked among power-ups.
Drops.PowerUps = {
	FullLoad = { Name = "FULL LOAD", Rarity = "Uncommon", Weight = 22, Duration = 0, Text = "Everyone's ammo refilled" },
	OneShot = { Name = "ONE SHOT", Rarity = "Epic", Weight = 14, Duration = 20, Text = "Every hit kills for 20 s" },
	BlastWave = { Name = "BLAST WAVE", Rarity = "Legendary", Weight = 8, Duration = 0, Text = "Every zombie dies (bosses just feel it), +400 points" },
	Clearance = { Name = "CLEARANCE", Rarity = "Rare", Weight = 12, Duration = 30, Text = "Doors, debris and buys half price for 30 s" },
	DoubleTake = { Name = "DOUBLE TAKE", Rarity = "Rare", Weight = 16, Duration = 30, Text = "Double points for 30 s" },
	BoardUp = { Name = "BOARD UP", Rarity = "Uncommon", Weight = 16, Duration = 0, Text = "Every window boarded, +200 points" },
	CashDrop = { Name = "CASH DROP", Rarity = "Common", Weight = 20, Duration = 0, Text = "+500 points for everyone" },
}

Drops.BlastPoints = 400
Drops.BlastBossChip = 0.05 -- BLAST WAVE kills every zombie but bosses: they lose this share of max health (never the last 1)
Drops.BoardPoints = 200
Drops.CashPoints = 500
Drops.SaleMult = 0.5
Drops.PointsMult = 2 -- Double Take

return Drops
