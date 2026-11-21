-- Game server screen (no menu): "GETTING THE SQUAD IN 1/2" until the round starts, "RETURNING TO LOBBY" after.
local UI = script.Parent.Parent
local Theme = require(UI.Theme)
local W = require(UI.Widgets)

local Arrival = {}

function Arrival.build(root)
	local page, content, back, title = W.page(root, "GETTING READY")
	back.Visible = false
	local line = W.text({
		TextSize = 30,
		TextColor3 = Theme.Khaki,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(96, 200),
		Size = UDim2.fromOffset(1000, 40),
		Parent = content,
	})
	local played = false
	local function refresh()
		played = played or workspace:GetAttribute("GameState") ~= "Lobby"
		if played then
			title.Text = "GAME OVER"
			line.Text = "RETURNING TO LOBBY"
			return
		end
		title.Text = "GETTING READY"
		line.Text = ("WAITING FOR THE SQUAD  %d/%d"):format(workspace:GetAttribute("SquadIn") or 0, workspace:GetAttribute("SquadSize") or 1)
	end
	for _, name in { "SquadIn", "SquadSize", "GameState" } do
		workspace:GetAttributeChangedSignal(name):Connect(refresh)
	end
	refresh()
	return page
end

return Arrival
