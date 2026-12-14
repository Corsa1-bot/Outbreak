-- Settings panel: tabs from Config.Settings, one row per setting, live crosshair preview.
-- Panel.open() / Panel.close(); the "Open settings" key toggles it. Sets local attr InSettings while open.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Settings)
local Settings = require(script.Parent)
local Code = require(script.Parent.Code)
local UI = script.Parent.Parent.UI
local Theme = require(UI.Theme)
local new = require(UI.New)
local fit = require(UI.Scale)
local Reticle = require(UI.Reticle)
local Menu = require(UI.Menu)
local EndGame = require(UI.EndGame)

local player = Players.LocalPlayer
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local CONTROL_X = 560
local ROW_W = 1080

local Panel = {}

local function text(props)
	props.BackgroundTransparency = 1
	props.FontFace = props.FontFace or Theme.Body
	props.TextColor3 = props.TextColor3 or Theme.Text
	props.TextXAlignment = props.TextXAlignment or LEFT
	return new("TextLabel", props)
end

local function button(props)
	props.AutoButtonColor = false
	props.BorderSizePixel = 0
	props.FontFace = props.FontFace or Theme.Font
	props.TextColor3 = props.TextColor3 or Theme.Text
	props.BackgroundColor3 = props.BackgroundColor3 or Theme.Text
	props.BackgroundTransparency = props.BackgroundTransparency or 0.92
	return new("TextButton", props)
end

local function box(props)
	props.BorderSizePixel = 0
	props.BackgroundColor3 = Theme.Ink
	props.BackgroundTransparency = 0.2
	props.FontFace = Theme.Body
	props.TextColor3 = Theme.Text
	props.ClearTextOnFocus = false
	local b = new("TextBox", props)
	new("UIStroke", { Color = Theme.Text, Transparency = 0.8, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = b })
	return b
end

local gui = new("ScreenGui", {
	Name = "Settings",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 40,
	Enabled = false,
	ScreenInsets = Enum.ScreenInsets.None,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})
new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Theme.Ink,
	BackgroundTransparency = 0, -- opaque: nothing behind (menu, HUD) shows through
	BorderSizePixel = 0,
	Parent = gui,
})
local root = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(1920, 1080),
	BackgroundTransparency = 1,
	Parent = gui,
})
fit(root)

text({ Text = "SETTINGS", FontFace = Theme.Font, TextSize = 96, Position = UDim2.fromOffset(96, 48), Size = UDim2.fromOffset(700, 110), Parent = root })
new("Frame", { Position = UDim2.fromOffset(102, 160), Size = UDim2.fromOffset(84, 5), BackgroundColor3 = Theme.Red, BorderSizePixel = 0, Parent = root })

local closeKey = text({
	TextSize = 18,
	TextColor3 = Theme.Dim,
	TextXAlignment = RIGHT,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromOffset(1824, 128),
	Size = UDim2.fromOffset(300, 24),
	Parent = root,
})
local close = button({
	Text = "CLOSE",
	TextSize = 26,
	Modal = true,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromOffset(1824, 64),
	Size = UDim2.fromOffset(200, 56),
	BackgroundColor3 = Theme.Khaki,
	BackgroundTransparency = 0,
	TextColor3 = Theme.Ink,
	Parent = root,
})
local resetTab = button({
	Text = "RESET TAB",
	TextSize = 22,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromOffset(1604, 64),
	Size = UDim2.fromOffset(180, 56),
	Parent = root,
})
Settings.watch("KeySettings", function(key)
	closeKey.Text = ("OR PRESS %s"):format(key:upper())
end)

-- END GAME (user 2026-12-14): a red box bottom-right, only in a match (UI/EndGame.available); it opens the confirm
local endCaption = text({
	TextSize = 18,
	TextColor3 = Theme.Dim,
	TextXAlignment = RIGHT,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromOffset(1824, 904),
	Size = UDim2.fromOffset(584, 26),
	Visible = false,
	Parent = root,
})
local endButton = EndGame.redButton({
	Name = "EndGame",
	Text = "END GAME",
	TextSize = 30,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromOffset(1824, 936),
	Size = UDim2.fromOffset(584, 72),
	Parent = root,
})
endButton.Visible = false
endButton.Activated:Connect(EndGame.ask)
local function refreshEnd()
	local on = EndGame.available()
	endButton.Visible, endCaption.Visible = on, on
	if on then
		local round = workspace:GetAttribute("Round") or 0
		endCaption.Text = (if round > 0 then "ROUND " .. round else "MATCH STARTING") .. "  ·  LEAVE THIS RUN, BACK TO THE MENU"
	end
end

-- tabs
local tabBar = new("Frame", {
	Position = UDim2.fromOffset(96, 200),
	Size = UDim2.fromOffset(1728, 48),
	BackgroundTransparency = 1,
	Parent = root,
}, {
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 44), SortOrder = Enum.SortOrder.LayoutOrder }),
})
new("Frame", {
	Position = UDim2.fromOffset(96, 252),
	Size = UDim2.fromOffset(1728, 1),
	BackgroundColor3 = Theme.Text,
	BackgroundTransparency = 0.88,
	BorderSizePixel = 0,
	Parent = root,
})

local pages, tabButtons = {}, {}
local current

local function page(name)
	return new("ScrollingFrame", {
		Name = name,
		Position = UDim2.fromOffset(96, 276),
		Size = UDim2.fromOffset(ROW_W + 24, 760),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = Theme.Khaki,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Visible = false,
		Parent = root,
	}, {
		new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
		new("UIPadding", { PaddingBottom = UDim.new(0, 40) }),
	})
end

-- right side: crosshair preview on the crosshair tab, a note on the others
local side = new("Frame", {
	Position = UDim2.fromOffset(1240, 276),
	Size = UDim2.fromOffset(584, 760),
	BackgroundTransparency = 1,
	Parent = root,
})

-- formatting -----------------------------------------------------------------

local function round(v, step)
	return math.floor(v / step + 0.5) * step
end

local function show(row, v)
	if row.pct then
		return math.floor(v * 100 + 0.5) .. "%"
	elseif row.step >= 1 then
		return tostring(math.floor(v + 0.5))
	end
	return ("%.2f"):format(v)
end

local function keyName(name)
	return (name:gsub("(%l)(%u)", "%1 %2"):gsub("(%a)(%d)", "%1 %2")):upper()
end

-- row builders ---------------------------------------------------------------

local order = 0
local function rowFrame(parent, height)
	order += 1
	return new("Frame", {
		LayoutOrder = order,
		Size = UDim2.fromOffset(ROW_W, height or 54),
		BackgroundTransparency = 1,
		Parent = parent,
	})
end

local function label(row, f)
	text({ Text = row.label, TextSize = 24, Position = UDim2.fromOffset(16, 0), Size = UDim2.fromOffset(CONTROL_X - 32, 54), Parent = f })
	if row.desc then
		text({ Text = row.desc, TextSize = 18, TextColor3 = Theme.Dim, Position = UDim2.fromOffset(16, 42), Size = UDim2.fromOffset(CONTROL_X - 32, 24), Parent = f })
	end
end

local listening -- key row waiting for a key: {id, button}

local builders = {}

function builders.slider(row, f)
	local track = new("TextButton", {
		Text = "",
		AutoButtonColor = false,
		Position = UDim2.fromOffset(CONTROL_X, 17),
		Size = UDim2.fromOffset(360, 20),
		BackgroundTransparency = 1,
		Parent = f,
	})
	local line = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, 0, 0, 4),
		BackgroundColor3 = Theme.Text,
		BackgroundTransparency = 0.85,
		BorderSizePixel = 0,
		Parent = track,
	})
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.Khaki, BorderSizePixel = 0, Parent = line })
	local knob = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(16, 16),
		BackgroundColor3 = Theme.Khaki,
		BorderSizePixel = 0,
		Parent = track,
	})
	local value = box({
		Position = UDim2.fromOffset(CONTROL_X + 390, 9),
		Size = UDim2.fromOffset(110, 36),
		TextSize = 22,
		Parent = f,
	})

	local function setFrom(x)
		local a = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		Settings.set(row.id, math.clamp(round(row.min + a * (row.max - row.min), row.step), row.min, row.max))
	end
	local dragging = false
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFrom(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFrom(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	value.FocusLost:Connect(function()
		local n = tonumber((value.Text:gsub("[%%%s]", "")))
		if n then
			n = row.pct and n / 100 or n
			Settings.set(row.id, math.clamp(round(n, row.step), row.min, row.max))
		end
		value.Text = show(row, Settings.get(row.id))
	end)
	Settings.watch(row.id, function(v)
		local a = (v - row.min) / (row.max - row.min)
		fill.Size = UDim2.fromScale(a, 1)
		knob.Position = UDim2.fromScale(a, 0.5)
		if not value:IsFocused() then
			value.Text = show(row, v)
		end
	end)
end

function builders.toggle(row, f)
	local holder = new("Frame", {
		Position = UDim2.fromOffset(CONTROL_X, 9),
		Size = UDim2.fromOffset(180, 36),
		BackgroundTransparency = 1,
		Parent = f,
	})
	local segs = {}
	for i, name in { "OFF", "ON" } do
		segs[name] = button({
			Text = name,
			TextSize = 20,
			Position = UDim2.fromOffset((i - 1) * 90, 0),
			Size = UDim2.fromOffset(90, 36),
			Parent = holder,
		})
		segs[name].Activated:Connect(function()
			Settings.set(row.id, name == "ON")
		end)
	end
	Settings.watch(row.id, function(on)
		for name, b in segs do
			local active = (name == "ON") == on
			b.BackgroundColor3 = active and Theme.Khaki or Theme.Text
			b.BackgroundTransparency = active and 0 or 0.92
			b.TextColor3 = active and Theme.Ink or Theme.Dim
		end
	end)
end

function builders.choice(row, f)
	local function step(d)
		local i = table.find(row.options, Settings.get(row.id)) or 1
		Settings.set(row.id, row.options[(i - 1 + d) % #row.options + 1])
	end
	local prev = button({ Text = "<", TextSize = 22, Position = UDim2.fromOffset(CONTROL_X, 9), Size = UDim2.fromOffset(40, 36), Parent = f })
	local name = text({
		FontFace = Theme.Font,
		TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(CONTROL_X + 40, 9),
		Size = UDim2.fromOffset(240, 36),
		Parent = f,
	})
	local nxt = button({ Text = ">", TextSize = 22, Position = UDim2.fromOffset(CONTROL_X + 280, 9), Size = UDim2.fromOffset(40, 36), Parent = f })
	prev.Activated:Connect(function()
		step(-1)
	end)
	nxt.Activated:Connect(function()
		step(1)
	end)
	Settings.watch(row.id, function(v)
		name.Text = v
	end)
end

function builders.color(row, f)
	local swatches = {}
	for i, preset in Config.ColorPresets do
		local s = button({
			Text = "",
			Position = UDim2.fromOffset(CONTROL_X + (i - 1) * 40, 11),
			Size = UDim2.fromOffset(32, 32),
			BackgroundColor3 = Color3.fromHex(preset[2]),
			BackgroundTransparency = 0,
			Parent = f,
		})
		new("UIStroke", { Color = Theme.Text, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = s })
		swatches[preset[2]] = s
		s.Activated:Connect(function()
			Settings.set(row.id, preset[2])
		end)
	end
	local hex = box({
		Position = UDim2.fromOffset(CONTROL_X + 340, 9),
		Size = UDim2.fromOffset(160, 36),
		TextSize = 22,
		Parent = f,
	})
	hex.FocusLost:Connect(function()
		local v = hex.Text:gsub("[#%s]", ""):upper()
		if #v == 6 and v:match("^%x+$") then
			Settings.set(row.id, v)
		end
		hex.Text = "#" .. Settings.get(row.id)
	end)
	Settings.watch(row.id, function(v)
		for key, s in swatches do
			s.UIStroke.Transparency = key == v and 0 or 1
		end
		hex.Text = "#" .. v
	end)
end

function builders.key(row, f)
	local b = button({
		TextSize = 20,
		Position = UDim2.fromOffset(CONTROL_X, 9),
		Size = UDim2.fromOffset(240, 36),
		Parent = f,
	})
	local function refresh()
		local waiting = listening and listening.id == row.id
		b.Text = waiting and "PRESS A KEY" or keyName(Settings.get(row.id))
		b.BackgroundColor3 = waiting and Theme.Khaki or Theme.Text
		b.BackgroundTransparency = waiting and 0 or 0.92
		b.TextColor3 = waiting and Theme.Ink or Theme.Text
	end
	b.Activated:Connect(function()
		local old = listening
		listening = (not old or old.id ~= row.id) and { id = row.id, refresh = refresh } or nil
		if old then
			old.refresh()
		end
		refresh()
	end)
	Settings.watch(row.id, refresh)
end

function builders.code(row, f)
	local field = box({
		Position = UDim2.fromOffset(16, 6),
		Size = UDim2.fromOffset(700, 42),
		TextSize = 16,
		TextXAlignment = LEFT,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = f,
	})
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = field })
	local copy = button({ Text = "COPY", TextSize = 20, Position = UDim2.fromOffset(732, 6), Size = UDim2.fromOffset(150, 42), Parent = f })
	local apply = button({
		Text = "APPLY",
		TextSize = 20,
		Position = UDim2.fromOffset(898, 6),
		Size = UDim2.fromOffset(150, 42),
		BackgroundColor3 = Theme.Khaki,
		BackgroundTransparency = 0,
		TextColor3 = Theme.Ink,
		Parent = f,
	})
	local status = text({ TextSize = 18, TextColor3 = Theme.Dim, Position = UDim2.fromOffset(16, 52), Size = UDim2.fromOffset(1000, 24), Parent = f })
	f.Size = UDim2.fromOffset(ROW_W, 84)

	local function refresh()
		if not field:IsFocused() then
			field.Text = Code.encode()
		end
	end
	Settings.onAny(function(id)
		if id:sub(1, 1) == "X" then
			refresh()
		end
	end)
	refresh()
	-- Roblox can't write the clipboard: select the code so Ctrl+C copies it
	copy.Activated:Connect(function()
		field.Text = Code.encode()
		field:CaptureFocus()
		field.SelectionStart = 1
		field.CursorPosition = #field.Text + 1
		status.Text = "Selected. Press Ctrl+C to copy."
	end)
	apply.Activated:Connect(function()
		local ok = Code.apply(field.Text)
		status.Text = ok and "Crosshair applied." or "That's not an Outbreak crosshair code (starts with OB1)."
		status.TextColor3 = ok and Theme.Khaki or Theme.Red
		field.Text = Code.encode()
	end)
end

function builders.info(row, f)
	text({ Text = row.label, TextSize = 20, TextColor3 = Theme.Dim, TextWrapped = true, Position = UDim2.fromOffset(16, 0), Size = UDim2.fromOffset(ROW_W - 32, 54), Parent = f })
end

function builders.soon(row, f)
	label(row, f)
	f:FindFirstChildOfClass("TextLabel").TextColor3 = Theme.Dim
	local tag = text({
		Text = "COMING SOON",
		FontFace = Theme.Font,
		TextSize = 16,
		TextColor3 = Theme.Khaki,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(CONTROL_X, 13),
		Size = UDim2.fromOffset(140, 28),
		Parent = f,
	})
	new("UIStroke", { Color = Theme.Khaki, Transparency = 0.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = tag })
end

local function header(name, parent)
	local f = rowFrame(parent, 66)
	text({ Text = name, FontFace = Theme.Font, TextSize = 20, TextColor3 = Theme.Khaki, Position = UDim2.fromOffset(16, 28), Size = UDim2.fromOffset(600, 28), Parent = f })
	new("Frame", {
		Position = UDim2.fromOffset(16, 60),
		Size = UDim2.fromOffset(ROW_W - 32, 1),
		BackgroundColor3 = Theme.Text,
		BackgroundTransparency = 0.9,
		BorderSizePixel = 0,
		Parent = f,
	})
end

for i, tab in Config.Tabs do
	pages[tab] = page(tab)
	local b = button({
		Text = tab,
		TextSize = 28,
		LayoutOrder = i,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 48),
		BackgroundTransparency = 1,
		Parent = tabBar,
	})
	new("Frame", {
		Name = "Under",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 3),
		BackgroundColor3 = Theme.Khaki,
		BorderSizePixel = 0,
		Parent = b,
	})
	tabButtons[tab] = b
end

for _, row in Config.Rows do
	local parent = pages[row.tab]
	if row.head then
		header(row.head, parent)
	else
		local f = rowFrame(parent, row.desc and 72 or nil)
		if row.kind ~= "info" and row.kind ~= "code" and row.kind ~= "soon" then
			label(row, f)
			f.MouseEnter:Connect(function()
				f.BackgroundTransparency = 0.95
			end)
			f.MouseLeave:Connect(function()
				f.BackgroundTransparency = 1
			end)
			f.BackgroundColor3 = Theme.Text
		end
		builders[row.kind](row, f)
	end
end

-- crosshair preview ----------------------------------------------------------

local preview = new("Frame", {
	Size = UDim2.fromOffset(584, 400),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Parent = side,
}, {
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(58, 64, 66), Color3.fromRGB(24, 26, 28)) }),
	new("UIStroke", { Color = Theme.Text, Transparency = 0.85, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
})
local center = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(0, 0),
	BackgroundTransparency = 1,
	Parent = preview,
})
local previewReticle = Reticle.new(center)
-- the preview's UIScale would shrink the crosshair; counter it so it shows at real HUD size
local unscale = new("UIScale", { Parent = center })

local bgButtons = {}
for i, bg in { { "DARK", Color3.fromRGB(58, 64, 66), Color3.fromRGB(24, 26, 28) }, { "LIGHT", Color3.fromRGB(214, 210, 200), Color3.fromRGB(150, 146, 136) } } do
	local b = button({ Text = bg[1], TextSize = 18, Position = UDim2.fromOffset((i - 1) * 104, 412), Size = UDim2.fromOffset(96, 34), Parent = side })
	bgButtons[i] = b
	b.Activated:Connect(function()
		preview.UIGradient.Color = ColorSequence.new(bg[2], bg[3])
		for j, other in bgButtons do
			other.TextColor3 = i == j and Theme.Text or Theme.Dim
		end
	end)
end
bgButtons[2].TextColor3 = Theme.Dim

local simulate = { MOVE = true, FIRE = true }
for i, name in { "MOVE", "FIRE" } do
	local b = button({ Text = "SIMULATE " .. name, TextSize = 18, Position = UDim2.fromOffset(584 - i * 170, 412), Size = UDim2.fromOffset(162, 34), Parent = side })
	b.Activated:Connect(function()
		simulate[name] = not simulate[name]
		b.TextColor3 = simulate[name] and Theme.Text or Theme.Dim
	end)
end
text({
	Text = "Lines never sit inside your real spread. Movement and firing error widen them while you move or shoot. Share a crosshair with the code at the bottom.",
	TextSize = 18,
	TextColor3 = Theme.Dim,
	TextWrapped = true,
	TextYAlignment = Enum.TextYAlignment.Top,
	Position = UDim2.fromOffset(0, 466),
	Size = UDim2.fromOffset(584, 90),
	Parent = side,
})

local note = text({
	Text = "Changes apply instantly and are saved to your account.",
	TextSize = 20,
	TextColor3 = Theme.Dim,
	TextWrapped = true,
	TextYAlignment = Enum.TextYAlignment.Top,
	Size = UDim2.fromOffset(584, 80),
	Parent = side,
})

local err = { base = 16, move = 0, fire = 0 }
local fireAt = 0
local previewConn

local function renderPreview()
	local t = os.clock()
	err.move = simulate.MOVE and math.floor((math.sin(t * 1.6) + 1) * 6 + 0.5) or 0
	if simulate.FIRE and t - fireAt > 1.1 then
		fireAt = t
	end
	err.fire = simulate.FIRE and math.floor(math.max(0, 1 - (t - fireAt) * 2.2) * 14 + 0.5) or 0
	unscale.Scale = 1 / math.max(root.UIScale.Scale, 0.01)
	previewReticle:render(Settings.get, err, false, 0)
end

-- tabs + open/close ----------------------------------------------------------

local function selectTab(tab)
	current = tab
	for name, p in pages do
		p.Visible = name == tab
	end
	for name, b in tabButtons do
		b.TextColor3 = name == tab and Theme.Text or Theme.Dim
		b.Under.Visible = name == tab
	end
	local crosshair = tab == "CROSSHAIR"
	for _, c in side:GetChildren() do
		c.Visible = crosshair == (c ~= note)
	end
	if crosshair and gui.Enabled and not previewConn then
		previewConn = RunService.RenderStepped:Connect(renderPreview)
	elseif not (crosshair and gui.Enabled) and previewConn then
		previewConn:Disconnect()
		previewConn = nil
	end
end
for tab, b in tabButtons do
	b.Activated:Connect(function()
		selectTab(tab)
	end)
end

resetTab.Activated:Connect(function()
	for _, row in Config.Rows do
		if row.id and row.tab == current then
			Settings.set(row.id, row.default)
		end
	end
end)

function Panel.isOpen()
	return gui.Enabled
end

function Panel.open()
	if gui.Enabled then
		return
	end
	gui.Enabled = true
	player:SetAttribute("InSettings", true)
	root.Position = UDim2.new(0.5, 0, 0.5, 24)
	TweenService:Create(root, Theme.Fade, { Position = UDim2.fromScale(0.5, 0.5) }):Play()
	selectTab(current or Config.Tabs[1])
	task.spawn(function()
		while gui.Enabled do
			refreshEnd() -- the round ticks on, the vault cutscene starts, the match ends
			task.wait(0.25)
		end
	end)
end

function Panel.close()
	if not gui.Enabled then
		return
	end
	if listening then
		local l = listening
		listening = nil
		l.refresh()
	end
	gui.Enabled = false
	player:SetAttribute("InSettings", false)
	selectTab(current)
end

close.Activated:Connect(Panel.close)
EndGame.onEnded = Panel.close -- the run ended: the results show under the settings
Menu.on("SETTINGS", Panel.open)

UserInputService.InputBegan:Connect(function(input, processed)
	if input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end
	if listening then
		local id, l = listening.id, listening
		listening = nil
		local name = input.KeyCode.Name
		-- a key already used by another bind swaps over to this bind's old key
		for _, row in Config.Rows do
			if row.kind == "key" and row.id ~= id and Settings.get(row.id) == name then
				Settings.set(row.id, Settings.get(id))
			end
		end
		Settings.set(id, name)
		l.refresh()
		return
	end
	if processed then
		return
	end
	if input.KeyCode == Settings.key("KeySettings") then
		if EndGame.isOpen() then
			EndGame.cancel() -- P backs out of the END GAME confirm first
		elseif gui.Enabled then
			Panel.close()
		else
			Panel.open()
		end
	end
end)

return Panel
