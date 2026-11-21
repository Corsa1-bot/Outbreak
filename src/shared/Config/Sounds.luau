-- Licensed Creator Store sounds (ProSoundEffects via tools/fx/sfx.py). Pitch = base, Vary = random +/-.
-- StartAt skips into the clip where the useful part begins. Group = SoundGroup under Master (default SFX).
return {
	PistolFire = { Id = 9113029219, Volume = 0.7, Pitch = 1, Vary = 0.04 },
	DryFire = { Id = 9117396530, Volume = 0.5, Pitch = 1.15, Vary = 0.03 },
	MagOut = { Id = 9113104176, Volume = 0.5, Pitch = 1, Vary = 0.03 },
	MagIn = { Id = 9113104208, Volume = 0.55, Pitch = 1, Vary = 0.03 },
	Slide = { Id = 9116357621, Volume = 0.5, Pitch = 1.2, Vary = 0.03 },
	KnifeSwing = { Id = 9126013644, Volume = 0.45, Pitch = 1, Vary = 0.08 },
	KnifeHit = { Id = 9116197517, Volume = 0.6, Pitch = 1, Vary = 0.06 },
	ShellClink = { Id = 9113630798, Volume = 0.25, Pitch = 1.1, Vary = 0.15 },
	MagDrop = { Id = 9125664705, Volume = 0.35, Pitch = 1.2, Vary = 0.08 },
	FleshHit = { Id = 9113511790, Volume = 0.55, Pitch = 1, Vary = 0.12 },
	FleshHit2 = { Id = 9113511790, Volume = 0.5, Pitch = 0.8, Vary = 0.1 },
	BodyThud = { Id = 9113511790, Volume = 0.7, Pitch = 0.55, Vary = 0.06 },
	BoneCrack = { Id = 9119559518, Volume = 0.7, Pitch = 1, Vary = 0.1 },
	HitTick = { Id = 15675032796, Volume = 0.35, Pitch = 1.3, Vary = 0.05, Group = "UI" },

	-- Map 1 ambience (Loop = played with Sfx.loop)
	NightBed = { Id = 9112764891, Volume = 0.3, Loop = true, Group = "Ambience" },
	WindLow = { Id = 9113286969, Volume = 0.18, Loop = true, Group = "Ambience" },
	FluorescentHum = { Id = 9116269079, Volume = 0.22, Loop = true, Group = "Ambience" },
	FridgeHum = { Id = 9116269079, Volume = 0.18, Pitch = 0.6, Loop = true, Group = "Ambience" },
	NeonBuzz = { Id = 9113284254, Volume = 0.2, Loop = true, Group = "Ambience" },
	DistantGroan = { Id = 9114628818, Volume = 0.35, Pitch = 0.7, Vary = 0.1, Group = "Ambience" },
	PowerOn = { Id = 9117882918, Volume = 0.6 },
	LightFlicker = { Id = 9119583835, Volume = 0.25, Vary = 0.1, Group = "Ambience" },
}
