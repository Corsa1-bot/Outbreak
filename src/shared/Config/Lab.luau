-- Map 3 THE LAB objective chain (assets/design/Map3/PLAN.md "Objective chain" + research 01 sections 2d / 3). Every
-- number of the chain lives here. Server Services/Lab (the chain), Services/LabItems (carried shared items),
-- Services/LabContainment (containment %, clamps, heartbeat, PA, breaches), Services/LabHooks (the hooks contract);
-- client World/Lab (news, boards, heartbeat, breaches, power light groups), World/LabGuide (marker + timers),
-- World/LabEnding (the lift). Only on a map whose Level1 attr Map = "Lab". The core giant itself is Services/LabCore (S3).
local Lab = {}

-- ---------------------------------------------------------------- the run
Lab.FinalRound = 25 -- the breakout: a team that falls here plays it again (workspace Hardcore = true: game over)
-- zones (PLAN hooks contract): 1 Antechamber, 2 Decon, 3 Specimen, 4 Cafeteria, 5 Server, 6 Rod Bay + Core,
-- 7 Observatory, 8 Staff Quarters, 9 Lift, 10 Power Station. Sealed = no buyable opens them; the chain does (Services/Lab).
-- (map3 published review: the staff side is bought early, Decon -> Door_Staff -> Door_PowerHall, so 8 is not sealed)
Lab.Sealed = { 5, 6, 7, 9 }
Lab.ServerZone = 5 -- its buyable door works once backup power is on (before: "NEEDS BACKUP POWER")
-- the Server Room door's price when the map's buyable carries no Cost of its own
Lab.Costs = { ServerDoor = 1500 }

Lab.ZoneNames = { "VAULT ANTECHAMBER", "DECON HALLS", "SPECIMEN WING", "CAFETERIA", "SERVER ROOM", "REACTOR CORE",
	"OBSERVATORY", "STAFF QUARTERS", "FREIGHT LIFT", "POWER STATION" }

-- the map's light groups by power state (client World/Lab): any instance under Level1 with attr LightGroup = one of
-- these names has its Lights (Point / Spot / Surface) switched on or off with ReplicatedStorage.Lab attr LabPower
-- (the map build tags them; untagged lights are never touched)
Lab.LightGroups = {
	off = { Backup = true, Emergency = true }, -- (the build's Backup fixtures are the dim no-power set, HOOKS.md "Lights")
	backup = { Backup = true, Accent = true },
	full = { Backup = true, Main = true, Accent = true },
	cut = { Backup = true, Emergency = true },
}

-- ---------------------------------------------------------------- shared items (Services/LabItems)
-- Carried = one player holds it (a copy rides on their back; down / dead / gone = it drops glowing where they fell).
-- Code is a team checklist item (picked up = the team has it, never carried).
Lab.Items = {
	Cell = { Name = "COOLANT CELL", Color = Color3.fromRGB(120, 232, 255), Carried = true, Scale = 1 },
	Code = { Name = "ACCESS CODE", Color = Color3.fromRGB(255, 196, 96), Carried = false, Scale = 1.4 },
	Rod = { Name = "REACTOR ROD", Color = Color3.fromRGB(150, 255, 120), Carried = true, Scale = 1 },
	Keycard = { Name = "DIRECTOR'S KEYCARD", Color = Color3.fromRGB(226, 238, 255), Carried = true, Scale = 1.6 },
}
Lab.PickupHeight = 2.3 -- over the floor where it lies
Lab.PickupReach = 8
Lab.CarryCheck = 0.25 -- s between holder checks (down / dead / left = drop)

-- ---------------------------------------------------------------- r1-4: coolant cells -> backup power
Lab.Cells = {
	Count = 3, -- picked at random from the 4 CoolantSpot hooks (A antechamber, B decon U-turn, C cafeteria kitchen, D gallery)
	InsertHold = 0.6, -- the rig's prompt: hold E with a cell
	SwitchHold = 1.2, -- the PowerSwitch prompt once all 3 sockets are full (no switch hook = power on by itself)
	SwitchDelay = 2, -- s of lights out at the switchover (research 01 r4: lights die for 2 s, the heartbeat spikes)
}

-- ---------------------------------------------------------------- r6-9: the terminals (hold-to-hack, defended uploads)
Lab.Upload = {
	Order = { "T1", "T2", "T3" }, -- any order; one upload at a time
	Hack = 2.5, -- hold E to start (or resume) an upload
	Time = 35, -- s of upload with someone standing within Radius
	Radius = 20, -- studs from the terminal (3D): nobody standing in it = the upload pauses (progress kept)
	-- the push: zombies on top of the round at the start and at each At share of the upload
	Push = { Base = 5, PerPlayer = 3, Gap = 0.6, At = { 0, 0.5 } },
	OpensRing = 3, -- this many uploads done = the ring beat (the rod stage; a BlastDoorEast hook, if a layout has one, opens)
}

-- ---------------------------------------------------------------- r11-14: the reactor rod + the core defence
Lab.Rod = {
	LoadHold = 1.2, -- hold E at the crane's controls (hook RodLoad) with the rod
	LoadRingR = 63, -- the controls stand on the +36 ring walkway (r 60..70, HOOKS.md) on the crane's bearing
	LowerTime = 8, -- s the crane takes to lower it into the RodSlot
	DefendTime = 45, -- then the core defence
	Radius = 110, -- studs (flat) from CoreCentre a standing player must be within for the clock to run
	Push = { Base = 8, PerPlayer = 4, Gap = 0.55, At = { 0, 0.33, 0.66 } },
}

-- ---------------------------------------------------------------- the lift (after the giant dies)
Lab.Lift = {
	InsertHold = 1.2, -- the Keycard at the LiftDoor
	BoardHold = 3, -- s every standing survivor must be on the LiftPlatform before it rises
	BoardUp = 12, -- studs over the platform top that still count as on it
	-- (the ending: client World/LabEnding. RideTime = the whole cutscene, then the end card, then Match's results)
	RideTime = 17,
	EndCardTime = 5,
}

-- ---------------------------------------------------------------- bosses (Config/BossLab kinds)
-- BossDefeated kind -> what it gives (Services/Lab). Fallback by tier (Zombies.onBossDown, the fight's last kill).
Lab.Bosses = { NightGuard = "Code", ContainmentChief = "Rod", Overgrown = "Obs", Director = "Keycard", SubjectZero = "Core" }
Lab.Tiers = { [1] = "Code", [2] = "Rod", [3] = "Obs", [4] = "Keycard" }
-- where a tier's boss comes in (a LabHooks Kind; no hook = the map's usual boss entry)
Lab.BossSpawn = { [2] = "RodBayDoor", [3] = "TankBig", [4] = "ObsStair" }
-- the story doors (map3 published review: "the door to the inner core isn't even done"): a control panel beside each
-- (Build/LabRework doorPanel: attr PanelFor = the hook) says SEALED + what opens it; its boss's death makes it READY
-- (amber lamp, the guide marks it), a hold at the panel rolls it up (alarm + shutter sounds); the next round start opens
-- a READY door nobody opened (never a soft lock). Boss = who opens it (the SEALED toast).
Lab.StoryDoors = {
	RodBayDoor = { Zone = 6, Name = "ROD BAY", Open = "OPEN THE ROD BAY", Hold = 1.2, Sealed = "SEALED: THE CONTAINMENT CHIEF CARRIES THE ROD BAY OVERRIDE (ROUND 10)" },
	ObsStair = { Zone = 7, Name = "OBSERVATORY STAIR", Open = "OPEN THE OBSERVATORY STAIR", Hold = 1.2, Sealed = "SEALED: THE SPECIMEN IN THE BIG TANK TRIPPED THE LOCKDOWN (ROUND 15)" },
}
-- the round 10 entrance (Services/Lab bossSpot): the Rod Bay shutter rolls up, the Chief stands in its mouth (Out studs
-- from the door plane, facing the room), it rolls down Hold s later
Lab.ChiefEntrance = { Rise = 1.3, Out = 4.6, Hold = 4.5 }
Lab.Breakout = {
	Trickle = { Every = 9, Base = 2, PerPlayer = 1 }, -- zombies keep coming (out of the Rod Bay) while the giant lives
}

-- ---------------------------------------------------------------- containment (Services/LabContainment)
-- CONTAINMENT % by round (boards in every zone). Research 01 section 3: it goes UP at full power (r14, the calm beat).
Lab.Containment = {
	100, 100, 99, 96, 92, 91, 90, 88, 87, 85, -- 1-10
	84, 82, 80, 90, 75, 70, 66, 60, 52, 45, -- 11-20
	35, 25, 15, 8, 0, -- 21-25
}
-- restraint clamps snapped by the start of a round (6 on the column: "RESTRAINTS n/6" = 6 - snapped). Clamp 2 goes
-- mid-r20 when the Director rips the reactor cables (Services/Lab; r21 at the latest)
Lab.Clamps = { [19] = 1, [21] = 2, [22] = 3, [23] = 4, [24] = 5, [25] = 6 }
Lab.ClampCount = 6
-- the heartbeat (client World/Lab): beats per minute by round, a sub-bass lub-dub heard map-wide (0 = none)
Lab.Bpm = {
	30, 30, 32, 34, 36, 38, 40, 42, 44, 46, -- 1-10
	48, 52, 56, 25, 40, 50, 54, 58, 64, 68, -- 11-20 (r14 = the calm beat after full power)
	70, 76, 84, 92, 0, -- 21-25 (r25 = the breakout: Services/LabCore owns its sound)
}
Lab.Heart = {
	Sound = "LowHeart", Dub = 0.24, -- s from lub to dub
	Volume = { From = 0.25, To = 0.8 }, -- r1 -> r24
	Stop = 24, -- at the end of this round the heartbeat STOPS
	Silence = 5, -- s of dead silence after it (no music, no ambience), then the next round
}
-- breaches (rounds From..To): the alarm, a zone tint, more spawns
Lab.Breach = {
	From = 16, To = 24,
	Chance = 0.45, Grow = 0.06, -- a round's chance = Chance + Grow x (round - From), capped at 0.95
	Delay = { 18, 45 }, -- s into the round (after the start card)
	Extra = { Base = 4, PerPlayer = 2, Gap = 0.5 },
	Time = 14, -- s the alarm + tint last
	Tint = Color3.fromRGB(255, 176, 84), -- hazard amber (red is for emergency lights + buyables only)
	Sound = "TubeKlaxon",
	Zones = { 2, 3, 4, 5, 6, 8, 10 }, -- open ones only
}

-- ---------------------------------------------------------------- the radio (merged into Config/Radio as Lab<key>)
-- Each plays once a match through the radio panel (UI/RoundIntro.radio: subtitle + crackle). Two voices (script:
-- assets/design/Map3/RADIO.md): Evac Command (the Map 1/2 radio man) for objectives + the round-start calls, the lab PA
-- (a facility voice) for containment / system calls. Voiced in Config/Radio (Lab<key>, clips RadioLab<key>); a key
-- here without a voiced line still plays as a subtitle (paLine). Keep the texts in step with the clips.
Lab.PA = {
	Nominal = "Containment nominal. Coolant reserves low. Recover three coolant cells.",
	Cells = "That's three cells in the rig. Throw the backup switch right beside it.",
	Backup = "Lights are back. The server room door will open for you now.",
	Code = "That's the guard's access code. Take it to the server terminals and start the uploads.",
	Upload1 = "First upload's in. Two terminals to go.",
	Upload2 = "Second one's done. One more.",
	Ring = "All three uploads are in. Next it wants the reactor rod... and the Containment Chief is carrying it.",
	Rod = "The Chief's down. Grab the reactor rod, then open the Rod Bay at its panel.",
	RodOpen = "Rod Bay's open. Get that rod up to the crane on the top ring.",
	Lower = "Rod lowering. Hold the core until the reactor stabilises.",
	Full = "Full power! The Vault Cell's live... and something in the big tank just woke up.",
	Obs = "The thing from the tank is dead, and the observatory stair unlocked. Open it at its panel.",
	ObsOpen = "You're into the observatory. The Director runs this place... and he holds the lift keycard.",
	Cut = "Reactor cables severed. Containment field on backup.",
	Keycard = "You've got his keycard. But the lift has no power... the column is draining all of it.",
	Clamp1 = "Warning. Restraint failure. Five of six holding.",
	Reroute = "Lift power rerouted. Containment priority overridden.",
	Clamp3 = "Restraint failure. Three of six holding.",
	Evacuate = "Containment critical. All personnel, evacuate.",
	Clamp5 = "One restraint holding.",
	Breakout = "Containment failure. Subject Zero is loose.",
	Fight = "It's loose! Shoot the chain anchors on the middle ring... then drop the rod on it.",
	LiftPower = "It's down! The lift's got power. Keycard in, and everybody on!",
	Breach = "Containment breach. Specimen release detected.",
	Amb3 = "Hear that heartbeat? It's coming from the core. Don't hang around the glass.",
	Amb8 = "We're watching the lab feed. Whatever's in that column is watching you back.",
	Amb12 = "Keep moving. Every round you're down there, containment slips a little more.",
	Amb17 = "Those restraints won't hold forever. When it breaks out, you'll need everything you've got.",
}
-- round -> key said at that round's start (once a match each): PA containment calls + Evac Command's ambient calls
Lab.RoundPA = {
	[1] = "Nominal", [3] = "Amb3", [8] = "Amb8", [12] = "Amb12", [17] = "Amb17",
	[19] = "Clamp1", [21] = "Reroute", [22] = "Clamp3", [23] = "Evacuate", [24] = "Clamp5", [25] = "Breakout",
}

-- a radio line for Config/Radio from PA text (no voice clip yet: ~16 chars a second)
function Lab.paLine(text: string)
	local voice = 0.22 + #text / 16
	return { Sound = nil, Delay = 0.8, Chunks = { { 0.22, text } }, Words = { { 0.22, voice } }, VoiceEnd = voice }
end

-- the value for `round` from a 1..n list (past the end: the last)
function Lab.at(list: { number }, round: number): number
	return list[math.clamp(round, 1, #list)]
end

-- clamps snapped by the start of `round`
function Lab.snapped(round: number): number
	local n = 0
	for r, k in Lab.Clamps do
		if round >= r and k > n then
			n = k
		end
	end
	return n
end

return Lab
