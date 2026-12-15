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
	-- the lot ~23.4 below), a Hermite through them (Modules/HeliPath): a long low run in over the motel roof, a pass over
	-- the flyby camera at ~3.7, a banked left turn over the lot, the flare into the hover. First and last keys only shape
	-- the ends (the last mirrors the one before it: zero speed into the hover).
	Keys = {
		{ -1.0, Vector3.new(16, 34, -560) },
		{ 0.0, Vector3.new(15, 27, -430) },
		{ 1.6, Vector3.new(14, 22, -260) },
		{ 2.65, Vector3.new(14, 13, -112) },
		{ 3.2, Vector3.new(13, 9, -48) }, -- (crests the motel roof, world y ~22 at z -36..-84)
		{ 3.7, Vector3.new(12, -6, -8) }, -- dives into the lot past the flyby camera
		{ 4.55, Vector3.new(8, -5, 18) },
		{ 5.35, Vector3.new(-10, -2, 28) },
		{ 6.3, Vector3.new(-22, 0, 18) },
		{ 7.35, Vector3.new(-14, 1, 10) },
		{ 8.4, Vector3.new(-4, 0.4, 4) },
		{ 9.2, Vector3.new(0, 0, 0) },
		{ 10.0, Vector3.new(-4, 0.4, 4) },
	},
	FlyTime = 9.2, -- s: the hover (the last real key)
	ArrivalTime = 14.6, -- s: the cinematic hands back to play (the horde is already on its way)
	HordeAt = 12.9, -- s: the boarding horde starts spawning (frozen until ArrivalTime, so they come as control returns)
	Horde = { Base = 6, PerPlayer = 4, Gap = 0.3 }, -- zombies: Base + PerPlayer x players, one every Gap s (room permitting)
	-- the hover
	LadderAt = 0.2, -- s into the hover the ladder starts to unroll (the cinematic's ladder shot)
	UnrollTime = 3.4, -- 14 rungs
	BoardWait = 90, -- s after the ladder is down: nobody aboard yet = the run is won anyway (safety)
	LeaveTime = 12, -- the climb-out after the last player is aboard, then the win
	PromptReach = 9,
	-- the CLIMB (client World/EvacCutscene, first person, local): the climber is safe from the press and counts as aboard
	-- (for the leave) when it ends or is skipped
	CutTime = 12.6, -- s (real time): the climb's length, its 0.55 s slow-mo leap included (the end card starts at ~11.2)
	CutHide = 0.6, -- s after the press the body goes into the cabin (the cutscene draws its own arms meanwhile)
	CutMinSkip = 1, -- s: a skip earlier than this is ignored
	-- radio (Config/Radio LsHeli1-5, all Must) at s from the call: 1-3 over the arrival cinematic (inbound, over the
	-- screen, ladder down), then the Blackwell link while the team fights to the ladder
	RadioAt = { LsHeli1 = 0.15, LsHeli2 = 5.2, LsHeli3 = 9.6, LsHeli4 = 24, LsHeli5 = 33 },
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
