-- Wall-buy spots on LAST STOP: wall surface point + its normal (into the room). Prices live in Config/Weapons.
-- Cheap SMG by the spawn, shotgun behind the garage door, MG deep in the diner.
return {
	{ Weapon = "SMG", Pos = Vector3.new(17.2, 5.4, 37.5), Normal = Vector3.new(0, 0, -1) }, -- shop back wall
	{ Weapon = "Shotgun", Pos = Vector3.new(-24.5, 5.2, -15.5), Normal = Vector3.new(0, 0, 1) }, -- garage north wall
	{ Weapon = "MG", Pos = Vector3.new(57.5, 5.2, -12), Normal = Vector3.new(-1, 0, 0) }, -- diner east wall
}
