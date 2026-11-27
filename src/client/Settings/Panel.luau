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
local W = require(UI.Widgets)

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
	-- laid out inside the device safe area (the phone layout must clear the notch); the opaque backdrop bleeds past
	-- it. A PC has no insets.
	ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
	ClipToDeviceSafeArea = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})
new("Frame", {
	Position = UDim2.fromOffset(-120, -120),
	Size = UDim2.new(1, 240, 1, 240),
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
-- Every size comes from a layout L: PC (the 1080p page) or PHONE (the 760x360 canvas, 44+ px controls). Rows are
-- built once per layout; both follow the same Settings values.

local PC = {
	rowW = ROW_W, x = CONTROL_X, rowH = 54, labelX = 16, label = 24, cy = 9, ch = 36, text = 20,
	trackW = 360, trackY = 17, trackH = 20, valueX = 390, valueW = 110, value = 22,
	toggleW = 90, arrow = 40, choiceW = 240, swatch = 32, swatchStep = 40, swatchY = 11, hexX = 340, hexW = 160,
	keyW = 240, codeW = 700, codeH = 42, codeText = 16, copyX = 732, btnW = 150, applyX = 898, codeStatus = 18, codeStatusW = 1000, codeRowH = 84,
	info = 20, soon = 16, soonW = 140, soonH = 28, soonY = 13, headH = 66, head = 20, headY = 28, knob = 16,
}
local PHONE = {
	rowW = 752, x = 300, rowH = 52, labelX = 8, label = 18, cy = 4, ch = 44, text = 18,
	trackW = 300, trackY = 4, trackH = 44, valueX = 316, valueW = 92, value = 18,
	toggleW = 84, arrow = 48, choiceW = 196, swatch = 44, swatchStep = 52, swatchY = 48, hexX = 432, hexW = 120, colorRowH = 100,
	keyW = 0, codeW = 420, codeH = 44, codeText = 15, copyX = 436, btnW = 150, applyX = 598, codeStatus = 15, codeStatusW = 744, codeRowH = 76,
	info = 15, soon = 15, soonW = 140, soonH = 30, soonY = 11, headH = 52, head = 18, headY = 20, knob = 22,
}

local order = 0
local function rowFrame(parent, L, height)
	order += 1
	return new("Frame", {
		LayoutOrder = order,
		Size = UDim2.fromOffset(L.rowW, height or L.rowH),
		BackgroundTransparency = 1,
		Parent = parent,
	})
end

local function label(row, f, L)
	text({ Text = row.label, TextSize = L.label, Position = UDim2.fromOffset(L.labelX, 0), Size = UDim2.fromOffset(L.x - 2 * L.labelX, L.rowH), Parent = f })
end

local listening -- key row waiting for a key: {id, button}

local builders = {}

function builders.slider(row, f, L)
	local track = new("TextButton", {
		Text = "",
		AutoButtonColor = false,
		Position = UDim2.fromOffset(L.x, L.trackY),
		Size = UDim2.fromOffset(L.trackW, L.trackH),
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
		Size = UDim2.fromOffset(L.knob, L.knob),
		BackgroundColor3 = Theme.Khaki,
		BorderSizePixel = 0,
		Parent = track,
	})
	local value = box({
		Position = UDim2.fromOffset(L.x + L.valueX, L.cy),
		Size = UDim2.fromOffset(L.valueW, L.ch),
		TextSize = L.value,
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

function builders.toggle(row, f, L)
	local holder = new("Frame", {
		Position = UDim2.fromOffset(L.x, L.cy),
		Size = UDim2.fromOffset(L.toggleW * 2, L.ch),
		BackgroundTransparency = 1,
		Parent = f,
	})
	local segs = {}
	for i, name in { "OFF", "ON" } do
		segs[name] = button({
			Text = name,
			TextSize = L.text,
			Position = UDim2.fromOffset((i - 1) * L.toggleW, 0),
			Size = UDim2.fromOffset(L.toggleW, L.ch),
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

function builders.choice(row, f, L)
	local function step(d)
		local i = table.find(row.options, Settings.get(row.id)) or 1
		Settings.set(row.id, row.options[(i - 1 + d) % #row.options + 1])
	end
	local prev = button({ Text = "<", TextSize = L.text + 2, Position = UDim2.fromOffset(L.x, L.cy), Size = UDim2.fromOffset(L.arrow, L.ch), Parent = f })
	local name = text({
		FontFace = Theme.Font,
		TextSize = L.text,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(L.x + L.arrow, L.cy),
		Size = UDim2.fromOffset(L.choiceW, L.ch),
		Parent = f,
	})
	local nxt = button({ Text = ">", TextSize = L.text + 2, Position = UDim2.fromOffset(L.x + L.arrow + L.choiceW, L.cy), Size = UDim2.fromOffset(L.arrow, L.ch), Parent = f })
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

-- PC: swatches + hex box beside the label. Phone (L.colorRowH): a second line of 44 px swatches + the hex box.
function builders.color(row, f, L)
	local x0 = if L.colorRowH then L.labelX else L.x
	if L.colorRowH then
		f.Size = UDim2.fromOffset(L.rowW, L.colorRowH)
	end
	local swatches = {}
	for i, preset in Config.ColorPresets do
		local s = button({
			Text = "",
			Position = UDim2.fromOffset(x0 + (i - 1) * L.swatchStep, L.swatchY),
			Size = UDim2.fromOffset(L.swatch, L.swatch),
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
		Position = UDim2.fromOffset(x0 + L.hexX, if L.colorRowH then L.swatchY else L.cy),
		Size = UDim2.fromOffset(L.hexW, if L.colorRowH then L.swatch else L.ch),
		TextSize = L.value,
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

function builders.key(row, f, L)
	local b = button({
		TextSize = L.text,
		Position = UDim2.fromOffset(L.x, L.cy),
		Size = UDim2.fromOffset(L.keyW, L.ch),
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

function builders.code(row, f, L)
	local field = box({
		Position = UDim2.fromOffset(L.labelX, 6),
		Size = UDim2.fromOffset(L.codeW, L.codeH),
		TextSize = L.codeText,
		TextXAlignment = LEFT,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = f,
	})
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = field })
	local copy = button({ Text = "COPY", TextSize = L.text, Position = UDim2.fromOffset(L.copyX, 6), Size = UDim2.fromOffset(L.btnW, L.codeH), Parent = f })
	local apply = button({
		Text = "APPLY",
		TextSize = L.text,
		Position = UDim2.fromOffset(L.applyX, 6),
		Size = UDim2.fromOffset(L.btnW, L.codeH),
		BackgroundColor3 = Theme.Khaki,
		BackgroundTransparency = 0,
		TextColor3 = Theme.Ink,
		Parent = f,
	})
	local status = text({ Text = "", TextSize = L.codeStatus, TextColor3 = Theme.Dim, Position = UDim2.fromOffset(L.labelX, L.codeH + 10), Size = UDim2.fromOffset(L.codeStatusW, 24), Parent = f })
	f.Size = UDim2.fromOffset(L.rowW, L.codeRowH)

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
	-- Roblox can't write the clipboard: select the code so Ctrl+C (a long-press on a phone) copies it
	copy.Activated:Connect(function()
		field.Text = Code.encode()
		field:CaptureFocus()
		field.SelectionStart = 1
		field.CursorPosition = #field.Text + 1
		status.Text = if L == PHONE then "Selected. Long-press to copy." else "Selected. Press Ctrl+C to copy."
	end)
	apply.Activated:Connect(function()
		local ok = Code.apply(field.Text)
		status.Text = ok and "Crosshair applied." or "That's not an Outbreak crosshair code (starts with OB1)."
		status.TextColor3 = ok and Theme.Khaki or Theme.Red
		field.Text = Code.encode()
	end)
end

function builders.info(row, f, L)
	text({ Text = row.label, TextSize = L.info, TextColor3 = Theme.Dim, TextWrapped = true, Position = UDim2.fromOffset(L.labelX, 0), Size = UDim2.fromOffset(L.rowW - 2 * L.labelX, L.rowH), Parent = f })
end

function builders.soon(row, f, L)
	label(row, f, L)
	f:FindFirstChildOfClass("TextLabel").TextColor3 = Theme.Dim
	local tag = text({
		Text = "COMING SOON",
		FontFace = Theme.Font,
		TextSize = L.soon,
		TextColor3 = Theme.Khaki,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(L.x, L.soonY),
		Size = UDim2.fromOffset(L.soonW, L.soonH),
		Parent = f,
	})
	new("UIStroke", { Color = Theme.Khaki, Transparency = 0.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = tag })
end

local function header(name, parent, L)
	local f = rowFrame(parent, L, L.headH)
	text({ Text = name, FontFace = Theme.Font, TextSize = L.head, TextColor3 = Theme.Khaki, Position = UDim2.fromOffset(L.labelX, L.headY), Size = UDim2.fromOffset(600, 28), Parent = f })
	new("Frame", {
		Position = UDim2.fromOffset(L.labelX, L.headH - 6),
		Size = UDim2.fromOffset(L.rowW - 2 * L.labelX, 1),
		BackgroundColor3 = Theme.Text,
		BackgroundTransparency = 0.9,
		BorderSizePixel = 0,
		Parent = f,
	})
end

-- phone canvas (phone pass 2026-11-27): top bar SETTINGS / RESET TAB / CLOSE, a tab strip, the rows scrolling under
-- it. No key binds (no keyboard) and no crosshair preview on a phone.
local phone = W.phoneCanvas(gui, root)
text({ Text = "SETTINGS", FontFace = Theme.Font, TextSize = 40, Size = UDim2.fromOffset(300, 48), Parent = phone })
local phoneReset = button({ Text = "RESET TAB", TextSize = 16, Position = UDim2.fromOffset(512, 0), Size = UDim2.fromOffset(116, 48), Parent = phone })
local phoneClose = button({
	Text = "CLOSE",
	TextSize = 22,
	Modal = true,
	Position = UDim2.fromOffset(640, 0),
	Size = UDim2.fromOffset(120, 48),
	BackgroundColor3 = Theme.Khaki,
	BackgroundTransparency = 0,
	TextColor3 = Theme.Ink,
	Parent = phone,
})
local phoneTabBar = new("Frame", {
	Position = UDim2.fromOffset(0, 54),
	Size = UDim2.fromOffset(760, 46),
	BackgroundTransparency = 1,
	Parent = phone,
}, {
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 22), SortOrder = Enum.SortOrder.LayoutOrder }),
})
new("Frame", { Position = UDim2.fromOffset(0, 101), Size = UDim2.fromOffset(760, 1), BackgroundColor3 = Theme.Text, BackgroundTransparency = 0.88, BorderSizePixel = 0, Parent = phone })
local phonePages, phoneTabButtons = {}, {}

for i, tab in Config.Tabs do
	pages[tab] = page(tab)
	phonePages[tab] = new("ScrollingFrame", {
		Name = tab,
		Position = UDim2.fromOffset(0, 104),
		Size = UDim2.fromOffset(760, 256),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = Theme.Khaki,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Visible = false,
		Parent = phone,
	}, {
		new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
		new("UIPadding", { PaddingBottom = UDim.new(0, 20) }),
	})
	for _, set in { { tabBar, tabButtons, 28, 48, 3 }, { phoneTabBar, phoneTabButtons, 20, 46, 3 } } do
		local b = button({
			Text = tab,
			TextSize = set[3],
			LayoutOrder = i,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, set[4]),
			BackgroundTransparency = 1,
			Parent = set[1],
		})
		new("Frame", {
			Name = "Under",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, set[5]),
			BackgroundColor3 = Theme.Khaki,
			BorderSizePixel = 0,
			Parent = b,
		})
		set[2][tab] = b
	end
end

local function buildRows(pageSet, L)
	for _, row in Config.Rows do
		local parent = pageSet[row.tab]
		-- the phone skips key binds and the mouse/keyboard line (no keyboard on a phone)
		local skip = L == PHONE and (row.kind == "key" or (row.kind == "info" and row.tab == "CONTROLS"))
		if skip then
			continue
		elseif row.head then
			header(row.head, parent, L)
		else
			local f = rowFrame(parent, L)
			if row.kind ~= "info" and row.kind ~= "code" and row.kind ~= "soon" then
				label(row, f, L)
				f.MouseEnter:Connect(function()
					f.BackgroundTransparency = 0.95
				end)
				f.MouseLeave:Connect(function()
					f.BackgroundTransparency = 1
				end)
				f.BackgroundColor3 = Theme.Text
			end
			builders[row.kind](row, f, L)
		end
	end
end
buildRows(pages, PC)
buildRows(phonePages, PHONE)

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
	for _, set in { pages, phonePages } do
		for name, p in set do
			p.Visible = name == tab
		end
	end
	for _, set in { tabButtons, phoneTabButtons } do
		for name, b in set do
			b.TextColor3 = name == tab and Theme.Text or Theme.Dim
			b.Under.Visible = name == tab
		end
	end
	local crosshair = tab == "CROSSHAIR"
	for _, c in side:GetChildren() do
		c.Visible = crosshair == (c ~= note)
	end
	local live = crosshair and gui.Enabled and root.Visible -- (no preview on the phone layout)
	if live and not previewConn then
		previewConn = RunService.RenderStepped:Connect(renderPreview)
	elseif not live and previewConn then
		previewConn:Disconnect()
		previewConn = nil
	end
end
for _, set in { tabButtons, phoneTabButtons } do
	for tab, b in set do
		b.Activated:Connect(function()
			selectTab(tab)
		end)
	end
end

local function reset()
	for _, row in Config.Rows do
		if row.id and row.tab == current then
			Settings.set(row.id, row.default)
		end
	end
end
resetTab.Activated:Connect(reset)
phoneReset.Activated:Connect(reset)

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
phoneClose.Activated:Connect(Panel.close)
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
		if gui.Enabled then
			Panel.close()
		else
			Panel.open()
		end
	end
end)

return Panel
