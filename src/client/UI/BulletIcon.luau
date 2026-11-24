-- A flat cartridge (frames only) in the weapon silhouettes' off-white, leaning like it was tossed. Fills `size` px tall.
local new = require(script.Parent.New)

local TINT = Color3.fromRGB(214, 211, 202)
local TIP = Color3.fromRGB(196, 186, 152)

return function(parent, size)
	local u = size / 100
	local root = new("Frame", {
		Name = "Bullet",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(40 * u, 100 * u),
		Rotation = 28,
		BackgroundTransparency = 1,
		Parent = parent,
	})
	local function block(x, y, w, h, color, corner)
		return new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromOffset(20 * u + x * u, y * u),
			Size = UDim2.fromOffset(w * u, h * u),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Parent = root,
		}, corner and { new("UICorner", { CornerRadius = UDim.new(0, corner * u) }) } or nil)
	end
	-- the round: stacked rounded blocks taper to a point
	block(0, 0, 8, 24, TIP, 4)
	block(0, 3, 15, 30, TIP, 7.5)
	block(0, 9, 21, 28, TIP, 10.5)
	block(0, 17, 26, 20, TIP, 10)
	block(0, 27, 26, 10, TIP)
	-- case, then the groove (a gap) and the rim
	block(0, 40, 32, 46, TINT, 2)
	block(0, 89, 26, 3, TINT)
	block(0, 92, 34, 8, TINT, 2)
	return root
end
