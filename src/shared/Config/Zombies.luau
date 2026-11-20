-- Zombie types and combat tuning.
return {
	Types = {
		Walker = { HealthMult = 1, Damage = 50, FromRound = 1, Weight = 1 },
		Runner = { HealthMult = 0.6, Damage = 35, FromRound = 4, Weight = 0.35, Speed = "Sprint" },
		Brute = { HealthMult = 3, Damage = 80, FromRound = 6, Weight = 0.15, Speed = "Walk", TearTime = 0.5, Scale = 1.3 },
	},

	Speeds = { Walk = 5, Jog = 10, Sprint = 15, Crawl = 2.5 },
	CrawlerDamage = 30,

	AttackRange = 4,
	AttackCooldown = 1.2,
	TearTime = 1.2,

	HitMult = { Head = 4, Neck = 2, Torso = 1, Limb = 0.75 },
	SeverShare = 0.4,
	CorpseTime = 8,
}
