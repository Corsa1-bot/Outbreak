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
return {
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
			Delay = 4.6, -- (was Config/Progress RadioDelay on the client)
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
		-- ---- Map 1 (Last Stop) radio tower ending (Services/RadioTower, Services/EndChoice; Config/RadioTower). Text +
		-- timings written 2026-12-14; the clips are NOT made yet (dawn-voice-lines radio.py + upload): until their
		-- Config/Sounds RadioLs* ids exist the walkie squelch plays under the subtitles. Timings are estimates at
		-- ~2.7 words/s: replace them with radio.py's printed Words / VoiceEnd when the clips are made.
		-- round 5 boss (the Behemoth) dropped the Power Coil
		LsCoil = {
			Sound = "RadioLsCoil",
			Delay = 3.5,
			Chunks = { { 0.22, "That brute was carrying a power coil." }, { 3.21, "Grab it. The radio tower at the drive-in needs it." } },
			Words = { { 0.22, 2.81 }, { 3.21, 7.22 } },
			VoiceEnd = 7.22,
		},
		-- round 10 boss (the Boulder) dropped the Battery Pack
		LsBattery = {
			Sound = "RadioLsBattery",
			Delay = 3.5,
			Chunks = { { 0.22, "The Boulder's down, and there's a battery pack in the rubble." }, { 4.99, "Second part for the tower." } },
			Words = { { 0.22, 4.59 }, { 4.99, 6.85 } },
			VoiceEnd = 6.85,
		},
		-- round 15 boss (the Swell) dropped the Transmitter Valve
		LsValve = {
			Sound = "RadioLsValve",
			Delay = 3.5,
			Chunks = { { 0.22, "The Swell's gone. Pull the transmitter valve out of that mess." }, { 4.99, "One more after this." } },
			Words = { { 0.22, 4.59 }, { 4.99, 6.48 } },
			VoiceEnd = 6.48,
		},
		-- round 20 boss (the Hollow) dropped the Frequency Card
		LsCard = {
			Sound = "RadioLsCard",
			Delay = 3.5,
			Chunks = { { 0.22, "The Hollow dropped a frequency card. That's the last piece." }, { 4.62, "Get it in the tower!" } },
			Words = { { 0.22, 4.22 }, { 4.62, 6.48 } },
			VoiceEnd = 6.48,
		},
		-- a part installed in the tower's box (the 4th install plays LsLive instead)
		LsInCoil = {
			Sound = "RadioLsInCoil",
			Delay = 0.8,
			Chunks = { { 0.22, "Coil's seated. Keep them coming." } },
			Words = { { 0.22, 2.37 } },
			VoiceEnd = 2.37,
		},
		LsInBattery = {
			Sound = "RadioLsInBattery",
			Delay = 0.8,
			Chunks = { { 0.22, "Battery's in. Two of four." } },
			Words = { { 0.22, 2.37 } },
			VoiceEnd = 2.37,
		},
		LsInValve = {
			Sound = "RadioLsInValve",
			Delay = 0.8,
			Chunks = { { 0.22, "Valve's in. One slot left." } },
			Words = { { 0.22, 2.37 } },
			VoiceEnd = 2.37,
		},
		LsInCard = {
			Sound = "RadioLsInCard",
			Delay = 0.8,
			Chunks = { { 0.22, "Card's in. Hold on." } },
			Words = { { 0.22, 1.9 } },
			VoiceEnd = 1.9,
		},
		-- all four installed: the tower goes live (the activation sequence plays under it)
		LsLive = {
			Sound = "RadioLsLive",
			Delay = 0.6,
			Chunks = { { 0.22, "That's all four... the tower's live!" }, { 4.04, "We hear you loud and clear, Last Stop." } },
			Words = { { 0.22, 3.64 }, { 4.04, 7.31 } },
			VoiceEnd = 7.31,
		},
		-- the escape / endless choice opens (Services/EndChoice)
		LsChoice = {
			Sound = "RadioLsChoice",
			Delay = 0.3,
			Chunks = { { 0.22, "Evac Command. I can send a bird for you now..." }, { 5.52, "or you hold that ground. Your call." } },
			Words = { { 0.22, 5.12 }, { 5.52, 8.42 } },
			VoiceEnd = 8.42,
		},
		-- ENDLESS won the vote
		LsEndless = {
			Sound = "RadioLsEndless",
			Delay = 0.6,
			Chunks = { { 0.22, "Copy. You're staying." }, { 2.03, "We'll keep the channel open. Give them hell." } },
			Words = { { 0.22, 1.63 }, { 2.03, 5.29 } },
			VoiceEnd = 5.29,
		},
		-- ESCAPE won the vote: HELICOPTER INBOUND, 1/5 (Delays chain the five back to back, ~31 s = Config/RadioTower EscapeHold)
		LsHeli1 = {
			Sound = "RadioLsHeli1",
			Delay = 0.6,
			Chunks = { { 0.22, "Copy, Last Stop. The bird is in the air." }, { 4.55, "Hold that lot till she's down." } },
			Words = { { 0.22, 4.15 }, { 4.55, 6.78 } },
			VoiceEnd = 6.78,
		},
		-- 2/5: the pilot sees the beacon (Heron One = the helicopter's callsign)
		LsHeli2 = {
			Sound = "RadioLsHeli2",
			Delay = 8.5,
			Chunks = { { 0.22, "Heron One. I have your beacon," }, { 3.14, "coming in over the drive-in screen." } },
			Words = { { 0.22, 2.74 }, { 3.14, 5.36 } },
			VoiceEnd = 5.36,
		},
		-- 3/5: hovering over the lot, the ladder drops
		LsHeli3 = {
			Sound = "RadioLsHeli3",
			Delay = 14.6,
			Chunks = { { 0.22, "On station. Ladder's down. Climb, climb!" } },
			Words = { { 0.22, 3.34 } },
			VoiceEnd = 3.34,
		},
		-- 4/5: aboard, the link into Map 2: where they are being taken (Blackwell's round-1 call picks it up)
		LsHeli4 = {
			Sound = "RadioLsHeli4",
			Delay = 18.6,
			Chunks = { { 0.22, "Evac Command. The city's gone, so we're taking you north," }, { 4.92, "to the quarantine station at Blackwell Asylum." } },
			Words = { { 0.22, 4.52 }, { 4.92, 7.52 } },
			VoiceEnd = 7.52,
		},
		-- 5/5: the hook (Map 2 opens with Blackwell's power dead)
		LsHeli5 = {
			Sound = "RadioLsHeli5",
			Delay = 26.6,
			Chunks = { { 0.22, "Blackwell was still holding, last we heard." }, { 3.51, "Hang on back there." } },
			Words = { { 0.22, 3.11 }, { 3.51, 4.99 } },
			VoiceEnd = 4.99,
		},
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
