-- Small Frame-drawn icons for the SHOP (UI/SkinShop): the Credit coin, the gift box, a crate, Robux. No uploads: each is
-- a few Frames, sized by `size` px, centred in a returned holder Frame (Position / AnchorPoint / LayoutOrder are the
-- caller's). Colours come from Theme / the caller so they sit on any button.
local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)

local Icons = {}

Icons.CREDIT = Color3.fromRGB(120, 210, 255) -- the Credits blue (the shop's wallet text)
Icons.ROBUX = "rbxasset://textures/ui/common/robux.png" -- Roblox's own Robux glyph (built into the client)

local function holder(size: number, props)
	props = props or {}
	return new("Frame", {
		Name = props.Name or "Icon",
		Size = UDim2.fromOffset(size, size),
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		LayoutOrder = props.LayoutOrder or 0,
		BackgroundTransparency = 1,
		ZIndex = props.ZIndex or 1,
		Parent = props.Parent,
	})
end

local function box(parent, x, y, w, h, color, z, extra)
	local f = new("Frame", {
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromScale(w, h),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ZIndex = z,
		Parent = parent,
	})
	for k, v in extra or {} do
		f[k] = v
	end
	return f
end

-- a Credit: a blue hex-cut coin with a "C" (props.Dark = a darker rim for light backgrounds)
function Icons.coin(size: number, props)
	props = props or {}
	local h = holder(size, props)
	local z = h.ZIndex
	local c = box(h, 0, 0, 1, 1, Icons.CREDIT, z, {})
	new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = c })
	new("UIStroke", { Color = Color3.fromRGB(20, 70, 110), Thickness = math.max(1, size / 14), Parent = c })
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(160, 175, 190)), Parent = c })
	local inner = box(h, 0.18, 0.18, 0.64, 0.64, Color3.fromRGB(70, 160, 215), z, {})
	new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = inner })
	new("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "C",
		FontFace = Theme.Font,
		TextScaled = true,
		TextColor3 = Color3.fromRGB(235, 250, 255),
		ZIndex = z,
		Parent = inner,
	})
	return h
end

-- a gift box (ink on a yellow button): body, lid, the ribbon as a gap in the button's colour, a bow on top
function Icons.gift(size: number, gap: Color3, props)
	local h = holder(size, props)
	local z = h.ZIndex
	local ink = Theme.Ink
	box(h, 0.12, 0.46, 0.76, 0.5, ink, z)
	box(h, 0.04, 0.28, 0.92, 0.2, ink, z)
	box(h, 0.43, 0.28, 0.14, 0.68, gap, z) -- ribbon
	box(h, 0.04, 0.44, 0.92, 0.04, gap, z) -- the lid's edge
	for _, s in { -1, 1 } do
		local loop = box(h, 0.5 + s * 0.15 - 0.13, 0.06, 0.26, 0.2, ink, z, { Rotation = s * 30 })
		new("UICorner", { CornerRadius = UDim.new(0.4, 0), Parent = loop })
	end
	return h
end

-- a crate: planked box with a lid band and a lock plate
function Icons.crate(size: number, color: Color3, props)
	local h = holder(size, props)
	local z = h.ZIndex
	local body = box(h, 0.06, 0.24, 0.88, 0.66, color, z)
	new("UIStroke", { Color = Theme.Ink, Thickness = math.max(1, size / 22), Parent = body })
	box(h, 0.06, 0.24, 0.88, 0.16, color:Lerp(Color3.new(1, 1, 1), 0.25), z)
	box(h, 0.06, 0.4, 0.88, 0.04, Theme.Ink, z)
	for _, x in { 0.2, 0.74 } do
		box(h, x, 0.24, 0.06, 0.66, color:Lerp(Theme.Ink, 0.35), z)
	end
	box(h, 0.42, 0.36, 0.16, 0.16, Theme.Money, z)
	return h
end

-- $ Money (the saved cash Customise items cost): a gold coin with a $
function Icons.cash(size: number, props)
	props = props or {}
	local h = holder(size, props)
	local z = h.ZIndex
	local c = box(h, 0, 0, 1, 1, Theme.Money, z, {})
	new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = c })
	new("UIStroke", { Color = Color3.fromRGB(120, 80, 10), Thickness = math.max(1, size / 14), Parent = c })
	new("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "$",
		FontFace = Theme.Font,
		TextScaled = true,
		TextColor3 = Color3.fromRGB(110, 70, 8),
		ZIndex = z,
		Parent = c,
	})
	return h
end

-- the Robux glyph (white, tinted by color)
function Icons.robux(size: number, color: Color3?, props)
	local h = holder(size, props)
	new("ImageLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Image = Icons.ROBUX,
		ImageColor3 = color or Color3.new(1, 1, 1),
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = h.ZIndex,
		Parent = h,
	})
	return h
end

return Icons
