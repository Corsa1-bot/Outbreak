-- UI is laid out in 1920x1080 pixels; each anchored group gets a UIScale that fits the screen.
-- Groups inside the "Hud" ScreenGui also follow the HudScale setting.
local Settings = require(script.Parent.Parent.Settings)

local scales = {}

local function fit()
	local size = workspace.CurrentCamera.ViewportSize
	local s = math.min(size.X / 1920, size.Y / 1080)
	local hud = Settings.get("HudScale")
	for _, scale in scales do
		scale.Scale = scale:FindFirstAncestor("Hud") and s * hud or s
	end
end

workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
Settings.onAny(function(id)
	if id == "HudScale" then
		fit()
	end
end)

return function(group)
	local scale = Instance.new("UIScale")
	scale.Parent = group
	table.insert(scales, scale)
	fit()
	-- groups are often parented after fit(); refit once they're in place
	task.defer(fit)
	return scale
end
