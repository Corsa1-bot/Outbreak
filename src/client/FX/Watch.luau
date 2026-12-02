-- Wristwatch on the left arm: a plain analog dial showing the player's real local time.
-- Ink face, 12 ticks (quarters longer, khaki), off-white hour + minute hands, small centre cap.
local Theme = require(script.Parent.Parent.UI.Theme)
local new = require(script.Parent.Parent.UI.New)
local Viewmodel = require(script.Parent.Parent.Combat.Viewmodel)

-- every watch face on the arms (the posed left arm's, and the copy on the R6 left arm)
local faces = {}
for _, d in Viewmodel.arms:GetDescendants() do
	if d.Name == "WatchFace" and d:IsA("BasePart") then
		table.insert(faces, d)
	end
end
if #faces == 0 then
	return false
end
local hands = {}
local first
for _, face in faces do

	-- the Glass-material cover over the face renders opaque and hides the dial
	local glass = face.Parent:FindFirstChild("WatchGlass")
	if glass and glass:IsA("BasePart") then
		glass.Transparency = 1
	end

	local gui = new("SurfaceGui", {
		Enabled = face:GetAttribute("R6Watch") == nil, -- (the R6 copy shows with its arm: Combat/Viewmodel)
		Name = "Watch",
		Face = Enum.NormalId.Top,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = 1200,
		LightInfluence = 0.5,
		Brightness = 1.3,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = face,
	})
	-- the face's Top canvas sits a quarter turn off the wrist, so the dial is turned back
	local dial = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		Rotation = -90,
		BackgroundColor3 = Theme.Ink,
		BorderSizePixel = 0,
		Parent = gui,
	}, { new("UIStroke", { Color = Theme.Dim, Thickness = 3, Transparency = 0.3 }) })

	for i = 0, 11 do
		local quarter = i % 3 == 0
		-- each tick sits in a full-size holder rotated about the dial centre
		local holder = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			Rotation = i * 30,
			BackgroundTransparency = 1,
			Parent = dial,
		})
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.07),
			Size = UDim2.fromScale(quarter and 0.06 or 0.03, quarter and 0.13 or 0.07),
			BackgroundColor3 = quarter and Theme.Khaki or Theme.Dim,
			BorderSizePixel = 0,
			Parent = holder,
		})
	end

	local function hand(length, width, color)
		local holder = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = 2,
			Parent = dial,
		})
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 0.5 + width),
			Size = UDim2.fromScale(width, length + width),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			ZIndex = 2,
			Parent = holder,
		})
		return holder
	end

	local hourHand = hand(0.24, 0.06, Theme.Text)
	local minuteHand = hand(0.36, 0.035, Theme.Text)
	new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.1, 0.1),
		BackgroundColor3 = Theme.Khaki,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = dial,
	}, { new("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	table.insert(hands, { hourHand, minuteHand })
	first = first or gui
end

task.spawn(function()
	while faces[1].Parent do
		local now = os.date("*t")
		for _, h in hands do
			h[2].Rotation = now.min * 6
			h[1].Rotation = (now.hour % 12) * 30 + now.min * 0.5
		end
		task.wait(60 - now.sec + 0.05)
	end
end)

return first
