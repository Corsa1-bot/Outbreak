-- Wall-buy spots on MAP 2 (Blackwell Asylum): wall surface point + its normal (into the room). Prices in Config/Weapons.
-- Each spot: 5x4x1.4 in front clear of props (Studio overlap check 2026-12-11); the pre-ship wallbuys check (flush board, clear
-- reading box) runs on this list since 2026-12-11. Services/WallBuys picks this list when workspace.Map.Level1 has attr Map = "Blackwell" (BuildBlackwell).
return {
	{ Weapon = "SMG", Pos = Vector3.new(-34.0, 5.9, -15.7), Normal = Vector3.new(1, 0, 0) }, -- stair hall west wall, between the workshop and ward doors (clear of the pigeonholes)
	{ Weapon = "Ranger", Pos = Vector3.new(98, 5.4, -11.04), Normal = Vector3.new(0, 0, -1) }, -- sun loggia back wall, past the rec door
	{ Weapon = "Shotgun", Pos = Vector3.new(130, 5.4, -8.96), Normal = Vector3.new(0, 0, 1) }, -- recreation hall south wall, east end
	{ Weapon = "MG", Pos = Vector3.new(-60, 5.4, -2.92), Normal = Vector3.new(0, 0, 1) }, -- seclusion ward south wall, between the workshop door and the first cell
	{ Weapon = "Coachgun", Pos = Vector3.new(0, 5.4, 46.92), Normal = Vector3.new(0, 0, -1) }, -- rear corridor north wall, between the two theatre doors
	{ Weapon = "Patriot", Pos = Vector3.new(-35.0, 21.4, 66), Normal = Vector3.new(1, 0, 0) }, -- theatre gallery west arm (a kept raised part, 2026-12-11), between the benches, by the Warden's office door
}
