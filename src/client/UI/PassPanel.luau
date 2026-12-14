-- Battle pass on the menu's right panel (Menu.passBox, 560 x 570; user 2026-12-02: "on the empty box we have on menu").
-- 2026-12-14 redesign (user picked the mockup): header (season + days left, BATTLE PASS, "TIER N / 20 · X XP TO NEXT",
-- the XP bar) with the tier-20 chase reward framed top-right; the reward track (FREE row over PREMIUM row, one column
-- per tier, sideways scroll) with cards that carry a rarity strip on top, an icon + amount for currency / boosts, the
-- real item for skins (on the Brigand) and gloves (UI/GlovePreview), a lock on premium cards you don't own, a check
-- on claimed ones, the next tier lit gold, and wider gold milestone cards at 5 / 10 / 15 / 20; the 3 DAILY challenges
-- (Config/Daily, Services/Daily: attr Daily) with the reset timer; GET PREMIUM + what it is worth right now.
-- Rewards are handed out by the server when a tier is reached (Services/Market); XP comes from kills, rounds, bosses
-- (Config/Market.Pass.XP) and daily challenges.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local W = require(script.Parent.Widgets)
local Kit = require(script.Parent.CardKit)
local TweenService = game:GetService("TweenService")
local commas = require(script.Parent.Commas)
local Menu = require(script.Parent.Menu)
local Icons = require(script.Parent.ShopIcons)
local Notice = require(script.Parent.Notice)
local GlovePreview = require(script.Parent.GlovePreview)
local weaponIcon = require(script.Parent.WeaponIcon)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Net = require(script.Parent.Parent.Net)
local Market = require(ReplicatedStorage.Shared.Config.Market)
local SkinCfg = require(ReplicatedStorage.Shared.Config.Skins)
local DailyCfg = require(ReplicatedStorage.Shared.Config.Daily)
local Skin = require(ReplicatedStorage.Shared.Modules.Skin)

local player = Players.LocalPlayer
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local Pass = Market.Pass
local MAX = #Pass.Tiers
local RAR = SkinCfg.Rarities
local SHOWCASE = "Brigand" -- the gun skins are shown on (the shop's showcase gun)
local CARD_W, MILE_W, GAP, CARD_H = 104, 136, 8, 90
local FREE_Y, PREM_Y = 22, 118 -- card rows inside the track

local SKIN = {}
for _, s in SkinCfg.List do
	SKIN[s.Key] = s
end

local box = Menu.passBox
local function txt(props)
	props.Text = props.Text or ""
	return W.text(props)
end
local function frame(props)
	props.BorderSizePixel = 0
	return new("Frame", props)
end

local function parse(item: string?): (string?, string?)
	if not item then
		return nil, nil
	end
	return string.match(item, "^(%a+):(.+)$")
end

-- every reward's rarity (its card strip): items their own; currency and boosts by size
local function rarityOf(item: string): string
	local kind, key = parse(item)
	local n = tonumber(key) or 0
	if kind == "Skin" and SKIN[key] then
		return SKIN[key].Rarity
	elseif kind == "Glove" and Market.GloveByKey[key] then
		return Market.GloveByKey[key].Rarity
	elseif kind == "Crate" then
		return "Unique"
	elseif kind == "Credits" then
		return if n <= 75 then "Basic" elseif n <= 150 then "Uncommon" else "Unique"
	elseif kind == "Money" then
		return if n <= 1000 then "Basic" else "Uncommon"
	elseif kind == "Boost" then
		return if n <= 15 then "Basic" else "Uncommon"
	end
	return "Basic"
end

-- what a reward is worth in Credits (the GET PREMIUM line): credits as they are, skins / gloves at their shop price
-- (pass-only gloves at their rarity's price), a crate at its price; Money and boosts count 0
local function creditValue(item: string?): number
	local kind, key = parse(item)
	if kind == "Credits" then
		return tonumber(key) or 0
	elseif kind == "Skin" and SKIN[key] then
		return SKIN[key].Credits or 0
	elseif kind == "Glove" and Market.GloveByKey[key] then
		local g = Market.GloveByKey[key]
		return if g.Credits and g.Credits > 0 then g.Credits else (RAR[g.Rarity] and RAR[g.Rarity].Credits or 0)
	elseif kind == "Crate" and Market.CrateByKey[key] then
		return Market.CrateByKey[key].Credits or 0
	end
	return 0
end

-- ── small frame-drawn glyphs
-- a lightning bolt: two slanted slabs joined by a step
local function bolt(size: number, color: Color3, parent)
	local h = frame({ Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, ZIndex = 4, Parent = parent })
	for _, p in { { 0.58, 0.28 }, { 0.42, 0.72 } } do
		frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(p[1], p[2]), Size = UDim2.fromScale(0.22, 0.52), Rotation = 24, BackgroundColor3 = color, ZIndex = 4, Parent = h })
	end
	frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.5, 0.12), BackgroundColor3 = color, ZIndex = 4, Parent = h })
	return h
end

-- a padlock: a shackle ring over a body with a keyhole
local function lock(size: number, parent)
	-- (bottom-right, beside the label: the top corner sat on the art, review 2026-12-14 F8-1)
	local h = frame({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -5, 1, -6), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, ZIndex = 7, Parent = parent })
	local ring = frame({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.6, 0.62), BackgroundTransparency = 1, ZIndex = 7, Parent = h })
	new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = ring })
	new("UIStroke", { Color = Theme.Khaki, Thickness = 2, Parent = ring })
	local body = frame({ Position = UDim2.fromScale(0.05, 0.42), Size = UDim2.fromScale(0.9, 0.58), BackgroundColor3 = Theme.Khaki, ZIndex = 8, Parent = h })
	new("UICorner", { CornerRadius = UDim.new(0, 2), Parent = body })
	frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.16, 0.4), BackgroundColor3 = Theme.Ink, ZIndex = 9, Parent = body })
	return h
end

-- a ticked box (claimed reward / finished challenge)
local function check(size: number, props)
	local f = frame({ Size = UDim2.fromOffset(size, size), BackgroundColor3 = Theme.Khaki, ZIndex = props.ZIndex or 7, Position = props.Position, AnchorPoint = props.AnchorPoint, Parent = props.Parent })
	txt({ Text = "✓", TextSize = size - 3, TextColor3 = Theme.Ink, Size = UDim2.fromScale(1, 1), ZIndex = f.ZIndex + 1, Parent = f })
	return f
end

-- an icon + an amount side by side, centred in `parent`
local function iconAmount(parent, makeIcon, text: string, color: Color3, size: number)
	local row = frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 4, Parent = parent })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
	local ic = makeIcon(row)
	ic.LayoutOrder = 1
	ic.ZIndex = 4
	for _, d in ic:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = math.max(d.ZIndex, 4)
		end
	end
	txt({ Text = text, TextSize = size, TextColor3 = color, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, size + 4), LayoutOrder = 2, ZIndex = 4, Parent = row })
	return row
end

-- the item itself in a viewport: a skin on the showcase gun, gloves on their hand
local function itemView(parent, kind: string, key: string, size: Vector2)
	local vp = new("ViewportFrame", { Size = UDim2.fromOffset(size.X, size.Y), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 3, Parent = parent })
	if kind == "Skin" then
		weaponIcon(vp, SHOWCASE)
		vp.Ambient = Color3.fromRGB(190, 190, 190)
		vp.LightColor = Color3.new(1, 1, 1)
		vp.LightDirection = Vector3.new(-0.4, -1, -0.6)
		local model = vp:FindFirstChildWhichIsA("Model")
		if model then
			Skin.apply(model, key)
		end
	else
		GlovePreview.show(vp, Market.GloveByKey[key], 0.06)
	end
	return vp
end

-- the art + label of one reward inside `card` (art area: 4..w-4 x 8..58, label under it)
local function drawReward(card, item: string, w: number, artH: number, labelY: number, labelSize: number)
	local kind, key = parse(item)
	local art = frame({ Position = UDim2.fromOffset(4, 8), Size = UDim2.new(1, -8, 0, artH), BackgroundTransparency = 1, ZIndex = 3, Parent = card })
	local label
	if kind == "Credits" then
		iconAmount(art, function(p)
			return Icons.coin(28, { Parent = p })
		end, key, Icons.CREDIT, 26)
		label = "CREDITS"
	elseif kind == "Money" then
		iconAmount(art, function(p)
			return Icons.cash(22, { Parent = p })
		end, commas(tonumber(key) or 0), Theme.Money, 24)
		label = "MONEY"
	elseif kind == "Boost" then
		iconAmount(art, function(p)
			return bolt(26, Theme.Money, p)
		end, key .. " MIN", Theme.Text, 22)
		label = "2x XP BOOST"
	elseif kind == "Crate" and Market.CrateByKey[key] then
		local c = Market.CrateByKey[key]
		local ic = Icons.crate(math.min(artH, 46), c.Color, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 4, Parent = art })
		for _, d in ic:GetDescendants() do
			if d:IsA("GuiObject") then
				d.ZIndex = 4
			end
		end
		label = c.Name
	elseif kind == "Skin" and SKIN[key] then
		itemView(art, kind, key, Vector2.new(w - 8, artH))
		label = SKIN[key].Name
	elseif kind == "Glove" and Market.GloveByKey[key] then
		itemView(art, kind, key, Vector2.new(w - 8, artH))
		label = Market.GloveByKey[key].Name .. " GLOVES"
	end
	txt({ Text = label or item, FontFace = Theme.Body, TextSize = labelSize, TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(4, labelY), Size = UDim2.new(1, -8, 0, CARD_H - labelY - 2), ZIndex = 4, Parent = card })
end

-- ── header
local seasonRow = frame({ Position = UDim2.fromOffset(24, 18), Size = UDim2.fromOffset(370, 24), BackgroundTransparency = 1, Parent = box })
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = seasonRow })
txt({ Text = "SEASON " .. Pass.Season .. "  ·  " .. Pass.Name, TextSize = 20, TextColor3 = Theme.Alert, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 24), LayoutOrder = 1, Parent = seasonRow })
local ends = txt({ FontFace = Theme.Body, TextSize = 17, TextColor3 = Theme.Dim, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 24), LayoutOrder = 2, Parent = seasonRow })
txt({ Text = "BATTLE PASS", TextSize = 46, TextXAlignment = LEFT, Position = UDim2.fromOffset(22, 42), Size = UDim2.fromOffset(370, 52), Parent = box })
local tierRow = frame({ Position = UDim2.fromOffset(24, 100), Size = UDim2.fromOffset(370, 30), BackgroundTransparency = 1, Parent = box })
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = tierRow })
local tierText = txt({ TextSize = 26, TextColor3 = Theme.Khaki, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 30), LayoutOrder = 1, Parent = tierRow })
local xpText = txt({ FontFace = Theme.Body, TextSize = 18, TextColor3 = Theme.Dim, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 30), LayoutOrder = 2, Parent = tierRow })
local bar = frame({ Position = UDim2.fromOffset(24, 136), Size = UDim2.fromOffset(512, 6), BackgroundColor3 = Theme.Text, BackgroundTransparency = 0.86, Parent = box })
local fill = frame({ BackgroundColor3 = Theme.Khaki, Parent = bar })

-- the chase reward: the last tier's premium item (its free one if it has none), framed in its rarity
do
	local last = Pass.Tiers[MAX]
	local item = last.Premium or last.Free
	local r = RAR[rarityOf(item)] or RAR.Basic
	local chase = frame({ Position = UDim2.fromOffset(404, 16), Size = UDim2.fromOffset(132, 112), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.15, ClipsDescendants = true, Parent = box })
	new("UIStroke", { Color = r.Color, Thickness = 2, Transparency = 0.1, Parent = chase })
	frame({ Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = r.Color, ZIndex = 5, Parent = chase })
	new("UIGradient", {
		Rotation = 90, Color = ColorSequence.new(r.Color, Theme.Ink),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.78), NumberSequenceKeypoint.new(1, 1) }),
		Parent = frame({ Position = UDim2.fromOffset(0, 4), Size = UDim2.new(1, 0, 0, 70), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 1, Parent = chase }),
	})
	local tag = frame({ Position = UDim2.fromOffset(6, 10), Size = UDim2.fromOffset(52, 16), BackgroundColor3 = r.Color, ZIndex = 6, Parent = chase })
	txt({ Text = "TIER " .. MAX, TextSize = 13, TextColor3 = Theme.Ink, Size = UDim2.fromScale(1, 1), ZIndex = 7, Parent = tag })
	local kind, key = parse(item)
	local art = frame({ Position = UDim2.fromOffset(4, 24), Size = UDim2.fromOffset(124, 54), BackgroundTransparency = 1, ZIndex = 3, Parent = chase })
	if kind == "Skin" or kind == "Glove" then
		itemView(art, kind, key, Vector2.new(124, 54))
	end
	local name = if kind == "Skin" and SKIN[key] then SKIN[key].Name elseif kind == "Glove" and Market.GloveByKey[key] then Market.GloveByKey[key].Name .. " GLOVES" else item
	txt({ Text = name, TextSize = 16, Position = UDim2.fromOffset(4, 78), Size = UDim2.fromOffset(124, 18), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4, Parent = chase })
	txt({ Text = r.Name, FontFace = Theme.Body, TextSize = 13, TextColor3 = r.Color, Position = UDim2.fromOffset(4, 94), Size = UDim2.fromOffset(124, 15), ZIndex = 4, Parent = chase })
end

-- ── the track
txt({ Text = "FREE", TextSize = 16, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, 158 + FREE_Y + CARD_H / 2 - 10), Size = UDim2.fromOffset(70, 20), Parent = box })
txt({ Text = "PREMIUM", TextSize = 16, TextColor3 = Theme.Khaki, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, 158 + PREM_Y + CARD_H / 2 - 10), Size = UDim2.fromOffset(70, 20), Parent = box })

local function milestone(t: number): boolean
	return t % 5 == 0
end
local colX, colW = {}, {}
local cx = 4 -- (4 px in on every side: the scroller clips outer strokes)
for t = 1, MAX do
	colX[t], colW[t] = cx, if milestone(t) then MILE_W else CARD_W
	cx += colW[t] + GAP
end
local track = new("ScrollingFrame", {
	Position = UDim2.fromOffset(96, 158), Size = UDim2.fromOffset(440, 226), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Khaki, ScrollingDirection = Enum.ScrollingDirection.X,
	HorizontalScrollBarInset = Enum.ScrollBarInset.Always, CanvasSize = UDim2.fromOffset(cx - GAP + 4, 0), Parent = box,
})
require(script.Parent.DragScroll).attach(track) -- wheel + click-and-drag

local function rewardCell(item: string?, t: number, y: number, premium: boolean)
	local w, mile = colW[t], milestone(t)
	local f = frame({
		Position = UDim2.fromOffset(colX[t], y), Size = UDim2.fromOffset(w, CARD_H),
		BackgroundColor3 = if mile then Theme.Ink:Lerp(Theme.Money, 0.07) else Theme.Ink, BackgroundTransparency = 0.2, ClipsDescendants = true, Parent = track,
	})
	local stroke = new("UIStroke", { Parent = f })
	local cell = { f = f, stroke = stroke, item = item, premium = premium, mile = mile }
	if not item then
		-- an empty free slot: a dim dash, never an invented reward
		txt({ Text = "—", TextSize = 24, TextColor3 = Theme.Dim, TextTransparency = 0.4, Size = UDim2.fromScale(1, 1), Parent = f })
		return cell
	end
	local r = RAR[rarityOf(item)] or RAR.Basic
	frame({ Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = r.Color, ZIndex = 7, Parent = f }) -- (over the lock shade)
	local kind = parse(item)
	if kind == "Skin" or kind == "Glove" then
		-- a faint light plate behind a 3D item: dark skins on the dark card read as one black gun (review F8-2)
		frame({ Position = UDim2.fromOffset(4, 8), Size = UDim2.new(1, -8, 0, 50), BackgroundColor3 = Theme.Khaki, BackgroundTransparency = 0.9, ZIndex = 2, Parent = f })
	end
	drawReward(f, item, w, 50, 60, 15)
	cell.shade = frame({ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 1, ZIndex = 6, Parent = f })
	cell.stampW = w - 10
	if premium then
		cell.lock = lock(12, f)
	end
	return cell
end

local cells = {}
for t, row in ipairs(Pass.Tiers) do
	local num = txt({ Text = tostring(t), TextSize = 15, Position = UDim2.fromOffset(colX[t], 2), Size = UDim2.fromOffset(colW[t], 16), Parent = track })
	cells[t] = { num = num, free = rewardCell(row.Free, t, FREE_Y, false), prem = rewardCell(row.Premium, t, PREM_Y, true) }
end

-- ── daily challenges (in place of the old XP hint)
local DAILY_Y = 392
txt({ Text = "DAILY CHALLENGES", TextSize = 17, TextColor3 = Theme.Khaki, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, DAILY_Y), Size = UDim2.fromOffset(260, 20), Parent = box })
local resets = txt({ FontFace = Theme.Body, TextSize = 15, TextColor3 = Theme.Dim, TextXAlignment = RIGHT, Position = UDim2.fromOffset(300, DAILY_Y), Size = UDim2.fromOffset(236, 20), Parent = box })
local rows = {}
for i = 1, 3 do
	local y = DAILY_Y + 24 + (i - 1) * 26
	local r = {}
	r.box = frame({ Position = UDim2.fromOffset(24, y + 5), Size = UDim2.fromOffset(14, 14), BackgroundTransparency = 1, Parent = box })
	r.boxStroke = new("UIStroke", { Color = Theme.Dim, Transparency = 0.3, Parent = r.box })
	r.tick = check(14, { Position = UDim2.fromOffset(24, y + 5), ZIndex = 2, Parent = box })
	r.name = txt({ TextSize = 16, RichText = true, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(46, y), Size = UDim2.fromOffset(240, 24), Parent = box })
	r.prog = txt({ FontFace = Theme.Body, TextSize = 15, TextColor3 = Theme.Dim, TextXAlignment = RIGHT, Position = UDim2.fromOffset(290, y), Size = UDim2.fromOffset(70, 24), Parent = box })
	local back = frame({ Position = UDim2.fromOffset(370, y + 10), Size = UDim2.fromOffset(100, 4), BackgroundColor3 = Theme.Text, BackgroundTransparency = 0.86, Parent = box })
	r.fill = frame({ BackgroundColor3 = Theme.Khaki, Parent = back })
	r.xp = txt({ TextSize = 15, TextColor3 = Theme.Money, TextXAlignment = RIGHT, Position = UDim2.fromOffset(476, y), Size = UDim2.fromOffset(60, 24), Parent = box })
	rows[i] = r
end

-- ── GET PREMIUM + what it is worth
-- the hero button (user 2026-12-14: "isnt screaming BUY ME ... jazz it up a bit with how we've been doing it"): the
-- shop's gold slanted button (UI/Slant) on a darker gold bevel, crown + GET PREMIUM + the price in its own dark chip, a
-- light sweep every ~3 s (and on hover), a slow gold glow pulse behind it, a red UNLOCK N REWARDS tag that hops; hover
-- lifts + brightens, press squashes. Owned: a calm PREMIUM OWNED badge instead, nothing moving. All of it idles while
-- the menu is closed (one pulse tween paused, the sweep / hop loop skips).
local Slant = require(script.Parent.Slant)
local BTN_POS, BTN_SIZE, BTN_SLANT = Vector2.new(24, 504), Vector2.new(300, 44), 14
local BEVEL = Color3.fromRGB(150, 84, 12)
local function heroLive(): boolean
	return player:GetAttribute("InMenu") == true and box.Parent.Visible
end
local hero = new("Frame", { Name = "PremiumHero", Position = UDim2.fromOffset(BTN_POS.X, BTN_POS.Y), Size = UDim2.fromOffset(BTN_SIZE.X, BTN_SIZE.Y), BackgroundTransparency = 1, ZIndex = 2, Parent = box })
-- the glow: a slanted gold halo a few px bigger, its fill pulsing
local glow = Slant.shape({ Name = "Glow", Position = UDim2.fromOffset(-6, -5), Size = UDim2.fromOffset(BTN_SIZE.X + 12, BTN_SIZE.Y + 12), Color = Kit.GOLD, Color2 = Kit.GOLD2, Slant = BTN_SLANT + 2, ZIndex = 2, Parent = hero })
local pulses = {}
for _, f in glow:GetChildren() do
	if f:IsA("Frame") then
		f.BackgroundTransparency = 0.88
		table.insert(pulses, TweenService:Create(f, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.6 }))
	end
end
local premium, premC, premColour, premGleam = Slant.button({ Name = "GetPremium", Size = UDim2.fromOffset(BTN_SIZE.X, BTN_SIZE.Y), Color = Kit.GOLD, Color2 = Kit.GOLD2, Slant = BTN_SLANT, Stripes = 2, Shimmer = true, ZIndex = 4, Parent = hero })
-- the bevel: a darker gold copy 3 px lower, between the drop shadow and the face
local bevel = Slant.shape({ Name = "Bevel", Position = UDim2.fromOffset(0, 3), Size = UDim2.fromOffset(BTN_SIZE.X, BTN_SIZE.Y), Color = BEVEL, Slant = BTN_SLANT, ZIndex = 4, Parent = premium })
bevel.LayoutOrder = 0
for _, d in premium:FindFirstChild("Face"):GetDescendants() do
	if d:IsA("GuiObject") then
		d.ZIndex = 5
	end
end
premium:FindFirstChild("Face").ZIndex = 5
premC.ZIndex = 6
local btnScale = premium:FindFirstChildWhichIsA("UIScale")
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = premC })
-- a crown: a band, three points (diamonds) and a jewel
do
	local c = new("Frame", { LayoutOrder = 1, Size = UDim2.fromOffset(24, 22), BackgroundTransparency = 1, ZIndex = 7, Parent = premC })
	frame({ Position = UDim2.fromScale(0.08, 0.6), Size = UDim2.fromScale(0.84, 0.32), BackgroundColor3 = Theme.Ink, ZIndex = 7, Parent = c })
	for _, pt in { { 0.16, 0.5, 0.36 }, { 0.5, 0.36, 0.44 }, { 0.84, 0.5, 0.36 } } do
		frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(pt[1], pt[2]), Size = UDim2.fromScale(pt[3], pt[3] * 1.1), Rotation = 45, BackgroundColor3 = Theme.Ink, ZIndex = 7, Parent = c })
	end
	frame({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.76), Size = UDim2.fromOffset(4, 4), BackgroundColor3 = Kit.GOLD, ZIndex = 8, Parent = c })
end
local premiumLabel = txt({ LayoutOrder = 2, Text = "GET PREMIUM", TextSize = 26, TextColor3 = Theme.Ink, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, BTN_SIZE.Y), ZIndex = 7, Parent = premC })
-- the price in its own darker chip
local chip = new("Frame", { LayoutOrder = 3, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 28), BackgroundColor3 = Color3.fromRGB(70, 38, 6), BackgroundTransparency = 0.05, BorderSizePixel = 0, ZIndex = 7, Parent = premC })
new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 9), Parent = chip })
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = chip })
Icons.robux(16, Kit.GOLD, { LayoutOrder = 1, ZIndex = 8, Parent = chip })
txt({ LayoutOrder = 2, Text = tostring(Pass.Premium.Robux), TextSize = 21, TextColor3 = Kit.GOLD, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 28), ZIndex = 8, Parent = chip })
-- the red tag on its corner (as UP TO 29% OFF / NEW MELEE)
local tag = frame({ Name = "Tag", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromOffset(BTN_POS.X + BTN_SIZE.X + 6, BTN_POS.Y + 1), Size = UDim2.fromOffset(138, 22), Rotation = 4, BackgroundColor3 = Theme.Alert, ZIndex = 9, Parent = box })
local tagText = txt({ TextSize = 15, Size = UDim2.fromScale(1, 1), ZIndex = 9, Parent = tag })
local tagScale = new("UIScale", { Parent = tag })
-- the owned badge (calm: no animation)
local owned = frame({ Name = "PremiumOwned", Position = UDim2.fromOffset(BTN_POS.X, BTN_POS.Y), Size = UDim2.fromOffset(BTN_SIZE.X, BTN_SIZE.Y), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.3, Visible = false, Parent = box })
new("UIStroke", { Color = Kit.GOLD, Transparency = 0.3, Thickness = 1.5, Parent = owned })
txt({ Text = "PREMIUM  ✓  OWNED", TextSize = 24, TextColor3 = Kit.GOLD, Size = UDim2.fromScale(1, 1), Parent = owned })

local sweeping = false
local function sweep()
	if sweeping or not premGleam then
		return
	end
	sweeping = true
	premGleam.Offset = Vector2.new(-1.5, 0)
	TweenService:Create(premGleam, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { Offset = Vector2.new(1.5, 0) }):Play()
	task.delay(0.8, function()
		sweeping = false
	end)
end
local function heroOn(): boolean
	return hero.Visible and heroLive()
end
local pulsing = false
local function setPulse()
	local want = heroOn()
	if want ~= pulsing then
		pulsing = want
		for _, t in pulses do
			if want then
				t:Play()
			else
				t:Pause()
			end
		end
	end
end
-- the idle loop: a sweep every 3 s, the tag hops every other beat, only while it shows
task.spawn(function()
	local beat = 0
	while true do
		task.wait(3)
		if heroOn() then
			beat += 1
			sweep()
			if beat % 2 == 0 then
				TweenService:Create(tagScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.2 }):Play()
				TweenService:Create(tag, TweenInfo.new(0.12), { Rotation = -2 }):Play()
				task.wait(0.12)
				TweenService:Create(tagScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				TweenService:Create(tag, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = 4 }):Play()
			end
		end
	end
end)
premium.MouseEnter:Connect(function()
	premColour(Kit.GOLD:Lerp(Color3.new(1, 1, 1), 0.22), Kit.GOLD2:Lerp(Color3.new(1, 1, 1), 0.12))
	sweep()
end)
premium.MouseLeave:Connect(function()
	premColour(Kit.GOLD, Kit.GOLD2)
end)
premium.MouseButton1Down:Connect(function()
	if btnScale then
		TweenService:Create(btnScale, TweenInfo.new(0.07), { Scale = 0.94 }):Play()
	end
end)
premium.MouseButton1Up:Connect(function()
	if btnScale then
		TweenService:Create(btnScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.04 }):Play()
	end
end)
local worthTop = txt({ TextSize = 17, TextColor3 = Theme.Money, TextXAlignment = LEFT, Position = UDim2.fromOffset(340, 503), Size = UDim2.fromOffset(196, 22), Parent = box })
local worthSub = txt({ FontFace = Theme.Body, TextSize = 15, TextColor3 = Kit.GOLD2, TextXAlignment = LEFT, Position = UDim2.fromOffset(340, 526), Size = UDim2.fromOffset(196, 20), Parent = box })
local premiumTotal = 0
for _, row in Pass.Tiers do
	premiumTotal += creditValue(row.Premium)
end

-- the next tier to reach (MAX once complete)
local function nextTier(): number
	return math.min(MAX, Market.passTier(player:GetAttribute("PassXP") or 0) + 1)
end

-- bring the next tier into view with the one before it at the left edge
-- (CanvasPosition is in screen pixels: the menu's UIScale shrinks the columns, so scale by the drawn size)
local function scrollToCurrent()
	local k = track.AbsoluteSize.X / track.Size.X.Offset
	local maxX = math.max(0, track.AbsoluteCanvasSize.X - track.AbsoluteWindowSize.X)
	track.CanvasPosition = Vector2.new(math.clamp((colX[math.max(1, nextTier() - 1)] - 4) * k, 0, maxX), 0)
end

-- the panel is on screen (menu open, box shown): only then do stamps slam
local function live(): boolean
	return player:GetAttribute("InMenu") == true and box.Parent.Visible
end

-- the CLAIMED stamp across the card's middle (a card is only ~73 px wide at 1080p: a smaller stamp over the art was
-- unreadable, A/B 2026-12-14), a touch more ink in its fill so it reads on the dark card
local function claimedStamp(cell, pop: boolean)
	local st = Kit.stamp(cell.f, "CLAIMED", cell.stampW, 34, UDim2.fromScale(0.5, 0.5), 8, pop)
	st.BackgroundTransparency = 0.8
	return st
end

local shownTier
local slams = 0
local function draw()
	slams = 0
	local xp = player:GetAttribute("PassXP") or 0
	local tier = Market.passTier(xp)
	local prem = player:GetAttribute("PassPremium") == true
	local nxt = if tier >= MAX then nil else tier + 1
	ends.Text = "·  ENDS IN " .. math.max(0, (Pass.Until - os.time()) // 86400) .. " DAYS"
	tierText.Text = "TIER " .. tier .. " / " .. MAX
	local into = if tier >= MAX then Pass.TierXP else xp - tier * Pass.TierXP
	xpText.Text = if tier >= MAX then "·  COMPLETE" else "·  " .. commas(math.ceil(Pass.TierXP - into)) .. " XP TO NEXT"
	fill.Size = UDim2.fromScale(math.clamp(into / Pass.TierXP, 0, 1), 1)
	for t, c in cells do
		local got = t <= tier
		local isNext = t == nxt
		c.num.TextColor3 = if isNext then Theme.Money elseif got then Theme.Khaki elseif c.free.mile then Theme.Money else Theme.Dim
		c.num.Text = if isNext then t .. "  ·  NEXT" else tostring(t)
		for _, cell in { c.free, c.prem } do
			local unlocked = got and (not cell.premium or prem)
			local locked = cell.premium and not prem
			if cell.shade then
				-- claimed: the game's red stamp (UI/CardKit, as OWNED / LEARNED; user 2026-12-14 "the tick just isnt clean
				-- enough"), the card dimmed a little under it; it slams on only for a tier reached while the panel shows
				if unlocked then
					if cell.stamp == nil then
						if cell.seenLocked and live() then
							cell.stamp = false -- (a slam on its way: staggered when several land at once, e.g. a premium buy)
							slams += 1
							task.delay((slams - 1) * 0.1, function()
								if cell.stamp == false then
									cell.stamp = claimedStamp(cell, true)
								end
							end)
						else
							cell.stamp = claimedStamp(cell, false)
						end
					end
				else
					if cell.stamp then
						cell.stamp:Destroy()
					end
					cell.stamp = nil
				end
				cell.seenLocked = not unlocked and player:GetAttribute("Loaded") == true
				cell.shade.BackgroundTransparency = if unlocked then 0.3 elseif locked then 0.5 else 1
			end
			if cell.lock then
				cell.lock.Visible = locked
			end
			local s = cell.stroke
			if isNext then
				s.Color, s.Transparency, s.Thickness = Theme.Money, 0, 2
			elseif cell.mile then
				s.Color, s.Transparency, s.Thickness = Theme.Money, if unlocked then 0.1 else 0.35, 2
			elseif unlocked then
				s.Color, s.Transparency, s.Thickness = Theme.Khaki, 0.1, 2
			else
				s.Color, s.Transparency, s.Thickness = if cell.premium then Theme.Khaki else Theme.Text, if cell.premium then 0.55 else 0.85, 1
			end
		end
	end
	-- GET PREMIUM: the premium rewards already reached (handed over the moment you buy) and the whole track's worth
	premium:SetAttribute("Disabled", prem or nil)
	hero.Visible, tag.Visible, owned.Visible = not prem, not prem, prem
	local now, nowWorth, all = 0, 0, 0
	for t, row in ipairs(Pass.Tiers) do
		if row.Premium then
			all += 1
			if t <= tier then
				now += 1
				nowWorth += creditValue(row.Premium)
			end
		end
	end
	tagText.Text = "UNLOCK " .. all .. " REWARDS"
	setPulse()
	if prem then
		worthTop.Text = "ALL " .. all .. " PREMIUM REWARDS"
		worthSub.Text = "UNLOCKED AS YOU LEVEL"
	elseif now > 0 then
		worthTop.Text = now .. (if now == 1 then " REWARD NOW" else " REWARDS NOW")
		worthSub.Text = "WORTH " .. commas(nowWorth) .. " CREDITS"
	else
		worthTop.Text = all .. " PREMIUM REWARDS"
		worthSub.Text = "WORTH " .. commas(premiumTotal) .. " CREDITS"
	end
	-- a new tier (the save loading in, or a level-up) brings it into view
	if nextTier() ~= shownTier then
		shownTier = nextTier()
		task.defer(scrollToCurrent)
	end
end

-- ── daily rows from attr Daily = "day;key:progress:done;..."
local seenDay, seenDone = nil, {}
local function drawDaily()
	local raw = player:GetAttribute("Daily")
	local parts = if type(raw) == "string" then string.split(raw, ";") else {}
	local day = tonumber(parts[1])
	for i, r in rows do
		local key, p, d = string.match(parts[i + 1] or "", "^(%w+):(%d+):(%d)$")
		local c = key and DailyCfg.ByKey[key]
		local done = d == "1"
		for _, g in { r.box, r.tick, r.name, r.prog, r.fill.Parent, r.xp } do
			g.Visible = c ~= nil
		end
		if c then
			local n = math.min(tonumber(p) or 0, c.Goal)
			r.tick.Visible = done
			r.box.Visible = not done
			r.name.Text = if done then "<s>" .. c.Text .. "</s>" else c.Text
			r.name.TextColor3 = if done then Theme.Dim else Theme.Text
			r.prog.Text = commas(n) .. " / " .. commas(c.Goal)
			r.fill.Size = UDim2.fromScale(n / c.Goal, 1)
			r.fill.BackgroundColor3 = if done then Theme.Money else Theme.Khaki
			r.xp.Text = "+" .. c.XP .. " XP"
			r.xp.TextColor3 = if done then Theme.Dim else Theme.Money
			-- finished just now (not on load / a new day): a toast + a ding
			if done and seenDay == day and seenDone[key] == false then
				Notice.toast("DAILY DONE  ·  " .. c.Text .. "  ·  +" .. c.XP .. " XP")
				Sfx.play("PickupDing")
			end
			seenDone[key] = done
		end
	end
	if day ~= seenDay then
		seenDay = day
		seenDone = {}
		for i = 1, 3 do
			local key, _, d = string.match(parts[i + 1] or "", "^(%w+):(%d+):(%d)$")
			if key then
				seenDone[key] = d == "1"
			end
		end
	end
end

local function drawTimer()
	local left = (DailyCfg.day(os.time()) + 1) * DailyCfg.Day - os.time()
	resets.Text = ("RESETS IN %dH %02dM"):format(left // 3600, (left % 3600) // 60)
end

premium.Activated:Connect(function()
	if premium:GetAttribute("Disabled") then
		return
	end
	Sfx.play("MenuClick")
	Net.fire("Market", "premium")
end)
for _, attr in { "PassXP", "PassPremium" } do
	player:GetAttributeChangedSignal(attr):Connect(draw)
end
player:GetAttributeChangedSignal("Daily"):Connect(drawDaily)
draw()
drawDaily()
drawTimer()
task.spawn(function()
	while true do
		task.wait(20)
		drawTimer()
	end
end)
-- every time the menu opens (match -> lobby, back from a page) the track starts at your tier again. (The old one-off
-- scroll ran before the save's PassXP arrived, so the track always opened on tier 1.)
player:GetAttributeChangedSignal("InMenu"):Connect(function()
	setPulse()
	if player:GetAttribute("InMenu") then
		task.defer(scrollToCurrent)
	end
end)
box.Parent:GetPropertyChangedSignal("Visible"):Connect(function()
	setPulse()
	if box.Parent.Visible then
		task.defer(scrollToCurrent)
	end
end)
track:GetPropertyChangedSignal("AbsoluteSize"):Connect(scrollToCurrent)

return box
