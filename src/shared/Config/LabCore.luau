--!strict
-- Map 3 "The Lab": the core giant (working name SUBJECT ZERO). Server Services/LabCore runs it, client World/LabCore draws
-- it. Rounds 1-24 = the giant held in the containment column (a black UNLIT cut-out, eyes = the vault tube's eye stack
-- scaled up); round 25 = the breakout fight. Sources: assets/design/Map3/PLAN.md, research 01 section 3 (the table +
-- "The breakout at r25"), research 03 section C (C1 Spindle + C3 chains + C2 hand on the glass).
local LabCore = {}

LabCore.Name = "SUBJECT ZERO"
LabCore.Kind = "SubjectZero" -- Config/Boss.Kinds entry (boss bar marks + title)

-- Geometry the systems fall back to when Level1.LabHooks has no CoreCentre (Dev stub, before S1's build): PLAN numbers.
-- Core centre = build (0, F, 360), F = -46; pit floor F - 24; catwalk rings F + 0 / 18 / 36; roof F + 90.
LabCore.Geo = {
	Centre = Vector3.new(0, -70, 360), -- the column centre ON THE PIT FLOOR
	F = -46,
	Radius = 70, -- the core room's inner wall
	ColumnR = 16, -- the containment column's glass
	Rings = { 0, 18, 36 }, -- catwalk deck heights over F
	RingW = 10, -- catwalk ring width (inner radius = Radius - RingW)
	Roof = 90,
	BridgeW = 8,
}

-- The giant: built in body units (VaultTube's ~15-unit figure, sole to crown), x Scale = ~53 studs. Pelvis = root.
LabCore.Giant = {
	Scale = 3.6,
	SoleBelowPelvis = 7.45, -- body units: the hanging feet clear the column base cap
	HangLift = 2.5, -- studs the held body floats over the pit floor
	EyeUp = 6.4, -- body units from the pelvis up to the eyes (server beam origin)
}

-- Glow families (PLAN taste rules: cold cyan-white -> sick green, amber hazard, red only for emergency)
LabCore.Glow = {
	Off = Color3.fromRGB(0, 0, 0),
	Green = Color3.fromRGB(60, 190, 130), -- dormant: the vault tube's liquid (the same creature)
	Blue = Color3.fromRGB(50, 130, 215), -- sedated: coolant in
	White = Color3.fromRGB(185, 225, 255), -- full power
	Amber = Color3.fromRGB(225, 135, 40), -- failing
	Red = Color3.fromRGB(205, 30, 22), -- critical (emergency red)
}

-- Rounds 1-25. Every value is the state AT that round (cumulative), so a late joiner or DevCore "r:<n>" lands right.
-- Pose: Hang | Watch | Agitated | Track | Thrash | Limp | Awake | Push | Dark. Face: N/E/S/W (from the viewport hooks)
-- or nil = facing S (the spine: spawn sees its face). Eyes: 0 shut, 1 slit (stays open), 2 WIDE.
-- Clamps: restraints snapped (of 6); SnapAt = s into the round the next one goes. Cracks: viewport crack level
-- (1 hairline, 2 spiderweb, 3 chunk out). Events (one-shots inside the round, server-timed):
--   stir: a lone player at a viewport gets the eyes as slits for 2 s (client, once per round)
--   bumps: fist bumps on the column glass (camera shake near), every Bumps s
--   slams: the r12 column slam (ring shockwave on the bridges, 1.5 s warning), every Slams s
--   pulse: one red pulse round the core floor at the start
--   search: a searchlight sweep through all 4 viewports, every Search s
--   tremor: a tremor at the round's end (roundEnd); sag: one catwalk section sags (Catwalk hook Id 1)
--   reach: the hand through the S column breach (r22 hazard), every Reach s
--   alarm: the ring alarm loops; flicker: the field flickers with the heartbeat; heartStop: 5 s silence at roundEnd
--   falseAlarm: a clamp alarm 3 s at roundEnd, nothing snaps (r10)
LabCore.Rounds = {
	[1] = { Pose = "Hang", Glow = "Green", Bpm = 30, Pct = 100, Eyes = 0 },
	[2] = { Pose = "Hang", Glow = "Green", Bpm = 30, Pct = 100, Eyes = 0, Vapour = true },
	[3] = { Pose = "Hang", Glow = "Green", Bpm = 32, Pct = 100, Eyes = 0, Vapour = true, Stir = true },
	[4] = { Pose = "Hang", Glow = "Blue", Bpm = 34, Pct = 96, Eyes = 0, Frost = 1 },
	[5] = { Pose = "Hang", Glow = "Blue", Bpm = 36, Pct = 92, Eyes = 0, Frost = 1 },
	[6] = { Pose = "Watch", Face = "N", Glow = "Blue", Bpm = 38, Pct = 92, Eyes = 0, Frost = 1 },
	[7] = { Pose = "Watch", Face = "N", Glow = "Blue", Bpm = 40, Pct = 92, Eyes = 0, Frost = 1, Bumps = 40 },
	[8] = { Pose = "Watch", Face = "N", Glow = "Blue", Bpm = 42, Pct = 88, Eyes = 0, Frost = 1, Bumps = 35, CrackOnSweep = "N" },
	[9] = { Pose = "Watch", Face = "W", Glow = "Blue", Bpm = 44, Pct = 88, Eyes = 0, Frost = 1, Cracks = { N = 1 } },
	[10] = { Pose = "Agitated", Face = "W", Glow = "Blue", Bpm = 46, Pct = 85, Eyes = 0, Frost = 1, Cracks = { N = 1 }, FalseAlarm = true },
	[11] = { Pose = "Track", Glow = "Blue", Bpm = 48, Pct = 85, Eyes = 0, Frost = 1, Cracks = { N = 1 } },
	[12] = { Pose = "Thrash", Glow = "Blue", Bpm = 52, Pct = 82, Eyes = 0, Frost = 1, Cracks = { N = 1, S = 1 }, Slams = 22 },
	[13] = { Pose = "Thrash", Hand = true, Glow = "Blue", Bpm = 54, Pct = 80, Eyes = 0, Frost = 1, Cracks = { N = 1, S = 1 }, Bumps = 30 },
	[14] = { Pose = "Limp", Glow = "White", Bpm = 25, Pct = 90, Eyes = 0, Cracks = { N = 1, S = 1 } },
	[15] = { Pose = "Track", Glow = "White", Bpm = 40, Pct = 75, Eyes = 0, Cracks = { N = 1, S = 1 }, Pulse = true },
	[16] = { Pose = "Awake", Glow = "White", Bpm = 50, Pct = 70, Eyes = 1, Cracks = { N = 1, S = 1 }, Search = 45 },
	[17] = { Pose = "Awake", Glow = "White", Bpm = 55, Pct = 66, Eyes = 1, Cracks = { N = 1, S = 1 }, Search = 40, Tremor = true, Sag = true },
	[18] = { Pose = "Awake", Glow = "White", Bpm = 60, Pct = 60, Eyes = 1, Cracks = { N = 1, S = 2 }, Search = 40, Tremor = true, Sag = true },
	[19] = { Pose = "Push", Glow = "White", Bpm = 62, Pct = 55, Eyes = 1, Cracks = { N = 1, S = 2 }, Clamps = 1, SnapAt = 6, Search = 35, Tremor = true, Sag = true },
	[20] = { Pose = "Push", Glow = "Amber", Bpm = 65, Pct = 45, Eyes = 2, Cracks = { N = 1, S = 2 }, Clamps = 2, SnapAt = -1, Search = 35, Tremor = true, Sag = true },
	[21] = { Pose = "Push", Glow = "Amber", Bpm = 70, Pct = 35, Eyes = 2, Cracks = { N = 2, S = 2 }, Clamps = 2, Search = 30, Tremor = true, Sag = true, Flicker = true },
	[22] = { Pose = "Push", Glow = "Amber", Bpm = 75, Pct = 25, Eyes = 2, Cracks = { N = 2, S = 3 }, Clamps = 3, SnapAt = 5, Search = 30, Tremor = true, Sag = true, Flicker = true, Reach = 16 },
	[23] = { Pose = "Push", Glow = "Red", Bpm = 85, Pct = 15, Eyes = 2, Cracks = { N = 2, S = 3 }, Clamps = 4, SnapAt = 5, Search = 25, Tremor = true, Sag = true, Flicker = true, Alarm = true, Reach = 14 },
	[24] = { Pose = "Push", Glow = "Red", Bpm = 95, Pct = 8, Eyes = 2, Cracks = { N = 2, S = 3 }, Clamps = 5, SnapAt = 5, Search = 25, Tremor = true, Sag = true, Flicker = true, Alarm = true, Reach = 12, HeartStop = true },
	[25] = { Pose = "Dark", Glow = "Off", Bpm = 0, Pct = 0, Eyes = 0, Cracks = { N = 2, S = 3 }, Clamps = 5, Sag = true },
}
-- r20: clamp 2 goes on the Director's P3 cable rip (S2 calls LabCore.cue("lightsOut")); SnapAt -1 = fallback at roundEnd

-- The eye sweep through the N viewport during uploads (S2: LabCore.sweep(on, speed)); standing in the beam MARKS you
-- (player attr CoreMarkedUntil = server time; zombies may use it), never a hit.
LabCore.Sweep = { Period = 9, Amp = 11, Width = 5, Mark = 5, CrackAfter = 4 }
-- r16+ searchlight: one slow full turn (all 4 viewports), seconds
LabCore.Search = { Turn = 14 }
-- r12 column slam: a ring shockwave staggering players on the bridges/rings within Radius of the column
LabCore.ColumnSlam = { Warn = 1.5, Radius = 46, Damage = 10, Stagger = { Time = 1.1, Slow = 0.5, DamageMult = 1, Power = 0.6 } }
-- r22-24 the hand through the S breach: a slow sweep across the S bridge, telegraphed
LabCore.Reach = { Warn = 1.8, Sweep = 2.4, Reach = 40, Arc = 70, Damage = 30, Band = 9 }

-- ============================================================ the r25 fight
LabCore.Fight = {
	-- solo health x (1 + PerPlayer x (players - 1)); Boss r25 Behemoth-tier is ~47k solo, this is three phases of it
	Health = { Base = 90000, PerPlayer = 1 },
	HeadMult = 1.6, -- head hit box (the eyes)
	Marks = { 0.66, 0.33 }, -- P1 -> P2 -> P3
	-- the breakout timeline (s from breakout()): dark, heartbeat, anticipation, clamps, blowout (slow-mo), land, roar, fight
	Breakout = { Beat = 0.8, Anticipate = 1.8, Clamps = 3.6, Blow = 5.2, SlowMo = 0.5, Land = 6.0, Roar = 7.0, Fight = 10.0 },
	P1 = {
		Reach = 40, -- chained: nothing past this (horizontal, from the column centre) can be hit
		AnchorHealth = 5000, -- per anchor, x the player scale
		AnchorChunk = 0.06, -- of max health off when an anchor goes
		Every = 4.2, -- s between attacks
	},
	P2 = { Walk = 9, Orbit = 38, Every = 3.6, SmashEvery = 16, Margin = 8 },
	P3 = { Climb = 16, Every = 4.2, LeverAt = 0.12, Floor = 0.05, LeverHold = 1.5 },
	Slam = { Warn = 1.6, Radius = 13, Damage = 42, Shake = 34, Stagger = { Time = 1.2, Slow = 0.55, DamageMult = 1.1, Power = 0.7 } },
	Smash = { Warn = 2.3, Damage = 30, Fall = 2.0 }, -- a bridge: both fists, the deck falls
	Swipe = { Warn = 1.4, Arc = 80, Damage = 34, Band = 8 },
	Death = { Rod = 0.9, Fall = 3.6, Signal = 2.0 },
	Enraging = 0.25, -- damage taken while a phase change roars (Boss.Enraging)
}

-- round row lookup, clamped to 1..25
function LabCore.row(n: number)
	return LabCore.Rounds[math.clamp(math.floor(n), 1, 25)]
end

return LabCore
