-- UI is laid out in 1920x1080 pixels; each anchored group gets a UIScale that fits the screen.
-- Groups inside the "Hud" ScreenGui also follow the HudScale setting.
-- Phones (phone pass 2026-11-27): fitted to a ~390 px tall screen the 1080p layout came out ~0.36x (menu buttons 23 px
-- tall, 3 px text). There each group grows to what its VISIBLE content can take: the content box around the group's
-- anchor must stay inside the safe area (a 1920x1080 page frame is mostly empty; its content usually has room), capped
-- at PHONE_MENU / PHONE_HUD over the desktop fit. Re-checked twice a second, since pages and lists change.
local RunService = game:GetService("RunService")
local Settings = require(script.Parent.Parent.Settings)
local Device = require(script.Parent.Device)

local PHONE_MENU = 1.6
local PHONE_HUD = 1.35
local EDGE = 6 -- px kept clear of the safe-area edge

local scales = {}

local DRAWS = { TextLabel = true, TextButton = true, TextBox = true, ImageLabel = true, ImageButton = true, ViewportFrame = true }

-- the box (screen px) of what a group actually shows: visible objects that draw something; a scrolling or clipping
-- frame counts as its own box (its content can run past it)
local function contentBox(group)
	local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
	local function add(o)
		local p, s = o.AbsolutePosition, o.AbsoluteSize
		minX, minY = math.min(minX, p.X), math.min(minY, p.Y)
		maxX, maxY = math.max(maxX, p.X + s.X), math.max(maxY, p.Y + s.Y)
	end
	local function walk(node)
		for _, c in node:GetChildren() do
			if c:IsA("GuiObject") and c.Visible then
				if c:IsA("ScrollingFrame") or c.ClipsDescendants then
					add(c)
				else
					if DRAWS[c.ClassName] or c.BackgroundTransparency < 1 then
						add(c)
					end
					walk(c)
				end
			end
		end
	end
	if group.BackgroundTransparency < 1 then
		add(group)
	end
	walk(group)
	if minX == math.huge then
		return nil
	end
	return minX, minY, maxX, maxY
end

-- the largest scale (<= cap) at which the group's content stays inside its ScreenGui's safe frame
local function phoneFit(scale, base, cap)
	local group = scale.Parent
	local gui = group and group:FindFirstAncestorWhichIsA("ScreenGui")
	if not (gui and group:IsA("GuiObject") and group.Visible) or scale.Scale <= 0 then
		return base
	end
	local minX, minY, maxX, maxY = contentBox(group)
	if not minX then
		return base
	end
	local cur = scale.Scale
	local a = group.AbsolutePosition + group.AbsoluteSize * group.AnchorPoint -- UIScale grows the group about this point
	local g0, gs = gui.AbsolutePosition, gui.AbsoluteSize
	local best = base * cap
	local function room(space, need)
		if need > 0.5 then
			best = math.min(best, math.max(space - EDGE, 0) / need)
		end
	end
	room(a.X - g0.X, (a.X - minX) / cur)
	room(g0.X + gs.X - a.X, (maxX - a.X) / cur)
	room(a.Y - g0.Y, (a.Y - minY) / cur)
	room(g0.Y + gs.Y - a.Y, (maxY - a.Y) / cur)
	return math.max(base, best)
end

local function fit()
	local size = workspace.CurrentCamera.ViewportSize
	local s = math.min(size.X / 1920, size.Y / 1080)
	local hud = Settings.get("HudScale")
	local phone = Device.phone()
	for _, scale in scales do
		local inHud = scale:FindFirstAncestor("Hud") ~= nil
		local base = inHud and s * hud or s
		scale.Scale = phone and phoneFit(scale, base, inHud and PHONE_HUD or PHONE_MENU) or base
	end
end

workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
Device.changed(fit)
Settings.onAny(function(id)
	if id == "HudScale" then
		fit()
	end
end)
local last = 0
RunService.Heartbeat:Connect(function()
	local now = os.clock()
	if now - last > 0.5 and Device.phone() then
		last = now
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
