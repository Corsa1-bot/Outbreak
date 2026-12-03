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
local DragScroll = require(script.Parent.DragScroll)
local Notice = require(script.Parent.Notice)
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
local PICK_H = 84 + 6 + 6 + 8 -- a skin chip + outline room above and below (the 3 px stroke is not UI-scaled) + the scroll bar
local ALL_W = 170 -- the EQUIP ON ALL column right of a skin picker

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

-- ── Weapon skins (Config/Skins). Bought on the SHOP page (UI/SkinShop; user 2026-12-02: "skins will be bought in the
-- shop area not in loadout"); here each weapon gets one of the skins you own.
local SkinCfg = require(ReplicatedStorage.Shared.Config.Skins)
local Skin = require(ReplicatedStorage.Shared.Modules.Skin)
local SKIN_BY = {}
for _, sk in SkinCfg.List do
	SKIN_BY[sk.Key] = sk
end
local function skinImage(sk)
	return if sk.Texture and sk.Texture ~= 0 then "rbxassetid://" .. sk.Texture else ""
end
local function swatch(parent, sk, size: UDim2, z: number?)
	return new("ImageLabel", {
		Size = size, BackgroundColor3 = sk.Glow or sk.Accent or Theme.Ink, BorderSizePixel = 0, Image = skinImage(sk),
		ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(110, 110), ZIndex = z or 1, Parent = parent,
	})
end

-- ── Section 2b: each weapon's skin (as before: a drop-down per weapon group). Open a group, click a weapon, then pick
-- one of your skins for it (or NONE) in the row that opens under it. The weapon pictures wear their skins.
local wsBody, wsSub = section(2, "WEAPON SKINS")
wsSub.Text = "Open a group, click a weapon, then pick a skin you own for it. Skins are bought in the SHOP."
new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = wsBody })
local skinIconDone = {} -- viewport -> "weapon|skin" drawn
local function drawSkinIcon(vp: ViewportFrame, key: string)
	local want = key .. "|" .. tostring(player:GetAttribute("Skin_" .. key))
	if skinIconDone[vp] == want then
		return
	end
	vp:ClearAllChildren()
	if modelFor(key) then
		skinIconDone[vp] = want
		icon(vp, key)
		local m = vp:FindFirstChildWhichIsA("Model", true)
		if m then
			Skin.apply(m, player:GetAttribute("Skin_" .. key))
		end
	end
end
local groups = {}
local openWeapon = nil -- the weapon whose skin row is open
for gi, g in Shop.SkinGroups do
	local holder = new("Frame", { LayoutOrder = gi, Size = UDim2.fromOffset(960, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = wsBody }, {
		new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local head = new("TextButton", { LayoutOrder = 1, Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(960, 46), BackgroundColor3 = Theme.Panel, BackgroundTransparency = 0.15, BorderSizePixel = 0, Parent = holder }, {
		new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Text, Transparency = 0.88 }),
	})
	local sign = W.text({ Text = "+", TextSize = 30, TextColor3 = Theme.Khaki, Position = UDim2.fromOffset(10, 0), Size = UDim2.fromOffset(30, 46), Parent = head })
	W.text({ Text = g.Name, TextSize = 24, TextXAlignment = LEFT, Position = UDim2.fromOffset(48, 0), Size = UDim2.fromOffset(500, 46), Parent = head })
	local count = txt({ FontFace = Theme.Body, TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = RIGHT, Position = UDim2.fromOffset(400, 0), Size = UDim2.fromOffset(540, 46), Parent = head })
	local list = new("Frame", { LayoutOrder = 2, Visible = false, Size = UDim2.fromOffset(960, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = holder }, {
		new("UIGridLayout", { CellSize = UDim2.fromOffset(TILE.X, TILE.Y + 52), CellPadding = UDim2.fromOffset(GAP, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	-- the open weapon's skin choices: NONE + every owned skin, and EQUIP ON ALL on the right (user 2026-12-03: "if
	-- players wanted the skin on all guns we need that option": the open weapon's skin goes on every weapon)
	local pickRow = new("Frame", { LayoutOrder = 3, Visible = false, Size = UDim2.fromOffset(960, PICK_H), BackgroundTransparency = 1, Parent = holder })
	-- (tall enough for a whole chip plus its selected outline and the scroll bar: the chips' tops were cut off,
	-- user 2026-12-03 "skins are cut off at the top here")
	local picker = new("ScrollingFrame", {
		Size = UDim2.fromOffset(960 - ALL_W - 12, PICK_H), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Khaki, ScrollingDirection = Enum.ScrollingDirection.X,
		HorizontalScrollBarInset = Enum.ScrollBarInset.Always, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, Parent = pickRow,
	}, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Top, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingTop = UDim.new(0, 6), PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }),
	})
	DragScroll.attach(picker)
	local allBtn, allLabel = W.button({ Text = "EQUIP ON ALL", TextSize = 22, Position = UDim2.fromOffset(960 - ALL_W, 6), Size = UDim2.fromOffset(ALL_W, 50), Parent = pickRow })
	local allSub = txt({ FontFace = Theme.Body, TextSize = 15, TextColor3 = Theme.Dim, TextWrapped = true, Position = UDim2.fromOffset(960 - ALL_W, 58), Size = UDim2.fromOffset(ALL_W, 32), Parent = pickRow })
	allBtn.Activated:Connect(function()
		local cur = openWeapon and player:GetAttribute("Skin_" .. openWeapon)
		if allBtn:GetAttribute("Disabled") or not cur then
			return
		end
		Sfx.play("MenuClick")
		Net.fire("Shop", "skinAll", cur)
	end)
	local weapons = {}
	for ki, key in g.Keys do
		local b = new("TextButton", { LayoutOrder = ki, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Parent = list })
		local card = W.panel({ Size = UDim2.fromOffset(TILE.X, TILE.Y), Parent = b })
		local stroke = card:FindFirstChildOfClass("UIStroke")
		local vp = new("ViewportFrame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(TILE.X - 16, TILE.Y - 16), BackgroundTransparency = 1, Parent = card })
		W.text({ Text = weaponName(key), TextSize = 22, TextColor3 = Theme.Dim, Size = UDim2.fromScale(1, 1), Visible = modelFor(key) == nil, Parent = card })
		W.text({ Text = weaponName(key), TextSize = 20, TextXAlignment = LEFT, Position = UDim2.fromOffset(0, TILE.Y + 4), Size = UDim2.fromOffset(TILE.X, 24), Parent = b })
		local line = txt({ FontFace = Theme.Body, TextSize = 16, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(0, TILE.Y + 26), Size = UDim2.fromOffset(TILE.X, 20), Parent = b })
		weapons[key] = { vp = vp, card = card, stroke = stroke, line = line }
		b.MouseEnter:Connect(function()
			Sfx.play("MenuHover")
		end)
		b.Activated:Connect(function()
			Sfx.play("MenuClick")
			openWeapon = if openWeapon == key then nil else key
			drawSkins()
		end)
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
		drawSkins()
	end)
	groups[gi] = { g = g, list = list, pickRow = pickRow, picker = picker, allBtn = allBtn, allLabel = allLabel, allSub = allSub, weapons = weapons, count = count }
end

-- one choice chip in a picker row
local function choice(parent, order: number, sk, on: boolean, weapon: string)
	local b = new("TextButton", { LayoutOrder = order, Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(112, 84), BackgroundColor3 = if on then Theme.Khaki else Theme.Panel, BorderSizePixel = 0, Parent = parent }, {
		new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = if sk then SkinCfg.Rarities[sk.Rarity].Color else Theme.Text, Transparency = if on then 0 else 0.4, Thickness = if on then 3 else 1.5 }),
	})
	if sk then
		swatch(b, sk, UDim2.new(1, -8, 0, 52), 1).Position = UDim2.fromOffset(4, 4)
	end
	txt({ Text = if sk then sk.Name else "NONE", TextSize = 14, TextColor3 = if on then Theme.Ink else Theme.Text, Position = UDim2.fromOffset(0, if sk then 58 else 0), Size = UDim2.new(1, 0, 0, if sk then 24 else 84), TextWrapped = true, Parent = b })
	b.Activated:Connect(function()
		Sfx.play("MenuClick")
		Net.fire("Shop", "skin", weapon, if sk then sk.Key else "None")
	end)
end

drawSkins = function()
	local set = ownedSet()
	-- each weapon's skin
	for _, gr in groups do
		local skinned = 0
		local showPicker = false
		for key, w in gr.weapons do
			local on = player:GetAttribute("Skin_" .. key)
			if on then
				skinned += 1
			end
			w.line.Text = if on and SKIN_BY[on] then SKIN_BY[on].Name else "NO SKIN"
			w.line.TextColor3 = if on and SKIN_BY[on] then SkinCfg.Rarities[SKIN_BY[on].Rarity].Color else Theme.Dim
			local sel = openWeapon == key
			w.stroke.Color = if sel then GOLD else Theme.Text
			w.stroke.Thickness = if sel then 3 else 1
			w.stroke.Transparency = if sel then 0 else 0.88
			if gr.list.Visible then
				drawSkinIcon(w.vp, key)
			end
			if sel and gr.list.Visible then
				showPicker = true
			end
		end
		gr.count.Text = #gr.g.Keys .. " WEAPONS  ·  " .. skinned .. " SKINNED"
		gr.pickRow.Visible = showPicker
		if showPicker then
			for _, ch in gr.picker:GetChildren() do
				if ch:IsA("GuiObject") then
					ch:Destroy()
				end
			end
			local cur = player:GetAttribute("Skin_" .. openWeapon)
			local sk = cur and SKIN_BY[cur]
			gr.allBtn:SetAttribute("Disabled", sk == nil or nil)
			gr.allLabel.Text = "EQUIP ON ALL"
			gr.allSub.Text = if sk then sk.Name .. " on every weapon" else "Pick a skin first"
			choice(gr.picker, 0, nil, cur == nil, openWeapon)
			for i, s in SkinCfg.List do
				if set["Skin:" .. s.Key] then
					choice(gr.picker, i, s, cur == s.Key, openWeapon)
				end
			end
			if #gr.picker:GetChildren() <= 3 then -- (the layout, the padding, NONE)
				txt({ LayoutOrder = 99, Text = "NO SKINS YET: BUY THEM IN THE SHOP", FontFace = Theme.Body, TextSize = 20, TextColor3 = Theme.Dim, Size = UDim2.fromOffset(420, 84), Parent = gr.picker })
			end
		end
	end
end

-- ── Section 3: abilities (all built: user 2026-12-01 "remove coming soon on abilities") ──────────────────────
local abilityBody, abilitySub = section(3, "ABILITIES")
abilitySub.Text = "One on your ability key. Click the equipped one again to take it off."
local abilityRow = row(abilityBody)
for i, it in Shop.Abilities do
	tile(abilityRow, it, "Ability").b.LayoutOrder = i
end

-- ── Section 4: gloves (user 2026-12-03: "add a glove section to also equip the glove skin in the loadout area").
-- The pairs you own (STANDARD always), each in its skin (UI/GlovePreview), its rarity under; click one to wear it
-- (Market "wearGlove": Loadout.Gloves, saved). Bought / won in the SHOP, bundles and the battle pass.
local Market = require(ReplicatedStorage.Shared.Config.Market)
local GlovePreview = require(script.Parent.GlovePreview)
local gloveBody, gloveSub = section(4, "GLOVES")
gloveSub.Text = "The gloves you own. Click a pair to wear it. More in the SHOP."
local gloveGrid = new("Frame", { Size = UDim2.fromOffset(960, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = gloveBody }, {
	new("UIGridLayout", { CellSize = UDim2.fromOffset(TILE.X, TILE.Y + 52), CellPadding = UDim2.fromOffset(GAP, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
})
local gloveTiles, gloveList = {}, nil -- key -> tile; the owned keys they were built for
local function drawGloves(set)
	local keys = {}
	for _, g in Market.Gloves do
		if g.Credits == 0 or set["Glove:" .. g.Key] then
			table.insert(keys, g.Key)
		end
	end
	local list = table.concat(keys, ",")
	if list ~= gloveList then
		-- (rebuilt only when what you own changes: each tile is a glove model)
		gloveList = list
		for _, t in gloveTiles do
			t.b:Destroy()
		end
		table.clear(gloveTiles)
		for i, key in keys do
			local g = Market.GloveByKey[key]
			local rar = SkinCfg.Rarities[g.Rarity or ""]
			local b = new("TextButton", { LayoutOrder = i, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Parent = gloveGrid })
			local c = W.panel({ Size = UDim2.fromOffset(TILE.X, TILE.Y), Parent = b })
			local vp = new("ViewportFrame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(TILE.X - 16, TILE.Y - 16), BackgroundTransparency = 1, Parent = c })
			GlovePreview.show(vp, g, 0.12)
			if rar then
				new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = rar.Color, BorderSizePixel = 0, Parent = c })
			end
			local tagBg = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(72, 20), BackgroundColor3 = Theme.Red, BorderSizePixel = 0, ZIndex = 3, Visible = false, Parent = c })
			txt({ Text = "EQUIPPED", TextSize = 15, TextColor3 = Theme.Text, Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = tagBg })
			W.text({ Text = g.Name, TextSize = 20, TextXAlignment = LEFT, Position = UDim2.fromOffset(0, TILE.Y + 4), Size = UDim2.fromOffset(TILE.X, 24), Parent = b })
			local line = txt({ FontFace = Theme.Body, TextSize = 16, TextColor3 = if rar then rar.Color else Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(0, TILE.Y + 26), Size = UDim2.fromOffset(TILE.X, 20), Parent = b })
			gloveTiles[key] = { b = b, card = c, stroke = c:FindFirstChildOfClass("UIStroke"), tagBg = tagBg, line = line, rar = rar }
			b.MouseEnter:Connect(function()
				Sfx.play("MenuHover")
				TweenService:Create(c, Theme.Quick, { BackgroundTransparency = 0 }):Play()
			end)
			b.MouseLeave:Connect(function()
				TweenService:Create(c, Theme.Quick, { BackgroundTransparency = 0.15 }):Play()
			end)
			b.Activated:Connect(function()
				Sfx.play("MenuClick")
				if (player:GetAttribute("Gloves") or Market.DefaultGlove) ~= key then
					Net.fire("Market", "wearGlove", key)
				end
			end)
		end
	end
	local wearing = player:GetAttribute("Gloves") or Market.DefaultGlove
	for key, t in gloveTiles do
		local on = key == wearing
		t.card.BackgroundColor3 = if on then Theme.Khaki else Theme.Panel
		t.tagBg.Visible = on
		t.line.Text = if on then "EQUIPPED" elseif t.rar then t.rar.Name else "BASIC"
		t.line.TextColor3 = if on then Theme.Khaki elseif t.rar then t.rar.Color else Theme.Dim
	end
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
	drawGloves(set)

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
	if e.ok and not e.toast then -- (an EQUIP ON ALL reply leaves the cart alone)
		table.clear(pending)
	end
	say(e.text or "", e.ok)
	if e.toast then
		Notice.toast(e.text or "", not e.ok)
	end
	refresh()
end)

player.AttributeChanged:Connect(function(attr)
	if page.Visible and (attr:sub(1, 5) == "Skin_" or attr == "Credits") then
		refresh()
	end
end)
for _, name in { "Owned", "StartGun", "StartKnife", "StartAbility", "Money", "Level", "Gloves" } do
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
