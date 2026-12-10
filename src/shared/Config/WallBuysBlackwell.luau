-- Wall-buy spots on MAP 2 (Blackwell Asylum): wall surface point + its normal (into the room). Prices in Config/Weapons.
-- Services/WallBuys picks this list when workspace.Map.Level1 has attr Map = "Blackwell" (BuildBlackwell).
return {
	{ Weapon = "SMG", Pos = Vector3.new(-33.96, 5.4, -8), Normal = Vector3.new(1, 0, 0) }, -- stair hall west wall, between the workshop and ward doors
	{ Weapon = "Ranger", Pos = Vector3.new(98, 5.4, -11.04), Normal = Vector3.new(0, 0, -1) }, -- sun loggia back wall, past the rec door
	{ Weapon = "Shotgun", Pos = Vector3.new(130, 5.4, -8.96), Normal = Vector3.new(0, 0, 1) }, -- recreation hall south wall, east end
	{ Weapon = "MG", Pos = Vector3.new(-37.04, 5.4, 26), Normal = Vector3.new(-1, 0, 0) }, -- seclusion ward east wall, north of the hall door
	{ Weapon = "Coachgun", Pos = Vector3.new(-34.96, 5.4, 64), Normal = Vector3.new(1, 0, 0) }, -- operating theatre west wall
}
