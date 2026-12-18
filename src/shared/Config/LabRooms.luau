-- Map 3 (The Lab) zones for the client cull (World/MapCull, Lab branch). Box = {x0, x1, z0, z1, y0, y1} round each zone
-- (assets/design/Map3/HOOKS.md layout numbers); Sees = the zones you can look into from inside this one (windows,
-- viewports, open ways, the core's glass): those stay drawn whatever the distance (the distance rule still drops their
-- small props far off). A zone not in the list is drawn only within See studs of its box.
-- Camera in no box (a doorway, the stair shaft): every zone falls back to its See distance + the prop distance rule.
return {
	{ Zone = 2, Box = { -128, -24, 151, 219, -67, -25 }, See = 40, Sees = { 3, 8, 10 } }, -- Decon Halls (+ the stair down)
	{ Zone = 3, Box = { -100, 90, 203, 280, -67, -21 }, See = 40, Sees = { 2, 4, 5, 6, 7 } }, -- Specimen Wing
	{ Zone = 4, Box = { 70, 164, 272, 390, -67, -10 }, See = 40, Sees = { 3, 5, 6, 8 } }, -- Cafeteria (+ its stair)
	{ Zone = 5, Box = { -60, 130, 392, 496, -47, -3 }, See = 40, Sees = { 3, 4, 6, 7, 8 } }, -- Server Room + corridor
	{ Zone = 6, Box = { -76, 100, 278, 432, -71, 45 }, See = 60, Sees = { 3, 4, 5, 7, 8, 9 } }, -- Reactor Core + Rod Bay
	{ Zone = 7, Box = { -62, 32, 396, 498, -47, 15 }, See = 40, Sees = { 3, 5, 6, 9 } }, -- Observatory + its stair
	{ Zone = 8, Box = { -182, -60, 219, 462, -67, -17 }, See = 40, Sees = { 2, 5, 6, 10 } }, -- Staff block: hall, quarters, Vault Cell lift + pit
	{ Zone = 10, Box = { -182, -124, 188, 300, -47, -5 }, See = 40, Sees = { 2, 8 } }, -- Power Station
	{ Zone = 9, Box = { -13, 13, 434, 460, -1, 61 }, See = 40, Sees = { 6, 7 } }, -- Freight Lift
}
