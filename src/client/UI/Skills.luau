-- SKILLS page: coming soon for now.
local Theme = require(script.Parent.Theme)
local W = require(script.Parent.Widgets)
local Menu = require(script.Parent.Menu)

local page, content, back = W.page(Menu.root, "SKILLS")

local box = W.panel({ Position = UDim2.fromOffset(90, 240), Size = UDim2.fromOffset(900, 300), Parent = content })
W.text({
	Text = "COMING SOON",
	TextSize = 72,
	TextColor3 = Theme.Khaki,
	TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.fromOffset(40, 40),
	Size = UDim2.fromOffset(820, 90),
	Parent = box,
})
W.text({
	Text = "Spend what you earn on skills that stay with you between runs.",
	FontFace = Theme.Body,
	TextSize = 26,
	TextColor3 = Theme.Dim,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextWrapped = true,
	Position = UDim2.fromOffset(40, 150),
	Size = UDim2.fromOffset(820, 80),
	Parent = box,
})

back.Activated:Connect(function()
	Menu.show(nil)
end)
Menu.on("SKILLS", function()
	Menu.show(page)
end)

return page
