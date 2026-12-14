-- Side items on EVERY map (Map 2's PDF page 5, on Last Stop too since user 2026-12-14: "our defibrilitator and syringe
-- drops need to be in map1 its very good"): the Adrenaline Syringe and the Defibrillator, lying out on props and as
-- rare kill drops. Server Services/Pickups, client UI/ItemSlots + World/ItemGlow + World/AsylumFX, Combat/Movement
-- (speed), Zombie/Damage (hits), Services/Survivors (self-revive). Blackwell-only extras (Patient Files, the Nurse's
-- syringe, tapes) stay in Config/Asylum.
-- Props = Model name patterns per map (Level1 attr Map; Last Stop has none = "LastStop"), found by name so hand-moved
-- props keep theirs. Services/Pickups.topSpot keeps only a free, flat, visible top 2-4.3 studs over the floor, nothing
-- on or over it, inside a zone; a map with no list gets no lying-out items (kill drops still work).
local I = {}

I.Syringe = {
	-- Adrenaline: picked up from a desk / counter / bench, used with KeySyringe (G): Time s of faster legs + harder hits
	Time = 10,
	SpeedMult = 1.25,
	DamageMult = 1.3,
	Carry = 2, -- the most one player holds
	OnMap = 2, -- topped up to this many at match start and every Refill rounds
	Refill = 3,
	OpenWeight = 3, -- a spot in a zone the team has open is this many times likelier than one still shut
	Props = {
		-- Out 2026-12-13 (user: "found in weird places"): FilingCab (4.8 up, over eye level), DeskScreen (the front
		-- desk's glass screen), ECTCart (machine top 4.4), ScrubSink (taps, basin), AutopsyTable (a Sleeper's bed);
		-- desks with a tape recorder only get the free half.
		Blackwell = { "^Desk_s", "^FrontDesk", "^InstrTrolley" },
		-- Last Stop (user 2026-12-14): diner counter / back counter / booth tables / cable-spool table, the shop's
		-- cigarette counter, the garage tool chest + compressor, oil drums, flat car hoods (cars outside every zone -
		-- street, roadside - drop out on their own), the laundry washers + cart, pool deck tables, the drive-in picnic
		-- table + concession. Not: Coffee counter (4.3 up = eye height, and its cups' hull read as a top: a syringe
		-- floated over them), LootCooler / LootGondola (hull hits inside), Gunsmith / Worktop (the station), Shelving
		-- (over eye level), tyre stacks (the hole), sawhorses, sandbags, boarded windows. The bunker has no flat-topped
		-- prop yet, the shop only the cigarette counter (shop counters stand 4.1-4.4, eye height is 4.3).
		LastStop = { "^DinerCounter", "^Backbar", "^Booth_", "^Spool_", "^CigWall_", "^ToolChest", "^Compressor", "^Drum_",
			"^CarB_", "^Washer_", "^LaundryCart", "^DeckTable", "^Picnic_", "^Concession_" },
	},
}

I.Defib = {
	-- Defibrillator: rare, one per player, a one-time SELF-REVIVE: goes off on its own Delay s after you go down
	-- (Services/Survivors.goDown), back up at Health share. One lies on the map from round FromRound (PDF: rounds
	-- 16-19 hand out defibrillators); before that a Chance per round (from EarlyRound) that one turns up.
	Delay = 2.2,
	Health = 0.6,
	FromRound = 16,
	EarlyRound = 8, Chance = 0.2,
	Props = {
		Blackwell = { "^InstrTrolley", "^FrontDesk", "^Desk_s" },
		LastStop = { "^DinerCounter", "^Backbar", "^Booth_", "^ToolChest", "^Washer_", "^DeckTable", "^Picnic_" },
	},
}

-- How Services/Pickups.topSpot reads each map's props. Top = studs over the floor a top may sit (min, max: seen from
-- standing). Hidden = the map's kit props are drawn by CanQuery-false meshes and collided by invisible boxes (Last
-- Stop: CarBox, DinerBox...): rays can't see the meshes, so a prop's own hidden meshes are made queryable for the
-- moment it is tested (restored at once), and the invisible prop boxes count as "something in the way" for every
-- item spot (kill drops too). Hidden meshes answer with their collision hull: only list props whose top is one flat
-- piece (counter, table, hood, washer lid), checked by a capture. Last Stop's first-person eye is 4.3 over the floor:
-- Top stops at 4.0 there.
I.Spots = {
	Blackwell = { Top = { 2, 4.3 } },
	LastStop = { Top = { 2, 4.0 }, Hidden = true },
}

I.Drops = {
	-- rare item drops off ordinary zombie kills (user 2026-12-13: "should drop from SOME zombies on kill rare chance").
	-- One roll per kill: Defib, then File, then Syringe share the 0-1 range (File = a Patient File, Blackwell only: on
	-- other maps that slice drops nothing, so syringe/defib odds are the same everywhere). Never from a boss, a boss's
	-- summons, or outside Playing; lies where the zombie fell, gone after Life s.
	-- PerRound = most of that kind dropped in one round, Alive = most dropped ones lying out at once.
	-- ~2% syringe = about 1 per 50 kills (a round-10 wave is ~40 solo, so most waves give one); a file ~1%; a defib
	-- 0.5% and only from FromRound (a free self-revive: kept rare and late, like the PDF's defibs).
	Syringe = { Chance = 0.02, FromRound = 2, PerRound = 2, Alive = 2, Life = 45 },
	File = { Chance = 0.01, FromRound = 3, PerRound = 1, Alive = 1, Life = 60 }, -- the lowest file someone in the match lacks
	Defib = { Chance = 0.005, FromRound = 6, PerRound = 1, Alive = 1, Life = 60 },
}

return I
