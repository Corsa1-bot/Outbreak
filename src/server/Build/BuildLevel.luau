-- Edit-time builder (never required at runtime): Workspace.Map.Level1 from LevelKit (map1-structure.js).
-- Run in Studio (Edit): require(game.ServerScriptService.Server.Build.BuildLevel).build()
-- Makes Structure (zone models with Zone/Open attrs, doors, debris), Windows (plank system), Spawns,
-- Buyables (Custom prompts with Kind/Cost/Label), PlayerSpawn/SafeSpawn and player-only edge walls.
local Kit = require(script.Parent.LevelKit)

local MAT = {
	Asphalt = Enum.Material.Asphalt, Concrete = Enum.Material.Concrete, PaintedBlock = Enum.Material.Plaster,
	Tile = Enum.Material.CeramicTiles, Plaster = Enum.Material.Plaster, Metal = Enum.Material.Metal,
	MetalDark = Enum.Material.CorrodedMetal, Corrugated = Enum.Material.CorrodedMetal, Wood = Enum.Material.WoodPlanks,
	Glass = Enum.Material.Glass, Accent = Enum.Material.SmoothPlastic, Stripe = Enum.Material.SmoothPlastic,
	Grass = Enum.Material.Grass, Dirt = Enum.Material.Ground, Foliage = Enum.Material.SmoothPlastic,
	Rubber = Enum.Material.Rubber, Roof = Enum.Material.Slate, ChainLink = Enum.Material.DiamondPlate,
}
local SEE_THROUGH = { Glass = 0.4, ChainLink = 0.45 }
local ZONE = { Zone1_Shop = 1, Zone2_Garage = 2, Zone3_Forecourt = 3, Zone4_Diner = 4 }
-- buyable blockers: which zone they open, price, prompt label
local BUY = {
	Door_Garage = { Kind = "Door", Cost = 750, Label = "OPEN DOOR", Opens = 2 },
	Debris_Forecourt = { Kind = "Debris", Cost = 1000, Label = "CLEAR DEBRIS", Opens = 3 },
	Door_Diner = { Kind = "Door", Cost = 1250, Label = "OPEN DOOR", Opens = 4 },
}
-- how far out zombies spawn from each window (room before the fences)
local SPAWN_OUT = { Window_4_1 = 7, Window_4_2 = 5 }
local SILL, TOP = 3, 9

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

local GHOST = { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false }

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

local function kitPart(e, parent)
	local c = e.cf
	local p = part(e.name, parent, Vector3.new(e.size[1], e.size[2], e.size[3]), CFrame.new(c[1], c[2], c[3], c[4], c[5], c[6], c[7]), {
		Material = MAT[e.slot] or Enum.Material.SmoothPlastic,
		Color = Color3.fromHex(e.color),
		Transparency = SEE_THROUGH[e.slot] or 0,
	})
	if e.shape == "Cylinder" then
		p.Shape = Enum.PartType.Cylinder
	end
	-- thin paint lines don't need physics
	if e.size[2] < 0.05 then
		p.CanCollide, p.CanQuery = false, false
	end
	return p
end

-- Boarded window: blocker, outside/inside points, 6 planks, repair prompt, two spawns outside.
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
		local home = face * CFrame.new(0, y, -0.85) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-14, 14)))
		local p = part("Plank" .. i, planks, Vector3.new(7.6, 0.85, 0.3), home, {
			Material = Enum.Material.WoodPlanks, Color = Color3.fromRGB(96 + rng:NextInteger(-10, 10), 74, 50), CanCollide = false,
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
	local dist = SPAWN_OUT[name] or 10
	for s = -1, 1, 2 do
		local pos = centre + out * dist + right * 4 * s + Vector3.yAxis * 3
		local sp = part(name .. "_Spawn" .. (s < 0 and "L" or "R"), spawns, Vector3.one, CFrame.lookAt(pos, centre + Vector3.yAxis * 3), GHOST)
		sp:SetAttribute("Window", name)
		sp:SetAttribute("Zone", zone)
	end
	model.Parent = windows
end

local Build = {}

function Build.build()
	local map = workspace:FindFirstChild("Map") or Instance.new("Folder")
	map.Name = "Map"
	map.Parent = workspace
	if map:FindFirstChild("StarterRoom") then
		map.StarterRoom:Destroy()
	end
	-- rebuild our part of Level1 only; Props (lane B) stays
	local level = map:FindFirstChild("Level1") or Instance.new("Model")
	level.Name = "Level1"
	for _, c in level:GetChildren() do
		if c.Name ~= "Props" then
			c:Destroy()
		end
	end
	local folders = {}
	for _, n in { "Structure", "Windows", "Spawns", "Buyables", "PlayerWalls" } do
		folders[n] = Instance.new("Folder")
		folders[n].Name = n
		folders[n].Parent = level
	end

	local markers = {}
	for _, g in Kit.Assets.Level1 do
		if g.marker then
			local m, q = g.marker, g.rot
			markers[g.group] = CFrame.new(m[1], m[2], m[3], q[1], q[2], q[3], q[4])
		else
			local model = Instance.new("Model")
			model.Name = g.group
			for _, e in g.parts do
				kitPart(e, model)
			end
			if ZONE[g.group] then
				model:SetAttribute("Zone", ZONE[g.group])
				model:SetAttribute("Open", ZONE[g.group] == 1)
			end
			model.Parent = folders.Structure
		end
	end

	local rng = Random.new(7)
	for name, cf in markers do
		local zone = tonumber(name:match("^Window_(%d)_"))
		if zone then
			window(name, cf, zone, folders.Windows, folders.Spawns, rng)
		elseif name:match("^GroundSpawn_") then
			local sp = part(name, folders.Spawns, Vector3.one, cf + Vector3.yAxis * 3, GHOST)
			sp:SetAttribute("Zone", 3)
			sp:SetAttribute("Ground", true)
		end
	end

	-- door / debris prompts sit in the middle of their opening
	for name, info in BUY do
		local model = folders.Structure[name]
		local cf, size = model:GetBoundingBox()
		local p = part("Buy_" .. name, folders.Buyables, Vector3.new(2, 2, 2), CFrame.new(cf.Position.X, 4.5, cf.Position.Z), GHOST)
		prompt(p, { Kind = info.Kind, Cost = info.Cost, Label = info.Label }, 9)
		p:SetAttribute("Target", name)
		p:SetAttribute("Opens", info.Opens)
		model:SetAttribute("Kind", info.Kind)
		model:SetAttribute("Cost", info.Cost)
	end

	-- shells for later systems + the power switch
	local box = part("MysteryBox", folders.Buyables, Vector3.new(5, 3, 2.5), markers.BoxSpot + Vector3.new(0, 1.5, 0), GHOST)
	prompt(box, { Kind = "Box", Cost = 950, Label = "MYSTERY BOX" }).Enabled = false
	local perk = part("Perk", folders.Buyables, Vector3.new(3, 7, 3), markers.PerkSpot + Vector3.new(0, 3.5, 0), GHOST)
	prompt(perk, { Kind = "Perk", Cost = 2500, Label = "PERK" }).Enabled = false
	part("WallBuy", folders.Buyables, Vector3.new(5, 2, 0.2), markers.WallBuySpot, GHOST):SetAttribute("Kind", "WallBuy")
	local power = part("PowerSwitch", folders.Buyables, Vector3.new(1.5, 2.5, 1), markers.PowerSwitch, GHOST)
	prompt(power, { Kind = "Power", Cost = 0, Label = "TURN ON POWER" }, 7)

	part("PlayerSpawn", level, Vector3.new(4, 1, 4), markers.PlayerSpawn + Vector3.new(0, 3, 0), GHOST)
	local safe = Instance.new("SpawnLocation")
	safe.Name = "SafeSpawn"
	safe.Anchored, safe.CanCollide, safe.CanQuery, safe.CanTouch = true, false, false, false
	safe.Size = Vector3.new(6, 0.2, 6)
	safe.CFrame = markers.PlayerSpawn + Vector3.new(0, 0.1, 0)
	safe.Transparency = 1
	safe.Neutral = true
	safe.Duration = 0
	safe.Parent = level
	for _, d in safe:GetChildren() do
		d:Destroy()
	end

	-- players stay out of the road ends and the tree line; zombies walk through (Physics: PlayerWall group)
	local wall = { Transparency = 1, CanQuery = false, CanTouch = false }
	part("RoadEndW", folders.PlayerWalls, Vector3.new(1, 24, 16), CFrame.new(-61, 12, -37), wall)
	part("RoadEndE", folders.PlayerWalls, Vector3.new(1, 24, 16), CFrame.new(61, 12, -37), wall)
	part("TreeLine", folders.PlayerWalls, Vector3.new(124, 24, 1), CFrame.new(0, 12, -45), wall)
	for _, w in folders.PlayerWalls:GetChildren() do
		local modifier = Instance.new("PathfindingModifier")
		modifier.PassThrough = true -- zombie paths ignore these
		modifier.Parent = w
	end

	level.Parent = map
	workspace:SetAttribute("Power", false)
	return "Level1: " .. #level:GetDescendants() .. " instances"
end

return Build
