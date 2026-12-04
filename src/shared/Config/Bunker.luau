-- The Last Stop bunker (user 2026-12-04): a sealed government door at the drive-in's east end. Power on -> beacons +
-- siren cycle + a radio call; players shoot the door open; the breach opens zone 8 (stairs + room) and the rest of
-- that round rushes (Config/Rounds Rush). Server: Services/Bunker + Services/Shootables; client: World/Bunker.
return {
	-- door health per player: 2 players with mid guns (SMG / AR ~280 effective DPS each, reloads counted) ~20 s
	DoorHealth = 5600,
	-- one hit takes at most this share of the door's max health (rockets / chain guns can't one-shot it: >= 13 hits)
	MaxHitShare = 0.08,
	-- splash (Thumper, Nova ...) reaching the door: full damage at the burst, this share left at the edge
	SplashEdge = 0.4,
	-- the radio call after the power comes on waits for the power-on light cascade (client PowerOn ~2.4 s)
	PowerRadioDelay = 3.2,
	-- the second call plays for everyone the first time any player gets this close to the door after the power
	NearRadius = 35,
	-- beacons: turns per second; the siren wails once every Gap[1]..Gap[2] seconds while the alarm is on (never constant)
	BeaconSpin = 0.55,
	SirenGap = { 20, 30 },
	-- the health bar shows within this distance of the door (power on, door intact)
	BarRange = 80,
	-- Pack-a-Punch placeholder in the room (user: "dont create the pack a punch actual model yet"): E buys the held
	-- weapon's next Weapons.Levels level; price by the level it goes to
	PapCost = { [2] = 5000, [3] = 15000 },
}
