-- Last Stop evac helicopter numbers (Services/EvacHeli server, World/EvacHeli client, Modules/HeliPath shared path;
-- research + design: assets/design/EvacHeli/research.md). Studs, seconds, degrees.
return {
	-- hover spot over the drive-in lot (checked 2026-12-15 in the place): the rotor disc (r 20) clears the radio tower
	-- (x 153..166) and the screen (z 113+, top 39); nose -Z (Yaw 0) so the tail (31 back) points at the screen side and
	-- the right-door ladder (+6 x) lands in the aisle between the parking rows (z 71..86), not on a car
	Hover = Vector3.new(125, 0, 74.6), -- Y comes from a floor raycast under the ladder bottom
	Yaw = 0,
	LadderClear = 0.6, -- bottom rung this far over the lot floor
	-- the ARRIVAL (user 2026-12-15: "when helicopter is coming in thats when the cinematic should play"): ESCAPE = the
	-- fly-in IS the cinematic, for everyone at once (client World/EvacArrival, shots assets/design/EvacCutscene/SHOTLIST.md).
	-- The flight: hover-local keys { s from the call, position } (Yaw 0 = nose -Z, ladder on +X; y from the hover Root,
	-- the lot ~23.4 below), a Hermite through them (Modules/HeliPath): a long run in over the motel roof, a pass over
	-- the flyby camera at ~4, a banked turn over the lot, the flare into the hover. First and last keys only shape
	-- the ends (the last mirrors the one before it: zero speed into the hover).
	-- Clearance (user 2026-12-15 "make sure ... it doesnt clip into the building"): hull, tail, fin + rotor disc stay
	-- >= 5 studs off everything (tools/review/heli_clearance.luau; re-run it after ANY key change). The tail trails 33
	-- behind: high over the motel roof (top 21) until it swings off it, the turn well short of the screen (z 113).
	Keys = {
		{ -1.0, Vector3.new(16, 40, -540) },
		{ 0.0, Vector3.new(15, 34, -420) },
		{ 1.6, Vector3.new(13, 28, -215) },
		{ 2.6, Vector3.new(11, 22, -105) },
		{ 3.3, Vector3.new(8, 17.5, -45) }, -- (over the motel roof, flaring)
		{ 3.9, Vector3.new(4, 13.5, -13) }, -- out over the lot, past the flyby camera
		{ 4.7, Vector3.new(-5, 10, 2) },
		{ 5.5, Vector3.new(-12.5, 7.5, -0.5) },
		{ 6.4, Vector3.new(-13.5, 4.5, -4) },
		{ 7.35, Vector3.new(-8.5, 2, -5) },
		{ 8.4, Vector3.new(-2, 0.5, -1.6) },
		{ 9.2, Vector3.new(0, 0, 0) },
		{ 10.0, Vector3.new(-2, 0.5, -1.6) },
	},
	FlyTime = 9.2, -- s: the hover (the last real key)
	ArrivalTime = 14.6, -- s: the cinematic hands back to play (the horde is already on its way)
	HordeAt = 12.9, -- s: the boarding horde starts spawning (frozen until ArrivalTime, so they come as control returns)
	Horde = { Base = 6, PerPlayer = 4, Gap = 0.3 }, -- zombies: Base + PerPlayer x players, one every Gap s (room permitting)
	-- the hover
	LadderAt = 0.2, -- s into the hover the ladder starts to unroll (the cinematic's ladder shot)
	UnrollTime = 3.4, -- 14 rungs
	BoardWait = 90, -- s after the ladder is down: nobody aboard yet = the run is won anyway (safety)
	LeaveTime = 3.5, -- the ESCAPED card stays up this long after the climb, then the results (nothing in between)
	PromptReach = 9,
	-- the CLIMB (client World/EvacCutscene, first person, local): the climber is safe from the press and counts as aboard
	-- (for the leave) when it ends or is skipped
	CutTime = 12.6, -- s (real time): the climb's length, its 0.55 s slow-mo leap included (the end card starts at ~11.2)
	CutHide = 0.6, -- s after the press the body goes into the cabin (the cutscene draws its own arms meanwhile)
	CutMinSkip = 1, -- s: a skip earlier than this is ignored
	CardAt = 10.7, -- s (real time) into the climb the screen is black (the ESCAPED card next): SKIP there counts from here
	-- radio (Config/Radio LsHeli1-3, all Must) at s from the call, over the arrival cinematic (inbound, over the screen,
	-- ladder down). The Blackwell link (LsHeli4, or the short LsHeli5 after a skipped climb) is not the radio panel's: the
	-- ESCAPED card speaks it itself, voice + subtitle only (client World/EvacCutscene; user 2026-12-16)
	RadioAt = { LsHeli1 = 0.15, LsHeli2 = 5.2, LsHeli3 = 9.6 },
	-- downwash (client)
	RotorR = 20,
	WashTop = 120, -- rotor height over the ground where the wash first touches it (ground effect 0 -> 1 at the hover)
	WashFull = 36,
	FeelR = 2.6, -- x RotorR: players inside feel the wind (shake, roar, push)
	Push = 5.5, -- studs/s outward at full wash (raycast-guarded: never into a wall)
	Shake = 0.55, -- deg (FirstPerson.kick, the player's Shake setting applies)
	WindVolume = 0.9, -- the wash roar at full depth
	SpinStep = 31, -- main rotor deg per 60 fps frame (~5 rev/s; no multiple of 90 = no strobing still blades)
	TailStep = 37,
}
