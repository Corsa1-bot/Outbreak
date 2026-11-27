-- CHOOSE A MAP page: open maps show their screenshot + difficulty stars, locked ones are black with a big "?".
local TweenService = game:GetService("TweenService")

local UI = script.Parent.Parent
local Theme = require(UI.Theme)
local new = require(UI.New)
local W = require(UI.Widgets)
local Play = require(game:GetService("ReplicatedStorage").Shared.Config.Play)

local Maps = {}
local LEFT = Enum.TextXAlignment.Left

-- card sizes: PC (1080p page, 3x2 of 540x300) and phone (760x360 canvas, 3x2 of 244x136)
local PC = { w = 540, h = 300, q = 200, locked = 20, lockedP = { 24, -44, 200, 28 }, shade = 150, name = 48, nameP = { 26, -78, 300, 60 }, diff = 16, diffP = { -24, -76, 200, 20 }, starsP = { -24, -54, 150, 30 }, star = 28, starW = 28, starH = 30 }
local PHONE = { w = 244, h = 136, q = 90, locked = 15, lockedP = { 12, -28, 120, 20 }, shade = 80, name = 24, nameP = { 12, -42, 150, 30 }, diff = 14, diffP = { -10, -46, 100, 18 }, starsP = { -10, -27, 90, 20 }, star = 17, starW = 16, starH = 20 }

local function lockedCard(parent, pos, d)
	local card = new("Frame", {
		Position = pos,
		Size = UDim2.fromOffset(d.w, d.h),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		Parent = parent,
	})
	new("UIStroke", { Color = Theme.Text, Transparency = 0.92, Parent = card })
	W.text({ Text = "?", TextSize = d.q, TextColor3 = Theme.Dim, TextTransparency = 0.55, Size = UDim2.fromScale(1, 1), Parent = card })
	W.text({
		Text = "LOCKED",
		TextSize = d.locked,
		TextColor3 = Theme.Dim,
		TextXAlignment = LEFT,
		Position = UDim2.new(0, d.lockedP[1], 1, d.lockedP[2]),
		Size = UDim2.fromOffset(d.lockedP[3], d.lockedP[4]),
		Parent = card,
	})
end

local function mapCard(parent, pos, map, onPick, d)
	local card = new("TextButton", {
		Name = map.Id,
		Text = "",
		AutoButtonColor = false,
		Position = pos,
		Size = UDim2.fromOffset(d.w, d.h),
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
		Size = UDim2.new(1, 0, 0, d.shade),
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
		TextSize = d.name,
		TextXAlignment = LEFT,
		Position = UDim2.new(0, d.nameP[1], 1, d.nameP[2]),
		Size = UDim2.fromOffset(d.nameP[3], d.nameP[4]),
		Parent = card,
	})
	-- difficulty: filled stars out of MaxDifficulty
	W.text({
		Text = "DIFFICULTY",
		TextSize = d.diff,
		TextColor3 = Theme.Dim,
		TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, d.diffP[1], 1, d.diffP[2]),
		Size = UDim2.fromOffset(d.diffP[3], d.diffP[4]),
		Parent = card,
	})
	local stars = new("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, d.starsP[1], 1, d.starsP[2]),
		Size = UDim2.fromOffset(d.starsP[3], d.starsP[4]),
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
			TextSize = d.star,
			LayoutOrder = i,
			TextColor3 = if i <= map.Difficulty then Theme.Khaki else Theme.Dim,
			TextTransparency = if i <= map.Difficulty then 0 else 0.55,
			Size = UDim2.fromOffset(d.starW, d.starH),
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
	local phone, phoneBack = W.phone(page, content, "MAPS")
	phoneBack.Activated:Connect(onBack)
	-- phone: who is going in sits in the top bar, right
	Maps.phoneSub = W.text({
		Text = "",
		TextSize = 18,
		TextColor3 = Theme.Khaki,
		TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.fromOffset(360, 0),
		Size = UDim2.fromOffset(400, 48),
		Parent = phone,
	})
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
		local phonePos = UDim2.fromOffset(col * 258, 66 + row * 148)
		if map.Locked then
			lockedCard(content, pos, PC)
			lockedCard(phone, phonePos, PHONE)
		else
			mapCard(content, pos, map, onPick, PC)
			mapCard(phone, phonePos, map, onPick, PHONE)
		end
	end
	Maps.page = page
	return page
end

-- Line under the title: who is going in.
function Maps.setSubtitle(text)
	Maps.sub.Text = text
	Maps.phoneSub.Text = text
end

return Maps
