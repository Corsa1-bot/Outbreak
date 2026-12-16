-- The forecourt's fit-out (user 2026-12-15: "do the pump outside area now then the diner"): places the PumpsDress* kit
-- props (maps/LastStop/ls_pumps_dress.py, KIT=pumpsdress, world coordinates) in Level1.Structure. Run by hand in Edit:
--   Remodel.assemble(imported, require(Build.PumpsDressKit), "PumpsDressKit"); PumpsDress.apply(workspace.Map.Level1)
local LookStains = require(script.Parent.LookStains)
local RoomDress = require(script.Parent.RoomDress)

local PumpsDress = {}

-- name, x0, x1, height, z0, z1 on the floor
local BOXES: { { any } } = {
	{ "PropaneTank", -60.8, -54.9, 4.6, -26.7, -15.3 }, { "AirIsland", 29.9, 33.1, 4, -19.3, -5.7 },
	-- the flower beds are the real brick, stepped over (user 2026-12-16: "super low down but it has an invisible barrier"); only the sign's piers block
	{ "RoadBed", -4.05, 11.05, 0.92, -43.85, -40.75, 0, true }, { "PylonBed", -27.25, -16.75, 1.12, -44.15, -39.85, 20, true },
	{ "PylonPier", -26.207, -23.807, 3.86, -42.106, -39.706, 20 }, { "PylonPier", -20.193, -17.793, 3.86, -44.294, -41.894, 20 },
}
for _, x in { -14.95, -4.05, 10.05, 20.95 } do
	for _, z in { -26, -16 } do
		table.insert(BOXES, { "Hoop", x - 0.25, x + 0.25, 3.2, z - 1.55, z + 1.55 })
	end
end

local Y = RoomDress.YAW
local WARM = Color3.fromRGB(255, 216, 164)
-- pos, spot angle (nil = all round), brightness, range, colour, waits for the power
local LAMPS = {
	{ Vector3.new(-12, 15.2, -21), 130, 1.5, 24, WARM }, { Vector3.new(18, 15.2, -21), 130, 1.5, 24, WARM }, { Vector3.new(3, 15.2, -30), 130, 1.3, 24, WARM }, { Vector3.new(3, 15.2, -12), 130, 1.3, 24, WARM },
	{ Vector3.new(31.5, 11, -13.4), nil, 1.1, 20, WARM, true }, { Vector3.new(-53, 8, -21), nil, 0.7, 15, WARM, true }, { Vector3.new(3, 19.4, -36.6), nil, 0.9, 14, WARM, true }, { Vector3.new(-22, 7, -46.5), nil, 0.6, 14, WARM, true },
}

local INK = Color3.fromRGB(34, 62, 56)
-- the pump numbers on their discs: the only writing
local TEXT = {}
for i, c in { { -7, -26 }, { -7, -16 }, { 13, -26 }, { 13, -16 } } do
	for e = -1, 1, 2 do
		table.insert(TEXT, { Vector3.new(c[1], 10.4, c[2] + e * 0.84), if e < 0 then Y.S else Y.N, 1.1, 1.2, { { tostring(i), INK } } })
	end
end

local IMG = LookStains.IMAGES
local BROWN, GREEN, SOOT, RUST = Color3.fromRGB(78, 64, 48), Color3.fromRGB(64, 74, 54), Color3.fromRGB(22, 21, 20), Color3.fromRGB(104, 62, 34)
-- image, x, y, z, yaw (nil = flat on the floor), w, h, colour, transparency
local STAINS = {
	{ IMG.splash, -11, 0.08, -29.4, nil, 4.5, 4, SOOT, 0.25 }, { IMG.splash, 17.5, 0.08, -12.6, nil, 4, 4.5, SOOT, 0.3 }, { IMG.fade, -11, 0.09, -21, nil, 9, 5, SOOT, 0.5 }, { IMG.fade, 17, 0.09, -21, nil, 9, 5, SOOT, 0.5 },
	{ IMG.splash, -36, 0.08, -24, nil, 5, 5, SOOT, 0.35 }, { IMG.fade, 26.5, 0.08, -25, nil, 7, 8, SOOT, 0.55 }, { IMG.mould, -56, 0.32, -23, nil, 2, 3, GREEN, 0.3 },
	{ IMG.damp, -13, 17.8, -34.5, Y.S, 4, 2.4, BROWN, 0.45 }, { IMG.damp, 19, 17.8, -34.5, Y.S, 3.4, 2.4, BROWN, 0.5 }, { IMG.rust, -10, 17.8, -7.5, Y.N, 2, 2.4, RUST, 0.45 },
}

local function tone(p: MeshPart)
	local hue, sat, v = p.Color:ToHSV()
	if p.Material == Enum.Material.Grass then
		p.Color = Color3.fromHSV(0.3, 0.42, math.clamp(v * 0.95, 0.2, 0.6))
	elseif p.Material == Enum.Material.Concrete then
		p.Color = if sat > 0.3 then Color3.fromHSV(0.03, 0.42, math.min(0.6, v * 1.25)) else Color3.fromHSV(0.12, 0.08, math.min(0.72, v * 1.25))
	elseif p.Material == Enum.Material.SmoothPlastic and v > 0.3 and sat > 0.05 and sat < 0.4 and hue < 0.3 then
		p.Color = Color3.fromHSV(0.12, 0.14, 0.46 + 0.4 * v)
	elseif p.Material == Enum.Material.SmoothPlastic and v > 0.25 and sat < 0.3 then -- one steel: the export splits it into blues and greys
		p.Color = Color3.fromHSV(0.55, 0.06, math.clamp(v * 1.2, 0.5, 0.8))
	elseif p.Material == Enum.Material.SmoothPlastic and v > 0.15 then
		p.Color = Color3.fromHSV(hue, sat * 0.85, math.min(1, v * 1.3))
	end
end

local SPEC = { Name = "PumpsDress", Ceil = 15.4, Boxes = BOXES, Lamps = LAMPS, Text = TEXT, Stains = STAINS, Tone = tone }

function PumpsDress.apply(level: Instance): string
	return RoomDress.apply(level, SPEC)
end

-- only the invisible boxes again, the looks stay as they are
function PumpsDress.colliders(level: any)
	RoomDress.colliders(level.Structure.PumpsDress, SPEC)
end

return PumpsDress
