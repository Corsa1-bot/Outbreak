-- Last Stop evac helicopter numbers (Services/EvacHeli server, World/EvacHeli client, Modules/HeliPath shared path;
-- research + design: assets/design/EvacHeli/research.md). Studs, seconds, degrees.
return {
	-- hover spot over the drive-in lot (checked 2026-12-15 in the place): the rotor disc (r 20) clears the radio tower
	-- (x 153..166) and the screen (z 113+, top 39); nose -Z (Yaw 0) so the tail (31 back) points at the screen side and
	-- the right-door ladder (+6 x) lands in the aisle between the parking rows (z 71..86), not on a car
	Hover = Vector3.new(125, 0, 74.6), -- Y comes from a floor raycast under the ladder bottom
	Yaw = 0,
	LadderClear = 0.6, -- bottom rung this far over the lot floor
	-- fly-in: from 600 studs out (behind its final heading, over the trees beyond the screen) to the hover
	FlyTime = 24,
	From = Vector3.new(-150, 58, 600), -- hover-local (+Z = behind the heli)
	Ctrl1 = Vector3.new(-80, 40, 330), -- the low run over the forest
	Ctrl2 = Vector3.new(0, 24, 120), -- over the drive-in screen, a little high, then it settles
	Cruise = 0.42, -- share of the fly-in at cruise speed before it decelerates
	-- the hover
	LadderAt = 3, -- s into the hover the ladder starts to unroll
	UnrollTime = 3.4, -- 14 rungs
	BoardWait = 90, -- s after the ladder is down: nobody aboard yet = the run is won anyway (safety)
	LeaveTime = 12, -- the climb-out after the last player is aboard, then the win
	PromptReach = 9,
	-- the boarding cutscene (client World/EvacCutscene, shots assets/design/EvacCutscene/SHOTLIST.md): the climber is safe
	-- from the press and counts as aboard (for the leave) when it ends or is skipped
	CutTime = 22.4, -- s: the cutscene's length (its end card starts at ~21)
	CutHide = 0.9, -- s after the press the body goes into the cabin (the client clones a stand-in for the push-in first)
	CutMinSkip = 1, -- s: a skip earlier than this is ignored
	-- radio (Config/Radio LsHeli1-5) at s from the call: inbound, over the screen, ladder down, then the Blackwell link
	RadioAt = { LsHeli1 = 0, LsHeli2 = 9, LsHeli3 = -1, LsHeli4 = 34, LsHeli5 = 43 }, -- -1 = when the ladder is down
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
