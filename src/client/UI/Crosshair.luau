-- Dynamic crosshair: four ticks whose gap matches the real spread cone; a dot for the knife.
local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local gui = require(script.Parent.Hud)

local LENGTH, THICK = 10, 2

local Crosshair = {}

local holder = new("Frame", {
	Name = "Crosshair",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(0, 0),
	BackgroundTransparency = 1,
	Parent = gui,
})

local function tick(size)
	return new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = size,
		BackgroundColor3 = Theme.Text,
		BorderSizePixel = 0,
		Parent = holder,
	}, { new("UIStroke", { Color = Color3.new(0, 0, 0), Transparency = 0.6 }) })
end

local ticks = {
	{ dir = Vector2.new(0, -1), frame = tick(UDim2.fromOffset(THICK, LENGTH)) },
	{ dir = Vector2.new(0, 1), frame = tick(UDim2.fromOffset(THICK, LENGTH)) },
	{ dir = Vector2.new(-1, 0), frame = tick(UDim2.fromOffset(LENGTH, THICK)) },
	{ dir = Vector2.new(1, 0), frame = tick(UDim2.fromOffset(LENGTH, THICK)) },
}
local dot = tick(UDim2.fromOffset(4, 4))
new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = dot })

local lastGap, lastKnife

local lastFade

-- fade: 0 = shown, 1 = gone (aiming down sights)
function Crosshair.set(spread, knife, visible, fade)
	holder.Visible = visible and fade < 0.98
	fade = math.floor(fade * 20 + 0.5) / 20
	if fade ~= lastFade then
		lastFade = fade
		for _, f in { dot, ticks[1].frame, ticks[2].frame, ticks[3].frame, ticks[4].frame } do
			f.BackgroundTransparency = fade
			f.UIStroke.Transparency = 0.6 + 0.4 * fade
		end
	end
	dot.Visible = knife
	local camera = workspace.CurrentCamera
	local px = math.tan(math.rad(spread)) / math.tan(math.rad(camera.FieldOfView / 2)) * camera.ViewportSize.Y / 2
	local gap = math.floor(math.max(px, 4) + LENGTH / 2 + 0.5)
	if gap == lastGap and knife == lastKnife then
		return
	end
	lastGap, lastKnife = gap, knife
	for _, t in ticks do
		t.frame.Visible = not knife
		t.frame.Position = UDim2.fromOffset(t.dir.X * gap, t.dir.Y * gap)
	end
end

return Crosshair
