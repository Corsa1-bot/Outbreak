-- The spawn shop's fit-out (user 2026-12-15: "the map lacks wall detail inside and outside aswell as depth in the rooms"):
-- places the SpawnDress* kit props (maps/LastStop/ls_spawn_dress.py, KIT=spawndress, modelled in world coordinates) in
-- Level1.Structure as one Model "SpawnDress", with colliders, lamps, text and stains. Run by hand in Edit:
--   Remodel.assemble(imported, require(Build.SpawnDressKit), "SpawnDressKit"); SpawnDress.apply(workspace.Map.Level1)
-- It only replaces its own model: hand edits in the shop stay.
local LookStains = require(script.Parent.LookStains)
local RoomDress = require(script.Parent.RoomDress)

local SpawnDress = {}

local CEIL = 11
local WALL = Color3.fromRGB(112, 140, 112) -- the shop's plaster (Static_Walls)
local BRICK = Color3.fromRGB(150, 112, 90)

-- name, x0, x1, height, z0, z1 on the floor
local BOXES = {
	{ "Vendor", -24.5, -22.4, 6.6, 8.8, 11.2 }, { "BottleCases", -24.2, -18.7, 2.4, 45.8, 47.5 }, { "Delivery", 20.1, 24.5, 2.7, 8.5, 10.6 },
	{ "Bin", 22.7, 24.5, 2.6, 11.6, 13.2 }, { "MotorCounter", 22.7, 24.5, 8, 25.4, 31.6 }, { "Bench", -24.5, -23.4, 1.6, 30.6, 34.1 },
	{ "Phone", -24.5, -23.5, 7, 34.2, 36 }, { "Radiator", -10.4, -5.4, 2, 8.5, 9.3 }, { "Magazines", 5.5, 10.5, 1.9, 8.5, 9.7 },
	{ "Gum", 11, 12.4, 3.4, 8.5, 9.6 }, { "Postcards", -12.3, -11.2, 5.1, 8.5, 10.1 },
	{ "Condenser", 21.9, 24.5, 2.8, 5.9, 7.5 }, { "GasCage", -24.5, -20.3, 4, 5.7, 7.5 },
}

local N, S, W, E = 180, 0, -90, 90 -- which way a card on that wall turns; the outside front is S too
local WARM = Color3.fromRGB(255, 222, 176)
-- pos, spot angle (nil = all round), brightness, range, colour, waits for the power (the shop runs on its tubes' supply)
local LAMPS = {
	{ Vector3.new(15.5, 9.8, 17), 110, 0.9, 14, WARM }, { Vector3.new(15.5, 9.8, 22), 110, 0.9, 14, WARM },
	{ Vector3.new(21.4, 8.2, 28.5), nil, 0.55, 11, WARM }, { Vector3.new(-21.4, 8, 33.4), nil, 0.5, 11, WARM },
	{ Vector3.new(-21, 6, 11), nil, 0.5, 10, Color3.fromRGB(196, 224, 255) }, { Vector3.new(8.6, 8, 12.6), nil, 0.4, 10, WARM }, { Vector3.new(-20.8, 8, 45), nil, 0.35, 9, WARM },
	{ Vector3.new(10.4, 7.6, 19.5), nil, 0.5, 11, WARM }, { Vector3.new(20.6, 8, 11.6), nil, 0.5, 10, WARM }, { Vector3.new(9, 8.2, 43.4), nil, 0.45, 11, WARM },
	-- the road side: out in front of the wall, so the light lies on the boards and not only on the ground
	{ Vector3.new(-21, 9.4, 3.6), nil, 1.1, 17, WARM, true }, { Vector3.new(-9, 9.4, 3.2), nil, 0.9, 16, WARM, true }, { Vector3.new(9, 9.4, 3.2), nil, 0.9, 16, WARM, true }, { Vector3.new(21, 9.4, 3.6), nil, 1.1, 17, WARM, true },
}

local CREAM, INK, RED = Color3.fromRGB(232, 222, 192), Color3.fromRGB(30, 30, 28), Color3.fromRGB(176, 44, 36)
-- pos, yaw, w, h, lines { text, colour }
local TEXT = {
	{ Vector3.new(24.04, 7.61, 28.5), E, 5.6, 0.72, { { "MOTOR SUPPLIES", CREAM } } },
	{ Vector3.new(-22.42, 5.78, 10), W, 1.9, 0.6, { { "ICE COLD", RED } } },
	{ Vector3.new(0, 13.8, 6.44), S, 22, 1.4, { { "LAST STOP   FOOD   GAS", CREAM } } },
}

local IMG = LookStains.IMAGES
local BROWN, GREEN, SOOT, RUST = Color3.fromRGB(78, 64, 48), Color3.fromRGB(64, 74, 54), Color3.fromRGB(22, 21, 20), Color3.fromRGB(104, 62, 34)
-- image, x, y, z, yaw (nil = flat on the floor), w, h, colour, transparency: each where that stain would form
local STAINS = {
	{ IMG.damp, -24.47, 8.4, 33, W, 4.4, 4, BROWN, 0.2 }, { IMG.scuff, -24.35, 1.5, 26.8, W, 4, 2.2, SOOT, 0.3 },
	{ IMG.fade, -24.47, 6.6, 13.4, W, 3.6, 4.6, BROWN, 0.3 }, { IMG.damp, 24.47, 8.6, 43.2, E, 4.6, 3.8, BROWN, 0.2 }, 
	{ IMG.damp, 9.2, 8.4, 47.47, S, 4.4, 4, BROWN, 0.2 }, 
	{ IMG.soot, -8, 4.4, 8.53, N, 4.6, 3.6, SOOT, 0.35 }, { IMG.scuff, -16, 1.4, 8.65, N, 5, 2, SOOT, 0.3 }, 
	{ IMG.fade, 0, 0.17, 13.6, nil, 9, 7, SOOT, 0.35 }, { IMG.scuff, 12.2, 0.18, 19.4, nil, 4, 8, SOOT, 0.35 }, { IMG.splash, -21.6, 0.16, 10.4, nil, 4.4, 4, BROWN, 0.25 }, { IMG.splash, -21.4, 0.16, 44.6, nil, 5, 4, BROWN, 0.3 }, 
	{ IMG.rust, -11.1, 6, 7.17, S, 1.2, 5, RUST, 0.25 }, { IMG.damp, 22.4, 10.8, 7.4, S, 5, 3, BROWN, 0.25 }, { IMG.mould, -16, 1.2, 7.3, S, 6, 2, GREEN, 0.15 }, { IMG.splash, 8, 1.1, 7.3, S, 5, 2, SOOT, 0.2 }, { IMG.damp, -22.2, 11, 7.4, S, 5, 2.6, BROWN, 0.25 },
}

local function tone(p: MeshPart)
	if p.Material == Enum.Material.Plaster then -- flakes of the wall's own paint
		p.Color, p.MaterialVariant = WALL:Lerp(Color3.new(), 0.1), "LK_WallPlaster"
	end
	local hue, sat, v = p.Color:ToHSV()
	if p.Material == Enum.Material.Concrete and sat > 0.3 then -- bricks: dusty brown; the palette's red read as blood behind the plaster
		p.Color = BRICK:Lerp(Color3.new(), math.clamp(0.55 - v, 0, 0.3))
	elseif p.Material == Enum.Material.Concrete then -- piers, caps
		p.Color = Color3.fromHSV(0.12, 0.1, math.min(0.8, v * 1.35))
	elseif p.Material == Enum.Material.SmoothPlastic and v > 0.3 and sat < 0.4 and (p.Name:find("Walls") or p.Name:find("Outside")) then
		p.Color = Color3.fromHSV(0.12, 0.17, 0.5 + 0.36 * v) -- one old cream: the export splits it into greens and greys
	elseif p.Material == Enum.Material.Cardboard then
		p.Color = Color3.fromHSV(hue, sat * 0.85, math.min(0.8, v * 1.5))
	elseif p.Material == Enum.Material.SmoothPlastic and v > 0.2 then -- paint lies in the room's corners: lift it
		p.Color = Color3.fromHSV(hue, sat * 0.9, math.min(1, v * 1.35))
	elseif p.Material == Enum.Material.WoodPlanks then
		p.Color = Color3.fromHSV(hue, sat * 0.85, math.min(1, v * 1.4))
	end
end

SpawnDress.tone = tone -- Build/ShopSidesDress wears the same paint

-- The 8-stud ceiling squares run x -25..23 but the east wall stands at 24.5: a 1.5 strip showed the dark plenum over the
-- cornice the whole length of the room (user 2026-12-17, picture over the cigarette wall). Tiles cut to fit, the cross bars
-- carried on to the wall, in the grid's own colours. Named CeilGrid* so Services/CeilingCaps closes it over the head too.
local EDGE = { x0 = 23, x1 = 24.55, z0 = 8, z1 = 48, bar = 4 }
function SpawnDress.ceilingEdge(level: Instance): string
	local grid
	for _, d in level.Structure:GetDescendants() do
		if d:IsA("Model") and d.Name == "CeilGrid" then
			local at = d:GetPivot().Position
			if math.abs(at.X - 19) < 0.5 and at.Z > 8 and at.Z < 48 then
				grid = d
				break
			end
		end
	end
	if not grid then
		return "no shop ceiling grid at x 19"
	end
	local old = grid.Parent:FindFirstChild("CeilGridEdge")
	if old then
		old:Destroy()
	end
	local tile, bar
	for _, p in grid:GetChildren() do
		if p:IsA("BasePart") and p.Material == Enum.Material.Metal then
			bar = p
		elseif p:IsA("BasePart") then
			tile = p
		end
	end
	local m = Instance.new("Model")
	m.Name = "CeilGridEdge"
	local function piece(like: BasePart?, size: Vector3, at: Vector3)
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Size, p.CFrame = size, CFrame.new(at)
		if like then
			p.Color, p.Material, p.MaterialVariant = like.Color, like.Material, like.MaterialVariant
		end
		p.Parent = m
	end
	local w = EDGE.x1 - EDGE.x0
	for z = EDGE.z0, EDGE.z1 - EDGE.bar, EDGE.bar do -- one cut tile per bay, between the bars
		piece(tile, Vector3.new(w, 0.02, EDGE.bar - 0.1), Vector3.new(EDGE.x0 + w / 2, CEIL - 0.02, z + EDGE.bar / 2))
	end
	for z = EDGE.z0, EDGE.z1, EDGE.bar do
		piece(bar, Vector3.new(w, 0.06, 0.08), Vector3.new(EDGE.x0 + w / 2, CEIL - 0.03, z))
	end
	m.Parent = grid.Parent
	return ("%d ceiling pieces along the east wall"):format(#m:GetChildren())
end

function SpawnDress.apply(level: Instance): string
	local r = RoomDress.apply(level, { Name = "SpawnDress", Ceil = CEIL, Boxes = BOXES, Lamps = LAMPS, Text = TEXT, Stains = STAINS, Tone = tone })
	return r .. ", " .. SpawnDress.ceilingEdge(level)
end

return SpawnDress
