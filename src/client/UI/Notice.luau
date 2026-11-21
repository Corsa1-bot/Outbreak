-- Menu messages: a short toast at the top (errors red, info khaki) and a full-screen busy cover while teleporting.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local W = require(script.Parent.Widgets)

local gui = new("ScreenGui", {
	Name = "Notice",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 40,
	ScreenInsets = Enum.ScreenInsets.None,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
})

local Notice = {}

-- Toast
local top = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0),
	Size = UDim2.fromOffset(1920, 200),
	BackgroundTransparency = 1,
	Parent = gui,
})
fit(top)
local toast = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromOffset(960, -80),
	Size = UDim2.fromOffset(640, 64),
	BackgroundColor3 = Theme.Ink,
	BackgroundTransparency = 0.1,
	BorderSizePixel = 0,
	Parent = top,
})
local strip = new("Frame", { Size = UDim2.new(0, 6, 1, 0), BorderSizePixel = 0, Parent = toast })
local toastText = W.text({ TextSize = 26, Position = UDim2.fromOffset(20, 0), Size = UDim2.new(1, -30, 1, 0), Parent = toast })

local shown = 0
function Notice.toast(text, isError)
	shown += 1
	local id = shown
	toastText.Text = text
	strip.BackgroundColor3 = if isError then Theme.Red else Theme.Khaki
	toast.Size = UDim2.fromOffset(math.max(420, #text * 15 + 80), 64)
	TweenService:Create(toast, Theme.Fade, { Position = UDim2.fromOffset(960, 36) }):Play()
	task.delay(2.6, function()
		if shown == id then
			TweenService:Create(toast, Theme.Fade, { Position = UDim2.fromOffset(960, -80) }):Play()
		end
	end)
end

-- Busy cover
local cover = new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Theme.Ink,
	BackgroundTransparency = 0.15,
	BorderSizePixel = 0,
	Visible = false,
	Active = true,
	Parent = gui,
})
local mid = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(1200, 200),
	BackgroundTransparency = 1,
	Parent = cover,
})
fit(mid)
local busyText = W.text({ TextSize = 56, Size = UDim2.fromOffset(1200, 80), Parent = mid })
local bar = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromOffset(600, 100),
	Size = UDim2.fromOffset(360, 4),
	BackgroundColor3 = Theme.Text,
	BackgroundTransparency = 0.86,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Parent = mid,
})
local runner = new("Frame", { Size = UDim2.fromScale(0.3, 1), BackgroundColor3 = Theme.Khaki, BorderSizePixel = 0, Parent = bar })
local sweep = TweenService:Create(
	runner,
	TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, true),
	{ Position = UDim2.fromScale(0.7, 0) }
)

-- text = show the cover with it, nil = hide
function Notice.busy(text)
	cover.Visible = text ~= nil
	busyText.Text = text or ""
	if text then
		sweep:Play()
	else
		sweep:Cancel()
	end
end

return Notice
