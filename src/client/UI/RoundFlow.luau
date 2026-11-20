-- Round-end sequence, shown one after another from the server's events:
-- ROUND N SURVIVED -> CHOOSE AN UPGRADE (3 cards, countdown) -> UPGRADE <NAME> -> N ZOMBIES / ROUND N.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local icon = require(script.Parent.WeaponIcon)
local Net = require(script.Parent.Parent.Net)

local player = Players.LocalPlayer
local CENTER = Enum.TextXAlignment.Center
local KHAKI_HEX = "#C4BA98"
-- card icon = upgrade category: weapon silhouettes where we have a model, a big glyph otherwise
local WEAPON_ICON = { Weapon = "Pistol", Sight = "Pistol", Melee = "Knife", Gore = "Knife" }
local GLYPH = { Economy = "$", Survival = "+" }

local gui = new("ScreenGui", {
	Name = "RoundFlow",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 8,
	ScreenInsets = Enum.ScreenInsets.None,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

local function label(props)
	props.BackgroundTransparency = 1
	props.FontFace = props.FontFace or Theme.Font
	props.TextColor3 = props.TextColor3 or Theme.Text
	props.TextXAlignment = props.TextXAlignment or CENTER
	return new("TextLabel", props)
end

local function group(pos, size)
	local g = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = pos,
		Size = size,
		BackgroundTransparency = 1,
		Visible = false,
		Parent = gui,
	})
	fit(g)
	return g
end

-- Fade a whole group by tweening each element between its built ("shown") look and invisible.
-- (CanvasGroup would be simpler but blurs past 1024 px.)
local FIELDS = {
	TextLabel = { "TextTransparency", "BackgroundTransparency" },
	TextButton = { "BackgroundTransparency" },
	Frame = { "BackgroundTransparency" },
	ImageLabel = { "ImageTransparency" },
	ViewportFrame = { "ImageTransparency" },
	UIStroke = { "Transparency" },
}
local shownLook = {}

local function remember(g)
	for _, d in g:GetDescendants() do
		local fields = FIELDS[d.ClassName]
		if fields then
			local look = {}
			for _, f in fields do
				look[f] = d[f]
			end
			shownLook[d] = look
		end
	end
end

local function fade(g, to, time)
	g.Visible = true
	local info = TweenInfo.new(time, Enum.EasingStyle.Quad)
	local last
	for d, look in shownLook do
		if d:IsDescendantOf(g) then
			local goal = {}
			for f, v in look do
				goal[f] = to == 1 and 1 or v
			end
			last = TweenService:Create(d, info, goal)
			last:Play()
		end
	end
	task.wait(time)
	g.Visible = to < 1
end

-- show for `hold` seconds with a fade in/out
local function flash(g, hold)
	fade(g, 0, 0.35)
	task.wait(hold)
	fade(g, 1, 0.4)
end

-- One job at a time, in arrival order.
local queue, running = {}, false
local function enqueue(job)
	table.insert(queue, job)
	if running then
		return
	end
	running = true
	task.spawn(function()
		while #queue > 0 do
			table.remove(queue, 1)()
		end
		running = false
	end)
end

-- a. ROUND N SURVIVED (centre-right)
local survived = group(UDim2.fromScale(0.62, 0.42), UDim2.fromOffset(900, 80))
local survivedText = label({ TextSize = 54, Size = UDim2.fromScale(1, 1), Parent = survived })

-- d. N ZOMBIES / ROUND N
local start = group(UDim2.fromScale(0.5, 0.3), UDim2.fromOffset(600, 120))
local startCount = label({ FontFace = Theme.Body, TextSize = 22, TextColor3 = Theme.Dim, Size = UDim2.new(1, 0, 0, 30), Parent = start })
local startRound = label({ TextSize = 62, Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 0, 70), Parent = start })

-- c. UPGRADE <NAME> banner on a dark bar
local banner = group(UDim2.fromScale(0.5, 0.2), UDim2.fromOffset(820, 120))
new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.15, BorderSizePixel = 0, Parent = banner })
label({ Text = "UPGRADE", TextSize = 20, TextColor3 = Theme.Khaki, Position = UDim2.fromOffset(0, 20), Size = UDim2.new(1, 0, 0, 26), Parent = banner })
local bannerName = label({ TextSize = 48, Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 0, 56), Parent = banner })

-- b. CHOOSE AN UPGRADE
local dim = new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
	Parent = gui,
})
local choose = group(UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(1340, 820))
label({ Text = "CHOOSE AN UPGRADE", TextSize = 68, Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 80), Parent = choose })
local countdown = label({ TextSize = 54, TextColor3 = Theme.Khaki, Position = UDim2.fromOffset(0, 92), Size = UDim2.new(1, 0, 0, 60), Parent = choose })

-- numbers in descriptions get the accent colour ("+8% Reload Speed")
local function rich(text, hot)
	text = (text or ""):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
	local color = hot and "#5A3A1E" or KHAKI_HEX
	return (text:gsub("([%+%-]?%d+%.?%d*[%%x]?)", '<font color="' .. color .. '">%1</font>'))
end

local cards = {}
for i = 1, 3 do
	local button = new("TextButton", {
		Text = "",
		AutoButtonColor = false,
		Selectable = true,
		Position = UDim2.fromOffset(40 + (i - 1) * 430, 190),
		Size = UDim2.fromOffset(400, 580),
		BackgroundColor3 = Theme.Panel,
		BorderSizePixel = 0,
		Parent = choose,
	})
	local card = {
		button = button,
		rarity = label({ FontFace = Theme.Body, TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(22, 16), Size = UDim2.fromOffset(300, 24), Parent = button }),
		name = label({ TextSize = 38, TextWrapped = true, Position = UDim2.fromOffset(20, 56), Size = UDim2.fromOffset(360, 90), Parent = button }),
		image = new("ImageLabel", { BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Position = UDim2.fromOffset(50, 160), Size = UDim2.fromOffset(300, 190), Parent = button }),
		view = new("ViewportFrame", { Position = UDim2.fromOffset(50, 160), Size = UDim2.fromOffset(300, 190), Parent = button }),
		glyph = label({ TextSize = 150, Position = UDim2.fromOffset(50, 160), Size = UDim2.fromOffset(300, 190), Parent = button }),
		desc = label({ FontFace = Theme.Body, TextSize = 30, RichText = true, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(30, 380), Size = UDim2.fromOffset(340, 170), Parent = button }),
	}
	cards[i] = card
end

for _, g in { survived, start, banner, choose } do
	remember(g)
	for d in shownLook do
		if d:IsDescendantOf(g) then
			for f in shownLook[d] do
				d[f] = 1
			end
		end
	end
end

local offer -- { options, picked, closed }

local function paint(card, hot)
	local info = TweenInfo.new(0.12)
	TweenService:Create(card.button, info, { BackgroundColor3 = hot and Theme.Khaki or Theme.Panel }):Play()
	card.name.TextColor3 = hot and Theme.Ink or Theme.Text
	card.rarity.TextColor3 = hot and Theme.Ink or Theme.Dim
	card.desc.TextColor3 = hot and Theme.Ink or Theme.Text
	card.desc.Text = rich(card.option and card.option.desc, hot)
	card.image.ImageColor3 = hot and Theme.Ink or Color3.new(1, 1, 1)
	card.glyph.TextColor3 = hot and Theme.Ink or Theme.Text
end

local function pick(i)
	if not offer or offer.picked or not cards[i].option then
		return
	end
	offer.picked = i
	Net.fire("UpgradePick", cards[i].option.id)
	for j, card in cards do
		paint(card, j == i)
		card.button.BackgroundTransparency = j == i and 0 or 0.5
	end
end

for i, card in cards do
	card.button.MouseEnter:Connect(function()
		if offer and not offer.picked then
			paint(card, true)
		end
	end)
	card.button.MouseLeave:Connect(function()
		if offer and not offer.picked then
			paint(card, false)
		end
	end)
	card.button.SelectionGained:Connect(function()
		if offer and not offer.picked then
			paint(card, true)
		end
	end)
	card.button.SelectionLost:Connect(function()
		if offer and not offer.picked then
			paint(card, false)
		end
	end)
	card.button.Activated:Connect(function()
		pick(i)
	end)
end

UserInputService.InputBegan:Connect(function(input)
	if not offer or offer.picked then
		return
	end
	local n = ({ [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3 })[input.KeyCode]
	if n then
		pick(n)
	end
end)

local function setIcon(card, option)
	local id = option.icon
	card.image.Visible, card.view.Visible, card.glyph.Visible = false, false, false
	if type(id) == "number" or (type(id) == "string" and id:match("^rbxasset")) then
		card.image.Image = type(id) == "number" and "rbxassetid://" .. id or id
		card.image.Visible = true
	elseif WEAPON_ICON[id] then
		icon(card.view, WEAPON_ICON[id])
		card.view.Visible = true
	else
		card.glyph.Text = GLYPH[id] or ""
		card.glyph.Visible = true
	end
end

local function showOffer(data)
	local options = type(data) == "table" and data.options or {}
	local timeout = type(data) == "table" and tonumber(data.timeout) or 15
	offer = { options = options }
	local mine = offer
	for i, card in cards do
		local option = options[i]
		card.option = option
		card.button.Visible = option ~= nil
		card.button.BackgroundTransparency = 0
		if option then
			card.rarity.Text = tostring(option.rarity or ""):upper()
			card.name.Text = tostring(option.name or ""):upper()
			setIcon(card, option)
			paint(card, false)
		end
	end
	player:SetAttribute("Choosing", true)
	-- Modal frees the mouse from first-person lock while the cards are up
	cards[2].button.Modal = true
	dim.Visible = true
	TweenService:Create(dim, TweenInfo.new(0.3), { BackgroundTransparency = 0.45 }):Play()
	if UserInputService.GamepadEnabled then
		GuiService.SelectedObject = cards[2].button
	end
	task.spawn(fade, choose, 0, 0.3)

	local ends = os.clock() + timeout
	while not mine.closed and os.clock() < ends + 4 do
		local left = math.max(0, math.ceil(ends - os.clock()))
		countdown.Text = mine.picked and "" or tostring(left)
		task.wait(0.1)
	end

	offer = nil
	cards[2].button.Modal = false
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(choose) then
		GuiService.SelectedObject = nil
	end
	player:SetAttribute("Choosing", false)
	TweenService:Create(dim, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
	fade(choose, 1, 0.3)
	dim.Visible = false
end

Net.on("RoundEvent", function(data)
	if type(data) ~= "table" then
		return
	end
	if data.kind == "Survived" then
		enqueue(function()
			survivedText.Text = ("ROUND %s SURVIVED"):format(tostring(data.round or ""))
			flash(survived, 1.3)
		end)
	elseif data.kind == "Start" then
		enqueue(function()
			local n = tonumber(data.zombies) or 0
			startCount.Text = n == 1 and "1 ZOMBIE" or n .. " ZOMBIES"
			startRound.Text = "ROUND " .. tostring(data.round or "")
			flash(start, 2)
		end)
	end
end)

Net.on("UpgradeOffer", function(data)
	enqueue(function()
		showOffer(data)
	end)
end)

Net.on("UpgradeChosen", function(data)
	if offer then
		offer.closed = true
	end
	enqueue(function()
		bannerName.Text = tostring(type(data) == "table" and data.name or ""):upper()
		flash(banner, 1.2)
	end)
end)

-- never leave the round-end screens over the menu
player:GetAttributeChangedSignal("InMenu"):Connect(function()
	gui.Enabled = not player:GetAttribute("InMenu")
end)

return gui
