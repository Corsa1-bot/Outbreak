-- UI is laid out in 1920x1080 pixels; each anchored group gets a UIScale that fits the screen.
local scales = {}

local function fit()
	local size = workspace.CurrentCamera.ViewportSize
	local s = math.min(size.X / 1920, size.Y / 1080)
	for _, scale in scales do
		scale.Scale = s
	end
end

workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)

return function(group)
	local scale = Instance.new("UIScale")
	scale.Parent = group
	table.insert(scales, scale)
	fit()
	return scale
end
