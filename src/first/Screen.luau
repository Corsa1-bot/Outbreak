-- The DAWN loading screen (one look for the join loader and the teleport hop; ReplicatedFirst.Loader runs it).
-- Laid out at 1920x1080 under one UIScale. Dark ink, the map card full-bleed (dimmed, slow drift), DAWN wordmark top
-- left, the map name bottom left, a progress bar with the honest step + counts over it, the four steps under it, and a
-- SKIP button bottom right once the loader shows it. Nothing here needs ReplicatedStorage (it runs before it exists).
local TweenService = game:GetService("TweenService")

local OSWALD = "rbxasset://fonts/families/Oswald.json"
local BOLD = Font.new(OSWALD, Enum.FontWeight.Bold)
local BODY = Font.new(OSWALD, Enum.FontWeight.Regular)
local INK = Color3.fromRGB(11, 12, 14)
local PANEL = Color3.fromRGB(34, 35, 38)
local TEXT = Color3.fromRGB(234, 230, 220)
local DIM = Color3.fromRGB(146, 142, 132)
local KHAKI = Color3.fromRGB(196, 186, 152)
local RED = Color3.fromRGB(198, 36, 32)

local STEPS = { "JOINING", "LOADING MAP", "LOADING TEXTURES", "READY" }
local BAR_W = 860

local Screen = {}
Screen.STEPS = STEPS
Screen.__index = Screen

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do
		(o :: any)[k] = v
	end
	o.Parent = parent
	return o
end

local function text(props, parent)
	local t = new("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = BOLD,
		TextColor3 = TEXT,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
	}, parent)
	for k, v in props do
		(t :: any)[k] = v
	end
	return t
end

-- map = { Id, Name, Image } or nil (lobby: the DAWN title in place of a map name). static = the teleport screen (Roblox
-- shows it as a still: the card drawn at once, it was already on the map page)
function Screen.new(map: { Name: string?, Image: string? }?, static: boolean?)
	local self = setmetatable({}, Screen)
	self.static = static == true
	local gui = new("ScreenGui", {
		Name = "Loading",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 1000,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, nil)
	self.gui = gui
	self.fades = {} -- { obj, prop } pairs the fade-out takes to 1

	local bg = new("Frame", { Name = "Bg", Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BorderSizePixel = 0 }, gui)
	table.insert(self.fades, { bg, "BackgroundTransparency" })

	-- the card, full-bleed, dimmed; it fades in once fetched (an unloaded image would flash grey)
	local card = new("ImageLabel", {
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.04, 1.04),
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Crop,
		ImageColor3 = Color3.fromRGB(120, 118, 114),
		ImageTransparency = 1,
	}, bg)
	self.card = card
	table.insert(self.fades, { card, "ImageTransparency" })
	-- ink from the bottom and the left, so the text always sits on dark
	for _, g in { { 90, 0.92, 0.15 }, { 0, 0.25, 1 } } do
		local f = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, BorderSizePixel = 0 }, bg)
		new("UIGradient", {
			Rotation = g[1],
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, if g[1] == 90 then 0.55 else g[2]),
				NumberSequenceKeypoint.new(0.55, if g[1] == 90 then 0.85 else 0.75),
				NumberSequenceKeypoint.new(1, if g[1] == 90 then g[3] else 1),
			}),
		}, f)
		table.insert(self.fades, { f, "BackgroundTransparency" })
	end

	local root = new("Frame", {
		Name = "Root",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(1920, 1080),
		BackgroundTransparency = 1,
	}, gui)
	local scale = new("UIScale", {}, root)
	local function fit()
		local cam = workspace.CurrentCamera
		local v = if cam then cam.ViewportSize else Vector2.new(1920, 1080)
		scale.Scale = math.max(0.3, math.min(v.X / 1920, v.Y / 1080))
		root.Size = UDim2.fromOffset(v.X / scale.Scale, v.Y / scale.Scale) -- fill the screen's shape at that scale
	end
	fit()
	self.fitConn = workspace.CurrentCamera and workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

	local function add(o, prop)
		table.insert(self.fades, { o, prop })
		return o
	end

	-- wordmark (top left), hidden on the lobby screen where DAWN is the title
	local mark = add(text({ Text = "DAWN", TextSize = 64, Position = UDim2.fromOffset(96, 64), Size = UDim2.fromOffset(300, 70) }, root), "TextTransparency")
	local markBar = add(new("Frame", { Position = UDim2.fromOffset(100, 136), Size = UDim2.fromOffset(56, 4), BackgroundColor3 = RED, BorderSizePixel = 0 }, root), "BackgroundTransparency")
	self.mark, self.markBar = mark, markBar

	-- bottom-left block, anchored to the bottom edge
	local block = new("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 96, 1, -84),
		Size = UDim2.fromOffset(1100, 330),
		BackgroundTransparency = 1,
	}, root)
	self.kicker = add(text({ Text = "", TextSize = 26, TextColor3 = KHAKI, Position = UDim2.fromOffset(4, 0), Size = UDim2.fromOffset(900, 34) }, block), "TextTransparency")
	self.title = add(text({ Text = "", TextSize = 100, Position = UDim2.fromOffset(0, 30), Size = UDim2.fromOffset(1100, 120) }, block), "TextTransparency")
	self.titleBar = add(new("Frame", { Position = UDim2.fromOffset(6, 156), Size = UDim2.fromOffset(84, 5), BackgroundColor3 = RED, BorderSizePixel = 0 }, block), "BackgroundTransparency")

	self.step = add(text({ Text = STEPS[1], TextSize = 28, Position = UDim2.fromOffset(2, 196), Size = UDim2.fromOffset(600, 36) }, block), "TextTransparency")
	self.count = add(text({
		Text = "",
		TextSize = 24,
		FontFace = BODY,
		TextColor3 = DIM,
		TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.fromOffset(BAR_W - 400, 198),
		Size = UDim2.fromOffset(400, 34),
	}, block), "TextTransparency")
	local track = add(new("Frame", { Position = UDim2.fromOffset(0, 242), Size = UDim2.fromOffset(BAR_W, 6), BackgroundColor3 = PANEL, BorderSizePixel = 0 }, block), "BackgroundTransparency")
	self.fill = add(new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = KHAKI, BorderSizePixel = 0 }, track), "BackgroundTransparency")

	-- the four steps under the bar: done = khaki, now = white, to come = dim
	self.stepLabels = {}
	local x = 0
	for i, name in STEPS do
		local l = add(text({ Text = name, TextSize = 20, FontFace = BODY, TextColor3 = DIM, Position = UDim2.fromOffset(x, 262), Size = UDim2.fromOffset(220, 28) }, block), "TextTransparency")
		self.stepLabels[i] = l
		x += math.ceil(#name * 11.5) + 40
	end

	local skip = new("TextButton", {
		Name = "Skip",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -96, 1, -84),
		Size = UDim2.fromOffset(170, 56),
		BackgroundColor3 = INK,
		BackgroundTransparency = 0.4,
		AutoButtonColor = false,
		FontFace = BOLD,
		Text = "SKIP",
		TextSize = 28,
		TextColor3 = KHAKI,
		Visible = false,
		Modal = true, -- frees the mouse even if a first-person camera has locked it
	}, root)
	new("UIStroke", { Color = KHAKI, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, skip)
	skip.MouseEnter:Connect(function()
		skip.BackgroundTransparency = 0.1
	end)
	skip.MouseLeave:Connect(function()
		skip.BackgroundTransparency = 0.4
	end)
	self.skip = skip

	self:setMap(map)
	self:setStep(1, 0, nil)
	return self
end

function Screen:setMap(map: { Name: string?, Image: string? }?)
	self.map = map
	local hasMap = map ~= nil and map.Name ~= nil
	self.mark.Visible, self.markBar.Visible = hasMap, hasMap
	self.kicker.Text = if hasMap then "ENTERING" else "SURVIVE UNTIL"
	self.title.Text = if hasMap then (map :: any).Name else "DAWN"
	self.gui:SetAttribute("Map", if map then (map :: any).Id else nil)
	self.gui:SetAttribute("MapName", if hasMap then (map :: any).Name else nil)
	self.gui:SetAttribute("MapImage", if map then (map :: any).Image else nil)
	local image = map and map.Image
	if image and self.static then
		self.card.Image = image
		self.card.ImageTransparency = 0
	elseif image and image ~= self.card.Image then
		self.card.Image = image
		self.card.ImageTransparency = 1
		task.spawn(function()
			-- fetched ahead of the map set (it lost the race to ~1000 meshes in a Studio run); faded in on the fetch's own
			-- status (ImageLabel.IsLoaded stayed false on a drawn card)
			local ok = false
			pcall(function()
				-- the label itself, not the id string: a bare image id string reads Failure
				game:GetService("ContentProvider"):PreloadAsync({ self.card }, function(_, status)
					ok = status == Enum.AssetFetchStatus.Success
				end)
			end)
			if ok and not self.gone and self.card.Image == image then
				TweenService:Create(self.card, TweenInfo.new(0.6), { ImageTransparency = 0 }):Play()
				-- slow drift: the card creeps in over the whole load
				TweenService:Create(self.card, TweenInfo.new(30, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1.12, 1.12) }):Play()
			end
		end)
	end
end

-- i = step index (1..4), frac = overall bar 0..1, count = "412 / 1077" or nil
function Screen:setStep(i: number, frac: number, count: string?)
	self.step.Text = STEPS[i]
	self.count.Text = count or ""
	for k, l in self.stepLabels do
		l.TextColor3 = if k < i then KHAKI elseif k == i then TEXT else DIM
		l.FontFace = if k == i then BOLD else BODY
	end
	self.frac = math.clamp(frac, self.frac or 0, 1) -- never runs backwards
	self.fill.Size = UDim2.fromScale(self.frac, 1)
end

function Screen:fadeOut(t: number)
	self.gone = true
	self.skip.Visible = false
	local info = TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	for _, f in self.fades do
		TweenService:Create(f[1], info, { [f[2]] = 1 }):Play()
	end
	task.delay(t + 0.05, function()
		if self.fitConn then
			self.fitConn:Disconnect()
		end
		self.gui:Destroy()
	end)
end

return Screen
