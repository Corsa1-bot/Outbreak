-- Wall-buy spots on LAST STOP: wall surface point + its normal (into the room). Prices live in Config/Weapons.
-- Cheap SMG by the spawn, shotgun behind the garage door, MG deep in the diner.
return {
	{ Weapon = "SMG", Pos = Vector3.new(8.5, 5.2, 47.5), Normal = Vector3.new(0, 0, -1) }, -- shop back wall, x 5.5..11.5 clear (coffee ends 5.5, back-door frame at 13)
	{ Weapon = "Shotgun", Pos = Vector3.new(-61.5, 5.4, 10), Normal = Vector3.new(1, 0, 0) }, -- garage west wall, facing you as you come in from the shop
	{ Weapon = "MG", Pos = Vector3.new(79.5, 5.4, -21), Normal = Vector3.new(-1, 0, 0) }, -- diner east wall, across the room from the entry
}
