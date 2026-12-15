-- Client movement tuning (Lane B). Base speed comes from the player attr BaseWalkSpeed (server).
return {
	SprintMult = 1.45,
	CrouchMult = 0.55,
	DownedMult = 0.25,
	AimMult = 0.7, -- walking while fully aimed down sights

	EyeRaise = 0.45, -- camera studs above the avatar's own eyes (user 2026-12-19: "we look smaller than the zombies")
	CrouchDrop = 1.6, -- camera studs lower when crouched
	DownedDrop = 2.6, -- camera studs lower when downed (near the floor)

	SprintRaise = 0.28, -- s after sprinting before the gun can fire again

	AirSpread = 4, -- extra spread (deg) while airborne
	LandSpread = 2.5, -- extra spread right after landing, fades over LandWindow
	LandWindow = 0.4,
	JumpCooldown = 0.75, -- s after landing before the next jump (user 2026-11-25: no jump spam)
}
