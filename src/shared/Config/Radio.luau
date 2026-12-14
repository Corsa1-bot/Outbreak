-- Map 2 (Blackwell) radio script: every Evac Command call of a run, in the order a run meets them (user 2026-12-14:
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
	},
	-- the 3/4 call by the missing piece
	LastBy = { Core = "LastCore", Seal = "LastSeal", Blade = "LastPart", Chip = "LastPart" },
	-- a boss drop's call by the piece
	LootBy = { Blade = "LootBlade", Chip = "LootChip", Core = "LootCore" },
}
