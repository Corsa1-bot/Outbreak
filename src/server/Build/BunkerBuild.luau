-- Edit-time: the government bunker at the drive-in's east end (user 2026-12-04). Puts the uploaded bunker kit
-- (maps/LastStop/ls_bunker.py -> ServerStorage.BunkerKit via Remodel.assemble) into Level1.Structure.Bunker, with
-- its invisible colliders, lamps, sign text, the fence notch round it, player-only caps, zone 8 and the terrain carve
-- for the stairs + room. Safe to run again (rebuilds the Bunker model; the fence / wall / terrain edits check first).
--   require(game.ServerScriptService.Server.Build.BunkerBuild:Clone()).apply(workspace.Map.Level1)
-- Numbers mirror maps/LastStop/ls_bunker.py (prop-local: front -Z = the lot side, the headwall's face on z = 0).
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local BunkerBuild = {}

-- the headwall faces west straight down the drive-in's middle aisle (z 78); its face is on x 181
BunkerBuild.HEAD = CFrame.new(181, 0, 78) * CFrame.Angles(0, math.pi / 2, 0)
local HEAD = BunkerBuild.HEAD

local SY, DT, DW = 1.0, 9.2, 4.1 -- door sill, door head, half the opening (lead review: ~8 x 8 hero doors)
local HW, YS, YC, DEPTH = 10.0, 11.0, 12.4, 3.0
local WING_X, WING_Z = 6.0, -5.0
local FLOOR, RISE, RUN, NSTEP, Z0 = -16.0, 0.739, 1.1, 23, 5.0
local ZE = Z0 + NSTEP * RUN
local SH = 4.5
local ROOM_W, ROOM_D, ROOM_H = 28.0, 32.0, 11.0
local LEAF_W = DW - 0.16 -- 3.94
local AP_W = 2 * HW - 1 -- the apron: nearly the wall's width
local BEACON_X = 7.6
local SIGN = { x = -7.35, y = 8.4, w = 4.0, h = 3.4 }

local function archY(x)
	return YS + (YC - YS) * math.max(0, 1 - (x / HW) ^ 2)
end
local function ceilY(z)
	return z <= Z0 and DT or DT - (z - Z0) * RISE / RUN
end
local function stairY(z)
	return z <= Z0 and SY or math.max(FLOOR, SY - (z - Z0) * RISE / RUN)
end

BunkerBuild.SHAFT_LAMPS = {} -- prop-local (x, y, z) of each lamp's glass
for _, z in { 7.0, 15.5, 24.0 } do
	table.insert(BunkerBuild.SHAFT_LAMPS, Vector3.new(SH - 0.32, stairY(z) + 6.2, z))
end
BunkerBuild.ROOM_LAMPS = {}
for _, sx in { -1, 1 } do
	for _, d in { 8.0, 16.0, 24.0 } do
		table.insert(BunkerBuild.ROOM_LAMPS, Vector3.new(sx * (ROOM_W / 2 - 0.32), FLOOR + 7.6, ZE + d))
	end
end
BunkerBuild.ROOM_CENTRE = Vector3.new(0, FLOOR, ZE + ROOM_D / 2)

local function kit(name: string, cf: CFrame, parent: Instance): Model?
	local tpl = ServerStorage.BunkerKit:FindFirstChild(name)
	if not tpl then
		warn("[BunkerBuild] kit is missing " .. name)
		return nil
	end
	local m = tpl:Clone()
	m:PivotTo(cf)
	m.Parent = parent
	return m
end

local function solid(parent, name, cf, size, group)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanTouch, p.Transparency, p.CastShadow = true, false, 1, false
	p.Size, p.CFrame = size, cf
	p.Material = Enum.Material.Concrete
	if group then
		p.CollisionGroup = group
	end
	p.Parent = parent
	return p
end

local function playerWall(parent, name, cf, size)
	local w = solid(parent, name, cf, size, "PlayerWall")
	w.CanQuery = false
	local modifier = Instance.new("PathfindingModifier")
	modifier.PassThrough = true
	modifier.Parent = w
	return w
end

-- a box between two points of a slope line in the prop's Y-Z plane: (z0, y0) -> (z1, y1) is its TOP edge
local function slab(parent, name, x, w, z0, y0, z1, y1, thick)
	local len = math.sqrt((z1 - z0) ^ 2 + (y1 - y0) ^ 2)
	local a = math.atan2(y0 - y1, z1 - z0) -- + = going down toward +z
	local cf = HEAD * CFrame.new(x, (y0 + y1) / 2, (z0 + z1) / 2) * CFrame.Angles(a, 0, 0) * CFrame.new(0, -thick / 2, 0)
	return solid(parent, name, cf, Vector3.new(w, thick, len))
end

local function colliders(root)
	local f = Instance.new("Folder")
	f.Name = "Colliders"
	f.Parent = root
	local function box(name, x0, x1, y0, y1, z0, z1)
		solid(f, name, HEAD * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), Vector3.new(x1 - x0, y1 - y0, z1 - z0))
	end
	-- headwall: the piers, the block over the head, the threshold + landing under the sill
	box("PierL", -HW, -DW, -1.5, YS + 0.5, 0, DEPTH)
	box("PierR", DW, HW, -1.5, YS + 0.5, 0, DEPTH)
	box("Head", -DW, DW, DT, YC, 0, DEPTH)
	box("Landing", -SH - 0.1, SH + 0.1, -1.5, SY, 0, Z0)
	-- wings (to 12 high: their sloped tops would be a ramp onto the headwall)
	local L = math.sqrt(WING_X ^ 2 + WING_Z ^ 2)
	local yaw = math.atan2(-WING_Z, WING_X)
	for _, s in { -1, 1 } do
		local cf = HEAD * CFrame.new(s * (HW - 0.1), 0, 0.2) * CFrame.Angles(0, s * yaw, 0) * CFrame.new(s * (L - 0.6) / 2, 5.25, 0.7)
		solid(f, "Wing", cf, Vector3.new(L + 0.6, 13.5, 1.4))
	end
	-- the apron ramp (sill -> lot) and the stairs as one smooth ramp through the step nosings
	slab(f, "Apron", 0, AP_W, -9.0, 0.06, 0.2, SY, 1.0)
	slab(f, "Stairs", 0, 2 * SH, Z0, SY, Z0 + (NSTEP - 1) * RUN, FLOOR, 1.2)
	-- shaft walls + ceiling: upright 1-stud slices down the slope that stop at the room's front wall (z ZE). One
	-- tilted box per wall poked its square-cut end 5 studs into the room (user 2026-12-07: invisible walls at the
	-- bottom of the stairs, and a ceiling 5.4 over the room floor)
	local z = Z0
	while z < ZE - 0.01 do
		local z1 = math.min(z + 1, ZE)
		for _, s in { -1, 1 } do
			box("ShaftWall", s > 0 and SH or -SH - 1, s > 0 and SH + 1 or -SH, stairY(z1) - 2, ceilY(z) + 2, z, z1)
		end
		box("ShaftCeiling", -SH - 1, SH + 1, ceilY(z1), ceilY(z) + 1, z, z1)
		z = z1
	end
	for _, s in { -1, 1 } do
		box("LandingWall", s > 0 and SH or -SH - 1, s > 0 and SH + 1 or -SH, -1.5, DT + 1, DEPTH - 0.2, Z0 + 0.5)
	end
	box("LandingCeiling", -SH - 1, SH + 1, DT, DT + 1, DEPTH - 0.2, Z0 + 0.5)
	-- the square-cut slope box leaves a wedge open over the top steps (review: a jump put the camera through the
	-- soffit): steps under the soffit bridge it, each one's underside at the soffit's far edge
	for z = Z0, Z0 + 4 do
		box("SoffitStep", -SH - 1, SH + 1, ceilY(z + 1), ceilY(z + 1) + 1.6, z, z + 1)
	end
	-- the room shell
	local z0, z1, f0, c = ZE, ZE + ROOM_D, FLOOR, FLOOR + ROOM_H
	box("RoomFloor", -ROOM_W / 2 - 1, ROOM_W / 2 + 1, f0 - 1.2, f0, z0 - 1, z1 + 1)
	box("RoomCeiling", -ROOM_W / 2 - 1, ROOM_W / 2 + 1, c, c + 0.8, z0 - 1, z1 + 1)
	box("RoomWallL", -ROOM_W / 2 - 1, -ROOM_W / 2, f0, c, z0 - 1, z1 + 1)
	box("RoomWallR", ROOM_W / 2, ROOM_W / 2 + 1, f0, c, z0 - 1, z1 + 1)
	box("RoomWallBack", -ROOM_W / 2 - 1, ROOM_W / 2 + 1, f0, c, z1, z1 + 1)
	box("RoomWallFrontL", -ROOM_W / 2, -SH, f0, c, z0 - 1, z0)
	box("RoomWallFrontR", SH, ROOM_W / 2, f0, c, z0 - 1, z0)
	box("RoomWallFrontTop", -SH, SH, ceilY(ZE + 0.2), c, z0 - 1, z0)
	for _, p in f:GetChildren() do
		p.CanQuery = true
	end
end

-- the steel doors: two leaves on hinge pivots (client animates the breach) + one invisible collider the shots hit
local function door(root)
	local m = Instance.new("Model")
	m.Name = "Door"
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- the client moves the leaves as one (World/Bunker)
	m.Parent = root
	for _, s in { -1, 1 } do
		local leaf = kit(s < 0 and "BunkerDoorL" or "BunkerDoorR", HEAD * CFrame.new(s * (LEAF_W / 2 + 0.05), 0, 0.95), m)
		if leaf then
			leaf.Name = s < 0 and "LeafL" or "LeafR"
			-- pivot on the hinge edge (prop-local x = +-DW), so a swing turns about it
			leaf.WorldPivot = HEAD * CFrame.new(s * (DW - 0.05), SY, 0.95)
		end
	end
	local hit = solid(m, "Hit", HEAD * CFrame.new(0, (SY + DT) / 2, 0.95), Vector3.new(2 * DW, DT - SY, 0.6))
	hit.CanQuery = true
	m:SetAttribute("MaxHealth", 1)
	m:SetAttribute("Health", 1)
	m:SetAttribute("Armed", false)
	CollectionService:AddTag(m, "Shootable")
	m.PrimaryPart = hit
end

local function lamp(parent, pos: Vector3, out: number)
	local p = Instance.new("Part")
	p.Name = "BunkerLamp"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.CastShadow = true, false, false, false, 1, false
	p.Size = Vector3.new(0.4, 0.4, 0.4)
	p.CFrame = HEAD * CFrame.new(pos + Vector3.new(out, 0, 0))
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Shadows = Color3.fromRGB(255, 196, 140), 0.8, 16, false
	l.Parent = p
	CollectionService:AddTag(p, "PowerLight")
	p.Parent = parent
end

local function emergency(parent, name, pos: Vector3)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.CastShadow = true, false, false, false, 1, false
	p.Size = Vector3.new(0.4, 0.4, 0.4)
	p.CFrame = HEAD * CFrame.new(pos)
	local l = Instance.new("PointLight")
	l.Color, l.Brightness, l.Range, l.Shadows = Color3.fromRGB(255, 42, 32), 0.35, 14, false
	l.Parent = p
	CollectionService:AddTag(p, "EmergencyLight")
	p.Parent = parent
end

local function lights(root)
	local f = Instance.new("Folder")
	f.Name = "Lights"
	f.Parent = root
	for _, p in BunkerBuild.SHAFT_LAMPS do
		lamp(f, p, -0.8)
	end
	for _, p in BunkerBuild.ROOM_LAMPS do
		lamp(f, p, p.X > 0 and -0.8 or 0.8)
	end
	emergency(f, "BunkerEmergency", Vector3.new(0, ceilY(Z0) - 1, Z0 + 1))
	emergency(f, "BunkerEmergency", Vector3.new(0, FLOOR + 9, ZE + ROOM_D / 2))
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and d.Name:match("_Glow_amber$") then
			CollectionService:AddTag(d, "PowerNeon")
		end
	end
end

local function sign(root)
	local p = Instance.new("Part")
	p.Name = "SignText"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.CastShadow = true, false, false, false, 1, false
	-- the plate is SIGN.w x SIGN.h (ls_bunker SIGN); its red header band is the top 30 % less the border
	p.Size = Vector3.new(SIGN.w, SIGN.h, 0.05)
	p.CFrame = HEAD * CFrame.new(SIGN.x, SIGN.y, -0.27)
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.LightInfluence, gui.CanvasSize = Enum.NormalId.Front, 0.6, Vector2.new(SIGN.w * 100, SIGN.h * 100)
	gui.Parent = p
	local function text(t, y, h, color, font)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency, l.Size, l.Position = 1, UDim2.new(1, -60, 0, h), UDim2.fromOffset(30, y)
		l.Text, l.TextColor3, l.Font, l.TextScaled = t, color, font, true
		l.Parent = gui
	end
	text("RESTRICTED AREA", 30, 70, Color3.fromRGB(246, 240, 230), Enum.Font.GothamBlack)
	text("NO TRESPASSING", 150, 64, Color3.fromRGB(156, 28, 24), Enum.Font.GothamBlack)
	text("U.S. GOVERNMENT PROPERTY", 238, 52, Color3.fromRGB(30, 28, 26), Enum.Font.GothamBold)
	p.Parent = root
end

local function beacons(root)
	for _, s in { -1, 1 } do
		local x = s * BEACON_X
		local b = kit("BunkerBeacon", HEAD * CFrame.new(x, archY(x) + 0.85, 0.4), root)
		if b then
			b.Name = "Beacon"
			b.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
			b:SetAttribute("Side", s)
		end
	end
end

-- Pack-a-Punch PLACEHOLDER (user: "dont create the pack a punch actual model yet use a substitute"): a plain steel
-- cabinet on a concrete plinth mid-room facing the stairs, an amber strip lit with the power, a stencilled plate
-- (SurfaceGui) and an E prompt. Since 2026-12-06 it only marks the spot: Services/VaultCell builds the Vault Cell from
-- the Claude Design kit on its plinth at server start and removes it.
local function pap(root)
	local m = Instance.new("Model")
	m.Name = "PackAPunch"
	m:SetAttribute("PackAPunch", true)
	local c = BunkerBuild.ROOM_CENTRE
	local base = HEAD * CFrame.new(c.X, FLOOR, c.Z) * CFrame.Angles(0, math.pi, 0) -- its front faces the stairs (-Z)
	local function block(name, size, at, color, material)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored, p.CanTouch, p.CastShadow = true, false, true
		p.Size, p.CFrame, p.Color, p.Material = size, base * at, color, material
		p.Parent = m
		return p
	end
	block("Plinth", Vector3.new(5, 0.8, 4), CFrame.new(0, 0.4, 0), Color3.fromRGB(120, 116, 108), Enum.Material.Concrete)
	local body = block("Cabinet", Vector3.new(3.6, 4.4, 2.4), CFrame.new(0, 3, 0), Color3.fromRGB(70, 76, 66), Enum.Material.DiamondPlate)
	block("Top", Vector3.new(3.9, 0.3, 2.7), CFrame.new(0, 5.35, 0), Color3.fromRGB(52, 54, 50), Enum.Material.Metal)
	local strip = block("Strip", Vector3.new(3.0, 0.22, 0.08), CFrame.new(0, 4.4, -1.24), Color3.fromRGB(255, 176, 64), Enum.Material.Neon)
	strip.CanCollide = false
	CollectionService:AddTag(strip, "PowerNeon")
	local plate = block("Plate", Vector3.new(2.4, 1.2, 0.06), CFrame.new(0, 3.2, -1.23), Color3.fromRGB(196, 186, 152), Enum.Material.Metal)
	plate.CanCollide = false
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.LightInfluence, gui.CanvasSize = Enum.NormalId.Front, 0.8, Vector2.new(240, 120)
	gui.Parent = plate
	for i, line in { { "UPGRADE STATION", 54 }, { "PROTOTYPE", 40 } } do
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency, l.Size, l.Position = 1, UDim2.new(1, -16, 0, line[2]), UDim2.fromOffset(8, i == 1 and 10 or 66)
		l.Text, l.TextColor3, l.Font, l.TextScaled = line[1], Color3.fromRGB(28, 26, 24), Enum.Font.GothamBlack, true
		l.Parent = gui
	end
	local anchor = solid(m, "PapPrompt", base * CFrame.new(0, 3, -1.6), Vector3.new(3.6, 4, 0.4))
	anchor.CanCollide, anchor.CanQuery = false, false
	local prompt = Instance.new("ProximityPrompt")
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 7
	prompt.RequiresLineOfSight = false
	prompt.ObjectText = "Pack-a-Punch"
	prompt:SetAttribute("Kind", "PackAPunch")
	prompt:SetAttribute("Label", "UPGRADE WEAPON")
	prompt.Parent = anchor
	m.PrimaryPart = body
	m.Parent = root
end

-- colours the kit can't carry right: rust is a muted brown (never read as blood under the warm night grade), the
-- leaves rusty sage green (lead review), the mound's grass green, not teal (pre-ship night colour rule)
-- (Studio check 2026-12-04: (104, 82, 62) still read as red smears on the doors under the warm lot light: rust is a
-- dull, low-saturation brown now, darker on the doors)
-- (review 2: the torn leaf still read dark red under the room amber: olive-brown, low contrast to the sage)
local RUST = Color3.fromRGB(126, 114, 96)
local RUST_DOOR = Color3.fromRGB(84, 80, 64)
local function tint(root)
	for _, p in root:GetDescendants() do
		if p:IsA("MeshPart") then
			local c = p.Color
			local l = (c.R + c.G + c.B) / 3
			if p.Material == Enum.Material.Wood and p:IsDescendantOf(root.BunkerApron) then
				-- run-off on the ground in front of a door reads as a blood trail whatever its hue: a dark water stain
				p.Color, p.Material = Color3.fromRGB(70, 66, 60), Enum.Material.Concrete
			elseif p.Material == Enum.Material.Wood then
				-- (review: Wood showed grain, so the streaks read as stakes / splinters) flat stains, no grain
				local k = math.clamp(l / 0.29, 0.9, 1.1)
				local onDoor = p:IsDescendantOf(root.Door)
				local base = if onDoor then RUST_DOOR else RUST
				p.Color = Color3.new(base.R * k, base.G * k, base.B * k)
				p.Material = if onDoor then Enum.Material.SmoothPlastic else Enum.Material.Concrete
			elseif p.Material == Enum.Material.Grass then
				p.Color = Color3.fromRGB(66, 86, 48)
			elseif p:IsDescendantOf(root.Door) and c.G > c.R + 0.04 then
				local v = math.clamp(l * 1.25, 0.12, 0.6)
				p.Color = Color3.new(v * 0.9, v * 1.05, v * 0.8)
			end
		end
	end
end

-- the drive-in's east fence: a notch out round the bunker (x 166 -> 176 along z 60 and z 96), player caps to y 24
local NOTCH = { z0 = 60, z1 = 96, x0 = 166, x1 = 176 }
local function fence(level)
	local cols = level.Structure.Colliders
	local drive = level.Structure.LastStop.DriveIn
	if cols:FindFirstChild("FenceBunkerN") then
		return "fence already notched"
	end
	local template
	for _, m in drive:GetChildren() do
		local p = m:IsA("Model") and m.Name == "Chainlink10_nr" and m:GetPivot().Position
		if p and math.abs(p.X - 166) < 1 and p.Z > NOTCH.z0 and p.Z < 100 then
			template = template or m:Clone()
			m:Destroy()
		end
	end
	for _, n in { "Fence062", "Fence064", "Fence066", "Fence067" } do
		local c = cols:FindFirstChild(n)
		if c then
			c:Destroy()
		end
	end
	if template then
		-- the template runs along z on x = 166: turned a quarter it runs along x
		local base = template:GetPivot()
		local rot = base.Rotation * CFrame.Angles(0, math.pi / 2, 0)
		for _, z in { NOTCH.z0, NOTCH.z1 } do
			local m = template:Clone()
			m:PivotTo(CFrame.new(171, base.Y, z) * rot)
			m.Parent = drive
		end
		-- the 4-stud gap left at x 166 between z 96 and 100: the kit's short panel
		local short = ServerStorage:FindFirstChild("RemodelKit") and ServerStorage.RemodelKit:FindFirstChild("Chainlink4_nr")
		if short then
			local m = short:Clone()
			m:PivotTo(CFrame.new(166, base.Y, 98) * base.Rotation)
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") then
					p.CanCollide, p.CanQuery, p.CollisionGroup = false, false, "BulletPass"
				end
			end
			m.Parent = drive
		end
	end
	local function col(name, cf, size)
		local c = solid(cols, name, cf, size, "BulletPass")
		c.Transparency = 1
	end
	col("FenceBunkerN", CFrame.new(171, 3.5, NOTCH.z0), Vector3.new(10, 7, 1))
	col("FenceBunkerS", CFrame.new(171, 3.5, NOTCH.z1), Vector3.new(10, 7, 1))
	col("FenceBunkerGap", CFrame.new(166, 3.5, 98), Vector3.new(1, 7, 4))
	-- player walls: the east edge split round the notch, the notch sides to y 24
	local walls = level.PlayerWalls
	local east = walls:FindFirstChild("Edge_East")
	if east and east.Size.Z > 150 then
		local zMin, zMax = east.Position.Z - east.Size.Z / 2, east.Position.Z + east.Size.Z / 2
		local south = east:Clone()
		east.Size = Vector3.new(east.Size.X, east.Size.Y, NOTCH.z0 - zMin)
		east.Position = Vector3.new(east.Position.X, east.Position.Y, (zMin + NOTCH.z0) / 2)
		south.Name = "Edge_East2"
		south.Size = Vector3.new(east.Size.X, east.Size.Y, zMax - NOTCH.z1)
		south.Position = Vector3.new(east.Position.X, east.Position.Y, (NOTCH.z1 + zMax) / 2)
		south.Parent = walls
	end
	playerWall(walls, "Edge_BunkerN", CFrame.new(171.25, 12, NOTCH.z0), Vector3.new(10.5, 24, 1))
	playerWall(walls, "Edge_BunkerS", CFrame.new(171.25, 12, NOTCH.z1), Vector3.new(10.5, 24, 1))
	return "fence notched"
end

-- review: the notch's fence ends stop ~1 short of the wing tips (a slot to the outside) and the terrain at both wing
-- feet sits up to 1 below the lot. A collider bridges each fence end to its wing tip, a short panel runs on behind the
-- tip (it hides the slot, ending in the foot boulder) and the ground at the feet comes up flush with the lot.
local function feet(level)
	local cols, walls = level.Structure.Colliders, level.PlayerWalls
	for _, side in { { "N", NOTCH.z0, 1 }, { "S", NOTCH.z1, -1 } } do
		local name, z, s = side[1], side[2], side[3]
		local old = cols:FindFirstChild("FenceBunkerTip" .. name)
		if old then
			old:Destroy()
		end
		local oldW = walls:FindFirstChild("Edge_BunkerTip" .. name)
		if oldW then
			oldW:Destroy()
		end
		local cf, size = CFrame.new(NOTCH.x1 + 0.3, 0, z + s * 1.3), Vector3.new(1.4, 1, 3.0)
		local c = solid(cols, "FenceBunkerTip" .. name, cf + Vector3.new(0, 3.5, 0), size * Vector3.new(1, 7, 1), "BulletPass")
		c.CanQuery = true
		playerWall(walls, "Edge_BunkerTip" .. name, cf + Vector3.new(0, 12, 0), size * Vector3.new(1, 24, 1))
	end
	local drive = level.Structure.LastStop.DriveIn
	local short = ServerStorage:FindFirstChild("RemodelKit") and ServerStorage.RemodelKit:FindFirstChild("Chainlink4_nr")
	local ref -- the notch side panel fence() turned to run along x (pivot (171, z0))
	for _, m in drive:GetChildren() do
		local p = m:IsA("Model") and m.Name == "Chainlink10_nr" and m:GetPivot().Position
		if p and math.abs(p.X - 171) < 0.5 and math.abs(p.Z - NOTCH.z0) < 0.5 then
			ref = m
		end
	end
	if short and ref and not drive:FindFirstChild("ChainlinkBunkerTip") then
		local base = ref:GetPivot()
		local rot = base.Rotation
		for _, z in { NOTCH.z0, NOTCH.z1 } do
			local m = short:Clone()
			m.Name = "ChainlinkBunkerTip"
			m:PivotTo(CFrame.new(NOTCH.x1 + 2, base.Y, z) * rot)
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") then
					p.CanCollide, p.CanQuery, p.CollisionGroup = false, false, "BulletPass"
				end
			end
			m.Parent = drive
		end
	end
	local T = workspace.Terrain
	-- grid-aligned cells; a part-filled cell (top -1.5) is what meshes flush with the lot at y 0 (Studio-measured
	-- -0.2..+0.2: a full -4..0 cell bulges ~1 above it, beside the low-occupancy forest floor cells)
	for _, zc in { 64, 92 } do
		T:FillBlock(CFrame.new(180, 0, zc), Vector3.new(8, 8, 8), Enum.Material.Air)
		T:FillBlock(CFrame.new(180, -2.75, zc), Vector3.new(8, 2.5, 8), Enum.Material.Grass)
		T:FillBlock(CFrame.new(174, 2, zc), Vector3.new(4, 4, 8), Enum.Material.Air)
	end
end

-- forest props that would stand inside the mound / headwall
local function clearForest(level)
	local n = 0
	for _, p in level.Structure.LastStop.Forest:GetDescendants() do
		if p:IsA("BasePart") then
			local q = HEAD:PointToObjectSpace(p.Position)
			if math.abs(q.X) < 26 and q.Z > -6 and q.Z < 24 then
				p:Destroy()
				n += 1
			end
		end
	end
	return n
end

-- terrain: air in and round the shaft (stepped along the slope, 3 studs over its roof) and round the room
local function carve()
	local T = workspace.Terrain
	for z = 2, ZE + 2, 2 do
		local top = ceilY(math.max(z - 2, Z0)) + 1 + 3
		local bottom = stairY(z + 2) - 2 - 4
		local cf = HEAD * CFrame.new(0, (top + bottom) / 2, z)
		T:FillBlock(cf, Vector3.new(2 * SH + 2 + 8, top - bottom, 2.2), Enum.Material.Air)
	end
	local cf = HEAD * CFrame.new(0, -10, ZE + ROOM_D / 2) -- up to y 0: voxel smoothing pulls a -4 top down into the ceiling
	T:FillBlock(cf, Vector3.new(ROOM_W + 2 + 8, 20, ROOM_D + 2 + 8), Enum.Material.Air)
end

local function zone(level)
	local old = level.Structure:FindFirstChild("Zone8_Bunker")
	if old then
		old:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = "Zone8_Bunker"
	m:SetAttribute("Zone", 8)
	m:SetAttribute("Open", false)
	local b = Instance.new("Part")
	b.Name = "Bounds"
	b.Anchored, b.CanCollide, b.CanQuery, b.CanTouch, b.Transparency = true, false, false, false, 1
	local zMid = (DEPTH + ZE + ROOM_D) / 2
	b.Size = Vector3.new(ROOM_W, 28, ZE + ROOM_D - DEPTH)
	b.CFrame = HEAD * CFrame.new(0, -2, zMid)
	b.Parent = m
	m.Parent = level.Structure
end

-- rebuild only the invisible colliders (Edit): require(...BunkerBuild:Clone()).colliders(workspace.Map.Level1.Structure.Bunker)
function BunkerBuild.colliders(bunker: Instance)
	local old = bunker:FindFirstChild("Colliders")
	if old then
		old:Destroy()
	end
	colliders(bunker)
end

function BunkerBuild.apply(level: Instance): string
	if not ServerStorage:FindFirstChild("BunkerKit") then
		return "no BunkerKit (Remodel.assemble(<the imported LastStopBunker>, require(Build.BunkerKit), \"BunkerKit\") first)"
	end
	local old = level.Structure:FindFirstChild("Bunker")
	if old then
		old:Destroy()
	end
	local root = Instance.new("Model")
	root.Name = "Bunker"
	for _, name in { "BunkerHead", "BunkerApron", "BunkerShaft", "BunkerRoom", "BunkerMound", "BunkerRocks" } do
		kit(name, HEAD, root)
	end
	-- the boulders collide as their own shape (review: walk-into rocks; cylinders stuck out of the lumpy stones).
	-- A module can't set CollisionFidelity (the write doesn't stick): set it on the TEMPLATE once from the command bar
	-- after Remodel.assemble (vault/map-building.md); clones keep it.
	for _, p in root.BunkerRocks:GetDescendants() do
		if p:IsA("MeshPart") then
			p.CanCollide, p.CanQuery = true, true
			if p.CollisionFidelity ~= Enum.CollisionFidelity.PreciseConvexDecomposition then
				warn("[BunkerBuild] ServerStorage.BunkerKit.BunkerRocks needs CollisionFidelity = PreciseConvexDecomposition (command bar)")
			end
		end
	end
	door(root)
	beacons(root)
	colliders(root)
	lights(root)
	sign(root)
	pap(root)
	tint(root)
	root.WorldPivot = HEAD
	root.Parent = level.Structure
	zone(level)
	carve()
	local notch = fence(level)
	feet(level)
	return ("bunker built; %s; %d forest parts cleared"):format(notch, clearForest(level))
end

return BunkerBuild
