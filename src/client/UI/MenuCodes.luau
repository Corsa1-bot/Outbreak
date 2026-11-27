-- Small ENTER CODE + JOIN GROUP box under the menu buttons (same logic as the death screen, UI/Redeem).
-- Built twice: the PC home's (under the buttons) and the phone home's (behind its CODES button, bigger taps and text).
local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local W = require(script.Parent.Widgets)
local Menu = require(script.Parent.Menu)
local Redeem = require(script.Parent.Redeem)

-- s = sizes: panel w/h, pad, box width, button width, row height, gaps (h/v), text, status text + its box
local function build(parent, at, s)
	local panel = W.panel({
		Name = "Codes",
		Position = at,
		Size = UDim2.fromOffset(s.w, s.h),
		BackgroundTransparency = 0.35,
		Parent = parent,
	})
	local bx = s.pad + s.box + s.hgap
	local box = new("TextBox", {
		PlaceholderText = "ENTER CODE",
		PlaceholderColor3 = Theme.Dim,
		Text = "",
		ClearTextOnFocus = false,
		FontFace = Theme.Font,
		TextSize = s.text + 2,
		TextColor3 = Theme.Text,
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(s.pad, s.pad),
		Size = UDim2.fromOffset(s.box, s.row),
		Parent = panel,
	}, { new("UIStroke", { Color = Theme.Text, Transparency = 0.8, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
	local redeem = W.button({ Text = "REDEEM", TextSize = s.text, Size = UDim2.fromOffset(s.button, s.row), Position = UDim2.fromOffset(bx, s.pad), Parent = panel })
	local status = W.text({
		Text = "",
		FontFace = Theme.Body,
		TextSize = s.status,
		TextColor3 = Theme.Dim,
		TextWrapped = s.wrap,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(s.pad + 2, s.sy),
		Size = UDim2.fromOffset(s.box - 2, s.sh),
		Parent = panel,
	})
	local join, joinLabel = W.button({
		Text = "JOIN GROUP",
		TextSize = s.text,
		Size = UDim2.fromOffset(s.button, s.row),
		Position = UDim2.fromOffset(bx, s.pad + s.row + s.gap),
		Parent = panel,
	})
	Redeem.code(box, redeem, status)
	Redeem.group(join, joinLabel)
	return panel
end

local panel = build(Menu.home, UDim2.fromOffset(0, 724), {
	w = 470, h = 116, pad = 14, box = 286, button = 142, row = 40, hgap = 14, gap = 10, text = 18, status = 16, sy = 66, sh = 36,
})
-- phone: hidden until CODES is tapped, then laid over the bottom of the map card
local phoneBox = build(Menu.phoneHome, UDim2.fromOffset(400, 236), {
	w = 360, h = 122, pad = 10, box = 196, button = 134, row = 47, hgap = 10, gap = 8, text = 18, status = 15, sy = 65, sh = 47, wrap = true,
})
phoneBox.Visible = false
phoneBox.BackgroundTransparency = 0.05
phoneBox.ZIndex = 2
Menu.on("CODES", function()
	phoneBox.Visible = not phoneBox.Visible
end)

return panel
