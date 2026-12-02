-- SKILLS page: the skill tree (user 2026-12-02, design A). Three branches stand side by side, each climbing from its
-- core node at the bottom to a keystone diamond at the top (Config/SkillTree); dotted gold lines link the synergies
-- between branches. Click a node: the card on the right shows what it does and LEARN spends skill points on it
-- (Services/Skills checks it; attrs Skills / SkillPoints come back). Learned nodes fill with their branch colour, the
-- links between learned nodes light up, a synergy's dotted line turns solid gold when both ends are learned.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local W = require(script.Parent.Widgets)
local Menu = require(script.Parent.Menu)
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
local GOLD = Theme.Money

local page, content, back = W.page(Menu.root, "SKILLS")

-- ── layout (1920 x 1080 content) ──────────────────────────────────────────────────────────────────────────────
local COL_X = { 300, 720, 1140 } -- branch centres
local TIER_Y = { 770, 640, 510, 380, 250 } -- tier 1 at the bottom, the keystone at the top
local SIDE = 110 -- side nodes' offset from the branch centre
local NODE = 66
local KEY = 62 -- keystone diamond (before its 45 degree turn)

local area = new("Frame", { Size = UDim2.fromOffset(1340, 1080), BackgroundTransparency = 1, Parent = content })
local function at(bi, node)
	return Vector2.new(COL_X[bi] + node.Col * SIDE, TIER_Y[node.Tier])
end

-- skill points, top right of the tree
W.text({ Text = "SKILL POINTS", FontFace = Theme.Body, TextSize = 22, TextColor3 = Theme.Dim, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(1040, 92), Size = UDim2.fromOffset(240, 26), Parent = area })
local pointsText = W.text({ Text = "0", TextSize = 56, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(1040, 112), Size = UDim2.fromOffset(240, 62), Parent = area })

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
-- dotted: small squares along the line
local function dotted(a: Vector2, b: Vector2, color: Color3)
	local d = b - a
	local n = math.floor(d.Magnitude / 18)
	local dots = {}
	for i = 1, n - 1 do
		local p = a + d * (i / n)
		dots[i] = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(p.X, p.Y), Size = UDim2.fromOffset(6, 6),
			Rotation = 45, BackgroundColor3 = color, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 1, Parent = area,
		})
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
			table.insert(s.links, { from = from, ui = line(f.pos, s.pos, Theme.Text, 4, 0.82, 1) })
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

local function makeNode(s)
	local node, br = s.node, s.branch
	local keystone = node.Tier == 5
	local available = node.Tier == 1
	local size = keystone and KEY or NODE
	local b = new("TextButton", {
		Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(s.pos.X, s.pos.Y),
		Size = UDim2.fromOffset(size, size), Rotation = keystone and 45 or 0,
		BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, ZIndex = 3, Parent = area,
	}, {
		new("UICorner", { CornerRadius = keystone and UDim.new(0, 6) or UDim.new(0.5, 0) }),
	})
	local stroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Thickness = 3, Parent = b })
	local scale = new("UIScale", { Parent = b })
	-- the core: a small dot of the branch colour in the middle (a lit node); locked nodes stay hollow
	local dot = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.34, 0.34),
		BackgroundColor3 = keystone and GOLD or br.Color, BorderSizePixel = 0, ZIndex = 4, Parent = b,
	}, { new("UICorner", { CornerRadius = keystone and UDim.new(0, 3) or UDim.new(0.5, 0) }) })
	-- a padlock for nodes you can't take yet (shackle ring + body)
	local lock = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(24, 26),
		Rotation = keystone and -45 or 0, BackgroundTransparency = 1, ZIndex = 5, Visible = false, Parent = b })
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(16, 16), BackgroundTransparency = 1, ZIndex = 5, Parent = lock }, {
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		new("UIStroke", { Color = Theme.Dim, Thickness = 3 }),
	})
	new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromOffset(24, 16), BackgroundColor3 = Theme.Dim, BorderSizePixel = 0, ZIndex = 6, Parent = lock }, {
		new("UICorner", { CornerRadius = UDim.new(0, 3) }),
		new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(4, 6), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, ZIndex = 7 }),
	})
	local label = W.text({
		Text = node.Name, TextSize = 18, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(s.pos.X, s.pos.Y + size / 2 + (keystone and 18 or 8)),
		Size = UDim2.fromOffset(200, 22), ZIndex = 3, TextStrokeColor3 = Theme.Ink, TextStrokeTransparency = 0.05, Parent = area,
	})
	s.ui = { b = b, stroke = stroke, scale = scale, dot = dot, lock = lock, label = label, keystone = keystone, available = available }
	b.MouseEnter:Connect(function()
		Sfx.play("MenuHover")
		TweenService:Create(scale, Theme.Quick, { Scale = 1.12 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(scale, Theme.Quick, { Scale = 1 }):Play()
	end)
	b.Activated:Connect(function()
		Sfx.play("MenuClick")
		selected = node.Key
		draw()
	end)
end
for _, s in spot do
	makeNode(s)
end

-- branch names under each column
for bi, br in Tree.Branches do
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(COL_X[bi], 846), Size = UDim2.fromOffset(150, 4), BackgroundColor3 = br.Color, BorderSizePixel = 0, Parent = area })
	W.text({ Text = br.Name, TextSize = 30, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(COL_X[bi], 856), Size = UDim2.fromOffset(300, 34), Parent = area })
	W.text({ Text = br.Blurb, FontFace = Theme.Body, TextSize = 18, TextColor3 = Theme.Dim, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(COL_X[bi], 890), Size = UDim2.fromOffset(300, 22), Parent = area })
end

-- ── the card on the right ─────────────────────────────────────────────────────────────────────────────────────
local card = W.panel({ Position = UDim2.fromOffset(1380, 56), Size = UDim2.fromOffset(450, 870), Parent = content })
local tag = new("Frame", { Position = UDim2.fromOffset(28, 30), Size = UDim2.fromOffset(6, 40), BorderSizePixel = 0, Parent = card })
local branchText = W.text({ Text = "", FontFace = Theme.Body, TextSize = 20, TextXAlignment = LEFT, Position = UDim2.fromOffset(46, 28), Size = UDim2.fromOffset(370, 22), Parent = card })
local tierText = W.text({ Text = "", FontFace = Theme.Body, TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(46, 50), Size = UDim2.fromOffset(370, 22), Parent = card })
local nameText = W.text({ Text = "", TextSize = 46, TextXAlignment = LEFT, TextScaled = false, Position = UDim2.fromOffset(28, 86), Size = UDim2.fromOffset(394, 56), Parent = card })
local descText = W.text({ Text = "", FontFace = Theme.Body, TextSize = 24, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Position = UDim2.fromOffset(28, 152), Size = UDim2.fromOffset(394, 120), Parent = card })
local stateText = W.text({ Text = "", FontFace = Theme.Body, TextSize = 20, TextXAlignment = LEFT, Position = UDim2.fromOffset(28, 280), Size = UDim2.fromOffset(394, 26), Parent = card })
local learn, learnLabel = W.button({ Text = "LEARN  ·  1 SP", Primary = true, TextSize = 26, Position = UDim2.fromOffset(28, 320), Size = UDim2.fromOffset(394, 60), Parent = card })
local note = W.text({ Text = "", FontFace = Theme.Body, TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(28, 388), Size = UDim2.fromOffset(394, 22), Parent = card })

new("Frame", { Position = UDim2.fromOffset(28, 432), Size = UDim2.fromOffset(394, 1), BackgroundColor3 = Theme.Text, BackgroundTransparency = 0.85, BorderSizePixel = 0, Parent = card })
W.text({ Text = "SYNERGIES", FontFace = Theme.Body, TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(28, 448), Size = UDim2.fromOffset(394, 22), Parent = card })
for i, syn in Tree.Synergies do
	local y = 476 + (i - 1) * 92
	new("Frame", { Position = UDim2.fromOffset(28, y + 10), Size = UDim2.fromOffset(10, 10), Rotation = 45, BackgroundColor3 = GOLD, BorderSizePixel = 0, Parent = card })
	W.text({ Text = syn.Name, TextSize = 24, TextColor3 = GOLD, TextXAlignment = LEFT, Position = UDim2.fromOffset(50, y), Size = UDim2.fromOffset(372, 30), Parent = card })
	W.text({ Text = spot[syn.A].node.Name .. "  +  " .. spot[syn.B].node.Name, FontFace = Theme.Body, TextSize = 17, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(50, y + 30), Size = UDim2.fromOffset(372, 22), Parent = card })
	W.text({ Text = syn.Text, FontFace = Theme.Body, TextSize = 19, TextXAlignment = LEFT, TextWrapped = true, Position = UDim2.fromOffset(50, y + 52), Size = UDim2.fromOffset(372, 26), Parent = card })
end

local respec = W.button({ Text = "REFUND  ·  R$ " .. Tree.RefundPrice, TextSize = 22, Position = UDim2.fromOffset(28, 790), Size = UDim2.fromOffset(394, 52), Parent = card })
W.text({ Text = "Gives back every skill point.", FontFace = Theme.Body, TextSize = 16, TextColor3 = Theme.Dim, Position = UDim2.fromOffset(28, 844), Size = UDim2.fromOffset(394, 20), Parent = card })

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

function draw()
	local set = learnedSet()
	local points = player:GetAttribute("SkillPoints") or 0
	pointsText.Text = tostring(points)
	local keystoneHeld = false
	for key in set do
		if spot[key] and spot[key].node.Tier == 5 then
			keystoneHeld = true
		end
	end
	for key, s in spot do
		local u = s.ui
		local st = state(key, set, keystoneHeld)
		local sel = key == selected
		local col = if u.keystone then GOLD else s.branch.Color
		u.stroke.Color = if sel then GOLD elseif st == "locked" or st == "keystone" then Theme.Dim else col
		u.stroke.Transparency = if sel or st ~= "locked" then 0 else 0.45
		u.stroke.Thickness = if sel then 4 else 3
		u.b.BackgroundColor3 = if st == "learned" then col else Theme.Panel
		u.dot.BackgroundColor3 = if st == "learned" then Theme.Ink else col
		u.dot.BackgroundTransparency = if st == "available" or st == "learned" then 0 else 1
		u.lock.Visible = st == "locked" or st == "keystone"
		u.label.TextColor3 = if sel then GOLD elseif st == "learned" then col elseif st == "available" then Theme.Text else Theme.Dim
		for _, l in s.links or {} do
			local lit = set[key] and set[l.from]
			l.ui.BackgroundColor3 = if lit then col else Theme.Text
			l.ui.BackgroundTransparency = if lit then 0.1 else 0.82
		end
	end
	for _, syn in Tree.Synergies do
		local on = set[syn.A] and set[syn.B]
		for _, d in syn.dots or {} do
			d.BackgroundTransparency = if on then 0 else 0.65
			d.Size = if on then UDim2.fromOffset(9, 9) else UDim2.fromOffset(6, 6)
		end
	end
	local s = spot[selected]
	local node, br = s.node, s.branch
	local st = state(selected, set, keystoneHeld)
	tag.BackgroundColor3 = br.Color
	branchText.Text = br.Name
	branchText.TextColor3 = br.Color
	tierText.Text = if node.Tier == 5 then "KEYSTONE  ·  ONE ACROSS ALL BRANCHES" else "TIER " .. node.Tier
	nameText.Text = node.Name
	nameText.TextColor3 = if node.Tier == 5 then GOLD else Theme.Text
	descText.Text = (node.Text:gsub("^KEYSTONE%. ", ""))
	stateText.Text = if st == "learned" then "LEARNED" elseif st == "available" then "AVAILABLE" elseif st == "keystone" then "LOCKED  ·  YOU ALREADY HOLD A KEYSTONE" else "LOCKED  ·  LEARN THE NODE BELOW IT FIRST"
	stateText.TextColor3 = if st == "learned" or st == "available" then br.Color else Theme.Dim
	local c = cost(node)
	learn.Visible = st ~= "learned"
	learnLabel.Text = "LEARN  ·  " .. c .. " SP"
	learn:SetAttribute("Disabled", (st ~= "available" or points < c) or nil)
	if note:GetAttribute("Flash") then
		note:SetAttribute("Flash", nil)
	else
		note.Text = if st == "available" and points < c then "Not enough skill points. Level up to earn more."
			else "You have " .. points .. " of " .. (player:GetAttribute("SkillPointsTotal") or 0) .. " skill points."
		note.TextColor3 = Theme.Dim
	end
	respec:SetAttribute("Disabled", next(set) == nil or nil)
end

selected = Tree.Branches[1].Nodes[1].Key
draw()

learn.Activated:Connect(function()
	if learn:GetAttribute("Disabled") then
		return
	end
	Sfx.play("MenuClick")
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
	draw()
end)
for _, attr in { "Skills", "SkillPoints", "SkillPointsTotal" } do
	player:GetAttributeChangedSignal(attr):Connect(draw)
end

back.Activated:Connect(function()
	Menu.show(nil)
end)
Menu.on("SKILLS", function()
	Menu.show(page)
end)

return page
