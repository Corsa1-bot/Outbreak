-- SHOP page (main menu). 2026-12-10 redesign (user: the old one "feels too complicated and not eye grabbing enough";
-- layout from their reference, in DAWN's fonts + colours): a row of tabs across the top (Config/Market Tabs, each a
-- square icon + a label, the open one underlined in gold), under it one scrolling page per tab (gold scroll bar).
-- FEATURED = every bundle as its own big card (Config/Market Featured: Hero / Wide / Half cards, plus the free reward
-- card): a backdrop picture slot (Bundles[i].Image; "" = a placeholder in the bundle's colour with the gun wearing its
-- skins), the name huge top-left, what's inside as dark strips on the right, SALE x% (worked out from Was vs Credits)
-- over the old price struck through, a slanted green BUY button (UI/Slant) and a slanted gold GIFT button left of it.
-- GIFT opens a player picker; picking someone asks the server, which opens Roblox's purchase prompt for that bundle's
-- gift product and gives the bundle to them in ProcessReceipt (Services/Market). Clicking a card opens the bundle room
-- (UI/BundleRoom); clicking a strip puts that item on the card's gun.
-- Other tabs: CRATES (odds on the card, BUY puts one in your stash, OPEN -> UI/CrateRoom), GLOVES, XP + PASS (Robux),
-- CREDITS (Robux packs). Skins are never bought directly (Config/Market). Purchases: Net "Market" (Services/Market);
-- the reply's text shows under the title.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local W = require(script.Parent.Widgets)
local commas = require(script.Parent.Commas)
local Menu = require(script.Parent.Menu)
local icon = require(script.Parent.WeaponIcon)
local BundleRoom = require(script.Parent.BundleRoom)
local CrateRoom = require(script.Parent.CrateRoom)
local Slant = require(script.Parent.Slant)
local Icons = require(script.Parent.ShopIcons)
local Notice = require(script.Parent.Notice)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Net = require(script.Parent.Parent.Net)
local Market = require(ReplicatedStorage.Shared.Config.Market)
local SkinCfg = require(ReplicatedStorage.Shared.Config.Skins)
local Skin = require(ReplicatedStorage.Shared.Modules.Skin)
local GlovePreview = require(script.Parent.GlovePreview)

local player = Players.LocalPlayer
local LEFT = Enum.TextXAlignment.Left
local RIGHT = Enum.TextXAlignment.Right
local rgb = Color3.fromRGB
local CREDIT = Icons.CREDIT
local SHOWCASE = "Brigand" -- the gun the cards show the bundle skins on (user: "use the brigand model")
local GREEN, GREEN2 = rgb(132, 236, 78), rgb(52, 160, 40) -- BUY
local GOLD, GOLD2 = Theme.Money, rgb(238, 136, 28) -- GIFT, the tab underline, SALE, the scroll bar
local GREY, GREY2 = rgb(78, 79, 84), rgb(54, 55, 60) -- owned / can't afford
local CARD_BG = rgb(16, 17, 20)
local INNER, GAP = 1716, 14 -- the scroll page's inner width, the gap between cards
local PAUSE = 6 -- seconds a clicked item stays on a card's gun before its skins take turns again

local SKIN = {}
for _, s in SkinCfg.List do
	SKIN[s.Key] = s
end

local page, content, back = W.page(Menu.root, "SHOP")

local function txt(props)
	props.Text = props.Text or ""
	return W.text(props)
end

-- big white text with a dark drop shadow (the card names, the free card's title)
local function shadowed(props)
	local shadow = table.clone(props)
	shadow.TextColor3 = Theme.Ink
	shadow.TextTransparency = 0.3
	shadow.Position = props.Position + UDim2.fromOffset(3, 4)
	shadow.Name = "Shadow"
	local s = txt(shadow)
	local t = txt(props)
	t:GetPropertyChangedSignal("Text"):Connect(function()
		s.Text = t.Text
	end)
	return t
end

local function ownedSet(who)
	local set = {}
	for key in string.gmatch((who or player):GetAttribute("Owned") or "", "[^,]+") do
		set[key] = true
	end
	return set
end

local function timeLeft(untilT: number): string
	local s = math.max(0, untilT - os.time())
	local d, h, m = s // 86400, (s % 86400) // 3600, (s % 3600) // 60
	return if d > 0 then d .. "D " .. h .. "H" elseif h > 0 then h .. "H " .. m .. "M" else m .. "M"
end

-- "Skin:Key" / "Glove:Key" -> name, kind, rarity ({ Name, Color } | nil)
local function itemInfo(item: string)
	local kind, key = string.match(item, "^(%a+):(.+)$")
	if kind == "Skin" and SKIN[key] then
		return SKIN[key].Name, "SKIN", SkinCfg.Rarities[SKIN[key].Rarity]
	elseif kind == "Glove" and Market.GloveByKey[key] then
		local g = Market.GloveByKey[key]
		return g.Name, "GLOVES", SkinCfg.Rarities[g.Rarity or ""]
	end
	return item, "", nil
end

local function ownsAll(b, set): boolean
	for _, item in b.Items do
		if not set[item] then
			return false
		end
	end
	return true
end

-- wallet + status
local creditsText = txt({ TextSize = 54, TextColor3 = CREDIT, TextXAlignment = RIGHT, Position = UDim2.fromOffset(1130, 60), Size = UDim2.fromOffset(500, 62), Parent = content })
local getCredits = W.button({ Text = "+ CREDITS", TextSize = 22, Position = UDim2.fromOffset(1650, 66), Size = UDim2.fromOffset(180, 50), Parent = content })
local statusText = txt({ FontFace = Theme.Body, TextSize = 24, TextColor3 = Theme.Khaki, TextXAlignment = LEFT, Position = UDim2.fromOffset(330, 130), Size = UDim2.fromOffset(1000, 30), Parent = content })
local function status(text: string, bad: boolean?)
	statusText.Text = text
	statusText.TextColor3 = if bad then Theme.Alert else Theme.Khaki
end

-- the bundle skins' textures are fetched up front, so a card's gun swaps skins at once instead of loading each one for a
-- few seconds the first time it comes round (user 2026-12-02). The last background job (Client/Preload): the arms,
-- equipped guns, sounds and HUD come first.
require(script.Parent.Parent.Preload).later("skins", function()
	local list, seen = {}, {}
	for _, b in Market.Bundles do
		for _, item in b.Items do
			local k = string.match(item, "^Skin:(.+)$")
			local sk = k and SKIN[k]
			if sk and sk.Texture and sk.Texture ~= 0 and not seen[sk.Texture] then
				seen[sk.Texture] = true
				table.insert(list, "rbxassetid://" .. sk.Texture)
			end
		end
	end
	table.insert(list, "rbxassetid://98551930641826") -- Skin's sheen layer
	pcall(function()
		game:GetService("ContentProvider"):PreloadAsync(list)
	end)
	-- downloaded is not drawn: a ViewportFrame still shows a texture blank until it has drawn it once. A 2 px viewport on
	-- the menu root (always on screen in the menu) draws a tile of every one, so the first swap is already instant.
	local warm = new("ViewportFrame", { Name = "SkinWarm", Size = UDim2.fromOffset(2, 2), Position = UDim2.new(1, -2, 1, -2), BackgroundTransparency = 1, ZIndex = 0, Parent = Menu.root })
	local cam = Instance.new("Camera")
	cam.FieldOfView = 70
	cam.CFrame = CFrame.new()
	cam.Parent = warm
	warm.CurrentCamera = cam
	local cols = math.ceil(math.sqrt(#list))
	for i, id in list do
		local x, y = (i - 1) % cols, (i - 1) // cols
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = Vector3.new(1, 1, 0.2)
		p.CFrame = CFrame.new((x - cols / 2) * 1.1, (y - cols / 2) * 1.1, -cols * 2)
		local t = Instance.new("Texture")
		t.Texture = id
		t.Face = Enum.NormalId.Back
		t.Parent = p
		p.Parent = warm
	end
end, 9)

-- a ViewportFrame with the showcase gun wearing skin `key` (lit, not the flat WeaponIcon silhouette)
local function gunView(parent, pos: UDim2, size: UDim2, key: string?)
	local vp = new("ViewportFrame", { Position = pos, Size = size, BackgroundTransparency = 1, ZIndex = 3, Parent = parent })
	icon(vp, SHOWCASE)
	vp.Ambient = rgb(150, 150, 150)
	vp.LightColor = rgb(255, 255, 255)
	vp.LightDirection = Vector3.new(-0.4, -1, -0.6)
	local model = vp:FindFirstChildWhichIsA("Model")
	if model and key then
		Skin.apply(model, key)
	end
	return vp, model
end

-- ── tabs (Config/Market Tabs)
local TAB_Y, TAB_H = 196, 72
local BODY_Y = TAB_Y + TAB_H + 14
local tabW = (1740 - GAP * (#Market.Tabs - 1)) / #Market.Tabs
local tab = Market.Tabs[1].Key
local tabs, bodies = {}, {}
local draw

local function tabIcon(t, holder)
	if t.Icon and t.Icon ~= "" then
		new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = t.Icon, ScaleType = Enum.ScaleType.Crop, Parent = holder })
		return
	end
	-- placeholders until the user's own icons: the featured gun, a crate, a glove, 2x, a Credit
	if t.Key == "FEATURED" then
		local first = Market.Bundles[1]
		local k = first and string.match(first.Items[1] or "", "^Skin:(.+)$")
		local vp = gunView(holder, UDim2.fromOffset(-4, 0), UDim2.fromOffset(64, 56), k)
		vp.ZIndex = 1
	elseif t.Key == "CRATES" then
		Icons.crate(40, (Market.Crates[1] and Market.Crates[1].Color) or Theme.Khaki, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Parent = holder })
	elseif t.Key == "GLOVES" then
		local vp = new("ViewportFrame", { Size = UDim2.fromOffset(56, 56), BackgroundTransparency = 1, Parent = holder })
		GlovePreview.show(vp, Market.GloveByKey.Gilded or Market.Gloves[1], 0.08)
	elseif t.Key == "BOOSTS" then
		txt({ Text = "2x", TextSize = 34, TextColor3 = GOLD, Size = UDim2.fromScale(1, 1), Parent = holder })
	elseif t.Key == "CREDITS" then
		Icons.coin(38, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Parent = holder })
	end
end

for i, t in Market.Tabs do
	local x = 90 + (i - 1) * (tabW + GAP)
	local b = new("TextButton", {
		Name = "Tab" .. t.Key, Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(x, TAB_Y), Size = UDim2.fromOffset(tabW, TAB_H),
		BackgroundColor3 = rgb(30, 31, 35), BackgroundTransparency = 0.05, BorderSizePixel = 0, Parent = content,
	}, {
		new("UICorner", { CornerRadius = UDim.new(0, 6) }),
	})
	local stroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Text, Transparency = 0.9, Parent = b })
	local holder = new("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(56, 56), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.2, BorderSizePixel = 0, ClipsDescendants = true, Parent = b }, {
		new("UICorner", { CornerRadius = UDim.new(0, 4) }),
	})
	tabIcon(t, holder)
	local label = txt({ Text = t.Name, TextSize = 30, TextXAlignment = LEFT, Position = UDim2.fromOffset(78, 0), Size = UDim2.new(1, -86, 1, -4), Parent = b })
	local bar = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -4), Size = UDim2.new(1, -16, 0, 6), BackgroundColor3 = GOLD, BorderSizePixel = 0, Visible = false, Parent = b })
	tabs[t.Key] = { b = b, label = label, bar = bar, stroke = stroke }
	b.MouseEnter:Connect(function()
		Sfx.play("MenuHover")
		if tab ~= t.Key then
			b.BackgroundColor3 = rgb(38, 39, 44)
		end
	end)
	b.MouseLeave:Connect(function()
		b.BackgroundColor3 = if tab == t.Key then rgb(44, 45, 51) else rgb(30, 31, 35)
	end)
	b.Activated:Connect(function()
		Sfx.play("MenuClick")
		tab = t.Key
		draw()
	end)
end

-- one scrolling page per tab, a thin gold scroll bar on the right
local function body(key: string, wraps: boolean)
	local sf = new("ScrollingFrame", {
		Name = "Body" .. key, Position = UDim2.fromOffset(90, BODY_Y), Size = UDim2.fromOffset(1740, 940 - BODY_Y), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 6, ScrollBarImageColor3 = GOLD, ScrollingDirection = Enum.ScrollingDirection.Y,
		VerticalScrollBarInset = Enum.ScrollBarInset.Always, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false, Parent = content,
	}, {
		new("UIListLayout", {
			FillDirection = if wraps then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
			Wraps = wraps, Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		-- (room for the cards' outlines, which a scroll frame clips)
		new("UIPadding", { PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 12) }),
	})
	bodies[key] = sf
	return sf
end

-- ── FEATURED: big bundle cards
local SIZES = { Hero = Vector2.new(INNER, 360), Wide = Vector2.new(1136, 340), Side = Vector2.new(INNER - 1136 - GAP, 340), Half = Vector2.new((INNER - GAP) / 2, 320) }
local STYLE = {
	Hero = { name = 80, pad = 34, strip = 40, stripW = 340, btn = Vector2.new(330, 72), gift = 104 },
	Wide = { name = 64, pad = 28, strip = 38, stripW = 300, btn = Vector2.new(296, 66), gift = 96 },
	Half = { name = 58, pad = 26, strip = 36, stripW = 284, btn = Vector2.new(276, 62), gift = 92 },
}
STYLE.Side = STYLE.Half

-- the card's background: the bundle's picture, or a placeholder in its colour until the user makes one. Shades on top
-- either way keep the name, the strips and the price readable.
local function backdrop(card, color: Color3, image: string?, size: Vector2)
	local cg = new("CanvasGroup", { Name = "Backdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = CARD_BG, BorderSizePixel = 0, ZIndex = 1, Parent = card })
	if image and image ~= "" then
		new("ImageLabel", { Name = "Picture", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = image, ScaleType = Enum.ScaleType.Crop, Parent = cg })
	else
		-- placeholder: the colour glowing in the middle, a spotlight pool under the art, diagonal light shafts
		new("Frame", { Name = "Wash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BorderSizePixel = 0, Parent = cg }, {
			new("UIGradient", { Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.88), NumberSequenceKeypoint.new(0.45, 0.5), NumberSequenceKeypoint.new(0.8, 0.82), NumberSequenceKeypoint.new(1, 0.92),
			}) }),
		})
		new("Frame", { Name = "Pool", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.45, 0.86), Size = UDim2.new(0.5, 0, 0, size.Y * 0.4), BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.2), BackgroundTransparency = 0.78, BorderSizePixel = 0, Parent = cg }, {
			new("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0, 1) }),
		})
		for i, x in { 0.18, 0.31, 0.52, 0.66, 0.8 } do
			new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.5), Size = UDim2.new(0, 30 + (i % 3) * 36, 2.2, 0), Rotation = 24,
				BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.94, BorderSizePixel = 0, Parent = cg,
			})
		end
	end
	-- shades: behind the name (left), the strips + price (right), along the bottom
	new("Frame", { Name = "ShadeL", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = cg }, {
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.3, 1), NumberSequenceKeypoint.new(1, 1) }) }),
	})
	new("Frame", { Name = "ShadeR", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = cg }, {
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(1, 0.4) }) }),
	})
	new("Frame", { Name = "ShadeB", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = cg }, {
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(1, 0.35) }) }),
	})
	new("Frame", { Name = "Accent", Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = color, BorderSizePixel = 0, Parent = cg })
	return cg
end

-- the struck-through old price + SALE % row, right-aligned to x (returns the row, its labels)
local function saleRow(parent, right: number, y: number, h: number)
	local row = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(right, y), Size = UDim2.fromOffset(600, h), BackgroundTransparency = 1, ZIndex = 4, Parent = parent }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local sale = txt({ LayoutOrder = 1, TextSize = h * 0.92, TextColor3 = GOLD, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, h), ZIndex = 4, Parent = row })
	new("UIStroke", { Color = Theme.Ink, Transparency = 0.4, Thickness = 1.5, Parent = sale })
	Icons.coin(math.floor(h * 0.56), { LayoutOrder = 2, ZIndex = 4, Parent = row })
	local was = txt({ LayoutOrder = 3, TextSize = h * 0.72, TextColor3 = rgb(206, 202, 192), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, h), ZIndex = 4, Parent = row })
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.new(1, 8, 0, 3), Rotation = -10, BackgroundColor3 = Theme.Alert, BorderSizePixel = 0, ZIndex = 5, Parent = was })
	return row, sale, was
end

local cards = {} -- bundle key -> card record (draw + the gun turns)
local cardRows = {} -- bundle key -> its row's y on the FEATURED page (SEE BUNDLE scrolls there)
local giftFor -- (the picker, below)
local openPicker, askConfirm

local function bundleCard(parent, b, kind: string, order: number)
	local size, st = SIZES[kind], STYLE[kind]
	local w, h = size.X, size.Y
	local card = new("TextButton", {
		Name = "Bundle" .. b.Key, Text = "", AutoButtonColor = false, LayoutOrder = order, Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = CARD_BG, BorderSizePixel = 0, ClipsDescendants = true, Parent = parent,
	})
	local stroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = b.Color, Transparency = 0.7, Thickness = 2, Parent = card })
	local picture = b.Image and b.Image ~= ""
	backdrop(card, b.Color, b.Image, size)

	-- the art: the showcase gun wearing the bundle's skins (hidden over a picture unless ShowGun)
	local skins = {}
	for _, item in b.Items do
		local k = string.match(item, "^Skin:(.+)$")
		if k then
			table.insert(skins, k)
		end
	end
	local stripX = w - st.pad - st.stripW
	local vpPos = if kind == "Hero" then UDim2.fromOffset(w * 0.2, 8) else UDim2.fromOffset(16, 86)
	local vpSize = if kind == "Hero" then UDim2.fromOffset(stripX - w * 0.2 - 10, h - 16) else UDim2.fromOffset(stripX - 30, h - 96)
	local vp, model = gunView(card, vpPos, vpSize, skins[1])
	local gloveVp = new("ViewportFrame", { Position = vpPos, Size = vpSize, BackgroundTransparency = 1, Visible = false, ZIndex = 3, Parent = card })
	vp.Visible = not picture or b.ShowGun == true

	-- the name, huge, top-left; the small line under it
	shadowed({ Text = b.Name, TextSize = st.name, TextXAlignment = LEFT, Position = UDim2.fromOffset(st.pad, st.pad * 0.5), Size = UDim2.fromOffset(w * 0.6, st.name * 1.1), ZIndex = 4, Parent = card })
	local tag = shadowed({ TextSize = math.floor(st.name * 0.3), TextXAlignment = LEFT, Position = UDim2.fromOffset(st.pad + 3, st.pad * 0.5 + st.name * 1.08), Size = UDim2.fromOffset(w * 0.6, st.name * 0.36), ZIndex = 4, Parent = card })

	-- price area, bottom right: SALE x% + the old price, the BUY button, GIFT left of it
	local bw, bh = st.btn.X, st.btn.Y
	local slant = math.floor(bh * 0.3)
	local buyX, buyY = w - st.pad - bw, h - st.pad * 0.8 - bh
	local saleH = math.floor(bh * 0.5)
	local sale, saleLabel, wasLabel = saleRow(card, w - st.pad, buyY - saleH - 8, saleH)
	local buy, buyContent, buyColour = Slant.button({ Name = "Buy", Position = UDim2.fromOffset(buyX, buyY), Size = UDim2.fromOffset(bw, bh), Color = GREEN, Color2 = GREEN2, Slant = slant, Stripes = 3, ZIndex = 5, Parent = card })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = buyContent })
	local buyCoin = Icons.coin(math.floor(bh * 0.52), { LayoutOrder = 1, ZIndex = 7, Parent = buyContent })
	local buyText = txt({ LayoutOrder = 2, TextSize = math.floor(bh * 0.6), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, bh), ZIndex = 7, Parent = buyContent })
	new("UIStroke", { Color = Theme.Ink, Transparency = 0.55, Thickness = 1.5, Parent = buyText })
	local gw = st.gift
	local gift, giftContent = Slant.button({ Name = "Gift", Position = UDim2.fromOffset(buyX - gw + slant - 6, buyY), Size = UDim2.fromOffset(gw, bh), Color = GOLD, Color2 = GOLD2, Slant = slant, ZIndex = 5, Parent = card })
	Icons.gift(math.floor(bh * 0.6), GOLD:Lerp(GOLD2, 0.5), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 7, Parent = giftContent })

	-- what's inside: dark strips stacked up from the price, one item each (a rarity tick + name + kind)
	local stripH = st.strip
	local strips = {}
	local top = buyY - saleH - 14 - #b.Items * (stripH + 5)
	for i, item in b.Items do
		local name, kindT, rar = itemInfo(item)
		local s = new("TextButton", {
			Name = "Item" .. i, Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(stripX, top + (i - 1) * (stripH + 5)), Size = UDim2.fromOffset(st.stripW, stripH),
			BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = 4, Parent = card,
		})
		new("Frame", { Size = UDim2.new(0, 5, 1, 0), BackgroundColor3 = if rar then rar.Color else Theme.Khaki, BorderSizePixel = 0, ZIndex = 4, Parent = s })
		txt({ Text = name .. " " .. kindT, TextSize = math.floor(stripH * 0.52), TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -110, 1, 0), ZIndex = 4, Parent = s })
		if rar then
			txt({ Text = rar.Name, FontFace = Theme.Body, TextSize = math.floor(stripH * 0.36), TextColor3 = rar.Color, TextXAlignment = RIGHT, Position = UDim2.new(1, -100, 0, 0), Size = UDim2.new(0, 88, 1, 0), ZIndex = 4, Parent = s })
		end
		strips[item] = s
	end

	local rec = {
		b = b, kind = kind, card = card, stroke = stroke, vp = vp, gloveVp = gloveVp, model = model, base = model and model:GetPivot() or CFrame.identity,
		skins = skins, idx = 1, at = 2.6 + order * 0.7, t = order, tag = tag, sale = sale, saleLabel = saleLabel, wasLabel = wasLabel,
		buy = buy, buyCoin = buyCoin, buyText = buyText, buyColour = buyColour, gift = gift, strips = strips, picture = picture,
	}
	cards[b.Key] = rec

	-- an item clicked: on the gun at once (or the glove), the turns paused for PAUSE s
	local function show(item: string)
		local kindI, key = string.match(item, "^(%a+):(.+)$")
		if picture and b.ShowGun ~= true then
			return
		end
		if kindI == "Skin" and model then
			vp.Visible, gloveVp.Visible = true, false
			Skin.apply(model, key)
			rec.idx = table.find(skins, key) or rec.idx
		elseif kindI == "Glove" and Market.GloveByKey[key] then
			rec.glove = GlovePreview.show(gloveVp, Market.GloveByKey[key], 0.22)
			rec.gloveBase = rec.glove and rec.glove:GetPivot() or CFrame.identity
			vp.Visible, gloveVp.Visible = false, true
		end
		rec.at = PAUSE
		for it, s in strips do
			s.BackgroundTransparency = if it == item then 0.05 else 0.3
		end
	end
	rec.show = show
	for item, s in strips do
		s.MouseEnter:Connect(function()
			Sfx.play("MenuHover")
		end)
		s.Activated:Connect(function()
			Sfx.play("MenuClick")
			show(item)
		end)
	end
	card.MouseEnter:Connect(function()
		TweenService:Create(stroke, Theme.Quick, { Transparency = 0.1 }):Play()
	end)
	card.MouseLeave:Connect(function()
		TweenService:Create(stroke, Theme.Quick, { Transparency = 0.7 }):Play()
	end)
	card.Activated:Connect(function()
		Sfx.play("MenuClick")
		BundleRoom.open(b)
	end)
	buy.Activated:Connect(function()
		if ownsAll(b, ownedSet()) then
			return
		end
		if buy:GetAttribute("Disabled") then
			status("NOT ENOUGH CREDITS  ·  GET MORE ON THE CREDITS TAB", true)
			return
		end
		Sfx.play("MenuClick")
		askConfirm(b, true)
	end)
	gift.Activated:Connect(function()
		Sfx.play("MenuClick")
		openPicker(b)
	end)
	return card
end

-- the free reward (Config/Market Free): centred title, what you get, a CLAIM bar along the bottom
local free
local function freeCard(parent, kind: string, order: number)
	local size = SIZES[kind]
	local w, h = size.X, size.Y
	local f = Market.Free
	local card = new("Frame", { Name = "Free", LayoutOrder = order, Size = UDim2.fromOffset(w, h), BackgroundColor3 = CARD_BG, BorderSizePixel = 0, ClipsDescendants = true, Parent = parent })
	new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = GOLD, Transparency = 0.6, Thickness = 2, Parent = card })
	backdrop(card, CREDIT, f.Image, size)
	shadowed({ Text = f.Name, TextSize = 56, Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 62), ZIndex = 4, Parent = card })
	local kindF, n = string.match(f.Item, "^(%a+):(.+)$")
	local what = if kindF == "Credits" then "+" .. n .. " CREDITS" elseif kindF == "Money" then "+$" .. n elseif kindF == "Boost" then n .. " MIN 2x XP" else f.Item
	shadowed({ Text = what, TextSize = 24, Position = UDim2.fromOffset(0, 84), Size = UDim2.new(1, 0, 0, 28), ZIndex = 4, Parent = card })
	if not (f.Image and f.Image ~= "") then
		-- placeholder art: a small pile of Credits
		for i, p in { { -46, 14, 58 }, { 40, 18, 54 }, { -4, -8, 74 } } do
			Icons.coin(p[3], { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, p[1], 0, 190 + p[2]), ZIndex = 3 + (if i == 3 then 1 else 0), Parent = card })
		end
	end
	local bar = new("TextButton", {
		Name = "Claim", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 62),
		BackgroundColor3 = GOLD, BorderSizePixel = 0, ZIndex = 5, Parent = card,
	}, {
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), rgb(220, 200, 170)) }),
	})
	local label = txt({ Text = "CLAIM", TextSize = 34, TextColor3 = Theme.Ink, Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = bar })
	bar.MouseEnter:Connect(function()
		Sfx.play("MenuHover")
	end)
	bar.Activated:Connect(function()
		if bar:GetAttribute("Disabled") then
			return
		end
		Sfx.play("MenuClick")
		Net.fire("Market", "free")
	end)
	free = { bar = bar, label = label }
	return card
end

-- lay the FEATURED cards into rows, left to right (a card that doesn't fit starts a new row)
local featuredBody = body("FEATURED", false)
do
	local row, used, rowH, y, n = nil, 0, 0, 2, 0
	for i, e in Market.Featured do
		local b = e.Bundle and Market.BundleByKey[e.Bundle]
		local kind = if SIZES[e.Card] then e.Card else "Half"
		if not b and not e.Free then
			continue
		end
		local wNeed = SIZES[kind].X
		if not row or used + (if used > 0 then GAP else 0) + wNeed > INNER + 1 then
			if row then
				y += rowH + GAP
			end
			n += 1
			row = new("Frame", { Name = "Row" .. n, LayoutOrder = n, Size = UDim2.fromOffset(INNER, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = featuredBody }, {
				new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			used, rowH = 0, 0
		end
		used += (if used > 0 then GAP else 0) + wNeed
		rowH = math.max(rowH, SIZES[kind].Y)
		if e.Free then
			freeCard(row, kind, i)
		else
			bundleCard(row, b, kind, i)
			cardRows[b.Key] = y
		end
	end
end

-- ── the other tabs: cards that wrap into rows
local function card(parent, order, w)
	return W.panel({ LayoutOrder = order, Size = UDim2.fromOffset(w, 214), Parent = parent })
end

-- a green slanted price button with an icon (Credits coin / Robux) and a number
local function priceButton(parent, pos: UDim2, size: Vector2, robux: boolean)
	local b, c, colour = Slant.button({ Position = pos, Size = UDim2.fromOffset(size.X, size.Y), Color = GREEN, Color2 = GREEN2, Slant = math.floor(size.Y * 0.3), Stripes = 3, Parent = parent })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = c })
	local ic = if robux then Icons.robux(math.floor(size.Y * 0.5), nil, { LayoutOrder = 1, ZIndex = 3, Parent = c }) else Icons.coin(math.floor(size.Y * 0.5), { LayoutOrder = 1, ZIndex = 3, Parent = c })
	local label = txt({ LayoutOrder = 2, TextSize = math.floor(size.Y * 0.56), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, size.Y), ZIndex = 3, Parent = c })
	new("UIStroke", { Color = Theme.Ink, Transparency = 0.55, Thickness = 1.5, Parent = label })
	return b, label, colour, ic
end

-- a price button's look: green to buy, grey when owned / can't afford (text = what it says)
local function priceLook(colour, ic, label, text: string, on: boolean, showIcon: boolean)
	colour(if on then GREEN else GREY, if on then GREEN2 else GREY2)
	label.Text = text
	ic.Visible = showIcon
end

-- the CONFIRM popup + the gift picker: a layer over the whole page (the dim behind, the popup in a fitted 1920x1080
-- frame on top; before, the dim sat over the popup too and the whole screen went dark)
local function overlay(name: string)
	local layer = new("Frame", { Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 50, Parent = page })
	new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 1, Parent = layer })
	local fitBox = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1920, 1080), BackgroundTransparency = 1, ZIndex = 2, Parent = layer })
	require(script.Parent.Scale)(fitBox)
	return layer, fitBox
end

local confirmLayer, confirmBox = overlay("ConfirmLayer")
local confirm = W.panel({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(640, 300), BackgroundColor3 = rgb(30, 31, 35), BackgroundTransparency = 0, Parent = confirmBox })
local confirmBar = new("Frame", { Size = UDim2.new(1, 0, 0, 6), BorderSizePixel = 0, Parent = confirm })
local confirmTitle = txt({ TextSize = 44, Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 52), Parent = confirm })
local confirmLine = txt({ FontFace = Theme.Body, TextSize = 24, TextColor3 = Theme.Dim, Position = UDim2.fromOffset(0, 100), Size = UDim2.new(1, 0, 0, 60), TextWrapped = true, Parent = confirm })
local yes = W.button({ Text = "CONFIRM", Primary = true, TextSize = 28, Position = UDim2.fromOffset(40, 196), Size = UDim2.fromOffset(270, 60), Parent = confirm })
local no = W.button({ Text = "CANCEL", TextSize = 28, Position = UDim2.fromOffset(330, 196), Size = UDim2.fromOffset(270, 60), Parent = confirm })
local confirming
-- c = a crate, or a bundle (bundle = true)
askConfirm = function(c, bundle: boolean?)
	confirming = { c = c, bundle = bundle }
	confirmBar.BackgroundColor3 = c.Color
	confirmTitle.Text = "BUY " .. c.Name .. (if bundle then " BUNDLE?" else "?")
	confirmLine.Text = if bundle
		then commas(c.Credits) .. " Credits for all " .. #c.Items .. " items. You have " .. commas(player:GetAttribute("Credits") or 0) .. "."
		else commas(c.Credits) .. " Credits. It goes in your crates: open it any time. You have " .. commas(player:GetAttribute("Credits") or 0) .. "."
	confirmLayer.Visible = true
end
yes.Activated:Connect(function()
	if confirming then
		Sfx.play("MenuClick")
		Net.fire("Market", if confirming.bundle then "bundle" else "buyCrate", confirming.c.Key)
	end
	confirming = nil
	confirmLayer.Visible = false
end)
no.Activated:Connect(function()
	Sfx.play("MenuHover")
	confirming = nil
	confirmLayer.Visible = false
end)

-- ── the gift picker: every other player in this server (Studio: workspace attr DevGiftSelf = true lists you too)
local pickLayer, pickBox = overlay("GiftLayer")
local pick = W.panel({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(720, 600), BackgroundColor3 = rgb(30, 31, 35), BackgroundTransparency = 0, Parent = pickBox })
local pickBar = new("Frame", { Size = UDim2.new(1, 0, 0, 6), BorderSizePixel = 0, Parent = pick })
local pickTitle = txt({ TextSize = 44, Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 52), Parent = pick })
local pickLine = txt({ FontFace = Theme.Body, TextSize = 22, TextColor3 = Theme.Dim, Position = UDim2.fromOffset(40, 84), Size = UDim2.new(1, -80, 0, 56), TextWrapped = true, Parent = pick })
local pickList = new("ScrollingFrame", {
	Position = UDim2.fromOffset(40, 152), Size = UDim2.fromOffset(640, 330), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.4, BorderSizePixel = 0,
	ScrollBarThickness = 5, ScrollBarImageColor3 = GOLD, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = pick,
}, {
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }),
})
local pickEmpty = txt({ FontFace = Theme.Body, TextSize = 24, TextColor3 = Theme.Dim, Text = "No one else is in this server yet.", Position = UDim2.fromOffset(40, 290), Size = UDim2.fromOffset(640, 40), Parent = pick })
local pickCancel = W.button({ Text = "CANCEL", TextSize = 28, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 508), Size = UDim2.fromOffset(270, 60), Parent = pick })

local function devSelf(): boolean
	return RunService:IsStudio() and workspace:GetAttribute("DevGiftSelf") == true
end

local function fillPicker()
	for _, c in pickList:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local b = giftFor
	if not b then
		return
	end
	local n = 0
	for _, p in Players:GetPlayers() do
		if p == player and not devSelf() then
			continue
		end
		n += 1
		local has = ownsAll(b, ownedSet(p))
		local row = new("TextButton", { Name = "Pick" .. p.UserId, LayoutOrder = n, Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 64), BackgroundColor3 = rgb(40, 41, 46), BorderSizePixel = 0, Parent = pickList })
		W.avatar(p.UserId, { Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(52, 52), Parent = row })
		txt({ Text = string.upper(p.DisplayName), TextSize = 26, TextXAlignment = LEFT, Position = UDim2.fromOffset(72, 6), Size = UDim2.new(1, -240, 0, 30), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
		txt({ Text = "@" .. p.Name, FontFace = Theme.Body, TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(72, 36), Size = UDim2.new(1, -240, 0, 22), Parent = row })
		txt({ Text = if has then "OWNS IT" else "GIFT  ›", TextSize = 24, TextColor3 = if has then Theme.Dim else GOLD, TextXAlignment = RIGHT, Position = UDim2.new(1, -160, 0, 0), Size = UDim2.new(0, 144, 1, 0), Parent = row })
		row.MouseEnter:Connect(function()
			Sfx.play("MenuHover")
			row.BackgroundColor3 = rgb(52, 53, 58)
		end)
		row.MouseLeave:Connect(function()
			row.BackgroundColor3 = rgb(40, 41, 46)
		end)
		row.Activated:Connect(function()
			if has then
				status(string.upper(p.DisplayName) .. " ALREADY OWNS " .. b.Name, true)
				return
			end
			Sfx.play("MenuClick")
			pickLayer.Visible = false
			status("GIFTING " .. b.Name .. " TO " .. string.upper(p.DisplayName) .. "  ·  CONFIRM IN THE ROBLOX PROMPT")
			Net.fire("Market", "gift", { bundle = b.Key, to = p.UserId })
		end)
	end
	pickEmpty.Visible = n == 0
end

openPicker = function(b)
	giftFor = b
	pickBar.BackgroundColor3 = b.Color
	pickTitle.Text = "GIFT THE " .. b.Name .. " BUNDLE"
	pickLine.Text = "Pick a player in this server. They get all " .. #b.Items .. " items; Roblox asks you to confirm R$ " .. b.Gift.Robux .. "."
	fillPicker()
	pickLayer.Visible = true
end
pickCancel.Activated:Connect(function()
	Sfx.play("MenuHover")
	pickLayer.Visible = false
end)
for _, sig in { Players.PlayerAdded, Players.PlayerRemoving } do
	sig:Connect(function()
		if pickLayer.Visible then
			task.defer(fillPicker)
		end
	end)
end

local function crateCount(key)
	for k, n in string.gmatch(player:GetAttribute("Crates") or "", "(%w+)=(%d+)") do
		if k == key then
			return tonumber(n)
		end
	end
	return 0
end

-- CRATES: name, price, the odds (a Roblox rule for paid random items), OPEN (xN) + BUY
local crateList = body("CRATES", true)
local crateButtons = {}
for i, c in Market.Crates do
	local f = card(crateList, i, 620)
	new("Frame", { Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = c.Color, BorderSizePixel = 0, Parent = f })
	Icons.crate(56, c.Color, { Position = UDim2.fromOffset(536, 14), Parent = f })
	txt({ Text = c.Name, TextSize = 40, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, 16), Size = UDim2.fromOffset(400, 46), Parent = f })
	local parts = {}
	for _, o in c.Odds do
		local r = SkinCfg.Rarities[o[1]]
		table.insert(parts, ('<font color="#%s">%s %d%%</font>'):format(r.Color:ToHex(), r.Name, o[2]))
	end
	txt({ Text = "DROP ODDS", FontFace = Theme.Body, TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, 70), Size = UDim2.fromOffset(300, 22), Parent = f })
	local oddsRow = new("Frame", { Position = UDim2.fromOffset(24, 96), Size = UDim2.fromOffset(572, 46), BackgroundTransparency = 1, Parent = f }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 22), SortOrder = Enum.SortOrder.LayoutOrder, Wraps = true }),
	})
	for k, ptxt in parts do
		txt({ Text = ptxt, RichText = true, FontFace = Theme.Body, TextSize = 21, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 22), LayoutOrder = k, Parent = oddsRow })
	end
	-- OPEN (the crates you own) and BUY side by side; BUY asks to CONFIRM first
	local open, openL = W.button({ Text = "OPEN", Primary = true, TextSize = 26, Position = UDim2.fromOffset(24, 150), Size = UDim2.fromOffset(276, 48), Parent = f })
	local buyB, buyL, buyC, buyI = priceButton(f, UDim2.fromOffset(318, 148), Vector2.new(278, 52), false)
	crateButtons[c.Key] = { open = open, openL = openL, buy = buyB, label = buyL, colour = buyC, ic = buyI }
	open.Activated:Connect(function()
		if open:GetAttribute("Disabled") then
			status("BUY A " .. c.Name .. " FIRST", true)
			return
		end
		Sfx.play("MenuClick")
		CrateRoom.open(c)
	end)
	buyB.Activated:Connect(function()
		if buyB:GetAttribute("Disabled") then
			status("NOT ENOUGH CREDITS", true)
			return
		end
		Sfx.play("MenuClick")
		askConfirm(c)
	end)
end

-- GLOVES: swatch, name, BUY / WEAR / WORN. Bundle-only gloves come FIRST, grouped by bundle (in Config order), with a
-- BUNDLE tag in the bundle's colour; SEE BUNDLE jumps to that bundle's card with the glove on show (user 2026-12-03:
-- "display bundle only at the very start of the list ... gives players more exposure to it"). The rest follow.
local gloveList = body("GLOVES", true)
local gloveCards = {}
local BUNDLE_AT = {}
for i, bd in Market.Bundles do
	BUNDLE_AT[bd.Key] = i
end
local jumpToBundle
for gi, g in Market.Gloves do
	local bkey = Market.BundleOnly["Glove:" .. g.Key]
	local bd = bkey and Market.BundleByKey[bkey]
	local order = if bd then BUNDLE_AT[bkey] * 100 + (table.find(bd.Items, "Glove:" .. g.Key) or 0) else 10000 + gi
	local f = card(gloveList, order, 220)
	-- the glove itself in its skin, lying across the card, back of the hand up (UI/GlovePreview: same framing for all)
	local sw = new("ViewportFrame", {
		Position = UDim2.fromOffset(16, 16), Size = UDim2.fromOffset(188, 86), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.2,
		BorderSizePixel = 0, Parent = f,
	}, {
		new("UICorner", { CornerRadius = UDim.new(0, 4) }),
	})
	GlovePreview.show(sw, g, 0.16)
	local rar = SkinCfg.Rarities[g.Rarity or ""]
	if rar then
		new("Frame", { Position = UDim2.fromOffset(16, 100), Size = UDim2.fromOffset(188, 3), BackgroundColor3 = rar.Color, BorderSizePixel = 0, Parent = f })
		txt({ Text = rar.Name .. (if g.Pattern then "  ·  " .. g.Pattern else ""), FontFace = Theme.Body, TextSize = 13, TextColor3 = rar.Color, TextXAlignment = LEFT, Position = UDim2.fromOffset(22, 18), Size = UDim2.fromOffset(180, 16), Parent = f })
	end
	txt({ Text = g.Name, TextSize = 24, TextXAlignment = LEFT, Position = UDim2.fromOffset(16, 106), Size = UDim2.fromOffset(188, 30), Parent = f })
	local sub = txt({ FontFace = Theme.Body, TextSize = 17, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(16, 134), Size = UDim2.fromOffset(188, 22), Parent = f })
	if bd then
		local tagBg = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(204, 111), Size = UDim2.fromOffset(66, 20), BackgroundColor3 = bd.Color, BorderSizePixel = 0, Parent = f })
		txt({ Text = "BUNDLE", TextSize = 14, TextColor3 = Theme.Ink, Size = UDim2.fromScale(1, 1), Parent = tagBg })
	end
	local b, label = W.button({ Text = "", TextSize = 20, Position = UDim2.fromOffset(16, 162), Size = UDim2.fromOffset(188, 38), Parent = f })
	gloveCards[g.Key] = { g = g, sub = sub, b = b, label = label, bundle = bkey }
	b.Activated:Connect(function()
		local owned = g.Credits == 0 or ownedSet()["Glove:" .. g.Key]
		if bkey and not owned then
			Sfx.play("MenuClick")
			jumpToBundle(bkey, "Glove:" .. g.Key)
			return
		end
		if b:GetAttribute("Disabled") then
			return
		end
		Sfx.play("MenuClick")
		Net.fire("Market", owned and "wearGlove" or "glove", g.Key)
	end)
end

-- XP + PASS: 2x XP pass, 1-hour boost, battle pass premium (Robux). Finishers are COMING SOON at the end.
local boostList = body("BOOSTS", true)
local function robuxCard(order2, name, blurb, robux, action)
	local f = card(boostList, order2, 420)
	txt({ Text = name, TextSize = 36, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, 18), Size = UDim2.fromOffset(372, 42), Parent = f })
	local sub = txt({ Text = blurb, FontFace = Theme.Body, TextSize = 20, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, 66), Size = UDim2.fromOffset(372, 60), TextWrapped = true, Parent = f })
	local b, label, colour, ic = priceButton(f, UDim2.fromOffset(24, 146), Vector2.new(240, 52), true)
	label.Text = tostring(robux)
	b.Activated:Connect(function()
		if b:GetAttribute("Disabled") then
			return
		end
		Sfx.play("MenuClick")
		Net.fire("Market", action)
	end)
	return b, label, sub, colour, ic
end
local xpPassB, xpPassL, _, xpPassC, xpPassI = robuxCard(1, Market.XPPass.Name, Market.XPPass.Blurb, Market.XPPass.Robux, "xpPass")
local _, _, boostSub = robuxCard(2, Market.XPBoost.Name, Market.XPBoost.Blurb, Market.XPBoost.Robux, "xpBoost")
local premB, premL, _, premC, premI = robuxCard(3, "BATTLE PASS", "Season " .. Market.Pass.Season .. " · " .. Market.Pass.Name .. ": every premium tier reward.", Market.Pass.Premium.Robux, "premium")
for i, fz in Market.Finishers do
	local f = card(boostList, 10 + i, 330)
	txt({ Text = fz.Name .. " FINISHER", TextSize = 32, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, 20), Size = UDim2.fromOffset(280, 40), Parent = f })
	txt({ Text = fz.Blurb, FontFace = Theme.Body, TextSize = 20, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, 68), Size = UDim2.fromOffset(280, 52), TextWrapped = true, Parent = f })
	txt({ Text = "COMING SOON", TextSize = 24, TextColor3 = Theme.Khaki, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, 160), Size = UDim2.fromOffset(280, 30), Parent = f })
end

-- CREDITS: Robux packs
local packList = body("CREDITS", true)
for i, pk in Market.CreditPacks do
	local f = card(packList, i, 330)
	Icons.coin(64, { Position = UDim2.fromOffset(242, 20), Parent = f })
	txt({ Text = commas(pk.Credits), TextSize = 56, TextColor3 = CREDIT, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, 14), Size = UDim2.fromOffset(220, 64), Parent = f })
	txt({ Text = "CREDITS", TextSize = 22, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(26, 78), Size = UDim2.fromOffset(280, 26), Parent = f })
	if pk.Bonus > 0 then
		txt({ Text = "+" .. commas(pk.Bonus) .. " BONUS", TextSize = 22, TextColor3 = GOLD, TextXAlignment = LEFT, Position = UDim2.fromOffset(26, 108), Size = UDim2.fromOffset(280, 26), Parent = f })
	end
	local b, label = priceButton(f, UDim2.fromOffset(24, 146), Vector2.new(240, 52), true)
	label.Text = tostring(pk.Robux)
	b.Activated:Connect(function()
		Sfx.play("MenuClick")
		Net.fire("Market", "credits", i)
	end)
end

-- ── the cards' guns: each card's skins take turns (staggered), the gun drifts and bobs a little (no full turn, user
-- 2026-12-02). Only while the FEATURED page is on screen.
local clock = 0
RunService.RenderStepped:Connect(function(dt)
	if not page.Visible or tab ~= "FEATURED" then
		return
	end
	clock += dt
	for _, c in cards do
		if not c.model or not c.vp.Parent then
			continue
		end
		c.at -= dt
		if c.at <= 0 and #c.skins > 0 then
			c.at = 2.6
			c.idx = c.idx % #c.skins + 1
			if not c.picture or c.b.ShowGun == true then
				c.vp.Visible, c.gloveVp.Visible = true, false
			end
			Skin.apply(c.model, c.skins[c.idx])
			for it, s in c.strips do
				s.BackgroundTransparency = if it == "Skin:" .. c.skins[c.idx] then 0.05 else 0.3
			end
		end
		local t = clock + c.t
		c.model:PivotTo(c.base * CFrame.new(0, math.sin(t * 1.3) * 0.04, 0) * CFrame.Angles(math.sin(t * 0.7) * 0.04, math.sin(t * 0.45) * 0.22, math.sin(t * 0.9) * 0.03))
		if c.gloveVp.Visible and c.glove and c.glove.Parent then
			c.glove:PivotTo(c.gloveBase * CFrame.Angles(math.sin(t * 0.7) * 0.05, math.sin(t * 0.45) * 0.12, 0))
		end
	end
end)

function draw()
	local set = ownedSet()
	local credits = player:GetAttribute("Credits") or 0
	creditsText.Text = commas(credits) .. " CREDITS"
	-- tabs
	for key, t in tabs do
		local on = key == tab
		t.bar.Visible = on
		t.label.TextColor3 = if on then Theme.Text else rgb(196, 192, 182)
		t.b.BackgroundColor3 = if on then rgb(44, 45, 51) else rgb(30, 31, 35)
		t.stroke.Transparency = if on then 0.75 else 0.9
		bodies[key].Visible = on
	end
	-- bundle cards
	for _, c in cards do
		local b = c.b
		local own = ownsAll(b, set)
		local pct = Market.salePct(b)
		local gone = os.time() > b.Until
		c.tag.Text = b.Tag or ("ENDS IN " .. timeLeft(b.Until))
		c.sale.Visible = pct > 0 and not own
		c.saleLabel.Text = "SALE " .. pct .. "%"
		c.wasLabel.Text = commas(b.Was or 0)
		c.buyText.Text = if own then "OWNED" elseif gone then "GONE" else commas(b.Credits)
		c.buyCoin.Visible = not own and not gone
		local can = not own and not gone and credits >= b.Credits
		c.buyColour(if can then GREEN else GREY, if can then GREEN2 else GREY2)
		c.buy:SetAttribute("Disabled", (own or gone or credits < b.Credits) or nil)
		c.gift.Visible = b.Gift ~= nil and not gone
	end
	-- the free reward
	if free then
		local f = Market.Free
		local period = os.time() // f.Every
		local claimed = (player:GetAttribute("FreeDay") or 0) >= period
		local left = (period + 1) * f.Every - os.time()
		free.label.Text = if claimed then ("BACK IN %dH %dM"):format(left // 3600, (left % 3600) // 60) else "CLAIM"
		free.label.TextColor3 = if claimed then Theme.Dim else Theme.Ink
		free.bar.BackgroundColor3 = if claimed then GREY2 else GOLD
		free.bar:SetAttribute("Disabled", claimed or nil)
	end
	for key, b in crateButtons do
		local n = crateCount(key)
		local price = Market.CrateByKey[key].Credits
		b.openL.Text = "OPEN  (x" .. n .. ")"
		b.open:SetAttribute("Disabled", n < 1 or nil)
		b.buy:SetAttribute("Disabled", credits < price or nil)
		priceLook(b.colour, b.ic, b.label, commas(price), credits >= price, true)
	end
	local wearing = player:GetAttribute("Gloves") or Market.DefaultGlove
	for key, c in gloveCards do
		local owned = c.g.Credits == 0 or set["Glove:" .. key] == true
		local worn = wearing == key
		local inBundle = c.bundle and not owned
		c.sub.Text = if worn then "WEARING" elseif owned then "OWNED" elseif c.g.Credits then commas(c.g.Credits) .. " C" elseif inBundle then Market.BundleByKey[c.bundle].Name .. " BUNDLE" else "BATTLE PASS"
		c.sub.TextColor3 = if worn then Theme.Khaki elseif c.g.Credits and not owned then CREDIT else Theme.Dim
		c.label.Text = if worn then "WORN" elseif owned then "WEAR" elseif c.g.Credits then "BUY" elseif inBundle then "SEE BUNDLE" else "LOCKED"
		c.b:SetAttribute("Disabled", (worn or (not owned and not inBundle and (c.g.Credits == nil or credits < c.g.Credits))) or nil)
	end
	local xpOwned, premOwned = player:GetAttribute("XPPass") == true, player:GetAttribute("PassPremium") == true
	priceLook(xpPassC, xpPassI, xpPassL, if xpOwned then "OWNED" else tostring(Market.XPPass.Robux), not xpOwned, not xpOwned)
	xpPassB:SetAttribute("Disabled", xpOwned or nil)
	priceLook(premC, premI, premL, if premOwned then "OWNED" else tostring(Market.Pass.Premium.Robux), not premOwned, not premOwned)
	premB:SetAttribute("Disabled", premOwned or nil)
	local left = (player:GetAttribute("XPBoostUntil") or 0) - os.time()
	boostSub.Text = if left > 0 then "ACTIVE  ·  " .. timeLeft(os.time() + left) .. " LEFT" else Market.XPBoost.Blurb
	boostSub.TextColor3 = if left > 0 then Theme.Khaki else Theme.Dim
end

getCredits.Activated:Connect(function()
	Sfx.play("MenuClick")
	tab = "CREDITS"
	draw()
end)

Net.on("Market", function(e)
	-- (a crate's drop is shown in the crate room, not spoiled in the status line)
	status(if e.crate then "" else e.text or "", not e.ok)
	-- a gift for you lands wherever you are (in a match too)
	if e.gift and not page.Visible then
		Notice.toast(e.text)
	end
	if page.Visible then
		draw()
	end
end)
for _, attr in { "Owned", "Credits", "Crates", "Gloves", "XPPass", "PassPremium", "XPBoostUntil", "FreeDay" } do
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
	else
		confirmLayer.Visible, pickLayer.Visible = false, false
	end
end)
-- the countdowns tick
task.spawn(function()
	while true do
		task.wait(30)
		if page.Visible then
			draw()
		end
	end
end)
back.Activated:Connect(function()
	Menu.show(nil)
end)
Menu.on("SHOP", function()
	Menu.show(page)
end)

-- SEE BUNDLE (a bundle glove): the FEATURED page scrolled to that bundle's card, the glove on its gun's place
jumpToBundle = function(bkey: string, item: string)
	tab = "FEATURED"
	draw()
	featuredBody.CanvasPosition = Vector2.new(0, cardRows[bkey] or 0)
	if cards[bkey] then
		cards[bkey].show(item)
	end
end

return page
