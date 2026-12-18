-- Map 3 The Lab, the rework step (user 2026-12-18: "too many long corridors", "players have no clue where they are",
-- "power cant be seen", "hazmat suits ... copy map1s", "make a lift area to the vault cell"), run at the end of
-- BuildLab.dress() after LabPolish. Numbers from maps/Lab/lab_layout.py (QX0.., VX0.., PX0.., PWX0..).
--   * WAYFINDING: one colour per area (ZONE_COL); every buy / story door gets a lit hazard frame, the name of the area
--     beyond it in a lit sign over it (SurfaceGui, readable from 30+ studs, both faces: each face names the side you go
--     to) and a status lamp per face (tag LabDoorLamp, attr Target / Hook: Services/LabLift turns it green when open);
--     thin floor stripes in the area colour down the halls + across each doorway; hanging arrow signs at the junctions.
--   * POWER STATION (zone 10): two turbine generators (colliders), floor conduits, the breaker wall with ONE big lever at
--     the PowerSwitch hook (model PowerLever: Services/LabLift throws its Arm when LabPower leaves "off").
--   * STAFF QUARTERS (zone 8): double bunks, the shower cell (tiles, heads, stalls, drains).
--   * VAULT CELL LIFT (zone 8): the open cage lift (Structure.VaultLiftCar: the car, anchored here, Services/LabLift
--     rides it), its shaft frame (posts, chevrons, violet lit strips, a motor head), call panels top + bottom, hazard edges
--     and rails round the pit, a floor ring round the Vault Cell spot.
--   * HAZMAT: the Lockers kit's quick stand-in suit (part _C2) is hidden everywhere; Map 1's bunker suits
--     (ServerStorage.LabExtra.HazmatSuits, LastStopBunkerDress BunkerDressSuits) hang beside the lockers banks.
-- Render-only parts unless named in COLLIDE (no collide / query / touch); rebuilt from scratch on every call.
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local LabRework = {}

local F, PITF, HR = -46, -66, -22
local OBS_TOP = 14 -- the Observatory stair tower's roof (lab_layout OR)
local CAGE = 7.6 -- the vault lift car's cage height (its crosshead; the hoist ropes end there)
local METAL, SMOOTH, DIAMOND, NEON = Enum.Material.Metal, Enum.Material.SmoothPlastic, Enum.Material.DiamondPlate, Enum.Material.Neon
local CYL = Enum.PartType.Cylinder
local STEEL, DARK, HAZ, BLACK = Color3.fromRGB(98, 104, 112), Color3.fromRGB(34, 36, 40), Color3.fromRGB(196, 150, 40), Color3.fromRGB(24, 24, 26)
local RED, GREEN = Color3.fromRGB(220, 50, 36), Color3.fromRGB(70, 230, 110)

-- one colour per area (map3 rework brief): thin stripes + sign text
local COL = {
	decon = Color3.fromRGB(70, 214, 226), wing = Color3.fromRGB(86, 206, 112), cafe = Color3.fromRGB(240, 172, 60),
	server = Color3.fromRGB(80, 140, 245), power = Color3.fromRGB(255, 124, 34), quarters = Color3.fromRGB(226, 230, 234),
	vault = Color3.fromRGB(156, 96, 245), core = Color3.fromRGB(190, 76, 210), obs = Color3.fromRGB(226, 204, 150), ante = Color3.fromRGB(180, 190, 196),
}
-- room name (Layout.Zones) -> colour key, sign name
local AREA = {
	Ante = { "ante", "VAULT ANTECHAMBER" }, DeconC1 = { "decon", "DECON HALLS" }, DeconU1 = { "decon", "DECON HALLS" },
	DeconC2 = { "decon", "DECON HALLS" }, DeconHub = { "decon", "DECON CONTROL" }, DeconStair = { "decon", "DECON HALLS" },
	Wing = { "wing", "SPECIMEN WING" }, CafeStair = { "wing", "SPECIMEN WING" }, Cafe = { "cafe", "CAFETERIA" },
	ServerHall = { "server", "SERVER ROOM" }, Server = { "server", "SERVER ROOM" }, RodBay = { "core", "ROD BAY" },
	HallA = { "quarters", "STAFF QUARTERS" }, Quarters = { "quarters", "STAFF QUARTERS" }, VaultLift = { "vault", "VAULT CELL LIFT" },
	VaultLink = { "vault", "VAULT CELL LIFT" }, VaultPit = { "vault", "VAULT CELL" }, Core = { "core", "REACTOR CORE" },
	ObsTower = { "obs", "OBSERVATORY" }, ObsP1 = { "obs", "OBSERVATORY" }, ObsP2 = { "obs", "OBSERVATORY" }, Obs = { "obs", "OBSERVATORY" },
	Lift = { "obs", "FREIGHT LIFT" }, Power = { "power", "POWER STATION" },
}

local zoneRoots: { [number]: Model } = {}
local root: Model

local function part(name: string, parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, material or METAL
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end
local function solid(p: BasePart): BasePart -- a collider (players, zombies, the route / sweep gates see it)
	p.CanCollide, p.CanQuery = true, true
	return p
end
local function glow(p: BasePart, power: boolean?): BasePart
	p.Material, p.CastShadow = NEON, false
	p.Name = "LabLens_Glow_" .. p.Name -- (client Look keeps it Neon)
	if power then
		CollectionService:AddTag(p, "PowerNeon")
	end
	return p
end
local function model(name: string, parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end
local function zroot(z: number): Model
	if not zoneRoots[z] then
		zoneRoots[z] = model("Z" .. z, root)
	end
	return zoneRoots[z]
end
local function rod(name: string, parent: Instance, a: Vector3, b: Vector3, d: number, color: Color3, material: Enum.Material?): Part
	local c, l = (a + b) / 2, (b - a).Magnitude
	return part(name, parent, Vector3.new(l, d, d), CFrame.lookAt(c, b) * CFrame.Angles(0, math.rad(90), 0), color, material, CYL)
end
local function text(p: BasePart, face: Enum.NormalId, s: string, color: Color3, bg: Color3?)
	local g = Instance.new("SurfaceGui")
	g.Face, g.LightInfluence, g.Brightness = face, 0, 1.6
	g.SizingMode, g.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 40
	local t = Instance.new("TextLabel")
	t.Size, t.BackgroundTransparency = UDim2.fromScale(1, 1), bg and 0 or 1
	t.BackgroundColor3 = bg or Color3.new()
	t.Text, t.TextColor3, t.TextScaled, t.Font = s, color, true, Enum.Font.GothamBlack
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom = UDim.new(0.04, 0), UDim.new(0.04, 0), UDim.new(0.12, 0), UDim.new(0.12, 0)
	pad.Parent = t
	t.Parent = g
	g.Parent = p
end

-- the area (Layout.Zones box, turned by its yaw; the smallest box wins) at a point -> colour, name, zone
local zones = {}
local function areaAt(p: Vector3): (Color3, string, number)
	local best, bv = nil, math.huge
	for _, z in zones do
		local c, s = z.c, z.s
		local q = CFrame.Angles(0, math.rad(z.yaw or 0), 0):PointToObjectSpace(Vector3.new(p.X - c[1], 0, p.Z - c[3])) -- (the rod bay's box is turned)
		if math.abs(q.X) <= s[1] / 2 + 0.5 and p.Y >= c[2] - 2 and p.Y <= c[2] + s[2] + 1 and math.abs(q.Z) <= s[3] / 2 + 0.5 then
			local v = s[1] * s[2] * s[3]
			if v < bv then
				best, bv = z, v
			end
		end
	end
	local a = best and AREA[best.name]
	if not a then
		return COL.ante, best and string.upper(best.label or best.name) or "", best and best.zone or 0
	end
	return COL[a[1]], a[2], best.zone
end

-- a floor stripe a -> b (thin, the area colour, faded into the floor)
local stripeN = 0
local function stripe(z: number, a: Vector3, b: Vector3, color: Color3, w: number?)
	local d = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local c = (a + b) / 2
	stripeN += 1
	local y = a.Y + 0.02 + (stripeN % 3) * 0.012 -- (crossing stripes never share a top plane)
	local p = part("Stripe", zroot(z), Vector3.new(w or 0.45, 0.04, d.Magnitude), CFrame.lookAt(Vector3.new(c.X, y, c.Z), Vector3.new(b.X, y, b.Z)), color:Lerp(Color3.fromRGB(60, 62, 64), 0.3), SMOOTH)
	p.CastShadow = false
	return p
end

------------------------------------------------------------------------------------------------------------------ doors
-- cf: the opening's floor centre, LookVector into the zone it opens; w, h the opening; t the wall's thickness
local function doorDress(name: string, cf: CFrame, w: number, h: number, t: number, attr: string, z: number, story: boolean, labels: { { string } }?)
	local m = model("DoorFrame_" .. name, zroot(z))
	m:SetAttribute("Zone", z)
	for _, side in { -1, 1 } do -- -1 = the face toward the zone it opens (LookVector side), 1 = the buyer's face
		local face = cf * CFrame.new(0, 0, side * (t / 2 + 0.25))
		local col, label
		local fixed = labels and labels[if side < 0 then 1 else 2]
		for _, d in if fixed then {} else { 6, 10, 14 } do -- the area you walk INTO through this face (a door in a turned wall reaches further)
			col, label = areaAt(cf.Position + cf.LookVector * side * d + Vector3.new(0, 3, 0))
			if label ~= "" then
				break
			end
		end
		if label == "" and side > 0 then -- the zone it opens has no box: the door's own name
			local a = AREA[(string.gsub(name, "Door$", ""))]
			if a then
				col, label = COL[a[1]], a[2]
			end
		end
		if fixed then -- (an opening that is no zone door: the Wing stair's mouth)
			col, label = COL[fixed[2]], fixed[1]
		end
		assert(label ~= "", "[LabRework] door " .. name .. " has a face with no area name")
		-- the hazard frame: two jambs + a header, yellow / black bands, a lit amber edge
		for _, e in { -1, 1 } do
			local x = e * (w / 2 + 0.35)
			local n = math.max(3, math.floor(h / 1.2))
			for i = 0, n - 1 do
				local seg = (h + 0.7) / n
				part("Jamb", m, Vector3.new(0.7, seg, 0.5), face * CFrame.new(x, i * seg + seg / 2, 0), if i % 2 == 0 then HAZ else BLACK, SMOOTH)
			end
			glow(part("Edge", m, Vector3.new(0.08, h, 0.08), face * CFrame.new(e * (w / 2 + 0.1), h / 2, side * 0.3), Color3.fromRGB(255, 176, 70))) -- (proud of the jamb: no shared face)
		end
		local nh = math.max(3, math.floor((w + 1.4) / 1.2))
		for i = 0, nh - 1 do
			local seg = (w + 1.4) / nh
			part("Header", m, Vector3.new(seg, 0.7, 0.5), face * CFrame.new(-(w + 1.4) / 2 + i * seg + seg / 2, h + 0.35, 0), if i % 2 == 0 then BLACK else HAZ, SMOOTH)
		end
		-- the sign: the area this face leads into
		local sw = math.clamp(w + 1, 7, 12)
		local sign = part("Sign", m, Vector3.new(sw, 1.7, 0.2), face * CFrame.new(0, h + 1.75, 0), DARK, SMOOTH)
		text(sign, if side < 0 then Enum.NormalId.Front else Enum.NormalId.Back, label, col)
		part("SignBar", m, Vector3.new(sw, 0.16, 0.22), face * CFrame.new(0, h + 0.82, 0), col, SMOOTH).CastShadow = false
		if not labels then -- the status lamp (red shut / green open: Services/LabLift); an opening has none
			local lamp = part("StatusLamp", m, Vector3.new(0.85, 0.85, 0.85), face * CFrame.new(sw / 2 + 0.75, h + 1.75, side * 0.2), RED, NEON, Enum.PartType.Ball)
			lamp.CastShadow = false
			lamp.Name = "LabLens_Glow_StatusLamp"
			lamp:SetAttribute(attr, name)
			local pl = Instance.new("PointLight")
			pl.Color, pl.Range, pl.Brightness = RED, 10, 1.6
			pl.Parent = lamp
			CollectionService:AddTag(lamp, "LabDoorLamp")
		end
		-- a work light over the opening (always on: emergency circuit)
		local sl = Instance.new("SpotLight")
		sl.Face, sl.Angle, sl.Range, sl.Brightness, sl.Color = Enum.NormalId.Bottom, 100, 14, 0.9, Color3.fromRGB(255, 190, 120)
		sl.Parent = part("DoorLamp", m, Vector3.new(1.2, 0.3, 0.6), face * CFrame.new(0, h + 2.9, side * 0.35), Color3.fromRGB(255, 214, 160), NEON)
		-- a threshold band in the colour of the floor it lies on (the area this face stands in), a stride out from the face
		local th = face * CFrame.new(0, 0, side * 1.4)
		local here = areaAt(th.Position + Vector3.new(0, 3, 0))
		stripe(z, (th * CFrame.new(-w / 2, 0, 0)).Position, (th * CFrame.new(w / 2, 0, 0)).Position, here, 0.5)
	end
	return story
end

local function doors(Layout): number
	local n = 0
	for _, d in Layout.Doors do
		local cf = CFrame.new(d.pos[1], d.pos[2], d.pos[3]) * CFrame.Angles(0, math.rad(d.yaw), 0)
		doorDress(d.name, cf, d.w, d.h, 2, "Target", d.opens, false)
		n += 1
	end
	for _, h in Layout.Hooks do
		if h.kind == "BlastDoorEast" or h.kind == "RodBayDoor" or h.kind == "ObsStair" then -- (LiftDoor: LabPolish's gate frame)
			local cf = CFrame.new(h.pos[1], h.pos[2], h.pos[3]) * CFrame.Angles(0, math.rad(h.yaw), 0)
			doorDress(h.name, cf, h.attrs.Width or 12, h.attrs.Height or 12, 2, "Hook", h.attrs.Opens or 0, true)
			n += 1
		end
	end
	return n
end

-- arrow signs: at pos, readable from the side its face normal n points to; each line = { target (or nil: no arrow),
-- name, colour key }. Hung from the ceiling (ceil) or wall / post mounted (ceil nil). Head height + lit (map3 haiku pass:
-- the first ones hung 11-27 studs up in dark shafts and nobody looked up).
local function arrowText(pos: Vector3, n: Vector3, target: Vector3?, label: string): string
	if not target then
		return label
	end
	local fwd = -n
	local right = fwd:Cross(Vector3.yAxis)
	local d = Vector3.new(target.X - pos.X, 0, target.Z - pos.Z).Unit
	local fr, rr = d:Dot(fwd), d:Dot(right)
	local arrow = if math.abs(rr) > 0.7 or fr < -0.3 then (if rr >= 0 then "  >" else "<  ") else "^ " -- (behind: turn)
	return if arrow == "<  " then arrow .. label else label .. " " .. arrow
end
local function hanging(z: number, pos: Vector3, n: Vector3, ceil: number?, lines: { { any } }, w: number?)
	local m = model("ArrowSign", zroot(z))
	local cf = CFrame.lookAt(pos, pos - n) -- LookVector = away from the reader: its Back face (+Z) faces the reader
	local W = w or 8.4
	local hgt = 1.3 * #lines + 0.3
	part("Board", m, Vector3.new(W, hgt, 0.2), cf, DARK, SMOOTH)
	for i, ln in lines do
		local row = part("Line", m, Vector3.new(W - 0.2, 1.2, 0.05), cf * CFrame.new(0, hgt / 2 - 0.15 - (i - 0.5) * 1.3, 0.13), DARK, SMOOTH)
		text(row, Enum.NormalId.Back, arrowText(pos, n, ln[1], ln[2]), COL[ln[3]])
	end
	part("Edge", m, Vector3.new(W + 0.1, 0.12, 0.24), cf * CFrame.new(0, -hgt / 2 - 0.02, 0), COL[lines[1][3]], SMOOTH).CastShadow = false
	local pl = Instance.new("PointLight") -- (a lit sign: a little spill on the wall / floor round it)
	pl.Color, pl.Range, pl.Brightness, pl.Shadows = Color3.fromRGB(255, 226, 190), 9, 0.7, false
	pl.Parent = part("SignGlow", m, Vector3.new(0.2, 0.2, 0.2), cf * CFrame.new(0, 0, 0.8), DARK)
	m.SignGlow.Transparency = 1
	if ceil then
		for _, e in { -1, 1 } do
			local top = (cf * CFrame.new(e * (W / 2 - 0.6), hgt / 2, 0)).Position
			rod("Hanger", m, top, Vector3.new(top.X, ceil, top.Z), 0.1, STEEL)
		end
	end
	return m
end
-- a blade sign out of a wall: two boards back to back across the hall (each face its own readers)
local function blade(z: number, wallAt: Vector3, out: Vector3, travel: Vector3, y: number, ahead: { { any } }, back: { { any } }, w: number?)
	local W = w or 6
	local c = wallAt + out * (W / 2 + 0.3) + Vector3.new(0, y, 0)
	hanging(z, c - travel * 0.12, -travel, nil, ahead, W) -- read by those walking along +travel
	hanging(z, c + travel * 0.12, travel, nil, back, W)
	part("Bracket", zroot(z), Vector3.new(0.3, 0.3, W + 0.6), CFrame.lookAt(wallAt + out * (W / 2 + 0.3) + Vector3.new(0, y + (1.3 * math.max(#ahead, #back) + 0.3) / 2 + 0.2, 0), wallAt + Vector3.new(0, y + (1.3 * math.max(#ahead, #back) + 0.3) / 2 + 0.2, 0)), STEEL)
end

-- the Decon hall's checkpoint bulkhead at x -66 (map3 haiku pass: 104 straight studs with nothing to remember): a
-- hazard portal across the hall, a lit cyan band, signs on its header both ways
local function bulkhead()
	local m = model("Checkpoint", zroot(2))
	local x, z0, z1, H = -66, 185, 197, 13
	for _, z in { z0 + 1.6, z1 - 1.6 } do -- (proud of the walls' kit modules)
		for i = 0, 9 do
			part("Jamb", m, Vector3.new(1.4, H / 10, 1.2), CFrame.new(x, F + (i + 0.5) * H / 10, z), if i % 2 == 0 then HAZ else BLACK, SMOOTH)
		end
		glow(part("Band", m, Vector3.new(0.2, H - 1, 0.2), CFrame.new(x + 0.8, F + H / 2, z + (if z < 191 then 0.62 else -0.62)), COL.decon))
		glow(part("Band", m, Vector3.new(0.2, H - 1, 0.2), CFrame.new(x - 0.8, F + H / 2, z + (if z < 191 then 0.62 else -0.62)), COL.decon))
	end
	local hd = part("Header", m, Vector3.new(1.4, 1.6, z1 - z0), CFrame.new(x, F + H + 0.8, (z0 + z1) / 2), DARK, METAL)
	text(hd, Enum.NormalId.Left, "CHECKPOINT B", COL.decon) -- (both faces: the hall's halfway mark)
	text(hd, Enum.NormalId.Right, "CHECKPOINT B", COL.decon)
	for i = 0, 7 do
		part("HeaderBand", m, Vector3.new(1.42, 0.5, (z1 - z0) / 8), CFrame.new(x, F + H - 0.25, z0 + (i + 0.5) * (z1 - z0) / 8), if i % 2 == 0 then HAZ else BLACK, SMOOTH)
	end
	local sl = Instance.new("SpotLight")
	sl.Face, sl.Angle, sl.Range, sl.Brightness, sl.Color = Enum.NormalId.Bottom, 110, 18, 1.2, Color3.fromRGB(200, 240, 255)
	sl.Parent = glow(part("Lamp", m, Vector3.new(1.0, 0.3, 4), CFrame.new(x, F + H - 0.65, 191), Color3.fromRGB(220, 246, 255)))
	stripe(2, Vector3.new(x - 0.9, F, z0 + 1.2), Vector3.new(x - 0.9, F, z1 - 1.2), HAZ, 0.4)
	stripe(2, Vector3.new(x + 0.9, F, z0 + 1.2), Vector3.new(x + 0.9, F, z1 - 1.2), HAZ, 0.4)
end

local function wayfinding()
	local y = F
	-- route lines in the DESTINATION's colour (follow green to the Wing, orange to Power, white to the quarters), plus
	-- the area-colour runs inside the rooms
	local runs = {
		-- green: spawn -> along the north hall -> round the U-turn -> the south hall -> the Wing stair's mouth
		{ 2, Vector3.new(-28, y, 191.9), Vector3.new(-97.4, y, 191.9), "wing" }, { 2, Vector3.new(-97.4, y, 191.9), Vector3.new(-97.4, y, 159.6), "wing" },
		{ 2, Vector3.new(-97.4, y, 159.6), Vector3.new(-40, y, 159.6), "wing" }, { 2, Vector3.new(-40, y, 159.6), Vector3.new(-40, y, 162.4), "wing" },
		-- orange: spawn -> straight on through Decon Control -> the Power door
		{ 2, Vector3.new(-28, y, 190.1), Vector3.new(-118.9, y, 190.1), "power" }, { 2, Vector3.new(-118.9, y, 190.1), Vector3.new(-118.9, y, 211.8), "power" },
		{ 2, Vector3.new(-118.9, y, 211.8), Vector3.new(-126, y, 211.8), "power" },
		-- white: Decon Control -> the Staff Hall
		{ 2, Vector3.new(-115.6, y, 192.2), Vector3.new(-115.6, y, 216.5), "quarters" },
		{ 8, Vector3.new(-117, y, 220), Vector3.new(-117, y, 300) }, { 8, Vector3.new(-117, y, 302), Vector3.new(-116, y, 391) },
		{ 8, Vector3.new(-80, y, 453), Vector3.new(-62, y, 453) }, { 5, Vector3.new(118, y, 393), Vector3.new(118, y, 434) },
		{ 10, Vector3.new(-130, y, 211), Vector3.new(-173.5, y, 211) }, { 10, Vector3.new(-173.5, y, 211), Vector3.new(-173.5, y, 250.75) },
		{ 10, Vector3.new(-173.5, y, 250.75), Vector3.new(-176.5, y, 250.75) },
	}
	for _, r in runs do
		local col = if r[4] then COL[r[4]] else areaAt(r[2] + Vector3.new(0, 3, 0))
		stripe(r[1], r[2], r[3], col)
	end
	-- targets for the arrows (the next turn on the way, not the room's far centre: an arrow never points into a wall)
	local P = {
		power = { Vector3.new(-127, F, 211), "POWER STATION", "power" }, quarters = { Vector3.new(-117, F, 260), "STAFF QUARTERS", "quarters" },
		vault = { Vector3.new(-116, F, 393), "VAULT CELL LIFT", "vault" }, wing = { Vector3.new(-40, F, 170), "SPECIMEN WING", "wing" },
		cafe = { Vector3.new(76, F, 290), "CAFETERIA", "cafe" }, core = { Vector3.new(0, F, 272), "CORE", "core" },
		server = { Vector3.new(118, F, 391), "SERVER ROOM", "server" }, obs = { Vector3.new(-54, F, 465), "OBSERVATORY", "obs" },
		liftv = { Vector3.new(-61, F, 453), "VAULT CELL LIFT", "vault" }, decon = { Vector3.new(-110, F, 191), "DECON CONTROL", "decon" },
	}
	local function L(k: string, at: Vector3?)
		local p = P[k]
		return { at or p[1], p[2], p[3] }
	end
	local westC1 = Vector3.new(-100, F, 191) -- (from the spawn hall everything is straight on, west)
	-- head height (board bottom ~ F + 7.5: over heads, under the eye line from 20+ studs)
	hanging(2, Vector3.new(-34, F + 9, 191), Vector3.new(1, 0, 0), -26, { L("wing", westC1), L("power", westC1), L("quarters", westC1) })
	hanging(2, Vector3.new(-84, F + 9, 159), Vector3.new(-1, 0, 0), -26, { L("wing", Vector3.new(-30, F, 159)) }) -- (round the U-turn; the lit frame at the far end)
	hanging(8, Vector3.new(-117, F + 9, 254), Vector3.new(0, 0, -1), HR, { L("power"), L("vault") })
	hanging(8, Vector3.new(-117, F + 9, 306), Vector3.new(0, 0, -1), HR, { L("vault") })
	hanging(8, Vector3.new(-111, F + 9, 388), Vector3.new(0, 0, 1), HR, { L("power", Vector3.new(-117, F, 300)) })
	hanging(3, Vector3.new(-40, -66 + 9, 214), Vector3.new(0, 0, -1), -22, { L("cafe"), L("core") })
	hanging(5, Vector3.new(-52, F + 9, 453), Vector3.new(1, 0, 0), -4, { L("liftv") })
	-- the junction signs (wall boards + blades at head height, lit; one direction set per face). A wall board stands
	-- .95 off the wall face: in front of the kit wall modules + pilasters, never behind them (haiku review)
	hanging(2, Vector3.new(-125.05, F + 9.6, 187.4), Vector3.new(1, 0, 0), nil, { L("power"), L("quarters", Vector3.new(-117, F, 219)) }, 7) -- (left of the window, in the hall's sight line) -- Decon Control's far wall, facing the hall
	blade(8, Vector3.new(-124, F, 232), Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), 8.6,
		{ L("quarters", Vector3.new(-117, F, 300)), L("vault", Vector3.new(-117, F, 300)), L("power", Vector3.new(-125, F, 266)) }, { L("decon", Vector3.new(-117, F, 200)) }, 7)
	blade(5, Vector3.new(112, F, 404), Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), 8.6, { L("liftv", Vector3.new(118, F, 440)), L("obs", Vector3.new(118, F, 440)) }, { L("cafe", Vector3.new(118, F, 380)) }, 7)
	local srv = Vector3.new(118, F, 392) -- the cafe side of the Server door: where it leads
	hanging(4, Vector3.new(128.6, F + 8.5, 389.05), Vector3.new(0, 0, -1), nil, { L("server", srv), L("liftv", srv), L("obs", srv) }, 8)
	-- names inside the Staff Quarters + the Wing stair's mouth
	hanging(8, Vector3.new(-101.2, F + 9, 300.95), Vector3.new(0, 0, 1), nil, { { nil, "STAFF QUARTERS", "quarters" }, { nil, "CANTEEN", "quarters" } }, 7.4)
	hanging(8, Vector3.new(-127.05, F + 8.5, 331), Vector3.new(1, 0, 0), nil, { { nil, "DORMITORY", "quarters" } }, 7)
	hanging(8, Vector3.new(-157.05, F + 10.3, 376), Vector3.new(1, 0, 0), nil, { { nil, "SHOWERS", "quarters" } }, 6) -- (over the shower block's doorway)
	doorDress("WingStair", CFrame.new(-46, F, 159) * CFrame.Angles(0, math.rad(270), 0), 9.6, 12, 0.6, "Opening", 2, false,
		{ { "DECON HALLS", "decon" }, { "SPECIMEN WING  (DOWN)", "wing" } })
	bulkhead()
end

------------------------------------------------------------------------------------------------------- power station
local function turbine(z: number, at: Vector3)
	local m = model("Turbine", zroot(z))
	local PAINT, PAINT2 = Color3.fromRGB(86, 96, 84), Color3.fromRGB(64, 72, 66)
	local c = CFrame.new(at) -- axis along X
	solid(part("Plinth", m, Vector3.new(26, 1.6, 11), c * CFrame.new(0, 0.8, 0), DARK, DIAMOND))
	for _, e in { -1, 1 } do
		part("PlinthBand", m, Vector3.new(26.1, 0.5, 0.1), CFrame.new(at.X, F + 1.3, at.Z + e * 5.52), HAZ, SMOOTH)
	end
	local cy = F + 1.6 + 5.4
	solid(part("Housing", m, Vector3.new(20, 10.4, 10.4), CFrame.new(at.X, cy, at.Z), PAINT, METAL, CYL))
	for i = -2, 2 do
		part("Rib", m, Vector3.new(0.7, 11.2, 11.2), CFrame.new(at.X + i * 4.4, cy, at.Z), PAINT2, METAL, CYL)
	end
	solid(part("Generator", m, Vector3.new(7, 9.6, 9.6), CFrame.new(at.X - 13, cy - 0.4, at.Z), Color3.fromRGB(70, 74, 80), METAL))
	part("GenGrille", m, Vector3.new(0.1, 6, 7), CFrame.new(at.X - 16.55, cy, at.Z), BLACK, DIAMOND)
	part("Cone", m, Vector3.new(3, 8, 8), CFrame.new(at.X + 11.5, cy, at.Z), STEEL, METAL, CYL)
	part("Hub", m, Vector3.new(1.4, 3, 3), CFrame.new(at.X + 13.6, cy, at.Z), DARK, METAL, CYL)
	glow(part("Status", m, Vector3.new(0.1, 0.5, 4), CFrame.new(at.X - 16.56, cy + 3.8, at.Z), Color3.fromRGB(255, 150, 60)), true)
	-- the exhaust up to the roof, the conduit along the floor to the breaker wall (x -178)
	rod("Stack", m, Vector3.new(at.X + 4, cy + 5, at.Z), Vector3.new(at.X + 4, -6, at.Z), 2.6, STEEL)
	rod("StackBand", m, Vector3.new(at.X + 4, cy + 9, at.Z), Vector3.new(at.X + 4, cy + 9.6, at.Z), 3.0, HAZ, SMOOTH)
	local gx = at.X - 16.5
	rod("Conduit", m, Vector3.new(gx, F + 0.7, at.Z + 3), Vector3.new(-177.8, F + 0.7, at.Z + 3), 1.1, Color3.fromRGB(60, 60, 58))
	rod("ConduitUp", m, Vector3.new(-177.8, F + 0.7, at.Z + 3), Vector3.new(-177.8, F + 9.5, at.Z + 3), 1.1, Color3.fromRGB(60, 60, 58))
end

local function breakerWall(hook: BasePart?)
	local z0 = hook and hook.Position.Z or 250.75
	local wx = -178.9 -- the panel's face plane (the kit wall's front ~ -179.3)
	local m = model("BreakerWall", zroot(10))
	solid(part("Backing", m, Vector3.new(0.6, 13, 17), CFrame.new(wx - 0.3, F + 6.5, z0), Color3.fromRGB(58, 62, 66), METAL))
	part("Cap", m, Vector3.new(0.9, 0.5, 17.4), CFrame.new(wx - 0.15, F + 13.2, z0), HAZ, SMOOTH)
	for row = 0, 1 do
		for k = -2, 2 do
			if k ~= 0 then
				local c = CFrame.new(wx + 0.3, F + 4 + row * 5, z0 + k * 3.4)
				part("Cabinet", m, Vector3.new(0.6, 3.8, 2.8), c, Color3.fromRGB(76, 82, 78), METAL)
				part("Door", m, Vector3.new(0.06, 3.4, 2.5), c * CFrame.new(0.32, 0, 0), Color3.fromRGB(88, 96, 90), METAL)
				glow(part("Pilot", m, Vector3.new(0.1, 0.3, 0.3), c * CFrame.new(0.36, 1.3, 0.8), Color3.fromRGB(120, 255, 140)), true)
				glow(part("Fault", m, Vector3.new(0.1, 0.3, 0.3), c * CFrame.new(0.36, 1.3, 0.3), Color3.fromRGB(255, 70, 50)))
			end
		end
	end
	-- the ONE big lever: a housing, the arm on a pivot (model PowerLever, attr Pivot), the red grip
	local hz = CFrame.new(wx + 0.7, F + 5.2, z0)
	part("Housing", m, Vector3.new(1.4, 4.4, 2.6), hz, Color3.fromRGB(64, 68, 72), METAL)
	part("HousingStripe", m, Vector3.new(1.42, 0.5, 2.62), hz * CFrame.new(0, -1.9, 0), HAZ, SMOOTH)
	local lever = model("PowerLever", m)
	local pivot = hz * CFrame.new(0.9, 0.9, 0)
	lever:SetAttribute("Pivot", pivot)
	local arm = model("Arm", lever)
	part("Shaft", arm, Vector3.new(0.45, 3.4, 0.45), pivot * CFrame.new(0.2, 1.7, 0), STEEL, METAL)
	part("Grip", arm, Vector3.new(1.6, 0.6, 0.6), pivot * CFrame.new(0.2, 3.5, 0) * CFrame.Angles(0, math.rad(90), 0), RED, SMOOTH, CYL)
	part("Boss", arm, Vector3.new(0.9, 1.1, 1.1), pivot, DARK, METAL, CYL)
	arm.PrimaryPart = arm:FindFirstChild("Boss") :: BasePart
	local plate = part("Plate", m, Vector3.new(0.12, 1.6, 9), CFrame.new(wx + 0.05, F + 11.85, z0), DARK, SMOOTH) -- (clear of the cabinet tops)
	text(plate, Enum.NormalId.Right, "MAIN BREAKER", COL.power)
	local beacon = part("Beacon", m, Vector3.new(0.7, 0.7, 0.7), CFrame.new(wx + 0.5, F + 12.3, z0 + 5.4), RED, NEON, Enum.PartType.Ball)
	beacon.Name = "LabLens_Glow_Beacon"
	local pl = Instance.new("PointLight")
	pl.Color, pl.Range, pl.Brightness = Color3.fromRGB(255, 90, 50), 14, 1.4
	pl.Parent = beacon
end

----------------------------------------------------------------------------------------------------- staff quarters
local function bunk(m: Model, cf: CFrame) -- cf: the bunk's centre on the floor, its length along local Z
	local FR, MAT, BL = Color3.fromRGB(70, 76, 80), Color3.fromRGB(184, 182, 170), Color3.fromRGB(84, 104, 94) -- (cloth = SmoothPlastic: the Look turns Fabric to gravel)
	for _, ex in { -1.5, 1.5 } do
		for _, ez in { -3.4, 3.4 } do
			part("Post", m, Vector3.new(0.25, 6.4, 0.25), cf * CFrame.new(ex, 3.2, ez), FR)
		end
	end
	for _, y in { 1.2, 4.4 } do
		solid(part("Frame", m, Vector3.new(3.2, 0.3, 7), cf * CFrame.new(0, y, 0), FR))
		part("Mattress", m, Vector3.new(2.9, 0.5, 6.6), cf * CFrame.new(0, y + 0.4, 0), MAT, SMOOTH)
		part("Blanket", m, Vector3.new(3.0, 0.12, 4.2), cf * CFrame.new(0, y + 0.66, 1.1) * CFrame.Angles(math.rad(1.5), 0, 0), BL, SMOOTH)
		part("Pillow", m, Vector3.new(2.2, 0.4, 1.0), cf * CFrame.new(0, y + 0.8, -2.6), Color3.fromRGB(196, 194, 184), SMOOTH)
	end
	part("GuardRail", m, Vector3.new(0.15, 0.15, 6.8), cf * CFrame.new(1.5, 5.6, 0), FR)
	for i = 0, 3 do
		part("Ladder", m, Vector3.new(0.15, 0.12, 1.0), cf * CFrame.new(1.55, 1.8 + i * 0.85, 2.8), FR)
	end
end

local function quarters()
	local m = model("Bunks", zroot(8))
	for _, z in { 318, 325.5, 333, 340.5, 348 } do
		bunk(m, CFrame.new(-176.1, F, z) * CFrame.Angles(0, math.rad(90), 0))
		bunk(m, CFrame.new(-152, F, z) * CFrame.Angles(0, math.rad(90), 0))
	end
	-- the shower cell (x -180..-160, z 364..392): tiles, three stalls on the E wall, heads + pipes, drains, a curtain rail
	local s = model("Showers", zroot(8))
	local TILE = Color3.fromRGB(176, 182, 178)
	part("TileFloor", s, Vector3.new(19.8, 0.06, 27.8), CFrame.new(-170, F + 0.03, 378), Color3.fromRGB(150, 156, 152), Enum.Material.CeramicTiles)
	for _, w in { { Vector3.new(20, 6, 0.1), CFrame.new(-170, F + 3, 364.06) },
		{ Vector3.new(20, 6, 0.1), CFrame.new(-170, F + 3, 361.94) }, { Vector3.new(0.1, 6, 8), CFrame.new(-157.94, F + 3, 368) },
		{ Vector3.new(0.1, 6, 12), CFrame.new(-157.94, F + 3, 386) } } do
		part("Tiles", s, w[1], w[2], TILE, Enum.Material.CeramicTiles)
	end
	for i, z in { 367, 372.5, 378 } do
		part("Pipe", s, Vector3.new(0.25, 7.5, 0.25), CFrame.new(-179.0, F + 3.9, z), STEEL)
		part("Arm", s, Vector3.new(1.2, 0.2, 0.2), CFrame.new(-178.4, F + 7.6, z), STEEL)
		part("Head", s, Vector3.new(0.3, 0.9, 0.9), CFrame.new(-177.8, F + 7.45, z) * CFrame.Angles(0, 0, math.rad(-20)), STEEL, METAL, CYL)
		part("Valve", s, Vector3.new(0.3, 0.6, 0.6), CFrame.new(-178.95, F + 4, z), Color3.fromRGB(176, 60, 50), METAL, CYL)
		part("Drain", s, Vector3.new(0.05, 0.8, 0.8), CFrame.new(-176.5, F + 0.07, z) * CFrame.Angles(0, 0, math.rad(90)), BLACK, DIAMOND, CYL)
		if i < 3 then
			part("Stall", s, Vector3.new(4.2, 6.5, 0.15), CFrame.new(-177.0, F + 3.6, z + 2.75), Color3.fromRGB(150, 160, 156), SMOOTH)
		end
	end
	part("CurtainRail", s, Vector3.new(0.12, 0.12, 15), CFrame.new(-174.6, F + 8.2, 372.5), STEEL)
	for i = 0, 5 do
		part("Curtain", s, Vector3.new(0.08, 5.2, 1.6), CFrame.new(-174.6, F + 5.5, 366.2 + i * 2.4 + (i % 2) * 0.4) * CFrame.Angles(0, math.rad(if i % 2 == 0 then 12 else -10), 0), Color3.fromRGB(150, 168, 170), SMOOTH)
	end
end

----------------------------------------------------------------------------------------------------- vault cell lift
local function vaultLift(level: Instance, hook: BasePart?, spot: BasePart?)
	local cx, cz = -105, 435
	local W = 10
	if hook then
		cx, cz = hook.Position.X, hook.Position.Z
	end
	local m = model("VaultShaft", zroot(8))
	local VIO = COL.vault
	-- the shaft: 4 posts from the pit floor to +14 over the deck, a head frame + motor, chevrons, violet strips
	for _, ex in { -1, 1 } do
		for _, ez in { -1, 1 } do
			local x, z = cx + ex * (W / 2 + 0.55), cz + ez * (W / 2 + 0.55)
			solid(part("Post", m, Vector3.new(0.9, F + 14 - PITF, 0.9), CFrame.new(x, (F + 14 + PITF) / 2, z), Color3.fromRGB(60, 58, 70), METAL))
			for _, y in { PITF + 9, F + 10 } do -- short lit tubes, not full-height neon (review: glare)
				glow(part("Strip", m, Vector3.new(0.14, 1.6, 0.14), CFrame.new(x - ex * 0.5, y, z - ez * 0.5), VIO))
			end
			for i = 0, 7 do
				part("Chevron", m, Vector3.new(1.0, 0.5, 1.0), CFrame.new(x, PITF + 0.6 + i * 1.2, z), if i % 2 == 0 then HAZ else BLACK, SMOOTH)
			end
		end
		part("HeadBeam", m, Vector3.new(0.9, 0.9, W + 2), CFrame.new(cx + ex * (W / 2 + 0.55), F + 14, cz), Color3.fromRGB(60, 58, 70), METAL)
		part("HeadBeamX", m, Vector3.new(W + 2, 0.9, 0.9), CFrame.new(cx, F + 14, cz + ex * (W / 2 + 0.55)), Color3.fromRGB(60, 58, 70), METAL)
	end
	part("Motor", m, Vector3.new(3, 2.2, 3), CFrame.new(cx, F + 15.5, cz), DARK, METAL)
	part("Drum", m, Vector3.new(4, 1.6, 1.6), CFrame.new(cx, F + 15.2, cz + 2.2), STEEL, METAL, CYL)
	for _, ex in { -1, 1 } do
		-- the hoist ropes: drum -> the car's crosshead (Services/LabLift keeps their foot on the car while it rides)
		local cab = part("Cable", m, Vector3.new(0.14, F + 14.4 - (F + CAGE), 0.14), CFrame.new(cx + ex * 2, (F + 14.4 + F + CAGE) / 2, cz), BLACK)
		cab:SetAttribute("Top", F + 14.4)
		CollectionService:AddTag(cab, "LabLiftCable")
	end
	local sl = Instance.new("SpotLight")
	sl.Face, sl.Angle, sl.Range, sl.Brightness, sl.Color = Enum.NormalId.Bottom, 70, 40, 1.4, Color3.fromRGB(200, 170, 255)
	sl.Parent = glow(part("ShaftLamp", m, Vector3.new(2, 0.3, 2), CFrame.new(cx, F + 13.4, cz), Color3.fromRGB(220, 200, 255)))
	-- lit LIFT signs on the shaft head: to the N deck (the way in) and to the link from the server room (map3 haiku pass)
	for _, f in { { Vector3.new(cx + W / 2 + 1.15, F + 10.6, cz), Vector3.new(1, 0, 0) }, { Vector3.new(cx, F + 10.6, cz + W / 2 + 1.15), Vector3.new(0, 0, 1) } } do
		hanging(8, f[1], f[2], nil, { { nil, "VAULT CELL LIFT", "vault" }, { nil, "DOWN TO THE VAULT CELL", "vault" } }, 8)
	end
	-- the car (Structure.VaultLiftCar: Services/LabLift unanchors + rides it; built at the top, its floor flush with the deck)
	local old = level.Structure:FindFirstChild("VaultLiftCar")
	if old then
		old:Destroy()
	end
	local car = Instance.new("Model")
	car.Name = "VaultLiftCar"
	-- (a .3 floor: at the bottom stop it rests ON the pit floor, its top .3 over it)
	local base = solid(part("Floor", car, Vector3.new(W - 0.3, 0.3, W - 0.3), CFrame.new(cx, F - 0.15, cz), Color3.fromRGB(70, 68, 76), DIAMOND))
	base.CanTouch = true
	car.PrimaryPart = base
	for _, e in { -1, 1 } do
		part("Edge", car, Vector3.new(W - 0.3, 0.06, 0.4), CFrame.new(cx, F + 0.03, cz + e * (W / 2 - 0.4)), HAZ, SMOOTH)
	end
	-- the top landing's gates: fixed on the pit faces (-X, -Z: a drop at the top, the way out at the bottom) and on the
	-- +X deck face (the car's cage side covers it); the +Z face (the way in) has a LANDING gate that Services/LabLift
	-- closes while the car is away from the top (map3 haiku pass: no open shaft over a 20-stud drop)
	for _, g in { { Vector3.new(0.3, 3.6, W + 0.2), Vector3.new(cx - W / 2 - 0.55, F + 1.8, cz), false }, { Vector3.new(W + 0.2, 3.6, 0.3), Vector3.new(cx, F + 1.8, cz - W / 2 - 0.55), false },
		{ Vector3.new(0.3, 3.6, W + 0.2), Vector3.new(cx + W / 2 + 0.55, F + 1.8, cz), false }, { Vector3.new(W + 0.2, 3.6, 0.3), Vector3.new(cx, F + 1.8, cz + W / 2 + 0.55), true } } do
		local gm = if g[3] then model("LandingGate", m) else m
		local col = solid(part("GateCol", gm, g[1], CFrame.new(g[2]), STEEL))
		col.Transparency = 1
		for _, y in { -1.6, -0.1, 1.4 } do
			part("GateBar", gm, Vector3.new(math.max(g[1].X, 0.16), 0.16, math.max(g[1].Z, 0.16)), CFrame.new(g[2] + Vector3.new(0, y, 0)), HAZ, SMOOTH)
		end
		if g[3] then -- open while the car stands at the top (built there)
			CollectionService:AddTag(gm, "LabLiftLandingGate")
			col.CanCollide = false
			for _, b in gm:GetChildren() do
				if b.Name == "GateBar" then
					b.Transparency = 1
				end
			end
		end
	end
	-- the cage: corner posts, a crosshead frame, mesh sides on +-X (the way in at the top = +Z, the N deck; out at the
	-- bottom = -Z, into the pit), a kick plate and a hand rail on the open faces' corners
	local CH = CAGE
	local hw = W / 2 - 0.35
	for _, ex in { -1, 1 } do
		for _, ez in { -1, 1 } do
			part("CagePost", car, Vector3.new(0.3, CH, 0.3), CFrame.new(cx + ex * hw, F + CH / 2, cz + ez * hw), STEEL)
		end
		part("CageTopX", car, Vector3.new(0.3, 0.3, 2 * hw), CFrame.new(cx + ex * hw, F + CH, cz), STEEL)
		part("CageTopZ", car, Vector3.new(2 * hw, 0.3, 0.3), CFrame.new(cx, F + CH, cz + ex * hw), STEEL)
		-- a mesh side: bars + two rails, solid to the knee (a kick plate)
		solid(part("Kick", car, Vector3.new(0.12, 1.2, 2 * hw), CFrame.new(cx + ex * hw, F + 0.6, cz), Color3.fromRGB(70, 68, 76), METAL))
		part("KickBand", car, Vector3.new(0.14, 0.3, 2 * hw), CFrame.new(cx + ex * hw, F + 0.95, cz), HAZ, SMOOTH)
		for i = 1, 8 do
			part("Bar", car, Vector3.new(0.1, CH - 1.2, 0.1), CFrame.new(cx + ex * hw, F + 1.2 + (CH - 1.2) / 2, cz - hw + i * 2 * hw / 9), STEEL)
		end
		for _, y in { 3.6, CH - 1.6 } do
			part("SideRail", car, Vector3.new(0.14, 0.14, 2 * hw), CFrame.new(cx + ex * hw, F + y, cz), STEEL)
		end
		local col = solid(part("SideCol", car, Vector3.new(0.3, CH - 1.2, 2 * hw), CFrame.new(cx + ex * hw, F + 1.2 + (CH - 1.2) / 2, cz), STEEL))
		col.Transparency = 1
	end
	part("Crosshead", car, Vector3.new(0.5, 0.5, 2 * hw), CFrame.new(cx, F + CH + 0.1, cz), DARK, METAL)
	for _, ex in { -1, 1 } do
		part("Sheave", car, Vector3.new(0.3, 1.1, 1.1), CFrame.new(cx + ex * 2, F + CH + 0.5, cz), STEEL, METAL, CYL)
	end
	local panelPost = part("PanelPost", car, Vector3.new(0.35, 3.4, 0.35), CFrame.new(cx - W / 2 + 1.0, F + 1.7, cz - W / 2 + 1.0), STEEL)
	local panel = part("LiftCarPanel", car, Vector3.new(0.8, 1.2, 0.3), panelPost.CFrame * CFrame.new(0.3, 1.2, 0.25), DARK, SMOOTH)
	glow(part("Button", car, Vector3.new(0.3, 0.3, 0.1), panel.CFrame * CFrame.new(0, 0.2, 0.17), Color3.fromRGB(120, 255, 140)))
	for _, p in car:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
		end
	end
	car:SetAttribute("Top", F)
	car:SetAttribute("Bottom", PITF + 0.3)
	car.Parent = level.Structure
	-- the call panels (top: on the N deck beside the shaft; bottom: in the pit by the car's -Z side)
	for _, c in { { "LiftCallTop", CFrame.new(cx - W / 2 - 2.2, F, cz + W / 2 + 2.2) }, { "LiftCallBottom", CFrame.new(cx + W / 2 - 1, PITF, cz - W / 2 - 2.4) } } do
		local post = solid(part("CallPost", m, Vector3.new(0.5, 4, 0.5), c[2] * CFrame.new(0, 2, 0), STEEL))
		local stale = level.Structure:FindFirstChild(c[1]) -- (older builds parented these to Structure: 6 stacked copies)
		while stale do
			stale:Destroy()
			stale = level.Structure:FindFirstChild(c[1])
		end
		local box = part(c[1], m, Vector3.new(1.1, 1.4, 0.5), c[2] * CFrame.new(0, 4.4, 0), DARK, SMOOTH) -- (rebuilt with the rework)
		box.CanQuery = true -- (the prompt's line of sight)
		local btn = glow(part("CallButton", m, Vector3.new(0.35, 0.35, 0.12), c[2] * CFrame.new(0, 4.5, -0.3), Color3.fromRGB(180, 140, 255)))
		local bl = Instance.new("PointLight") -- (the call panel reads from across the deck / the pit)
		bl.Color, bl.Range, bl.Brightness, bl.Shadows = Color3.fromRGB(190, 150, 255), 7, 1.2, false
		bl.Parent = btn
		local _ = post
	end
	-- hazard edges + rails round the pit (open: the stair top x PX0..PX0+8 at z PZ1, the car's sides)
	local PX0, PX1, PZ0, PZ1 = -134, -100, 400, 440
	local runs = { -- (a, b, the deck side)
		{ Vector3.new(PX0, F, PZ0), Vector3.new(PX1, F, PZ0), Vector3.new(0, 0, -1) }, { Vector3.new(PX0, F, PZ0), Vector3.new(PX0, F, PZ1), Vector3.new(-1, 0, 0) },
		{ Vector3.new(PX0 + 8, F, PZ1), Vector3.new(cx - W / 2 - 1.1, F, PZ1), Vector3.new(0, 0, 1) }, { Vector3.new(PX1, F, PZ0), Vector3.new(PX1, F, cz - W / 2 - 1.1), Vector3.new(1, 0, 0) },
	}
	local r = model("PitRails", zroot(8))
	local postAt = {}
	for _, run in runs do
		local a, b = run[1], run[2]
		local d = (b - a)
		local L = d.Magnitude
		local cf = CFrame.lookAt((a + b) / 2, b)
		stripe(8, a + run[3] * 0.45, b + run[3] * 0.45, HAZ, 0.5)
		solid(part("RailCol", r, Vector3.new(0.3, 3.6, L), cf * CFrame.new(0, 1.8, 0), STEEL)).Transparency = 1
		for _, y in { 1.6, 3.3 } do
			part("Rail", r, Vector3.new(0.16, 0.16, L), cf * CFrame.new(0, y, 0), STEEL)
		end
		local n = math.max(1, math.ceil(L / 4))
		for i = 0, n do
			local at = cf * CFrame.new(0, 1.75, -L / 2 + i * L / n)
			local key = ("%d,%d"):format(math.round(at.X * 2), math.round(at.Z * 2))
			if not postAt[key] then -- (two runs meet at a corner: one post, not two coincident)
				postAt[key] = true
				part("Post", r, Vector3.new(0.28, 3.5, 0.28), at, STEEL)
			end
		end
		part("Kick", r, Vector3.new(0.1, 0.3, L), cf * CFrame.new(0, 0.19, 0), HAZ, SMOOTH)
	end
	-- the Vault Cell's floor ring (violet, always on) + a hazard square
	local sp = spot and spot.Position or Vector3.new(-114, PITF, 410)
	local ring = model("VaultRing", zroot(8))
	for i = 0, 15 do
		local t = i * math.pi / 8
		-- painted, not neon (review: glare); the RingLight + the pit spot light it
		part("Ring", ring, Vector3.new(1.6, 0.05, 0.25), CFrame.new(sp.X + math.cos(t) * 6, PITF + 0.03, sp.Z + math.sin(t) * 6) * CFrame.Angles(0, -t + math.pi / 2, 0), VIO:Lerp(Color3.new(), 0.2), SMOOTH)
	end
	local pl = Instance.new("PointLight")
	pl.Color, pl.Range, pl.Brightness = VIO, 16, 0.9
	pl.Parent = part("RingLight", ring, Vector3.new(0.2, 0.2, 0.2), CFrame.new(sp.X, PITF + 1, sp.Z), VIO)
	ring.RingLight.Transparency = 1
end

--------------------------------------------------------------------------------------------------------- hazmat
local SUITS = { -- (wall-face point on the floor, the room-side normal): Map 1's suits beside the lockers banks
	{ 8, Vector3.new(-159.5, F, 300), Vector3.new(0, 0, 1) },
	{ 8, Vector3.new(-116.5, F, 460), Vector3.new(0, 0, -1) },
	{ 3, Vector3.new(-81, -66, 203.2), Vector3.new(0, 0, 1) },
}
local function hazmat(level: Instance): string
	local hidden = 0
	local dress = level.Structure:FindFirstChild("LabDress")
	for _, d in dress and dress:GetDescendants() or {} do
		if d.Name == "BwDressLabKitLockers_C2" and d:IsA("BasePart") then -- the quick stand-in suit (lab_props.lockers)
			d.Transparency = 1
			d.CastShadow = false
			hidden += 1
		end
	end
	local tpl = ServerStorage:FindFirstChild("LabExtra") and ServerStorage.LabExtra:FindFirstChild("HazmatSuits")
	if not tpl then
		return ("suits MISSING (ServerStorage.LabExtra.HazmatSuits), stand-ins hidden %d"):format(hidden)
	end
	local n = 0
	for _, s in SUITS do
		local m = tpl:Clone()
		m.Name = "HazmatSuits"
		local at = s[2] + s[3] * 0.78 -- in front of the kit wall field
		m:PivotTo(CFrame.lookAt(at, at + s[3]))
		m.Parent = zroot(s[1])
		n += 1
	end
	return ("suits %d (Map 1), stand-ins hidden %d"):format(n, hidden)
end


local function junction(m: Instance, at: Vector3, n: Vector3, label: string?, col: Color3?)
	local cf = CFrame.lookAt(at, at + n) -- LookVector out of the wall: its Front face (-Z) faces the room
	part("Box", m, Vector3.new(1.6, 2.2, 0.7), cf * CFrame.new(0, 0, -0.35), Color3.fromRGB(70, 78, 72), METAL)
	part("Lid", m, Vector3.new(1.4, 2.0, 0.08), cf * CFrame.new(0, 0, -0.72), Color3.fromRGB(84, 92, 86), METAL)
	part("Stripe", m, Vector3.new(1.42, 0.22, 0.09), cf * CFrame.new(0, 0.7, -0.73), HAZ, SMOOTH)
	local lamp = glow(part("Lamp", m, Vector3.new(0.5, 0.5, 0.5), cf * CFrame.new(0, 1.7, -0.45), Color3.fromRGB(255, 200, 140), NEON, Enum.PartType.Ball))
	for _, e in { -1, 1 } do
		part("Cage", m, Vector3.new(0.06, 0.7, 0.06), cf * CFrame.new(e * 0.28, 1.7, -0.62), STEEL)
	end
	local pl = Instance.new("PointLight")
	pl.Color, pl.Range, pl.Brightness, pl.Shadows = Color3.fromRGB(255, 196, 140), 10, 0.5, false
	pl.Parent = lamp
	if label then
		local plate = part("Plate", m, Vector3.new(5.5, 1.3, 0.08), cf * CFrame.new(0, 3.3, -0.05), DARK, SMOOTH)
		text(plate, Enum.NormalId.Front, label, col or STEEL)
	end
end
-- the Rod Bay's mouth (map3 haiku pass, the drop gate): the bay runs at 45 deg and its end cap crosses the server room's
-- S wall hole (x 59..101) diagonally, so beside the shutter a triangle opened onto the void (stars through the hole, a
-- fall to nothing at (84..100, -46, 428..434)). Two plain walls close it: one along the bay's end cap from the floor's
-- corner to Wall1's end, one in the server wall's plane from there to the hole's east jamb.
local function rodBayMouth(level: Instance)
	local shell = level.Structure:FindFirstChild("LabShell")
	local ref = shell and shell:FindFirstChild("Server_WS_6", true)
	local ref2 = shell and shell:FindFirstChild("RodBay_Wall1", true)
	local m = model("RodBayMouth", zroot(5))
	local y0, y1 = F, -22 -- (on the sill strip, under the hole's head)
	local h = y1 - y0
	local function wall(a: Vector3, b: Vector3, r: BasePart?)
		local mid = (a + b) / 2 + Vector3.new(0, y0 + h / 2, 0)
		local p = solid(part("Wall", m, Vector3.new(2, h, (b - a).Magnitude), CFrame.lookAt(mid, mid + (b - a)), DARK, METAL))
		if r then
			p.Color, p.Material, p.MaterialVariant = r.Color, r.Material, r.MaterialVariant
		end
		-- a hazard kick band (the mouth reads as a closed bay corner, not a seam)
		part("Kick", m, Vector3.new(2.1, 0.6, (b - a).Magnitude), CFrame.lookAt((a + b) / 2 + Vector3.new(0, F + 0.3, 0), (a + b) / 2 + Vector3.new(0, F + 0.3, 0) + (b - a)), HAZ, SMOOTH)
	end
	local ax = Vector3.new(0.7071, 0, 0.7071) -- the bay's axis (centre (66.5, 420.5), half length 21, half width 12 + the wall)
	local cap = Vector3.new(66.5, 0, 420.5) + ax * 22 -- (a stud past the floor's end)
	local perp = Vector3.new(0.7071, 0, -0.7071)
	wall(cap + perp * 1.2, cap + perp * 14, ref2)
	wall(Vector3.new(82.4, 0, 435), Vector3.new(100.8, 0, 435), ref) -- (to the jamb, never into it: coplanar faces)
	junction(m, Vector3.new(92, F + 3.4, 435 + 1.05), Vector3.new(0, 0, 1), "ROD BAY  NO ENTRY", COL.core) -- (the server side: not a blank slab)
	for k = 0, 1 do
		rod("Conduit", m, Vector3.new(83.5, F + 7 + k * 0.5, 436.25), Vector3.new(100.2, F + 7 + k * 0.5, 436.25), 0.22, Color3.fromRGB(70, 76, 80))
	end
end

-------------------------------------------------------------------------------------- bare walls (map3 haiku pass)
-- the walls the kit dressing skips (a stair runs along them / a jamb strip too narrow for a module): service runs, a
-- junction box with a dim caged lamp, level plates. Render-only.
local function bareWalls()
	-- the Observatory stair tower: conduits up two corners, a box + a level plate on every landing, a box on the
	-- narrow strip beside the door
	local m = model("TowerDress", zroot(7))
	for _, c in { { -59.4, 466.6, OBS_TOP }, { -44.6, 495.4, OBS_TOP }, { -44.6, 466.6, -0.6 } } do -- (the last stops under the top door)
		for k = 0, 1 do
			local o = if c[1] < -52 then Vector3.new(k * 0.5, 0, 0) else Vector3.new(-k * 0.5, 0, 0)
			rod("Conduit", m, Vector3.new(c[1], F, c[2]) + o, Vector3.new(c[1], c[3], c[2]) + o, 0.22, Color3.fromRGB(70, 76, 80))
		end
	end
	local levels = { { 494.9, F + 11.5, -1, "OBS STAIR  LEVEL 1" }, { 467.1, F + 23, 1, "OBS STAIR  LEVEL 2" }, { 494.9, F + 34.5, -1, "OBS STAIR  LEVEL 3" },
		{ 467.1, 0, 1, "OBSERVATORY  >" } }
	for _, l in levels do
		junction(m, Vector3.new(-50.6, l[2] + 3.2, l[1]), Vector3.new(0, 0, l[3]), l[4], COL.obs) -- (clear of the pilaster at x -47)
	end
	junction(m, Vector3.new(-47, F + 3.4, 467.1), Vector3.new(0, 0, 1), "OBS STAIR  GROUND", COL.obs)
	-- the W wall beside the z- flights (F1, F3): a box mid-flight + a conduit pair up the slope
	for _, f in { { F + 23, F + 11.5 }, { 0, F + 34.5 } } do -- (top, foot)
		local mid = (f[1] + f[2]) / 2
		junction(m, Vector3.new(-44.1, mid + 3.6, 483), Vector3.new(-1, 0, 0), nil)
		for k = 0, 1 do
			rod("Conduit", m, Vector3.new(-44.5, f[2] + 6.5 + k * 0.5, 491), Vector3.new(-44.5, f[1] + 6.5 + k * 0.5, 475), 0.2, Color3.fromRGB(70, 76, 80))
		end
	end
	-- the Vault Cell pit's back stair: its wall (x -134) gets a wall rail on brackets up the slope, two conduits, boxes
	local v = model("PitStairDress", zroot(8))
	local a, b = Vector3.new(-133.75, PITF + 3.2, 404), Vector3.new(-133.75, F + 3.2, 440)
	rod("WallRail", v, a, b, 0.18, HAZ, SMOOTH)
	for i = 0, 6 do
		local p = a:Lerp(b, i / 6)
		part("Bracket", v, Vector3.new(0.5, 0.12, 0.12), CFrame.new(p - Vector3.new(0.2, 0.06, 0)), STEEL)
	end
	for k = 0, 1 do
		rod("Conduit", v, Vector3.new(-133.8, PITF + 9 + k * 0.6, 401), Vector3.new(-133.8, F + 9 + k * 0.6, 441), 0.22, Color3.fromRGB(70, 76, 80))
	end
	junction(v, Vector3.new(-133.9, PITF + 5.5, 406), Vector3.new(1, 0, 0), "PIT LEVEL  -20", COL.vault)
	junction(v, Vector3.new(-133.9, PITF + 17.5, 430), Vector3.new(1, 0, 0), nil)
	junction(v, Vector3.new(-133.9, PITF + 11.5, 419), Vector3.new(1, 0, 0), "VAULT CELL  ACCESS", COL.vault)
	for _, z in { 410, 424, 436 } do -- (hazard chevrons on the wall at shoulder height: the stair's edge reads in the dark)
		local y = PITF + (z - 403.5) * 0.54 + 4.6
		part("Chevron", v, Vector3.new(0.08, 0.5, 3), CFrame.new(-133.96, y, z), HAZ, SMOOTH)
	end
end

-------------------------------------------------------------------------------- work lights (always on: emergency circuit)
-- (map3 haiku pass: the Power Station floor + lever, the Staff Quarters / canteen and the Vault Cell pit floor read
-- near-black before power) warm pools at floor level; dark but readable. No shadows (cheap).
local function workLights(): number
	local W, AMBER, PALE = Color3.fromRGB(255, 196, 140), Color3.fromRGB(255, 150, 70), Color3.fromRGB(236, 226, 210)
	local list = { -- zone, pos, kind, colour, brightness, range
		{ 10, Vector3.new(-171.5, F + 9.5, 250.75), "spot", W, 2.4, 16 }, -- the lever
		{ 10, Vector3.new(-140, F + 3, 206), "point", AMBER, 0.8, 22 }, { 10, Vector3.new(-140, F + 3, 250), "point", AMBER, 0.8, 22 },
		{ 10, Vector3.new(-140, F + 3, 292), "point", AMBER, 0.8, 22 }, { 10, Vector3.new(-168, F + 3, 236), "point", AMBER, 0.7, 18 },
		{ 10, Vector3.new(-168, F + 3, 266), "point", AMBER, 0.7, 18 },
		{ 8, Vector3.new(-94, F + 14, 320), "spot", W, 1.4, 26 }, { 8, Vector3.new(-94, F + 14, 372), "spot", W, 1.4, 26 },
		{ 8, Vector3.new(-110, F + 14, 346), "spot", W, 1.2, 26 }, { 8, Vector3.new(-142, F + 8, 318), "point", W, 0.8, 16 },
		{ 8, Vector3.new(-142, F + 8, 346), "point", W, 0.8, 16 }, { 8, Vector3.new(-168, F + 8, 330), "point", W, 0.8, 16 },
		{ 8, Vector3.new(-170, F + 8, 378), "point", PALE, 0.8, 16 }, { 8, Vector3.new(-117, F + 8, 240), "point", W, 0.7, 18 },
		{ 8, Vector3.new(-117, F + 8, 282), "point", W, 0.7, 18 },
		{ 8, Vector3.new(-120, PITF + 2.5, 410), "point", W, 1.0, 18 }, { 8, Vector3.new(-110, PITF + 2.5, 424), "point", W, 0.9, 16 },
		{ 8, Vector3.new(-128, PITF + 2.5, 430), "point", W, 0.9, 16 },
	}
	for _, l in list do
		local m = zroot(l[1]):FindFirstChild("WorkLights") or model("WorkLights", zroot(l[1]))
		local p = part("WorkLight", m, Vector3.new(0.3, 0.3, 0.3), CFrame.new(l[2]), DARK)
		p.Transparency = 1
		local li = if l[3] == "spot" then Instance.new("SpotLight") else Instance.new("PointLight")
		li.Color, li.Brightness, li.Range, li.Shadows = l[4], l[5], l[6], false
		if li:IsA("SpotLight") then
			li.Face, li.Angle = Enum.NormalId.Bottom, 80
		end
		li.Parent = p
	end
	return #list
end

-------------------------------------------------------------------------------------------------- edge guards (no falls)
-- (map3 haiku pass: a playtest agent walked off ring 0 into the core pit and died; the drop gate
-- tools/review/lab_drops.luau found open edges on the collar, the bridge sides, the ring's inner edge along the flights,
-- the flights + landings, the Wing viewport mouth, the Obs tower + pit stairs.) Every walkway edge with nothing beyond
-- it (no floor within 1.6 down, no collider across it) gets a rail: posts, a hazard handrail, a mid-rail and an
-- invisible collider. Flat decks by their top edges; stair flights by their sides (a slanted rail). Parts that already
-- carry a visual rail (the bridges, the polished stairs) get the collider only.
local GUARD_FLAT = { "^Core_Ring0_%d+$", "^Core_Ring18_%d+$", "^Core_Ring36_%d+$", "^Core_Collar_%d+$", "^Core_Bridge%d$",
	"^Core_Flight.-_L%d$", "^ObsTower_Land%d$", "^VaultLift_Deck" }
local POLISHED = { "^Server_CatStair[AB]$", "^CafeStair_Flight$", "^VaultPit_Flight$", "^ObsTower_F[02]$" }
-- no guard where something moves through the edge: the vault lift's shaft (its gates are LabLift's; a rail there stopped
-- the car on its way up)
local NO_GUARD = { { Vector3.new(-105, 0, 435), Vector3.new(6.5, 0, 6.5) } }
local function noGuard(p: Vector3): boolean
	for _, b in NO_GUARD do
		if math.abs(p.X - b[1].X) < b[2].X and math.abs(p.Z - b[1].Z) < b[2].Z then
			return true
		end
	end
	return false
end
local function matchAny(n: string, pats: { string }): boolean
	for _, pat in pats do
		if string.match(n, pat) then
			return true
		end
	end
	return false
end
local gp: RaycastParams
local gop: OverlapParams
local function occupied(p: Vector3, y0: number, y1: number): boolean -- any collider in the column p.X, p.Z, y0..y1 (not a guard)
	for _, q in workspace:GetPartBoundsInBox(CFrame.new(p.X, (y0 + y1) / 2, p.Z), Vector3.new(0.4, y1 - y0, 0.4), gop) do
		if q.Name ~= "GuardCol" then
			return true
		end
	end
	return false
end
local function guarded(at: Vector3, out: Vector3, reach: number): boolean -- a collider across the edge at knee / chest
	return workspace:Raycast(at + Vector3.new(0, 1.2, 0), out * reach, gp) ~= nil or workspace:Raycast(at + Vector3.new(0, 3, 0), out * reach, gp) ~= nil
end
local function railRun(parent: Instance, a: Vector3, b: Vector3, visual: boolean, query: boolean) -- a .. b on the walking surface
	local L = (b - a).Magnitude
	if L < 0.6 then
		return
	end
	local up = Vector3.yAxis
	local mid = (a + b) / 2
	local col = solid(part("GuardCol", parent, Vector3.new(0.3, 3.6, L + 0.3), CFrame.lookAt(mid + up * 1.8, mid + up * 1.8 + (b - a)), STEEL))
	col.Transparency, col.CanQuery = 1, query
	-- the navmesh ignores a guard (PassThrough): it only stops a body going over the edge. Rasterised, the diagonal core
	-- flights' two rails left less than an agent's width and the route gate lost the ring 18 climb
	local pm = Instance.new("PathfindingModifier")
	pm.PassThrough = true
	pm.Parent = col
	if not visual then
		return
	end
	local n = math.max(1, math.ceil(L / 3))
	for i = 0, n do
		local p = a + (b - a) * (i / n)
		local post = part("Post", parent, Vector3.new(0.2, 3.1, 0.2), CFrame.new(p + up * 1.55), STEEL)
		post.CanQuery = query
	end
	for _, r in { { 3.1, 0.2, HAZ, SMOOTH }, { 1.6, 0.13, STEEL, METAL }, { 0.18, 0.1, HAZ, SMOOTH } } do
		local rr = rod(if r[1] > 3 then "Handrail" else "MidRail", parent, a + up * r[1], b + up * r[1], r[2], r[3], r[4])
		rr.CanQuery = query
	end
end
local function flatGuards(level: Instance, gm: (Vector3) -> Model): number
	local n = 0
	for _, p in level.Structure.LabShell:GetDescendants() do
		if not (p:IsA("BasePart") and p.CanCollide and matchAny(p.Name, GUARD_FLAT)) then
			continue
		end
		local visual = not string.match(p.Name, "^Core_Bridge") -- (LabPolish.bridgeRails draws theirs)
		local query = not visual -- (a bridge's rail falls with its deck: LabCore's smash box collects CanQuery parts)
		local cf, sz = p.CFrame, p.Size
		local top = sz.Y / 2
		local parent = gm(p.Position)
		local corners = { Vector3.new(-sz.X / 2, top, -sz.Z / 2), Vector3.new(sz.X / 2, top, -sz.Z / 2), Vector3.new(sz.X / 2, top, sz.Z / 2), Vector3.new(-sz.X / 2, top, sz.Z / 2) }
		for e = 1, 4 do
			local la, lb = corners[e], corners[e % 4 + 1]
			local a, b = cf * la, cf * lb
			local along = (b - a)
			local L = along.Magnitude
			local outL = ((la + lb) / 2 * Vector3.new(1, 0, 1)).Unit
			local out = cf:VectorToWorldSpace(outL)
			local steps = math.max(2, math.floor(L / 1.0))
			local run0, last = nil, nil
			local function flush()
				if run0 then
					-- just off the edge (the walk keeps its full width; a body at the very edge still meets it), a stud past each end: a ring / collar is a polygon of slabs
					-- whose joints left wedge gaps between two rails (the drop gate found them)
					local u = along.Unit
					railRun(parent, run0 + out * 0.3 - u, last + out * 0.3 + u, visual, query)
					n += 1
				end
				run0, last = nil, nil
			end
			for i = 0, steps do
				local s = a + along * (i / steps)
				local inner = s - out * 1.2 -- (from well inside: a kit rail stands ~0.6 in from the edge; a ray born past it misses it)
				-- (anything solid beyond from 4.2 up to 6 down: a flight climbing off this edge is a way on (a rail there
				-- would cut through its treads: the ring 0 edge under the core flights' feet), a 6 step down is no fall:
				-- under the drop gate's own limit of 6)
				local open = not occupied(s + out * 0.9, s.Y - 5.5, s.Y + 4.2) and not guarded(inner, out, 2.3) and not noGuard(s + out * 0.9)
				if open then
					run0 = run0 or s
					last = s
				else
					flush()
				end
			end
			flush()
		end
	end
	return n
end
local function flightGuards(Layout, level: Instance, gm: (Vector3) -> Model): number
	local groups = {}
	for _, b in Layout.Boxes do
		if b.k == "stair" then
			local g = string.match(b.n, "^(.+)_T%d+$")
			if g then
				groups[g] = groups[g] or {}
				table.insert(groups[g], b)
			end
		end
	end
	local n = 0
	for name, list in groups do
		if #list < 3 or string.match(name, "^DeconStair") then -- (the decon stair runs between two walls)
			continue
		end
		table.sort(list, function(x, y) -- (by the tread's top: a solid stair's blocks reach down to different depths)
			return x.c[2] + x.s[2] / 2 < y.c[2] + y.s[2] / 2
		end)
		local visual = not matchAny(name, POLISHED)
		local function frameOf(b): (CFrame, Vector3)
			return CFrame.new(b.c[1], b.c[2], b.c[3]) * CFrame.Angles(0, math.rad(b.yaw or 0), 0), Vector3.new(b.s[1], b.s[2], b.s[3])
		end
		local cf0 = frameOf(list[1])
		local cf1 = frameOf(list[#list])
		local dirW = (cf1.Position - cf0.Position) * Vector3.new(1, 0, 1)
		for _, side in { -1, 1 } do
			-- per tread: is this side open (no collider across it, nothing walkable beside it from 1 up to 6 down)? The
			-- open treads in a row get one slanted rail (a flight's foot that runs beside a deck stays open: the way on)
			local run0, run1 = nil, nil
			local function flush()
				if run0 then
					local ca, sa = frameOf(list[run0])
					local cb, sb = frameOf(list[run1])
					local right = ca.RightVector * side
					local dd = (cb.Position - ca.Position) * Vector3.new(1, 0, 1)
					local d = if dd.Magnitude > 0.1 then dd.Unit elseif dirW.Magnitude > 0 then dirW.Unit else Vector3.zero
					local a = ca.Position + Vector3.new(0, sa.Y / 2, 0) + right * (sa.X / 2 + 0.3) - d * (if run0 == 1 then sa.Z / 2 else 0)
					local b = cb.Position + Vector3.new(0, sb.Y / 2, 0) + right * (sb.X / 2 + 0.3) + d * (if run1 == #list then sb.Z / 2 else 0)
					if (b - a).Magnitude >= 2 then
						railRun(gm(a), a, b, visual, false)
						n += 1
					end
				end
				run0, run1 = nil, nil
			end
			for k, t in list do
				local cf, sz = frameOf(t)
				local right = cf.RightVector * side
				local at = cf.Position + Vector3.new(0, sz.Y / 2, 0)
				-- (a floor 6 or less below is a step off, not a fall: the flight's foot stays open to walk off sideways)
				local besideAt = at + right * (sz.X / 2 + 0.9)
				if run1 and ((cf.Position - frameOf(list[run1]).Position) * Vector3.new(1, 0, 1)).Magnitude > 2.5 then
					flush() -- (a landing between two runs of the same flight: never rail across it)
				end
				if not occupied(besideAt, at.Y - 5.5, at.Y + 1) and not guarded(at, right, sz.X / 2 + 1.0) then
					run0 = run0 or k
					run1 = k
				else
					flush()
				end
			end
			flush()
		end
	end
	return n
end
local function edgeGuards(level: Instance, Layout): string
	gp = RaycastParams.new()
	gp.FilterType = Enum.RaycastFilterType.Include
	gp.FilterDescendantsInstances = { level }
	gp.RespectCanCollide = true
	gop = OverlapParams.new()
	gop.FilterType = Enum.RaycastFilterType.Include
	gop.FilterDescendantsInstances = { level }
	gop.RespectCanCollide = true
	local per = {}
	local function gm(at: Vector3): Model -- the guards' model in the zone they stand in (MapCull culls per zone)
		local _, _, z = areaAt(at + Vector3.new(0, 2, 0))
		z = if z and z > 0 then z else 6
		per[z] = per[z] or model("EdgeGuards", zroot(z))
		return per[z]
	end
	local nf = flightGuards(Layout, level, gm)
	local nr = flatGuards(level, gm)
	return ("guards: %d edge runs, %d flight sides"):format(nr, nf)
end

function LabRework.apply(level: Instance, Layout): string
	local old = level.Structure:FindFirstChild("LabRework")
	if old then
		old:Destroy()
	end
	root = Instance.new("Model")
	root.Name = "LabRework"
	zoneRoots = {}
	zones = Layout.Zones
	local hooks = level:FindFirstChild("LabHooks")
	local function hook(name: string): BasePart?
		local h = hooks and hooks:FindFirstChild(name)
		return if h and h:IsA("BasePart") then h else nil
	end
	local nd = doors(Layout)
	wayfinding()
	turbine(10, Vector3.new(-153, F, 224))
	turbine(10, Vector3.new(-153, F, 278))
	breakerWall(hook("PowerSwitch"))
	quarters()
	vaultLift(level, hook("VaultLift"), hook("VaultCellSpot"))
	local hz = hazmat(level)
	local wl = workLights()
	rodBayMouth(level)
	bareWalls()
	root.Parent = level.Structure
	local eg = edgeGuards(level, Layout) -- (last: it reads every collider above, its own runs included)
	return ("rework: doors %d, %s, work lights %d, %s"):format(nd, hz, wl, eg)
end

return LabRework
