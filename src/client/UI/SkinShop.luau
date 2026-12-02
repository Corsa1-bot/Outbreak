-- SHOP page (main menu), style A "featured banner" (user 2026-12-02, after a look at Valorant's store): the featured
-- bundle as a big banner (skins cycling on a gun, a countdown, price vs worth, VIEW BUNDLE -> the glitch room,
-- UI/BundleRoom), the other bundles in a row to scroll, then tabs CRATES / GLOVES / FINISHERS / BOOSTS / CREDITS.
-- Skins are never bought directly: crates (odds on the card) and bundles, both for Credits (Config/Market).
-- Purchases: Net "Market" (Services/Market); the reply's text shows under the title, a crate's drop gets a reveal.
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
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Net = require(script.Parent.Parent.Net)
local Market = require(ReplicatedStorage.Shared.Config.Market)
local SkinCfg = require(ReplicatedStorage.Shared.Config.Skins)
local Skin = require(ReplicatedStorage.Shared.Modules.Skin)

local player = Players.LocalPlayer
local LEFT = Enum.TextXAlignment.Left
local RIGHT = Enum.TextXAlignment.Right
local CREDIT = Color3.fromRGB(120, 210, 255)
local SHOWCASE = "Hornet" -- the gun the banner shows the bundle skins on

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
local bannerItems = txt({ FontFace = Theme.Body, TextSize = 20, TextColor3 = Theme.Khaki, TextXAlignment = LEFT, Position = UDim2.fromOffset(44, 184), Size = UDim2.fromOffset(820, 26), Parent = banner })
local view, viewLabel = W.button({ Text = "VIEW BUNDLE", Primary = true, TextSize = 28, Position = UDim2.fromOffset(44, 222), Size = UDim2.fromOffset(300, 56), Parent = banner })
local bannerPrice = txt({ TextSize = 40, TextColor3 = CREDIT, TextXAlignment = LEFT, Position = UDim2.fromOffset(366, 222), Size = UDim2.fromOffset(300, 56), Parent = banner })
local bannerWorth = txt({ FontFace = Theme.Body, TextSize = 22, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(530, 236), Size = UDim2.fromOffset(300, 30), Parent = banner })
local showcase = new("ViewportFrame", { Position = UDim2.fromOffset(900, 10), Size = UDim2.fromOffset(820, 280), BackgroundTransparency = 1, Parent = banner })
local showName = txt({ FontFace = Theme.Body, TextSize = 20, TextColor3 = Theme.Dim, TextXAlignment = RIGHT, Position = UDim2.fromOffset(1220, 262), Size = UDim2.fromOffset(500, 26), Parent = banner })

-- ── bundle row (scrolls sideways)
txt({ Text = "BUNDLES", TextSize = 22, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(92, 506), Size = UDim2.fromOffset(300, 26), Parent = content })
local row = new("ScrollingFrame", {
	Position = UDim2.fromOffset(90, 536), Size = UDim2.fromOffset(1740, 96), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Khaki, ScrollingDirection = Enum.ScrollingDirection.X,
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, Parent = content,
}, {
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }),
})

local featured = Market.Bundles[1].Key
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
	return new("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Khaki,
		ScrollingDirection = Enum.ScrollingDirection.X, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, Parent = parent,
	}, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
end

local function card(parent, order, w)
	return W.panel({ LayoutOrder = order, Size = UDim2.fromOffset(w, 214), Parent = parent })
end

-- CRATES: name, price, the odds (a Roblox rule for paid random items), OPEN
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
	txt({ Text = table.concat(parts, "   "), RichText = true, FontFace = Theme.Body, TextSize = 21, TextXAlignment = LEFT, TextWrapped = true, Position = UDim2.fromOffset(24, 94), Size = UDim2.fromOffset(572, 52), Parent = f })
	local open = W.button({ Text = "OPEN", Primary = true, TextSize = 26, Position = UDim2.fromOffset(24, 150), Size = UDim2.fromOffset(220, 48), Parent = f })
	txt({ Text = "A skin you don't own yet. Bundle skins never drop.", FontFace = Theme.Body, TextSize = 17, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(262, 150), Size = UDim2.fromOffset(340, 48), TextWrapped = true, Parent = f })
	crateButtons[c.Key] = open
	open.Activated:Connect(function()
		if open:GetAttribute("Disabled") then
			statusText.Text = "NOT ENOUGH CREDITS"
			statusText.TextColor3 = Theme.Alert
			return
		end
		Sfx.play("MenuClick")
		Net.fire("Market", "crate", c.Key)
	end)
end

-- GLOVES: swatch, name, BUY / WEAR / WORN
local gloveList = hlist(tabBodies.GLOVES)
local gloveCards = {}
local order = 0
for _, g in Market.Gloves do
	order += 1
	local f = card(gloveList, order, 220)
	local sw = new("Frame", { Position = UDim2.fromOffset(16, 16), Size = UDim2.fromOffset(188, 86), BackgroundColor3 = g.Color, BorderSizePixel = 0, Parent = f }, {
		new("UICorner", { CornerRadius = UDim.new(0, 4) }),
	})
	if g.Reflectance then
		new("UIGradient", { Rotation = 30, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, g.Color), ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)), ColorSequenceKeypoint.new(1, g.Color) }), Parent = sw })
	end
	txt({ Text = g.Name, TextSize = 24, TextXAlignment = LEFT, Position = UDim2.fromOffset(16, 106), Size = UDim2.fromOffset(188, 30), Parent = f })
	local sub = txt({ FontFace = Theme.Body, TextSize = 17, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(16, 134), Size = UDim2.fromOffset(188, 22), Parent = f })
	local b, label = W.button({ Text = "", TextSize = 20, Position = UDim2.fromOffset(16, 162), Size = UDim2.fromOffset(188, 38), Parent = f })
	gloveCards[g.Key] = { g = g, sub = sub, b = b, label = label }
	b.Activated:Connect(function()
		local owned = g.Credits == 0 or ownedSet()["Glove:" .. g.Key]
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

-- ── crate reveal: the names roll past, then land on the drop
-- (the dim sits on the full-screen page, the card in the 1920x1080 content)
local revealDim = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.12, BorderSizePixel = 0, Visible = false, ZIndex = 19, Parent = page })
local reveal = new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 20, Parent = content })
reveal:GetPropertyChangedSignal("Visible"):Connect(function()
	revealDim.Visible = reveal.Visible
end)
local revealCard = W.panel({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.47), Size = UDim2.fromOffset(620, 460), ZIndex = 21, Parent = reveal })
local revealBar = new("Frame", { Size = UDim2.new(1, 0, 0, 8), BorderSizePixel = 0, ZIndex = 22, Parent = revealCard })
local revealSwatch = new("ImageLabel", { Position = UDim2.fromOffset(40, 40), Size = UDim2.fromOffset(540, 230), BorderSizePixel = 0, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(180, 180), ZIndex = 22, Parent = revealCard })
local revealRarity = txt({ TextSize = 26, TextXAlignment = LEFT, Position = UDim2.fromOffset(40, 286), Size = UDim2.fromOffset(540, 30), ZIndex = 22, Parent = revealCard })
local revealName = txt({ TextSize = 64, TextXAlignment = LEFT, Position = UDim2.fromOffset(38, 316), Size = UDim2.fromOffset(560, 72), ZIndex = 22, Parent = revealCard })
local revealNote = txt({ FontFace = Theme.Body, TextSize = 20, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(40, 396), Size = UDim2.fromOffset(540, 44), TextWrapped = true, ZIndex = 22, Parent = revealCard })
local revealScale = new("UIScale", { Parent = revealCard })
local rolling = false

local function showSkin(key)
	local sk = SKIN[key]
	if not sk then
		return
	end
	local r = SkinCfg.Rarities[sk.Rarity]
	revealSwatch.Image = if sk.Texture and sk.Texture ~= 0 then "rbxassetid://" .. sk.Texture else ""
	revealSwatch.BackgroundColor3 = sk.Glow or sk.Accent or Theme.Ink
	revealName.Text = sk.Name
	revealRarity.Text = r.Name
	revealRarity.TextColor3 = r.Color
	revealBar.BackgroundColor3 = r.Color
end

local function rollTo(drop)
	rolling = true
	reveal.Visible = true
	revealNote.Text = ""
	local pool = {}
	for _, s in SkinCfg.List do
		if not Market.BundleOnly["Skin:" .. s.Key] then
			table.insert(pool, s.Key)
		end
	end
	-- slows down as it goes
	local waitT = 0.05
	for _ = 1, 16 do
		showSkin(pool[math.random(#pool)])
		Sfx.play("MenuHover")
		task.wait(waitT)
		waitT *= 1.17
	end
	showSkin(drop.item)
	revealScale.Scale = 1.15
	TweenService:Create(revealScale, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	Sfx.play("PickupDing")
	revealNote.Text = if drop.dupe then "You own every " .. string.upper(drop.rarity) .. " skin: " .. drop.back .. " Credits back. Click to close."
		else "Yours. Put it on any weapon in LOADOUT. Click to close."
	rolling = false
end
reveal.Activated:Connect(function()
	if not rolling then
		reveal.Visible = false
	end
end)

-- ── banner showcase: the featured bundle's skins take turns on the gun, which turns slowly
local showModel, showSkins, showIdx, showAt = nil, {}, 0, 0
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
	end
	showIdx, showAt = 0, 0
end

RunService.RenderStepped:Connect(function(dt)
	if not page.Visible or not showModel or #showSkins == 0 then
		return
	end
	showAt -= dt
	if showAt <= 0 then
		showAt = 2.6
		showIdx = showIdx % #showSkins + 1
		Skin.apply(showModel, showSkins[showIdx])
		showName.Text = SKIN[showSkins[showIdx]] and SKIN[showSkins[showIdx]].Name or ""
	end
	showModel:PivotTo(showModel:GetPivot() * CFrame.Angles(0, dt * 0.35, 0))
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
	bannerItems.Text = table.concat(names, "  ·  ")
	bannerPrice.Text = if ownAll then "OWNED" else commas(b.Credits) .. " C"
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
	for key, btn in crateButtons do
		btn:SetAttribute("Disabled", credits < Market.CrateByKey[key].Credits or nil)
	end
	local wearing = player:GetAttribute("Gloves") or Market.DefaultGlove
	for key, c in gloveCards do
		local owned = c.g.Credits == 0 or set["Glove:" .. key] == true
		local worn = wearing == key
		c.sub.Text = if worn then "WEARING" elseif owned then "OWNED" elseif c.g.Credits then commas(c.g.Credits) .. " C" elseif Market.BundleOnly["Glove:" .. key] then "BUNDLE ONLY" else "BATTLE PASS"
		c.sub.TextColor3 = if worn then Theme.Khaki elseif c.g.Credits and not owned then CREDIT else Theme.Dim
		c.label.Text = if worn then "WORN" elseif owned then "WEAR" elseif c.g.Credits then "BUY" else "LOCKED"
		c.b:SetAttribute("Disabled", (worn or (not owned and (c.g.Credits == nil or credits < c.g.Credits))) or nil)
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
getCredits.Activated:Connect(function()
	Sfx.play("MenuClick")
	tab = "CREDITS"
	draw()
end)

Net.on("Market", function(e)
	-- (a crate's drop is shown by the reveal, not spoiled in the status line)
	statusText.Text = if e.crate then "" else e.text or ""
	statusText.TextColor3 = if e.ok then Theme.Khaki else Theme.Alert
	if e.crate and page.Visible then
		task.spawn(rollTo, e.crate)
	end
	if page.Visible then
		draw()
	end
end)
for _, attr in { "Owned", "Credits", "Gloves", "XPPass", "PassPremium", "XPBoostUntil" } do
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

return page
