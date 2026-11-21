-- QUIT on the menu: a small "leave Outbreak?" confirm, then the server kicks with a goodbye
-- (Roblox games can't close the client themselves).
local Players = game:GetService("Players")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local W = require(script.Parent.Widgets)
local Menu = require(script.Parent.Menu)
local Net = require(script.Parent.Parent.Net)

local gui = new("ScreenGui", {
	Name = "Quit",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 45,
	Enabled = false,
	ScreenInsets = Enum.ScreenInsets.None,
	Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
})
new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Theme.Ink,
	BackgroundTransparency = 0.25,
	BorderSizePixel = 0,
	Parent = gui,
})
local box = W.panel({
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(620, 300),
	BackgroundTransparency = 0.02,
	Parent = gui,
})
fit(box)
W.text({ Text = "LEAVE OUTBREAK?", TextSize = 56, Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 0, 64), Parent = box })
W.text({
	Text = "Your money, levels and settings are saved.",
	FontFace = Theme.Body,
	TextSize = 22,
	TextColor3 = Theme.Dim,
	Position = UDim2.fromOffset(0, 104),
	Size = UDim2.new(1, 0, 0, 30),
	Parent = box,
})
local yes = W.button({ Text = "QUIT GAME", Primary = true, Size = UDim2.fromOffset(250, 60), Position = UDim2.fromOffset(50, 196), Parent = box })
local no = W.button({ Text = "STAY", Size = UDim2.fromOffset(250, 60), Position = UDim2.fromOffset(320, 196), Parent = box })

Menu.on("QUIT", function()
	gui.Enabled = true
end)
no.Activated:Connect(function()
	gui.Enabled = false
end)
yes.Activated:Connect(function()
	yes.Active = false
	Net.fire("Quit")
end)

return gui
