-- The garage's fit-out, inside and out (user 2026-12-15: "start on garage interior and exterior same way"): places the
-- GarageDress* kit props (maps/LastStop/ls_garage_dress.py, KIT=garagedress, world coordinates) in Level1.Structure as
-- one Model "GarageDress". Run by hand in Edit:
--   Remodel.assemble(imported, require(Build.GarageDressKit), "GarageDressKit"); GarageDress.apply(workspace.Map.Level1)
local LookStains = require(script.Parent.LookStains)
local RoomDress = require(script.Parent.RoomDress)

local GarageDress = {}

local WALL = Color3.fromRGB(104, 112, 110) -- the garage's sheet walls, a touch lifted so the ribs read

-- name, x0, x1, height, z0, z1 on the floor
local BOXES = {
	{ "ToolBench", -27.7, -25.5, 3.1, 9.1, 14.8 }, { "EngineCrane", -53.4, -49.6, 5, 24.4, 29.5 }, { "Bottles", -45.1, -42.9, 5, -11.5, -9.7 },
	{ "BollardW", -59.9, -59.1, 3.5, -14.5, -13.7 }, { "BollardM", -44.4, -43.6, 3.5, -14.5, -13.7 }, { "BollardE", -28.8, -28, 3.5, -14.5, -13.7 },
	{ "TyreHeap", -52.4, -47.7, 1.9, 30.5, 33 }, { "Pallets", -42, -37.4, 1.4, 30.5, 33 }, { "LotDrums", -45.4, -41.9, 3, 30.5, 32.7 }, { "Ladder", -57.2, -55.2, 8, 30.5, 31.4 },
}

local Y = RoomDress.YAW
local WARM, TUBE = Color3.fromRGB(255, 222, 176), Color3.fromRGB(226, 238, 232)
-- pos, spot angle (nil = all round), brightness, range, colour, waits for the power
local LAMPS = {
	{ Vector3.new(-28.4, 7.4, 11.9), nil, 0.7, 11, WARM }, { Vector3.new(-36, 9, 24.6), nil, 0.6, 13, TUBE }, { Vector3.new(-51.5, 8, 23.6), nil, 0.6, 12, TUBE },
	{ Vector3.new(-57.6, 8, 11), nil, 0.5, 12, TUBE }, { Vector3.new(-44, 8.6, -7), nil, 0.5, 12, TUBE }, { Vector3.new(-30.4, 8.5, -6), nil, 0.45, 11, WARM },
	{ Vector3.new(-52, 12.4, -17), nil, 1, 18, WARM, true }, { Vector3.new(-36, 12.4, -17), nil, 1, 18, WARM, true }, { Vector3.new(-19.8, 9, -6), nil, 0.9, 16, WARM, true },
	{ Vector3.new(-52, 9.6, 35), nil, 0.9, 17, WARM, true }, { Vector3.new(-37, 9.6, 35), nil, 0.9, 17, WARM, true }, { Vector3.new(-67, 8.4, 10), nil, 0.8, 15, WARM, true },
}

local CREAM = Color3.fromRGB(232, 222, 192)
-- bay numbers on the door barrels' wall outside: the only writing
local TEXT = {
	{ Vector3.new(-46.6, 14.5, -12.72), Y.S, 1.3, 1.5, { { "1", CREAM } } }, { Vector3.new(-30.6, 14.5, -12.72), Y.S, 1.3, 1.5, { { "2", CREAM } } },
}

local IMG = LookStains.IMAGES
local BROWN, GREEN, SOOT, RUST = Color3.fromRGB(78, 64, 48), Color3.fromRGB(64, 74, 54), Color3.fromRGB(22, 21, 20), Color3.fromRGB(104, 62, 34)
-- image, x, y, z, yaw (nil = flat on the floor), w, h, colour, transparency: each where that stain would form
local STAINS = {
	{ IMG.splash, -51.5, 0.08, 25.2, nil, 4, 4, SOOT, 0.2 }, { IMG.fade, -28.8, 0.08, 12, nil, 4, 7, SOOT, 0.4 }, { IMG.fade, -52, 0.09, 13, nil, 5, 11, SOOT, 0.45 }, { IMG.splash, -28.6, 0.08, -6.6, nil, 4, 5, SOOT, 0.3 },
	{ IMG.damp, -38, 14.2, -12.64, Y.S, 6, 2.2, BROWN, 0.3 }, { IMG.rust, -43.2, 8, -12.68, Y.S, 1.3, 6, RUST, 0.3 }, { IMG.mould, -26.8, 1.4, -12.74, Y.S, 3.4, 2.2, GREEN, 0.2 },
	{ IMG.damp, -24.3, 9.6, 3.6, Y.W, 4.6, 4, BROWN, 0.35 }, { IMG.mould, -24.26, 1.3, -8, Y.W, 6, 2.2, GREEN, 0.2 },
	{ IMG.damp, -50, 9.3, 30.7, Y.N, 4, 3, BROWN, 0.3 }, { IMG.damp, -38, 9.3, 30.7, Y.N, 4, 3, BROWN, 0.35 }, { IMG.mould, -33, 1.3, 30.74, Y.N, 6, 2.2, GREEN, 0.15 }, { IMG.scuff, -47, 1.2, 30.74, Y.N, 5, 2, SOOT, 0.3 },
	{ IMG.mould, -62.74, 1.3, 9, Y.E, 7, 2.2, GREEN, 0.15 }, { IMG.damp, -62.7, 9.2, 9, Y.E, 4, 3, BROWN, 0.35 },
}

local function tone(p: MeshPart)
	local hue, sat, v = p.Color:ToHSV()
	if p.Material == Enum.Material.Plaster then -- the ribs take the wall's own paint
		p.Color, p.Material, p.MaterialVariant = WALL, Enum.Material.SmoothPlastic, ""
	elseif p.Material == Enum.Material.Concrete then
		p.Color = Color3.fromHSV(0.12, 0.08, math.min(0.72, v * 1.25))
	elseif p.Material == Enum.Material.Cardboard then
		p.Color = Color3.fromHSV(hue, sat * 0.85, math.min(0.8, v * 1.5))
	elseif p.Material == Enum.Material.WoodPlanks then
		p.Color = Color3.fromHSV(hue, sat * 0.85, math.min(1, v * 1.4))
	elseif p.Material == Enum.Material.SmoothPlastic and v > 0.3 and sat < 0.4 and hue < 0.3 and (p.Name:find("Walls") or p.Name:find("Outside") or p.Name:find("Roof")) then
		p.Color = Color3.fromHSV(0.12, 0.17, 0.42 + 0.36 * v) -- one old cream: the export splits it into greens and greys
	elseif p.Material == Enum.Material.SmoothPlastic and v > 0.15 then
		p.Color = Color3.fromHSV(hue, sat * 0.85, math.min(1, v * 1.35))
	end
end

function GarageDress.apply(level: Instance): string
	return RoomDress.apply(level, { Name = "GarageDress", Ceil = 14.5, Boxes = BOXES, Lamps = LAMPS, Text = TEXT, Stains = STAINS, Tone = tone })
end

return GarageDress
