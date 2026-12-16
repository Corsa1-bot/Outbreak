-- The car wash's fit-out, inside and out (user 2026-12-16: "do the carwash for now"): places the CarwashDress* kit props
-- (maps/LastStop/ls_carwash_dress.py, KIT=carwashdress, world coordinates) in Level1.Structure. Run by hand in Edit:
--   Remodel.assemble(imported, require(Build.CarwashDressKit), "CarwashDressKit"); CarwashDress.apply(workspace.Map.Level1)
local LookStains = require(script.Parent.LookStains)
local RoomDress = require(script.Parent.RoomDress)

local CarwashDress = {}

-- name, x0, x1, height, z0, z1 on the floor
local BOXES = {
	{ "Drums", 44.2, 46.5, 3.9, 43.6, 49.2 }, { "Bucket", 34, 35.3, 1.5, 7.5, 8.9 }, { "Cones", 44.9, 46.1, 2.6, 7.7, 8.9 },
	{ "BollardW", 33.9, 34.7, 3.5, 3.5, 4.3 }, { "BollardE", 45.3, 46.1, 3.5, 3.5, 4.3 }, { "RinseTank", 33.2, 35.6, 7.7, 50.8, 53.2 },
}

local Y = RoomDress.YAW
local WARM, TUBE = Color3.fromRGB(255, 222, 176), Color3.fromRGB(214, 236, 240)
-- pos, spot angle (nil = all round), brightness, range, colour, waits for the power
local LAMPS = {
	{ Vector3.new(40, 9.4, 10), nil, 0.36, 13, TUBE }, { Vector3.new(40, 9.4, 28), nil, 0.36, 13, TUBE }, { Vector3.new(41.5, 8.6, 45), nil, 0.42, 14, TUBE },
	{ Vector3.new(40, 9, 1.5), nil, 1, 17, WARM, true }, { Vector3.new(30.6, 9.4, 45), nil, 0.9, 15, WARM, true }, { Vector3.new(30.4, 9, 22), nil, 0.36, 14, WARM, true },
}

local IMG = LookStains.IMAGES
local BROWN, GREEN, SOOT = Color3.fromRGB(78, 64, 48), Color3.fromRGB(64, 74, 54), Color3.fromRGB(22, 21, 20)
-- image, x, y, z, yaw (nil = flat on the floor), w, h, colour, transparency
local STAINS = {
	{ IMG.mould, 46.28, 1.2, 25, Y.E, 6, 2.2, GREEN, 0.25 }, { IMG.mould, 33.72, 1.2, 18, Y.W, 6, 2.2, GREEN, 0.25 }, { IMG.damp, 33.64, 8.7, 31.4, Y.W, 3, 2.4, BROWN, 0.5 },
	{ IMG.splash, 43, 0.06, 47, nil, 3, 4, SOOT, 0.35 }, { IMG.fade, 40, 0.06, 45, nil, 5, 6, SOOT, 0.5 },
	{ IMG.damp, 32.34, 10.6, 18, Y.E, 4, 3, BROWN, 0.45 }, { IMG.mould, 32.34, 4.2, 26, Y.E, 7, 2, GREEN, 0.35 }, { IMG.mould, 45.4, 4.2, 50.66, Y.N, 3.4, 2, GREEN, 0.35 },
}

local function tone(p: MeshPart)
	local hue, sat, v = p.Color:ToHSV()
	if p.Material == Enum.Material.Plaster then -- the glossy panels: dull blue-green inside (the strips are cold and bright), pale grey-blue outside
		p.Color, p.Material, p.MaterialVariant = if p.Name:find("Outside") then Color3.fromRGB(172, 182, 178) else Color3.fromRGB(92, 114, 108), Enum.Material.SmoothPlastic, ""
	elseif p.Material == Enum.Material.Concrete then
		p.Color = Color3.fromHSV(0.12, 0.08, math.min(0.72, v * 1.25))
	elseif p.Material == Enum.Material.WoodPlanks then
		p.Color = Color3.fromHSV(hue, sat * 0.85, math.min(1, v * 1.4))
	elseif p.Name:find("Suds") then -- one white: the export splits it by shade
		p.Color = Color3.fromHSV(0.52, 0.04, math.clamp(v * 1.2, 0.8, 0.95))
	elseif p.Material == Enum.Material.SmoothPlastic and v > 0.3 and sat > 0.05 and sat < 0.4 and hue < 0.3 then
		p.Color = Color3.fromHSV(0.115, 0.14, math.min(0.92, 0.42 + 0.42 * v))
	elseif p.Material == Enum.Material.SmoothPlastic and v > 0.25 and sat < 0.3 then -- the steel
		p.Color, p.Reflectance = Color3.fromHSV(0.56, 0.05, math.min(0.85, v * 1.2)), 0.1
	elseif p.Material == Enum.Material.SmoothPlastic and v > 0.15 then
		p.Color = Color3.fromHSV(hue, sat * 0.85, math.min(1, v * 1.35))
	end
end

function CarwashDress.apply(level: Instance): string
	return RoomDress.apply(level, { Name = "CarwashDress", Ceil = 12.9, Boxes = BOXES, Lamps = LAMPS, Text = {}, Stains = STAINS, Tone = tone })
end

return CarwashDress
