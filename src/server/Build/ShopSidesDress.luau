-- The shop's alley, back and west outside walls (user 2026-12-16: "do the rest"): places the ShopSidesDress* kit props
-- (maps/LastStop/ls_shopsides_dress.py, KIT=shopsidesdress, world coordinates) in Level1.Structure. The front and the
-- inside are Build/SpawnDress, whose paint it shares. Run by hand in Edit:
--   Remodel.assemble(imported, require(Build.ShopSidesDressKit), "ShopSidesDressKit"); ShopSidesDress.apply(workspace.Map.Level1)
local LookStains = require(script.Parent.LookStains)
local RoomDress = require(script.Parent.RoomDress)
local SpawnDress = require(script.Parent.SpawnDress)

local ShopSidesDress = {}

-- name, x0, x1, height, z0, z1 on the floor
local BOXES = { { "Condensers", -24.2, -18.2, 2.8, 48.5, 50.2 }, { "Crates", 22.5, 24.4, 2.1, 48.8, 50.4 }, { "Crate", 1.3, 3.1, 1.1, 48.8, 50.2 } }

local Y = RoomDress.YAW
local WARM = Color3.fromRGB(255, 222, 176)
-- pos, spot angle (nil = all round), brightness, range, colour, waits for the power
local LAMPS = {
	{ Vector3.new(28.2, 9.6, 14.2), nil, 0.7, 14, WARM, true }, { Vector3.new(28.2, 9.6, 28.5), nil, 0.7, 14, WARM, true }, { Vector3.new(28.2, 9.6, 44), nil, 0.7, 14, WARM, true },
	{ Vector3.new(-8, 9.8, 51.6), nil, 0.9, 17, WARM, true }, { Vector3.new(-21, 8.6, 52.4), nil, 0.6, 14, WARM, true }, { Vector3.new(17, 8.6, 52), nil, 0.8, 15, WARM, true }, { Vector3.new(-28.4, 9.6, 34.2), nil, 0.8, 16, WARM, true },
}

local IMG = LookStains.IMAGES
local BROWN, GREEN, RUST = Color3.fromRGB(78, 64, 48), Color3.fromRGB(64, 74, 54), Color3.fromRGB(104, 62, 34)
-- image, x, y, z, yaw (nil = flat on the floor), w, h, colour, transparency
local STAINS = {
	{ IMG.mould, 25.8, 1.2, 14, Y.W, 7, 2.2, GREEN, 0.25 }, { IMG.mould, 25.8, 1.2, 43.6, Y.W, 6, 2.2, GREEN, 0.25 }, { IMG.damp, 25.64, 11, 24, Y.W, 4, 3, BROWN, 0.4 }, { IMG.rust, 25.64, 5, 26.2, Y.W, 1.6, 3, RUST, 0.4 },
	{ IMG.mould, 6, 1.2, 48.8, Y.N, 6, 2.2, GREEN, 0.25 }, { IMG.damp, -18, 11, 48.64, Y.N, 5, 3, BROWN, 0.4 }, { IMG.damp, 9, 11, 48.64, Y.N, 4, 3, BROWN, 0.45 }, { IMG.mould, -25.8, 1.2, 35, Y.E, 5, 2.2, GREEN, 0.25 },
}

function ShopSidesDress.apply(level: Instance): string
	return RoomDress.apply(level, { Name = "ShopSidesDress", Ceil = 13, Boxes = BOXES, Lamps = LAMPS, Text = {}, Stains = STAINS, Tone = SpawnDress.tone })
end

return ShopSidesDress
