-- Boss rounds: every `Every` rounds a Behemoth leads the horde. Tier = round / Every (1 at round 5, 2 at 10...).
local Boss = {}

Boss.Every = 5
Boss.Name = "BEHEMOTH"
Boss.Titles = { "THE BEHEMOTH", "BEHEMOTH, REBORN", "BEHEMOTH, UNCHAINED" } -- tier 4+ keeps the last one

-- Health = Base x Grow^(tier-1) x (1 + PerPlayer x (players-1)).
-- 2026-11-25 (user: needs more HP): 2800 -> 8500. Body damage per second at level I: Hornet ~340, Grinder ~500, Brigand ~560,
-- Arc Coil 3600 a shot; so ~20 s of steady fire from a wall gun, weak spot hits are x6. Pistol: weak spot 180, head 60, body 38.
-- 2026-11-25 (user, with the charge out): -15 %
-- 2026-12-04 (user: "when on duo+ the boss health needs to increase as well"): PerPlayer 0.75 -> 1, so a squad of n
-- faces n x the solo health (duo x2, trio x3, quad x4; was x1.75 / x2.5 / x3.25): each player has the same share to chew.
Boss.Health = { Base = 7225, Grow = 1.8, PerPlayer = 1 }
Boss.CardTime = 4 -- BOSS ROUND title card before he comes in
Boss.HordeMult = 0.45 -- normal zombies that come with him (x the round's count)

Boss.Speed = { Walk = 10, Run = 16 } -- runs once a target is beyond RunFrom studs (and always when enraged)
Boss.RunFrom = 20
Boss.Commit = 4 -- seconds he sticks with a target before looking for a nearer one
Boss.Circle = { From = 14, To = 26, Offset = 6, Flip = 1.8 } -- between attacks he prowls round you instead of standing
-- the charge: paws the ground (a lane shows where), then a straight run; a wall at the end dazes him (your opening)
-- Off (user 2026-11-25: kept for something else later)
Boss.Charge = { On = false, Every = 8, EnragedEvery = 5, Min = 12, Max = 60, WindUp = 0.85, Speed = 34, Time = 1.6, Turn = 40, Damage = 60, Width = 5, Stun = 1.8 }
Boss.EnrageAt = 0.4 -- health fraction: roar, +25% speed, slams come faster
Boss.EnrageSpeed = 1.25

-- Damage is x (1 + 0.25 x (tier-1)).
-- (user 2026-12-02: "bosses need a bigger hit radius, can hit you from further away") Range 9 -> 13, a wider arc
Boss.Smash = { Damage = 70, Range = 13, Cone = 0.15, Cooldown = 1.6, WindUp = 0.85, Length = 1.7, ReachUp = 10 }
-- THE SWEEP (user 2026-12-14): the Map 2 round 10-20 bosses (+ Swell, Hollow pending the user) no longer slam down or leap; their melee is a sweep
-- across with the free arm (BossPose Sweep, 1.6 s: the arm crosses dead ahead at 0.8; Zombie/Boss sweep hits whatever
-- the arm itself passes through). Range = he starts it within this (the arm reaches ~9-11 studs x his Scale); Close =
-- studs from his root a player under the arm still counts; Damage nil = his Smash.Damage; Stagger = a short slow.
-- Rush (Patient pounce): dashes along the floor from RushAt for RushTime s, then sweeps.
Boss.Sweep = { On = false, Range = 9.5, Cooldown = 1.9, Close = 4.5, Stagger = { Time = 0.9, Slow = 0.55, DamageMult = 1.1, Power = 0.45 },
	RushAt = 0.15, RushTime = 0.45 }
-- Enraging (user 2026-12-14: "players were killing it during the transition"): from the moment his health crosses the
-- enrage mark (or a Warden phase mark) until his roar is over, player damage to him x Mult (Zombie/Damage); normal
-- again once he is enraged
Boss.Enraging = { Mult = 0.25 }
Boss.Slam = {
	On = true, -- false = never leaps (the round 10-20 bosses: the Sweep instead)
	Every = 5, -- seconds between slams, if someone is within Trigger
	EnragedEvery = 3.5,
	Trigger = 24,
	MinRange = 0, -- also slams on top of you if you hug him
	Lead = 0.55, -- aims this many seconds ahead of where you are running
	Crouch = 0.6, -- telegraph before take-off
	Air = 0.85,
	Land = 0.9, -- recovery after landing (he is open here)
	Radius = 16, -- damage falls off to 0 at the edge
	Damage = 45,
	ConcussRadius = 26,
	ConcussTime = 3.5,
}
Boss.Roar = 2.2
-- Footfalls (user 2026-12-02: "add steps for each boss, make them heavy"): Sound = the deep thump, Layer = the material on
-- top (Config/Sounds), Kick = camera kick scale up close, Dust = dust puffs. Played on each foot plant (Modules/BossPose).
Boss.Step = { Sound = "BossStep", Layer = "BossStepBody", Kick = 1, Dust = 4 }
-- The sky while he is up (client Boss/Weather): none | quake | acid | blood (user 2026-12-02)
Boss.Weather = "none"
Boss.HitReactEvery = 0.2 -- flinch each time this fraction of health goes
Boss.WeakFlinch = 5 -- seconds between weak-spot flinches (1.5 kept him frozen)
-- Core / weak spot = HeadMult x WeakMult (x the gun's head share). 2026-12-04 (user: "core damage is too much against
-- bosses"): WeakMult 3 -> 2.5 (core x6 -> x5), headshot upgrades (Executioner +0.75 a stack, the Deadeye card +8) add
-- only HeadAddShare of themselves on a boss (Deadeye alone made the core x30), and the core never passes WeakCap
-- before the skill tree's boss-only Deadeye (x1.5). Worst case was ~x67 a hit, now x8 x 1.5 = x12 at most (x gun head).
Boss.WeakMult = 2.5 -- on top of the head multiplier: the WeakSpot growth and every boss's glowing core (Zombie/Damage)
Boss.HeadMult = 2 -- his head is huge, so plain head hits count less than a zombie's x4
Boss.HeadAddShare = 0.25
Boss.WeakCap = 8
Boss.Points = { Kill = 1000, Hit = 10, Weak = 20 }
Boss.Drop = "Legendary" -- guaranteed boost rarity on kill (plus a power-up)

-- 2026-11-26 (user): a boss per 5 rounds up to 20. Kinds override the Behemoth's numbers above (nested tables merge).
-- Models: Boulder / Bloat / Abom are Blender meshes on the Behemoth's rig (maps/LastStop/ls_bosses -> Build/Remodel
-- -> ReplicatedStorage.BossMeshes), so they share its animation set (Modules/BossPose: + Spit, Slash).
-- 2026-11-26 (user: "round 20 boss isn't in"): round 20 opened with a Behemoth (its card + model) and the Hollow only came
-- after it fell, so it read as round 5 again. The Hollow now IS the round-20 boss.
Boss.Order = { "Behemoth", "Boulder", "Bloat", "Abom" } -- by tier (round / 5); past the list: the last entry
Boss.Kinds = {
	-- Growl = his own breathing loop, Fx = the client's living-body effects module (Boss/Brutes: user 2026-12-14 "improve
	-- the map 1 bosses' ... sound, and their VFX ... to the quality now on map 2")
	Behemoth = { RoarSfx = "BehemothRoar", Growl = "BehemothGrowl", Fx = "Brutes" }, -- (each boss its own roar, Config/Sounds; BossRoar = the player's scream)
	-- round 10: a brute grown into a rock crust. Very tough, slow, and it charges you down (the charge was kept for this)
	Boulder = {
		Titles = { "THE BOULDER" }, HealthMult = 1.8, Scale = 1.15, RoarSfx = "BoulderRoar", Growl = "BoulderGrowl", Fx = "Brutes",
		-- rock grinding under each step; near him the screen shakes and dust sifts down (Weather quake)
		Step = { Sound = "BossStepBoulder", Layer = "BossStepRock", Kick = 1.5, Dust = 7 }, Weather = "quake",
		Speed = { Walk = 7, Run = 11 }, RunFrom = 26,
		-- Stagger (user 2026-11-26): a player he runs down is stunned: Slow x walk speed for Time s (easing back over the
		-- last third) and takes DamageMult x every hit meanwhile, so the zombies around finish the job
		Charge = { On = true, Every = 6, EnragedEvery = 4, Min = 10, Max = 55, WindUp = 1.0, Speed = 32, Time = 1.8, Turn = 35, Damage = 60, Width = 5.5, Stun = 2.2,
			Stagger = { Time = 3, Slow = 0.2, DamageMult = 1.75 } },
		-- keeps his own leap + smash (user 2026-12-14: "i still want it to jump and smash with its normal ability")
		Slam = { Every = 9, EnragedEvery = 7 },
		Smash = { Damage = 85 },
	},
	-- round 15: a gut too big for its body. Lobs acid: a direct hit melts you for a few seconds, the splash leaves a puddle
	-- 2026-11-26 (user): too accurate + too tough. Slower glob (dodgeable), weak lead, a range-scaled miss, a tighter direct
	-- hit; health x1.0 -> x0.75
	Bloat = {
		Titles = { "THE SWELL" }, HealthMult = 0.75, Scale = 1.2, RoarSfx = "SwellRoar", Growl = "SwellGrowl", Fx = "Brutes",
		-- a wet slap on each heavy step; a thin acid rain while it lives
		Step = { Sound = "BossStepSwell", Layer = "BossStepWet", Kick = 1.2, Dust = 3 }, Weather = "acid",
		Speed = { Walk = 6, Run = 9 }, RunFrom = 30,
		Spit = { On = true, Color = "Bile", Every = 3.6, EnragedEvery = 2.6, Min = 9, Max = 75, Release = 0.62, Speed = 42, Lob = 0.24,
			LeadShare = 0.3, Miss = 5, Damage = 30, Splash = 4.5, Melt = { Time = 3, Dps = 12 }, Puddle = { Radius = 5.5, Time = 6, Dps = 18 } },
		-- his own sweep (user 2026-12-14 "customise it to fit them"): BossPose SweepSwell, a slow gut-driven open-hand slap
		-- (2.0 s); bile flung off the hand, a wet slap; Look = the client's trail colours + sounds (Boss/Sweep)
		Slam = { On = false }, Sweep = { On = true, Range = 10, Cooldown = 2.4, Damage = 75,
			Look = { Core = Color3.fromRGB(226, 255, 150), Body = Color3.fromRGB(128, 206, 46), Haze = Color3.fromRGB(70, 92, 36),
				Breath = { "SwellGurgle", 1.1 }, Whoosh = { "MeleeWhooshHeavy", 0.55 }, Hit = { "WetPull", 0.7 }, Extra = "bile" } },
		-- user 2026-11-26: it dies in a toxic cloud that swells slowly and is gone after 10 s (Services/Gas)
		DeathCloud = { Radius0 = 7, Radius = 20, Grow = 6, Time = 10, Dps = 8 },
	},
	-- round 20 (original design): runs you down and slashes with bone scythes. 2026-11-26 (user): a NECROMANCER now, no
	-- acid: raises a ring of skeletons round itself and roars (damage + slow + a screen hit on whoever it reaches).
	-- Health 0.9 -> 0.8: the skeletons soak fire meanwhile.
	Abom = {
		Titles = { "THE HOLLOW" }, HealthMult = 0.8, Scale = 1.1, RoarSfx = "HollowRoar", Growl = "HollowGrowl", Fx = "Brutes",
		-- quicker, harder steps with a gritty crack; purple moon, lightning and red rain while it lives
		Step = { Sound = "BossStepHollow", Layer = "BossStepBone", Kick = 0.8, Dust = 3 }, Weather = "blood",
		Speed = { Walk = 13, Run = 21 }, RunFrom = 10,
		Smash = { Anim = "Slash", Damage = 60, Range = 13, Cone = 0.15, Cooldown = 1.0, WindUp = 0.45, Length = 1.0 },
		Spit = { On = false },
		-- arms up, scythes driven into the ground at Release; the skeletons claw up out of it over Rise s. Never more than
		-- MaxAlive of its skeletons standing; they fall apart when it dies. The first raise comes early.
		Summon = { On = true, Kind = "Skeleton", Every = 14, EnragedEvery = 10, Count = 3, EnragedCount = 5, MaxAlive = 8,
			Radius = { 7, 11 }, Release = 1.15, Rise = 1.6, Depth = 5 },
		-- the roar: drawn-in breath, then a blast at Release. Anyone within Range it can see takes Damage (down to half at
		-- the edge) and is slowed to Slow x for Time s (Concussion's stun path: blur, ringing ears, legs easing back)
		-- Hold (user 2026-12-01): she stands still screaming this long after the blast, the breath and ripples pouring out,
		-- turning toward her target by only TurnRate deg/s; every Pulse s the scream re-stuns whoever is still in Range
		-- (Damage lands once, at the blast)
		Howl = { On = true, Every = 11, EnragedEvery = 8, Max = 26, Release = 0.75, Range = 30, Damage = 22, Slow = 0.45, Time = 2.6,
			StunDelay = 0.25, StunPower = 0.45, Hold = 5, TurnRate = 8, Pulse = 1,
			-- Lead (scream v2, user 2026-12-13 "scream needs work"): 0.9 s more in-breath (lights dim + suck in, air pulled
			-- toward her, FOV draws in) so the blast has a build-up to release
			Lead = 0.9 },
		-- its own sweep: BossPose SweepHollow, a fast backhand REAP with the right scythe after a short lunge along the floor
		-- (Lunge studs, sliding RushAt -> + RushTime: lands on the clip's foot plant 0.42); a void slit + violet motes
		Slam = { On = false }, Sweep = { On = true, Range = 12.5, Cooldown = 1.7, Lunge = 6, RushAt = 0.12, RushTime = 0.3,
			Look = { Core = Color3.fromRGB(246, 226, 255), Body = Color3.fromRGB(172, 84, 255), Haze = Color3.fromRGB(44, 18, 66),
				Breath = { "HollowInhale", 1.35 }, Whoosh = { "MeleeWhooshBlade", 0.72 }, Hit = { "TsukiSlice", 0.7 }, Extra = "void" } },
	},
}
-- Map 3 r25: the core giant's boss bar only (Services/LabCore runs the fight itself, never Zombie/Boss)
Boss.Kinds.SubjectZero = { Titles = { "SUBJECT ZERO" }, EnrageAt = -1, Marks = { 0.66, 0.33 }, PhaseNames = { "CHAINED", "FREE", "THE CLIMB" } }

-- Map 2 (Blackwell) bosses (Config/BossBlackwell): their kinds join Kinds, their order is picked on that map
local Blackwell = require(script.Parent.BossBlackwell)
for name, kind in Blackwell.Kinds do
	Boss.Kinds[name] = kind
end
-- Map 3 (The Lab) bosses (Config/BossLab: Map 2 stand-ins with their own names + drops, and the r25 core giant)
local Lab = require(script.Parent.BossLab)
for name, kind in Lab.Kinds do
	Boss.Kinds[name] = kind
end
Boss.MapOrder = { Blackwell = Blackwell.Order, Lab = Lab.Order }

local function merge(base, over)
	local out = {}
	for k, v in base do
		out[k] = v
	end
	for k, v in over do
		out[k] = (type(v) == "table" and type(base[k]) == "table" and #v == 0) and merge(base[k], v) or v
	end
	return out
end

-- the merged numbers for one kind (Behemoth = the plain table)
function Boss.kind(name: string)
	return merge(Boss, Boss.Kinds[name] or {})
end

-- the map being played (Level1 attr Map: "Blackwell" | "Lab"; nil = Last Stop). Server and clients read the same attr.
function Boss.map(): string?
	local map = workspace:FindFirstChild("Map")
	local level = map and map:FindFirstChild("Level1")
	return level and level:GetAttribute("Map") or nil
end

-- the kinds a round's boss fight brings, in order (the next one comes when the one before falls). Each map has its own
-- order (MapOrder; Last Stop = Order)
function Boss.lineup(tier: number, map: string?): { string }
	local order = Boss.MapOrder[map or Boss.map() or ""] or Boss.Order
	local pick = order[math.min(tier, #order)]
	return type(pick) == "table" and pick or { pick }
end

return Boss
