-- Map 2 (Blackwell Asylum) side systems from the design PDF pages 4-5 (user 2026-12-13 "create ... whats needed from map2
-- pdf"): the new zombie types' tuning, the pickups (Patient Files, Adrenaline Syringe, Defibrillator) and the
-- Lights-Out rounds. Only on a map whose Level1 attr Map = "Blackwell"; Last Stop never sees any of it (the syringe +
-- defib are on every map since 2026-12-14: Config/Items).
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

-- Adrenaline Syringe, Defibrillator and the rare kill drops (File odds included) live in Config/Items: every map.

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
	-- Last Stop has the Basic one too until its power is on (user 2026-12-16 "we need the flashlight for map1 aswell now
	-- until power is on", "not so large radius and more smooth": Angle was 46 / 40, one hard-edged cone).
	-- While it's dark the client runs Roblox's Realistic lighting (World/LightsOut setReal; user 2026-12-16 "sloppy a bit
	-- laggy, a bit too bright and doesnt seem much like an actual flashlight": the place's Soft lighting draws lights in
	-- 4-stud blocks, updated late). There: Real.Wide, a cone that casts shadows, + Real.Hot, its bright middle, both at the
	-- gun's muzzle (Out studs ahead), locked to the view. Low quality devices keep Soft and the two lights below.
	Real = { Out = 2.2, Range = 50, Color = Color3.fromRGB(255, 244, 226), Wide = { Brightness = 0.85, Angle = 54 }, Hot = { Brightness = 1.3, Angle = 28 }, ViewLight = 0.4 },
	-- Soft lighting: a faint cone from the eye (Basic / Gear; cones under ~30 deg vanish in this place's lighting, measured)
	-- and the bright pool, a light that rides Back studs short of whatever you aim at (at most Far x Range out), so the
	-- pool stays about the same small size near and far. Fade = s on / off.
	Basic = { Brightness = 3.5, Range = 42, Angle = 34, Color = Color3.fromRGB(226, 232, 255) },
	Gear = { Brightness = 4.5, Range = 60, Angle = 34, Color = Color3.fromRGB(236, 240, 255) },
	Pool = { Back = 8, Far = 0.8, Angle = 38, Range = 24, Gain = 2.4 }, -- Gain x Brightness
	Fade = 0.12,
}

return A
