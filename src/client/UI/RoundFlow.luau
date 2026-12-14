-- Round-end sequence, shown one after another from the server's events:
-- ROUND N SURVIVED -> CHOOSE AN UPGRADE (3 cards, countdown) -> UPGRADE <NAME> -> N ZOMBIES / ROUND N.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local icon = require(script.Parent.WeaponIcon)
local bulletIcon = require(script.Parent.BulletIcon)
local Net = require(script.Parent.Parent.Net)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local RoundIntro = require(script.Parent.RoundIntro)

local player = Players.LocalPlayer
local CENTER = Enum.TextXAlignment.Center
local KHAKI_HEX = "#C4BA98"
-- card icon = upgrade category: weapon silhouettes where we have a model, a big glyph otherwise
local WEAPON_ICON = { Weapon = "Pistol", Sight = "Pistol", Melee = "Knife" }
local BULLET_ICON = { Bullet = true, Gore = true } -- ammo + what bullets do to bodies
local GLYPH = { Economy = "$", Survival = "+" }
-- rarityRank 1-5 (contract round 4)
local RARITY = {
	{ name = "COMMON", color = Color3.fromHex("9A9A9A") },
	{ name = "UNCOMMON", color = Color3.fromHex("4CAF50") },
	{ name = "RARE", color = Color3.fromHex("3D8BFF") },
	{ name = "EPIC", color = Color3.fromHex("A64DFF") },
	{ name = "LEGENDARY", color = Color3.fromHex("FFB52E") },
}
local RANK = { COMMON = 1, UNCOMMON = 2, RARE = 3, EPIC = 4, LEGENDARY = 5 }
local SPIN_FIRST, SPIN_GAP = 1.0, 0.5 -- slot i lands at FIRST + GAP * (i - 1) seconds

local gui = new("ScreenGui", {
	Name = "RoundFlow",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 8,
	ScreenInsets = Enum.ScreenInsets.None,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

local function label(props)
	props.BackgroundTransparency = 1
	props.FontFace = props.FontFace or Theme.Font
	props.TextColor3 = props.TextColor3 or Theme.Text
	props.TextXAlignment = props.TextXAlignment or CENTER
	return new("TextLabel", props)
end

local function group(pos, size)
	local g = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = pos,
		Size = size,
		BackgroundTransparency = 1,
		Visible = false,
		Parent = gui,
	})
	fit(g)
	return g
end

-- Fade a whole group by tweening each element between its built ("shown") look and invisible.
-- (CanvasGroup would be simpler but blurs past 1024 px.)
local FIELDS = {
	TextLabel = { "TextTransparency", "BackgroundTransparency" },
	TextButton = { "BackgroundTransparency" },
	Frame = { "BackgroundTransparency" },
	ImageLabel = { "ImageTransparency" },
	ViewportFrame = { "ImageTransparency" },
	UIStroke = { "Transparency" },
}
local shownLook = {}

local function remember(g)
	for _, d in g:GetDescendants() do
		local fields = FIELDS[d.ClassName]
		if fields then
			local look = {}
			for _, f in fields do
				look[f] = d[f]
			end
			shownLook[d] = look
		end
	end
end

-- while any round message shows, the local player carries FlowBusy (DropPopup shrinks up out of its way)
local busy = {}
local function setBusy(g, on)
	busy[g] = on or nil
	game:GetService("Players").LocalPlayer:SetAttribute("FlowBusy", next(busy) ~= nil)
end

local function fade(g, to, time)
	g.Visible = true
	if to < 1 then
		setBusy(g, true)
	end
	local info = TweenInfo.new(time, Enum.EasingStyle.Quad)
	local last
	for d, look in shownLook do
		if d:IsDescendantOf(g) then
			local goal = {}
			for f, v in look do
				goal[f] = to == 1 and 1 or v
			end
			last = TweenService:Create(d, info, goal)
			last:Play()
		end
	end
	task.wait(time)
	g.Visible = to < 1
	if to >= 1 then
		setBusy(g, false)
	end
end

-- show for `hold` seconds with a fade in/out
local function flash(g, hold)
	fade(g, 0, 0.35)
	task.wait(hold)
	fade(g, 1, 0.4)
end

-- One job at a time, in arrival order.
local queue, running = {}, false
local function enqueue(job)
	table.insert(queue, job)
	if running then
		return
	end
	running = true
	task.spawn(function()
		while #queue > 0 do
			table.remove(queue, 1)()
		end
		running = false
	end)
end

-- a. ROUND N SURVIVED (centre-right)
local survived = group(UDim2.fromScale(0.62, 0.42), UDim2.fromOffset(900, 80))
local survivedText = label({ TextSize = 54, Size = UDim2.fromScale(1, 1), Parent = survived })

-- d. N ZOMBIES / ROUND N
local start = group(UDim2.fromScale(0.5, 0.3), UDim2.fromOffset(600, 132))
local startCount = label({ TextSize = 34, TextColor3 = Theme.Alert, Size = UDim2.new(1, 0, 0, 42), Parent = start })
new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.3, Parent = startCount })
local startRound = label({ TextSize = 62, Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 0, 70), Parent = start })

-- e. BOSS ROUND: a dark band across the screen, red rules racing out, the title slamming in
local bossCard = group(UDim2.fromScale(0.5, 0.36), UDim2.fromOffset(1920, 360))
local band = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(1, 0, 0, 290),
	BackgroundColor3 = Theme.Ink,
	BackgroundTransparency = 0.2,
	BorderSizePixel = 0,
	Parent = bossCard,
}, {
	new("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.1), NumberSequenceKeypoint.new(0.8, 0.1), NumberSequenceKeypoint.new(1, 1),
		}),
	}),
})
local rules = {}
for i, y in { 0.5 - 132 / 360, 0.5 + 132 / 360 } do
	rules[i] = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, y),
		Size = UDim2.fromOffset(1100, 3),
		BackgroundColor3 = Theme.Alert,
		BorderSizePixel = 0,
		Parent = bossCard,
	}, {
		new("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0), NumberSequenceKeypoint.new(0.75, 0), NumberSequenceKeypoint.new(1, 1),
			}),
		}),
	})
end
local bossRound = label({ TextSize = 26, TextColor3 = Theme.Khaki, Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 0, 30), Parent = bossCard })
local bossWord = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 88), Size = UDim2.fromOffset(1200, 160), BackgroundTransparency = 1, Parent = bossCard })
local bossPop = new("UIScale", { Parent = bossWord })
-- red offset copy behind the title reads as a hot glow / misprint
label({ Text = "BOSS ROUND", TextSize = 156, TextColor3 = Theme.Red, TextTransparency = 0.25, Position = UDim2.fromOffset(6, 5), Size = UDim2.fromScale(1, 1), Parent = bossWord })
label({ Text = "BOSS ROUND", TextSize = 156, Size = UDim2.fromScale(1, 1), Parent = bossWord })
local bossName = label({ TextSize = 40, TextColor3 = Theme.Alert, Position = UDim2.fromOffset(0, 252), Size = UDim2.new(1, 0, 0, 46), Parent = bossCard })
new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.2, Parent = bossName })

local vignette = new("Frame", {
	BackgroundColor3 = Theme.Blood,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Size = UDim2.fromScale(1, 1),
	Parent = gui,
})

local function showBossCard(data)
	bossRound.Text = "ROUND " .. tostring(data.round or "")
	bossName.Text = tostring(data.boss.title or "")
	for _, r in rules do
		r.Size = UDim2.fromOffset(0, 3)
	end
	bossPop.Scale = 1.6
	Sfx.play("BossSting")
	fade(bossCard, 0, 0.15)
	TweenService:Create(bossPop, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	for _, r in rules do
		TweenService:Create(r, TweenInfo.new(0.6, Enum.EasingStyle.Quart), { Size = UDim2.fromOffset(1300, 3) }):Play()
	end
	-- blood-red pulse over the whole screen, twice
	for _ = 1, 2 do
		vignette.BackgroundTransparency = 0.72
		TweenService:Create(vignette, TweenInfo.new(0.7, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
		task.wait(0.8)
	end
	task.wait(1.5)
	TweenService:Create(bossPop, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.9 }):Play()
	fade(bossCard, 1, 0.4)
end

-- c. UPGRADE <NAME> banner on a dark bar
local banner = group(UDim2.fromScale(0.5, 0.2), UDim2.fromOffset(820, 120))
new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.15, BorderSizePixel = 0, Parent = banner })
label({ Text = "UPGRADE", TextSize = 20, TextColor3 = Theme.Khaki, Position = UDim2.fromOffset(0, 20), Size = UDim2.new(1, 0, 0, 26), Parent = banner })
local bannerName = label({ TextSize = 48, Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 0, 56), Parent = banner })

-- b. CHOOSE AN UPGRADE
local dim = new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Visible = false,
	Parent = gui,
})
local choose = group(UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(1340, 820))
label({ Text = "CHOOSE AN UPGRADE", TextSize = 68, Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 80), Parent = choose })
local countdown = label({ TextSize = 54, TextColor3 = Theme.Khaki, Position = UDim2.fromOffset(0, 92), Size = UDim2.new(1, 0, 0, 60), Parent = choose })

-- numbers in descriptions get the accent colour ("+8% Reload Speed")
local function rich(text, hot)
	text = (text or ""):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
	local color = hot and "#5A3A1E" or KHAKI_HEX
	return (text:gsub("([%+%-]?%d+%.?%d*[%%x]?)", '<font color="' .. color .. '">%1</font>'))
end

local cards = {}
for i = 1, 3 do
	local button = new("TextButton", {
		Text = "",
		AutoButtonColor = false,
		Selectable = true,
		ClipsDescendants = true,
		Position = UDim2.fromOffset(40 + (i - 1) * 430, 190),
		Size = UDim2.fromOffset(400, 580),
		BackgroundColor3 = Theme.Panel,
		BorderSizePixel = 0,
		Parent = choose,
	})
	-- rarity wash from the top of the card, under everything else
	local tint = new("Frame", {
		Name = "Tint",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = button,
	})
	local gradient = new("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.45),
			NumberSequenceKeypoint.new(0.55, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = tint,
	})
	local card = {
		button = button,
		tint = tint,
		gradient = gradient,
		pop = new("UIScale", { Parent = button }),
		stroke = new("UIStroke", { Thickness = 0, Transparency = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = button }),
		home = button.Position,
		rarity = label({ TextSize = 24, TextColor3 = Theme.Dim, Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 28), Parent = button }),
		name = label({ TextSize = 38, TextWrapped = true, Position = UDim2.fromOffset(20, 56), Size = UDim2.fromOffset(360, 90), Parent = button }),
		image = new("ImageLabel", { BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Position = UDim2.fromOffset(50, 160), Size = UDim2.fromOffset(300, 190), Parent = button }),
		view = new("ViewportFrame", { Position = UDim2.fromOffset(50, 160), Size = UDim2.fromOffset(300, 190), Parent = button }),
		bullet = new("Frame", { BackgroundTransparency = 1, Visible = false, Position = UDim2.fromOffset(50, 160), Size = UDim2.fromOffset(300, 190), Parent = button }),
		glyph = label({ TextSize = 150, Position = UDim2.fromOffset(50, 160), Size = UDim2.fromOffset(300, 190), Parent = button }),
		desc = label({ FontFace = Theme.Body, TextSize = 30, RichText = true, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(30, 380), Size = UDim2.fromOffset(340, 170), Parent = button }),
	}
	bulletIcon(card.bullet, 165)
	card.flash = new("Frame", {
		Name = "Flash",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 5,
		Parent = button,
	})
	cards[i] = card
end

for _, g in { survived, start, banner, choose, bossCard } do
	remember(g)
	for d in shownLook do
		if d:IsDescendantOf(g) then
			for f in shownLook[d] do
				d[f] = 1
			end
		end
	end
end

-- the spin/land effects drive these themselves; keep them out of the group fade
for _, card in cards do
	shownLook[card.tint], shownLook[card.flash], shownLook[card.stroke] = nil, nil, nil
end

local offer -- { options, picked, closed, ready }

local function rarityOf(option)
	local rank = tonumber(option and option.rarityRank) or RANK[tostring(option and option.rarity or ""):upper()] or 1
	rank = math.clamp(rank, 1, 5)
	return RARITY[rank], rank
end

local function paint(card, hot)
	if not card.landed then
		return
	end
	local info = TweenInfo.new(0.12)
	TweenService:Create(card.button, info, { BackgroundColor3 = hot and Theme.Khaki or Theme.Panel }):Play()
	card.name.TextColor3 = hot and Theme.Ink or Theme.Text
	card.rarity.TextColor3 = hot and Theme.Ink or rarityOf(card.option).color
	card.desc.TextColor3 = hot and Theme.Ink or Theme.Text
	card.desc.Text = rich(card.option and card.option.desc, hot)
	card.image.ImageColor3 = hot and Theme.Ink or Color3.new(1, 1, 1)
	card.glyph.TextColor3 = hot and Theme.Ink or Theme.Text
end

local function pick(i)
	if not offer or offer.picked or not offer.ready or not cards[i].option then
		return
	end
	offer.picked = i
	Net.fire("UpgradePick", cards[i].option.id)
	Sfx.play("CardPick")
	for j, card in cards do
		paint(card, j == i)
		card.button.BackgroundTransparency = j == i and 0 or 0.5
	end
end

for i, card in cards do
	card.button.MouseEnter:Connect(function()
		if offer and not offer.picked then
			Sfx.play("CardHover")
			paint(card, true)
		end
	end)
	card.button.MouseLeave:Connect(function()
		if offer and not offer.picked then
			paint(card, false)
		end
	end)
	card.button.SelectionGained:Connect(function()
		if offer and not offer.picked then
			paint(card, true)
		end
	end)
	card.button.SelectionLost:Connect(function()
		if offer and not offer.picked then
			paint(card, false)
		end
	end)
	card.button.Activated:Connect(function()
		pick(i)
	end)
end

UserInputService.InputBegan:Connect(function(input)
	if not offer or offer.picked then
		return
	end
	local n = ({ [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3 })[input.KeyCode]
	if n then
		pick(n)
	end
end)

local function setIcon(card, option)
	local id = option.icon
	card.image.Visible, card.view.Visible, card.glyph.Visible, card.bullet.Visible = false, false, false, false
	if type(id) == "number" or (type(id) == "string" and id:match("^rbxasset")) then
		card.image.Image = type(id) == "number" and "rbxassetid://" .. id or id
		card.image.Visible = true
	elseif BULLET_ICON[id] then
		card.bullet.Visible = true
	elseif WEAPON_ICON[id] then
		icon(card.view, WEAPON_ICON[id])
		card.view.Visible = true
	else
		card.glyph.Text = GLYPH[id] or ""
		card.glyph.Visible = true
	end
end

-- the "?" face while a slot spins
local function blank(card)
	card.landed = false
	card.name.Text = "?"
	card.name.TextSize = 140
	card.name.Size = UDim2.fromOffset(360, 420)
	card.name.TextColor3 = Theme.Dim
	card.rarity.Text = ""
	card.desc.Text = ""
	card.image.Visible, card.view.Visible, card.glyph.Visible, card.bullet.Visible = false, false, false, false
	card.tint.BackgroundTransparency = 1
	card.button.BackgroundColor3 = Theme.Panel
end

local function burst(card, color, rank)
	local centre = card.button.AbsolutePosition + card.button.AbsoluteSize / 2 - gui.AbsolutePosition
	for _ = 1, 6 + rank * 3 do
		local size = math.random(6, 10 + rank * 2)
		local bit = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(centre.X, centre.Y),
			Size = UDim2.fromOffset(size, size),
			Rotation = math.random(0, 90),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			ZIndex = 6,
			Parent = gui,
		})
		local a = math.random() * math.pi * 2
		local d = 140 + math.random() * (80 + rank * 50)
		local t = TweenService:Create(bit, TweenInfo.new(0.55 + math.random() * 0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(centre.X + math.cos(a) * d, centre.Y + math.sin(a) * d),
			Rotation = bit.Rotation + math.random(-180, 180),
			BackgroundTransparency = 1,
		})
		t:Play()
		t.Completed:Once(function()
			bit:Destroy()
		end)
	end
end

local function land(card, option)
	local rarity, rank = rarityOf(option)
	card.landed = true
	card.name.TextSize = 38
	card.name.Size = UDim2.fromOffset(360, 90)
	card.name.Text = tostring(option.name or ""):upper()
	card.rarity.Text = rarity.name
	card.gradient.Color = ColorSequence.new(rarity.color)
	card.tint.BackgroundTransparency = 0
	setIcon(card, option)
	paint(card, false)
	Sfx.play(rank >= 4 and "PowerOn" or "MagIn")

	card.flash.BackgroundTransparency = 0.1
	TweenService:Create(card.flash, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
	card.pop.Scale = 1.08 + rank * 0.03
	TweenService:Create(card.pop, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	card.stroke.Color = rarity.color
	card.stroke.Thickness = 2 + rank
	card.stroke.Transparency = 0
	TweenService:Create(card.stroke, TweenInfo.new(0.8), { Transparency = rank >= 3 and 0.4 or 1, Thickness = 2 }):Play()
	burst(card, rarity.color, rank)
	-- short shake, harder for rarer cards
	task.spawn(function()
		for k = 1, 8 do
			local amount = (1 - k / 8) * (3 + rank * 2)
			card.button.Position = card.home + UDim2.fromOffset((math.random() - 0.5) * amount * 2, (math.random() - 0.5) * amount * 2)
			task.wait(0.03)
		end
		card.button.Position = card.home
	end)
end

-- each slot flickers through random names/rarity colours, slowing down, then lands in order
local function spin(mine, options)
	local names = {}
	for _, o in options do
		table.insert(names, tostring(o.name or "?"):upper())
	end
	local start = os.clock()
	local done = 0
	for i, card in cards do
		if card.option then
			task.spawn(function()
				local landAt = start + SPIN_FIRST + SPIN_GAP * (i - 1)
				while os.clock() < landAt and offer == mine do
					local r = RARITY[math.random(1, 5)]
					card.name.TextSize = 40
					card.name.Size = UDim2.fromOffset(360, 90)
					card.name.Text = names[math.random(1, #names)] or "?"
					card.name.TextColor3 = r.color
					card.gradient.Color = ColorSequence.new(r.color)
					card.tint.BackgroundTransparency = 0.5
					Sfx.play("HitTick")
					-- ticks slow down as the slot is about to land
					local left = landAt - os.clock()
					task.wait(math.clamp(0.22 - left * 0.12, 0.05, 0.2))
				end
				if offer == mine then
					land(card, card.option)
				end
				done += 1
				if done == #options and offer == mine then
					mine.ready = true
					if UserInputService.GamepadEnabled then
						GuiService.SelectedObject = cards[2].button
					end
				end
			end)
		end
	end
end

local function showOffer(data)
	local options = type(data) == "table" and data.options or {}
	local timeout = type(data) == "table" and tonumber(data.timeout) or 15
	offer = { options = options }
	local mine = offer
	for i, card in cards do
		card.option = options[i]
		card.button.Visible = options[i] ~= nil
		card.button.BackgroundTransparency = 0
		card.button.Position = card.home
		card.stroke.Transparency = 1
		blank(card)
	end
	player:SetAttribute("Choosing", true)
	-- Modal frees the mouse from first-person lock while the cards are up
	cards[2].button.Modal = true
	dim.Visible = true
	TweenService:Create(dim, TweenInfo.new(0.3), { BackgroundTransparency = 0.45 }):Play()
	task.spawn(fade, choose, 0, 0.3)
	task.delay(0.3, spin, mine, options)

	local ends = os.clock() + timeout
	while not mine.closed and os.clock() < ends + 4 do
		local left = math.max(0, math.ceil(ends - os.clock()))
		countdown.Text = mine.picked and "" or tostring(left)
		task.wait(0.1)
	end

	offer = nil
	cards[2].button.Modal = false
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(choose) then
		GuiService.SelectedObject = nil
	end
	player:SetAttribute("Choosing", false)
	TweenService:Create(dim, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
	fade(choose, 1, 0.3)
	dim.Visible = false
end

-- the round-1 intro plays once per match (a new match = GameState back to Playing; joining later never sees round 1)
local introShown = false
workspace:GetAttributeChangedSignal("GameState"):Connect(function()
	if workspace:GetAttribute("GameState") ~= "Playing" then
		introShown = false
	end
end)

Net.on("RoundEvent", function(data)
	if type(data) ~= "table" then
		return
	end
	if data.kind == "Survived" then
		enqueue(function()
			if data.boss then
				Sfx.play("BossCleared")
				survivedText.Text = ("BOSS DEFEATED  ·  ROUND %s SURVIVED"):format(tostring(data.round or ""))
				flash(survived, 2.2)
				return
			end
			survivedText.Text = ("ROUND %s SURVIVED"):format(tostring(data.round or ""))
			flash(survived, 1.3)
		end)
	elseif data.kind == "Start" and type(data.boss) == "table" then
		enqueue(function()
			showBossCard(data)
		end)
	elseif data.kind == "Start" and tonumber(data.round) == 1 and not introShown then
		introShown = true
		enqueue(function()
			RoundIntro.play(data)
		end)
	elseif data.kind == "Start" then
		enqueue(function()
			Sfx.play("RoundStart") -- (user 2026-12-02: "sound music when each round starts")
			local n = tonumber(data.zombies) or 0
			startCount.Text = n == 1 and "1 ZOMBIE" or n .. " ZOMBIES"
			startRound.Text = "ROUND " .. tostring(data.round or "")
			flash(start, 2)
		end)
	end
end)

Net.on("UpgradeOffer", function(data)
	enqueue(function()
		showOffer(data)
	end)
end)

Net.on("UpgradeChosen", function(data)
	if offer then
		offer.closed = true
	end
	enqueue(function()
		bannerName.Text = tostring(type(data) == "table" and data.name or ""):upper()
		flash(banner, 1.2)
	end)
end)

-- never leave the round-end screens over the menu or the results (an END GAME mid-pick)
local function sync()
	gui.Enabled = not player:GetAttribute("InMenu") and not player:GetAttribute("InResults")
end
player:GetAttributeChangedSignal("InMenu"):Connect(sync)
player:GetAttributeChangedSignal("InResults"):Connect(sync)

return gui
