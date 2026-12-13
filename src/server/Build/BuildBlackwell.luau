-- Edit-time builder for Map 2, Blackwell Asylum (place 101407940904614 in the DAWN universe; never required at runtime).
-- Run in Studio (Edit) after the kit is assembled in ServerStorage.BlackwellKit (maps/Blackwell/SETUP.md) and the Last
-- Stop door + debris kit is in ServerStorage.RemodelKit (tools/studio/mesh_copy.luau):
--   require(game.ServerScriptService.Server.Build.BuildBlackwell:Clone()).build()
-- Makes the Level1 layout the services read (Structure with zone models + door/debris targets, Windows, Spawns,
-- Buyables, PlayerSpawn, SafeSpawn) from BlackwellHooks (anchors.json), like BuildLevel2 does for Last Stop.
-- Level1 attr Map = "Blackwell": services that hold Last Stop data (wall buys, mist, the bunker) look at it.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Here = script.Parent or game:GetService("ServerScriptService").Server.Build
local Setup = require((Here :: any).BlackwellSetup:Clone())
local Hooks = require((Here :: any).BlackwellHooks:Clone())
local Polish = require((Here :: any).BlackwellPolish:Clone())
local UserEdits = require((Here :: any).BlackwellUserEdits:Clone())
local Secret = require((Here :: any).BlackwellSecret:Clone())
local GunsmithBench = require((Here :: any).GunsmithBench:Clone())
local PowerBox = require((Here :: any).PowerBox:Clone())
local LookPilot = require((Here :: any).LookPilot:Clone())
local KeyJig = require((Here :: any).KeyJig:Clone())
local LookLibrary = require((Here :: any).LookLibrary:Clone())
local Pickups = require((Here :: any).BlackwellPickups:Clone()) -- PDF zombie types + items: the ceiling vents (bw-items)
local Graffiti = require(ReplicatedStorage.Shared.Modules.Graffiti)

local SILL, TOP = 3, 9
local GHOST = { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false }
-- kit props that sat in buyable openings before (old rubble, boarded doors, cage gates): the Last Stop blockers replace
-- them (user 2026-12-10: "use the doors we have in the last stop map"; floating debris that made no sense to unlock)
local OLD_BLOCKERS = { "^Rubble", "^DoorBoards", "^CellGate" }
local KIND = { door = "Door", chain = "Door", debris = "Debris" }
-- painted words: never red (no blood look); the rest map to the house spray colours
local PAINT = { white = "#d9d9d0", red = "#c98a3c", yellow = "#e0b43a", chalk = "#e6e2d6", black = "#26241f", blue = "#5696b0" }
-- zones without a window get ground spawns (zombies come over the garden wall, up the back stairs, out of the chute)
local GROUND_SPAWNS = {
	{ 2, Vector3.new(50, 0, -86) }, { 2, Vector3.new(128, 0, -86) },
	{ 8, Vector3.new(-28, -18, 60) }, { 8, Vector3.new(28, -18, 92) },
	-- 3rd = Via: the zone their way out passes (Sub-Level B only leads up through the morgue): unused until that is open too
	{ 9, Vector3.new(-30, -46, 60), 8 }, { 9, Vector3.new(30, -46, 110), 8 },
}

local function part(name, parent, size, cf, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in props or {} do
		p[k] = v
	end
	p.Parent = parent
	return p
end

local function prompt(parent, attrs, distance)
	local pr = Instance.new("ProximityPrompt")
	pr.Style = Enum.ProximityPromptStyle.Custom
	pr.ActionText = attrs.Label
	pr.HoldDuration = 0
	pr.MaxActivationDistance = distance or 8
	pr.RequiresLineOfSight = false
	pr.KeyboardKeyCode = Enum.KeyCode.E
	for k, v in attrs do
		pr:SetAttribute(k, v)
	end
	pr.Parent = parent
	return pr
end

local function frameOf(h): CFrame
	return CFrame.new(h.pos) * CFrame.Angles(0, math.rad(h.yaw or 0), 0)
end

local function matches(name, list)
	for _, pat in list do
		if string.match(name, pat) then
			return true
		end
	end
	return false
end

-- Boarded window (the v1/v2 contract): blocker, outside/inside points, 6 planks, repair prompt, 2 spawns.
-- cf: floor point at the window's centre line, LookVector outward.
local function window(name, cf, zone, windows, spawns, rng)
	local centre, out = cf.Position, cf.LookVector
	local right = out:Cross(Vector3.yAxis)
	local face = CFrame.lookAt(centre, centre + out)
	local model = Instance.new("Model")
	model.Name = name
	model:SetAttribute("Zone", zone)
	part("Block", model, Vector3.new(6, TOP - SILL, 1), face + Vector3.new(0, (SILL + TOP) / 2, 0), { Transparency = 1, CanQuery = false })
	part("Outside", model, Vector3.one, CFrame.lookAt(centre + out * 3.5 + Vector3.yAxis * 3, centre + Vector3.yAxis * 3), GHOST)
	part("Inside", model, Vector3.one, CFrame.lookAt(centre - out * 3.5 + Vector3.yAxis * 3, centre - out * 10 + Vector3.yAxis * 3), GHOST)
	local planks = Instance.new("Folder")
	planks.Name = "Planks"
	planks.Parent = model
	for i = 1, 6 do
		local y = SILL + 0.6 + (i - 1) * ((TOP - SILL - 1.2) / 5)
		local home = face * CFrame.new(0, y, -0.85) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-4, 4)))
		local p = part("Plank" .. i, planks, Vector3.new(6.0, 0.85, 0.3), home, {
			Material = Enum.Material.WoodPlanks, Color = Color3.fromRGB(150 + rng:NextInteger(-12, 12), 114, 78), CanCollide = false,
		})
		p:SetAttribute("Home", home)
	end
	local repair = part("Repair", model, Vector3.new(7, 6, 6), CFrame.new(centre - out * 3 + Vector3.yAxis * 3), GHOST)
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = "Repair"
	pr.ObjectText = "Window"
	pr.HoldDuration = 0.35
	pr.MaxActivationDistance = 7
	pr.RequiresLineOfSight = false
	pr.Style = Enum.ProximityPromptStyle.Custom
	pr.Parent = repair
	for s = -1, 1, 2 do
		local pos = centre + out * 9 + right * 2.5 * s + Vector3.yAxis * 3
		local sp = part(name .. "_Spawn" .. (s < 0 and "L" or "R"), spawns, Vector3.one, CFrame.lookAt(pos, centre + Vector3.yAxis * 3), GHOST)
		sp:SetAttribute("Window", name)
		sp:SetAttribute("Zone", zone)
	end
	model.Parent = windows
end

-- kit models (Folder children under the built map) within the opening: half its width along the wall, 3 across
local function propsIn(root, cf, size, list, zTol: number?)
	local found = {}
	for _, m in root:GetDescendants() do
		if m:IsA("Model") and m.Parent and m.Parent:IsA("Folder") and matches(m.Name, list) then
			local lp = cf:PointToObjectSpace(m:GetPivot().Position)
			if math.abs(lp.X) <= size.X / 2 + 0.6 and math.abs(lp.Z) <= (zTol or 3) then
				table.insert(found, m)
			end
		end
	end
	return found
end

-- which way a hinged leaf swings so it opens INTO the zone being bought
local function swingDir(leaf: Model, zonePos: Vector3?): number
	if not zonePos then
		return 1
	end
	local hinge = leaf:GetPivot()
	local free = hinge:VectorToWorldSpace(Vector3.new(leaf:GetAttribute("Free") or 2, 0, 0))
	local best, bestD = 1, math.huge
	for _, dir in { 1, -1 } do
		local pt = hinge.Position + CFrame.Angles(0, math.rad(95) * dir, 0):VectorToWorldSpace(free)
		local d = (pt - zonePos).Magnitude
		if d < bestD then
			best, bestD = dir, d
		end
	end
	return best
end

-- the Last Stop double door (DoorPanelB_L/R: centre seam at the pivot, leaves 3.76 wide): pivot moved to the hinge
-- the Last Stop double leaves stretched to the measured clear opening (bw_build door_clear: ClearL / ClearR from the
-- hook point to the visible jambs, ClearTop to the visible head), gap 0.05 all round (dawn-build R3.3; user 2026-12-12:
-- the uniformly scaled leaves left gaps at the sides and up to 2.1 over the top). Kit leaf parts are axis-aligned, so
-- each part is stretched on X and Y about the kit origin (Z keeps its depth).
local GAP = 0.05
local function doubleDoor(kit, target, cf, size: Vector3, attrs)
	local cl, cr, ct = attrs.ClearL or size.X / 2, attrs.ClearR or size.X / 2, attrs.ClearTop or size.Y
	local half, c = (cl + cr) / 2 - GAP, (cr - cl) / 2
	for _, side in { "L", "R" } do
		local src = kit["DoorPanelB_" .. side]
		local leaf = src:Clone()
		local base = src:GetPivot()
		local x0, x1, y1, z0, z1 = math.huge, -math.huge, -math.huge, math.huge, -math.huge
		local parts = {}
		for _, p in leaf:GetDescendants() do
			if p:IsA("BasePart") then
				local rel = base:ToObjectSpace(p.CFrame)
				table.insert(parts, { p, rel })
				local h = p.Size / 2
				x0, x1 = math.min(x0, rel.X - h.X), math.max(x1, rel.X + h.X)
				y1 = math.max(y1, rel.Y + h.Y)
				z0, z1 = math.min(z0, rel.Z - h.Z), math.max(z1, rel.Z + h.Z)
			end
		end
		local outer = side == "L" and x0 or x1
		local kx, ky = half / math.abs(outer), (ct - GAP) / y1
		for _, it in parts do
			local p, rel = it[1], it[2]
			p.Size = Vector3.new(p.Size.X * kx, p.Size.Y * ky, p.Size.Z)
			p.CFrame = cf * CFrame.new(rel.X * kx + c, rel.Y * ky, rel.Z) * rel.Rotation
		end
		local s = side == "L" and -1 or 1
		local hingeX = c + s * half
		leaf.WorldPivot = cf * CFrame.new(hingeX, 0, 0)
		leaf:SetAttribute("Free", -s * half) -- free edge, in the hinge's space
		leaf:SetAttribute("FaceZ0", z0)
		leaf:SetAttribute("FaceZ1", z1)
		leaf:SetAttribute("HingeX", hingeX)
		leaf.Parent = target
	end
end

-- after the swing side is known: the hinge goes on the leaf's face corner on that side, and the leaf opens 90 degrees,
-- so the open leaf lies along the jamb (gap 0.05) instead of swinging through it about its middle
local function hingeOnFace(leaf: Model, cf: CFrame)
	local dir = leaf:GetAttribute("SwingDir") or 1
	local free = leaf:GetAttribute("Free") or 1
	local towardNegZ = (free > 0) == (dir > 0) -- +angle about Y moves a +X free edge toward -Z
	local z = towardNegZ and leaf:GetAttribute("FaceZ0") or leaf:GetAttribute("FaceZ1")
	leaf.WorldPivot = cf * CFrame.new(leaf:GetAttribute("HingeX"), 0, z)
	leaf:SetAttribute("SwingAngle", 90)
end

local function floorAt(pos: Vector3, structure): number?
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { structure }
	local hit = workspace:Raycast(pos + Vector3.new(0, 4, 0), Vector3.new(0, -10, 0), rp)
	return hit and hit.Position.Y
end

-- a clear standing point near pos: floor within 1.5 of pos.Y and an empty body box (3 x 5 x 3) above it,
-- searched in rings out to 12 studs (spawns + box spots must not start inside props: review 2026-12-11)
local function clearSpot(pos: Vector3, structure, half: Vector3?): Vector3?
	half = half or Vector3.new(1.5, 2.5, 1.5)
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Include
	op.FilterDescendantsInstances = { structure }
	op.RespectCanCollide = true
	for r = 0, 12, 1.5 do
		local n = r == 0 and 1 or math.floor(r * 4)
		for i = 1, n do
			local a = i / n * math.pi * 2
			local at = pos + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			local y = floorAt(at, structure)
			if y and math.abs(y - pos.Y) <= 1.5 then
				local box = CFrame.new(at.X, y + half.Y + 0.3, at.Z)
				if #workspace:GetPartBoundsInBox(box, half * 2, op) == 0 then
					return Vector3.new(at.X, y, at.Z)
				end
			end
		end
	end
	return nil
end

-- move a leaf's pivot to its hinge: the end of its box farthest from the opening centre (exported props pivot at the
-- bottom centre, so the iron gates turned about their middles: review 2026-12-11)
local function hingePivot(leaf: Model, cf: CFrame)
	local bcf, size = leaf:GetBoundingBox()
	local lp = cf:PointToObjectSpace(bcf.Position)
	local w = math.max(size.X, size.Z) -- the leaf's width along the wall
	local s = lp.X >= 0 and 1 or -1
	leaf.WorldPivot = cf * CFrame.new(lp.X + s * w / 2, 0, lp.Z)
	leaf:SetAttribute("Free", -s * w)
end

local Build = {}

function Build.build()
	pcall(function()
		game:GetService("PhysicsService"):RegisterCollisionGroup("BulletPass")
	end)
	local kit = ServerStorage:FindFirstChild("BlackwellKit")
	assert(kit, "ServerStorage.BlackwellKit missing: assemble the uploaded packs first (maps/Blackwell/SETUP.md)")
	local doorKit = ServerStorage:FindFirstChild("RemodelKit")
	assert(doorKit and doorKit:FindFirstChild("DoorPanelB_L"), "ServerStorage.RemodelKit door kit missing (tools/studio/mesh_copy.luau)")
	local map = workspace:FindFirstChild("Map") or Instance.new("Folder")
	map.Name = "Map"
	map.Parent = workspace
	for _, n in { "Level1", "BoxSpots" } do
		local old = map:FindFirstChild(n)
		if old then
			old:Destroy()
		end
	end
	local loose = workspace:FindFirstChild("Blackwell") -- the walk-round build from before the hookup
	if loose then
		loose:Destroy()
	end

	local level = Instance.new("Model")
	level.Name = "Level1"
	level:SetAttribute("Version", 2)
	level:SetAttribute("Map", "Blackwell")
	local folders = {}
	for _, n in { "Structure", "Windows", "Spawns", "Buyables", "PlayerWalls", "Lights", "Decals", "FX" } do
		folders[n] = Instance.new("Folder")
		folders[n].Name = n
		folders[n].Parent = level
	end

	local root = Setup.Build(kit, folders.Structure)
	root.Name = "Blackwell"
	local polished = Polish.apply(root)
	UserEdits.apply(root) -- the user's own Studio deletes/moves: a rebuild must never wipe them
	print(require((Here :: any).BlackwellPropFixes:Clone()).apply(root)) -- Parts day tanks + the Vault plinth trench (after UserEdits)
	LookPilot.lights(root) -- Warden's office hero lights (moon shaft + desk lamp); before Secret, which seats the lamp on the moved desk
	Secret.apply(root) -- the Warden's secret (easter egg): false wall + bookcase door, secret room, the 3 tape recorders
	LookLibrary.apply(root, "Blackwell") -- the shared look library: textured surfaces map-wide (dawn-build look.md); last, so the secret room is dressed too
	KeyJig.apply(root) -- the Warden's Key assembly jig in the porter's workshop (Services/WardenKey builds it if missing); after the look library so its own materials stay
	-- prop MeshParts thinner than 0.01 (decorative caps, flat faces) with Hull/Precise collision get phantom collision up
	-- to metres off the mesh (r5: a hedge cap made a 44-stud invisible ledge at y 9.05, card tables a ledge at 10-11). Each
	-- prop's solid pieces collide; the caps go ghost. Box-fidelity caps keep their exact bounds (pew seats, fence caps).
	-- Statics (floors, roofs, slabs) keep theirs: they are the walking surfaces. Gate: tools/review/sweep.luau 'thin'.
	for _, p in root:GetDescendants() do
		if p:IsA("MeshPart") and p.CollisionFidelity ~= Enum.CollisionFidelity.Box and not p:FindFirstAncestor("Static")
			and math.min(p.Size.X, p.Size.Y, p.Size.Z) < 0.01 then
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		end
	end
	level.Parent = map -- in the workspace now: the floor / clear-spot raycasts below only see parented parts
	Pickups.ensure(level, true) -- the Vent Crawlers' ceiling vents (after UserEdits; also applies alone in Edit)
	-- the hall's own wooden leaves stood closed behind every bought door and in open doorways (review 2026-12-11):
	-- only the boarded front door keeps them
	for _, m in root:GetDescendants() do
		if m:IsA("Model") and string.match(m.Name, "^Leaves_") and m.Name ~= "Leaves_S_0" then
			m:Destroy()
		end
	end
	-- padded cell doors stand open: the zombies inside come out of them
	for _, m in root:GetDescendants() do
		if m:IsA("Model") and string.match(m.Name, "^CellDoor") then
			local bcf, size = m:GetBoundingBox()
			local w = math.max(size.X, size.Z)
			local axis = size.X >= size.Z and bcf.RightVector or bcf.LookVector
			local hinge = bcf.Position - axis * w / 2
			m:PivotTo(CFrame.new(hinge) * CFrame.Angles(0, math.rad(-100), 0) * CFrame.new(-hinge) * m:GetPivot())
		end
	end

	-- zone models in name order (client Look picks the first box that holds you)
	table.sort(Hooks, function(a, b)
		return a.name < b.name
	end)
	local zoneCentre = {}
	for _, h in Hooks do
		if h.kind == "zone" then
			local z = h.attrs.Zone
			zoneCentre[z] = zoneCentre[z] or h.pos
			local m = Instance.new("Model")
			m.Name = h.name
			part("Bounds", m, h.size, CFrame.new(h.pos + Vector3.new(0, h.size.Y / 2, 0)), GHOST)
			m:SetAttribute("Zone", z)
			m:SetAttribute("Open", z == 1)
			m:SetAttribute("Label", h.attrs.Label)
			m.Parent = folders.Structure
		end
	end

	local rng = Random.new(7)
	local markers, doors, removed = {}, 0, 0
	for _, h in Hooks do
		local cf = frameOf(h)
		if h.kind == "zwindow" then
			window(h.name, cf - Vector3.new(0, SILL, 0), h.attrs.Zone, folders.Windows, folders.Spawns, rng)
		elseif h.kind == "zspawn" then
			local at = clearSpot(h.pos + cf.LookVector * 3.5, folders.Structure) or h.pos -- in the ward at the cell door (the 4-wide door is too tight for the zombie agent)
			local sp = part(h.name, folders.Spawns, Vector3.one, CFrame.new(at + Vector3.yAxis * 3), GHOST)
			sp:SetAttribute("Zone", h.attrs.Zone or 4) -- the padded cells (ward, zone 4)
			sp:SetAttribute("Ground", true)
		elseif h.kind == "door" or h.kind == "debris" then
			local kind = KIND[h.attrs.Kind] or "Door"
			local target = Instance.new("Model")
			target.Name = h.name
			for _, old in propsIn(root, cf, h.size, OLD_BLOCKERS) do
				old:Destroy()
				removed += 1
			end
			local gates = propsIn(root, cf, h.size, { "^GrandGate" })
			local bars = kind == "Debris" and propsIn(root, cf, h.size, { "^DoorBarricade" }, 5) or {} -- (its pivot = box centre, 3.4 out)
			if #gates > 0 then -- the grand arch keeps its own wrought-iron leaves (hinge pivots)
				for _, g in gates do
					g.Parent = target
					hingePivot(g, cf)
				end
			elseif kind == "Door" then
				doubleDoor(doorKit, target, cf, h.size, h.attrs)
			elseif #bars > 0 then
				-- the map's own barricade (bed on its side, mattress, chair, boards nailed jamb to jamb), built on the
				-- buyer's side of the opening (bw_zones.barricades); clearing the door flings it (user 2026-12-11: the
				-- Last Stop junk piles floated in the doorways)
				for _, b in bars do
					b.Parent = target
				end
			else
				local pile = doorKit["Debris_b" .. rng:NextInteger(1, 3)]:Clone()
				-- the pile's front (-Z) faces the buyer, away from the zone it opens
				local opensAt = zoneCentre[h.attrs.Opens]
				local into = opensAt and cf.LookVector:Dot(opensAt - h.pos) > 0
				pile:PivotTo(into and cf * CFrame.Angles(0, math.pi, 0) or cf)
				pile:ScaleTo(h.size.Y / 7.9) -- as tall as the opening (the wall hides the overhang at the sides)
				pile.Parent = target
			end
			for _, leaf in target:GetChildren() do
				if kind == "Door" and leaf:IsA("Model") then
					leaf:SetAttribute("Open", "Swing")
					leaf:SetAttribute("SwingDir", swingDir(leaf, zoneCentre[h.attrs.Opens]))
					if leaf:GetAttribute("HingeX") then
						hingeOnFace(leaf, cf)
					end
				end
			end
			-- invisible seal over the whole opening until it is bought
			part("Seal", target, Vector3.new(h.size.X, h.size.Y, 1), cf + Vector3.new(0, h.size.Y / 2, 0), { Transparency = 1, CanQuery = false })
			target:SetAttribute("Kind", kind)
			target:SetAttribute("Cost", h.attrs.Cost)
			target.Parent = folders.Structure
			-- the prompt on the side away from the zone it opens (where the buyer stands)
			local opens = zoneCentre[h.attrs.Opens]
			local side = (opens and cf.LookVector:Dot(opens - h.pos) > 0) and 2 or -2
			local label = (kind == "Door" and "OPEN DOOR" or "CLEAR DEBRIS")
			local p = part("Buy_" .. h.name, folders.Buyables, Vector3.new(2, 2, 2), cf * CFrame.new(0, 4.5, side), GHOST)
			prompt(p, { Kind = kind, Cost = h.attrs.Cost, Label = label }, 9)
			p:SetAttribute("Target", h.name)
			p:SetAttribute("Opens", h.attrs.Opens)
			doors += 1
		elseif h.kind == "light" then
			local holder = part(h.name, folders.Lights, Vector3.new(0.4, 0.4, 0.4), CFrame.new(h.pos), GHOST)
			local l = Instance.new("PointLight")
			l.Color = Color3.fromHex(h.attrs.Color or "ffd9a0")
			l.Range = h.attrs.Range or 16
			l.Brightness = h.attrs.Brightness or 1
			l.Shadows = h.attrs.Shadows == true
			l.Parent = holder
			if h.attrs.Power then
				CollectionService:AddTag(l, "PowerLight")
			end
			if h.attrs.Flicker then
				CollectionService:AddTag(holder, "Flicker")
			end
		elseif h.kind == "graffiti" then
			local sheet = part(h.name, folders.Decals, h.size, cf, GHOST) -- Front = into the room (as Last Stop)
			Graffiti.write(sheet, h.attrs.Text, h.attrs.Style or "SPRAY", Color3.fromHex(PAINT[h.attrs.Colour] or PAINT.white), {
				slant = h.attrs.Slant or 0, seed = #h.name * 7 + string.byte(h.name, -1),
			})
		elseif h.kind ~= "zone" and h.kind ~= "collider" then
			markers[h.name] = { cf = cf, h = h }
		end
	end

	-- under the grand stair's return flights: closed bodies (zombies wedged in the low gap beside the centre flight,
	-- review 2026-12-11). Each 2x2 cell with under 5.8 of headroom gets an invisible box up to 0.2 under what is above.
	local under = Instance.new("Folder")
	under.Name = "StairUnder"
	under.Parent = folders.Structure
	local rpu = RaycastParams.new()
	rpu.FilterType = Enum.RaycastFilterType.Include
	rpu.FilterDescendantsInstances = { root }
	rpu.RespectCanCollide = true
	for _, sx in { -1, 1 } do
		for x = 10, 16, 2 do
			for z = 16, 30, 2 do
				local up = workspace:Raycast(Vector3.new(sx * x, 0.5, z), Vector3.new(0, 20, 0), rpu)
				local room = up and up.Position.Y - 0.2
				if room and room > 0.6 and room < 5.8 then -- lower than a player: nobody walks there anyway
					part("Under", under, Vector3.new(2, room, 2), CFrame.new(sx * x, room / 2, z), { Transparency = 1, CanTouch = false, CastShadow = false })
				end
			end
		end
	end

	local TOPY = 30.4 -- invisible blockers in the hall run up to just under its top slabs (30.5..32)
	-- lattice meshes (the hall elevator shaft, the ward cage bays) have precise collision and the navmesh threads
	-- through their bars: one solid invisible box over each, bullets pass (review r4: zombies stalled in them)
	local function boxOver(name, cf, size)
		return part(name, under, size, cf, { Transparency = 1, CanTouch = false, CastShadow = false, CollisionGroup = "BulletPass" })
	end
	-- the shaft and the crashed car (its mesh pokes out east/south of the shaft): render-only, one box over both, plus
	-- a filler to the hall post at x 10.5 so no 3-stud slot is left to wedge in (review r5)
	for _, m in root:GetDescendants() do
		if m:IsA("BasePart") and (m.Name:match("^ElevShaft") or m.Name:match("^ElevCar") or (m.Parent and m.Parent.Name:match("^Elev"))) then
			m.CanCollide = false
		end
	end
	boxOver("ShaftBox", CFrame.new(0, 20, -1), Vector3.new(10.6, 40, 13)) -- x ±5.3 (the visible shaft + car), z -7.5..5.5
	-- (both to y 30.4 like the stair block: 6 / 8 tops were perches from the floor (r6), 24 from the F2 balustrade (r7))
	boxOver("ShaftCarPiece", CFrame.new(6.25, TOPY / 2, 1), Vector3.new(1.9, TOPY, 2)) -- the one car piece out at x 7.1
	boxOver("ShaftGap", CFrame.new(7.95, TOPY / 2, -1), Vector3.new(5.3, TOPY, 3)) -- x 5.3..10.6: no slot left beside ShaftBox
	-- the grand stair is ONE collapsed flight (user 2026-12-12: "just the stairs need blocking and as 1 stairway not 2"):
	-- one box over the heap from just behind the torn tread block (z 17.1, the 3 intact treads stay walkable) to the
	-- landing front (z 26), between the broken body's side walls (x ±9.8), floor to just under the top slabs, so its
	-- faces stand behind the visible block / side walls (F9) and no heap lump or timber is a perch
	boxOver("HeapBlock", CFrame.new(0, TOPY / 2, 21.55), Vector3.new(19.6, TOPY, 8.9))
	-- the garden fountain's pedestal + dishes are render-only (their tops were perches, review 2026-12-11). The basin is
	-- filled by an invisible octagonal prism matching its inner wall (apothem 5.91, flats on the axes; a round core left
	-- corner pockets players wedged into, r6), four 11.8 x 4.89 bars at 0/45/90/135 deg (their union is the octagon),
	-- basin floor (0.36) to y 14.5: 12.4 over the 2.05 rim (a wall-side jump ~6 + an edge catch 1.8 + margin)
	local A, S = 5.9, 2 * 5.9 * math.tan(math.rad(22.5))
	for k = 0, 3 do
		part("FountainCore", under, Vector3.new(2 * A, 14.14, S), CFrame.new(88, 7.43, -64) * CFrame.Angles(0, math.rad(45 * k), 0),
			{ Transparency = 1, CanTouch = false, CastShadow = false, CollisionGroup = "BulletPass" })
	end
	for _, m in root:GetDescendants() do
		if m:IsA("Model") and m.Name:match("^CageBay_s%d+$") then
			local cf, size = m:GetBoundingBox()
			boxOver("CageBox", cf, size)
		end
	end
	-- blocked perches (B1e, review r6): a prop top 6.5..12 over its floor that a player could stand on must sit 8.6+ over
	-- that floor and 8+ over any standable surface within 6 studs (a real wall-side jump rises ~6, the Humanoid catches
	-- edges ~1.8 below its root), else an invisible cap tops it up. Tops under a ceiling (headroom < 5) are skipped.
	do
		local props = root:FindFirstChild("Props")
		local rpS = RaycastParams.new()
		rpS.FilterType = Enum.RaycastFilterType.Exclude
		rpS.RespectCanCollide = true
		-- the clamp's up-rays skip wall colliders (split at y 9 with a 0.04 step: a corner ray inside the lower piece found a
		-- false ceiling at 9, r9); the standable scan skips caps already built (each cap stacked +10 on its neighbour, r9)
		local rpU = RaycastParams.new()
		rpU.FilterType = Enum.RaycastFilterType.Exclude
		rpU.RespectCanCollide = true
		local walls, capsBuilt = {}, {}
		local colliders = root:FindFirstChild("Colliders")
		for _, c in (colliders and colliders:GetChildren() or {}) do
			if c.Name:match("^Wall_") then
				table.insert(walls, c)
			end
		end
		for _, m in (props and props:GetChildren() or {}) do
			if m:IsA("Model") and not m.Name:match("^CageBay") and not m.Name:match("^Fountain") then
				local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
				for _, p in m:GetDescendants() do
					if p:IsA("BasePart") and p.CanCollide then
						local c, h = p.CFrame, p.Size / 2
						for _, sx in { -1, 1 } do
							for _, sy in { -1, 1 } do
								for _, sz in { -1, 1 } do
									local w = c * Vector3.new(sx * h.X, sy * h.Y, sz * h.Z)
									lo, hi = lo:Min(w), hi:Max(w)
								end
							end
						end
					end
				end
				if hi.Y > lo.Y then
					local ex = { m }
					for _, c in capsBuilt do
						table.insert(ex, c)
					end
					rpS.FilterDescendantsInstances = ex
					local exU = table.clone(walls)
					table.insert(exU, m)
					rpU.FilterDescendantsInstances = exU
					local mid = (lo + hi) / 2
					local f = workspace:Raycast(Vector3.new(mid.X, lo.Y + 1, mid.Z), Vector3.new(0, -6, 0), rpS)
					local floorY = f and f.Position.Y or lo.Y
					local rise = hi.Y - floorY
					if rise >= 6.5 and rise < 12 and not workspace:Raycast(Vector3.new(mid.X, hi.Y + 0.05, mid.Z), Vector3.new(0, 5, 0), rpS) then
						local near, reach = floorY, (Vector3.new(hi.X - lo.X, 0, hi.Z - lo.Z)).Magnitude / 2
						for _, r in { 1.5, 3.5, 6 } do
							for k = 0, 15 do
								local a = k * math.pi / 8
								-- from 12 over the top: a rail, ledge or gallery floor higher than the prop top counts too (r8: a hall cap
								-- stood 1.73 over the F2 gallery slab beside it)
								local q = Vector3.new(mid.X + math.cos(a) * (reach + r), hi.Y + 12, mid.Z + math.sin(a) * (reach + r))
								local hit = workspace:Raycast(q, Vector3.new(0, -32, 0), rpS)
								if hit and hit.Normal.Y > 0.7 and hit.Position.Y > near then near = hit.Position.Y end
							end
						end
						local capTop = math.max(floorY + 10, near + 10) -- real reach ~8.0 (rise 6.2 + edge catch 1.8): +10 (r7)
						-- never through what is over the prop (r8: a morgue cap came up through the theatre floor): stop 0.1 under the
						-- lowest thing above its footprint (centre + 4 corners)
						local hx, hz = (hi.X - lo.X) / 2 - 0.1, (hi.Z - lo.Z) / 2 - 0.1
						for _, o in { { 0, 0 }, { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
							local hu = workspace:Raycast(Vector3.new(mid.X + o[1] * hx, hi.Y + 0.05, mid.Z + o[2] * hz), Vector3.new(0, capTop - hi.Y + 0.5, 0), rpU)
							if hu then
								capTop = math.min(capTop, hu.Position.Y - 0.1)
							end
						end
						if capTop > hi.Y + 0.05 then
							table.insert(capsBuilt, boxOver("PerchCap", CFrame.new(mid.X, (hi.Y + capTop) / 2, mid.Z), Vector3.new(hi.X - lo.X, capTop - hi.Y, hi.Z - lo.Z)))
						end
					end
				end
			end
		end
	end

	-- door heads (r7: the Warden's power doors, top 25, sat 5.45 over a standable gallery rail): fill over every door /
	-- debris opening up to whatever is above it (lintel, ceiling), or 10 over its top when nothing is
	do
		local rpD = RaycastParams.new()
		rpD.FilterType = Enum.RaycastFilterType.Exclude
		rpD.RespectCanCollide = true
		local doorModels = {}
		for _, h in Hooks do
			local m = (h.kind == "door" or h.kind == "debris") and folders.Structure:FindFirstChild(h.name)
			if m then
				table.insert(doorModels, m)
			end
		end
		rpD.FilterDescendantsInstances = doorModels
		for _, h in Hooks do
			if h.kind == "door" or h.kind == "debris" then
				local cf = frameOf(h)
				local top = h.size.Y
				local hd = workspace:Raycast((cf * CFrame.new(0, top + 0.05, 0)).Position, Vector3.new(0, 12, 0), rpD)
				local cap = hd and (hd.Position.Y - cf.Y) or top + 10
				if cap - top > 0.3 then
					boxOver("DoorHead", cf * CFrame.new(0, (top + cap) / 2, 0), Vector3.new(h.size.X, cap - top, math.max(h.size.Z, 1)))
				end
			end
		end
	end

	for _, g in GROUND_SPAWNS do
		local at = clearSpot(g[2], folders.Structure)
		if not at then
			warn("[BuildBlackwell] no clear floor near ground spawn", g[2])
			at = g[2]
		end
		local sp = part("Ground_Z" .. g[1] .. "_" .. math.floor(g[2].X), folders.Spawns, Vector3.one, CFrame.new(at + Vector3.yAxis * 3), GHOST)
		sp:SetAttribute("Zone", g[1])
		sp:SetAttribute("Ground", true)
		sp:SetAttribute("Via", g[3])
	end

	-- mystery box spots: editable handles in workspace.Map.BoxSpots (Services/Box reads + removes them)
	local handles = Instance.new("Folder")
	handles.Name = "BoxSpots"
	for name, m in markers do
		if m.h.kind == "box" then
			local spot = Instance.new("Model")
			spot.Name = string.gsub(name, "^BoxSpot_", "")
			local at = m.h.pos
			if spot.Name == "Altar" then -- the anchor is the altar itself: the box stands on the floor in front of it, across
				-- the foot of the centre aisle, facing up the aisle (+z); the clear test uses the crate's own turned footprint
				-- (it was tested as an unturned 4x2x2 and then turned, 1.3 into the altar: review 2026-12-11)
				at = clearSpot(m.h.pos + Vector3.new(0, 0, 3.9), folders.Structure, Vector3.new(3.7, 1.3, 1.4)) or at
			end
			local rot = spot.Name == "Altar" and CFrame.Angles(0, math.pi, 0) or m.cf.Rotation
			part("Handle", spot, Vector3.new(7, 2, 3), rot + at + Vector3.new(0, 1, 0), { Transparency = 0.6, CanCollide = false, CanQuery = false, CanTouch = false })
			spot:SetAttribute("Start", spot.Name == "Gazebo")
			spot.Parent = handles
		end
	end
	handles.Parent = map

	-- power: Last Stop's power box from the kit (Build/PowerBox; Services/Unlocks rebuilds it at start too) on the
	-- generator hall's east wall, under the POWER graffiti. The hook is the box frame: back-centre on the visible wall
	-- face at floor height, LookVector into the hall. Its prompt is Last Stop's (PowerSwitch, Kind "Power"); Services/
	-- Progress locks it until the generator has its fuses. The generator prop itself has no prompt.
	local pb = markers.PowerBox
	if pb then
		PowerBox.place(pb.cf, folders.Structure)
		local cf, size, reach = PowerBox.spot(pb.cf)
		prompt(part("PowerSwitch", folders.Buyables, size, cf, GHOST), { Kind = "Power", Cost = 0, Label = "TURN ON POWER" }, reach)
	end
	-- gunsmith bench: the Last Stop bench from the kit (Build/GunsmithBench; Services/Gunsmith rebuilds it at start too).
	-- The hook is the bench frame: back-centre on the floor, LookVector (front) into the room.
	local gs = markers.Gunsmith
	if gs then
		GunsmithBench.place(gs.cf, folders.Structure)
	end
	-- Vault Cell (Services/VaultCell looks for Structure.VaultCellSpot): the morgue plinth beside the sealed stair
	local vc = markers.VaultCell
	if vc then
		part("VaultCellSpot", folders.Structure, Vector3.new(4, 0.2, 4), vc.cf - Vector3.new(0, vc.h.pos.Y - (floorAt(vc.h.pos, folders.Structure) or vc.h.pos.Y), 0), GHOST)
	end


	local spawnCf = markers.PlayerSpawn.cf
	part("PlayerSpawn", level, Vector3.new(4, 1, 4), spawnCf + Vector3.new(0, 3, 0), GHOST)
	local safe = Instance.new("SpawnLocation")
	safe.Name = "SafeSpawn"
	safe.Anchored, safe.CanCollide, safe.CanQuery, safe.CanTouch = true, false, false, false
	safe.Size = Vector3.new(6, 0.2, 6)
	safe.CFrame = spawnCf + Vector3.new(0, 0.1, 0)
	safe.Transparency = 1
	safe.Neutral = true
	safe.Duration = 0
	safe.Parent = level
	for _, d in safe:GetChildren() do
		d:Destroy()
	end

	-- zombie ways in (cells, drawers, the lift, hatches) + column / drawer-bank colliders: last, after UserEdits and the
	-- spawns above (Build/BlackwellPathing, maps/Blackwell/PATHING.md)
	print(require((Here :: any).BlackwellPathing:Clone()).apply())

	workspace:SetAttribute("Power", false)
	for _, s in workspace:GetChildren() do -- the template place's own spawn + baseplate
		if (s:IsA("SpawnLocation") and s ~= safe) or (s.Name == "Baseplate" and s:IsA("BasePart")) then
			s:Destroy()
		end
	end
	return ("Blackwell Level1: %d instances, %d buyables, %d old blockers removed, colliders %d"):format(
		#level:GetDescendants(), doors, removed, polished.colliders)
end

return Build
