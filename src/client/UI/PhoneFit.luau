-- Phone layouts (phone pass 2026-11-27): a page's phone version is built on its own small canvas in phone pixels
-- (W x H, laid out for a ~390 px tall landscape phone) instead of the 1080p one. phoneFit(canvas, W, H) centres the
-- canvas in its parent (the safe area) and scales it to fill it, so tap targets and text keep their designed size
-- from a small Android (0.85x) to a Pro Max (1.2x).
-- The canvas stays below Roblox's top bar (its menu / chat buttons own the top-left 58 px band on a phone), so a
-- BACK button or title in the canvas's top-left corner is never under them.
local GuiService = game:GetService("GuiService")
local MIN, MAX = 0.8, 1.4

local function topbar()
	return GuiService.TopbarInset.Height
end

local fits = {}

local function apply(entry)
	local parent = entry.canvas.Parent
	if not (parent and parent:IsA("GuiBase2d")) then
		return
	end
	local size = parent.AbsoluteSize
	if size.X < 1 or size.Y < 1 then
		return
	end
	local top = topbar()
	entry.canvas.Position = UDim2.new(0.5, 0, 0.5, top / 2)
	entry.scale.Scale = math.clamp(math.min(size.X / entry.w, (size.Y - top) / entry.h), MIN, MAX)
end

local function applyAll()
	for _, entry in fits do
		task.defer(apply, entry)
	end
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(applyAll)
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(applyAll)

return function(canvas: GuiObject, w: number, h: number)
	canvas.AnchorPoint = Vector2.new(0.5, 0.5)
	canvas.Position = UDim2.fromScale(0.5, 0.5)
	canvas.Size = UDim2.fromOffset(w, h)
	local entry = { canvas = canvas, w = w, h = h, scale = Instance.new("UIScale") }
	entry.scale.Parent = canvas
	table.insert(fits, entry)
	-- refit whenever the parent's real size changes (a ScreenGui that was disabled at build time reports a stale size
	-- until it opens)
	local watched
	local function watch()
		if watched then
			watched:Disconnect()
			watched = nil
		end
		local parent = canvas.Parent
		if parent and parent:IsA("GuiBase2d") then
			watched = parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
				apply(entry)
			end)
		end
		apply(entry)
	end
	canvas:GetPropertyChangedSignal("Parent"):Connect(watch)
	watch()
	canvas:GetPropertyChangedSignal("Visible"):Connect(function()
		apply(entry)
	end)
	apply(entry)
	task.defer(apply, entry)
	return entry.scale
end
