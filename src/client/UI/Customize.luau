-- CUSTOMIZE page (menu button) = the LOADOUT screen. Config/Shop holds the items, Services/Shop checks every buy.
-- Buy once, keep forever. Locked items wear a gold price banner. Clicking a locked starter puts it in your loadout
-- for purchase; the header shows "LOADOUT  $X" (what your picks cost) and BUY pays it from Money.
-- Owned starters equip on click. Skins: grouped drop-downs, no skins exist yet. Abilities: priced, COMING SOON.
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
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)

local player = Players.LocalPlayer
local LEFT = Enum.TextXAlignment.Left
local RIGHT = Enum.TextXAlignment.Right
local GOLD = Theme.Money

local TILE = Vector2.new(140, 96)
local GAP = 10

local page, content, back, title = W.page(Menu.root, "LOADOUT")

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
-- d = sizes (PC by default; the phone layout passes its own)
local PC_TILE = { x = TILE.X, y = TILE.Y, under = 52, banner = 26, price = 20, name = 20, nameY = 4, nameH = 24, line = 16, lineY = 26, lineH = 20, pending = 22 }
local tiles = {} -- { frame, key, item, kind, ... }
local function tile(parent, item, kind: string, d)
	d = d or PC_TILE
	local TILE = Vector2.new(d.x, d.y)
	local b = new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(TILE.X, TILE.Y + d.under), BackgroundTransparency = 1, Parent = parent })
	local card = W.panel({ Size = UDim2.fromOffset(TILE.X, TILE.Y), Parent = b })
	local stroke = card:FindFirstChildOfClass("UIStroke")
	local vp
	if kind == "Ability" then
		W.text({ Text = item.Name, TextSize = 26, TextWrapped = true, Size = UDim2.fromScale(1, 1), Parent = card })
	else
		vp = new("ViewportFrame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(TILE.X - 16, TILE.Y - 16), BackgroundTransparency = 1, Parent = card })
		W.text({ Name = "Pending", Text = item.Name, TextSize = d.pending, TextColor3 = Theme.Dim, Size = UDim2.fromScale(1, 1), Visible = false, Parent = card })
	end
	local banner = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, d.banner), BackgroundColor3 = GOLD, BorderSizePixel = 0, Parent = card })
	local bannerText = W.text({ Text = "$" .. commas(item.Price), TextSize = d.price, TextColor3 = Theme.Ink, Size = UDim2.fromScale(1, 1), Parent = banner })
	local tagBg = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(72, 20), BackgroundColor3 = Theme.Red, BorderSizePixel = 0, ZIndex = 3, Visible = false, Parent = card })
	local tag = txt({ TextSize = 15, TextColor3 = Theme.Text, Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = tagBg })
	local nameText = W.text({ Text = item.Name, TextSize = d.name, TextXAlignment = LEFT, Position = UDim2.fromOffset(0, TILE.Y + d.nameY), Size = UDim2.fromOffset(TILE.X, d.nameH), Parent = b })
	local lineText = txt({ FontFace = Theme.Body, TextSize = d.line, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(0, TILE.Y + d.lineY), Size = UDim2.fromOffset(TILE.X, d.lineH), Parent = b })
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
		for _, it in Shop.Starters do
			if it.Key == key and not owns(it, set) then
				total += it.Price
				table.insert(keys, key)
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

-- ── Section 2: skins (drop-down per weapon group) ────────────────────────────────────────────────────────────
local skinBody, skinSub = section(2, "SKINS")
skinSub.Text = "Pick a weapon group to see its skins."
new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = skinBody })
for gi, g in Shop.SkinGroups do
	local holder = new("Frame", { LayoutOrder = gi, Size = UDim2.fromOffset(960, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = skinBody }, {
		new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local head = new("TextButton", { LayoutOrder = 1, Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(960, 46), BackgroundColor3 = Theme.Panel, BackgroundTransparency = 0.15, BorderSizePixel = 0, Parent = holder }, {
		new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Text, Transparency = 0.88 }),
	})
	local sign = W.text({ Text = "+", TextSize = 30, TextColor3 = Theme.Khaki, Position = UDim2.fromOffset(10, 0), Size = UDim2.fromOffset(30, 46), Parent = head })
	W.text({ Text = g.Name, TextSize = 24, TextXAlignment = LEFT, Position = UDim2.fromOffset(48, 0), Size = UDim2.fromOffset(500, 46), Parent = head })
	W.text({ Text = #g.Keys .. " WEAPONS  ·  0 SKINS", FontFace = Theme.Body, TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = RIGHT, Position = UDim2.fromOffset(400, 0), Size = UDim2.fromOffset(540, 46), Parent = head })
	local list = new("Frame", { LayoutOrder = 2, Visible = false, Size = UDim2.fromOffset(960, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = holder }, {
		new("UIGridLayout", { CellSize = UDim2.fromOffset(TILE.X, TILE.Y + 52), CellPadding = UDim2.fromOffset(GAP, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local chips = {}
	for ki, key in g.Keys do
		local b = new("Frame", { LayoutOrder = ki, BackgroundTransparency = 1, Parent = list })
		local card = W.panel({ Size = UDim2.fromOffset(TILE.X, TILE.Y), Parent = b })
		local vp = new("ViewportFrame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(TILE.X - 16, TILE.Y - 16), BackgroundTransparency = 1, Parent = card })
		W.text({ Text = weaponName(key), TextSize = 22, TextColor3 = Theme.Dim, Size = UDim2.fromScale(1, 1), Visible = modelFor(key) == nil, Parent = card })
		W.text({ Text = weaponName(key), TextSize = 20, TextXAlignment = LEFT, Position = UDim2.fromOffset(0, TILE.Y + 4), Size = UDim2.fromOffset(TILE.X, 24), Parent = b })
		W.text({ Text = "NO SKINS YET", FontFace = Theme.Body, TextSize = 16, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(0, TILE.Y + 26), Size = UDim2.fromOffset(TILE.X, 20), Parent = b })
		chips[key] = vp
	end
	head.MouseEnter:Connect(function()
		Sfx.play("MenuHover")
		head.BackgroundTransparency = 0
	end)
	head.MouseLeave:Connect(function()
		head.BackgroundTransparency = 0.15
	end)
	head.Activated:Connect(function()
		Sfx.play("MenuClick")
		list.Visible = not list.Visible
		sign.Text = if list.Visible then "–" else "+"
		if list.Visible then
			for key, vp in chips do
				drawIcon(vp, key)
			end
		end
	end)
end

-- ── Section 3: abilities (priced, not built yet) ─────────────────────────────────────────────────────────────
local abilityBody, abilitySub = section(3, "ABILITIES")
abilitySub.Text = "Coming soon."
local abilityRow = row(abilityBody)
for i, it in Shop.Abilities do
	tile(abilityRow, it, "Ability").b.LayoutOrder = i
end

-- ── Right: live loadout card ─────────────────────────────────────────────────────────────────────────────────
local card = W.panel({ Position = UDim2.fromOffset(1380, 56), Size = UDim2.fromOffset(450, 870), Parent = content })
local levelText = txt({ TextSize = 30, TextXAlignment = LEFT, Position = UDim2.fromOffset(28, 22), Size = UDim2.fromOffset(394, 36), Parent = card })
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
W.text({ Text = "NONE YET", TextSize = 30, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(28, 730), Size = UDim2.fromOffset(394, 40), Parent = card })

local cards = { { gunName = gunName, gunVp = gunVp, gunSoon = gunSoon, bars = bars, knifeName = knifeName, knifeBlurb = knifeBlurb } }

-- ── Phone layout (phone pass 2026-11-27): 760x360 canvas. Top bar: BACK, LOADOUT $X, BUY. Under it the cart /
-- status lines; left a scrolling grid of the starting weapons (big taps), right the YOU SPAWN WITH card. Skins and
-- abilities (none built yet) stay on the PC page only.
local phone, phoneBack, phoneTitle = W.phone(page, content, "LOADOUT")
phoneTitle.Size = UDim2.fromOffset(150, 48)
local phonePrice = txt({ TextSize = 32, TextColor3 = GOLD, TextXAlignment = LEFT, Position = UDim2.fromOffset(266, 0), Size = UDim2.fromOffset(180, 48), Parent = phone })
local phoneBuy, phoneBuyLabel = W.button({ Text = "BUY", Primary = true, TextSize = 20, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(760, 0), Size = UDim2.fromOffset(160, 48), Parent = phone })
local phoneLeaves = txt({ FontFace = Theme.Body, TextSize = 16, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(170, 54), Size = UDim2.fromOffset(590, 20), Parent = phone })
local phoneStatus = txt({ FontFace = Theme.Body, TextSize = 16, TextColor3 = Theme.Khaki, TextXAlignment = LEFT, Position = UDim2.fromOffset(170, 74), Size = UDim2.fromOffset(590, 20), Parent = phone })

local PHONE_TILE = { x = 148, y = 82, under = 42, banner = 24, price = 18, name = 18, nameY = 2, nameH = 22, line = 15, lineY = 22, lineH = 18, pending = 18 }
local phoneGrid = new("ScrollingFrame", {
	Position = UDim2.fromOffset(0, 98),
	Size = UDim2.fromOffset(470, 262),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 4,
	ScrollBarImageColor3 = Theme.Khaki,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollingDirection = Enum.ScrollingDirection.Y,
	Parent = phone,
}, {
	new("UIGridLayout", { CellSize = UDim2.fromOffset(PHONE_TILE.x, PHONE_TILE.y + PHONE_TILE.under), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
})
for i, it in Shop.Starters do
	tile(phoneGrid, it, "Starter", PHONE_TILE).b.LayoutOrder = i
end

local pcard = W.panel({ Position = UDim2.fromOffset(486, 98), Size = UDim2.fromOffset(274, 262), Parent = phone })
W.text({ Text = "YOU SPAWN WITH", FontFace = Theme.Body, TextSize = 15, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(14, 8), Size = UDim2.fromOffset(246, 18), Parent = pcard })
local pGun = txt({ TextSize = 26, TextXAlignment = LEFT, Position = UDim2.fromOffset(14, 26), Size = UDim2.fromOffset(246, 30), Parent = pcard })
local pVp = new("ViewportFrame", { Position = UDim2.fromOffset(14, 58), Size = UDim2.fromOffset(246, 80), BackgroundTransparency = 1, Parent = pcard })
local pSoon = W.text({ Text = "MODEL SOON", FontFace = Theme.Body, TextSize = 16, TextColor3 = Theme.Dim, Position = UDim2.fromOffset(14, 58), Size = UDim2.fromOffset(246, 80), Parent = pcard })
local pBars = {}
for i, label in { "DAMAGE", "FIRE RATE", "MAGAZINE" } do
	local y = 144 + (i - 1) * 24
	W.text({ Text = label, FontFace = Theme.Body, TextSize = 15, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(14, y), Size = UDim2.fromOffset(88, 20), Parent = pcard })
	local track = new("Frame", { Position = UDim2.fromOffset(104, y + 8), Size = UDim2.fromOffset(112, 5), BackgroundColor3 = Theme.Text, BackgroundTransparency = 0.86, BorderSizePixel = 0, Parent = pcard })
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.Khaki, BorderSizePixel = 0, Parent = track })
	local value = txt({ FontFace = Theme.Body, TextSize = 15, TextXAlignment = RIGHT, Position = UDim2.fromOffset(218, y), Size = UDim2.fromOffset(42, 20), Parent = pcard })
	pBars[i] = { fill = fill, value = value }
end
new("Frame", { Position = UDim2.fromOffset(14, 218), Size = UDim2.fromOffset(246, 1), BackgroundColor3 = Theme.Text, BackgroundTransparency = 0.85, BorderSizePixel = 0, Parent = pcard })
W.text({ Text = "KNIFE", FontFace = Theme.Body, TextSize = 15, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(14, 226), Size = UDim2.fromOffset(60, 28), Parent = pcard })
local pKnife = txt({ TextSize = 22, TextXAlignment = RIGHT, Position = UDim2.fromOffset(74, 226), Size = UDim2.fromOffset(186, 28), Parent = pcard })
table.insert(cards, { gunName = pGun, gunVp = pVp, gunSoon = pSoon, bars = pBars, knifeName = pKnife })

local function itemOf(key)
	for _, it in Shop.Starters do
		if it.Key == key then
			return it
		end
	end
end

local function drawCard(gunKey, knifeKey)
	local gi, ki = itemOf(gunKey), itemOf(knifeKey)
	local built = modelFor(gunKey) ~= nil
	local cfg = Weapons[gunKey]
	local stats = type(cfg) == "table" and cfg.Mag and {
		{ (cfg.Damage or 0) * (cfg.Pellets or 1), 250 },
		{ cfg.Rate or 0, 16 },
		{ cfg.Mag or 0, 60 },
	}
	for _, c in cards do
		c.gunName.Text = gi and gi.Name or weaponName(gunKey)
		c.gunSoon.Visible = not built
		drawIcon(c.gunVp, gunKey)
		c.gunVp.Visible = built
		for i, bar in c.bars do
			local s = stats and stats[i]
			bar.fill.Size = UDim2.fromScale(s and math.clamp(s[1] / s[2], 0.04, 1) or 0, 1)
			bar.value.Text = s and tostring(math.floor(s[1] * 10 + 0.5) / 10) or "–"
		end
		c.knifeName.Text = ki and ki.Name or "KNIFE"
		if c.knifeBlurb then
			c.knifeBlurb.Text = ki and ki.Blurb or ""
		end
	end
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
	phonePrice.Text = "$" .. commas(value)
	phonePrice.TextColor3 = priceText.TextColor3
	phoneBuy.Visible = buyBtn.Visible
	phoneBuyLabel.Text = buyLabel.Text
	phoneBuy:SetAttribute("Disabled", buyBtn:GetAttribute("Disabled"))
	phoneLeaves.Text = leavesText.Text

	startSub.Text = ("%s + %s"):format(itemOf(gun) and itemOf(gun).Name or gun, itemOf(knife) and itemOf(knife).Name or knife)
	drawCard(gun, knife)

	for _, t in tiles do
		local it = t.item
		local have = owns(it, set)
		local equipped = t.kind == "Starter" and (player:GetAttribute("Start" .. it.Slot) or Shop.Defaults[it.Slot]) == it.Key
		local inCart = t.kind == "Starter" and pending[it.Slot] == it.Key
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
	phoneStatus.Text = text
	phoneStatus.TextColor3 = statusText.TextColor3
	local stamp = os.clock()
	statusText:SetAttribute("At", stamp)
	task.delay(3, function()
		if statusText:GetAttribute("At") == stamp then
			statusText.Text = ""
			phoneStatus.Text = ""
		end
	end)
end

for _, t in tiles do
	t.b.Activated:Connect(function()
		Sfx.play("MenuClick")
		local it = t.item
		if t.kind == "Ability" then
			return say(it.Name .. " IS COMING SOON", false)
		end
		if owns(it, ownedSet()) then
			pending[it.Slot] = nil
			Net.fire("Shop", "equip", it.Slot, it.Key)
		else
			pending[it.Slot] = if pending[it.Slot] == it.Key then nil else it.Key
		end
		refresh()
	end)
end

local function buy()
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
end
buyBtn.Activated:Connect(buy)
phoneBuy.Activated:Connect(buy)

Net.on("Shop", function(e)
	busy = false
	if e.ok then
		table.clear(pending)
	end
	say(e.text or "", e.ok)
	refresh()
end)

for _, name in { "Owned", "StartGun", "StartKnife", "Money", "Level" } do
	player:GetAttributeChangedSignal(name):Connect(function()
		if page.Visible then
			refresh()
		end
	end)
end

local function leave()
	table.clear(pending)
	Menu.show(nil)
end
back.Activated:Connect(leave)
phoneBack.Activated:Connect(leave)
page:GetPropertyChangedSignal("Visible"):Connect(function()
	if page.Visible then
		refresh()
	end
end)
Menu.on("CUSTOMIZE", function()
	Menu.show(page)
end)

return page
