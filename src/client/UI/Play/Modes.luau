-- PLAY page: pick SOLO / CO-OP / PARTY, or join a party by code.
local TweenService = game:GetService("TweenService")

local UI = script.Parent.Parent
local Theme = require(UI.Theme)
local new = require(UI.New)
local W = require(UI.Widgets)
local Play = require(game:GetService("ReplicatedStorage").Shared.Config.Play)

local Modes = {}

local CARDS = {
	{ mode = "Solo", players = "1 PLAYER", desc = "Just you against the horde." },
	{ mode = "Coop", players = "2 PLAYERS", desc = "You and one friend. Share your code or invite from your friends list." },
	{ mode = "Party", players = "UP TO 4 PLAYERS", desc = "Squad up. The host picks the map and starts when everyone is ready." },
}

-- Little player figure: round head + shoulders.
local function figure(parent, x, filled)
	local colour = if filled then Theme.Text else Theme.Dim
	local alpha = if filled then 0 else 0.6
	local fig = new("Frame", { Position = UDim2.fromOffset(x, 0), Size = UDim2.fromOffset(44, 56), BackgroundTransparency = 1, Parent = parent })
	new("Frame", {
		Name = "Head",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(22, 0),
		Size = UDim2.fromOffset(22, 22),
		BackgroundColor3 = colour,
		BackgroundTransparency = alpha,
		BorderSizePixel = 0,
		Parent = fig,
	}, { new("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	new("Frame", {
		Name = "Body",
		Position = UDim2.fromOffset(0, 26),
		Size = UDim2.fromOffset(44, 30),
		BackgroundColor3 = colour,
		BackgroundTransparency = alpha,
		BorderSizePixel = 0,
		Parent = fig,
	}, { new("UICorner", { CornerRadius = UDim.new(0, 12) }) })
	return fig
end

-- onPick(mode), onJoin(code), onBack()
function Modes.build(root, onPick, onJoin, onBack)
	local page, content, back = W.page(root, "PLAY")
	back.Activated:Connect(onBack)

	for i, info in CARDS do
		local max = Play.Modes[info.mode].Max
		local card = new("TextButton", {
			Name = info.mode,
			Text = "",
			AutoButtonColor = false,
			Position = UDim2.fromOffset(90 + (i - 1) * 560, 250),
			Size = UDim2.fromOffset(500, 520),
			BackgroundColor3 = Theme.Panel,
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
			Parent = content,
		})
		new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Text, Transparency = 0.88, Parent = card })
		local name = W.text({
			Text = Play.Modes[info.mode].Name,
			TextSize = 80,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(40, 36),
			Size = UDim2.fromOffset(420, 96),
			Parent = card,
		})
		local players = W.text({
			Text = info.players,
			TextSize = 26,
			TextColor3 = Theme.Khaki,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(42, 136),
			Size = UDim2.fromOffset(420, 32),
			Parent = card,
		})
		local desc = W.text({
			Text = info.desc,
			FontFace = Theme.Body,
			TextSize = 30,
			TextColor3 = Theme.Dim,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Position = UDim2.fromOffset(42, 196),
			Size = UDim2.fromOffset(416, 120),
			Parent = card,
		})
		local figs = new("Frame", { Position = UDim2.fromOffset(42, 420), Size = UDim2.fromOffset(300, 56), BackgroundTransparency = 1, Parent = card })
		for n = 1, 4 do
			if n <= max then
				figure(figs, (n - 1) * 60, true)
			end
		end

		local function hover(on)
			TweenService:Create(card, Theme.Quick, { BackgroundColor3 = if on then Theme.Khaki else Theme.Panel, BackgroundTransparency = if on then 0 else 0.15 }):Play()
			name.TextColor3 = if on then Theme.Ink else Theme.Text
			players.TextColor3 = if on then Theme.Ink else Theme.Khaki
			desc.TextColor3 = if on then Theme.Ink else Theme.Dim
			for _, fig in figs:GetChildren() do
				for _, part in fig:GetChildren() do
					part.BackgroundColor3 = if on then Theme.Ink else Theme.Text
				end
			end
		end
		card.MouseEnter:Connect(function()
			hover(true)
		end)
		card.MouseLeave:Connect(function()
			hover(false)
		end)
		card.Activated:Connect(function()
			hover(false)
			onPick(info.mode)
		end)
	end

	-- Join by code
	W.text({
		Text = "HAVE A PARTY CODE?",
		TextSize = 24,
		TextColor3 = Theme.Dim,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(1210, 806),
		Size = UDim2.fromOffset(500, 30),
		Parent = content,
	})
	local box = new("TextBox", {
		Text = "",
		PlaceholderText = "CODE",
		PlaceholderColor3 = Theme.Dim,
		ClearTextOnFocus = false,
		FontFace = Theme.Font,
		TextSize = 34,
		TextColor3 = Theme.Khaki,
		Position = UDim2.fromOffset(1210, 846),
		Size = UDim2.fromOffset(300, 64),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Parent = content,
	}, { new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Text, Transparency = 0.75 }) })
	box:GetPropertyChangedSignal("Text"):Connect(function()
		local clean = box.Text:upper():gsub("[^%w]", ""):sub(1, Play.CodeLength)
		if clean ~= box.Text then
			box.Text = clean
		end
	end)
	local join = W.button({ Text = "JOIN", Primary = true, Size = UDim2.fromOffset(180, 64), Position = UDim2.fromOffset(1530, 846), Parent = content })
	local function submit()
		if #box.Text > 0 then
			onJoin(box.Text)
		end
	end
	join.Activated:Connect(submit)
	box.FocusLost:Connect(function(enter)
		if enter then
			submit()
		end
	end)

	Modes.page = page
	Modes.codeBox = box
	return page
end

return Modes
