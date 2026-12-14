-- SKILLS page: the skill tree (user 2026-12-02, design A). Three branches stand side by side, each climbing from its
-- core node at the bottom to a keystone diamond at the top (Config/SkillTree); dotted gold lines link the synergies
-- between branches. Click a node: the card on the right shows what it does and LEARN spends skill points on it
-- (Services/Skills checks it; attrs Skills / SkillPoints come back). Learned nodes fill with their branch colour, the
-- links between learned nodes light up, a synergy's dotted line turns solid gold when both ends are learned.
-- Look (user 2026-12-14: "same way it works, just with an updated style to match our customise/shop style"): each
-- branch stands on a shop card (UI/CardKit backdrop in its colour, name on the foot strip), square node tiles, the
-- detail card is the Customise preview card (slanted green LEARN, a LEARNED stamp that slams on), points top right
-- like the wallet, synergies as the shop's item strips, a slanted gold REFUND.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local W = require(script.Parent.Widgets)
local Menu = require(script.Parent.Menu)
local Slant = require(script.Parent.Slant)
local Kit = require(script.Parent.CardKit)
local Icons = require(script.Parent.ShopIcons)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Tree = require(ReplicatedStorage.Shared.Config.SkillTree)
local Net = require(script.Parent.Parent.Net)

local player = Players.LocalPlayer
local function learnedSet()
	local set = {}
	for k in string.gmatch(player:GetAttribute("Skills") or "", "[^,]+") do
		set[k] = true
	end
	return set
end

local LEFT = Enum.TextXAlignment.Left
local RIGHT = Enum.TextXAlignment.Right
local GOLD, GOLD2 = Kit.GOLD, Kit.GOLD2
local GREEN, GREEN2, GREY, GREY2 = Kit.GREEN, Kit.GREEN2, Kit.GREY, Kit.GREY2
local CARD_BG = Kit.CARD_BG
local txt, shadowed = Kit.txt, Kit.shadowed

local page, content, back = W.page(Menu.root, "SKILLS")

-- ── layout (1920 x 1080 content; the Customise board's edges: x 90..1830, cards y 214..930) ─────────────────────
local X0, TOP, BOT, GAP = 90, 214, 930, 14
local COL_W = 406 -- one branch card
local FOOT_H = 74 -- the branch name strip at the bottom of its card
local COL_X = {} -- branch centres
for i = 1, 3 do
	COL_X[i] = X0 + (i - 1) * (COL_W + GAP) + COL_W / 2
end
local TIER_Y = { 770, 652, 534, 416, 280 } -- tier 1 at the bottom, the keystone at the top
local SIDE = 110 -- side nodes' offset from the branch centre
local NODE = 66
local KEY = 62 -- keystone diamond (before its 45 degree turn)
local PX = X0 + 3 * (COL_W + GAP) -- the detail card
local PW = X0 + 1740 - PX
local PH = BOT - TOP

local area = new("Frame", { Name = "Tree", Size = UDim2.fromOffset(PX, 1080), BackgroundTransparency = 1, Parent = content })
local function at(bi, node)
	return Vector2.new(COL_X[bi] + node.Col * SIDE, TIER_Y[node.Tier])
end

-- ── header: the line under the title, the points top right (the wallet's place) ─────────────────────────────
local subText = txt({ FontFace = Theme.Body, TextSize = 24, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(196, 160), Size = UDim2.fromOffset(900, 30), Parent = content })
local pointsRow = new("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(X0 + 1740, 46), Size = UDim2.fromOffset(800, 74), BackgroundTransparency = 1, Parent = content }, {
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder }),
})
-- a gold point: a diamond with a dark core (the keystone's shape)
local gem = new("Frame", { LayoutOrder = 1, Size = UDim2.fromOffset(46, 46), BackgroundTransparency = 1, Parent = pointsRow })
new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(32, 32), Rotation = 45, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = gem }, {
	new("UIStroke", { Color = Theme.Ink, Thickness = 2, Transparency = 0.2 }),
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(GOLD, GOLD2) }),
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.3, BorderSizePixel = 0 }),
})
local pointsText = txt({ LayoutOrder = 2, Text = "0", TextSize = 58, TextColor3 = GOLD, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 74), Parent = pointsRow })
new("UIStroke", { Color = Theme.Ink, Thickness = 2, Transparency = 0.2, Parent = pointsText })
txt({ LayoutOrder = 3, Text = "SKILL POINTS", TextSize = 34, TextColor3 = Theme.Khaki, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 74), Parent = pointsRow })
local spentText = txt({ FontFace = Theme.Body, TextSize = 24, TextColor3 = Theme.Dim, TextXAlignment = RIGHT, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(X0 + 1740, 124), Size = UDim2.fromOffset(800, 30), Parent = content })

-- ── the branch cards (made first: everything after draws over them) ──────────────────────────────────────────
local branchUi = {}
for bi, br in Tree.Branches do
	local card = new("Frame", {
		Name = "Branch" .. br.Key, Position = UDim2.fromOffset(COL_X[bi] - COL_W / 2, TOP), Size = UDim2.fromOffset(COL_W, PH),
		BackgroundColor3 = CARD_BG, BorderSizePixel = 0, ClipsDescendants = true, Parent = area,
	})
	new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = br.Color, Transparency = 0.7, Thickness = 2, Parent = card })
	Kit.backdrop(card, br.Color, true)
	local foot = new("Frame", { Name = "Foot", Position = UDim2.fromOffset(0, PH - FOOT_H), Size = UDim2.fromOffset(COL_W, FOOT_H), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 4, Parent = card })
	new("Frame", { Size = UDim2.new(0, 5, 1, -20), Position = UDim2.fromOffset(16, 10), BackgroundColor3 = br.Color, BorderSizePixel = 0, ZIndex = 5, Parent = foot })
	shadowed({ Text = br.Name, TextSize = 34, TextXAlignment = LEFT, Position = UDim2.fromOffset(32, 4), Size = UDim2.fromOffset(COL_W - 130, 40), ZIndex = 5, Parent = foot })
	txt({ Text = string.upper(br.Blurb), FontFace = Theme.Body, TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(32, 44), Size = UDim2.fromOffset(COL_W - 130, 22), ZIndex = 5, Parent = foot })
	local count = txt({ TextSize = 30, TextColor3 = br.Color, TextXAlignment = RIGHT, Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(COL_W - 22, FOOT_H), ZIndex = 5, Parent = foot })
	branchUi[br.Key] = { count = count }
end

-- a straight line between two points (a thin rotated frame)
local function line(a: Vector2, b: Vector2, color: Color3, thick: number, transp: number, z: number)
	local d = b - a
	return new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2),
		Size = UDim2.fromOffset(d.Magnitude, thick),
		Rotation = math.deg(math.atan2(d.Y, d.X)),
		BackgroundColor3 = color,
		BackgroundTransparency = transp,
		BorderSizePixel = 0,
		ZIndex = z,
		Parent = area,
	})
end
-- dotted: small diamonds along the line
local function dotted(a: Vector2, b: Vector2, color: Color3)
	local d = b - a
	local n = math.floor(d.Magnitude / 18)
	local dots = {}
	for i = 1, n - 1 do
		local p = a + d * (i / n)
		dots[i] = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(p.X, p.Y), Size = UDim2.fromOffset(6, 6),
			Rotation = 45, BackgroundColor3 = color, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 2, Parent = area,
		}, { new("UIStroke", { Color = Theme.Ink, Thickness = 1, Transparency = 0.5 }) })
	end
	return dots
end

-- ── the tree ──────────────────────────────────────────────────────────────────────────────────────────────────
local spot = {} -- node key -> { pos, branch, node, ui }
for bi, br in Tree.Branches do
	for _, node in br.Nodes do
		spot[node.Key] = { pos = at(bi, node), branch = br, node = node }
	end
end

-- links inside each branch
for _, s in spot do
	for _, from in s.node.From do
		local f = spot[from]
		if f then
			s.links = s.links or {}
			table.insert(s.links, { from = from, ui = line(f.pos, s.pos, Theme.Text, 4, 0.82, 2) })
		end
	end
end
-- synergies between branches
for _, syn in Tree.Synergies do
	local a, b = spot[syn.A], spot[syn.B]
	if a and b then
		syn.dots = dotted(a.pos, b.pos, GOLD)
	end
end

local selected
local draw

-- a node tile (square, the keystone a diamond): returns its parts. Also the small badge on the detail card's state strip.
local function tile(parent, pos: UDim2, size: number, keystone: boolean, z: number, button: boolean)
	local b = new(if button then "TextButton" else "Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromOffset(size, size), Rotation = keystone and 45 or 0,
		BackgroundColor3 = CARD_BG, BorderSizePixel = 0, ZIndex = z, Parent = parent,
	})
	if button then
		b.Text = ""
		b.AutoButtonColor = false
	end
	-- (a light top, a darker foot: the gradient multiplies the fill)
	local grad = new("UIGradient", { Rotation = if keystone then 45 else 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 150)), Parent = b })
	local stroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Thickness = 3, Parent = b })
	-- the core: a small diamond of the branch colour in the middle (a reachable node); locked nodes stay hollow
	local dot = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.3, 0.3), Rotation = keystone and 0 or 45,
		BorderSizePixel = 0, ZIndex = z + 1, Parent = b,
	})
	-- a padlock for nodes you can't take yet (shackle ring + body)
	local k = size / 66
	local lock = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(24 * k, 26 * k),
		Rotation = keystone and -45 or 0, BackgroundTransparency = 1, ZIndex = z + 2, Visible = false, Parent = b })
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(16 * k, 16 * k), BackgroundTransparency = 1, ZIndex = z + 2, Parent = lock }, {
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		new("UIStroke", { Color = Theme.Dim, Thickness = math.max(2, 3 * k) }),
	})
	new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromOffset(24 * k, 16 * k), BackgroundColor3 = Theme.Dim, BorderSizePixel = 0, ZIndex = z + 3, Parent = lock }, {
		new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(4 * k, 6 * k), BackgroundColor3 = CARD_BG, BorderSizePixel = 0, ZIndex = z + 4 }),
	})
	return { b = b, grad = grad, stroke = stroke, dot = dot, lock = lock, keystone = keystone }
end

-- paint a tile for a state: "learned" | "available" | "locked" | "keystone" (a keystone while you hold another)
local function paint(u, st: string, col: Color3, sel: boolean)
	-- (a keystone shut because you hold another: a dim gold rim, told apart from "learn the node below")
	u.stroke.Color = if sel or st == "keystone" then GOLD elseif st == "locked" then Theme.Dim else col
	u.stroke.Transparency = if sel or (st ~= "locked" and st ~= "keystone") then 0 elseif st == "keystone" then 0.55 else 0.45
	u.stroke.Thickness = if sel then 4 else 3
	u.b.BackgroundColor3 = if st == "learned" then col elseif st == "available" then CARD_BG:Lerp(col, 0.16) else CARD_BG
	u.dot.BackgroundColor3 = if st == "learned" then Theme.Ink else col
	u.dot.BackgroundTransparency = if st == "available" or st == "learned" then 0 else 1
	u.lock.Visible = st == "locked" or st == "keystone"
end

local function makeNode(s)
	local node = s.node
	local keystone = node.Tier == 5
	local size = keystone and KEY or NODE
	local u = tile(area, UDim2.fromOffset(s.pos.X, s.pos.Y), size, keystone, 4, true)
	local scale = new("UIScale", { Parent = u.b })
	u.scale = scale
	-- the name under it (an ink outline so it reads over the card art)
	u.label = txt({
		Text = node.Name, TextSize = 18, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(s.pos.X, s.pos.Y + size / 2 + (keystone and 26 or 10)),
		Size = UDim2.fromOffset(200, 22), ZIndex = 4, TextStrokeColor3 = Theme.Ink, TextStrokeTransparency = 0.05, Parent = area,
	})
	s.ui = u
	u.b.MouseEnter:Connect(function()
		Sfx.play("MenuHover")
		TweenService:Create(scale, Kit.LIFT_IN, { Scale = 1.12 }):Play()
	end)
	u.b.MouseLeave:Connect(function()
		TweenService:Create(scale, Theme.Quick, { Scale = 1 }):Play()
	end)
	u.b.Activated:Connect(function()
		Sfx.play("MenuClick")
		selected = node.Key
		draw()
	end)
end
for _, s in spot do
	makeNode(s)
end

-- ── the detail card on the right (the Customise preview card) ─────────────────────────────────────────────────
local pv = new("Frame", { Name = "Detail", Position = UDim2.fromOffset(PX, TOP), Size = UDim2.fromOffset(PW, PH), BackgroundColor3 = CARD_BG, BorderSizePixel = 0, ClipsDescendants = true, Parent = content })
local pvStroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Khaki, Transparency = 0.5, Thickness = 2, Parent = pv })
local pvRecolour = Kit.backdrop(pv, Theme.Khaki, true)
local IW = PW - 56
local kindText = txt({ TextSize = 24, TextXAlignment = LEFT, Position = UDim2.fromOffset(28, 20), Size = UDim2.fromOffset(IW, 28), ZIndex = 4, Parent = pv })
local nameText = shadowed({ TextSize = 60, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(28, 48), Size = UDim2.fromOffset(IW, 70), ZIndex = 4, Parent = pv })
local descText = txt({ FontFace = Theme.Body, TextSize = 23, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Position = UDim2.fromOffset(28, 126), Size = UDim2.fromOffset(IW, 92), ZIndex = 4, Parent = pv })
-- the state strip (the shop's item strip: a dark row, a colour tick on the left, the small tile)
local strip = new("Frame", { Position = UDim2.fromOffset(28, 224), Size = UDim2.fromOffset(IW, 44), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 4, Parent = pv })
local stripTick = new("Frame", { Size = UDim2.new(0, 5, 1, 0), BorderSizePixel = 0, ZIndex = 5, Parent = strip })
local badge = tile(strip, UDim2.fromOffset(34, 22), 24, false, 5, false)
local stateText = txt({ TextSize = 22, TextXAlignment = LEFT, Position = UDim2.fromOffset(60, 0), Size = UDim2.fromOffset(IW - 76, 44), ZIndex = 5, Parent = strip })
local costText = txt({ FontFace = Theme.Body, TextSize = 20, TextColor3 = Theme.Text, TextXAlignment = RIGHT, Size = UDim2.fromOffset(IW - 16, 44), ZIndex = 5, Parent = strip })
-- LEARN: the slanted green button (grey when it can't be pressed)
local learn, learnC, learnColour, learnGleam = Slant.button({ Name = "Learn", Position = UDim2.fromOffset(28, 282), Size = UDim2.fromOffset(IW, 72), Color = GREEN, Color2 = GREEN2, Slant = 22, Stripes = 3, Shimmer = true, ZIndex = 5, Parent = pv })
local learnLabel = txt({ TextSize = 40, Size = UDim2.fromScale(1, 1), ZIndex = 7, Parent = learnC })
new("UIStroke", { Color = Theme.Ink, Transparency = 0.55, Thickness = 1.5, Parent = learnLabel })
local learnedStamp -- the LEARNED stamp where the button was (stays on a learned node, like ACQUIRED on owned cards)
local note = txt({ FontFace = Theme.Body, TextSize = 19, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(28, 362), Size = UDim2.fromOffset(IW, 24), ZIndex = 4, Parent = pv })

new("Frame", { Position = UDim2.fromOffset(28, 394), Size = UDim2.fromOffset(IW, 1), BackgroundColor3 = Theme.Text, BackgroundTransparency = 0.85, BorderSizePixel = 0, ZIndex = 4, Parent = pv })
txt({ Text = "SYNERGIES", TextSize = 24, TextColor3 = Theme.Khaki, TextXAlignment = LEFT, Position = UDim2.fromOffset(28, 398), Size = UDim2.fromOffset(IW, 28), ZIndex = 4, Parent = pv })
local synUi = {}
for i, syn in Tree.Synergies do
	local y = 430 + (i - 1) * 80 -- (the rows end 24 px above REFUND)
	local row = new("Frame", { Position = UDim2.fromOffset(28, y), Size = UDim2.fromOffset(IW, 72), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 4, Parent = pv })
	local tick = new("Frame", { Size = UDim2.new(0, 5, 1, 0), BackgroundColor3 = GOLD, BackgroundTransparency = 0.5, BorderSizePixel = 0, ZIndex = 5, Parent = row })
	txt({ Text = syn.Name, TextSize = 24, TextColor3 = GOLD, TextXAlignment = LEFT, Position = UDim2.fromOffset(18, 2), Size = UDim2.fromOffset(IW - 120, 28), ZIndex = 5, Parent = row })
	local on = txt({ Text = "ACTIVE", TextSize = 18, TextColor3 = GREEN, TextXAlignment = RIGHT, Position = UDim2.fromOffset(0, 6), Size = UDim2.fromOffset(IW - 14, 24), ZIndex = 5, Visible = false, Parent = row })
	txt({ Text = spot[syn.A].node.Name .. "  +  " .. spot[syn.B].node.Name, FontFace = Theme.Body, TextSize = 18, TextColor3 = Theme.Khaki, TextXAlignment = LEFT, Position = UDim2.fromOffset(18, 27), Size = UDim2.fromOffset(IW - 30, 21), ZIndex = 5, Parent = row })
	txt({ Text = syn.Text, FontFace = Theme.Body, TextSize = 18, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(18, 48), Size = UDim2.fromOffset(IW - 30, 22), ZIndex = 5, Parent = row })
	synUi[i] = { tick = tick, on = on }
end

-- REFUND: the slanted gold button (Customise's GET MORE / the shop's GIFT colours)
local respec, respecC, respecColour = Slant.button({ Name = "Refund", Position = UDim2.fromOffset(28, PH - 112), Size = UDim2.fromOffset(IW, 58), Color = GOLD, Color2 = GOLD2, Slant = 18, Stripes = 2, ZIndex = 5, Parent = pv })
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = respecC })
local respecLabel = txt({ LayoutOrder = 1, Text = "REFUND ALL", TextSize = 30, TextColor3 = Theme.Ink, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 58), ZIndex = 7, Parent = respecC })
local robux = Icons.robux(26, Theme.Ink, { LayoutOrder = 2, ZIndex = 7, Parent = respecC })
local respecPrice = txt({ LayoutOrder = 3, Text = tostring(Tree.RefundPrice), TextSize = 30, TextColor3 = Theme.Ink, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 58), ZIndex = 7, Parent = respecC })
txt({ Text = "Gives back every skill point.", FontFace = Theme.Body, TextSize = 18, TextColor3 = Theme.Khaki, Position = UDim2.fromOffset(28, PH - 48), Size = UDim2.fromOffset(IW, 22), ZIndex = 4, Parent = pv })

-- ── draw ──────────────────────────────────────────────────────────────────────────────────────────────────────
local function state(key, set, keystoneHeld)
	local n = spot[key].node
	if set[key] then
		return "learned"
	end
	local reach = #n.From == 0
	for _, f in n.From do
		reach = reach or set[f] == true
	end
	if not reach then
		return "locked"
	end
	if n.Tier == 5 and keystoneHeld then
		return "keystone"
	end
	return "available"
end

local function cost(node)
	return node.Cost or (node.Tier == 5 and 2 or 1)
end

local learnable = false
local shownFor -- the node the LEARNED stamp was put on
function draw()
	local set = learnedSet()
	local points = player:GetAttribute("SkillPoints") or 0
	local total = player:GetAttribute("SkillPointsTotal") or 0
	pointsText.Text = tostring(points)
	spentText.Text = "LEVEL " .. (player:GetAttribute("Level") or 1) .. "  ·  " .. (total - points) .. " OF " .. total .. " SPENT"
	subText.Text = "1 POINT PER LEVEL, +1 EVERY 5TH  ·  CLICK A NODE, THEN LEARN IT"
	local keystoneHeld = false
	for key in set do
		if spot[key] and spot[key].node.Tier == 5 then
			keystoneHeld = true
		end
	end
	local have = {}
	for key, s in spot do
		local u = s.ui
		local st = state(key, set, keystoneHeld)
		local sel = key == selected
		local col = if u.keystone then GOLD else s.branch.Color
		paint(u, st, col, sel)
		u.label.TextColor3 = if sel then GOLD elseif st == "learned" then col elseif st == "available" then Theme.Text else Theme.Dim
		if st == "learned" then
			have[s.branch.Key] = (have[s.branch.Key] or 0) + 1
		end
		for _, l in s.links or {} do
			local lit = set[key] and set[l.from]
			l.ui.BackgroundColor3 = if lit then col else Theme.Text
			l.ui.BackgroundTransparency = if lit then 0.1 else 0.82
		end
	end
	for _, br in Tree.Branches do
		branchUi[br.Key].count.Text = (have[br.Key] or 0) .. "/" .. #br.Nodes
	end
	for i, syn in Tree.Synergies do
		local on = set[syn.A] and set[syn.B]
		for _, d in syn.dots or {} do
			d.BackgroundTransparency = if on then 0 else 0.65
			d.Size = if on then UDim2.fromOffset(9, 9) else UDim2.fromOffset(6, 6)
		end
		synUi[i].on.Visible = on == true
		synUi[i].tick.BackgroundTransparency = if on then 0 else 0.5
	end

	-- the detail card
	local s = spot[selected]
	local node, br = s.node, s.branch
	local st = state(selected, set, keystoneHeld)
	local col = if node.Tier == 5 then GOLD else br.Color
	pvRecolour(col)
	pvStroke.Color = col
	kindText.Text = br.Name .. "  ·  " .. (if node.Tier == 5 then "KEYSTONE" else "TIER " .. node.Tier)
	kindText.TextColor3 = col
	nameText.Text = node.Name
	nameText.TextColor3 = if node.Tier == 5 then GOLD else Theme.Text
	descText.Text = (node.Text:gsub("^KEYSTONE%. ", "")) .. (if node.Tier == 5 then " One keystone across all branches." else "")
	paint(badge, st, col, false)
	stripTick.BackgroundColor3 = if st == "learned" or st == "available" then col else Theme.Dim
	stateText.Text = if st == "learned" then "LEARNED" elseif st == "available" then "AVAILABLE" elseif st == "keystone" then "LOCKED  ·  YOU HOLD A KEYSTONE" else "LOCKED  ·  LEARN THE NODE BELOW IT"
	stateText.TextColor3 = if st == "learned" or st == "available" then col else Theme.Dim
	local c = cost(node)
	costText.Text = if st == "learned" then "" else c .. " SP"
	learnable = st == "available" and points >= c
	learn.Visible = st ~= "learned"
	learnLabel.Text = if learnable then "LEARN  ·  " .. c .. " SP" elseif st == "available" then "NEED " .. c .. " SP" else "LOCKED"
	learnLabel.TextColor3 = if learnable then Theme.Text else Theme.Dim
	learnColour(if learnable then GREEN else GREY, if learnable then GREEN2 else GREY2)
	learn:SetAttribute("Disabled", (not learnable) or nil)
	if st == "learned" and shownFor ~= selected then
		if learnedStamp then
			learnedStamp:Destroy()
		end
		learnedStamp = Kit.stamp(pv, "LEARNED", 260, 64, UDim2.fromOffset(PW / 2, 318), 8)
		shownFor = selected
	elseif st ~= "learned" and learnedStamp then
		learnedStamp:Destroy()
		learnedStamp, shownFor = nil, nil
	end
	if note:GetAttribute("Flash") then
		note:SetAttribute("Flash", nil)
	else
		-- (blank under the LEARNED stamp: the points are in the header)
		note.Text = if st == "learned" then ""
			elseif st == "available" and points < c then "Not enough skill points. Level up to earn more."
			else "You have " .. points .. " of " .. total .. " skill points."
		note.TextColor3 = Theme.Text
	end
	local none = next(set) == nil
	respec:SetAttribute("Disabled", none or nil)
	respecColour(if none then GREY else GOLD, if none then GREY2 else GOLD2)
	for _, l in { respecLabel, respecPrice } do
		l.TextColor3 = if none then Theme.Dim else Theme.Ink
	end
	robux:FindFirstChildOfClass("ImageLabel").ImageColor3 = if none then Theme.Dim else Theme.Ink
end

selected = Tree.Branches[1].Nodes[1].Key
draw()

-- the idle glint across LEARN while it can be pressed (the shop's BUY)
task.spawn(function()
	while true do
		task.wait(4.5)
		if page.Visible and learnable and learnGleam then
			learnGleam.Offset = Vector2.new(-1.5, 0)
			TweenService:Create(learnGleam, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Offset = Vector2.new(1.5, 0) }):Play()
		end
	end
end)

local asked -- the node whose LEARN is waiting on the server
learn.Activated:Connect(function()
	if learn:GetAttribute("Disabled") then
		return
	end
	Sfx.play("MenuClick")
	asked = selected
	Net.fire("Skills", "learn", selected)
end)
respec.Activated:Connect(function()
	if respec:GetAttribute("Disabled") then
		return
	end
	Sfx.play("MenuClick")
	Net.fire("Skills", "refund")
end)
Net.on("Skills", function(e)
	note.Text = e.text or ""
	note.TextColor3 = if e.ok then Theme.Khaki else Theme.Alert
	note:SetAttribute("Flash", true)
	local key = asked
	asked = nil
	if e.ok and key and learnedSet()[key] then
		-- the purchase moment: the stamp slams on, the node pops (the stamp says it: no note under it)
		Sfx.play("Purchase")
		note:SetAttribute("Flash", nil)
		draw()
		if key == selected and learnedStamp then
			learnedStamp:Destroy()
			learnedStamp = Kit.stamp(pv, "LEARNED", 260, 64, UDim2.fromOffset(PW / 2, 318), 8, true)
		end
		local u = spot[key].ui
		u.scale.Scale = 1.35
		TweenService:Create(u.scale, Kit.LIFT_IN, { Scale = 1 }):Play()
		return
	end
	draw()
end)
for _, attr in { "Skills", "SkillPoints", "SkillPointsTotal", "Level" } do
	player:GetAttributeChangedSignal(attr):Connect(draw)
end

back.Activated:Connect(function()
	Menu.show(nil)
end)
Menu.on("SKILLS", function()
	Menu.show(page)
end)

return page
