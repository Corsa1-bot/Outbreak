-- Boss health: a big bar at the top of the screen (name, segments, lagging damage trail, enrage notch) and a
-- compact one over his head. Both follow the Humanoid; Bars.track(model) when a boss shows up.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(script.Parent.Parent.UI.Theme)
local new = require(script.Parent.Parent.UI.New)
local fit = require(script.Parent.Parent.UI.Scale)
local Config = require(ReplicatedStorage.Shared.Config.Boss)

local player = Players.LocalPlayer
local WIDTH, BAR_H = 760, 16
local SEGMENTS = 10
local FILL_TOP, FILL_BOTTOM = Color3.fromRGB(226, 62, 52), Color3.fromRGB(128, 14, 12)

local gui = new("ScreenGui", {
	Name = "BossBar",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 6,
	ScreenInsets = Enum.ScreenInsets.None,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

-- one bar: back, trail, fill (+ gradient), white hit flash, segment notches, outline
local function bar(parent, width, height, segments, stroke)
	local back = new("Frame", {
		Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = parent,
	})
	new("UIStroke", { Color = Theme.Ink, Thickness = stroke, Transparency = 0.1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = back })
	local trail = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Khaki, BackgroundTransparency = 0.15, BorderSizePixel = 0, Parent = back })
	local fill = new("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Parent = back })
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(FILL_TOP, FILL_BOTTOM), Parent = fill })
	local flash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = fill })
	-- a thin bright line on top sells the bevel
	new("Frame", { Size = UDim2.new(1, 0, 0, math.max(1, height // 6)), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.75, BorderSizePixel = 0, Parent = fill })
	for i = 1, segments - 1 do
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(i / segments, 0),
			Size = UDim2.new(0, math.max(1, stroke), 1, 0),
			BackgroundColor3 = Theme.Ink,
			BackgroundTransparency = 0.25,
			BorderSizePixel = 0,
			ZIndex = 3,
			Parent = back,
		})
	end
	return { back = back, trail = trail, fill = fill, flash = flash, shown = 1 }
end

local function setBar(b, frac, instant)
	frac = math.clamp(frac, 0, 1)
	local dropped = frac < b.shown
	b.shown = frac
	if instant then
		b.fill.Size = UDim2.fromScale(frac, 1)
		b.trail.Size = UDim2.fromScale(frac, 1)
		return
	end
	TweenService:Create(b.fill, TweenInfo.new(0.1), { Size = UDim2.fromScale(frac, 1) }):Play()
	TweenService:Create(b.trail, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, dropped and 0.45 or 0), {
		Size = UDim2.fromScale(frac, 1),
	}):Play()
	if dropped then
		b.flash.BackgroundTransparency = 0.35
		TweenService:Create(b.flash, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
	end
end

-- top of the screen
local top = new("Frame", {
	Name = "Top",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.045),
	Size = UDim2.fromOffset(WIDTH, 92),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = gui,
})
fit(top)
local kicker = new("TextLabel", {
	Text = "BOSS",
	FontFace = Theme.Font,
	TextSize = 18,
	TextColor3 = Theme.Alert,
	TextXAlignment = Enum.TextXAlignment.Left,
	BackgroundTransparency = 1,
	Size = UDim2.fromOffset(300, 20),
	Parent = top,
})
local title = new("TextLabel", {
	FontFace = Theme.Font,
	TextSize = 40,
	TextColor3 = Theme.Text,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Bottom,
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(0, 16),
	Size = UDim2.fromOffset(WIDTH, 44),
	Parent = top,
}, { new("UIStroke", { Color = Theme.Ink, Thickness = 2, Transparency = 0.2 }) })
local rage = new("TextLabel", {
	Text = "ENRAGED",
	FontFace = Theme.Font,
	TextSize = 18,
	TextColor3 = Theme.Text,
	BackgroundColor3 = Theme.Red,
	BorderSizePixel = 0,
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.fromOffset(WIDTH, 56),
	Size = UDim2.fromOffset(104, 24),
	Visible = false,
	Parent = top,
})
local topBar = bar(new("Frame", { Position = UDim2.fromOffset(0, 66), Size = UDim2.fromOffset(WIDTH, BAR_H), BackgroundTransparency = 1, Parent = top }), WIDTH, BAR_H, SEGMENTS, 2)
-- the enrage line on the bar (Map 2's Warden: phase marks instead, Config Marks)
local notch = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(Config.EnrageAt, 0, 0, 60),
	Size = UDim2.fromOffset(3, BAR_H + 12),
	BackgroundColor3 = Theme.Khaki,
	BorderSizePixel = 0,
	ZIndex = 4,
	Parent = top,
})
local number = new("TextLabel", {
	FontFace = Theme.Body,
	TextSize = 16,
	TextColor3 = Theme.Dim,
	TextXAlignment = Enum.TextXAlignment.Right,
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromOffset(WIDTH, 0),
	Size = UDim2.fromOffset(200, 20),
	Parent = top,
})

local marks = {}
local function setMarks(cfg)
	for _, m in marks do
		m:Destroy()
	end
	table.clear(marks)
	local at = cfg.EnrageAt or Config.EnrageAt
	notch.Visible = not cfg.Marks and at > 0
	notch.Position = UDim2.new(math.max(at, 0), 0, 0, 60)
	for _, x in cfg.Marks or {} do
		-- a phase mark: a taller dark notch with a red cap, so it reads as "something happens here"
		local m = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(x, 0, 0, 58),
			Size = UDim2.fromOffset(4, BAR_H + 16),
			BackgroundColor3 = Theme.Ink,
			BorderSizePixel = 0,
			ZIndex = 4,
			Parent = top,
		})
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromOffset(10, 5),
			BackgroundColor3 = Theme.Red,
			BorderSizePixel = 0,
			Parent = m,
		})
		table.insert(marks, m)
	end
end

local Bars = {}
local current
local shake = 0

-- overhead: pixel-sized billboard, scaled to the screen height (BillboardGuis don't take UIScale)
local function overhead(model, head)
	local s = math.max(0.4, workspace.CurrentCamera.ViewportSize.Y / 1080)
	local board = new("BillboardGui", {
		Name = "BossTag",
		Adornee = head,
		Size = UDim2.fromOffset(240 * s, 34 * s),
		StudsOffsetWorldSpace = Vector3.new(0, head.Size.Y / 2 + 2.6, 0),
		MaxDistance = 160,
		LightInfluence = 0,
		ResetOnSpawn = false,
		Parent = player.PlayerGui, -- billboards don't draw inside a ScreenGui
	})
	new("TextLabel", {
		Text = model:GetAttribute("Title") or Config.Name,
		FontFace = Theme.Font,
		TextSize = 15 * s,
		TextColor3 = Theme.Text,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 18 * s),
		Parent = board,
	}, { new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.2 }) })
	local holder = new("Frame", { Position = UDim2.fromOffset(0, 22 * s), Size = UDim2.new(1, 0, 0, 8 * s), BackgroundTransparency = 1, Parent = board })
	return board, bar(holder, 240 * s, 8 * s, 5, 1.5)
end

function Bars.track(model: Model)
	local hum = model:WaitForChild("Humanoid", 5)
	local head = model:WaitForChild("Head", 5)
	if not hum or not head then
		return
	end
	if current then
		current.board:Destroy()
		current.conn:Disconnect()
	end
	local board, small = overhead(model, head)
	local max = model:GetAttribute("MaxHealth") or hum.MaxHealth
	title.Text = model:GetAttribute("Title") or Config.Name
	kicker.Text = "BOSS  ·  ROUND " .. tostring(workspace:GetAttribute("Round") or "")
	rage.Visible = false
	rage.Text = "ENRAGED"
	setMarks(Config.kind(model:GetAttribute("BossKind") or "Behemoth"))
	top.Visible = true
	top.Position = UDim2.new(0.5, 0, 0.045, -40)
	TweenService:Create(top, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Position = UDim2.fromScale(0.5, 0.045) }):Play()
	-- intro: the bar fills up like it's charging
	setBar(topBar, 0, true)
	setBar(small, 0, true)
	task.delay(0.3, function()
		TweenService:Create(topBar.fill, TweenInfo.new(1.4, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(1, 1) }):Play()
		TweenService:Create(topBar.trail, TweenInfo.new(1.4, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(1, 1) }):Play()
		topBar.shown = 1
		setBar(small, 1)
	end)
	local last = hum.Health
	local function update()
		local frac = hum.Health / max
		number.Text = ("%d / %d"):format(math.ceil(math.max(0, hum.Health)), max)
		if hum.Health < last then
			shake = math.min(1, shake + 0.35)
		end
		last = hum.Health
		setBar(topBar, frac)
		setBar(small, frac)
	end
	number.Text = ("%d / %d"):format(max, max)
	current = { model = model, board = board, conn = hum.HealthChanged:Connect(update) }
	model:GetAttributeChangedSignal("Rage"):Connect(function()
		rage.Visible = model:GetAttribute("Rage") == true
		rage.Size = UDim2.fromOffset(150, 34)
		TweenService:Create(rage, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(104, 24) }):Play()
	end)
	-- going into his rage / next phase (server attr Enraging: damage to him is cut until his roar ends): the chip says so
	-- and the bar goes pale, armoured, until it's over
	model:GetAttributeChangedSignal("Enraging"):Connect(function()
		local on = model:GetAttribute("Enraging") == true
		TweenService:Create(topBar.fill, TweenInfo.new(0.25), { BackgroundTransparency = on and 0.55 or 0 }):Play()
		if on then
			rage.Text = "ENRAGING"
			rage.Visible = true
			rage.Size = UDim2.fromOffset(160, 34)
			TweenService:Create(rage, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(112, 24) }):Play()
		elseif rage.Text == "ENRAGING" then
			rage.Text = "ENRAGED"
			rage.Visible = model:GetAttribute("Rage") == true
		end
	end)
	-- multi-phase bosses (the Warden): the chip names the phase (CHAIN HOOK, SHOCKWAVE) and pops on each change
	model:GetAttributeChangedSignal("PhaseName"):Connect(function()
		local name = model:GetAttribute("PhaseName")
		if type(name) ~= "string" or name == "" then
			return
		end
		rage.Text = name
		rage.Visible = true
		local w = 24 + 11 * #name
		rage.Size = UDim2.fromOffset(w * 1.45, 34)
		TweenService:Create(rage, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(w, 24) }):Play()
		shake = 1
	end)
end

-- He's down: the name says so, then the bar leaves.
function Bars.defeated()
	if not current then
		return
	end
	local c = current
	current = nil
	c.conn:Disconnect()
	c.board:Destroy()
	setBar(topBar, 0)
	kicker.Text = "BOSS  ·  DEFEATED"
	title.Text = title.Text .. "  —  DOWN"
	task.delay(2.5, function()
		if current then
			return
		end
		TweenService:Create(top, TweenInfo.new(0.4), { Position = UDim2.new(0.5, 0, 0.045, -120) }):Play()
		task.wait(0.4)
		if not current then
			top.Visible = false
		end
	end)
end

function Bars.clear()
	if current then
		current.conn:Disconnect()
		current.board:Destroy()
		current = nil
	end
	top.Visible = false
end

-- the top bar jolts when he's hit; the ENRAGED chip throbs
RunService.RenderStepped:Connect(function(dt)
	if not top.Visible then
		return
	end
	shake = math.max(0, shake - dt * 3)
	local x = (math.random() - 0.5) * 8 * shake
	local y = (math.random() - 0.5) * 4 * shake
	topBar.back.Parent.Position = UDim2.fromOffset(x, 66 + y)
	if rage.Visible then
		rage.BackgroundTransparency = 0.15 + 0.15 * math.sin(os.clock() * 8)
	end
end)

player:GetAttributeChangedSignal("InMenu"):Connect(function()
	gui.Enabled = not player:GetAttribute("InMenu")
end)

return Bars
