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

-- ── the crate (placeholder kit): returns model, lid model (pivot on the back hinge), padlock model
function CrateRoom.model(at: CFrame, color: Color3)
	local m = Instance.new("Model")
	m.Name = "Crate"
	local olive = Color3.fromRGB(58, 62, 46)
	local steel = Color3.fromRGB(70, 72, 76)
	local W_, H, D = 4.6, 2.4, 2.8
	local function p(size, cf, col, mat, parent)
		return part({ Size = size, CFrame = at * cf, Color = col, Material = mat or Enum.Material.WoodPlanks, Parent = parent or m })
	end
	-- body: planked sides, steel corner posts, a rarity stripe, stencil band
	p(Vector3.new(W_, H, D), CFrame.new(0, H / 2, 0), olive)
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			p(Vector3.new(0.34, H + 0.04, 0.34), CFrame.new(sx * (W_ / 2 - 0.14), H / 2, sz * (D / 2 - 0.14)), steel, Enum.Material.DiamondPlate)
		end
	end
	p(Vector3.new(W_ + 0.06, 0.22, D + 0.06), CFrame.new(0, 0.5, 0), steel, Enum.Material.Metal)
	p(Vector3.new(W_ - 0.9, 0.16, 0.06), CFrame.new(0, H - 0.5, -D / 2 - 0.02), color, Enum.Material.Neon)
	p(Vector3.new(1.6, 0.55, 0.05), CFrame.new(-0.9, H / 2 - 0.15, -D / 2 - 0.03), Theme.Khaki, Enum.Material.SmoothPlastic)
	-- the hasp on the front
	p(Vector3.new(0.5, 0.5, 0.1), CFrame.new(0, H - 0.25, -D / 2 - 0.05), steel, Enum.Material.Metal)
	-- lid: its own model, pivot at the back hinge
	local lid = Instance.new("Model")
	lid.Name = "Lid"
	p(Vector3.new(W_ + 0.1, 0.5, D + 0.1), CFrame.new(0, H + 0.25, 0), olive, nil, lid)
	for sx = -1, 1, 2 do
		p(Vector3.new(0.34, 0.54, D + 0.14), CFrame.new(sx * (W_ / 2 - 0.14), H + 0.25, 0), steel, Enum.Material.DiamondPlate, lid)
	end
	p(Vector3.new(0.4, 0.5, 0.1), CFrame.new(0, H + 0.05, -D / 2 - 0.08), steel, Enum.Material.Metal, lid)
	lid.WorldPivot = at * CFrame.new(0, H + 0.25, D / 2)
	lid.Parent = m
	-- padlock: steel body + a bent shackle through the hasp
	local lock = Instance.new("Model")
	lock.Name = "Padlock"
	local brass = Color3.fromRGB(176, 142, 70)
	p(Vector3.new(0.55, 0.48, 0.22), CFrame.new(0, H - 0.62, -D / 2 - 0.2), brass, Enum.Material.Metal, lock)
	p(Vector3.new(0.08, 0.36, 0.08), CFrame.new(-0.18, H - 0.24, -D / 2 - 0.2), steel, Enum.Material.Metal, lock)
	p(Vector3.new(0.08, 0.36, 0.08), CFrame.new(0.18, H - 0.24, -D / 2 - 0.2), steel, Enum.Material.Metal, lock)
	p(Vector3.new(0.44, 0.08, 0.08), CFrame.new(0, H - 0.06, -D / 2 - 0.2), steel, Enum.Material.Metal, lock)
	p(Vector3.new(0.1, 0.16, 0.03), CFrame.new(0, H - 0.64, -D / 2 - 0.32), Color3.fromRGB(30, 26, 20), Enum.Material.SmoothPlastic, lock)
	lock.Parent = m
	return m, lid, lock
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

-- the spinner: a strip of cards under a centre marker
local strip = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(960, 640), Size = UDim2.fromOffset(1740, CARD.Y + 24), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.25, BorderSizePixel = 0, ClipsDescendants = true, Visible = false, Parent = ui }, {
	new("UIStroke", { Color = Theme.Text, Transparency = 0.85 }),
})
local reel = new("Frame", { Position = UDim2.fromOffset(0, 12), Size = UDim2.fromOffset(SPIN_CARDS * (CARD.X + 8), CARD.Y), BackgroundTransparency = 1, Parent = strip })
new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.new(0, 4, 1, 0), BackgroundColor3 = Theme.Money, BorderSizePixel = 0, ZIndex = 5, Parent = strip })
local result = txt({ TextSize = 64, Position = UDim2.fromOffset(0, 770), Size = UDim2.fromOffset(1920, 74), Parent = ui })
local resultSub = txt({ TextSize = 26, Position = UDim2.fromOffset(0, 846), Size = UDim2.fromOffset(1920, 32), Parent = ui })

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
	part({ Size = Vector3.new(40, 1, 40), CFrame = CFrame.new(o + Vector3.new(0, -0.5, 0)), Color = Color3.fromRGB(38, 40, 44), Material = Enum.Material.Concrete, CanCollide = true, Parent = folder })
	part({ Size = Vector3.new(40, 22, 1), CFrame = CFrame.new(o + Vector3.new(0, 10, 9)), Color = concrete, Material = Enum.Material.Concrete, Parent = folder })
	part({ Size = Vector3.new(40, 0.3, 0.2), CFrame = CFrame.new(o + Vector3.new(0, 0.9, 8.4)), Color = Color3.fromRGB(120, 112, 88), Material = Enum.Material.SmoothPlastic, Parent = folder })
	local tube = part({ Size = Vector3.new(5, 0.25, 0.5), CFrame = CFrame.new(o + Vector3.new(0, 14, 2)), Color = Color3.fromRGB(230, 240, 236), Material = Enum.Material.Neon, Parent = folder })
	local spot = Instance.new("SpotLight")
	spot.Face, spot.Angle, spot.Range, spot.Brightness = Enum.NormalId.Bottom, 60, 24, 2.6
	spot.Parent = tube
	local key = part({ Size = Vector3.one, Transparency = 1, CFrame = CFrame.lookAt(o + Vector3.new(0, 5, -8), o + Vector3.new(0, 1.5, 0)), Parent = folder })
	local kl = Instance.new("SpotLight")
	kl.Face, kl.Angle, kl.Range, kl.Brightness, kl.Color = Enum.NormalId.Front, 40, 18, 1.8, Color3.fromRGB(255, 244, 232)
	kl.Parent = key
	local lamp = part({ Size = Vector3.new(0.8, 0.5, 0.4), CFrame = CFrame.new(o + Vector3.new(9, 9, 8.4)), Color = Color3.fromRGB(255, 40, 30), Material = Enum.Material.Neon, Parent = folder })
	local red = Instance.new("PointLight")
	red.Color, red.Range, red.Brightness = Color3.fromRGB(255, 40, 30), 26, 1
	red.Parent = lamp
	local m, lid, lock = CrateRoom.model(CFrame.new(o), crate.Color)
	m.Parent = folder
	-- inner glow (shows when the lid opens)
	local glow = Instance.new("PointLight")
	glow.Range, glow.Brightness, glow.Enabled = 14, 0, true
	glow.Parent = part({ Size = Vector3.one, Transparency = 1, CFrame = CFrame.new(o + Vector3.new(0, 2.4, 0)), Parent = folder })
	folder.Parent = workspace
	return folder, m, lid, lock, glow, spot, tube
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

-- the crate drops in from above and slams onto the floor
local function slam(s)
	local o = ORIGIN
	local cam = workspace.CurrentCamera
	local base = CFrame.new(o + Vector3.new(0, 14, 0))
	s.crate:PivotTo(base)
	local t0 = os.clock()
	while os.clock() - t0 < 0.32 do
		local u = (os.clock() - t0) / 0.32
		s.crate:PivotTo(CFrame.new(o + Vector3.new(0, 14 * (1 - u * u), 0)))
		RunService.RenderStepped:Wait()
	end
	s.crate:PivotTo(CFrame.new(o))
	Sfx.play("BossSmash")
	Fx.burst(dust, o + Vector3.new(0, 0.1, 0), Vector3.yAxis, 18)
	-- the jolt: the camera dips and settles
	local rest = s.camCF
	for i = 1, 8 do
		local k = (1 - i / 8)
		cam.CFrame = rest * CFrame.new((math.random() - 0.5) * 0.5 * k, (math.random() - 0.5) * 0.5 * k, 0) * CFrame.Angles(0, 0, (math.random() - 0.5) * 0.05 * k)
		task.wait(0.03)
	end
	cam.CFrame = rest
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
			Sfx.play("MenuHover")
		end
	end)
	tw.Completed:Wait()
	conn:Disconnect()
	local sk = SKIN[drop.item]
	local r = sk and SkinCfg.Rarities[sk.Rarity]
	Sfx.play("PickupDing")
	result.Text = if drop.dupe then "DUPLICATE" else (sk and sk.Name or "?")
	result.TextColor3 = r and r.Color or Theme.Text
	resultSub.Text = if drop.dupe then "You own every " .. string.upper(drop.rarity) .. " skin: +" .. drop.back .. " Credits back." else (r and r.Name .. " SKIN  ·  put it on any weapon in LOADOUT" or "")
	resultSub.TextColor3 = Theme.Dim
	if s.glow then
		s.glow.Color = r and r.Color or Color3.new(1, 1, 1)
	end
end

local function drawCount()
	if not state then
		return
	end
	local n = ownedCount(state.crate_.Key)
	countText.Text = "YOU HAVE " .. n
	openL.Text = if state.phase == "done" then (if n > 0 then "OPEN ANOTHER  (x" .. n .. ")" else "NONE LEFT") else "OPEN  (x" .. n .. ")"
	openB:SetAttribute("Disabled", (state.phase == "opening" or n < 1) or nil)
end

-- a fresh crate on the floor, locked
local function newCrate()
	local s = state
	if s.crate then
		s.crate:Destroy()
	end
	local m, lid, lock = CrateRoom.model(CFrame.new(ORIGIN), s.crate_.Color)
	m.Parent = s.folder
	s.crate, s.lid, s.lock = m, lid, lock
	s.glow.Brightness = 0
	strip.Visible = false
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
	local folder, m, lid, lock, glow = build(crate)
	-- low angle, looking up at the crate
	local camCF = CFrame.lookAt(ORIGIN + Vector3.new(0, 1.3, -9.5), ORIGIN + Vector3.new(0, 2.4, 0))
	state = { crate_ = crate, folder = folder, crate = m, lid = lid, lock = lock, glow = glow, camType = cam.CameraType, camCF = camCF, oldCF = cam.CFrame, fov = cam.FieldOfView, phase = "locked" }
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 55
	cam.CFrame = camCF
	Menu.gui.Enabled = false
	gui.Enabled = true
	player:SetAttribute("Showroom", true)
	title.Text = crate.Name
	stripe.BackgroundColor3 = crate.Color
	strip.Visible = false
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
		-- the padlock lets go and drops to the floor
		for _, p in s.lock:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored, p.CanCollide = false, true
			end
		end
		local body = s.lock:FindFirstChildWhichIsA("BasePart")
		if body then
			body.AssemblyLinearVelocity = Vector3.new(0.6, 2, -2.5)
		end
		for _, p in s.lock:GetDescendants() do
			if p:IsA("BasePart") and p ~= body then
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = body, p
				w.Parent = body
			end
		end
		Sfx.play("ThumperCaseLand")
		task.wait(0.45)
		-- the lid swings back, light spills out
		local pivot = s.lid:GetPivot()
		local t0 = os.clock()
		while os.clock() - t0 < 0.5 do
			local u = math.min(1, (os.clock() - t0) / 0.5)
			s.lid:PivotTo(pivot * CFrame.Angles(math.rad(-105) * (1 - (1 - u) ^ 3), 0, 0))
			s.glow.Brightness = 3 * u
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
