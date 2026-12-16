-- Last Stop evac helicopter, client side (server Services/EvacHeli; path Shared/Modules/HeliPath; numbers
-- Config/EvacHeli; research + layer design assets/design/EvacHeli/research.md). Driven by ReplicatedStorage.EvacHeli
-- attrs (Stage, T0, Hover, LadderAt, GoneAt), so a late joiner lands on the right frame.
--   Flight: the server's anchored model (workspace "EvacHeli") is drawn every frame from HeliPath.pose (BulkMoveTo the
--     body, the three group pivots on their own).
--   Rotors: blades faded (0.75) + 2 faint ghosts, a smooth textured blur disc (2 layers) + one continuous tip ring,
--     stepped 31 / 37 deg a frame (never a multiple of 90: no strobing boxes); the tail the same.
--   Downwash (ray from RotorHub to the ground, k = ground effect by height, Config.WashTop -> WashFull): scour
--     streaks + grit off an inner ring, dust puffs rolling out off the main ring, the tip-vortex curl rising at ~1.7 R, a
--     wide haze, expanding dust rings + a dark pressure patch on the floor, tumbling debris chips (leaves over trees),
--     all coloured from the ground; players inside Config.FeelR feel it (camera shake, wind roar, a light push out).
--   Exhausts: heat shimmer + soot smoke + wisps blown down by the wash. Lights: nav flares (amber L, green R), a white
--     double-flash strobe with a short light, a dim cabin light, the SEARCHLIGHT (SpotLight sweeping the lot + a layered
--     volumetric cone core / body / haze + motes in it + a lens flare when it looks at you).
--   Ladder: drawn here (the kit's rungs + ropes hidden): rolled up at the winch, unrolling rung by rung from LadderAt
--     with a drop + swing, ropes growing to the lowest rung, hanging plumb with a pendulum sway in the wash.
--   Sound: a far thump (low-passed rotor) out to ~1100 studs, the near rotor (blade slap) + a quiet turbine from the
--     model, the wash roar (2D, by how deep you stand in it), ladder flaps + rope creak (Config/Sounds Heli*).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.EvacHeli)
local HeliPath = require(ReplicatedStorage.Shared.Modules.HeliPath)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Sounds = require(ReplicatedStorage.Shared.Config.Sounds)
local Fx = require(script.Parent.Parent.FX.Fx)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Quality = require(script.Parent.Parent.FX.Quality)
local Settings = require(script.Parent.Parent.Settings)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)

local me = Players.LocalPlayer
local camera = workspace.CurrentCamera

local TEX = {
	mist = "rbxassetid://80766095500800", -- soft puff, Grid2x2 (World/Mist)
	wisps = "rbxassetid://13013256540", -- curling smoke, Grid4x4
	flare = "rbxassetid://10598374841", -- round flash
	needle = "rbxassetid://16171607099", -- upright streak: VelocityParallel + Rotation 90
	ring = "rbxassetid://139032865080266", -- RGBA soft ragged ring (floor SurfaceGui)
	soot = "rbxassetid://80410532247285", -- RGBA soft stain (Build/LookStains soot)
	shaft = "rbxassetid://80374982610574", -- soft light shaft
	disc = "rbxassetid://75317683379443", -- rotor_disc.png (tools/fx/heli_tex.py): RGBA rotor blur disc
	tip = "rbxassetid://135831607958388", -- rotor_tip.png: RGBA thin continuous tip-path ring
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	speck = "rbxasset://textures/particles/sparkles_main.dds",
}
local DUST = Color3.fromRGB(104, 98, 90) -- FX/DustPuff Last Stop ash + dirt
local LEAF = Color3.fromRGB(58, 66, 40)
local BEAM = Color3.fromRGB(255, 240, 214)
local R = Config.RotorR

local EvacHeli = {}
-- The boarding cutscene (World/EvacCutscene) steers this player's drawing of the heli while it runs (local only):
--   EvacHeli.cine = { pose = fn(tNow) -> Root CFrame?, ladderAt = server time the ladder re-unrolls?, sway = Vector2
--   (extra ladder swing rad, x / z), feel = 0..1 (wash depth for the roar) }. After each step EvacHeli.frame holds
--   { root, ladder (CFrame), rungs = { Part } } for the cutscene to ride (it renders after this step).
EvacHeli.cine = nil :: any
EvacHeli.frame = nil :: any
local state: Folder
local live = nil -- the built client side of the current heli (see setup)
local washOn = 0 -- smoothed wash strength 0..1 at the ground
local feel = 0 -- smoothed: how deep the local player stands in the wash

local function now(): number
	return workspace:GetServerTimeNow()
end

local function seq(...): NumberSequence
	local a = { ... }
	local kp = {}
	for i = 1, #a, 2 do
		table.insert(kp, NumberSequenceKeypoint.new(a[i], a[i + 1]))
	end
	return NumberSequence.new(kp)
end

local function flip(e: ParticleEmitter, layout: Enum.ParticleFlipbookLayout?): ParticleEmitter
	e.FlipbookLayout = layout or Enum.ParticleFlipbookLayout.Grid2x2
	e.FlipbookMode = Enum.ParticleFlipbookMode.Random
	e.FlipbookStartRandom = true
	return e
end

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function part(name: string, size: Vector3, parent: Instance, props: { [string]: any }?): BasePart
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.CastShadow = false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props or {} do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local function attach(name: string, parent: Instance, cf: CFrame?): Attachment
	local a = Instance.new("Attachment")
	a.Name = name
	a.CFrame = cf or CFrame.new()
	a.Parent = parent
	return a
end

-- a flat floor graphic: SurfaceGui (Face Top) on a thin invisible part (lessons vfx: RGBA image, soft rim)
local function floorImage(name: string, image: string, parent: Instance): (BasePart, ImageLabel)
	local p = part(name, Vector3.new(10, 0.05, 10), parent, { Transparency = 1 })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.LightInfluence = 1
	gui.Brightness = 1
	gui.CanvasSize = Vector2.new(256, 256)
	gui.Parent = p
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.Image = image
	img.ImageTransparency = 1
	img.Parent = gui
	return p, img
end

local function flareGui(name: string, parent: Instance, color: Color3, size: number): (BillboardGui, ImageLabel)
	local b = Instance.new("BillboardGui")
	b.Name = name
	b.Size = UDim2.fromScale(size, size)
	b.LightInfluence = 0
	b.Brightness = 2
	b.AlwaysOnTop = false
	b.MaxDistance = 1400
	b.Parent = parent
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.Image = TEX.flare
	img.ImageColor3 = color
	img.ImageTransparency = 0.2
	img.Parent = b
	return b, img
end

local function particlesOn(): boolean
	return Settings.get("Particles") ~= false
end

-- ---------------------------------------------------------------- setup

local function setup(model: Model)
	local root = model.PrimaryPart :: BasePart
	local folder = Instance.new("Folder")
	folder.Name = "EvacHeliFX"
	folder.Parent = Fx.folder
	local L = {
		model = model,
		root = root,
		folder = folder,
		marks = {},
		body = {}, -- anchored body parts
		bodyOff = {},
		bodyCf = {},
		pivots = {},
		pivotOff = {},
		ghosts = {},
		ghostCf = {},
		debris = {},
		rings = {},
		sounds = {},
		lastRung = 0,
		strobeAt = 0,
		spin = 0,
		tail = 0,
	}
	for _, a in root:GetChildren() do
		if a:IsA("Attachment") then
			L.marks[a.Name] = a.CFrame
		end
	end
	local rootCf = root.CFrame
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p ~= root and p.Name ~= "EvacLadder" then
			table.insert(L.body, p)
			table.insert(L.bodyOff, rootCf:ToObjectSpace(p.CFrame))
		end
	end
	for _, name in { "MainRotor", "TailRotor", "Ladder" } do
		local sub = model:FindFirstChild(name)
		local pivot = sub and sub:FindFirstChild("Pivot") :: BasePart?
		if pivot then
			L.pivots[name] = pivot
			L.pivotOff[name] = rootCf:ToObjectSpace(pivot.CFrame)
		end
	end
	-- (the body first, then the root itself last so offsets stay valid)
	table.insert(L.body, root)
	table.insert(L.bodyOff, CFrame.new())

	-- main rotor at speed (lead review 2026-12-15: discrete tip boxes + a fan of blade copies "fails the bar"): the
	-- kit blades fade to 0.75 (tips 0.9), two faint blur ghosts trail each blade, and a SMOOTH blur disc takes over:
	-- 2 stacked flat discs (tools/fx/heli_tex.py rotor_disc: clear hub -> denser tips, concentric streaks, soft edge)
	-- + ONE continuous hazard-yellow tip-path ring (rotor_tip), drawn on both faces (seen from below and above)
	local main = model:FindFirstChild("MainRotor")
	local mp = L.pivots.MainRotor
	if main and mp then
		for _, b in main:GetChildren() do
			if b:IsA("BasePart") and (b.Name:match("^Blade") or b.Name:match("^Cuff")) then
				b.Transparency = if b.Name:match("^BladeTip") then 0.9 else 0.75
				if b.Name:match("^Blade%d") then
					local off = mp.CFrame:ToObjectSpace(b.CFrame)
					for g = 1, 2 do
						local ghost = b:Clone()
						ghost:ClearAllChildren()
						ghost.Anchored = true
						ghost.CastShadow = false
						ghost.Transparency = ({ 0.88, 0.94 })[g]
						ghost.Parent = folder
						table.insert(L.ghosts, ghost)
						table.insert(L.ghostCf, { off = off, lag = math.rad(13 * g) })
					end
				end
			end
		end
	end
	local function blurDisc(name: string, size: Vector3, faces: { Enum.NormalId }, layers): (BasePart, { ImageLabel })
		local p = part(name, size, folder, { Transparency = 1 })
		local spinners = {}
		for _, face in faces do
			local gui = Instance.new("SurfaceGui")
			gui.Face = face
			gui.LightInfluence = 0.55
			gui.Brightness = 1
			gui.CanvasSize = Vector2.new(512, 512)
			gui.Parent = p
			for _, layer in layers do
				local img = Instance.new("ImageLabel")
				img.BackgroundTransparency = 1
				img.AnchorPoint = Vector2.new(0.5, 0.5)
				img.Position = UDim2.fromScale(0.5, 0.5)
				img.Size = UDim2.fromScale(layer.scale, layer.scale)
				img.Image = layer.image
				img.ImageColor3 = layer.color
				img.ImageTransparency = layer.t
				img.Parent = gui
				if layer.spin then
					table.insert(spinners, img)
				end
			end
		end
		return p, spinners
	end
	local GREY = Color3.fromRGB(46, 48, 44)
	local HAZARD = Color3.fromRGB(232, 185, 35)
	local D = R * 2
	L.disc, L.discSpin = blurDisc("RotorDisc", Vector3.new(D, 0.05, D), { Enum.NormalId.Top, Enum.NormalId.Bottom }, {
		{ image = TEX.disc, color = GREY, t = 0.3, scale = 1, spin = true },
		{ image = TEX.disc, color = GREY, t = 0.5, scale = 0.86, spin = true },
		{ image = TEX.tip, color = HAZARD, t = 0.68, scale = 1 },
	})
	L.tailDisc, L.tailSpin = blurDisc("TailDisc", Vector3.new(0.05, 7, 7), { Enum.NormalId.Left, Enum.NormalId.Right }, {
		{ image = TEX.disc, color = GREY, t = 0.5, scale = 1, spin = true },
		{ image = TEX.tip, color = Color3.fromRGB(200, 200, 196), t = 0.7, scale = 1 },
	})
	local tailRotor = model:FindFirstChild("TailRotor")
	for _, b in tailRotor and tailRotor:GetChildren() or {} do
		if b:IsA("BasePart") and b.Name ~= "Pivot" and math.max(b.Size.X, b.Size.Y, b.Size.Z) > 1.6 then
			b.Transparency = 0.78
		end
	end

	-- the ladder: the kit's rungs + ropes hidden, drawn here
	local ladder = model:FindFirstChild("Ladder")
	local lp = L.pivots.Ladder
	L.rungs = {}
	L.rungOff = {}
	if ladder and lp then
		for i = 1, 14 do
			local r = ladder:FindFirstChild("Rung" .. i) :: BasePart?
			if r then
				r.Transparency = 1
				local c = r:Clone()
				c:ClearAllChildren()
				c.Anchored = true
				c.Transparency = 1
				-- a rope ladder's slim worn wooden rung (the kit's 0.24 steel tube read as a fat white pipe up close)
				c.Size = Vector3.new(c.Size.X, 0.15, 0.15)
				c.Material = Enum.Material.Wood
				c.Color = Color3.fromRGB(104, 80, 56)
				c.Parent = folder
				L.rungs[i] = c
				L.rungOff[i] = lp.CFrame:ToObjectSpace(r.CFrame)
			end
		end
		L.ropes = {}
		for _, n in { "RopeL", "RopeR" } do
			local r = ladder:FindFirstChild(n) :: BasePart?
			if r then
				r.Transparency = 1
				local c = r:Clone()
				c:ClearAllChildren()
				c.Anchored = true
				c.Transparency = 0 -- (cloned after the kit rope was hidden)
				c.Size = Vector3.new(c.Size.X, 0.15, 0.15)
				c.Color = Color3.fromRGB(44, 40, 34)
				c.Material = Enum.Material.Fabric
				c.Parent = folder
				table.insert(L.ropes, { part = c, off = lp.CFrame:ToObjectSpace(r.CFrame).Position })
			end
		end
	end

	-- lights: nav flares, the strobe, the cabin glow
	local function markAtt(name: string): Attachment?
		return root:FindFirstChild(name) :: Attachment?
	end
	local navL, navR, strobe = markAtt("NavL"), markAtt("NavR"), markAtt("Strobe")
	L.flares = {}
	if navL then
		table.insert(L.flares, { gui = (flareGui("NavFlare", navL, Color3.fromRGB(255, 176, 60), 2.6)), size = 2.6 })
	end
	if navR then
		table.insert(L.flares, { gui = (flareGui("NavFlare", navR, Color3.fromRGB(90, 255, 140), 2.6)), size = 2.6 })
	end
	if strobe then
		local b, img = flareGui("StrobeFlare", strobe, Color3.new(1, 1, 1), 5)
		table.insert(L.flares, { gui = b, size = 5 })
		L.strobeGui, L.strobeImg = b, img
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = Color3.new(1, 1, 1), 26, 0, false
		light.Parent = strobe
		L.strobeLight = light
	end
	local door = L.marks.DoorR
	if door then
		local cab = attach("CabinGlow", root, door * CFrame.new(-4, 3, 0))
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = Color3.fromRGB(255, 214, 160), 11, 0.8, false
		light.Parent = cab
	end

	-- exhausts: shimmer + soot + wisps, blown down by the wash
	L.exhaust = {}
	for _, n in { "Exhaust1", "Exhaust2" } do
		local a = markAtt(n)
		if a then
			local shimmer = Fx.emitter({
				Texture = TEX.smoke,
				EmissionDirection = Enum.NormalId.Back,
				Rate = 36,
				Lifetime = NumberRange.new(0.5, 0.8),
				Speed = NumberRange.new(9, 13),
				SpreadAngle = Vector2.new(10, 10),
				Size = seq(0, 0.6, 1, 3.2),
				Transparency = seq(0, 1, 0.12, 0.9, 1, 1),
				Color = ColorSequence.new(Color3.fromRGB(210, 200, 185)),
				LightEmission = 0.2,
				LightInfluence = 0.5,
				RotSpeed = NumberRange.new(-260, 260),
				Rotation = NumberRange.new(0, 360),
				Acceleration = Vector3.new(0, -4, 0),
				Drag = 1.5,
			})
			shimmer.Parent = a
			local soot = Fx.emitter({
				Texture = TEX.mist,
				EmissionDirection = Enum.NormalId.Back,
				Rate = 9,
				Lifetime = NumberRange.new(1.6, 2.6),
				Speed = NumberRange.new(4, 7),
				SpreadAngle = Vector2.new(14, 14),
				Size = seq(0, 0.8, 1, 6),
				Transparency = seq(0, 1, 0.15, 0.78, 1, 1),
				Color = ColorSequence.new(Color3.fromRGB(92, 90, 86)),
				LightEmission = 0.05,
				LightInfluence = 0.7,
				RotSpeed = NumberRange.new(-40, 40),
				Rotation = NumberRange.new(0, 360),
				Acceleration = Vector3.new(0, -7, 0),
				Drag = 1.1,
			})
			flip(soot)
			soot.Parent = a
			local wisp = Fx.emitter({
				Texture = TEX.wisps,
				EmissionDirection = Enum.NormalId.Back,
				Rate = 4,
				Lifetime = NumberRange.new(1, 1.6),
				Speed = NumberRange.new(5, 8),
				Size = seq(0, 1, 1, 3.5),
				Transparency = seq(0, 1, 0.2, 0.86, 1, 1),
				Color = ColorSequence.new(Color3.fromRGB(120, 116, 108)),
				LightInfluence = 0.7,
				Rotation = NumberRange.new(0, 360),
				Acceleration = Vector3.new(0, -6, 0),
			})
			flip(wisp, Enum.ParticleFlipbookLayout.Grid4x4)
			wisp.Parent = a
			table.insert(L.exhaust, shimmer)
			table.insert(L.exhaust, soot)
			table.insert(L.exhaust, wisp)
		end
	end

	-- the searchlight: lamp + SpotLight, the cone (core / body / haze beams), motes, a lens flare
	local lamp = part("SearchLamp", Vector3.one * 0.3, folder, { Transparency = 1 })
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Front
	spot.Angle = 34
	spot.Range = 95
	spot.Brightness = 5
	spot.Color = BEAM
	spot.Shadows = true
	spot.Parent = lamp
	local a0 = attach("A0", lamp)
	local tip = part("SearchEnd", Vector3.one * 0.3, folder, { Transparency = 1 })
	local a1 = attach("A1", tip)
	L.lamp, L.tip, L.cone = lamp, tip, {}
	for i, spec in {
		{ name = "Core", w0 = 0.35, w1 = 0.3, t0 = 0.3, t1 = 0.95, z = 0.03 },
		{ name = "Body", w0 = 0.8, w1 = 0.78, t0 = 0.55, t1 = 0.97, z = 0.02 },
		{ name = "Haze", w0 = 1.4, w1 = 1.2, t0 = 0.76, t1 = 1, z = 0.01 },
	} do
		local b = Instance.new("Beam")
		b.Name = "Cone" .. spec.name
		b.Attachment0, b.Attachment1 = a0, a1
		b.FaceCamera = true
		b.Texture = TEX.shaft
		b.TextureMode = Enum.TextureMode.Stretch
		b.TextureSpeed = 0
		b.LightEmission = 1
		b.LightInfluence = 0
		b.Brightness = 2.6
		b.Color = ColorSequence.new(BEAM)
		b.Segments = 20
		b.ZOffset = spec.z
		b.Transparency = seq(0, spec.t0, 0.55, (spec.t0 + spec.t1) / 2, 1, spec.t1)
		b.Parent = lamp
		L.cone[i] = { beam = b, spec = spec }
	end
	local moteHost = part("SearchMotes", Vector3.new(6, 6, 30), folder, { Transparency = 1 })
	local motes = Fx.emitter({
		Texture = TEX.speck,
		Shape = Enum.ParticleEmitterShape.Box,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Rate = 0,
		Lifetime = NumberRange.new(1.6, 2.8),
		Speed = NumberRange.new(0.4, 2.2),
		SpreadAngle = Vector2.new(180, 180),
		Size = seq(0, 0, 0.3, 0.16, 1, 0),
		Transparency = seq(0, 1, 0.3, 0.35, 1, 1),
		Color = ColorSequence.new(BEAM),
		LightEmission = 0.8,
		LightInfluence = 0,
	})
	motes.Enabled = true
	motes.Parent = moteHost
	L.moteHost, L.motes = moteHost, motes
	local lensAtt = markAtt("Searchlight")
	if lensAtt then
		local b, img = flareGui("LensFlare", lensAtt, BEAM, 6)
		L.lensImg = img
		b.Brightness = 3
	end

	-- the downwash at the ground (hosts follow the ground point; particles stay in world space)
	local function ring(name: string, radius: number): (BasePart, ParticleEmitter)
		local host = part(name, Vector3.new(radius * 2, 0.2, radius * 2), folder, { Transparency = 1 })
		local e = Fx.emitter({
			Shape = Enum.ParticleEmitterShape.Disc,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
			ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward,
			ShapePartial = 1,
		})
		e.Parent = host
		return host, e
	end
	L.wash = {}
	local function addWash(name: string, radius: number, rate: number, props, lift: number)
		local host, e = ring(name, radius)
		for k, v in props do
			(e :: any)[k] = v
		end
		table.insert(L.wash, { host = host, e = e, rate = rate, lift = lift })
		return e
	end
	-- 1 scour streaks: thin fast lines skimming out along the floor (inner ring)
	addWash("WashStreak", R * 0.55, 85, {
		Texture = TEX.needle,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Rotation = NumberRange.new(90),
		Lifetime = NumberRange.new(0.5, 0.9),
		Speed = NumberRange.new(42, 62),
		Drag = 2.6,
		Size = seq(0, 0.5, 0.4, 0.9, 1, 0.2),
		Transparency = seq(0, 1, 0.12, 0.55, 1, 1),
		LightEmission = 0.1,
		LightInfluence = 0.6,
	}, 0.4)
	-- 2 grit: small fast puffs scoured out of the eye
	flip(addWash("WashGrit", R * 0.45, 40, {
		Texture = TEX.mist,
		Lifetime = NumberRange.new(0.8, 1.3),
		Speed = NumberRange.new(24, 34),
		Drag = 2,
		Size = seq(0, 1.2, 1, 5),
		Transparency = seq(0, 1, 0.15, 0.62, 1, 1),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-90, 90),
		LightEmission = 0.08,
		LightInfluence = 0.65,
	}, 0.6))
	-- 3 body: dust puffs rolling outward from the main ring
	flip(addWash("WashBody", R * 0.95, 55, {
		Texture = TEX.mist,
		Lifetime = NumberRange.new(2, 3.2),
		Speed = NumberRange.new(16, 28),
		Drag = 1.5,
		Acceleration = Vector3.new(0, 1.6, 0),
		Size = seq(0, 3, 0.5, 9, 1, 13),
		Transparency = seq(0, 1, 0.1, 0.5, 0.6, 0.72, 1, 1),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-40, 40),
		LightEmission = 0.08,
		LightInfluence = 0.7,
	}, 1.2))
	-- 4 the tip-vortex curl: big slow puffs rising at ~1.7 R (the doughnut)
	flip(addWash("WashCurl", R * 1.7, 14, {
		Texture = TEX.mist,
		Lifetime = NumberRange.new(3, 4.6),
		Speed = NumberRange.new(3, 7),
		Drag = 0.6,
		Acceleration = Vector3.new(0, 4.5, 0),
		Size = seq(0, 6, 0.6, 18, 1, 24),
		Transparency = seq(0, 1, 0.18, 0.74, 0.7, 0.86, 1, 1),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-20, 20),
		LightEmission = 0.06,
		LightInfluence = 0.75,
	}, 2))
	-- 5 haze: a wide faint dome over the whole wash
	local hazeHost = part("WashHaze", Vector3.new(R * 4.4, 8, R * 4.4), folder, { Transparency = 1 })
	local haze = flip(Fx.emitter({
		Texture = TEX.mist,
		Shape = Enum.ParticleEmitterShape.Box,
		Lifetime = NumberRange.new(5, 7),
		Speed = NumberRange.new(0.5, 2.5),
		SpreadAngle = Vector2.new(180, 180),
		Size = seq(0, 14, 1, 30),
		Transparency = seq(0, 1, 0.3, 0.9, 0.7, 0.93, 1, 1),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-8, 8),
		LightEmission = 0.05,
		LightInfluence = 0.8,
	}))
	haze.Parent = hazeHost
	table.insert(L.wash, { host = hazeHost, e = haze, rate = 3.5, lift = 4, box = true })
	-- floor: a dark pressure patch + 3 expanding dust rings
	L.patch, L.patchImg = floorImage("WashPatch", TEX.soot, folder)
	L.patchImg.ImageColor3 = Color3.fromRGB(16, 15, 13)
	for i = 1, 3 do
		local p, img = floorImage("WashRing" .. i, TEX.ring, folder)
		L.rings[i] = { part = p, img = img, phase = (i - 1) / 3 }
	end
	-- debris chips: real little bits tumbling out (pooled, ballistic, drawn by BulkMoveTo)
	for i = 1, 26 do
		local s = math.random()
		local d = part("Chip" .. i, Vector3.new(0.25 + s * 0.4, 0.05, 0.18 + s * 0.3), folder, { Transparency = 1 })
		table.insert(L.debris, { part = d, life = 0, ttl = 0, pos = Vector3.zero, vel = Vector3.zero, rot = CFrame.new(), spin = Vector3.zero })
	end

	-- sound
	local function loop(name: string, at: Instance, minD: number, maxD: number): Sound?
		local s = Sfx.loop(name, at)
		if s then
			s.RollOffMode = Enum.RollOffMode.InverseTapered
			s.RollOffMinDistance = minD
			s.RollOffMaxDistance = maxD
			L.sounds[name] = s
			s:SetAttribute("Base", s.Volume)
			local cfg = Sounds[name]
			if cfg and cfg.LoopRegion then
				-- a steady stretch of a fly-by take (envelope 2026-12-15): loop only that
				s.PlaybackRegionsEnabled = true
				s.LoopRegion = NumberRange.new(cfg.LoopRegion[1], cfg.LoopRegion[2])
				s.TimePosition = cfg.LoopRegion[1] + math.random() * (cfg.LoopRegion[2] - cfg.LoopRegion[1])
			end
		end
		return s
	end
	local far = loop("HeliFar", root, 70, 1150)
	if far then
		local eq = Instance.new("EqualizerSoundEffect")
		eq.HighGain, eq.MidGain, eq.LowGain = -30, -11, 5
		eq.Parent = far
	end
	loop("HeliRotor", markAtt("RotorHub") or root, 26, 420)
	loop("HeliTurbine", root, 10, 130)
	local wind = Sfx.loop("HeliWash", nil)
	if wind then
		wind.Volume = 0
		L.sounds.HeliWash = wind
	end
	return L
end

local function teardown()
	if not live then
		return
	end
	for _, s in live.sounds do
		s:Destroy()
	end
	live.folder:Destroy()
	for _, a in live.root:GetChildren() do
		for _, c in a:GetChildren() do
			if c:IsA("ParticleEmitter") or c:IsA("BillboardGui") or c:IsA("PointLight") or c:IsA("Sound") then
				c:Destroy()
			end
		end
	end
	live = nil
	EvacHeli.frame = nil
	washOn, feel = 0, 0
	EvacHeli.washOn = 0
end

-- ---------------------------------------------------------------- per frame

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = false

local function groundUnder(L, from: Vector3, len: number): RaycastResult?
	local skip = { L.model, Fx.folder }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(skip, p.Character)
		end
	end
	local z = workspace:FindFirstChild("Zombies")
	if z then
		table.insert(skip, z)
	end
	rayParams.FilterDescendantsInstances = skip
	return workspace:Raycast(from, Vector3.new(0, -len, 0), rayParams)
end

local function isTree(inst: Instance): boolean
	local a = inst
	while a and a ~= workspace do
		if a.Name == "Forest" or a.Name == "Trees" then
			return true
		end
		a = a.Parent :: Instance
	end
	return false
end

-- wash profile by distance from the centre in rotor radii: calm eye, peak at ~1-1.8 R, gone by FeelR
local function washProfile(r: number): number
	if r < 1 then
		return 0.55 + 0.45 * smooth(r)
	elseif r < 1.8 then
		return 1
	end
	return 1 - smooth((r - 1.8) / (Config.FeelR - 1.8))
end

local function step(dt: number)
	local L = live
	if not L or not L.model.Parent then
		return
	end
	local t0 = state:GetAttribute("T0")
	local hover = state:GetAttribute("Hover")
	if type(t0) ~= "number" or typeof(hover) ~= "CFrame" then
		return
	end
	local tNow = now()
	local t = tNow - t0
	local goneAt = state:GetAttribute("GoneAt")
	local cine = EvacHeli.cine
	local rootCf = HeliPath.pose(hover, t, if type(goneAt) == "number" then goneAt - t0 else nil)
	if cine and cine.pose then
		rootCf = cine.pose(tNow) or rootCf
	end
	local camPos = camera.CFrame.Position
	local dist = (camPos - rootCf.Position).Magnitude

	-- the body
	for i, off in L.bodyOff do
		L.bodyCf[i] = rootCf * off
	end
	workspace:BulkMoveTo(L.body, L.bodyCf, Enum.BulkMoveMode.FireCFrameChanged)

	-- rotors
	-- a fixed step per 60 fps frame that is no multiple of 90 deg (4 blades): 31 / 37 deg never strobes into still boxes
	local frames = math.clamp(dt * 60, 0.5, 3)
	L.spin = (L.spin + math.rad(Config.SpinStep) * frames) % (math.pi * 2)
	L.tail = (L.tail + math.rad(Config.TailStep) * frames) % (math.pi * 2)
	for _, img in L.discSpin do
		img.Rotation = -math.deg(L.spin)
	end
	for _, img in L.tailSpin do
		img.Rotation = math.deg(L.tail)
	end
	local hub = rootCf * (L.marks.RotorHub or CFrame.new())
	local mainCf = rootCf * CFrame.new(L.pivotOff.MainRotor.Position) * CFrame.Angles(0, L.spin, 0)
	L.pivots.MainRotor.CFrame = mainCf
	local tailCf = rootCf * CFrame.new(L.pivotOff.TailRotor.Position) * CFrame.Angles(L.tail, 0, 0)
	L.pivots.TailRotor.CFrame = tailCf
	for i, g in L.ghostCf do
		L.ghostCf[i].cf = mainCf * CFrame.Angles(0, -g.lag, 0) * g.off
	end
	local gcfs = table.create(#L.ghosts)
	for i, g in L.ghostCf do
		gcfs[i] = g.cf
	end
	workspace:BulkMoveTo(L.ghosts, gcfs, Enum.BulkMoveMode.FireCFrameChanged)
	L.disc.CFrame = hub * CFrame.new(0, 0.05, 0)
	L.tailDisc.CFrame = rootCf * (L.marks.TailHub or CFrame.new()) * CFrame.new(-0.25, 0, 0)

	-- the ladder: hangs plumb from the winch, rolled up until LadderAt, then unrolls rung by rung
	local lp = L.pivots.Ladder
	if lp then
		local top = (rootCf * L.pivotOff.Ladder).Position
		local _, yaw = rootCf:ToEulerAnglesYXZ()
		local ladderAt = if cine and cine.ladderAt then cine.ladderAt else state:GetAttribute("LadderAt")
		local since = if type(ladderAt) == "number" then tNow - ladderAt else -1
		local per = Config.UnrollTime / 14
		local sway = math.exp(-math.max(since, 0) / 6) * 0.07 + washOn * 0.02
		local ax = math.sin(math.max(since, 0) * 2.2) * sway + math.noise(tNow * 0.6, 1.3) * washOn * 0.03
		local az = math.sin(math.max(since, 0) * 1.7 + 1) * sway * 0.6 + math.noise(tNow * 0.5, 7.1) * washOn * 0.025
		if cine and cine.sway then
			ax += cine.sway.X
			az += cine.sway.Y
		end
		local ladderCf = CFrame.new(top) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(ax, 0, az)
		EvacHeli.frame = { root = rootCf, ladder = ladderCf, rungs = L.rungs, ropes = L.ropes, sounds = L.sounds, folder = L.folder }
		lp.CFrame = ladderCf
		local lowest = L.rungOff[1] and L.rungOff[1].Position.Y or 0
		for i, r in L.rungs do
			local off = L.rungOff[i]
			local age = if since < 0 then -1 else since - (i - 1) * per
			if i == 1 and since < 0 then
				age = 10 -- the rolled-up bundle at the winch
			end
			if age < 0 then
				r.Transparency = 1
				r.CFrame = ladderCf * L.rungOff[1]
			else
				-- dropped from the rung above with a little overshoot (back-out ease)
				local u = math.clamp(age / 0.32, 0, 1)
				local c = 1.9
				local e = 1 + (c + 1) * (u - 1) ^ 3 + c * (u - 1) ^ 2
				local fromY = if i > 1 then L.rungOff[i - 1].Position.Y else off.Position.Y
				local y = fromY + (off.Position.Y - fromY) * e
				r.Transparency = 0
				r.CFrame = ladderCf * (off - off.Position + Vector3.new(off.Position.X, y, off.Position.Z))
				lowest = math.min(lowest, y)
				if age < dt * 1.5 and i > L.lastRung then
					L.lastRung = i
					if i % 3 == 1 or i == 14 then
						Sfx.play(if i == 14 then "HeliRope" else "HeliLadder", r.Position)
					end
				end
			end
		end
		if since < 0 then
			L.lastRung = 0
		end
		local topY = 6.8 - (L.pivotOff.Ladder.Position.Y) -- the spreader (kit y 6.8) in ladder space
		for _, rope in L.ropes do
			local len = math.max(topY - lowest + 0.2, 0.3)
			rope.part.Size = Vector3.new(len, rope.part.Size.Y, rope.part.Size.Z)
			rope.part.CFrame = ladderCf * CFrame.new(rope.off.X, topY - len / 2, rope.off.Z) * CFrame.Angles(0, 0, math.pi / 2)
		end
	end

	-- lights: strobe double flash every 1.3 s
	local ph = tNow % 1.3
	local flash = (ph < 0.05 or (ph > 0.16 and ph < 0.21))
	-- spottable as it comes in (lead review): bigger + brighter with range, never under a few pixels
	-- (Last Stop's Atmosphere, density 0.6 / haze 3.1, swallows a 2-stud flare past ~150 studs: 2026-12-15 capture)
	local far = smooth((dist - 60) / 300)
	local grow = 1 + 4 * far
	for _, g in L.flares do
		local px = if g.size > 3 then 26 else 14
		g.gui.Size = UDim2.new(g.size * grow, px * far, g.size * grow, px * far)
		g.gui.Brightness = 2 + 12 * far
	end
	if L.strobeImg then
		L.strobeImg.ImageTransparency = if flash then 0 else 1
		L.strobeLight.Brightness = if flash then 2.4 else 0
	end

	-- the downwash: the ground under the rotor
	local hit = groundUnder(L, hub.Position, Config.WashTop + 40)
	local h = if hit then hub.Position.Y - hit.Position.Y else 1e3
	local k = math.clamp((Config.WashTop - h) / (Config.WashTop - Config.WashFull), 0, 1) ^ 1.6
	washOn += (k - washOn) * math.min(dt * 2.5, 1)
	EvacHeli.washOn, EvacHeli.washAt = washOn, rootCf.Position -- (World/TreeSway)
	local ground = if hit then hit.Position else hub.Position - Vector3.new(0, 200, 0)
	local tree = hit ~= nil and isTree(hit.Instance)
	local near = dist < 420
	local q = Quality.scale() * (if particlesOn() then 1 else 0)
	local groundCol = if hit then hit.Instance.Color else DUST
	local dustCol = DUST:Lerp(groundCol, 0.3)
	local dustSeq = ColorSequence.new(dustCol:Lerp(Color3.new(0.75, 0.72, 0.66), 0.25), dustCol)
	local flat = CFrame.new(ground)
	for _, w in L.wash do
		w.host.CFrame = flat + Vector3.new(0, w.lift, 0)
		local rate = w.rate * washOn * q * (if tree then 0.35 else 1)
		w.e.Enabled = near and rate > 0.2
		w.e.Rate = rate
		if w.e.Enabled and w.col ~= dustCol then
			w.col = dustCol
			w.e.Color = dustSeq
		end
	end
	-- floor graphics (only on open ground)
	local floorOk = near and hit ~= nil and not tree and hit.Normal.Y > 0.8
	L.patch.Size = Vector3.new(R * 2.1, 0.05, R * 2.1)
	L.patch.CFrame = flat + Vector3.new(0, 0.06, 0)
	L.patchImg.ImageTransparency = if floorOk then 1 - 0.6 * washOn else 1
	for _, rg in L.rings do
		local u = (tNow / 1.7 + rg.phase) % 1
		local d = R * (1.1 + 3.4 * u)
		rg.part.Size = Vector3.new(d, 0.05, d)
		rg.part.CFrame = flat * CFrame.Angles(0, rg.phase * 6 + u * 0.6, 0) + Vector3.new(0, 0.08, 0)
		rg.img.ImageColor3 = dustCol
		rg.img.ImageTransparency = if floorOk then 1 - (0.75 * washOn) * (1 - u) * smooth(u * 6) else 1
	end
	-- debris chips
	local chipsOn = near and washOn > 0.15 and q > 0
	local chipCf = {}
	local chipParts = {}
	for _, c in L.debris do
		if c.life >= c.ttl then
			if chipsOn and math.random() < 0.5 then
				local a = math.random() * math.pi * 2
				local r0 = R * (0.3 + math.random() * 1.1)
				local out = Vector3.new(math.cos(a), 0, math.sin(a))
				c.pos = ground + out * r0 + Vector3.new(0, 0.2, 0)
				c.vel = out * (16 + math.random() * 18) * washOn + Vector3.new(0, 5 + math.random() * 10, 0) * washOn
				c.spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 22
				c.rot = CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
				c.life, c.ttl = 0, 1.4 + math.random() * 1.2
				c.part.Color = if tree or math.random() < 0.35 then LEAF:Lerp(Color3.fromRGB(80, 62, 40), math.random()) else dustCol:Lerp(Color3.fromRGB(40, 38, 35), math.random() * 0.6)
				c.part.Transparency = 0
			else
				c.part.Transparency = 1
				continue
			end
		end
		c.life += dt
		c.vel = c.vel * (1 - math.min(dt * 1.1, 0.5)) + Vector3.new(0, -32 * dt, 0)
		c.pos += c.vel * dt
		if c.pos.Y < ground.Y + 0.05 then
			c.pos = Vector3.new(c.pos.X, ground.Y + 0.05, c.pos.Z)
			c.vel = Vector3.new(c.vel.X * 0.6, math.abs(c.vel.Y) * 0.25, c.vel.Z * 0.6)
		end
		c.rot = c.rot * CFrame.Angles(c.spin.X * dt, c.spin.Y * dt, c.spin.Z * dt)
		table.insert(chipParts, c.part)
		table.insert(chipCf, CFrame.new(c.pos) * c.rot)
	end
	if #chipParts > 0 then
		workspace:BulkMoveTo(chipParts, chipCf, Enum.BulkMoveMode.FireCFrameChanged)
	end

	-- exhausts: only when close enough to see them
	for _, e in L.exhaust do
		e.Enabled = dist < 260 and q > 0
	end

	-- the searchlight: ahead + down on the way in, sweeping the lot over the hover
	local lens = rootCf * (L.marks.Searchlight or CFrame.new(0, -1.6, -10.4))
	local look = rootCf.LookVector
	local ahead = lens.Position + Vector3.new(look.X, 0, look.Z).Unit * 70 + Vector3.new(0, -60, 0)
	local hoverG = (hover * CFrame.new(0, -24, -6)).Position
	local sweep = Vector3.new(hoverG.X, ground.Y, hoverG.Z)
		+ Vector3.new(math.sin(tNow * 0.23) * 22 + math.sin(tNow * 0.61) * 5, 0, math.sin(tNow * 0.31 + 1) * 15 - 4)
	local w = smooth((t - (Config.FlyTime - 7)) / 6)
	local aim = ahead:Lerp(sweep, w)
	local dir = (aim - lens.Position).Unit
	L.lamp.CFrame = CFrame.lookAt(lens.Position, lens.Position + dir)
	local reach = 90
	rayParams.FilterDescendantsInstances = { L.model, Fx.folder }
	local bh = workspace:Raycast(lens.Position, dir * reach, rayParams)
	local len = if bh then (bh.Position - lens.Position).Magnitude else reach
	local endPos = lens.Position + dir * len
	L.tip.CFrame = CFrame.new(endPos)
	local boost = 1 + 1.4 * smooth((dist - 60) / 200) -- far beams fade into the fog without it
	local inDust = washOn * 0.1
	for _, c in L.cone do
		local s = c.spec
		local wide = 2 * len * math.tan(math.rad(17)) * s.w1
		c.beam.Width0 = s.w0 * boost
		c.beam.Width1 = wide
		c.beam.Transparency = seq(0, math.max(s.t0 - inDust, 0), 0.55, math.max((s.t0 + s.t1) / 2 - inDust, 0), 1, s.t1)
	end
	L.moteHost.CFrame = CFrame.lookAt(lens.Position + dir * len * 0.55, endPos)
	L.moteHost.Size = Vector3.new(len * 0.35, len * 0.35, len * 0.8)
	L.motes.Rate = if near and q > 0 then (8 + 40 * washOn) * q else 0
	if L.lensImg then
		-- the lens flares when it looks at you
		local toCam = (camPos - lens.Position).Unit
		local dot = toCam:Dot(dir)
		L.lensImg.ImageTransparency = 1 - 0.95 * smooth((dot - 0.86) / 0.12)
	end

	-- sound: far thump everywhere, the near layers by distance (InverseTapered), the wash roar by how deep you stand in it
	local far = L.sounds.HeliFar
	if far then
		far.Volume = far:GetAttribute("Base") * (0.55 + 0.45 * smooth((dist - 40) / 160))
	end
	local char = me.Character
	local myRoot = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local f = 0
	if myRoot and hit and not me:GetAttribute("Aboard") then
		local d = Vector3.new(myRoot.Position.X - ground.X, 0, myRoot.Position.Z - ground.Z)
		local r = d.Magnitude / R
		if r < Config.FeelR and math.abs(myRoot.Position.Y - ground.Y) < 12 then
			f = washOn * washProfile(r)
			-- a light push outward, never into anything (and never while airborne / seated)
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum and hum.FloorMaterial ~= Enum.Material.Air and not hum.Sit and d.Magnitude > 0.5 and f > 0.1 then
				local out = d.Unit
				local move = out * Config.Push * f * dt
				rayParams.FilterDescendantsInstances = { char, L.model, Fx.folder }
				if not workspace:Raycast(myRoot.Position, out * 2.4, rayParams) then
					myRoot.CFrame += move
				end
			end
		end
	end
	if cine and cine.feel then
		f = cine.feel
	end
	feel += (f - feel) * math.min(dt * 3, 1)
	local wind = L.sounds.HeliWash
	if wind then
		wind.Volume = Config.WindVolume * feel ^ 0.8
	end
end

-- buffeting in the wash: small kicks on the FirstPerson spring (Shake setting applies), ~11 a second
local nextKick = 0
local function shake()
	if feel < 0.03 or os.clock() < nextKick then
		return
	end
	nextKick = os.clock() + 0.09
	local a = Config.Shake * feel
	FirstPerson.kick((math.random() - 0.5) * 2 * a, (math.random() - 0.5) * 1.2 * a, (math.random() - 0.5) * 1.6 * a)
end

local function find()
	local m = workspace:FindFirstChild("EvacHeli")
	if m and m:IsA("Model") and m:GetAttribute("EvacHeli") then
		return m
	end
	return nil
end

local function refresh()
	local stage = state:GetAttribute("Stage") or ""
	if stage == "" then
		teardown()
		return
	end
	local m = find()
	if live and live.model ~= m then
		teardown()
	end
	if m and not live then
		-- wait for the whole model (it replicates as one, but be safe with streaming)
		local want = m:GetAttribute("Parts") or 0
		local n = 0
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				n += 1
			end
		end
		if n < want or not m.PrimaryPart then
			task.delay(0.25, refresh)
			return
		end
		live = setup(m)
	end
end

function EvacHeli.start()
	state = ReplicatedStorage:WaitForChild("EvacHeli", 60) :: Folder
	if not state or not state:GetAttribute("On") then
		return
	end
	state:GetAttributeChangedSignal("Stage"):Connect(refresh)
	workspace.ChildAdded:Connect(function(c)
		if c.Name == "EvacHeli" then
			task.defer(refresh)
		end
	end)
	RunService:BindToRenderStep("EvacHeli", Enum.RenderPriority.Camera.Value - 1, function(dt)
		if live then
			step(dt)
			shake()
		end
	end)
	Remotes.get("EvacHeli").OnClientEvent:Connect(function(data)
		if type(data) == "table" and data.kind == "Board" and live then
			local foot = workspace:FindFirstChild("EvacLadder") :: BasePart?
			Sfx.play("HeliLadder", if foot then foot.Position else nil)
		end
	end)
	refresh()
end

return EvacHeli
