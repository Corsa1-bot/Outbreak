-- Hitmarker on HitConfirm: white X on hits, red and bigger on kills/headshots.
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local gui = require(script.Parent.Hud)
local Net = require(script.Parent.Parent.Net)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Settings = require(script.Parent.Parent.Settings)

local holder = new("Frame", {
	Name = "Hitmarker",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(0, 0),
	BackgroundTransparency = 1,
	Parent = gui,
})
local scale = new("UIScale", { Parent = holder })

local lines = {}
for _, corner in { Vector2.new(-1, -1), Vector2.new(1, -1), Vector2.new(-1, 1), Vector2.new(1, 1) } do
	table.insert(lines, new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(corner.X * 9, corner.Y * 9),
		Size = UDim2.fromOffset(2, 10),
		Rotation = corner.X * corner.Y * -45,
		BackgroundColor3 = Theme.Text,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = holder,
	}))
end

local fades = {}

Net.on("HitConfirm", function(info)
	local kind = type(info) == "table" and info.kind or "hit"
	local kill = kind ~= "hit"
	if Settings.get("HitSound") then
		Sfx.play("HitTick")
	end
	if not Settings.get("Hitmarkers") then
		return
	end
	local size = kind == "head" and 1.35 or kill and 1.15 or 1
	scale.Scale = size * 1.6
	TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = size }):Play()
	for _, fade in fades do
		fade:Cancel()
	end
	table.clear(fades)
	for _, line in lines do
		line.BackgroundColor3 = kill and Settings.alertColor() or Theme.Text
		line.BackgroundTransparency = 0
		local fade = TweenService:Create(line, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.12), {
			BackgroundTransparency = 1,
		})
		fade:Play()
		table.insert(fades, fade)
	end
end)

return holder
