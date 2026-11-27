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

-- card sizes: PC (1080p page) and phone (760x360 canvas: three cards in a row, the code row under them)
local PC = { x0 = 90, step = 560, y = 250, w = 500, h = 520, name = 80, nameP = { 40, 36, 420, 96 }, players = 26, playersP = { 42, 136, 420, 32 }, desc = 30, descP = { 42, 196, 416, 120 }, figsP = { 42, 420 } }
local PHONE = { x0 = 0, step = 258, y = 64, w = 244, h = 206, name = 36, nameP = { 16, 10, 220, 42 }, players = 16, playersP = { 17, 52, 220, 20 }, desc = 15, descP = { 17, 80, 212, 80 }, figsP = { 17, 168 }, figScale = 0.6 }

-- onPick(mode), onJoin(code), onBack()
function Modes.build(root, onPick, onJoin, onBack)
	local page, content, back = W.page(root, "PLAY")
	back.Activated:Connect(onBack)
	local phone, phoneBack = W.phone(page, content, "PLAY")
	phoneBack.Activated:Connect(onBack)

	local function modeCard(parent, i, info, d)
		local max = Play.Modes[info.mode].Max
		local card = new("TextButton", {
			Name = info.mode,
			Text = "",
			AutoButtonColor = false,
			Position = UDim2.fromOffset(d.x0 + (i - 1) * d.step, d.y),
			Size = UDim2.fromOffset(d.w, d.h),
			BackgroundColor3 = Theme.Panel,
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
			Parent = parent,
		})
		new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Text, Transparency = 0.88, Parent = card })
		local name = W.text({
			Text = Play.Modes[info.mode].Name,
			TextSize = d.name,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(d.nameP[1], d.nameP[2]),
			Size = UDim2.fromOffset(d.nameP[3], d.nameP[4]),
			Parent = card,
		})
		local players = W.text({
			Text = info.players,
			TextSize = d.players,
			TextColor3 = Theme.Khaki,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(d.playersP[1], d.playersP[2]),
			Size = UDim2.fromOffset(d.playersP[3], d.playersP[4]),
			Parent = card,
		})
		local desc = W.text({
			Text = info.desc,
			FontFace = Theme.Body,
			TextSize = d.desc,
			TextColor3 = Theme.Dim,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Position = UDim2.fromOffset(d.descP[1], d.descP[2]),
			Size = UDim2.fromOffset(d.descP[3], d.descP[4]),
			Parent = card,
		})
		local figs = new("Frame", { Position = UDim2.fromOffset(d.figsP[1], d.figsP[2]), Size = UDim2.fromOffset(300, 56), BackgroundTransparency = 1, Parent = card })
		if d.figScale then
			new("UIScale", { Scale = d.figScale, Parent = figs })
		end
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
					if part:IsA("GuiObject") then
						part.BackgroundColor3 = if on then Theme.Ink else Theme.Text
					end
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
	for i, info in CARDS do
		modeCard(content, i, info, PC)
		modeCard(phone, i, info, PHONE)
	end

	-- Join by code (PC: bottom right; phone: the row under the cards)
	local function joinRow(parent, d)
		W.text({
			Text = "HAVE A PARTY CODE?",
			TextSize = d.label,
			TextColor3 = Theme.Dim,
			TextXAlignment = Enum.TextXAlignment.Left,
			Position = d.labelPos,
			Size = d.labelSize,
			Parent = parent,
		})
		local box = new("TextBox", {
			Text = "",
			PlaceholderText = "CODE",
			PlaceholderColor3 = Theme.Dim,
			ClearTextOnFocus = false,
			FontFace = Theme.Font,
			TextSize = d.text,
			TextColor3 = Theme.Khaki,
			Position = d.boxPos,
			Size = d.boxSize,
			BackgroundColor3 = Theme.Ink,
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
			Parent = parent,
		}, { new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Text, Transparency = 0.75 }) })
		box:GetPropertyChangedSignal("Text"):Connect(function()
			local clean = box.Text:upper():gsub("[^%w]", ""):sub(1, Play.CodeLength)
			if clean ~= box.Text then
				box.Text = clean
			end
		end)
		local join = W.button({ Text = "JOIN", Primary = true, TextSize = d.join, Size = d.joinSize, Position = d.joinPos, Parent = parent })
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
		return box
	end
	local box = joinRow(content, {
		label = 24, labelPos = UDim2.fromOffset(1210, 806), labelSize = UDim2.fromOffset(500, 30), text = 34,
		boxPos = UDim2.fromOffset(1210, 846), boxSize = UDim2.fromOffset(300, 64), joinSize = UDim2.fromOffset(180, 64), joinPos = UDim2.fromOffset(1530, 846),
	})
	joinRow(phone, {
		label = 18, labelPos = UDim2.fromOffset(0, 300), labelSize = UDim2.fromOffset(230, 56), text = 26,
		boxPos = UDim2.fromOffset(330, 300), boxSize = UDim2.fromOffset(250, 56), join = 22, joinSize = UDim2.fromOffset(166, 56), joinPos = UDim2.fromOffset(594, 300),
	})

	Modes.page = page
	Modes.codeBox = box
	return page
end

return Modes
