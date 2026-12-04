-- Co-op: our points + health widget (UI/PointsBar) again for each TEAMMATE, stacked just above ours at 0.78x
-- (user 2026-12-03: "show the teammates' points + health identical to ours, just above and slightly smaller with
-- their name"). Same fonts, colours, rolling points and bar + lagging trail, plus their name and state on top:
-- DOWN + bleed-out seconds (red), BEING REVIVED (khaki), DEAD (spectating, dimmed), LEFT (disconnected, faded until
-- the match ends). Hidden in solo and outside a match.
-- Order = the server's SquadSlot attr (join order, kept for the match): the first slot sits nearest our own widget.
-- Reads only replicated state: player attrs SquadSlot / Points / Downed / DownedUntil / BeingRevived + the Humanoid.
-- Studio: rigs in workspace.DevMates count as teammates (attrs on the rig: DisplayName, SquadSlot, Points, Downed,
-- DownedUntil, BeingRevived, DevLeft = true for the disconnected look).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local commas = require(script.Parent.Commas)
local gui = require(script.Parent.Hud)
local own = require(script.Parent.PointsBar)

local me = Players.LocalPlayer
local studio = RunService:IsStudio()

local K = 0.78 -- size against our own widget
-- PointsBar's width is 440 (1080p px); teammates' panels (bar, HP readout, state) are 10 % narrower than that
-- (user 2026-12-04: "the healthbar for teammates is too long, make it a bit shorter (about 10%)")
local WIDTH = math.floor(440 * 0.9)
local PH = math.floor(84 * K) -- panel height: name line + the PointsBar row + bar
local GAP = 10
local ABOVE = 70 + 30 -- our widget's height + room for its "+N" pop-ups

local function s(n)
	return math.floor(n * K + 0.5)
end

-- anchored where our widget is and scaled with it (its UIScale, phone fit included), so the stack always clears it
local team = new("Frame", {
	Name = "Team",
	AnchorPoint = own.AnchorPoint,
	Position = own.Position,
	Size = UDim2.fromOffset(s(WIDTH), 0),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = gui,
})
local scale = new("UIScale", { Parent = team })
local ownScale = own:FindFirstChildOfClass("UIScale")
local function follow()
	scale.Scale = if ownScale then ownScale.Scale else 1
end
if ownScale then
	ownScale:GetPropertyChangedSignal("Scale"):Connect(follow)
end
follow()

local function word(parent, order, size, font, color, pad)
	return new("TextLabel", {
		LayoutOrder = order,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, s(size)),
		FontFace = font,
		TextSize = s(size),
		TextColor3 = color,
		TextYAlignment = Enum.TextYAlignment.Bottom,
		BackgroundTransparency = 1,
		Parent = parent,
	}, { new("UIPadding", { PaddingBottom = UDim.new(0, s(pad)) }) })
end

local function row(props, align)
	props.BackgroundTransparency = 1
	return new("Frame", props, {
		new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = align,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			Padding = UDim.new(0, s(8)),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
end

-- one panel, laid out like PointsBar at K: name + state, points + POINTS, HP / max, bar with trail
local function panel()
	local p = {}
	p.frame = new("Frame", { AnchorPoint = Vector2.new(0, 1), Size = UDim2.fromOffset(s(WIDTH), PH), BackgroundTransparency = 1, Parent = team })
	p.name = new("TextLabel", {
		Size = UDim2.fromOffset(s(WIDTH - 150), s(22)), FontFace = Theme.Font, TextSize = s(22), TextColor3 = Theme.Khaki,
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, BackgroundTransparency = 1, Parent = p.frame,
	})
	p.state = new("TextLabel", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(s(WIDTH), 0), Size = UDim2.fromOffset(s(200), s(22)),
		FontFace = Theme.Font, TextSize = s(20), TextColor3 = Theme.Alert, TextXAlignment = Enum.TextXAlignment.Right,
		BackgroundTransparency = 1, Text = "", Parent = p.frame,
	})
	local left = row({ Position = UDim2.fromOffset(0, s(18)), Size = UDim2.fromOffset(s(280), s(52)), Parent = p.frame }, Enum.HorizontalAlignment.Left)
	p.points = word(left, 1, 44, Theme.Font, Theme.Text, 0)
	p.pointsWord = word(left, 2, 18, Theme.Body, Theme.Dim, 6)
	p.pointsWord.Text = "POINTS"
	local right = row({ Position = UDim2.fromOffset(s(WIDTH - 200), s(18)), Size = UDim2.fromOffset(s(200), s(52)), Parent = p.frame }, Enum.HorizontalAlignment.Right)
	p.hp = word(right, 1, 26, Theme.Font, Theme.Text, 4)
	p.maxHp = word(right, 2, 16, Theme.Body, Theme.Dim, 6)
	p.bar = new("Frame", {
		Position = UDim2.fromOffset(0, s(80)), Size = UDim2.fromOffset(s(WIDTH), math.max(3, s(4))),
		BackgroundColor3 = Theme.Text, BackgroundTransparency = 0.88, BorderSizePixel = 0, Parent = p.frame,
	})
	p.trail = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Text, BackgroundTransparency = 0.45, BorderSizePixel = 0, Parent = p.bar })
	p.fill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Red, BorderSizePixel = 0, Parent = p.bar })
	-- base transparencies, for dimming the whole panel (dead / left)
	p.base = {}
	for _, o in p.frame:GetDescendants() do
		if o:IsA("TextLabel") then
			p.base[o] = { "TextTransparency", o.TextTransparency }
		elseif o:IsA("Frame") and o.BackgroundTransparency < 1 then
			p.base[o] = { "BackgroundTransparency", o.BackgroundTransparency }
		end
	end
	p.shown = Instance.new("NumberValue")
	p.shown.Changed:Connect(function(v)
		p.points.Text = commas(v + 0.5)
	end)
	return p
end

local function dim(p, amount)
	if p.dimmed == amount then
		return
	end
	p.dimmed = amount
	for o, b in p.base do
		o[b[1]] = 1 - (1 - b[2]) * (1 - amount)
	end
end

-- ── entries: one per teammate (players keyed by UserId so a rejoin takes its panel back; Dev rigs by instance)
local entries = {}

local function charOf(src)
	if src:IsA("Player") then
		return src.Character
	end
	return src
end

local function setHealth(e, instant)
	local hum = e.hum
	local health = if hum and hum.Parent then hum.Health else 0
	local max = if hum then math.max(hum.MaxHealth, 1) else 100
	local frac = math.clamp(health / max, 0, 1)
	e.p.hp.Text = tostring(math.ceil(health))
	e.p.maxHp.Text = "/ " .. math.ceil(max)
	if instant then
		e.p.fill.Size, e.p.trail.Size = UDim2.fromScale(frac, 1), UDim2.fromScale(frac, 1)
		return
	end
	TweenService:Create(e.p.fill, TweenInfo.new(0.12), { Size = UDim2.fromScale(frac, 1) }):Play()
	local lag = frac < e.p.trail.Size.X.Scale and 0.4 or 0
	TweenService:Create(e.p.trail, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, lag), {
		Size = UDim2.fromScale(frac, 1),
	}):Play()
end

local function bindChar(e)
	local char = charOf(e.src)
	if e.char == char and (not char or e.hum) then
		return
	end
	if e.healthConn then
		e.healthConn:Disconnect()
		e.healthConn = nil
	end
	e.char = char
	e.hum = char and char:FindFirstChildOfClass("Humanoid")
	if e.hum then
		e.healthConn = e.hum.HealthChanged:Connect(function()
			setHealth(e)
		end)
		local maxConn = e.hum:GetPropertyChangedSignal("MaxHealth"):Connect(function()
			setHealth(e)
		end)
		local h = e.healthConn
		e.healthConn = { Disconnect = function()
			h:Disconnect()
			maxConn:Disconnect()
		end }
	end
	setHealth(e, true)
end

local function setPoints(e, instant)
	local now = e.src:GetAttribute("Points") or 0
	if now == e.lastPoints then
		return
	end
	e.lastPoints = now
	if instant then
		e.p.shown.Value = now
		e.p.points.Text = commas(now)
	else
		TweenService:Create(e.p.shown, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { Value = now }):Play()
	end
end

local function attach(e, src)
	if e.pointsConn then
		e.pointsConn:Disconnect()
	end
	e.src = src
	e.left = false
	e.char, e.hum = nil, nil
	e.p.name.Text = string.upper(if src:IsA("Player") then src.DisplayName else (src:GetAttribute("DisplayName") or src.Name))
	e.pointsConn = src:GetAttributeChangedSignal("Points"):Connect(function()
		setPoints(e)
	end)
	e.lastPoints = nil
	setPoints(e, true)
	bindChar(e)
end

local function drop(key)
	local e = entries[key]
	if e then
		if e.pointsConn then
			e.pointsConn:Disconnect()
		end
		if e.healthConn then
			e.healthConn:Disconnect()
		end
		e.p.frame:Destroy()
		e.p.shown:Destroy()
		entries[key] = nil
	end
end

-- who is in the squad right now: key -> source
local function squad()
	local list = {}
	for _, p in Players:GetPlayers() do
		if p ~= me and p:GetAttribute("SquadSlot") then
			list[p.UserId] = p
		end
	end
	if studio then
		local mates = workspace:FindFirstChild("DevMates")
		if mates then
			for _, m in mates:GetChildren() do
				if m:IsA("Model") then
					list[m] = m
				end
			end
		end
	end
	return list
end

local function stateOf(e)
	local src = e.src
	if e.left or src:GetAttribute("DevLeft") then
		return "LEFT", Theme.Dim, 0.6
	end
	local hum = e.hum
	if not hum or not hum.Parent or hum.Health <= 0 then
		return "DEAD", Theme.Dim, 0.45
	end
	if src:GetAttribute("Downed") then
		if src:GetAttribute("BeingRevived") then
			return "BEING REVIVED", Theme.Khaki, 0
		end
		local left = math.max(0, math.ceil((src:GetAttribute("DownedUntil") or 0) - workspace:GetServerTimeNow()))
		return ("DOWN  %ds"):format(left), Theme.Alert, 0
	end
	return "", Theme.Text, 0
end

local function refresh()
	local playing = workspace:GetAttribute("GameState") == "Playing"
	local now = if playing then squad() else {}
	-- left the game mid-match: keep the panel, faded, until the match ends; anything else gone = drop it
	for key, e in entries do
		if not now[key] then
			local gone = e.src:IsA("Player") and e.src.Parent == nil
			if playing and gone then
				e.left = true
			else
				drop(key)
			end
		end
	end
	for key, src in now do
		local e = entries[key]
		if not e then
			e = { p = panel() }
			entries[key] = e
			attach(e, src)
		elseif e.src ~= src then
			attach(e, src) -- rejoined: a new Player object, the same panel
		end
		e.slot = src:GetAttribute("SquadSlot") or 99
		bindChar(e)
	end
	-- stack: lowest slot nearest our own widget, the rest upwards
	local order = {}
	for _, e in entries do
		table.insert(order, e)
	end
	table.sort(order, function(a, b)
		if a.slot ~= b.slot then
			return a.slot < b.slot
		end
		return a.p.name.Text < b.p.name.Text
	end)
	for i, e in order do
		e.p.frame.Position = UDim2.fromOffset(0, -(ABOVE + (i - 1) * (PH + GAP)))
		local text, color, fade = stateOf(e)
		e.p.state.Text = text
		e.p.state.TextColor3 = color
		e.p.hp.TextColor3 = if text == "" then Theme.Text else color
		dim(e.p, fade)
	end
	team.Visible = playing and #order > 0
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc >= 0.1 then
		acc = 0
		refresh()
	end
end)
refresh()

return team
