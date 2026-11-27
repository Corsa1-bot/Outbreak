-- UI is laid out in 1920x1080 pixels; each anchored group gets a UIScale that fits the screen.
-- Groups inside the "Hud" ScreenGui also follow the HudScale setting, and on a phone they get PHONE_HUD on top: fitted to a
-- 390 px tall screen the 1080p layout came out ~0.36x and its text was unreadable (phone pass 2026-11-27).
local Settings = require(script.Parent.Parent.Settings)
local Device = require(script.Parent.Device)

local PHONE_HUD = 1.35

local scales = {}

local function fit()
	local size = workspace.CurrentCamera.ViewportSize
	local s = math.min(size.X / 1920, size.Y / 1080)
	local hud = Settings.get("HudScale") * (Device.phone() and PHONE_HUD or 1)
	for _, scale in scales do
		scale.Scale = scale:FindFirstAncestor("Hud") and s * hud or s
	end
end

workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
Device.changed(fit)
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
