-- Top-left: round number + zombies left.
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local gui = require(script.Parent.Hud)

local LEFT = Enum.TextXAlignment.Left

local box = new("Frame", {
	Name = "Round",
	Position = UDim2.fromScale(0.03, 0.045),
	Size = UDim2.fromOffset(420, 160),
	BackgroundTransparency = 1,
	Parent = gui,
})
fit(box)
-- below Roblox's top bar (user 2026-12-01: "the text is hidden by roblox's top bar"): the HUD ignores the inset, so
-- the top is pushed down past the bar's live height (GuiService.TopbarInset), never higher than 4.5 % of the screen
local GuiService = game:GetService("GuiService")
local function place()
	local bar = GuiService.TopbarInset.Height
	box.Position = UDim2.new(0.03, 0, 0, math.max(gui.AbsoluteSize.Y * 0.045, bar + 10))
end
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(place)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
place()

new("TextLabel", {
	Text = "ROUND",
	FontFace = Theme.Body,
	TextSize = 18,
	TextColor3 = Theme.Dim,
	TextXAlignment = LEFT,
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(4, 0),
	Size = UDim2.fromOffset(200, 20),
	Parent = box,
})
local round = new("TextLabel", {
	FontFace = Theme.Font,
	TextSize = 92,
	TextColor3 = Theme.Text,
	TextXAlignment = LEFT,
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(0, 16),
	Size = UDim2.fromOffset(420, 96),
	Parent = box,
})
local left = new("TextLabel", {
	FontFace = Theme.Font,
	TextSize = 24,
	TextColor3 = Theme.Alert,
	TextXAlignment = LEFT,
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(4, 114),
	Size = UDim2.fromOffset(420, 28),
	Parent = box,
})

new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.3, Parent = left })

local function onRound(flash)
	round.Text = tostring(workspace:GetAttribute("Round") or 0)
	if flash then
		round.TextColor3 = Theme.Red
		TweenService:Create(round, TweenInfo.new(2.5, Enum.EasingStyle.Quad), { TextColor3 = Theme.Text }):Play()
	end
end

local function onLeft()
	local n = workspace:GetAttribute("ZombiesLeft") or 0
	left.Text = n == 1 and "1 ZOMBIE LEFT" or n .. " ZOMBIES LEFT"
end

workspace:GetAttributeChangedSignal("Round"):Connect(function()
	onRound(true)
end)
workspace:GetAttributeChangedSignal("ZombiesLeft"):Connect(onLeft)
onRound(false)
onLeft()

return box
