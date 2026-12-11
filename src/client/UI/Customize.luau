-- CUSTOMIZE page (menu button) = the LOADOUT locker (user 2026-12-11 picked "A: locker slots" from three pitches: "rework
-- our customise like the shop ... keep the core way it works, just where to access things needs to change").
-- The board shows the whole kit at once, as shop-style cards: PRIMARY (the gun you spawn with), MELEE, GLOVES and ABILITY,
-- each with its item in 3D wearing its skin. Under them the ARMOURY (skin any weapon, one tile per class) and GET MORE (the
-- SHOP). Clicking a card opens its picker. Same rules as before: Config/Shop holds the items, Services/Shop checks every
-- buy, buy once keep forever; skins and gloves come from the SHOP (UI/SkinShop).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local W = require(script.Parent.Widgets)
local commas = require(script.Parent.Commas)
local Menu = require(script.Parent.Menu)
local Slant = require(script.Parent.Slant)
local Icons = require(script.Parent.ShopIcons)
local GlovePreview = require(script.Parent.GlovePreview)
local Models = require(script.Parent.Parent.Combat.Models)
local Notice = require(script.Parent.Notice)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Net = require(script.Parent.Parent.Net)
local Settings = require(script.Parent.Parent.Settings)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local SkinCfg = require(ReplicatedStorage.Shared.Config.Skins)
local Skin = require(ReplicatedStorage.Shared.Modules.Skin)
local Market = require(ReplicatedStorage.Shared.Config.Market)

local player = Players.LocalPlayer
local LEFT = Enum.TextXAlignment.Left
local RIGHT = Enum.TextXAlignment.Right
local rgb = Color3.fromRGB
local GOLD, GOLD2 = Theme.Money, rgb(238, 136, 28)
local GREEN, GREEN2 = rgb(132, 236, 78), rgb(52, 160, 40) -- EQUIP / BUY (the shop's BUY)
local GREY, GREY2 = rgb(78, 79, 84), rgb(54, 55, 60) -- equipped / can't
local INK = rgb(208, 52, 42) -- the stamp red (the shop's ACQUIRED)
local CARD_BG = rgb(16, 17, 20)
local ABILITY = rgb(255, 128, 48) -- the ability card's colour
local GAP = 14
local X0, WIDE = 90, 1740 -- the board's left edge and width (the shop's)
local SLOT_Y, SLOT_H = 214, 500
local SLOT_W = math.floor((WIDE - 3 * GAP) / 4)
local ARM_Y = SLOT_Y + SLOT_H + GAP
local ARM_H = 930 - ARM_Y

local page, content, back = W.page(Menu.root, "LOADOUT")

-- labels start blank (a TextLabel's default text is "Label")
local function txt(props)
	props.Text = props.Text or ""
	return W.text(props)
end

-- big white text with a dark drop shadow (card names, as in the shop)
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

-- ── Data ─────────────────────────────────────────────────────────────────────────────────────────────────────
local SKIN_BY = {}
for _, sk in SkinCfg.List do
	SKIN_BY[sk.Key] = sk
end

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

local function itemOf(key)
	for _, list in { Shop.Starters, Shop.Abilities } do
		for _, it in list do
			if it.Key == key then
				return it
			end
		end
	end
end

local function weaponName(key: string): string
	local it = itemOf(key)
	if it then
		return it.Name
	end
	local cfg = Weapons[key]
	return string.upper(type(cfg) == "table" and cfg.Name or key)
end

-- the skin on a weapon: its config + rarity ({ Name, Color }), or nil
local function skinOn(key: string)
	local sk = SKIN_BY[player:GetAttribute("Skin_" .. key) or ""]
	return sk, sk and SkinCfg.Rarities[sk.Rarity]
end

-- ── 3D views ─────────────────────────────────────────────────────────────────────────────────────────────────
local spin = {} -- [viewport] = { model, base, t, axis }: a slow sway while the page is open

local function litView(parent, pos: UDim2, size: UDim2, z: number?)
	local vp = new("ViewportFrame", { Position = pos, Size = size, BackgroundTransparency = 1, ZIndex = z or 3, Parent = parent })
	vp.Ambient = rgb(150, 150, 150)
	vp.LightColor = rgb(255, 255, 255)
	vp.LightDirection = Vector3.new(-0.4, -1, -0.6)
	return vp
end

-- the camera that frames a model's box, seen along `look` (model space) with `up`, a margin round it
local function fitModel(vp, model: Model, look: Vector3, up: Vector3, margin: number)
	local cf, box = model:GetBoundingBox()
	local size = Vector2.new(vp.Size.X.Offset, vp.Size.Y.Offset) -- (every view here is sized in offsets)
	local fov = 30
	local half = math.tan(math.rad(fov / 2))
	local aspect = size.X / math.max(size.Y, 1)
	local dirW = cf:VectorToWorldSpace(look.Unit)
	local upW = cf:VectorToWorldSpace(up.Unit)
	local right = dirW:Cross(upW).Unit
	local function extent(axis)
		local e = 0
		for _, a in { cf.RightVector * box.X, cf.UpVector * box.Y, cf.LookVector * box.Z } do
			e += math.abs(a:Dot(axis))
		end
		return e
	end
	local w, h, d = extent(right), extent(upW), extent(dirW)
	local dist = math.max(w / aspect, h) / (2 * half) * margin + d / 2
	local cam = vp.CurrentCamera or Instance.new("Camera")
	cam.FieldOfView = fov
	cam.CFrame = CFrame.lookAt(cf.Position - dirW * dist, cf.Position, upW)
	cam.Parent = vp
	vp.CurrentCamera = cam
end

-- a weapon's own model (its materials) wearing skin `skinKey`: guns from the side, knives lying flat seen from above.
-- Rebuilt only when the weapon or its skin changes.
local shown = {} -- [viewport] = "key|skin"
local function weaponView(vp: ViewportFrame, key: string, skinKey: string?, margin: number?)
	local want = key .. "|" .. tostring(skinKey)
	if shown[vp] == want then
		return
	end
	shown[vp] = want
	for _, ch in vp:GetChildren() do
		if not ch:IsA("Camera") then
			ch:Destroy()
		end
	end
	spin[vp] = nil
	local ok, model = pcall(Models.weapon, key)
	if not ok or not model then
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
	local flat = box.X > box.Z
	if flat then
		fitModel(vp, model, Vector3.new(0, -1, 0), Vector3.new(0, 0, -1), margin or 1.15)
	else
		fitModel(vp, model, Vector3.new(1, 0, 0), Vector3.new(0, 1, 0), margin or 1.15)
	end
	spin[vp] = { model = model, base = model:GetPivot(), t = math.random() * 6, axis = if flat then "X" else "Y" }
end

local function gloveView(vp: ViewportFrame, key: string)
	if shown[vp] == key then
		return
	end
	shown[vp] = key
	GlovePreview.show(vp, Market.GloveByKey[key] or Market.GloveByKey[Market.DefaultGlove], 0.1)
end

-- ── Ability icons: frame-built glyphs (no uploads): DASH chevrons, SLIDE speed lines, GROUND SLAM a down arrow onto
-- the floor with shock marks, SCREAM sound rings.
local function bar(parent, cx: number, cy: number, w: number, h: number, rot: number, col: Color3, z: number, tr: number?)
	return new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(w, h), Rotation = rot,
		BackgroundColor3 = col, BackgroundTransparency = tr or 0, BorderSizePixel = 0, ZIndex = z, Parent = parent,
	})
end

-- a chevron whose tip is at (x, y), arms of length a: dir "right" or "down"
local function chevron(parent, x: number, y: number, a: number, t: number, dir: string, col: Color3, z: number, tr: number?)
	local o = a * 0.354
	if dir == "right" then
		bar(parent, x - o, y - o, a, t, 45, col, z, tr)
		bar(parent, x - o, y + o, a, t, -45, col, z, tr)
	else
		bar(parent, x - o, y - o, a, t, 45, col, z, tr)
		bar(parent, x + o, y - o, a, t, -45, col, z, tr)
	end
end

local function abilityIcon(parent, key: string?, s: number, col: Color3, z: number)
	local f = new("Frame", { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(s, s), BackgroundTransparency = 1, ZIndex = z, Parent = parent })
	local t = math.max(4, math.floor(s * 0.075))
	if key == "Dash" then
		for i = 0, 2 do
			chevron(f, s * (0.42 + i * 0.2), s * 0.5, s * 0.36, t, "right", col, z, 0.55 - i * 0.27)
		end
	elseif key == "Slide" then
		for i, len in { 0.34, 0.24, 0.16 } do
			bar(f, s * (0.38 - len / 2), s * (0.36 + i * 0.1), s * len, t * 0.7, 0, col, z, 0.15 + i * 0.2)
		end
		chevron(f, s * 0.86, s * 0.5, s * 0.3, t, "right", col, z)
		bar(f, s * 0.5, s * 0.8, s * 0.86, t, 0, col, z)
	elseif key == "GroundSlam" then
		bar(f, s * 0.5, s * 0.3, t * 1.4, s * 0.34, 0, col, z)
		chevron(f, s * 0.5, s * 0.62, s * 0.3, t * 1.2, "down", col, z)
		bar(f, s * 0.5, s * 0.8, s * 0.84, t, 0, col, z)
		for _, side in { -1, 1 } do
			bar(f, s * (0.5 + side * 0.3), s * 0.62, s * 0.16, t * 0.7, side * -35, col, z, 0.2)
			bar(f, s * (0.5 + side * 0.4), s * 0.7, s * 0.12, t * 0.7, side * -20, col, z, 0.4)
		end
	elseif key == "Scream" then
		local cx = s * 0.26
		new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, s * 0.5), Size = UDim2.fromOffset(s * 0.18, s * 0.18), BackgroundColor3 = col, BorderSizePixel = 0, ZIndex = z, Parent = f }, {
			new("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		})
		-- only the right-hand side of each ring shows (a clip that starts right of the mouth)
		local clip = new("Frame", { Position = UDim2.fromOffset(cx + s * 0.12, 0), Size = UDim2.fromOffset(s, s), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = z, Parent = f })
		for i, r in { 0.24, 0.38, 0.52 } do
			new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(-s * 0.12, s * 0.5), Size = UDim2.fromOffset(s * r * 2, s * r * 2),
				BackgroundTransparency = 1, ZIndex = z, Parent = clip,
			}, {
				new("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
				new("UIStroke", { Color = col, Thickness = t, Transparency = (i - 1) * 0.25 }),
			})
		end
	else
		-- nothing on the key: an empty socket
		new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(s * 0.6, s * 0.6), BackgroundTransparency = 1, ZIndex = z, Parent = f }, {
			new("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			new("UIStroke", { Color = col, Thickness = t * 0.6, Transparency = 0.5 }),
		})
		bar(f, s * 0.5, s * 0.5, s * 0.3, t * 0.6, 45, col, z, 0.5)
	end
	return f
end

-- ── Card dressing (the shop's look): a dark card, its colour glowing behind the art, shades keeping the text readable,
-- a thin accent line on top, hover lift.
local function backdrop(card, color: Color3)
	local cg = new("CanvasGroup", { Name = "Backdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = CARD_BG, BorderSizePixel = 0, ZIndex = 1, Parent = card })
	local wash = new("Frame", { Name = "Wash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BorderSizePixel = 0, Parent = cg }, {
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(0.45, 0.6), NumberSequenceKeypoint.new(0.75, 0.8), NumberSequenceKeypoint.new(1, 0.95),
		}) }),
	})
	local pool = new("Frame", { Name = "Pool", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.66), Size = UDim2.fromScale(0.9, 0.22), BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.2), BackgroundTransparency = 0.8, BorderSizePixel = 0, Parent = cg }, {
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0, 1) }),
	})
	for i, x in { 0.12, 0.4, 0.62, 0.88 } do
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.5), Size = UDim2.new(0, 26 + (i % 3) * 30, 2.2, 0), Rotation = 24,
			BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.95, BorderSizePixel = 0, Parent = cg,
		})
	end
	new("Frame", { Name = "ShadeB", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = cg }, {
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.62, 1), NumberSequenceKeypoint.new(1, 0.3) }) }),
	})
	local accent = new("Frame", { Name = "Accent", Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = color, BorderSizePixel = 0, Parent = cg })
	return function(c: Color3)
		wash.BackgroundColor3 = c
		pool.BackgroundColor3 = c:Lerp(Color3.new(1, 1, 1), 0.2)
		accent.BackgroundColor3 = c
	end
end

local LIFT_IN = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local function lift(card: GuiObject, stroke: UIStroke?, rest: number?)
	local sc = new("UIScale", { Parent = card })
	local up = 1 + math.min(0.03, 12 / card.Size.X.Offset)
	card.MouseEnter:Connect(function()
		Sfx.play("MenuHover")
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

-- ── Header: the wallet top right, like the shop ──────────────────────────────────────────────────────────────
local subText = txt({ FontFace = Theme.Body, TextSize = 24, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(196, 160), Size = UDim2.fromOffset(900, 30), Parent = content })
local moneyText = txt({ TextSize = 58, TextColor3 = GOLD, TextXAlignment = RIGHT, Position = UDim2.fromOffset(1030, 48), Size = UDim2.fromOffset(800, 70), Parent = content })
new("UIStroke", { Color = Theme.Ink, Thickness = 2, Transparency = 0.2, Parent = moneyText })
local creditRow = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(1830, 122), Size = UDim2.fromOffset(700, 44), BackgroundTransparency = 1, Parent = content }, {
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
})
Icons.coin(38, { LayoutOrder = 1, Parent = creditRow })
local creditText = txt({ LayoutOrder = 2, TextSize = 34, TextColor3 = Icons.CREDIT, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 44), Parent = creditRow })

-- ── The board ────────────────────────────────────────────────────────────────────────────────────────────────
local board = new("Frame", { Name = "Board", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = content })
local openPicker -- (the pickers, below)

-- one slot card: label, big name, the item in 3D (or the ability glyph), an info line with a rarity bar, a CHANGE footer
local slots = {}
local function slotCard(i: number, slot: string, label: string)
	local card = new("TextButton", {
		Name = "Slot" .. slot, Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(X0 + (i - 1) * (SLOT_W + GAP), SLOT_Y),
		Size = UDim2.fromOffset(SLOT_W, SLOT_H), BackgroundColor3 = CARD_BG, BorderSizePixel = 0, ClipsDescendants = true, Parent = board,
	})
	local stroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Khaki, Transparency = 0.7, Thickness = 2, Parent = card })
	local recolour = backdrop(card, Theme.Khaki)
	txt({ Text = label, TextSize = 24, TextColor3 = Theme.Khaki, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, 18), Size = UDim2.fromOffset(SLOT_W - 48, 28), ZIndex = 4, Parent = card })
	local corner = txt({ FontFace = Theme.Body, TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = RIGHT, Position = UDim2.fromOffset(24, 20), Size = UDim2.fromOffset(SLOT_W - 48, 26), ZIndex = 4, Parent = card })
	local name = shadowed({ TextSize = 56, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(24, 46), Size = UDim2.fromOffset(SLOT_W - 48, 64), ZIndex = 4, Parent = card })
	local art = new("Frame", { Name = "Art", Position = UDim2.fromOffset(12, 118), Size = UDim2.fromOffset(SLOT_W - 24, 250), BackgroundTransparency = 1, ZIndex = 3, Parent = card })
	local vp = litView(art, UDim2.new(), UDim2.fromOffset(SLOT_W - 24, 250), 3)
	local rarityBar = new("Frame", { Position = UDim2.fromOffset(24, 384), Size = UDim2.fromOffset(5, 52), BackgroundColor3 = Theme.Khaki, BorderSizePixel = 0, ZIndex = 4, Parent = card })
	local infoLabel = txt({ FontFace = Theme.Body, TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(40, 382), Size = UDim2.fromOffset(SLOT_W - 64, 22), ZIndex = 4, Parent = card })
	local info = txt({ TextSize = 30, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(40, 402), Size = UDim2.fromOffset(SLOT_W - 64, 36), ZIndex = 4, Parent = card })
	local foot = new("Frame", { Name = "Foot", Position = UDim2.fromOffset(0, SLOT_H - 52), Size = UDim2.fromOffset(SLOT_W, 52), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 4, Parent = card })
	local count = txt({ FontFace = Theme.Body, TextSize = 19, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, 0), Size = UDim2.fromOffset(SLOT_W - 48, 52), ZIndex = 5, Parent = foot })
	local change = txt({ Text = "CHANGE", TextSize = 24, TextColor3 = Theme.Khaki, TextXAlignment = RIGHT, Position = UDim2.fromOffset(24, 0), Size = UDim2.fromOffset(SLOT_W - 76, 52), ZIndex = 5, Parent = foot })
	local arrow = new("Frame", { Position = UDim2.fromOffset(SLOT_W - 44, 14), Size = UDim2.fromOffset(24, 24), BackgroundTransparency = 1, ZIndex = 5, Parent = foot })
	chevron(arrow, 18, 12, 12, 4, "right", Theme.Khaki, 5)
	lift(card, stroke)
	card.MouseEnter:Connect(function()
		TweenService:Create(foot, Theme.Quick, { BackgroundTransparency = 0.1 }):Play()
	end)
	card.MouseLeave:Connect(function()
		TweenService:Create(foot, Theme.Quick, { BackgroundTransparency = 0.35 }):Play()
	end)
	card.Activated:Connect(function()
		Sfx.play("MenuClick")
		if openPicker then
			openPicker(slot)
		end
	end)
	local s = { card = card, stroke = stroke, recolour = recolour, corner = corner, name = name, art = art, vp = vp, rarityBar = rarityBar, infoLabel = infoLabel, info = info, count = count, change = change }
	slots[slot] = s
	return s
end

slotCard(1, "Gun", "PRIMARY")
slotCard(2, "Knife", "MELEE")
slotCard(3, "Gloves", "GLOVES")
slotCard(4, "Ability", "ABILITY")

-- ARMOURY: skin any weapon. One tile per class (Config/Shop SkinGroups): its first weapon in its skin, how many wear one.
local ARM_W = WIDE - SLOT_W - GAP
local armoury = new("TextButton", {
	Name = "Armoury", Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(X0, ARM_Y), Size = UDim2.fromOffset(ARM_W, ARM_H),
	BackgroundColor3 = CARD_BG, BorderSizePixel = 0, ClipsDescendants = true, Parent = board,
})
local armStroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Khaki, Transparency = 0.7, Thickness = 2, Parent = armoury })
backdrop(armoury, rgb(120, 130, 120))
shadowed({ Text = "ARMOURY", TextSize = 44, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, 12), Size = UDim2.fromOffset(300, 50), ZIndex = 4, Parent = armoury })
local armSub = txt({ FontFace = Theme.Body, TextSize = 19, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(250, 24), Size = UDim2.fromOffset(700, 30), ZIndex = 4, Parent = armoury })
local classTiles = {}
local TILE_N = #Shop.SkinGroups
local TILE_W = math.floor((ARM_W - 48 - (TILE_N - 1) * 10) / TILE_N)
for gi, g in Shop.SkinGroups do
	local b = new("TextButton", {
		Name = "Class" .. g.Name, Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(24 + (gi - 1) * (TILE_W + 10), 70), Size = UDim2.fromOffset(TILE_W, ARM_H - 88),
		BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = 4, Parent = armoury,
	})
	local st = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Text, Transparency = 0.88, Parent = b })
	local vp = litView(b, UDim2.fromOffset(6, 4), UDim2.fromOffset(TILE_W - 12, ARM_H - 88 - 44), 5)
	txt({ Text = g.Name, TextSize = 19, TextXAlignment = LEFT, Position = UDim2.fromOffset(8, ARM_H - 88 - 38), Size = UDim2.fromOffset(TILE_W - 16, 22), ZIndex = 5, Parent = b })
	local n = txt({ FontFace = Theme.Body, TextSize = 16, TextColor3 = Theme.Dim, TextXAlignment = RIGHT, Position = UDim2.fromOffset(8, ARM_H - 88 - 38), Size = UDim2.fromOffset(TILE_W - 16, 22), ZIndex = 5, Parent = b })
	local track = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = Theme.Text, BackgroundTransparency = 0.88, BorderSizePixel = 0, ZIndex = 5, Parent = b })
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.Khaki, BorderSizePixel = 0, ZIndex = 5, Parent = track })
	lift(b, st, 0.88)
	b.Activated:Connect(function()
		Sfx.play("MenuClick")
		if openPicker then
			openPicker("Armoury", gi)
		end
	end)
	classTiles[gi] = { b = b, vp = vp, n = n, fill = fill, g = g }
end
lift(armoury, armStroke)
armoury.Activated:Connect(function()
	Sfx.play("MenuClick")
	if openPicker then
		openPicker("Armoury", 1)
	end
end)

-- GET MORE: the shop (skins come from crates and bundles, gloves from the glove tab)
local more = new("TextButton", {
	Name = "GetMore", Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(X0 + WIDE - SLOT_W, ARM_Y), Size = UDim2.fromOffset(SLOT_W, ARM_H),
	BackgroundColor3 = CARD_BG, BorderSizePixel = 0, ClipsDescendants = true, Parent = board,
})
local moreStroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = GOLD, Transparency = 0.7, Thickness = 2, Parent = more })
backdrop(more, GOLD)
shadowed({ Text = "GET MORE", TextSize = 44, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, 12), Size = UDim2.fromOffset(260, 50), ZIndex = 4, Parent = more })
txt({ Text = "SKINS · GLOVES · CRATES", FontFace = Theme.Body, TextSize = 19, TextColor3 = Theme.Text, TextXAlignment = LEFT, Position = UDim2.fromOffset(24, 62), Size = UDim2.fromOffset(260, 26), ZIndex = 4, Parent = more })
Icons.crate(118, rgb(196, 160, 90), { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -18, 0.5, -6), ZIndex = 4, Parent = more })
local moreBtn, moreC = Slant.button({ Position = UDim2.fromOffset(24, ARM_H - 78), Size = UDim2.fromOffset(210, 58), Color = GOLD, Color2 = GOLD2, Slant = 16, Stripes = 2, ZIndex = 5, Parent = more })
txt({ Text = "SHOP", TextSize = 34, TextColor3 = Theme.Ink, Size = UDim2.fromScale(1, 1), ZIndex = 7, Parent = moreC })
lift(more, moreStroke)
local function toShop()
	Sfx.play("MenuClick")
	Menu.go("SHOP", { tab = "CRATES" })
end
more.Activated:Connect(toShop)
moreBtn.Activated:Connect(toShop)

-- ── Redraw the board from the attrs ──────────────────────────────────────────────────────────────────────────
local function countOwned(list, slot, set)
	local have, all = 0, 0
	for _, it in list do
		if slot == nil or it.Slot == slot then
			all += 1
			if owns(it, set) then
				have += 1
			end
		end
	end
	return have, all
end

local function drawBoard()
	local set = ownedSet()
	moneyText.Text = "$" .. commas(player:GetAttribute("Money") or 0)
	creditText.Text = commas(player:GetAttribute("Credits") or 0) .. " CREDITS"
	subText.Text = "LEVEL " .. (player:GetAttribute("Level") or 1) .. "  ·  YOUR KIT. CLICK A CARD TO CHANGE IT"

	-- guns + knives: the item in its skin, the skin's rarity colours the card
	for _, slot in { "Gun", "Knife" } do
		local s = slots[slot]
		local key = player:GetAttribute("Start" .. slot) or Shop.Defaults[slot]
		local sk, rar = skinOn(key)
		local col = if rar then rar.Color else Theme.Khaki
		s.name.Text = weaponName(key)
		s.corner.Text = if slot == "Gun" then "YOU SPAWN WITH" else "KNIFE SLOT"
		weaponView(s.vp, key, sk and sk.Key, if slot == "Gun" then 1.1 else 1.05)
		s.recolour(col)
		s.stroke.Color = col
		s.rarityBar.BackgroundColor3 = col
		s.infoLabel.Text = if rar then "SKIN  ·  " .. rar.Name else "SKIN"
		s.info.Text = if sk then sk.Name else "NO SKIN"
		s.info.TextColor3 = if sk then col else Theme.Dim
		local have, all = countOwned(Shop.Starters, slot, set)
		s.count.Text = have .. " OF " .. all .. " OWNED"
	end

	-- gloves
	do
		local s = slots.Gloves
		local key = player:GetAttribute("Gloves") or Market.DefaultGlove
		local g = Market.GloveByKey[key] or Market.GloveByKey[Market.DefaultGlove]
		local rar = g and SkinCfg.Rarities[g.Rarity or ""]
		local col = if rar then rar.Color else Theme.Khaki
		s.name.Text = g and g.Name or "STANDARD"
		s.corner.Text = "ON YOUR HANDS"
		gloveView(s.vp, key)
		s.recolour(col)
		s.stroke.Color = col
		s.rarityBar.BackgroundColor3 = col
		s.infoLabel.Text = "RARITY"
		s.info.Text = if rar then rar.Name else "BASIC"
		s.info.TextColor3 = col
		local have = 0
		for _, gl in Market.Gloves do
			if gl.Credits == 0 or set["Glove:" .. gl.Key] then
				have += 1
			end
		end
		s.count.Text = have .. " OF " .. #Market.Gloves .. " OWNED"
	end

	-- ability: the glyph, the key it's on
	do
		local s = slots.Ability
		local key = player:GetAttribute("StartAbility")
		local it = key and itemOf(key)
		local col = if it then ABILITY else Theme.Dim
		s.name.Text = if it then it.Name else "NONE"
		s.corner.Text = "KEY  [" .. Settings.key("KeyAbility").Name:upper() .. "]"
		if shown[s.art] ~= tostring(key) then
			shown[s.art] = tostring(key)
			local old = s.art:FindFirstChild("Icon")
			if old then
				old:Destroy()
			end
			abilityIcon(s.art, if it then key else nil, 200, if it then Theme.Text else Theme.Dim, 4)
		end
		s.recolour(if it then ABILITY else Theme.Khaki)
		s.stroke.Color = if it then ABILITY else Theme.Khaki
		s.rarityBar.BackgroundColor3 = col
		s.infoLabel.Text = if it then "ON YOUR ABILITY KEY" else "NOTHING EQUIPPED"
		s.info.Text = if it then (it.Blurb or "") else "PICK ONE YOU OWN"
		s.info.TextColor3 = if it then Theme.Text else Theme.Dim
		s.info.TextSize = if it then 20 else 30
		local have, all = countOwned(Shop.Abilities, nil, set)
		s.count.Text = have .. " OF " .. all .. " OWNED"
	end

	-- armoury
	local skinned, total = 0, 0
	for _, t in classTiles do
		local n = 0
		for _, key in t.g.Keys do
			total += 1
			if skinOn(key) then
				n += 1
				skinned += 1
			end
		end
		t.n.Text = n .. "/" .. #t.g.Keys
		t.fill.Size = UDim2.fromScale(n / math.max(1, #t.g.Keys), 1)
		-- the class's picture: its first skinned weapon, else its first weapon
		local show = t.g.Keys[1]
		for _, key in t.g.Keys do
			if skinOn(key) then
				show = key
				break
			end
		end
		local sk = skinOn(show)
		weaponView(t.vp, show, sk and sk.Key, 1.05)
	end
	armSub.Text = "SKIN ANY WEAPON  ·  " .. skinned .. " OF " .. total .. " SKINNED"
end

-- ── The pickers (a card clicked): the choices on the left, a big preview on the right with a slanted action button.
-- Clicking an owned item equips it straight away (as before); a locked one is previewed and the button says BUY.
-- PRIMARY / MELEE: the starters of that slot, then the skins you own for the picked one (EQUIP ON ALL). ARMOURY: a tab
-- per weapon class, its weapons, the skins. GLOVES: the pairs you own. ABILITY: the four, click the equipped one again
-- to take it off.
local picker = new("Frame", { Name = "Picker", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = content })
local LW = 1040 -- the choices' width
local PX, PW = X0 + LW + GAP, WIDE - LW - GAP -- the preview card
local P_H = 930 - SLOT_Y
local IW = LW - 16 -- inside the scroll bar
local mode, sel, classIdx = nil, nil, 1 -- the open picker ("Gun" | "Knife" | "Gloves" | "Ability" | "Armoury"), the previewed key, the ARMOURY tab
local SLOT_NAME = { Gun = "PRIMARY", Knife = "MELEE", Gloves = "GLOVES", Ability = "ABILITY", Armoury = "ARMOURY" }
local SLOT_LINE = {
	Gun = "THE GUN YOU SPAWN WITH, AND ITS SKIN", Knife = "WHAT SITS IN YOUR KNIFE SLOT, AND ITS SKIN", Gloves = "THE PAIRS YOU OWN. CLICK ONE TO WEAR IT",
	Ability = "ONE ON YOUR ABILITY KEY. CLICK THE EQUIPPED ONE AGAIN TO TAKE IT OFF", Armoury = "SKIN ANY WEAPON WITH THE SKINS YOU OWN",
}

-- a rubber stamp like the shop's ACQUIRED: double red border, red text, tilted. pop = it slams on (2.2x -> 1x)
local function stampOn(parent, text: string, w: number, h: number, pos: UDim2, z: number, pop: boolean?)
	local box = new("Frame", {
		Name = "Stamp", AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromOffset(w, h), Rotation = -8,
		BackgroundColor3 = INK, BackgroundTransparency = 0.88, BorderSizePixel = 0, ZIndex = z, Parent = parent,
	})
	new("UIStroke", { Color = INK, Thickness = math.max(2, h * 0.07), Parent = box })
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -h * 0.24, 1, -h * 0.24), BackgroundTransparency = 1, ZIndex = z, Parent = box }, {
		new("UIStroke", { Color = INK, Thickness = math.max(1, h * 0.035) }),
	})
	txt({ Text = text, TextSize = math.floor(h * 0.62), TextColor3 = INK, Size = UDim2.fromScale(1, 1), ZIndex = z, Parent = box })
	if pop then
		local sc = new("UIScale", { Scale = 2.2, Parent = box })
		TweenService:Create(sc, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 1 }):Play()
		task.delay(0.16, function()
			Sfx.play("CrateClunk")
		end)
	end
	return box
end

-- the left: one scrolling column, rebuilt when what it shows changes
local list = new("ScrollingFrame", {
	Name = "Choices", Position = UDim2.fromOffset(X0, SLOT_Y), Size = UDim2.fromOffset(LW, P_H), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 6, ScrollBarImageColor3 = GOLD, ScrollingDirection = Enum.ScrollingDirection.Y, VerticalScrollBarInset = Enum.ScrollBarInset.Always,
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = picker,
}, {
	new("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }),
	-- (room for the cards' outlines and their hover lift, which a scroll frame clips)
	new("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 12) }),
})

-- the right: the preview card
local pv = new("Frame", { Name = "Preview", Position = UDim2.fromOffset(PX, SLOT_Y), Size = UDim2.fromOffset(PW, P_H), BackgroundColor3 = CARD_BG, BorderSizePixel = 0, ClipsDescendants = true, Parent = picker })
local pvStroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Khaki, Transparency = 0.5, Thickness = 2, Parent = pv })
local pvRecolour = backdrop(pv, Theme.Khaki)
local pvKind = txt({ TextSize = 24, TextColor3 = Theme.Khaki, TextXAlignment = LEFT, Position = UDim2.fromOffset(28, 20), Size = UDim2.fromOffset(PW - 56, 28), ZIndex = 4, Parent = pv })
local pvName = shadowed({ TextSize = 72, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(28, 48), Size = UDim2.fromOffset(PW - 56, 80), ZIndex = 4, Parent = pv })
local pvArt = new("Frame", { Name = "Art", Position = UDim2.fromOffset(16, 130), Size = UDim2.fromOffset(PW - 32, 270), BackgroundTransparency = 1, ZIndex = 3, Parent = pv })
local pvGun = litView(pvArt, UDim2.new(), UDim2.fromOffset(PW - 32, 270), 3)
local pvGlove = litView(pvArt, UDim2.new(), UDim2.fromOffset(PW - 32, 270), 3)
local pvSkin = txt({ TextSize = 30, TextXAlignment = LEFT, Position = UDim2.fromOffset(28, 410), Size = UDim2.fromOffset(PW - 56, 36), ZIndex = 4, Parent = pv })
local pvBlurb = txt({ FontFace = Theme.Body, TextSize = 21, TextColor3 = Theme.Text, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Position = UDim2.fromOffset(28, 448), Size = UDim2.fromOffset(PW - 56, 60), ZIndex = 4, Parent = pv })
local pvBars = {}
for i, label in { "DAMAGE", "FIRE RATE", "MAGAZINE" } do
	local y = 504 + (i - 1) * 34
	local holder = new("Frame", { Position = UDim2.fromOffset(28, y), Size = UDim2.fromOffset(PW - 56, 26), BackgroundTransparency = 1, ZIndex = 4, Parent = pv })
	txt({ Text = label, FontFace = Theme.Body, TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Size = UDim2.fromOffset(130, 26), ZIndex = 4, Parent = holder })
	local track = new("Frame", { Position = UDim2.fromOffset(140, 10), Size = UDim2.new(1, -220, 0, 6), BackgroundColor3 = Theme.Text, BackgroundTransparency = 0.86, BorderSizePixel = 0, ZIndex = 4, Parent = holder })
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.Khaki, BorderSizePixel = 0, ZIndex = 4, Parent = track })
	local value = txt({ FontFace = Theme.Body, TextSize = 18, TextXAlignment = RIGHT, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(70, 26), ZIndex = 4, Parent = holder })
	pvBars[i] = { holder = holder, fill = fill, value = value }
end
local actBtn, actC, actColour, actGleam = Slant.button({ Position = UDim2.fromOffset(28, P_H - 100), Size = UDim2.fromOffset(PW - 56, 76), Color = GREEN, Color2 = GREEN2, Slant = 22, Stripes = 3, Shimmer = true, ZIndex = 5, Parent = pv })
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder, Parent = actC })
local actCash = Icons.cash(40, { LayoutOrder = 1, ZIndex = 7, Parent = actC })
local actLabel = txt({ LayoutOrder = 2, TextSize = 44, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 76), ZIndex = 7, Parent = actC })
new("UIStroke", { Color = Theme.Ink, Transparency = 0.55, Thickness = 1.5, Parent = actLabel })
local action -- what the button does now (nil = nothing)
local function setAction(text: string, on: boolean, cash: boolean?, fn: (() -> ())?)
	actLabel.Text = text
	actCash.Visible = cash == true
	actColour(if on then GREEN else GREY, if on then GREEN2 else GREY2)
	actBtn:SetAttribute("Disabled", (not on) or nil)
	action = if on then fn else nil
end
actBtn.Activated:Connect(function()
	if action then
		Sfx.play("MenuClick")
		action()
	end
end)
-- the idle glint across EQUIP / BUY while it can be pressed (the shop's)
task.spawn(function()
	while true do
		task.wait(4.5)
		if picker.Visible and action and actGleam then
			actGleam.Offset = Vector2.new(-1.5, 0)
			TweenService:Create(actGleam, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Offset = Vector2.new(1.5, 0) }):Play()
		end
	end
end)

local lastBuy -- the key whose BUY is waiting on the server (an ability is equipped once it's yours)
local function buy(key: string)
	lastBuy = key
	Net.fire("Shop", "buy", { key })
end

local marks = {} -- closures that restyle the built choices from the attrs (a skin worn, a card equipped...)
local built -- what the column was built for
local drawPicker

local function pick(key)
	sel = key
	drawPicker()
end

local function header(text: string, order: number)
	return txt({ Text = text, TextSize = 28, TextColor3 = Theme.Khaki, TextXAlignment = LEFT, LayoutOrder = order, Size = UDim2.fromOffset(IW, 34), Parent = list })
end

local function selStroke(card, stroke, on: boolean)
	stroke.Color = if on then GOLD else Theme.Text
	stroke.Thickness = if on then 3 else 1
	stroke.Transparency = if on then 0 else 0.86
	card.BackgroundColor3 = if on then rgb(34, 33, 28) else Theme.Panel
end

-- a row of weapon cards: the starters of a slot, or a class's weapons
local function weaponRow(keys, order: number, h: number)
	local n = #keys
	local w = if n <= 3 then math.floor((IW - 20) / 3) else math.floor((IW - (n - 1) * 10) / n)
	local row = new("Frame", { LayoutOrder = order, Size = UDim2.fromOffset(IW, h), BackgroundTransparency = 1, Parent = list }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	for i, key in keys do
		local it = itemOf(key)
		local card = new("TextButton", { Name = key, LayoutOrder = i, Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(w, h), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = row })
		local stroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Text, Transparency = 0.86, Parent = card })
		local vp = litView(card, UDim2.fromOffset(8, 6), UDim2.fromOffset(w - 16, h - 62), 2)
		txt({ Text = weaponName(key), TextSize = if w > 200 then 26 else 20, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(12, h - 56), Size = UDim2.fromOffset(w - 24, 28), ZIndex = 2, Parent = card })
		local line = txt({ FontFace = Theme.Body, TextSize = 17, TextColor3 = Theme.Dim, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(12, h - 30), Size = UDim2.fromOffset(w - 24, 22), ZIndex = 2, Parent = card })
		local banner = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(120, 30), BackgroundColor3 = GOLD, BorderSizePixel = 0, ZIndex = 3, Visible = false, Parent = card })
		local bannerText = txt({ TextSize = 21, TextColor3 = Theme.Ink, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = banner })
		local stamp
		lift(card, nil)
		card.Activated:Connect(function()
			Sfx.play("MenuClick")
			-- an owned starter equips straight away (as before); the rest just preview
			if it and (mode == "Gun" or mode == "Knife") and owns(it, ownedSet()) and (player:GetAttribute("Start" .. it.Slot) or Shop.Defaults[it.Slot]) ~= key then
				Net.fire("Shop", "equip", it.Slot, key)
			end
			pick(key)
		end)
		table.insert(marks, function(set)
			local sk, rar = skinOn(key)
			weaponView(vp, key, sk and sk.Key, 1.1)
			local starter = it ~= nil and (mode == "Gun" or mode == "Knife")
			local locked = starter and not owns(it, set)
			banner.Visible = locked
			bannerText.Text = "$" .. commas(it and it.Price or 0)
			line.Text = if sk then sk.Name elseif locked then "LOCKED" else "NO SKIN"
			line.TextColor3 = if rar then rar.Color else Theme.Dim
			selStroke(card, stroke, sel == key)
			local equipped = starter and (player:GetAttribute("Start" .. it.Slot) or Shop.Defaults[it.Slot]) == key
			if equipped and not stamp then
				stamp = stampOn(card, "EQUIPPED", 132, 34, UDim2.new(1, -78, 0, 28), 4)
			elseif stamp and not equipped then
				stamp:Destroy()
				stamp = nil
			end
		end)
	end
end

-- the skins you own for one weapon: NONE, each owned skin (best first), GET SKINS; EQUIP ON ALL on the header
local CHIP = Vector2.new(118, 128)
local RANK = { Exclusive = 6, Legendary = 5, Epic = 4, Unique = 3, Uncommon = 2, Basic = 1 }
local function skinGrid(weapon: string, order: number, set)
	local head = new("Frame", { LayoutOrder = order, Size = UDim2.fromOffset(IW, 50), BackgroundTransparency = 1, Parent = list })
	txt({ Text = "SKIN FOR THE " .. weaponName(weapon), TextSize = 28, TextColor3 = Theme.Khaki, TextXAlignment = LEFT, Position = UDim2.fromOffset(0, 8), Size = UDim2.fromOffset(IW - 240, 34), Parent = head })
	local allBtn, allLabel = W.button({ Text = "EQUIP ON ALL", TextSize = 22, Position = UDim2.fromOffset(IW - 220, 0), Size = UDim2.fromOffset(220, 48), Parent = head })
	allBtn.Activated:Connect(function()
		local cur = player:GetAttribute("Skin_" .. weapon)
		if allBtn:GetAttribute("Disabled") or not cur then
			return
		end
		Sfx.play("MenuClick")
		Net.fire("Shop", "skinAll", cur)
	end)
	local grid = new("Frame", { LayoutOrder = order + 1, Size = UDim2.fromOffset(IW, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = list }, {
		new("UIGridLayout", { CellSize = UDim2.fromOffset(CHIP.X, CHIP.Y), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local mine = {}
	for _, sk in SkinCfg.List do
		if set["Skin:" .. sk.Key] then
			table.insert(mine, sk)
		end
	end
	table.sort(mine, function(a, b)
		if (RANK[a.Rarity] or 0) ~= (RANK[b.Rarity] or 0) then
			return (RANK[a.Rarity] or 0) > (RANK[b.Rarity] or 0)
		end
		return a.Name < b.Name
	end)
	local function chip(i: number, sk)
		local rar = sk and SkinCfg.Rarities[sk.Rarity]
		local b = new("TextButton", { Name = sk and sk.Key or "None", LayoutOrder = i, Text = "", AutoButtonColor = false, BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = grid })
		local stroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Text, Transparency = 0.86, Parent = b })
		if sk then
			new("ImageLabel", {
				Position = UDim2.fromOffset(5, 5), Size = UDim2.fromOffset(CHIP.X - 10, 82), BorderSizePixel = 0, BackgroundColor3 = sk.Glow or sk.Accent or Theme.Ink,
				Image = if sk.Texture and sk.Texture ~= 0 then "rbxassetid://" .. sk.Texture else "", ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(110, 110), Parent = b,
			})
			new("Frame", { Position = UDim2.fromOffset(5, 87), Size = UDim2.fromOffset(CHIP.X - 10, 3), BackgroundColor3 = rar and rar.Color or Theme.Khaki, BorderSizePixel = 0, Parent = b })
		else
			txt({ Text = "NONE", TextSize = 26, TextColor3 = Theme.Dim, Position = UDim2.fromOffset(5, 5), Size = UDim2.fromOffset(CHIP.X - 10, 82), Parent = b })
		end
		txt({ Text = if sk then sk.Name else "NO SKIN", TextSize = 15, TextWrapped = true, Position = UDim2.fromOffset(4, 92), Size = UDim2.fromOffset(CHIP.X - 8, 32), Parent = b })
		lift(b, nil)
		b.Activated:Connect(function()
			Sfx.play("MenuClick")
			Net.fire("Shop", "skin", weapon, if sk then sk.Key else "None")
		end)
		table.insert(marks, function()
			selStroke(b, stroke, player:GetAttribute("Skin_" .. weapon) == (sk and sk.Key))
		end)
	end
	chip(0, nil)
	for i, sk in mine do
		chip(i, sk)
	end
	-- GET SKINS: the shop's crates
	local more = new("TextButton", { Name = "GetSkins", LayoutOrder = 9999, Text = "", AutoButtonColor = false, BackgroundColor3 = rgb(40, 34, 18), BorderSizePixel = 0, Parent = grid })
	local ms = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = GOLD, Transparency = 0.5, Parent = more })
	Icons.crate(62, rgb(196, 160, 90), { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Parent = more })
	txt({ Text = "GET SKINS", TextSize = 18, TextColor3 = GOLD, Position = UDim2.fromOffset(4, 92), Size = UDim2.fromOffset(CHIP.X - 8, 32), Parent = more })
	lift(more, ms, 0.5)
	more.Activated:Connect(function()
		Sfx.play("MenuClick")
		Menu.go("SHOP", { tab = "CRATES" })
	end)
	table.insert(marks, function()
		local cur = SKIN_BY[player:GetAttribute("Skin_" .. weapon) or ""]
		allBtn:SetAttribute("Disabled", cur == nil or nil)
		allLabel.Text = "EQUIP ON ALL"
	end)
end

-- the gloves you own (STANDARD always), each in its skin, its rarity under; GET MORE GLOVES last
local function gloveGrid(order: number, set)
	header("YOUR GLOVES", order)
	local G = Vector2.new(math.floor((IW - 30) / 4), 200)
	local grid = new("Frame", { LayoutOrder = order + 1, Size = UDim2.fromOffset(IW, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = list }, {
		new("UIGridLayout", { CellSize = UDim2.fromOffset(G.X, G.Y), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local i = 0
	for _, g in Market.Gloves do
		if g.Credits == 0 or set["Glove:" .. g.Key] then
			i += 1
			local rar = SkinCfg.Rarities[g.Rarity or ""]
			local b = new("TextButton", { Name = g.Key, LayoutOrder = i, Text = "", AutoButtonColor = false, BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = grid })
			local stroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Text, Transparency = 0.86, Parent = b })
			local vp = litView(b, UDim2.fromOffset(8, 6), UDim2.fromOffset(G.X - 16, G.Y - 66), 2)
			GlovePreview.show(vp, g, 0.12)
			new("Frame", { Position = UDim2.fromOffset(0, G.Y - 60), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = rar and rar.Color or Theme.Khaki, BorderSizePixel = 0, ZIndex = 2, Parent = b })
			txt({ Text = g.Name, TextSize = 24, TextXAlignment = LEFT, Position = UDim2.fromOffset(12, G.Y - 54), Size = UDim2.fromOffset(G.X - 24, 28), ZIndex = 2, Parent = b })
			txt({ Text = rar and rar.Name or "BASIC", FontFace = Theme.Body, TextSize = 17, TextColor3 = rar and rar.Color or Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(12, G.Y - 28), Size = UDim2.fromOffset(G.X - 24, 22), ZIndex = 2, Parent = b })
			local stamp
			lift(b, nil)
			b.Activated:Connect(function()
				Sfx.play("MenuClick")
				if (player:GetAttribute("Gloves") or Market.DefaultGlove) ~= g.Key then
					Net.fire("Market", "wearGlove", g.Key)
				end
				pick(g.Key)
			end)
			table.insert(marks, function()
				local on = (player:GetAttribute("Gloves") or Market.DefaultGlove) == g.Key
				selStroke(b, stroke, sel == g.Key)
				if on and not stamp then
					stamp = stampOn(b, "EQUIPPED", 116, 30, UDim2.new(1, -66, 1, -34), 4) -- (on the name strip, clear of the glove)
				elseif stamp and not on then
					stamp:Destroy()
					stamp = nil
				end
			end)
		end
	end
	local more = new("TextButton", { Name = "GetGloves", LayoutOrder = 9999, Text = "", AutoButtonColor = false, BackgroundColor3 = rgb(40, 34, 18), BorderSizePixel = 0, Parent = grid })
	local ms = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = GOLD, Transparency = 0.5, Parent = more })
	txt({ Text = "+", TextSize = 90, TextColor3 = GOLD, Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 110), Parent = more })
	txt({ Text = "GET MORE GLOVES", TextSize = 22, TextColor3 = GOLD, Position = UDim2.fromOffset(0, G.Y - 54), Size = UDim2.new(1, 0, 0, 28), Parent = more })
	txt({ Text = (#Market.Gloves - i) .. " MORE IN THE SHOP", FontFace = Theme.Body, TextSize = 17, TextColor3 = Theme.Dim, Position = UDim2.fromOffset(0, G.Y - 28), Size = UDim2.new(1, 0, 0, 22), Parent = more })
	lift(more, ms, 0.5)
	more.Activated:Connect(function()
		Sfx.play("MenuClick")
		Menu.go("SHOP", { tab = "GLOVES" })
	end)
end

-- the four abilities, two by two: the glyph, the name, what it does, the cooldown, the price while locked
local Abilities = require(ReplicatedStorage.Shared.Config.Abilities)
local function abilityGrid(order: number)
	header("ABILITIES", order)
	local A = Vector2.new(math.floor((IW - 10) / 2), 250)
	local grid = new("Frame", { LayoutOrder = order + 1, Size = UDim2.fromOffset(IW, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, Parent = list }, {
		new("UIGridLayout", { CellSize = UDim2.fromOffset(A.X, A.Y), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	for i, it in Shop.Abilities do
		local b = new("TextButton", { Name = it.Key, LayoutOrder = i, Text = "", AutoButtonColor = false, BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = grid })
		local stroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Text, Transparency = 0.86, Parent = b })
		local well = new("Frame", { Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(150, A.Y - 28), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = 2, Parent = b })
		new("Frame", { Position = UDim2.new(0, 0, 1, -4), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = ABILITY, BorderSizePixel = 0, ZIndex = 2, Parent = well })
		abilityIcon(well, it.Key, 120, Theme.Text, 3)
		txt({ Text = it.Name, TextSize = 36, TextXAlignment = LEFT, Position = UDim2.fromOffset(180, 16), Size = UDim2.fromOffset(A.X - 196, 42), ZIndex = 2, Parent = b })
		txt({ Text = it.Blurb or "", FontFace = Theme.Body, TextSize = 19, TextColor3 = Theme.Text, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Position = UDim2.fromOffset(180, 62), Size = UDim2.fromOffset(A.X - 196, 80), ZIndex = 2, Parent = b })
		local cd = Abilities[it.Key] and Abilities[it.Key].Cooldown
		txt({ Text = if cd then "COOLDOWN " .. cd .. "S" else "", FontFace = Theme.Body, TextSize = 17, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(180, A.Y - 44), Size = UDim2.fromOffset(A.X - 196, 24), ZIndex = 2, Parent = b })
		local banner = new("Frame", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -14), Size = UDim2.fromOffset(130, 32), BackgroundColor3 = GOLD, BorderSizePixel = 0, ZIndex = 3, Visible = false, Parent = b })
		txt({ Text = "$" .. commas(it.Price), TextSize = 22, TextColor3 = Theme.Ink, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = banner })
		local stamp
		lift(b, nil)
		b.Activated:Connect(function()
			Sfx.play("MenuClick")
			if owns(it, ownedSet()) then
				Net.fire("Shop", "equip", "Ability", if player:GetAttribute("StartAbility") == it.Key then "None" else it.Key)
			end
			pick(it.Key)
		end)
		table.insert(marks, function(set)
			local on = player:GetAttribute("StartAbility") == it.Key
			banner.Visible = not owns(it, set)
			selStroke(b, stroke, sel == it.Key)
			if on and not stamp then
				stamp = stampOn(b, "EQUIPPED", 132, 34, UDim2.new(1, -84, 0, 30), 4)
			elseif stamp and not on then
				stamp:Destroy()
				stamp = nil
			end
		end)
	end
end

-- the ARMOURY's class tabs (square, the shop's tab look)
local function classTabs(order: number)
	local n = #Shop.SkinGroups
	local tw = math.floor((IW - (n - 1) * 8) / n)
	local row = new("Frame", { LayoutOrder = order, Size = UDim2.fromOffset(IW, 56), BackgroundTransparency = 1, Parent = list }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	for gi, g in Shop.SkinGroups do
		local on = gi == classIdx
		local b = new("TextButton", { Name = g.Name, LayoutOrder = gi, Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(tw, 56), BackgroundColor3 = if on then rgb(44, 45, 51) else rgb(30, 31, 35), BorderSizePixel = 0, Parent = row })
		new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Text, Transparency = 0.9, Parent = b })
		txt({ Text = g.Name, TextSize = 21, TextColor3 = if on then Theme.Text else Theme.Dim, Size = UDim2.new(1, 0, 1, -6), Parent = b })
		new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 6, 1, -3), Size = UDim2.new(1, -12, 0, 5), BackgroundColor3 = GOLD, BorderSizePixel = 0, Visible = on, Parent = b })
		b.MouseEnter:Connect(function()
			Sfx.play("MenuHover")
		end)
		b.Activated:Connect(function()
			if classIdx ~= gi then
				Sfx.play("MenuClick")
				classIdx = gi
				sel = g.Keys[1]
				drawPicker()
			end
		end)
	end
end

local function rebuild(set, builtKey: string)
	for _, ch in list:GetChildren() do
		if ch:IsA("GuiObject") then
			ch:Destroy()
		end
	end
	table.clear(marks)
	for vp in spin do
		if not vp:IsDescendantOf(game) then
			spin[vp] = nil
			shown[vp] = nil
		end
	end
	if mode == "Gun" or mode == "Knife" then
		local keys = {}
		for _, it in Shop.Starters do
			if it.Slot == mode then
				table.insert(keys, it.Key)
			end
		end
		header(if mode == "Gun" then "STARTING GUN" else "MELEE", 1)
		weaponRow(keys, 2, 230)
		skinGrid(sel, 3, set)
	elseif mode == "Armoury" then
		classTabs(1)
		weaponRow(Shop.SkinGroups[classIdx].Keys, 2, 160)
		skinGrid(sel, 3, set)
	elseif mode == "Gloves" then
		gloveGrid(1, set)
	elseif mode == "Ability" then
		abilityGrid(1)
	end
	built = builtKey
end

-- the preview: the picked thing big, what it is, and the button (EQUIP / EQUIPPED / BUY $X / NEED $X / TAKE OFF)
local function drawPreview(set)
	local money = player:GetAttribute("Money") or 0
	pvGun.Visible = mode ~= "Gloves" and mode ~= "Ability"
	pvGlove.Visible = mode == "Gloves"
	local glyph = pvArt:FindFirstChild("Icon")
	if mode ~= "Ability" and glyph then
		glyph:Destroy()
		shown[pvArt] = nil
	end
	for _, b in pvBars do
		b.holder.Visible = false
	end
	pvBlurb.Size = UDim2.fromOffset(PW - 56, 150)
	actBtn.Visible = true
	local col = Theme.Khaki
	if mode == "Gloves" then
		local g = Market.GloveByKey[sel] or Market.GloveByKey[Market.DefaultGlove]
		local rar = SkinCfg.Rarities[g.Rarity or ""]
		col = if rar then rar.Color else Theme.Khaki
		gloveView(pvGlove, g.Key)
		pvKind.Text = (if rar then rar.Name .. " " else "") .. "GLOVES"
		pvName.Text = g.Name
		pvSkin.Text = ""
		pvBlurb.Text = "Worn on your hands in every match."
		local on = (player:GetAttribute("Gloves") or Market.DefaultGlove) == g.Key
		setAction(if on then "EQUIPPED" else "EQUIP", not on, false, function()
			Net.fire("Market", "wearGlove", g.Key)
		end)
	elseif mode == "Ability" then
		local it = itemOf(sel)
		col = ABILITY
		if shown[pvArt] ~= sel then
			shown[pvArt] = sel
			if glyph then
				glyph:Destroy()
			end
			abilityIcon(pvArt, sel, 220, Theme.Text, 4)
		end
		local cd = Abilities[sel] and Abilities[sel].Cooldown
		pvKind.Text = "ABILITY  ·  KEY [" .. Settings.key("KeyAbility").Name:upper() .. "]"
		pvName.Text = it and it.Name or ""
		pvSkin.Text = if cd then "COOLDOWN " .. cd .. "S" else ""
		pvSkin.TextColor3 = Theme.Dim
		pvBlurb.Text = it and it.Blurb or ""
		local on = player:GetAttribute("StartAbility") == sel
		if it and not owns(it, set) then
			local can = money >= it.Price
			setAction(if can then commas(it.Price) else "NEED $" .. commas(it.Price - money), can, can, function()
				buy(sel)
			end)
		elseif on then
			setAction("TAKE OFF", true, false, function()
				Net.fire("Shop", "equip", "Ability", "None")
			end)
		else
			setAction("EQUIP", true, false, function()
				Net.fire("Shop", "equip", "Ability", sel)
			end)
		end
	else
		local it = itemOf(sel)
		local sk, rar = skinOn(sel)
		col = if rar then rar.Color else Theme.Khaki
		weaponView(pvGun, sel, sk and sk.Key, 1.12)
		local starter = it ~= nil and it.Slot ~= nil and (mode == "Gun" or mode == "Knife")
		pvKind.Text = if mode == "Armoury" then Shop.SkinGroups[classIdx].Name elseif mode == "Gun" then "STARTING GUN" else "MELEE"
		pvName.Text = weaponName(sel)
		pvSkin.Text = if sk and rar then sk.Name .. "  ·  " .. rar.Name else "NO SKIN"
		pvSkin.TextColor3 = if rar then rar.Color else Theme.Dim
		pvBlurb.Text = it and it.Blurb or ""
		local cfg = Weapons[sel]
		local stats = type(cfg) == "table" and cfg.Mag and {
			{ (cfg.Damage or 0) * (cfg.Pellets or 1), 250 },
			{ cfg.Rate or 0, 16 },
			{ cfg.Mag or 0, 60 },
		}
		if stats then
			pvBlurb.Size = UDim2.fromOffset(PW - 56, 56)
			for i, b in pvBars do
				local s = stats[i]
				b.holder.Visible = true
				b.fill.Size = UDim2.fromScale(math.clamp(s[1] / s[2], 0.04, 1), 1)
				b.fill.BackgroundColor3 = col
				b.value.Text = tostring(math.floor(s[1] * 10 + 0.5) / 10)
			end
		end
		if starter and it then
			local on = (player:GetAttribute("Start" .. it.Slot) or Shop.Defaults[it.Slot]) == sel
			if not owns(it, set) then
				local can = money >= it.Price
				setAction(if can then commas(it.Price) else "NEED $" .. commas(it.Price - money), can, can, function()
					buy(sel)
				end)
			else
				setAction(if on then "EQUIPPED" else "EQUIP", not on, false, function()
					Net.fire("Shop", "equip", it.Slot, sel)
				end)
			end
		else
			-- (an ARMOURY weapon: the skin chips do the work, no button)
			setAction("", false)
			actBtn.Visible = false
		end
	end
	pvRecolour(col)
	pvStroke.Color = col
end

drawPicker = function()
	local set = ownedSet()
	subText.Text = SLOT_NAME[mode] .. "  ·  " .. SLOT_LINE[mode]
	-- rebuilt when the picker, the tab, the picked weapon (its skins) or what you own changes
	local key = table.concat({ mode, tostring(classIdx), if mode == "Gloves" or mode == "Ability" then "" else tostring(sel), player:GetAttribute("Owned") or "" }, "|")
	if key ~= built then
		rebuild(set, key)
	end
	for _, f in marks do
		f(set)
	end
	drawPreview(set)
end

openPicker = function(slot: string, gi: number?)
	mode = slot
	if slot == "Gun" or slot == "Knife" then
		sel = player:GetAttribute("Start" .. slot) or Shop.Defaults[slot]
	elseif slot == "Gloves" then
		sel = player:GetAttribute("Gloves") or Market.DefaultGlove
	elseif slot == "Ability" then
		sel = player:GetAttribute("StartAbility")
		if not (sel and itemOf(sel)) then
			sel = Shop.Abilities[1].Key
		end
	else
		classIdx = gi or classIdx
		sel = Shop.SkinGroups[classIdx].Keys[1]
	end
	built = nil
	board.Visible = false
	picker.Visible = true
	list.CanvasPosition = Vector2.zero
	drawPicker()
end

local function closePicker()
	mode = nil
	picker.Visible = false
	board.Visible = true
	drawBoard()
end

local function refresh()
	if picker.Visible and mode then
		drawPicker()
	else
		drawBoard()
	end
end

-- the server's answer to a buy / equip / skin: a toast when it says something, the stamp when a BUY lands
Net.on("Shop", function(e)
	if e.text and e.text ~= "" and (not e.ok or e.toast) then
		Notice.toast(e.text, not e.ok)
	end
	local it = lastBuy and itemOf(lastBuy)
	if e.ok and it and owns(it, ownedSet()) then
		local key = lastBuy
		lastBuy = nil
		Sfx.play("Purchase")
		if picker.Visible and sel == key then
			local st = stampOn(pv, "ACQUIRED", 360, 110, UDim2.fromOffset(PW / 2, 265), 8, true)
			task.delay(1.8, function()
				TweenService:Create(st, Theme.Fade, { BackgroundTransparency = 1 }):Play()
				for _, d in st:GetDescendants() do
					if d:IsA("UIStroke") then
						TweenService:Create(d, Theme.Fade, { Transparency = 1 }):Play()
					elseif d:IsA("TextLabel") then
						TweenService:Create(d, Theme.Fade, { TextTransparency = 1 }):Play()
					end
				end
				task.wait(0.4)
				st:Destroy()
			end)
		end
		-- a bought ability goes on the key (a gun / knife the server equips itself)
		if it.Slot == "Ability" then
			Net.fire("Shop", "equip", "Ability", key)
		end
	elseif not e.ok then
		lastBuy = nil
	end
	if page.Visible then
		refresh()
	end
end)

-- the slow sway of every 3D item on the page
RunService.RenderStepped:Connect(function(dt)
	if not page.Visible then
		return
	end
	for vp, s in spin do
		if not vp.Parent then
			spin[vp] = nil
			continue
		end
		s.t += dt
		local a = math.sin(s.t * 0.7) * 0.22
		s.model:PivotTo(s.base * (if s.axis == "X" then CFrame.Angles(a, 0, 0) else CFrame.Angles(0, a, 0)))
	end
end)

player.AttributeChanged:Connect(function(attr)
	if page.Visible and (attr:sub(1, 5) == "Skin_" or attr == "Credits" or attr == "Owned" or attr == "Money" or attr == "Level" or attr == "Gloves" or attr:sub(1, 5) == "Start") then
		refresh()
	end
end)

back.Activated:Connect(function()
	if picker.Visible then
		Sfx.play("MenuClick")
		closePicker()
	else
		Menu.show(nil)
	end
end)
page:GetPropertyChangedSignal("Visible"):Connect(function()
	if page.Visible then
		closePicker() -- (the page always opens on the board)
	end
end)
Menu.on("CUSTOMIZE", function()
	Menu.show(page)
end)

return page
