-- Mystery box (vault/armoury.md): a 950 gamble with a moving spot. Server rules in Services/Box; the client draws
-- the crate (ReplicatedStorage.Models.MysteryBox), the cycling guns, the crow and the light pillar.
return {
	Cost = 950,
	RollTime = 4.2, -- guns cycle this long (client: 0.08 s swaps slowing to 0.4 s)
	OfferTime = 10, -- the final gun bobs this long; only the buyer can take it
	SafeRolls = 4, -- the first rolls at a spot never move it
	MoveBase = 0.15, -- then the move chance is MoveBase + MoveStep per roll past SafeRolls
	MoveStep = 0.05,
	MoveTime = 8, -- crow -> lift -> lands at another spot this much later
	Size = Vector3.new(7, 2.6, 2.6), -- the crate's collider (long axis along the spot's X)
	PromptDistance = 7,

	-- only guns that have SHIPPED can be rolled: listed here AND built in ReplicatedStorage.Models.Weapons.<key>.
	-- Lane B adds each key once its model + viewmodel pass their gates. Weights below stay the design's.
	Ready = {
		"SMG", "Shotgun", "MG", "Coachgun", "Ranger", "Patriot", "Speakeasy",
		"Warden", "Rattler", "Mauler", "Brigand", "Hammer", "Longbow", "Thumper", "Nova", "ArcCoil",
		"Kestrel", "Bulwark", "Quarrel", -- Armoury II
		"Tsukiyo", "Firebreak", "Ripsaw", -- Armoury II main-slot melee (Lane A)
	},

	-- box pool: weight per gun key in Config/Weapons (the starter pistol and knife are never rolled)
	Weights = {
		SMG = 3, Shotgun = 3, MG = 3, Coachgun = 3, Ranger = 3, Patriot = 3, Speakeasy = 3,
		Warden = 6, Rattler = 6, Mauler = 6, Brigand = 6, Thumper = 6,
		Hammer = 4, Longbow = 4,
		Nova = 1.5, ArcCoil = 1.5, -- specials: rare (user 2026-12-01 "nova should be special"); Gale is out (2026-11-25)
		Kestrel = 6, Bulwark = 6, Quarrel = 4, -- Armoury II (2026-11-27)
		Tsukiyo = 4, Firebreak = 5, Ripsaw = 3, -- main-slot melee (lead 2026-11-27)
	},

	-- reveal tier per gun (World/BoxThemes, user 2026-12-14 "different vfx dependent on the gun rarity"): the game's
	-- rarity names + colours (Config/Drops RarityColor). Wall-buy class = Common, box guns = Rare, the showpieces = Epic,
	-- wonders = Legendary. A key missing here: Wonder -> Legendary, a wall price -> Common, else Rare.
	Rarity = {
		SMG = "Common", Shotgun = "Common", MG = "Common", Coachgun = "Common", Ranger = "Common", Patriot = "Common", Speakeasy = "Common",
		Warden = "Rare", Rattler = "Rare", Mauler = "Rare", Brigand = "Rare", Kestrel = "Rare", Bulwark = "Rare", Quarrel = "Rare",
		Tsukiyo = "Rare", Firebreak = "Rare",
		Hammer = "Epic", Longbow = "Epic", Thumper = "Epic", Ripsaw = "Epic",
		Nova = "Legendary", ArcCoil = "Legendary", Gale = "Legendary", Lullaby = "Legendary",
	},

	-- FALLBACK only: the live spots are the handles in workspace.Map.BoxSpots (Build/BoxSpots), moved by hand in Studio.
	-- Last Stop spots: floor point + yaw (the crate's front, the side you stand at, looks along -Z rotated by Yaw).
	-- Each was checked on the pre-ship gate's walk grid: crate + 3 studs of standing room clear, reachable.
	Spots = {
		{ Name = "Forecourt", Pos = Vector3.new(-58.5, 0, -30), Yaw = 270, Start = true }, -- user 2026-12-03: moved out of the alley to the west lot, backed onto the boundary chain-link (x -62), facing the lot
		{ Name = "Garage", Pos = Vector3.new(-56.8, 0, -8), Yaw = 270 },
		{ Name = "Diner", Pos = Vector3.new(61.5, 0, -20.5), Yaw = 90 }, -- beside the storeroom door (the corridor itself is 5 wide)
		{ Name = "BackLot", Pos = Vector3.new(-7, 0, 50), Yaw = 180 }, -- against the shop's back wall
		{ Name = "PoolDeck", Pos = Vector3.new(111, 0, -12.9), Yaw = 180 }, -- motel wall, faces the pool
		{ Name = "Courtyard", Pos = Vector3.new(86.1, 0.1, 26), Yaw = 270 }, -- far side of the pool
		{ Name = "DriveIn", Pos = Vector3.new(163.6, 0, 108.5), Yaw = 90 }, -- 2026-12-04: off the bunker apron, north along the east fence (lead OK)
	},
}
