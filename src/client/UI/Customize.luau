-- CUSTOMIZE page (menu button) = the LOADOUT screen. Config/Shop holds the items, Services/Shop checks every buy.
-- Buy once, keep forever. Locked items wear a gold price banner. Clicking a locked starter puts it in your loadout
-- for purchase; the header shows "LOADOUT  $X" (what your picks cost) and BUY pays it from Money.
-- Owned starters equip on click. Skins: grouped drop-downs, no skins exist yet. Abilities: bought, then one equipped
-- (clicking the equipped one again takes it off the key).
-- Right: our twist on presets: a live card of what you'll spawn with (gun silhouette + stat bars, knife, abilities).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local W = require(script.Parent.Widgets)
local commas = require(script.Parent.Commas)
local Menu = require(script.Parent.Menu)
local icon = require(script.Parent.WeaponIcon)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Net = require(script.Parent.Parent.Net)
local Settings = require(script.Parent.Parent.Settings)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)

local player = Players.LocalPlayer
local LEFT = Enum.TextXAlignment.Left
local RIGHT = Enum.TextXAlignment.Right
local GOLD = Theme.Money

local TILE = Vector2.new(140, 96)
local GAP = 10

local page, content, back, title = W.page(Menu.root, "LOADOUT")
local drawSkins -- (Section 2)

-- labels start blank (a TextLabel's default text is "Label")
local function txt(props)
	props.Text = props.Text or ""
	return W.text(props)
end

-- ── Header: LOADOUT – $X [BUY]  /  LEAVES $Y. A horizontal list, so the price always sits right after the title.
title.Visible = false
local header = new("Frame", { Position = UDim2.fromOffset(90, 56), Size = UDim2.fromOffset(1250, 110), BackgroundTransparency = 1, Parent = content }, {
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 26), SortOrder = Enum.SortOrder.LayoutOrder }),
})
txt({ Text = "LOADOUT", TextSize = 96, LayoutOrder = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 110), Parent = header })
local priceText = txt({ TextSize = 96, TextColor3 = GOLD, LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 110), Parent = header })
local buyBtn, buyLabel = W.button({ Text = "BUY", Primary = true, TextSize = 30, LayoutOrder = 3, Size = UDim2.fromOffset(220, 64), Parent = header })
local leavesText = txt({ FontFace = Theme.Body, TextSize = 24, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(196, 160), Size = UDim2.fromOffset(700, 30), Parent = content })
local statusText = txt({ FontFace = Theme.Body, TextSize = 24, TextColor3 = Theme.Khaki, TextXAlignment = LEFT, Position = UDim2.fromOffset(196, 188), Size = UDim2.fromOffset(900, 30), Parent = content })

-- ── Left: scrolling sections ─────────────────────────────────────────────────────────────────────────────────
local scroll = new("ScrollingFrame", {
	Position = UDim2.fromOffset(90, 236),
	Size = UDim2.fromOffset(1250, 690),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 4,
	ScrollBarImageColor3 = Theme.Khaki,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollingDirection = Enum.ScrollingDirection.Y,
	Parent = content,
}, {
	new("UIListLayout", { Padding = UDim.new(0, 30), SortOrder = Enum.SortOrder.LayoutOrder }),
})

local function section(order: number, name: string)
	local f = new("Frame", { LayoutOrder = order, Size = UDim2.fromOffset(1230, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = scroll })
	W.text({ Text = name, TextSize = 34, TextXAlignment = LEFT, Size = UDim2.fromOffset(260, 40), Parent = f })
	local sub = txt({ FontFace = Theme.Body, TextSize = 19, TextColor3 = Theme.Dim, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Position = UDim2.fromOffset(0, 42), Size = UDim2.fromOffset(250, 60), Parent = f })
	local body = new("Frame", { Position = UDim2.fromOffset(270, 0), Size = UDim2.fromOffset(960, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = f })
	return body, sub
end

local function modelFor(key: string)
	local m = ReplicatedStorage:FindFirstChild("Models")
	m = m and m:FindFirstChild("Weapons")
	return m and m:FindFirstChild(key)
end

local iconDone = {} -- viewport -> key drawn
local function drawIcon(vp: ViewportFrame, key: string)
	if iconDone[vp] == key then
		return
	end
	vp:ClearAllChildren()
	if modelFor(key) then
		iconDone[vp] = key
		icon(vp, key)
	end
end

local function weaponName(key: string): string
	local cfg = Weapons[key]
	return string.upper(type(cfg) == "table" and cfg.Name or key)
end

-- One tile: dark panel, silhouette (or a big name for abilities), gold price banner while locked, name + line under.
local tiles = {} -- { frame, key, item, kind, ... }
local function tile(parent, item, kind: string)
	local b = new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(TILE.X, TILE.Y + 52), BackgroundTransparency = 1, Parent = parent })
	local card = W.panel({ Size = UDim2.fromOffset(TILE.X, TILE.Y), Parent = b })
	local stroke = card:FindFirstChildOfClass("UIStroke")
	local vp
	if kind == "Ability" then
		W.text({ Text = item.Name, TextSize = 26, TextWrapped = true, Size = UDim2.fromScale(1, 1), Parent = card })
	else
		vp = new("ViewportFrame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(TILE.X - 16, TILE.Y - 16), BackgroundTransparency = 1, Parent = card })
		W.text({ Name = "Pending", Text = item.Name, TextSize = 22, TextColor3 = Theme.Dim, Size = UDim2.fromScale(1, 1), Visible = false, Parent = card })
	end
	local banner = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = GOLD, BorderSizePixel = 0, Parent = card })
	local bannerText = W.text({ Text = "$" .. commas(item.Price), TextSize = 20, TextColor3 = Theme.Ink, Size = UDim2.fromScale(1, 1), Parent = banner })
	local tagBg = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(72, 20), BackgroundColor3 = Theme.Red, BorderSizePixel = 0, ZIndex = 3, Visible = false, Parent = card })
	local tag = txt({ TextSize = 15, TextColor3 = Theme.Text, Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = tagBg })
	local nameText = W.text({ Text = item.Name, TextSize = 20, TextXAlignment = LEFT, Position = UDim2.fromOffset(0, TILE.Y + 4), Size = UDim2.fromOffset(TILE.X, 24), Parent = b })
	local lineText = txt({ FontFace = Theme.Body, TextSize = 16, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(0, TILE.Y + 26), Size = UDim2.fromOffset(TILE.X, 20), Parent = b })
	local t = { b = b, card = card, stroke = stroke, vp = vp, banner = banner, bannerText = bannerText, tag = tag, tagBg = tagBg, name = nameText, line = lineText, item = item, kind = kind }
	b.MouseEnter:Connect(function()
		Sfx.play("MenuHover")
		TweenService:Create(card, Theme.Quick, { BackgroundTransparency = 0 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(card, Theme.Quick, { BackgroundTransparency = 0.15 }):Play()
	end)
	table.insert(tiles, t)
	return t
end

local function row(parent)
	return new("Frame", { Size = UDim2.fromOffset(960, TILE.Y + 52), BackgroundTransparency = 1, Parent = parent }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
end

-- ── State ────────────────────────────────────────────────────────────────────────────────────────────────────
local pending = {} -- Slot -> key picked but not owned yet (the cart)
local busy = false

local function ownedSet()
	local set = {}
	for key in string.gmatch(player:GetAttribute("Owned") or "", "[^,]+") do
		set[key] = true
	end
	return set
end

local function owns(item, set)
	return item.Price == 0 or set[item.Key] == true
end

local function cartTotal(set)
	local total, keys = 0, {}
	for _, key in pending do
		for _, list in { Shop.Starters, Shop.Abilities } do
			for _, it in list do
				if it.Key == key and not owns(it, set) then
					total += it.Price
					table.insert(keys, key)
				end
			end
		end
	end
	return total, keys
end

-- ── Section 1: starting weapons (guns, a gap, knives) ────────────────────────────────────────────────────────
local startBody, startSub = section(1, "STARTING WEAPON")
local startRow = row(startBody)
for i, it in Shop.Starters do
	local t = tile(startRow, it, "Starter")
	t.b.LayoutOrder = i * 2
	if it.Slot == "Knife" and Shop.Starters[i - 1] and Shop.Starters[i - 1].Slot == "Gun" then
		new("Frame", { LayoutOrder = i * 2 - 1, Size = UDim2.fromOffset(14, TILE.Y), BackgroundTransparency = 1, Parent = startRow }, {
			new("Frame", { Position = UDim2.fromOffset(6, 8), Size = UDim2.new(0, 2, 1, -16), BackgroundColor3 = Theme.Text, BackgroundTransparency = 0.8, BorderSizePixel = 0 }),
		})
	end
end

-- ── Section 2: weapon skins (Config/Skins; user 2026-12-02). Bought once (Money, or Credits; Exclusive is Credits
-- only), then put on any gun: pick the gun in the strip, click a skin you own (click it again to take it off).
-- A locked skin: the first click shows the price, the second buys it with Money; its small C button buys with Credits.
local SkinCfg = require(ReplicatedStorage.Shared.Config.Skins)
local skinBody, skinSub = section(2, "SKINS")
skinSub.Text = "Buy a skin once, use it on any gun. Pick a gun, then click a skin you own."
new("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder, Parent = skinBody })
local CREDIT = Color3.fromRGB(120, 210, 255)

-- the gun strip (every gun with a magazine, in the shop's group order)
local skinGun = nil
local gunStrip = new("ScrollingFrame", {
	LayoutOrder = 1, Size = UDim2.fromOffset(960, 52), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Khaki, ScrollingDirection = Enum.ScrollingDirection.X,
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, Parent = skinBody,
}, {
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
})
local gunChips = {}
local gunOrder = {}
for _, g in Shop.SkinGroups do
	for _, key in g.Keys do
		local cfg = Weapons[key]
		if type(cfg) == "table" and cfg.Mag and not table.find(gunOrder, key) then
			table.insert(gunOrder, key)
		end
	end
end
for name, cfg in Weapons do
	if type(cfg) == "table" and cfg.Mag and not table.find(gunOrder, name) then
		table.insert(gunOrder, name)
	end
end

-- the skin grid
local grid = new("Frame", { LayoutOrder = 2, Size = UDim2.fromOffset(960, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = skinBody }, {
	new("UIGridLayout", { CellSize = UDim2.fromOffset(TILE.X, TILE.Y + 58), CellPadding = UDim2.fromOffset(GAP, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
})
local skinCards = {}
local armed = nil -- the locked skin clicked once (its price shown); a second click buys it
local function note(text, ok)
	statusText.Text = text
	statusText.TextColor3 = if ok then Theme.Khaki else Theme.Alert
end
for i, sk in SkinCfg.List do
	local rar = SkinCfg.Rarities[sk.Rarity]
	local b = new("TextButton", { LayoutOrder = i, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Parent = grid })
	local card = W.panel({ Size = UDim2.fromOffset(TILE.X, TILE.Y), ClipsDescendants = true, Parent = b })
	local stroke = card:FindFirstChildOfClass("UIStroke")
	-- the tile itself as the swatch, over the glow colour (the cut-outs show it, as on the gun)
	new("ImageLabel", {
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = sk.Glow or sk.Accent or Theme.Ink, BackgroundTransparency = 0,
		BorderSizePixel = 0, Image = if sk.Texture and sk.Texture ~= 0 then "rbxassetid://" .. sk.Texture else "",
		ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(110, 110), ZIndex = 1, Parent = card,
	})
	new("Frame", { Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = rar.Color, BorderSizePixel = 0, ZIndex = 3, Parent = card })
	local banner = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = GOLD, BorderSizePixel = 0, ZIndex = 3, Parent = card })
	local bannerText = txt({ TextSize = 18, TextColor3 = Theme.Ink, Size = UDim2.new(1, -40, 1, 0), ZIndex = 4, Parent = banner })
	local cBtn = new("TextButton", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(40, 24), Text = "C", FontFace = Theme.Font, TextSize = 18, TextColor3 = Theme.Ink, BackgroundColor3 = CREDIT, BorderSizePixel = 0, AutoButtonColor = true, ZIndex = 5, Parent = banner })
	local tagBg = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 4), Size = UDim2.fromOffset(60, 18), BackgroundColor3 = Theme.Red, BorderSizePixel = 0, ZIndex = 3, Visible = false, Parent = card })
	txt({ Text = "ON", TextSize = 14, TextColor3 = Theme.Text, Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = tagBg })
	local nameText = W.text({ Text = sk.Name, TextSize = 18, TextXAlignment = LEFT, Position = UDim2.fromOffset(0, TILE.Y + 4), Size = UDim2.fromOffset(TILE.X, 22), Parent = b })
	local line = txt({ FontFace = Theme.Body, TextSize = 15, TextColor3 = rar.Color, TextXAlignment = LEFT, Position = UDim2.fromOffset(0, TILE.Y + 26), Size = UDim2.fromOffset(TILE.X, 18), Parent = b })
	local c = { sk = sk, b = b, card = card, stroke = stroke, banner = banner, bannerText = bannerText, cBtn = cBtn, tagBg = tagBg, name = nameText, line = line, rar = rar }
	skinCards[i] = c
	b.MouseEnter:Connect(function()
		Sfx.play("MenuHover")
	end)
	b.Activated:Connect(function()
		Sfx.play("MenuClick")
		local owned = ownedSet()["Skin:" .. sk.Key]
		if owned then
			armed = nil
			local on = player:GetAttribute("Skin_" .. skinGun) == sk.Key
			Net.fire("Shop", "skin", skinGun, if on then "None" else sk.Key)
			note(if on then sk.Name .. " OFF THE " .. weaponName(skinGun) else sk.Name .. " ON THE " .. weaponName(skinGun), true)
		elseif not sk.Price then
			note(sk.Name .. " IS CREDITS ONLY: PRESS C", false)
		elseif armed == sk.Key then
			armed = nil
			Net.fire("Shop", "buySkin", sk.Key, "Money")
		else
			armed = sk.Key
			note("CLICK AGAIN TO BUY " .. sk.Name .. " FOR $" .. commas(sk.Price), true)
		end
		drawSkins()
	end)
	cBtn.Activated:Connect(function()
		Sfx.play("MenuClick")
		if ownedSet()["Skin:" .. sk.Key] then
			return
		end
		if armed == sk.Key .. "#C" then
			armed = nil
			Net.fire("Shop", "buySkin", sk.Key, "Credits")
		else
			armed = sk.Key .. "#C"
			note("CLICK C AGAIN TO BUY " .. sk.Name .. " FOR " .. commas(sk.Credits) .. " CREDITS", true)
		end
		drawSkins()
	end)
end

drawSkins = function()
	skinGun = skinGun or player:GetAttribute("StartGun") or "Pistol"
	local set = ownedSet()
	for key, chip in gunChips do
		local on = key == skinGun
		chip.BackgroundColor3 = if on then Theme.Khaki else Theme.Panel
		chip.TextColor3 = if on then Theme.Ink else Theme.Text
		chip.Text = weaponName(key) .. (if player:GetAttribute("Skin_" .. key) then "  •" else "")
	end
	local current = player:GetAttribute("Skin_" .. skinGun)
	for _, c in skinCards do
		local sk = c.sk
		local owned = set["Skin:" .. sk.Key] == true
		local on = current == sk.Key
		local isArmed = armed == sk.Key or armed == sk.Key .. "#C"
		c.banner.Visible = not owned
		c.bannerText.Text = if sk.Price then "$" .. commas(sk.Price) else commas(sk.Credits) .. " C"
		c.banner.BackgroundColor3 = if sk.Price then GOLD else CREDIT
		c.cBtn.Visible = sk.Price ~= nil
		c.tagBg.Visible = on
		c.stroke.Color = if isArmed then GOLD elseif on then Theme.Khaki else c.rar.Color
		c.stroke.Thickness = if isArmed or on then 3 else 1.5
		c.stroke.Transparency = if isArmed or on then 0 else 0.35
		c.name.TextColor3 = if owned then Theme.Text else Theme.Dim
		c.line.Text = c.rar.Name .. (if on then "  ·  ON" elseif owned then "  ·  OWNED" else "")
	end
end

for i, key in gunOrder do
	local chip = new("TextButton", {
		LayoutOrder = i, Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X, Text = weaponName(key),
		FontFace = Theme.Font, TextSize = 18, TextColor3 = Theme.Text, BackgroundColor3 = Theme.Panel, BorderSizePixel = 0,
		AutoButtonColor = false, Parent = gunStrip,
	}, {
		new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }),
		new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Text, Transparency = 0.85 }),
	})
	gunChips[key] = chip
	chip.Activated:Connect(function()
		Sfx.play("MenuClick")
		skinGun = key
		armed = nil
		drawSkins()
	end)
end

-- ── Section 3: abilities (all built: user 2026-12-01 "remove coming soon on abilities") ──────────────────────
local abilityBody, abilitySub = section(3, "ABILITIES")
abilitySub.Text = "One on your ability key. Click the equipped one again to take it off."
local abilityRow = row(abilityBody)
for i, it in Shop.Abilities do
	tile(abilityRow, it, "Ability").b.LayoutOrder = i
end

-- ── Right: live loadout card ─────────────────────────────────────────────────────────────────────────────────
local card = W.panel({ Position = UDim2.fromOffset(1380, 56), Size = UDim2.fromOffset(450, 870), Parent = content })
local levelText = txt({ TextSize = 30, TextXAlignment = LEFT, Position = UDim2.fromOffset(28, 22), Size = UDim2.fromOffset(394, 36), Parent = card })
local creditsText = txt({ TextSize = 30, TextColor3 = Color3.fromRGB(120, 210, 255), TextXAlignment = RIGHT, Position = UDim2.fromOffset(28, 22), Size = UDim2.fromOffset(394, 36), Parent = card })
local moneyText = txt({ TextSize = 54, TextColor3 = GOLD, TextXAlignment = LEFT, Position = UDim2.fromOffset(28, 58), Size = UDim2.fromOffset(394, 62), Parent = card })
new("UIStroke", { Color = Theme.Ink, Thickness = 2, Transparency = 0.2, Parent = moneyText })
new("Frame", { Position = UDim2.fromOffset(28, 134), Size = UDim2.fromOffset(394, 1), BackgroundColor3 = Theme.Text, BackgroundTransparency = 0.85, BorderSizePixel = 0, Parent = card })
W.text({ Text = "YOU SPAWN WITH", FontFace = Theme.Body, TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(28, 150), Size = UDim2.fromOffset(394, 24), Parent = card })
local gunName = txt({ TextSize = 40, TextXAlignment = LEFT, Position = UDim2.fromOffset(28, 174), Size = UDim2.fromOffset(394, 48), Parent = card })
local gunVp = new("ViewportFrame", { Position = UDim2.fromOffset(28, 228), Size = UDim2.fromOffset(394, 170), BackgroundTransparency = 1, Parent = card })
local gunSoon = W.text({ Text = "MODEL ARRIVING SOON", FontFace = Theme.Body, TextSize = 20, TextColor3 = Theme.Dim, Position = UDim2.fromOffset(28, 228), Size = UDim2.fromOffset(394, 170), Parent = card })
local bars = {}
for i, label in { "DAMAGE", "FIRE RATE", "MAGAZINE" } do
	local y = 410 + (i - 1) * 40
	W.text({ Text = label, FontFace = Theme.Body, TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(28, y), Size = UDim2.fromOffset(130, 24), Parent = card })
	local track = new("Frame", { Position = UDim2.fromOffset(160, y + 9), Size = UDim2.fromOffset(200, 6), BackgroundColor3 = Theme.Text, BackgroundTransparency = 0.86, BorderSizePixel = 0, Parent = card })
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.Khaki, BorderSizePixel = 0, Parent = track })
	local value = txt({ FontFace = Theme.Body, TextSize = 18, TextXAlignment = RIGHT, Position = UDim2.fromOffset(362, y), Size = UDim2.fromOffset(60, 24), Parent = card })
	bars[i] = { fill = fill, value = value }
end
new("Frame", { Position = UDim2.fromOffset(28, 540), Size = UDim2.fromOffset(394, 1), BackgroundColor3 = Theme.Text, BackgroundTransparency = 0.85, BorderSizePixel = 0, Parent = card })
W.text({ Text = "KNIFE SLOT", FontFace = Theme.Body, TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(28, 556), Size = UDim2.fromOffset(394, 24), Parent = card })
local knifeName = txt({ TextSize = 34, TextXAlignment = LEFT, Position = UDim2.fromOffset(28, 580), Size = UDim2.fromOffset(394, 42), Parent = card })
local knifeBlurb = txt({ FontFace = Theme.Body, TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = LEFT, TextWrapped = true, Position = UDim2.fromOffset(28, 622), Size = UDim2.fromOffset(394, 48), Parent = card })
new("Frame", { Position = UDim2.fromOffset(28, 690), Size = UDim2.fromOffset(394, 1), BackgroundColor3 = Theme.Text, BackgroundTransparency = 0.85, BorderSizePixel = 0, Parent = card })
W.text({ Text = "ABILITIES", FontFace = Theme.Body, TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(28, 706), Size = UDim2.fromOffset(394, 24), Parent = card })
-- the ability on your key (user 2026-12-01: "show ability selected that player has on right")
local abilityName = txt({ TextSize = 34, TextXAlignment = LEFT, Position = UDim2.fromOffset(28, 730), Size = UDim2.fromOffset(394, 42), Parent = card })
local abilityBlurb = txt({ FontFace = Theme.Body, TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = LEFT, TextWrapped = true, Position = UDim2.fromOffset(28, 772), Size = UDim2.fromOffset(394, 48), Parent = card })
local function drawAbility()
	local key = player:GetAttribute("StartAbility")
	local it
	for _, a in Shop.Abilities do
		if a.Key == key then
			it = a
		end
	end
	if it then
		abilityName.Text = it.Name .. "  [" .. Settings.key("KeyAbility").Name:upper() .. "]"
		abilityName.TextColor3 = Theme.Text
		abilityBlurb.Text = it.Blurb or ""
	else
		abilityName.Text = "NONE"
		abilityName.TextColor3 = Theme.Dim
		abilityBlurb.Text = "Buy one below and it goes on your ability key."
	end
end

local function itemOf(key)
	for _, it in Shop.Starters do
		if it.Key == key then
			return it
		end
	end
end

local function drawCard(gunKey, knifeKey)
	local gi, ki = itemOf(gunKey), itemOf(knifeKey)
	gunName.Text = gi and gi.Name or weaponName(gunKey)
	local built = modelFor(gunKey) ~= nil
	gunSoon.Visible = not built
	drawIcon(gunVp, gunKey)
	gunVp.Visible = built
	local cfg = Weapons[gunKey]
	local stats = type(cfg) == "table" and cfg.Mag and {
		{ (cfg.Damage or 0) * (cfg.Pellets or 1), 250 },
		{ cfg.Rate or 0, 16 },
		{ cfg.Mag or 0, 60 },
	}
	for i, bar in bars do
		local s = stats and stats[i]
		bar.fill.Size = UDim2.fromScale(s and math.clamp(s[1] / s[2], 0.04, 1) or 0, 1)
		bar.value.Text = s and tostring(math.floor(s[1] * 10 + 0.5) / 10) or "–"
	end
	knifeName.Text = ki and ki.Name or "KNIFE"
	knifeBlurb.Text = ki and ki.Blurb or ""
end

-- ── Redraw everything from the attrs + the cart ──────────────────────────────────────────────────────────────
local function refresh()
	local set = ownedSet()
	local money = player:GetAttribute("Money") or 0
	local total = cartTotal(set)
	local gun = pending.Gun or player:GetAttribute("StartGun") or Shop.Defaults.Gun
	local knife = pending.Knife or player:GetAttribute("StartKnife") or Shop.Defaults.Knife
	-- header: the loadout's price (gun + knife). Gold + BUY while part of it is still locked, khaki once it's all yours.
	local value = (itemOf(gun) and itemOf(gun).Price or 0) + (itemOf(knife) and itemOf(knife).Price or 0)
	priceText.Text = "–  $" .. commas(value)
	priceText.TextColor3 = if total > 0 then GOLD else Theme.Khaki
	buyBtn.Visible = total > 0
	buyLabel.Text = if total > money then "NEED $" .. commas(total - money) else "BUY $" .. commas(total)
	buyBtn.Size = UDim2.fromOffset(if total > 0 then math.max(220, 120 + #buyLabel.Text * 14) else 0, 64)
	buyBtn:SetAttribute("Disabled", total > money or busy or nil)
	leavesText.Text = if total > 0 then "LEAVES $" .. commas(money - total) else "ALL OWNED  ·  YOU HAVE $" .. commas(money)
	levelText.Text = "LEVEL " .. (player:GetAttribute("Level") or 1)
	moneyText.Text = "$" .. commas(money)
	creditsText.Text = commas(player:GetAttribute("Credits") or 0) .. " CREDITS"

	startSub.Text = ("%s + %s"):format(itemOf(gun) and itemOf(gun).Name or gun, itemOf(knife) and itemOf(knife).Name or knife)
	drawCard(gun, knife)
	drawAbility()
	drawSkins()

	for _, t in tiles do
		local it = t.item
		local have = owns(it, set)
		local equipped = it.Slot ~= nil and (player:GetAttribute("Start" .. it.Slot) or Shop.Defaults[it.Slot]) == it.Key
		local inCart = it.Slot ~= nil and pending[it.Slot] == it.Key
		t.banner.Visible = not have
		t.bannerText.Text = (if it.Soon then "SOON  " else "") .. "$" .. commas(it.Price)
		t.banner.BackgroundColor3 = if it.Soon then Theme.Dim else GOLD
		t.card.BackgroundColor3 = if equipped or inCart then Theme.Khaki else Theme.Panel
		t.stroke.Color = if inCart then GOLD else Theme.Text
		t.stroke.Thickness = if inCart then 3 else 1
		t.stroke.Transparency = if inCart then 0 else 0.88
		t.tagBg.Visible = equipped
		t.tag.Text = "EQUIPPED"
		t.name.TextColor3 = if have or inCart then Theme.Text else Theme.Dim
		t.line.Text = if equipped then "EQUIPPED" elseif have then (if it.Price == 0 then "FREE" else "OWNED") elseif inCart then "IN LOADOUT" else "LOCKED"
		t.line.TextColor3 = if inCart then GOLD else Theme.Dim
		if t.vp then
			local built = modelFor(it.Key) ~= nil
			local ph = t.card:FindFirstChild("Pending")
			ph.Visible = not built
			ph.TextColor3 = if equipped or inCart then Theme.Ink else Theme.Dim
			drawIcon(t.vp, it.Key)
		end
	end
end

local function say(text: string, ok: boolean)
	statusText.Text = text
	statusText.TextColor3 = if ok then Theme.Khaki else Theme.Alert
	local stamp = os.clock()
	statusText:SetAttribute("At", stamp)
	task.delay(3, function()
		if statusText:GetAttribute("At") == stamp then
			statusText.Text = ""
		end
	end)
end

for _, t in tiles do
	t.b.Activated:Connect(function()
		Sfx.play("MenuClick")
		local it = t.item
		if it.Soon then
			return say(it.Name .. " IS COMING SOON", false)
		end
		if t.kind == "Ability" and owns(it, ownedSet()) and player:GetAttribute("StartAbility") == it.Key then
			Net.fire("Shop", "equip", "Ability", "None") -- the equipped ability clicked again: taken off the key
		elseif owns(it, ownedSet()) then
			pending[it.Slot] = nil
			Net.fire("Shop", "equip", it.Slot, it.Key)
		else
			pending[it.Slot] = if pending[it.Slot] == it.Key then nil else it.Key
		end
		refresh()
	end)
end

buyBtn.Activated:Connect(function()
	if buyBtn:GetAttribute("Disabled") then
		return
	end
	local _, keys = cartTotal(ownedSet())
	if #keys == 0 then
		return
	end
	busy = true
	Sfx.play("MenuClick")
	Net.fire("Shop", "buy", keys)
	refresh()
end)

Net.on("Shop", function(e)
	busy = false
	if e.ok then
		table.clear(pending)
	end
	say(e.text or "", e.ok)
	refresh()
end)

player.AttributeChanged:Connect(function(attr)
	if page.Visible and (attr:sub(1, 5) == "Skin_" or attr == "Credits") then
		refresh()
	end
end)
for _, name in { "Owned", "StartGun", "StartKnife", "StartAbility", "Money", "Level" } do
	player:GetAttributeChangedSignal(name):Connect(function()
		if page.Visible then
			refresh()
		end
	end)
end

back.Activated:Connect(function()
	table.clear(pending)
	Menu.show(nil)
end)
page:GetPropertyChangedSignal("Visible"):Connect(function()
	if page.Visible then
		refresh()
	end
end)
Menu.on("CUSTOMIZE", function()
	Menu.show(page)
end)

return page
