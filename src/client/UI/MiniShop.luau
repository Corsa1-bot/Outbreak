-- The home menu's mini shop, under the battle pass (user 2026-12-11: "the karambit in a box, and next to it a small box with
-- the credits that says FREE ... a mini shop to enter the main shop -> draw people's eyes"). Two cards in the shop's look:
--   * the offer: the Karambit lying in its foam case, a light sweeping across it, NEW tag hopping, its price. Click: the
--     SHOP opens on its card. Once you own it, the first featured bundle you don't own takes its place (Config/Market
--     Featured), so the box always shows something new.
--   * FREE CREDITS: a stack of Credits with a red FREE tag. Click: the SHOP opens on the free card and claims it; while
--     it's claimed it counts down to the next one.
-- Deep links go through Menu.go("SHOP", { item | bundle | claim }) (UI/SkinShop).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local W = require(script.Parent.Widgets)
local commas = require(script.Parent.Commas)
local Menu = require(script.Parent.Menu)
local Icons = require(script.Parent.ShopIcons)
local Models = require(script.Parent.Parent.Combat.Models)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Market = require(ReplicatedStorage.Shared.Config.Market)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local Skin = require(ReplicatedStorage.Shared.Modules.Skin)

local player = Players.LocalPlayer
local rgb = Color3.fromRGB
local LEFT = Enum.TextXAlignment.Left
local GOLD = Theme.Money
local CARD_BG = rgb(16, 17, 20)
local Y, H = 718, 196 -- under the pass box (Menu: y 134, 570 tall) in the menu's right column
local OFFER_W, FREE_W = 372, 174

local right = Menu.passBox and Menu.passBox.Parent
if not right then
	return {}
end

local function txt(props)
	props.Text = props.Text or ""
	return W.text(props)
end

local function shadowed(props)
	local shadow = table.clone(props)
	shadow.TextColor3 = Theme.Ink
	shadow.TextTransparency = 0.3
	shadow.Position = props.Position + UDim2.fromOffset(2, 3)
	local s = txt(shadow)
	local t = txt(props)
	t:GetPropertyChangedSignal("Text"):Connect(function()
		s.Text = t.Text
	end)
	return t
end

local function ownedSet()
	local set = {}
	for key in string.gmatch(player:GetAttribute("Owned") or "", "[^,]+") do
		set[key] = true
	end
	return set
end

-- a card: dark, its colour glowing up from the bottom, an accent line on top, the outline lighting on hover
local function card(x: number, w: number, color: Color3, name: string)
	local c = new("TextButton", {
		Name = name, Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(x, Y), Size = UDim2.fromOffset(w, H),
		BackgroundColor3 = CARD_BG, BorderSizePixel = 0, ClipsDescendants = true, Parent = right,
	})
	local stroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = color, Transparency = 0.55, Thickness = 2, Parent = c })
	local wash = new("Frame", { Name = "Wash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BorderSizePixel = 0, Parent = c }, {
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.92), NumberSequenceKeypoint.new(0.6, 0.72), NumberSequenceKeypoint.new(1, 0.55) }) }),
	})
	local accent = new("Frame", { Name = "Accent", Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = 2, Parent = c })
	local sc = new("UIScale", { Parent = c })
	c.MouseEnter:Connect(function()
		Sfx.play("MenuHover")
		TweenService:Create(sc, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.04 }):Play()
		TweenService:Create(stroke, Theme.Quick, { Transparency = 0.05 }):Play()
	end)
	c.MouseLeave:Connect(function()
		TweenService:Create(sc, Theme.Quick, { Scale = 1 }):Play()
		TweenService:Create(stroke, Theme.Quick, { Transparency = 0.55 }):Play()
	end)
	return c, function(col: Color3)
		stroke.Color = col
		wash.BackgroundColor3 = col
		accent.BackgroundColor3 = col
	end
end

-- a light band sweeping across a card every few seconds (the shop's shine)
local function shine(c: GuiObject, every: number, delay: number)
	local band = new("Frame", { Name = "Shine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 6, Parent = c })
	local g = new("UIGradient", {
		Rotation = 20, Offset = Vector2.new(-1, 0),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 1), NumberSequenceKeypoint.new(0.5, 0.74),
			NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = band,
	})
	task.spawn(function()
		task.wait(delay)
		while c.Parent do
			if c.Visible and right.Visible then
				g.Offset = Vector2.new(-1, 0)
				TweenService:Create(g, TweenInfo.new(2.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Offset = Vector2.new(1, 0) }):Play()
			end
			task.wait(every)
		end
	end)
end

-- a tag hops every few seconds (a quick pop + wiggle)
local function hop(tag: GuiObject, every: number)
	local sc = new("UIScale", { Parent = tag })
	local rot = tag.Rotation
	task.spawn(function()
		while tag.Parent do
			task.wait(every)
			if right.Visible then
				TweenService:Create(sc, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.22 }):Play()
				TweenService:Create(tag, TweenInfo.new(0.12), { Rotation = rot - 6 }):Play()
				task.wait(0.12)
				TweenService:Create(sc, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				TweenService:Create(tag, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Rotation = rot }):Play()
			end
		end
	end)
end

-- a model fitted in a viewport, seen along `look` (model space) with `up`
local function fit(vp: ViewportFrame, model: Model, look: Vector3, up: Vector3, margin: number)
	local cf, box = model:GetBoundingBox()
	local aspect = vp.Size.X.Offset / math.max(vp.Size.Y.Offset, 1)
	local dirW, upW = cf:VectorToWorldSpace(look.Unit), cf:VectorToWorldSpace(up.Unit)
	local rightW = dirW:Cross(upW).Unit
	local function extent(axis)
		local e = 0
		for _, a in { cf.RightVector * box.X, cf.UpVector * box.Y, cf.LookVector * box.Z } do
			e += math.abs(a:Dot(axis))
		end
		return e
	end
	local half = math.tan(math.rad(15))
	local dist = math.max(extent(rightW) / aspect, extent(upW)) / (2 * half) * margin + extent(dirW) / 2
	local cam = vp.CurrentCamera or Instance.new("Camera")
	cam.FieldOfView = 30
	cam.CFrame = CFrame.lookAt(cf.Position - dirW * dist, cf.Position, upW)
	cam.Parent = vp
	vp.CurrentCamera = cam
end

-- ── the offer card ───────────────────────────────────────────────────────────────────────────────────────────
local offer, offerColour = card(0, OFFER_W, GOLD, "MiniOffer")
-- the case: a dark foam bed with a lid rim, the item lying in it
local case = new("Frame", { Name = "Case", Position = UDim2.fromOffset(14, 60), Size = UDim2.fromOffset(OFFER_W - 28, 90), BackgroundColor3 = rgb(24, 22, 20), BorderSizePixel = 0, ZIndex = 2, Parent = offer }, {
	new("UIStroke", { Color = rgb(96, 86, 66), Thickness = 3 }),
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(rgb(46, 42, 36), rgb(14, 13, 12)) }),
})
for i = 0, 1 do
	-- the latches
	new("Frame", { Position = UDim2.new(0.25 + i * 0.5, -10, 0, -8), Size = UDim2.fromOffset(20, 12), BackgroundColor3 = rgb(150, 136, 100), BorderSizePixel = 0, ZIndex = 3, Parent = case })
end
local vp = new("ViewportFrame", { Position = UDim2.fromOffset(6, 2), Size = UDim2.fromOffset(OFFER_W - 40, 86), BackgroundTransparency = 1, ZIndex = 3, Parent = case })
vp.Ambient = rgb(160, 160, 160)
vp.LightColor = rgb(255, 255, 255)
vp.LightDirection = Vector3.new(-0.4, -1, -0.6)
local offerName = shadowed({ TextSize = 40, TextXAlignment = LEFT, Position = UDim2.fromOffset(14, 10), Size = UDim2.fromOffset(OFFER_W - 140, 46), ZIndex = 4, Parent = offer })
local tagBox = new("Frame", { Name = "Tag", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 16), Size = UDim2.fromOffset(110, 30), Rotation = 4, BackgroundColor3 = Theme.Alert, BorderSizePixel = 0, ZIndex = 7, Parent = offer })
local tagText = txt({ TextSize = 20, Size = UDim2.fromScale(1, 1), ZIndex = 7, Parent = tagBox })
hop(tagBox, 4)
local priceRow = new("Frame", { Position = UDim2.fromOffset(14, H - 40), Size = UDim2.fromOffset(OFFER_W - 28, 32), BackgroundTransparency = 1, ZIndex = 4, Parent = offer }, {
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
})
local cashIcon = Icons.cash(26, { LayoutOrder = 1, ZIndex = 4, Parent = priceRow })
local coinIcon = Icons.coin(26, { LayoutOrder = 1, ZIndex = 4, Parent = priceRow })
local priceText = txt({ LayoutOrder = 2, TextSize = 28, TextColor3 = GOLD, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 32), ZIndex = 4, Parent = priceRow })
new("UIStroke", { Color = Theme.Ink, Transparency = 0.4, Thickness = 1.5, Parent = priceText })
txt({ Text = "SHOP  ›", TextSize = 24, TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(14, H - 40), Size = UDim2.fromOffset(OFFER_W - 28, 32), ZIndex = 4, Parent = offer })
shine(offer, 6, 1)

local offerLink -- what a click opens
local offerShown -- "Item:Karambit" / "Bundle:Gilded": what the card shows now
local spinModel, spinBase, spinT = nil, nil, 0

local function showModel(key: string, skinKey: string?)
	for _, ch in vp:GetChildren() do
		if not ch:IsA("Camera") then
			ch:Destroy()
		end
	end
	local ok, model = pcall(Models.weapon, key)
	if not ok or not model then
		spinModel = nil
		return
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	model:PivotTo(CFrame.identity)
	if skinKey then
		Skin.apply(model, skinKey, key)
	end
	model.Parent = vp
	local _, box = model:GetBoundingBox()
	if box.X > box.Z then
		fit(vp, model, Vector3.new(0, -1, 0), Vector3.new(0, 0, -1), 1.08) -- a knife, lying in the case seen from above
	else
		fit(vp, model, Vector3.new(1, 0, 0), Vector3.new(0, 1, 0), 1.08)
	end
	spinModel, spinBase = model, model:GetPivot()
end

-- the first thing worth showing: the Karambit while you don't own it, then the first featured bundle you don't own
local function pickOffer(set)
	-- (items first: the Karambit leads while it's not yours, whatever the featured order)
	local order = {}
	for _, e in Market.Featured do
		if e.Item then
			table.insert(order, e)
		end
	end
	for _, e in Market.Featured do
		if e.Bundle then
			table.insert(order, e)
		end
	end
	for _, e in order do
		if e.Item then
			local it
			for _, s in Shop.Starters do
				if s.Key == e.Item then
					it = s
				end
			end
			if it and not set[it.Key] and it.Price > 0 then
				return { id = "Item:" .. it.Key, name = it.Name, tag = e.Tag or "NEW", model = it.Key, price = it.Price, cash = true, link = { item = it.Key }, color = e.Color or GOLD }
			end
		elseif e.Bundle then
			local b = Market.BundleByKey[e.Bundle]
			if b and os.time() < (b.Until or math.huge) then
				local all = true
				local skin
				for _, item in b.Items do
					if not set[item] then
						all = false
					end
					skin = skin or string.match(item, "^Skin:(.+)$")
				end
				if not all then
					local pct = Market.salePct(b)
					return {
						id = "Bundle:" .. b.Key, name = b.Name or b.Key, tag = if pct > 0 then pct .. "% OFF" else "BUNDLE", model = "Brigand", skin = skin,
						price = b.Credits, cash = false, link = { bundle = b.Key }, color = b.Color or GOLD,
					}
				end
			end
		end
	end
	return nil
end

local function drawOffer()
	local o = pickOffer(ownedSet())
	offer.Visible = o ~= nil
	if not o then
		return
	end
	offerLink = o.link
	if offerShown ~= o.id then
		offerShown = o.id
		showModel(o.model, o.skin)
	end
	offerName.Text = o.name
	tagText.Text = o.tag
	cashIcon.Visible = o.cash
	coinIcon.Visible = not o.cash
	priceText.Text = commas(o.price or 0)
	offerColour(o.color)
end

offer.Activated:Connect(function()
	if offerLink then
		Sfx.play("MenuClick")
		Menu.go("SHOP", offerLink)
	end
end)

-- ── FREE CREDITS ─────────────────────────────────────────────────────────────────────────────────────────────
local free = card(OFFER_W + 14, FREE_W, Icons.CREDIT, "MiniFree")
local f = Market.Free
local amount = string.match(f.Item, "^Credits:(%d+)$")
for i, p in { { -34, 10, 46 }, { 30, 14, 42 }, { -2, -6, 58 } } do
	Icons.coin(p[3], { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, p[1], 0, 92 + p[2]), ZIndex = 3 + (if i == 3 then 1 else 0), Parent = free })
end
shadowed({ Text = if amount then "+" .. amount else "FREE", TextSize = 34, Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 40), ZIndex = 5, Parent = free })
local freeLine = txt({ TextSize = 22, TextColor3 = Theme.Text, Position = UDim2.fromOffset(0, H - 42), Size = UDim2.new(1, 0, 0, 30), ZIndex = 5, Parent = free })
local freeTag = new("Frame", { Name = "FreeTag", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -30, 0, 22), Size = UDim2.fromOffset(74, 30), Rotation = 12, BackgroundColor3 = Theme.Alert, BorderSizePixel = 0, ZIndex = 7, Parent = free }, {
	new("UIStroke", { Color = Theme.Ink, Thickness = 2, Transparency = 0.3 }),
})
txt({ Text = "FREE", TextSize = 22, Size = UDim2.fromScale(1, 1), ZIndex = 7, Parent = freeTag })
hop(freeTag, 3)
shine(free, 6, 4)

local function drawFree()
	local period = os.time() // f.Every
	local claimed = (player:GetAttribute("FreeDay") or 0) >= period
	local left = (period + 1) * f.Every - os.time()
	freeTag.Visible = not claimed
	freeLine.Text = if claimed then ("BACK IN %dH %dM"):format(left // 3600, (left % 3600) // 60) else "CLAIM NOW"
	freeLine.TextColor3 = if claimed then Theme.Dim else GOLD
end

free.Activated:Connect(function()
	Sfx.play("MenuClick")
	Menu.go("SHOP", { claim = true })
end)

-- ── keep it current ──────────────────────────────────────────────────────────────────────────────────────────
local function draw()
	drawOffer()
	drawFree()
end
draw()
for _, a in { "Owned", "FreeDay" } do
	player:GetAttributeChangedSignal(a):Connect(draw)
end
task.spawn(function()
	while true do
		task.wait(30)
		draw()
	end
end)
-- the item turns a little in its case while the home screen shows
RunService.RenderStepped:Connect(function(dt)
	if spinModel and right.Visible and offer.Visible then
		spinT += dt
		local a = math.sin(spinT * 0.8) * 0.18
		spinModel:PivotTo(spinBase * CFrame.Angles(0, a, 0))
	end
end)

return {}
