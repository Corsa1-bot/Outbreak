-- Crate opening (user 2026-12-02, "like CS:GO"): OPEN in the SHOP fades into the bundle room's concrete backdrop,
-- seen from a low angle. The crate slams down onto the floor (dust, a camera jolt, a thud) with a padlock on its hasp.
-- OPEN: the server picks the drop (Services/Market "crate"), the padlock drops to the floor, the lid swings back with
-- a glow, and a strip of skins spins sideways under a centre marker, slowing until it stops on the drop.
-- The crate model: CrateRoom.model(at) (Parts for now; the Claude Design crate replaces it).
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local W = require(script.Parent.Widgets)
local fit = require(script.Parent.Scale)
local Menu = require(script.Parent.Menu)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Fx = require(script.Parent.Parent.FX.Fx)
local Net = require(script.Parent.Parent.Net)
local Market = require(ReplicatedStorage.Shared.Config.Market)
local SkinCfg = require(ReplicatedStorage.Shared.Config.Skins)

local player = Players.LocalPlayer
local ORIGIN = Vector3.new(400, 2600, 0) -- next to the bundle room, far above the map
local CARD = Vector2.new(210, 170)
local SPIN_CARDS = 46
local WIN_AT = 40

local SKIN = {}
for _, s in SkinCfg.List do
	SKIN[s.Key] = s
end

local CrateRoom = {}
local state

local function part(props)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in props do
		p[k] = v
	end
	return p
end

-- ── the crate: the Claude Design kit (Config/CrateKit, converted from assets/design/Crate/crate-kit.js). Groups:
-- Body, Lid (opens about the Hinge marker), Padlock (drops), Glow (the plate inside, lit in the drop's rarity colour)
local Kit = require(ReplicatedStorage.Shared.Config.CrateKit).Assets.Crate
-- parts whose face lies in the same plane as another's (the kit is generated, so fixed here): the hinge leaves sat flush
-- on the back straps (z 1.45) and flickered on the shop's turning crate (user 2026-12-10: "mesh glitch here on the back")
local NUDGE = {
	HingeLeafL = CFrame.new(0, 0, 0.012),
	HingeLeafR = CFrame.new(0, 0, 0.012),
}
function CrateRoom.model(at: CFrame, color: Color3)
	local m = Instance.new("Model")
	m.Name = "Crate"
	local groups, markers = {}, {}
	for _, g in Kit do
		if g.marker then
			markers[g.group] = Vector3.new(g.marker[1], g.marker[2], g.marker[3])
		else
			local holder = if g.group == "Body" then m else Instance.new("Model")
			if holder ~= m then
				holder.Name = g.group
				holder.Parent = m
			end
			groups[g.group] = holder
			for _, e in g.parts do
				local p = part({
					Name = e.name,
					Shape = if e.shape == "Cylinder" then Enum.PartType.Cylinder elseif e.shape == "Ball" then Enum.PartType.Ball else Enum.PartType.Block,
					Size = Vector3.new(e.size[1], e.size[2], e.size[3]),
					CFrame = at,
					Color = if e.slot == "Glow" then color else Color3.fromHex(e.color),
					-- 1:1 with the Claude Design crate (user: "exact details"): flat colours, Neon only on its glow
					Material = if e.glow or e.slot == "Glow" then Enum.Material.Neon else Enum.Material.SmoothPlastic,
					Parent = holder,
				})
				-- the kit's rotation is a quaternion (x, y, z, w)
				local qx, qy, qz, qw = e.cf[4], e.cf[5], e.cf[6], e.cf[7]
				p.CFrame = at * CFrame.new(e.cf[1], e.cf[2], e.cf[3], qx, qy, qz, qw) * (NUDGE[e.name] or CFrame.identity)
				if e.slot == "Glow" then
					p.Transparency = 1 -- shown when the lid opens
				end
			end
		end
	end
	m.WorldPivot = at -- the crate's base (the default pivot, its bounding-box centre, sank it half into the floor)
	local lid = groups.Lid or Instance.new("Model")
	lid.WorldPivot = at * CFrame.new(markers.Hinge or Vector3.new(0, 2.4, 1.4))
	return m, lid, groups.Padlock or Instance.new("Model"), groups.Glow
end

-- ── overlay
local gui = new("ScreenGui", { Name = "CrateRoom", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 12, Enabled = false, Parent = player:WaitForChild("PlayerGui") })
local cover = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = new("ScreenGui", { Name = "CrateFade", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 60, Parent = player.PlayerGui }) })
local ui = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1920, 1080), BackgroundTransparency = 1, Parent = gui })
fit(ui)
local function txt(props)
	props.Text = props.Text or ""
	return W.text(props)
end
local title = txt({ TextSize = 72, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(90, 56), Size = UDim2.fromOffset(1000, 84), Parent = ui })
local stripe = new("Frame", { Position = UDim2.fromOffset(96, 142), Size = UDim2.fromOffset(84, 5), BorderSizePixel = 0, Parent = ui })
local countText = txt({ FontFace = Theme.Body, TextSize = 24, TextColor3 = Theme.Dim, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(92, 156), Size = UDim2.fromOffset(700, 30), Parent = ui })
local back = W.button({ Text = "BACK", Size = UDim2.fromOffset(200, 56), Position = UDim2.fromOffset(90, 950), Parent = ui })
local openB, openL = W.button({ Text = "OPEN", Primary = true, TextSize = 34, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(360, 70), Position = UDim2.fromOffset(960, 940), Parent = ui })
-- after a drop: CONTINUE (back to the shop) beside OPEN ANOTHER / NONE LEFT (user 2026-12-02)
local continueB = W.button({ Text = "CONTINUE", TextSize = 30, AnchorPoint = Vector2.new(0, 0), Size = UDim2.fromOffset(260, 70), Position = UDim2.fromOffset(1160, 940), Parent = ui })
continueB.Visible = false

-- the spinner: a strip of cards under a centre marker
local strip = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(960, 500), Size = UDim2.fromOffset(1740, CARD.Y + 24), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.25, BorderSizePixel = 0, ClipsDescendants = true, Visible = false, Parent = ui }, {
	new("UIStroke", { Color = Theme.Text, Transparency = 0.85 }),
})
local reel = new("Frame", { Position = UDim2.fromOffset(0, 12), Size = UDim2.fromOffset(SPIN_CARDS * (CARD.X + 8), CARD.Y), BackgroundTransparency = 1, Parent = strip })
new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.new(0, 4, 1, 0), BackgroundColor3 = Theme.Money, BorderSizePixel = 0, ZIndex = 5, Parent = strip })
-- a dark band behind the result so it reads over the open lid
local resultBack = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(960, 618), Size = UDim2.fromOffset(900, 130), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.25, BorderSizePixel = 0, Visible = false, Parent = ui })
local result = txt({ TextSize = 64, Position = UDim2.fromOffset(0, 628), Size = UDim2.fromOffset(1920, 74), Parent = ui })
local resultSub = txt({ TextSize = 26, Position = UDim2.fromOffset(0, 704), Size = UDim2.fromOffset(1920, 32), Parent = ui })

local function ownedCount(key)
	for k, n in string.gmatch(player:GetAttribute("Crates") or "", "(%w+)=(%d+)") do
		if k == key then
			return tonumber(n)
		end
	end
	return 0
end

local function card(sk, i)
	local r = SkinCfg.Rarities[sk.Rarity]
	local f = new("Frame", { Position = UDim2.fromOffset((i - 1) * (CARD.X + 8), 0), Size = UDim2.fromOffset(CARD.X, CARD.Y), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = reel })
	new("ImageLabel", { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0, 104), BorderSizePixel = 0, BackgroundColor3 = sk.Glow or sk.Accent or Theme.Ink,
		Image = if sk.Texture and sk.Texture ~= 0 then "rbxassetid://" .. sk.Texture else "", ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(100, 100), Parent = f })
	new("Frame", { Position = UDim2.new(0, 0, 1, -6), Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = r.Color, BorderSizePixel = 0, Parent = f })
	txt({ Text = sk.Name, TextSize = 20, Position = UDim2.fromOffset(6, 116), Size = UDim2.new(1, -12, 0, 26), Parent = f })
	txt({ Text = r.Name, FontFace = Theme.Body, TextSize = 15, TextColor3 = r.Color, Position = UDim2.fromOffset(6, 140), Size = UDim2.new(1, -12, 0, 18), Parent = f })
	return f
end

-- the reel's filler follows the crate's odds, so it looks like what can drop
local function filler(crate)
	local byRarity = {}
	for _, s in SkinCfg.List do
		if not Market.BundleOnly["Skin:" .. s.Key] then
			byRarity[s.Rarity] = byRarity[s.Rarity] or {}
			table.insert(byRarity[s.Rarity], s)
		end
	end
	local total = 0
	for _, o in crate.Odds do
		total += o[2]
	end
	local r = math.random() * total
	for _, o in crate.Odds do
		r -= o[2]
		if r <= 0 and byRarity[o[1]] then
			local list = byRarity[o[1]]
			return list[math.random(#list)]
		end
	end
	return SkinCfg.List[1]
end

-- ── the room
local function build(crate)
	local folder = Instance.new("Folder")
	folder.Name = "CrateRoomWorld"
	local o = ORIGIN
	local concrete = Color3.fromRGB(52, 54, 58)
	-- a closed box round the camera (user 2026-12-10: during the roll "you can see outside the room"): the back wall was
	-- 40 wide with no sides or ceiling, so a wide screen saw the sky past its ends
	part({ Size = Vector3.new(64, 1, 44), CFrame = CFrame.new(o + Vector3.new(0, -0.5, -4)), Color = Color3.fromRGB(38, 40, 44), Material = Enum.Material.Concrete, CanCollide = true, Parent = folder })
	part({ Size = Vector3.new(64, 30, 1), CFrame = CFrame.new(o + Vector3.new(0, 14, 9)), Color = concrete, Material = Enum.Material.Concrete, Parent = folder })
	part({ Size = Vector3.new(64, 1, 44), CFrame = CFrame.new(o + Vector3.new(0, 29, -4)), Color = Color3.fromRGB(30, 31, 34), Material = Enum.Material.Concrete, Parent = folder })
	part({ Size = Vector3.new(64, 30, 1), CFrame = CFrame.new(o + Vector3.new(0, 14, -26)), Color = concrete, Material = Enum.Material.Concrete, Parent = folder })
	for side = -1, 1, 2 do
		part({ Size = Vector3.new(1, 30, 44), CFrame = CFrame.new(o + Vector3.new(side * 32, 14, -4)), Color = concrete, Material = Enum.Material.Concrete, Parent = folder })
	end
	part({ Size = Vector3.new(64, 0.3, 0.2), CFrame = CFrame.new(o + Vector3.new(0, 0.9, 8.4)), Color = Color3.fromRGB(120, 112, 88), Material = Enum.Material.SmoothPlastic, Parent = folder })
	local tube = part({ Size = Vector3.new(5, 0.25, 0.5), CFrame = CFrame.new(o + Vector3.new(0, 14, 2)), Color = Color3.fromRGB(230, 240, 236), Material = Enum.Material.Neon, Parent = folder })
	local spot = Instance.new("SpotLight")
	spot.Face, spot.Angle, spot.Range, spot.Brightness = Enum.NormalId.Bottom, 60, 24, 2.6
	spot.Parent = tube
	local key = part({ Size = Vector3.one, Transparency = 1, CFrame = CFrame.lookAt(o + Vector3.new(0, 5, -8), o + Vector3.new(0, 1.5, 0)), Parent = folder })
	local fill = Instance.new("PointLight")
	fill.Range, fill.Brightness, fill.Color = 14, 4.5, Color3.fromRGB(255, 236, 214)
	fill.Parent = part({ Size = Vector3.one, Transparency = 1, CFrame = CFrame.new(o + Vector3.new(-1.5, 3.2, -4)), Parent = folder })
	local kl = Instance.new("SpotLight")
	kl.Face, kl.Angle, kl.Range, kl.Brightness, kl.Color = Enum.NormalId.Front, 45, 20, 3.5, Color3.fromRGB(255, 244, 232)
	kl.Parent = key
	local lamp = part({ Size = Vector3.new(0.8, 0.5, 0.4), CFrame = CFrame.new(o + Vector3.new(9, 9, 8.4)), Color = Color3.fromRGB(255, 40, 30), Material = Enum.Material.Neon, Parent = folder })
	local red = Instance.new("PointLight")
	red.Color, red.Range, red.Brightness = Color3.fromRGB(255, 40, 30), 26, 1
	red.Parent = lamp
	local m, lid, lock, plate = CrateRoom.model(CFrame.new(o), crate.Color)
	m.Parent = folder
	-- inner glow (shows when the lid opens)
	local glow = Instance.new("PointLight")
	glow.Range, glow.Brightness, glow.Enabled = 14, 0, true
	glow.Parent = part({ Size = Vector3.one, Transparency = 1, CFrame = CFrame.new(o + Vector3.new(0, 2.4, 0)), Parent = folder })
	folder.Parent = workspace
	return folder, m, lid, lock, glow, plate
end

local function fadeTo(t)
	local tw = TweenService:Create(cover, TweenInfo.new(0.3), { BackgroundTransparency = t })
	tw:Play()
	tw.Completed:Wait()
end

local dust = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(120, 112, 100)),
	LightInfluence = 1,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 3) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(0.8, 1.4),
	Speed = NumberRange.new(6, 12),
	SpreadAngle = Vector2.new(85, 8),
	Drag = 4,
	Rotation = NumberRange.new(0, 360),
})

local chips = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(70, 66, 58)),
	LightInfluence = 1,
	Size = NumberSequence.new(0.12),
	Lifetime = NumberRange.new(0.5, 0.9),
	Speed = NumberRange.new(8, 16),
	SpreadAngle = Vector2.new(70, 70),
	Acceleration = Vector3.new(0, -50, 0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-300, 300),
})

-- a camera shake about the resting view: strength k, for t seconds
local function shake(s, k, t)
	local cam = workspace.CurrentCamera
	local t0 = os.clock()
	while os.clock() - t0 < t do
		local f = 1 - (os.clock() - t0) / t
		local a = k * f * f
		cam.CFrame = s.camCF * CFrame.new((math.random() - 0.5) * a, (math.random() - 0.5) * a, 0) * CFrame.Angles((math.random() - 0.5) * a * 0.08, 0, (math.random() - 0.5) * a * 0.1)
		RunService.RenderStepped:Wait()
	end
	cam.CFrame = s.camCF
end

-- the crate falls in from above (hidden up there until now) and slams onto the floor
local function slam(s)
	local o = ORIGIN
	s.crate:PivotTo(CFrame.new(o + Vector3.new(0, 16, 0)) * CFrame.Angles(0, math.rad(8), math.rad(4)))
	Sfx.play("CrateFall")
	local t0 = os.clock()
	while os.clock() - t0 < 0.38 do
		local u = (os.clock() - t0) / 0.38
		s.crate:PivotTo(CFrame.new(o + Vector3.new(0, 16 * (1 - u * u), 0)) * CFrame.Angles(0, math.rad(8 * (1 - u)), math.rad(4 * (1 - u))))
		RunService.RenderStepped:Wait()
	end
	s.crate:PivotTo(CFrame.new(o))
	Sfx.play("CrateSlam")
	Sfx.play("CrateClunk")
	Fx.burst(dust, o + Vector3.new(0, 0.1, 0), Vector3.yAxis, 30)
	Fx.burst(chips, o + Vector3.new(0, 0.2, 0), Vector3.yAxis, 16)
	-- a little settle bounce
	task.spawn(function()
		for i = 1, 8 do
			s.crate:PivotTo(CFrame.new(o + Vector3.new(0, 0.12 * math.sin(i / 8 * math.pi) * (1 - i / 8), 0)))
			RunService.RenderStepped:Wait()
		end
		s.crate:PivotTo(CFrame.new(o))
	end)
	shake(s, 0.9, 0.45)
end

-- ── the reveal by rarity (user 2026-12-02): UNIQUE a blue light, a few particles and a chime; EPIC purple lightning on
-- the wall behind with a purple light, thunder and a zap; LEGENDARY a gold light shining down from above with a beam
-- and gold particles swirling round the crate, and a shimmer. Lives in s.fx (cleared for the next crate).
local function sparkle(color: Color3, rate: number, rise: number)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(color)
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(1.2, 2.2)
	e.Speed = NumberRange.new(1.5, rise)
	e.SpreadAngle = Vector2.new(60, 60)
	e.Acceleration = Vector3.new(0, 1.5, 0)
	e.RotSpeed = NumberRange.new(-180, 180)
	e.Rate = rate
	return e
end

local function holder(s, name, cf, size)
	local p = part({ Name = name, Size = size or Vector3.one, CFrame = cf, Transparency = 1, Parent = s.fx })
	return p
end

local function bolt(s, from: Vector3, to: Vector3, color: Color3)
	-- a zigzag of thin neon segments
	local m = Instance.new("Model")
	m.Name = "Bolt"
	local pts = { from }
	local n = 7
	for i = 1, n - 1 do
		local base = from:Lerp(to, i / n)
		table.insert(pts, base + Vector3.new((math.random() - 0.5) * 1.6, (math.random() - 0.5) * 0.6, 0))
	end
	table.insert(pts, to)
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		part({ Size = Vector3.new(0.12, 0.12, (b - a).Magnitude + 0.06), CFrame = CFrame.lookAt((a + b) / 2, b), Color = color, Material = Enum.Material.Neon, Parent = m })
	end
	m.Parent = s.fx
	return m
end

local function rarityFx(s, rarity: string?)
	local o = ORIGIN
	if rarity == "Unique" then
		local blue = Color3.fromRGB(80, 160, 255)
		local h = holder(s, "UniqueFx", CFrame.new(o + Vector3.new(0, 2.6, 0)))
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = blue, 18, 0
		l.Parent = h
		TweenService:Create(l, TweenInfo.new(0.4), { Brightness = 4 }):Play()
		local e = sparkle(blue, 0, 4)
		e.Parent = h
		e:Emit(24)
		Sfx.play("RevealUnique")
	elseif rarity == "Epic" then
		local purple = Color3.fromRGB(186, 92, 255)
		local h = holder(s, "EpicFx", CFrame.new(o + Vector3.new(0, 7, 4)))
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = purple, 40, 0
		l.Parent = h
		Sfx.play("Thunder")
		Sfx.play("RevealEpic")
		task.spawn(function()
			-- three strikes on the wall behind, the room flashing purple with each
			for _ = 1, 3 do
				local x = (math.random() - 0.5) * 18
				local b = bolt(s, o + Vector3.new(x, 18, 8.3), o + Vector3.new(x + (math.random() - 0.5) * 6, 1, 8.3), purple)
				l.Brightness = 8
				task.wait(0.07)
				l.Brightness = 2
				task.wait(0.05)
				l.Brightness = 7
				task.wait(0.18)
				b:Destroy()
				l.Brightness = 3
				task.wait(0.25 + math.random() * 0.3)
			end
			TweenService:Create(l, TweenInfo.new(1.2), { Brightness = 3.5 }):Play()
		end)
		local e = sparkle(purple, 0, 5)
		e.Parent = holder(s, "EpicSparks", CFrame.new(o + Vector3.new(0, 2.6, 0)))
		e:Emit(30)
	elseif rarity == "Legendary" or rarity == "Exclusive" then
		local gold = Color3.fromRGB(255, 200, 70)
		-- the light from above: a spotlight straight down and a soft beam of light
		local top = holder(s, "LegendaryLight", CFrame.new(o + Vector3.new(0, 16, 0)) * CFrame.Angles(math.rad(-90), 0, 0))
		local sp = Instance.new("SpotLight")
		sp.Face, sp.Angle, sp.Range, sp.Brightness, sp.Color = Enum.NormalId.Front, 40, 30, 0, gold
		sp.Parent = top
		TweenService:Create(sp, TweenInfo.new(0.6), { Brightness = 12 }):Play()
		-- thin shafts of light falling onto the crate (one big beam read as a murky block), a glow pool on the floor
		for i, sh in ipairs({ { 0, 1.1, 0.8 }, { -1.3, 0.55, 0.86 }, { 1.2, 0.6, 0.86 }, { 0.5, 0.35, 0.9 } }) do
			local beam = part({ Name = "Shaft" .. i, Shape = Enum.PartType.Cylinder, Size = Vector3.new(15, sh[2], sh[2]),
				CFrame = CFrame.new(o + Vector3.new(sh[1], 9.5, (i % 2) * 0.6 - 0.3)) * CFrame.Angles(0, 0, math.rad(90 + sh[1] * 3)),
				Color = Color3.fromRGB(255, 230, 150), Material = Enum.Material.Neon, Transparency = 1, CastShadow = false, Parent = s.fx })
			TweenService:Create(beam, TweenInfo.new(0.5 + i * 0.08), { Transparency = sh[3] }):Play()
		end
		local pool = part({ Name = "GlowPool", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.05, 7, 7), CFrame = CFrame.new(o + Vector3.new(0, 0.03, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = gold, Material = Enum.Material.Neon, Transparency = 1, CastShadow = false, Parent = s.fx })
		TweenService:Create(pool, TweenInfo.new(0.6), { Transparency = 0.75 }):Play()
		local glow = Instance.new("PointLight")
		glow.Color, glow.Range, glow.Brightness = gold, 22, 0
		glow.Parent = holder(s, "LegendaryGlow", CFrame.new(o + Vector3.new(0, 3, -1)))
		TweenService:Create(glow, TweenInfo.new(0.6), { Brightness = 5 }):Play()
		-- gold particles round the crate, rising and swirling
		local ring = holder(s, "LegendarySparks", CFrame.new(o + Vector3.new(0, 0.5, 0)), Vector3.new(6, 1, 4))
		local e = sparkle(gold, 40, 6)
		e.Parent = ring
		e:Emit(40)
		Sfx.play("RevealLegendary")
		Sfx.play("RevealLegendary2")
	end
end

-- ── the reveal punch (user 2026-12-11: "crate reveal punches need to happen especially on rarer pieces"), on top of
-- rarityFx and growing with the tier: Epic up first hold a beat (hit-stop: the screen dims, nothing moves), then a
-- flash of the rarity colour, the camera kicks in (FOV snaps tighter, springs back) and shakes, the name slams down
-- from big, and a shockwave ring runs across the floor.
local PUNCH = { Basic = 0, Uncommon = 1, Unique = 2, Epic = 3, Legendary = 4, Exclusive = 4 }
local flash = new("Frame", { Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0, Parent = gui })
local resultScale = new("UIScale", { Parent = result })

local function hitStop(k: number)
	if k < 3 then
		return
	end
	flash.BackgroundColor3 = Color3.new(0, 0, 0)
	flash.BackgroundTransparency = 0.5
	task.wait(0.16 + (k - 3) * 0.1)
end

local function punch(s, k: number, color: Color3)
	local cam = workspace.CurrentCamera
	flash.BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.4)
	flash.BackgroundTransparency = 1 - ({ 0.1, 0.22, 0.35, 0.5, 0.65 })[k + 1]
	TweenService:Create(flash, TweenInfo.new(0.25 + 0.15 * k, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
	resultScale.Scale = if k >= 2 then 1.9 else 1.3
	TweenService:Create(resultScale, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 1 }):Play()
	if k >= 1 then
		local fov = cam.FieldOfView
		cam.FieldOfView = fov - 2.5 * k
		TweenService:Create(cam, TweenInfo.new(0.7, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { FieldOfView = fov }):Play()
		task.spawn(shake, s, 0.22 * k, 0.25 + 0.1 * k)
	end
	if k >= 2 then
		Sfx.play("CrateSlam")
	end
	if k >= 3 then
		local o = ORIGIN
		local ring = part({ Name = "Shockwave", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.06, 1, 1), CFrame = CFrame.new(o + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color = color, Material = Enum.Material.Neon, Transparency = 0.2, CastShadow = false, Parent = s.fx })
		local d = if k >= 4 then 30 else 20
		TweenService:Create(ring, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.06, d, d), Transparency = 1 }):Play()
	end
end

local function spin(s, drop)
	reel:ClearAllChildren()
	local crate = s.crate_
	for i = 1, SPIN_CARDS do
		card(if i == WIN_AT then SKIN[drop.item] or SkinCfg.List[1] else filler(crate), i)
	end
	strip.Visible = true
	local step = CARD.X + 8
	-- stop somewhere inside the winning card (not dead centre every time)
	local land = (WIN_AT - 1) * step + CARD.X / 2 + (math.random() - 0.5) * CARD.X * 0.7
	local goal = 870 - land -- (the marker sits at the strip's middle: 1740 / 2, in layout px)
	reel.Position = UDim2.fromOffset(0, 12)
	local tw = TweenService:Create(reel, TweenInfo.new(5.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(goal, 12) })
	tw:Play()
	-- a tick each time a card passes the marker
	local lastIdx = 0
	local conn = RunService.RenderStepped:Connect(function()
		local idx = math.floor((870 - reel.Position.X.Offset) / step)
		if idx ~= lastIdx then
			lastIdx = idx
			Sfx.play("BoxTick")
		end
	end)
	tw.Completed:Wait()
	conn:Disconnect()
	local sk = SKIN[drop.item]
	local r = sk and SkinCfg.Rarities[sk.Rarity]
	local k = if drop.dupe then 0 else (sk and PUNCH[sk.Rarity] or 0)
	hitStop(k)
	Sfx.play("BoxReveal")
	Sfx.play("PickupDing")
	result.Text = if drop.dupe then "DUPLICATE" else (sk and sk.Name or "?")
	result.TextColor3 = r and r.Color or Theme.Text
	resultSub.Text = if drop.dupe then "You own every " .. string.upper(drop.rarity) .. " skin: +" .. drop.back .. " Credits back." else (r and r.Name .. " SKIN  ·  put it on any weapon in LOADOUT" or "")
	resultSub.TextColor3 = Theme.Text
	-- the glow inside turns the drop's rarity colour
	local rc = r and r.Color or Color3.new(1, 1, 1)
	if s.glow then
		s.glow.Color = rc
	end
	if s.plate then
		for _, p in s.plate:GetDescendants() do
			if p:IsA("BasePart") then
				p.Color = rc
			end
		end
	end
	resultBack.Visible = true
	punch(s, k, rc)
	rarityFx(s, sk and sk.Rarity)
end

local function drawCount()
	if not state then
		return
	end
	local n = ownedCount(state.crate_.Key)
	countText.Text = "YOU HAVE " .. n
	openL.Text = if state.phase == "done" then (if n > 0 then "OPEN ANOTHER  (x" .. n .. ")" else "NONE LEFT") else "OPEN  (x" .. n .. ")"
	openB:SetAttribute("Disabled", (state.phase == "opening" or n < 1) or nil)
	continueB.Visible = state.phase == "done"
	openB.Position = if state.phase == "done" then UDim2.fromOffset(820, 940) else UDim2.fromOffset(960, 940)
end

-- a fresh crate on the floor, locked
local function newCrate()
	local s = state
	if s.crate then
		s.crate:Destroy()
	end
	local m, lid, lock, plate = CrateRoom.model(CFrame.new(ORIGIN), s.crate_.Color)
	m.Parent = s.folder
	s.crate, s.lid, s.lock, s.plate = m, lid, lock, plate
	m:PivotTo(CFrame.new(ORIGIN + Vector3.new(0, 16, 0)))
	if s.fx then
		s.fx:ClearAllChildren()
	end
	s.camCF = s.restCF
	workspace.CurrentCamera.CFrame = s.restCF
	s.glow.Brightness = 0
	strip.Visible = false
	resultBack.Visible = false
	result.Text, resultSub.Text = "", ""
	s.phase = "locked"
	drawCount()
	slam(s)
end

function CrateRoom.open(crate)
	if state then
		return
	end
	fadeTo(0)
	local cam = workspace.CurrentCamera
	local folder, m, lid, lock, glow, plate = build(crate)
	m:PivotTo(CFrame.new(ORIGIN + Vector3.new(0, 16, 0))) -- (out of view until it falls in)
	-- low angle, looking up at the crate
	local camCF = CFrame.lookAt(ORIGIN + Vector3.new(0, 2.1, -8.6), ORIGIN + Vector3.new(0, 1.9, 0)) -- (eye just under the lid: a low angle)
	local fx = Instance.new("Folder")
	fx.Name = "Fx"
	fx.Parent = folder
	state = { fx = fx, crate_ = crate, folder = folder, crate = m, lid = lid, lock = lock, glow = glow, plate = plate, camType = cam.CameraType, camCF = camCF, restCF = camCF, oldCF = cam.CFrame, fov = cam.FieldOfView, phase = "locked" }
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 55
	cam.CFrame = camCF
	Menu.gui.Enabled = false
	gui.Enabled = true
	player:SetAttribute("Showroom", true)
	title.Text = crate.Name
	stripe.BackgroundColor3 = crate.Color
	strip.Visible = false
	resultBack.Visible = false
	result.Text, resultSub.Text = "", ""
	state.exposure = Lighting.ExposureCompensation
	Lighting.ExposureCompensation = state.exposure + 0.3
	drawCount()
	fadeTo(1)
	task.spawn(slam, state)
end

function CrateRoom.close()
	if not state or state.phase == "opening" then
		return
	end
	fadeTo(0)
	local s = state
	state = nil
	s.folder:Destroy()
	Lighting.ExposureCompensation = s.exposure
	local cam = workspace.CurrentCamera
	cam.CameraType = s.camType
	cam.CFrame = s.oldCF
	cam.FieldOfView = s.fov
	gui.Enabled = false
	Menu.gui.Enabled = true
	player:SetAttribute("Showroom", nil)
	fadeTo(1)
end

openB.Activated:Connect(function()
	if not state or openB:GetAttribute("Disabled") then
		return
	end
	Sfx.play("MenuClick")
	if state.phase == "done" then
		task.spawn(newCrate)
		return
	end
	state.phase = "opening"
	drawCount()
	Net.fire("Market", "crate", state.crate_.Key)
end)
back.Activated:Connect(function()
	Sfx.play("MenuClick")
	CrateRoom.close()
end)
continueB.Activated:Connect(function()
	Sfx.play("MenuClick")
	CrateRoom.close()
end)

-- the server's answer: padlock falls, lid opens, the reel spins
Net.on("Market", function(e)
	local s = state
	if not s or s.phase ~= "opening" then
		return
	end
	if not e.crate then
		s.phase = "locked"
		result.Text = e.text or ""
		result.TextColor3 = Theme.Alert
		drawCount()
		return
	end
	task.spawn(function()
		local cam = workspace.CurrentCamera
		-- 1. the camera eases in toward the lock
		local close = CFrame.lookAt(ORIGIN + Vector3.new(0.6, 1.9, -5.4), ORIGIN + Vector3.new(0, 1.7, 0))
		Sfx.play("CamWhoosh")
		local from = s.camCF
		local t0 = os.clock()
		while os.clock() - t0 < 0.5 do
			local u = (os.clock() - t0) / 0.5
			u = u * u * (3 - 2 * u)
			cam.CFrame = from:Lerp(close, u)
			RunService.RenderStepped:Wait()
		end
		s.camCF = close
		-- 2. the lock rattles on its hasp
		local start = s.lock:GetPivot()
		Sfx.play("LockRattle")
		t0 = os.clock()
		while os.clock() - t0 < 0.55 do
			local a = math.sin((os.clock() - t0) * 55) * 0.12
			s.lock:PivotTo(start * CFrame.Angles(0, 0, a) * CFrame.new(0, 0, -0.01 * math.abs(a) * 10))
			RunService.RenderStepped:Wait()
		end
		s.lock:PivotTo(start)
		-- 3. it unlocks: the shackle springs up out of the body
		Sfx.play("LockUnlock")
		local shackle = {}
		for _, p in s.lock:GetDescendants() do
			if p:IsA("BasePart") and p.Name:match("^Shackle") then
				table.insert(shackle, { p = p, cf = p.CFrame })
			end
		end
		for i = 1, 6 do
			for _, sh in shackle do
				sh.p.CFrame = sh.cf + Vector3.new(0, 0.12 * (i / 6), 0)
			end
			RunService.RenderStepped:Wait()
		end
		task.wait(0.12)
		-- 4. it drops to the floor with a tumble and a clank
		start = s.lock:GetPivot()
		local floorY = ORIGIN.Y + 0.28 - start.Position.Y
		t0 = os.clock()
		while os.clock() - t0 < 0.5 do
			local u = (os.clock() - t0) / 0.5
			s.lock:PivotTo(start * CFrame.new(0.12 * u, floorY * (u * u), -0.8 * u) * CFrame.Angles(-1.5 * u, 0, 0.9 * u))
			RunService.RenderStepped:Wait()
		end
		Sfx.play("LockClank")
		local landed = s.lock:GetPivot()
		for i = 1, 6 do
			s.lock:PivotTo(landed * CFrame.new(0, 0.1 * math.sin(i / 6 * math.pi), -0.03 * i))
			RunService.RenderStepped:Wait()
		end
		task.wait(0.2)
		-- 4b. the camera shoots back out to where it started, so the lid and the roll play in full view (user 2026-12-02)
		Sfx.play("CamWhoosh")
		local near = cam.CFrame
		t0 = os.clock()
		while os.clock() - t0 < 0.28 do
			local u = (os.clock() - t0) / 0.28
			u = 1 - (1 - u) ^ 3
			cam.CFrame = near:Lerp(s.restCF, u)
			RunService.RenderStepped:Wait()
		end
		s.camCF = s.restCF
		cam.CFrame = s.restCF
		-- 5. the lid is kicked open: snaps back past open, bounces, dust puffs out, the light spills
		Sfx.play("LidKick")
		Fx.burst(dust, ORIGIN + Vector3.new(0, 2.5, -1.2), Vector3.yAxis, 12)
		local pivot = s.lid:GetPivot()
		t0 = os.clock()
		task.spawn(shake, s, 0.35, 0.25)
		while os.clock() - t0 < 0.45 do
			local u = math.min(1, (os.clock() - t0) / 0.45)
			-- fast out to 118 deg, settles back to 105
			local ang = if u < 0.45 then 118 * (u / 0.45) ^ 0.6 else 118 - 13 * math.sin((u - 0.45) / 0.55 * math.pi * 0.5)
			s.lid:PivotTo(pivot * CFrame.Angles(math.rad(ang), 0, 0))
			s.glow.Brightness = 3 * u
			if s.plate then
				for _, p in s.plate:GetDescendants() do
					if p:IsA("BasePart") then
						p.Transparency = 1 - u
					end
				end
			end
			RunService.RenderStepped:Wait()
		end
		Sfx.play("BoxOpen")
		spin(s, e.crate)
		s.phase = "done"
		drawCount()
	end)
end)
player:GetAttributeChangedSignal("Crates"):Connect(drawCount)

return CrateRoom
