-- Wristwatch on the left arm: the player's real local time (HH:MM) on Arms.WatchFace.
local Theme = require(script.Parent.Parent.UI.Theme)
local new = require(script.Parent.Parent.UI.New)
local Viewmodel = require(script.Parent.Parent.Combat.Viewmodel)

local face = Viewmodel.arms:FindFirstChild("WatchFace", true)
if not face then
	return false
end

-- the Glass-material disc over the face renders opaque and hides the time
local glass = face.Parent:FindFirstChild("WatchGlass")
if glass and glass:IsA("BasePart") then
	glass.Transparency = 1
end

local gui = new("SurfaceGui", {
	Name = "Watch",
	Face = Enum.NormalId.Top,
	SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
	PixelsPerStud = 800,
	LightInfluence = 0.4,
	Brightness = 1.4,
	Parent = face,
})
-- the face's Top canvas sits a quarter turn off the wrist, so the dial is turned back
local dial = new("Frame", {
	Size = UDim2.fromScale(1, 1),
	Rotation = -90,
	BackgroundColor3 = Theme.Ink,
	BorderSizePixel = 0,
	Parent = gui,
}, { new("UIStroke", { Color = Theme.Dim, Thickness = 4 }) })
local time = new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.48),
	Size = UDim2.fromScale(0.9, 0.42),
	BackgroundTransparency = 1,
	FontFace = Theme.Font,
	TextScaled = true,
	TextColor3 = Theme.Text,
	Parent = dial,
})
-- tiny khaki mark at 12 o'clock
new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.1),
	Size = UDim2.fromScale(0.06, 0.1),
	BackgroundColor3 = Theme.Khaki,
	BorderSizePixel = 0,
	Parent = dial,
})

task.spawn(function()
	while face.Parent do
		local now = os.date("*t")
		time.Text = ("%02d:%02d"):format(now.hour, now.min)
		task.wait(60 - now.sec + 0.05)
	end
end)

return gui
