-- Map 2 (Blackwell) radio script (+ Map 1's radio tower ending, the Ls* lines at the end): every Evac Command call of a run, in the order a run meets them (user 2026-12-14:
-- "needs to link to the game ... about the map basically the end goal" + a chain of objective calls so the run "all
-- links"). Readable copy: maps/Blackwell/RADIO_SCRIPT.md (keep the two in step).
-- Who plays them: Intro = client UI/RoundIntro (round 1, instead of Last Stop's "Last until dawn" call); the rest =
-- server Services/Radio watching the run's state (fuses, power, key parts, the seal) -> remote "Radio" { key } ->
-- client World/Radio -> UI/RoundIntro.radio (walkie panel crackles in/out, the bottom "Radio:" subtitle, music ducked,
-- one call at a time in a queue: never two at once).
-- Voice: the round-1 radio man (tools/vo/radio.py, edge-tts en-US-GuyNeural -8Hz, the radio chain; intro +4% rate
-- MAX_PAUSE 0.4, the rest +0% MAX_PAUSE 0.42), clips in tools/vo/out/RadioBw*.ogg, ids in Config/Sounds RadioBw*.
-- A line: Sound = the Config/Sounds key; Chunks = { {start s, subtitle} } (times from the clip start, measured off the
-- clip's speech envelope; voice starts at 0.22 s after the squelch); Words = the spoken stretches (speaker waves);
-- VoiceEnd = the last word; Delay = s after its trigger (lets the toast / boss death / lever land first); SkipIf =
-- { workspace attr = value }: dropped if that holds when its turn comes (a stale call).
-- Map 3 (The Lab): the Lab<key> lines below (Evac Command + the lab PA, Label = "PA"; script assets/design/Map3/RADIO.md,
-- clips tools/vo/out/RadioLab*.ogg); any Config/Lab.PA key without one joins subtitle-only at the end of this file.
local Radio = {
	MaxWait = 16, -- a call that waited longer than this in the queue is dropped (it would be out of date)
	Lines = {
		-- round 1 (instead of "Any survivors ... Last until dawn"): where they are, the power, the key, the way out
		Intro = {
			Sound = "RadioBwIntro",
			Chunks = {
				{ 0.22, "Evac Command. Blackwell's power is dead, find three fuses." },
				{ 4.38, "The Warden's Key opens the vault... it's your way out." },
			},
			Words = { { 0.22, 1.2 }, { 1.6, 3.98 }, { 4.38, 6.94 } },
			VoiceEnd = 6.94,
		},
		-- the 3rd fuse picked up (workspace FusesFound reaches FusesNeed)
		Fuses = {
			Sound = "RadioBwFuses",
			Delay = 1.6,
			SkipIf = { Power = true }, -- someone already threw the switch
			Chunks = { { 0.22, "That's all three fuses. Get down to the generator room and throw the switch." } },
			Words = { { 0.22, 1.48 }, { 1.91, 4.43 } },
			VoiceEnd = 4.43,
		},
		-- the power switch thrown (workspace Power on): the office opens, the seal, the bosses carry the rest
		Power = {
			Sound = "RadioBwPower",
			Delay = 2.6,
			Chunks = {
				{ 0.22, "Power's back, and the Warden's office is open." },
				{ 3.03, "His seal's on the desk. The rest of his key, the big ones carry." },
			},
			Words = { { 0.22, 0.89 }, { 1.07, 2.55 }, { 3.03, 4.31 }, { 4.75, 6.86 } },
			VoiceEnd = 6.86,
		},
		-- round 5 boss (the Orderly) dropped the Key Blade
		LootBlade = {
			Sound = "RadioBwBlade",
			Delay = 3.5,
			Chunks = {
				{ 0.22, "The Orderly's down, and he dropped a key blade." },
				{ 3.07, "Grab it, then hold out for the next one." },
			},
			Words = { { 0.22, 2.64 }, { 3.07, 3.5 }, { 3.73, 5.14 } },
			VoiceEnd = 5.14,
		},
		-- the Warden's Seal picked up off his desk (while 2+ parts are still missing; 3/4 and 4/4 have their own calls)
		Seal = {
			Sound = "RadioBwSeal",
			Delay = 1.4,
			Chunks = { { 0.22, "That's the Warden's seal. One more piece of his key." } },
			Words = { { 0.22, 1.48 }, { 1.92, 3.35 } },
			VoiceEnd = 3.35,
		},
		-- round 10 boss (the Head Doctor) dropped the Keycard Chip
		LootChip = {
			Sound = "RadioBwChip",
			Delay = 3.5,
			Chunks = {
				{ 0.22, "Head Doctor's finished. Grab the keycard chip," },
				{ 3.23, "and dig in. Worse is coming." },
			},
			Words = { { 0.22, 1.41 }, { 1.85, 3.03 }, { 3.23, 3.91 }, { 4.33, 5.27 } },
			VoiceEnd = 5.27,
		},
		-- round 15 boss (the Patient) died: the Sub-Level B seal grinds open (workspace SealOpenAt; after the grind)
		SubB = {
			Sound = "RadioBwSubB",
			Delay = 6.2, -- after the slam (Config/Progress SealJudder + SealMove)
			Chunks = {
				{ 0.22, "Hear that? The Patient's gone, and the seal under the morgue gave way." },
				{ 4.48, "Sub-Level B is open. The vault's down there." },
			},
			Words = { { 0.22, 0.71 }, { 1.14, 2.04 }, { 2.25, 4.02 }, { 4.48, 5.81 }, { 6.25, 7.33 } },
			VoiceEnd = 7.33,
		},
		-- round 20 boss (the Warden) dropped the Key Core
		LootCore = {
			Sound = "RadioBwCore",
			Delay = 3.5,
			Chunks = {
				{ 0.22, "The Warden's down! Take the key core off him." },
				{ 3.33, "That finishes it." },
			},
			Words = { { 0.22, 1.21 }, { 1.64, 2.88 }, { 3.33, 4.27 } },
			VoiceEnd = 4.27,
		},
		-- 3 of 4 picked up, by the piece still missing (the usual run: the core, after round 10)
		LastCore = {
			Sound = "RadioBwLastCore",
			Delay = 1.4,
			Chunks = {
				{ 0.22, "Three of four. Only the core is left," },
				{ 2.95, "and the Warden keeps it on him. Make him give it up." },
			},
			Words = { { 0.22, 1.08 }, { 1.51, 2.7 }, { 2.95, 4.22 }, { 4.68, 5.65 } },
			VoiceEnd = 5.65,
		},
		LastSeal = {
			Sound = "RadioBwLastSeal",
			Delay = 1.4,
			Chunks = {
				{ 0.22, "Three of four. The last piece is the Warden's seal," },
				{ 3.35, "still on the desk in his office." },
			},
			Words = { { 0.22, 1.08 }, { 1.52, 3.12 }, { 3.35, 4.9 } },
			VoiceEnd = 4.9,
		},
		LastPart = { -- the blade or the chip still lying where its boss fell
			Sound = "RadioBwLast",
			Delay = 1.4,
			Chunks = {
				{ 0.22, "Three of four. The last piece is still lying out there." },
				{ 3.89, "Go and get it." },
			},
			Words = { { 0.22, 1.08 }, { 1.52, 3.45 }, { 3.89, 4.66 } },
			VoiceEnd = 4.66,
		},
		-- the 4th part in: the key is whole, the vault cutscene starts under it (Services/WardenKey)
		Whole = {
			Sound = "RadioBwWhole",
			Delay = 0.3,
			Chunks = {
				{ 0.23, "That's the whole key! The vault's opening." },
				{ 3.23, "That's your way out!" },
			},
			Words = { { 0.23, 1.3 }, { 1.75, 2.79 }, { 3.23, 4.24 } },
			VoiceEnd = 4.24,
		},
		-- ---- Map 1 (Last Stop) radio tower ending (Services/RadioTower, Services/EndChoice; Config/RadioTower). Voiced
		-- 2026-12-15 (radio.py, GuyNeural +0% -8Hz MAX_PAUSE 0.42; Heron One = RyanNeural): Words / VoiceEnd from its print.
		-- Queue (UI/RoundIntro.radio): Priority 1 (ahead of older calls of rank 0, e.g. the bunker's); MaxWait 6 (dropped if it waited longer: out of date); Must = never dropped and
		-- cuts in ahead of waiting calls; Group = a newer call of the group replaces one still waiting; StaleAfter = dropped
		-- once one of those calls has come in (a later step already happened).
		-- round 5 boss (the Behemoth) dropped the Power Coil (Group LsDrop: a newer drop replaces one still waiting; stale once live)
		LsCoil = {
			Sound = "RadioLsCoil",
			Delay = 3.5,
			Group = "LsDrop",
			StaleAfter = { "LsLive" },
			Priority = 1,
			MaxWait = 6,
			Chunks = { { 0.22, "That brute was carrying a power coil." }, { 2.63, "Grab it. The radio tower at the drive-in needs it." } },
			Words = { { 0.22, 2.19 }, { 2.63, 3.21 }, { 3.65, 5.7 } },
			VoiceEnd = 5.7,
		},
		-- round 10 boss (the Boulder) dropped the Battery Pack
		LsBattery = {
			Sound = "RadioLsBattery",
			Delay = 3.5,
			Group = "LsDrop",
			StaleAfter = { "LsLive" },
			Priority = 1,
			MaxWait = 6,
			Chunks = { { 0.22, "The Boulder's down, and there's a battery pack in the rubble." }, { 3.46, "Second part for the tower." } },
			Words = { { 0.22, 1.11 }, { 1.3, 3.01 }, { 3.46, 4.93 } },
			VoiceEnd = 4.93,
		},
		-- round 15 boss (the Swell) dropped the Transmitter Valve
		LsValve = {
			Sound = "RadioLsValve",
			Delay = 3.5,
			Group = "LsDrop",
			StaleAfter = { "LsLive" },
			Priority = 1,
			MaxWait = 6,
			Chunks = { { 0.22, "The Swell's gone. Pull the transmitter valve out of that mess." }, { 4.3, "One more after this." } },
			Words = { { 0.22, 1.19 }, { 1.63, 3.86 }, { 4.3, 5.49 } },
			VoiceEnd = 5.49,
		},
		-- round 20 boss (the Hollow) dropped the Frequency Card
		LsCard = {
			Sound = "RadioLsCard",
			Delay = 3.5,
			Group = "LsDrop",
			StaleAfter = { "LsLive" },
			Priority = 1,
			MaxWait = 6,
			Chunks = { { 0.22, "The Hollow dropped a frequency card. That's the last piece." }, { 4.03, "Get it in the tower!" } },
			Words = { { 0.22, 2.01 }, { 2.45, 3.6 }, { 4.03, 5.01 } },
			VoiceEnd = 5.01,
		},
		-- a part installed in the tower's box (the 4th install plays LsLive instead); Group LsIn: a newer install / LsLive replaces one still waiting
		LsInCoil = {
			Sound = "RadioLsInCoil",
			Delay = 0.8,
			Group = "LsIn",
			Priority = 1,
			MaxWait = 6,
			Chunks = { { 0.22, "Coil's seated. Keep them coming." } },
			Words = { { 0.22, 1.04 }, { 1.47, 2.34 } },
			VoiceEnd = 2.34,
		},
		LsInBattery = {
			Sound = "RadioLsInBattery",
			Delay = 0.8,
			Group = "LsIn",
			Priority = 1,
			MaxWait = 6,
			Chunks = { { 0.22, "Battery's in. Two of four." } },
			Words = { { 0.22, 1.09 }, { 1.52, 2.26 } },
			VoiceEnd = 2.26,
		},
		LsInValve = {
			Sound = "RadioLsInValve",
			Delay = 0.8,
			Group = "LsIn",
			Priority = 1,
			MaxWait = 6,
			Chunks = { { 0.22, "Valve's in. One slot left." } },
			Words = { { 0.22, 1.07 }, { 1.52, 2.54 } },
			VoiceEnd = 2.54,
		},
		LsInCard = {
			Sound = "RadioLsInCard",
			Delay = 0.8,
			Group = "LsIn",
			Priority = 1,
			MaxWait = 6,
			Chunks = { { 0.22, "Card's in. Hold on." } },
			Words = { { 0.22, 0.99 }, { 1.43, 2.04 } },
			VoiceEnd = 2.04,
		},
		-- all four installed: the tower goes live (the activation sequence plays under it)
		LsLive = {
			Sound = "RadioLsLive",
			StaleAfter = { "LsChoice", "LsHeli1", "LsEndless" }, -- (the choice is already out: too late for "live")
			Delay = 0.6,
			Group = "LsIn",
			Priority = 1,
			MaxWait = 6,
			Chunks = { { 0.22, "That's all four... the tower's live!" }, { 2.53, "We hear you loud and clear, Last Stop." } },
			Words = { { 0.22, 1.05 }, { 1.24, 2.1 }, { 2.53, 4.53 } },
			VoiceEnd = 4.53,
		},
		-- the escape / endless choice opens (Services/EndChoice). Must: never dropped, cuts in after the current call
		LsChoice = {
			Sound = "RadioLsChoice",
			StaleAfter = { "LsHeli1", "LsEndless" }, -- (the vote is already done)
			Delay = 0.3,
			Must = true,
			Chunks = { { 0.22, "Evac Command. I can send a bird for you now..." }, { 3.38, "or you hold that ground. Your call." } },
			Words = { { 0.22, 1.22 }, { 1.65, 3.16 }, { 3.38, 4.53 }, { 4.97, 5.57 } },
			VoiceEnd = 5.57,
		},
		-- ENDLESS won the vote
		LsEndless = {
			Sound = "RadioLsEndless",
			Delay = 0.6,
			Must = true,
			Chunks = { { 0.22, "Copy. You're staying." }, { 2.36, "We'll keep the channel open. Give them hell." } },
			Words = { { 0.22, 0.75 }, { 1.18, 1.92 }, { 2.36, 3.77 }, { 4.25, 5.06 } },
			VoiceEnd = 5.06,
		},
		-- ESCAPE won the vote: HELICOPTER INBOUND, 1/5 (Services/EvacHeli says each at its stage: Config/EvacHeli RadioAt; Delay 0)
		LsHeli1 = {
			Sound = "RadioLsHeli1",
			Delay = 0,
			Must = true,
			Chunks = { { 0.22, "Copy, Last Stop. The bird is in the air." }, { 3.57, "Hold that lot till she's down." } },
			Words = { { 0.22, 1.46 }, { 1.9, 3.12 }, { 3.57, 5.05 } },
			VoiceEnd = 5.05,
		},
		-- 2/5: the pilot sees the beacon (Heron One = the helicopter's callsign; voice en-GB-RyanNeural -4Hz, a second man)
		LsHeli2 = {
			Sound = "RadioLsHeli2",
			Delay = 0,
			Must = true,
			Chunks = { { 0.22, "Heron One. I have your beacon," }, { 2.31, "coming in over the drive-in screen." } },
			Words = { { 0.22, 0.83 }, { 1.27, 2.12 }, { 2.31, 3.91 } },
			VoiceEnd = 3.91,
		},
		-- 3/5: hovering over the lot, the ladder drops (the pilot)
		LsHeli3 = {
			Sound = "RadioLsHeli3",
			Delay = 0,
			Must = true,
			Chunks = { { 0.22, "On station. Ladder's down. Climb, climb!" } },
			Words = { { 0.22, 0.86 }, { 1.3, 2.03 }, { 2.5, 2.9 }, { 3.15, 3.63 } },
			VoiceEnd = 3.63,
		},
		-- 4/5: aboard, the link into Map 2: where they are being taken (Blackwell's round-1 call picks it up)
		LsHeli4 = {
			Sound = "RadioLsHeli4",
			Delay = 0,
			Must = true,
			Chunks = { { 0.22, "Evac Command. The city's gone, so we're taking you north," }, { 3.91, "to the quarantine station at Blackwell Asylum." } },
			Words = { { 0.22, 1.22 }, { 1.65, 2.44 }, { 2.63, 3.72 }, { 3.91, 6.17 } },
			VoiceEnd = 6.17,
		},
		-- 5/5: the hook (Map 2 opens with Blackwell's power dead)
		LsHeli5 = {
			Sound = "RadioLsHeli5",
			Delay = 0,
			Must = true,
			Chunks = { { 0.22, "Blackwell was still holding, last we heard." }, { 2.95, "Hang on back there." } },
			Words = { { 0.22, 2.53 }, { 2.95, 3.89 } },
			VoiceEnd = 3.89,
		},
		-- ---------------------------------------------------------------- Map 3 THE LAB (Services/Lab say / RoundPA)
		-- Evac Command: round 1 (UI/RoundIntro, instead of Last Stop's call)
		LabIntro = { Sound = "RadioLabIntro", Chunks = { { 0.22, "Evac Command. You're in the lab under Blackwell." }, { 3.67, "The lift out needs power... start with the coolant cells." } }, Words = { { 0.22, 1.21 }, { 1.61, 3.26 }, { 3.67, 6.46 } }, VoiceEnd = 6.5 },
		-- the lab PA: round 1 start, after the intro (Config/Lab.RoundPA)
		LabNominal = { Sound = "RadioLabNominal", Label = "PA", Delay = 0.8, Chunks = { { 0.22, "Containment nominal. Coolant reserves low." }, { 3.8, "Recover three coolant cells." } }, Words = { { 0.22, 1.45 }, { 1.92, 3.32 }, { 3.8, 5.68 } }, VoiceEnd = 5.72 },
		-- Evac Command: the 3rd coolant cell in the rig
		LabCells = { Sound = "RadioLabCells", Delay = 1.2, Chunks = { { 0.22, "That's three cells in the rig." }, { 2.17, "Throw the backup switch right beside it." } }, Words = { { 0.22, 1.73 }, { 2.17, 4.12 } }, VoiceEnd = 4.16 },
		-- Evac Command: the backup switch thrown
		LabBackup = { Sound = "RadioLabBackup", Delay = 2.0, Chunks = { { 0.22, "Lights are back. The server room door will open for you now." } }, Words = { { 0.22, 1.03 }, { 1.47, 3.67 } }, VoiceEnd = 3.72 },
		-- Evac Command: the Night Guard's access code picked up
		LabCode = { Sound = "RadioLabCode", Delay = 1.0, Chunks = { { 0.22, "That's the guard's access code." }, { 2.17, "Take it to the server terminals and start the uploads." } }, Words = { { 0.22, 1.75 }, { 2.17, 4.76 } }, VoiceEnd = 4.8 },
		-- Evac Command: upload 1/3 done
		LabUpload1 = { Sound = "RadioLabUpload1", Delay = 0.8, Chunks = { { 0.22, "First upload's in. Two terminals to go." } }, Words = { { 0.22, 1.34 }, { 1.79, 3.1 } }, VoiceEnd = 3.15 },
		-- Evac Command: upload 2/3 done
		LabUpload2 = { Sound = "RadioLabUpload2", Delay = 0.8, Chunks = { { 0.22, "Second one's done. One more." } }, Words = { { 0.22, 1.42 }, { 1.88, 2.58 } }, VoiceEnd = 2.62 },
		-- Evac Command: upload 3/3 done
		LabRing = { Sound = "RadioLabRing", Delay = 1.2, Chunks = { { 0.22, "All three uploads are in. Next it wants the reactor rod..." }, { 3.94, "and the Containment Chief is carrying it." } }, Words = { { 0.22, 1.56 }, { 2.0, 3.68 }, { 3.94, 5.75 } }, VoiceEnd = 5.8 },
		-- Evac Command: the Containment Chief dies (the Rod Bay panel goes READY)
		LabRod = { Sound = "RadioLabRod", Delay = 3.0, Chunks = { { 0.22, "The Chief's down." }, { 1.53, "Grab the reactor rod, then open the Rod Bay at its panel." } }, Words = { { 0.22, 1.1 }, { 1.53, 2.76 }, { 2.97, 4.62 } }, VoiceEnd = 4.67 },
		-- Evac Command: the Rod Bay rolled open at its panel
		LabRodOpen = { Sound = "RadioLabRodOpen", Delay = 1.5, Chunks = { { 0.22, "Rod Bay's open. Get that rod up to the crane on the top ring." } }, Words = { { 0.22, 1.18 }, { 1.62, 3.83 } }, VoiceEnd = 3.88 },
		-- the lab PA: the rod loaded at the crane
		LabLower = { Sound = "RadioLabLower", Label = "PA", Delay = 0.8, Chunks = { { 0.22, "Rod lowering. Hold the core until the reactor stabilises." } }, Words = { { 0.22, 1.1 }, { 1.57, 4.22 } }, VoiceEnd = 4.26 },
		-- Evac Command: full power
		LabFull = { Sound = "RadioLabFull", Delay = 2.0, Chunks = { { 0.22, "Full power! The Vault Cell's live..." }, { 2.14, "and something in the big tank just woke up." } }, Words = { { 0.22, 1.01 }, { 1.44, 4.48 } }, VoiceEnd = 4.58 },
		-- Evac Command: the Overgrown dies (the Observatory stair panel goes READY)
		LabObs = { Sound = "RadioLabObs", Delay = 3.0, Chunks = { { 0.22, "The thing from the tank is dead, and the observatory stair unlocked." }, { 4.22, "Open it at its panel." } }, Words = { { 0.22, 1.72 }, { 1.97, 3.79 }, { 4.22, 5.45 } }, VoiceEnd = 5.49 },
		-- Evac Command: the Observatory stair rolled open
		LabObsOpen = { Sound = "RadioLabObsOpen", Delay = 1.5, Chunks = { { 0.22, "You're into the observatory. The Director runs this place..." }, { 3.94, "and he holds the lift keycard." } }, Words = { { 0.22, 1.87 }, { 2.31, 3.76 }, { 3.94, 5.4 } }, VoiceEnd = 5.44 },
		-- the lab PA: the Director rips the reactor cables
		LabCut = { Sound = "RadioLabCut", Label = "PA", Delay = 1.0, Chunks = { { 0.22, "Reactor cables severed. Containment field on backup." } }, Words = { { 0.22, 1.67 }, { 2.13, 3.89 } }, VoiceEnd = 3.93 },
		-- Evac Command: the Director's keycard picked up
		LabKeycard = { Sound = "RadioLabKeycard", Delay = 1.0, Chunks = { { 0.22, "You've got his keycard. But the lift has no power..." }, { 3.01, "the column is draining all of it." } }, Words = { { 0.22, 1.4 }, { 1.83, 4.83 } }, VoiceEnd = 4.87 },
		-- the lab PA: round 19 start
		LabClamp1 = { Sound = "RadioLabClamp1", Label = "PA", Delay = 0.8, Chunks = { { 0.22, "Warning. Restraint failure. Five of six holding." } }, Words = { { 0.22, 0.79 }, { 1.23, 2.45 }, { 2.91, 4.4 } }, VoiceEnd = 4.48 },
		-- the lab PA: round 21 start
		LabReroute = { Sound = "RadioLabReroute", Label = "PA", Delay = 0.8, Chunks = { { 0.22, "Lift power rerouted. Containment priority overridden." } }, Words = { { 0.22, 1.62 }, { 2.09, 4.16 } }, VoiceEnd = 4.23 },
		-- the lab PA: round 22 start
		LabClamp3 = { Sound = "RadioLabClamp3", Label = "PA", Delay = 0.8, Chunks = { { 0.22, "Restraint failure. Three of six holding." } }, Words = { { 0.22, 1.45 }, { 1.94, 3.38 } }, VoiceEnd = 3.45 },
		-- the lab PA: round 23 start
		LabEvacuate = { Sound = "RadioLabEvacuate", Label = "PA", Delay = 0.8, Chunks = { { 0.22, "Containment critical. All personnel, evacuate." } }, Words = { { 0.22, 1.51 }, { 1.98, 2.93 }, { 3.17, 3.96 } }, VoiceEnd = 4.0 },
		-- the lab PA: round 24 start
		LabClamp5 = { Sound = "RadioLabClamp5", Label = "PA", Delay = 0.8, Chunks = { { 0.22, "One restraint holding." } }, Words = { { 0.22, 1.72 } }, VoiceEnd = 1.79 },
		-- the lab PA: round 25 start
		LabBreakout = { Sound = "RadioLabBreakout", Label = "PA", Delay = 0.8, Chunks = { { 0.22, "Containment failure. Subject Zero is loose." } }, Words = { { 0.22, 1.49 }, { 1.97, 3.65 } }, VoiceEnd = 3.7 },
		-- Evac Command: the breakout runs (LabCore.breakout)
		LabFight = { Sound = "RadioLabFight", Delay = 6.0, Chunks = { { 0.22, "It's loose! Shoot the chain anchors on the middle ring..." }, { 3.42, "then drop the rod on it." } }, Words = { { 0.22, 0.9 }, { 1.34, 3.22 }, { 3.42, 4.55 } }, VoiceEnd = 4.59 },
		-- Evac Command: Subject Zero dies
		LabLiftPower = { Sound = "RadioLabLiftPower", Delay = 2.5, Chunks = { { 0.22, "It's down! The lift's got power. Keycard in, and everybody on!" } }, Words = { { 0.22, 0.93 }, { 1.38, 2.57 }, { 3.0, 4.84 } }, VoiceEnd = 4.88 },
		-- the lab PA: a containment breach (r16-24)
		LabBreach = { Sound = "RadioLabBreach", Label = "PA", Delay = 0.8, Chunks = { { 0.22, "Containment breach. Specimen release detected." } }, Words = { { 0.22, 1.38 }, { 1.86, 3.62 } }, VoiceEnd = 3.67 },
		-- Evac Command: round 3 start
		LabAmb3 = { Sound = "RadioLabAmb3", Delay = 6.0, Chunks = { { 0.22, "Hear that heartbeat? It's coming from the core." }, { 3.35, "Don't hang around the glass." } }, Words = { { 0.22, 1.15 }, { 1.6, 2.92 }, { 3.35, 4.7 } }, VoiceEnd = 4.75 },
		-- Evac Command: round 8 start
		LabAmb8 = { Sound = "RadioLabAmb8", Delay = 6.0, Chunks = { { 0.22, "We're watching the lab feed." }, { 2.01, "Whatever's in that column is watching you back." } }, Words = { { 0.22, 1.56 }, { 2.01, 4.11 } }, VoiceEnd = 4.15 },
		-- Evac Command: round 12 start
		LabAmb12 = { Sound = "RadioLabAmb12", Delay = 6.0, Chunks = { { 0.22, "Keep moving." }, { 1.39, "Every round you're down there, containment slips a little more." } }, Words = { { 0.22, 0.95 }, { 1.39, 2.57 }, { 2.76, 4.29 } }, VoiceEnd = 4.34 },
		-- Evac Command: round 17 start
		LabAmb17 = { Sound = "RadioLabAmb17", Delay = 6.0, Chunks = { { 0.22, "Those restraints won't hold forever." }, { 2.57, "When it breaks out, you'll need everything you've got." } }, Words = { { 0.22, 2.13 }, { 2.57, 3.43 }, { 3.63, 4.98 } }, VoiceEnd = 5.02 },
	},
	-- the 3/4 call by the missing piece
	LastBy = { Core = "LastCore", Seal = "LastSeal", Blade = "LastPart", Chip = "LastPart" },
	-- a boss drop's call by the piece
	LootBy = { Blade = "LootBlade", Chip = "LootChip", Core = "LootCore" },
	-- Last Stop: a tower part's drop / install call by the piece; the helicopter sequence in order
	TowerLoot = { Coil = "LsCoil", Battery = "LsBattery", Valve = "LsValve", Card = "LsCard" },
	TowerIn = { Coil = "LsInCoil", Battery = "LsInBattery", Valve = "LsInValve", Card = "LsInCard" },
	Heli = { "LsHeli1", "LsHeli2", "LsHeli3", "LsHeli4", "LsHeli5" },
}

for key, text in require(script.Parent.Lab).PA do
	if not Radio.Lines["Lab" .. key] then
		Radio.Lines["Lab" .. key] = require(script.Parent.Lab).paLine(text)
	end
end

return Radio
