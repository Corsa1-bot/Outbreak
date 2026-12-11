-- Slanted (parallelogram) shapes for the SHOP (user 2026-12-10: buy buttons "similar to the reference"): both short
-- edges lean "/" by Slant px. Frame-built (no image upload): a body rect + a cap at each end whose UIGradient cuts it
-- corner to corner with a hard transparency step (a gradient runs in the frame's own 0-1 space, so 45 deg is the
-- cap's diagonal whatever its size). Colour runs left -> right (Color -> Color2): the caps take the end colours, so
-- the seams don't show. Optional light stripes (Stripes = n) lie in a CanvasGroup over the body, which clips them.
--   Slant.shape(props) -> holder Frame, recolour(Color, Color2), shimmer UIGradient? (props: Position, Size, AnchorPoint, Color,
--     Color2, Slant, Stripes, Shimmer, ZIndex, Parent). Shimmer = true: a light band leaning like the edges over the body;
--     the caller slides its gradient's Offset.X from -1 to 1 (UI/SkinShop's idle BUY shimmer, user 2026-12-11).
--   Slant.button(props) -> TextButton, content Frame (put the icon / text in it), recolour(Color, Color2), shimmer?.
--     Adds a dark copy 4 px under it (depth) and a 1.04 hover scale. Callers check attr Disabled like W.button.
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)

local Slant = {}

local function hard(fillAfter: boolean)
	-- transparent before the diagonal, solid after it (or the other way round)
	local a, b = if fillAfter then 1 else 0, if fillAfter then 0 else 1
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, a),
		NumberSequenceKeypoint.new(0.49, a),
		NumberSequenceKeypoint.new(0.51, b),
		NumberSequenceKeypoint.new(1, b),
	})
end

function Slant.shape(props)
	local s = props.Slant or 18
	local z = props.ZIndex or 1
	local holder = new("Frame", {
		Name = props.Name or "Slant",
		Position = props.Position or UDim2.new(),
		Size = props.Size,
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		BackgroundTransparency = 1,
		ZIndex = z,
		Parent = props.Parent,
	})
	local c1, c2 = props.Color, props.Color2 or props.Color
	-- (a cap + the body share each end's colour; the body's gradient runs between them)
	local left = new("Frame", { Name = "L", Size = UDim2.new(0, s, 1, 0), BackgroundColor3 = c1, BorderSizePixel = 0, ZIndex = z, Parent = holder }, {
		new("UIGradient", { Rotation = 45, Transparency = hard(true) }),
	})
	local body = new("Frame", { Name = "Body", Position = UDim2.fromOffset(s - 1, 0), Size = UDim2.new(1, -2 * s + 2, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = z, Parent = holder })
	local grad = new("UIGradient", { Color = ColorSequence.new(c1, c2), Parent = body })
	local right = new("Frame", { Name = "R", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, s, 1, 0), BackgroundColor3 = c2, BorderSizePixel = 0, ZIndex = z, Parent = holder }, {
		new("UIGradient", { Rotation = 45, Transparency = hard(false) }),
	})
	if props.Stripes and props.Stripes > 0 then
		-- light bands leaning like the edges, in the right half (the reference's sheen)
		local clip = new("CanvasGroup", { Name = "Stripes", Position = body.Position, Size = body.Size, BackgroundTransparency = 1, ZIndex = z, Parent = holder })
		local h = props.Size.Y.Offset
		local ang = math.deg(math.atan2(s, h)) -- the edge's lean from vertical
		for i = 1, props.Stripes do
			local w = if i % 2 == 1 then 22 else 9
			new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5 + i * 0.12, 0, 0.5, 0),
				Size = UDim2.new(0, w, 2, 0),
				Rotation = ang,
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 0.82,
				BorderSizePixel = 0,
				ZIndex = z,
				Parent = clip,
			})
		end
		-- a soft top light
		new("Frame", { Size = UDim2.fromScale(1, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.88, BorderSizePixel = 0, ZIndex = z, Parent = clip }, {
			new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0.2, 1) }),
		})
	end
	local shimmer
	if props.Shimmer then
		local h = props.Size.Y.Offset
		local band = new("Frame", { Name = "Shimmer", Position = body.Position, Size = body.Size, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = z, Parent = holder })
		shimmer = new("UIGradient", {
			Rotation = -math.deg(math.atan2(s, h)), Offset = Vector2.new(-1.5, 0),
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, 0.55),
				NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1),
			}),
			Parent = band,
		})
	end
	local function recolour(a: Color3, b: Color3?)
		b = b or a
		left.BackgroundColor3, right.BackgroundColor3 = a, b
		grad.Color = ColorSequence.new(a, b)
	end
	return holder, recolour, shimmer
end

-- props: Position, Size (offsets), AnchorPoint, Color, Color2, Slant, Stripes, ZIndex, Parent, Name
function Slant.button(props)
	local z = props.ZIndex or 1
	local b = new("TextButton", {
		Name = props.Name or "SlantButton",
		Text = "",
		AutoButtonColor = false,
		Position = props.Position or UDim2.new(),
		Size = props.Size,
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		BackgroundTransparency = 1,
		ZIndex = z,
		Parent = props.Parent,
	})
	local scale = new("UIScale", { Parent = b })
	local shadow = Slant.shape({ Name = "Shadow", Position = UDim2.fromOffset(3, 5), Size = props.Size, Color = Theme.Ink, Slant = props.Slant, ZIndex = z, Parent = b })
	for _, d in shadow:GetDescendants() do
		if d:IsA("Frame") then
			d.BackgroundTransparency = 0.35
		end
	end
	local _, recolour, shimmer = Slant.shape({ Name = "Face", Size = props.Size, Color = props.Color, Color2 = props.Color2, Slant = props.Slant, Stripes = props.Stripes, Shimmer = props.Shimmer, ZIndex = z, Parent = b })
	local content = new("Frame", { Name = "Content", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z + 1, Parent = b })
	b.MouseEnter:Connect(function()
		if not b:GetAttribute("Disabled") then
			TweenService:Create(scale, Theme.Quick, { Scale = 1.04 }):Play()
		end
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(scale, Theme.Quick, { Scale = 1 }):Play()
	end)
	return b, content, recolour, shimmer
end

return Slant
