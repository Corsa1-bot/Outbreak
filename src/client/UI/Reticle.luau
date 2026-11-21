-- Draws a crosshair from the X* settings into a frame. Used by the HUD crosshair and the settings preview.
-- render(get, err, knife, fade): get(id) -> setting, err = {base, move, fire} in pixels, fade 0 shown .. 1 gone.
local Reticle = {}
Reticle.__index = Reticle

local DIRS = { Vector2.new(0, -1), Vector2.new(0, 1), Vector2.new(-1, 0), Vector2.new(1, 0) }

local function bar(parent)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BorderSizePixel = 0
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(0, 0, 0)
	stroke.LineJoinMode = Enum.LineJoinMode.Miter
	stroke.Parent = f
	f.Parent = parent
	return f
end

function Reticle.new(parent)
	local self = setmetatable({ inner = {}, outer = {} }, Reticle)
	self.dot = bar(parent)
	for i = 1, 4 do
		self.inner[i] = bar(parent)
		self.outer[i] = bar(parent)
	end
	return self
end

local function hex(s)
	local ok, c = pcall(Color3.fromHex, s)
	return ok and c or Color3.new(1, 1, 1)
end

function Reticle:render(get, err, knife, fade)
	local color = hex(get("XColor"))
	local outline, outlineAlpha, outlineThick = get("XOutline"), get("XOutlineAlpha"), get("XOutlineThick")
	local shown = 1 - fade

	local function style(f, alpha, w, h, pos)
		local a = alpha * shown
		f.Visible = a > 0.01 and w > 0 and h > 0
		f.Size = UDim2.fromOffset(w, h)
		f.Position = UDim2.fromOffset(math.floor(pos.X + 0.5), math.floor(pos.Y + 0.5))
		f.BackgroundColor3 = color
		f.BackgroundTransparency = 1 - a
		f.UIStroke.Enabled = outline
		f.UIStroke.Thickness = outlineThick
		f.UIStroke.Transparency = 1 - outlineAlpha * a
	end

	local knifeDot = knife and get("XKnifeDot")
	for prefix, set in { XIn = self.inner, XOut = self.outer } do
		local on = get(prefix) and not knifeDot
		local len, thick = get(prefix .. "Length"), get(prefix .. "Thick")
		local gap = err.base + get(prefix .. "Offset")
			+ (get(prefix .. "Move") and err.move or 0)
			+ (get(prefix .. "Fire") and err.fire or 0)
		for i, dir in DIRS do
			if on then
				local vertical = dir.X == 0
				style(set[i], get(prefix .. "Alpha"), vertical and thick or len, vertical and len or thick, dir * (gap + len / 2))
			else
				set[i].Visible = false
			end
		end
	end

	if get("XDot") or knifeDot then
		local size = get("XDotSize")
		style(self.dot, get("XDot") and get("XDotAlpha") or 1, size, size, Vector2.zero)
	else
		self.dot.Visible = false
	end
end

return Reticle
