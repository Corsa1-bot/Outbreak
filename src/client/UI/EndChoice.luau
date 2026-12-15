-- The global ESCAPE / ENDLESS choice screen (server Services/EndChoice, Config/EndChoice: the vote rule). Every map's
-- ending opens the same screen; the map supplies its title + labels (ReplicatedStorage.EndChoice attrs) and its radio
-- line (remote "Radio", shown in the header while the screen is up).
-- Look (user 2026-12-15: "lacking what we implemented into our new UI in main menu"): built from the menu's kit, no
-- look-alikes: UI/CardKit cards (backdrop wash + pool + light bands, shadowed names, lift on hover, the red stamp for
-- the result), UI/Slant chips (YOUR VOTE gold, the per-card perk), the shop's gold selected outline, UI/Scale fit
-- (phones grow it to the safe area), Theme fonts. Over the frozen round: the camera blurred, an ink vignette, the HUD
-- (and the radio subtitle, shown here instead) held off and put back as their owners left them.
--   Header plate: the map's card art dimmed behind an ink fade (the join loader's sign), map name kicker, the title
--     84 px + the red bar, the radio line; the seconds left big on the right.
--   Two big cards: ESCAPE (khaki, the evac helicopter in 3D, rotors turning) / ENDLESS (red, a frame-built horde under
--     an infinity mark): label, the map's description, a perk chip, the key chip ([1] / [2], pad X / Y glyphs, none on
--     touch), a foot with the voters' headshots + the count. Your pick: gold outline + glow + YOUR VOTE.
--   Bottom: a segmented timer bar (one block per second, red in the last 5 with a tick), the squad's name chips (who
--     voted what, like the team bar), the rule + how to vote for the input in use.
--   Result: the winner pops + flashes + the CHOSEN stamp slams, the other dims + shrinks, a sting; then it fades.
-- Click / tap a card (the whole card is a button; player attr InVote frees + shows the cursor while it's up), press 1 / 2 (Q / E are taken), pad X / Y or select + A; a vote
-- can change until it closes.
-- Studio: player attrs UIInput = "touch" | "gamepad" | "keyboard" (hint chips) and UIDevice = "phone" (scaled as on an
-- 844x390 phone; capture the centred 844:390 box); rigs in workspace.DevMates (attrs DisplayName, SquadSlot, EndVote)
-- show as squad members.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Config = require(ReplicatedStorage.Shared.Config.EndChoice)
local RadioLines = require(ReplicatedStorage.Shared.Config.Radio).Lines
local PlayConfig = require(ReplicatedStorage.Shared.Config.Play)
local HeliModel = require(ReplicatedStorage.Shared.Modules.HeliModel)
local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local W = require(script.Parent.Widgets)
local Kit = require(script.Parent.CardKit)
local Slant = require(script.Parent.Slant)
local Device = require(script.Parent.Device)
local Net = require(script.Parent.Parent.Net)
local Sfx = require(script.Parent.Parent.FX.Sfx)

local player = Players.LocalPlayer
local studio = RunService:IsStudio()
local rgb = Color3.fromRGB
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local txt, shadowed = Kit.txt, Kit.shadowed

local BW, BH = 1320, 760 -- the layout box (1080p px)
local CW, CH, CY = 642, 452, 200 -- a card, and its top
local ESC_COL, END_COL = Theme.Khaki, Theme.Red
local PICK = Kit.GOLD
local HOLD = { "Hud", "RoundIntro", "AdminPanel" } -- screens held off while it's up (the radio subtitle shows in our header)

local EndChoice = {}
local state: Folder?

local gui = new("ScreenGui", {
	Name = "EndChoice",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 44, -- over the HUD + round cards, under the settings / END GAME (46) and cutscenes (55)
	Enabled = false,
	ScreenInsets = Enum.ScreenInsets.None,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})
-- the round behind: an ink vignette (darker at the edges, like the menu's shades); Active so taps don't reach the game
local dim = new("Frame", { Name = "Dim", Active = true, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = gui })
local dimShade = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = dim }, {
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.3, 0.6), NumberSequenceKeypoint.new(0.7, 0.6), NumberSequenceKeypoint.new(1, 0.1),
	}) }),
})

local box = new("Frame", { Name = "Box", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(BW, BH), BackgroundTransparency = 1, Parent = gui })
local boxScale = fit(box)
-- the open pop / close shrink (its own scale: UI/Scale owns the box's)
local pop = new("Frame", { Name = "Pop", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = box })
local popScale = new("UIScale", { Parent = pop })
-- the free mouse while the screen is up (first person locks it otherwise)
local modal = new("TextButton", { Text = "", Modal = true, BackgroundTransparency = 1, Size = UDim2.fromOffset(1, 1), Parent = pop })

-- ── the header plate: the map's card art behind an ink fade, the title sign, the radio line, the seconds ──────────
local plate = new("Frame", { Name = "Plate", Size = UDim2.fromOffset(BW, 180), BackgroundColor3 = Kit.CARD_BG, BorderSizePixel = 0, ClipsDescendants = true, Parent = pop })
new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Text, Transparency = 0.86, Thickness = 1, Parent = plate })
local mapArt = new("ImageLabel", { Name = "MapArt", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop, ImageColor3 = rgb(120, 120, 120), Parent = plate })
new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = plate }, {
	new("UIGradient", { Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.45, 0.35), NumberSequenceKeypoint.new(0.75, 0.6), NumberSequenceKeypoint.new(1, 0.2),
	}) }),
})
new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = plate }, {
	new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.55, 1), NumberSequenceKeypoint.new(1, 0.3) }) }),
})
local kicker = txt({ RichText = true, TextSize = 26, TextColor3 = Theme.Khaki, TextXAlignment = LEFT, Position = UDim2.fromOffset(34, 16), Size = UDim2.fromOffset(900, 30), Parent = plate })
local title = shadowed({ TextSize = 84, TextXAlignment = LEFT, Position = UDim2.fromOffset(30, 40), Size = UDim2.fromOffset(960, 92), Parent = plate })
new("Frame", { Position = UDim2.fromOffset(36, 138), Size = UDim2.fromOffset(84, 5), BackgroundColor3 = Theme.Red, BorderSizePixel = 0, Parent = plate })
local radio = txt({
	RichText = true, FontFace = Theme.Body, TextSize = 24, TextColor3 = Theme.Text, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd,
	Position = UDim2.fromOffset(140, 126), Size = UDim2.fromOffset(850, 30), Parent = plate,
})
local closesIn = txt({ Text = "VOTE CLOSES IN", FontFace = Theme.Body, TextSize = 22, TextColor3 = Theme.Dim, TextXAlignment = RIGHT, Position = UDim2.fromOffset(BW - 334, 18), Size = UDim2.fromOffset(300, 28), Parent = plate })
local secs = txt({ TextSize = 100, TextXAlignment = RIGHT, Position = UDim2.fromOffset(BW - 334, 40), Size = UDim2.fromOffset(300, 110), Parent = plate })
new("UIStroke", { Color = Theme.Ink, Thickness = 2, Transparency = 0.2, Parent = secs })
local secsScale = new("UIScale", { Parent = secs })

-- ── key chips: [1] / [2], the pad's X / Y glyphs (none on touch) ─────────────────────────────────────────────────
local function keyChip(parent, pos: UDim2, s: number, key: string, pad: Enum.KeyCode, z: number)
	local chip = new("Frame", { Name = "Key", Position = pos, Size = UDim2.fromOffset(s, s), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = z, Parent = parent })
	local rim = new("UIStroke", { Color = Theme.Khaki, Thickness = 2, Transparency = 0.2, Parent = chip })
	local label = txt({ Text = key, TextSize = math.floor(s * 0.6), Size = UDim2.fromScale(1, 1), ZIndex = z, Parent = chip })
	local glyph = new("ImageLabel", { Size = UDim2.fromScale(0.8, 0.8), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Visible = false, ZIndex = z, Parent = chip })
	return function(mode: string)
		chip.Visible = mode ~= "touch"
		local pad_ = mode == "gamepad"
		label.Visible = not pad_
		glyph.Visible = pad_
		if pad_ and glyph.Image == "" then
			glyph.Image = UserInputService:GetImageForKeyCode(pad)
		end
		chip.BackgroundTransparency = if pad_ then 1 else 0.3
		rim.Enabled = not pad_
	end
end

-- ── card art ──────────────────────────────────────────────────────────────────────────────────────────────────────
local movers = {} -- per-frame art motion while the screen is up: fn(t)

-- ESCAPE: the evac helicopter (Modules/HeliModel, the one that flies in) side-on in a lit viewport, rotors turning
local function heliArt(art: Frame)
	local vp = new("ViewportFrame", {
		Name = "Heli", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3,
		Ambient = rgb(178, 172, 160), LightColor = rgb(255, 238, 214), LightDirection = Vector3.new(-0.35, -1, 0.45), Parent = art,
	})
	local ok, model = pcall(HeliModel.build, CFrame.new())
	if not ok or not model then
		return
	end
	local ladder = model:FindFirstChild("Ladder")
	if ladder then
		ladder:Destroy() -- (hangs under the belly: the card frames the airframe)
	end
	model.Parent = vp
	-- framed on the airframe (the rotor disc is twice its width: the heli came out small)
	local rotor = model:FindFirstChild("MainRotor") :: Model?
	if rotor then
		rotor.Parent = nil
	end
	local cf, size = model:GetBoundingBox()
	if rotor then
		rotor.Parent = model
	end
	local look = Vector3.new(-1, -0.22, 0.5).Unit -- camera looks from the front-right, a little above (nose is -Z)
	local up = Vector3.yAxis
	local right = look:Cross(up).Unit
	local up2 = right:Cross(look).Unit
	local function extent(axis: Vector3): number
		return math.abs(cf.RightVector:Dot(axis)) * size.X + math.abs(cf.UpVector:Dot(axis)) * size.Y + math.abs(cf.LookVector:Dot(axis)) * size.Z
	end
	local aspect = art.Size.X.Offset / math.max(art.Size.Y.Offset, 1)
	local half = math.tan(math.rad(14))
	local dist = math.max(extent(right) / aspect, extent(up2)) / (2 * half) * 1.12 + extent(look) / 2
	local cam = new("Camera", { FieldOfView = 28, Parent = vp })
	vp.CurrentCamera = cam
	local centre = cf.Position + Vector3.new(0, size.Y * 0.1, 0)
	local tail = model:FindFirstChild("TailRotor") :: Model?
	local rotor0 = rotor and rotor:GetPivot()
	local tail0 = tail and tail:GetPivot()
	table.insert(movers, function(t: number)
		if rotor and rotor0 then
			rotor:PivotTo(rotor0 * CFrame.Angles(0, t * 2.4, 0))
		end
		if tail and tail0 then
			tail:PivotTo(tail0 * CFrame.Angles(t * 7, 0, 0))
		end
		-- a slow hover: the camera drifts, the model stays put (one CFrame a frame)
		local bob = Vector3.new(0, math.sin(t * 1.3) * 0.25, 0)
		cam.CFrame = CFrame.lookAt(centre - look * dist + bob + right * math.sin(t * 0.4) * 0.6, centre + bob * 0.4)
	end)
end

-- ENDLESS: the horde without end: rows of silhouettes swaying in the red, an infinity mark over them (frames only)
local function hordeArt(art: Frame)
	local w, h = art.Size.X.Offset, art.Size.Y.Offset
	-- the infinity mark: two linked rings, a soft glow ring behind each
	local mark = new("Frame", { Name = "Infinity", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(w / 2, 62), Size = UDim2.fromOffset(220, 100), BackgroundTransparency = 1, ZIndex = 3, Parent = art })
	local markScale = new("UIScale", { Parent = mark })
	for _, x in { 60, 160 } do
		for _, g in { { 22, 0.82 }, { 11, 0 } } do
			new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, 50), Size = UDim2.fromOffset(88, 88), BackgroundTransparency = 1, ZIndex = 3, Parent = mark }, {
				new("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
				new("UIStroke", { Color = Theme.Alert, Thickness = g[1], Transparency = g[2] }),
			})
		end
	end
	-- three rows, far to near: smaller, fainter and redder at the back
	local rows = {
		{ n = 15, head = 16, y = h - 58, col = rgb(70, 14, 12), tr = 0.25 },
		{ n = 11, head = 24, y = h - 30, col = rgb(40, 10, 10), tr = 0.1 },
		{ n = 8, head = 34, y = h + 4, col = Theme.Ink, tr = 0 },
	}
	local rng = Random.new(7)
	for ri, r in rows do
		for i = 1, r.n do
			local s = r.head * (0.88 + rng:NextNumber() * 0.24)
			local x = (i - 0.5 + (rng:NextNumber() - 0.5) * 0.5) * w / r.n
			local fig = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(x, r.y), Size = UDim2.fromOffset(s * 2.4, s * 3.2), BackgroundTransparency = 1, ZIndex = 3 + ri, Parent = art })
			local z = 3 + ri
			-- head (tilted), shoulders, an arm reaching up on some
			new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, (rng:NextNumber() - 0.5) * s * 0.3, 0, 0), Size = UDim2.fromOffset(s, s * 1.08), Rotation = (rng:NextNumber() - 0.5) * 30, BackgroundColor3 = r.col, BackgroundTransparency = r.tr, BorderSizePixel = 0, ZIndex = z, Parent = fig }, {
				new("UICorner", { CornerRadius = UDim.new(0.45, 0) }),
			})
			new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, s * 0.92), Size = UDim2.fromOffset(s * 2.1, s * 2.4), BackgroundColor3 = r.col, BackgroundTransparency = r.tr, BorderSizePixel = 0, ZIndex = z, Parent = fig }, {
				new("UICorner", { CornerRadius = UDim.new(0.3, 0) }),
			})
			if rng:NextNumber() < 0.45 then
				local side = if rng:NextNumber() < 0.5 then -1 else 1
				new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, side * s * 0.95, 0, s * 1.4), Size = UDim2.fromOffset(s * 0.42, s * 1.7), Rotation = side * (18 + rng:NextNumber() * 22), BackgroundColor3 = r.col, BackgroundTransparency = r.tr, BorderSizePixel = 0, ZIndex = z, Parent = fig })
			end
			local x0, phase, speed = x, rng:NextNumber() * 6.28, 0.9 + rng:NextNumber() * 0.8
			local sway = 2 + ri
			table.insert(movers, function(t: number)
				fig.Position = UDim2.fromOffset(x0 + math.sin(t * speed + phase) * sway, r.y + math.abs(math.sin(t * speed * 1.6 + phase)) * -sway * 0.8)
				fig.Rotation = math.sin(t * speed + phase) * 4
			end)
		end
	end
	table.insert(movers, function(t: number)
		markScale.Scale = 1 + math.sin(t * 2.2) * 0.035
	end)
end

-- ── the two cards ─────────────────────────────────────────────────────────────────────────────────────────────────
local function card(x: number, accent: Color3, vote: string, key: string, pad: Enum.KeyCode, perk: string, perkCols: { Color3 }, artFn)
	local b = new("TextButton", {
		Name = if vote == "escape" then "Escape" else "Endless", Text = "", AutoButtonColor = false, Selectable = true,
		Position = UDim2.fromOffset(x, CY), Size = UDim2.fromOffset(CW, CH), BackgroundColor3 = Kit.CARD_BG, BorderSizePixel = 0, Parent = pop,
	})
	b.SelectionImageObject = new("Frame", { BackgroundTransparency = 1 }) -- (our own gold outline shows the focus)
	local stroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = accent, Transparency = 0.7, Thickness = 2, Parent = b })
	Kit.backdrop(b, accent)
	-- your pick: a gold glow ring outside the outline (pulses)
	local ring = new("Frame", { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 18, 1, 18), BackgroundTransparency = 1, Visible = false, Parent = b })
	local ringStroke = new("UIStroke", { Color = PICK, Thickness = 7, Transparency = 0.5, Parent = ring })
	local label = shadowed({ TextSize = 76, TextXAlignment = LEFT, Position = UDim2.fromOffset(30, 12), Size = UDim2.fromOffset(CW - 140, 86), ZIndex = 4, Parent = b })
	local desc = txt({ FontFace = Theme.Body, TextSize = 26, TextColor3 = Theme.Text, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Position = UDim2.fromOffset(32, 96), Size = UDim2.fromOffset(CW - 64, 64), ZIndex = 4, Parent = b })
	local chip = keyChip(b, UDim2.fromOffset(CW - 30 - 54, 24), 54, key, pad, 5)
	local art = new("Frame", { Name = "Art", Position = UDim2.fromOffset(16, 150), Size = UDim2.fromOffset(CW - 32, 210), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 3, Parent = b })
	artFn(art)
	-- the perk chip, a UI/Slant tag over the art's lower left
	local perkTag = Slant.shape({ Name = "Perk", Position = UDim2.fromOffset(26, CH - 84 - 52), Size = UDim2.fromOffset(196, 40), Color = perkCols[1], Color2 = perkCols[2], Slant = 12, ZIndex = 6, Parent = b })
	txt({ Text = perk, TextSize = 24, TextColor3 = Theme.Ink, Size = UDim2.fromScale(1, 1), ZIndex = 7, Parent = perkTag })
	-- the foot: who voted for it (headshots) + the count
	local foot = new("Frame", { Name = "Foot", Position = UDim2.fromOffset(0, CH - 84), Size = UDim2.fromOffset(CW, 84), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 4, Parent = b })
	local pips = new("Frame", { Name = "Pips", Position = UDim2.fromOffset(24, 14), Size = UDim2.fromOffset(CW - 260, 56), BackgroundTransparency = 1, ZIndex = 5, Parent = foot }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local none = txt({ Text = "NO VOTES YET", FontFace = Theme.Body, TextSize = 24, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(26, 0), Size = UDim2.fromOffset(300, 84), ZIndex = 5, Parent = foot })
	local count = txt({ TextSize = 40, TextColor3 = accent, TextXAlignment = RIGHT, Position = UDim2.fromOffset(CW - 254, 0), Size = UDim2.fromOffset(228, 84), ZIndex = 5, Parent = foot })
	new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.4, Parent = count })
	-- YOUR VOTE: a gold slanted tag on the foot's top edge
	local mine = Slant.shape({ Name = "Mine", Position = UDim2.fromOffset(CW - 30 - 190, CH - 84 - 22), Size = UDim2.fromOffset(190, 40), Color = Kit.GOLD, Color2 = Kit.GOLD2, Slant = 12, ZIndex = 8, Parent = b })
	txt({ Text = "YOUR VOTE", TextSize = 24, TextColor3 = Theme.Ink, Size = UDim2.fromScale(1, 1), ZIndex = 9, Parent = mine })
	mine.Visible = false
	-- flash (the result + a vote press), dim (lost)
	local flash = new("Frame", { Name = "Flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 10, Parent = b })
	local shade = new("Frame", { Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 10, Parent = b })
	-- hover lift (CardKit), press squash, the pad's selection counts as hover
	local sc = Kit.lift(b, stroke, 0.7)
	local up = 1 + math.min(0.03, 12 / CW)
	b.MouseButton1Down:Connect(function()
		TweenService:Create(sc, Theme.Quick, { Scale = up - 0.035 }):Play()
	end)
	b.MouseButton1Up:Connect(function()
		TweenService:Create(sc, Kit.LIFT_IN, { Scale = up }):Play()
	end)
	b.SelectionGained:Connect(function()
		Sfx.play("MenuHover")
		TweenService:Create(sc, Kit.LIFT_IN, { Scale = up }):Play()
		TweenService:Create(stroke, Theme.Quick, { Transparency = 0.1 }):Play()
	end)
	b.SelectionLost:Connect(function()
		TweenService:Create(sc, Theme.Quick, { Scale = 1 }):Play()
		TweenService:Create(stroke, Theme.Quick, { Transparency = 0.7 }):Play()
	end)
	return {
		button = b, stroke = stroke, ring = ring, ringStroke = ringStroke, label = label, desc = desc, chip = chip, pips = pips, none = none,
		count = count, mine = mine, flash = flash, shade = shade, scale = sc, accent = accent, vote = vote, shown = {},
	}
end
local escape = card(0, ESC_COL, "escape", "1", Enum.KeyCode.ButtonX, "WIN THE RUN", { Theme.Khaki, rgb(160, 150, 112) }, heliArt)
local endless = card(BW - CW, END_COL, "endless", "2", Enum.KeyCode.ButtonY, ("x%s PASS XP"):format(tostring(Config.EndlessXPMult)), { Kit.GOLD, Kit.GOLD2 }, hordeArt)
local cards = { escape, endless }

-- ── the bottom: segmented timer, the squad's chips, the rule + how to vote ────────────────────────────────────────
local SEG_N = math.max(1, math.floor(Config.VoteTime + 0.5))
local SEG_GAP = 5
local SEG_W = (BW - (SEG_N - 1) * SEG_GAP) / SEG_N
local segs = {}
for i = 1, SEG_N do
	local back = new("Frame", { Position = UDim2.fromOffset((i - 1) * (SEG_W + SEG_GAP), 674), Size = UDim2.fromOffset(SEG_W, 12), BackgroundColor3 = Theme.Text, BackgroundTransparency = 0.88, BorderSizePixel = 0, Parent = pop })
	segs[i] = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Khaki, BorderSizePixel = 0, Parent = back })
end
local squad = new("Frame", { Name = "Squad", Position = UDim2.fromOffset(0, 702), Size = UDim2.fromOffset(780, 58), BackgroundTransparency = 1, Parent = pop }, {
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
})
local tally = txt({ LayoutOrder = 0, TextSize = 26, TextXAlignment = LEFT, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 58), Parent = squad })
local rule = txt({ FontFace = Theme.Body, TextSize = 22, TextColor3 = Theme.Dim, TextXAlignment = RIGHT, TextWrapped = true, Position = UDim2.fromOffset(BW - 560, 702), Size = UDim2.fromOffset(560, 58), Parent = pop })
-- the result line (replaces the bar + rule once it's decided)
local verdictRow = new("Frame", { Name = "Verdict", Position = UDim2.fromOffset(0, 668), Size = UDim2.fromOffset(BW, 70), BackgroundTransparency = 1, Visible = false, Parent = pop })
local verdict = shadowed({ TextSize = 60, Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(BW, 70), Parent = verdictRow })

-- ── helpers ───────────────────────────────────────────────────────────────────────────────────────────────────────
local function plural(n: number): string
	return ("%d VOTE%s"):format(n, if n == 1 then "" else "S")
end

local function hex(c: Color3): string
	return c:ToHex()
end

local function inputMode(): string
	local forced = studio and player:GetAttribute("UIInput")
	if forced == "touch" or forced == "gamepad" or forced == "keyboard" then
		return forced
	end
	if studio and player:GetAttribute("UIDevice") == "phone" then
		return "touch"
	end
	local last = UserInputService:GetLastInputType()
	if last.Name:match("^Gamepad") then
		return "gamepad"
	end
	return if Device.touch() then "touch" else "keyboard"
end

-- the squad: players in this match (SquadSlot), Studio DevMates rigs too
type Member = { key: string, name: string, id: number?, slot: number, vote: string? }
local function roster(): { Member }
	local list: { Member } = {}
	for _, p in Players:GetPlayers() do
		local slot = p:GetAttribute("SquadSlot")
		if slot then
			table.insert(list, { key = tostring(p.UserId), name = p.DisplayName, id = p.UserId, slot = tonumber(slot) or 9, vote = p:GetAttribute("EndVote") })
		end
	end
	local mates = studio and workspace:FindFirstChild("DevMates")
	if mates then
		for _, rig in mates:GetChildren() do
			table.insert(list, {
				key = "dev:" .. rig.Name, name = tostring(rig:GetAttribute("DisplayName") or rig.Name), slot = tonumber(rig:GetAttribute("SquadSlot")) or 9,
				vote = rig:GetAttribute("EndVote") :: string?,
			})
		end
	end
	table.sort(list, function(a, b)
		return a.slot < b.slot
	end)
	return list
end

-- a headshot square (a rig gets its initial)
local function face(m: Member, s: number, props)
	props.Size = UDim2.fromOffset(s, s)
	local f
	if m.id and m.id > 0 then
		f = W.avatar(m.id, props)
	else
		props.BackgroundColor3 = Theme.Panel
		props.BorderSizePixel = 0
		f = new("Frame", props)
		txt({ Text = m.name:sub(1, 1):upper(), TextSize = math.floor(s * 0.6), Size = UDim2.fromScale(1, 1), ZIndex = props.ZIndex, Parent = f })
	end
	return f
end

local chips = {} -- member key -> { frame, sub, stroke }
local frozen = false -- the vote closed: the counts + faces stay as they were (the server clears EndVote at once)
local function drawSquad(list: { Member })
	local seen = {}
	for i, m in list do
		seen[m.key] = true
		local c = chips[m.key]
		if not c then
			local f = new("Frame", { Name = m.key, LayoutOrder = i, Size = UDim2.fromOffset(200, 56), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.35, BorderSizePixel = 0, Parent = squad })
			local st = new("UIStroke", { Color = Theme.Text, Transparency = 0.86, Thickness = 1, Parent = f })
			face(m, 46, { Position = UDim2.fromOffset(5, 5), Parent = f })
			txt({ Text = m.name:upper(), TextSize = 24, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(60, 2), Size = UDim2.fromOffset(134, 28), Parent = f })
			local sub = txt({ FontFace = Theme.Body, TextSize = 20, TextXAlignment = LEFT, Position = UDim2.fromOffset(60, 28), Size = UDim2.fromOffset(134, 24), Parent = f })
			c = { frame = f, sub = sub, stroke = st }
			chips[m.key] = c
		end
		c.frame.LayoutOrder = i
		local v = m.vote
		local col = if v == "escape" then ESC_COL elseif v == "endless" then END_COL else Theme.Dim
		c.sub.Text = if v == "escape" then escape.label.Text elseif v == "endless" then endless.label.Text else "VOTING..."
		c.sub.TextColor3 = col
		c.stroke.Color = if v then col else Theme.Text
		c.stroke.Transparency = if v then 0.2 else 0.86
	end
	for k, c in chips do
		if not seen[k] then
			c.frame:Destroy()
			chips[k] = nil
		end
	end
end

local function drawPips(cd, list: { Member })
	local seen = {}
	for i, m in list do
		if m.vote == cd.vote then
			seen[m.key] = true
			local f = cd.shown[m.key]
			if not f then
				f = face(m, 56, { Name = m.key, ZIndex = 6, Parent = cd.pips })
				new("UIStroke", { Color = cd.accent, Thickness = 2, Parent = f })
				local s = new("UIScale", { Scale = 0.2, Parent = f })
				TweenService:Create(s, Kit.LIFT_IN, { Scale = 1 }):Play()
				cd.shown[m.key] = f
			end
			f.LayoutOrder = i
		end
	end
	for k, f in cd.shown do
		if not seen[k] then
			f:Destroy()
			cd.shown[k] = nil
		end
	end
end

local function mapName(id: string?): string
	for _, m in PlayConfig.Maps do
		if m.Id == id then
			return m.Name, m.Image
		end
	end
	return "", nil
end

local function draw()
	local s = state
	if not s or frozen then
		return
	end
	title.Text = tostring(s:GetAttribute("Title") or Config.Defaults.Title)
	local name, image = mapName(s:GetAttribute("Map"))
	kicker.Text = (if name ~= "" then name .. '<font color="#' .. hex(Theme.Dim) .. '">  ·  </font>' else "") .. '<font color="#' .. hex(Theme.Dim) .. '">CHOOSE TOGETHER</font>'
	mapArt.Image = image or ""
	escape.label.Text = tostring(s:GetAttribute("EscapeLabel") or Config.Defaults.EscapeLabel)
	escape.desc.Text = tostring(s:GetAttribute("EscapeDesc") or Config.Defaults.EscapeDesc)
	endless.label.Text = tostring(s:GetAttribute("EndlessLabel") or Config.Defaults.EndlessLabel)
	endless.desc.Text = tostring(s:GetAttribute("EndlessDesc") or Config.Defaults.EndlessDesc)
	local list = roster()
	local mine = player:GetAttribute("EndVote")
	local mode = inputMode()
	for _, cd in cards do
		drawPips(cd, list)
		local faces = 0
		for _ in cd.shown do
			faces += 1
		end
		-- (the server's count; the faces can run ahead of it for a beat, and Studio DevMates only show as faces)
		local n = math.max((s:GetAttribute(if cd.vote == "escape" then "Escape" else "Endless") or 0) :: number, faces)
		cd.count.Text = if n > 0 then plural(n) else ""
		cd.none.Visible = n == 0
		local picked = mine == cd.vote
		cd.ring.Visible = picked
		cd.mine.Visible = picked
		cd.stroke.Color = if picked then PICK else cd.accent
		cd.stroke.Thickness = if picked then 4 else 2
		if picked then
			cd.stroke.Transparency = 0
		end
		cd.chip(mode)
	end
	drawSquad(list)
	local voted = 0
	for _, m in list do
		if m.vote then
			voted += 1
		end
	end
	voted = math.max(voted, (s:GetAttribute("Escape") or 0) + (s:GetAttribute("Endless") or 0))
	tally.Text = ("%d / %d VOTED"):format(voted, math.max(s:GetAttribute("Voters") or 0, #list))
	local how = if mode == "touch" then "TAP A CARD TO VOTE" elseif mode == "gamepad" then "PRESS X OR Y TO VOTE" else "CLICK A CARD OR PRESS 1 / 2"
	rule.Text = how .. "  ·  CHANGE IT ANY TIME\nMOST VOTES WINS  ·  A TIE ESCAPES"
end

-- ── voting ────────────────────────────────────────────────────────────────────────────────────────────────────────
local function vote(v: string)
	if not gui.Enabled or frozen or not state or not state:GetAttribute("Open") then
		return
	end
	local cd = if v == "endless" then endless else escape
	if player:GetAttribute("EndVote") ~= v then
		Sfx.play("CardPick")
		cd.flash.BackgroundTransparency = 0.75
		TweenService:Create(cd.flash, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
	end
	Net.fire("EndChoice", { vote = v })
end
escape.button.Activated:Connect(function()
	vote("escape")
end)
endless.button.Activated:Connect(function()
	vote("endless")
end)
local openedAt = 0 -- os.clock() the vote opened: keys/pad within KEY_GUARD s are ignored (1/2 also swap guns: a
local KEY_GUARD = 0.8 -- swap pressed as it opened cast a vote by accident in a 2026-12-15 test)
UserInputService.InputBegan:Connect(function(input, processed)
	if not gui.Enabled or os.clock() - openedAt < KEY_GUARD then
		return
	end
	local k = input.KeyCode
	if k == Enum.KeyCode.ButtonX then
		vote("escape")
	elseif k == Enum.KeyCode.ButtonY then
		vote("endless")
	elseif processed then
		return
	elseif k == Enum.KeyCode.One then
		vote("escape")
	elseif k == Enum.KeyCode.Two then
		vote("endless")
	end
end)
UserInputService.LastInputTypeChanged:Connect(function()
	if gui.Enabled then
		draw()
	end
end)

-- ── the radio line in the header (the subtitle screen is held off while we're up) ────────────────────────────────
Net.on("Radio", function(data)
	local line = type(data) == "table" and RadioLines[data.key]
	if not (gui.Enabled and line and type(line.Chunks) == "table") then
		return
	end
	local words = {}
	for _, c in line.Chunks do
		table.insert(words, tostring(c[2]))
	end
	radio.Text = '<font color="#' .. hex(Theme.Khaki) .. '">RADIO</font>   ' .. table.concat(words, " ")
	radio.TextTransparency = 1
	TweenService:Create(radio, Theme.Fade, { TextTransparency = 0 }):Play()
end)

-- ── the round behind: blur + the HUD held off, put back as their owners left them ────────────────────────────────
local function blurFx(): BlurEffect
	local cam = workspace.CurrentCamera
	local b = cam:FindFirstChild("EndChoiceBlur") :: BlurEffect?
	if not b then
		b = new("BlurEffect", { Name = "EndChoiceBlur", Size = 0, Parent = cam })
	end
	return b :: BlurEffect
end

local held = {} -- ScreenGui -> { was, conn }
local function holdScreens()
	local pg = player:FindFirstChildOfClass("PlayerGui")
	for _, name in HOLD do
		local g = pg and pg:FindFirstChild(name)
		if g and g:IsA("ScreenGui") and not held[g] then
			local rec = { was = g.Enabled, conn = nil :: RBXScriptConnection? }
			local busy = true
			g.Enabled = false
			busy = false
			-- its owner turning it on/off meanwhile is remembered as the state to put back
			rec.conn = g:GetPropertyChangedSignal("Enabled"):Connect(function()
				if busy then
					return
				end
				rec.was = g.Enabled
				if g.Enabled then
					busy = true
					g.Enabled = false
					busy = false
				end
			end)
			held[g] = rec
		end
	end
end
local function releaseScreens()
	for g, rec in held do
		if rec.conn then
			rec.conn:Disconnect()
		end
		if g.Parent then
			g.Enabled = rec.was
		end
	end
	table.clear(held)
end

-- ── open / close ──────────────────────────────────────────────────────────────────────────────────────────────────
local token = 0
local stepConn: RBXScriptConnection?
local shownAt = 0
local lastSec = -1

local function step()
	local s = state
	local t = os.clock() - shownAt
	for _, fn in movers do
		fn(t)
	end
	for _, cd in cards do
		if cd.ring.Visible then
			cd.ringStroke.Transparency = 0.45 + math.sin(t * 4) * 0.2
		end
	end
	-- Studio phone check: scaled as an 844x390 phone would be (UI/Scale's phone fit), on the window's size
	if studio and player:GetAttribute("UIDevice") == "phone" then
		local vp = workspace.CurrentCamera.ViewportSize
		local k = math.min(vp.X / 844, vp.Y / 390)
		local base = math.min(844 / 1920, 390 / 1080)
		boxScale.Scale = math.min(base * 1.6, (422 - 6) / (BW / 2), (195 - 6) / (BH / 2)) * k
	end
	if not s or frozen then
		return
	end
	local left = math.max(0, (s:GetAttribute("EndsAt") or 0) - workspace:GetServerTimeNow())
	local urgent = left <= 5
	for i, seg in segs do
		local fill = math.clamp(left - (i - 1), 0, 1)
		seg.Size = UDim2.fromScale(fill, 1)
		seg.BackgroundColor3 = if urgent then Theme.Red else Theme.Khaki
	end
	local sec = math.ceil(left)
	if sec ~= lastSec then
		lastSec = sec
		secs.Text = tostring(sec)
		secs.TextColor3 = if urgent then Theme.Alert else Theme.Text
		if urgent and sec > 0 then
			secsScale.Scale = 1.22
			TweenService:Create(secsScale, Kit.LIFT_IN, { Scale = 1 }):Play()
			Sfx.play("HitTick")
		end
	end
end

local function hide(fade: boolean)
	token += 1
	local my = token
	modal.Visible = false
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then
		GuiService.SelectedObject = nil
	end
	local blur = blurFx()
	local function done()
		if my ~= token then
			return
		end
		gui.Enabled = false
		gui:SetAttribute("Closed", true) -- (a cutscene's GUI hold must not turn us back on: World/EvacCine.holdGuis)
		player:SetAttribute("InVote", nil) -- (the mouse back to the camera: Camera/FirstPerson)
		blur.Size = 0
		if stepConn then
			stepConn:Disconnect()
			stepConn = nil
		end
		releaseScreens()
	end
	if fade and gui.Enabled then
		TweenService:Create(popScale, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.94 }):Play()
		TweenService:Create(dim, Theme.Fade, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(dimShade, Theme.Fade, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(blur, Theme.Fade, { Size = 0 }):Play()
		task.delay(0.3, done)
	else
		done()
	end
end

local function show()
	if not state or player:GetAttribute("InMenu") or not player:GetAttribute("SquadSlot") then
		return
	end
	token += 1
	local first = not gui.Enabled
	if first then
		openedAt = os.clock()
	end
	gui.Enabled = true
	gui:SetAttribute("Closed", nil)
	player:SetAttribute("InVote", true) -- the cursor free + shown, fire held (Camera/FirstPerson, Combat/Loadout)
	modal.Visible = true
	frozen = false
	lastSec = -1
	closesIn.Text = "VOTE CLOSES IN"
	verdictRow.Visible = false
	for _, seg in segs do
		seg.Parent.Visible = true
	end
	rule.Visible, squad.Visible = true, true
	for _, cd in cards do
		cd.flash.BackgroundTransparency, cd.shade.BackgroundTransparency = 1, 1
		cd.scale.Scale = 1
		local stamp = cd.button:FindFirstChild("Stamp")
		if stamp then
			stamp:Destroy()
		end
	end
	if first then
		shownAt = os.clock()
		radio.Text = ""
		holdScreens()
		dim.BackgroundTransparency, dimShade.BackgroundTransparency = 1, 1
		TweenService:Create(dim, Theme.Fade, { BackgroundTransparency = 0.55 }):Play()
		TweenService:Create(dimShade, Theme.Fade, { BackgroundTransparency = 0 }):Play()
		TweenService:Create(blurFx(), Theme.Fade, { Size = 14 }):Play()
		popScale.Scale = 0.86
		TweenService:Create(popScale, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		Sfx.play("CamWhoosh")
	end
	if not stepConn then
		stepConn = RunService.RenderStepped:Connect(step)
	end
	draw()
	if inputMode() == "gamepad" then
		GuiService.SelectedObject = escape.button
	end
	local my = token
	task.spawn(function()
		local s = state :: Folder
		while my == token and s:GetAttribute("Open") do
			draw()
			task.wait(0.1)
		end
	end)
end

local function result(r: string?, data)
	local my = token
	frozen = true
	modal.Visible = false
	if not gui.Enabled then
		return
	end
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then
		GuiService.SelectedObject = nil
	end
	local win = if r == "endless" then endless else escape
	local lose = if win == escape then endless else escape
	local e = tonumber(data and data.escape) or (state and state:GetAttribute("Escape")) or 0
	local n = tonumber(data and data.endless) or (state and state:GetAttribute("Endless")) or 0
	-- the bar + rule make way for the verdict
	for _, seg in segs do
		seg.Parent.Visible = false
	end
	rule.Visible, squad.Visible = false, false
	verdict.Text = ("%s WINS  ·  %d – %d"):format(win.label.Text, if win == escape then e else n, if win == escape then n else e)
	verdict.TextColor3 = win.accent
	closesIn.Text, secs.Text = "DECIDED", ""
	verdictRow.Visible = true
	-- winner: a flash, a pop, the stamp slams on; the other dims and sinks back
	win.flash.BackgroundTransparency = 0.35
	TweenService:Create(win.flash, TweenInfo.new(0.6, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
	win.scale.Scale = 1.1
	TweenService:Create(win.scale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.03 }):Play()
	win.stroke.Color, win.stroke.Thickness, win.stroke.Transparency = win.accent, 4, 0
	TweenService:Create(lose.shade, TweenInfo.new(0.4), { BackgroundTransparency = 0.35 }):Play()
	TweenService:Create(lose.scale, TweenInfo.new(0.4, Enum.EasingStyle.Quad), { Scale = 0.96 }):Play()
	TweenService:Create(lose.stroke, TweenInfo.new(0.4), { Transparency = 0.9 }):Play()
	lose.ring.Visible, lose.mine.Visible = false, false
	Sfx.play("RevealEpic")
	task.delay(0.15, function()
		if my == token and gui.Enabled then
			Kit.stamp(win.button, "CHOSEN", 250, 68, UDim2.fromOffset(CW - 160, 118), 11, true) -- (over the text side, clear of the art)
		end
	end)
	task.wait(2.6)
	if my == token then
		hide(true)
	end
end

-- a safety net: nothing of ours is left on once the screen is off (blur, held screens)
task.spawn(function()
	while true do
		task.wait(1.5)
		if not gui.Enabled then
			local b = workspace.CurrentCamera:FindFirstChild("EndChoiceBlur") :: BlurEffect?
			if b and b.Size > 0.5 then
				b.Size = 0
			end
			if next(held) then
				releaseScreens()
			end
		end
	end
end)

function EndChoice.start()
	state = ReplicatedStorage:WaitForChild("EndChoice", 30) :: Folder?
	if not state then
		return
	end
	Net.on("EndChoice", function(data)
		if type(data) ~= "table" then
			return
		end
		if data.kind == "Open" then
			show()
		elseif data.kind == "Result" then
			task.spawn(result, data.result, data)
		end
	end)
	for _, a in { "Escape", "Endless", "Voters", "Title" } do
		state:GetAttributeChangedSignal(a):Connect(draw)
	end
	-- closed: keep the faces + counts as they were (the server clears every EndVote right after)
	state:GetAttributeChangedSignal("Open"):Connect(function()
		if state and not state:GetAttribute("Open") then
			frozen = true
		end
	end)
	player:GetAttributeChangedSignal("EndVote"):Connect(draw)
	player:GetAttributeChangedSignal("UIInput"):Connect(draw)
	player:GetAttributeChangedSignal("UIDevice"):Connect(function()
		if not player:GetAttribute("UIDevice") then
			local vp = workspace.CurrentCamera.ViewportSize
			boxScale.Scale = math.min(vp.X / 1920, vp.Y / 1080) -- (the desktop fit back; UI/Scale refits on the next change)
		end
		draw()
	end)
	-- joined (or back from the menu) while it is open
	if state:GetAttribute("Open") then
		show()
	end
	player:GetAttributeChangedSignal("InMenu"):Connect(function()
		if player:GetAttribute("InMenu") then
			hide(false)
		elseif state and state:GetAttribute("Open") then
			show()
		end
	end)
	workspace:GetAttributeChangedSignal("GameState"):Connect(function()
		if workspace:GetAttribute("GameState") ~= "Playing" then
			hide(false)
		end
	end)
end

return EndChoice
