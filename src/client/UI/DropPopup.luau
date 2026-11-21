-- Top-left under the round counter: the drop you (or the team) just picked up.
-- Icon on the left, NAME in big caps in its rarity colour, the effect line under it. Slides in, auto-hides.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Drops = require(ReplicatedStorage.Shared.Config.Drops)
local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local icon = require(script.Parent.DropIcon)
local gui = require(script.Parent.Hud)
local Net = require(script.Parent.Parent.Net)

local HOLD = 3.4
local LEFT = Enum.TextXAlignment.Left

local group = new("Frame", {
	Name = "DropPopup",
	Position = UDim2.fromScale(0.03, 0.045),
	Size = UDim2.fromOffset(760, 300),
	BackgroundTransparency = 1,
	Parent = gui,
})
fit(group)

local item = new("Frame", {
	Position = UDim2.fromOffset(0, 168),
	Size = UDim2.fromOffset(760, 104),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = group,
})
local view = new("ViewportFrame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromOffset(48, 52),
	Size = UDim2.fromOffset(96, 96),
	Parent = item,
})
local function label(props)
	local l = new("TextLabel", props)
	l.TextXAlignment = LEFT
	l.BackgroundTransparency = 1
	new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.45, Parent = l })
	return l
end
local name = label({
	FontFace = Theme.Font,
	TextSize = 50,
	Position = UDim2.fromOffset(112, 4),
	Size = UDim2.fromOffset(640, 58),
	Parent = item,
})
local desc = label({
	FontFace = Theme.Body,
	TextSize = 22,
	TextColor3 = Theme.Text,
	Position = UDim2.fromOffset(114, 62),
	Size = UDim2.fromOffset(640, 28),
	Parent = item,
})

local queue = {}
local showing = false
local spinning

local function fade(t: number, info: TweenInfo?)
	info = info or Theme.Fade
	for _, l in { name, desc } do
		TweenService:Create(l, info, { TextTransparency = t }):Play()
		TweenService:Create(l:FindFirstChildOfClass("UIStroke"), info, { Transparency = 0.45 + 0.55 * t }):Play()
	end
	TweenService:Create(view, info, { ImageTransparency = t }):Play()
end

local function show(data)
	local model = icon(view, data.kind, data.id, data.rarity)
	name.Text = string.upper(data.name)
	name.TextColor3 = Drops.RarityColor[data.rarity] or Theme.Text
	desc.Text = data.desc

	item.Visible = true
	item.Position = UDim2.fromOffset(-60, 168)
	view.Size = UDim2.fromOffset(40, 40)
	fade(1, TweenInfo.new(0))
	fade(0, TweenInfo.new(0.2))
	TweenService:Create(item, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(0, 168) }):Play()
	TweenService:Create(view, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(96, 96) }):Play()
	-- quick white flash on the name, then its rarity colour
	local colour = name.TextColor3
	name.TextColor3 = Color3.new(1, 1, 1)
	TweenService:Create(name, TweenInfo.new(0.5), { TextColor3 = colour }):Play()

	if spinning then
		spinning:Disconnect()
	end
	if model then
		local base = model:GetPivot()
		local t = 0
		spinning = RunService.RenderStepped:Connect(function(dt)
			t += dt
			model:PivotTo(base * CFrame.Angles(0, t * 1.6, 0))
		end)
	end

	task.wait(#queue > 0 and 1.8 or HOLD)
	fade(1)
	task.wait(0.4)
	item.Visible = false
	if spinning then
		spinning:Disconnect()
		spinning = nil
	end
end

Net.on("DropPicked", function(data)
	table.insert(queue, data)
	if showing then
		return
	end
	showing = true
	while #queue > 0 do
		show(table.remove(queue, 1))
	end
	showing = false
end)

return group
