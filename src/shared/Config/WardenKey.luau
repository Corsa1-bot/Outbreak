-- Map 2 (Blackwell) exit key, the PDF's page 3 "THE WARDEN'S KEY" (server Services/WardenKey, client World/WardenKey,
-- UI/KeyTracker, World/VaultCutscene; models Shared/Modules/KeyParts). Map 1 has none of this.
return {
	Parts = { "Seal", "Chip", "Blade", "Core" }, -- HUD order = the key read bow -> tip (the core sits in the bow)
	Names = { Blade = "KEY BLADE", Seal = "WARDEN'S SEAL", Chip = "KEYCARD CHIP", Core = "KEY CORE" },
	-- the HUD checklist (UI/KeyTracker): rows in the order a run meets them, and where each comes from while missing
	List = { "Blade", "Seal", "Chip", "Core" },
	From = { Blade = "ROUND 5 BOSS", Seal = "WARDEN'S OFFICE", Chip = "ROUND 10 BOSS", Core = "ROUND 20 BOSS" },
	-- ServerStorage.Signals.BossDefeated(variantName, deathCFrame, round) -> the part that boss drops
	-- ("Patient" opens Sub-Level B: Services/Progress). Names are matched without spaces / case.
	Bosses = { orderly = "Blade", headdoctor = "Chip", warden = "Core" },
	-- fallback when no BossDefeated fires (Behemoth-family bosses on the map): the LAST boss of a tier's fight
	Tiers = { [1] = "Blade", [2] = "Chip", [4] = "Core" },
	PickupScale = { Blade = 1.5, Seal = 1.9, Chip = 2.8, Core = 3 },
	PickupHeight = 2.3, -- over the floor at the drop spot
	PickupReach = 8,
	FinalRound = 20, -- the Warden: dying here restarts the round (workspace Hardcore = true: game over)
	CutsceneTime = 10, -- the vault door (client World/VaultCutscene), then the end card
	-- the final stand (user 2026-12-17): the key turns, the door draws its 12 bolts over HoldTime s while the horde comes
	HoldTime = 30,
	Hold = { Base = 8, PerPlayer = 4, Gap = 0.6, Second = 0.6 }, -- zombies at the turn; Second x that again at half time
	CutFrom = 5.2, -- after a hold-out the cutscene starts at the door unseating (the key + bolts were the hold-out)
	WalkInTime = 17, -- after the door: the walk into Map 3's antechamber + the Subject (client World/VaultEnding: T.stop 14 + its fade-in and hand-back, measured 15.4 s + the 0.9 s black between)
	EndCardTime = 5,
}
