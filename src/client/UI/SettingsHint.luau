-- Small top-right HUD hint: [P] OPEN SETTINGS (follows the rebindable key).
local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local gui = require(script.Parent.Hud)
local Settings = require(script.Parent.Parent.Settings)

local holder = new("Frame", {
	Name = "SettingsHint",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -28, 0, 34),
	Size = UDim2.fromOffset(220, 30),
	BackgroundTransparency = 1,
	Parent = gui,
})
fit(holder)

local key = new("TextLabel", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 0, 0, 0),
	Size = UDim2.fromOffset(30, 30),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundColor3 = Theme.Ink,
	BackgroundTransparency = 0.35,
	BorderSizePixel = 0,
	FontFace = Theme.Font,
	TextSize = 18,
	TextColor3 = Theme.Text,
	Parent = holder,
}, {
	new("UIStroke", { Color = Theme.Text, Transparency = 0.55, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
	new("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }),
})
local label = new("TextLabel", {
	AnchorPoint = Vector2.new(1, 0),
	Size = UDim2.fromOffset(150, 30),
	BackgroundTransparency = 1,
	FontFace = Theme.Font,
	TextSize = 16,
	TextColor3 = Theme.Text,
	TextTransparency = 0.25,
	TextStrokeTransparency = 0.7,
	TextXAlignment = Enum.TextXAlignment.Right,
	Text = "OPEN SETTINGS",
	Parent = holder,
})

local function place()
	label.Position = UDim2.new(1, -key.AbsoluteSize.X / math.max(holder.UIScale.Scale, 0.01) - 10, 0, 0)
end
key:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
Settings.watch("KeySettings", function(name)
	key.Text = name:upper()
	task.defer(place)
end)

return holder
