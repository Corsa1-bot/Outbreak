-- Bottom-left: rolling points, "+N" pop-ups, health number and red bar with a lagging trail.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local commas = require(script.Parent.Commas)
local gui = require(script.Parent.Hud)

local player = Players.LocalPlayer
local WIDTH = 440

local box = new("Frame", {
	Name = "Points",
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.fromScale(0.03, 0.955),
	Size = UDim2.fromOffset(WIDTH, 70),
	BackgroundTransparency = 1,
	Parent = gui,
})
local scale = fit(box)

local function row(props, align)
	props.BackgroundTransparency = 1
	return new("Frame", props, {
		new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = align,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
end

local function word(parent, order, size, font, color, pad)
	return new("TextLabel", {
		LayoutOrder = order,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, size),
		FontFace = font,
		TextSize = size,
		TextColor3 = color,
		TextYAlignment = Enum.TextYAlignment.Bottom,
		BackgroundTransparency = 1,
		Parent = parent,
	}, { new("UIPadding", { PaddingBottom = UDim.new(0, pad) }) })
end

local left = row({ Size = UDim2.fromOffset(280, 52), Parent = box }, Enum.HorizontalAlignment.Left)
local points = word(left, 1, 44, Theme.Font, Theme.Text, 0)
word(left, 2, 18, Theme.Body, Theme.Dim, 6).Text = "POINTS"

local right = row({ Position = UDim2.fromOffset(WIDTH - 200, 0), Size = UDim2.fromOffset(200, 52), Parent = box }, Enum.HorizontalAlignment.Right)
local hp = word(right, 1, 26, Theme.Font, Theme.Text, 4)
local maxHp = word(right, 2, 16, Theme.Body, Theme.Dim, 6)

local bar = new("Frame", {
	Position = UDim2.fromOffset(0, 62),
	Size = UDim2.fromOffset(WIDTH, 4),
	BackgroundColor3 = Theme.Text,
	BackgroundTransparency = 0.88,
	BorderSizePixel = 0,
	Parent = box,
})
local trail = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Text, BackgroundTransparency = 0.45, BorderSizePixel = 0, Parent = bar })
local fill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Red, BorderSizePixel = 0, Parent = bar })

-- Points
local shown = Instance.new("NumberValue")
shown.Changed:Connect(function(v)
	points.Text = commas(v + 0.5)
end)

local function popup(amount)
	local label = new("TextLabel", {
		Text = (amount > 0 and "+" or "") .. commas(math.abs(amount)),
		FontFace = Theme.Font,
		TextSize = 24,
		TextColor3 = amount > 0 and Theme.Khaki or Theme.Red,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(points.AbsoluteSize.X / scale.Scale + 90, -6),
		Size = UDim2.fromOffset(120, 26),
		Parent = box,
	})
	local rise = TweenService:Create(label, TweenInfo.new(0.8, Enum.EasingStyle.Quad), {
		Position = label.Position - UDim2.fromOffset(0, 30),
		TextTransparency = 1,
	})
	rise:Play()
	rise.Completed:Once(function()
		label:Destroy()
	end)
end

local last = player:GetAttribute("Points") or 0
shown.Value = last
points.Text = commas(last)
player:GetAttributeChangedSignal("Points"):Connect(function()
	local now = player:GetAttribute("Points") or 0
	if now ~= last then
		popup(now - last)
	end
	last = now
	TweenService:Create(shown, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { Value = now }):Play()
end)

-- Health
local function bindHumanoid(character)
	local humanoid = character:WaitForChild("Humanoid")
	local function update()
		local frac = math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1)
		hp.Text = tostring(math.ceil(humanoid.Health))
		maxHp.Text = "/ " .. math.ceil(humanoid.MaxHealth)
		TweenService:Create(fill, TweenInfo.new(0.12), { Size = UDim2.fromScale(frac, 1) }):Play()
		local lag = frac < trail.Size.X.Scale and 0.4 or 0
		TweenService:Create(trail, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, lag), {
			Size = UDim2.fromScale(frac, 1),
		}):Play()
	end
	humanoid.HealthChanged:Connect(update)
	humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(update)
	update()
end

player.CharacterAdded:Connect(bindHumanoid)
if player.Character then
	task.spawn(bindHumanoid, player.Character)
end

return box
