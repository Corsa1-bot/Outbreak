-- Last Stop's closed rooms (every one under a roof): who can see in from how far (Client World/MapCull), and whose props
-- need no moon shadow (Build/MapShadows). x0, x1, z0, z1 = outer faces, y = roof; See = studs from the room's box at
-- which its inside is still drawn from outdoors (user 2026-12-16: 34-75 popped in view, "distance is too small").
return {
	{ Name = "Shop", Box = { -25.5, 25.5, 7.5, 48.5, 14 }, See = 120, Dress = "SpawnDress", Folders = { "Shop", "ShopCeil" } },
	{ Name = "Garage", Box = { -62.5, -24.5, -12.5, 30.5, 16 }, See = 120, Dress = "GarageDress", Folders = { "Garage" } },
	{ Name = "Diner", Box = { 39.5, 80.5, -40.5, -5.5, 13 }, See = 120, Dress = "DinerDress", Folders = { "Diner" } },
	{ Name = "CarWash", Box = { 32.5, 47.5, 5.5, 50.5, 13 }, See = 120, Dress = "CarwashDress", Folders = { "CarWash" } },
	{ Name = "Laundry", Box = { 83.5, 106.5, -40.5, -15.5, 10 }, See = 120, Dress = "LaundryDress", Folders = { "Laundry" } },
	{ Name = "MotelN", Box = { 106.5, 140.5, -40.5, -15.5, 20 }, See = 120, Folders = {} },
	{ Name = "MotelE", Box = { 139.5, 164.5, -40.5, 44.5, 20 }, See = 120, Folders = {} },
}
