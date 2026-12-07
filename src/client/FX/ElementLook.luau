-- Vault Cell element dressing on a gun (user 2026-12-07: "combine 4's ambient effects but use 3 as well so there's
-- slight layering over in 3d on the gun at edges ... made for every gun and different for each element ... as each
-- upgrade goes there's more of the effect spread across gun"). The pieces are Claude Design kits
-- (assets/design/VaultDress/vault-dress-<el>.js -> Config/DressKit via tools/design/kit_to_parts.mjs), one per gun and
-- element, in the gun kit's own space: groups T1..T3 (what each tier ADDS on the gun) + MagT1..T3 (on the magazine),
-- markers Vapour<n> / Glint<n> for the living effects. The skin stays visible between the pieces (NoSkin on them).
--   ElementLook.apply(model, gun, tier, element, lite?)   tier 0 / nil element = bare. lite = a teammate's held gun
--   (pieces, no particles). Re-apply after Skin.apply / AttachModels: it clears its own folder first.
-- Each piece rides the gun's main part it sits on (Handle / Slide / Bolt / Mag, picked once per gun in the SOURCE model
-- ReplicatedStorage.Models.Weapons.<gun>, which is in kit space), so it follows the slide and drops with the mag.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local okKit, DressKit = pcall(require, ReplicatedStorage.Shared.Config.DressKit)
local Fx = require(script.Parent.Fx)
local Quality = require(script.Parent.Quality)

local ElementLook = {}

local FOLDER = "ElementLook"
local MAINS = { "Handle", "Slide", "Bolt", "Mag" }

-- kit palette slot -> material, transparency, colour (nil = the kit's), reflectance. Ice material: Glass reads black at
-- night (lessons/vfx); a white SmoothPlastic rime read as flat paint strips, pale-blue Ice reads as frost.
local LOOK = {
	Frost = { Enum.Material.Ice, 0.12, Color3.fromRGB(196, 228, 255), 0.15 },
	Ice = { Enum.Material.Ice, 0.35, Color3.fromRGB(120, 196, 255), 0.25 },
	IceDeep = { Enum.Material.Ice, 0.2, Color3.fromRGB(58, 150, 240), 0.3 },
	Glint = { Enum.Material.Neon, 0 },
}

local function keys(...)
	local list = {}
	for i = 1, select("#", ...), 2 do
		table.insert(list, NumberSequenceKeypoint.new((select(i, ...)), (select(i + 1, ...))))
	end
	return NumberSequence.new(list)
end

-- living effects per element, emitted from the kit's markers (viewmodel scale: a pistol is ~0.8 studs long)
local LIVING = {
	Ice = {
		Vapour = Fx.emitter({ Texture = "rbxassetid://13013256540", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
			FlipbookMode = Enum.ParticleFlipbookMode.OneShot, LightEmission = 0.2, LightInfluence = 0.5,
			Color = ColorSequence.new(Color3.fromRGB(220, 242, 255)), Size = keys(0, 0.05, 1, 0.28),
			Transparency = keys(0, 1, 0.2, 0.6, 1, 1), Lifetime = NumberRange.new(0.8, 1.3), Speed = NumberRange.new(0.05, 0.2),
			SpreadAngle = Vector2.new(40, 40), Acceleration = Vector3.new(0, -0.6, 0), Drag = 1, Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-30, 30), EmissionDirection = Enum.NormalId.Bottom }),
		Glint = Fx.emitter({ Texture = "rbxasset://textures/particles/sparkles_main.dds", LightEmission = 1, LightInfluence = 0,
			Color = ColorSequence.new(Color3.fromRGB(235, 248, 255)), Size = keys(0, 0, 0.5, 0.035, 1, 0),
			Lifetime = NumberRange.new(0.25, 0.45), Speed = NumberRange.new(0, 0), LockedToPart = true }),
	},
}
-- per tier: vapour rate per marker, glint rate per marker (v1 1.6 glints at tier III barely read in first person)
local RATE = { { 2, 0.6 }, { 4, 1.4 }, { 7, 2.6 } }
-- a faint cold light from tier II on your own gun (lights the hand + gun: the dress reads at normal FOV), per tier
-- range, brightness; colour per element. Not on teammates' guns (lite).
local GLOW = { Ice = Color3.fromRGB(150, 205, 255) }
local GLOW_TIER = { nil, { 2.5, 0.5 }, { 3.5, 0.9 } }

----------------------------------------------------------------------------------------------------------------------
-- the plan for one gun + element (cached): per piece its owner main part name, its CFrame in that main part's space
-- (source model), size, shape, look; per marker the same
local plans = {}

local function sourceModel(gun: string): Model?
	local models = ReplicatedStorage:FindFirstChild("Models")
	local weapons = models and models:FindFirstChild("Weapons")
	local m = weapons and weapons:FindFirstChild(gun)
	return m and m:IsA("Model") and m or nil
end

local function ownerOf(src: Model, p: BasePart): BasePart?
	local node: Instance? = p
	while node and node.Parent ~= src do
		node = node.Parent
	end
	return node and node:IsA("BasePart") and node or nil
end

-- the main part whose part is nearest to a kit-space point (restricted to `only` when given: the mag pieces)
local function nearestMain(src: Model, at: Vector3, only: string?): BasePart?
	local best, bestD = nil, math.huge
	for _, p in src:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local main = ownerOf(src, p)
			if main and (not only or main.Name == only) then
				local l = p.CFrame:PointToObjectSpace(at)
				local h = p.Size / 2
				local c = Vector3.new(math.clamp(l.X, -h.X, h.X), math.clamp(l.Y, -h.Y, h.Y), math.clamp(l.Z, -h.Z, h.Z))
				local d = (l - c).Magnitude
				if d < bestD then
					best, bestD = main, d
				end
			end
		end
	end
	return best
end

local function plan(gun: string, element: string)
	local key = gun .. "|" .. element
	if plans[key] ~= nil then
		return plans[key]
	end
	local groups = okKit and DressKit.Assets[element .. "Dress_" .. gun]
	local src = sourceModel(gun)
	if not groups or not src then
		plans[key] = false
		return false
	end
	local out = { pieces = {}, markers = {} }
	for _, g in groups do
		local tier = tonumber(g.group:match("T(%d)$"))
		local mag = g.group:match("^Mag") ~= nil
		if g.marker and not tier then -- (an empty T/MagT group comes through as a marker too)
			local kind = g.group:match("^(%a+)%d*")
			local at = Vector3.new(g.marker[1], g.marker[2], g.marker[3])
			local main = nearestMain(src, at, nil)
			if main then
				table.insert(out.markers, { kind = kind, tier = g.tier or 1, main = main.Name,
					rel = main.CFrame:PointToObjectSpace(at) })
			end
		elseif tier and g.parts then
			for _, e in g.parts do
				local c = e.cf
				local cf = CFrame.new(c[1], c[2], c[3], c[4], c[5], c[6], c[7])
				local main = nearestMain(src, cf.Position, mag and "Mag" or nil) or nearestMain(src, cf.Position, nil)
				if main then
					table.insert(out.pieces, { tier = tier, main = main.Name, rel = main.CFrame:ToObjectSpace(cf),
						size = Vector3.new(e.size[1], e.size[2], e.size[3]), shape = e.shape, slot = e.slot,
						color = Color3.fromHex(e.color), name = e.name, srcSize = main.Size })
				end
			end
		end
	end
	plans[key] = out
	return out
end

----------------------------------------------------------------------------------------------------------------------
local live = {} -- model -> { emitters }

local function clear(model: Model)
	local f = model:FindFirstChild(FOLDER)
	if f then
		f:Destroy()
	end
	live[model] = nil
end

local function makePiece(e, main: BasePart, k: number, parent: Instance)
	local p = Instance.new("Part")
	p.Name = e.name
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	local size = e.size * k
	if e.shape == "Cylinder" then
		p.Shape = Enum.PartType.Cylinder
	elseif e.shape == "Ball" then
		if math.abs(size.X - size.Y) < 1e-3 and math.abs(size.Y - size.Z) < 1e-3 then
			p.Shape = Enum.PartType.Ball
		else
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = p
		end
	end
	p.Size = size
	local rel = e.rel
	p.CFrame = main.CFrame * (rel.Rotation + rel.Position * k)
	local look = LOOK[e.slot]
	p.Material = look and look[1] or Enum.Material.SmoothPlastic
	p.Transparency = look and look[2] or 0
	p.Color = look and look[3] or e.color
	p.Reflectance = look and look[4] or 0
	p.Anchored = false
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
	p:SetAttribute("NoSkin", true)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = main, p
	w.Parent = p
	p.Parent = parent
end

function ElementLook.apply(model: Model?, gun: string?, tier: number?, element: string?, lite: boolean?)
	if not model then
		return
	end
	clear(model)
	if not gun or not element or not tier or tier < 1 then
		return
	end
	local pl = plan(gun, element)
	if not pl then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER
	-- the gun's size against its source (a viewmodel may scale it)
	local scale = {}
	for _, name in MAINS do
		local m = model:FindFirstChild(name)
		local s = sourceModel(gun)
		local sm = s and s:FindFirstChild(name)
		if m and m:IsA("BasePart") and sm and sm:IsA("BasePart") then
			scale[name] = { m, m.Size.Magnitude / math.max(sm.Size.Magnitude, 1e-4) }
		end
	end
	for _, e in pl.pieces do
		local s = scale[e.main]
		if e.tier <= tier and s then
			makePiece(e, s[1], s[2], folder)
		end
	end
	folder.Parent = model
	local kit = LIVING[element]
	if lite or not kit or Quality.scale() < 0.5 then
		return
	end
	local emitters = {}
	local rate = RATE[math.clamp(tier, 1, 3)]
	for _, mk in pl.markers do
		local s = scale[mk.main]
		local tpl = kit[mk.kind]
		if s and tpl and mk.tier <= tier then
			local a = Instance.new("Attachment")
			a.Name = mk.kind
			a.Position = mk.rel * s[2]
			a.Parent = s[1]
			a:SetAttribute("ElementLook", true)
			local em = tpl:Clone()
			em.Rate = mk.kind == "Glint" and rate[2] or rate[1]
			em.Enabled = true
			em.Parent = a
			table.insert(emitters, a)
		end
	end
	-- the cold light sits on the first tier-1 marker (the muzzle end)
	local g, gt = GLOW[element], GLOW_TIER[math.clamp(tier, 1, 3)]
	local first = pl.markers[1]
	if g and gt and first and scale[first.main] then
		local s = scale[first.main]
		local a = Instance.new("Attachment")
		a.Name = "Glow"
		a.Position = first.rel * s[2]
		a.Parent = s[1]
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = g, gt[1], gt[2], false
		l.Parent = a
		table.insert(emitters, a)
	end
	live[model] = emitters
	-- attachments live on the gun's own parts: they go with the folder
	folder.Destroying:Connect(function()
		for _, a in emitters do
			a:Destroy()
		end
	end)
end

-- Studio check: workspace attr DevDress = "<gun>|<element>|<tier>" dresses that gun's source copy at the origin
if RunService:IsStudio() then
	workspace:GetAttributeChangedSignal("DevDress"):Connect(function()
		local v = workspace:GetAttribute("DevDress")
		local old = workspace:FindFirstChild("DevDressGun")
		if old then
			old:Destroy()
		end
		if type(v) ~= "string" then
			return
		end
		local gun, el, t = v:match("^(%w+)|(%w+)|(%d)$")
		local src = gun and sourceModel(gun)
		if not src then
			return
		end
		local m = src:Clone()
		m.Name = "DevDressGun"
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored = true
			end
		end
		m.Parent = workspace
		ElementLook.apply(m, gun, tonumber(t), el)
	end)
end

return ElementLook
