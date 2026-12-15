-- Downed / revive rules (contract "Round 4").
return {
	BleedOut = 45, -- seconds a downed player has before they die
	ReviveTime = 4, -- hold time for a teammate
	ReviveHealth = 0.5, -- fraction of max health after a revive
	SoloDelay = 2, -- everyone down or dead: seconds of the downed screen before GameOver
	JumpHeight = 4,
	WalkSpeed = 14.5, -- was 16 (user 2026-12-16: slower, so movement has weight and speed perks are felt)
}
