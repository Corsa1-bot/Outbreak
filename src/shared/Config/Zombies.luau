-- Zombie types and combat tuning.
return {
	Types = {
		Walker = { HealthMult = 1, Damage = 50, FromRound = 1, Weight = 1 },
		Runner = { HealthMult = 0.6, Damage = 35, FromRound = 4, Weight = 0.35, Speed = "Sprint", LimbMult = 0.8 },
		Brute = { HealthMult = 3, Damage = 80, FromRound = 6, Weight = 0.15, Speed = "Walk", TearTime = 0.5, Scale = 1.3, LimbMult = 2, Reach = 1.3 },
		-- tiers: tougher variants that join from later rounds (weight ramps up over 3 rounds from FromRound)
		Feral = {
			HealthMult = 0.9, Damage = 40, FromRound = 6, Weight = 0.35, Speed = "Feral", LimbMult = 0.9,
			TearTime = 0.8, CrawlMult = 2, CrawlDamage = 35, EyeColor = Color3.fromRGB(255, 60, 40),
		},
		Armoured = {
			HealthMult = 2, Damage = 60, FromRound = 8, Weight = 0.3, LimbMult = 1.6, CrawlDamage = 40,
			Armour = 0.55, -- torso + neck damage taken while the vest is on
			Helmet = 0.2, -- a helmet takes the first head hit (this much of it gets through), then flies off
			EyeColor = Color3.fromRGB(150, 210, 255),
		},
		-- raised by THE HOLLOW only (FromRound past any game: never picked for a normal spawn)
		Skeleton = { HealthMult = 0.55, Damage = 35, FromRound = math.huge, Weight = 0, Speed = "Jog", LimbMult = 0.7 },
		Bloater = {
			HealthMult = 2.2, Damage = 50, FromRound = 11, Weight = 0.2, Speed = "Walk", LimbMult = 1.2, CrawlDamage = 35,
			-- pops on death; damage falls off to the edge. Cloud (user 2026-11-26): the same toxic cloud as the Swell's death
			-- after the blast, smaller (Services/Gas: swells Radius0 -> Radius over Grow s, gone at Time s)
			Burst = { Radius = 11, Damage = 45, Delay = 0.35, Cloud = { Radius0 = 4, Radius = 10, Grow = 5, Time = 10, Dps = 5 } },
			EyeColor = Color3.fromRGB(170, 255, 90),
		},
		-- Map 2 (Blackwell) types, the PDF's page 4 (behaviour: Zombie/Kinds + Config/Asylum). Map = only spawned there.
		-- Grow = extra weight share per round past FromRound (they take a bigger share every round).
		-- Model = the Claude Design model key in ReplicatedStorage.Models.Zombies (lead/boss-models); until it is baked,
		-- Rig clones Base and welds on the Dress add-ons (Zombie/Rig DRESS). Swapping = nothing: the model just appears.
		-- Placed = never picked for a normal spawn (Sleepers lie on beds from round start: Services/Zombies.runRound).
		Straitjacket = {
			HealthMult = 1.3, Damage = 40, FromRound = 5, Weight = 0.12, Grow = 0.025, Speed = "Jog", LimbMult = 1.1,
			Map = "Blackwell", Model = "StraitjacketZombie", Base = "Walker", Dress = "Straitjacket", NoArms = true,
			EyeColor = Color3.fromRGB(255, 236, 200),
		},
		Nurse = {
			HealthMult = 0.55, Damage = 25, FromRound = 6, Weight = 0.08, Grow = 0.015, Speed = "Walk", LimbMult = 0.7,
			Map = "Blackwell", Model = "NurseZombie", Base = "Walker", Dress = "Nurse",
			EyeColor = Color3.fromRGB(190, 255, 215),
		},
		VentCrawler = {
			HealthMult = 0.7, Damage = 35, FromRound = 7, Weight = 0.1, Grow = 0.02, Speed = "Sprint", LimbMult = 0.8,
			Map = "Blackwell", Model = "VentCrawlerZombie", Base = "Runner", Dress = "VentCrawler",
			EyeColor = Color3.fromRGB(255, 120, 60),
		},
		Sleeper = {
			HealthMult = 1.2, Damage = 45, FromRound = 8, Weight = 0, Speed = "Jog", LimbMult = 1,
			Map = "Blackwell", Model = "SleeperZombie", Base = "Walker", Dress = "Sleeper", Placed = true,
			EyeColor = Color3.fromRGB(255, 226, 120),
		},
		-- Map 3 (The Lab, maps/Lab/DESIGN.md; Level1 attr Map = "Lab") hazmat types, one family from the Claude Design
		-- project (assets/design/Map3Zombies/lab-subject-kit.js, user 2026-12-18): Subject = yellow suit, smashed visor,
		-- air tank (the vault cutscene's ceiling drop); Decon = grey, gas mask, sprayer drum (slow, tough); Containment =
		-- orange, hood torn off, no gear (fast, frail). No behaviour of their own yet: plain chasers.
		Subject = {
			HealthMult = 1.3, Damage = 45, FromRound = 1, Weight = 0.3, Grow = 0.02, Speed = "Jog", LimbMult = 1.1,
			Map = "Lab", Model = "SubjectZombie", Base = "Walker",
			EyeColor = Color3.fromRGB(180, 255, 90),
		},
		Decon = {
			HealthMult = 1.8, Damage = 55, FromRound = 4, Weight = 0.15, Grow = 0.015, Speed = "Walk", LimbMult = 1.4,
			Map = "Lab", Model = "DeconZombie", Base = "Walker",
			EyeColor = Color3.fromRGB(180, 255, 90),
		},
		Containment = {
			HealthMult = 0.75, Damage = 35, FromRound = 6, Weight = 0.12, Grow = 0.02, Speed = "Sprint", LimbMult = 0.8,
			Map = "Lab", Model = "ContainmentZombie", Base = "Runner",
			EyeColor = Color3.fromRGB(180, 255, 90),
		},
	},

	-- (user 2026-12-16 "some zombies slower (not by much)": Jog 10, Sprint 15, Feral 17 before; the player went 16 -> 14.5)
	Speeds = { Walk = 5, Jog = 9, Sprint = 13.5, Feral = 15.5, Crawl = 2.5 },
	-- over a window sill (Modules/VaultPath): TripShare fall on their face inside; Pace by speed, +- PaceVary each
	Vault = { TripShare = 0.2, Pace = { Walk = 1, Jog = 1.12, Sprint = 1.3, Feral = 1.35 }, PaceVary = 0.08 },
	CrawlerDamage = 30,

	AttackRange = 4,
	-- leapers (user 2026-11-26): from round FromRound a share of the walking types can pounce from Min..Max studs when the
	-- way is clear: a short crouch (the telegraph), a low physics arc onto you, a claw on landing
	Leap = { FromRound = 3, Share = 0.18, ShareGrow = 0.015, ShareMax = 0.33, -- user 2026-11-26: from round 3, rarer
		 Min = 6, Max = 13, Cooldown = 6, Apex = 0.25, -- an upright surge, not a jump (Mortuus reference: tools/anim/leap.py) -- low and long, body pitched forward (user: "leaping FORWARD not up")
		 DamageMult = 1.2,
		 -- the rake only hits a player inside a box ahead of the zombie during the strike (user 2026-11-26: dodgeable):
		 -- forward reach + StrikeReach, StrikeWidth either side, for StrikeTime s after it lands
		 StrikeReach = 0.6, StrikeWidth = 1.9, StrikeTime = 0.14,
		Types = { Walker = true, Runner = true, Feral = true } },
	AttackCooldown = 1.2,
	TearTime = 1.2,

	HitMult = { Head = 4, Neck = 2, Torso = 1.25, Limb = 0.9 },
	-- headshots (user 2026-12-03 "headshotting with any gun/melee needs a hs multiplier"): a gun's head hit = HitMult.Head x
	-- its Config/Weapons HeadMult, never below GunHeadMultMin (x4 = 2x a bullet's base, 1.6x a torso hit); a melee hit on
	-- the head box (any slot) = x MeleeHeadMult on top of its damage (one-shot melee stays one-shot). Zombie/Damage.
	GunHeadMultMin = 0.5,
	MeleeHeadMult = 1.5,
	-- damage a limb takes before it comes off (pistol limb hit = 22.5, so ~3 hits); fixed, not per round
	LimbHealth = 50,
	CorpseTime = 8,
	-- (user 2026-12-04: "when theres a large pile up of zombies ... despawn quicker when in large groups"): a body with
	-- more than Start others within Radius studs lasts PerBody s less per extra body, never under Min s; the whole
	-- pile is cut down with it. Past Cap bodies on the map the oldest go first. Services/Zombies.
	CorpsePile = { Radius = 14, Start = 3, PerBody = 1.2, Min = 1.5, Cap = 24 },
}
