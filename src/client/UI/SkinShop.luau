-- SHOP page (main menu), style A "featured banner" (user 2026-12-02, after a look at Valorant's store): the featured
-- bundle as a big banner (skins cycling on a gun, a countdown, price vs worth, VIEW BUNDLE -> the glitch room,
-- UI/BundleRoom), the other bundles in a row to scroll, then tabs CRATES / GLOVES / FINISHERS / BOOSTS / CREDITS.
-- Skins are never bought directly: crates (odds on the card) and bundles, both for Credits (Config/Market).
-- Purchases: Net "Market" (Services/Market); the reply's text shows under the title. Crates: BUY (a CONFIRM popup)
-- puts one in your stash, OPEN (xN) takes you to the crate room (UI/CrateRoom).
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
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Net = require(script.Parent.Parent.Net)
local Market = require(ReplicatedStorage.Shared.Config.Market)
local SkinCfg = require(ReplicatedStorage.Shared.Config.Skins)
local Skin = require(ReplicatedStorage.Shared.Modules.Skin)
local GloveSkin = require(ReplicatedStorage.Shared.Modules.GloveSkin)
local GlovePreview = require(script.Parent.GlovePreview)
local DragScroll = require(script.Parent.DragScroll)

local player = Players.LocalPlayer
local LEFT = Enum.TextXAlignment.Left
local RIGHT = Enum.TextXAlignment.Right
local CREDIT = Color3.fromRGB(120, 210, 255)
local SHOWCASE = "Brigand" -- the gun the banner shows the bundle skins on (user: "use the brigand model")

local SKIN = {}
for _, s in SkinCfg.List do
	SKIN[s.Key] = s
end

local page, content, back = W.page(Menu.root, "SHOP")

local function txt(props)
	props.Text = props.Text or ""
	return W.text(props)
end

local function ownedSet()
	local set = {}
	for key in string.gmatch(player:GetAttribute("Owned") or "", "[^,]+") do
		set[key] = true
	end
	return set
end

local function timeLeft(untilT: number): string
	local s = math.max(0, untilT - os.time())
	local d, h, m = s // 86400, (s % 86400) // 3600, (s % 3600) // 60
	return if d > 0 then d .. "D " .. h .. "H" elseif h > 0 then h .. "H " .. m .. "M" else m .. "M"
end

local function itemName(item: string): string
	local kind, key = string.match(item, "^(%a+):(.+)$")
	if kind == "Skin" then
		return SKIN[key] and SKIN[key].Name or key
	elseif kind == "Glove" then
		return (Market.GloveByKey[key] and Market.GloveByKey[key].Name or key) .. " GLOVES"
	end
	return item
end

-- wallet + status
local creditsText = txt({ TextSize = 54, TextColor3 = CREDIT, TextXAlignment = RIGHT, Position = UDim2.fromOffset(1130, 60), Size = UDim2.fromOffset(500, 62), Parent = content })
local getCredits = W.button({ Text = "+ CREDITS", TextSize = 22, Position = UDim2.fromOffset(1650, 66), Size = UDim2.fromOffset(180, 50), Parent = content })
local statusText = txt({ FontFace = Theme.Body, TextSize = 24, TextColor3 = Theme.Khaki, TextXAlignment = LEFT, Position = UDim2.fromOffset(330, 130), Size = UDim2.fromOffset(1000, 30), Parent = content })

-- ── featured banner
local banner = W.panel({ Position = UDim2.fromOffset(90, 196), Size = UDim2.fromOffset(1740, 300), BackgroundColor3 = Color3.fromRGB(24, 18, 20), BackgroundTransparency = 0.05, ClipsDescendants = true, Parent = content })
local bannerStripe = new("Frame", { Size = UDim2.new(0, 8, 1, 0), BorderSizePixel = 0, Parent = banner })
local bannerGlow = new("Frame", { Position = UDim2.fromScale(0.45, 0), Size = UDim2.fromScale(0.55, 1), BorderSizePixel = 0, BackgroundTransparency = 0.82, Parent = banner }, {
	new("UIGradient", { Transparency = NumberSequence.new(1, 0) }),
})
local bannerTag = txt({ TextSize = 24, TextColor3 = Theme.Alert, TextXAlignment = LEFT, Position = UDim2.fromOffset(44, 26), Size = UDim2.fromOffset(700, 30), Parent = banner })
local bannerName = txt({ TextSize = 92, TextXAlignment = LEFT, Position = UDim2.fromOffset(40, 54), Size = UDim2.fromOffset(900, 100), Parent = banner })
local bannerBlurb = txt({ FontFace = Theme.Body, TextSize = 24, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(44, 152), Size = UDim2.fromOffset(800, 30), Parent = banner })
-- what's inside, as tiles (user 2026-12-02: "hard to tell what's in the bundle off the words"): a swatch of each skin /
-- the glove colour, its name, its kind
local bannerItems = new("Frame", { Position = UDim2.fromOffset(44, 182), Size = UDim2.fromOffset(840, 50), BackgroundTransparency = 1, Parent = banner }, {
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
})
local view, viewLabel = W.button({ Text = "VIEW BUNDLE", TextSize = 26, Position = UDim2.fromOffset(44, 240), Size = UDim2.fromOffset(280, 48), Parent = banner })
-- BUY BUNDLE right next to it (user 2026-12-03: "add a buy bundle option next to View bundle"): the price on the button,
-- a CONFIRM first (as crates), OWNED once everything in it is yours. BUY is the filled primary, VIEW the outline
-- (user 2026-12-03: swap the two styles)
local bannerBuy, bannerBuyLabel = W.button({ Text = "", Primary = true, TextSize = 24, Position = UDim2.fromOffset(340, 240), Size = UDim2.fromOffset(340, 48), Parent = banner })
local bannerWorth = txt({ FontFace = Theme.Body, TextSize = 22, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(698, 250), Size = UDim2.fromOffset(190, 30), Parent = banner })

local itemStrokes = {} -- item -> its tile's UIStroke (the one on the showcase is lit)
local showItem -- (the showcase, below)
local function itemTile(item: string, order: number)
	local kind, key = string.match(item, "^(%a+):(.+)$")
	local f = new("TextButton", { LayoutOrder = order, Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(200, 50), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.35, BorderSizePixel = 0, Parent = bannerItems })
	itemStrokes[item] = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Text, Transparency = 0.85, Parent = f })
	f.MouseEnter:Connect(function()
		Sfx.play("MenuHover")
		f.BackgroundTransparency = 0.1
	end)
	f.MouseLeave:Connect(function()
		f.BackgroundTransparency = 0.35
	end)
	f.Activated:Connect(function()
		Sfx.play("MenuClick")
		showItem(item)
	end)
	local sw = new("ImageLabel", { Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(42, 42), BorderSizePixel = 0, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(42, 42), Parent = f })
	local nameT, sub, subC = itemName(item), "", Theme.Dim
	if kind == "Skin" and SKIN[key] then
		local sk = SKIN[key]
		sw.Image = if sk.Texture and sk.Texture ~= 0 then "rbxassetid://" .. sk.Texture else ""
		sw.BackgroundColor3 = sk.Glow or sk.Accent or Theme.Ink
		sub, subC = SkinCfg.Rarities[sk.Rarity].Name .. " SKIN", SkinCfg.Rarities[sk.Rarity].Color
		nameT = sk.Name
	elseif kind == "Glove" and Market.GloveByKey[key] then
		local g = Market.GloveByKey[key]
		local cloth = GloveSkin.tone(g, "Fabric")
		sw.BackgroundColor3 = g.Color
		sw.Image = if cloth and cloth.Tex and cloth.Tex ~= 0 then "rbxassetid://" .. cloth.Tex else ""
		local r = SkinCfg.Rarities[g.Rarity or ""]
		sub, subC = (if r then r.Name .. " " else "") .. "GLOVES", if r then r.Color else Theme.Khaki
		nameT = g.Name
	end
	txt({ Text = nameT, TextSize = 18, TextXAlignment = LEFT, Position = UDim2.fromOffset(54, 4), Size = UDim2.fromOffset(142, 22), TextTruncate = Enum.TextTruncate.AtEnd, Parent = f })
	txt({ Text = sub, FontFace = Theme.Body, TextSize = 14, TextColor3 = subC, TextXAlignment = LEFT, Position = UDim2.fromOffset(54, 26), Size = UDim2.fromOffset(142, 18), Parent = f })
end
local showcase = new("ViewportFrame", { Position = UDim2.fromOffset(900, 10), Size = UDim2.fromOffset(820, 280), BackgroundTransparency = 1, Parent = banner })
-- (a glove item clicked: the glove takes the gun's place in its own viewport, UI/GlovePreview)
local gloveShow = new("ViewportFrame", { Position = UDim2.fromOffset(900, 10), Size = UDim2.fromOffset(820, 280), BackgroundTransparency = 1, Visible = false, Parent = banner })
local showName = txt({ FontFace = Theme.Body, TextSize = 20, TextColor3 = Theme.Dim, TextXAlignment = RIGHT, Position = UDim2.fromOffset(1220, 262), Size = UDim2.fromOffset(500, 26), Parent = banner })

-- ── bundle row (scrolls sideways)
txt({ Text = "BUNDLES", TextSize = 22, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(92, 506), Size = UDim2.fromOffset(300, 26), Parent = content })
local row = new("ScrollingFrame", {
	Position = UDim2.fromOffset(90, 536), Size = UDim2.fromOffset(1740, 96), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Khaki, ScrollingDirection = Enum.ScrollingDirection.X,
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, Parent = content,
}, {
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }),
	-- room for the selected card's outline (the scroll frame clipped it at the top, user 2026-12-02)
	new("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingTop = UDim.new(0, 3), PaddingRight = UDim.new(0, 3) }),
})
DragScroll.attach(row) -- wheel + click-and-drag (UI/DragScroll)

-- the bundle skins' textures are fetched up front, so the showcase gun swaps skins at once instead of loading each one
-- for a few seconds the first time it comes round (user 2026-12-02). The last background job (Client/Preload): the
-- arms, equipped guns, sounds and HUD come first.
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

local featured = Market.Bundles[1].Key
local jumpToBundle -- (bundle key, item): that bundle on the banner, the item on its showcase (end of file)
local bundleCards = {}
local draw
for i, b in Market.Bundles do
	local btn = new("TextButton", { LayoutOrder = i, Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(420, 88), BackgroundColor3 = Theme.Panel, BackgroundTransparency = 0.1, BorderSizePixel = 0, Parent = row })
	local stroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Text, Transparency = 0.88, Parent = btn })
	new("Frame", { Size = UDim2.new(0, 6, 1, 0), BackgroundColor3 = b.Color, BorderSizePixel = 0, Parent = btn })
	txt({ Text = b.Name, TextSize = 32, TextXAlignment = LEFT, Position = UDim2.fromOffset(22, 6), Size = UDim2.fromOffset(380, 40), Parent = btn })
	local line = txt({ FontFace = Theme.Body, TextSize = 19, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(22, 50), Size = UDim2.fromOffset(380, 26), Parent = btn })
	bundleCards[b.Key] = { stroke = stroke, line = line, b = b }
	btn.MouseEnter:Connect(function()
		Sfx.play("MenuHover")
	end)
	btn.Activated:Connect(function()
		Sfx.play("MenuClick")
		featured = b.Key
		draw()
	end)
end

-- ── tabs
local TABS = { "CRATES", "GLOVES", "FINISHERS", "BOOSTS", "CREDITS" }
local tab = "CRATES"
local tabButtons, tabBodies = {}, {}
local underline = new("Frame", { Size = UDim2.fromOffset(0, 4), BackgroundColor3 = Theme.Red, BorderSizePixel = 0, Parent = content })
local x = 90
for i, name in TABS do
	local w = 40 + #name * 15
	local b = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = UDim2.fromOffset(x, 646), Size = UDim2.fromOffset(w, 44), Parent = content })
	local label = txt({ Text = name, TextSize = 28, TextXAlignment = LEFT, Size = UDim2.fromScale(1, 1), Parent = b })
	tabButtons[name] = { b = b, label = label, x = x, w = w - 30 }
	tabBodies[name] = new("Frame", { Position = UDim2.fromOffset(90, 704), Size = UDim2.fromOffset(1740, 226), BackgroundTransparency = 1, Visible = i == 1, Parent = content })
	b.Activated:Connect(function()
		Sfx.play("MenuClick")
		tab = name
		draw()
	end)
	x += w + 10
end

local function hlist(parent)
	local sf = new("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Khaki,
		ScrollingDirection = Enum.ScrollingDirection.X, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, Parent = parent,
	}, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder }),
		-- (room for the cards' outlines: the scroll frame clipped them at the top and the left edge)
		new("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingTop = UDim.new(0, 3), PaddingRight = UDim.new(0, 3) }),
	})
	DragScroll.attach(sf)
	return sf
end

local function card(parent, order, w)
	return W.panel({ LayoutOrder = order, Size = UDim2.fromOffset(w, 214), Parent = parent })
end

-- the CONFIRM popup for buying a crate
-- (a layer over the whole page: the dim behind, the popup in a fitted 1920x1080 frame on top. Before, the dim sat over
-- the popup too and the whole screen went dark)
local confirmLayer = new("Frame", { Name = "ConfirmLayer", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 50, Parent = page })
local confirmDim = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 1, Parent = confirmLayer })
local confirmBox = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1920, 1080), BackgroundTransparency = 1, ZIndex = 2, Parent = confirmLayer })
require(script.Parent.Scale)(confirmBox)
local confirm = W.panel({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(640, 300), BackgroundColor3 = Color3.fromRGB(30, 31, 35), BackgroundTransparency = 0, Parent = confirmBox })
local confirmBar = new("Frame", { Size = UDim2.new(1, 0, 0, 6), BorderSizePixel = 0, ZIndex = 21, Parent = confirm })
local confirmTitle = txt({ TextSize = 44, ZIndex = 21, Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 52), Parent = confirm })
local confirmLine = txt({ FontFace = Theme.Body, TextSize = 24, TextColor3 = Theme.Dim, ZIndex = 21, Position = UDim2.fromOffset(0, 100), Size = UDim2.new(1, 0, 0, 60), TextWrapped = true, Parent = confirm })
local yes = W.button({ Text = "CONFIRM", Primary = true, TextSize = 28, Position = UDim2.fromOffset(40, 196), Size = UDim2.fromOffset(270, 60), Parent = confirm })
local no = W.button({ Text = "CANCEL", TextSize = 28, Position = UDim2.fromOffset(330, 196), Size = UDim2.fromOffset(270, 60), Parent = confirm })
for _, b in { yes, no } do
	b.ZIndex = 21
	for _, d in b:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 22
		end
	end
end
local confirming
local askConfirm
local function showConfirm(on)
	confirmLayer.Visible = on
	local _ = confirmDim
end
-- c = a crate, or a bundle (bundle = true)
askConfirm = function(c, bundle: boolean?)
	confirming = { c = c, bundle = bundle }
	confirmBar.BackgroundColor3 = c.Color
	confirmTitle.Text = "BUY " .. c.Name .. (if bundle then " BUNDLE?" else "?")
	confirmLine.Text = if bundle
		then commas(c.Credits) .. " Credits for all " .. #c.Items .. " items. You have " .. commas(player:GetAttribute("Credits") or 0) .. "."
		else commas(c.Credits) .. " Credits. It goes in your crates: open it any time. You have " .. commas(player:GetAttribute("Credits") or 0) .. "."
	showConfirm(true)
end
yes.Activated:Connect(function()
	if confirming then
		Sfx.play("MenuClick")
		Net.fire("Market", if confirming.bundle then "bundle" else "buyCrate", confirming.c.Key)
	end
	confirming = nil
	showConfirm(false)
end)
no.Activated:Connect(function()
	Sfx.play("MenuHover")
	confirming = nil
	showConfirm(false)
end)

local function crateCount(key)
	for k, n in string.gmatch(player:GetAttribute("Crates") or "", "(%w+)=(%d+)") do
		if k == key then
			return tonumber(n)
		end
	end
	return 0
end

-- CRATES: name, price, the odds (a Roblox rule for paid random items), OPEN (xN) + BUY
local crateList = hlist(tabBodies.CRATES)
local crateButtons = {}
for i, c in Market.Crates do
	local f = card(crateList, i, 620)
	new("Frame", { Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = c.Color, BorderSizePixel = 0, Parent = f })
	txt({ Text = c.Name, TextSize = 40, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, 16), Size = UDim2.fromOffset(400, 46), Parent = f })
	txt({ Text = commas(c.Credits) .. " CREDITS", TextSize = 26, TextColor3 = CREDIT, TextXAlignment = RIGHT, Position = UDim2.fromOffset(300, 22), Size = UDim2.fromOffset(296, 36), Parent = f })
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
	local buyB = W.button({ Text = "BUY  ·  " .. commas(c.Credits) .. " C", TextSize = 24, Position = UDim2.fromOffset(320, 150), Size = UDim2.fromOffset(276, 48), Parent = f })
	crateButtons[c.Key] = { open = open, openL = openL, buy = buyB }
	open.Activated:Connect(function()
		if open:GetAttribute("Disabled") then
			statusText.Text = "BUY A " .. c.Name .. " FIRST"
			statusText.TextColor3 = Theme.Alert
			return
		end
		Sfx.play("MenuClick")
		CrateRoom.open(c)
	end)
	buyB.Activated:Connect(function()
		if buyB:GetAttribute("Disabled") then
			statusText.Text = "NOT ENOUGH CREDITS"
			statusText.TextColor3 = Theme.Alert
			return
		end
		Sfx.play("MenuClick")
		askConfirm(c)
	end)
end

-- GLOVES: swatch, name, BUY / WEAR / WORN. Bundle-only gloves come FIRST, grouped by bundle (in the bundle row's
-- order), with a BUNDLE tag in the bundle's colour; SEE BUNDLE puts that bundle on the banner with the glove on show
-- (user 2026-12-03: "display bundle only at the very start of the list ... gives players more exposure to it").
-- The rest follow in Config/Market order.
local gloveList = hlist(tabBodies.GLOVES)
local gloveCards = {}
local BUNDLE_AT = {} -- bundle key -> its place in the bundle row
for i, bd in Market.Bundles do
	BUNDLE_AT[bd.Key] = i
end
for gi, g in Market.Gloves do
	local bkey = Market.BundleOnly["Glove:" .. g.Key]
	local bd = bkey and Market.BundleByKey[bkey]
	local order = if bd then BUNDLE_AT[bkey] * 100 + (table.find(bd.Items, "Glove:" .. g.Key) or 0) else 10000 + gi
	local f = card(gloveList, order, 220)
	-- the glove itself in its skin (Shared/Modules/GloveSkin), lying across the card, back of the hand up
	-- (fitted inside the window with a margin, the same framing for every glove: UI/GlovePreview)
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

-- FINISHERS: coming soon (user: no effects yet)
local finList = hlist(tabBodies.FINISHERS)
for i, fz in Market.Finishers do
	local f = card(finList, i, 330)
	txt({ Text = fz.Name, TextSize = 40, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, 20), Size = UDim2.fromOffset(280, 46), Parent = f })
	txt({ Text = fz.Blurb, FontFace = Theme.Body, TextSize = 20, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, 72), Size = UDim2.fromOffset(280, 52), TextWrapped = true, Parent = f })
	txt({ Text = "COMING SOON", TextSize = 24, TextColor3 = Theme.Khaki, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, 160), Size = UDim2.fromOffset(280, 30), Parent = f })
end

-- BOOSTS: 2x XP pass, 1-hour boost, battle pass premium (Robux)
local boostList = hlist(tabBodies.BOOSTS)
local function robuxCard(order2, name, blurb, robux, action)
	local f = card(boostList, order2, 420)
	txt({ Text = name, TextSize = 36, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, 18), Size = UDim2.fromOffset(372, 42), Parent = f })
	local sub = txt({ Text = blurb, FontFace = Theme.Body, TextSize = 20, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, 66), Size = UDim2.fromOffset(372, 60), TextWrapped = true, Parent = f })
	local b, label = W.button({ Text = "R$ " .. robux, Primary = true, TextSize = 26, Position = UDim2.fromOffset(24, 150), Size = UDim2.fromOffset(220, 48), Parent = f })
	b.Activated:Connect(function()
		if b:GetAttribute("Disabled") then
			return
		end
		Sfx.play("MenuClick")
		Net.fire("Market", action)
	end)
	return b, label, sub
end
local xpPassB, xpPassL = robuxCard(1, Market.XPPass.Name, Market.XPPass.Blurb, Market.XPPass.Robux, "xpPass")
local _, _, boostSub = robuxCard(2, Market.XPBoost.Name, Market.XPBoost.Blurb, Market.XPBoost.Robux, "xpBoost")
local premB, premL = robuxCard(3, "BATTLE PASS", "Season " .. Market.Pass.Season .. " · " .. Market.Pass.Name .. ": every premium tier reward.", Market.Pass.Premium.Robux, "premium")

-- CREDITS: Robux packs
local packList = hlist(tabBodies.CREDITS)
for i, pk in Market.CreditPacks do
	local f = card(packList, i, 330)
	txt({ Text = commas(pk.Credits), TextSize = 56, TextColor3 = CREDIT, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, 14), Size = UDim2.fromOffset(280, 64), Parent = f })
	txt({ Text = "CREDITS", TextSize = 22, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(26, 78), Size = UDim2.fromOffset(280, 26), Parent = f })
	if pk.Bonus > 0 then
		txt({ Text = "+" .. commas(pk.Bonus) .. " BONUS", TextSize = 22, TextColor3 = Theme.Khaki, TextXAlignment = LEFT, Position = UDim2.fromOffset(26, 108), Size = UDim2.fromOffset(280, 26), Parent = f })
	end
	local b = W.button({ Text = "R$ " .. pk.Robux, Primary = true, TextSize = 26, Position = UDim2.fromOffset(24, 150), Size = UDim2.fromOffset(220, 48), Parent = f })
	b.Activated:Connect(function()
		Sfx.play("MenuClick")
		Net.fire("Market", "credits", i)
	end)
end

-- ── banner showcase: the featured bundle's skins take turns on the gun, which turns slowly
local showModel, showSkins, showIdx, showAt = nil, {}, 0, 0
local showBase, showT = CFrame.identity, 0
local PAUSE = 6 -- seconds a clicked item stays on the showcase before the skins take turns again
local shown -- the item on the showcase ("Skin:Key" | "Glove:Key")
local gloveModel, gloveBase = nil, CFrame.identity
local function markShown(item)
	shown = item
	for it, stroke in itemStrokes do
		local on = it == item and stroke.Parent ~= nil
		stroke.Color = if on then Market.BundleByKey[featured].Color else Theme.Text
		stroke.Transparency = if on then 0 else 0.85
		stroke.Thickness = if on then 2 else 1
	end
end
local function setShowcase()
	showSkins = {}
	for _, item in Market.BundleByKey[featured].Items do
		local k = string.match(item, "^Skin:(.+)$")
		if k then
			table.insert(showSkins, k)
		end
	end
	if not showModel or not showModel.Parent then
		icon(showcase, SHOWCASE)
		showcase.Ambient = Color3.fromRGB(150, 150, 150)
		showcase.LightColor = Color3.fromRGB(255, 255, 255)
		showcase.LightDirection = Vector3.new(-0.4, -1, -0.6)
		showModel = showcase:FindFirstChildWhichIsA("Model")
		if showModel then
			showBase = showModel:GetPivot()
		end
	end
	showIdx, showAt = 0, 0
	showcase.Visible, gloveShow.Visible = true, false
end

-- a bundle item clicked (user 2026-12-03): on the showcase at once (the gun wearing that skin, or the glove), the
-- turns paused for PAUSE seconds, then they go on from there
showItem = function(item: string)
	local kind, key = string.match(item, "^(%a+):(.+)$")
	if kind == "Skin" and SKIN[key] and showModel then
		showcase.Visible, gloveShow.Visible = true, false
		Skin.apply(showModel, key)
		showName.Text = SKIN[key].Name
		showIdx = table.find(showSkins, key) or showIdx
	elseif kind == "Glove" and Market.GloveByKey[key] then
		local g = Market.GloveByKey[key]
		gloveModel = GlovePreview.show(gloveShow, g, 0.2)
		gloveBase = gloveModel and gloveModel:GetPivot() or CFrame.identity
		showcase.Visible, gloveShow.Visible = false, true
		showName.Text = g.Name .. " GLOVES"
	else
		return
	end
	showAt = PAUSE
	markShown(item)
end

RunService.RenderStepped:Connect(function(dt)
	if not page.Visible or not showModel or #showSkins == 0 then
		return
	end
	showAt -= dt
	if showAt <= 0 then
		showAt = 2.6
		showIdx = showIdx % #showSkins + 1
		showcase.Visible, gloveShow.Visible = true, false
		Skin.apply(showModel, showSkins[showIdx])
		showName.Text = SKIN[showSkins[showIdx]] and SKIN[showSkins[showIdx]].Name or ""
		markShown("Skin:" .. showSkins[showIdx])
	end
	if gloveShow.Visible and gloveModel and gloveModel.Parent then
		gloveModel:PivotTo(gloveBase * CFrame.Angles(math.sin(showT * 0.7) * 0.05, math.sin(showT * 0.45) * 0.12, 0))
	end
	-- no full turn (user 2026-12-02): it holds its angle and drifts / bobs a little
	showT += dt
	showModel:PivotTo(showBase * CFrame.new(0, math.sin(showT * 1.3) * 0.04, 0) * CFrame.Angles(math.sin(showT * 0.7) * 0.04, math.sin(showT * 0.45) * 0.22, math.sin(showT * 0.9) * 0.03))
end)

function draw()
	local set = ownedSet()
	local credits = player:GetAttribute("Credits") or 0
	creditsText.Text = commas(credits) .. " CREDITS"
	-- banner
	local b = Market.BundleByKey[featured]
	local ownAll = true
	local names = {}
	for _, item in b.Items do
		ownAll = ownAll and set[item] == true
		table.insert(names, itemName(item))
	end
	bannerStripe.BackgroundColor3 = b.Color
	bannerGlow.BackgroundColor3 = b.Color
	bannerTag.Text = "FEATURED  ·  ENDS IN " .. timeLeft(b.Until)
	bannerName.Text = b.Name
	bannerBlurb.Text = b.Blurb
	for _, c in bannerItems:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	table.clear(itemStrokes)
	for i, item in b.Items do
		itemTile(item, i)
	end
	if shown then
		markShown(shown)
	end
	local _ = names
	bannerBuyLabel.Text = if ownAll then "OWNED" else "BUY BUNDLE  ·  " .. commas(b.Credits) .. " C"
	bannerBuy:SetAttribute("Disabled", ownAll or credits < b.Credits or nil)
	bannerWorth.Text = if ownAll then "" else "worth " .. commas(b.Worth) .. " C"
	viewLabel.Text = "VIEW BUNDLE"
	for key, c in bundleCards do
		local sel = key == featured
		c.stroke.Color = if sel then c.b.Color else Theme.Text
		c.stroke.Transparency = if sel then 0 else 0.88
		c.stroke.Thickness = if sel then 2 else 1
		local all = true
		for _, item in c.b.Items do
			all = all and set[item] == true
		end
		c.line.Text = if all then "OWNED" else commas(c.b.Credits) .. " C  ·  " .. timeLeft(c.b.Until) .. " LEFT"
	end
	-- tabs
	for name, t in tabButtons do
		t.label.TextColor3 = if name == tab then Theme.Text else Theme.Dim
		tabBodies[name].Visible = name == tab
		if name == tab then
			underline.Position = UDim2.fromOffset(t.x, 692)
			underline.Size = UDim2.fromOffset(t.w, 4)
		end
	end
	for key, b in crateButtons do
		local n = crateCount(key)
		b.openL.Text = "OPEN  (x" .. n .. ")"
		b.open:SetAttribute("Disabled", n < 1 or nil)
		b.buy:SetAttribute("Disabled", credits < Market.CrateByKey[key].Credits or nil)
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
	xpPassL.Text = if player:GetAttribute("XPPass") then "OWNED" else "R$ " .. Market.XPPass.Robux
	xpPassB:SetAttribute("Disabled", player:GetAttribute("XPPass") or nil)
	premL.Text = if player:GetAttribute("PassPremium") then "OWNED" else "R$ " .. Market.Pass.Premium.Robux
	premB:SetAttribute("Disabled", player:GetAttribute("PassPremium") or nil)
	local left = (player:GetAttribute("XPBoostUntil") or 0) - os.time()
	boostSub.Text = if left > 0 then "ACTIVE  ·  " .. timeLeft(os.time() + left) .. " LEFT" else Market.XPBoost.Blurb
	boostSub.TextColor3 = if left > 0 then Theme.Khaki else Theme.Dim
end

view.Activated:Connect(function()
	Sfx.play("MenuClick")
	BundleRoom.open(Market.BundleByKey[featured])
end)
bannerBuy.Activated:Connect(function()
	local b = Market.BundleByKey[featured]
	local all = true
	for _, item in b.Items do
		all = all and ownedSet()[item] == true
	end
	if all then
		return
	end
	if bannerBuy:GetAttribute("Disabled") then
		statusText.Text = "NOT ENOUGH CREDITS"
		statusText.TextColor3 = Theme.Alert
		return
	end
	Sfx.play("MenuClick")
	askConfirm(b, true)
end)
getCredits.Activated:Connect(function()
	Sfx.play("MenuClick")
	tab = "CREDITS"
	draw()
end)

Net.on("Market", function(e)
	-- (a crate's drop is shown in the crate room, not spoiled in the status line)
	statusText.Text = if e.crate then "" else e.text or ""
	statusText.TextColor3 = if e.ok then Theme.Khaki else Theme.Alert
	if page.Visible then
		draw()
	end
end)
for _, attr in { "Owned", "Credits", "Crates", "Gloves", "XPPass", "PassPremium", "XPBoostUntil" } do
	player:GetAttributeChangedSignal(attr):Connect(function()
		if page.Visible then
			draw()
		end
	end)
end
page:GetPropertyChangedSignal("Visible"):Connect(function()
	if page.Visible then
		statusText.Text = ""
		setShowcase()
		draw()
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

-- (the bundle row's featured pick changes the showcase)
local lastFeatured = featured
RunService.Heartbeat:Connect(function()
	if featured ~= lastFeatured then
		lastFeatured = featured
		setShowcase()
	end
end)

jumpToBundle = function(bkey: string, item: string)
	featured, lastFeatured = bkey, bkey
	setShowcase()
	draw()
	showItem(item)
end

return page
