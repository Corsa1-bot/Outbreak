-- Map 1 (Last Stop) ending, slice 2: the car-park radio tower (user 2026-12-14, vault/game.md). Server
-- Services/RadioTower, client World/RadioTower + UI/KeyTracker (the checklist), models Shared/Modules/TowerParts.
-- Four boss drops (rounds 5/10/15/20), one per socket of the tower's fuse box, left to right:
--   round socket = POWER COIL, square socket = BATTERY PACK, hex socket = TRANSMITTER VALVE, tall card slot = FREQUENCY CARD.
-- All four installed (power on first) = the tower goes live -> the global escape / endless choice (Services/EndChoice).
return {
	Parts = { "Coil", "Battery", "Valve", "Card" }, -- socket order (Socket1..4) = HUD order = the order a run meets them
	List = { "Coil", "Battery", "Valve", "Card" },
	Names = { Coil = "POWER COIL", Battery = "BATTERY PACK", Valve = "TRANSMITTER VALVE", Card = "FREQUENCY CARD" },
	From = { Coil = "ROUND 5 BOSS", Battery = "ROUND 10 BOSS", Valve = "ROUND 15 BOSS", Card = "ROUND 20 BOSS" },
	Socket = { Coil = 1, Battery = 2, Valve = 3, Card = 4 }, -- Socket<n> / SocketLamp<n> on the tower
	-- ServerStorage.Signals.BossDefeated(kind, deathCFrame, round): Last Stop's named bosses (Config/Boss Order) ->
	-- their part, only when they fall on their own boss round's tier (a Behemoth in a later lineup drops nothing)
	Bosses = { behemoth = "Coil", boulder = "Battery", bloat = "Valve", abom = "Card" },
	-- fallback (any boss kind): the LAST boss of a tier's fight drops that tier's part
	Tiers = { [1] = "Coil", [2] = "Battery", [3] = "Valve", [4] = "Card" },
	PickupScale = { Coil = 1.6, Battery = 1.6, Valve = 1.7, Card = 1.7 },
	SeatScale = 0.55, -- the copy seated in its socket (x the part's own size at scale 1)
	PickupHeight = 2.3,
	PickupReach = 8,
	BoxReach = 9,
	ActivateTime = 6, -- s of the activation sequence (client World/RadioTower) before the tower counts as live on air
	ChoiceDelay = 5, -- s after the tower goes live before the escape / endless choice opens (after the activation's top burst at 3.5-4.5 s, World/RadioTower)
	EscapeHold = 32, -- s from ESCAPE to the win while the helicopter flies in (Config/Radio LsHeli1-5 run in it, ~31 s)
	-- the placeholder (no RadioTower model in Level1 yet): a grey cabinet + a 50 stud pole at the RadioTower hook
	Placeholder = { Cabinet = Vector3.new(3, 4.5, 2), PoleHeight = 50 },
	-- the saved flag round 20 on Last Stop sets for every player in the match (user: counts for Map 2 even if they die)
	UnlockFlag = "Unlock:Blackwell",
	UnlockRound = 20,
}
