-- The motel's two fronts over the pool (user 2026-12-16): places the MotelDress* kit props (maps/LastStop/ls_motel_dress.py,
-- KIT=moteldress, world coordinates) in Level1.Structure. Only the faces the court sees. Run by hand in Edit:
--   Remodel.assemble(imported, require(Build.MotelDressKit), "MotelDressKit"); MotelDress.apply(workspace.Map.Level1)
local RoomDress = require(script.Parent.RoomDress)

local MotelDress = {}

-- the fronts are the old wall's own green-grey plaster, a step lighter so the piers read
local function tone(p: MeshPart)
	if p.Material == Enum.Material.Plaster then
		local _, _, v = p.Color:ToHSV()
		p.Color = Color3.fromHSV(0.2, 0.12, math.min(0.66, v * 0.95))
	elseif p.Material == Enum.Material.WoodPlanks then
		p.Color = Color3.fromRGB(84, 66, 52)
	end
end

function MotelDress.apply(level: Instance): string
	return RoomDress.apply(level, { Name = "MotelDress", Ceil = 20, Boxes = {}, Lamps = {}, Text = {}, Stains = {}, Tone = tone })
end

return MotelDress
