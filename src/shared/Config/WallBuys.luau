-- Wall-buy spots on LAST STOP: wall surface point + its normal (into the room). Prices live in Config/Weapons.
-- Cheap SMG by the spawn, shotgun behind the garage door, MG deep in the diner.
return {
	{ Weapon = "SMG", Pos = Vector3.new(-24.5, 5.4, 21.5), Normal = Vector3.new(1, 0, 0) }, -- shop west wall, clear between the poster and the ATM (was by the back door)
	{ Weapon = "Shotgun", Pos = Vector3.new(-61.5, 5.4, 10), Normal = Vector3.new(1, 0, 0) }, -- garage west wall, facing you as you come in from the shop
	{ Weapon = "MG", Pos = Vector3.new(79.5, 5.4, -21), Normal = Vector3.new(-1, 0, 0) }, -- diner east wall, across the room from the entry
}
