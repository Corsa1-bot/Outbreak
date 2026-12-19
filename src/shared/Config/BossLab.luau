-- Map 3 (The Lab) bosses, one per 5 rounds (assets/design/Map3/PLAN.md decision 1): THE NIGHT GUARD (5, drops the
-- Access Code), THE CONTAINMENT CHIEF (10, out of the Rod Bay, drops the Reactor Rod), THE OVERGROWN (15, bursts from the
-- biggest tank, opens the Observatory stair), THE DIRECTOR (20, his last phase rips the reactor cables; drops the
-- Keycard), SUBJECT ZERO (25, the core giant: Services/LabCore's breakout, S3). Config/Boss merges these into Boss.Kinds
-- and picks them on Level1 attr Map = "Lab" (Boss.MapOrder.Lab).
-- The Night Guard runs a Map 2 boss's brain (the Orderly's: Config/BossBlackwell, same timings + damage) in its OWN look;
-- rounds 10-20 run their own brains (below). Looks: Claude Design kits assets/design/Map3Bosses/lab-*-kit.js -> Build/
-- LabBossKit (ModelKey), each its own BossPose STYLE.
-- Health = Config/Boss.Health by tier x HealthMult.
local Blackwell = require(script.Parent.BossBlackwell)

local K = {}

local function from(base: string, over: { [string]: any })
	local k = table.clone(Blackwell.Kinds[base])
	for key, v in over do
		k[key] = v
	end
	k.As = base -- (the Map 2 boss it stands in as)
	return k
end

-- ROUND 5: the facility's night guard: riot armour, a torch in his left fist, a telescoping shock baton in his right.
-- The Orderly's brain: the throw is his BATON (Throw.Prop: he keeps it in his fist, throws a copy, one-handed clip
-- ThrowBaton; the torch beam sweeps the lane and locks on), then the lunge. Hit box + flight height for a baton.
local guardThrow = table.clone(Blackwell.Kinds.Orderly.Throw)
guardThrow.Prop, guardThrow.Clip, guardThrow.Half, guardThrow.Height = "Baton", "ThrowBaton", Vector3.new(1.6, 1.6, 2.2), 3.2
K.NightGuard = from("Orderly", {
	Titles = { "THE NIGHT GUARD" }, HealthMult = 1.2, Light = Color3.fromRGB(150, 200, 255), ModelKey = "NightGuardBoss", Throw = guardThrow,
})

-- ROUNDS 10 / 15 / 20 run their OWN brains (user 2026-12-19: "the others have such low quality copied abilities, change
-- it up for the other 3 bosses"): design + timelines assets/design/Map3/BOSS_ABILITIES.md; server Zombie/Bosses/<Module>,
-- client Boss/<Module>; clips + STYLEs Modules/BossPose. Damage numbers are x the tier (Zombie/Boss hit: r10 x1.25,
-- r15 x1.5, r20 x1.75). Dev: workspace attr DevBossAbility = "<Module>:<Ability>".

-- ROUND 10: THE CONTAINMENT CHIEF, keeper of the Rod Bay: inflated hazmat command suit, a cattle prod in his right fist,
-- the air pack on his back. He CONTAINS you: a pylon cell round one player, decon foam that sets into ridges, an air
-- blast off the pack when you hug him; at half health the pack ruptures (P2: faster cells, a V of foam).
K.ContainmentChief = {
	Module = "Chief", ModelKey = "ContainmentChiefBoss", Stand = "Bloat",
	Titles = { "THE CONTAINMENT CHIEF" }, HealthMult = 1.4, Scale = 1.05, Light = Color3.fromRGB(255, 190, 110),
	Step = { Sound = "DoctorStep", Layer = "StepGear", Kick = 0.9, Dust = 2 }, Weather = "none",
	Music = "BossMusicDoctor", Growl = "DoctorMutter", RoarSfx = "DoctorRoar",
	Speed = { Walk = 9, Run = 14 }, RunFrom = 24,
	Circle = { From = 14, To = 28, Offset = 7, Flip = 2 },
	Spit = { On = false },
	EnrageAt = -1, Marks = { 0.5 }, PhaseNames = { "", "RUPTURED" },
	Smash = { Anim = "Slash", Damage = 55, Range = 12, Cone = 0.2, Cooldown = 1.2, WindUp = 0.45, Length = 1.0 },
	Slam = { On = false }, Sweep = { On = true },
	-- CONTAINMENT CELL: Throw = s into ChiefDeploy the pylons leave his left hand (BossPose.ChiefThrow), Fly = their arc,
	-- Charge = the field charging on the floor (P2: ChargeP2), then it SEALS: player walls between the pylons for Hold s,
	-- TickDamage every Tick s inside, Purge at the end. Radius = pylons round you (walls clip it, >= 2.2). Hits = shots
	-- on ONE pylon to break the whole cell. Dodge: 1.4 s after the pylons land to walk 6.5 studs (0.4 s at 16/s).
	Cell = { Every = 14, EveryP2 = 11, First = 5, Min = 6, Max = 55, Throw = 0.95, Fly = 0.45, Charge = 1.4, ChargeP2 = 1.0,
		Radius = 6.5, Height = 10, Hold = 6, Tick = 1.5, TickDamage = 5, Purge = 28, Hits = 4 },
	-- DECON FOAM: Aim = the lane follows his aim (ChiefSpray), then locks; Spray = the stream runs the lane out; each stretch
	-- is Wet s then SETS: in it = Damage + legs stuck Root s (RootSlow x walk); the set foam stands RidgeHeight for Ridge s
	-- (players only: jump it, bullets pass). P2: two lanes SpreadP2 deg apart.
	Foam = { Every = 9, EveryP2 = 7, First = 2.5, Min = 5, Max = 42, Aim = 0.75, Spray = 0.9, Length = 34, Width = 5, Wet = 1.1,
		Damage = 16, Root = 1.6, RootSlow = 0.06, Ridge = 7, RidgeHeight = 2.6, SpreadP2 = 24 },
	-- DECOMPRESSION: only when someone has stood within Near of him for Hug s; WindUp = the valves' scream (ChiefVent:
	-- the blast at BossPose.ChiefVentHit), then everyone within Radius he can see: Damage (DamageClose within Close) and
	-- shoved Push away + Lift up
	Vent = { Every = 8, EveryP2 = 6, First = 4, Near = 10, Hug = 1.2, WindUp = 1.0, Radius = 18, Close = 8, Damage = 16, DamageClose = 24,
		Push = 58, Lift = 16 },
	-- P2 RUPTURE (Marks[1]): the left tank bursts, he staggers Stun s (his damage taken is cut until it ends: Boss.Enraging)
	Rupture = { Stun = 2.4 },
}

-- ROUND 15: THE OVERGROWN, the spore specimen grown too big for the biggest tank: wet skin over the spore heart, snapped
-- feeding tubes, a fungal club arm. It GROWS: under the floor (burrow + erupt), in the pods it lobs (shoot them before
-- they ripen), in the web it feeds through (interrupt it). At half health it BLOOMS.
K.Overgrown = {
	Module = "Overgrown", ModelKey = "OvergrownBoss", Stand = "Abom",
	Titles = { "THE OVERGROWN" }, HealthMult = 1.25, Scale = 1.05, Light = Color3.fromRGB(190, 255, 120),
	Step = { Sound = "PatientStep", Layer = "BossStepWet", Kick = 0.9, Dust = 2 }, Weather = "none",
	Music = "BossMusicPatient", Growl = "PatientBreath", RoarSfx = "PatientRoar",
	Speed = { Walk = 8, Run = 15 }, RunFrom = 18,
	Spit = { On = false }, Summon = { On = false }, Howl = { On = false },
	EnrageAt = -1, Marks = { 0.5 }, PhaseNames = { "", "BLOOM" },
	Smash = { Anim = "Slash", Damage = 60, Range = 12, Cone = 0.15, Cooldown = 1.1, WindUp = 0.4, Length = 1.0 },
	Slam = { On = false }, Sweep = { On = true, Range = 10.5 },
	-- BURROW: Sink = the club into the floor and down (BossPose Burrow); under it runs at Speed (P2 SpeedP2) after its
	-- target for Track s (or until on them), then LOCKS (the ring shows Lock s) and erupts: Damage + thrown up (Launch)
	-- inside Radius. Depth = studs under the floor while hidden. P2: Spikes along the mound's trail, Spike damage,
	-- SpikeDelay s after the mound passed.
	Burrow = { Every = 13, EveryP2 = 10, First = 6, Min = 10, Max = 60, Sink = 0.9, Speed = 17, SpeedP2 = 21, Track = 2.4, Lock = 0.85,
		Radius = 7, Damage = 38, Launch = 42, Rise = 0.4, Depth = 11, SpikeEvery = 0.35, SpikeDelay = 1.0, SpikeRadius = 2.4, Spike = 14 },
	-- SPORE PODS: Release = s into Fling; Count + PerPlayer x (players - 1) pods (<= Max), Near studs from their player;
	-- each ripens in Ripen s (P2 RipenP2) unless shot (Hits), then bursts into a Cloud (Dps inside Radius for Time s)
	Pods = { Every = 15, EveryP2 = 12, First = 3, Release = 0.8, Count = 2, PerPlayer = 1, Max = 5, Near = { 4, 9 }, Ripen = 7, RipenP2 = 5.5,
		Hits = 3, Cloud = { Radius = 8, Time = 6, Dps = 6 } },
	-- ROOT FEED: WindUp (club in), then a Channel: the web grows Grow studs/s up to Radius; on it Dps + legs at Slow; it heals
	-- Heal x max per s + HealPer x max per s for each player on the web. Break = damage (x max health) in the channel tears
	-- it out: dazed Stun s, taking Brittle x damage.
	Feed = { Every = 20, First = 12, Max = 24, WindUp = 0.9, Channel = 4.5, Grow = 6, Radius = 22, Dps = 3, Slow = 0.6,
		Heal = 0.0025, HealPer = 0.005, Break = 0.035, Stun = 2.2, Brittle = 1.25 },
	-- P2 BLOOM (Marks[1]): it splits open (Time s; damage taken cut until it ends), Pods sprout round the arena
	Bloom = { Time = 2.6, Pods = 3 },
}

-- ROUND 20: THE DIRECTOR, wired into his lab: long lab coat, a crown of spine-harness cables, the reactor implant in his
-- chest, a ripped-out reactor cable as his club (KeyClub). The BUILDING is his weapon: security lamps that lock on and
-- fire, the floor grid overloaded in patterns, the cameras replaying your path. P2 OVERRIDE (more lamps, new patterns);
-- P3 MELTDOWN = he rips the reactor cables: model attr Phase = 3 makes Services/Lab cut the power (LabPower "cut", clamp
-- 2): the lamps die with it, the grid and the playback speed up.
K.Director = {
	Module = "Director", ModelKey = "DirectorBoss", Stand = "Behemoth",
	Titles = { "THE DIRECTOR" }, HealthMult = 1.55, Scale = 1.2, Light = Color3.fromRGB(150, 235, 255),
	Step = { Sound = "WardenStep", Layer = "BossStepBody", Kick = 1.3, Dust = 3 }, Weather = "none",
	Music = "BossMusicWarden", Growl = "WardenGrowl", RoarSfx = "WardenRoar",
	Speed = { Walk = 9, Run = 15 }, RunFrom = 20,
	EnrageAt = -1, Marks = { 0.5, 0.2 }, PhaseNames = { "", "OVERRIDE", "MELTDOWN" }, PhaseRoar = 2.4,
	Slam = { On = false }, Sweep = { On = true, Range = 10 },
	Smash = { Damage = 85, Cooldown = 1.4 },
	-- SENTRY LAMPS: WindUp = his hand up (Command: the lamps unfold at BossPose.DirectorSnap); Count lamps (CountP2 in P2,
	-- +1 with 3+ players, <= 4), each on one player, Height studs up at most. The spot (Spot radius) slides after its
	-- player at Track studs/s while the lamp sees them; on them it fills a lock in Lock s (Decay per s off them), then a
	-- Burst of rounds Gap s apart (Damage each, only if still under the spot), then Cool s. Life s; Hits shots break one.
	Sentry = { Every = 13, First = 4, WindUp = 1.2, Count = 2, CountP2 = 3, Max = 4, Height = 18, Track = 8.5, Spot = 3.2,
		Lock = 1.0, Decay = 0.7, Burst = 3, Gap = 0.12, Damage = 7, Cool = 1.4, Life = 9, Hits = 3 },
	-- GRID OVERLOAD: WindUp = the cable into the floor (Ground); Cell-stud cells within Radius on his floor; Beats patterns
	-- (BeatsP3 in P3) Gap s apart, each Warn s of glow then Damage on every lit cell (feet within Up of its floor: a jump
	-- does not save you)
	Grid = { Every = 11, EveryP2 = 9, EveryP3 = 7, First = 8, WindUp = 0.8, Cell = 7, Radius = 30, Warn = 0.9, Gap = 1.45, Beats = 3,
		BeatsP3 = 4, Damage = 24, Up = 6 },
	-- SECURITY PLAYBACK: Scan s (Record), then a ghost of each player walks their own path Delay s behind them for Time s
	-- (P3: DelayP3): Damage to anyone within Radius of it, once per Rehit s
	-- (Rehit 0.6 x 9 put 7 hits = 110 on a player standing still through it, Studio 2026-12-19: 0.9 x 8 = at most 5)
	Playback = { Every = 16, EveryP3 = 12, First = 10, Scan = 0.9, Delay = 2.4, DelayP3 = 1.9, Time = 4.5, Radius = 3.2, Damage = 8,
		Rehit = 0.9 },
	-- P3 MELTDOWN: the cable rip (Rip clip, Time s)
	Rip = { Time = 2.6 },
}

-- ROUND 25: SUBJECT ZERO, the core giant. External = Services/LabCore (S3) runs the breakout fight when it is there
-- (Services/Lab hands the round to it); without it this stand-in (a huge Behemoth) is spawned so the chain still ends.
K.SubjectZero = {
	Titles = { "SUBJECT ZERO" }, External = true, Stand = "Behemoth", Scale = 2.2, HealthMult = 2.2,
	Light = Color3.fromRGB(120, 232, 255), Weather = "quake",
}

return {
	Kinds = K,
	Order = { "NightGuard", "ContainmentChief", "Overgrown", "Director", "SubjectZero" },
	-- the Map 2 boss whose clips the Night Guard borrows (Modules/BossPose gives it its own STYLE)
	PoseAs = { NightGuard = "Orderly" },
}
