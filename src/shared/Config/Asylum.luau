-- Map 2 (Blackwell Asylum) side systems from the design PDF pages 4-5 (user 2026-12-13 "create ... whats needed from map2
-- pdf"): the new zombie types' tuning, the pickups (Patient Files, Adrenaline Syringe, Defibrillator) and the
-- Lights-Out rounds. Only on a map whose Level1 attr Map = "Blackwell"; Last Stop never sees any of it.
-- Server: Zombie/Kinds (types), Services/Pickups, Services/LightsOut. Client: World/AsylumFX, World/LightsOut,
-- UI/PatientFile, UI/ItemSlots. Map pieces (vents): Build/BlackwellPickups.
local A = {}

-- ── new zombie types (Config/Zombies.Types holds their health / damage / round; this is how they behave) ──
A.Straitjacket = {
	-- no arms: a headbutt instead of a claw, and a charge: a short wind-up (lean back + shriek), then a straight run
	-- that knocks whoever it hits back (player attrs KnockAt / KnockVec: client World/AsylumFX shoves the root)
	ChargeMin = 9, ChargeMax = 26, -- studs to the target, on the flat, with a clear line
	Cooldown = 6,
	WindUp = 0.55,
	Speed = 30, -- studs/s while charging
	Time = 1.3, -- the longest a charge runs
	Turn = 55, -- deg/s it can still bend toward you
	Width = 2.6, -- side reach of the hit
	DamageMult = 1.3, -- x the type's Damage on a charge hit
	Knock = 48, -- studs/s the hit throws you back (eases off over KnockTime)
	KnockUp = 14,
	KnockTime = 0.35,
	Stagger = 0.9, -- s standing dazed after running into a wall
}

A.Nurse = {
	-- heals the horde round it in pulses (client: a green-white ring off her + a beam to every zombie she heals)
	Every = 2.2, -- s between pulses
	Radius = 22,
	Share = 0.12, -- of each target's max health per pulse
	MaxTargets = 6,
	SyringeDrop = 0.3, -- chance a dead nurse leaves an Adrenaline Syringe (Services/Pickups.dropSyringe)
}

A.VentCrawler = {
	-- drops out of a ceiling vent (Build/BlackwellPickups.VENTS) behind the players: the grate rattles for Rattle s
	-- (the tell), falls, then the crawler drops to the floor in Drop s and comes for you
	Rattle = 1.1,
	Drop = 0.45,
	Land = 0.35, -- crouched on landing before it hunts
	Near = 10, Far = 45, -- studs from the nearest player a vent may be
	Reuse = 8, -- s before the same vent drops another one
}

A.Sleeper = {
	-- lies on a hospital bed (IronBed / Gurney / AutopsyTable / TreatCouch / OperatingTable in an open zone) placed at
	-- round start; wakes on a shot within ShotRadius, any damage, someone within Touch studs, after MaxSleep s, or when
	-- only sleepers are left (after LastAlone s), then sits up, swings off the bed and hunts
	Beds = { "^IronBed", "^Gurney", "^AutopsyTable", "^TreatCouch", "^OperatingTable" },
	ShotRadius = 30,
	Touch = 5,
	MaxSleep = 75,
	LastAlone = 6,
	WakeTime = 1.1,
	Stir = 1, -- s of silence before a quiet wake (not a shot / hit one): the clients hush the world (user pick 2026-12-14)
	-- how many lie in wait at the start of a round: 0 before FromRound, then 1 + 1 per Every rounds (cap Max), +1 in
	-- rounds 16-19 (Late)
	FromRound = 8, Every = 3, Max = 4,
}

-- PDF round table: rounds 16-19 are the hardest: every type spawns (a floor share each) and lights-out comes more often
A.Late = { From = 16, To = 19, MinShare = 0.08 }

-- ── items (page 5) ──
A.Files = {
	-- Patient Files: lore notes on the FileSpot_<n> anchors (Build/BlackwellHooks), all there every match, read with E
	-- (UI/PatientFile). Found ones are saved per player (PlayerData flags "File:<n>"); all of them = the badge.
	BadgeId = 0, -- TODO(user): make the "Blackwell Records" badge on the DAWN universe and put its id here
}

A.Syringe = {
	-- Adrenaline: picked up from a cart / desk / sink, used with KeySyringe (G): Time s of faster legs + harder hits
	Time = 10,
	SpeedMult = 1.25,
	DamageMult = 1.3,
	Carry = 2, -- the most one player holds
	OnMap = 2, -- topped up to this many at match start and every Refill rounds
	Refill = 3,
	-- props it may lie on (Services/Pickups.topSpot keeps only a free, flat, visible top 2-4.3 studs up, nothing on it
	-- or over it, inside a zone). Out 2026-12-13 (user: "found in weird places"): FilingCab (4.8 up, over eye level:
	-- 21 of the old 38 spots), DeskScreen (the glass screen on the front desk), ECTCart (machine top 4.4), ScrubSink
	-- (taps, basin), AutopsyTable (a Sleeper's bed); desks with a tape recorder only get the free half.
	Props = { "^Desk_s", "^FrontDesk", "^InstrTrolley" },
	OpenWeight = 3, -- a spot in a zone the team has open is this many times likelier than one still shut
}

A.Defib = {
	-- Defibrillator: rare, one per player, a one-time SELF-REVIVE: goes off on its own Delay s after you go down
	-- (Services/Survivors.goDown), back up at Health share. One lies on the map from round FromRound (PDF: rounds
	-- 16-19 hand out defibrillators); before that a Chance per round (from EarlyRound) that one turns up.
	Delay = 2.2,
	Health = 0.6,
	FromRound = 16,
	EarlyRound = 8, Chance = 0.2,
	Props = { "^InstrTrolley", "^FrontDesk", "^Desk_s" },
}

A.Drops = {
	-- rare item drops off ordinary zombie kills (user 2026-12-13: "should drop from SOME zombies on kill rare chance").
	-- One roll per kill: Defib, then File, then Syringe share the 0-1 range. Never from a boss, a boss's summons, or
	-- outside Playing; lies where the zombie fell (inside the window if it died tearing at one), gone after Life s.
	-- PerRound = most of that kind dropped in one round, Alive = most dropped ones lying out at once.
	-- ~2% syringe = about 1 per 50 kills (a round-10 wave is ~40 solo, so most waves give one); a file ~1%; a defib
	-- 0.5% and only from FromRound (a free self-revive: kept rare and late, like the PDF's defibs).
	Syringe = { Chance = 0.02, FromRound = 2, PerRound = 2, Alive = 2, Life = 45 },
	File = { Chance = 0.01, FromRound = 3, PerRound = 1, Alive = 1, Life = 60 }, -- the lowest file someone in the match lacks
	Defib = { Chance = 0.005, FromRound = 6, PerRound = 1, Alive = 1, Life = 60 },
}

A.LightsOut = {
	-- a hazard round in near darkness (map lights off, flashlights on). Never round 1 or a boss round. Before power:
	-- Chance from round 2 (pushes players to fix the generator: turning the power on ends it). After power: only the
	-- Late rounds (the generator trips). Never more than Streak rounds in a row.
	Chance = 0.3,
	LateChance = 0.45,
	LatePreChance = 0.6, -- Late rounds with the power still off
	Streak = 2,
	Ambient = Color3.fromRGB(10, 11, 14), -- client: Lighting Ambient / OutdoorAmbient while it lasts
	Fade = 1.2,
}

A.Flashlight = {
	-- the basic flashlight everyone gets during lights-out (client World/LightsOut, toggle KeyFlashlight L). The Gunsmith
	-- flashlight attachment (planned: vault/game.md 2026-12-09) should set player attr FlashlightGear = true: its beam
	-- is the Gear one and works on every round.
	Basic = { Brightness = 6, Range = 42, Angle = 46, Color = Color3.fromRGB(226, 232, 255) },
	Gear = { Brightness = 4.5, Range = 60, Angle = 40, Color = Color3.fromRGB(236, 240, 255) },
}

return A
