-- Main menu. Owns the local "InMenu" player attribute that the rest of the client follows.
-- Other modules hook in: Menu.on("SETTINGS", fn) wires a button (unwired ones say COMING SOON),
-- Menu.show(page) swaps the home screen for a full-screen page (nil = home), Menu.close()/open() fade.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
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
	Visible = false, -- pages only (Menu.show)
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
-- the home screen shows the campfire scene (World/MenuScene) behind a left-to-right shade instead of the flat backdrop
local homeShade = new("Frame", {
	Position = UDim2.fromOffset(-120, -120),
	Size = UDim2.new(1, 240, 1, 240),
	BackgroundColor3 = Theme.Ink,
	BorderSizePixel = 0,
	Visible = true, -- (the menu opens on the home screen)
	Parent = gui,
}, {
	new("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.32, 0.4), NumberSequenceKeypoint.new(0.62, 0.9), NumberSequenceKeypoint.new(1, 0.45),
		}),
	}),
})
-- top and bottom go dark too, and the far right a little: the scene's outskirts fall into the dark so the menu pops
-- (user 2026-12-02)
local edgeShade = new("Frame", {
	Position = UDim2.fromOffset(-120, -120),
	Size = UDim2.new(1, 240, 1, 240),
	BackgroundColor3 = Theme.Ink,
	BorderSizePixel = 0,
	Visible = true,
	Parent = gui,
}, {
	new("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.22, 0.75), NumberSequenceKeypoint.new(0.62, 0.92), NumberSequenceKeypoint.new(1, 0.1),
		}),
	}),
})
homeShade:GetPropertyChangedSignal("Visible"):Connect(function()
	edgeShade.Visible = homeShade.Visible
end)
-- everything that is laid out sits in the safe area, not on the bleeding backdrop (parented to the backdrop, the home
-- columns and every page sat 120 px up-left, title cut off, on a PC too)
local root = new("Frame", { Name = "Root", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = gui })

-- Left: title + buttons
local left = new("Frame", {
	Position = UDim2.fromScale(0.04, 0.07),
	Size = UDim2.fromOffset(520, 700),
	BackgroundTransparency = 1,
	Parent = root,
})
fit(left)

text({ Text = "DAWN", TextSize = 132, TextXAlignment = LEFT, Size = UDim2.fromOffset(520, 140), Parent = left })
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

-- Wired buttons run their handler; the rest flash COMING SOON. Menu.buttons[name] lets a page dress its own button
-- (UI/SkinShop: the gold SHOP button + its notification dot).
Menu.buttons = {}
for i, name in { "PLAY", "CUSTOMIZE", "SKILLS", "SETTINGS", "SHOP", "QUIT" } do
	local b, label = button(name, i, name == "PLAY")
	Menu.buttons[name] = b
	-- Modal frees the mouse while the camera is in first person.
	b.Modal = name == "PLAY"
	b.Activated:Connect(function()
		Sfx.play("MenuClick")
		-- the menu shows before the rest of the client has booted (Client/Main): a page still loading opens when it lands
		local t = os.clock()
		while not handlers[name] and not ReplicatedFirst:GetAttribute("ClientBooted") and os.clock() - t < 5 do
			task.wait()
		end
		if handlers[name] then
			handlers[name]()
			return
		end
		label.Text = "COMING SOON"
		label.TextColor3 = Theme.Dim
		task.delay(1.1, function()
			label.Text = name
			label.TextColor3 = if name == "PLAY" then Theme.Ink else Theme.Text
		end)
	end)
end

-- Right: level, kills goal, money, battle pass box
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
-- the battle pass lives in this box (UI/PassPanel)
Menu.passBox = new("Frame", {
	Name = "PassBox",
	Position = UDim2.fromOffset(0, 134),
	Size = UDim2.fromOffset(560, 570),
	BackgroundColor3 = Theme.Panel,
	BackgroundTransparency = 0.15,
	BorderSizePixel = 0,
	Parent = right,
}, {
	new("UIStroke", { Color = Theme.Text, Transparency = 0.88, Thickness = 1 }),
})

local function refresh()
	local level = player:GetAttribute("Level") or 1
	local kills = player:GetAttribute("Kills") or 0
	local goal = math.max(player:GetAttribute("KillsGoal") or 25 * level, 1)
	levelText.Text = "LEVEL " .. level
	killsText.Text = ("%s / %s KILLS"):format(commas(kills), commas(goal))
	fill.Size = UDim2.fromScale(math.clamp(kills / goal, 0, 1), 1)
	moneyText.Text = "$" .. commas(player:GetAttribute("Money") or 0)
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

-- a game server never shows the lobby home (user 2026-12-19: "shows player a broken main menu screen then the ready
-- screen"): plain backdrop until UI/Play/Flow puts its arrival page up (same boot step, Client/Main)
-- (Studio: workspace attr DevLoad = true plays this game-server path)
Menu.isGame = workspace:GetAttribute("ServerMode") == "Game"
	or (game:GetService("RunService"):IsStudio() and workspace:GetAttribute("DevLoad") == true)
if Menu.isGame then
	left.Visible, right.Visible, homeShade.Visible, bg.Visible = false, false, false, true
end

Menu.gui = gui
Menu.root = root -- the safe area: pages go in here
Menu.home = left -- home-screen column (hidden on pages); small extras can sit under the buttons
Menu.landing = nil -- page shown when the menu opens (nil = home)

function Menu.on(name, fn)
	handlers[name] = fn
end

-- run a page's handler from code, with arguments (deep links: the locker's GET MORE, the home mini shop)
function Menu.go(name, ...)
	if handlers[name] then
		handlers[name](...)
	end
end

local current
function Menu.show(page)
	if current then
		current.Visible = false
	end
	current = page
	left.Visible = page == nil
	right.Visible = page == nil
	bg.Visible = page ~= nil
	homeShade.Visible = page == nil
	if page then
		page.Visible = true
		local content = page:FindFirstChild("Content")
		if content then
			content.Position = UDim2.new(0.5, 40, 0.5, 0)
			TweenService:Create(content, Theme.Fade, { Position = UDim2.fromScale(0.5, 0.5) }):Play()
		end
	end
end

-- the page shown now (nil = the home screen)
function Menu.page()
	return current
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
