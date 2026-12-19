-- Licensed Creator Store sounds (ProSoundEffects via tools/fx/sfx.py). Pitch = base, Vary = random +/- pitch,
-- VolVary = random +/- volume share. Ids = several takes (one per play, never the same twice in a row).
-- StartAt skips into the clip; Length cuts it; Delay starts it later (echo tails); Near/Far = roll-off studs.
-- Group = SoundGroup under Master (default SFX). Guns layer several entries per shot (FX/GunFX LAYERS).
return {
	PistolFire = { Ids = { 9114688796, 9114689028 }, Volume = 0.36, Pitch = 1, Vary = 0.012, VolVary = 0.05, Length = 0.9 },
	DryFire = { Id = 9117396530, Volume = 0.5, Pitch = 1.15, Vary = 0.03 },
	MagOut = { Id = 9113104176, Volume = 0.5, Pitch = 1, Vary = 0.03 },
	MagIn = { Id = 9113104208, Volume = 0.55, Pitch = 1, Vary = 0.03 },
	Slide = { Id = 9116357621, Volume = 0.5, Pitch = 1.2, Vary = 0.03 },
	-- wall guns (PSE; Length cuts multi-shot clips to the first shot)
	-- 2026-11-25: every gun = one recording family, each clip measured with PlaybackLoudness in Play (attack within 0.03 s,
	-- peak 250+; three old shotgun / SMG takes were near silent or started 0.5 s late); pitch +-1.2 %, level by peak
	GunBody = { Id = 9112912936, Volume = 0.16, Pitch = 0.7, Vary = 0.012, VolVary = 0.05, Length = 0.4 },
	-- 2026-11-23 round 6: crack/body takes + a mechanical layer per gun + an indoor/outdoor tail
	SMGFire = { Ids = { 9114718333, 9114718571, 9114719032, 9114717159 }, Volume = 0.32, Pitch = 1.02, Vary = 0.012, VolVary = 0.05, Length = 0.5 },
	SMGBoltClack = { Id = 9116357621, Volume = 0.1, Pitch = 1.6, Vary = 0.02, VolVary = 0.08, Length = 0.12 },
	SMGBolt = { Id = 9117889191, Volume = 0.5, Pitch = 1.1, Vary = 0.03, Length = 0.6 },
	ShotgunFire = { Ids = { 9114716017, 9114705050, 9114723843 }, Volume = 0.95, Pitch = 1, Vary = 0.012, VolVary = 0.05, Length = 1.1 },
	ShotgunBody = { Id = 9112912936, Volume = 0.42, Pitch = 0.75, Vary = 0.012, VolVary = 0.05, Length = 0.7 },
	ShotgunPump = { Id = 9112913564, Volume = 0.6, Pitch = 1.05, Vary = 0.05, VolVary = 0.08, Length = 0.55 },
	ShellIn = { Id = 9113104208, Volume = 0.45, Pitch = 1.35, Vary = 0.06 },
	-- Area weapons (FX/WeaponFX): launcher thunk + mortar boom, plasma zip + burst, tesla zaps, air cannon blast
	ThumperFire = { Id = 9114659666, Volume = 0.85, Pitch = 0.94, Vary = 0.012, VolVary = 0.05, Length = 0.55 },
	ThumperBoom = { Ids = { 9116973611, 9118612665 }, Volume = 1, Pitch = 0.9, Vary = 0.05, VolVary = 0.1, Near = 15, Far = 300 },
	NovaFire = { Ids = { 9119902088, 9119901851, 9119901727 }, Volume = 0.6, Pitch = 1.0, Vary = 0.02, VolVary = 0.06, Length = 0.42 }, -- 2026-11-25: was too deep
	NovaHit = { Id = 9120705982, Volume = 0.7, Pitch = 1.05, Vary = 0.06, VolVary = 0.1, Length = 1.2, Near = 10, Far = 160 },
	ArcFire = { Ids = { 9116276051, 9116275998, 9116276288 }, Volume = 0.85, Pitch = 0.9, Vary = 0.02, VolVary = 0.08 },
	ArcZap = { Ids = { 9114277757, 9114277402, 9114277338, 9114277623 }, Volume = 0.55, Pitch = 1, Vary = 0.08, VolVary = 0.1, Near = 8, Far = 120 },
	ArcCoilCharge = { Ids = { 9125980435, 9125980784 }, Volume = 0.6, Pitch = 1.2, Vary = 0.04, Length = 0.35 },
	-- 2026-11-25 box guns: one recording family each, measured in Play (attack <= 0.06 s, peaks 190-525, levels set by peak)
	NovaBody = { Ids = { 9114314601, 9114314401 }, Volume = 0.2, Pitch = 1.5, Vary = 0.02, VolVary = 0.06, StartAt = 0.7, Length = 0.28 },
	NovaVent = { Id = 9118884310, Volume = 0.8, Pitch = 1.05, Vary = 0.02, StartAt = 0.84, Length = 0.9 },
	NovaPower = { Id = 9119816522, Volume = 0.9, Pitch = 1.4, Vary = 0.02, StartAt = 0.55, Length = 0.9 },
	ArcBody = { Id = 9119992532, Volume = 1, Pitch = 0.85, Vary = 0.02, VolVary = 0.08 },
	ArcCoilPower = { Ids = { 9125980435, 9125980784 }, Volume = 0.6, Pitch = 1.05, Vary = 0.02, Length = 0.8 },
	GaleFire = { Ids = { 9125577419, 9125577695, 9125577719 }, Volume = 0.9, Pitch = 1, Vary = 0.05, VolVary = 0.1, Length = 1.5 },
	-- Mystery box (World/MysteryBox): lid creak / shut, hum swell, a music-box note per model swap, reveal note, the
	-- crow (raven caw + wing flaps), chains when it lifts away, the thud when it lands at the next spot
	BoxOpen = { Id = 9120839174, Volume = 0.6, Pitch = 0.8, Vary = 0.04, Near = 8, Far = 90 },
	BoxClose = { Id = 9113466920, Volume = 0.5, Pitch = 0.9, Vary = 0.05, Length = 0.6, Near = 8, Far = 90 },
	BoxHum = { Id = 9113030112, Volume = 0.45, Pitch = 1.25, Vary = 0.02, Length = 4.6, Near = 8, Far = 70 },
	BoxTick = { Ids = { 9117042092, 9117040377, 9117043866 }, Volume = 0.3, Pitch = 1.4, Vary = 0.08, Length = 0.25, Near = 6, Far = 60 },
	BoxReveal = { Id = 9117043866, Volume = 0.55, Pitch = 0.9, Vary = 0.02, Length = 1.4, Near = 8, Far = 80 },
	CrowCaw = { Ids = { 9118067220, 9118066001, 9118066003 }, Volume = 0.8, Pitch = 1, Vary = 0.06, Near = 10, Far = 140 },
	CrowFlap = { Ids = { 9113444620, 9113444803 }, Volume = 0.6, Pitch = 1, Vary = 0.08, Near = 8, Far = 90 },
	ChainLift = { Ids = { 9113763590, 9125434858 }, Volume = 0.6, Pitch = 0.85, Vary = 0.05, Near = 10, Far = 120 },
	BoxThud = { Ids = { 9126260819, 9125870973 }, Volume = 0.8, Pitch = 0.75, Vary = 0.05, Length = 0.9, Near = 10, Far = 140 },
	-- box FX pass (World/BoxFX + BoxThemes, user 2026-12-14): a quiet eerie choral hum round the idle box (PSE "Heavenly
	-- Presence Eerie Choral Tones Dark"), the lid's kick (the thud, lighter), and the reveal stings per rarity tier:
	-- Rare = soft chiming cluster, Epic = a lighter deep boom + a falling shimmer, Legendary = a reverse-cymbal build
	-- through the charged pause, then the deep boom, a glassine synth stinger and a sparkling pass-by tail
	BoxIdleHum = { Id = 9125602736, Loop = true, Volume = 0.22, Pitch = 0.85, Near = 4, Far = 22 },
	BoxKick = { Id = 9126260819, Volume = 0.45, Pitch = 1.2, Vary = 0.05, Length = 0.5, Near = 6, Far = 80 },
	BoxCharge = { Id = 9125626856, Volume = 0.75, Pitch = 1, Near = 8, Far = 100 },
	BoxRare = { Id = 9116394876, Volume = 0.5, Pitch = 1, Vary = 0.03, Near = 8, Far = 90 },
	BoxEpicHit = { Id = 9125404320, Volume = 0.55, Pitch = 1.25, Vary = 0.03, Length = 1.6, Near = 10, Far = 130 },
	BoxEpicShimmer = { Id = 9116418035, Volume = 0.45, Pitch = 0.95, Vary = 0.02, Near = 8, Far = 100 },
	BoxLegendBoom = { Id = 9125404320, Volume = 1, Pitch = 0.78, Near = 14, Far = 220 },
	BoxLegendSting = { Id = 9125641284, Volume = 0.7, Pitch = 0.85, Near = 12, Far = 180 },
	BoxZap = { Ids = { 9114277757, 9114277402, 9114277338, 9114277623 }, Volume = 0.22, Pitch = 1.35, Vary = 0.1, VolVary = 0.25, Near = 4, Far = 40 }, -- spin zaps (the Arc Coil's, small + quiet; BoxFX throttles 0.14 s)
	BoxLegendTail = { Id = 9125635650, Volume = 0.5, Pitch = 0.9, Near = 10, Far = 120 },
	-- Ranger: .223 single-shot cracks pitched down to a heavier marksman report + the op-rod clack
	RangerFire = { Ids = { 9116335036, 9116335175, 9116335315 }, Volume = 0.62, Pitch = 0.82, Vary = 0.012, VolVary = 0.05, Length = 1.1 },
	RangerAction = { Id = 9116357621, Volume = 0.16, Pitch = 1.3, Vary = 0.06, VolVary = 0.1, Length = 0.14 },
	-- Patriot: short-barrel .223 single-shot cracks (each burst round rotates takes) + a light bolt clack
	PatriotFire = { Ids = { 9113176321, 9113176384, 9113176480 }, Volume = 0.36, Pitch = 1, Vary = 0.012, VolVary = 0.05, Length = 0.75 },
	-- Speakeasy: the SMG takes pitched down to a heavy .45 thump
	SpeakeasyFire = { Ids = { 9117401258, 9117401411, 9117397176, 9117402616 }, Volume = 0.5, Pitch = 0.98, Vary = 0.012, VolVary = 0.05, Length = 0.55 },
	-- Box guns: each class its own report (revolver boom, sniper crack + body, AR crack, LMG thump, auto-shotgun, fast SMG)
	WardenFire = { Ids = { 9119297472, 9119297471, 9119297238 }, Volume = 0.8, Pitch = 0.94, Vary = 0.012, VolVary = 0.05, Length = 1.2 },
	LongbowFire = { Id = 9113176986, Volume = 0.62, Pitch = 0.74, Vary = 0.012, VolVary = 0.05, Length = 1.7 },
	LongbowBody = { Id = 9112912106, Volume = 0.35, Pitch = 0.65, Vary = 0.04, VolVary = 0.1, Length = 0.6 },
	-- Quarrel crossbow: PSE 'Crossbow Fire 12' (metallic, spring in tube) for the shot; 'Crossbow Movement Latches 13' = cocking
	QuarrelFire = { Id = 9114001369, Volume = 0.75, Pitch = 1, Vary = 0.03, VolVary = 0.08, Length = 0.8 },
	QuarrelLoad = { Id = 9114004483, Volume = 0.55, Pitch = 1, Vary = 0.02, VolVary = 0.05, Length = 1.4 },
	-- Armoury II feel pass (2026-11-27, Lane B): each gun its own report + reload steps + dry click (PSE, StartAt measured in Play)
	-- Sovereign .50 (pass 3, user: poor; a Desert Eagle .50 as the listening reference): the S&W .357 Big Crack takes
	-- (licensed) for the crack, our sub boom for the chest thump, a heavy slide clack, a long outdoor tail with slap-back
	SovereignFire = { Ids = { 9119297472, 9119297471, 9119296692 }, Volume = 0.9, Pitch = 0.9, Vary = 0.012, VolVary = 0.05, Length = 0.7 },
	SovereignBoom = { Ids = { 130701525665392, 120157181628670 }, Volume = 0.8, Pitch = 1, Vary = 0.02, VolVary = 0.05 },
	SovereignClack = { Id = 9116357621, Volume = 0.22, Pitch = 1.3, Vary = 0.03, Length = 0.12, Delay = 0.07 },
	SovereignTail = { Ids = { 108020703318289, 80524522249034 }, Volume = 0.45, Pitch = 1, Vary = 0.03, VolVary = 0.08, Delay = 0.02 },
	SovereignMagRelease = { Id = 9117396716, Volume = 0.45, Pitch = 0.9, Vary = 0.03, Length = 0.15 },
	SovereignMagOut = { Id = 9113104337, Volume = 0.55, Pitch = 0.88, Vary = 0.03, Length = 0.4 },
	SovereignMagCatch = { Id = 9117396968, Volume = 0.3, Pitch = 0.95, Vary = 0.03, Length = 0.12 },
	SovereignMagIn = { Id = 9113104208, Volume = 0.65, Pitch = 0.86, Vary = 0.03, Length = 0.45 },
	SovereignSlide = { Id = 9116357348, StartAt = 0.13, Volume = 0.75, Pitch = 1.05, Vary = 0.03, Length = 0.4 },
	SovereignDry = { Id = 9117396968, Volume = 0.5, Pitch = 0.85, Vary = 0.03, Length = 0.15 },
	-- Vandal machine pistol: PSE Mini Uzi singles; mag remove/insert takes; PPSH cocking for the top-slide charge
	VandalFire = { Id = 9114729252, Volume = 0.36, Pitch = 1.05, Vary = 0.015, VolVary = 0.06, Length = 0.3 },
	VandalMagOut = { Id = 9113104517, StartAt = 0.24, Volume = 0.5, Pitch = 1.05, Vary = 0.03, Length = 0.35 },
	VandalMagIn = { Id = 9113104509, StartAt = 0.04, Volume = 0.8, Pitch = 1.05, Vary = 0.03, Length = 0.35 },
	VandalChargeBack = { Id = 9116357383, StartAt = 0.13, Volume = 0.45, Pitch = 1.35, Vary = 0.03, Length = 0.3 },
	VandalChargeHome = { Id = 9116357621, StartAt = 0.09, Volume = 0.45, Pitch = 1.35, Vary = 0.03, Length = 0.3 },
	VandalDry = { Id = 9117396574, Volume = 0.45, Pitch = 1.2, Vary = 0.03, Length = 0.12 },
	-- Kestrel bullpup: PSE Steyr AUG short barrel (the bullpup itself); rifle mag + M85 bolt takes
	KestrelFire = { Id = 9113180776, Volume = 0.36, Pitch = 1, Vary = 0.012, VolVary = 0.05, Length = 0.6 },
	KestrelMagOut = { Id = 9113104176, StartAt = 0.04, Volume = 0.5, Pitch = 0.9, Vary = 0.03, Length = 0.25 },
	KestrelMagIn = { Id = 9113104337, Volume = 0.6, Pitch = 0.82, Vary = 0.03, Length = 0.4 },
	KestrelBoltBack = { Id = 9116357383, StartAt = 0.13, Volume = 0.45, Pitch = 1.1, Vary = 0.03, Length = 0.32 },
	KestrelBoltHome = { Id = 9116357355, StartAt = 0.11, Volume = 0.45, Pitch = 1.05, Vary = 0.03, Length = 0.35 },
	KestrelDry = { Id = 9117396777, Volume = 0.45, Pitch = 1.05, Vary = 0.03, Length = 0.12 },
	-- Bulwark 7.62: PSE AK-47 singles (7.62x39); a heavy latch-and-clunk for the mag and the side charging handle
	BulwarkFire = { Ids = { 9114727430, 9114727561, 9114727096 }, Volume = 0.5, Pitch = 0.88, Vary = 0.012, VolVary = 0.05, Length = 0.9 },
	BulwarkMagOut = { Id = 9116723292, Volume = 0.45, Pitch = 0.95, Vary = 0.03, Length = 0.35 },
	BulwarkMagIn = { Id = 9113104176, StartAt = 0.34, Volume = 0.6, Pitch = 0.75, Vary = 0.03, Length = 0.4 },
	BulwarkBoltBack = { Id = 9116357383, StartAt = 0.13, Volume = 0.5, Pitch = 0.85, Vary = 0.03, Length = 0.4 },
	BulwarkBoltHome = { Id = 9116545245, StartAt = 1.32, Volume = 0.55, Pitch = 1, Vary = 0.03, Length = 0.6 },
	BulwarkDry = { Id = 9117396716, Volume = 0.45, Pitch = 0.85, Vary = 0.03, Length = 0.15 },
	LightImpact = { Ids = { 9120962232, 9120962381 }, Volume = 0.3, Pitch = 1.1, Vary = 0.06, VolVary = 0.1, Length = 0.3, Near = 6, Far = 70 },
	-- Quarrel reload steps (feel pass): the draw hauled back ('Latches 13' ratchet run; the 'Slide For Pulling Bow Back' take
	-- measured near silent), the latch catching ('Latches 8'), a bolt drawn from the quiver / laid on the rail ('Crossbow Bolts Impact' scrapes, quiet), seated
	QuarrelDrawGrab = { Id = 9114004212, StartAt = 0.26, Volume = 0.35, Pitch = 1.2, Vary = 0.03, Length = 0.1 },
	QuarrelCock = { Id = 9114004483, StartAt = 0.24, Volume = 0.6, Pitch = 1, Vary = 0.03, Length = 0.55 },
	QuarrelLatch = { Id = 9114004212, StartAt = 0.41, Volume = 0.6, Pitch = 0.95, Vary = 0.03, Length = 0.25 },
	QuarrelBoltDraw = { Id = 9113999366, Volume = 0.3, Pitch = 1.1, Vary = 0.04, Length = 0.35 },
	QuarrelBoltRail = { Id = 9113998001, Volume = 0.25, Pitch = 1.25, Vary = 0.04, Length = 0.3 },
	QuarrelBoltSeat = { Id = 9114004483, StartAt = 0.54, Volume = 0.45, Pitch = 1.3, Vary = 0.03, Length = 0.2 },
	QuarrelDry = { Id = 9114004212, StartAt = 0.26, Volume = 0.35, Pitch = 1.4, Vary = 0.03, Length = 0.1 },
	QuarrelHit = { Ids = { 9113999645, 9113999743 }, Volume = 0.55, Pitch = 1, Vary = 0.05, Length = 0.6, Near = 10, Far = 120 },
	-- the round landing: heavy wall hits (Bullet Impact, deep thud into wall) and a meaty layer on the flesh hit
	HeavyImpact = { Ids = { 9113632067, 9113632523 }, StartAt = 0.14, Volume = 0.45, Pitch = 1, Vary = 0.05, VolVary = 0.1, Length = 0.6, Near = 8, Far = 90 },
	HeavyBodyHit = { Id = 9119062782, StartAt = 0.3, Volume = 0.4, Pitch = 0.9, Vary = 0.05, VolVary = 0.1, Length = 0.35, Near = 8, Far = 90 },
	BrigandFire = { Ids = { 9113193653, 9113193315, 9113193651 }, Volume = 0.34, Pitch = 0.98, Vary = 0.012, VolVary = 0.05, Length = 0.7 },
	HammerFire = { Ids = { 9114699520, 9114699308 }, Volume = 0.6, Pitch = 0.92, Vary = 0.012, VolVary = 0.05, Length = 0.45 },
	MaulerFire = { Ids = { 9112912168, 9112910526, 9112912106 }, Volume = 0.85, Pitch = 0.95, Vary = 0.012, VolVary = 0.05, StartAt = 0.2, Length = 0.7 },
	RattlerFire = { Ids = { 9114714021, 9114717754 }, Volume = 0.36, Pitch = 1.12, Vary = 0.012, VolVary = 0.05, Length = 0.3 },
	-- Longbow bolt cycle: up + back, then home
	BoltUp = { Id = 9116357383, Volume = 0.5, Pitch = 1.15, Vary = 0.04, Length = 0.35 },
	BoltHome = { Id = 9116357355, Volume = 0.55, Pitch = 1.1, Vary = 0.04, Length = 0.35 },
	-- Warden reload: light click as the cylinder swings out, a snap as it closes
	CylinderOut = { Id = 9116357621, Volume = 0.3, Pitch = 1.6, Vary = 0.05, Length = 0.2 },
	CylinderIn = { Id = 9113104208, Volume = 0.45, Pitch = 1.2, Vary = 0.05 },
	-- Coachgun: the shotgun takes a tone lower and harder (sawn-off), break-open latch slide, snap shut
	CoachFire = { Ids = { 9114708745, 9114712545 }, Volume = 1, Pitch = 0.9, Vary = 0.012, VolVary = 0.05, Length = 1.2 },
	CoachOpen = { Id = 9114004212, Volume = 0.55, Pitch = 0.9, Vary = 0.04, VolVary = 0.08, Length = 0.45 },
	CoachClose = { Id = 9116722779, Volume = 0.6, Pitch = 0.95, Vary = 0.04, VolVary = 0.08, Length = 0.4 },
	MGFire = { Ids = { 9114727430, 9114727746 }, Volume = 0.42, Pitch = 0.84, Vary = 0.012, VolVary = 0.05, Length = 0.8 },
	MGBeltRattle = { Ids = { 9116339838, 9116340734 }, Volume = 0.16, Pitch = 1.25, Vary = 0.1, VolVary = 0.15, Length = 0.22 },
	GunTailOut = { Id = 9114720370, Volume = 0.1, Pitch = 0.8, Vary = 0.02, VolVary = 0.1, Delay = 0.09 },
	GunTailIn = { Id = 9113193651, Volume = 0.045, Pitch = 0.85, Vary = 0.02, VolVary = 0.1, Length = 0.6, Delay = 0.03 },
	-- gunsmith muzzle devices (FX/ShotMod: per-gun volume + pitch on these). 2026-12-06 the user hated the old pitched /
	-- EQ'd copy of the normal shot: suppressed = real suppressed takes (PSE "Silenced Pistol H&K SOCOM Mk 23" gas-burst /
	-- more-bolt singles, "Silencer Crunchy Impact" 1-6 for long guns), each one clean single-pulse in Play
	SuppPistol = { Ids = { 9119135785, 9119135796, 9119136142, 9119136124, 9119135228, 9119135485, 9119135495, 9119135779 }, Volume = 1, Vary = 0.02, VolVary = 0.06, Length = 0.45 },
	SuppSMG = { Ids = { 9119134538, 9119134978, 9119134956, 9119134567 }, Volume = 1, Vary = 0.02, VolVary = 0.06, Length = 0.4 },
	SuppRifle = { Ids = { 9119136817, 9119136875, 9119136819, 9119137181, 9119137179, 9119137194 }, Volume = 1, Vary = 0.02, VolVary = 0.06, Length = 0.6 },
	-- compensator: the front crack of PSE "Revolver S&W .38 Snub Nose" singles (sharp, unused by any gun) on top of the report
	CompCrack = { Ids = { 9118162970, 9118162702 }, Volume = 1, Vary = 0.02, VolVary = 0.06, Length = 0.16 },
	MGBolt = { Id = 9116357355, Volume = 0.55, Pitch = 1, Vary = 0.03 },
	MGBelt = { Id = 9116340511, Volume = 0.55, Pitch = 1, Vary = 0.03 },
	-- money + doors (World/BuySounds)
	Purchase = { Ids = { 9113728756, 9113728625 }, Volume = 0.75, Pitch = 1.04, Vary = 0.02, Group = "UI" },
	PurchaseCoin = { Id = 9117246569, Volume = 0.5, Pitch = 1.15, Vary = 0.03, Delay = 0.07, Group = "UI" },
	DoorUnlock = { Id = 9117185722, Volume = 0.6, Pitch = 1, Vary = 0.02, Length = 0.8, Near = 10, Far = 110 },
	DoorSwing = { Id = 9120301282, Volume = 1, Pitch = 0.85, Vary = 0.02, Near = 12, Far = 140 },
	ShutterRoll = { Id = 9113560792, Volume = 0.95, Pitch = 1.05, Vary = 0.02, StartAt = 0.62, Length = 2.6, Near = 14, Far = 160 },
	ChainDrop = { Id = 9113760230, Volume = 0.8, Pitch = 0.95, Vary = 0.02, Near = 10, Far = 110 },
	DebrisFall = { Id = 9120957463, Volume = 0.6, Pitch = 0.95, Vary = 0.02, Near = 14, Far = 160 },
	-- Window barriers (World/BarrierSounds, at the plank). User 2026-12-03: "i dont like the sound for repairing barriers"
	-- (#483's gavel / mallet taps 9125573400 / 605 / 847) and "no noise at all when a zombie breaks down a wood plank":
	-- a plank nailed on = a dull solid wood thunk + one hammer-on-nail tap just after it; a plank torn off = a wood
	-- crack / splinter, ~1.4x the thunk's level (a warning, not a bang). PSE, measured in Play with PlaybackLoudness:
	-- thunks one hit, peak 164-263, gone by 0.2 s; nail takes = the FIRST hit only (Length; 9114756916 skips 0.15 s);
	-- cracks one burst, peak 274-299 (the crate crunch skips 0.3 s of silence).
	BarrierBoard = { Ids = { 9120885468, 9120885223, 9126267420 }, Volume = 0.45, Pitch = 1, Vary = 0.03, VolVary = 0.08, Near = 6, Far = 45, Group = "SFX" },
	BarrierNail = { Ids = { 9114755819, 9114756916 }, Volume = 0.3, Pitch = 1.05, Vary = 0.03, VolVary = 0.1, Length = 0.17, Delay = 0.08, Near = 5, Far = 40, Group = "SFX" },
	BarrierBreak = { Ids = { 9120801707, 9120965080, 9126242455 }, Volume = 0.5, Pitch = 1, Vary = 0.03, VolVary = 0.08, Length = 0.9, Near = 8, Far = 60, Group = "SFX" },
	BossCharge = { Id = 9120051054, Volume = 0.7, Pitch = 0.6, Vary = 0.02, StartAt = 0.45, Length = 2.2, Near = 20, Far = 220 },
	BuyGun = { Id = 9113728625, Volume = 0.5, Pitch = 1, Group = "UI" },
	GunGrab = { Id = 9114701864, Volume = 0.45, Pitch = 1, Vary = 0.05 },
	KnifeSwing = { Id = 9126013644, Volume = 0.45, Pitch = 1, Vary = 0.08 },
	KnifeHit = { Id = 9116197517, Volume = 0.6, Pitch = 1, Vary = 0.06 },
	ShellClink = { Id = 9113630798, Volume = 0.25, Pitch = 1.1, Vary = 0.15 },
	-- 2026-11-25: was a ringing metal clatter pitched up (read as breaking glass) -> a dull hit on loose ground
	MagDrop = { Ids = { 9118768545, 9118767941 }, Volume = 0.3, Pitch = 1.15, Vary = 0.08, Length = 0.5 },
	-- player footsteps, three styles to choose from (Config/Footsteps, World/Footsteps; user 2026-12-02)
	StepBoots = { Ids = { 9114523351, 9114523345, 9114523358 }, Volume = 0.68, Pitch = 1.05, Vary = 0.03, VolVary = 0.08, Length = 0.25 }, -- foot stomp, hard floor (take 9114523161 out: twice as loud as the rest, the run limped)
	StepTactical = { Ids = { 9118250959, 9118250616, 9118249853, 9118247991 }, Volume = 0.2, Pitch = 0.82, Vary = 0.03, VolVary = 0.08, Length = 0.3 }, -- heavy step on concrete
	StepGear = { Ids = { 9113823418, 9113823745, 9113823834 }, Volume = 0.12, Pitch = 1, Vary = 0.03, VolVary = 0.1, Length = 0.3 }, -- cloth / kit movement
	StepScuff = { Ids = { 9118686201, 9118687065 }, Volume = 0.35, Pitch = 1.25, Vary = 0.03, VolVary = 0.1, Length = 0.22 }, -- gritty sole scuff
	StepCloth = { Ids = { 9113823418, 9113823745 }, Volume = 0.08, Pitch = 1.1, Vary = 0.03, VolVary = 0.1, Length = 0.25 },
	-- own jump + landing (World/JumpSounds replaces the Roblox defaults)
	Jump = { Ids = { 9113824230, 9113817566 }, Volume = 0.3, Pitch = 1.1, Vary = 0.06, VolVary = 0.1, Length = 0.35 },
	Land = { Ids = { 9118767941, 9118768256, 9118768545 }, Volume = 0.32, Pitch = 0.85, Vary = 0.06, VolVary = 0.1, Length = 0.45 },
	-- main menu: a soft switch tick on hover, a rifle bolt on click (UI/Menu); dark forest bed (World/Ambience, no birds)
	MenuHover = { Id = 9119717529, Volume = 0.22, Pitch = 0.8, Vary = 0.04, Group = "UI" },
	MenuClick = { Id = 9116357355, Volume = 0.45, Pitch = 1.1, Vary = 0.03, Length = 0.35, Group = "UI" },
	MenuDrone = { Id = 9112775175, Volume = 0.14, Pitch = 0.9, Loop = true, Group = "Ambience" },
	FleshHit = { Id = 9113511790, Volume = 0.55, Pitch = 1, Vary = 0.12 },
	FleshHit2 = { Id = 9113511790, Volume = 0.5, Pitch = 0.8, Vary = 0.1 },
	BodyThud = { Id = 9113511790, Volume = 0.7, Pitch = 0.55, Vary = 0.06 },
	-- boss + tier zombies (PSE / APM, see assets/ids.md)
	BossRoar = { Id = 9113980319, Volume = 1, Pitch = 0.8, Vary = 0.04 }, -- (the player's scream + any boss without its own)
	-- Map 1 boss roars, one each (user 2026-12-13 "Yes, Map 1 too": no two bosses on either map share a roar; intro +
	-- enrage via Config/Boss RoarSfx). Envelopes measured in Play (PlaybackLoudness every 0.1 s): each one sustained block.
	BehemothRoar = { Id = 9113627538, Volume = 1, Pitch = 0.6, Vary = 0.03 }, -- Bull Bellows 5 slowed further: a huge low bellow, 0.3-2.3 s flat
	BoulderRoar = { Id = 9118185409, StartAt = 0.25, Length = 2.6, Volume = 0.85, Pitch = 0.8, Vary = 0.03 }, -- Ripping Growl 5: deep guttural with cracking, gritty rips (rock grinding in the chest)
	SwellRoar = { Id = 9113415557, StartAt = 0.25, Volume = 1, Pitch = 0.7, Vary = 0.03 }, -- Belch Processed Deep Growling Burp 12: a wet, bloated gurgle-roar
	HollowRoar = { Id = 9116304001, StartAt = 0.2, Volume = 1, Pitch = 0.8, Vary = 0.03 }, -- Lion Roar Tired 1 (pitched down, distant, muffled): a hollow call; her scream stays HollowScream
	-- player abilities (user 2026-12-01 round 2): the dash = a thin breathy air burst on top of a fast rush of air and a
	-- cloth whump underneath (a wind-dash feel of our own); the scream = a human yell over the roar, pitched up and quiet
	DashHiss = { Ids = { 9116428382, 9116428000, 9116428910 }, Volume = 0.55, Pitch = 1.12, Vary = 0.03, VolVary = 0.06, Length = 0.55 },
	DashRush = { Ids = { 9113080188, 9113080104, 9113080102 }, Volume = 0.45, Pitch = 1.3, Vary = 0.03, VolVary = 0.06, StartAt = 0.5, Length = 0.75 }, -- (the pass-by peaks 0.6 s in: start there)
	DashThump = { Ids = { 9113843192, 9113843128 }, Volume = 0.45, Pitch = 0.92, Vary = 0.03, Length = 0.32 }, -- (first whump only)
	ScreamYell = { Ids = { 9125651408, 9125652432 }, Volume = 0.75, Pitch = 0.88, Vary = 0.02 }, -- one sustained yell each (measured: 0.5-0.75 s at full)
	BossSlam = { Id = 9118613863, Volume = 1, Pitch = 0.85, Vary = 0.05 },
	BossBoom = { Id = 9125404320, Volume = 0.9, Pitch = 1, Vary = 0.04 },
	-- (user 2026-12-02: the boss's jump / hit noise "is kind of annoying": it was an axe cracking into concrete) a deep
	-- muffled stomp instead, quieter
	BossSmash = { Ids = { 9116477065, 9114036511 }, Volume = 0.6, Pitch = 0.9, Vary = 0.04 },
	-- THE SWEEP (user 2026-12-14: the round 10-20 bosses sweep an arm across): a heavy low air-swoosh leading the arm, a
	-- breathy effort before it, a muffled body thump on whoever it catches (no ring, no blade)
	BossSweep = { Id = 9120629501, Volume = 0.85, Pitch = 0.62, Vary = 0.03, VolVary = 0.06, Near = 12, Far = 140 }, -- Web Whoosh Fast Heavy Swooshes 1
	BossSweepBreath = { Ids = { 9116428382, 9116428000, 9116428910 }, Volume = 0.55, Pitch = 0.62, Vary = 0.03, Length = 0.55, Near = 10, Far = 90 }, -- (DashHiss takes, low: a breathy heave)
	BossSweepHit = { Id = 9113511790, Volume = 0.8, Pitch = 0.5, Vary = 0.05, Near = 10, Far = 120 }, -- (BodyThud, deeper)
	-- the Last Stop bosses' own breathing (user 2026-12-14: "improve the map 1 bosses' ... sound": they shared BossGrowl)
	BehemothGrowl = { Id = 9125889406, Volume = 0.5, Pitch = 0.8, Vary = 0.03, Near = 8, Far = 70 }, -- Rumbly Growls Descending (dinosaur-deep bursts)
	BoulderGrowl = { Id = 9113971531, Volume = 0.55, Pitch = 0.68, Vary = 0.03, Near = 8, Far = 70 }, -- Creature Growls Lion 4 (deep breathy rumble)
	BoulderGrind = { Id = 9125883658, Volume = 0.22, Pitch = 0.55, Near = 6, Far = 45 }, -- Rock Scrape on Concrete, constant (his crust grinding)
	SwellGrowl = { Id = 9125467848, Volume = 0.5, Pitch = 0.62, Vary = 0.03, Near = 8, Far = 70 }, -- (the old shared growl, low and wet)
	SwellGurgle = { Id = 9120309542, Volume = 0.3, Pitch = 0.6, Near = 6, Far = 45 }, -- Underwater Bubbles Deeper (the gut)
	HollowGrowl = { Id = 9113971433, Volume = 0.5, Pitch = 1.15, Vary = 0.03, Near = 8, Far = 70 }, -- Creature Growls Lion 2 (raspy, thin)
	-- boss footfalls, a deep thump + a material layer per boss (user 2026-12-02: "add steps for each boss, make them heavy")
	BossStep = { Id = 9116478399, Volume = 0.7, Pitch = 0.9, Vary = 0.03 },
	BossStepBody = { Id = 9125404769, Volume = 0.45, Pitch = 0.8, Vary = 0.03, Length = 0.2 }, -- boomy giant footstep (a run of steps: the first only)
	BossStepBoulder = { Id = 9114036511, Volume = 0.85, Pitch = 0.72, Vary = 0.03 }, -- deep impact, crunchy low end
	BossStepRock = { Id = 9118588165, Volume = 0.35, Pitch = 0.78, Vary = 0.03, Length = 0.22 }, -- rock drop on concrete (first crack only)
	BossStepSwell = { Id = 9116478399, Volume = 0.65, Pitch = 0.74, Vary = 0.03 },
	BossStepWet = { Id = 9117283124, Volume = 0.3, Pitch = 0.7, Vary = 0.03, Length = 0.3 }, -- watery splatting smack (SoundSkips: from the big splat)
	BossStepHollow = { Id = 9116478399, Volume = 0.55, Pitch = 1.05, Vary = 0.03 },
	BossStepBone = { Id = 9118685568, Volume = 0.35, Pitch = 1.1, Vary = 0.03 }, -- gritty chop into earth
	-- the crate room (UI/CrateRoom, user 2026-12-02: "add sounds for ALL of this")
	CrateFall = { Id = 9126229255, Volume = 0.5, Pitch = 0.8, Vary = 0.03, Length = 0.6, Group = "UI" },
	-- (user 2026-12-02: the landing "shouldn't sound like that": the splintering wood + boss stomp became a deep resonant
	-- impact with a heavy metal clunk)
	CrateSlam = { Id = 9114036511, Volume = 0.9, Pitch = 0.72, Vary = 0.03, Length = 1.0, Group = "UI" },
	CrateClunk = { Id = 9116673678, Volume = 0.45, Pitch = 0.85, Vary = 0.03, Length = 0.6, Group = "UI" },
	-- the reveal by rarity
	RevealUnique = { Id = 9116394876, Volume = 0.5, Pitch = 1, Vary = 0.03, Group = "UI" },
	RevealEpic = { Id = 9114277402, Volume = 0.45, Pitch = 0.8, Vary = 0.03, Length = 1.2, Group = "UI" },
	RevealLegendary = { Id = 9125635650, Volume = 0.6, Pitch = 1, Vary = 0.02, Group = "UI" },
	RevealLegendary2 = { Id = 9116418035, Volume = 0.45, Pitch = 1.1, Vary = 0.02, Group = "UI" },
	CamWhoosh = { Id = 9126228631, Volume = 0.35, Pitch = 1, Vary = 0.03, Length = 0.5, Group = "UI" },
	LockRattle = { Id = 9113763590, Volume = 0.45, Pitch = 1.2, Vary = 0.03, Length = 0.6, Group = "UI" },
	LockUnlock = { Id = 9116166618, Volume = 0.6, Pitch = 1, Vary = 0.03, Length = 0.6, Group = "UI" },
	LockClank = { Id = 9116713490, Volume = 0.5, Pitch = 1.1, Vary = 0.03, Length = 0.6, Group = "UI" },
	LidKick = { Id = 9116722779, Volume = 0.6, Pitch = 0.85, Vary = 0.03, Length = 0.7, Group = "UI" },
	-- the main-menu campfire scene (World/MenuScene)
	Campfire = { Ids = { 9112780462, 9112780193 }, Volume = 0.35, Loop = true, Group = "Ambience" },
	NightCrickets = { Id = 9112764040, Volume = 0.12, Loop = true, Group = "Ambience" },
	-- round-1 intro (UI/RoundIntro, user 2026-12-03: "say round 1 with a dramatic sound effect and a radio comm"):
	-- a reverberant metal slam (PSE "Metal Tank Impact Deep Metallic Boom 1") as ROUND 1 hits + a low boom under it
	-- (PSE "Boom Impact Deep Distant Thumping Hit", a sibling take of BossBoom, pitched down)
	Round1Slam = { Id = 9116892160, Volume = 0.6, Pitch = 0.9, StartAt = 0.6, Length = 3, Group = "UI" }, -- (0.63 s of silence before the hit)
	Round1Boom = { Id = 9125402735, Volume = 0.8, Pitch = 0.72, Group = "UI" },
	-- the radio voice "Last until dawn..." (tools/vo/radio.py -> tools/vo/out/RadioLastUntilDawn.ogg, squelch + static
	-- built in). Id = 0 = PLACEHOLDER until it is uploaded to the group (its folder needs approving in Studio Assistant
	-- Settings -> MCP Permissions): put the asset id here.
	RadioLastUntilDawn = { Id = 79328835652044, Volume = 0.6, Group = "UI" },
	-- the full round-1 call (UI/RoundIntro plays this one): "Any survivors, this is Evac Command. We can't reach you
	-- before sunrise... Last until dawn..." (same voice + radio chain, tools/vo/out/RadioIntro6.ogg, 6.0 s of voice;
	-- user 2026-12-03: "should be 6 s, not 8.7" - the 9.35 s take was 126198868236970)
	RadioIntro = { Id = 113284220955081, Volume = 0.6, Group = "UI" },
	-- Blackwell (Map 2) radio script, same radio man + chain (Config/Radio, maps/Blackwell/RADIO_SCRIPT.md; tools/vo/radio.py
	-- GuyNeural -8Hz; tools/vo/out/RadioBw*.ogg; user 2026-12-14 "rework the radio line at the start of map 2"): the
	-- round-1 intro (7.40 s clip, 6.94 s voice) + the objective calls (Services/Radio)
	RadioBwIntro = { Id = 94428707917280, Volume = 0.6, Group = "UI" },
	RadioBwFuses = { Id = 108598561600196, Volume = 0.6, Group = "UI" },
	RadioBwPower = { Id = 114421707436463, Volume = 0.6, Group = "UI" },
	RadioBwBlade = { Id = 124550064451298, Volume = 0.6, Group = "UI" },
	RadioBwSeal = { Id = 107196031846710, Volume = 0.6, Group = "UI" },
	RadioBwChip = { Id = 93028305283744, Volume = 0.6, Group = "UI" },
	RadioBwSubB = { Id = 114939849167979, Volume = 0.6, Group = "UI" },
	RadioBwCore = { Id = 102448827974428, Volume = 0.6, Group = "UI" },
	RadioBwLastCore = { Id = 134198107391995, Volume = 0.6, Group = "UI" },
	RadioBwLastSeal = { Id = 83454063580996, Volume = 0.6, Group = "UI" },
	RadioBwLast = { Id = 99868195224960, Volume = 0.6, Group = "UI" },
	RadioBwWhole = { Id = 88306166987664, Volume = 0.6, Group = "UI" },
	-- Map 1 (Last Stop) radio tower ending calls (Config/Radio Ls*, tools/vo/radio.py GuyNeural +0% -8Hz; LsHeli2/3 = the
	-- pilot Heron One, en-GB-RyanNeural -4Hz), clips tools/vo/out/RadioLs*.ogg, uploaded 2026-12-15
	RadioLsCoil = { Id = 79557621083519, Volume = 0.6, Group = "UI" },
	RadioLsBattery = { Id = 98767154111600, Volume = 0.6, Group = "UI" },
	RadioLsValve = { Id = 139583579348741, Volume = 0.6, Group = "UI" },
	RadioLsCard = { Id = 94002644653618, Volume = 0.6, Group = "UI" },
	RadioLsInCoil = { Id = 136694903159425, Volume = 0.6, Group = "UI" },
	RadioLsInBattery = { Id = 76302276575749, Volume = 0.6, Group = "UI" },
	RadioLsInValve = { Id = 110208805580170, Volume = 0.6, Group = "UI" },
	RadioLsInCard = { Id = 74975506489472, Volume = 0.6, Group = "UI" },
	RadioLsLive = { Id = 79851887348061, Volume = 0.6, Group = "UI" },
	RadioLsChoice = { Id = 122092172196172, Volume = 0.6, Group = "UI" },
	RadioLsEndless = { Id = 118002115452334, Volume = 0.6, Group = "UI" },
	RadioLsHeli1 = { Id = 115120231244412, Volume = 0.6, Group = "UI" },
	RadioLsHeli2 = { Id = 70820133108833, Volume = 0.6, Group = "UI" },
	RadioLsHeli3 = { Id = 128333085273225, Volume = 0.6, Group = "UI" },
	RadioLsHeli4 = { Id = 73210062921993, Volume = 0.6, Group = "UI" },
	RadioLsHeli5 = { Id = 108539032679370, Volume = 0.6, Group = "UI" },
	-- Map 3 THE LAB radio (Config/Radio Lab<key>; tools/vo/radio.py: Evac Command GuyNeural +0% -8Hz MAX_PAUSE .42, the
	-- lab PA en-GB-SoniaNeural -6% -2Hz MAX_PAUSE .45, same radio chain; tools/vo/out/RadioLab*.ogg; RADIO.md in assets/design/Map3)
	RadioLabIntro = { Id = 101520681301288, Volume = 0.6, Group = "UI" },
	RadioLabNominal = { Id = 106795750616101, Volume = 0.6, Group = "UI" },
	RadioLabCells = { Id = 105179053390582, Volume = 0.6, Group = "UI" },
	RadioLabBackup = { Id = 109093401690987, Volume = 0.6, Group = "UI" },
	RadioLabCode = { Id = 108996956512631, Volume = 0.6, Group = "UI" },
	RadioLabUpload1 = { Id = 72355030454120, Volume = 0.6, Group = "UI" },
	RadioLabUpload2 = { Id = 85459251109541, Volume = 0.6, Group = "UI" },
	RadioLabRing = { Id = 120570890929437, Volume = 0.6, Group = "UI" },
	RadioLabRod = { Id = 84956480010963, Volume = 0.6, Group = "UI" },
	RadioLabRodOpen = { Id = 133097698190381, Volume = 0.6, Group = "UI" },
	RadioLabLower = { Id = 73666467000300, Volume = 0.6, Group = "UI" },
	RadioLabFull = { Id = 124445724487190, Volume = 0.6, Group = "UI" },
	RadioLabObs = { Id = 130725014568564, Volume = 0.6, Group = "UI" },
	RadioLabObsOpen = { Id = 123243376981765, Volume = 0.6, Group = "UI" },
	RadioLabCut = { Id = 109102831326215, Volume = 0.6, Group = "UI" },
	RadioLabKeycard = { Id = 92940429449421, Volume = 0.6, Group = "UI" },
	RadioLabClamp1 = { Id = 98840833565265, Volume = 0.6, Group = "UI" },
	RadioLabReroute = { Id = 89273948371349, Volume = 0.6, Group = "UI" },
	RadioLabClamp3 = { Id = 126050373233148, Volume = 0.6, Group = "UI" },
	RadioLabEvacuate = { Id = 119819766866015, Volume = 0.6, Group = "UI" },
	RadioLabClamp5 = { Id = 70765429479343, Volume = 0.6, Group = "UI" },
	RadioLabBreakout = { Id = 134713310522737, Volume = 0.6, Group = "UI" },
	RadioLabFight = { Id = 132693832183688, Volume = 0.6, Group = "UI" },
	RadioLabLiftPower = { Id = 129614872180865, Volume = 0.6, Group = "UI" },
	RadioLabBreach = { Id = 113038346744351, Volume = 0.6, Group = "UI" },
	RadioLabAmb3 = { Id = 107756881457158, Volume = 0.6, Group = "UI" },
	RadioLabAmb8 = { Id = 109519031785396, Volume = 0.6, Group = "UI" },
	RadioLabAmb12 = { Id = 79202791618941, Volume = 0.6, Group = "UI" },
	RadioLabAmb17 = { Id = 85399648575184, Volume = 0.6, Group = "UI" },
	-- key-up squelch, only played while the voice is missing (PSE "Radio Squelches 32")
	RadioSquelch = { Id = 9118021986, Volume = 0.35, Length = 0.8, Group = "UI" },
	-- the Last Stop bunker (World/Bunker, user 2026-12-04): two radio calls in the round-1 radio voice (tools/vo/radio.py
	-- GuyNeural -10% -8Hz -> tools/vo/out/RadioBunker*2.ogg), played for everyone through UI/RoundIntro.radio
	-- 2026-12-06 re-read (user: the bunker calls sounded "wayyy too AI ... the way the vocal strings are put together"):
	-- one flowing take per call, -10% rate, pauses capped at 0.42 s (MAX_PAUSE), like the round-1 intro
	RadioBunkerPower = { Id = 106236574363741, Volume = 0.6, Group = "UI" }, -- "Power's back on ... Get moving." (9.03 s clip)
	RadioBunkerNear = { Id = 72789041049725, Volume = 0.6, Group = "UI" }, -- "That's the one ... break it open." (5.91 s clip)
	-- the alarm, once every Config/Bunker SirenGap s while the power is on (never a constant loop). 2026-12-06 the user:
	-- the slowed truck-siren moan was "mellow", wanted "more hazardous": PSE "Submarine Alarm Klaxon 2" (three harsh
	-- grinding ahooga blasts at 0 / 2.8 / 5 s, ends by itself at 7.5 s)
	BunkerSiren = { Id = 9119662416, Volume = 0.85, Pitch = 0.95, Length = 7.6, Near = 30, Far = 450, Group = "Ambience" },
	-- the door giving way: PSE "Metal Crash 2" (huge hollow metal impact + debris) over a low boom
	BunkerBreach = { Id = 9116546326, Volume = 0.9, Pitch = 0.85, Near = 20, Far = 400 },
	BunkerBreachBoom = { Id = 9125404320, Volume = 0.8, Pitch = 0.8, Near = 20, Far = 400 },
	-- bullets on the sealed door: a heavy metal tap (the Hitmarker's HardMetal family, lower)
	BunkerDoorHit = { Ids = { 127337943127501, 125351970469090 }, Volume = 0.35, Pitch = 0.7, Vary = 0.05, VolVary = 0.1, Near = 8, Far = 120 },
	-- the round starts (APM "Deafening Silence" sting, user 2026-12-02)
	RoundStart = { Id = 1842057226, Volume = 0.55, Pitch = 1, Vary = 0, Length = 8, Group = "Music" },
	-- boss weather (client Boss/Weather)
	Thunder = { Ids = { 9120016037, 9120016256, 9120016021 }, Volume = 0.4, Pitch = 0.9, Vary = 0.03, Group = "Ambience" },
	RainDrizzle = { Id = 9112852671, Volume = 0.22, Loop = true, Group = "Ambience" },
	RainHeavy = { Id = 9112857056, Volume = 0.28, Loop = true, Group = "Ambience" },
	DustFall = { Id = 9118770617, Volume = 0.25, Pitch = 1, Vary = 0.03, Length = 1.2 },
	BossGrowl = { Id = 9125467848, Volume = 0.6, Pitch = 0.85, Vary = 0.06 },
	BossDeath = { Id = 9113970887, Volume = 1, Pitch = 0.6, Vary = 0.03 },
	Debris = { Id = 9125869804, Volume = 0.6, Pitch = 1, Vary = 0.1 },
	EarRing = { Id = 9114654520, Volume = 0.35, Pitch = 1, Group = "UI" },
	BossSting = { Id = 9125404320, Volume = 1, Pitch = 0.7, Group = "Music" },
	BossCleared = { Id = 9126008046, Volume = 0.8, Pitch = 1, Group = "Music" },
	BossMusic = { Id = 1839689890, Volume = 0.45, Loop = true, Group = "Music" },
	BloaterPop = { Id = 9119229504, Volume = 0.9, Pitch = 0.8, Vary = 0.08 },
	-- Vault Cell upgrade machine (World/VaultCell, user 2026-12-06 "custom sound"): a heavy slam + the bolts ratcheting
	-- home as the door shuts, a cold air-release hiss with the ice dust, a deep resonant hum + a pulsing energy field
	-- while it works, ticks over the last 3 s, then the hiss, the reveal swell and a thunk as it opens
	VaultSlam = { Id = 9120371230, Volume = 0.9, Pitch = 0.55, Vary = 0.02, Length = 1.0, Near = 10, Far = 90 },
	VaultBolts = { Id = 9117881537, Volume = 0.55, Pitch = 0.8, Vary = 0.03, Length = 0.8, Near = 8, Far = 70 },
	VaultHiss = { Id = 9116496074, Volume = 0.6, Pitch = 0.9, Vary = 0.04, Length = 2.6, Near = 8, Far = 70 },
	VaultHum = { Id = 9125674114, Volume = 0.8, Pitch = 0.9, Near = 8, Far = 60 },
	VaultField = { Id = 9114330786, Volume = 0.55, Pitch = 1, Near = 6, Far = 50 },
	VaultTick = { Id = 9119717529, Volume = 0.35, Pitch = 1.7, Vary = 0.01, Near = 6, Far = 40 },
	-- the Vault Cell build-up (World/VaultCellFX): arcs jumping on the machine (the Arc Coil's zaps, quieter), the
	-- bunker klaxon cut to its first two blasts for the last 3 s, and a low boom under the door blowing open
	VaultArc = { Ids = { 9114277757, 9114277402, 9114277338, 9114277623 }, Volume = 0.6, Pitch = 1.1, Vary = 0.08, VolVary = 0.15, Near = 6, Far = 70 },
	VaultAlarm = { Id = 9119662416, Volume = 0.5, Pitch = 1, Length = 3.2, Near = 20, Far = 160 },
	VaultSurge = { Id = 9125404320, Volume = 1, Pitch = 0.9, Near = 10, Far = 160 },
	-- per element (World/VaultCellThemes, user 2026-12-07 "each upgrade ... different theme"): ice block cracks with the
	-- frost puffs + a liquid-nitrogen crackle on the release; flame licks + a fiery thruster burst; metal scrapes under
	-- the grinder sparks (PSE, licensed)
	VaultFrost = { Ids = { 9114858583, 9114858588, 9114858605 }, Volume = 0.6, Pitch = 1.1, Vary = 0.06, VolVary = 0.15, Length = 1.4, Near = 6, Far = 70 },
	VaultFreeze = { Id = 9125611312, Volume = 0.9, Pitch = 1, Length = 2.6, Near = 8, Far = 90 },
	VaultFlame = { Ids = { 9114463208, 9114463219, 9114463410 }, Volume = 0.65, Pitch = 1, Vary = 0.06, VolVary = 0.15, Near = 6, Far = 70 },
	VaultFireBurst = { Id = 9120009360, Volume = 1, Pitch = 0.9, Vary = 0.03, Near = 8, Far = 110 },
	VaultGrind = { Ids = { 9116802494, 9116805850 }, Volume = 0.25, Pitch = 1.15, Vary = 0.08, VolVary = 0.2, Length = 0.9, Near = 6, Far = 70 },
	VaultDone = { Id = 9125635650, Volume = 0.9, Pitch = 0.95, Vary = 0.02, Near = 10, Far = 90 },
	-- round 3 (user 2026-12-07: "all sounds louder, more relevant, overlapping sfx while it runs, per upgrade"), all PSE,
	-- envelopes checked in Play (PlaybackLoudness): loops are steady blocks, hits one clean peak
	VaultDrone = { Id = 9114246115, Loop = true, Volume = 0.55, Pitch = 0.8, Near = 10, Far = 80 }, -- Electric Hum 15, steady
	ElecBuzz = { Id = 9117073105, Loop = true, Volume = 0.6, Pitch = 1, Near = 8, Far = 80 }, -- Neon Zaps metallic buzz 7
	ElecTesla = { Id = 9119992534, Loop = true, Volume = 0.6, Pitch = 1, Near = 8, Far = 90 }, -- Tesla Coil 2, sustained arcing
	ElecBlast = { Id = 9117876706, Volume = 1.1, Pitch = 1, Near = 12, Far = 200 }, -- Power Explosion Big Heavy Boom 2
	ElecZap = { Id = 9116280755, Volume = 0.8, Pitch = 1, Vary = 0.05, Near = 8, Far = 100 }, -- Lightning Storm Zap 4
	IceWind = { Id = 9113286782, Loop = true, Volume = 1.6, Pitch = 0.9, Near = 10, Far = 80 }, -- Barstow Wind low howl (quiet source)
	IceCreak = { Id = 9114858178, Loop = true, Volume = 0.5, Pitch = 1, Near = 8, Far = 60 }, -- Ice Crack And Sizzle 1, a bed of cracks
	IceCrack = { Id = 9114858761, Volume = 0.7, Pitch = 1, Vary = 0.06, VolVary = 0.15, Length = 1.5, Near = 6, Far = 70 },
	IceMist = { Id = 9113052962, Volume = 1, Pitch = 0.85, Near = 10, Far = 120 }, -- Air Burst Bus Brake (pressure release)
	IceShatter = { Id = 9114865628, Volume = 0.9, Pitch = 0.9, Near = 8, Far = 100 }, -- Ice Hammer Shatter 10
	FireRoar = { Id = 9125934760, Loop = true, Volume = 0.7, Pitch = 1, Near = 10, Far = 90 }, -- Roaring Flame whoosh-bys, sustained
	FireWhoosh = { Id = 9114446852, Volume = 0.7, Pitch = 1, Vary = 0.06, VolVary = 0.15, Near = 6, Far = 70 }, -- Fire Whoosh 15
	FireBlast = { Id = 9114554531, Volume = 1, Pitch = 0.95, Near = 12, Far = 160 }, -- Gas Fire Explosion 1 (long roaring tail)
	MetalClank = { Ids = { 9125672562, 9125672731, 9113447467, 9119915230 }, Volume = 0.85, Pitch = 1, Vary = 0.05, VolVary = 0.15,
		Near = 8, Far = 100 }, -- sledge on I-beam x2, anvil hammer, tank impact: one clean hit each
	MetalSizzle = { Id = 9119992790, Loop = true, Volume = 0.45, Pitch = 1.1, Vary = 0.05, Length = 0.7, Near = 6, Far = 60 }, -- Tesla Coil 4 (welding)
	MetalSlam = { Id = 9116547012, Volume = 1, Pitch = 0.9, Near = 12, Far = 160 }, -- Metal Crash 9, huge hollow impact
	GasHiss = { Id = 9113045715, Volume = 0.5, Pitch = 0.7, Vary = 0.08 },
	Ricochet = { Id = 9119651984, Volume = 0.5, Pitch = 1.1, Vary = 0.12 },
	-- Vault Cell tier I element rounds (FX/ElementFX, World/ElementStatus; user 2026-12-07 "each element has a new sound
	-- ... for everything related to it"). Shot layers sit quietly under the gun's own shot (throttled 0.06 s).
	ElemIceShot = { Id = 9113418284, Length = 0.35, Volume = 0.16, Pitch = 1.15, Vary = 0.03, VolVary = 0.1 }, -- soft cold air burst (the glass chime was annoying, user 2026-12-07)
	ElemIceHit = { Id = 9114591567, Length = 0.45, Volume = 0.28, Pitch = 1.2, Vary = 0.03, VolVary = 0.15, Near = 6, Far = 70 }, -- glass breaks, shards
	ElemFreeze = { Id = 9125611419, StartAt = 0.05, Length = 1.6, Volume = 0.5, Pitch = 1, Vary = 0.03, Near = 8, Far = 80 }, -- liquid-nitro ice crackle
	ElemThaw = { Id = 9114865628, Volume = 0.55, Pitch = 1.1, Vary = 0.03, Near = 8, Far = 90 }, -- Ice Hammer Shatter (IceShatter)
	ElemElecShot = { Id = 9116272749, Volume = 0.22, Pitch = 1.05, Vary = 0.03, VolVary = 0.1 }, -- quick electrical burst
	ElemElecHit = { Id = 9116276288, Length = 0.35, Volume = 0.3, Pitch = 1.1, Vary = 0.03, VolVary = 0.15, Near = 6, Far = 70 }, -- searing crackle
	ElemArc = { Ids = { 9114277757, 9114277402, 9114277338, 9114277623 }, Volume = 0.35, Pitch = 1.15, Vary = 0.03, VolVary = 0.15, Near = 6, Far = 70 }, -- (VaultArc zaps)
	ElemFireShot = { Id = 9114447022, Length = 0.4, Volume = 0.2, Pitch = 1.1, Vary = 0.03, VolVary = 0.1 }, -- torch whoosh burst
	ElemFireHit = { Id = 9126218650, Length = 0.5, Volume = 0.25, Pitch = 1.1, Vary = 0.03, VolVary = 0.15, Near = 6, Far = 70 }, -- short searing hiss
	ElemBurnLoop = { Ids = { 9112780193, 9112780438, 9112780212 }, Loop = true, Volume = 0.35, Near = 4, Far = 40 }, -- (FireCrackle) on a burning body
	ElemMetalShot = { Id = 9113572566, Length = 0.3, Volume = 0.2, Pitch = 0.9, Vary = 0.03, VolVary = 0.1 }, -- deep muffled thud (the metal ring was annoying, user 2026-12-07)
	ElemMetalHit = { Ids = { 9119651814, 9119652214 }, Length = 0.5, Volume = 0.3, Pitch = 1.05, Vary = 0.03, VolVary = 0.15, Near = 6, Far = 80 }, -- ricochet ping off plate
	-- Vault Cell tier II perks (FX/PerkFX, user 2026-12-08 "flashy ... a good build up onto the tier1 effects"): the
	-- machine's element sounds, cut shorter and quieter (they repeat in a fight)
	PerkShatter = { Id = 9114865628, Volume = 0.75, Pitch = 0.82, Vary = 0.04, VolVary = 0.1, Near = 8, Far = 100 }, -- Ice Hammer Shatter, deeper
	PerkFrostCrack = { Ids = { 9114858583, 9114858588, 9114858605 }, Volume = 0.5, Pitch = 1, Vary = 0.05, Length = 1, Near = 6, Far = 70 }, -- (VaultFrost)
	PerkNova = { Id = 9113052962, Volume = 0.75, Pitch = 1, Vary = 0.03, Length = 1.4, Near = 8, Far = 100 }, -- (IceMist) pressure burst
	PerkDischarge = { Id = 9117876706, Volume = 0.55, Pitch = 1.15, Vary = 0.04, Length = 1.6, Near = 10, Far = 140 }, -- (ElecBlast) lighter
	PerkZap = { Id = 9116280755, Volume = 0.55, Pitch = 1.05, Vary = 0.06, VolVary = 0.1, Near = 8, Far = 100 }, -- (ElecZap)
	PerkStatic = { Ids = { 9114277757, 9114277402, 9114277338, 9114277623 }, Volume = 0.3, Pitch = 1.35, Vary = 0.05, VolVary = 0.15, Near = 5, Far = 60 },
	PerkCharge = { Id = 9116276288, Length = 0.25, Volume = 0.12, Pitch = 1.4, Vary = 0.05, VolVary = 0.2 }, -- muzzle crackle building up
	PerkNapalm = { Id = 9114446852, Volume = 0.45, Pitch = 0.9, Vary = 0.06, VolVary = 0.15, Near = 6, Far = 70 }, -- (FireWhoosh)
	PerkWildfire = { Id = 9114447022, Length = 0.5, Volume = 0.3, Pitch = 0.95, Vary = 0.05, VolVary = 0.15, Near = 6, Far = 60 }, -- torch whoosh
	PerkRicochet = { Id = 9119651984, Volume = 0.45, Pitch = 1.2, Vary = 0.1, VolVary = 0.1, Near = 6, Far = 80 }, -- (Ricochet) ping
	-- Vault Cell tier III perks (FX/PerkFX3, user 2026-12-09): the same licensed takes, re-cut heavier for the bigger beats
	PerkZero = { Id = 9114865628, Volume = 0.8, Pitch = 0.66, Vary = 0.04, VolVary = 0.1, Near = 9, Far = 120 }, -- (PerkShatter) deep cold burst
	PerkLance = { Id = 9113052962, Length = 0.6, Volume = 0.55, Pitch = 1.45, Vary = 0.04, Near = 6, Far = 100 }, -- (IceMist) fast cold whoosh
	PerkPermafrost = { Ids = { 9114858583, 9114858588, 9114858605 }, Length = 0.8, Volume = 0.35, Pitch = 0.85, Vary = 0.05, Near = 5, Far = 60 },
	PerkStorm = { Id = 9117876706, Volume = 0.85, Pitch = 0.85, Vary = 0.04, Near = 12, Far = 220 }, -- (ElecBlast) the strike
	PerkThunder = { Ids = { 9120016037, 9120016256, 9120016021 }, Volume = 0.55, Pitch = 1.05, Vary = 0.04, Length = 2.5, Near = 20, Far = 300 },
	PerkTesla = { Id = 9116276288, Length = 0.3, Volume = 0.25, Pitch = 1.3, Vary = 0.05, VolVary = 0.15, Near = 6, Far = 70 },
	PerkDynamo = { Id = 9116276288, Length = 0.18, Volume = 0.3, Pitch = 1.9, Vary = 0.04 }, -- (crackle) a round clicks home
	PerkInferno = { Id = 9114554531, Length = 1.8, Volume = 0.8, Pitch = 1, Vary = 0.05, VolVary = 0.1, Near = 10, Far = 180 }, -- (FireBlast)
	PerkCinder = { Id = 9126218650, Length = 0.5, Volume = 0.4, Pitch = 0.85, Vary = 0.04, Near = 6, Far = 70 }, -- (ElemFireHit) deeper sear
	PerkPhoenix = { Id = 9114554531, Volume = 1, Pitch = 0.78, Vary = 0.03, Near = 14, Far = 260 }, -- (FireBlast) the long roar
	PerkStagger = { Id = 9113572566, Length = 0.3, Volume = 0.35, Pitch = 0.75, Vary = 0.05, VolVary = 0.1, Near = 6, Far = 70 }, -- deep thud
	PerkShrapnel = { Id = 9119651984, Volume = 0.35, Pitch = 1.45, Vary = 0.1, VolVary = 0.15, Near = 6, Far = 80 }, -- (Ricochet) higher pings
	PerkTitan = { Ids = { 9119651814, 9119652214 }, Length = 0.6, Volume = 0.45, Pitch = 0.7, Vary = 0.04, Near = 8, Far = 100 }, -- heavy plate hit
	BoneCrack = { Id = 9119559518, Volume = 0.7, Pitch = 1, Vary = 0.1 },
	HitTick = { Id = 15675032796, Volume = 0.35, Pitch = 1.3, Vary = 0.05, Group = "UI" },
	-- headshot ding on top of the tick (user 2026-12-03, UI/Hitmarker; server-confirmed head hits only): a short metal tap
	-- ("Key Dings Taps 1", ProSoundEffects), cut before its ring tail so fast fire doesn't smear
	-- user 2026-12-11: every ringing ding was "too high pitched"; wants a wet flesh "brain scatter" hit. Freesound 511194 "Headshot.wav" by Pablobd, CC0 (the user's reference sound)
	HeadTick = { Id = 94791099802414, Volume = 0.55, Pitch = 1, Vary = 0.03, VolVary = 0.08, Group = "UI" },
	-- zombie death (user 2026-12-11 pick "Death C heavy drop"): our own layers of free sounds (Sonniss GDC 2024 Gore Mini
	-- flesh drop + Kenney CC0 soft thump + rubberduck CC0 mud + a faint bone), 4 takes; UI/Hitmarker caps bursts
	ZombieDeath = { Ids = { 137658665786879, 82588076821159, 109194028153437, 99421857129471 }, Volume = 0.5, Pitch = 1, Vary = 0.03, VolVary = 0.1, Group = "UI" },
	-- body shot (user: Body B "was the best but too deep ... more suttle", then picked the tiny one): a flesh drop at 1.8x,
	-- high-passed 500 Hz, 0.06 s, 3 takes
	BodyHit = { Ids = { 120804505585567, 71568018329765, 84628359922947 }, Volume = 0.35, Pitch = 1, Vary = 0.04, VolVary = 0.12, Group = "UI" },
	-- combat feel (user 2026-12-11 picks, PSE, envelopes checked in Play: one clean hit each)
	-- you get hit: a muted cloth/body thump (Soccer Ball Tackle 4; onset at 0.15 s), no groan (UI/HurtArrow)
	PlayerHit = { Id = 9119330371, StartAt = 0.15, Volume = 0.7, Pitch = 1, Vary = 0.03, VolVary = 0.1, Length = 0.5 },
	-- upgrade cards (UI/RoundFlow) + Vault Cell cards (UI/VaultCards): select = RBLX UI Purchase (user pick B),
	-- hover = a softer take of the same family (RBLX UI Hover 01) until the user picks one
	CardPick = { Id = 10066947742, Volume = 0.55, Pitch = 1, Vary = 0.02, Group = "UI" },
	CardHover = { Id = 10066931761, Volume = 0.3, Pitch = 1, Vary = 0.03, Group = "UI" },

	-- Map 1 ambience (Loop = played with Sfx.loop)
	-- 2026-11-23 r6: NightBed (9112764891) had the tweeting birds -> crickets bed + sparse one-shots (World/Ambience)
	Crickets = { Ids = { 9112765304, 9112765178 }, Volume = 0.16, Loop = true, Group = "Ambience" },
	WindLow = { Ids = { 9113286969, 9113287001 }, Volume = 0.12, Loop = true, Group = "Ambience" },
	RoomTone = { Id = 9116270244, Volume = 0.05, Pitch = 0.45, Loop = true, Group = "Ambience" },
	Owl = { Ids = { 9117181540, 9117181886 }, Volume = 0.22, Vary = 0.05, VolVary = 0.2, Near = 25, Far = 220, Group = "Ambience" },
	Crow = { Ids = { 9118067220, 9118066001 }, Volume = 0.18, Vary = 0.06, VolVary = 0.2, Near = 25, Far = 220, Group = "Ambience" },
	DogBark = { Id = 9113950627, Volume = 0.2, Pitch = 0.95, Vary = 0.06, VolVary = 0.2, Near = 30, Far = 260, Group = "Ambience" },
	CarAlarm = { Id = 9113719289, Volume = 0.1, Vary = 0.03, Length = 6, Near = 40, Far = 300, Group = "Ambience" },
	MetalCreak = { Ids = { 9126282474, 9116637654, 9116604303 }, Volume = 0.25, Pitch = 0.9, Vary = 0.08, VolVary = 0.2, Near = 10, Far = 90, Group = "Ambience" },
	FireCrackle = { Ids = { 9112780193, 9112780438, 9112780212 }, Volume = 0.4, Loop = true, Far = 35, Group = "Ambience" },
	FluorescentHum = { Ids = { 9116269079, 9116270244 }, Volume = 0.16, Loop = true, Far = 24, Group = "Ambience" },
	-- Blackwell garden fountain (World/Fountain, user 2026-12-12 "fountain needs running water with vfx/sfx"): a steady
	-- splashing loop from the basin, positional (InverseTapered in the module), silent past Far
	FountainLoop = { Id = 9120557412, Volume = 0.45, Loop = true, Far = 42, Group = "Ambience" }, -- PSE Water Fountain 1 (Huntington Park, light spray): envelope steady, cv 0.11, no dips
	FridgeHum = { Id = 9116269079, Volume = 0.18, Pitch = 0.6, Loop = true, Group = "Ambience" },
	NeonBuzz = { Id = 9113284254, Volume = 0.2, Loop = true, Group = "Ambience" },
	-- the vault ending's last shot (World/VaultTube; user 2026-12-18 "alot of dark scary sfx as the zoom in comes and a
	-- really dangerous scary sound from the zombie as it opens its eyes"): reused takes, pitched down
	TubeDrone = { Id = 9112775175, Loop = true, Volume = 0.5, Pitch = 0.55 }, -- (MenuDrone slowed: a low dread bed)
	TubeRumble = { Id = 9114246115, Loop = true, Volume = 0.45, Pitch = 0.32 }, -- (Electric Hum 15 way down: a sub rumble)
	TubeBubbles = { Id = 9120309542, Loop = true, Volume = 0.35, Pitch = 0.7 }, -- (Underwater Bubbles Deeper: the tank)
	TubeWhisper = { Id = 9114228524, Loop = true, Volume = 0.3, Pitch = 0.68 }, -- (Eerie Whispering Demon slowed, rises with the zoom)
	TubeSting = { Id = 9125404320, Volume = 0.9, Pitch = 0.5 }, -- (BossSting low)
	TubeBreath = { Id = 9114628321, Volume = 0.55, Pitch = 0.6 }, -- (Goliath Vocal: a throaty breath as the eyes slit)
	TubeWake = { Id = 9125474235, Volume = 1, Pitch = 0.42 }, -- (Pterodactyl Screech way down: a deep, muffled shriek)
	TubeCrack = { Id = 9114858761, Volume = 1, Pitch = 0.7, Length = 1.5 }, -- (Ice Crack low: the tank glass giving)
	TubeKlaxon = { Id = 9119662416, Volume = 0.55, Pitch = 0.9, Length = 2.4 }, -- (the containment klaxon, one blast)
	TubeWakeLow = { Id = 9113627538, Volume = 0.9, Pitch = 0.48 }, -- (Bull Bellows slowed: the weight under it)
	DistantGroan = { Id = 9114628818, Volume = 0.35, Pitch = 0.7, Vary = 0.1, Group = "Ambience" },
	-- Blackwell ambience (World/Ambience, 2026-12-14 "our ambience we have in map 1 introduce into map 2"): an indoor
	-- air bed under the room tone + sparse asylum one-shots, all PSE, envelopes logged in Play (one hit each, decays);
	-- the module muffles every one-shot that comes from inside the building (deep / muffled, user taste)
	AsylumAir = { Ids = { 9119643864, 9119643885 }, Volume = 0.07, Pitch = 0.85, Loop = true, Group = "Ambience" }, -- Storm Drain Presence 1/2 (3' pipe, slowed, wind-like): steady, no dips
	AsylumWhistle = { Id = 9114057104, Volume = 0.05, Pitch = 0.9, Loop = true, Group = "Ambience" }, -- Desert Wind Whistley Light Gusts 1: wind through the broken panes (indoors, user 2026-12-14 "abandoned dusty feel")
	AsylumShutter = { Ids = { 9120876086, 9119128490 }, Volume = 0.25, Pitch = 0.85, Vary = 0.03, VolVary = 0.2, Near = 15, Far = 160, Group = "Ambience" }, -- Wooden Shutter Bang 4 (blown by wind) / Shutter Bangs Rattle 29
	AsylumSettle = { Ids = { 9114496277, 9114493757 }, Volume = 0.3, Pitch = 0.8, Vary = 0.03, VolVary = 0.2, Length = 2.2, Near = 12, Far = 120, Group = "Ambience" }, -- Floor Creaks short/med (stress ronks): the building settling
	AsylumSlam = { Ids = { 9117909655, 9117909821 }, Volume = 0.5, Pitch = 0.8, Vary = 0.03, VolVary = 0.2, Near = 20, Far = 220, Group = "Ambience" }, -- Prison Door 2/3 (iron door, distant): one hit at 0.3 s
	AsylumSlamFar = { Id = 9117916062, StartAt = 1.15, Volume = 0.3, Pitch = 0.8, Vary = 0.03, VolVary = 0.2, Near = 20, Far = 220, Group = "Ambience" }, -- Prison Door 1 (very distant): the slam at 1.3 s + its long tail
	AsylumChain = { Id = 9113763820, Volume = 0.12, Pitch = 0.7, Vary = 0.03, VolVary = 0.2, Length = 0.9, Near = 15, Far = 140, Group = "Ambience" }, -- Chain Rattles 3: first burst only
	AsylumScream = { Id = 9114397503, StartAt = 0.9, Volume = 0.1, Pitch = 0.85, Vary = 0.03, VolVary = 0.2, Near = 30, Far = 320, Group = "Ambience" }, -- Female Scream, parking garage (one reverberant shriek 1.0-2.5 s)
	AsylumScreamM = { Id = 9116455632, StartAt = 0.6, Volume = 0.1, Pitch = 0.85, Vary = 0.03, VolVary = 0.2, Length = 2.6, Near = 30, Far = 320, Group = "Ambience" }, -- Male Scream, parking garage (distant prolonged yell, cut)
	AsylumKnock = { Ids = { 9113134455, 9113134439, 9113134899 }, Volume = 0.35, Pitch = 0.8, Vary = 0.03, VolVary = 0.2, Near = 12, Far = 120, Group = "Ambience" }, -- Apartment Bumps (muted knocks in the walls)
	AsylumPipe = { Id = 9117375722, Volume = 0.18, Pitch = 0.7, Vary = 0.03, VolVary = 0.2, Near = 12, Far = 120, Group = "Ambience" }, -- Pipe Bang 5 (one hit, ring decays)
	AsylumCreak = { Id = 9116549258, Volume = 0.4, Pitch = 0.85, Vary = 0.03, VolVary = 0.2, Near = 12, Far = 120, Group = "Ambience" }, -- Metal Creaks 1 (muffled distant thud)
	AsylumBang = { Id = 9116603727, Volume = 0.25, Pitch = 0.75, Vary = 0.03, VolVary = 0.2, Length = 0.9, Near = 15, Far = 160, Group = "Ambience" }, -- Metal Door 3 (heavy steel plate): first bang only
	-- low health (FX/LowHealth, user pick 2026-12-14): our own body, Group Body (SFX slider, no room reverb or muffle).
	-- No real heartbeat in the licensed library: a lub-dub of one low synth thud scheduled in code (dub softer, higher).
	LowHeart = { Id = 9113042060, Volume = 0.6, Pitch = 0.8, Vary = 0.02, Group = "Body" }, -- Acoustic Whomps 6: one short low thump (~0.2 s, so lub + dub 0.24 s apart stay apart; Synth Whomps 9 rang 0.3 s)
	LowBreath = { Ids = { 9114554949, 9114554782 }, Volume = 0.22, Pitch = 0.92, Vary = 0.03, VolVary = 0.15, Group = "Body" }, -- Gasp Deep Inhale And Exhale 4 / 2 (slow, laboured)
	PowerOn = { Id = 9117882918, Volume = 0.6 },
	-- power-on moment (World/PowerOn)
	PowerSparks = { Ids = { 9116275293, 9116276288, 9116272073 }, Volume = 0.75, Vary = 0.06, VolVary = 0.1, Near = 8, Far = 120 },
	PowerArc = { Ids = { 9114237487, 9114236564 }, Volume = 0.45, Vary = 0.05, Length = 1.6, Near = 8, Far = 90 },
	BreakerClunk = { Ids = { 9125626478, 9119716652 }, Volume = 0.9, Pitch = 0.85, Vary = 0.03, Near = 10, Far = 150 },
	-- (user 2026-12-02: the old turbine wind-up "sounds like a jet flying off") a slow electrical swell instead
	PowerUpHum = { Id = 9125784811, Volume = 0.4, Pitch = 0.9, Length = 4 },
	-- drop pickups (UI/DropPopup): a bell ding, and the announcer for power-ups (Announce<Id>, filled in once uploaded)
	PickupDing = { Id = 9126073001, Volume = 0.45, Pitch = 1, Vary = 0.02, Group = "UI" },
	-- Map 2 Sub-Level B seal (World/Progress): the steel hatch grinding aside (PSE "Metal Tank Scrape 2", a drum dragged
	-- over gritty concrete, cut to the 4.1 s move) and the slam as it stops (the Vault Cell's slam, lower)
	-- Blackwell easter egg (Services/WardenEgg): three degraded tape logs (tools/vo/tape.py, edge-tts + our own tape
	-- chain, original lore), the recorder hiss loop (fair to find: heard within ~10 studs), a chewed-tape static burst
	TapeHollis1 = { Id = 132843059703597, Volume = 1, Pitch = 1, Near = 10, Far = 55, Length = 15.5 },
	TapeWarden = { Id = 125287831990930, Volume = 1, Pitch = 1, Near = 10, Far = 55, Length = 15.6 },
	TapeHollis2 = { Id = 91549168946131, Volume = 1, Pitch = 1, Near = 10, Far = 55, Length = 16.8 },
	TapeHiss = { Id = 120441377528967, Volume = 0.22, Pitch = 1, Near = 2, Far = 10, Loop = true },
	TapeStatic = { Id = 124497198620392, Volume = 0.8, Pitch = 1, Vary = 0.03, Near = 8, Far = 50, Length = 1.3 },
	-- THE LULLABY (wonder weapon): a pneumatic pop (the Gale's air takes pitched up), the dart's vial bursting
	-- (glass + gas), the cloud's hiss while it lingers
	LullabyFire = { Ids = { 9125577419, 9125577695, 9125577719 }, Volume = 0.7, Pitch = 1.45, Vary = 0.03, VolVary = 0.1, Length = 0.9 },
	LullabyGlass = { Id = 9114591567, Volume = 0.55, Pitch = 1.2, Vary = 0.03, VolVary = 0.1, Near = 8, Far = 90 },
	LullabyHit = { Id = 9113045715, Volume = 0.9, Pitch = 1.05, Vary = 0.03, VolVary = 0.1, Near = 10, Far = 120, Length = 2.5 },
	LullabyGas = { Id = 9113045715, Volume = 0.3, Pitch = 0.75, Near = 6, Far = 45, Loop = true },
	SealGrind = { Id = 9116892712, Volume = 0.8, Pitch = 0.8, Length = 3.4, Near = 14, Far = 160 },
	-- the opening's layers (World/SealFX, 2026-12-17): the hand-wheel, a hull groan, bolts + air as it unseats, steel
	-- dragged on steel over the grind, the gust up the stair, a low boom under the slam, rubble after it
	SealWheel = { Id = 9114766331, Volume = 0.8, Pitch = 0.9, Length = 1.4, Near = 12, Far = 110 },
	SealGroan = { Id = 9114882891, Volume = 0.7, Pitch = 0.75, Near = 16, Far = 150 },
	SealBolts = { Id = 9119633643, Volume = 1, Pitch = 0.7, Near = 14, Far = 130 },
	SealAir = { Id = 9116495722, Volume = 0.75, Pitch = 0.85, Near = 16, Far = 140 },
	SealDrag = { Id = 9116621800, Volume = 0.45, Pitch = 0.85, Length = 3, Near = 14, Far = 140 },
	SealGust = { Id = 9113052976, Volume = 0.8, Pitch = 0.6, Near = 14, Far = 120 },
	SealBoom = { Id = 9116892160, Volume = 0.7, Pitch = 0.75, StartAt = 0.6, Near = 22, Far = 190 },
	SealDebris = { Id = 9118770617, Volume = 0.5, Pitch = 0.9, Near = 12, Far = 110 },
	SealThud = { Id = 9120371230, Volume = 0.9, Pitch = 0.42, Length = 1.2, Near = 14, Far = 140 },
	-- Map 2 Warden's Key (World/WardenKey, World/VaultCutscene): no new uploads, all re-used PSE takes from the library above.
	-- A lying piece hums (Electric Hum 15, high + quiet); a part ticked off = the Vault Cell reveal swell pitched up; the
	-- vault: key in (bolts ratchet), turn (lock clank), 12 bolts back (ratchets, lower), the door unseats (air-brake
	-- burst) and grinds open (tank scrape), a deep slam as it stops, the asylum alarm cut short under the first half
	-- Last Stop radio tower activation (World/RadioTower, 2026-12-15): re-used PSE takes only. The fuse box surges (a
	-- slow electrical swell + spark spits + Tesla arcing at the cut wire), a crackle + storm zap per leg of the climb,
	-- the big power boom + thunder at the top, then a low Electric Hum 15 at the base and small crackles on the tips
	TowerSwell = { Id = 9125784811, Volume = 0.7, Pitch = 0.8, Length = 4.2, Near = 10, Far = 150 },
	TowerSpit = { Ids = { 9116275293, 9116276288, 9116272073 }, Volume = 0.8, Vary = 0.06, VolVary = 0.1, Near = 8, Far = 120 },
	TowerArc = { Id = 9119992534, Volume = 0.75, Pitch = 1.05, Length = 1.1, Near = 8, Far = 110 },
	TowerCrackle = { Ids = { 9114277757, 9114277402, 9114277338, 9114277623 }, Volume = 0.75, Pitch = 0.95, Vary = 0.08, VolVary = 0.12, Near = 10, Far = 160 },
	TowerZap = { Id = 9116280755, Volume = 0.8, Pitch = 1, Vary = 0.06, Near = 12, Far = 180 },
	TowerBoom = { Id = 9117876706, Volume = 1.1, Pitch = 0.92, Near = 20, Far = 320 },
	TowerThunder = { Ids = { 9120016037, 9120016256, 9120016021 }, Volume = 0.8, Pitch = 1, Vary = 0.04, Length = 3, Near = 25, Far = 400 },
	TowerHum = { Id = 9114246115, Loop = true, Volume = 0.35, Pitch = 0.62, Near = 5, Far = 30 },
	TowerCorona = { Id = 9116276288, Volume = 0.3, Pitch = 1.25, Vary = 0.08, VolVary = 0.2, Length = 0.35, Near = 10, Far = 90 },
	KeyHum = { Id = 9114246115, Volume = 0.22, Pitch = 1.35, Near = 4, Far = 34 },
	KeyPickup = { Id = 9125635650, Volume = 0.8, Pitch = 1.2, Group = "UI" },
	VaultKeyIn = { Id = 9117881537, Volume = 0.8, Pitch = 0.9, Length = 0.8, Group = "UI" },
	VaultKeyTurn = { Id = 9116713490, Volume = 0.9, Pitch = 0.7, Length = 0.6, Group = "UI" },
	VaultBoltsBack = { Id = 9117881537, Volume = 0.7, Pitch = 0.62, Vary = 0.04, Length = 0.8, Group = "UI" },
	VaultUnseat = { Id = 9113052962, Volume = 0.8, Pitch = 0.75, Group = "UI" },
	VaultDoorGrind = { Id = 9116892712, Volume = 0.95, Pitch = 0.62, Length = 3.6, Group = "UI" },
	VaultDoorSlam = { Id = 9116547012, Volume = 0.85, Pitch = 0.7, Group = "UI" },
	VaultDoorAlarm = { Id = 9119662416, Volume = 0.45, Pitch = 0.9, Length = 5.2, Group = "UI" },
	VaultDoorBoom = { Id = 9125404320, Volume = 0.9, Pitch = 0.6, Group = "UI" },
	-- the announcer calling out power-ups (tools/vo: edge-tts, pitched down with a sub layer and echo; quiet)
	AnnounceFullLoad = { Id = 96003651695089, Volume = 0.5, Group = "UI" },
	AnnounceOneShot = { Id = 106741151064446, Volume = 0.5, Group = "UI" },
	AnnounceBlastWave = { Id = 101373851115039, Volume = 0.5, Group = "UI" },
	AnnounceClearance = { Id = 119820756555560, Volume = 0.5, Group = "UI" },
	AnnounceDoubleTake = { Id = 106835497106799, Volume = 0.5, Group = "UI" },
	AnnounceBoardUp = { Id = 92687130243258, Volume = 0.5, Group = "UI" },
	AnnounceCashDrop = { Id = 128643967614873, Volume = 0.5, Group = "UI" },
	NeonOn = { Ids = { 9117072474, 9117073106 }, Volume = 0.4, Vary = 0.06, Near = 20, Far = 160 },
	LightFlicker = { Ids = { 9119583835, 9113284432 }, Volume = 0.22, Vary = 0.12, VolVary = 0.2, Near = 6, Far = 50, Group = "Ambience" },
	FlickerBuzz = { Ids = { 9114236564, 9117073106 }, Volume = 0.14, Pitch = 1.2, Vary = 0.1, VolVary = 0.2, Length = 0.5, Near = 6, Far = 45, Group = "Ambience" },

	-- Armoury II melee feel (Lane A, 2026-11-27; PSE via tools/fx/sfx.py): a whoosh per weight, a hit per kind, a crunch
	-- layer on heads, a wet burst when a head / limb flies, the yank of a lodged blade, an air tail on a miss
	MeleeWhooshLight = { Ids = { 9113454821, 9113454836 }, Volume = 0.45, Pitch = 1.15, Vary = 0.03, Length = 0.32 },
	MeleeWhooshBlade = { Ids = { 9126229255, 9126229488, 9126229280 }, Volume = 0.5, Pitch = 1.08, Vary = 0.03, Length = 0.5 },
	MeleeWhooshHeavy = { Ids = { 9120728815, 9120728883, 9120729007, 9120729339 }, Volume = 0.7, Pitch = 0.78, Vary = 0.03, Length = 0.7 },
	MeleeMiss = { Id = 9120734010, Volume = 0.16, Pitch = 1.25, Vary = 0.03, Length = 0.45 },
	MeleeHitBlade = { Ids = { 9116482367, 9116484222, 9116484665 }, Volume = 0.65, Pitch = 1.12, Vary = 0.03, VolVary = 0.08, Length = 0.6 },
	MeleeHitHeavy = { Ids = { 9116481543, 9116483571, 9116482130 }, Volume = 0.85, Pitch = 0.82, Vary = 0.03, VolVary = 0.08, Length = 0.7 },
	MeleeHitStab = { Ids = { 9116197520, 9116197517, 9116197790 }, Volume = 0.6, Pitch = 1, Vary = 0.03 },
	MeleePunch = { Ids = { 9113520613, 9113520892 }, Volume = 0.7, Pitch = 0.88, Vary = 0.03 },
	MeleeHead = { Ids = { 9113542694, 9113542645, 9113542363 }, Volume = 0.6, Pitch = 0.9, Vary = 0.03 },
	MeleeSever = { Ids = { 9114788214, 9114788263 }, Volume = 0.75, Pitch = 0.88, Vary = 0.03 },
	-- each melee its own swing + hit: Tsukiyo Blade, Firebreak Heavy, Karambit (was Knuckler) Light + Stab / Punch, Hawk below, Ripsaw
	-- RipsawHit (a wet tear while the chain bites). StartAt: where the take's first hit begins (measured in Play)
	HawkWhoosh = { Ids = { 9113305311, 9113305333, 9113305619 }, Volume = 0.5, Pitch = 1.15, Vary = 0.03, Length = 0.4 },
	HawkHit = { Ids = { 84033718244412, 90384604058870 }, Volume = 0.7, Pitch = 1, Vary = 0.03, VolVary = 0.08 }, -- 2026-11-28 own cut
	RipsawHit = { Id = 9113734496, Volume = 0.6, Pitch = 1, Vary = 0.03, Length = 0.35 },
	MeleeYank ={ Id = 9116197790, Volume = 0.6, Pitch = 0.72, Vary = 0.03 },
	-- the Ripsaw's engine (pass 3): seamless idle + full-rev loops from one two-stroke saw recording (Sonniss GDC 2024),
	-- crossfaded by the trigger in Combat/Melee
	RipIdle = { Id = 111370523236096, Volume = 0.32, Pitch = 1 },
	RipRev = { Id = 72792694324729, Volume = 0.5, Pitch = 1 },
	RipsawStart = { Id = 9125435827, Volume = 0.45, Pitch = 1, Vary = 0.02 },
	-- melee sound pass 2 (Lane A, 2026-11-28): own cuts layered from CC0 Kenney / rubberduck + Sonniss GDC 2024 (licence
	-- in C:/Users/yaq/Audio/SFX/SOURCES.txt; raw packs never in the repo), uploaded private to the group. Combat/Melee FEEL
	FirebreakWhoosh = { Ids = { 116408188004469, 75685115662481, 104273695835345 }, Volume = 0.75, Pitch = 1, Vary = 0.03, VolVary = 0.08 }, -- pass 3: heavy low axe swoosh
	FirebreakHit = { Ids = { 96763536654559, 98427667251787, 132344639965968 }, Volume = 0.85, Pitch = 1, Vary = 0.03, VolVary = 0.08 },
	FirebreakHead = { Ids = { 118106456941356, 133742144619826 }, Volume = 0.9, Pitch = 1, Vary = 0.03, VolVary = 0.06 },
	TsukiWhistle = { Id = 76335598551048, Volume = 0.5, Pitch = 1, Vary = 0.04, VolVary = 0.08 },
	TsukiSlice = { Ids = { 120089578990133, 125358485954792, 123061635646061 }, Volume = 0.7, Pitch = 1, Vary = 0.03, VolVary = 0.08 },
	TsukiLodge = { Id = 114033010822302, Volume = 0.75, Pitch = 1, Vary = 0.03 },
	KnuckPunch = { Ids = { 96302593095757, 120066899087415 }, Volume = 0.75, Pitch = 1, Vary = 0.04, VolVary = 0.08 },
	RipGrind = { Ids = { 79013315437411, 103203167015056 }, Volume = 0.55, Pitch = 1, Vary = 0.04, VolVary = 0.1 },
	-- shared layers under a hit
	GoreSplat = { Ids = { 108122207952821, 83086069592867 }, Volume = 0.4, Pitch = 1, Vary = 0.05, VolVary = 0.1 },
	BoneCrack = { Ids = { 134090623691127, 90733153407556 }, Volume = 0.45, Pitch = 1, Vary = 0.05, VolVary = 0.1 },
	WetPull = { Ids = { 123060189960772, 73695048869115 }, Volume = 0.5, Pitch = 1, Vary = 0.04 },
	HardMetal = { Ids = { 127337943127501, 125351970469090 }, Volume = 0.6, Pitch = 1, Vary = 0.05, VolVary = 0.08, Near = 8, Far = 90 },
	HardWood = { Ids = { 91282954800492, 99411203281079 }, Volume = 0.6, Pitch = 1, Vary = 0.05, VolVary = 0.08, Near = 8, Far = 90 },
	-- Thumper reload (pass 3, re-timed to the #381 animation; Kenney / rubberduck CC0 + a Sonniss scrape, each cut to start on
	-- its transient): lever, barrel drops open, case drawn, the empty clatters down, round slid in, seats, snaps shut, palm slap
	ThumperLatch = { Id = 114480482887414, Volume = 0.45, Pitch = 1, Vary = 0.03 },
	ThumperOpen = { Id = 75165330015600, Volume = 0.6, Pitch = 1, Vary = 0.03, VolVary = 0.06 },
	ThumperCaseOut = { Id = 80090679920285, Volume = 0.45, Pitch = 1, Vary = 0.04 },
	ThumperCaseLand = { Id = 75295819663242, Volume = 0.4, Pitch = 1, Vary = 0.06, VolVary = 0.1, Delay = 0.38 },
	ThumperRoundIn = { Id = 91845164699447, Volume = 0.5, Pitch = 1, Vary = 0.03, Length = 0.15 },
	ThumperSeat = { Id = 124995752868922, Volume = 0.6, Pitch = 1, Vary = 0.03 },
	ThumperClose = { Id = 106950824016777, Volume = 0.75, Pitch = 1, Vary = 0.03, VolVary = 0.06 },
	ThumperSlap = { Id = 112475469215131, Volume = 0.4, Pitch = 1, Vary = 0.04 },
	-- Map 2 bosses (2026-12-13, lead/boss-fx; assets/design/Map2Bosses/abilities.md): one sound family per boss, PSE via
	-- tools/fx/sfx.py (+ APM / DistroKid beds). Envelopes checked in Play (PlaybackLoudness): StartAt where the peak came late.
	-- THE ORDERLY: boots, a mumbling giant's breath, the gurney (rolling loop, squeal on the wind-up, roll-by on the ram,
	-- a metal crash into the wall, a skid when he misses)
	OrderlyStep = { Id = 9116478399, Volume = 0.7, Pitch = 0.8, Vary = 0.03 },
	OrderlyBreath = { Id = 9114628321, Volume = 0.45, Pitch = 0.78, Vary = 0.03, Near = 8, Far = 70 }, -- Goliath Vocal 17 (mumbling, throaty)
	GurneyRoll = { Id = 9114736031, Volume = 0.35, Pitch = 0.9, Near = 8, Far = 70 }, -- Gurney Rolling 2 (wheel ticks, rattle): his walk
	GurneyRush = { Id = 9114735397, StartAt = 0.8, Volume = 0.9, Pitch = 0.95, Near = 12, Far = 140 }, -- Gurney Roll Bys 4: the ram
	GurneySqueal = { Id = 9120658690, StartAt = 2.1, Volume = 0.8, Pitch = 0.9, Length = 1.5, Near = 10, Far = 110 }, -- Old Squeaky Wheel 1
	GurneyBump = { Ids = { 9114730452, 9114730301, 9114730174 }, Volume = 0.6, Pitch = 1, Vary = 0.04, Near = 8, Far = 90 },
	OrderlyCrash = { Ids = { 9116546593, 9116546358 }, Volume = 1, Pitch = 0.92, Vary = 0.03, Near = 16, Far = 220 }, -- Metal Crash 4/3 (huge, hollow)
	OrderlyWallHit = { Id = 9113525391, Volume = 0.8, Pitch = 0.7, Vary = 0.03, Near = 12, Far = 160 }, -- Body Impact 1 (big slams)
	OrderlySkid = { Id = 9113722961, Volume = 0.6, Pitch = 0.85, Vary = 0.04, Near = 10, Far = 120 }, -- steel rim skid
	-- Map 2 boss roars, one each (user 2026-12-13 "bosses scream need to be individual"; intro + enrage, Config RoarSfx).
	-- Picked by loudness envelope (one sustained block, no pulses), deep + muffled, no human yell, no wind-up.
	OrderlyRoar = { Id = 9116292371, Volume = 1, Pitch = 0.85, Vary = 0.03, Length = 2.6 }, -- Lion Roar Beast Snarl 1: a big brute bellow, growl tail
	OrderlyHeave = { Id = 9116291909, Volume = 1, Pitch = 0.85, Vary = 0.04, Near = 14, Far = 160 }, -- Lion Growls 21: his grunt-roar as the gurney leaves his hands
	OrderlyScrape = { Id = 9116893799, StartAt = 0.1, Length = 1.3, Volume = 0.8, Pitch = 0.9, Vary = 0.04, Near = 10, Far = 110 }, -- Metal Tank Scrape 3: the frame dragged up off the floor
	DoctorRoar = { Id = 9125476001, Volume = 1, Pitch = 0.8, Vary = 0.03 }, -- Spider Growl Belch Hiss Snarl: a wet, hissing snarl
	PatientRoar = { Id = 9125474235, Volume = 0.9, Pitch = 0.55, Vary = 0.03 }, -- Pterodactyl Screech pitched way down: a deep, muffled shriek
	WardenGrowl = { Id = 9113972334, Volume = 0.55, Pitch = 0.8, Vary = 0.04, Near = 8, Far = 70 }, -- Creature Growls Lion 11: deep breathy rumble (his own, was the Map 1 BossGrowl)
	BossMusicOrderly = { Id = 139935905572584, Volume = 0.4, Loop = true, Group = "Music" }, -- Corroded industrial drone
	-- THE HEAD DOCTOR: whispering mutter, the syringe whip + shatter + sedative hiss, his hand bell, nurses' whispers
	DoctorStep = { Id = 9116478399, Volume = 0.55, Pitch = 1.05, Vary = 0.03 },
	DoctorMutter = { Id = 9114228524, Volume = 0.4, Pitch = 0.85, Near = 8, Far = 60 }, -- Eerie Whispering Demon 2 (constant)
	SyringeThrow = { Ids = { 9113454821, 9113454836 }, Volume = 0.8, Pitch = 1.35, Vary = 0.04, Length = 0.3, Near = 8, Far = 80 }, -- light whip (dowel swish peaked at 7: silent)
	SyringeShatter = { Ids = { 9114591862, 9114592102, 9114592252 }, StartAt = 0.35, Volume = 0.8, Pitch = 1.1, Vary = 0.04, Length = 1.2, Near = 8, Far = 90 },
	SyringeHiss = { Ids = { 9117895638, 9117895522 }, Volume = 0.5, Pitch = 0.8, Vary = 0.04, Near = 8, Far = 70 }, -- Pressure Blast (airy hiss)
	DoctorBell = { Id = 9113585009, Volume = 0.8, Pitch = 0.92, Length = 3.2, Near = 16, Far = 200 }, -- Brass Hand Bell 5 (long ring)
	NurseRise = { Ids = { 9126213995, 9126213993 }, Volume = 0.6, Pitch = 0.9, Vary = 0.04, Near = 10, Far = 90 }, -- whisper bursts
	SedatePulse = { Id = 9119855716, Volume = 0.35, Pitch = 0.7, Group = "UI" }, -- Synth Whomp Boomy Pulsing 2 (a slowed heartbeat)
	BossMusicDoctor = { Id = 1837795049, Volume = 0.4, Loop = true, Group = "Music" }, -- APM Hell's Gate
	-- THE PATIENT: clicking throat (it listens), the shriek, the power dying, the pounce
	PatientStep = { Id = 9116478399, Volume = 0.45, Pitch = 1.2, Vary = 0.04 },
	PatientBreath = { Id = 9125470288, Volume = 0.5, Pitch = 1.05, Near = 8, Far = 70 }, -- Creature Growls Lion (vocal cords ticking)
	PatientShriek = { Id = 9125474518, StartAt = 0.4, Volume = 0.9, Pitch = 0.78, Vary = 0.03, Near = 20, Far = 260 }, -- Pterodactyl screech, low
	PatientShriekBody = { Id = 9113985604, Volume = 0.75, Pitch = 0.82, Vary = 0.03, Near = 20, Far = 260 }, -- animals + gate creaks
	PowerDown = { Id = 9126140300, Volume = 0.9, Pitch = 0.8, Group = "UI" }, -- Tube Suck low whoosh, metallic burst: the map dies
	PowerBreaker = { Ids = { 9119717286, 9119717074 }, Volume = 1, Pitch = 0.85, Vary = 0.04, Group = "UI" },
	PatientLock = { Id = 9125470288, Volume = 0.8, Pitch = 1.3, Length = 0.7, Near = 10, Far = 120 }, -- it heard you
	PatientPounce = { Id = 9116302323, Volume = 0.85, Pitch = 1.25, Vary = 0.04, Near = 14, Far = 160 }, -- Lion Roar short blast
	HuntedPulse = { Id = 9119855716, Volume = 0.45, Pitch = 1.1, Group = "UI" },
	BossMusicPatient = { Id = 1837805876, Volume = 0.45, Loop = true, Group = "Music" }, -- APM Music Box Of Death
	-- THE WARDEN: heavy boots + keys on every step, the gate track screech + slam, his roar
	WardenStep = { Id = 9114036511, Volume = 0.8, Pitch = 0.7, Vary = 0.03 }, -- Deep Impacts 7
	WardenKeys = { Ids = { 9113849492, 9113849445 }, Volume = 0.8, Pitch = 0.9, Vary = 0.05, Length = 0.6 },
	WardenKeysRaise = { Id = 9113849375, StartAt = 1.9, Volume = 1, Pitch = 0.85, Length = 1.4, Near = 12, Far = 120 },
	GateTrack = { Ids = { 9116816549, 9116816810 }, Volume = 0.5, Pitch = 0.7, Vary = 0.04, Near = 14, Far = 150 }, -- pipe dragged on concrete
	GateSlam = { Ids = { 9116632772, 9116632786 }, Volume = 1, Pitch = 0.85, Vary = 0.04, Near = 18, Far = 240 }, -- Metal Gate Slam (double, heavy)
	GateEcho = { Id = 9114225758, Volume = 0.6, Pitch = 0.8, Near = 20, Far = 260 }, -- Echoing Metal Bang (very reverberant)
	GateLift = { Id = 9114885622, StartAt = 0.9, Volume = 0.6, Pitch = 0.8, Vary = 0.04, Near = 12, Far = 140 }, -- Jail Cell Door 13
	-- his CHAIN HOOK (2026-12-13; deep + muffled, no metal pings: user taste): the rattle loop of the whirl (rises with the
	-- spin) + one low whum per turn, the chain paying out, the hook landing on you (chain clang + a body thump), the winch
	-- reel, the drag back over concrete, the snap when you shoot it through, a dull chain jolt (lock / shot on the chain)
	ChainRattle = { Id = 9113763820, Volume = 0.55, Pitch = 0.8, Loop = true, Near = 10, Far = 110 }, -- Chain Rattles 3
	ChainWhum = { Id = 9117034156, StartAt = 1.15, Volume = 0.35, Pitch = 0.55, Vary = 0.03, Length = 0.6, Near = 12, Far = 110 }, -- huge beefy swish, low
	ChainThrow = { Id = 9113760351, Volume = 0.9, Pitch = 0.85, Vary = 0.03, Length = 0.45, Near = 14, Far = 140 }, -- Chain Movement 5
	ChainClink = { Id = 9113760085, Volume = 0.6, Pitch = 0.7, Vary = 0.03, Length = 0.5, Near = 12, Far = 100 }, -- Chain Movement 1, low
	HookHit = { Id = 9113764330, Volume = 0.9, Pitch = 0.75, Vary = 0.03, Length = 0.9, Near = 12, Far = 140 }, -- Chains and Metal Impacts 4
	HookThud = { Id = 9113524242, StartAt = 0.85, Length = 0.6, Volume = 0.8, Pitch = 0.8, Vary = 0.03, Near = 10, Far = 100 }, -- Body Impact 3
	HookLand = { Id = 9113764330, Volume = 0.6, Pitch = 0.6, Vary = 0.04, Length = 0.8, Near = 10, Far = 110 }, -- (the same, lower)
	ChainWinch = { Id = 9113766302, Volume = 0.8, Pitch = 0.8, Length = 1.0, Near = 12, Far = 120 }, -- Chain Winch 2
	ChainDrag = { Id = 9117937169, Volume = 0.6, Pitch = 0.75, Length = 1.2, Near = 10, Far = 100 }, -- Prop Dirt Drag 7
	ChainSnap = { Id = 9116775177, Volume = 1, Pitch = 0.8, Vary = 0.03, Length = 0.9, Near = 16, Far = 180 }, -- Metal Pop Snap Stress 5
	-- his SHOCKWAVE: a strained growl + a deep grind under the wind-up, a deep boom + a heavy clunk on the slam, a rolling
	-- earthy crumble riding the cracks (no axe-on-concrete cracks: user taste). StartAt / Length from the Studio
	-- loudness envelopes 2026-12-13 (one peak each)
	QuakeStrain = { Id = 9116300504, StartAt = 0.8, Length = 1.3, Volume = 0.8, Pitch = 0.8, Near = 16, Far = 160 }, -- Lion growl exhale, low rumble (1.2 s wind-up since 2026-12-14)
	QuakeDraw = { Id = 9120768151, StartAt = 1.8, Length = 1.2, Volume = 0.7, Pitch = 0.85, Near = 16, Far = 160 }, -- Wind Suck Backward: power drawn into the club, cut on the slam (envelope 2026-12-14: rises 70 -> 1750 to the 3.1 s end; StartAt 1.8 puts the swell on the hit)
	QuakeRumble = { Id = 9118694095, StartAt = 0.65, Length = 0.9, Volume = 0.6, Pitch = 0.7, Near = 16, Far = 150 }, -- Rocks Wiggle (pre-landslide rubble)
	ClubSlam = { Id = 9125404320, Volume = 1, Pitch = 0.85, Vary = 0.03, Near = 22, Far = 260 }, -- Boom Impact Deep
	ClubClank = { Id = 9116673678, Volume = 0.7, Pitch = 0.75, Vary = 0.03, Length = 1.2, Near = 16, Far = 180 }, -- Metal Impact Heavy Clunking
	GroundCrack = { Id = 9113222322, Volume = 0.8, Pitch = 0.9, Length = 2.6, Near = 14, Far = 160 }, -- Avalanche Rumble 8 (crumbling)
	WardenRoar = { Id = 9116296503, StartAt = 0.9, Volume = 1, Pitch = 0.72, Vary = 0.03, Near = 24, Far = 320 }, -- Lion Roar CU 7 (deep bellows)
	BossMusicWarden = { Id = 1837795171, Volume = 0.45, Loop = true, Group = "Music" }, -- APM Skin Crawler
	-- THE HOLLOW's scream v2 (2026-12-13, user: "scream needs work"; never a human yell): a backwards wind suck into the
	-- breath, the animals + gate-creak roar low, a screech high, a tonal boom for the shockwave, grit off the ceiling
	HollowInhale = { Id = 9120768151, StartAt = 1.4, Volume = 0.8, Pitch = 0.8, Near = 16, Far = 200 }, -- Wind Suck Backward build-up
	HollowScream = { Id = 9113985604, Volume = 1, Pitch = 0.66, Vary = 0.02, Near = 24, Far = 320 },
	HollowShriek = { Id = 9125474863, StartAt = 0.6, Volume = 0.55, Pitch = 0.52, Vary = 0.02, Near = 24, Far = 300 },
	HollowBlast = { Id = 9126102254, Volume = 0.9, Pitch = 0.85, Length = 3.5, Near = 24, Far = 320 }, -- Time Warp boom, tonal tail
	CeilingGrit = { Id = 9118760395, Volume = 0.7, Pitch = 0.9, Vary = 0.05, Length = 2.5, Near = 10, Far = 90 }, -- Rust Crumbles
	-- Last Stop evac helicopter (World/EvacHeli, 2026-12-15; layers from assets/design/EvacHeli/research.md: far thump,
	-- near blades, a quiet turbine, the wash roar; the client sets the roll-off + a low-pass on the far layer)
	-- (the Huey takes are fly-bys: LoopRegion = the steadiest stretch by the 2026-12-15 envelope, 1.5 s samples)
	HeliFar = { Id = 9113417401, Loop = true, Volume = 0.9, Pitch = 0.92, LoopRegion = { 10, 23 } }, -- PSE Bell Huey Hovering Fly By 2, low-passed = the far thump
	HeliRotor = { Id = 9113417360, Loop = true, Volume = 0.75, LoopRegion = { 7, 20 } }, -- PSE Bell Huey Hovering Fly By 1 (blade slap + whine)
	HeliTurbine = { Id = 9116930984, Loop = true, Volume = 0.12, Pitch = 1.1 }, -- PSE Mini Jet Car turbine constant (kept quiet: user dislikes turbine whine)
	HeliWash = { Id = 9120610020, Loop = true, Volume = 0.9 }, -- PSE Water Wake Constant: airy rushing roar under the downwash
	HeliLadder = { Ids = { 9114369930, 9114369924 }, Volume = 0.7, Vary = 0.03, Near = 8, Far = 70 }, -- PSE Falcon Wing Flaps: the rope ladder unrolling
	HeliRope = { Id = 9118709226, Volume = 0.8, Near = 8, Far = 60 }, -- PSE Rope creak as it swings
	-- the climb (World/EvacCutscene, user 2026-12-15: "some heavy breathing and sfx"): our own body (Group Body, dry)
	-- the vault ending's slow cold-room exhale (user 2026-12-18: "chilled breathing, like an ice cold room"; ClimbBreath's panting was way too fast)
	ColdBreath = { Ids = { 9113586144, 9113585957, 9113585730 }, Volume = 0.3, Pitch = 0.86, Vary = 0.03, VolVary = 0.1, Group = "Body" }, -- Breath Exhale, Short, CU
	ClimbBreath = { Ids = { 9125573322, 9125572953 }, Volume = 0.42, Pitch = 0.94, Vary = 0.03, VolVary = 0.12, Group = "Body" }, -- Gasps Male Deep Breaths Fast Pants Frightened (struggling)
	ClimbGrunt = { Ids = { 9120415873, 9120415958, 9120415788 }, Volume = 0.32, Pitch = 0.8, Vary = 0.03, VolVary = 0.1, Group = "Body" }, -- Video Game Effects fight vocals: a short effort per pull (pitched down: male)
	LadderCreak = { Ids = { 9125407239, 9125405209 }, Volume = 0.45, Pitch = 0.7, Vary = 0.04, VolVary = 0.15, Near = 6, Far = 50 }, -- Bow Stretches Wood Creaking: the rope + rungs taking a load
}
