-- Wall-buy spots on LAST STOP: wall surface point + its normal (into the room). Prices live in Config/Weapons.
-- Cheap SMG by the spawn, shotgun behind the garage door, MG deep in the diner.
return {
	{ Weapon = "SMG", Pos = Vector3.new(11, 5.4, 47.45), Normal = Vector3.new(0, 0, -1) }, -- shop back wall (v2)
	{ Weapon = "Shotgun", Pos = Vector3.new(-61.45, 5.4, 10), Normal = Vector3.new(1, 0, 0) }, -- garage west wall, facing you as you come in from the shop
	{ Weapon = "MG", Pos = Vector3.new(79.45, 5.4, -21), Normal = Vector3.new(-1, 0, 0) }, -- diner east wall, across the room from the entry
}
