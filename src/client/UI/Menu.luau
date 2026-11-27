-- Main menu. Owns the local "InMenu" player attribute that the rest of the client follows.
-- Other modules hook in: Menu.on("SETTINGS", fn) wires a button (unwired ones say COMING SOON),
-- Menu.show(page) swaps the home screen for a full-screen page (nil = home), Menu.close()/open() fade.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local phoneFit = require(script.Parent.PhoneFit)
local Device = require(script.Parent.Device)
local PlayConfig = require(game:GetService("ReplicatedStorage").Shared.Config.Play)
local commas = require(script.Parent.Commas)
local text = require(script.Parent.Widgets).text
local Sfx = require(script.Parent.Parent.FX.Sfx)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local LEFT = Enum.TextXAlignment.Left

local Menu = {}
local handlers = {}

local gui = new("ScreenGui", {
	Name = "Menu",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 10,
	-- buttons + pages inside the device safe area (a phone notch sat over the left button column); the backdrop below
	-- bleeds past it (ClipToDeviceSafeArea off) so no game shows in the notch strip. A PC has no insets.
	ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
	ClipToDeviceSafeArea = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = playerGui,
})

local bg = new("Frame", {
	Position = UDim2.fromOffset(-120, -120),
	Size = UDim2.new(1, 240, 1, 240),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Parent = gui,
}, {
	new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.fromRGB(20, 21, 24), Theme.Ink),
	}),
})
-- everything that is laid out sits in the safe area, not on the bleeding backdrop (on a PC the two only differ by
-- the 120 px bleed, which pushed the home columns and pages off the top-left corner)
local root = new("Frame", { Name = "Root", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = gui })

-- Left: title + buttons
local left = new("Frame", {
	Position = UDim2.fromScale(0.04, 0.07),
	Size = UDim2.fromOffset(520, 700),
	BackgroundTransparency = 1,
	Parent = root,
})
fit(left)

text({ Text = "OUTBREAK", TextSize = 132, TextXAlignment = LEFT, Size = UDim2.fromOffset(520, 140), Parent = left })
new("Frame", {
	Position = UDim2.fromOffset(6, 150),
	Size = UDim2.fromOffset(84, 5),
	BackgroundColor3 = Theme.Red,
	BorderSizePixel = 0,
	Parent = left,
})

local list = new("Frame", {
	Position = UDim2.fromOffset(0, 230),
	Size = UDim2.fromOffset(500, 460),
	BackgroundTransparency = 1,
	Parent = left,
}, {
	new("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }),
})

local function button(name, order, primary)
	local b = new("TextButton", {
		Name = name,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = order,
		Size = UDim2.fromOffset(500, 64),
		BackgroundColor3 = Theme.Khaki,
		BackgroundTransparency = primary and 0 or 1,
		BorderSizePixel = 0,
		Parent = list,
	})
	local label = text({
		Text = name,
		TextSize = 30,
		TextXAlignment = LEFT,
		TextColor3 = primary and Theme.Ink or Theme.Text,
		Position = UDim2.fromOffset(22, 0),
		Size = UDim2.new(1, -22, 1, 0),
		Parent = b,
	})

	b.MouseEnter:Connect(function()
		Sfx.play("MenuHover")
		TweenService:Create(label, Theme.Quick, { Position = UDim2.fromOffset(32, 0) }):Play()
		if not primary then
			TweenService:Create(b, Theme.Quick, { BackgroundTransparency = 0.88 }):Play()
		end
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(label, Theme.Quick, { Position = UDim2.fromOffset(22, 0) }):Play()
		if not primary then
			TweenService:Create(b, Theme.Quick, { BackgroundTransparency = 1 }):Play()
		end
	end)
	return b, label
end

-- Wired buttons run their handler; the rest flash COMING SOON. (shared by the PC and phone homes)
local function press(name, label, color, soon)
	Sfx.play("MenuClick")
	if handlers[name] then
		handlers[name]()
		return
	end
	-- (remember the real label once, so a second tap during the flash doesn't keep "SOON")
	if not label:GetAttribute("Plain") then
		label:SetAttribute("Plain", label.Text)
	end
	local was = label:GetAttribute("Plain")
	label.Text = soon
	label.TextColor3 = Theme.Dim
	task.delay(1.1, function()
		label.Text = was
		label.TextColor3 = color
	end)
end

for i, name in { "PLAY", "CUSTOMIZE", "SKILLS", "SETTINGS", "SHOP", "QUIT" } do
	local b, label = button(name, i, name == "PLAY")
	-- Modal frees the mouse while the camera is in first person.
	b.Modal = name == "PLAY"
	b.Activated:Connect(function()
		press(name, label, if name == "PLAY" then Theme.Ink else Theme.Text, "COMING SOON")
	end)
end

-- Right: level, kills goal, money, bundle box
local right = new("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromScale(0.96, 0.07),
	Size = UDim2.fromOffset(560, 720),
	BackgroundTransparency = 1,
	Parent = root,
})
fit(right)

local levelText = text({ TextSize = 34, TextXAlignment = LEFT, Size = UDim2.fromOffset(300, 42), Parent = right })
local killsText = text({
	FontFace = Theme.Body,
	TextSize = 20,
	TextColor3 = Theme.Dim,
	TextXAlignment = Enum.TextXAlignment.Right,
	TextYAlignment = Enum.TextYAlignment.Bottom,
	Position = UDim2.fromOffset(260, 0),
	Size = UDim2.fromOffset(300, 38),
	Parent = right,
})
local bar = new("Frame", {
	Position = UDim2.fromOffset(0, 50),
	Size = UDim2.fromOffset(560, 4),
	BackgroundColor3 = Theme.Text,
	BackgroundTransparency = 0.86,
	BorderSizePixel = 0,
	Parent = right,
})
local fill = new("Frame", { BackgroundColor3 = Theme.Khaki, BorderSizePixel = 0, Parent = bar })
-- money: the one yellow on the menu, big, with a dark outline so it reads on any background
local moneyText = text({
	TextSize = 48,
	TextColor3 = Theme.Money,
	TextXAlignment = LEFT,
	Position = UDim2.fromOffset(0, 60),
	Size = UDim2.fromOffset(560, 56),
	Parent = right,
})
new("UIStroke", { Color = Theme.Ink, Thickness = 2, Transparency = 0.2, Parent = moneyText })
new("Frame", {
	Name = "BundleBox",
	Position = UDim2.fromOffset(0, 134),
	Size = UDim2.fromOffset(560, 570),
	BackgroundColor3 = Theme.Panel,
	BackgroundTransparency = 0.15,
	BorderSizePixel = 0,
	Parent = right,
}, {
	new("UIStroke", { Color = Theme.Text, Transparency = 0.88, Thickness = 1 }),
})

-- Phone home (phone pass 2026-11-27): its own layout on a 760x360 canvas (PhoneFit), not the 1080p one shrunk.
-- Left: title, one big PLAY, a 2x2 grid of short labels, QUIT + CODES. Right: level / money / kills over a big card
-- of the map (screenshot, name, stars) so the screen has a picture instead of empty dark.
-- Every tap target is 50+ px tall, text 16+ px. Shown instead of left/right when Device.phone().
local phoneHome = new("Frame", { Name = "PhoneHome", BackgroundTransparency = 1, Visible = false, Parent = root })
phoneFit(phoneHome, 760, 360)

text({ Text = "OUTBREAK", TextSize = 62, TextXAlignment = LEFT, Size = UDim2.fromOffset(380, 66), Parent = phoneHome })
new("Frame", {
	Position = UDim2.fromOffset(4, 70),
	Size = UDim2.fromOffset(56, 4),
	BackgroundColor3 = Theme.Red,
	BorderSizePixel = 0,
	Parent = phoneHome,
})

-- a tile: khaki fill (primary) or a dark panel with a faint outline; it dips while the finger is down
local function tile(name, label, x, y, w, h, size, primary, ghost)
	local b = new("TextButton", {
		Name = name,
		Text = "",
		AutoButtonColor = false,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = if primary then Theme.Khaki else Theme.Panel,
		BackgroundTransparency = if primary then 0 elseif ghost then 1 else 0.25,
		BorderSizePixel = 0,
		Modal = primary,
		Parent = phoneHome,
	}, {
		new("UIStroke", {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = Theme.Text,
			Transparency = if primary or ghost then 1 else 0.8, -- ghost (QUIT, CODES): text only, the least weight
		}),
	})
	local color = if primary then Theme.Ink else Theme.Text
	local t = text({
		Text = label,
		TextSize = size,
		TextColor3 = color,
		TextXAlignment = if primary then LEFT else Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(if primary then 22 else 0, 0),
		Size = UDim2.new(1, if primary then -22 else 0, 1, 0),
		Parent = b,
	})
	local rest = b.BackgroundColor3
	local restT = b.BackgroundTransparency
	b.MouseButton1Down:Connect(function()
		b.BackgroundColor3 = if primary then Theme.Text else Theme.Khaki
		b.BackgroundTransparency = if primary then 0 else 0.75
	end)
	local function up()
		TweenService:Create(b, Theme.Quick, {
			BackgroundColor3 = rest,
			BackgroundTransparency = restT,
		}):Play()
	end
	b.MouseButton1Up:Connect(up)
	b.MouseLeave:Connect(up)
	b.Activated:Connect(function()
		press(name, t, color, "SOON")
	end)
	return b, t
end

tile("PLAY", "PLAY", 0, 90, 360, 76, 40, true)
tile("CUSTOMIZE", "LOADOUT", 0, 176, 176, 56, 24)
tile("SKILLS", "SKILLS", 184, 176, 176, 56, 24)
tile("SETTINGS", "SETTINGS", 0, 240, 176, 56, 24)
tile("SHOP", "SHOP", 184, 240, 176, 56, 24)
local _, quitLabel = tile("QUIT", "QUIT", 0, 308, 140, 50, 20, false, true)
quitLabel.TextColor3 = Theme.Dim
-- codes live behind a button on a phone (MenuCodes wires CODES to show its box over the map card)
local _, codesLabel = tile("CODES", "CODES", 150, 308, 140, 50, 20, false, true)
codesLabel.TextColor3 = Theme.Dim

-- right: level + money on one line, the kills bar under it, then the map you'll drop into, big
local RIGHT = Enum.TextXAlignment.Right
local phoneLevel = text({ TextSize = 22, TextXAlignment = LEFT, Position = UDim2.fromOffset(400, 4), Size = UDim2.fromOffset(160, 36), Parent = phoneHome })
local phoneMoney = text({ TextSize = 36, TextColor3 = Theme.Money, TextXAlignment = RIGHT, Position = UDim2.fromOffset(540, 0), Size = UDim2.fromOffset(220, 42), Parent = phoneHome })
new("UIStroke", { Color = Theme.Ink, Thickness = 2, Transparency = 0.2, Parent = phoneMoney })
local phoneBar = new("Frame", {
	Position = UDim2.fromOffset(400, 48),
	Size = UDim2.fromOffset(360, 4),
	BackgroundColor3 = Theme.Text,
	BackgroundTransparency = 0.86,
	BorderSizePixel = 0,
	Parent = phoneHome,
})
local phoneFill = new("Frame", { BackgroundColor3 = Theme.Khaki, BorderSizePixel = 0, Parent = phoneBar })
local phoneKills = text({ FontFace = Theme.Body, TextSize = 15, TextColor3 = Theme.Dim, TextXAlignment = RIGHT, Position = UDim2.fromOffset(400, 54), Size = UDim2.fromOffset(360, 20), Parent = phoneHome })

local map = PlayConfig.Maps[1]
local art = new("ImageLabel", {
	Name = "MapArt",
	Image = map.Image or "",
	ScaleType = Enum.ScaleType.Crop,
	Position = UDim2.fromOffset(400, 90),
	Size = UDim2.fromOffset(360, 268),
	BackgroundColor3 = Theme.Panel,
	BorderSizePixel = 0,
	Parent = phoneHome,
}, {
	new("UIStroke", { Color = Theme.Khaki, Transparency = 0.75 }),
})
new("Frame", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.fromScale(0, 1),
	Size = UDim2.fromScale(1, 0.6),
	BackgroundColor3 = Theme.Ink,
	BorderSizePixel = 0,
	Parent = art,
}, {
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0.05) }),
})
text({ Text = "MAP", FontFace = Theme.Body, TextSize = 15, TextColor3 = Theme.Khaki, TextXAlignment = LEFT, Position = UDim2.new(0, 16, 1, -78), Size = UDim2.fromOffset(200, 18), Parent = art })
text({ Text = map.Name or "", TextSize = 36, TextXAlignment = LEFT, Position = UDim2.new(0, 14, 1, -60), Size = UDim2.fromOffset(240, 44), Parent = art })
local stars = ""
for i = 1, PlayConfig.MaxDifficulty do
	stars ..= if i <= (map.Difficulty or 1) then "★" else '<font transparency="0.6">★</font>'
end
text({ Text = stars, RichText = true, TextSize = 18, TextColor3 = Theme.Khaki, TextXAlignment = RIGHT, Position = UDim2.new(1, -176, 1, -50), Size = UDim2.fromOffset(160, 24), Parent = art })

local function refresh()
	local level = player:GetAttribute("Level") or 1
	local kills = player:GetAttribute("Kills") or 0
	local goal = math.max(player:GetAttribute("KillsGoal") or 25 * level, 1)
	levelText.Text = "LEVEL " .. level
	killsText.Text = ("%s / %s KILLS"):format(commas(kills), commas(goal))
	fill.Size = UDim2.fromScale(math.clamp(kills / goal, 0, 1), 1)
	moneyText.Text = "$" .. commas(player:GetAttribute("Money") or 0)
	phoneLevel.Text = levelText.Text
	phoneMoney.Text = moneyText.Text
	phoneKills.Text = killsText.Text
	phoneFill.Size = fill.Size
end
for _, name in { "Level", "Kills", "KillsGoal", "Money" } do
	player:GetAttributeChangedSignal(name):Connect(refresh)
end
refresh()

-- Open/close with a quick fade through black
local cover = new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Parent = new("ScreenGui", {
		Name = "Fade",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 50,
		ScreenInsets = Enum.ScreenInsets.None,
		Parent = playerGui,
	}),
})

local busy = false
local function setOpen(open)
	if busy or player:GetAttribute("InMenu") == open then
		return
	end
	busy = true
	local dark = TweenService:Create(cover, TweenInfo.new(0.25), { BackgroundTransparency = 0 })
	dark:Play()
	dark.Completed:Wait()
	gui.Enabled = open
	if open then
		Menu.show(Menu.landing)
	end
	player:SetAttribute("InMenu", open)
	TweenService:Create(cover, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
	busy = false
end

player:SetAttribute("InMenu", true)

Menu.gui = gui
Menu.root = root -- the safe area: pages go in here
Menu.home = left -- home-screen column (hidden on pages); small extras can sit under the buttons
Menu.phoneHome = phoneHome -- the phone home's 760x360 canvas (extras: the codes box at the bottom right)
Menu.landing = nil -- page shown when the menu opens (nil = home)

function Menu.on(name, fn)
	handlers[name] = fn
end

local current
-- the home is the PC columns or the phone canvas, by device (re-picked when the device flips)
local function home()
	local phone = Device.phone()
	left.Visible = current == nil and not phone
	right.Visible = current == nil and not phone
	phoneHome.Visible = current == nil and phone
end
Device.changed(home)
home()

function Menu.show(page)
	if current then
		current.Visible = false
	end
	current = page
	home()
	if page then
		page.Visible = true
		local content = page:FindFirstChild("Content")
		if content then
			content.Position = UDim2.new(0.5, 40, 0.5, 0)
			TweenService:Create(content, Theme.Fade, { Position = UDim2.fromScale(0.5, 0.5) }):Play()
		end
	end
end

function Menu.close()
	task.spawn(setOpen, false)
end

function Menu.open()
	task.spawn(setOpen, true)
end

workspace:GetAttributeChangedSignal("GameState"):Connect(function()
	-- game over shows the death screen (UI/DeathScreen), which opens the menu on RETURN TO LOBBY
	if workspace:GetAttribute("GameState") == "Lobby" and not player:GetAttribute("InResults") then
		setOpen(true)
	end
end)

return Menu
