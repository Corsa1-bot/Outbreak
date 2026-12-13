-- Edit-time builder (never required at runtime): Workspace.Map.Level1 = Last Stop v2 (Blender kit, maps/LastStop).
-- Run in Studio (Edit) after the kit is assembled in ServerStorage.LastStopKit (see maps/LastStop/SETUP.md):
--   require(game.ServerScriptService.Server.Build.BuildLevel2).build()
-- Makes the same Level1 layout the services read (Structure with zone models + door/debris targets, Windows,
-- Spawns, Buyables, PlayerWalls, PlayerSpawn, SafeSpawn) from LastStopHooks (anchors.json). The old Level1 is kept
-- in ServerStorage.Level1_v1 so it can be swapped back.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Setup = require(script.Parent.LastStopSetup)
local Hooks = require(script.Parent.LastStopHooks)
local Graffiti = require(ReplicatedStorage.Shared.Modules.Graffiti)
local Remodel = require(script.Parent.Remodel)
local LookLibrary = require(script.Parent.LookLibrary)

local SILL, TOP = 3, 9
-- how far out zombies appear for each window (room before walls / fences / other buildings)
local SPAWN_OUT = { Window_1_3 = 3.2, Window_2_1 = 5, Window_2_2 = 5, Window_4_3 = 5 }
local SPAWN_SIDE = { Window_4_3 = 0.8 } -- the lane fence (x 47.6) runs 3 studs from that window's centre
-- props that ARE the buyable blockers (moved into Structure.<hook name> so Unlocks can clear them)
local BLOCKER = { "^DoorPanel", "^Debris_", "^Rollup" }
-- one shared print atlas (maps/LastStop/atlas.py): product labels, poster/flyer prints, glass cracks
local ATLAS = "rbxassetid://101302557179277" -- v3 (2026-11-24): coffee, burger, hot dog, cola prints; missing-person flyer
local ATLAS_KEYS = { label = true, print = true, crack = true }
-- decor bullets fly through (Physics: Shot vs BulletPass); bodies still collide with it
local BULLET_PASS = { "^Chainlink", "^Rail", "^WinFrame", "^Poster", "^Flyers", "^Clipboard", "^CeilGrid", "^Troffer", "^Pendant",
	"^AisleSign", "^ShopLight", "^Stain", "^Spill", "^Shards", "^Tape", "^Cone", "^SpeakerPost", "^Pane", "^ParkLine", "^ConvexMirror" }
-- glow pieces that only glow with power (client World/Power: PowerNeon)
local POWER_NEON = { "^ScreenGlow", "^NeonOwl", "^Pendant", "^Jukebox", "^FuseGlow" }
local GHOST = { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false }
-- solid boxes the navmesh can see, in each matching model's pivot space (offset, size). Thin-walled hollow props let the
-- navmesh run straight through them: zombie paths went in at the Concession stand's north wall and out of its south one,
-- the crowd walked into the wall and jammed in the 1.6 slot west of it (round 1-2 waves: 10 watchdog relocations in
-- 212 s, 2026-12-12). The Concession box is the stand's whole footprint at walking height: the corner posts and the
-- service awning (z 91.4) snagged a body-only box's corner; it runs on to the drive-in fence (x 61.5) and stays inside
-- the roof's outline (no new standable top).
local NAV_BODIES = {
	{ "^Concession_s%d+$", CFrame.new(0, 5.2, -0.95), Vector3.new(21, 10.4, 16.9) },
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
	return CFrame.new(h.pos) * CFrame.Angles(0, math.rad(h.yaw), 0)
end

local function matches(name, list)
	for _, pat in list do
		if string.match(name, pat) then
			return true
		end
	end
	return false
end

-- Boarded window (same contract as v1 BuildLevel): blocker, outside/inside points, 6 planks, repair prompt, 2 spawns.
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
		local p = part("Plank" .. i, planks, Vector3.new(6.0, 0.85, 0.3), home, { -- inside the 6.6 frame even tilted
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
	local dist = SPAWN_OUT[name] or 9
	for s = -1, 1, 2 do
		local pos = centre + out * dist + right * (SPAWN_SIDE[name] or 2.5) * s + Vector3.yAxis * 3
		local sp = part(name .. "_Spawn" .. (s < 0 and "L" or "R"), spawns, Vector3.one, CFrame.lookAt(pos, centre + Vector3.yAxis * 3), GHOST)
		sp:SetAttribute("Window", name)
		sp:SetAttribute("Zone", zone)
	end
	model.Parent = windows
end

-- every placed blocker prop (a Model under the built map) inside the opening: within half its width along the
-- wall and 3 studs across it (both leaves of a double door, a roller door, a debris pile)
local function blockersIn(root, cf, size, list)
	local found = {}
	for _, m in root:GetDescendants() do
		if m:IsA("Model") and m.Parent and m.Parent:IsA("Folder") and matches(m.Name, list) then
			local lp = cf:PointToObjectSpace(m:GetPivot().Position)
			if math.abs(lp.X) <= size.X / 2 + 0.6 and math.abs(lp.Z) <= 3 then
				table.insert(found, m)
			end
		end
	end
	return found
end

-- which way a hinged leaf swings so it opens INTO the zone being bought (free edge ends nearer that zone)
local function swingDir(leaf: Model, zonePos: Vector3?): number
	if not zonePos then
		return 1
	end
	local hinge = leaf:GetPivot()
	local hand = string.match(leaf.Name, "_R$") and 1 or -1
	local free = Vector3.new(2 * hand, 0, 0)
	local best, bestD = 1, math.huge
	for _, dir in { 1, -1 } do
		local pt = (hinge * CFrame.Angles(0, math.rad(95) * dir, 0)):PointToWorldSpace(free)
		local d = (pt - zonePos).Magnitude
		if d < bestD then
			best, bestD = dir, d
		end
	end
	return best
end

local Build = {}

-- Fixes on top of the uploaded kit (run by build(); safe to run again on the live level: marked with attr Polished).
function Build.polish(level)
	local structure = level.Structure
	for _, p in structure:GetDescendants() do
		if p:IsA("MeshPart") and not p:GetAttribute("Polished") then
			local name, m = p.Name, p:FindFirstAncestorOfClass("Model")
			if name:match("^WinFrame_") and p.Transparency > 0.4 then
				-- loose glass corners hung in the zombie windows without touching the frame
				p:Destroy()
			elseif name:match("^Washer_s%d_C[01467]$") then
				-- door ring + glass lay in the same plane as the washer's front
				p.CFrame += m:GetPivot().LookVector * 0.08
				p:SetAttribute("Polished", true)
			elseif name == "Conveyor40_C4" then
				-- drain slots lay in the car wash floor
				p.CFrame += Vector3.new(0, 0.03, 0)
				p:SetAttribute("Polished", true)
			end
		end
	end
	-- the shop's green wall end showed through the garage wall: a pilaster over the corner
	if not structure:FindFirstChild("GaragePilaster") then
		local p = Instance.new("Part")
		p.Name = "GaragePilaster"
		p.Anchored = true
		p.Size = Vector3.new(0.5, 12.4, 1.5)
		p.CFrame = CFrame.new(-25.6, 6.2, 8.1)
		p.Material, p.Color = Enum.Material.Plaster, Color3.fromRGB(104, 102, 94)
		p.Parent = structure
	end
	for _, m in level:GetDescendants() do
		if m:IsA("Model") then
			for _, nb in NAV_BODIES do
				if m.Name:match(nb[1]) then
					local old = m:FindFirstChild("NavBody")
					if old then
						old:Destroy() -- re-run: the box follows the table
					end
					part("NavBody", m, nb[3], m:GetPivot() * nb[2], { Transparency = 1, CanTouch = false, CastShadow = false })
				end
			end
		end
	end
	local spray = structure:FindFirstChild("PowerSpray")
	if spray then
		spray:ClearAllChildren()
		Graffiti.hook(spray, {})
	end
end

function Build.build()
	pcall(function()
		game:GetService("PhysicsService"):RegisterCollisionGroup("BulletPass")
	end)
	local kit = ServerStorage:FindFirstChild("LastStopKit")
	assert(kit, "ServerStorage.LastStopKit missing: assemble the uploaded kit first (maps/LastStop/SETUP.md)")
	local map = workspace:FindFirstChild("Map") or Instance.new("Folder")
	map.Name = "Map"
	map.Parent = workspace
	local old = map:FindFirstChild("Level1")
	if old then
		local keep = ServerStorage:FindFirstChild("Level1_v1")
		if old:GetAttribute("Version") == 2 or keep then
			old:Destroy() -- rebuilding v2 (or v1 already kept)
		else
			old.Name = "Level1_v1"
			old.Parent = ServerStorage
		end
	end

	local level = Instance.new("Model")
	level.Name = "Level1"
	level:SetAttribute("Version", 2)
	local folders = {}
	for _, n in { "Structure", "Windows", "Spawns", "Buyables", "PlayerWalls", "Lights", "Decals", "FX" } do
		folders[n] = Instance.new("Folder")
		folders[n].Name = n
		folders[n].Parent = level
	end

	-- the Blender build: every mesh is level geometry (bullets + blast checks raycast Structure)
	local root = Setup.Build(kit, folders.Structure)
	root.Name = "LastStop"
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") then
			local owner = p:FindFirstAncestorWhichIsA("Model")
			local key = string.match(p.Name, "_Glow_(%a+)$")
			if p.Material == Enum.Material.Glass then
				-- visible glass: tinted, reflective, see-through (the Glass material renders cream here)
				p.Material = Enum.Material.SmoothPlastic
				p.Color = Color3.fromRGB(128, 178, 168) -- slight blue-green, reads as glass at eye height
				p.Transparency = 0.5
				p.Reflectance = 0.2
				p.CastShadow = false
				p.CollisionGroup = "BulletPass"
			elseif key and ATLAS_KEYS[key] and p:IsA("MeshPart") then
				p.Material = Enum.Material.SmoothPlastic
				p.Color = Color3.new(1, 1, 1)
				p.TextureID = ATLAS
				p.Transparency = key == "crack" and 0.02 or 0 -- alpha in a TextureID only blends when the part is not fully opaque
				p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, key ~= "crack"
				for _, l in p:GetChildren() do
					if l:IsA("Light") then
						l:Destroy()
					end
				end
			end
			if owner and owner ~= root and matches(owner.Name, BULLET_PASS) then
				p.CollisionGroup = "BulletPass"
			end
			if owner and string.match(owner.Name, "^Static_Roofs") and p:IsA("MeshPart") then
				pcall(function()
					p.DoubleSided = true -- roofs are seen from inside as the ceiling (garage, diner, car wash, motel)
				end)
			end
			if owner and (string.match(owner.Name, "^Pine") or string.match(owner.Name, "^Bush")) and p.Color.G > p.Color.R + 0.05 then
				local _, s, v = p.Color:ToHSV() -- needles + leaves: green, not the palette teal
				p.Color = Color3.fromHSV(0.29, math.clamp(s * 0.85, 0.35, 0.6), math.clamp(v * 1.05, 0.3, 0.55))
			end
			if owner and string.match(owner.Name, "^Static_Walls") then
				-- the wall mesh is looks only: its mesh collision fills window/door openings; Structure.Colliders are the walls
				p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
			end
			if p.CollisionGroup == "BulletPass" then
				CollectionService:AddTag(p, "BulletPass")
			end
			if owner and owner ~= root and string.find(p.Name, "_Glow_") and matches(owner.Name, POWER_NEON) then
				CollectionService:AddTag(p, "PowerNeon")
			end
		end
	end

	-- zones first, in order (client Look picks the first box that contains you)
	table.sort(Hooks, function(a, b)
		return a.name < b.name
	end)
	local zoneCentre = {}
	for _, h in Hooks do
		if h.kind == "zone" then
			zoneCentre[h.attrs.Zone] = h.pos
			local z = Instance.new("Model")
			z.Name = h.name
			part("Bounds", z, h.size, CFrame.new(h.pos), GHOST)
			z:SetAttribute("Zone", h.attrs.Zone)
			z:SetAttribute("Open", h.attrs.Zone == 1)
			z.Parent = folders.Structure
		end
	end

	local rng = Random.new(7)
	local markers = {}
	for _, h in Hooks do
		local cf = frameOf(h)
		if h.kind == "window" then
			window(h.name, cf, h.attrs.Zone, folders.Windows, folders.Spawns, rng)
		elseif h.kind == "zspawn" then
			local sp = part(h.name, folders.Spawns, Vector3.one, cf + Vector3.yAxis * 3, GHOST)
			sp:SetAttribute("Zone", h.attrs.Zone)
			sp:SetAttribute("Ground", true)
		elseif h.kind == "door" or h.kind == "debris" then
			local target = Instance.new("Model")
			target.Name = h.name
			local blockers = blockersIn(root, cf, h.size, BLOCKER)
			if #blockers == 0 then
				warn("[BuildLevel2] no blocker prop in " .. h.name)
			end
			for _, b in blockers do
				b.Parent = target
				if string.match(b.Name, "^DoorPanel") then
					b:SetAttribute("Open", "Swing")
					b:SetAttribute("SwingDir", swingDir(b, zoneCentre[h.attrs.Opens]))
				elseif string.match(b.Name, "^Rollup") then
					b:SetAttribute("Open", "Roll")
					b:SetAttribute("RollTop", h.pos.Y + h.size.Y + 0.6) -- world Y
				end
			end
			-- an invisible blocker over the WHOLE opening (no running through, no jumping over) until it is bought
			part("Seal", target, Vector3.new(h.size.X, h.size.Y, 1), cf + Vector3.new(0, h.size.Y / 2, 0), { Transparency = 1, CanQuery = false })
			target:SetAttribute("Kind", h.attrs.Kind)
			target:SetAttribute("Cost", h.attrs.Cost)
			target.Parent = folders.Structure
			-- prompt on the side AWAY from the zone it opens (where the buyer stands)
			local opens = zoneCentre[h.attrs.Opens]
			local side = (opens and cf.LookVector:Dot(opens - h.pos) > 0) and 2 or -2
			local p = part("Buy_" .. h.name, folders.Buyables, Vector3.new(2, 2, 2), cf * CFrame.new(0, 4.5, side), GHOST)
			prompt(p, { Kind = h.attrs.Kind, Cost = h.attrs.Cost, Label = h.attrs.Label }, 9)
			p:SetAttribute("Target", h.name)
			p:SetAttribute("Opens", h.attrs.Opens)
		elseif h.kind == "collider" then
			-- exact wall boxes: the wall mesh is visual only (its precise hull let the navmesh leak through corners)
			local folder = folders.Structure:FindFirstChild("Colliders")
			if not folder then
				folder = Instance.new("Folder")
				folder.Name = "Colliders"
				folder.Parent = folders.Structure
			end
			local c = part(h.name, folder, h.size, CFrame.new(h.pos), { Transparency = 1, CanTouch = false, CastShadow = false }) -- the bullet + body walls
			if h.attrs and h.attrs.BulletPass then -- chain-link body walls: block bodies + the navmesh, let shots through
				c.CollisionGroup = "BulletPass"
				CollectionService:AddTag(c, "BulletPass")
			end
		elseif h.kind == "border" then
			local w = part(h.name, folders.PlayerWalls, h.size, CFrame.new(h.pos), { Transparency = 1, CanQuery = false, CanTouch = false })
			local modifier = Instance.new("PathfindingModifier")
			modifier.PassThrough = true -- zombie paths ignore these (Physics: PlayerWall group)
			modifier.Parent = w
		elseif h.kind == "light" then
			local holder = part(h.name, folders.Lights, Vector3.new(0.4, 0.4, 0.4), CFrame.new(h.pos), GHOST)
			local l = Instance.new("PointLight")
			l.Color = Color3.fromHex(h.attrs.Color)
			l.Range = h.attrs.Range
			l.Brightness = h.attrs.Brightness
			l.Shadows = h.attrs.Shadows == true
			l.Parent = holder
			if h.attrs.Power then
				CollectionService:AddTag(l, "PowerLight")
			end
			if h.attrs.Flicker then
				CollectionService:AddTag(holder, "Flicker")
			end
			if string.match(h.name, "Emergency") then
				CollectionService:AddTag(l, "EmergencyLight")
			end
			if string.match(h.name, "^ShopTube") or h.name == "LaundryTube" then
				holder:SetAttribute("Sound", "FluorescentHum")
				CollectionService:AddTag(holder, "Hum")
			end
		elseif h.kind == "fspawn" then
			-- forest spawn: zombies walk out of the trees to their window (bosses prefer these)
			local sp = part(h.name, folders.Spawns, Vector3.one, cf + Vector3.yAxis * 3, GHOST)
			sp:SetAttribute("Zone", h.attrs.Zone)
			sp:SetAttribute("Window", h.attrs.Window)
			sp:SetAttribute("Forest", true)
		elseif h.kind == "decal" then
			-- blood: a Decal on an invisible sheet just off the floor / wall
			local sheet = part(h.name, folders.Decals, h.size, cf, GHOST)
			local d = Instance.new("Decal")
			d.Texture = h.attrs.Tex
			d.Face = h.attrs.Face == "Front" and Enum.NormalId.Front or Enum.NormalId.Top
			d.Color3 = Color3.fromRGB(255, 225, 225) -- full red: at 150 the night lighting turned it to black tar
			d.Parent = sheet
		elseif h.kind == "graffiti" then
			-- painted words on clear wall: spray / stencil / blood / chalk, picked by the anchor name (Lane B's Graffiti)
			Graffiti.hook(part(h.name, folders.Decals, h.size, cf, GHOST), h.attrs)
		elseif h.kind == "fx" then
			-- burning cars, smoking wrecks, road flares, a dead cruiser's light bar (flicker tagged for lane B)
			local holder = part(h.name, folders.FX, Vector3.new(0.4, 0.4, 0.4), cf, GHOST)
			local kind = h.attrs.Kind
			local function emitter(props)
				local e = Instance.new("ParticleEmitter")
				for k, v in props do
					e[k] = v
				end
				e.Parent = holder
				return e
			end
			if kind == "Smoke" or kind == "Fire" then
				emitter({ -- layered smoke: dark, slow, wide
					Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = kind == "Fire" and 9 or 6,
					Lifetime = NumberRange.new(5, 8), Speed = NumberRange.new(2, 4), SpreadAngle = Vector2.new(12, 12),
					Acceleration = Vector3.new(0.6, 1.2, 0.3), RotSpeed = NumberRange.new(-20, 20), Rotation = NumberRange.new(0, 360),
					Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.5), NumberSequenceKeypoint.new(1, 11) }),
					Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.3, 0.6), NumberSequenceKeypoint.new(1, 1) }),
					Color = ColorSequence.new(Color3.fromRGB(46, 42, 40), Color3.fromRGB(28, 27, 27)), LightInfluence = 1,
				})
			end
			if kind == "Fire" or kind == "Flare" then
				local fire = kind == "Fire"
				emitter({ -- flames
					Texture = "rbxasset://textures/particles/fire_main.dds", Rate = fire and 28 or 14,
					Lifetime = NumberRange.new(0.4, 0.9), Speed = NumberRange.new(fire and 3 or 1, fire and 6 or 2), SpreadAngle = Vector2.new(15, 15),
					Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, fire and 2.4 or 0.5), NumberSequenceKeypoint.new(1, 0.2) }),
					Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) }),
					Color = fire and ColorSequence.new(Color3.fromRGB(255, 170, 70), Color3.fromRGB(230, 60, 20)) or ColorSequence.new(Color3.fromRGB(255, 80, 70)),
					LightEmission = 0.8, LightInfluence = 0, ZOffset = 1,
				})
				emitter({ -- embers
					Texture = "rbxasset://textures/particles/sparkles_main.dds", Rate = fire and 10 or 6,
					Lifetime = NumberRange.new(1, 2.2), Speed = NumberRange.new(3, 7), SpreadAngle = Vector2.new(30, 30),
					Acceleration = Vector3.new(0, 2, 0), Size = NumberSequence.new(0.18, 0.05),
					Color = ColorSequence.new(Color3.fromRGB(255, 150, 60)), LightEmission = 1, LightInfluence = 0,
				})
				local l = Instance.new("PointLight")
				l.Color = fire and Color3.fromRGB(255, 140, 60) or Color3.fromRGB(255, 60, 50)
				l.Range, l.Brightness, l.Shadows = fire and 18 or 9, fire and 1.4 or 0.9, false
				l.Parent = holder
				CollectionService:AddTag(holder, "Flicker")
			elseif kind == "Siren" then
				local l = Instance.new("PointLight")
				l.Color, l.Range, l.Brightness = Color3.fromRGB(220, 40, 40), 14, 0.8
				l.Parent = holder
				CollectionService:AddTag(holder, "Flicker")
				holder:SetAttribute("Siren", true)
			end
		elseif h.kind == "sign" then
			-- printed words on blank sign faces (aisle signs, gas sign, concession hut)
			local sheet = part(h.name, folders.Decals, h.size, cf, GHOST)
			local gui = Instance.new("SurfaceGui")
			gui.Face = Enum.NormalId.Front
			gui.CanvasSize = Vector2.new(h.size.X * 50, h.size.Y * 50)
			gui.LightInfluence = 0.1 -- lit signs read at night
			gui.Parent = sheet
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency = 1
			t.Size = UDim2.fromScale(1, 1)
			t.Text = h.attrs.Text
			t.Font = Enum.Font[h.attrs.Font or "GothamBold"]
			t.TextScaled = true
			t.TextColor3 = Color3.fromHex(h.attrs.Color)
			t.Parent = gui
		elseif h.kind == "headlight" then
			-- a car left with its lights on: glowing lens + a spot down the road
			local lens = part(h.name, folders.FX, h.size, cf, { Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 236, 196), CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
			local spot = Instance.new("SpotLight")
			spot.Face = Enum.NormalId.Front
			spot.Angle, spot.Range, spot.Brightness, spot.Shadows = 55, 38, 1.6, true
			spot.Color = Color3.fromRGB(255, 236, 200)
			spot.Parent = lens
		else
			markers[h.name] = { cf = cf, h = h }
		end
	end

	-- box / perk shells (enabled later by their systems), power switch, player spawn
	local box = part("MysteryBox", folders.Buyables, Vector3.new(5, 3, 2.5), markers.BoxSpot.cf + Vector3.new(0, 1.5, 0), GHOST)
	prompt(box, { Kind = "Box", Cost = 950, Label = "MYSTERY BOX" }).Enabled = false
	local perk = part("Perk", folders.Buyables, Vector3.new(3, 7, 3), markers.PerkSpot.cf + Vector3.new(0, 3.5, 0), GHOST)
	prompt(perk, { Kind = "Perk", Cost = 2500, Label = "PERK" }).Enabled = false
	local power = part("PowerSwitch", folders.Buyables, Vector3.new(1.5, 2.5, 1), markers.PowerSwitch.cf, GHOST)
	prompt(power, { Kind = "Power", Cost = 0, Label = "TURN ON POWER" }, 7)
	-- "POWER" spray graffiti on the clear wall above the panel, a big arrow down at it from the same can
	local pcf = markers.PowerSwitch.cf
	Graffiti.hook(part("PowerSpray", folders.Structure, Vector3.new(6.4, 7, 0.05), pcf * CFrame.new(0, 5.0, 0.66), GHOST), {})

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

	level.Parent = map
	Build.polish(level)
	Remodel.apply(level)

	-- outskirt bushes sit on the REAL surface: terrain voxels round the generated heights, so snap each one to the
	-- mean of 5 rays that hit only Terrain + Static_Ground, then sink it a little (no floating edges, no buried bushes)
	local ground = { workspace.Terrain }
	for _, m in map:GetDescendants() do
		if m:IsA("Model") and string.match(m.Name, "^Static_Ground_%d") then
			table.insert(ground, m)
		end
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = ground
	for _, m in map:GetDescendants() do
		if m:IsA("Model") and string.match(m.Name, "^Bush_s") then
			local cf = m:GetPivot()
			local hs = {}
			for i, o in { Vector3.zero, Vector3.new(1.2, 0, 0), Vector3.new(-1.2, 0, 0), Vector3.new(0, 0, 1.2), Vector3.new(0, 0, -1.2) } do
				local hit = workspace:Raycast(cf.Position + o + Vector3.new(0, 40, 0), Vector3.new(0, -120, 0), rp)
				hs[i] = hit and hit.Position.Y
			end
			if hs[1] then -- centre on the ground, tilted to the slope (no floating downhill edge, no buried centre)
				local gx = (hs[2] and hs[3]) and (hs[2] - hs[3]) / 2.4 or 0
				local gz = (hs[4] and hs[5]) and (hs[4] - hs[5]) / 2.4 or 0
				local up = Vector3.new(-gx, 1, -gz).Unit
				local rot = CFrame.fromRotationBetweenVectors(Vector3.yAxis, up) * cf.Rotation
				m:PivotTo(CFrame.new(cf.Position.X, hs[1] - 0.2, cf.Position.Z) * rot)
			end
		elseif m:IsA("Model") and (string.match(m.Name, "^PineCard") or string.match(m.Name, "^DeadTree")) then
			-- upright cards/trunks: drop to the LOWEST ground under the footprint so no base floats over falling terrain
			local cf = m:GetPivot()
			local low
			for _, o in { Vector3.zero, Vector3.new(2, 0, 0), Vector3.new(-2, 0, 0), Vector3.new(0, 0, 2), Vector3.new(0, 0, -2) } do
				local hit = workspace:Raycast(cf.Position + o + Vector3.new(0, 40, 0), Vector3.new(0, -120, 0), rp)
				if hit and (not low or hit.Position.Y < low) then low = hit.Position.Y end
			end
			if low and low - 0.3 < cf.Position.Y then
				m:PivotTo(CFrame.new(0, low - 0.3 - cf.Position.Y, 0) * cf)
			end
		end
	end
	LookLibrary.apply(level, "LastStop") -- the shared look library: textured surfaces map-wide (dawn-build look.md)
	workspace:SetAttribute("Power", false)
	return "Level1 v2: " .. #level:GetDescendants() .. " instances"
end

return Build
