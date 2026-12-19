-- Map 3 "The Lab": the core giant (SUBJECT ZERO), drawn on every client from ReplicatedStorage.LabCore attrs (server
-- Services/LabCore) + its one-shot cues (Remotes.LabCore). Rounds 1-24: the vault tube's look at core scale - a black
-- UNLIT cut-out hung in the containment column against a glow that always sits BEHIND it from where you stand (slats
-- turned away from the camera every frame), eyes = the library slit stack (Glow5 beams + bloom + lens glare + star +
-- wisps, ZOffset so they draw through the glass); the heartbeat, cracks, frost, clamps, sweeps and the hand. Round 25:
-- the breakout (dark, one beat, eyes, cracks race, clamps go bottom-up, the column blows out in slow motion, every
-- viewport flashes, the body is REVEALED lit: wet see-through skin, steel harness, glass in its hide, torn feeding
-- tubes) and the fight's telegraphs (a glow under every fist before it lands, an arc band before a swipe, the deck
-- lighting up before a bridge goes), the chains to the anchors, the rod drop, the fall.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage.Shared.Config.LabCore)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Rig = require(script.Parent.LabCoreRig)
local Fx = require(script.Parent.Parent.FX.Fx)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)

local LabCore = {}

local player = Players.LocalPlayer
local S = Config.Giant.Scale
local K = S / 1.8 -- the vault tube's eye stack was built for a 1.8 scale giant
-- VFX library (VFX Studio plugin textures, grey on black, tinted in code) + the tube's liquid textures
local GLOW = "rbxassetid://11037544815" -- Glow5
local STAR = "rbxassetid://11037553791" -- Flare21
local LENS = "rbxassetid://100545368205823" -- lens_glare
local WISP = "rbxassetid://9841245292" -- wispy_smoke_small
local BUBBLE = "rbxassetid://137365852993189" -- acid_bubble
local MIST = "rbxassetid://83635367076619" -- acid_mist
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local EYE_CORE = Color3.fromRGB(240, 222, 255)
local EYE_GLARE = Color3.fromRGB(150, 70, 255)
local AMBER = Color3.fromRGB(255, 150, 40)
local CRACK = Color3.fromRGB(200, 220, 214)
local BLACK = Color3.new(0, 0, 0)

local state: Folder
local root: Folder -- every client part of the core lives here
local clampOrig = {} -- Clamp Id -> the parts that snap (the map's, or our own column kit's)
local built = false
local G: any = {}
local W: any = nil -- the current solved bones

local function now(): number
	return workspace:GetServerTimeNow()
end
local function attr(n: string): any
	return state:GetAttribute(n)
end
local function seq(a: number, b: number?): NumberSequence
	return NumberSequence.new(a, b or a)
end
local function dirOf(yaw: number): Vector3
	return Vector3.new(math.sin(math.rad(yaw)), 0, math.cos(math.rad(yaw)))
end
local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function part(size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, parent: Instance?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent or root
	return p
end
local function host(cf: CFrame, parent: Instance?): Part
	local h = part(Vector3.one * 0.2, cf, BLACK, nil, parent)
	h.Transparency = 1
	return h
end
local function light(parent: Instance, color: Color3, range: number, bright: number, class: string?): any
	local l = Instance.new(class or "PointLight") :: any
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, bright, false
	l.Parent = parent
	return l
end
local function emitter(props): ParticleEmitter
	local e = Fx.emitter(props)
	e.Enabled = true
	return e
end

-- ============================================================ hooks + level
local function level1(): Instance?
	local map = workspace:FindFirstChild("Map")
	return map and map:FindFirstChild("Level1")
end
local function hooksOf(kind: string): { BasePart }
	local out = {}
	local l1 = level1()
	local folder = l1 and l1:FindFirstChild("LabHooks")
	if folder then
		for _, p in folder:GetDescendants() do
			if p:IsA("BasePart") and p:GetAttribute("Kind") == kind then
				table.insert(out, p)
			end
		end
	end
	table.sort(out, function(a, b)
		return tostring(a:GetAttribute("Id") or a.Name) < tostring(b:GetAttribute("Id") or b.Name)
	end)
	return out
end
local function hook(kind: string, id: any?): BasePart?
	for _, p in hooksOf(kind) do
		if id == nil or p:GetAttribute("Id") == id or p:GetAttribute("Dir") == id then
			return p
		end
	end
	return nil
end
local function isLab(): boolean
	local l1 = level1()
	return l1 ~= nil and l1:GetAttribute("Map") == "Lab"
end

-- ============================================================ camera shake + screen
local function shake(at: Vector3, power: number, range: number)
	local cam = workspace.CurrentCamera
	local d = (cam.CFrame.Position - at).Magnitude
	local k = math.max(0, 1 - d / range) * power
	if k > 0.02 then
		FirstPerson.kick(-2.2 * k, (math.random() - 0.5) * 2.4 * k, (math.random() - 0.5) * 3 * k)
	end
end
local function playAt(name: string, at: Vector3?, vol: number?)
	local s = Sfx.play(name, at)
	if s and vol then
		s.Volume *= vol
	end
	return s
end

local screen: ScreenGui
local edge: Frame
local cc: ColorCorrectionEffect
local function flashScreen(color: Color3, alpha: number, fade: number)
	edge.BackgroundColor3 = color
	edge.BackgroundTransparency = 1 - alpha
	TweenService:Create(edge, TweenInfo.new(fade, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
end

-- ============================================================ build the column interior + the giant
local rig: any
local eyes = {}
local glare: any = {}
local slats = {}
local murk: Part
local colLight: PointLight
local fillLight: PointLight
local bubbles: ParticleEmitter
local beams = {}
local cables = {}
local chains = {}
local beacons = {}

local function buildEyes()
	local headCF = CFrame.new(G.C)
	local function e(props): ParticleEmitter
		local x = Fx.emitter(props)
		x.LightEmission, x.LightInfluence, x.LockedToPart = 1, 0, true
		x.Enabled = true
		x.Rate = 0
		return x
	end
	for _, s in { -1, 1 } do
		local p = part(Vector3.new(0.55 * S, 0.06, 0.06), headCF, Color3.fromRGB(8, 6, 12), Enum.Material.Neon)
		local att = Instance.new("Attachment")
		att.Parent = p
		local bloom = e({ Texture = GLOW, Color = ColorSequence.new(EYE_GLARE), Size = seq(1), Lifetime = NumberRange.new(0.12), ZOffset = 6, Speed = NumberRange.new(0) })
		bloom.Parent = att
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(-0.3 * S, 0, 0), Vector3.new(0.3 * S, 0, 0)
		a0.Parent, a1.Parent = p, p
		local core = Instance.new("Beam")
		core.Attachment0, core.Attachment1 = a0, a1
		core.Texture = GLOW
		core.FaceCamera, core.LightEmission, core.LightInfluence = true, 1, 0
		core.Segments, core.ZOffset, core.TextureSpeed = 20, 6.2, 0
		core.Color = ColorSequence.new(EYE_CORE, Color3.fromRGB(205, 160, 255))
		core.Transparency = NumberSequence.new(1)
		core.Parent = p
		local wisp = Fx.emitter({
			Texture = WISP, Color = ColorSequence.new(EYE_CORE, EYE_GLARE), LightEmission = 1, LightInfluence = 0,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4 * K), NumberSequenceKeypoint.new(1, 2.4 * K) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, 0.45), NumberSequenceKeypoint.new(1, 1) }),
			Lifetime = NumberRange.new(1.0, 1.8), Speed = NumberRange.new(0.8 * K, 1.8 * K), Acceleration = Vector3.new(0, 1.4 * K, 0), Drag = 1,
			SpreadAngle = Vector2.new(18, 18), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-50, 50), Rate = 0,
			Enabled = true, EmissionDirection = Enum.NormalId.Front, ZOffset = 6,
		})
		wisp.Parent = att
		table.insert(eyes, { p = p, s = s, bloom = bloom, core = core, wisp = wisp })
	end
	local gh = host(headCF)
	local gA, gB, gC = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Attachment")
	gA.Position, gB.Position = Vector3.new(-5.5 * K, 0, 0), Vector3.new(5.5 * K, 0, 0)
	gA.Parent, gB.Parent, gC.Parent = gh, gh, gh
	local streak = Instance.new("Beam")
	streak.Attachment0, streak.Attachment1 = gA, gB
	streak.Texture = GLOW
	streak.FaceCamera, streak.LightEmission, streak.LightInfluence = true, 1, 0
	streak.Width0, streak.Width1, streak.Segments, streak.ZOffset = 0.35 * K, 0.35 * K, 20, 7
	streak.TextureMode, streak.TextureLength, streak.TextureSpeed = Enum.TextureMode.Stretch, 1, 0
	streak.Color = ColorSequence.new(EYE_GLARE)
	streak.Transparency = NumberSequence.new(1)
	streak.Parent = gh
	local lens = e({ Texture = LENS, Color = ColorSequence.new(Color3.fromRGB(200, 150, 255)), Size = seq(5 * K), Lifetime = NumberRange.new(0.15), ZOffset = 7.5, Speed = NumberRange.new(0) })
	lens.Parent = gC
	local star = e({ Texture = STAR, Color = ColorSequence.new(EYE_CORE, EYE_GLARE), Size = NumberSequence.new(3 * K, 9 * K),
		Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.45), ZOffset = 7.6, Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360) })
	star.Parent = gC
	local l = light(gC, EYE_GLARE, 26, 0)
	glare = { host = gh, streak = streak, lens = lens, star = star, light = l }
	-- the searchlight: two long soft beams out of the eyes along the gaze + a spot from the head
	for _, ey in eyes do
		local b0, b1 = Instance.new("Attachment"), Instance.new("Attachment")
		b0.Parent, b1.Parent = ey.p, ey.p
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = b0, b1
		b.Texture = GLOW
		b.FaceCamera, b.LightEmission, b.LightInfluence = true, 1, 0
		b.Width0, b.Width1, b.Segments, b.ZOffset = 0.8, 16, 24, 0.5
		b.TextureMode, b.TextureSpeed = Enum.TextureMode.Stretch, 0
		b.Color = ColorSequence.new(EYE_CORE, EYE_GLARE)
		b.Transparency = NumberSequence.new(1)
		b.Parent = ey.p
		table.insert(beams, { b = b, a1 = b1 })
	end
	local spot = light(gh, Color3.fromRGB(210, 170, 255), 160, 0, "SpotLight")
	spot.Angle, spot.Face = 14, Enum.NormalId.Front
	glare.spot = spot
end

local function buildColumn()
	local C, R = G.C, G.colR
	-- the glow: curved slats on the far side of the column from the camera (turned every frame), 4 rows: brightest at
	-- the bottom (backlit from the pool) and behind the body's middle, falling off to the sides and up = a halo round
	-- the cut-out, never a flat card. Nothing of ours sits IN FRONT of the body (a murk shell tinted it grey-green).
	local ROWS = { { 4, 14, 1.0 }, { 18, 14, 0.88 }, { 32, 14, 0.74 }, { 46, 16, 0.52 } } -- (upper rows lifted: seen from the S wing floor, under the decks, the chest + head read too)
	for k = 0, 25 do
		local a = -88 + k * (176 / 25)
		local side = math.cos(math.rad(a) * 0.9) ^ 1.2
		for _, row in ROWS do
			local p = part(Vector3.new(2 * math.pi * (R - 1.2) / 50 + 0.12, row[2] + 0.05, 0.15), CFrame.new(C), BLACK, Enum.Material.Neon)
			table.insert(slats, { p = p, a = math.rad(a), y = row[1] + row[2] / 2, k = row[3] * (0.35 + 0.65 * side) })
		end
	end
	murk = part(Vector3.new(0.2, 2 * (R - 1.4), 2 * (R - 1.4)), CFrame.new(C + Vector3.new(0, 4.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(10, 26, 22), Enum.Material.Neon, nil, Enum.PartType.Cylinder)
	-- the haze: a soft FaceCamera glow column at the back of the glass (a halo round the cut-out, no slat edges)
	local hz = host(CFrame.new(C))
	G.hazeHost = hz
	local h0, h1 = Instance.new("Attachment"), Instance.new("Attachment")
	h0.Position, h1.Position = Vector3.new(0, 3, 0), Vector3.new(0, 60, 0)
	h0.Parent, h1.Parent = hz, hz
	local haze = Instance.new("Beam")
	haze.Attachment0, haze.Attachment1 = h0, h1
	haze.Texture = GLOW
	haze.FaceCamera, haze.LightEmission, haze.LightInfluence = true, 1, 0
	haze.Width0, haze.Width1, haze.Segments = 2 * R + 6, 2 * R - 4, 24
	haze.TextureMode, haze.TextureLength, haze.TextureSpeed = Enum.TextureMode.Stretch, 1, 0
	haze.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 0.85) })
	haze.Parent = hz
	G.haze = haze
	-- glass cues of our own (two thin highlight streaks on the near side): the map's column glass is pushed toward
	-- clear while it is held (a lit tinted glass in front turned the black cut-out grey-green)
	G.streaks = {}
	for _, off in { -38, 31 } do
		local st = part(Vector3.new(0.07, 44, 0.3), CFrame.new(C), Color3.fromRGB(200, 235, 230), Enum.Material.Neon)
		st.Transparency = 0.9
		table.insert(G.streaks, { p = st, a = math.rad(off) })
	end
	-- (map3 core review C7: at range 60 the column's red light washed every deck + viewport red at round 24; 30 keeps it
	-- on the column + the collar, the decks stay dark-but-readable)
	colLight = light(host(CFrame.new(C + Vector3.new(0, 30, 0))), Color3.new(1, 1, 1), 30, 0)
	fillLight = light(host(CFrame.new(C + Vector3.new(0, 20, 0))), Color3.fromRGB(150, 210, 230), 50, 0)
	bubbles = emitter({
		Texture = BUBBLE, Color = ColorSequence.new(Color3.fromRGB(110, 170, 140)), LightEmission = 0.3, LightInfluence = 0.2,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.7, 0.8), NumberSequenceKeypoint.new(1, 0.9) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(0.1, 0.35), NumberSequenceKeypoint.new(0.85, 0.45), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(8, 11), Speed = NumberRange.new(5, 7), Acceleration = Vector3.new(0, 0.8, 0),
		SpreadAngle = Vector2.new(6, 6), Rate = 40, Shape = Enum.ParticleEmitterShape.Cylinder,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, EmissionDirection = Enum.NormalId.Top, Drag = 0.2,
	})
	local bh = host(CFrame.new(C + Vector3.new(0, 4.5, 0)))
	bh.Size = Vector3.new(2 * R - 3, 0.2, 2 * R - 3)
	bubbles.Parent = bh
	local churn = emitter({
		Texture = MIST, Color = ColorSequence.new(Color3.fromRGB(50, 120, 100)), LightEmission = 0.2, LightInfluence = 0.2,
		Size = NumberSequence.new(8, 14), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.9), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(7, 9), Speed = NumberRange.new(2, 3.5), Rate = 4, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-10, 10),
		Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
	})
	churn.Parent = bh
	G.churn = churn
	-- the restraint beacons on the top collar (alarm rounds, breakout): 4 red domes with spinning spots, off
	for k = 0, 3 do
		local a = k * 90 + 45
		local pos = C + dirOf(a) * (R + 1.5) + Vector3.new(0, 62, 0)
		local h = host(CFrame.new(pos))
		local dome = part(Vector3.new(1.6, 1.2, 1.6), CFrame.new(pos), Color3.fromRGB(60, 10, 8), Enum.Material.Neon, nil, Enum.PartType.Ball)
		local sp = light(h, Color3.fromRGB(255, 40, 30), 30, 0, "SpotLight") -- (review C7: 30, aimed at the column, not the decks)
		sp.Angle, sp.Face = 35, Enum.NormalId.Front
		table.insert(beacons, { h = h, dome = dome, spot = sp, pos = pos, a = k * 1.7, yaw = a })
	end
end

-- feeding lines: socket on its back -> a point on the column's top collar (held); torn and hanging when born
local CABLE_SEGS = 9
local cableParts, cableCFs = {}, {}
local function buildCables()
	for i, sk in Rig.SOCKETS do
		local c = { bone = sk[1], off = sk[2], back = (i - (#Rig.SOCKETS + 1) / 2) * 22, segs = {}, r = 0.35 + 0.1 * (i % 3), sag = 7 + 2 * (i % 4), hang = 9 + 3 * (i % 3), ph = i * 1.3 }
		for _ = 1, CABLE_SEGS do
			local p = part(Vector3.new(c.r * 2, c.r * 2, 1), CFrame.identity, BLACK, Enum.Material.Neon)
			table.insert(c.segs, p)
			table.insert(cableParts, p)
			table.insert(cableCFs, CFrame.identity)
		end
		table.insert(cables, c)
	end
end

-- chains: big dark links along a sagging curve (from a body point to a fixed point); `drop` > 0 = falling after a snap
local LINK = 2.6
local function chainNew(n: number): any
	local c = { links = {}, drop = 0, dropV = 0 }
	for i = 1, n do
		local p = part(Vector3.new(0.7, 1.2, LINK + 0.7), CFrame.identity, BLACK, Enum.Material.Neon)
		p.Name = "Link" .. i
		table.insert(c.links, p)
	end
	return c
end
local function chainSet(c: any, a: Vector3, b: Vector3, sag: number, born: boolean)
	local n = #c.links
	local m = (a + b) / 2 - Vector3.new(0, sag, 0)
	local prev = a
	for i = 1, n do
		local u = i / n
		local pt = a * (1 - u) ^ 2 + m * 2 * u * (1 - u) + b * u * u
		if c.drop > 0 then
			pt -= Vector3.new(0, c.drop * (1 - u * 0.3), 0)
		end
		local mid = (prev + pt) / 2
		local look = if (pt - prev).Magnitude > 1e-3 then CFrame.lookAt(mid, pt) else CFrame.new(mid)
		local link = c.links[i]
		link.CFrame = look * CFrame.Angles(0, 0, if i % 2 == 0 then math.rad(90) else 0)
		if born then
			link.Material, link.Color = Enum.Material.Metal, Color3.fromRGB(64, 66, 70)
		end
		prev = pt
	end
end

local function build()
	built = true
	root = Instance.new("Folder")
	root.Name = "LabCoreFX"
	root.Parent = workspace
	G.C = attr("C") or Config.Geo.Centre
	G.colR = attr("ColR") or Config.Geo.ColumnR
	G.F = attr("F") or G.C.Y + 24
	G.R = attr("R") or Config.Geo.Radius
	G.hang = G.C.Y + Config.Giant.HangLift + Config.Giant.SoleBelowPelvis * S
	G.yaw = attr("Face") or 180
	rig = Rig.build(root, S)
	buildEyes()
	buildColumn()
	buildCables()
	for _, n in { "BackL", "BackR", "WristL", "WristR" } do
		chains[n] = chainNew(if string.find(n, "Back") then 8 else 6)
	end
	screen = Instance.new("ScreenGui")
	screen.Name = "LabCore"
	screen.IgnoreGuiInset = true
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 4
	screen.Parent = player:WaitForChild("PlayerGui")
	edge = Instance.new("Frame")
	edge.Size = UDim2.fromScale(1, 1)
	edge.BackgroundTransparency = 1
	edge.BorderSizePixel = 0
	edge.Parent = screen
	-- the reveal's boss lights (driven in update while the body is born)
	G.rimHost = host(CFrame.new(G.C))
	G.rim = light(G.rimHost, Color3.fromRGB(170, 215, 255), 60, 9, "SpotLight")
	G.rim.Angle, G.rim.Face, G.rim.Shadows = 40, Enum.NormalId.Front, true
	G.underHost = host(CFrame.new(G.C))
	G.under = light(G.underHost, Color3.fromRGB(255, 140, 60), 55, 2.5, "SpotLight")
	G.under.Angle, G.under.Face = 60, Enum.NormalId.Front
	G.rim.Enabled, G.under.Enabled = false, false
	G.backHost = host(CFrame.new(G.C))
	G.back = light(G.backHost, Color3.fromRGB(140, 195, 225), 22, 0.9)
	G.back.Enabled = false
	-- the map's column glass (transparent parts round the column), pushed toward clear while held
	G.glass = {}
	local l1 = level1()
	if l1 then
		for _, p in l1:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency > 0.2 and p.Transparency < 0.95 and not p:IsDescendantOf(l1:FindFirstChild("LabHooks") or p) then
				local d = flat(p.Position - G.C).Magnitude
				local column = (d > G.colR - 4 and d < G.colR + 4) or (d < 2 and math.max(p.Size.Y, p.Size.Z) >= 2 * G.colR - 2)
				if column and p.Size.Magnitude > 6 and p.Position.Y > G.C.Y and p.Position.Y < G.F + 60 then
					table.insert(G.glass, p)
				end
			end
		end
	end
	-- no column in the map yet (S1's shell is walls + hooks): build our own containment column round the giant, so the
	-- glass, collars and the 6 clamps that snap r19-24 exist. Skipped as soon as the map dresses its own column glass.
	G.ownGlass = {}
	if #G.glass == 0 then
		local H = 62
		local g = part(Vector3.new(H, 2 * G.colR, 2 * G.colR), CFrame.new(G.C + Vector3.new(0, H / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(70, 96, 104), Enum.Material.SmoothPlastic, nil, Enum.PartType.Cylinder)
		g.Transparency, g.Reflectance = 0.9, 0.1
		table.insert(G.ownGlass, g)
		G.kit = {} -- (gone with the glass at the blowout; the base collar stays as the plinth)
		for _, y in { 1.5, H - 1.5 } do
			local collar = part(Vector3.new(3, 2 * G.colR + 3, 2 * G.colR + 3), CFrame.new(G.C + Vector3.new(0, y, 0)) * CFrame.Angles(0, 0, math.rad(90)),
				Color3.fromRGB(46, 48, 52), Enum.Material.Metal, nil, Enum.PartType.Cylinder)
			if y > 2 then
				table.insert(G.kit, collar)
			end
		end
		for _, h in hooksOf("Clamp") do
			local out = flat(h.Position - G.C)
			out = if out.Magnitude > 0.1 then out.Unit else Vector3.xAxis
			local base = Vector3.new(G.C.X, h.Position.Y, G.C.Z) + out * (G.colR + 1.2)
			local cf = CFrame.lookAt(base, base + out)
			local jaw = part(Vector3.new(5, 3.2, 2.4), cf, Color3.fromRGB(196, 150, 40), Enum.Material.Metal) -- amber hazard paint
			local bolt = part(Vector3.new(2.2, 2.2, 3.4), cf * CFrame.new(0, 0, -1.6), Color3.fromRGB(46, 48, 52), Enum.Material.Metal)
			local band = part(Vector3.new(0.7, 2 * G.colR + 0.8, 2 * G.colR + 0.8), CFrame.new(Vector3.new(G.C.X, h.Position.Y, G.C.Z)) * CFrame.Angles(0, 0, math.rad(90)),
				Color3.fromRGB(40, 42, 46), Enum.Material.Metal, nil, Enum.PartType.Cylinder)
			clampOrig[h:GetAttribute("Id")] = { jaw, bolt } -- (the band stays: only the jaw tears off)
			table.insert(G.kit, jaw)
			table.insert(G.kit, bolt)
			table.insert(G.kit, band)
		end
	end
	cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "LabCoreCC"
	cc.Parent = Lighting
end

-- ============================================================ cracks, frost, vapour, clamps (map-side state)
local cracksBuilt = {} -- [dir] = level drawn
local function crackLines(cf: CFrame, w: number, h: number, level: number, rng: Random): { Part }
	local out = {}
	local hit = cf * CFrame.new(rng:NextNumber(-w * 0.2, w * 0.2), rng:NextNumber(-h * 0.15, h * 0.2), 0)
	local spokes = if level >= 2 then 11 else 5
	for k = 1, spokes do
		local ang = (k / spokes) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local dir = Vector3.new(math.cos(ang), math.sin(ang), 0)
		local p0 = Vector3.zero
		local th = if level >= 2 then 0.16 else 0.09
		for j = 1, (if level >= 2 then 5 else 3) do
			local len = rng:NextNumber(0.8, 2.6) * (if level >= 2 then 1.4 else 1) * (1.2 - j * 0.12)
			dir = (dir + Vector3.new(rng:NextNumber(-0.5, 0.5), rng:NextNumber(-0.5, 0.5), 0)).Unit
			local p1 = p0 + dir * len
			if math.abs(p1.X) > w / 2 or math.abs(p1.Y) > h / 2 then
				break
			end
			local a, b = (hit * CFrame.new(p0)).Position, (hit * CFrame.new(p1)).Position
			local cp = part(Vector3.new(th, th, len), CFrame.lookAt((a + b) / 2, b), CRACK, Enum.Material.Neon)
			cp.Transparency = 0.45
			table.insert(out, cp)
			p0 = p1
			th *= 0.8
		end
	end
	if level >= 2 then -- the web rings
		for ring = 1, 2 do
			local rr = ring * 2.4
			for k = 0, 9 do
				if rng:NextNumber() < 0.75 then
					local a0, a1 = k / 10 * math.pi * 2, (k + 1) / 10 * math.pi * 2
					local q0 = (hit * CFrame.new(math.cos(a0) * rr, math.sin(a0) * rr, 0)).Position
					local q1 = (hit * CFrame.new(math.cos(a1) * rr, math.sin(a1) * rr * 0.8, 0)).Position
					local cp = part(Vector3.new(0.08, 0.08, (q1 - q0).Magnitude), CFrame.lookAt((q0 + q1) / 2, q1), CRACK, Enum.Material.Neon)
					cp.Transparency = 0.55
					table.insert(out, cp)
				end
			end
		end
	end
	return out
end
local function drawCracks(dir: string, level: number, animate: boolean)
	local have = cracksBuilt[dir] or 0
	if level <= have then
		return
	end
	cracksBuilt[dir] = level
	local v = hook("Viewport", dir)
	if not v then
		return
	end
	local rng = Random.new(#dir * 31 + level)
	-- on the core side of the window (the hook faces out: -Z of it points into the core)
	local cf = v.CFrame * CFrame.new(0, 0, 0.35) * CFrame.Angles(0, math.pi, 0)
	local lines = crackLines(cf, v.Size.X, v.Size.Y, level, rng)
	if level >= 3 then
		-- a chunk out: a dense edge, cold vapour leaking, shards on the floor under it
		local more = crackLines(cf * CFrame.new(v.Size.X * 0.15, -v.Size.Y * 0.1, 0), v.Size.X * 0.6, v.Size.Y * 0.6, 2, rng)
		for _, l in more do
			table.insert(lines, l)
		end
		local h = host(v.CFrame * CFrame.new(0, -v.Size.Y * 0.1, 0))
		local leak = emitter({ Texture = MIST, Color = ColorSequence.new(Color3.fromRGB(170, 200, 205)), LightInfluence = 0.6,
			Size = NumberSequence.new(3, 9), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.8), NumberSequenceKeypoint.new(1, 1) }),
			Lifetime = NumberRange.new(3, 5), Speed = NumberRange.new(2, 4), Acceleration = Vector3.new(0, -1.2, 0), Rate = 6,
			EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(25, 25), Rotation = NumberRange.new(0, 360) })
		leak.Parent = h
		for k = 1, 9 do
			local p = part(Vector3.new(0.15, math.random() * 1.6 + 0.6, math.random() * 1.6 + 0.5),
				CFrame.new((v.CFrame * CFrame.new((k - 5) * 1.3, -v.Size.Y / 2 - 0.2, -1.5 - math.random() * 3)).Position) * CFrame.Angles(math.random() * 3, math.random() * 3, math.random() * 3),
				Color3.fromRGB(150, 190, 185), Enum.Material.Ice)
			p.Transparency = 0.35
		end
	end
	if animate then
		for i, l in lines do
			local t = l.Transparency
			l.Transparency = 1
			task.delay(i * 0.02, function()
				l.Transparency = t
			end)
		end
		playAt("TubeCrack", v.Position, 1.2)
		playAt("IceCrack", v.Position)
		shake(v.Position, 0.5, 60)
	end
end

local frost = {}
local function drawFrost(k: number)
	if k <= 0 or #frost > 0 then
		return
	end
	local v = hook("Viewport", "S")
	if not v then
		return
	end
	local rng = Random.new(4)
	for _ = 1, 14 do
		local side = rng:NextInteger(1, 4)
		local x = if side == 1 then -v.Size.X / 2 elseif side == 2 then v.Size.X / 2 else rng:NextNumber(-v.Size.X / 2, v.Size.X / 2)
		local y = if side == 3 then -v.Size.Y / 2 elseif side == 4 then v.Size.Y / 2 else rng:NextNumber(-v.Size.Y / 2, v.Size.Y / 2)
		local s = rng:NextNumber(2.5, 6)
		local p = part(Vector3.new(s, s * rng:NextNumber(0.5, 1), 0.1), v.CFrame * CFrame.new(x * 0.85, y * 0.85, -0.3) * CFrame.Angles(0, 0, rng:NextNumber(0, 3)),
			Color3.fromRGB(215, 235, 245), Enum.Material.SmoothPlastic)
		p.Transparency = 1
		TweenService:Create(p, TweenInfo.new(4, Enum.EasingStyle.Quad), { Transparency = 0.72 }):Play()
		table.insert(frost, p)
	end
end

local vapour: ParticleEmitter? = nil
local function setVapour(on: boolean)
	if on and not vapour then
		local v = hook("Viewport", "S")
		if not v then
			return
		end
		local h = host(v.CFrame * CFrame.new(0, -v.Size.Y / 2 + 1, 1.5))
		h.Size = Vector3.new(v.Size.X * 0.8, 0.2, 0.5)
		vapour = emitter({ Texture = MIST, Color = ColorSequence.new(Color3.fromRGB(190, 215, 225)), LightInfluence = 0.5, LightEmission = 0.1,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 9) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.82), NumberSequenceKeypoint.new(1, 1) }),
			Lifetime = NumberRange.new(5, 8), Speed = NumberRange.new(1.5, 3), Acceleration = Vector3.new(0, -0.6, 0), Rate = 5,
			EmissionDirection = Enum.NormalId.Back, SpreadAngle = Vector2.new(30, 10), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-8, 8) })
		;(vapour :: ParticleEmitter).Parent = h
	elseif not on and vapour then
		vapour.Enabled = false
	elseif on and vapour then
		vapour.Enabled = true
	end
end

-- the clamps: hide the map's clamp parts locally (whatever sits in the Clamp hook's box), throw a copy, leave a stump
local snapped = {}
local stumps = {}
local function clampParts(h: BasePart): { BasePart }
	local id = h:GetAttribute("Id")
	if clampOrig[id] then
		return clampOrig[id]
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { h.Parent, root }
	local out = {}
	for _, p in workspace:GetPartBoundsInBox(h.CFrame, h.Size + Vector3.new(0.4, 0.4, 0.4), params) do
		if p.Anchored and p.Size.Magnitude < h.Size.Magnitude * 1.6 and not p:IsA("Terrain") then
			table.insert(out, p)
		end
	end
	clampOrig[id] = out
	return out
end
local function snapClamp(id: number, loud: boolean)
	if snapped[id] then
		return
	end
	snapped[id] = true
	local h = hook("Clamp", id)
	if not h then
		return
	end
	local out = flat(h.Position - G.C)
	out = if out.Magnitude > 0.1 then out.Unit else Vector3.xAxis
	for _, p in clampParts(h) do
		p.LocalTransparencyModifier = 1
		if loud and p.Archivable then
			local c = p:Clone()
			c:ClearAllChildren()
			c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch = false, true, false, false
			c.LocalTransparencyModifier = 0
			c.Parent = root
			c.AssemblyLinearVelocity = out * math.random(30, 50) + Vector3.new(0, math.random(15, 30), 0)
			c.AssemblyAngularVelocity = Vector3.new(math.random() * 8 - 4, math.random() * 8 - 4, math.random() * 8 - 4)
			Debris:AddItem(c, 8)
		end
	end
	-- the stump: a torn bracket, sparking now and then
	local stub = part(Vector3.new(2.4, 2.4, 3), h.CFrame * CFrame.new(0, 0, 0.6), Color3.fromRGB(40, 40, 44), Enum.Material.Metal)
	local att = Instance.new("Attachment")
	att.Parent = stub
	att.CFrame = CFrame.lookAt(Vector3.zero, stub.CFrame:VectorToObjectSpace(out))
	local sp = emitter({ Texture = SPARK, Color = ColorSequence.new(Color3.fromRGB(255, 225, 160)), LightEmission = 1,
		Size = NumberSequence.new(0.35, 0.03), Lifetime = NumberRange.new(0.3, 0.8), Speed = NumberRange.new(10, 22),
		SpreadAngle = Vector2.new(50, 50), Acceleration = Vector3.new(0, -50, 0), Drag = 1.5, Rate = 0, EmissionDirection = Enum.NormalId.Front })
	sp.Parent = att
	local l = light(att, Color3.fromRGB(255, 210, 150), 16, 0)
	table.insert(stumps, { e = sp, l = l, next = os.clock() + math.random() * 2, pos = stub.Position })
	if loud then
		sp:Emit(80)
		l.Brightness = 8
		playAt("ChainSnap", h.Position, 1.6)
		playAt("MetalSlam", h.Position, 1.4)
		playAt("VaultArc", h.Position)
		playAt("AsylumSlamFar", nil, 0.6)
		shake(h.Position, 1.4, 140)
		flashScreen(Color3.fromRGB(255, 230, 200), 0.12, 0.4)
	end
end

-- ============================================================ telegraphs + impacts (fight)
local function disc(pos: Vector3, radius: number, color: Color3, t: number): Part
	return part(Vector3.new(0.2, 2 * radius, 2 * radius), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), color, Enum.Material.Neon, nil, Enum.PartType.Cylinder)
end
local dust = Fx.emitter({ Texture = MIST, Color = ColorSequence.new(Color3.fromRGB(120, 118, 112)), LightInfluence = 0.7, LightEmission = 0.05,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 12) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(1.4, 2.6), Speed = NumberRange.new(14, 30), Drag = 3, Acceleration = Vector3.new(0, 2, 0),
	SpreadAngle = Vector2.new(80, 10), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40) })
local grit = Fx.emitter({ Texture = SPARK, Color = ColorSequence.new(Color3.fromRGB(90, 86, 80)), LightInfluence = 1,
	Size = NumberSequence.new(0.5, 0.2), Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(18, 40),
	SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0, -80, 0), Drag = 0.5 })
local sparks = Fx.emitter({ Texture = SPARK, Color = ColorSequence.new(Color3.fromRGB(255, 225, 160)), LightEmission = 1,
	Size = NumberSequence.new(0.4, 0.03), Lifetime = NumberRange.new(0.3, 0.9), Speed = NumberRange.new(14, 34),
	SpreadAngle = Vector2.new(70, 70), Acceleration = Vector3.new(0, -60, 0), Drag = 1.2 })

local tele = {} -- live telegraphs: { parts, light, hit, kind, ... }
-- the deck under a server point (the server aims at feet height: a disc there sat INSIDE the bridge slab, unseen)
local function deck(pos: Vector3): Vector3
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local skip: { Instance } = { root }
	local boss = workspace:FindFirstChild("SubjectZero")
	if boss then
		table.insert(skip, boss)
	end
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(skip, p.Character)
		end
	end
	rp:AddToFilter(skip)
	local r = workspace:Raycast(pos + Vector3.new(0, 6, 0), Vector3.new(0, -12, 0), rp)
	return if r then r.Position else pos
end
local function teleSlam(pos: Vector3, radius: number, hit: number)
	pos = deck(pos)
	local base = pos + Vector3.new(0, 0.12, 0)
	local d = disc(base, radius, AMBER, 0)
	d.Transparency = 1
	local ring = disc(base + Vector3.new(0, 0.05, 0), radius + 0.8, Color3.fromRGB(255, 90, 30), 0)
	ring.Transparency = 1
	local core = disc(base + Vector3.new(0, 0.1, 0), radius * 0.35, Color3.fromRGB(255, 230, 180), 0)
	core.Transparency = 1
	local h = host(CFrame.new(base + Vector3.new(0, 3, 0)))
	local l = light(h, AMBER, radius * 2.2, 0)
	local motes = emitter({ Texture = SPARK, Color = ColorSequence.new(AMBER), LightEmission = 1, Size = NumberSequence.new(0.5, 0),
		Lifetime = NumberRange.new(0.6, 1.1), Speed = NumberRange.new(2, 6), Rate = 30, Shape = Enum.ParticleEmitterShape.Cylinder,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, EmissionDirection = Enum.NormalId.Top })
	h.Size = Vector3.new(radius * 1.6, 0.2, radius * 1.6)
	motes.Parent = h
	table.insert(tele, { kind = "slam", parts = { d, ring, core, h }, d = d, ring = ring, core = core, l = l, motes = motes, hit = hit, start = now(), r = radius })
	playAt("QuakeStrain", pos, 0.8)
end
local function teleArc(origin: Vector3, yaw0: number, yaw1: number, reach: number, hit: number)
	local ps = {}
	local n = 12
	local r0 = math.max(G.colR, 6)
	for i = 0, n - 1 do
		local a = yaw0 + (yaw1 - yaw0) * (i + 0.5) / n
		local mid = origin + dirOf(a) * (r0 + reach) / 2
		local w = 2 * math.pi * ((r0 + reach) / 2) * math.abs(yaw1 - yaw0) / 360 / n + 0.4
		local p = part(Vector3.new(w, 0.2, reach - r0), CFrame.lookAt(mid, mid + dirOf(a)) + Vector3.new(0, 0.15, 0), AMBER, Enum.Material.Neon)
		p.Transparency = 1
		table.insert(ps, p)
	end
	table.insert(tele, { kind = "arc", parts = ps, hit = hit, start = now() })
	playAt("BossSweepBreath", origin, 1)
end
local function teleSlab(cf: CFrame, size: Vector3, hit: number)
	local p = part(Vector3.new(size.X + 0.4, 0.3, size.Z + 0.4), cf * CFrame.new(0, size.Y / 2 + 0.2, 0), AMBER, Enum.Material.Neon)
	p.Transparency = 1
	local h = host(cf * CFrame.new(0, 3, 0))
	local l = light(h, AMBER, math.max(size.X, size.Z), 0)
	table.insert(tele, { kind = "slab", parts = { p, h }, d = p, l = l, hit = hit, start = now() })
	playAt("QuakeDraw", cf.Position)
end
local function updateTele()
	local t = now()
	for i = #tele, 1, -1 do
		local e = tele[i]
		local u = math.clamp((t - e.start) / math.max(e.hit - e.start, 0.1), 0, 1)
		local k = u ^ 1.6
		if t > e.hit + 0.25 then
			for _, p in e.parts do
				p:Destroy()
			end
			table.remove(tele, i)
		elseif e.kind == "slam" then
			local pulse = 0.5 + 0.5 * math.sin(t * (6 + 18 * k))
			e.d.Transparency = 0.86 - 0.36 * k
			e.ring.Transparency = 0.7 - 0.4 * k * pulse
			e.core.Transparency = 0.9 - 0.6 * k
			e.core.Size = Vector3.new(0.2, 2 * e.r * (0.2 + 0.8 * k), 2 * e.r * (0.2 + 0.8 * k))
			e.l.Brightness = 3 * k
		elseif e.kind == "arc" then
			for _, p in e.parts do
				p.Transparency = 0.85 - 0.4 * k * (0.6 + 0.4 * math.sin(t * 14))
			end
		elseif e.kind == "slab" then
			e.d.Transparency = 0.8 - 0.45 * k * (0.6 + 0.4 * math.sin(t * 12))
			e.l.Brightness = 3 * k
		end
	end
end

local function impact(kind: string, pos: Vector3, radius: number)
	Fx.burst(dust, pos + Vector3.new(0, 0.5, 0), Vector3.yAxis, if kind == "fall" then 40 else 18)
	Fx.burst(grit, pos + Vector3.new(0, 0.5, 0), Vector3.yAxis, 26)
	local wave = disc(pos + Vector3.new(0, 0.3, 0), 2, Color3.fromRGB(255, 200, 150), 0)
	wave.Transparency = 0.3
	TweenService:Create(wave, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Size = Vector3.new(0.2, radius * 2.6, radius * 2.6), Transparency = 1 }):Play()
	Debris:AddItem(wave, 0.6)
	local h = host(CFrame.new(pos + Vector3.new(0, 4, 0)))
	local l = light(h, Color3.fromRGB(255, 200, 140), radius * 3, 5)
	TweenService:Create(l, TweenInfo.new(0.6), { Brightness = 0 }):Play()
	Debris:AddItem(h, 0.7)
	if kind == "slam" or kind == "fall" then
		playAt("BossSlam", pos, 1.3)
		playAt("GroundCrack", pos)
		shake(pos, if kind == "fall" then 2.6 else 1.6, Config.Fight.Slam.Shake * 3)
	elseif kind == "swipe" then
		playAt("BossSweepHit", pos)
		shake(pos, 0.8, 60)
	elseif kind == "debris" then
		playAt("DebrisFall", pos, 1.4)
		playAt("BossBoom", pos)
		shake(pos, 1.2, 120)
	end
end

-- ============================================================ lights in the core (dim for the breakout, amber fight)
local cached: { [Light]: { b: number, c: Color3 } }? = nil
local emergency = {}
local function coreLights(): { Light }
	local out = {}
	local l1 = level1()
	if not l1 then
		return out
	end
	for _, l in l1:GetDescendants() do
		if l:IsA("Light") then
			local p = l.Parent
			local pos = if p and p:IsA("BasePart") then p.Position elseif p and p:IsA("Attachment") then p.WorldPosition else nil
			if pos and flat(pos - G.C).Magnitude < G.R + 14 then
				table.insert(out, l)
			end
		end
	end
	return out
end
local function dimCore(k: number, tint: Color3?)
	if not cached then
		cached = {}
		for _, l in coreLights() do
			(cached :: any)[l] = { b = l.Brightness, c = l.Color }
		end
	end
	for l, v in cached :: any do
		l.Brightness = v.b * k
		l.Color = if tint then v.c:Lerp(tint, 0.65) else v.c
	end
end
local function restoreCore()
	if cached then
		for l, v in cached do
			l.Brightness, l.Color = v.b, v.c
		end
		cached = nil
	end
end
local function emergencyOn(on: boolean)
	if on and #emergency == 0 then
		for k = 0, 7 do
			local a = k * 45 + 10
			local pos = G.C + dirOf(a) * (G.R - 4) + Vector3.new(0, (G.F - G.C.Y) + (if k % 2 == 0 then 12 else 30), 0)
			local h = host(CFrame.new(pos))
			table.insert(emergency, { l = light(h, AMBER, 55, 1.6), h = h, a = a })
		end
		-- a cold underlight from the pit: the only light on its wet skin from below
		fillLight.Brightness = 0.8
	elseif not on then
		for _, e in emergency do
			e.h:Destroy()
		end
		table.clear(emergency)
		fillLight.Brightness = 0
	end
end

-- ============================================================ shards (the blow-out, slow motion)
local shards = {}
local slowUntil = 0
local function blowout()
	local C, R = G.C, G.colR
	for i = 1, 70 do
		local a = math.random() * math.pi * 2
		local y = C.Y + 6 + math.random() * 52
		local pos = Vector3.new(C.X + math.cos(a) * R, y, C.Z + math.sin(a) * R)
		local p = part(Vector3.new(0.15, math.random() * 2.5 + 0.8, math.random() * 2.5 + 0.8), CFrame.new(pos) * CFrame.Angles(math.random() * 6, math.random() * 6, 0),
			Color3.fromRGB(170, 220, 215), Enum.Material.Ice)
		p.Transparency = 0.3
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		table.insert(shards, { p = p, v = out * (30 + math.random() * 40) + Vector3.new(0, 8 + math.random() * 20, 0), w = Vector3.new(math.random() * 8, math.random() * 8, 0), life = 4 + math.random() * 2 })
	end
	slowUntil = os.clock() + Config.Fight.Breakout.SlowMo
end
local function updateShards(dt: number)
	local scale = if os.clock() < slowUntil then 0.12 else 1
	local d = dt * scale
	for i = #shards, 1, -1 do
		local s = shards[i]
		s.life -= dt
		s.v += Vector3.new(0, -workspace.Gravity * 0.5 * d, 0)
		local pos = s.p.Position + s.v * d
		if pos.Y < G.C.Y + 0.3 then
			pos = Vector3.new(pos.X, G.C.Y + 0.3, pos.Z)
			s.v = Vector3.new(s.v.X * 0.3, 0, s.v.Z * 0.3)
		end
		s.p.CFrame = CFrame.new(pos) * (s.p.CFrame - s.p.Position) * CFrame.Angles(s.w.X * d, s.w.Y * d, 0)
		if s.life <= 0 then
			s.p:Destroy()
			table.remove(shards, i)
		end
	end
end

-- ============================================================ heartbeat
-- the audio is Services/Lab's (World/Lab: map-wide, louder by round) when S2's ReplicatedStorage.Lab runs: we keep only
-- the column's visual pulse then (two LowHeart loops doubled every beat)
local function heartSound(vol: number)
	local lab = ReplicatedStorage:FindFirstChild("Lab")
	if lab and lab:GetAttribute("Bpm") ~= nil then
		return
	end
	playAt("LowHeart", nil, vol)
end
local beatPulse = 0
local nextBeat = 0
local function heartbeat(dt: number)
	local bpm = attr("Bpm") or 0
	beatPulse = math.max(0, beatPulse - dt * 2.5)
	if bpm <= 0 or Sfx.hushed() then
		nextBeat = os.clock() + 0.5
		return
	end
	if os.clock() >= nextBeat then
		nextBeat = os.clock() + 60 / bpm
		local cam = workspace.CurrentCamera
		local d = (cam.CFrame.Position - G.C).Magnitude
		local vol = 0.35 + 0.75 * math.clamp(1 - d / 260, 0, 1)
		heartSound(vol)
		task.delay(0.24, function()
			heartSound(vol * 0.7)
		end)
		beatPulse = 1
		if d < 90 then
			shake(G.C, 0.12, 90)
		end
	end
end

-- ============================================================ the pose + every frame
local eyesK = 0
local stirUntil, stirRound = 0, 0
local lastPose, poseFrom, poseBlend = nil, nil, 1
local lastAnimAt = nil
local frozenAt: number? = nil
local smoothRoot: CFrame? = nil
local boss: any = nil
local rodPart: BasePart? = nil
local rodRel: CFrame? = nil
local phaseSeen = ""

local function T(): number
	if attr("Freeze") then
		frozenAt = frozenAt or now()
		return frozenAt :: number
	end
	frozenAt = nil
	return now()
end

local BASE_OF = { Hang = "Hang", Watch = "Watch", Agitated = "Agitated", Track = "Track", Thrash = "Thrash", Limp = "Limp", Awake = "Awake", Push = "Push", Dark = "Limp" }
local LOOPS = { Walk = true, Climb = true }

local function glassPoint(yaw: number, y: number): Vector3
	return Vector3.new(G.C.X, y, G.C.Z) + dirOf(yaw) * (G.colR - 1.6)
end

-- the beam's yaw at t (the same function as the server's mark check: Services/LabCore beamYaw)
local function beamYaw(t: number): number?
	if attr("Sweep") then
		local w = (t - (attr("SweepAt") or t)) * (attr("SweepSpeed") or 1)
		return (attr("SweepYaw") or 0) + Config.Sweep.Amp * math.sin(w * 2 * math.pi / Config.Sweep.Period)
	end
	local at = attr("SearchAt")
	if at and t >= at and t <= at + Config.Search.Turn then
		return (attr("SearchYaw") or 0) + 360 * (t - at) / Config.Search.Turn
	end
	return nil
end

local function nearestPlayer(from: Vector3): Vector3?
	local best, bd = nil, 140
	for _, p in Players:GetPlayers() do
		local c = p.Character
		local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r then
			local d = (r.Position - from).Magnitude
			if d < bd then
				best, bd = r.Position, d
			end
		end
	end
	return best
end

local function angleTo(fromYaw: number, to: number): number
	return ((to - fromYaw + 180) % 360) - 180
end

local function update(dt: number)
	local t = T()
	local phase = attr("Phase") or "held"
	local held = phase == "held"
	local fightOn = phase == "P1" or phase == "P2" or phase == "P3"

	-- ---- root
	local rootCF: CFrame
	local animName = attr("Anim")
	local animAt = attr("AnimAt") or 0
	local animLen = attr("AnimLen") or 0
	local ta = t - animAt
	if held or phase == "breakout" then
		local face = attr("Face") or 180
		G.yaw += math.clamp(angleTo(G.yaw, face), -dt * 12, dt * 12) -- turns slowly (a new pose players notice)
		local y = G.hang
		if phase == "breakout" then
			local B = Config.Fight.Breakout
			local u = math.clamp((ta - B.Blow - 0.1) / (B.Land - B.Blow - 0.1), 0, 1)
			y = G.hang + ((G.C.Y + Config.Giant.SoleBelowPelvis * S) - G.hang) * u * u
		end
		rootCF = CFrame.new(G.C.X, y, G.C.Z) * CFrame.Angles(0, math.rad(G.yaw) + math.pi, 0)
	elseif phase == "dying" then
		local from = attr("Root") or CFrame.new(G.C)
		local to = attr("RootTo") or from
		local u = math.clamp(ta / math.max(animLen, 0.1), 0, 1)
		local k = math.clamp((u - 0.25) / 0.75, 0, 1) ^ 2
		rootCF = from:Lerp(to, k)
	elseif phase == "dead" then
		rootCF = attr("RootTo") or attr("Root") or CFrame.new(G.C)
	else
		local target = attr("Root") or CFrame.new(G.C)
		smoothRoot = if smoothRoot then smoothRoot:Lerp(target, 1 - math.exp(-dt * 7)) else target
		rootCF = smoothRoot :: CFrame
	end
	if not fightOn then
		smoothRoot = nil
	end

	-- ---- base layer (crossfades 0.9 s when it changes)
	local baseName = if held then (BASE_OF[attr("Pose") or "Hang"] or "Hang")
		elseif phase == "dead" or phase == "dying" then "Idle"
		elseif animName and LOOPS[animName] then animName
		else "Idle"
	if baseName ~= lastPose then
		poseFrom = W and lastPose and Rig.sample(Rig.keys(lastPose), t, Rig.CLIPS[lastPose].len) or nil
		lastPose = baseName
		poseBlend = 0
	end
	poseBlend = math.min(1, poseBlend + dt / 0.9)
	local clip = Rig.CLIPS[baseName]
	local p = Rig.sample(Rig.keys(baseName), t, clip.len)
	if poseFrom and poseBlend < 1 then
		p = Rig.blend(poseFrom, p, poseBlend * poseBlend * (3 - 2 * poseBlend))
	end

	-- ---- action layer (one-shots from the server: Anim / AnimAt / AnimLen)
	local ik: any = nil
	local hitT: number? = nil
	if animName and not LOOPS[animName] and Rig.CLIPS[animName] then
		local whole = animName == "Breakout" or animName == "Death"
		local len = if whole then math.huge else animLen
		if ta >= 0 and ta <= len then
			local keys, hit = Rig.keys(animName, animLen)
			local side = attr("AnimSide")
			local ap = Rig.sample(keys, ta, nil)
			if side == "L" and animName ~= "Smash" and animName ~= "Bump" then
				ap = Rig.mirror(ap)
			end
			local wIn = if whole then 1 else math.clamp(ta / 0.25, 0, 1)
			local wOut = if whole then 1 else math.clamp((len - ta) / 0.35, 0, 1)
			p = Rig.blend(p, ap, math.min(wIn, wOut))
			hitT = hit
			ik = Rig.CLIPS[animName].ik
			if ik and side == "L" and not ik.L then
				ik = { L = true }
			end
		end
	end

	-- ---- procedural: breath, twitch, head look (track / sweep / search)
	local breath = math.sin(t * 2 * math.pi / (if held then 6 else 3.4))
	p.Chest = (p.Chest or Vector3.zero) + Vector3.new(1.4 * breath, 0, 0)
	p.ShL = (p.ShL or Vector3.zero) + Vector3.new(0, 0, -0.8 * breath)
	p.ShR = (p.ShR or Vector3.zero) + Vector3.new(0, 0, 0.8 * breath)
	if held and (attr("Pose") == "Agitated" or attr("Pose") == "Push") then
		local tw = math.noise(t * 3.1, 7) * 6
		p.Head = (p.Head or Vector3.zero) + Vector3.new(tw * 0.5, tw, 0)
	end
	local bodyYaw = math.deg(select(2, rootCF:ToOrientation())) - 180
	local by = beamYaw(t)
	local look: Vector3? = nil
	if held and by then
		local off = angleTo(bodyYaw, by)
		local headYaw = math.clamp(off, -70, 70)
		local chestYaw = off - headYaw
		p.Head = Vector3.new(-6, headYaw, 0)
		p.Neck = Vector3.new(-4, 0, 0)
		p.Chest = (p.Chest or Vector3.zero) + Vector3.new(4, chestYaw * 0.6, 0)
		p.Waist = (p.Waist or Vector3.zero) + Vector3.new(0, chestYaw * 0.4, 0)
	elseif (held and attr("Pose") == "Track") or fightOn then
		local headPos = W and W.Head.Position or rootCF.Position + Vector3.new(0, 22, 0)
		local target = nearestPlayer(headPos)
		if target then
			local d = target - headPos
			local off = angleTo(bodyYaw, math.deg(math.atan2(d.X, d.Z)))
			local pitch = math.deg(math.atan2(d.Y, flat(d).Magnitude))
			p.Head = (p.Head or Vector3.zero) + Vector3.new(math.clamp(pitch, -35, 25) * 0.6, math.clamp(off, -55, 55) * 0.8, 0)
			look = target
		end
	end
	if held and stirUntil > os.clock() then
		p.Head = (p.Head or Vector3.zero) + Vector3.new(8, 0, 0)
	end

	-- ---- solve, plant, IK
	local w = Rig.solve(rig, rootCF, p)
	if fightOn and baseName ~= "Climb" and animName ~= "ClimbSlap" then
		local sole = Rig.sole(rig, w)
		local floorY = G.C.Y
		rootCF += Vector3.new(0, floorY - sole, 0)
		w = Rig.solve(rig, rootCF, p)
	end
	local right = rootCF.RightVector
	local fwd = rootCF.LookVector
	-- palms on the glass (held Push, the r13 hand, the breakout strain)
	local pushK = 0
	if held and attr("Pose") == "Push" then
		pushK = 1
	elseif phase == "breakout" then
		local B = Config.Fight.Breakout
		pushK = math.clamp((ta - B.Anticipate + 0.6) / 0.6, 0, 1) * math.clamp((B.Blow + 0.05 - ta) / 0.15, 0, 1)
	end
	local chestY = w.Chest.Position.Y + 1.2 * S
	local faceYaw = bodyYaw
	if pushK > 0 and not (animName == "Reach" and ta >= 0 and ta <= animLen) then
		local quiver = if phase == "breakout" then math.noise(t * 9, 1) * 0.6 else 0
		Rig.armIK(rig, w, "L", glassPoint(faceYaw - 30, chestY + 2 + quiver), -right * 0.6 - fwd * 0.4 - Vector3.yAxis * 0.4, pushK)
		Rig.armIK(rig, w, "R", glassPoint(faceYaw + 30, chestY + 1 - quiver), right * 0.6 - fwd * 0.4 - Vector3.yAxis * 0.4, pushK)
	end
	if held and attr("Hand") then
		Rig.armIK(rig, w, "R", glassPoint(faceYaw + 24, w.Head.Position.Y + 4), right * 0.7 - Vector3.yAxis * 0.5, 1)
	end
	if ik and hitT then
		local k = 0
		if ta < hitT then
			local u = math.clamp((ta - (hitT - 0.42)) / 0.42, 0, 1)
			k = u * u * (3 - 2 * u)
		else
			k = 1 - math.clamp((ta - hitT - 0.45) / 0.5, 0, 1)
		end
		if k > 0 then
			local tgt = attr("AnimTarget")
			local clipDef = Rig.CLIPS[animName]
			for _, side in { "L", "R" } do
				if ik[side] then
					local sgn = if side == "L" then -1 else 1
					local point: Vector3
					if clipDef.glass then
						point = glassPoint(faceYaw + sgn * 16, chestY - 2)
					elseif typeof(tgt) == "Vector3" then
						point = tgt + Vector3.new(0, 1.3 * S, 0) + (if ik.L and ik.R then right * sgn * 4 else Vector3.zero)
					else
						point = w["Wr" .. side].Position
					end
					Rig.armIK(rig, w, side, point, right * sgn * 0.7 + Vector3.yAxis * 0.3 - fwd * 0.3, k)
				end
			end
		end
	end
	-- the hand through the S breach (r22+): straight out, sweeping the arc with the chest
	if held and animName == "Reach" and ta >= 0 and ta <= animLen then
		local warn = Config.Reach.Warn
		local sw = Config.Reach.Sweep
		local u = math.clamp((ta - warn) / sw, 0, 1)
		if G.reach then
			local yaw = G.reach.y0 + (G.reach.y1 - G.reach.y0) * (u * u * (3 - 2 * u))
			local out = Vector3.new(G.C.X, G.F + 3, G.C.Z) + dirOf(yaw) * math.min(Config.Reach.Reach - 4, 24 + 12 * math.clamp(ta / warn, 0, 1))
			local k = math.clamp(ta / 1.0, 0, 1) * math.clamp((animLen - ta) / 0.8, 0, 1)
			Rig.armIK(rig, w, "R", out, right * 0.8 + Vector3.yAxis * 0.5, k)
		end
	end
	W = w
	Rig.place(rig, w)

	-- ---- the rod rides its head after the drop
	if rodPart and rodRel then
		rodPart.CFrame = w.Head * rodRel
	end

	-- ---- eyes
	local eyesTarget = ({ [0] = 0, [1] = 0.35, [2] = 1 })[attr("Eyes") or 0] or 0
	if held and stirUntil > os.clock() then
		eyesTarget = math.max(eyesTarget, 0.32)
	end
	if held and by then
		eyesTarget = math.max(eyesTarget, 0.62)
	end
	if phase == "breakout" then
		eyesTarget = if ta < Config.Fight.Breakout.Anticipate then 0 elseif ta < Config.Fight.Breakout.Blow then 0.55 else 1
	elseif fightOn then
		eyesTarget = 1
	elseif phase == "dying" then
		eyesTarget = math.max(0, 1 - ta / 2.5)
	elseif phase == "dead" then
		eyesTarget = 0
	end
	if attr("Flicker") and beatPulse > 0.6 then
		eyesTarget *= 0.4
	end
	eyesK += (eyesTarget - eyesK) * math.min(1, dt * (if eyesTarget > eyesK then 3 else 1.5))
	local on = math.min(1, eyesK * 4)
	local lift = math.clamp((eyesK - 0.4) / 0.6, 0, 1)
	-- born (the fight, lit body): two narrow slits + a small bloom only; the held-state lens / star / streak / wide slit
	-- read as one purple blob over a lit head (lead review #717)
	local bornEyes = rig.look == "born"
	local slitLift = if bornEyes then 0.25 * lift else lift
	local head = w.Head
	for i, e in eyes do
		e.p.CFrame = head * CFrame.new(e.s * 0.42 * S, 1.05 * S, -1.06 * S)
		local k = eyesK * (1 + 0.1 * math.noise(t * 9, i * 3))
		e.p.Color = Color3.fromRGB(8, 6, 12):Lerp(EYE_CORE, on)
		e.p.Size = Vector3.new((if bornEyes then 0.42 else 0.55) * S, 0.06 + 0.2 * slitLift * S, 0.06)
		e.bloom.Rate = if on > 0.02 then 60 else 0
		e.bloom.Size = seq((if bornEyes then 0.35 + 0.25 * k else 0.7 + 1.1 * k) * K)
		e.bloom.Transparency = seq(1 - (if bornEyes then 0.25 * on else 0.22 * on + 0.3 * lift))
		local th = (0.05 + 0.2 * slitLift * S) * 1
		e.core.Width0, e.core.Width1 = th, th
		e.core.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 1 - on), NumberSequenceKeypoint.new(0.75, 1 - on), NumberSequenceKeypoint.new(1, 1) })
		e.wisp.Rate = if bornEyes then 1.5 * on else 2 * on + 14 * lift
	end
	glare.host.CFrame = head * CFrame.new(0, 1.05 * S, -1.4 * S)
	glare.streak.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, if bornEyes then 1 else 1 - 0.5 * lift), NumberSequenceKeypoint.new(1, 1) })
	glare.streak.Width0, glare.streak.Width1 = (0.12 + 0.16 * lift) * K, (0.12 + 0.16 * lift) * K
	glare.lens.Rate = if lift > 0.02 and not bornEyes then 30 else 0
	glare.lens.Transparency = seq(1 - 0.3 * lift)
	-- (held: the eye light is the only light on it; born: kept low or it floods the wet skin purple)
	glare.light.Brightness = if bornEyes then 0.35 * on else 1.5 * on + 5 * lift
	glare.light.Range = if bornEyes then 8 else 26
	-- ---- the reveal's boss light (born): a cool rim from above/behind (away from the camera) + an amber underlight from
	-- the pit, so the dark wet body reads as volume, not flat grey; veins pulse on a fast agitated beat
	local lit = bornEyes and phase ~= "dead"
	-- (map3 pass 2 V3, lead's call: held, it read as a lumpy dark glitch through the viewports) a faint cold rim from
	-- above + behind, away from the camera, and a soft cold backlight inside the column on its far side: a lit specimen
	-- silhouette, still dark
	local heldRim = not bornEyes and phase ~= "dead"
	G.rim.Enabled, G.under.Enabled = lit or heldRim, lit
	G.back.Enabled = heldRim
	-- (chest + away are shared by the rim AND the born underlight below: map3 r25 "boss doesn't exist" - they were locals
	-- of the rim block, so the underlight indexed a nil chest every frame after the reveal and update() died before the
	-- boss bar, the beams and the shards)
	local chest = w.Chest.Position
	local away = flat(chest - workspace.CurrentCamera.CFrame.Position)
	away = if away.Magnitude > 0.1 then away.Unit else Vector3.zAxis
	if lit or heldRim then
		local rimAt = chest + Vector3.new(0, 26, 0) + away * 22
		G.rimHost.CFrame = CFrame.lookAt(rimAt, chest)
		G.rim.Brightness, G.rim.Shadows = if lit then 9 else 1.3 + 0.5 * beatPulse, lit
		G.rim.Color = if lit then Color3.fromRGB(170, 215, 255) else Color3.fromRGB(150, 200, 230)
		G.backHost.CFrame = CFrame.new(Vector3.new(G.C.X, chest.Y - 4, G.C.Z) + away * (G.colR - 3))
	end
	if lit then
		local underAt = Vector3.new(chest.X, math.max(G.C.Y + 2, chest.Y - 30), chest.Z) - away * 10
		G.underHost.CFrame = CFrame.lookAt(underAt, chest + Vector3.new(0, 8, 0))
		local beat = (0.5 + 0.5 * math.sin(t * math.pi * 2 * 1.25)) ^ 10
		local vt = 0.62 - 0.5 * math.max(beat, beatPulse)
		for _, v in rig.veins do
			v.Transparency = vt
		end
	end
	-- the searchlight beams (sweep / search): along the gaze, through the glass and out the viewports
	local beamOn = held and by ~= nil
	local gaze = head.LookVector
	if beamOn then
		-- aim at the N viewport centre's height for the sweep (the eye line has to clear the window)
		local v = hook("Viewport", "N")
		if v and attr("Sweep") then
			local d = v.Position - head.Position
			local pitch = math.atan2(d.Y, flat(d).Magnitude)
			gaze = (dirOf(by :: number) * math.cos(pitch) + Vector3.new(0, math.sin(pitch), 0)).Unit
		else
			gaze = (dirOf(by :: number) + Vector3.new(0, -0.12, 0)).Unit
		end
	end
	for _, b in beams do
		b.a1.WorldPosition = b.b.Attachment0.WorldPosition + gaze * 150
		b.b.Transparency = if beamOn then NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.15, 0.55), NumberSequenceKeypoint.new(1, 1) }) else NumberSequence.new(1)
	end
	glare.spot.Brightness = if beamOn then 4 else 0
	if beamOn then
		glare.host.CFrame = CFrame.lookAt(glare.host.Position, glare.host.Position + gaze)
	end

	-- ---- the glow behind it (always on the far side from the camera) + the column light + heartbeat pulse
	local cam = workspace.CurrentCamera
	local away = flat(G.C - cam.CFrame.Position)
	local awayYaw = if away.Magnitude > 0.1 then math.atan2(away.X, away.Z) else 0
	local glowName = attr("Glow") or "Green"
	local col = Config.Glow[glowName] or BLACK
	local gk = 0.55 + 0.45 * beatPulse
	if attr("Flicker") then
		gk *= 0.55 + 0.45 * math.clamp(math.noise(t * 7, 3) * 2 + 0.6, 0, 1)
	end
	if G.strobeUntil and os.clock() < G.strobeUntil then
		col = Config.Glow.Red
		gk = if math.floor(os.clock() * 8) % 2 == 0 then 1 else 0.1
	end
	if G.offUntil and os.clock() < G.offUntil then
		gk = 0
	end
	local born = rig.look == "born"
	for _, s in slats do
		local a = awayYaw + s.a
		local y = G.C.Y + s.y
		local pos = Vector3.new(G.C.X + math.sin(a) * (G.colR - 1.2), y, G.C.Z + math.cos(a) * (G.colR - 1.2))
		s.p.CFrame = CFrame.lookAt(pos, Vector3.new(G.C.X, y, G.C.Z))
		s.p.Color = BLACK:Lerp(col, math.min(1, gk * s.k * 1.15))
		s.p.Transparency = if born then 1 else 0
	end
	murk.Color = BLACK:Lerp(col, 0.7 * gk)
	murk.Transparency = if born then 1 else 0
	G.hazeHost.CFrame = CFrame.new(Vector3.new(G.C.X + math.sin(awayYaw) * (G.colR - 2.5), G.C.Y, G.C.Z + math.cos(awayYaw) * (G.colR - 2.5)))
	G.haze.Color = ColorSequence.new(col)
	G.haze.Enabled = not born and gk > 0.02
	for _, st in G.streaks do
		local a = awayYaw + math.pi + st.a
		local pos = Vector3.new(G.C.X + math.sin(a) * (G.colR + 0.3), G.C.Y + 34, G.C.Z + math.cos(a) * (G.colR + 0.3))
		st.p.CFrame = CFrame.lookAt(pos, Vector3.new(G.C.X, pos.Y, G.C.Z))
		st.p.Transparency = if born then 1 else 0.9
	end
	for _, gp in G.ownGlass or {} do
		gp.Transparency = if born then 1 else 0.9
	end
	for _, kp in G.kit or {} do
		kp.Transparency = if born then 1 else 0
	end
	if G.glass then
		for _, gp in G.glass do
			gp.LocalTransparencyModifier = if born then 0 else math.clamp((0.9 - gp.Transparency) / math.max(1 - gp.Transparency, 0.01), 0, 1)
		end
	end
	colLight.Color = col
	colLight.Brightness = if born then 0 else 1.6 * gk
	bubbles.Enabled = not born
	G.churn.Enabled = not born
	fillLight.Parent.CFrame = CFrame.new(w.Chest.Position + fwd * 14 - Vector3.new(0, 14, 0))

	-- ---- cables (held: socket -> top collar; born: torn, hanging and swinging)
	for ci, c in cables do
		local a = Rig.point(w, c.bone, c.off, S)
		local b, sag
		if born then
			local sw = math.sin(t * 1.3 + c.ph) * 2
			b = a + Vector3.new(sw, -c.hang, math.cos(t * 1.1 + c.ph) * 2) + w.Chest.LookVector * -2
			sag = -1
		else
			-- to the top collar BEHIND it (hoses, never antennae over its head)
			b = G.C + dirOf(G.yaw + 180 + c.back) * (G.colR - 3) + Vector3.new(0, 60, 0)
			sag = c.sag
		end
		local m = (a + b) / 2 - Vector3.new(0, sag, 0)
		local prev = a
		for i = 1, CABLE_SEGS do
			local u = i / CABLE_SEGS
			local pt = a * (1 - u) ^ 2 + m * 2 * u * (1 - u) + b * u * u
			local len = math.max(0.05, (pt - prev).Magnitude)
			local seg = c.segs[i]
			seg.Size = Vector3.new(c.r * 2, c.r * 2, len + c.r)
			cableCFs[(ci - 1) * CABLE_SEGS + i] = CFrame.lookAt((prev + pt) / 2, pt)
			if born and seg.Material ~= Enum.Material.SmoothPlastic then
				seg.Material, seg.Color = Enum.Material.SmoothPlastic, Color3.fromRGB(20, 24, 26)
			end
			prev = pt
		end
	end
	workspace:BulkMoveTo(cableParts, cableCFs, Enum.BulkMoveMode.FireCFrameChanged)

	-- ---- chains: held = back to the top collar + wrists to the base (pinned); P1 = wrists to the anchors
	local anchors = hooksOf("ChainAnchor")
	for name, c in chains do
		local visible = true
		local a, b, sag
		if held or phase == "breakout" then
			if string.find(name, "Back") then
				local sx = if name == "BackL" then -1 else 1
				a = Rig.point(w, "Chest", Vector3.new(sx * 0.8, 2.3, 0.9), S)
				b = G.C + dirOf(G.yaw + 180 + sx * 30) * (G.colR - 2) + Vector3.new(0, 60, 0)
				sag = 2
			else
				local sx = if name == "WristL" then -1 else 1
				a = Rig.point(w, if sx < 0 then "WrL" else "WrR", Vector3.new(0, 0.15, 0), S)
				b = G.C + dirOf(G.yaw + 180 + sx * 70) * (G.colR - 2) + Vector3.new(0, 4, 0)
				sag = 1
			end
			if phase == "breakout" and ta > Config.Fight.Breakout.Blow then
				visible = false
			end
		elseif phase == "P1" and string.find(name, "Wrist") then
			local i = if name == "WristL" then 1 else 2
			local h = anchors[i]
			if h then
				a = Rig.point(w, if i == 1 then "WrL" else "WrR", Vector3.new(0, 0.15, 0), S)
				b = h.Position
				sag = 3 + 2 * math.sin(t * 2 + i)
				if #c.links < 14 then
					for k = #c.links + 1, 14 do
						local lp = part(Vector3.new(0.7, 1.2, LINK + 0.7), CFrame.identity, BLACK, Enum.Material.Neon)
						lp.Name = "Link" .. k
						table.insert(c.links, lp)
					end
				end
			else
				visible = false
			end
		else
			visible = false
		end
		if c.drop > 0 then
			c.dropV += workspace.Gravity * 0.4 * dt
			c.drop += c.dropV * dt
			visible = c.drop < 60 and c.lastA ~= nil
			a, b, sag = c.lastA, c.lastB, 2
		end
		for _, l in c.links do
			l.Transparency = if visible then 0 else 1
		end
		if visible and a and b then
			c.lastA, c.lastB = a, b
			chainSet(c, a, b, sag, born)
		end
	end

	-- ---- anchors: a weak-point glow while P1 holds them
	if G.anchorFx then
		for i, fx in G.anchorFx do
			local alive = phase == "P1" and (fx.broken ~= true)
			fx.ring.Transparency = if alive then 0.35 + 0.3 * math.sin(t * 6 + i) else 1
			fx.l.Brightness = if alive then 2 + math.sin(t * 6 + i) else 0
		end
	end

	-- ---- beacons (alarm rounds, the breakout's anticipation)
	local alarm = attr("Alarm") or (phase == "breakout" and ta > Config.Fight.Breakout.Anticipate and ta < Config.Fight.Breakout.Fight)
	for _, bc in beacons do
		-- (the beam sweeps across the column's face below it: the column reads as the danger, the decks stay dark)
		local aim = G.C + dirOf(bc.yaw + 55 * math.sin(t * 2.5 + bc.a)) * G.colR + Vector3.new(0, 40, 0)
		bc.h.CFrame = CFrame.lookAt(bc.pos, aim)
		bc.spot.Brightness = if alarm then 5 else 0
		bc.dome.Color = if alarm then Color3.fromRGB(255, 50, 40) else Color3.fromRGB(50, 10, 8)
	end
	if alarm and not G.klaxon then
		G.klaxon = Sfx.loop("VaultDoorAlarm", beacons[1] and beacons[1].h or nil)
		if G.klaxon then
			G.klaxon.Volume *= 0.5
		end
	elseif not alarm and G.klaxon then
		G.klaxon:Destroy()
		G.klaxon = nil
	end

	-- ---- emergency lights sway during the fight
	for _, e in emergency do
		e.l.Brightness = 1.4 + 0.3 * math.sin(t * 3 + e.a)
	end

	-- ---- stumps spark now and then
	for _, s in stumps do
		if os.clock() > s.next then
			s.e:Emit(math.random(6, 16))
			s.l.Brightness = 4
			s.next = os.clock() + 0.8 + math.random() * 2.5
		end
		s.l.Brightness = math.max(0, s.l.Brightness - dt * 20)
	end

	updateTele()
	updateShards(dt)
	heartbeat(dt)

	-- ---- the boss bar
	if fightOn and phase ~= phaseSeen then
		local m = workspace:FindFirstChild("SubjectZero")
		if m and not boss then
			boss = m
			task.spawn(function()
				local ok, Bars = pcall(require, script.Parent.Parent.Boss.Bars)
				if ok then
					Bars.track(m)
				end
			end)
		end
	end
	if phase == "dying" and boss then
		boss = nil
		local ok, Bars = pcall(require, script.Parent.Parent.Boss.Bars)
		if ok then
			Bars.defeated()
		end
	end
	phaseSeen = phase
	local _ = look
end

-- ============================================================ cues
local function onCue(d: any)
	if not built then
		return
	end
	local k = d.k
	if k == "bump" then
		task.delay(math.max(0, (d.hit or now()) - now()), function()
			local p = glassPoint(G.yaw, G.hang + 6)
			playAt("AsylumSlam", p, 1.2)
			playAt("BossSmash", p, 0.6)
			shake(p, 1.0, 70)
			Fx.burst(sparks, p, -dirOf(G.yaw), 10)
		end)
	elseif k == "columnSlam" then
		local hit = d.hit or now()
		-- the warning: a glow ring round the column on the bridge level, then the wave rolls out
		local ring = disc(Vector3.new(G.C.X, G.F + 0.25, G.C.Z), Config.ColumnSlam.Radius, AMBER, 0)
		ring.Transparency = 1
		TweenService:Create(ring, TweenInfo.new(math.max(0.1, hit - now()), Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 0.6 }):Play()
		playAt("QuakeStrain", G.C + Vector3.new(0, 30, 0), 1.2)
		task.delay(math.max(0, hit - now()), function()
			ring:Destroy()
			impact("slam", Vector3.new(G.C.X, G.F, G.C.Z) + dirOf(G.yaw) * G.colR, Config.ColumnSlam.Radius * 0.6)
			playAt("TubeCrack", G.C + Vector3.new(0, 30, 0), 1)
			shake(G.C, 1.4, 120)
		end)
	elseif k == "snap" then
		snapClamp(d.id, true)
	elseif k == "crack" then
		drawCracks(d.dir, d.level, true)
	elseif k == "pulse" then
		-- one red pulse round the core floor, out under the walls (the conduits)
		for _, y in { G.C.Y + 0.3, G.F + 0.3 } do
			local p = disc(Vector3.new(G.C.X, y, G.C.Z), G.colR, Config.Glow.Red, 0)
			p.Transparency = 0.2
			TweenService:Create(p, TweenInfo.new(2.2, Enum.EasingStyle.Quad), { Size = Vector3.new(0.2, (G.R + 60) * 2, (G.R + 60) * 2), Transparency = 1 }):Play()
			Debris:AddItem(p, 2.3)
		end
		G.strobeUntil = os.clock() + 0.6
		playAt("TubeSting", nil, 0.8)
		playAt("PowerArc", G.C)
	elseif k == "tremor" then
		shake(G.C, 0.9, 600)
		playAt("QuakeRumble", nil, 0.8)
		playAt("CeilingGrit", nil, 0.7)
		Fx.burst(dust, G.C + Vector3.new(0, (G.F - G.C.Y) + 80, 0), -Vector3.yAxis, 20)
	elseif k == "falseAlarm" then
		local s = Sfx.play("VaultDoorAlarm")
		if s then
			task.delay(3, function()
				s:Stop()
			end)
		end
		for _, bc in beacons do
			bc.spot.Brightness = 5
		end
	elseif k == "strobe" then
		G.strobeUntil = os.clock() + 3
	elseif k == "switchover" then
		G.offUntil = os.clock() + 2
		task.delay(2, function()
			beatPulse = 1
			heartSound(2)
			playAt("PowerOn", G.C)
		end)
	elseif k == "lightsOut" then
		G.offUntil = os.clock() + 1.5
		playAt("TubeWake", G.C, 0.8)
		playAt("PowerDown", nil, 1)
	elseif k == "growl" then
		playAt("TubeWakeLow", G.C, 0.8)
	elseif k == "heartStop" then
		local r0 = workspace:GetAttribute("Round")
		local t0 = os.clock()
		task.spawn(function()
			while os.clock() - t0 < 12 and (os.clock() - t0 < (d.len or 5) or workspace:GetAttribute("Round") == r0) do
				Sfx.hush(0.5)
				task.wait(0.25)
			end
		end)
	elseif k == "reach" then
		G.reach = { y0 = d.yaw0, y1 = d.yaw1 }
		teleArc(Vector3.new(G.C.X, (d.y or G.F) + 0.1, G.C.Z), d.yaw0, d.yaw1, d.reach or Config.Reach.Reach, d.hit)
		playAt("TubeBreath", G.C, 1)
		task.delay(math.max(0, d.hit - now()), function()
			playAt("BossSweep", G.C, 1)
			playAt("AsylumSlam", G.C, 0.8)
		end)
	elseif k == "marked" then
		flashScreen(Color3.fromRGB(150, 60, 255), 0.25, d.len or 5)
		playAt("HuntedPulse", nil, 1)
	elseif k == "sag" then
		Fx.burst(dust, d.pos, Vector3.yAxis, 10)
		playAt("MetalCreak", d.pos, 2)
	elseif k == "breakout" then
		LabCore.breakoutFx(d.at or now())
	elseif k == "roar" then
		playAt("TubeWake", W and W.Head.Position or G.C, 1.2)
		playAt("TubeWakeLow", W and W.Head.Position or G.C, 1)
		playAt("HollowBlast", nil, 0.6)
		if W then
			shake(W.Head.Position, 1.2, 160)
		end
		cc.TintColor = Color3.fromRGB(255, 225, 200)
		task.delay(0.6, function()
			cc.TintColor = Color3.new(1, 1, 1)
		end)
	elseif k == "pull" then
		playAt("ChainRattle", G.C, 1.5)
		playAt("ChainWinch", G.C, 1)
		playAt("BossRoar", G.C, 0.7)
	elseif k == "tele" then
		if d.kind == "slam" then
			teleSlam(d.pos, d.radius, d.hit)
		elseif d.kind == "swipe" then
			teleArc(d.pos, d.yaw0, d.yaw1, d.reach, d.hit)
		elseif d.kind == "smash" then
			teleSlab(d.cf, d.size, d.hit)
		end
	elseif k == "impact" then
		impact(d.kind, d.pos, d.radius or 12)
	elseif k == "bridge" then
		Fx.burst(dust, d.cf.Position, Vector3.yAxis, 30)
		Fx.burst(grit, d.cf.Position, Vector3.yAxis, 40)
		playAt("SealBoom", d.cf.Position, 1)
		playAt("MetalSlam", d.cf.Position, 1.4)
		shake(d.cf.Position, 2, 160)
	elseif k == "anchor" then
		local name = if d.id == 1 then "WristL" else "WristR"
		local c = chains[name]
		if c then
			c.drop, c.dropV = 0.01, 4
		end
		if G.anchorFx and G.anchorFx[d.id] then
			G.anchorFx[d.id].broken = true
		end
		Fx.burst(sparks, d.pos, Vector3.yAxis, 60)
		playAt("ChainSnap", d.pos, 2)
		playAt("BossBoom", d.pos, 0.8)
		shake(d.pos, 1.5, 120)
	elseif k == "rod" then
		local from, to = d.from :: Vector3, d.to :: Vector3
		local rod = part(Vector3.new(30, 3.2, 3.2), CFrame.new(from) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(90, 96, 104), Enum.Material.Metal, nil, Enum.PartType.Cylinder)
		for _, e in { -1, 1 } do
			local cap = part(Vector3.new(1, 3.4, 3.4), rod.CFrame * CFrame.new(e * 15, 0, 0), Color3.fromRGB(120, 230, 255), Enum.Material.Neon, nil, Enum.PartType.Cylinder)
			local wc = Instance.new("WeldConstraint")
			wc.Part0, wc.Part1 = rod, cap
			wc.Parent = cap
			cap.Anchored = false
			cap.Parent = rod
		end
		light(rod, Color3.fromRGB(120, 220, 255), 30, 3)
		playAt("ChainDrop", from, 1.5)
		playAt("GateTrack", from, 1)
		local t0, dur = now(), math.max(0.2, d.hit - now())
		local conn
		conn = RunService.RenderStepped:Connect(function()
			local u = math.clamp((now() - t0) / dur, 0, 1)
			local pos = from:Lerp(to + Vector3.new(0, 15, 0), u * u)
			rod.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
			if u >= 1 then
				conn:Disconnect()
				if W then
					rodPart = rod
					rodRel = W.Head:ToObjectSpace(rod.CFrame)
				end
				Fx.burst(sparks, to, Vector3.yAxis, 120)
				flashScreen(Color3.fromRGB(220, 245, 255), 0.7, 0.8)
				playAt("SealBoom", to, 1.6)
				playAt("EarRing", nil, 0.8)
				playAt("TubeWake", to, 1.4)
				shake(to, 3, 400)
			end
		end)
	end
end

-- ============================================================ the breakout (client timeline)
function LabCore.breakoutFx(at: number)
	local B = Config.Fight.Breakout
	local function at_(s: number, fn)
		task.delay(math.max(0, at + s - now()), fn)
	end
	-- dark: every core light dies; the heartbeat is gone; then ONE beat at full volume
	dimCore(0)
	G.offUntil = os.clock() + B.Fight
	Sfx.hush(B.Beat)
	at_(B.Beat, function()
		heartSound(3)
		task.delay(0.24, function()
			heartSound(2)
		end)
		shake(G.C, 0.6, 600)
	end)
	-- anticipation: the eyes come on, the cracks race up the column, the klaxon
	at_(B.Anticipate, function()
		playAt("TubeSting", nil, 1)
		playAt("TubeBreath", G.C, 1.5)
		glare.star:Emit(3)
		local rng = Random.new(25)
		for k = 0, 5 do
			local a = k * 60 + rng:NextNumber(-20, 20)
			local pos = G.C + dirOf(a) * (G.colR + 0.15) + Vector3.new(0, rng:NextNumber(16, 46), 0)
			local cf = CFrame.lookAt(pos, pos + dirOf(a))
			for i, l in crackLines(cf, 16, 24, 2, rng) do
				local tr = l.Transparency
				l.Transparency = 1
				task.delay(k * 0.25 + i * 0.015, function()
					l.Transparency = tr
				end)
				Debris:AddItem(l, B.Blow - B.Anticipate + 0.05)
			end
		end
		playAt("TubeCrack", G.C + Vector3.new(0, 30, 0), 1.5)
	end)
	-- the clamps go bottom-up
	at_(B.Clamps, function()
		local list = hooksOf("Clamp")
		table.sort(list, function(a, b)
			return a.Position.Y < b.Position.Y
		end)
		for i, h in list do
			task.delay((i - 1) * 0.22, function()
				snapClamp(h:GetAttribute("Id"), true)
			end)
		end
	end)
	-- the blow-out: flash, shards in slow motion, every viewport flashes white once, the REVEAL
	at_(B.Blow, function()
		Rig.setLook(rig, "born")
		blowout()
		playAt("IceShatter", G.C + Vector3.new(0, 30, 0), 2)
		playAt("SealBoom", G.C + Vector3.new(0, 30, 0), 1.4)
		playAt("TubeWake", G.C, 1.2)
		playAt("VaultDoorBoom", nil, 0.8)
		flashScreen(Color3.fromRGB(235, 250, 255), 0.85, 1.1)
		local h = host(CFrame.new(G.C + Vector3.new(0, 30, 0)))
		local fl = light(h, Color3.fromRGB(220, 245, 255), 120, 8)
		TweenService:Create(fl, TweenInfo.new(1.4, Enum.EasingStyle.Quad), { Brightness = 0 }):Play()
		Debris:AddItem(h, 1.5)
		for _, v in hooksOf("Viewport") do
			local p = part(Vector3.new(v.Size.X, v.Size.Y, 0.2), v.CFrame, Color3.new(1, 1, 1), Enum.Material.Neon)
			p.Transparency = 0
			light(p, Color3.fromRGB(230, 245, 255), 50, 6, "SurfaceLight")
			TweenService:Create(p, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Transparency = 1 }):Play()
			Debris:AddItem(p, 0.6)
		end
		cc.Contrast = 0.3
		cc.Saturation = -0.4
		TweenService:Create(cc, TweenInfo.new(2.5), { Contrast = 0, Saturation = 0 }):Play()
		-- fog floods the pit (the column's liquid), steam rising
		local fh = host(CFrame.new(G.C + Vector3.new(0, 2, 0)))
		fh.Size = Vector3.new(G.R * 1.4, 0.2, G.R * 1.4)
		local fog = emitter({ Texture = MIST, Color = ColorSequence.new(Color3.fromRGB(150, 175, 180)), LightInfluence = 0.8, LightEmission = 0.05,
			Size = NumberSequence.new(12, 24), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.7), NumberSequenceKeypoint.new(1, 1) }),
			Lifetime = NumberRange.new(6, 9), Speed = NumberRange.new(2, 5), Rate = 30, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-10, 10),
			Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, EmissionDirection = Enum.NormalId.Top })
		fog.Parent = fh
		task.delay(8, function()
			fog.Rate = 5
		end)
		for _, c in cables do -- torn
			for _, s in c.segs do
				s.Material, s.Color = Enum.Material.SmoothPlastic, Color3.fromRGB(20, 24, 26)
			end
		end
	end)
	at_(B.Land, function()
		impact("fall", Vector3.new(G.C.X, G.C.Y, G.C.Z), 26)
		Fx.burst(dust, G.C, Vector3.yAxis, 40)
	end)
	-- the fight light: amber emergency, the map's core lamps back at 35 % tinted amber
	at_(B.Roar - 0.4, function()
		emergencyOn(true)
		dimCore(0.35, AMBER)
		G.offUntil = nil
	end)
end

-- ============================================================ state changes (late joiners land right)
local function sync()
	if not built then
		return
	end
	local clamps = attr("Clamps") or 0
	for i = 1, 6 do
		if i <= clamps and not snapped[i] then
			snapClamp(i, false)
		end
	end
	for _, d in { "N", "E", "S", "W" } do
		drawCracks(d, attr("Crack" .. d) or 0, false)
	end
	drawFrost(attr("Frost") or 0)
	setVapour(attr("Vapour") == true)
	local phase = attr("Phase") or "held"
	if phase == "held" and rig.look ~= "shadow" then
		Rig.setLook(rig, "shadow")
		emergencyOn(false)
		restoreCore()
	elseif (phase == "P1" or phase == "P2" or phase == "P3" or phase == "dying" or phase == "dead") and rig.look ~= "born" then
		-- joined mid-fight: no timeline, straight to the fight look
		Rig.setLook(rig, "born")
		emergencyOn(true)
		dimCore(0.35, AMBER)
	end
	if phase == "P1" and not G.anchorFx then
		G.anchorFx = {}
		for i, h in hooksOf("ChainAnchor") do
			local ring = part(Vector3.new(0.4, 6, 6), h.CFrame * CFrame.Angles(0, math.rad(90), 0), AMBER, Enum.Material.Neon, nil, Enum.PartType.Cylinder)
			local l = light(ring, AMBER, 20, 2)
			G.anchorFx[i] = { ring = ring, l = l }
		end
	end
	if phase == "dead" then
		task.delay(6, function()
			if attr("Phase") == "dead" then
				emergencyOn(false)
				restoreCore()
			end
		end)
	end
	-- the r3 "stir": once a round, if you stand at a viewport alone
	if attr("Round") ~= stirRound then
		stirRound = attr("Round")
		G.stirDone = false
	end
end

local function stirCheck()
	while true do
		task.wait(0.5)
		if built and attr("Stir") and not G.stirDone and attr("Phase") == "held" then
			local c = player.Character
			local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
			if r then
				for _, v in hooksOf("Viewport") do
					if (r.Position - v.Position).Magnitude < 18 then
						local alone = true
						for _, o in Players:GetPlayers() do
							local oc = o ~= player and o.Character
							local orr = oc and oc:FindFirstChild("HumanoidRootPart") :: BasePart?
							if orr and (orr.Position - r.Position).Magnitude < 24 then
								alone = false
							end
						end
						if alone then
							G.stirDone = true
							stirUntil = os.clock() + 2.2
							playAt("TubeSting", nil, 0.5)
							task.delay(0.4, function()
								playAt("TubeBreath", G.C, 0.8)
							end)
							Fx.burst(dust, v.Position + Vector3.new(0, 10, 0), -Vector3.yAxis, 6)
						end
					end
				end
			end
		end
	end
end

function LabCore.start()
	state = ReplicatedStorage:WaitForChild("LabCore", 30) :: Folder
	if not state then
		return
	end
	while not isLab() do
		task.wait(2)
	end
	while not attr("C") do
		task.wait(0.5)
	end
	task.wait(0.5)
	build()
	state.AttributeChanged:Connect(function(name)
		if name == "C" or name == "ColR" then
			G.C = attr("C") or G.C
		end
		sync()
	end)
	sync()
	Remotes.get("LabCore").OnClientEvent:Connect(function(d)
		local ok, err = pcall(onCue, d)
		if not ok then
			warn("[LabCore] cue", d and d.k, err)
		end
	end)
	task.spawn(stirCheck)
	RunService.RenderStepped:Connect(function(dt)
		if not built then
			return
		end
		local cam = workspace.CurrentCamera
		if (cam.CFrame.Position - G.C).Magnitude > 700 then
			return
		end
		local ok, err = pcall(update, dt)
		if not ok and not G.warned then
			G.warned = true
			warn("[LabCore] update", err)
		end
	end)
	-- if the giant is mid-breakout when we join, run what is left of it
	if attr("Phase") == "breakout" and attr("AnimAt") then
		LabCore.breakoutFx(attr("AnimAt"))
	end
end

-- Dev/inspection: the current bone CFrames (for captures / checks from execute_luau)
function LabCore.bones()
	return W
end
LabCore.G = G

return LabCore
