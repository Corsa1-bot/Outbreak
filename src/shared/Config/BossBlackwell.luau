-- Map 2 (Blackwell Asylum) bosses, one per 5 rounds: THE ORDERLY (5), THE HEAD DOCTOR (10), THE PATIENT (15), THE WARDEN
-- (20). Config/Boss merges these into Boss.Kinds and picks them by Level1 attr Map (Boss.MapOrder). Design + timelines:
-- assets/design/Map2Bosses/abilities.md. Server logic: Zombie/Bosses/<Module>; client VFX: Boss/<Module>.
--   ModelScale = the real model's scale (default 1: designed at size; Scale only grows the stand-in).
--   ModelKey = the BuildModels key of the real model (Models.Zombies.<key>, the boss-models agent). Until it lands the
--   boss wears Stand (an existing boss model: Models.Zombies.Boss<Stand>, or the Behemoth rig for "Behemoth"): a model
--   swap needs no change here. Groups the real model may carry (Gurney / Coat / Keyring) are driven when present and
--   built or skipped in code when not.
-- Health: Map 1's formula (Config/Boss.Health) x HealthMult. Map 2 bosses are tougher than Map 1's at the same tier
-- (Behemoth x1, Boulder x1.8 but slow, Swell x0.75, Hollow x0.8); the Warden is the hardest of all.
local K = {}

-- ROUND 5: a brute who THROWS a gurney, then LUNGES after it (user 2026-12-13: no gurney welded on him while he walks).
-- Dodge the tumbling gurney sideways out of its lane, then get out of the landing ring; he stays low after: your opening.
K.Orderly = {
	Module = "Orderly", ModelKey = "OrderlyBoss", Stand = "Boulder",
	Titles = { "THE ORDERLY" }, HealthMult = 1.3, Scale = 1.1,
	Light = Color3.fromRGB(255, 196, 120),
	Step = { Sound = "OrderlyStep", Layer = "BossStepBody", Kick = 1.2, Dust = 3 }, Weather = "none",
	Music = "BossMusicOrderly", Growl = "OrderlyBreath", RoarSfx = "OrderlyRoar",
	Speed = { Walk = 8, Run = 13 }, RunFrom = 22,
	Charge = { On = false }, -- his attack is the Orderly module's own throw + lunge
	-- THROW: WindUp = grip, squat, lift, press overhead, a beat, coil, whip (BossPose.ThrowRelease = 2.75: keep them equal;
	-- user 2026-12-13 "his animation of doing it is terrible and is too fast": was 1.2). The lane shows for the whole
	-- wind-up and follows your aim for Commit x WindUp (1.95 s: through the lift to the top), then it is fixed. Dodge
	-- budget: from the lock to the gurney reaching you 20 studs out = 0.8 s + 20 / Speed (0.38 s) = ~1.2 s; stepping out of the 4.6 lane
	-- (2.3 + your 1 + 1 margin) at walk 16 takes ~0.27 s. Speed / Length: the tumble (studs/s, studs to a wall at most);
	-- Spin: end over end (deg/s). Damage + Stagger: hit = thrown aside, slowed, taking more damage for a moment.
	-- Lunge: straight after the throw (Delay), Crouch (the landing ring shows), a leap of Air s onto where you are
	-- (BossPose Lunge lands at Crouch + Air = 1.05), Radius ring, Damage at the centre (35% at the edge), Recover = how long
	-- he stays low and winded after landing (the opening).
	Throw = { Every = 9, EnragedEvery = 6, First = 4, Min = 12, Max = 70, WindUp = 2.75, Commit = 0.71, Speed = 52, Length = 70,
		Spin = 620, Width = 4.6, Damage = 50, Stagger = { Time = 2.0, Slow = 0.35, DamageMult = 1.3 },
		Lunge = { Delay = 0.3, Crouch = 0.45, Air = 0.6, Apex = 6, Radius = 10, Damage = 45, Recover = 1.2,
			Stagger = { Time = 1.4, Slow = 0.4, DamageMult = 1.2 } } },
	Slam = { Every = 10, EnragedEvery = 7 },
	Smash = { Damage = 75 },
}

-- ROUND 10: lobs fans of syringes (a hit or the sedative cloud they burst into slows you, stacking up to 3 doses) and
-- rings for his Nurses, who keep him (and the horde round them) topped up until they die. Kill the nurses first.
K.HeadDoctor = {
	Module = "HeadDoctor", ModelKey = "HeadDoctorBoss", Stand = "Bloat",
	Titles = { "THE HEAD DOCTOR" }, HealthMult = 1.35, Scale = 1.05,
	Light = Color3.fromRGB(120, 255, 200),
	Step = { Sound = "DoctorStep", Layer = "BossStepBody", Kick = 0.8, Dust = 2 }, Weather = "none",
	Music = "BossMusicDoctor", Growl = "DoctorMutter", RoarSfx = "DoctorRoar",
	Speed = { Walk = 9, Run = 14 }, RunFrom = 26,
	Circle = { From = 16, To = 32, Offset = 8, Flip = 2.2 }, -- keeps his distance: a thrower, not a brawler
	Spit = { On = false },
	-- Release = s into the throw pose; Count syringes in a Fan (deg) at Speed with Lob; each one shatters into a cloud
	Syringe = { Every = 4.2, EnragedEvery = 3, First = 2, Min = 8, Max = 70, Release = 0.5, Count = 3, EnragedCount = 5, Fan = 10,
		Speed = 48, Lob = 0.16, LeadShare = 0.45, Miss = 2.5, Damage = 14, Splash = 3.2,
		Cloud = { Radius = 4.2, Time = 4.5 },
		Sedate = { Time = 3.4, Slow = 0.62, PerDose = 0.1, MaxDose = 3, Power = 0.16 } },
	-- he rings the bell (Summon pose); Nurses come out of the floor round him. Kind falls back to Fallback + a heal aura
	-- of ours when Config/Zombies has no Nurse yet. Heal: a nurse within Range keeps the doctor at +Boss x max per s and
	-- zombies round it at +Zombie x their max per s.
	Nurses = { Every = 22, EnragedEvery = 15, First = 8, Count = 2, EnragedCount = 3, MaxAlive = 4, Kind = "Nurse", Fallback = "Walker",
		Radius = { 6, 10 }, Release = 1.1, Rise = 1.3, Depth = 4,
		Heal = { Range = 18, Boss = 0.005, Zombie = 0.06, Aura = 12 } },
	Smash = { Anim = "Slash", Damage = 55, Range = 12, Cone = 0.2, Cooldown = 1.2, WindUp = 0.45, Length = 1.0 },
	Slam = { On = false }, Sweep = { On = true }, -- (user 2026-12-14: no slam: the sweep with his free right arm)
}

-- ROUND 15: the escaped experiment. Shrieks the power out (every light in the map dies on the clients), then hunts by
-- SOUND: gunfire, reloads and sprinting make noise (a ring shows it), it goes for the loudest player and pounces. The lights
-- stutter back after Time s. Its death opens Sub-Level B (Services/Progress + the warden-key agent, BossDefeated signal).
K.Patient = {
	Module = "Patient", ModelKey = "PatientBoss", Stand = "Abom",
	Titles = { "THE PATIENT" }, HealthMult = 1.15, Scale = 1.05,
	Light = Color3.fromRGB(210, 225, 255),
	Step = { Sound = "PatientStep", Layer = "BossStepBone", Kick = 0.7, Dust = 2 }, Weather = "none",
	Music = "BossMusicPatient", Growl = "PatientBreath", RoarSfx = "PatientRoar",
	Speed = { Walk = 7, Run = 15 }, RunFrom = 14,
	Spit = { On = false }, Summon = { On = false }, Howl = { On = false },
	Smash = { Anim = "Slash", Damage = 60, Range = 12, Cone = 0.15, Cooldown = 1.1, WindUp = 0.4, Length = 1.0 },
	Slam = { On = false }, Sweep = { On = true, Range = 10.5 }, -- (no jumps: its pounce is a floor rush into the sweep)
	-- Release: the shriek before the lights go (Howl pose); Time: lights out; Hunt speeds while dark
	Blackout = { First = 4, Every = 32, EnragedEvery = 24, Time = 16, EnragedTime = 20, Release = 1.3, Shriek = 18,
		Hunt = { Walk = 11, Run = 21 } },
	-- noise points per action; Decay = share lost per s; Hear = points before it notices; Switch = x louder than its prey
	-- before it turns; Range = studs it hears across
	Hearing = { Shot = 2.2, Reload = 4, Sprint = 1.6, Decay = 0.55, Hear = 1.2, Switch = 1.5, Range = 140, RingEvery = 0.35 },
	-- in the dark it closes in and springs (Crouch telegraph, Air leap, Radius blast)
	Pounce = { Every = 3.4, Min = 7, Max = 24, Crouch = 0.5, Air = 0.62, Radius = 7.5, Damage = 42 },
}

-- ROUND 20, the final boss, in Sub-Level B with the vault door in view (redesigned 2026-12-13, user: "lets change wardens
-- ability i dont like it and it doesnt work well": the Alarm waves and the Unchained speed-up are gone). P1: slams iron
-- gates down to split the team (solo: shuts you in with him). P2 (Marks[1]): the CHAIN HOOK. P3 (Marks[2]): a roar, then the key
-- club SHOCKWAVE (+ the odd hook). No enrage speed-up in any phase. His long coat stays on all fight (user 2026-12-13).
K.Warden = {
	Module = "Warden", ModelKey = "WardenBoss", Stand = "Behemoth",
	Titles = { "THE WARDEN" }, HealthMult = 1.45, Scale = 1.2,
	Light = Color3.fromRGB(255, 150, 60),
	Step = { Sound = "WardenStep", Layer = "WardenKeys", Kick = 1.4, Dust = 4 }, Weather = "none",
	Music = "BossMusicWarden", Growl = "WardenGrowl", RoarSfx = "WardenRoar",
	Speed = { Walk = 9, Run = 15 }, RunFrom = 20,
	EnrageAt = -1, -- his phases replace the plain enrage (Marks on the bar)
	Marks = { 0.5, 0.2 }, PhaseNames = { "", "CHAIN HOOK", "SHOCKWAVE" }, PhaseRoar = 2.4,
	-- gates: WindUp = keys raised + jangle (the drop lines show), Hold = s down, Drop = fall time (clients), Damage under it.
	-- Every = phase 1, EveryP2 = phase 2 (thinner: the hook is the threat), EveryP3 = 0 (none)
	Lockdown = { First = 5, Every = 17, EveryP2 = 26, EveryP3 = 0, WindUp = 1.4, Hold = 9, Drop = 0.22, Damage = 30, Width = 40,
		Height = 14, Bar = 1.05 },
	-- CHAIN HOOK (phase 2 every Every s, phase 3 every EveryP3; First s after the phase roar). WindUp = grab, whirl, coil,
	-- whip (BossPose.HookRelease = 2.6: keep them equal). The line on the floor follows his aim for Commit x WindUp (1.79 s),
	-- then locks 0.81 s before the release. Dodge budget: lock -> the ring reaches you 20 studs out = 0.81 + 20 / Speed (0.34)
	-- = ~1.15 s; stepping out of its band (Width / 2 + your 1 + 1 margin = 3.5 studs) at walk 16 takes ~0.22 s.
	-- Flight: Speed studs/s, at Height over the floor, Range at most (walls and standing gates cut it). Hooked: Damage, he
	-- braces Catch s, yanks you Yank s to Stop studs in front of him, you land dazed (Stun) and the club falls at
	-- BossPose.HaulHit (1.35 s after the hook) on everyone within Reach in front: Smash. Missed: he drags it back (Recall s).
	-- Snap: the chain is a Shootable while it is out (flight + Catch + Yank = up to ~1.6 s): Hits hits of anything snap it
	-- (Thick = hit box width, Margin = studs past the ring a late shot still counts), freeing whoever it held; he staggers
	-- Stagger s (the Stun clip) and takes Brittle x damage for Opening s.
	Hook = { Every = 9, EveryP3 = 14, First = 1.5, Min = 10, Max = 46, WindUp = 2.6, Commit = 0.69, Speed = 58, Range = 46,
		Height = 3.2, Width = 3, Damage = 12, Catch = 0.3, Yank = 0.55, Stop = 5.5, Smash = 55, Reach = 9, Recall = 0.7,
		Stun = { Time = 1.2, Slow = 0.3, DamageMult = 1.1 },
		Snap = { Hits = 3, Thick = 2.2, Margin = 4, Stagger = 1.8, Brittle = 1.35, Opening = 3 } },
	-- SHOCKWAVE (phase 3, every Every s; 2026-12-14 user "too slow": ONE beat now). WindUp = gather + heave + peak +
	-- drive (BossPose.QuakeSlam = 1.2: keep them equal; raise to impact ~1.0 s, was 2.4 / 1.95). The lines show from the
	-- first frame, follow his aim for Commit x WindUp (0.6 s) and lock 0.6 s before the slam. The club lands Reach studs
	-- ahead (Crush radius takes Damage), then Lines cracks fan out Fan deg apart from there at Speed studs/s, up to Length
	-- (walls stop them). Each crack judges you once, from when its front (Band thick, Width wide + your 1) reaches you:
	-- feet over Clear by Grace s + your round trip later = it passes under, else Damage + thrown up (Launch).
	-- Fair: lines on screen 1.2 s before any damage (the crush), and d studs out a crack reaches you 1.2 + d / 30 s after
	-- they show (0.6 + d / 30 after the lock): 15 studs = 1.7 s / 1.1 s. Sidestep after the lock: out of a band (2.6
	-- studs, walk 16/s = 0.16 s) + a ~0.3 s reaction = 0.46 s < 0.6. Jump (JumpHeight 4, gravity 196: 0.4 s up) keeps
	-- the feet over 0.8 from 0.02 to 0.38 s after take-off, and the server saw it ~0.1 s late in Studio (Grace covers
	-- that + ping): jump from ~0.35 s before the crack reaches you to ~0.2 s after = 15 studs out: 0.15-0.7 s after the
	-- slam; 10 studs out (0.33 s): jump ON the slam. (Studio 2026-12-13, Speed 26: jump 0.1 s early = JUMPED; stood = HIT.)
	-- Between the lines: two lines are d sin(Fan) = 0.34 d apart, clear of both (Width / 2 + 1 = 2.6 each side) past d ~16
	-- studs from the impact (~23 from him); closer in, jump.
	Quake = { Every = 8, First = 1.5, Min = 0, Max = 60, WindUp = 1.2, Commit = 0.5, Lines = 3, Fan = 20, Reach = 7.2,
		Length = 56, Speed = 30, Width = 3.2, Band = 1.5, Clear = 0.8, Grace = 0.3, Crush = 4.5, Damage = 40, Launch = 28 },
	Slam = { On = false }, Sweep = { On = true, Range = 10 }, -- (user 2026-12-14: no jump slam: a sweep with his free left arm)
	Smash = { Damage = 85, Cooldown = 1.4 },
}

return {
	Kinds = K,
	Order = { "Orderly", "HeadDoctor", "Patient", "Warden" },
}
