-- The key-assembly jig (Map 2, PDF page 3 "defend the workbench", BRIEF: "the key-assembly jig on the same bench needs
-- power"): the porter's steel-topped bench against the workshop's west wall beside the Gunsmith (zone 1, open from
-- round 1), a cast-iron jig plate with two vise jaws on top, a pegboard with a few tools, a caged lamp on an arm.
-- Built from Parts at runtime by Services/WardenKey when the place has none, and by BuildBlackwell after UserEdits so a
-- rebuild keeps it. KeyJig.apply(root) alone places it in Edit (idempotent: replaces the old one).
--   KeyJig.FRAME: back-centre on the wall's visible face at floor height, LookVector = the bench front (into the room).
--   Named children the service + client use: Prompt (invisible spot for the ProximityPrompt), Lure (the point zombies
--   walk to and claw at), KeyAt (the key's frame on the jig: X along the key, Z = up), Lamp (bulb, PointLight inside).
local KeyJig = {}

-- free wall run x = -61 (Wall_cellS2_E face), z -28.4..-22.6: shelf PartsShelf_s0 ends z -29.2, the Gunsmith bench
-- starts z -21.75; the zombie window (ZWindow9, x -51..-47 on the south wall) and the hall door (east, z -25..-19) are
-- the two ways in to defend
KeyJig.FRAME = CFrame.lookAt(Vector3.new(-61, 0, -25.5), Vector3.new(-60, 0, -25.5))

local L, D, H = 5.6, 2.4, 3.2 -- bench length (along the wall), depth, top height
local STEEL = Color3.fromRGB(112, 116, 121)
local OAK = Color3.fromRGB(104, 74, 46)
local OAK_DARK = Color3.fromRGB(78, 55, 34)
local IRON = Color3.fromRGB(48, 50, 54)
local PEG = Color3.fromRGB(112, 88, 60)
local RED = Color3.fromRGB(120, 34, 28) -- a painted tool handle (dull, never a blood red streak)
local BRASS = Color3.fromRGB(138, 110, 56)

local function part(m: Model, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, solid: boolean?)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.CanCollide = solid == true
	p.CanQuery = solid == true
	p.CanTouch = false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = m
	return p
end

local function marker(m: Model, name: string, cf: CFrame)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = Vector3.one * 0.4
	p.CFrame = cf
	p.Transparency = 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Parent = m
	return p
end

function KeyJig.build(frame: CFrame?): Model
	local f = frame or KeyJig.FRAME
	local function at(x, y, z)
		return f * CFrame.new(x, y, z)
	end
	local m = Instance.new("Model")
	m.Name = "KeyJig"
	local zc = -0.05 - D / 2 -- bench centre depth (a hair off the wall)
	-- the bench: steel top with a front lip, oak legs, rails, a lower shelf, an apron
	part(m, "Top", Vector3.new(L, 0.2, D), at(0, H - 0.1, zc), STEEL, Enum.Material.DiamondPlate, true)
	part(m, "Lip", Vector3.new(L, 0.28, 0.08), at(0, H - 0.12, zc - D / 2 - 0.04), STEEL, Enum.Material.Metal)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			part(m, "Leg", Vector3.new(0.32, H - 0.2, 0.32), at(sx * (L / 2 - 0.25), (H - 0.2) / 2, zc + sz * (D / 2 - 0.25)), OAK, Enum.Material.Wood, true)
		end
		part(m, "Rail", Vector3.new(0.14, 0.3, D - 0.5), at(sx * (L / 2 - 0.25), 0.55, zc), OAK_DARK, Enum.Material.Wood)
	end
	part(m, "Shelf", Vector3.new(L - 0.5, 0.12, D - 0.5), at(0, 0.72, zc), OAK_DARK, Enum.Material.WoodPlanks)
	part(m, "Apron", Vector3.new(L - 0.64, 0.4, 0.1), at(0, H - 0.4, zc - D / 2 + 0.25), OAK, Enum.Material.Wood)
	-- a few things on the lower shelf: a toolbox, a coil of wire
	part(m, "Toolbox", Vector3.new(1.3, 0.55, 0.6), at(-1.5, 1.06, zc + 0.2), RED, Enum.Material.Metal)
	part(m, "ToolboxLid", Vector3.new(1.32, 0.08, 0.62), at(-1.5, 1.37, zc + 0.2), Color3.fromRGB(96, 30, 26), Enum.Material.Metal)
	local coil = part(m, "Coil", Vector3.new(0.22, 0.6, 0.6), at(1.4, 0.89, zc + 0.15) * CFrame.Angles(0, 0, math.pi / 2), BRASS, Enum.Material.Metal)
	coil.Shape = Enum.PartType.Cylinder
	-- the jig: a cast-iron plate, a centre channel the key lies in, two vise jaws with screw bars
	local plateY = H + 0.09
	part(m, "Plate", Vector3.new(4.9, 0.18, 1.4), at(0, plateY, zc - 0.1), IRON, Enum.Material.Metal)
	part(m, "Channel", Vector3.new(4.4, 0.04, 0.5), at(0, plateY + 0.1, zc - 0.1), Color3.fromRGB(30, 31, 34), Enum.Material.SmoothPlastic)
	for _, x in { -2.3, 2.3 } do
		part(m, "Jaw", Vector3.new(0.34, 0.5, 0.9), at(x, plateY + 0.34, zc - 0.1), IRON, Enum.Material.Metal)
		local screw = part(m, "Screw", Vector3.new(0.6, 0.1, 0.1), at(x + (if x > 0 then 0.45 else -0.45), plateY + 0.42, zc - 0.1), STEEL, Enum.Material.Metal)
		screw.Shape = Enum.PartType.Cylinder
		local bar = part(m, "ScrewBar", Vector3.new(0.07, 0.07, 0.8), at(x + (if x > 0 then 0.75 else -0.75), plateY + 0.42, zc - 0.1), STEEL, Enum.Material.Metal)
		bar.Shape = Enum.PartType.Block
	end
	-- pegboard on the wall with a wrench, a hammer, a coil of solder hanging
	local pegY = H + 1.75
	part(m, "Pegboard", Vector3.new(L, 2.8, 0.08), at(0, pegY, -0.06), PEG, Enum.Material.Wood)
	part(m, "PegFrame", Vector3.new(L + 0.16, 0.12, 0.12), at(0, pegY + 1.44, -0.08), OAK_DARK, Enum.Material.Wood)
	part(m, "PegFrame", Vector3.new(L + 0.16, 0.12, 0.12), at(0, pegY - 1.44, -0.08), OAK_DARK, Enum.Material.Wood)
	part(m, "Wrench", Vector3.new(0.14, 1.3, 0.05), at(-2.1, pegY + 0.2, -0.14) * CFrame.Angles(0, 0, 0.15), STEEL, Enum.Material.Metal)
	part(m, "WrenchJaw", Vector3.new(0.4, 0.22, 0.05), at(-2.2, pegY + 0.85, -0.14) * CFrame.Angles(0, 0, 0.15), STEEL, Enum.Material.Metal)
	part(m, "HammerHandle", Vector3.new(0.12, 1.2, 0.1), at(-1.5, pegY + 0.1, -0.15), OAK, Enum.Material.Wood)
	part(m, "HammerHead", Vector3.new(0.6, 0.2, 0.2), at(-1.5, pegY + 0.75, -0.17), IRON, Enum.Material.Metal)
	local solder = part(m, "Solder", Vector3.new(0.18, 0.55, 0.55), at(2.1, pegY + 0.3, -0.18) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(150, 150, 146), Enum.Material.Metal)
	solder.Shape = Enum.PartType.Cylinder
	-- the caged lamp on an arm over the jig (lit only with power: client World/WardenKey)
	part(m, "LampArm", Vector3.new(0.1, 0.1, 1.3), at(0.4, pegY + 1.2, -0.75), STEEL, Enum.Material.Metal)
	part(m, "LampDrop", Vector3.new(0.08, 0.5, 0.08), at(0.4, pegY + 0.95, -1.4), STEEL, Enum.Material.Metal)
	local shade = part(m, "LampShade", Vector3.new(0.35, 0.7, 0.7), at(0.4, pegY + 0.58, -1.4) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(70, 74, 60), Enum.Material.Metal)
	shade.Shape = Enum.PartType.Cylinder
	local bulb = part(m, "Lamp", Vector3.new(0.26, 0.26, 0.26), at(0.4, pegY + 0.32, -1.4), Color3.fromRGB(60, 54, 44), Enum.Material.Glass)
	bulb.Shape = Enum.PartType.Ball
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Bottom
	light.Angle, light.Range, light.Brightness, light.Shadows = 95, 9, 0, true
	light.Color = Color3.fromRGB(255, 196, 130)
	light.Parent = bulb
	-- service / client points
	marker(m, "Prompt", at(0, H + 0.6, zc - D / 2 - 0.4))
	marker(m, "Lure", at(0, 3, zc - D / 2 - 1.1))
	-- the key lies along the channel, bow at the left jaw, its flat face up (X along the bench, key Y toward the front)
	local keyAt = at(-1.45, plateY + 0.26, zc - 0.1)
	marker(m, "KeyAt", CFrame.fromMatrix(keyAt.Position, f.RightVector, f.LookVector))
	m.PrimaryPart = m:FindFirstChild("Top")
	m.WorldPivot = f
	return m
end

-- Edit / BuildBlackwell: (re)place the jig under root (the map's Structure folder or a folder holding it)
function KeyJig.apply(root: Instance, frame: CFrame?): Model
	local old = root:FindFirstChild("KeyJig")
	if old then
		old:Destroy()
	end
	local m = KeyJig.build(frame)
	m.Parent = root
	return m
end

return KeyJig
