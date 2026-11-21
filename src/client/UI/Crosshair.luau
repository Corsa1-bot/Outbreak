-- HUD crosshair, drawn from the player's crosshair settings (UI/Reticle). The lines always sit outside
-- the real spread cone; movement/firing error settings add those parts of the spread on top.
local Reticle = require(script.Parent.Reticle)
local new = require(script.Parent.New)
local gui = require(script.Parent.Hud)
local Settings = require(script.Parent.Parent.Settings)

local Crosshair = {}

local holder = new("Frame", {
	Name = "Crosshair",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(0, 0),
	BackgroundTransparency = 1,
	Parent = gui,
})
local reticle = Reticle.new(holder)

local dirty = true
Settings.onAny(function()
	dirty = true
end)

-- degrees of spread -> pixels from the screen centre
local function px(deg)
	local camera = workspace.CurrentCamera
	return math.tan(math.rad(deg)) / math.tan(math.rad(camera.FieldOfView / 2)) * camera.ViewportSize.Y / 2
end

local err = { base = 0, move = 0, fire = 0 }
local last = ""

-- parts = Gun.parts {base, move, fire} in degrees; fade: 0 = shown, 1 = gone (aiming down sights)
function Crosshair.set(parts, knife, visible, fade)
	holder.Visible = visible and fade < 0.98
	if not holder.Visible then
		return
	end
	local base = px(parts.base)
	local moved = px(parts.base + parts.move)
	err.base = math.floor(math.max(base, 2) + 0.5)
	err.move = math.floor(moved - base + 0.5)
	err.fire = math.floor(px(parts.base + parts.move + parts.fire) - moved + 0.5)
	fade = math.floor(fade * 20 + 0.5) / 20
	local key = ("%d %d %d %s %s"):format(err.base, err.move, err.fire, tostring(knife), fade)
	if key == last and not dirty then
		return
	end
	last, dirty = key, false
	reticle:render(Settings.get, err, knife, fade)
end

return Crosshair
