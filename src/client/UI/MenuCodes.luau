-- Small ENTER CODE + JOIN GROUP box under the menu buttons (same logic as the death screen, UI/Redeem).
local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local W = require(script.Parent.Widgets)
local Menu = require(script.Parent.Menu)
local Redeem = require(script.Parent.Redeem)

local panel = W.panel({
	Name = "Codes",
	Position = UDim2.fromOffset(0, 724),
	Size = UDim2.fromOffset(470, 116),
	BackgroundTransparency = 0.35,
	Parent = Menu.home,
})
local box = new("TextBox", {
	PlaceholderText = "ENTER CODE",
	PlaceholderColor3 = Theme.Dim,
	Text = "",
	ClearTextOnFocus = false,
	FontFace = Theme.Font,
	TextSize = 20,
	TextColor3 = Theme.Text,
	BackgroundColor3 = Theme.Ink,
	BackgroundTransparency = 0.2,
	BorderSizePixel = 0,
	Position = UDim2.fromOffset(14, 14),
	Size = UDim2.fromOffset(286, 40),
	Parent = panel,
}, { new("UIStroke", { Color = Theme.Text, Transparency = 0.8, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
local redeem = W.button({ Text = "REDEEM", TextSize = 18, Size = UDim2.fromOffset(142, 40), Position = UDim2.fromOffset(314, 14), Parent = panel })
local status = W.text({
	Text = "",
	FontFace = Theme.Body,
	TextSize = 16,
	TextColor3 = Theme.Dim,
	TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.fromOffset(16, 66),
	Size = UDim2.fromOffset(284, 36),
	Parent = panel,
})
local join, joinLabel = W.button({ Text = "JOIN GROUP", TextSize = 18, Size = UDim2.fromOffset(142, 40), Position = UDim2.fromOffset(314, 64), Parent = panel })

Redeem.code(box, redeem, status)
Redeem.group(join, joinLabel)

return panel
