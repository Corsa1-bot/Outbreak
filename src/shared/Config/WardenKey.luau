-- Map 2 (Blackwell) exit key, the PDF's page 3 "THE WARDEN'S KEY" (server Services/WardenKey, client World/WardenKey,
-- UI/KeyTracker, World/VaultCutscene; models Shared/Modules/KeyParts). Map 1 has none of this.
return {
	Parts = { "Seal", "Chip", "Blade", "Core" }, -- HUD order = the key read bow -> tip (the core sits in the bow)
	Names = { Blade = "KEY BLADE", Seal = "WARDEN'S SEAL", Chip = "KEYCARD CHIP", Core = "KEY CORE" },
	Assembly = { "Blade", "Seal", "Chip" }, -- what the jig needs (the core comes off the round 20 boss)
	-- ServerStorage.Signals.BossDefeated(variantName, deathCFrame, round) -> the part that boss drops
	-- ("Patient" opens Sub-Level B: Services/Progress). Names are matched without spaces / case.
	Bosses = { orderly = "Blade", headdoctor = "Chip", warden = "Core" },
	-- fallback when no BossDefeated fires (Behemoth-family bosses on the map): the LAST boss of a tier's fight
	Tiers = { [1] = "Blade", [2] = "Chip", [4] = "Core" },
	PickupScale = { Blade = 1.5, Seal = 1.9, Chip = 2.8, Core = 3 },
	PickupHeight = 2.3, -- over the floor at the drop spot
	PickupReach = 8,
	AssembleFrom = 11, -- PDF: rounds 11-14 (later rounds still allowed, so a team that ran past it isn't stuck)
	AssembleTime = 45, -- seconds of jig time; it only runs while a round's horde is up
	HitPause = 1.4, -- a zombie hit on the jig stalls it this long
	LurePull = 0.55, -- zombies weigh the jig's distance x this against the players' (Zombie/Brain lure)
	FinalRound = 20, -- the Warden: dying here restarts the round (workspace Hardcore = true: game over)
	CutsceneTime = 10, -- the vault door (client World/VaultCutscene), then the end card
	EndCardTime = 5,
}
