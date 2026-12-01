-- Wall-buy spots on LAST STOP: wall surface point + its normal (into the room). Prices live in Config/Weapons.
-- Cheap SMG by the spawn, shotgun behind the garage door, MG deep in the diner.
return {
	{ Weapon = "SMG", Pos = Vector3.new(8.5, 5.2, 47.5), Normal = Vector3.new(0, 0, -1) }, -- shop back wall, x 5.5..11.5 clear (coffee ends 5.5, back-door frame at 13)
	{ Weapon = "Shotgun", Pos = Vector3.new(-61.5, 5.4, 10), Normal = Vector3.new(1, 0, 0) }, -- garage west wall, facing you as you come in from the shop
	{ Weapon = "MG", Pos = Vector3.new(79.5, 5.4, -21), Normal = Vector3.new(-1, 0, 0) }, -- diner east wall, across the room from the entry
	-- armoury (vault/armoury.md); every spot passed the pre-ship wall check (flush, 1.5 clear in front, 3+ off doors/windows)
	{ Weapon = "Coachgun", Pos = Vector3.new(39.45, 5.4, -10), Normal = Vector3.new(-1, 0, 0) }, -- user 2026-12-01: out of the alley, next to the mystery box on the diner-door side (diner west wall, Wall044 z -20..-6; the box moved round the corner into the alley mouth)
	{ Weapon = "Ranger", Pos = Vector3.new(-24, 5.4, -2.5), Normal = Vector3.new(1, 0, 0) }, -- user 2026-11-25: the blank wall west of the forecourt, past the HELP window
	{ Weapon = "Patriot", Pos = Vector3.new(46.5, 6.4, 45), Normal = Vector3.new(-1, 0, 0) }, -- car wash east wall past the dryer arch (the only stretch clear of every arch), facing the back-lot door
	{ Weapon = "Speakeasy", Pos = Vector3.new(105.5, 5.4, -23), Normal = Vector3.new(-1, 0, 0) }, -- laundromat east wall, seen as you come in from the pool loop
}
