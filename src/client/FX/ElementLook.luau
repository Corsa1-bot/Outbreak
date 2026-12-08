-- Vault Cell element dressing on a gun (user 2026-12-07: "combine 4's ambient effects but use 3 as well so there's
-- slight layering over in 3d on the gun at edges ... made for every gun and different for each element ... as each
-- upgrade goes there's more of the effect spread across gun"). The pieces are Claude Design kits
-- (assets/design/VaultDress/vault-dress-<el>.js -> Config/DressKit/<Element> via tools/design/dress_compact.mjs), one per gun and
-- element, in the gun kit's own space: groups T1..T3 (what each tier ADDS on the gun) + MagT1..T3 (on the magazine),
-- markers Vapour<n> / Glint<n> for the living effects. The skin stays visible between the pieces (NoSkin on them).
--   ElementLook.apply(model, gun, tier, element, lite?)   tier 0 / nil element = bare. lite = a teammate's held gun
--   (pieces, no particles). Re-apply after Skin.apply / AttachModels: it clears its own folder first.
-- Each piece rides the gun's main part it sits on (Handle / Slide / Bolt / Mag, picked once per gun in the SOURCE model
-- ReplicatedStorage.Models.Weapons.<gun>, which is in kit space), so it follows the slide and drops with the mag.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

-- Config/DressKit/<Element> (tools/design/dress_compact.mjs), required the first time an element is worn
local kits = {}
local function kitFor(element: string)
	if kits[element] == nil then
		local folder = ReplicatedStorage.Shared.Config:FindFirstChild("DressKit")
		local m = folder and folder:FindFirstChild(element)
		local ok, k = false, nil
		if m then
			ok, k = pcall(require, m)
		end
		kits[element] = ok and k or false
	end
	return kits[element]
end
local SHAPES = { "Block", "Cylinder", "Ball" }
local Fx = require(script.Parent.Fx)
local Quality = require(script.Parent.Quality)

local ElementLook = {}

local FOLDER = "ElementLook"

-- kit palette slot -> material, transparency, colour (nil = the kit's), reflectance. Ice material: Glass reads black at
-- night (lessons/vfx); a white SmoothPlastic rime read as flat paint strips, pale-blue Ice reads as frost. Metal material
-- reads cream under the amber lamps (lessons): steel = SmoothPlastic + Reflectance. Pale glow colours burn white on
-- Neon: glow slots keep >= 0.8 saturation except the tiny hot cores.
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local SMOOTH, NEON, ICE = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Ice
local LOOK = {
	-- Ice
	Frost = { ICE, 0.12, rgb(196, 228, 255), 0.15 },
	Ice = { ICE, 0.35, rgb(120, 196, 255), 0.25 },
	IceDeep = { ICE, 0.2, rgb(58, 150, 240), 0.3 },
	Glint = { NEON, 0, rgb(244, 251, 255) },
	-- Fire
	Char = { SMOOTH, 0, rgb(64, 40, 28), 0.05 }, -- soot-brown: near-black char vanished on the dark guns
	Ember = { NEON, 0, rgb(255, 96, 20) },
	Heat = { NEON, 0, rgb(255, 196, 96) },
	Temper = { SMOOTH, 0, rgb(58, 72, 140), 0.3 },
	Gold = { SMOOTH, 0, rgb(200, 160, 72), 0.3 },
	-- Electric
	Coil = { SMOOTH, 0, rgb(184, 112, 50), 0.3 },
	Insul = { SMOOTH, 0, rgb(30, 27, 46), 0 },
	Volt = { NEON, 0, rgb(132, 82, 255) },
	VoltHot = { NEON, 0, rgb(226, 212, 255) },
	-- Metal
	Chrome = { SMOOTH, 0, rgb(226, 232, 238), 0.5 },
	Plate = { SMOOTH, 0, rgb(138, 145, 156), 0.3 }, -- lighter than the guns' gunmetal or the armour reads as nothing
	Rivet = { SMOOTH, 0, rgb(152, 160, 170), 0.4 },
	Mag = { SMOOTH, 0, rgb(58, 63, 72), 0.25 },
	Edge = { SMOOTH, 0, rgb(244, 247, 250), 0.5 },
}

local function keys(...)
	local list = {}
	for i = 1, select("#", ...), 2 do
		table.insert(list, NumberSequenceKeypoint.new((select(i, ...)), (select(i + 1, ...))))
	end
	return NumberSequence.new(list)
end

local TEX = {
	wisps = "rbxassetid://13013256540",
	firePuff = "rbxassetid://15810777518", -- 'fire_1_sheet' 4x4
	streak = "rbxassetid://16171607099", -- a thin vertical streak (VelocityParallel only)
	flake = "rbxassetid://109953014584937",
	sparkle = "rbxasset://textures/particles/sparkles_main.dds",
}
local GRID4, ONESHOT = Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.OneShot
local function glint(color: Color3, size: number, life: number)
	return Fx.emitter({ Texture = TEX.sparkle, LightEmission = 1, LightInfluence = 0, Color = ColorSequence.new(color),
		Size = keys(0, 0, 0.5, size, 1, 0), Lifetime = NumberRange.new(life * 0.6, life), Speed = NumberRange.new(0, 0),
		LockedToPart = true })
end

-- living effects per element, emitted from the kit's markers (viewmodel scale: a pistol is ~0.8 studs long).
-- kind -> { emitter, rate per marker at tier I, II, III } (v1 Ice: 1.6 glints at tier III barely read in first person)
local LIVING = {
	Ice = {
		Vapour = { Fx.emitter({ Texture = TEX.wisps, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0.2,
			LightInfluence = 0.5, Color = ColorSequence.new(rgb(220, 242, 255)), Size = keys(0, 0.05, 1, 0.28),
			Transparency = keys(0, 1, 0.2, 0.6, 1, 1), Lifetime = NumberRange.new(0.8, 1.3), Speed = NumberRange.new(0.05, 0.2),
			SpreadAngle = Vector2.new(40, 40), Acceleration = Vector3.new(0, -0.6, 0), Drag = 1, Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-30, 30), EmissionDirection = Enum.NormalId.Bottom }), { 2, 4, 7 } },
		Glint = { glint(rgb(235, 248, 255), 0.035, 0.45), { 0.6, 1.4, 2.6 } },
	},
	Fire = {
		-- small licking flames: a flame puff sheet, tiny, rising fast and dying
		Flame = { Fx.emitter({ Texture = TEX.firePuff, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 1,
			LightInfluence = 0, Color = ColorSequence.new(rgb(255, 150, 60), rgb(255, 80, 20)), Size = keys(0, 0.03, 0.4, 0.07, 1, 0.02),
			Transparency = keys(0, 0.3, 0.7, 0.5, 1, 1), Lifetime = NumberRange.new(0.25, 0.4), Speed = NumberRange.new(0.1, 0.25),
			SpreadAngle = Vector2.new(15, 15), Acceleration = Vector3.new(0, 0.8, 0), Rotation = NumberRange.new(-20, 20),
			EmissionDirection = Enum.NormalId.Top }), { 3, 6, 10 } },
		Ember = { Fx.emitter({ Texture = TEX.streak, LightEmission = 1, LightInfluence = 0, Brightness = 2,
			Color = ColorSequence.new(rgb(255, 210, 120), rgb(255, 90, 20)), Size = keys(0, 0.008, 1, 0),
			Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(0.25, 0.6), SpreadAngle = Vector2.new(35, 35),
			Acceleration = Vector3.new(0, 0.3, 0), Drag = 1.5, Orientation = Enum.ParticleOrientation.VelocityParallel,
			EmissionDirection = Enum.NormalId.Top }), { 1, 2.5, 5 } },
		Smoke = { Fx.emitter({ Texture = TEX.wisps, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0,
			LightInfluence = 0.6, Color = ColorSequence.new(rgb(70, 62, 56)), Size = keys(0, 0.04, 1, 0.22),
			Transparency = keys(0, 1, 0.25, 0.75, 1, 1), Lifetime = NumberRange.new(0.9, 1.4), Speed = NumberRange.new(0.08, 0.2),
			SpreadAngle = Vector2.new(20, 20), Acceleration = Vector3.new(0, 0.35, 0), Drag = 1, Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-25, 25), EmissionDirection = Enum.NormalId.Top }), { 1, 2, 3.5 } },
	},
	Electric = {
		Spark = { Fx.emitter({ Texture = TEX.sparkle, LightEmission = 1, LightInfluence = 0, Color = ColorSequence.new(rgb(214, 196, 255)),
			Size = keys(0, 0.04, 1, 0), Lifetime = NumberRange.new(0.06, 0.12), Speed = NumberRange.new(0, 0.1),
			Rotation = NumberRange.new(0, 360), LockedToPart = true }), { 2, 4, 7 } },
	},
	Metal = {
		Filings = { Fx.emitter({ Texture = TEX.flake, LightEmission = 0, LightInfluence = 1, Color = ColorSequence.new(rgb(60, 64, 72)),
			Size = keys(0, 0.012, 1, 0.008), Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(0.03, 0.08),
			SpreadAngle = Vector2.new(180, 180), Drag = 3, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90),
			LockedToPart = true }), { 3, 6, 10 } },
		Shine = { glint(rgb(255, 255, 255), 0.04, 0.35), { 0.6, 1.4, 2.6 } },
	},
}
-- Electric arcs: kit marker pairs ArcA<n> / ArcB<n>; a tiny flickering beam jumps between one pair at a time
local ARC = { Electric = { color = rgb(196, 170, 255), gap = { { 0.5, 1.2 }, { 0.25, 0.7 }, { 0.12, 0.4 } } } }
-- a faint light from tier II on your own gun (lights the hand + gun: the dress reads at normal FOV), per tier
-- range, brightness; colour per element. Not on teammates' guns (lite).
local GLOW = { Ice = rgb(150, 205, 255), Fire = rgb(255, 140, 60), Electric = rgb(150, 110, 255) }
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
	local kit = kitFor(element)
	local groups = kit and kit.Guns[gun]
	local src = sourceModel(gun)
	if not groups or not src then
		plans[key] = false
		return false
	end
	local out = { pieces = {}, markers = {} }
	for _, g in groups do
		local tier = tonumber(g.g:match("T(%d)$"))
		-- MagT<n> / CylinderT<n> / PumpT<n>...: pieces riding that moving part (dropped with the mag, spun with the cylinder)
		local mover = g.g:match("^(%a-)T%d$")
		mover = mover ~= "" and mover or nil
		if g.m then
			local at = Vector3.new(g.m[1], g.m[2], g.m[3])
			local main = nearestMain(src, at, nil)
			if main then
				table.insert(out.markers, { kind = g.g:match("^(%a+)%d*"), n = tonumber(g.g:match("(%d+)$")) or 1, tier = g.t or 1,
					main = main.Name, rel = main.CFrame:PointToObjectSpace(at) })
			end
		elseif tier and g.p then
			local p = g.p
			for i = 1, #p, 12 do
				local cf = CFrame.new(p[i + 5], p[i + 6], p[i + 7], p[i + 8], p[i + 9], p[i + 10], p[i + 11])
				local main = mover and nearestMain(src, cf.Position, mover) or nearestMain(src, cf.Position, nil)
				if main then
					table.insert(out.pieces, { tier = tier, main = main.Name, rel = main.CFrame:ToObjectSpace(cf),
						size = Vector3.new(p[i + 2], p[i + 3], p[i + 4]), shape = SHAPES[p[i + 1]], slot = kit.Slots[p[i]],
						name = g.g .. "_" .. (i // 12 + 1) })
				end
			end
		end
	end
	local seen = {}
	out.mains = {}
	for _, list in { out.pieces, out.markers } do
		for _, e in list do
			if not seen[e.main] then
				seen[e.main] = true
				table.insert(out.mains, e.main)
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
	p.Color = look and look[3] or Color3.fromRGB(150, 150, 150)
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
	-- every main part the plan uses (Handle, Slide, Bolt, Mag, Pump, Barrels, FeedCover...), found by name
	local scale = {}
	local src = sourceModel(gun)
	for _, e in pl.mains do
		local m = model:FindFirstChild(e)
		local sm = src and src:FindFirstChild(e)
		if m and m:IsA("BasePart") and sm and sm:IsA("BasePart") then
			scale[e] = { m, m.Size.Magnitude / math.max(sm.Size.Magnitude, 1e-4) }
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
	local ti = math.clamp(tier, 1, 3)
	local arcEnds = {} -- n -> { A = attachment, B = attachment }
	for _, mk in pl.markers do
		local s = scale[mk.main]
		local entry = kit[mk.kind]
		local arcEnd = ARC[element] and mk.kind:match("^Arc([AB])$")
		if s and mk.tier <= tier and (entry or arcEnd) then
			local a = Instance.new("Attachment")
			a.Name = mk.kind
			a.Position = mk.rel * s[2]
			a.Parent = s[1]
			a:SetAttribute("ElementLook", true)
			table.insert(emitters, a)
			if entry then
				local em = entry[1]:Clone()
				em.Rate = entry[2][ti]
				em.Enabled = true
				em.Parent = a
			else
				arcEnds[mk.n] = arcEnds[mk.n] or {}
				arcEnds[mk.n][arcEnd] = a
			end
		end
	end
	-- arcs: one tiny flickering beam per ArcA/ArcB pair, a jump at a time
	local arc = ARC[element]
	local beams = {}
	for _, pair in arcEnds do
		if pair.A and pair.B then
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1 = pair.A, pair.B
			local w = 0.006 * (scale[pl.markers[1].main] or { nil, 1 })[2]
			b.Width0, b.Width1, b.Segments, b.FaceCamera = w, w, 6, true
			b.LightEmission, b.LightInfluence, b.Brightness = 1, 0, 3
			b.Color = ColorSequence.new(arc.color)
			b.Enabled = false
			b.Parent = pair.A
			table.insert(beams, b)
		end
	end
	if #beams > 0 then
		local gap = arc.gap[ti]
		task.spawn(function()
			while folder.Parent do
				task.wait(gap[1] + math.random() * (gap[2] - gap[1]))
				local b = beams[math.random(#beams)]
				if not b.Parent then
					break
				end
				local len = (b.Attachment0.WorldPosition - b.Attachment1.WorldPosition).Magnitude
				b.CurveSize0, b.CurveSize1 = (math.random() - 0.5) * len, (math.random() - 0.5) * len
				b.Enabled = true
				task.wait(0.05 + math.random() * 0.04)
				b.Enabled = false
			end
		end)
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
