-- SHOP page (main menu): weapon skins are bought here (user 2026-12-02: "skins will be bought in the shop area not in
-- loadout"); the LOADOUT page (UI/Customize) only puts owned skins on weapons. Click a skin to select it; the bar at the
-- top buys it with its BUY buttons: Money, or Credits (Exclusive is Credits only). Never bought on a click alone.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local W = require(script.Parent.Widgets)
local commas = require(script.Parent.Commas)
local Menu = require(script.Parent.Menu)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Net = require(script.Parent.Parent.Net)
local SkinCfg = require(ReplicatedStorage.Shared.Config.Skins)

local player = Players.LocalPlayer
local LEFT = Enum.TextXAlignment.Left
local RIGHT = Enum.TextXAlignment.Right
local GOLD = Theme.Money
local CREDIT = Color3.fromRGB(120, 210, 255)
local CARD = Vector2.new(214, 150)

local page, content, back = W.page(Menu.root, "SHOP")

local function txt(props)
	props.Text = props.Text or ""
	return W.text(props)
end

-- wallet, top right
local moneyText = txt({ TextSize = 54, TextColor3 = GOLD, TextXAlignment = RIGHT, Position = UDim2.fromOffset(1230, 60), Size = UDim2.fromOffset(600, 62), Parent = content })
local creditsText = txt({ TextSize = 32, TextColor3 = CREDIT, TextXAlignment = RIGHT, Position = UDim2.fromOffset(1230, 122), Size = UDim2.fromOffset(600, 38), Parent = content })
local statusText = txt({ FontFace = Theme.Body, TextSize = 24, TextColor3 = Theme.Khaki, TextXAlignment = LEFT, Position = UDim2.fromOffset(330, 168), Size = UDim2.fromOffset(900, 30), Parent = content })
txt({ Text = "WEAPON SKINS  ·  BUY ONCE, USE ON ANY WEAPON (PUT THEM ON IN LOADOUT)", FontFace = Theme.Body, TextSize = 22, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(330, 130), Size = UDim2.fromOffset(900, 30), Parent = content })

local function swatchImage(sk)
	return if sk.Texture and sk.Texture ~= 0 then "rbxassetid://" .. sk.Texture else ""
end

-- the purchase bar: the selected skin, its rarity, BUY $X / BUY N CREDITS (or OWNED)
local bar = W.panel({ Position = UDim2.fromOffset(90, 210), Size = UDim2.fromOffset(1740, 96), Parent = content })
local barSwatch = new("ImageLabel", { Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(72, 72), BorderSizePixel = 0, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(72, 72), Parent = bar })
local barName = txt({ TextSize = 40, TextXAlignment = LEFT, Position = UDim2.fromOffset(104, 8), Size = UDim2.fromOffset(700, 46), Parent = bar })
local barLine = txt({ FontFace = Theme.Body, TextSize = 22, TextXAlignment = LEFT, Position = UDim2.fromOffset(104, 56), Size = UDim2.fromOffset(800, 28), Parent = bar })
local buyMoney, buyMoneyLabel = W.button({ Text = "BUY", Primary = true, TextSize = 28, Position = UDim2.fromOffset(1110, 18), Size = UDim2.fromOffset(300, 60), Parent = bar })
-- (its own button: the shared widget's hover look would turn a coloured secondary button see-through)
local buyCredits = new("TextButton", { Text = "", AutoButtonColor = true, Position = UDim2.fromOffset(1426, 18), Size = UDim2.fromOffset(300, 60), BackgroundColor3 = CREDIT, BorderSizePixel = 0, Parent = bar })
local buyCreditsLabel = txt({ TextSize = 28, TextColor3 = Theme.Ink, Size = UDim2.fromScale(1, 1), Parent = buyCredits })

-- the grid, scrolling
local scroll = new("ScrollingFrame", {
	Position = UDim2.fromOffset(90, 326), Size = UDim2.fromOffset(1740, 604), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 4, ScrollBarImageColor3 = Theme.Khaki, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollingDirection = Enum.ScrollingDirection.Y, Parent = content,
}, {
	new("UIGridLayout", { CellSize = UDim2.fromOffset(CARD.X, CARD.Y + 54), CellPadding = UDim2.fromOffset(4 * 3, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
})

local BY = {}
local cards = {}
local picked = SkinCfg.List[1].Key
local function ownedSet()
	local set = {}
	for key in string.gmatch(player:GetAttribute("Owned") or "", "[^,]+") do
		set[key] = true
	end
	return set
end

local draw
for i, sk in SkinCfg.List do
	BY[sk.Key] = sk
	local rar = SkinCfg.Rarities[sk.Rarity]
	local b = new("TextButton", { LayoutOrder = i, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Parent = scroll })
	local card = W.panel({ Size = UDim2.fromOffset(CARD.X, CARD.Y), ClipsDescendants = true, Parent = b })
	local stroke = card:FindFirstChildOfClass("UIStroke")
	new("ImageLabel", {
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = sk.Glow or sk.Accent or Theme.Ink, BorderSizePixel = 0, Image = swatchImage(sk),
		ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(150, 150), Parent = card,
	})
	new("Frame", { Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = rar.Color, BorderSizePixel = 0, ZIndex = 3, Parent = card })
	local tagBg = new("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 0, 1, 0), Size = UDim2.fromOffset(100, 26), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.15, BorderSizePixel = 0, ZIndex = 3, Parent = card })
	local tag = txt({ TextSize = 18, TextColor3 = Theme.Text, Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = tagBg })
	local name = W.text({ Text = sk.Name, TextSize = 22, TextXAlignment = LEFT, Position = UDim2.fromOffset(0, CARD.Y + 4), Size = UDim2.fromOffset(CARD.X, 26), Parent = b })
	txt({ Text = rar.Name, FontFace = Theme.Body, TextSize = 17, TextColor3 = rar.Color, TextXAlignment = LEFT, Position = UDim2.fromOffset(0, CARD.Y + 30), Size = UDim2.fromOffset(CARD.X, 20), Parent = b })
	cards[i] = { sk = sk, rar = rar, stroke = stroke, tag = tag, name = name }
	b.MouseEnter:Connect(function()
		Sfx.play("MenuHover")
	end)
	b.Activated:Connect(function()
		Sfx.play("MenuClick")
		picked = sk.Key
		draw()
	end)
end

function draw()
	local set = ownedSet()
	moneyText.Text = "$" .. commas(player:GetAttribute("Money") or 0)
	creditsText.Text = commas(player:GetAttribute("Credits") or 0) .. " CREDITS"
	for _, c in cards do
		local owned = set["Skin:" .. c.sk.Key] == true
		local sel = picked == c.sk.Key
		c.tag.Text = if owned then "OWNED" elseif c.sk.Price then "$" .. commas(c.sk.Price) else commas(c.sk.Credits) .. " C"
		c.stroke.Color = if sel then GOLD else c.rar.Color
		c.stroke.Thickness = if sel then 3 else 1.5
		c.stroke.Transparency = if sel then 0 else 0.35
		c.name.TextColor3 = if owned or sel then Theme.Text else Theme.Dim
	end
	local sk = BY[picked]
	local rar = SkinCfg.Rarities[sk.Rarity]
	local owned = set["Skin:" .. sk.Key] == true
	barSwatch.Image = swatchImage(sk)
	barSwatch.BackgroundColor3 = sk.Glow or sk.Accent or Theme.Ink
	barName.Text = sk.Name
	barLine.Text = rar.Name .. (if owned then "  ·  OWNED: PUT IT ON A WEAPON IN LOADOUT" elseif not sk.Price then "  ·  CREDITS ONLY" else "")
	barLine.TextColor3 = rar.Color
	buyMoney.Visible = not owned and sk.Price ~= nil
	buyMoneyLabel.Text = if sk.Price then "BUY  $" .. commas(sk.Price) else ""
	buyMoney:SetAttribute("Disabled", (sk.Price or 0) > (player:GetAttribute("Money") or 0) or nil)
	buyCredits.Visible = not owned
	buyCreditsLabel.Text = "BUY  " .. commas(sk.Credits) .. " CREDITS"
	local short = sk.Credits > (player:GetAttribute("Credits") or 0)
	buyCredits.BackgroundTransparency = if short then 0.6 else 0
end

buyMoney.Activated:Connect(function()
	local sk = BY[picked]
	if sk.Price and not ownedSet()["Skin:" .. sk.Key] then
		Sfx.play("MenuClick")
		Net.fire("Shop", "buySkin", sk.Key, "Money")
	end
end)
buyCredits.Activated:Connect(function()
	local sk = BY[picked]
	if not ownedSet()["Skin:" .. sk.Key] then
		Sfx.play("MenuClick")
		Net.fire("Shop", "buySkin", sk.Key, "Credits")
	end
end)

Net.on("Shop", function(e)
	if not page.Visible then
		return
	end
	statusText.Text = e.text or ""
	statusText.TextColor3 = if e.ok then Theme.Khaki else Theme.Alert
	draw()
end)
for _, attr in { "Owned", "Money", "Credits" } do
	player:GetAttributeChangedSignal(attr):Connect(function()
		if page.Visible then
			draw()
		end
	end)
end
page:GetPropertyChangedSignal("Visible"):Connect(function()
	if page.Visible then
		statusText.Text = ""
		draw()
	end
end)
back.Activated:Connect(function()
	Menu.show(nil)
end)
Menu.on("SHOP", function()
	Menu.show(page)
end)

return page
