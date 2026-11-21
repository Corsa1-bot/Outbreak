-- ReplicatedStorage.Models.Drops: one small model per drop (Boost<Id> per boost stat, <Id> per power-up).
-- Hand-authored primitive kits in the map props style; Neon accents + a light so they read at distance.
-- Parts named "Glow" (and the light/sparkles) take the drop's rarity colour when it spawns (Services/Drops).
-- Main calls ensure() at boot; it rebuilds when VERSION changes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VERSION = "drops-4"

local C = {
	Steel = Color3.fromRGB(70, 74, 80),
	SteelDark = Color3.fromRGB(38, 40, 44),
	Brass = Color3.fromRGB(196, 150, 62),
	Olive = Color3.fromRGB(78, 88, 52),
	Bone = Color3.fromRGB(190, 182, 160), -- brighter blows out under the shop tubes
	Ink = Color3.fromRGB(16, 16, 18),
	Wood = Color3.fromRGB(128, 92, 58),
	Cash = Color3.fromRGB(96, 150, 84),
	CashDark = Color3.fromRGB(58, 104, 56),
	Paper = Color3.fromRGB(232, 222, 196),
	Red = Color3.fromRGB(190, 40, 34),
	Glow = Color3.new(1, 1, 1), -- tinted per drop
}
local MAT = {
	Steel = Enum.Material.Metal, SteelDark = Enum.Material.Metal, Brass = Enum.Material.Metal,
	Wood = Enum.Material.Wood, Glow = Enum.Material.Neon, Cash = Enum.Material.Fabric, CashDark = Enum.Material.Fabric,
}

-- { name, shape, size, pos, rotDeg?, colour }
local function P(name, shape, size, pos, rot, colour)
	return { name, shape, size, pos, rot or Vector3.zero, colour }
end
local V = Vector3.new

-- The boost canister: a squat steel case with a glowing window band; the emblem sits on both faces.
local function canister(emblem)
	local parts = {
		P("Case", "Block", V(1.3, 1.3, 1.1), V(0, 0, 0), nil, "Steel"),
		P("CapTop", "Block", V(1.42, 0.16, 1.22), V(0, 0.7, 0), nil, "SteelDark"),
		P("CapBottom", "Block", V(1.42, 0.16, 1.22), V(0, -0.7, 0), nil, "SteelDark"),
		P("Glow", "Block", V(1.34, 0.12, 1.14), V(0, 0.42, 0), nil, "Glow"),
		P("Glow", "Block", V(1.34, 0.12, 1.14), V(0, -0.42, 0), nil, "Glow"),
		P("Bolt", "Cylinder", V(0.08, 0.14, 0.14), V(0.6, 0.6, 0.52), V(0, 90, 0), "Brass"),
		P("Bolt", "Cylinder", V(0.08, 0.14, 0.14), V(-0.6, 0.6, 0.52), V(0, 90, 0), "Brass"),
		P("Bolt", "Cylinder", V(0.08, 0.14, 0.14), V(0.6, -0.6, 0.52), V(0, 90, 0), "Brass"),
		P("Bolt", "Cylinder", V(0.08, 0.14, 0.14), V(-0.6, -0.6, 0.52), V(0, 90, 0), "Brass"),
		P("Plate", "Block", V(0.9, 0.62, 0.04), V(0, 0, 0.57), nil, "Ink"),
		P("Plate", "Block", V(0.9, 0.62, 0.04), V(0, 0, -0.57), nil, "Ink"),
	}
	for _, e in emblem do
		local name, shape, size, pos, rot = e[1], e[2], e[3], e[4], e[5]
		table.insert(parts, P(name, shape, size, pos + V(0, 0, 0.6), rot, "Glow"))
		table.insert(parts, P(name, shape, size, V(-pos.X, pos.Y, -0.6 - pos.Z), rot and V(rot.X, -rot.Y, -rot.Z), "Glow"))
	end
	return parts
end

local EMBLEM = {
	Speed = { -- two chevrons
		P("Chev", "Block", V(0.32, 0.08, 0.03), V(-0.12, 0.09, 0), V(0, 0, -40)),
		P("Chev", "Block", V(0.32, 0.08, 0.03), V(-0.12, -0.09, 0), V(0, 0, 40)),
		P("Chev", "Block", V(0.32, 0.08, 0.03), V(0.14, 0.09, 0), V(0, 0, -40)),
		P("Chev", "Block", V(0.32, 0.08, 0.03), V(0.14, -0.09, 0), V(0, 0, 40)),
	},
	Reload = { -- magazine
		P("Mag", "Block", V(0.2, 0.42, 0.03), V(0, -0.02, 0), V(0, 0, -10)),
		P("MagBase", "Block", V(0.26, 0.07, 0.03), V(0.03, -0.24, 0), V(0, 0, -10)),
	},
	Health = { -- cross
		P("Cross", "Block", V(0.46, 0.14, 0.03), V(0, 0, 0)),
		P("Cross", "Block", V(0.14, 0.46, 0.03), V(0, 0, 0)),
	},
	Damage = { -- round
		P("Shell", "Block", V(0.14, 0.32, 0.03), V(0, -0.06, 0)),
		P("Tip", "Ball", V(0.14, 0.14, 0.03), V(0, 0.12, 0)),
		P("Rim", "Block", V(0.18, 0.04, 0.03), V(0, -0.23, 0)),
	},
	Points = { -- coin with a slot
		P("Coin", "Cylinder", V(0.03, 0.42, 0.42), V(0, 0, 0), V(0, 90, 0)),
	},
	FireRate = { -- three rounds
		P("Shell", "Block", V(0.09, 0.3, 0.03), V(-0.16, -0.02, 0)),
		P("Shell", "Block", V(0.09, 0.3, 0.03), V(0, -0.02, 0)),
		P("Shell", "Block", V(0.09, 0.3, 0.03), V(0.16, -0.02, 0)),
	},
	Accuracy = { -- crosshair
		P("Hair", "Block", V(0.06, 0.16, 0.03), V(0, 0.17, 0)),
		P("Hair", "Block", V(0.06, 0.16, 0.03), V(0, -0.17, 0)),
		P("Hair", "Block", V(0.16, 0.06, 0.03), V(0.17, 0, 0)),
		P("Hair", "Block", V(0.16, 0.06, 0.03), V(-0.17, 0, 0)),
		P("Dot", "Block", V(0.07, 0.07, 0.03), V(0, 0, 0)),
	},
	Armor = { -- shield
		P("Shield", "Block", V(0.36, 0.28, 0.03), V(0, 0.06, 0)),
		P("Point", "Block", V(0.26, 0.26, 0.03), V(0, -0.1, 0), V(0, 0, 45)),
	},
	Blade = { -- knife
		P("Blade", "Block", V(0.1, 0.36, 0.03), V(0.03, 0.08, 0), V(0, 0, -30)),
		P("Guard", "Block", V(0.2, 0.05, 0.03), V(-0.06, -0.09, 0), V(0, 0, -30)),
		P("Grip", "Block", V(0.07, 0.15, 0.03), V(-0.12, -0.18, 0), V(0, 0, -30)),
	},
}

local MODELS = {}
for id, emblem in EMBLEM do
	MODELS["Boost" .. id] = canister(emblem)
end

MODELS.FullLoad = { -- ammo can with rounds on top
	P("Can", "Block", V(1.5, 0.9, 0.8), V(0, -0.2, 0), nil, "Olive"),
	P("Lid", "Block", V(1.56, 0.12, 0.86), V(0, 0.3, 0), nil, "Olive"),
	P("Handle", "Block", V(0.6, 0.08, 0.12), V(0, 0.42, 0), nil, "SteelDark"),
	P("Latch", "Block", V(0.2, 0.3, 0.06), V(-0.55, 0.12, 0.42), nil, "SteelDark"),
	P("Glow", "Block", V(1.0, 0.1, 0.02), V(0, -0.2, 0.41), nil, "Glow"),
	P("Glow", "Block", V(1.0, 0.1, 0.02), V(0, -0.2, -0.41), nil, "Glow"),
	P("Round", "Cylinder", V(0.42, 0.13, 0.13), V(-0.3, 0.62, 0), V(0, 0, 90), "Brass"),
	P("Round", "Cylinder", V(0.42, 0.13, 0.13), V(0, 0.62, 0), V(0, 0, 90), "Brass"),
	P("Round", "Cylinder", V(0.42, 0.13, 0.13), V(0.3, 0.62, 0), V(0, 0, 90), "Brass"),
	P("Tip", "Ball", V(0.13, 0.13, 0.13), V(-0.3, 0.85, 0), nil, "SteelDark"),
	P("Tip", "Ball", V(0.13, 0.13, 0.13), V(0, 0.85, 0), nil, "SteelDark"),
	P("Tip", "Ball", V(0.13, 0.13, 0.13), V(0.3, 0.85, 0), nil, "SteelDark"),
}
MODELS.OneShot = { -- skull with glowing eyes
	P("Skull", "Ball", V(1.2, 1.15, 1.2), V(0, 0.15, 0), nil, "Bone"),
	P("Jaw", "Block", V(0.7, 0.36, 0.6), V(0, -0.45, 0.22), nil, "Bone"),
	P("Cheek", "Block", V(0.9, 0.3, 0.7), V(0, -0.2, 0.15), nil, "Bone"),
	P("Glow", "Ball", V(0.3, 0.3, 0.1), V(-0.24, 0.1, 0.56), nil, "Glow"),
	P("Glow", "Ball", V(0.3, 0.3, 0.1), V(0.24, 0.1, 0.56), nil, "Glow"),
	P("Nose", "Block", V(0.12, 0.16, 0.06), V(0, -0.12, 0.6), V(0, 0, 45), "Ink"),
	P("Teeth", "Block", V(0.5, 0.06, 0.04), V(0, -0.45, 0.53), nil, "Ink"),
}
MODELS.BlastWave = { -- round bomb with fins and a lit fuse
	P("Body", "Ball", V(1.15, 1.15, 1.15), V(0, -0.05, 0), nil, "SteelDark"),
	P("Glow", "Cylinder", V(0.12, 1.2, 1.2), V(0, -0.05, 0), V(0, 0, 90), "Glow"),
	P("Neck", "Cylinder", V(0.22, 0.36, 0.36), V(0, 0.58, 0), V(0, 0, 90), "Steel"),
	P("Fuse", "Cylinder", V(0.32, 0.06, 0.06), V(0.08, 0.82, 0), V(0, 0, 70), "Wood"),
	P("Spark", "Ball", V(0.16, 0.16, 0.16), V(0.15, 0.97, 0), nil, "Glow"),
	P("Fin", "Block", V(0.06, 0.4, 0.5), V(0, -0.65, 0), nil, "Steel"),
	P("Fin", "Block", V(0.5, 0.4, 0.06), V(0, -0.65, 0), nil, "Steel"),
}
MODELS.Clearance = { -- price tag on a string
	P("Tag", "Block", V(1.0, 1.3, 0.08), V(0, -0.1, 0), nil, "Paper"),
	P("TagTop", "Block", V(0.71, 0.71, 0.08), V(0, 0.55, 0), V(0, 0, 45), "Paper"),
	P("Hole", "Cylinder", V(0.1, 0.16, 0.16), V(0, 0.65, 0), V(0, 90, 0), "Ink"),
	P("Glow", "Block", V(0.84, 0.1, 0.1), V(0, 0.2, 0), nil, "Glow"),
	P("Glow", "Block", V(0.84, 0.1, 0.1), V(0, -0.6, 0), nil, "Glow"),
	P("Slash", "Block", V(0.08, 0.6, 0.1), V(0, -0.2, 0), V(0, 0, -35), "Red"), -- the "%" mark
	P("Dot", "Ball", V(0.14, 0.14, 0.1), V(-0.18, -0.02, 0), nil, "Red"),
	P("Dot", "Ball", V(0.14, 0.14, 0.1), V(0.18, -0.38, 0), nil, "Red"),
	P("String", "Block", V(0.03, 0.4, 0.03), V(0, 0.95, 0), V(0, 0, 15), "Ink"),
}
MODELS.DoubleTake = { -- two coins leaning together
	P("Coin", "Cylinder", V(0.16, 1.0, 1.0), V(-0.22, 0, 0), V(0, 90, 15), "Brass"),
	P("Coin", "Cylinder", V(0.16, 1.0, 1.0), V(0.22, 0.05, -0.1), V(0, 90, -15), "Brass"),
	P("Glow", "Cylinder", V(0.18, 0.72, 0.72), V(-0.22, 0, 0.02), V(0, 90, 15), "Glow"),
	P("Glow", "Cylinder", V(0.18, 0.72, 0.72), V(0.22, 0.05, -0.08), V(0, 90, -15), "Glow"),
}
MODELS.BoardUp = { -- hammer over a plank
	P("Plank", "Block", V(1.6, 0.36, 0.14), V(0, -0.2, 0), V(0, 0, 12), "Wood"),
	P("Nail", "Cylinder", V(0.2, 0.06, 0.06), V(-0.55, -0.32, 0.1), V(0, 90, 0), "Steel"),
	P("Nail", "Cylinder", V(0.2, 0.06, 0.06), V(0.55, -0.08, 0.1), V(0, 90, 0), "Steel"),
	P("Shaft", "Block", V(0.14, 1.3, 0.14), V(0.05, 0.15, 0.18), V(0, 0, -30), "Wood"),
	P("Head", "Block", V(0.62, 0.22, 0.22), V(0.38, 0.72, 0.18), V(0, 0, -30), "SteelDark"),
	P("Glow", "Block", V(0.16, 0.36, 0.16), V(0.05, 0.15, 0.18), V(0, 0, -30), "Glow"),
}
MODELS.CashDrop = { -- banded stack of bills
	P("Stack", "Block", V(1.3, 0.5, 0.7), V(0, 0, 0), nil, "Cash"),
	P("Edge", "Block", V(1.32, 0.04, 0.72), V(0, 0.12, 0), nil, "CashDark"),
	P("Edge", "Block", V(1.32, 0.04, 0.72), V(0, -0.12, 0), nil, "CashDark"),
	P("Glow", "Block", V(0.24, 0.54, 0.74), V(0, 0, 0), nil, "Glow"),
	P("Bill", "Block", V(1.3, 0.04, 0.7), V(0.12, 0.3, 0.05), V(0, 14, 0), "Cash"),
	P("Bill", "Block", V(1.3, 0.04, 0.7), V(-0.08, 0.35, -0.04), V(0, -9, 0), "Cash"),
}

local function makePart(e, base: CFrame)
	local name, shape, size, pos, rot, colour = table.unpack(e)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape == "Ball" and Enum.PartType.Ball or shape == "Cylinder" and Enum.PartType.Cylinder or Enum.PartType.Block
	if shape == "Ball" and not (size.X == size.Y and size.Y == size.Z) then
		p.Shape = Enum.PartType.Block
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	elseif shape == "Cylinder" and size.Y ~= size.Z then
		p.Shape = Enum.PartType.Block
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Cylinder
		mesh.Parent = p
	end
	p.Size = size
	p.CFrame = base * CFrame.new(pos) * CFrame.Angles(math.rad(rot.X), math.rad(rot.Y), math.rad(rot.Z))
	p.Color = C[colour]
	p.Material = MAT[colour] or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	return p
end

local function build(name: string, parts)
	local model = Instance.new("Model")
	model.Name = name
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- arrives whole, so the client can animate it
	local core = Instance.new("Part")
	core.Name = "Core"
	core.Size = V(0.2, 0.2, 0.2)
	core.Transparency = 1
	core.Anchored, core.CanCollide, core.CanQuery, core.CanTouch = true, false, false, false
	core.Parent = model
	model.PrimaryPart = core
	for _, e in parts do
		makePart(e, CFrame.identity).Parent = model
	end
	local light = Instance.new("PointLight")
	light.Name = "Glow"
	light.Range = 9
	light.Brightness = 1.6
	light.Shadows = false
	light.Parent = core
	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Name = "Sparkles"
	sparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkles.Rate = 6
	sparkles.Lifetime = NumberRange.new(0.8, 1.4)
	sparkles.Speed = NumberRange.new(0.6, 1.2)
	sparkles.SpreadAngle = Vector2.new(180, 180)
	sparkles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.18), NumberSequenceKeypoint.new(1, 0) })
	sparkles.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	sparkles.LightEmission = 1
	sparkles.Acceleration = V(0, 1.5, 0)
	sparkles.Parent = core
	return model
end

local BuildDrops = {}

function BuildDrops.build()
	local models = ReplicatedStorage:FindFirstChild("Models") or Instance.new("Folder")
	models.Name = "Models"
	models.Parent = ReplicatedStorage
	local old = models:FindFirstChild("Drops")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Drops"
	folder:SetAttribute("Version", VERSION)
	for name, parts in MODELS do
		build(name, parts).Parent = folder
	end
	folder.Parent = models
end

function BuildDrops.ensure()
	local models = ReplicatedStorage:FindFirstChild("Models")
	local drops = models and models:FindFirstChild("Drops")
	if not drops or drops:GetAttribute("Version") ~= VERSION then
		BuildDrops.build()
	end
end

return BuildDrops
