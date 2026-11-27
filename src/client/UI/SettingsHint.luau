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
	Size = UDim2.fromOffset(320, 44),
	BackgroundTransparency = 1,
	Parent = gui,
})
fit(holder)
-- no keyboard: the touch controls have a settings button instead (and the weapon card takes this corner)
local Device = require(script.Parent.Device)
local function show()
	holder.Visible = not Device.touch()
end
Device.changed(show)
show()

local key = new("TextLabel", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, 0, 0, 0),
	Size = UDim2.fromOffset(44, 44),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundColor3 = Theme.Ink,
	BackgroundTransparency = 0.35,
	BorderSizePixel = 0,
	FontFace = Theme.Font,
	TextSize = 26,
	TextColor3 = Theme.Text,
	Parent = holder,
}, {
	new("UIStroke", { Color = Theme.Text, Transparency = 0.55, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Thickness = 1.5 }),
	new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }),
})
local label = new("TextLabel", {
	AnchorPoint = Vector2.new(1, 0),
	Size = UDim2.fromOffset(240, 44),
	BackgroundTransparency = 1,
	FontFace = Theme.Font,
	TextSize = 23,
	TextColor3 = Theme.Text,
	TextTransparency = 0.1,
	TextStrokeTransparency = 0.7,
	TextXAlignment = Enum.TextXAlignment.Right,
	Text = "OPEN SETTINGS",
	Parent = holder,
})

local function place()
	label.Position = UDim2.new(1, -key.AbsoluteSize.X / math.max(holder.UIScale.Scale, 0.01) - 14, 0, 0)
end
key:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
Settings.watch("KeySettings", function(name)
	key.Text = name:upper()
	task.defer(place)
end)

return holder
