-- Edit-time builder (never required at runtime): ReplicatedStorage.Models from the Claude Design kit.
-- Regenerate ModelKit: node tools/design/kit_to_parts.mjs assets/design/OutbreakModels/outbreak-kit.js > src/server/Build/ModelKit.luau
-- Run in Studio (Edit): require(game.ServerScriptService.Server.Build.BuildModels).build()
-- Main calls ensure() at boot, which rebuilds only when the kit version changed.
-- Weapons/Arms: primitive parts in gun space. Zombies: an R15 Motor6D rig with the kit's parts welded onto
-- each (invisible) body part, fitted to that part's size, so limbs still animate and come off.
local Kit = require(script.Parent.ModelKit)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MAT = {
	Skin = Enum.Material.SmoothPlastic, SkinDark = Enum.Material.SmoothPlastic, Flesh = Enum.Material.SmoothPlastic,
	Blood = Enum.Material.SmoothPlastic, Bone = Enum.Material.SmoothPlastic, Teeth = Enum.Material.SmoothPlastic,
	Eye = Enum.Material.Neon, Hair = Enum.Material.Fabric, Cloth = Enum.Material.Fabric, ClothDark = Enum.Material.Fabric,
	Denim = Enum.Material.Fabric, Leather = Enum.Material.Leather, Steel = Enum.Material.Metal, SteelDark = Enum.Material.Metal,
	Polymer = Enum.Material.SmoothPlastic, Wood = Enum.Material.Wood, Glass = Enum.Material.Glass, Sleeve = Enum.Material.Fabric, Glove = Enum.Material.Leather,
}
-- The kit's default grey-green reads yellow under the room's warm lamps; re-tune just those hexes
-- (variants that set their own skin colours keep them).
local building = "" -- asset being built (some tints don't apply to every asset)
local KEEP_STEEL = { Knife = true } -- the knife's honed edge should stay bright steel

local TINT = {
	["6c7862"] = Color3.fromRGB(86, 100, 92),
	["485241"] = Color3.fromRGB(58, 70, 64),
	["69665a"] = Color3.fromRGB(82, 80, 74),
	["7b7e81"] = Color3.fromRGB(66, 68, 72), -- Steel: gunmetal, the lamp turns raw steel near-white
}
local OWNER = { Muzzle = "Slide", Tip = "Blade", RightGrip = "RightArm", LeftGrip = "LeftArm", Grip = "Handle" }
local BODY = {
	Walker = { 1, 1, 1 },
	Runner = { 1.05, 0.8, 0.85 },
	Brute = { 1.3, 1.45, 1.3 },
}

local function axisScale(d: Vector3, s: Vector3): number
	return math.abs(d.X) * s.X + math.abs(d.Y) * s.Y + math.abs(d.Z) * s.Z
end

local function makePart(e, parent: Instance, base: CFrame, scale: Vector3?)
	local c = e.cf
	local cf = CFrame.new(c[1], c[2], c[3], c[4], c[5], c[6], c[7])
	local size = Vector3.new(e.size[1], e.size[2], e.size[3])
	if scale then
		local r = cf.Rotation
		size = Vector3.new(size.X * axisScale(r.RightVector, scale), size.Y * axisScale(r.UpVector, scale), size.Z * axisScale(r.LookVector, scale))
		cf = r + cf.Position * scale
	end
	local p = Instance.new("Part")
	p.Name = e.name
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	local uniform = math.abs(size.Y - size.Z) < 0.01 and (e.shape == "Cylinder" or math.abs(size.X - size.Y) < 0.01)
	if e.shape ~= "Block" and uniform then
		p.Shape = Enum.PartType[e.shape]
	elseif e.shape ~= "Block" then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = e.shape == "Ball" and Enum.MeshType.Sphere or Enum.MeshType.Cylinder
		mesh.Parent = p
	end
	p.Size = size
	p.CFrame = base * cf
	local tint = TINT[e.color]
	if e.color == "7b7e81" and KEEP_STEEL[building] then
		tint = nil
	end
	p.Color = tint or Color3.fromHex(e.color)
	p.Material = e.glow and Enum.Material.Neon or MAT[e.slot] or Enum.Material.SmoothPlastic
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	if e.slot == "Glass" then
		p.Transparency = 0.45
	end
	p.Parent = parent
	return p
end

local function biggestFirst(parts)
	table.sort(parts, function(a, b)
		return a.size[1] * a.size[2] * a.size[3] > b.size[1] * b.size[2] * b.size[3]
	end)
	return parts
end

local function attach(part: BasePart, name: string, pos)
	local a = Instance.new("Attachment")
	a.Name = name
	a.CFrame = part.CFrame:ToObjectSpace(CFrame.new(pos[1], pos[2], pos[3]))
	a.Parent = part
end

local function buildProp(name: string, groups)
	building = name
	local model = Instance.new("Model")
	model.Name = name
	local mains, markers = {}, {}
	for _, g in groups do
		if g.marker then
			table.insert(markers, { name = g.group, pos = g.marker })
		elseif #g.parts > 0 then
			local list = biggestFirst(g.parts)
			local main = makePart(list[1], model, CFrame.identity)
			main.Name = g.group
			for i = 2, #list do
				makePart(list[i], main, CFrame.identity)
			end
			mains[g.group] = main
			if g.group == "RightFist" then -- hidden until the knife is out (lane B toggles it)
				main.Transparency = 1
				for _, d in main:GetDescendants() do
					if d:IsA("BasePart") then
						d.Transparency = 1
					end
				end
			end
			for _, m in g.markers do
				table.insert(markers, { name = m.name, pos = m.pos, owner = g.group })
			end
		end
	end
	local primary = mains.Handle or mains.Root or model:FindFirstChildWhichIsA("BasePart")
	for _, m in markers do
		attach(mains[OWNER[m.name] or ""] or mains[m.owner or ""] or primary, m.name, m.pos)
	end
	if mains.Root then
		mains.Root.Transparency = 1
	end
	model.PrimaryPart = primary
	return model
end

local function toMotors(model: Model)
	for _, c in model:GetDescendants() do
		if c:IsA("AnimationConstraint") then
			local a0, a1 = c.Attachment0, c.Attachment1
			local motor = Instance.new("Motor6D")
			motor.Name = c.Name
			motor.Part0, motor.Part1 = a0.Parent, a1.Parent
			motor.C0, motor.C1 = a0.CFrame, a1.CFrame
			motor.Parent = a1.Parent
		end
	end
	for _, c in model:GetDescendants() do
		if c:IsA("AnimationConstraint") or c:IsA("BallSocketConstraint") or c:IsA("BaseScript") or c:IsA("WrapTarget") then
			c:Destroy()
		end
	end
end

local function buildZombie(name: string, groups)
	local b = BODY[name]
	local desc = Instance.new("HumanoidDescription")
	desc.HeightScale, desc.WidthScale, desc.DepthScale = b[1], b[2], b[3]
	desc.BodyTypeScale, desc.ProportionScale = 0, 0
	local rig = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	toMotors(rig)
	local face = rig.Head:FindFirstChildOfClass("Decal")
	if face then
		face:Destroy()
	end
	for _, g in groups do
		local body = rig:FindFirstChild(g.group)
		if body and g.parts then
			local scale = body.Size / Vector3.new(g.bounds[1], g.bounds[2], g.bounds[3])
			for _, e in g.parts do
				local p = makePart(e, body, body.CFrame, scale)
				local weld = Instance.new("WeldConstraint")
				weld.Part0, weld.Part1 = body, p
				weld.Parent = p
			end
			body.Transparency = 1
		end
	end
	rig.Name = name
	return rig
end

local Build = {}

function Build.build()
	local models = ReplicatedStorage:FindFirstChild("Models") or Instance.new("Folder")
	models.Name = "Models"
	models:ClearAllChildren()
	local weapons = Instance.new("Folder")
	weapons.Name = "Weapons"
	weapons.Parent = models
	local zombies = Instance.new("Folder")
	zombies.Name = "Zombies"
	zombies.Parent = models

	for name, groups in Kit.Assets do
		local kind = name:match("^%a+")
		if kind == "Walker" then
			-- Walker variants live in a folder; Rig picks one at random per spawn
			local folder = zombies:FindFirstChild("Walker") or Instance.new("Folder")
			folder.Name = "Walker"
			folder.Parent = zombies
			local model = buildZombie(kind, groups)
			model.Name = name == "Walker" and "Walker1" or name
			model.Parent = folder
		elseif BODY[kind] then
			buildZombie(kind, groups).Parent = zombies
		elseif name == "Arms" then
			buildProp(name, groups).Parent = models
		else
			buildProp(name, groups).Parent = weapons
		end
	end
	models:SetAttribute("Kit", Kit.Version)
	models.Parent = ReplicatedStorage
	return "built " .. #models:GetDescendants()
end

function Build.ensure()
	local models = ReplicatedStorage:FindFirstChild("Models")
	if not models or models:GetAttribute("Kit") ~= Kit.Version then
		print("[Outbreak] building Models from kit", Kit.Version, Build.build())
	end
end

return Build
