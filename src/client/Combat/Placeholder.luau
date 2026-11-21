-- Block-out viewmodel parts in the same shape as the ReplicatedStorage.Models contract.
-- Gun space: grip at the origin, barrel along -Z, up +Y.
local Placeholder = {}

local DARK = Color3.fromRGB(38, 38, 40)
local STEEL = Color3.fromRGB(62, 63, 66)
local SLEEVE = Color3.fromRGB(58, 61, 54)
local GLOVE = Color3.fromRGB(30, 30, 32)
local RAKE = CFrame.Angles(math.rad(-14), 0, 0)

local function part(parent, name, size, cf, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function attach(p, name, world)
	local a = Instance.new("Attachment")
	a.Name = name
	a.CFrame = p.CFrame:ToObjectSpace(world)
	a.Parent = p
	return a
end

function Placeholder.Pistol()
	local m = Instance.new("Model")
	m.Name = "Pistol"
	local handle = part(m, "Handle", Vector3.new(0.17, 0.2, 0.8), CFrame.new(0, 0.26, -0.2), DARK)
	attach(handle, "Grip", CFrame.identity)
	part(handle, "Butt", Vector3.new(0.16, 0.46, 0.24), CFrame.new(0, -0.02, 0.06) * RAKE, DARK)
	part(handle, "Guard", Vector3.new(0.06, 0.04, 0.26), CFrame.new(0, 0.07, -0.19), DARK)
	part(handle, "GuardFront", Vector3.new(0.06, 0.14, 0.04), CFrame.new(0, 0.12, -0.31), DARK)
	part(m, "Mag", Vector3.new(0.12, 0.46, 0.17), CFrame.new(0, -0.07, 0.07) * RAKE, Color3.fromRGB(26, 26, 28))
	local slide = part(m, "Slide", Vector3.new(0.19, 0.16, 0.86), CFrame.new(0, 0.43, -0.22), STEEL)
	part(slide, "RearSight", Vector3.new(0.08, 0.05, 0.05), CFrame.new(0, 0.53, 0.16), STEEL)
	part(slide, "FrontSight", Vector3.new(0.04, 0.05, 0.04), CFrame.new(0, 0.53, -0.6), STEEL)
	attach(slide, "Muzzle", CFrame.new(0, 0.42, -0.67))
	m.PrimaryPart = handle
	return m
end

function Placeholder.Knife()
	local m = Instance.new("Model")
	m.Name = "Knife"
	local handle = part(m, "Handle", Vector3.new(0.11, 0.13, 0.42), CFrame.new(0, 0, -0.02), DARK)
	attach(handle, "Grip", CFrame.identity)
	part(handle, "Guard", Vector3.new(0.08, 0.22, 0.04), CFrame.new(0, 0.02, -0.25), STEEL)
	local blade = part(m, "Blade", Vector3.new(0.03, 0.15, 0.62), CFrame.new(0, 0.03, -0.58), Color3.fromRGB(176, 178, 182), Enum.Material.Metal)
	attach(blade, "Tip", CFrame.new(0, 0.03, -0.89))
	m.PrimaryPart = handle
	return m
end

-- Any long gun until its kit model lands: receiver, barrel, stock, mag, handguard with LeftGrip.
function Placeholder.Long(name)
	local m = Instance.new("Model")
	m.Name = name
	local handle = part(m, "Handle", Vector3.new(0.1, 0.14, 0.9), CFrame.new(0, 0.16, -0.25), DARK)
	attach(handle, "Grip", CFrame.identity)
	part(handle, "GripBody", Vector3.new(0.09, 0.28, 0.12), RAKE, DARK)
	part(handle, "Barrel", Vector3.new(0.05, 0.05, 0.6), CFrame.new(0, 0.18, -0.95), STEEL)
	part(handle, "Stock", Vector3.new(0.08, 0.2, 0.45), CFrame.new(0, 0.1, 0.4), DARK)
	part(handle, "RearSight", Vector3.new(0.04, 0.05, 0.04), CFrame.new(0, 0.26, 0.1), STEEL)
	part(handle, "FrontSight", Vector3.new(0.016, 0.05, 0.02), CFrame.new(0, 0.24, -1.15), STEEL)
	part(m, "Mag", Vector3.new(0.07, 0.3, 0.12), CFrame.new(0, -0.05, -0.25), STEEL)
	attach(handle, "LeftGrip", CFrame.new(0, 0.06, -0.6))
	attach(handle, "Muzzle", CFrame.new(0, 0.18, -1.25))
	m.PrimaryPart = handle
	return m
end

-- Arms rest pose = two-handed pistol grip; RightGrip sits at the gun grip (origin).
function Placeholder.Arms()
	local m = Instance.new("Model")
	m.Name = "Arms"
	local root = part(m, "Root", Vector3.one * 0.2, CFrame.identity, DARK)
	root.Transparency = 1

	local function arm(name, elbow, hand)
		local dir = (hand - elbow).Unit
		local fore = part(m, name, Vector3.new(0.3, 0.3, 1.5), CFrame.lookAt(hand - dir * 0.8, hand), SLEEVE, Enum.Material.Fabric)
		part(fore, name:gsub("Arm", "Hand"), Vector3.new(0.25, 0.28, 0.32), CFrame.lookAt(hand, hand + dir), GLOVE)
		return fore
	end

	local rightArm = arm("RightArm", Vector3.new(0.2, -0.5, 0.9), Vector3.new(0.03, -0.06, 0.03))
	local leftArm = arm("LeftArm", Vector3.new(-0.55, -0.55, 0.75), Vector3.new(-0.11, -0.14, -0.02))
	attach(rightArm, "RightGrip", CFrame.identity)
	attach(leftArm, "LeftGrip", CFrame.new(-0.11, -0.14, -0.02))
	m.PrimaryPart = root
	return m
end

return Placeholder
