-- The laundromat's fit-out (user 2026-12-16: "do the rest of the map like this"): places the LaundryDress* kit props
-- (maps/LastStop/ls_laundry_dress.py, KIT=laundrydress, world coordinates) in Level1.Structure. Run by hand in Edit:
--   Remodel.assemble(imported, require(Build.LaundryDressKit), "LaundryDressKit"); LaundryDress.apply(workspace.Map.Level1)
local RoomDress = require(script.Parent.RoomDress)
local SpawnDress = require(script.Parent.SpawnDress)

local LaundryDress = {}

-- name, x0, x1, height, z0, z1 on the floor
local BOXES = {
	{ "Seats", 84.5, 86.3, 2.6, -25.9, -22.1 }, { "Folding", 99.7, 105.1, 3.1, -18.4, -16.5 }, { "Boiler", 84.6, 87, 6, -39.5, -37.1 },
}
local COLD, WARM = Color3.fromRGB(214, 226, 214), Color3.fromRGB(255, 214, 160)
-- pos, spot angle (nil = all round), brightness, range, colour, waits for the power
local LAMPS = {
	{ Vector3.new(90, 8.6, -25), nil, 0.6, 15, COLD, true }, { Vector3.new(99, 8.6, -25), nil, 0.6, 15, COLD, true },
	{ Vector3.new(95, 7.8, -35.5), nil, 0.45, 12, WARM, true },
}

function LaundryDress.apply(level: Instance): string
	return RoomDress.apply(level, { Name = "LaundryDress", Ceil = 9.8, Boxes = BOXES, Lamps = LAMPS, Text = {}, Stains = {}, Tone = SpawnDress.tone })
end

return LaundryDress
