-- Map 2 (Blackwell) progression gates, the PDF's "Warden's Key" page (user decision 2026-12-11: follow the PDF).
-- Server Services/Progress, client World/Progress. Map 1 has none of this (no fuse / seal anchors).
return {
	Fuses = 3, -- picked from the FuseSpot_<n> anchors at match start, one per zone where possible
	SealZone = 9, -- Sub-Level B: never bought, opened only by the seal
	SealTier = 3, -- the boss tier whose last kill opens it (round 15 = tier 3; Config/Boss.Order[3])
	-- the opening (user 2026-12-17: "add more vfx, sound"): server slab motion + client World/SealFX run on the same times
	SealUnseat = 1.3, -- its hand-wheel spins until here, then the bolts let go and air bursts out of the seam
	SealJudder = 2.2, -- the hatch shakes in its frame until here, harder once unseated
	SealMove = 3, -- then grinds aside (flat hatch: along its local +X) or sinks (upright slab)
}
