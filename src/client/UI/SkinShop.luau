-- SHOP page (main menu). 2026-12-10 redesign (user: the old one "feels too complicated and not eye grabbing enough";
-- layout from their reference, in DAWN's fonts + colours): a row of square tabs across the top (Config/Market Tabs,
-- each an icon + a label, the open one underlined in gold), under it one scrolling page per tab (gold scroll bar).
-- Every page is built from the same big "offer" cards: a picture slot (Image; "" = a placeholder in the card's colour
-- with the 3D item), the name huge top-left, what's in it as dark strips on the right, SALE x% over the old price
-- struck through, a slanted green price button (UI/Slant) and a slanted gold button left of it (GIFT / OPEN).
--   FEATURED: Config/Market Featured (bundles, Customise items like the Karambit for $, the free reward). A bundle's
--     BUY asks Credits or Robux (Bundles[i].Robux); GIFT opens a player picker -> Roblox's prompt for the gift product,
--     the bundle is given to them in ProcessReceipt (Services/Market). Clicking a card opens the bundle room.
--   CRATES: a big card per crate (the crate turning, the odds as strips, its top drops, BUY + OPEN -> UI/CrateRoom).
--   GLOVES: a grid of glove cards (bundle gloves first, SEE BUNDLE jumps to the bundle).
--   XP + PASS: battle pass, 2x XP pass, the 1-hour boost (Robux), finishers COMING SOON.
--   CREDITS: the Robux packs as big cards.
-- Purchases: Net "Market" (Services/Market) and "Shop" (Services/Shop, $ items); the reply shows under the title.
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
local Models = require(script.Parent.Parent.Combat.Models)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Net = require(script.Parent.Parent.Net)
local Market = require(ReplicatedStorage.Shared.Config.Market)
local ShopCfg = require(ReplicatedStorage.Shared.Config.Shop)
local SkinCfg = require(ReplicatedStorage.Shared.Config.Skins)
local Skin = require(ReplicatedStorage.Shared.Modules.Skin)
local GlovePreview = require(script.Parent.GlovePreview)
local GloveSkin = require(ReplicatedStorage.Shared.Modules.GloveSkin)

local player = Players.LocalPlayer
local LEFT = Enum.TextXAlignment.Left
local RIGHT = Enum.TextXAlignment.Right
local rgb = Color3.fromRGB
local CREDIT = Icons.CREDIT
local SHOWCASE = "Brigand" -- the gun the cards show the bundle skins on (user: "use the brigand model")
local GREEN, GREEN2 = rgb(132, 236, 78), rgb(52, 160, 40) -- BUY
local GOLD, GOLD2 = Theme.Money, rgb(238, 136, 28) -- GIFT / OPEN, the tab underline, SALE, the scroll bar
local GREY, GREY2 = rgb(78, 79, 84), rgb(54, 55, 60) -- owned / can't
local CARD_BG = rgb(16, 17, 20)
local INNER, GAP = 1716, 14 -- the scroll page's inner width, the gap between cards
local PAUSE = 6 -- seconds a clicked item stays on a card's gun before its skins take turns again

local SKIN = {}
for _, s in SkinCfg.List do
	SKIN[s.Key] = s
end
local ITEM = {}
for _, list in { ShopCfg.Starters, ShopCfg.Abilities } do
	for _, it in list do
		ITEM[it.Key] = it
	end
end
local RARITY_ORDER = { Legendary = 6, Exclusive = 5, Epic = 4, Unique = 3, Uncommon = 2, Basic = 1 }

local page, content, back = W.page(Menu.root, "SHOP")

local function txt(props)
	props.Text = props.Text or ""
	return W.text(props)
end

-- big white text with a dark drop shadow (card names)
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
local wallet = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(1630, 60), Size = UDim2.fromOffset(600, 62), BackgroundTransparency = 1, Parent = content }, {
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
})
Icons.coin(50, { LayoutOrder = 1, Parent = wallet })
local creditsText = txt({ LayoutOrder = 2, TextSize = 54, TextColor3 = CREDIT, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 62), Parent = wallet })
local getCredits = W.button({ Text = "+ CREDITS", TextSize = 22, Position = UDim2.fromOffset(1650, 66), Size = UDim2.fromOffset(180, 50), Parent = content })
local statusText = txt({ FontFace = Theme.Body, TextSize = 24, TextColor3 = Theme.Khaki, TextXAlignment = LEFT, Position = UDim2.fromOffset(330, 130), Size = UDim2.fromOffset(1000, 30), Parent = content })
local function status(text: string, bad: boolean?)
	statusText.Text = text
	statusText.TextColor3 = if bad then Theme.Alert else Theme.Khaki
end

-- every skin's tile (and the gloves') is fetched up front, yours first, so a gun wears a skin the moment you pick it
-- (user 2026-12-02 bundles, 2026-12-16 "too long to load, should be instant": the 20 crate skins only started to load on
-- the click). In the lobby the first job once the loader is done; in a match the last (Client/Preload).
require(script.Parent.Parent.Preload).later("skins", function()
	local skins, gloves, seen = {}, {}, {}
	local function add(list, id: string)
		if not seen[id] then
			seen[id] = true
			local d = Instance.new("Decal") -- (a bare id string can read Failure)
			d.Texture = id
			table.insert(list, d)
		end
	end
	local set = ownedSet()
	for _, mine in { true, false } do
		for _, sk in SkinCfg.List do
			if sk.Texture and sk.Texture ~= 0 and (set["Skin:" .. sk.Key] == true) == mine then
				add(skins, "rbxassetid://" .. sk.Texture)
			end
		end
	end
	add(skins, "rbxassetid://98551930641826") -- Skin's sheen layer
	for _, g in Market.Gloves do
		for _, id in GloveSkin.ids(g) do
			add(gloves, id)
		end
	end
	-- downloaded is not drawn: a ViewportFrame still shows a texture blank until it has drawn it once. A 2 px viewport on
	-- the menu root (always on screen in the menu) draws a tile of every one as it lands.
	local warm = new("ViewportFrame", { Name = "SkinWarm", Size = UDim2.fromOffset(2, 2), Position = UDim2.new(1, -2, 1, -2), BackgroundTransparency = 1, ZIndex = 0, Parent = Menu.root })
	local cam = Instance.new("Camera")
	cam.FieldOfView = 70
	cam.CFrame = CFrame.new()
	cam.Parent = warm
	warm.CurrentCamera = cam
	local cols = math.ceil(math.sqrt(#skins + #gloves))
	local n = 0
	for _, list in { skins, gloves } do
		for _, d in list do
			local x, y = n % cols, n // cols
			n += 1
			local p = Instance.new("Part")
			p.Anchored = true
			p.Size = Vector3.new(1, 1, 0.2)
			p.CFrame = CFrame.new((x - cols / 2) * 1.1, (y - cols / 2) * 1.1, -cols * 2)
			local t = Instance.new("Texture")
			t.Texture = d.Texture
			t.Face = Enum.NormalId.Back
			-- stretched far past the part: the engine loads a texture only as sharp as it is drawn, and a small tile kept
			-- every skin at its blurry size until a gun wore it (blurred for a second or more after the pick)
			t.StudsPerTileU, t.StudsPerTileV = 2000, 2000
			t.Parent = p
			p.Parent = warm
		end
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(list)
		end)
	end
end, if workspace:GetAttribute("ServerMode") == "Game" then 9 else 0)

-- ── 3D art in ViewportFrames
local spinners = {} -- { model, base, t, vp, mode = "bob" | "turn" }: moved each frame while their page shows

-- ── draw-in effects (user 2026-12-11 picked from 4 options): A = a light band sweeping across the card every few
-- seconds (all FEATURED cards + the high-value ones: Config/Market Shine), B = little 4-point stars twinkling on it (the
-- first featured card + BEST VALUE: Config/Market Sparkle). Neither is rotated, so the card's ClipsDescendants (and the
-- scrolling page's) still clip them. Moved by the RenderStepped below, only on the open tab.
local glints = {} -- { kind = "shine" | "star", card, ... }
local SHINE_EVERY, SHINE_TIME = 6, 2.6 -- seconds between sweeps, seconds one sweep takes (user 2026-12-11: "too fast")

local function shine(card: GuiObject)
	local band = new("Frame", {
		Name = "Shine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0, BorderSizePixel = 0,
		ZIndex = 3, Parent = card,
	})
	local g = new("UIGradient", {
		Rotation = 20, Offset = Vector2.new(-1, 0),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 1), NumberSequenceKeypoint.new(0.47, 0.86),
			NumberSequenceKeypoint.new(0.5, 0.72), NumberSequenceKeypoint.new(0.53, 0.86), NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = band,
	})
	table.insert(glints, { kind = "shine", card = card, g = g, t = #glints * 0.9 })
end

-- a 4-point star: a long thin cross, its arms fading to the tips, a bright dot in the middle
local function star(parent, z: number)
	local h = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1, ZIndex = z, Parent = parent })
	local scale = new("UIScale", { Scale = 0, Parent = h })
	local fade = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) })
	local col = Color3.fromRGB(255, 246, 214)
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = col, BorderSizePixel = 0, ZIndex = z, Parent = h }, {
		new("UIGradient", { Transparency = fade }),
	})
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 3, 1, 0), BackgroundColor3 = col, BorderSizePixel = 0, ZIndex = z, Parent = h }, {
		new("UIGradient", { Rotation = 90, Transparency = fade }),
	})
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(7, 7), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = z, Parent = h }, {
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
	})
	return h, scale
end

local function sparkle(card: GuiObject, n: number?)
	for i = 1, n or 6 do
		local h, scale = star(card, 6)
		table.insert(glints, { kind = "star", card = card, h = h, scale = scale, t = i * 0.55 + math.random(), size = 0.6 + math.random() * 0.7 })
	end
end

-- a badge (SALE, BEST VALUE, BONUS, NEW...) hops every few seconds: a quick pop + wiggle (user 2026-12-11)
local function hop(badge: GuiObject)
	local sc = new("UIScale", { Parent = badge })
	table.insert(glints, { kind = "hop", card = badge, scale = sc, rot = badge.Rotation, t = math.random() * 4 })
end

-- hover lift (user 2026-12-11 "hover lift on all"): the card grows a touch (less on the wide ones, so it never runs
-- into its neighbour) with a springy ease, its outline lights up. liftOf[card] is the scale (the purchase dip uses it).
local liftOf = {}
local LIFT_IN = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local function lift(card: GuiObject, stroke: UIStroke?, rest: number?)
	local sc = new("UIScale", { Parent = card })
	liftOf[card] = sc
	local up = 1 + math.min(0.03, 12 / card.Size.X.Offset)
	card.MouseEnter:Connect(function()
		TweenService:Create(sc, LIFT_IN, { Scale = up }):Play()
		if stroke then
			TweenService:Create(stroke, Theme.Quick, { Transparency = 0.1 }):Play()
		end
	end)
	card.MouseLeave:Connect(function()
		TweenService:Create(sc, Theme.Quick, { Scale = 1 }):Play()
		if stroke then
			TweenService:Create(stroke, Theme.Quick, { Transparency = rest or 0.7 }):Play()
		end
	end)
end

-- ── the purchase moment (user 2026-12-11: "fits the theme and doesn't look AI"). Grounded, physical, like DAWN's
-- supply theme: paid Credits leave the wallet as tokens that arc onto the card, then a rubber ink stamp (ACQUIRED,
-- double border, date line, worn speckles) slams onto it with a clunk, the card dips under the hit and a few flecks
-- of ink spit out; the stamp holds, then fades. The wallet counts down instead of jumping.
local fxLayer = new("Frame", { Name = "Fx", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 60, Parent = content })
local INK = rgb(208, 52, 42)
local tapped -- { card, color }: the card whose button was pressed last (the moment lands on it)
local pending -- { card, kind, stamp, t }: waiting for the server's OK
local function arm(kind: string?, stampText: string?)
	if tapped then
		pending = { card = tapped.card, kind = kind, stamp = stampText or "ACQUIRED", t = os.clock() }
	end
end

local function at(g: GuiObject, ax: number, ay: number): UDim2
	local pt = g.AbsolutePosition + g.AbsoluteSize * Vector2.new(ax, ay)
	local rel = (pt - fxLayer.AbsolutePosition) / fxLayer.AbsoluteSize
	return UDim2.fromScale(rel.X, rel.Y)
end

-- ── ACQUIRED stays on what you own (user 2026-12-11: "keep it on when a player owns a bundle etc"): stamps[card] is
-- the card's stamp (or "incoming" while the purchase one is on its way); ownable[card] marks the cards whose refresh
-- calls ownedStamp, so their purchase stamp stays instead of fading.
local stamps, ownable = {}, {}
local stampArea = {} -- [card] = width of the art area left of its strips (offer cards): the stamp goes there, not on the list

local function stamp(card: GuiObject, text: string, still: boolean?)
	local area = stampArea[card]
	local W = math.min(if area then area * 0.78 else card.Size.X.Offset * 0.66, 440)
	local H = math.floor(W * 0.36)
	-- (plain frames, each faded on its own: a CanvasGroup here never drew)
	local fades = {} -- { object, property, solid value }
	local function ink(obj, prop, v)
		table.insert(fades, { obj, prop, v })
		obj[prop] = 1
		return obj
	end
	local box = new("Frame", {
		Name = "Stamp", AnchorPoint = Vector2.new(0.5, 0.5), Position = if area then UDim2.new(0, area / 2, 0.56, 0) else UDim2.fromScale(0.5, 0.44), Size = UDim2.fromOffset(W, H),
		Rotation = -10 + math.random() * 5, BackgroundColor3 = INK, BorderSizePixel = 0, ZIndex = 20, Parent = card,
	})
	local keep = text == "ACQUIRED" and ownable[card]
	if keep then
		local old = stamps[card]
		if typeof(old) == "Instance" then
			old:Destroy()
		end
		stamps[card] = box
	end
	ink(box, "BackgroundTransparency", 0.9)
	local sc = new("UIScale", { Scale = 2.3, Parent = box })
	ink(new("UIStroke", { Color = INK, Thickness = 7, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = box }), "Transparency", 0.05)
	local inner = new("Frame", { Position = UDim2.fromOffset(9, 9), Size = UDim2.new(1, -18, 1, -18), BackgroundTransparency = 1, ZIndex = 20, Parent = box })
	ink(new("UIStroke", { Color = INK, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = inner }), "Transparency", 0.05)
	ink(txt({ Text = text, TextSize = math.floor(H * 0.5), TextColor3 = INK, Position = UDim2.fromOffset(0, H * 0.1), Size = UDim2.new(1, 0, 0, H * 0.56), ZIndex = 21, Parent = box }), "TextTransparency", 0.05)
	ink(txt({ Text = "DAWN SUPPLY  ·  " .. os.date("%d.%m.%y"), TextSize = math.floor(H * 0.14), TextColor3 = INK, Position = UDim2.fromOffset(0, H * 0.66), Size = UDim2.new(1, 0, 0, H * 0.18), ZIndex = 21, Parent = box }), "TextTransparency", 0.05)
	-- worn rubber: specks where the ink didn't take
	for _ = 1, 14 do
		ink(new("Frame", {
			Position = UDim2.fromScale(math.random() * 0.95, math.random() * 0.9), Size = UDim2.fromOffset(math.random(3, 10), math.random(2, 5)), Rotation = math.random(0, 90),
			BackgroundColor3 = CARD_BG, BorderSizePixel = 0, ZIndex = 22, Parent = box,
		}), "BackgroundTransparency", 0.1)
	end
	if still then
		sc.Scale = 1
		for _, f in fades do
			f[1][f[2]] = f[3]
		end
		return box
	end
	local hit = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(sc, hit, { Scale = 1 }):Play()
	for _, f in fades do
		TweenService:Create(f[1], hit, { [f[2]] = f[3] }):Play()
	end
	task.delay(0.12, function()
		Sfx.play("CrateClunk")
		Sfx.play("Purchase")
		-- the card dips under the hit and springs back
		local ls = liftOf[card]
		if ls then
			local back = ls.Scale
			ls.Scale = back * 0.965
			TweenService:Create(ls, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = back }):Play()
		end
		-- flecks of ink spit out from under the stamp
		for _ = 1, 9 do
			local a = math.random() * math.pi * 2
			local d = Vector2.new(math.cos(a), math.sin(a))
			local f = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = box.Position + UDim2.fromOffset(d.X * W * 0.42, d.Y * H * 0.5), Size = UDim2.fromOffset(math.random(4, 9), math.random(4, 9)),
				Rotation = math.random(0, 90), BackgroundColor3 = INK, BorderSizePixel = 0, ZIndex = 19, Parent = card,
			})
			local go = TweenInfo.new(0.4 + math.random() * 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			TweenService:Create(f, go, { Position = f.Position + UDim2.fromOffset(d.X * (30 + math.random() * 40), d.Y * (24 + math.random() * 30)), BackgroundTransparency = 1 }):Play()
			task.delay(0.7, f.Destroy, f)
		end
	end)
	if not keep then
		task.delay(1.9, function()
			for _, f in fades do
				TweenService:Create(f[1], TweenInfo.new(0.6), { [f[2]] = 1 }):Play()
			end
			task.delay(0.6, box.Destroy, box)
		end)
	end
	return box
end

-- a card's refresh: the stamp on while owned (put on still; the purchase moment slams its own on instead)
local function ownedStamp(card: GuiObject, own: boolean)
	ownable[card] = true
	local cur = stamps[card]
	if own and not cur then
		stamp(card, "ACQUIRED", true)
	elseif not own and cur then
		if typeof(cur) == "Instance" then
			cur:Destroy()
		end
		stamps[card] = nil
	end
end

local function purchaseMoment(p)
	local card = p.card
	if not card.Parent then
		return
	end
	if p.stamp == "ACQUIRED" and ownable[card] then
		-- (hold the slot so the refresh doesn't put a still one on first)
		local old = stamps[card]
		if typeof(old) == "Instance" then
			old:Destroy()
		end
		stamps[card] = "incoming"
	end
	local wait = 0
	if p.kind == "topup" then
		-- a Credit pack: stamped, then its tokens pour from the card into the wallet
		stamp(card, p.stamp)
		for i = 1, 7 do
			local c = Icons.coin(42, { AnchorPoint = Vector2.new(0.5, 0.5), Position = at(card, 0.5, 0.62), ZIndex = 61, Parent = fxLayer })
			local from, to = c.Position, at(wallet, 0.1, 0.5)
			task.delay(0.3 + (i - 1) * 0.06, function()
				local t0 = os.clock()
				while os.clock() - t0 < 0.45 and c.Parent do
					local u = (os.clock() - t0) / 0.45
					local e = u * (2 - u)
					c.Position = UDim2.new(from.X.Scale + (to.X.Scale - from.X.Scale) * e, 0, from.Y.Scale + (to.Y.Scale - from.Y.Scale) * e, -90 * math.sin(u * math.pi))
					RunService.RenderStepped:Wait()
				end
				c:Destroy()
			end)
		end
		task.delay(0.35, Sfx.play, "PurchaseCoin")
		return
	elseif p.kind == "credits" then
		-- tokens leave the wallet and arc onto the card
		wait = 0.5
		for i = 1, 5 do
			local c = Icons.coin(42, { AnchorPoint = Vector2.new(0.5, 0.5), Position = at(wallet, 0.1, 0.5), ZIndex = 61, Parent = fxLayer })
			local from, to = c.Position, at(card, 0.42 + math.random() * 0.16, 0.5)
			task.delay((i - 1) * 0.05, function()
				local t0 = os.clock()
				while os.clock() - t0 < 0.4 and c.Parent do
					local u = (os.clock() - t0) / 0.4
					local e = u * u
					c.Position = UDim2.new(from.X.Scale + (to.X.Scale - from.X.Scale) * e, -50 * math.sin(u * math.pi), from.Y.Scale + (to.Y.Scale - from.Y.Scale) * e, 0)
					RunService.RenderStepped:Wait()
				end
				c:Destroy()
			end)
		end
		Sfx.play("PurchaseCoin")
	end
	task.delay(wait, stamp, card, p.stamp)
end

-- the wallet counts to its new value (red while it drops, gold while it climbs)
local shownCredits, countTo

local function litView(parent, pos: UDim2, size: UDim2)
	local vp = new("ViewportFrame", { Position = pos, Size = size, BackgroundTransparency = 1, ZIndex = 3, Parent = parent })
	vp.Ambient = rgb(150, 150, 150)
	vp.LightColor = rgb(255, 255, 255)
	vp.LightDirection = Vector3.new(-0.4, -1, -0.6)
	return vp
end

-- the showcase gun wearing skin `key`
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

-- any model fitted into a viewport, seen along `look` (model space) with `up`, a margin round it
local function fitModel(vp, model: Model, size: Vector2, look: Vector3, up: Vector3, margin: number)
	local cf, box = model:GetBoundingBox()
	local fov = 30
	local half = math.tan(math.rad(fov / 2))
	local aspect = size.X / math.max(size.Y, 1)
	local dirW = cf:VectorToWorldSpace(look.Unit)
	local upW = cf:VectorToWorldSpace(up.Unit)
	local right = dirW:Cross(upW).Unit
	-- the box's extents across the view
	local function extent(axis)
		local e = 0
		for _, a in { cf.RightVector * box.X, cf.UpVector * box.Y, cf.LookVector * box.Z } do
			e += math.abs(a:Dot(axis))
		end
		return e
	end
	local w, h, d = extent(right), extent(upW), extent(dirW)
	local dist = math.max(w / aspect, h) / (2 * half) * margin + d / 2
	local cam = Instance.new("Camera")
	cam.FieldOfView = fov
	cam.CFrame = CFrame.lookAt(cf.Position - dirW * dist, cf.Position, upW)
	cam.Parent = vp
	vp.CurrentCamera = cam
end

-- a Customise item's own model (keeps its materials), lying flat and seen from above (knives) or from the side
local function itemView(parent, pos: UDim2, size: UDim2, key: string)
	local vp = litView(parent, pos, size)
	local ok, model = pcall(Models.weapon, key)
	if not ok or not model then
		return vp
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	model:PivotTo(CFrame.identity)
	model.Parent = vp
	local _, box = model:GetBoundingBox()
	if box.X > box.Z then
		fitModel(vp, model, Vector2.new(size.X.Offset, size.Y.Offset), Vector3.new(0, -1, 0), Vector3.new(0, 0, -1), 1.15)
	else
		fitModel(vp, model, Vector2.new(size.X.Offset, size.Y.Offset), Vector3.new(1, 0, 0), Vector3.new(0, 1, 0), 1.15)
	end
	table.insert(spinners, { model = model, base = model:GetPivot(), t = math.random() * 5, vp = vp, mode = "bob" })
	return vp
end

-- the crate from the crate room (UI/CrateRoom.model), a 3/4 view from above, turning slowly
local function crateView(parent, pos: UDim2, size: UDim2, color: Color3)
	local vp = litView(parent, pos, size)
	local m = CrateRoom.model(CFrame.identity, color)
	m.Parent = vp
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	local cf, box = m:GetBoundingBox()
	local r = box.Magnitude / 2
	local dist = r / math.tan(math.rad(15)) * 1.05
	cam.CFrame = CFrame.lookAt(cf.Position + Vector3.new(0, 0.55, -1).Unit * dist, cf.Position)
	cam.Parent = vp
	vp.CurrentCamera = cam
	table.insert(spinners, { model = m, base = m:GetPivot(), t = math.random() * 5, vp = vp, mode = "turn", centre = cf.Position })
	return vp
end

-- a skin swatch tile: its texture, a rarity bar, its name
local function swatch(parent, key: string, pos: UDim2, s: number)
	local sk = SKIN[key]
	if not sk then
		return
	end
	local r = SkinCfg.Rarities[sk.Rarity]
	local f = new("Frame", { Position = pos, Size = UDim2.fromOffset(s, s + 18), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 4, Parent = parent })
	new("ImageLabel", {
		Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(s - 6, s - 6), BorderSizePixel = 0, BackgroundColor3 = sk.Glow or sk.Accent or Theme.Panel, ZIndex = 4,
		Image = if sk.Texture and sk.Texture ~= 0 then "rbxassetid://" .. sk.Texture else "", ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(s, s), Parent = f,
	})
	new("Frame", { Position = UDim2.fromOffset(0, s - 3), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = r and r.Color or Theme.Khaki, BorderSizePixel = 0, ZIndex = 4, Parent = f })
	txt({ Text = sk.Name, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(2, s), Size = UDim2.new(1, -4, 0, 18), ZIndex = 4, Parent = f })
	return f
end

-- big shadowed text as art (2x, 1H ...)
local function bigGlyph(parent, text: string, color: Color3, pos: UDim2, size: UDim2, textSize: number)
	local t = shadowed({ Text = text, TextSize = textSize, TextColor3 = color, Position = pos, Size = size, ZIndex = 3, Parent = parent })
	new("UIStroke", { Color = Theme.Ink, Thickness = 3, Transparency = 0.2, Parent = t })
	return t
end

-- ── tabs (Config/Market Tabs): square (user 2026-12-10: "no uicorners on it")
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
	})
	local stroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Text, Transparency = 0.9, Parent = b })
	local holder = new("Frame", { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(56, 56), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.2, BorderSizePixel = 0, ClipsDescendants = true, Parent = b })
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

-- ── the offer card
local QUARTER = math.floor((INNER - 3 * GAP) / 4)
local SIZES = {
	Hero = Vector2.new(INNER, 360), Wide = Vector2.new(1136, 340), Side = Vector2.new(INNER - 1136 - GAP, 340), Half = Vector2.new((INNER - GAP) / 2, 320),
	Tall = Vector2.new((INNER - GAP) / 2, 600), -- crates: the page's full height (a big crate, the drops row)
}
local STYLE = {
	Hero = { name = 80, pad = 34, strip = 40, stripW = 340, btn = Vector2.new(330, 72), left = 104 },
	Wide = { name = 64, pad = 28, strip = 38, stripW = 300, btn = Vector2.new(296, 66), left = 96 },
	Half = { name = 58, pad = 26, strip = 36, stripW = 284, btn = Vector2.new(276, 62), left = 92 },
}
STYLE.Side, STYLE.Tall = STYLE.Half, STYLE.Half

-- the card's background: its picture, or a placeholder in its colour until the user makes one. Shades on top either way
-- keep the name, the strips and the price readable.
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

-- the struck-through old price + SALE % row, right-aligned to x
local function saleRow(parent, right: number, y: number, h: number)
	local row = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(right, y), Size = UDim2.fromOffset(600, h), BackgroundTransparency = 1, ZIndex = 4, Visible = false, Parent = parent }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local sale = txt({ LayoutOrder = 1, TextSize = h * 0.92, TextColor3 = GOLD, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, h), ZIndex = 4, Parent = row })
	new("UIStroke", { Color = Theme.Ink, Transparency = 0.4, Thickness = 1.5, Parent = sale })
	Icons.coin(math.floor(h * 0.56), { LayoutOrder = 2, ZIndex = 4, Parent = row })
	local was = txt({ LayoutOrder = 3, TextSize = h * 0.72, TextColor3 = rgb(206, 202, 192), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, h), ZIndex = 4, Parent = row })
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.new(1, 8, 0, 3), Rotation = -10, BackgroundColor3 = Theme.Alert, BorderSizePixel = 0, ZIndex = 5, Parent = was })
	return row, sale, was
end

-- a slanted price button: an icon (coin / robux / cash) + a number. Returns the button and set(text, on, iconKind)
local function priceButton(parent, pos: UDim2, size: Vector2, z: number?)
	local b, c, colour, gleam = Slant.button({ Position = pos, Size = UDim2.fromOffset(size.X, size.Y), Color = GREEN, Color2 = GREEN2, Slant = math.floor(size.Y * 0.3), Stripes = 3, Shimmer = true, ZIndex = z or 1, Parent = parent })
	-- the idle shimmer (user 2026-12-11): a light glint runs across every few seconds while it can be pressed
	table.insert(glints, { kind = "btn", card = b, g = gleam, t = math.random() * 4 })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = c })
	local s = math.floor(size.Y * 0.52)
	local zz = (z or 1) + 2
	local ic = {
		credits = Icons.coin(s, { LayoutOrder = 1, ZIndex = zz, Parent = c }),
		robux = Icons.robux(s, nil, { LayoutOrder = 1, ZIndex = zz, Parent = c }),
		cash = Icons.cash(s, { LayoutOrder = 1, ZIndex = zz, Parent = c }),
	}
	local label = txt({ LayoutOrder = 2, TextSize = math.floor(size.Y * 0.58), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, size.Y), ZIndex = zz, Parent = c })
	new("UIStroke", { Color = Theme.Ink, Transparency = 0.55, Thickness = 1.5, Parent = label })
	local function set(text: string, on: boolean, kind: string?, c1: Color3?, c2: Color3?)
		label.Text = text
		for k, f in ic do
			f.Visible = k == kind
		end
		colour(c1 or (if on then GREEN else GREY), c2 or (if on then GREEN2 else GREY2))
		b:SetAttribute("Disabled", (not on) or nil)
	end
	return b, set, label
end

-- the card. o = { kind, order, name, tag?, color, image?, lines = { { text, tick?, right?, rightColor? } }, art(card, pos,
-- size)?, showArt?, price? (true = a price button), left? ("gift" | "text"), onBuy?, onLeft?, onClick? }
local function offer(parent, o)
	local size, st = SIZES[o.kind], STYLE[o.kind]
	local w, h = size.X, size.Y
	local card = new("TextButton", {
		Name = o.id or o.name, Text = "", AutoButtonColor = false, LayoutOrder = o.order or 0, Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = CARD_BG, BorderSizePixel = 0, ClipsDescendants = true, Parent = parent,
	})
	local stroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = o.color, Transparency = 0.7, Thickness = 2, Parent = card })
	local picture = o.image and o.image ~= ""
	backdrop(card, o.color, o.image, size)

	local stripX = w - st.pad - st.stripW
	stampArea[card] = stripX
	local artPos = if o.kind == "Hero" then UDim2.fromOffset(w * 0.2, 8) else UDim2.fromOffset(16, 86)
	local artSize = if o.kind == "Hero" then UDim2.fromOffset(stripX - w * 0.2 - 10, h - 16) else UDim2.fromOffset(stripX - 30, h - 96 - (o.artBottom or 0))
	local rec = { card = card, stroke = stroke, picture = picture, w = w, h = h, st = st }
	if o.art and (not picture or o.showArt) then
		o.art(card, artPos, artSize, rec)
	end

	shadowed({ Text = o.name, TextSize = st.name, TextXAlignment = LEFT, Position = UDim2.fromOffset(st.pad, st.pad * 0.5), Size = UDim2.fromOffset(w * 0.62, st.name * 1.1), ZIndex = 4, Parent = card })
	rec.tag = shadowed({ Text = o.tag or "", TextSize = math.floor(st.name * 0.3), TextXAlignment = LEFT, Position = UDim2.fromOffset(st.pad + 3, st.pad * 0.5 + st.name * 1.08), Size = UDim2.fromOffset(w * 0.6, st.name * 0.36), ZIndex = 4, Parent = card })

	-- price area, bottom right
	local bw, bh = st.btn.X, st.btn.Y
	local slant = math.floor(bh * 0.3)
	local buyX, buyY = w - st.pad - bw, h - st.pad * 0.8 - bh
	local saleH = math.floor(bh * 0.5)
	rec.sale, rec.saleLabel, rec.wasLabel = saleRow(card, w - st.pad, buyY - saleH - 8, saleH)
	hop(rec.sale)
	if o.price then
		rec.buy, rec.set = priceButton(card, UDim2.fromOffset(buyX, buyY), Vector2.new(bw, bh), 5)
		rec.buy.Name = "Buy"
		rec.buy.Activated:Connect(function()
			tapped = { card = card }
			if o.onBuy then
				o.onBuy(rec)
			end
		end)
	end
	if o.left then
		local lw = if o.left == "gift" then st.left else math.floor(bw * 0.62)
		local b, c, colour = Slant.button({ Name = if o.left == "gift" then "Gift" else "Left", Position = UDim2.fromOffset(buyX - lw + slant - 6, buyY), Size = UDim2.fromOffset(lw, bh), Color = GOLD, Color2 = GOLD2, Slant = slant, ZIndex = 5, Parent = card })
		if o.left == "gift" then
			Icons.gift(math.floor(bh * 0.6), GOLD:Lerp(GOLD2, 0.5), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ZIndex = 7, Parent = c })
		else
			rec.leftText = txt({ TextSize = math.floor(bh * 0.46), TextColor3 = Theme.Ink, Size = UDim2.fromScale(1, 1), ZIndex = 7, Parent = c })
		end
		rec.left, rec.leftColour = b, colour
		b.Activated:Connect(function()
			tapped = { card = card }
			if o.onLeft then
				o.onLeft(rec)
			end
		end)
	end

	-- strips stacked up from the price
	local stripH = st.strip
	rec.strips = {}
	local top = buyY - saleH - 14 - #o.lines * (stripH + 5)
	for i, line in o.lines do
		local s = new("TextButton", {
			Name = "Line" .. i, Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(stripX, top + (i - 1) * (stripH + 5)), Size = UDim2.fromOffset(st.stripW, stripH),
			BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = 4, Parent = card,
		})
		new("Frame", { Size = UDim2.new(0, 5, 1, 0), BackgroundColor3 = line.tick or o.color, BorderSizePixel = 0, ZIndex = 4, Parent = s })
		local main = txt({ Text = line.text, TextSize = math.floor(stripH * 0.52), TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, if line.right then -110 else -26, 1, 0), ZIndex = 4, Parent = s })
		local right
		if line.right then
			right = txt({ Text = line.right, FontFace = Theme.Body, TextSize = math.floor(stripH * 0.4), TextColor3 = line.rightColor or Theme.Dim, TextXAlignment = RIGHT, Position = UDim2.new(1, -100, 0, 0), Size = UDim2.new(0, 88, 1, 0), ZIndex = 4, Parent = s })
		end
		rec.strips[i] = { s = s, main = main, right = right, line = line }
		s.MouseEnter:Connect(function()
			Sfx.play("MenuHover")
		end)
		s.Activated:Connect(function()
			if o.onLine then
				Sfx.play("MenuClick")
				o.onLine(rec, i)
			end
		end)
	end

	lift(card, stroke)
	card.Activated:Connect(function()
		if o.onClick then
			Sfx.play("MenuClick")
			o.onClick(rec)
		end
	end)
	return rec
end

-- lay cards into rows, left to right (a card that doesn't fit starts a new row). entries = { { kind, build(row, order) } }
local function pack(sf, entries)
	local row, used, rowH, y, n = nil, 0, 0, 2, 0
	local at = {}
	for i, e in entries do
		local wNeed = SIZES[e.kind].X
		if not row or used + (if used > 0 then GAP else 0) + wNeed > INNER + 1 then
			if row then
				y += rowH + GAP
			end
			n += 1
			row = new("Frame", { Name = "Row" .. n, LayoutOrder = n, Size = UDim2.fromOffset(INNER, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = sf }, {
				new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder }),
			})
			used, rowH = 0, 0
		end
		used += (if used > 0 then GAP else 0) + wNeed
		rowH = math.max(rowH, SIZES[e.kind].Y)
		e.build(row, i)
		at[i] = y
	end
	return at
end

-- a section title across the page (GLOVES)
local function header(parent, text: string, order: number)
	local f = new("Frame", { LayoutOrder = order, Size = UDim2.fromOffset(INNER, 40), BackgroundTransparency = 1, Parent = parent })
	txt({ Text = text, TextSize = 28, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(4, 6), Size = UDim2.fromOffset(600, 32), Parent = f })
	new("Frame", { Position = UDim2.fromOffset(4, 38), Size = UDim2.fromOffset(84, 3), BackgroundColor3 = GOLD, BorderSizePixel = 0, Parent = f })
	return f
end

-- ── popups: a layer over the whole page (the dim behind, the popup in a fitted 1920x1080 frame on top)
local function overlay(name: string)
	local layer = new("Frame", { Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 50, Parent = page })
	new("TextButton", { Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 1, Parent = layer })
	local fitBox = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1920, 1080), BackgroundTransparency = 1, ZIndex = 2, Parent = layer })
	require(script.Parent.Scale)(fitBox)
	return layer, fitBox
end

-- CONFIRM: a title, a line, one slanted price button per way to pay (Credits / Robux / $), CANCEL
local confirmLayer, confirmBox = overlay("ConfirmLayer")
local confirm = W.panel({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(700, 340), BackgroundColor3 = rgb(30, 31, 35), BackgroundTransparency = 0, Parent = confirmBox })
local confirmBar = new("Frame", { Size = UDim2.new(1, 0, 0, 6), BorderSizePixel = 0, Parent = confirm })
local confirmTitle = txt({ TextSize = 44, Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 52), Parent = confirm })
local confirmLine = txt({ FontFace = Theme.Body, TextSize = 24, TextColor3 = Theme.Dim, Position = UDim2.fromOffset(30, 90), Size = UDim2.new(1, -60, 0, 60), TextWrapped = true, Parent = confirm })
local confirmPay = new("Frame", { Name = "Pay", Position = UDim2.fromOffset(0, 168), Size = UDim2.new(1, 0, 0, 70), BackgroundTransparency = 1, Parent = confirm })
local no = W.button({ Text = "CANCEL", TextSize = 26, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 262), Size = UDim2.fromOffset(240, 52), Parent = confirm })

-- ways = { { kind = "credits"|"robux"|"cash", text, on, why, fn } }
local function ask(title: string, line: string, color: Color3, ways)
	confirmPay:ClearAllChildren()
	confirmBar.BackgroundColor3 = color
	confirmTitle.Text = title
	confirmLine.Text = line
	local bw, gap = 280, 30
	local x0 = (700 - (#ways * bw + (#ways - 1) * gap)) / 2
	for i, way in ways do
		local b, set = priceButton(confirmPay, UDim2.fromOffset(x0 + (i - 1) * (bw + gap), 0), Vector2.new(bw, 66))
		b.Name = "Pay" .. way.kind
		set(way.text, way.on ~= false, way.kind)
		b.Activated:Connect(function()
			if b:GetAttribute("Disabled") then
				if way.why then
					status(way.why, true)
				end
				return
			end
			Sfx.play("MenuClick")
			confirmLayer.Visible = false
			way.fn()
		end)
	end
	confirmLayer.Visible = true
end
no.Activated:Connect(function()
	Sfx.play("MenuHover")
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
local giftFor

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
			arm("robux", "SENT")
			Net.fire("Market", "gift", { bundle = b.Key, to = p.UserId })
		end)
	end
	pickEmpty.Visible = n == 0
end

local function openPicker(b)
	giftFor = b
	pickBar.BackgroundColor3 = b.Color
	pickTitle.Text = "GIFT THE " .. b.Name .. " BUNDLE"
	pickLine.Text = "Pick a player in this server. They get all " .. #b.Items .. " items; Roblox asks you to confirm R$ " .. b.Robux.Price .. "."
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

-- ── FEATURED
local refresh = {} -- fn(set, credits) per card, run by draw()
local cards = {} -- bundle key -> its card (the skin turns, SEE BUNDLE)
local cardRows = {} -- bundle key / "Item:Key" / "Free" -> its row's y on the FEATURED page
local itemCards = {} -- item key -> its FEATURED card (deep links pulse it)
local claimFree -- the free card's CLAIM (deep links: the home mini shop's FREE box)

local function bundleCard(row, b, kind: string, order: number)
	local skins = {}
	for _, item in b.Items do
		local k = string.match(item, "^Skin:(.+)$")
		if k then
			table.insert(skins, k)
		end
	end
	local lines = {}
	for _, item in b.Items do
		local name, kindT, rar = itemInfo(item)
		table.insert(lines, { text = name .. " " .. kindT, tick = if rar then rar.Color else Theme.Khaki, right = rar and rar.Name, rightColor = rar and rar.Color, item = item })
	end
	local rec
	rec = offer(row, {
		id = "Bundle" .. b.Key, kind = kind, order = order, name = b.Name, color = b.Color, image = b.Image, showArt = b.ShowGun, lines = lines, price = true, left = "gift",
		art = function(card, pos, size, r)
			r.vp, r.model = gunView(card, pos, size, skins[1])
			r.base = r.model and r.model:GetPivot() or CFrame.identity
			r.gloveVp = new("ViewportFrame", { Position = pos, Size = size, BackgroundTransparency = 1, Visible = false, ZIndex = 3, Parent = card })
		end,
		onBuy = function()
			local set = ownedSet()
			if ownsAll(b, set) or os.time() > b.Until then
				return
			end
			local credits = player:GetAttribute("Credits") or 0
			local ways = { { kind = "credits", text = commas(b.Credits), on = credits >= b.Credits, why = "NOT ENOUGH CREDITS", fn = function()
				arm("credits")
				Net.fire("Market", "bundle", b.Key)
			end } }
			if b.Robux then
				table.insert(ways, { kind = "robux", text = tostring(b.Robux.Price), fn = function()
					status("CONFIRM IN THE ROBLOX PROMPT")
					arm("robux")
					Net.fire("Market", "bundleRobux", b.Key)
				end })
			end
			Sfx.play("MenuClick")
			ask("BUY THE " .. b.Name .. " BUNDLE?", "All " .. #b.Items .. " items, yours to keep. Pay with Credits (you have " .. commas(credits) .. ") or Robux.", b.Color, ways)
		end,
		onLeft = function()
			Sfx.play("MenuClick")
			openPicker(b)
		end,
		onClick = function()
			BundleRoom.open(b)
		end,
		onLine = function(r, i)
			r.show(lines[i].item)
		end,
	})
	rec.b, rec.skins, rec.idx, rec.at, rec.t = b, skins, 1, 2.6 + order * 0.7, order
	-- an item clicked: on the gun at once (or the glove), the turns paused for PAUSE s
	function rec.show(item: string)
		if not rec.vp then
			return
		end
		local kindI, key = string.match(item, "^(%a+):(.+)$")
		if kindI == "Skin" and rec.model then
			rec.vp.Visible, rec.gloveVp.Visible = true, false
			Skin.apply(rec.model, key)
			rec.idx = table.find(skins, key) or rec.idx
		elseif kindI == "Glove" and Market.GloveByKey[key] then
			rec.glove = GlovePreview.show(rec.gloveVp, Market.GloveByKey[key], 0.22)
			rec.gloveBase = rec.glove and rec.glove:GetPivot() or CFrame.identity
			rec.vp.Visible, rec.gloveVp.Visible = false, true
		end
		rec.at = PAUSE
		for _, s in rec.strips do
			s.s.BackgroundTransparency = if s.line.item == item then 0.05 else 0.3
		end
	end
	cards[b.Key] = rec
	table.insert(refresh, function(set)
		local own = ownsAll(b, set)
		ownedStamp(rec.card, own)
		local pct = Market.salePct(b)
		local gone = os.time() > b.Until
		rec.tag.Text = b.Tag or ("ENDS IN " .. timeLeft(b.Until))
		rec.sale.Visible = pct > 0 and not own
		rec.saleLabel.Text = "SALE " .. pct .. "%"
		rec.wasLabel.Text = commas(b.Was or 0)
		-- (green even short of Credits: Robux is the other way to pay)
		rec.set(if own then "OWNED" elseif gone then "GONE" else commas(b.Credits), not own and not gone, if own or gone then nil else "credits")
		rec.left.Visible = b.Robux ~= nil and not gone
	end)
	return rec.card
end

-- a Customise item for $ (Config/Shop, Services/Shop "buy")
local function itemCard(row, e, kind: string, order: number)
	local it = ITEM[e.Item]
	local lines = {}
	for _, l in e.Lines or { it.Blurb } do
		table.insert(lines, { text = l })
	end
	local color = e.Color or GOLD
	local rec = offer(row, {
		id = "Item" .. it.Key, kind = kind, order = order, name = it.Name, tag = e.Tag, color = color, image = e.Image, lines = lines, price = true,
		art = function(card, pos, size)
			itemView(card, pos, size, it.Key)
		end,
		onBuy = function()
			if ownedSet()[it.Key] then
				return
			end
			local money = player:GetAttribute("Money") or 0
			Sfx.play("MenuClick")
			ask("BUY THE " .. it.Name .. "?", it.Blurb .. " You have $" .. commas(money) .. ".", color, {
				{ kind = "cash", text = commas(it.Price), on = money >= it.Price, why = "NOT ENOUGH MONEY", fn = function()
					arm("cash")
					Net.fire("Shop", "buy", { it.Key })
				end },
			})
		end,
	})
	table.insert(refresh, function(set)
		local own = set[it.Key] == true
		ownedStamp(rec.card, own)
		rec.set(if own then "OWNED" else commas(it.Price), not own, if own then nil else "cash")
	end)
	itemCards[it.Key] = rec.card
	return rec.card
end

-- the free reward (Config/Market Free): centred title, what you get, a CLAIM bar along the bottom
local function freeCard(row, kind: string, order: number)
	local size = SIZES[kind]
	local f = Market.Free
	local card = new("Frame", { Name = "Free", LayoutOrder = order, Size = UDim2.fromOffset(size.X, size.Y), BackgroundColor3 = CARD_BG, BorderSizePixel = 0, ClipsDescendants = true, Parent = row })
	local fstroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = GOLD, Transparency = 0.6, Thickness = 2, Parent = card })
	lift(card, fstroke, 0.6)
	backdrop(card, CREDIT, f.Image, size)
	shadowed({ Text = f.Name, TextSize = 56, Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 62), ZIndex = 4, Parent = card })
	local kindF, n = string.match(f.Item, "^(%a+):(.+)$")
	local what = if kindF == "Credits" then "+" .. n .. " CREDITS" elseif kindF == "Money" then "+$" .. n elseif kindF == "Boost" then n .. " MIN 2x XP" else f.Item
	shadowed({ Text = what, TextSize = 24, Position = UDim2.fromOffset(0, 84), Size = UDim2.new(1, 0, 0, 28), ZIndex = 4, Parent = card })
	if not (f.Image and f.Image ~= "") then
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
	local function claim()
		if bar:GetAttribute("Disabled") then
			return
		end
		Sfx.play("MenuClick")
		tapped = { card = card }
		arm(nil, "CLAIMED")
		Net.fire("Market", "free")
	end
	bar.Activated:Connect(claim)
	claimFree = claim
	table.insert(refresh, function()
		local period = os.time() // f.Every
		local claimed = (player:GetAttribute("FreeDay") or 0) >= period
		local left = (period + 1) * f.Every - os.time()
		label.Text = if claimed then ("BACK IN %dH %dM"):format(left // 3600, (left % 3600) // 60) else "CLAIM"
		label.TextColor3 = if claimed then Theme.Dim else Theme.Ink
		bar.BackgroundColor3 = if claimed then GREY2 else GOLD
		bar:SetAttribute("Disabled", claimed or nil)
	end)
	return card
end

local featuredBody = body("FEATURED", false)
do
	local entries, keys = {}, {}
	-- every featured card gets the shine (A); Sparkle = true ones the stars too (B)
	local function fx(card, e)
		if card then
			shine(card)
			if e.Sparkle then
				sparkle(card)
			end
		end
	end
	for _, e in Market.Featured do
		local kind = if SIZES[e.Card] then e.Card else "Half"
		local b = e.Bundle and Market.BundleByKey[e.Bundle]
		if b then
			table.insert(entries, { kind = kind, build = function(row, i)
				fx(bundleCard(row, b, kind, i), e)
			end })
			keys[#entries] = b.Key
		elseif e.Item and ITEM[e.Item] then
			table.insert(entries, { kind = kind, build = function(row, i)
				fx(itemCard(row, e, kind, i), e)
			end })
			keys[#entries] = "Item:" .. e.Item
		elseif e.Free then
			table.insert(entries, { kind = kind, build = function(row, i)
				fx(freeCard(row, kind, i), e)
			end })
			keys[#entries] = "Free"
		end
	end
	local at = pack(featuredBody, entries)
	for i, k in keys do
		cardRows[k] = at[i]
	end
end

-- ── CRATES: a big card each, the crate turning in its colour, the odds as strips, its best drops, BUY + OPEN
-- (user 2026-12-10: "the crates also look too basic.. like im not being drawn into buying one")
local crateBody = body("CRATES", false)
local function topDrops(c, n: number)
	if c.Show then
		return table.move(c.Show, 1, math.min(n, #c.Show), 1, {})
	end
	local allowed = {}
	for _, o in c.Odds do
		allowed[o[1]] = true
	end
	local list = {}
	for _, s in SkinCfg.List do
		if allowed[s.Rarity] and not Market.BundleOnly["Skin:" .. s.Key] then
			table.insert(list, s)
		end
	end
	table.sort(list, function(a, b)
		local ra, rb = RARITY_ORDER[a.Rarity] or 0, RARITY_ORDER[b.Rarity] or 0
		if ra ~= rb then
			return ra > rb
		end
		return a.Name < b.Name
	end)
	local out = {}
	for i = 1, math.min(n, #list) do
		out[i] = list[i].Key
	end
	return out
end
do
	local entries = {}
	for _, c in Market.Crates do
		table.insert(entries, { kind = "Tall", build = function(row, i)
			local lines = {}
			for _, o in c.Odds do
				local r = SkinCfg.Rarities[o[1]]
				table.insert(lines, { text = r.Name, tick = r.Color, right = o[2] .. "%", rightColor = r.Color })
			end
			local rec = offer(row, {
				id = "Crate" .. c.Key, kind = "Tall", order = i, name = c.Name, tag = c.Tag, color = c.Color, image = c.Image, lines = lines, price = true, left = "text",
				artBottom = 118,
				art = function(card, pos, size)
					crateView(card, pos, size, c.Color)
				end,
				onBuy = function()
					local credits = player:GetAttribute("Credits") or 0
					Sfx.play("MenuClick")
					ask("BUY " .. (if string.find(c.Name, "^[AEIOU]") then "AN " else "A ") .. c.Name .. "?", "It goes in your crates: open it any time. You have " .. commas(credits) .. " Credits.", c.Color, {
						{ kind = "credits", text = commas(c.Credits), on = credits >= c.Credits, why = "NOT ENOUGH CREDITS", fn = function()
							arm("credits", "ADDED")
							Net.fire("Market", "buyCrate", c.Key)
						end },
					})
				end,
				onLeft = function()
					if crateCount(c.Key) < 1 then
						return status("BUY A " .. c.Name .. " FIRST", true)
					end
					Sfx.play("MenuClick")
					CrateRoom.open(c)
				end,
			})
			-- its best drops, so you can see what you could pull
			local st = rec.st
			-- (4 tiles: they end before the OPEN button)
			txt({ Text = "TOP DROPS", TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(st.pad, rec.h - 124), Size = UDim2.fromOffset(200, 22), ZIndex = 4, Parent = rec.card })
			for k, key in topDrops(c, 4) do
				swatch(rec.card, key, UDim2.fromOffset(st.pad + (k - 1) * 90, rec.h - 100), 80)
			end
			table.insert(refresh, function(_, credits)
				local n = crateCount(c.Key)
				-- (always green: the CONFIRM says when you're short)
				rec.set(commas(c.Credits), true, "credits")
				rec.leftText.Text = if n > 0 then "OPEN x" .. n else "OPEN"
				rec.leftColour(if n > 0 then GOLD else GREY, if n > 0 then GOLD2 else GREY2)
				rec.leftText.TextColor3 = if n > 0 then Theme.Ink else Theme.Dim
			end)
			if c.Shine then
				shine(rec.card)
			end
			if c.Sparkle then
				sparkle(rec.card)
			end
		end })
	end
	pack(crateBody, entries)
end

-- ── GLOVES: a grid of glove cards (user 2026-12-10: "gloves page is also terrible"). Bundle-only gloves FIRST under
-- their own heading (user 2026-12-03: "display bundle only at the very start ... more exposure"), SEE BUNDLE jumps to the
-- bundle's card; then the rest in Config order.
local gloveBody = body("GLOVES", true)
local jumpToBundle
do
	local BUNDLE_AT = {}
	for i, bd in Market.Bundles do
		BUNDLE_AT[bd.Key] = i
	end
	header(gloveBody, "FROM BUNDLES", 0)
	header(gloveBody, "GLOVES", 9999)
	local GH = 330
	for gi, g in Market.Gloves do
		local bkey = Market.BundleOnly["Glove:" .. g.Key]
		local bd = bkey and Market.BundleByKey[bkey]
		local order = if bd then BUNDLE_AT[bkey] * 10 + (table.find(bd.Items, "Glove:" .. g.Key) or 0) else 10000 + gi
		local rar = SkinCfg.Rarities[g.Rarity or ""]
		local col = if bd then bd.Color elseif rar then rar.Color else g.Color
		local card = new("Frame", { Name = "Glove" .. g.Key, LayoutOrder = order, Size = UDim2.fromOffset(QUARTER, GH), BackgroundColor3 = CARD_BG, BorderSizePixel = 0, ClipsDescendants = true, Parent = gloveBody })
		local stroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = col, Transparency = 0.7, Thickness = 2, Parent = card })
		backdrop(card, col, g.Image, Vector2.new(QUARTER, GH))
		local vp = new("ViewportFrame", { Position = UDim2.fromOffset(10, 70), Size = UDim2.fromOffset(QUARTER - 20, 170), BackgroundTransparency = 1, ZIndex = 3, Parent = card })
		GlovePreview.show(vp, g, 0.1)
		shadowed({ Text = g.Name, TextSize = 40, TextXAlignment = LEFT, Position = UDim2.fromOffset(20, 10), Size = UDim2.fromOffset(QUARTER - 40, 44), ZIndex = 4, Parent = card })
		shadowed({ Text = (if rar then rar.Name .. " " else "") .. (if g.Pattern then g.Pattern .. " " else "") .. "GLOVES", TextSize = 16, TextColor3 = if rar then rar.Color else Theme.Khaki, TextXAlignment = LEFT, Position = UDim2.fromOffset(22, 54), Size = UDim2.fromOffset(QUARTER - 40, 20), ZIndex = 4, Parent = card })
		if bd then
			local tag = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 16), Size = UDim2.fromOffset(110, 26), BackgroundColor3 = bd.Color, BorderSizePixel = 0, ZIndex = 4, Parent = card })
			txt({ Text = bd.Name, TextSize = 16, TextColor3 = Theme.Ink, Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = tag })
			hop(tag)
		end
		local b, set = priceButton(card, UDim2.fromOffset(QUARTER - 20 - 240, GH - 70), Vector2.new(240, 56), 5)
		lift(card, stroke)
		b.Activated:Connect(function()
			local owned = g.Credits == 0 or ownedSet()["Glove:" .. g.Key]
			local worn = (player:GetAttribute("Gloves") or Market.DefaultGlove) == g.Key
			if bkey and not owned then
				Sfx.play("MenuClick")
				jumpToBundle(bkey, "Glove:" .. g.Key)
				return
			end
			if worn or (not owned and (g.Credits == nil or (player:GetAttribute("Credits") or 0) < g.Credits)) then
				if not owned and g.Credits then
					status("NOT ENOUGH CREDITS", true)
				end
				return
			end
			Sfx.play("MenuClick")
			if not owned then
				tapped = { card = card }
				arm("credits")
			end
			Net.fire("Market", owned and "wearGlove" or "glove", g.Key)
		end)
		table.insert(refresh, function(setO, credits)
			local owned = g.Credits == 0 or setO["Glove:" .. g.Key] == true
			ownedStamp(card, g.Credits ~= 0 and owned) -- (not on the free starter gloves)
			local worn = (player:GetAttribute("Gloves") or Market.DefaultGlove) == g.Key
			if worn then
				set("WEARING", false)
			elseif owned then
				set("WEAR", true, nil, GOLD, GOLD2)
			elseif bd then
				set("SEE BUNDLE", true, nil, bd.Color, bd.Color:Lerp(Theme.Ink, 0.35))
			elseif g.Credits then
				set(commas(g.Credits), credits >= g.Credits, "credits")
			else
				set("BATTLE PASS", false)
			end
			b:SetAttribute("Disabled", nil)
		end)
	end
end

-- ── XP + PASS: the battle pass, the 2x XP pass, the 1-hour boost (Robux), finishers coming soon
local boostBody = body("BOOSTS", false)
do
	local P = Market.Pass
	local premiumSkins = {}
	for _, t in P.Tiers do
		local k = t.Premium and string.match(t.Premium, "^Skin:(.+)$")
		if k and SKIN[k] then
			table.insert(premiumSkins, k)
		end
	end
	local function robuxAction(action)
		return function(rec)
			if rec.buy:GetAttribute("Disabled") then
				return
			end
			Sfx.play("MenuClick")
			status("CONFIRM IN THE ROBLOX PROMPT")
			arm("robux")
			Net.fire("Market", action)
		end
	end
	pack(boostBody, {
		{ kind = "Wide", build = function(row, i)
			local rec = offer(row, {
				id = "BattlePass", kind = "Wide", order = i, name = "BATTLE PASS", color = rgb(220, 60, 50), lines = {
					{ text = "SEASON " .. P.Season .. "  ·  " .. P.Name },
					{ text = #P.Tiers .. " PREMIUM TIER REWARDS" },
					{ text = #premiumSkins .. " PREMIUM SKINS + GLOVES" },
					{ text = "" },
				}, price = true,
				art = function(card, pos)
					-- a fan of the premium skins
					local s = 120
					for k = 1, math.min(5, #premiumSkins) do
						local f = swatch(card, premiumSkins[k], UDim2.fromOffset(pos.X.Offset + 30 + (k - 1) * (s - 18), pos.Y.Offset + 40 + (k % 2) * 22), s)
						if f then
							f.Rotation = (k - 3) * 5
						end
					end
				end,
				onBuy = robuxAction("premium"),
			})
			table.insert(refresh, function()
				local own = player:GetAttribute("PassPremium") == true
				ownedStamp(rec.card, own)
				rec.tag.Text = "ENDS IN " .. timeLeft(P.Until)
				local tier = Market.passTier(player:GetAttribute("PassXP") or 0)
				rec.strips[4].main.Text = "YOUR TIER  " .. tier .. " / " .. #P.Tiers
				rec.set(if own then "OWNED" else tostring(P.Premium.Robux), not own, if own then nil else "robux")
			end)
			shine(rec.card) -- (high value)
		end },
		{ kind = "Side", build = function(row, i)
			local rec = offer(row, {
				id = "XPPass", kind = "Side", order = i, name = Market.XPPass.Name, tag = "FOREVER", color = GOLD, lines = { { text = "DOUBLE XP" }, { text = "LEVEL + PASS XP" } }, price = true,
				art = function(card, pos, size)
					bigGlyph(card, "2x", GOLD, pos, size, 130)
				end,
				onBuy = robuxAction("xpPass"),
			})
			table.insert(refresh, function()
				local own = player:GetAttribute("XPPass") == true
				ownedStamp(rec.card, own)
				rec.set(if own then "OWNED" else tostring(Market.XPPass.Robux), not own, if own then nil else "robux")
			end)
		end },
		{ kind = "Half", build = function(row, i)
			local rec = offer(row, {
				id = "XPBoost", kind = "Half", order = i, name = Market.XPBoost.Name, color = rgb(120, 200, 90), lines = { { text = "DOUBLE XP" }, { text = "1 HOUR OF PLAY" }, { text = "STACKS ON PASS BOOSTS" } }, price = true,
				art = function(card, pos, size)
					bigGlyph(card, "1H", rgb(150, 230, 110), pos, size, 140)
				end,
				onBuy = robuxAction("xpBoost"),
			})
			table.insert(refresh, function()
				local left = (player:GetAttribute("XPBoostUntil") or 0) - os.time()
				rec.tag.Text = if left > 0 then "ACTIVE  ·  " .. timeLeft(os.time() + left) .. " LEFT" else "FOR AN HOUR OF PLAY"
				rec.set(tostring(Market.XPBoost.Robux), true, "robux")
			end)
		end },
		{ kind = "Half", build = function(row, i)
			local lines = {}
			for _, fz in Market.Finishers do
				table.insert(lines, { text = fz.Name, right = "SOON", rightColor = Theme.Khaki })
			end
			local rec = offer(row, { id = "Finishers", kind = "Half", order = i, name = "FINISHERS", tag = "COMING SOON", color = rgb(150, 110, 220), lines = lines })
			txt({ Text = "Kill effects for your last hit.", FontFace = Theme.Body, TextSize = 22, TextColor3 = Theme.Dim, TextXAlignment = LEFT, TextWrapped = true, Position = UDim2.fromOffset(28, 130), Size = UDim2.fromOffset(240, 80), ZIndex = 4, Parent = rec.card })
		end },
	})
end

-- ── CREDITS: the Robux packs as big cards, more Credits = a bigger pile (user 2026-12-10)
local packBody = body("CREDITS", true)
for i, pk in Market.CreditPacks do
	local H = 600 -- (the page's full height)
	local card = new("Frame", { Name = "Pack" .. i, LayoutOrder = i, Size = UDim2.fromOffset(QUARTER, H), BackgroundColor3 = CARD_BG, BorderSizePixel = 0, ClipsDescendants = true, Parent = packBody })
	local stroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = CREDIT, Transparency = 0.7, Thickness = 2, Parent = card })
	backdrop(card, CREDIT, pk.Image, Vector2.new(QUARTER, H))
	shadowed({ Text = commas(pk.Credits), TextSize = 72, Position = UDim2.fromOffset(0, 16), Size = UDim2.new(1, 0, 0, 78), ZIndex = 4, Parent = card })
	shadowed({ Text = "CREDITS", TextSize = 24, TextColor3 = CREDIT, Position = UDim2.fromOffset(0, 92), Size = UDim2.new(1, 0, 0, 28), ZIndex = 4, Parent = card })
	if pk.Bonus > 0 then
		local tag = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 126), Size = UDim2.fromOffset(170, 30), BackgroundColor3 = GOLD, BorderSizePixel = 0, ZIndex = 4, Parent = card })
		txt({ Text = "+" .. commas(pk.Bonus) .. " BONUS", TextSize = 20, TextColor3 = Theme.Ink, Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = tag })
		hop(tag)
	end
	if i == #Market.CreditPacks then
		local best = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(52, 52), Size = UDim2.fromOffset(240, 38), Rotation = -45, BackgroundColor3 = Theme.Alert, BorderSizePixel = 0, ZIndex = 6, Parent = card })
		txt({ Text = "BEST VALUE", TextSize = 22, Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = best })
		hop(best)
	end
	-- the pile grows with the pack
	if not (pk.Image and pk.Image ~= "") then
		-- a pyramid, bottom row first: 2 / 3+1 / 3+2+1 / 4+3+2+1 coins
		local rows = ({ { 2 }, { 3, 1 }, { 3, 2, 1 }, { 4, 3, 2, 1 } })[i] or { 4, 3, 2, 1 }
		for rowN, count in rows do
			for k = 1, count do
				local x = (k - (count + 1) / 2) * 66
				Icons.coin(82, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x, 0, 430 - (rowN - 1) * 52), ZIndex = 3 + rowN, Parent = card })
			end
		end
	end
	if pk.Shine then
		shine(card)
	end
	if pk.Sparkle then
		sparkle(card)
	end
	local b, set = priceButton(card, UDim2.new(0.5, -145, 0, H - 92), Vector2.new(290, 70), 5)
	set(tostring(pk.Robux), true, "robux")
	lift(card, stroke)
	b.Activated:Connect(function()
		Sfx.play("MenuClick")
		status("CONFIRM IN THE ROBLOX PROMPT")
		tapped = { card = card }
		arm("topup")
		Net.fire("Market", "credits", i)
	end)
end

-- ── movement: the bundle guns' skins take turns (staggered) and drift / bob (no full turn, user 2026-12-02); crates
-- turn slowly; items bob. Only the open page moves.
local clock = 0
RunService.RenderStepped:Connect(function(dt)
	if not page.Visible then
		return
	end
	clock += dt
	if countTo then
		shownCredits += (countTo - shownCredits) * math.min(1, dt * 6)
		if math.abs(countTo - shownCredits) < 1 then
			shownCredits, countTo = countTo, nil
			creditsText.TextColor3 = CREDIT
		end
		creditsText.Text = commas(math.round(shownCredits)) .. " CREDITS"
	end
	if tab == "FEATURED" then
		for _, c in cards do
			if not c.model or not c.vp or not c.vp.Parent then
				continue
			end
			c.at -= dt
			if c.at <= 0 and #c.skins > 0 then
				c.at = 2.6
				c.idx = c.idx % #c.skins + 1
				c.vp.Visible, c.gloveVp.Visible = true, false
				Skin.apply(c.model, c.skins[c.idx])
				for _, s in c.strips do
					s.s.BackgroundTransparency = if s.line.item == "Skin:" .. c.skins[c.idx] then 0.05 else 0.3
				end
			end
			local t = clock + c.t
			c.model:PivotTo(c.base * CFrame.new(0, math.sin(t * 1.3) * 0.04, 0) * CFrame.Angles(math.sin(t * 0.7) * 0.04, math.sin(t * 0.45) * 0.22, math.sin(t * 0.9) * 0.03))
			if c.gloveVp.Visible and c.glove and c.glove.Parent then
				c.glove:PivotTo(c.gloveBase * CFrame.Angles(math.sin(t * 0.7) * 0.05, math.sin(t * 0.45) * 0.12, 0))
			end
		end
	end
	local open = bodies[tab]
	for _, gl in glints do
		if not gl.card:IsDescendantOf(open) then
			continue
		end
		if gl.kind == "btn" then
			-- a quick glint across the BUY button every few seconds (not on a greyed one)
			local u = ((clock + gl.t) % 4.5) / 0.9
			gl.g.Offset = Vector2.new(if u <= 1 and not gl.card:GetAttribute("Disabled") then -1.5 + 3 * u else -1.5, 0)
		elseif gl.kind == "hop" then
			local u = ((clock + gl.t) % 4) / 0.5
			if u <= 1 then
				gl.scale.Scale = 1 + 0.16 * math.sin(u * math.pi)
				gl.card.Rotation = gl.rot + 5 * math.sin(u * math.pi * 2) * (1 - u)
			else
				gl.scale.Scale = 1
				gl.card.Rotation = gl.rot
			end
		elseif gl.kind == "shine" then
			-- the band crosses in SHINE_TIME, then waits (eased so it speeds through the middle)
			local u = math.clamp(((clock + gl.t) % SHINE_EVERY) / SHINE_TIME, 0, 1)
			u = u * u * (3 - 2 * u)
			gl.g.Offset = Vector2.new(-1.2 + 2.4 * u, 0)
		else
			-- a star: pops up, peaks, shrinks away, then moves somewhere new on the card
			local period = 2.2
			local cyc = (clock + gl.t) / period
			local k = math.floor(cyc)
			if gl.k ~= k then
				gl.k = k
				gl.h.Position = UDim2.fromScale(0.08 + math.random() * 0.84, 0.08 + math.random() * 0.7)
				gl.size = 0.55 + math.random() * 0.75
			end
			local u = cyc - k
			gl.scale.Scale = if u < 0.5 then math.sin(u / 0.5 * math.pi) * gl.size else 0
		end
	end
	for _, s in spinners do
		if not s.vp:IsDescendantOf(open) then
			continue
		end
		local t = clock + s.t
		if s.mode == "turn" then
			s.model:PivotTo(CFrame.new(s.centre) * CFrame.Angles(0, t * 0.5, 0) * CFrame.new(-s.centre) * s.base)
		else
			s.model:PivotTo(s.base * CFrame.new(0, math.sin(t * 1.3) * 0.03, 0) * CFrame.Angles(math.sin(t * 0.7) * 0.05, math.sin(t * 0.45) * 0.15, 0))
		end
	end
end)

-- ── the notification dot (user 2026-12-11): a pulsing red dot on the menu's SHOP button, and on the tab, while there's
-- something waiting for you: the free reward to claim (FEATURED) or crates to open (CRATES), or a gift that came in.
local function dot(parent: GuiObject, pos: UDim2, size: number)
	local d = new("Frame", { Name = "Dot", AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromOffset(size, size), BackgroundColor3 = Theme.Alert, BorderSizePixel = 0, Visible = false, ZIndex = 8, Parent = parent }, {
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		new("UIStroke", { Color = Theme.Ink, Thickness = 2 }),
	})
	-- a ring swelling out of it and fading, over and over
	local ring = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Alert, BorderSizePixel = 0, ZIndex = 7, Parent = d }, {
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
	})
	TweenService:Create(ring, TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, -1), { Size = UDim2.fromScale(2.6, 2.6), BackgroundTransparency = 1 }):Play()
	return d
end
local tabDot = {
	FEATURED = tabs.FEATURED and dot(tabs.FEATURED.b, UDim2.new(1, -16, 0, 14), 16),
	CRATES = tabs.CRATES and dot(tabs.CRATES.b, UDim2.new(1, -16, 0, 14), 16),
}
local giftWaiting = false
local shopDot -- (made with the SHOP button's dressing, at the bottom)
local function notify()
	local f = Market.Free
	local freeReady = (player:GetAttribute("FreeDay") or 0) < os.time() // f.Every
	local crates = false
	for n in string.gmatch(player:GetAttribute("Crates") or "", "%w+=(%d+)") do
		if (tonumber(n) or 0) > 0 then
			crates = true
		end
	end
	if tabDot.FEATURED then
		tabDot.FEATURED.Visible = freeReady or giftWaiting
	end
	if tabDot.CRATES then
		tabDot.CRATES.Visible = crates
	end
	if shopDot then
		shopDot.Visible = freeReady or crates or giftWaiting
	end
end

function draw()
	local set = ownedSet()
	local credits = player:GetAttribute("Credits") or 0
	if shownCredits == nil or not page.Visible then
		shownCredits, countTo = credits, nil
		creditsText.Text = commas(credits) .. " CREDITS"
	elseif credits ~= shownCredits then
		countTo = credits
		creditsText.TextColor3 = if credits < shownCredits then Theme.Alert else GOLD
	end
	notify()
	for key, t in tabs do
		local on = key == tab
		t.bar.Visible = on
		t.label.TextColor3 = if on then Theme.Text else rgb(196, 192, 182)
		t.b.BackgroundColor3 = if on then rgb(44, 45, 51) else rgb(30, 31, 35)
		t.stroke.Transparency = if on then 0.75 else 0.9
		bodies[key].Visible = on
	end
	for _, fn in refresh do
		fn(set, credits)
	end
end

getCredits.Activated:Connect(function()
	Sfx.play("MenuClick")
	tab = "CREDITS"
	draw()
end)

-- the purchase moment plays on the card you bought from, once the server says yes (a Robux prompt can take a while)
local function landed(e)
	if type(e) ~= "table" or e.crate or e.gift then
		return
	end
	local p = pending
	pending = nil
	if p and e.ok and os.clock() - p.t < 90 and page.Visible then
		purchaseMoment(p)
	end
end
Net.on("Market", function(e)
	-- (a crate's drop is shown in the crate room, not spoiled in the status line)
	status(if e.crate then "" else e.text or "", not e.ok)
	landed(e)
	-- a gift for you lands wherever you are (in a match too)
	if e.gift then
		giftWaiting = true
		notify()
		if not page.Visible then
			Notice.toast(e.text)
		end
	end
	if page.Visible then
		draw()
	end
end)
Net.on("Shop", function(e)
	landed(e)
	if page.Visible and type(e) == "table" and e.text then
		status(e.text, not e.ok)
		draw()
	end
end)
for _, attr in { "Owned", "Credits", "Money", "Crates", "Gloves", "XPPass", "PassPremium", "PassXP", "XPBoostUntil", "FreeDay" } do
	player:GetAttributeChangedSignal(attr):Connect(function()
		if page.Visible then
			draw()
		else
			notify()
		end
	end)
end
page:GetPropertyChangedSignal("Visible"):Connect(function()
	if page.Visible then
		giftWaiting = false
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
		else
			notify()
		end
	end
end)
back.Activated:Connect(function()
	Menu.show(nil)
end)
-- Menu.go("SHOP", opts) deep links (the locker's GET MORE, the home mini shop): opts = { tab?, bundle?, item?, claim? }.
-- item / claim open FEATURED scrolled to that card (the item card pops); claim then presses CLAIM if it's ready.
local jumpTo
Menu.on("SHOP", function(opts)
	Menu.show(page)
	if type(opts) == "table" then
		jumpTo(opts)
	end
end)

-- the menu's SHOP button stands out (user 2026-12-11: "too plain... not showing well"): a gold wash fading right, a
-- gold edge bar, gold text, the Credit token, a light glint sweeping across every few seconds, the biggest sale as a
-- red chip on the right, and the notification dot by the word.
do
	local b = Menu.buttons and Menu.buttons.SHOP
	if b then
		local label = b:FindFirstChildWhichIsA("TextLabel")
		new("Frame", { Name = "Wash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = GOLD, BorderSizePixel = 0, ZIndex = 0, Parent = b }, {
			new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.62), NumberSequenceKeypoint.new(0.7, 0.9), NumberSequenceKeypoint.new(1, 1) }) }),
		})
		new("Frame", { Name = "Edge", Size = UDim2.new(0, 6, 1, 0), BackgroundColor3 = GOLD, BorderSizePixel = 0, ZIndex = 2, Parent = b })
		local glintBand = new("Frame", { Name = "Glint", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 1, Parent = b })
		local glint = new("UIGradient", {
			Rotation = 15, Offset = Vector2.new(-1, 0),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, 0.7), NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1) }),
			Parent = glintBand,
		})
		task.spawn(function()
			while b.Parent do
				glint.Offset = Vector2.new(-1, 0)
				TweenService:Create(glint, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Offset = Vector2.new(1, 0) }):Play()
				task.wait(5)
			end
		end)
		if label then
			label.TextColor3 = GOLD
			label.ZIndex = 3
			-- (after the word, kept there as the hover slide moves it)
			local coin = Icons.coin(34, { AnchorPoint = Vector2.new(0, 0.5), ZIndex = 3, Parent = label })
			shopDot = dot(label, UDim2.new(), 16)
			local function place()
				-- (TextBounds is in screen px; the menu is scaled, so back to layout px)
				local k = if label.AbsoluteSize.X > 0 then label.AbsoluteSize.X / (b.Size.X.Offset - 22) else 1
				local w = label.TextBounds.X / k
				coin.Position = UDim2.new(0, w + 14, 0.5, 0)
				shopDot.Position = UDim2.new(0, w + 58, 0.5, -14)
			end
			label:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
			label:GetPropertyChangedSignal("TextBounds"):Connect(place)
			place()
		end
		local best = 0
		for _, bd in Market.Bundles do
			if os.time() < bd.Until then
				best = math.max(best, Market.salePct(bd))
			end
		end
		if best > 0 then
			local chip = new("Frame", { Name = "Sale", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(150, 34), BackgroundColor3 = Theme.Alert, BorderSizePixel = 0, ZIndex = 3, Parent = b })
			txt({ Text = "UP TO " .. best .. "% OFF", TextSize = 20, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = chip })
		end
		notify()
	end
end

-- CanvasPosition is in screen px, the rows' y in layout px (the menu is scaled to the window)
local function canvasScale(): number
	local h = featuredBody.Size.Y.Offset
	return if h > 0 and featuredBody.AbsoluteSize.Y > 0 then featuredBody.AbsoluteSize.Y / h else 1
end

-- SEE BUNDLE (a bundle glove): the FEATURED page scrolled to that bundle's card, the glove on its gun's place
jumpToBundle = function(bkey: string, item: string)
	tab = "FEATURED"
	draw()
	featuredBody.CanvasPosition = Vector2.new(0, (cardRows[bkey] or 0) * canvasScale())
	if cards[bkey] then
		cards[bkey].show(item)
	end
end

jumpTo = function(opts)
	if opts.bundle and Market.BundleByKey[opts.bundle] then
		return jumpToBundle(opts.bundle, opts.item)
	end
	local key = if opts.item then "Item:" .. opts.item elseif opts.claim then "Free" else nil
	tab = if key then "FEATURED" elseif opts.tab and bodies[opts.tab] then opts.tab else tab
	draw()
	if key and cardRows[key] then
		featuredBody.CanvasPosition = Vector2.new(0, cardRows[key] * canvasScale())
	end
	local card = opts.item and itemCards[opts.item]
	local sc = card and liftOf[card]
	if sc then
		task.delay(0.25, function()
			TweenService:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.03 }):Play()
			task.wait(0.2)
			TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end)
	end
	if opts.claim and claimFree then
		task.delay(0.4, claimFree)
	end
end

return page
