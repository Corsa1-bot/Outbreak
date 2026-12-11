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
local Sfx = require(script.Parent.Parent.FX.Sfx)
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

local function refresh()
	drawBoard()
end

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
