-- The diner's fit-out, inside and out (user 2026-12-15: "do the pump outside area now then the diner"): places the
-- DinerDress* kit props (maps/LastStop/ls_diner_dress.py, KIT=dinerdress, world coordinates) in Level1.Structure. Run by
-- hand in Edit:
--   Remodel.assemble(imported, require(Build.DinerDressKit), "DinerDressKit"); DinerDress.apply(workspace.Map.Level1)
local LookStains = require(script.Parent.LookStains)
local RoomDress = require(script.Parent.RoomDress)

local DinerDress = {}

-- name, x0, x1, height, z0, z1 on the floor
local BOXES = {
	{ "Bench", 68.4, 75.2, 4.1, -20.6, -18.5 }, { "Table", 70.5, 73.1, 2.9, -24.5, -20.6 },
	{ "PieCooler", 61.2, 64, 6.5, -39.5, -37.4 }, { "CoatStand", 72.7, 73.7, 6, -38.8, -37.8 }, { "Sacks", 68.9, 71.1, 1.9, -8.3, -6.5 },
	{ "NewsBoxes", 37.8, 39.5, 3.6, -18.2, -14.7 }, { "StreetBench", 37.4, 39.5, 3.2, -35, -29.4 },
}

local Y = RoomDress.YAW
local WARM, TUBE = Color3.fromRGB(255, 222, 176), Color3.fromRGB(226, 238, 232)
-- pos, spot angle (nil = all round), brightness, range, colour, waits for the power
local LAMPS = {
	{ Vector3.new(50, 8.4, -27), nil, 0.5, 15, TUBE }, { Vector3.new(71.5, 8.4, -26), nil, 0.55, 15, TUBE }, { Vector3.new(56, 8.6, -11.4), nil, 0.5, 13, WARM },
	{ Vector3.new(69, 9.6, -28), nil, 0.7, 16, WARM, true }, { Vector3.new(52, 9.6, -27.5), nil, 0.6, 15, WARM, true }, { Vector3.new(62.6, 4.6, -36.8), nil, 0.7, 8, TUBE, true }, { Vector3.new(53, 9.2, -8.6), nil, 0.6, 10, WARM, true },
	{ Vector3.new(37.8, 8.8, -24), nil, 1.1, 16, WARM, true }, { Vector3.new(35.4, 8.4, -11), nil, 0.6, 13, WARM, true }, { Vector3.new(60, 9, -44.6), nil, 0.9, 18, WARM, true },
}

local IMG = LookStains.IMAGES
local BROWN, GREEN, SOOT = Color3.fromRGB(78, 64, 48), Color3.fromRGB(64, 74, 54), Color3.fromRGB(22, 21, 20)
-- image, x, y, z, yaw (nil = flat on the floor), w, h, colour, transparency
local STAINS = {
	{ IMG.fade, 73.5, 0.1, -27, nil, 8, 5, SOOT, 0.55 }, { IMG.fade, 62, 0.1, -12, nil, 7, 4, SOOT, 0.5 }, { IMG.damp, 76.1, 9.9, -18.44, Y.S, 3, 2.6, BROWN, 0.45 }, { IMG.damp, 44.6, 10.4, -39.44, Y.N, 3.2, 2, BROWN, 0.45 },
	{ IMG.damp, 43.6, 11.4, -40.64, Y.S, 4, 2.4, BROWN, 0.45 }, { IMG.damp, 77, 8, -40.64, Y.S, 3, 3.2, BROWN, 0.45 }, { IMG.mould, 60, 4.2, -40.64, Y.S, 6, 2, GREEN, 0.4 }, { IMG.mould, 39.34, 4.2, -9, Y.E, 4, 2, GREEN, 0.4 },
}

local function tone(p: MeshPart)
	local hue, sat, v = p.Color:ToHSV()
	if p.Material == Enum.Material.Concrete then
		p.Color = Color3.fromHSV(0.12, 0.08, math.min(0.72, v * 1.25))
	elseif p.Material == Enum.Material.Plaster then -- enamel panels, repainted walls
		p.Color, p.Material, p.MaterialVariant = Color3.fromRGB(196, 180, 152), Enum.Material.SmoothPlastic, ""
	elseif p.Material == Enum.Material.Fabric then -- flour sacks
		p.Color = Color3.fromHSV(0.1, 0.28, 0.62)
	elseif p.Material == Enum.Material.WoodPlanks then
		p.Color = Color3.fromHSV(hue, sat * 0.85, math.min(1, v * 1.4))
	elseif p.Material == Enum.Material.SmoothPlastic and v > 0.3 and sat > 0.05 and sat < 0.4 and hue < 0.3 then
		p.Color = Color3.fromHSV(0.115, 0.16, math.min(0.92, 0.42 + 0.42 * v))
	elseif p.Material == Enum.Material.SmoothPlastic and v > 0.25 and sat < 0.3 then -- the bright work
		p.Color, p.Reflectance = Color3.fromHSV(0.56, 0.05, math.min(0.88, v * 1.25)), 0.12
	elseif p.Material == Enum.Material.SmoothPlastic and v > 0.15 then
		p.Color = Color3.fromHSV(hue, sat * 0.85, math.min(1, v * 1.4))
	end
end

function DinerDress.apply(level: Instance): string
	return RoomDress.apply(level, { Name = "DinerDress", Ceil = 12.1, Boxes = BOXES, Lamps = LAMPS, Text = {}, Stains = STAINS, Tone = tone })
end

return DinerDress
