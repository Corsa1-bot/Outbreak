-- Edit-time builder: Workspace.Map.StarterRoom from the Blender box dump.
-- Run via tools/blender/build_room.py (fills BOXES) then execute_luau in Edit.
local BOXES = {} --BOXES

local LOOK = {
	Floor = { Enum.Material.Concrete, Color3.fromRGB(58, 55, 50) },
	Ceiling = { Enum.Material.Concrete, Color3.fromRGB(46, 44, 41) },
	Plaster = { Enum.Material.Plaster, Color3.fromRGB(92, 88, 78) },
	Wood = { Enum.Material.Wood, Color3.fromRGB(64, 52, 42) },
	DoorMetal = { Enum.Material.CorrodedMetal, Color3.fromRGB(62, 60, 56) },
	Crate = { Enum.Material.WoodPlanks, Color3.fromRGB(88, 68, 46) },
	Lamp = { Enum.Material.Neon, Color3.fromRGB(150, 126, 96) },
	Dirt = { Enum.Material.Ground, Color3.fromRGB(50, 44, 36) },
	Roof = { Enum.Material.Slate, Color3.fromRGB(40, 40, 42) },
	Fence = { Enum.Material.WoodPlanks, Color3.fromRGB(55, 45, 35) },
}

-- name, centre on the wall, outward direction
local WINDOWS = {
	{ "Window1", Vector3.new(-10, 0, -20.5), Vector3.new(0, 0, -1) },
	{ "Window2", Vector3.new(10, 0, -20.5), Vector3.new(0, 0, -1) },
	{ "Window3", Vector3.new(24.5, 0, 0), Vector3.new(1, 0, 0) },
	{ "Window4", Vector3.new(-24.5, 0, 0), Vector3.new(-1, 0, 0) },
}
local SILL, TOP = 3, 9

local function part(name, parent, size, cf, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props or {} do
		p[k] = v
	end
	p.Parent = parent
	return p
end

local map = workspace:FindFirstChild("Map") or Instance.new("Folder")
map.Name = "Map"
map.Parent = workspace
local old = map:FindFirstChild("StarterRoom")
if old then
	old:Destroy()
end
for _, n in { "Baseplate", "SpawnLocation" } do
	if workspace:FindFirstChild(n) then
		workspace[n]:Destroy()
	end
end

local room = Instance.new("Model")
room.Name = "StarterRoom"
local shell = Instance.new("Folder")
shell.Name = "Shell"
shell.Parent = room

-- Blender (x, y, z up) -> Roblox (x, z, -y)
for _, b in BOXES do
	local mn, mx = b.min, b.max
	local size = Vector3.new(mx[1] - mn[1], mx[3] - mn[3], mx[2] - mn[2])
	local pos = Vector3.new((mn[1] + mx[1]) / 2, (mn[3] + mx[3]) / 2, -(mn[2] + mx[2]) / 2)
	local look = LOOK[b.mat]
	local p = part(b.name, shell, size, CFrame.new(pos), { Material = look[1], Color = look[2] })
	if b.mat == "Lamp" then
		p.CanCollide = false
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 222, 184)
		light.Range = 30
		light.Brightness = 1.4
		light.Shadows = true
		light.Parent = p
	end
end

local windows = Instance.new("Folder")
windows.Name = "Windows"
windows.Parent = room
local spawns = Instance.new("Folder")
spawns.Name = "ZombieSpawns"
spawns.Parent = room

local rng = Random.new(7)
for _, w in WINDOWS do
	local name, centre, out = w[1], w[2], w[3]
	local right = out:Cross(Vector3.yAxis)
	local face = CFrame.lookAt(centre, centre + out) -- LookVector = outward
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = windows

	part("Block", model, Vector3.new(6, TOP - SILL, 1), face + Vector3.new(0, (SILL + TOP) / 2, 0), {
		Transparency = 1, CanQuery = false,
	})
	part("Outside", model, Vector3.one, CFrame.lookAt(centre + out * 3.5 + Vector3.yAxis * 3, centre + Vector3.yAxis * 3), {
		Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false,
	})
	part("Inside", model, Vector3.one, CFrame.lookAt(centre - out * 3.5 + Vector3.yAxis * 3, centre - out * 10 + Vector3.yAxis * 3), {
		Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false,
	})

	local planks = Instance.new("Folder")
	planks.Name = "Planks"
	planks.Parent = model
	for i = 1, 6 do
		local y = SILL + 0.6 + (i - 1) * ((TOP - SILL - 1.2) / 5)
		local roll = math.rad(rng:NextNumber(-14, 14))
		local cf = face * CFrame.new(0, y, -0.85) * CFrame.Angles(0, 0, roll)
		local p = part("Plank" .. i, planks, Vector3.new(7.6, 0.85, 0.3), cf, {
			Material = Enum.Material.WoodPlanks,
			Color = Color3.fromRGB(96 + rng:NextInteger(-10, 10), 74, 50),
			CanCollide = false,
		})
		p:SetAttribute("Home", cf)
	end

	local repair = part("Repair", model, Vector3.new(7, 6, 6), CFrame.new(centre - out * 3 + Vector3.yAxis * 3), {
		Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false,
	})
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Repair"
	prompt.ObjectText = "Window"
	prompt.HoldDuration = 0.75
	prompt.MaxActivationDistance = 7
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.Parent = repair

	for s = -1, 1, 2 do
		local pos = centre + out * 20 + right * 6 * s + Vector3.yAxis * 3
		local sp = part(name .. "_Spawn" .. (s < 0 and "L" or "R"), spawns, Vector3.one, CFrame.lookAt(pos, centre + Vector3.yAxis * 3), {
			Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false,
		})
		sp:SetAttribute("Window", name)
	end
end

part("PlayerSpawn", room, Vector3.new(4, 1, 4), CFrame.lookAt(Vector3.new(0, 3, 12), Vector3.new(0, 3, -20)), {
	Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false,
})

-- safety net: anything that spawns a character without our PLAY flow lands inside the room
local safe = Instance.new("SpawnLocation")
safe.Name = "SafeSpawn"
safe.Anchored, safe.CanCollide, safe.CanQuery, safe.CanTouch = true, false, false, false
safe.Size = Vector3.new(6, 0.2, 6)
safe.CFrame = CFrame.new(0, 0.1, 12)
safe.Transparency = 1
safe.Neutral = true
safe.Duration = 0
safe.Parent = room
for _, d in safe:GetChildren() do
	d:Destroy()
end
room.Parent = map

local zombies = workspace:FindFirstChild("Zombies") or Instance.new("Folder")
zombies.Name = "Zombies"
zombies.Parent = workspace

local L = game.Lighting
L.ClockTime = 18.3
L.Brightness = 1.6
L.Ambient = Color3.fromRGB(46, 44, 48)
L.OutdoorAmbient = Color3.fromRGB(96, 98, 112)
L.EnvironmentDiffuseScale = 0.3
L.EnvironmentSpecularScale = 0.3
L.ExposureCompensation = -0.1
local atmo = L:FindFirstChildOfClass("Atmosphere")
if atmo then
	atmo.Density = 0.42
	atmo.Haze = 2
	atmo.Glare = 0
	atmo.Color = Color3.fromRGB(110, 112, 120)
	atmo.Decay = Color3.fromRGB(60, 60, 66)
end
return #BOXES .. " boxes, room built"
