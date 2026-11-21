-- CHOOSE A MAP page: open maps show their screenshot + difficulty stars, locked ones are black with a big "?".
local TweenService = game:GetService("TweenService")

local UI = script.Parent.Parent
local Theme = require(UI.Theme)
local new = require(UI.New)
local W = require(UI.Widgets)
local Play = require(game:GetService("ReplicatedStorage").Shared.Config.Play)

local Maps = {}
local LEFT = Enum.TextXAlignment.Left

local function lockedCard(parent, pos)
	local card = new("Frame", {
		Position = pos,
		Size = UDim2.fromOffset(540, 300),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		Parent = parent,
	})
	new("UIStroke", { Color = Theme.Text, Transparency = 0.92, Parent = card })
	W.text({ Text = "?", TextSize = 200, TextColor3 = Theme.Dim, TextTransparency = 0.55, Size = UDim2.fromScale(1, 1), Parent = card })
	W.text({
		Text = "LOCKED",
		TextSize = 20,
		TextColor3 = Theme.Dim,
		TextXAlignment = LEFT,
		Position = UDim2.new(0, 24, 1, -44),
		Size = UDim2.fromOffset(200, 28),
		Parent = card,
	})
end

local function mapCard(parent, pos, map, onPick)
	local card = new("TextButton", {
		Name = map.Id,
		Text = "",
		AutoButtonColor = false,
		Position = pos,
		Size = UDim2.fromOffset(540, 300),
		BackgroundColor3 = Theme.Panel,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = parent,
	})
	local stroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Khaki, Transparency = 0.7, Thickness = 1, Parent = card })
	local shot = new("ImageLabel", {
		Image = map.Image,
		ScaleType = Enum.ScaleType.Crop,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(34, 32, 30),
		BorderSizePixel = 0,
		Parent = card,
	})
	-- bottom shade so the name reads on any screenshot
	new("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 150),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = card,
	}, {
		new("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Theme.Ink),
			Transparency = NumberSequence.new(1, 0.05),
		}),
	})
	W.text({
		Text = map.Name,
		TextSize = 48,
		TextXAlignment = LEFT,
		Position = UDim2.new(0, 26, 1, -78),
		Size = UDim2.fromOffset(300, 60),
		Parent = card,
	})
	-- difficulty: filled stars out of MaxDifficulty
	W.text({
		Text = "DIFFICULTY",
		TextSize = 16,
		TextColor3 = Theme.Dim,
		TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -24, 1, -76),
		Size = UDim2.fromOffset(200, 20),
		Parent = card,
	})
	local stars = new("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -24, 1, -54),
		Size = UDim2.fromOffset(150, 30),
		BackgroundTransparency = 1,
		Parent = card,
	}, {
		new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			Padding = UDim.new(0, 2),
		}),
	})
	for i = 1, Play.MaxDifficulty do
		W.text({
			Text = "★",
			TextSize = 28,
			LayoutOrder = i,
			TextColor3 = if i <= map.Difficulty then Theme.Khaki else Theme.Dim,
			TextTransparency = if i <= map.Difficulty then 0 else 0.55,
			Size = UDim2.fromOffset(28, 30),
			Parent = stars,
		})
	end

	card.MouseEnter:Connect(function()
		TweenService:Create(shot, Theme.Fade, { Size = UDim2.fromScale(1.06, 1.06) }):Play()
		TweenService:Create(stroke, Theme.Quick, { Transparency = 0, Thickness = 3 }):Play()
	end)
	card.MouseLeave:Connect(function()
		TweenService:Create(shot, Theme.Fade, { Size = UDim2.fromScale(1, 1) }):Play()
		TweenService:Create(stroke, Theme.Quick, { Transparency = 0.7, Thickness = 1 }):Play()
	end)
	card.Activated:Connect(function()
		onPick(map.Id)
	end)
end

-- onPick(mapId), onBack()
function Maps.build(root, onPick, onBack)
	local page, content, back = W.page(root, "CHOOSE A MAP")
	back.Activated:Connect(onBack)
	Maps.sub = W.text({
		Text = "",
		TextSize = 26,
		TextColor3 = Theme.Khaki,
		TextXAlignment = LEFT,
		Position = UDim2.fromOffset(200, 150),
		Size = UDim2.fromOffset(900, 34),
		Parent = content,
	})
	for i, map in Play.Maps do
		local col, row = (i - 1) % 3, (i - 1) // 3
		local pos = UDim2.fromOffset(90 + col * 600, 236 + row * 330)
		if map.Locked then
			lockedCard(content, pos)
		else
			mapCard(content, pos, map, onPick)
		end
	end
	Maps.page = page
	return page
end

-- Line under the title: who is going in.
function Maps.setSubtitle(text)
	Maps.sub.Text = text
end

return Maps
