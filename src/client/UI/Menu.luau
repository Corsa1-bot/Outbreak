-- Main menu. Owns the local "InMenu" player attribute that the rest of the client follows.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local commas = require(script.Parent.Commas)
local Net = require(script.Parent.Parent.Net)
local SettingsPanel = require(script.Parent.Parent.Settings.Panel)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local LEFT = Enum.TextXAlignment.Left

local function text(props)
	props.BackgroundTransparency = 1
	props.FontFace = props.FontFace or Theme.Font
	props.TextColor3 = props.TextColor3 or Theme.Text
	return new("TextLabel", props)
end

local gui = new("ScreenGui", {
	Name = "Menu",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 10,
	ScreenInsets = Enum.ScreenInsets.None,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = playerGui,
})

local bg = new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	Parent = gui,
}, {
	new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.fromRGB(20, 21, 24), Theme.Ink),
	}),
})

-- Left: title + buttons
local left = new("Frame", {
	Position = UDim2.fromScale(0.04, 0.07),
	Size = UDim2.fromOffset(520, 700),
	BackgroundTransparency = 1,
	Parent = bg,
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
	Size = UDim2.fromOffset(500, 420),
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

local function comingSoon(b, label)
	b.Activated:Connect(function()
		label.Text = "COMING SOON"
		label.TextColor3 = Theme.Dim
		task.delay(1.1, function()
			label.Text = b.Name
			label.TextColor3 = Theme.Text
		end)
	end)
end

local play = button("PLAY", 1, true)
-- Modal frees the mouse while the camera is in first person.
play.Modal = true
comingSoon(button("CUSTOMIZE", 2, false))
local settingsButton = button("SETTINGS", 3, false)
comingSoon(button("SHOP", 4, false))
local quit, quitLabel = button("QUIT", 5, false)

settingsButton.Activated:Connect(SettingsPanel.open)

-- Roblox can't close the client, so QUIT asks once more, then the server kicks with a goodbye
local quitArmed = false
quit.Activated:Connect(function()
	if quitArmed then
		quitLabel.Text = "SEE YOU NEXT TIME"
		Net.fire("Quit")
		return
	end
	quitArmed = true
	quitLabel.Text = "CLICK AGAIN TO QUIT"
	quitLabel.TextColor3 = Theme.Red
	task.delay(2.5, function()
		quitArmed = false
		quitLabel.Text = "QUIT"
		quitLabel.TextColor3 = Theme.Text
	end)
end)

-- Right: level, kills goal, money, bundle box
local right = new("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromScale(0.96, 0.07),
	Size = UDim2.fromOffset(560, 720),
	BackgroundTransparency = 1,
	Parent = bg,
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
	player:SetAttribute("InMenu", open)
	TweenService:Create(cover, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
	busy = false
end

player:SetAttribute("InMenu", true)

play.Activated:Connect(function()
	if busy then
		return
	end
	Net.fire("Play")
	setOpen(false)
end)

workspace:GetAttributeChangedSignal("GameState"):Connect(function()
	local state = workspace:GetAttribute("GameState")
	if state == "GameOver" then
		-- straight to the home screen (round 4)
		task.spawn(setOpen, true)
	elseif state == "Lobby" then
		setOpen(true)
	end
end)

return gui
