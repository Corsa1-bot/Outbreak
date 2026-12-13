--!strict
-- Blackwell easter egg, THE WARDEN'S SECRET (maps/Blackwell/EASTER_EGG.md): the build half. Services/WardenEgg runs it.
-- Run from BuildBlackwell after UserEdits + LookPilot, or alone in Edit: require(...BlackwellSecret).apply(root)
-- (root = Level1.Structure.Blackwell). Idempotent: the WardenSecret folder is rebuilt, every moved prop gets an
-- absolute pose.
--
-- The office's shell walls are one combined mesh per material for the whole room (CSG on them fails: non-manifold),
-- so no real wall can be opened. The secret room is the office's west end behind a FALSE WALL (x -56.2..-55.6, the
-- office face finished like the real walls: oak wainscot, dado, wallpaper, cornice, with the look-pass variants).
-- Its door is the Warden's own bookcase (Bookcase_s95, moved off the west wall onto the false wall): it grinds back
-- through the wall, then slides aside behind it (no swing arc: the desk chair stands 0.2 in front of it).
-- The desk group moves 1.5 south (against the window wall) so the north side is a 3-stud walk to the door (the desk
-- left 1.6 / 1.9 studs either side: the west end could not be reached); the floating LookPilot desk lamp lands on it.
-- Three tape recorders (EggOrder = the order to play them, EggTape = the Config/Sounds log, EggDate = its tag):
--   1 "3 OCT" electrotherapy suite, on the doctor's desk      (Dr Hollis)
--   2 "21 OCT" Warden's office, on his desk (the kit's own)   (the Warden)
--   3 "9 NOV" morgue, on the instrument trolley by the tables (Dr Hollis)
-- In the office the false wall's chalk reads WHEN, NOT WHERE: the dates on the tags are the order.
local M = {}

local rad = math.rad

-- false wall and secret room (studs; office floor F2 = 16, ceiling 30.06, collider faces: west -60.84, north 46.68)
local FLOOR, CEIL = 16, 30.06
local WALL_BACK, WALL_FACE = -56.2, -55.6
local Z0, Z1 = 37, 47 -- the office's visible south / north wall faces
local OPEN_Z0, OPEN_Z1 = 40.15, 46.75 -- the hole the bookcase goes back through
local LINTEL_Y = 25.6 -- the bookcase is 9.42 tall (to 25.42)
local BOOK_ROT = CFrame.Angles(0, rad(-90), 0) -- the bookcase's back on its pivot, shelves facing +x
M.DOOR_CLOSED = CFrame.new(WALL_FACE, FLOOR, 43.45) * BOOK_ROT -- z 40.2..46.7, back on the false wall
M.DOOR_BACK = CFrame.new(-58.2, FLOOR, 43.45) * BOOK_ROT -- pushed back through the wall
M.DOOR_OPEN = CFrame.new(-58.2, FLOOR, 40.3) * BOOK_ROT -- slid south behind it: clear opening z 43.55..46.68
M.PEDESTAL = Vector3.new(-58.6, FLOOR, 45.0)

-- look-pass finishes, copied from the office shell (Shell_warden_*: LK_* MaterialVariants + palette)
local FIN = {
	wallpaper = { Enum.Material.Plaster, "LK_Wallpaper", "807a68" },
	frame = { Enum.Material.Wood, "LK_Wood", "4c3422" },
	inset = { Enum.Material.Wood, "LK_WoodInset", "3e2a1c" },
	skirt = { Enum.Material.Wood, "LK_Wood", "3a281b" },
	cornice = { Enum.Material.Plaster, "LK_WallPlaster", "a8a08a" },
	corniceLow = { Enum.Material.Plaster, "LK_WallPlaster", "a09883" },
	plank = { Enum.Material.Wood, "LK_Wood", "3a2c20" },
	plank2 = { Enum.Material.Wood, "LK_Wood", "33271c" },
	plank3 = { Enum.Material.Wood, "LK_Wood", "40311f" },
	pedestal = { Enum.Material.Wood, "LK_Wood", "4c3422" },
	pedestalDark = { Enum.Material.Wood, "LK_Wood", "2e2018" },
	velvet = { Enum.Material.Fabric, "", "2f3a2c" },
	brass = { Enum.Material.Metal, "", "8a6a36" },
}

local function box(parent: Instance, name: string, fin, lo: Vector3, hi: Vector3, collide: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = hi - lo
	p.CFrame = CFrame.new((lo + hi) / 2)
	p.Material = fin[1]
	p.MaterialVariant = fin[2]
	p.Color = Color3.fromHex(fin[3])
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CanCollide = collide == true
	p.CanTouch = false
	p.CanQuery = collide == true
	p.Parent = parent
	return p
end

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

-- handwriting on a thin card (chalk, tags, the plaque): lit by the room, never glowing
local function writing(parent: Instance, name: string, cf: CFrame, size: Vector3, face: Enum.NormalId, text: string,
	color: Color3, font: Enum.Font, rot: number, transparency: number?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = size
	p.CFrame = cf
	p.Parent = parent
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.LightInfluence = 1
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 60
	gui.Parent = p
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Text = text
	t.TextScaled = true
	t.Font = font
	t.TextColor3 = color
	t.TextTransparency = transparency or 0
	t.Rotation = rot
	t.Parent = gui
	return p
end

-- the false wall: slab (wallpaper both sides), the office face's wainscot / dado / cornice, plank backing in the room
local function falseWall(f: Folder)
	box(f, "FalseWallS", FIN.wallpaper, v(WALL_BACK, FLOOR, Z0), v(WALL_FACE, CEIL, OPEN_Z0), true)
	box(f, "FalseWallLintel", FIN.wallpaper, v(WALL_BACK, LINTEL_Y, OPEN_Z0), v(WALL_FACE, CEIL, Z1), true)
	-- office face, south section (z 37..40.15): skirting, inset board, frame (stiles + 3 rails), dado
	local x = WALL_FACE
	box(f, "Skirting", FIN.skirt, v(x, FLOOR, Z0), v(x + 0.1, FLOOR + 0.7, OPEN_Z0))
	box(f, "WainscotInset", FIN.inset, v(x, FLOOR + 0.7, Z0), v(x + 0.05, 23, OPEN_Z0))
	for i, z in { Z0 + 0.15, OPEN_Z0 - 0.15 } do
		box(f, "WainscotStile" .. i, FIN.frame, v(x, FLOOR + 0.7, z - 0.15), v(x + 0.1, 23, z + 0.15))
	end
	for i, y in { FLOOR + 0.85, 19.9, 22.85 } do
		box(f, "WainscotRail" .. i, FIN.frame, v(x, y - 0.15, Z0), v(x + 0.1, y + 0.15, OPEN_Z0))
	end
	box(f, "Dado", FIN.frame, v(x, 22.98, Z0), v(x + 0.16, 23.23, OPEN_Z0))
	-- the head over the bookcase and the cornice along the whole wall
	box(f, "DoorHead", FIN.frame, v(x, LINTEL_Y, OPEN_Z0), v(x + 0.12, LINTEL_Y + 0.25, Z1))
	box(f, "CorniceLow", FIN.corniceLow, v(x, 28.5, Z0), v(x + 0.2, 29.1, Z1))
	box(f, "Cornice", FIN.cornice, v(x, 29.1, Z0), v(x + 0.35, CEIL, Z1))
	-- room side: rough boards over the slab back (south section full height, the lintel above the hole)
	local fins = { FIN.plank, FIN.plank2, FIN.plank3 }
	local n = 0
	local function boards(za: number, zb: number, ya: number, yb: number)
		local count = math.max(1, math.floor((zb - za) / 0.8 + 0.5))
		local w = (zb - za) / count
		for i = 0, count - 1 do
			n += 1
			box(f, "Board" .. n, fins[n % 3 + 1], v(WALL_BACK - 0.1, ya, za + i * w + 0.02), v(WALL_BACK, yb, za + (i + 1) * w - 0.02))
		end
	end
	boards(Z0, OPEN_Z0, FLOOR, CEIL - 0.06)
	boards(OPEN_Z0, Z1, LINTEL_Y, CEIL - 0.06)
	-- the hole's jambs (end grain of the slab) and head, lined with frame wood
	box(f, "JambS", FIN.frame, v(WALL_BACK - 0.1, FLOOR, OPEN_Z0 - 0.04), v(WALL_FACE, LINTEL_Y, OPEN_Z0))
	box(f, "HeadUnder", FIN.frame, v(WALL_BACK - 0.1, LINTEL_Y - 0.04, OPEN_Z0), v(WALL_FACE, LINTEL_Y, Z1))
	-- the order hint, chalked on the wainscot by someone who found the tapes before you
	writing(f, "Chalk", CFrame.new(x + 0.115, 20.6, 38.55), v(0.02, 2.4, 2.7), Enum.NormalId.Right, "WHEN,\nNOT WHERE",
		Color3.fromRGB(226, 222, 208), Enum.Font.PermanentMarker, -4, 0.18)
end

-- the secret room: pedestal (the gun is put on it at run time by Services/WardenEgg), a shelf of jars, dust in the air
local function room(f: Folder)
	local p = M.PEDESTAL
	box(f, "PedestalBase", FIN.pedestalDark, p + v(-0.95, 0, -0.95), p + v(0.95, 0.35, 0.95), true)
	local column = box(f, "Pedestal", FIN.pedestal, p + v(-0.65, 0.35, -0.65), p + v(0.65, 2.95, 0.65), true)
	box(f, "PedestalCap", FIN.skirt, p + v(-0.85, 2.95, -0.85), p + v(0.85, 3.2, 0.85), true)
	box(f, "PedestalCloth", FIN.velvet, p + v(-0.75, 3.2, -0.75), p + v(0.75, 3.25, 0.75))
	local plaque = box(f, "Plaque", FIN.brass, p + v(0.65, 1.8, -0.4), p + v(0.69, 2.2, 0.4))
	writing(f, "PlaqueText", plaque.CFrame + v(0.025, 0, 0), v(0.01, 0.38, 0.78), Enum.NormalId.Right,
		"PROPERTY OF DR. E. HOLLIS", Color3.fromRGB(40, 30, 18), Enum.Font.Garamond, 0)
	-- where the display gun goes: lying on the cloth, muzzle north, its left side (vial, gauge) to the door
	local spot = Instance.new("Part")
	spot.Name = "GunSpot"
	spot.Anchored, spot.CanCollide, spot.CanQuery, spot.CanTouch, spot.Transparency = true, false, false, false, 1
	spot.Size = v(0.2, 0.2, 0.2)
	spot.CFrame = CFrame.new(p + v(0, 3.25, 0)) * CFrame.Angles(0, math.pi, 0)
	spot.Parent = f
	column:SetAttribute("EggPedestal", true)
	-- a shelf on the west wall above it: the sedative stock (one jar still glows faintly)
	box(f, "Shelf", FIN.skirt, v(-60.84, 21.6, 43.9), v(-60.04, 21.75, 46.5), true)
	for i, bracketZ in { 44.2, 46.2 } do
		box(f, "ShelfBracket" .. i, FIN.skirt, v(-60.84, 21.0, bracketZ - 0.06), v(-60.5, 21.6, bracketZ + 0.06))
	end
	local jars = {
		{ 44.3, 0.62, "7a5a2a", 0.25, false }, { 44.85, 0.48, "2f4a35", 0.2, false }, { 45.35, 0.7, "9fb5a8", 0.4, false },
		{ 45.9, 0.55, "5a8c6b", 0.15, true }, { 46.25, 0.4, "7a5a2a", 0.2, false },
	}
	for i, j in jars do
		local jar = Instance.new("Part")
		jar.Name = "Jar" .. i
		jar.Shape = Enum.PartType.Cylinder
		jar.Anchored, jar.CanCollide, jar.CanQuery, jar.CanTouch = true, false, false, false
		jar.Size = v(j[2], 0.34, 0.34)
		jar.CFrame = CFrame.new(-60.45, 21.75 + j[2] / 2, j[1]) * CFrame.Angles(0, 0, rad(90))
		jar.Material = if j[5] then Enum.Material.Neon else Enum.Material.Glass
		jar.Color = Color3.fromHex(j[3])
		jar.Transparency = if j[5] then 0.35 else j[4]
		jar.Parent = f
	end
	-- dust hanging in the sconce light
	local air = Instance.new("Part")
	air.Name = "Dust"
	air.Anchored, air.CanCollide, air.CanQuery, air.CanTouch, air.Transparency = true, false, false, false, 1
	air.Size = v(4, 8, 9)
	air.CFrame = CFrame.new(-58.5, 21.5, 42)
	air.Parent = f
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Shape, e.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
	e.Rate = 4
	e.Lifetime = NumberRange.new(5, 8)
	e.Speed = NumberRange.new(0.05, 0.2)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new(0.06)
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(1, 1) })
	e.Color = ColorSequence.new(Color3.fromRGB(230, 220, 196))
	e.LightEmission, e.LightInfluence = 0, 1
	e.Parent = air
end

-- a prop by name whose pivot is near one of the given spots (the old one, or where this module put it)
local function near(root: Instance, name: string, spots: { Vector3 }, within: number?): PVInstance?
	for _, d in root:GetDescendants() do
		if d.Name == name and d:IsA("PVInstance") then
			local at = d:GetPivot().Position
			for _, s in spots do
				if (at - s).Magnitude < (within or 0.8) then
					return d
				end
			end
		end
	end
	return nil
end

local function place(m: PVInstance?, pos: Vector3)
	if m then
		m:PivotTo(CFrame.new(pos) * m:GetPivot().Rotation)
	end
end

-- the surface under (x, z) from above y (a desk top, a trolley top)
local function top(x: number, y: number, z: number, ignore: { Instance }): Vector3?
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(v(x, y, z), v(0, -12, 0), rp)
	return hit and hit.Position or nil
end

local function tag(rec: Model, date: string)
	local cf = rec:GetPivot()
	writing(rec, "DateTag", cf * CFrame.new(0.42, 0.6, 0.28), v(0.56, 0.012, 0.3), Enum.NormalId.Top, date,
		Color3.fromRGB(36, 30, 24), Enum.Font.PermanentMarker, 0)
	local card = Instance.new("Part")
	card.Name = "DateCard"
	card.Anchored, card.CanCollide, card.CanQuery, card.CanTouch, card.CastShadow = true, false, false, false, false
	card.Size = v(0.56, 0.01, 0.3)
	card.CFrame = cf * CFrame.new(0.42, 0.594, 0.28)
	card.Material = Enum.Material.Fabric
	card.Color = Color3.fromRGB(214, 204, 178)
	card.Parent = rec
end

function M.apply(root: Instance): { [string]: any }
	local out = {}
	local old = root:FindFirstChild("WardenSecret")
	if old then
		old:Destroy()
	end
	local f = Instance.new("Folder")
	f.Name = "WardenSecret"
	f.Parent = root

	-- the desk group 1.5 south (absolute poses: idempotent)
	place(near(root, "Desk_s41", { v(-50, 16, 42), v(-50, 16, 40.5) }), v(-50, 16, 40.5))
	place(near(root, "BentChair_s41", { v(-52.6, 16, 42), v(-52.6, 16, 40.5) }), v(-52.6, 16, 40.5))
	local office = near(root, "TapeRecorder", { v(-49.6, 18.94, 40.2), v(-49.6, 18.94, 38.7) }) :: Model?
	place(office, v(-49.6, 18.94, 38.7))
	-- LookPilot's banker's lamp onto the desk's north end (it stood in the air over the chair: LookPilot took the desk
	-- as running along x)
	local lamp = root:FindFirstChild("LookDeskLampProp", true) :: Model?
	if lamp then
		local cf = lamp:GetBoundingBox()
		local shift = v(-49.3 - cf.X, 0, 42.6 - cf.Z)
		lamp:PivotTo(lamp:GetPivot() + shift)
	end
	-- the sconce by the north-west corner goes into the secret room with its light (it stood in the false wall)
	place(near(root, "Sconce", { v(-56, 23, 46.99), v(-58.6, 23, 46.99) }), v(-58.6, 23, 46.99))
	local level = root.Parent and root.Parent.Parent
	local lights = level and level:FindFirstChild("Lights")
	if lights then
		for _, l in lights:GetChildren() do
			if l:IsA("BasePart") and ((l.Position - v(-56, 23.8, 46)).Magnitude < 0.6 or (l.Position - v(-58.6, 23.8, 46)).Magnitude < 0.6) then
				l.Position = v(-58.6, 23.8, 46)
			end
		end
	end

	-- the door: the Warden's bookcase onto the false wall
	local door = near(root, "Bookcase_s95", { v(-60.86, 16, 42), M.DOOR_CLOSED.Position, M.DOOR_BACK.Position, M.DOOR_OPEN.Position })
	if door then
		door:PivotTo(M.DOOR_CLOSED)
		if door:IsA("Model") then
			door.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- arrives whole: the client slides it as one
		end
		local ref = Instance.new("ObjectValue")
		ref.Name = "Door"
		ref.Value = door
		ref.Parent = f
	end
	out.door = door ~= nil
	f:SetAttribute("DoorClosed", M.DOOR_CLOSED)
	f:SetAttribute("DoorBack", M.DOOR_BACK)
	f:SetAttribute("DoorOpen", M.DOOR_OPEN)

	falseWall(f)
	room(f)

	-- the recorders: the office's own (2), clones in the suite (1) and the morgue (3)
	local recs = Instance.new("Folder")
	recs.Name = "Recorders"
	recs.Parent = f
	if office then
		for _, n in { "DateTag", "DateCard" } do
			local o = office:FindFirstChild(n)
			if o then
				o:Destroy()
			end
		end
		office:SetAttribute("EggOrder", 2)
		office:SetAttribute("EggTape", "TapeWarden")
		office:SetAttribute("EggDate", "21 OCT")
		tag(office, "21 OCT")
		f:SetAttribute("Rec2Pos", office:GetPivot().Position + v(0, 0.4, 0))
		local ref = Instance.new("ObjectValue")
		ref.Name = "Office"
		ref.Value = office
		ref.Parent = recs
		local spots = {
			{ "TapeRecorder_Suite", 1, "TapeHollis1", "3 OCT", v(-106.3, 8, 61.0), 100 }, -- the suite's desk, its far corner
			{ "TapeRecorder_Morgue", 3, "TapeHollis2", "9 NOV", v(19, -10, 82), 40 }, -- the trolley by the autopsy tables
		}
		for _, s in spots do
			local at = top(s[5].X, s[5].Y, s[5].Z, { f })
			local rec = office:Clone()
			rec.Name = s[1]
			for _, n in { "DateTag", "DateCard" } do
				local o = rec:FindFirstChild(n)
				if o then
					o:Destroy()
				end
			end
			rec:PivotTo(CFrame.new(at or s[5]) * CFrame.Angles(0, rad(s[6]), 0))
			rec:SetAttribute("EggOrder", s[2])
			rec:SetAttribute("EggTape", s[3])
			rec:SetAttribute("EggDate", s[4])
			tag(rec, s[4])
			rec.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
			rec.Parent = recs
			f:SetAttribute(("Rec%dPos"):format(s[2]), rec:GetPivot().Position + v(0, 0.4, 0))
			out[s[1]] = at and string.format("%.2f, %.2f, %.2f", at.X, at.Y, at.Z) or "NO SURFACE"
		end
	end
	return out
end

return M
