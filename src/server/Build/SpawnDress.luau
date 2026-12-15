-- The spawn shop's fit-out (user 2026-12-15: "the map lacks wall detail inside and outside aswell as depth in the rooms"):
-- places the SpawnDress* kit props (maps/LastStop/ls_spawn_dress.py, KIT=spawndress, modelled in world coordinates) in
-- Level1.Structure as one Model "SpawnDress", with colliders, lamps, text and stains. Run by hand in Edit:
--   Remodel.assemble(imported, require(Build.SpawnDressKit), "SpawnDressKit"); SpawnDress.apply(workspace.Map.Level1)
-- It only replaces its own model: hand edits in the shop stay.
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local BunkerDress = require(script.Parent.BunkerDress)
local LookStains = require(script.Parent.LookStains)
local invisible = BunkerDress.invisible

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
-- pos, spot angle (nil = all round), brightness, range, colour
local LAMPS = {
	{ Vector3.new(15.5, 8, 17), 110, 1.1, 13, WARM }, { Vector3.new(15.5, 8, 22), 110, 1.1, 13, WARM },
	{ Vector3.new(21.4, 8.2, 28.5), nil, 0.55, 11, WARM }, { Vector3.new(-21.4, 8, 33.4), nil, 0.5, 11, WARM },
	{ Vector3.new(-21, 6, 11), nil, 0.5, 10, Color3.fromRGB(196, 224, 255) }, { Vector3.new(8.6, 8, 12.6), nil, 0.4, 10, WARM }, { Vector3.new(-20.8, 8, 45), nil, 0.35, 9, WARM },
{ Vector3.new(10.4, 7.6, 19.5), nil, 0.5, 11, WARM }, { Vector3.new(20.6, 8, 11.6), nil, 0.5, 10, WARM }, { Vector3.new(9, 8.2, 43.4), nil, 0.45, 11, WARM },
	-- the road side: out in front of the wall, so the light lies on the boards and not only on the ground
	{ Vector3.new(-21, 9.4, 3.6), nil, 1.1, 17, WARM }, { Vector3.new(-9, 9.4, 3.2), nil, 0.9, 16, WARM }, { Vector3.new(9, 9.4, 3.2), nil, 0.9, 16, WARM }, { Vector3.new(21, 9.4, 3.6), nil, 1.1, 17, WARM },
}

local CREAM, INK, RED = Color3.fromRGB(232, 222, 192), Color3.fromRGB(30, 30, 28), Color3.fromRGB(176, 44, 36)
-- pos, yaw, w, h, lines { text, colour }
local TEXT = {
	{ Vector3.new(24.04, 7.61, 28.5), E, 5.6, 0.72, { { "MOTOR SUPPLIES", CREAM } } },
	{ Vector3.new(12.97, 8.75, 19.5), E, 7, 0.72, { { "PAY  HERE", CREAM } } },
	{ Vector3.new(24.36, 7.5, 12.2), E, 2.6, 1.1, { { "LAST STOP", CREAM }, { "MOTOR OIL", CREAM } } },
	{ Vector3.new(-22.4, 4.45, 7.36), S, 2.2, 0.56, { { "BOTTLED GAS", CREAM } } },
	{ Vector3.new(-22.42, 5.78, 10), W, 1.9, 0.6, { { "ICE COLD", RED } } },
	{ Vector3.new(-23.5, 6.8, 35.1), W, 1.6, 0.3, { { "TELEPHONE", CREAM } } },
	{ Vector3.new(0, 13.8, 6.44), S, 22, 1.4, { { "LAST STOP   FOOD   GAS", CREAM } } },
}

local IMG = LookStains.IMAGES
local BROWN, GREEN, SOOT, RUST = Color3.fromRGB(78, 64, 48), Color3.fromRGB(64, 74, 54), Color3.fromRGB(22, 21, 20), Color3.fromRGB(104, 62, 34)
-- image, x, y, z, yaw (nil = flat on the floor), w, h, colour, transparency: each where that stain would form
local STAINS = {
	{ IMG.damp, -24.47, 8.4, 33, W, 4.4, 4, BROWN, 0.2 }, { IMG.mould, -24.47, 9.2, 36.4, W, 3.2, 2.6, GREEN, 0.15 }, { IMG.scuff, -24.35, 1.5, 26.8, W, 4, 2.2, SOOT, 0.3 },
	{ IMG.fade, -24.47, 6.6, 13.4, W, 3.6, 4.6, BROWN, 0.3 }, { IMG.damp, 24.47, 8.6, 43.2, E, 4.6, 3.8, BROWN, 0.2 }, { IMG.rust, 24.47, 8, 9.9, E, 1.8, 3.4, RUST, 0.3 },
	{ IMG.damp, 9.2, 8.4, 47.47, S, 4.4, 4, BROWN, 0.2 }, { IMG.mould, -19.8, 8.6, 47.47, S, 3, 3, GREEN, 0.15 }, { IMG.splash, 9.2, 1.7, 47.35, S, 3.6, 2.4, BROWN, 0.3 },
	{ IMG.soot, -8, 4.4, 8.53, N, 4.6, 3.6, SOOT, 0.35 }, { IMG.scuff, -16, 1.4, 8.65, N, 5, 2, SOOT, 0.3 }, { IMG.mould, -22, 9.4, 8.53, N, 4, 2.4, GREEN, 0.2 }, { IMG.splash, 16, 1.4, 8.65, N, 4, 2, BROWN, 0.3 },
	{ IMG.fade, 0, 0.17, 13.6, nil, 9, 7, SOOT, 0.35 }, { IMG.scuff, 12.2, 0.18, 19.4, nil, 4, 8, SOOT, 0.35 }, { IMG.splash, -21.6, 0.16, 10.4, nil, 4.4, 4, BROWN, 0.25 }, { IMG.splash, -21.4, 0.16, 44.6, nil, 5, 4, BROWN, 0.3 }, { IMG.splash, 21, 0.16, 28.4, nil, 4, 6, SOOT, 0.2 },
	{ IMG.rust, -11.1, 6, 7.17, S, 1.2, 5, RUST, 0.25 }, { IMG.damp, 22.4, 10.8, 7.4, S, 5, 3, BROWN, 0.25 }, { IMG.mould, -16, 1.2, 7.3, S, 6, 2, GREEN, 0.15 }, { IMG.splash, 8, 1.1, 7.3, S, 5, 2, SOOT, 0.2 }, { IMG.damp, -22.2, 11, 7.4, S, 5, 2.6, BROWN, 0.25 },
}

local function folder(m: Model, name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = m
	return f
end

local function ghost(name: string, cf: CFrame, size: Vector3, f: Instance): Part
	local p = invisible(name, cf, size, f)
	p.CanCollide, p.CanQuery = false, false
	return p
end

local function turn(yaw: number): CFrame
	return CFrame.Angles(0, math.rad(yaw), 0)
end

local function colliders(m: Model)
	local f = folder(m, "Colliders")
	for _, b in BOXES do
		local x0, x1, h, z0, z1 = b[2], b[3], b[4], b[5], b[6]
		local size = Vector3.new(x1 - x0, h, z1 - z0)
		invisible(b[1], CFrame.new((x0 + x1) / 2, h / 2, (z0 + z1) / 2), size, f)
		-- nobody perches on the furniture out of the zombies' reach (shots and zombies pass)
		local cap = invisible(b[1] .. "Cap", CFrame.new((x0 + x1) / 2, (h + CEIL) / 2, (z0 + z1) / 2), Vector3.new(size.X, CEIL - h, size.Z), f)
		cap.CollisionGroup, cap.CanQuery = "PlayerWall", false
		local pass = Instance.new("PathfindingModifier")
		pass.PassThrough = true
		pass.Parent = cap
	end
end

local function lamps(m: Model)
	local f = folder(m, "Lights")
	for i, l in LAMPS do
		local p = ghost("SpawnLamp" .. i, CFrame.new(l[1]), Vector3.one * 0.2, f)
		local light: any = Instance.new(if l[2] then "SpotLight" else "PointLight")
		if l[2] then
			light.Face, light.Angle = Enum.NormalId.Bottom, l[2]
		end
		light.Brightness, light.Range, light.Color, light.Shadows = l[3], l[4], l[5], false
		light.Parent = p
		if l[1].Z < 7 then -- the road side waits for the power; the shop runs on the same supply as its tubes
			CollectionService:AddTag(p, "PowerLight")
		end
	end
end

local function text(m: Model)
	local f = folder(m, "Text")
	for i, t in TEXT do
		local p = ghost("Text" .. i, CFrame.new(t[1]) * turn(t[2]), Vector3.new(t[3], t[4], 0.04), f)
		local gui = Instance.new("SurfaceGui")
		gui.Face, gui.LightInfluence, gui.MaxDistance = Enum.NormalId.Front, 0.85, 120
		gui.SizingMode, gui.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, if t[3] > 10 then 40 else 80
		gui.Parent = p
		for k, line in t[5] do
			local l = Instance.new("TextLabel")
			l.BackgroundTransparency, l.TextScaled, l.Font = 1, true, Enum.Font.Oswald
			l.Size, l.Position = UDim2.fromScale(0.94, 0.94 / #t[5]), UDim2.fromScale(0.03, 0.03 + (k - 1) * 0.94 / #t[5])
			l.Text, l.TextColor3, l.TextTransparency = line[1], line[2], 0.12
			l.Parent = gui
		end
	end
end

local function stains(m: Model)
	local f = folder(m, "Stains")
	for i, s in STAINS do
		local flat = s[5] == nil
		local p = ghost("Stain" .. i, CFrame.new(s[2], s[3], s[4]) * turn(if flat then i * 120 else s[5]), if flat then Vector3.new(s[6], 0.02, s[7]) else Vector3.new(s[6], s[7], 0.02), f)
		local d = Instance.new("Decal")
		d.Texture, d.Face, d.Color3, d.Transparency = "rbxassetid://" .. s[1], if flat then Enum.NormalId.Top else Enum.NormalId.Front, s[8], s[9]
		d.Parent = p
	end
end

function SpawnDress.apply(level: Instance): string
	local structure = assert(level:FindFirstChild("Structure"), "no Structure under " .. level:GetFullName())
	local kit = assert(ServerStorage:FindFirstChild("SpawnDressKit"), "assemble SpawnDressKit first")
	local old = structure:FindFirstChild("SpawnDress")
	if old then
		old:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = "SpawnDress"
	for _, t in kit:GetChildren() do
		if t:IsA("Model") and t.Name:match("^SpawnDress") then
			local c = t:Clone()
			c:PivotTo(CFrame.identity)
			c.Parent = m
		end
	end
	local props = #m:GetChildren()
	BunkerDress.look(m)
	for _, p in m:GetDescendants() do
		if p:IsA("MeshPart") then
			p.CanCollide, p.CanTouch, p.CanQuery = false, false, false -- the boxes do the colliding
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
	end
	colliders(m)
	lamps(m)
	text(m)
	stains(m)
	m.Parent = structure
	return ("%d props, %d parts"):format(props, #m:GetDescendants())
end

return SpawnDress
