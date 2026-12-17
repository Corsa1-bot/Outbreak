-- Blackwell prop fixes that ride on top of the baked kit (Edit only; never required at runtime):
--   require(game.ServerScriptService.Server.Build.BlackwellPropFixes:Clone()).apply()
-- BuildBlackwell.build() also calls apply(root) right after UserEdits. Idempotent: every run rebuilds the same result.
-- 1. DayTank (generator hall, 2 of them; user 2026-12-13 "model ... by generator needs work": a dark drum on four
--    sticks with an orange dot). The kit mesh is swapped for a Parts-built diesel day tank on the same pivot and
--    footprint (legs +-1.6 x, +-1.0 z, top 6.8 under the build's PerchCap): a riveted drum with dished ends + flange
--    rings, cradled in two saddles on a braced angle-iron stand in a drip tray, hold-down straps, a filler neck with a
--    brass cap, a vent pipe up to the ceiling, a sight-glass gauge with its fuel line, an outlet valve + handwheel and
--    the feed pipe down into a floor flange (dawn-build think-sheet in the PR; maps/Blackwell/bw_props_b.day_tank).
-- 2. VaultPlinth10 cable trench grate (user 2026-12-13 "part glitch" on the Vault Cell tray): the grate sat under the
--    machine's front floor plate, both tops at the same height = z-fight. It moves to the machine's back (plinth edge
--    to the machine), the way bw_props_b.vault_plinth now builds it.
-- 3. TubeBatten_d1 dead tube (user 2026-12-17 "ceiling lamp ... bit sticking up"): it was tilted UP through the channel into
--    the ceiling; it now hangs down from the same socket (bw_props_a.tube_batten builds it at 110 deg for a re-export).
local M = {}

M.VERSION = "daytank-1"

-- colours/looks of the old kit chunks (same LookLibrary variants, so the tank sits in the hall's palette)
local PAINT = { Color3.fromRGB(69, 93, 79), Enum.Material.Plaster, "LK_Plaster" } -- generator green
local PAINT_D = { Color3.fromRGB(56, 76, 64), Enum.Material.Plaster, "LK_Plaster" }
local IRON = { Color3.fromRGB(49, 51, 55), Enum.Material.Metal, "LK_PaintMetal" }
local IRON_D = { Color3.fromRGB(35, 37, 40), Enum.Material.Metal, "LK_PaintMetal" }
local BRASS = { Color3.fromRGB(118, 92, 45), Enum.Material.Metal, "LK_Brass" }
local ENAMEL = { Color3.fromRGB(196, 186, 156), Enum.Material.SmoothPlastic, "" } -- nameplate
local STRIPE = { Color3.fromRGB(28, 30, 33), Enum.Material.SmoothPlastic, "" }
local GLASS = { Color3.fromRGB(150, 160, 150), Enum.Material.SmoothPlastic, "" } -- see-through: never Glass (lessons/map)
local FUEL = { Color3.fromRGB(122, 84, 34), Enum.Material.SmoothPlastic, "" }
local OIL = { Color3.fromRGB(22, 22, 20), Enum.Material.SmoothPlastic, "" }

-- the Vault Cell on Blackwell faces world +X (its loading bay); the hook is the plinth centre
local VAULT_HOOK = Vector3.new(-4.0, -17.0, 78.0)
local VAULT_FRONT = Vector3.new(1, 0, 0)

type Look = { any }

local function mk(m: Model, origin: CFrame, name: string, look: Look, size: Vector3, cf: CFrame, shape: Enum.PartType?, solid: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = origin * cf
	p.Color, p.Material = look[1], look[2]
	if look[3] ~= "" then
		p.MaterialVariant = look[3]
	end
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CanCollide, p.CanQuery, p.CanTouch = solid == true, solid == true, false
	p.CastShadow = solid == true or size.Magnitude > 2
	p.Parent = m
	return p
end

-- a cylinder along local X (Roblox cylinders run along X)
local function cylX(m, o, name, look, len, dia, pos: Vector3, solid: boolean?)
	return mk(m, o, name, look, Vector3.new(len, dia, dia), CFrame.new(pos), Enum.PartType.Cylinder, solid)
end
-- a cylinder standing up (axis Y)
local function cylY(m, o, name, look, len, dia, pos: Vector3, solid: boolean?)
	return mk(m, o, name, look, Vector3.new(len, dia, dia), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder, solid)
end
-- a cylinder along local Z
local function cylZ(m, o, name, look, len, dia, pos: Vector3, solid: boolean?)
	return mk(m, o, name, look, Vector3.new(len, dia, dia), CFrame.new(pos) * CFrame.Angles(0, math.rad(90), 0), Enum.PartType.Cylinder, solid)
end
-- a flat bar from a to b (thickness t across, width w in the plane holding `side`)
local function barAB(m, o, name, look, a: Vector3, b: Vector3, w: number, t: number, side: Vector3)
	local d = b - a
	local cf = CFrame.lookAt((a + b) / 2, b, side)
	return mk(m, o, name, look, Vector3.new(t, w, d.Magnitude), cf)
end

-- the diesel day tank, local frame: origin bottom centre on the floor, drum axis +X, front (gauge, nameplate) -Z.
-- Fit rules kept here: no two faces in one plane (rails sit .015 inside the leg flanges, under the top lip), every
-- piece overlaps what holds it, nothing pokes through the strap / seam / filler / vent (seams +-.45, straps +-1.45,
-- filler -1.0, vent +1.0), the handwheel clears the end rail (x 1.755) and the floor flange sits inside the tray.
local R, AX, LEN = 1.4, 5.4, 4.6 -- drum radius, axis height, shell length (heads reach x +-2.78)
local TOP = 3.75 -- stand top (top of the long rails' lip)
local function buildDayTank(m: Model, o: CFrame, ceilingUp: number?)
	-- drip tray (bund): floor + four low lips; the stand stands in it
	local TX, TZ = 2.4, 1.5
	mk(m, o, "TrayFloor", IRON_D, Vector3.new(TX * 2, 0.06, TZ * 2), CFrame.new(0, 0.03, 0), nil, true)
	for _, s in { -1, 1 } do
		mk(m, o, "TrayLipX", IRON, Vector3.new(TX * 2, 0.3, 0.06), CFrame.new(0, 0.15, s * (TZ - 0.03)), nil, true)
		mk(m, o, "TrayLipZ", IRON, Vector3.new(0.06, 0.3, TZ * 2 - 0.12), CFrame.new(s * (TX - 0.03), 0.15, 0), nil, true)
	end
	mk(m, o, "OilStain", OIL, Vector3.new(1.4, 0.02, 1.0), CFrame.new(1.2, 0.07, 0.15) * CFrame.Angles(0, math.rad(20), 0))
	-- stand: four angle-iron legs on bolted foot plates
	local legTop = TOP - 0.07
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local x, z = sx * 1.6, sz * 1.0
			mk(m, o, "FootPlate", IRON_D, Vector3.new(0.62, 0.08, 0.62), CFrame.new(x, 0.1, z), nil, true)
			for _, b in { -1, 1 } do
				cylY(m, o, "FootBolt", BRASS, 0.08, 0.12, Vector3.new(x + b * 0.21, 0.17, z - b * 0.21))
			end
			-- the L: one flange in the long side's plane, one in the end's plane (outer corner = the stand's corner)
			mk(m, o, "LegX", IRON, Vector3.new(0.34, legTop - 0.14, 0.07), CFrame.new(x, 0.14 + (legTop - 0.14) / 2, z + sz * 0.135), nil, true)
			mk(m, o, "LegZ", IRON, Vector3.new(0.07, legTop - 0.14, 0.34), CFrame.new(x + sx * 0.135, 0.14 + (legTop - 0.14) / 2, z), nil, true)
		end
		-- end frames: top + mid cross rails, between the leg flanges
		mk(m, o, "RailEnd", IRON, Vector3.new(0.07, 0.3, 1.72), CFrame.new(sx * 1.72, legTop - 0.15, 0), nil, true)
		mk(m, o, "RailEndMid", IRON, Vector3.new(0.07, 0.22, 1.72), CFrame.new(sx * 1.72, 1.3, 0))
	end
	for _, sz in { -1, 1 } do
		-- long sides: an angle rail (web + top lip) and a mid rail, X braces with a rivet at the crossing
		mk(m, o, "RailLong", IRON, Vector3.new(2.9, 0.3, 0.07), CFrame.new(0, legTop - 0.15, sz * 1.12), nil, true)
		mk(m, o, "RailLongLip", IRON_D, Vector3.new(3.54, 0.07, 0.3), CFrame.new(0, TOP - 0.035, sz * 1.0), nil, true)
		mk(m, o, "RailLongMid", IRON, Vector3.new(2.9, 0.22, 0.07), CFrame.new(0, 1.3, sz * 1.12))
		local zf = sz * 1.2
		barAB(m, o, "Brace", IRON_D, Vector3.new(-1.5, 1.45, zf), Vector3.new(1.5, TOP - 0.4, zf), 0.16, 0.05, Vector3.new(0, 0, sz))
		barAB(m, o, "Brace", IRON_D, Vector3.new(-1.5, TOP - 0.4, zf + sz * 0.05), Vector3.new(1.5, 1.45, zf + sz * 0.05), 0.16, 0.05, Vector3.new(0, 0, sz))
		cylZ(m, o, "BraceRivet", IRON, 0.1, 0.12, Vector3.new(0, (1.45 + TOP - 0.4) / 2, zf + sz * 0.1))
	end
	-- saddles: a web plate on the lips + a curved cradle (7 tangent segments) round the drum's underside + end posts
	local rr = R + 0.06
	for _, sx in { -1, 1 } do
		local x = sx * 1.45
		mk(m, o, "SaddleWeb", IRON_D, Vector3.new(0.14, 0.2, 2.3), CFrame.new(x, TOP + 0.1, 0), nil, true)
		for k = -3, 3 do
			local a = math.rad(k * 17) -- from straight down
			mk(m, o, "Saddle", IRON, Vector3.new(0.3, 0.12, 0.46), CFrame.new(x, AX - math.cos(a) * rr, math.sin(a) * rr) * CFrame.Angles(-a, 0, 0))
		end
		local a = math.rad(51)
		local tipY = AX - math.cos(a) * rr
		for _, sz in { -1, 1 } do
			mk(m, o, "SaddlePost", IRON_D, Vector3.new(0.14, tipY - TOP - 0.1, 0.12), CFrame.new(x, TOP + 0.1 + (tipY - TOP - 0.1) / 2, sz * math.sin(a) * rr))
		end
	end
	-- the drum: shell, flange rings with rivets, stepped dished heads, two seam bands, hold-down straps over the saddles
	cylX(m, o, "Shell", PAINT, LEN, R * 2, Vector3.new(0, AX, 0), true)
	for _, sx in { -1, 1 } do
		local fx = sx * (LEN / 2 - 0.05)
		cylX(m, o, "Flange", PAINT_D, 0.16, R * 2 + 0.14, Vector3.new(fx, AX, 0))
		for k = 0, 13 do
			local a = k * math.pi * 2 / 14
			mk(m, o, "Rivet", IRON, Vector3.new(0.1, 0.1, 0.1), CFrame.new(fx, AX + math.cos(a) * (R + 0.07), math.sin(a) * (R + 0.07)), Enum.PartType.Ball)
		end
		cylX(m, o, "HeadOuter", PAINT, 0.22, R * 2 - 0.16, Vector3.new(sx * (LEN / 2 + 0.11), AX, 0))
		cylX(m, o, "HeadMid", PAINT_D, 0.16, R * 1.5, Vector3.new(sx * (LEN / 2 + 0.29), AX, 0))
		cylX(m, o, "HeadCrown", PAINT, 0.1, R * 0.85, Vector3.new(sx * (LEN / 2 + 0.43), AX, 0))
		cylX(m, o, "Seam", PAINT_D, 0.08, R * 2 + 0.06, Vector3.new(sx * 0.45, AX, 0))
		cylX(m, o, "Strap", IRON, 0.22, R * 2 + 0.1, Vector3.new(sx * 1.45, AX, 0))
		local a = math.rad(51)
		for _, sz in { -1, 1 } do -- strap lugs bolted down to the cradle tips
			mk(m, o, "StrapLug", IRON_D, Vector3.new(0.3, 0.14, 0.16), CFrame.new(sx * 1.45, AX - math.cos(a) * (R + 0.13), sz * math.sin(a) * (R + 0.13)) * CFrame.Angles(-sz * a, 0, 0))
		end
	end
	-- nameplate between the seams (painted shapes, no text), brass rivets at the corners
	local npZ = -(R + 0.025)
	mk(m, o, "Nameplate", ENAMEL, Vector3.new(0.76, 0.42, 0.04), CFrame.new(0, AX + 0.05, npZ))
	mk(m, o, "NameStripe", STRIPE, Vector3.new(0.6, 0.09, 0.02), CFrame.new(0, AX + 0.15, npZ - 0.025))
	mk(m, o, "NameBar", STRIPE, Vector3.new(0.34, 0.05, 0.02), CFrame.new(-0.1, AX + 0.01, npZ - 0.025))
	mk(m, o, "NameBar", STRIPE, Vector3.new(0.2, 0.05, 0.02), CFrame.new(0.17, AX - 0.07, npZ - 0.025))
	for _, c in { Vector2.new(-0.32, 0.21), Vector2.new(0.32, 0.21), Vector2.new(-0.32, -0.11), Vector2.new(0.32, -0.11) } do
		mk(m, o, "PlateRivet", BRASS, Vector3.new(0.07, 0.07, 0.07), CFrame.new(c.X, AX + c.Y, npZ - 0.025), Enum.PartType.Ball)
	end
	-- filler neck (the old "orange dot"): collar sunk in the drum, neck, brass cap with a tommy bar
	local fx = -1.0
	cylY(m, o, "FillerCollar", PAINT_D, 0.1, 0.6, Vector3.new(fx, AX + R, 0))
	cylY(m, o, "FillerNeck", IRON, 0.36, 0.44, Vector3.new(fx, AX + R + 0.2, 0))
	cylY(m, o, "FillerCap", BRASS, 0.16, 0.54, Vector3.new(fx, AX + R + 0.44, 0))
	mk(m, o, "FillerBar", BRASS, Vector3.new(0.6, 0.07, 0.09), CFrame.new(fx, AX + R + 0.55, 0) * CFrame.Angles(0, math.rad(30), 0))
	-- vent pipe up to the ceiling (a gooseneck if no ceiling is given)
	local vx, vz = 1.0, 0.3
	local base = AX + math.sqrt(R * R - vz * vz) -- drum top at the vent
	cylY(m, o, "VentBoss", PAINT_D, 0.16, 0.4, Vector3.new(vx, base, vz))
	local reach = ceilingUp ~= nil and ceilingUp > base + 1
	local top = if reach then ceilingUp :: number else base + 1.2
	cylY(m, o, "VentPipe", IRON, top - base, 0.2, Vector3.new(vx, (base + top) / 2, vz))
	if reach then
		cylY(m, o, "VentCeilFlange", IRON_D, 0.08, 0.5, Vector3.new(vx, top - 0.04, vz))
		cylY(m, o, "VentClamp", IRON_D, 0.1, 0.28, Vector3.new(vx, (base + top) / 2, vz))
	else
		mk(m, o, "VentElbow", IRON, Vector3.new(0.24, 0.24, 0.24), CFrame.new(vx, top, vz))
		cylX(m, o, "VentTurn", IRON, 0.36, 0.2, Vector3.new(vx + 0.16, top, vz))
		cylY(m, o, "VentHood", IRON_D, 0.14, 0.3, Vector3.new(vx + 0.36, top - 0.12, vz))
	end
	-- sight-glass gauge at the front right: two brass cocks out of the drum, a glass tube with the fuel level, guard rods
	local gx, gz = 1.85, -(R + 0.32)
	local yLo, yHi = AX - 0.9, AX + 0.9
	local dz = math.sqrt(R * R - 0.81) -- drum surface depth at +-0.9
	for _, y in { yLo, yHi } do
		cylZ(m, o, "GaugeStub", BRASS, (-gz) - dz + 0.06, 0.12, Vector3.new(gx, y, (gz - dz) / 2 - 0.03))
		mk(m, o, "GaugeCock", BRASS, Vector3.new(0.2, 0.2, 0.2), CFrame.new(gx, y, gz))
		mk(m, o, "GaugeTap", BRASS, Vector3.new(0.05, 0.05, 0.22), CFrame.new(gx + 0.12, y, gz))
	end
	cylY(m, o, "GaugeFuel", FUEL, (AX - 0.05) - (yLo + 0.12), 0.1, Vector3.new(gx, (yLo + 0.12 + AX - 0.05) / 2, gz))
	local glass = cylY(m, o, "GaugeGlass", GLASS, yHi - yLo - 0.2, 0.16, Vector3.new(gx, AX, gz))
	glass.Transparency = 0.55
	for _, s in { -1, 1 } do
		cylY(m, o, "GaugeRod", IRON_D, yHi - yLo, 0.04, Vector3.new(gx + s * 0.09, AX, gz - 0.09))
	end
	-- outlet: a stub down from the drum's underside, a gate valve + handwheel, the feed pipe down to a floor flange
	local ox, oy = 2.05, AX - R
	local vy = oy - 0.6 -- valve centre
	cylY(m, o, "OutletStub", IRON, 0.5, 0.2, Vector3.new(ox, oy - 0.2, 0))
	mk(m, o, "ValveBody", BRASS, Vector3.new(0.34, 0.34, 0.3), CFrame.new(ox, vy, 0))
	cylZ(m, o, "ValveStem", BRASS, 0.3, 0.07, Vector3.new(ox, vy, -0.3))
	local wz, wr = -0.46, 0.24
	for k = 0, 7 do -- handwheel rim: 8 segments + 2 crossed spokes + hub
		local a = k * math.pi / 4 + math.pi / 8
		mk(m, o, "Handwheel", IRON_D, Vector3.new(0.2, 0.06, 0.06), CFrame.new(ox + math.cos(a) * wr, vy + math.sin(a) * wr, wz) * CFrame.Angles(0, 0, a + math.pi / 2))
	end
	for k = 0, 1 do
		mk(m, o, "WheelSpoke", IRON_D, Vector3.new(wr * 2, 0.04, 0.04), CFrame.new(ox, vy, wz) * CFrame.Angles(0, 0, k * math.pi / 2 + math.pi / 4))
	end
	cylZ(m, o, "WheelHub", BRASS, 0.08, 0.12, Vector3.new(ox, vy, wz))
	local pipeTop = vy - 0.17
	cylY(m, o, "FeedPipe", IRON, pipeTop - 0.25, 0.16, Vector3.new(ox, (pipeTop + 0.25) / 2, 0))
	mk(m, o, "PipeBracket", IRON_D, Vector3.new(0.36, 0.08, 0.12), CFrame.new(1.9, 1.3, 0)) -- to the end mid rail
	cylY(m, o, "PipeClamp", IRON_D, 0.12, 0.24, Vector3.new(ox, 1.3, 0))
	cylY(m, o, "FloorFlange", IRON_D, 0.1, 0.4, Vector3.new(ox, 0.1, 0))
	cylY(m, o, "FloorCollar", IRON, 0.16, 0.24, Vector3.new(ox, 0.22, 0))
end

M.GEN_CEILING = -6.0 -- generator hall ceiling (bw_plan ybox('gen'); kit shells are CanQuery off, so no raycast)

function M.dayTanks(root: Instance): number
	local n = 0
	for _, m in root:GetDescendants() do
		if m:IsA("Model") and m.Name == "DayTank" then
			local pivot = m:GetPivot()
			for _, c in m:GetChildren() do
				if c:IsA("BasePart") then
					c:Destroy()
				end
			end
			buildDayTank(m, pivot, M.GEN_CEILING - pivot.Position.Y)
			m.WorldPivot = pivot
			m:SetAttribute("PartsBuild", M.VERSION)
			n += 1
		end
	end
	return n
end

-- the trench grate chunk: the plinth's thin dark slab ~1.2 x .06 x 4 (any axis order)
function M.vaultTrench(root: Instance): string
	for _, m in root:GetDescendants() do
		if m:IsA("Model") and string.find(m.Name, "^VaultPlinth") then
			for _, p in m:GetChildren() do
				if p:IsA("BasePart") then
					local s = { p.Size.X, p.Size.Y, p.Size.Z }
					table.sort(s)
					if s[1] < 0.15 and math.abs(s[2] - 1.2) < 0.05 and s[3] > 2.5 then
						local off = p.Position - VAULT_HOOK
						if off:Dot(VAULT_FRONT) <= 0 then
							return "trench already at the back"
						end
						-- long axis along the machine's front axis: from the plinth's top edge (hook - FRONT * 5) to the
						-- machine's back (its low parts start 2.0 behind the hook, measured in Play 2026-12-13)
						local long = 3.0
						local centre = VAULT_HOOK - VAULT_FRONT * (5 - long / 2)
						local across = off - VAULT_FRONT * off:Dot(VAULT_FRONT)
						local pos = Vector3.new(centre.X, p.Position.Y, centre.Z) + Vector3.new(across.X, 0, across.Z)
						local rot = p.CFrame.Rotation
						-- resize the long axis (whichever local axis is longest)
						local sz = p.Size
						if sz.X >= sz.Y and sz.X >= sz.Z then
							sz = Vector3.new(long, sz.Y, sz.Z)
						elseif sz.Z >= sz.Y then
							sz = Vector3.new(sz.X, sz.Y, long)
						else
							sz = Vector3.new(sz.X, long, sz.Z)
						end
						p.Size = sz
						p.CFrame = CFrame.new(pos) * rot
						return ("trench moved to %s"):format(tostring(pos))
					end
				end
			end
		end
	end
	return "no trench"
end

-- 3. Generator (user 2026-12-17 "remove this board"): its ten radiator fins were each 3.8 wide and stood fanned out as one
--    black board. The fixed model (bw_props_b.generator, KIT=G, assembled into ServerStorage.BlackwellDressKitG) takes the
--    old pieces' place on the same pivot; each new piece wears the aged paint of the old piece closest in clean colour.
function M.generator(root: Instance): string
	local kit = game:GetService("ServerStorage"):FindFirstChild("BlackwellDressKitG")
	local new = kit and kit:FindFirstChild("Generator")
	local old = root:FindFirstChild("Props") and (root :: any).Props:FindFirstChild("Generator")
	if not new or not old then
		return "generator: no kit"
	elseif old:GetAttribute("Build") == "nofins-2" then
		return "generator already new"
	end
	local info = (require(script.Parent.BlackwellDressKitG) :: any).Parts
	local pivot, was = old:GetPivot(), {}
	for _, p in old:GetChildren() do
		if p:IsA("BasePart") then
			table.insert(was, p)
		end
	end
	for _, t in new:GetChildren() do
		local i = t:IsA("MeshPart") and info[t.Name]
		if i then
			local want, best, gap = Color3.fromRGB(i[2], i[3], i[4]), nil :: BasePart?, math.huge
			for _, o in was do
				local c = o:GetAttribute("Clean") or o.Color
				local d = (Vector3.new(c.R, c.G, c.B) - Vector3.new(want.R, want.G, want.B)).Magnitude + (if o.Material.Name == i[1] then 0 else 9)
				if d < gap then
					best, gap = o, d
				end
			end
			local p, o = t:Clone(), best :: BasePart
			p.CFrame = pivot * t.CFrame -- (the kit stands at the origin)
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, o.CanCollide, o.CanQuery, o.CanTouch, o.CastShadow
			p.CollisionGroup = o.CollisionGroup
			p.Material, p.MaterialVariant, p.Color = o.Material, o.MaterialVariant, o.Color
			p:SetAttribute("Clean", o:GetAttribute("Clean"))
			if gap > 0.2 then -- no old piece of that paint (the steel fins came out brass)
				p.Color = Color3.new(want.R * 0.78, want.G * 0.76, want.B * 0.76)
				p:SetAttribute("Clean", want)
			end
			p.Parent = old
		end
	end
	for _, o in was do
		o:Destroy()
	end
	old.WorldPivot = pivot
	old:SetAttribute("Build", "nofins-2")
	return "generator without the board"
end

function M.hangTubes(root: Instance): number
	local n = 0
	for _, m in root:GetDescendants() do
		if m:IsA("Model") and m.Name == "TubeBatten_d1" then
			local pv = m:GetPivot()
			for _, p in m:GetChildren() do
				local l = p:IsA("MeshPart") and p.Material == Enum.Material.Glass and pv:ToObjectSpace(p.CFrame)
				if l and l.Position.Y > -1.0 then -- still tilted up (a re-exported kit already hangs it)
					local s = CFrame.new(0, -1.1, l.Position.Z) -- the socket line along the batten
					p.CFrame = pv * s * CFrame.Angles(math.pi, 0, 0) * s:Inverse() * l
					n += 1
				end
			end
		end
	end
	return n
end

function M.apply(root: Instance?): string
	root = root or (workspace:FindFirstChild("Map") and workspace.Map.Level1.Structure:FindFirstChild("Blackwell"))
	assert(root, "no Blackwell root")
	local History = game:GetService("ChangeHistoryService")
	local rec = not game:GetService("RunService"):IsRunning() and History:TryBeginRecording("BlackwellPropFixes") or nil
	local ok, res = pcall(function()
		return ("day tanks %d, %s, %s, %d tubes hung"):format(M.dayTanks(root :: Instance), M.vaultTrench(root :: Instance), M.generator(root :: Instance), M.hangTubes(root :: Instance))
	end)
	if rec then
		History:FinishRecording(rec, ok and Enum.FinishRecordingOperation.Commit or Enum.FinishRecordingOperation.Cancel)
	end
	assert(ok, res)
	return res
end

return M
