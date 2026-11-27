-- Small builders shared by the menu pages: text, buttons, full-screen pages.
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local phoneFit = require(script.Parent.PhoneFit)
local Device = require(script.Parent.Device)

local W = {}

function W.text(props)
	props.BackgroundTransparency = 1
	props.FontFace = props.FontFace or Theme.Font
	props.TextColor3 = props.TextColor3 or Theme.Text
	return new("TextLabel", props)
end

-- Square button: primary = khaki fill + ink text, else outlined. Returns button, label.
-- Set attr Disabled = true to grey it out and ignore clicks (callers check it).
function W.button(props)
	local primary = props.Primary
	local b = new("TextButton", {
		Name = props.Name or props.Text,
		Text = "",
		AutoButtonColor = false,
		Size = props.Size,
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		LayoutOrder = props.LayoutOrder or 0,
		BackgroundColor3 = Theme.Khaki,
		BackgroundTransparency = if primary then 0 else 1,
		BorderSizePixel = 0,
		Parent = props.Parent,
	})
	local stroke = new("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = Theme.Text,
		Transparency = if primary then 1 else 0.75,
		Parent = b,
	})
	local label = W.text({
		Text = props.Text,
		TextSize = props.TextSize or 26,
		TextColor3 = if primary then Theme.Ink else Theme.Text,
		Size = UDim2.fromScale(1, 1),
		Parent = b,
	})
	local function look()
		local off = b:GetAttribute("Disabled") == true
		local hover = b:GetAttribute("Hover") == true and not off
		if primary then
			b.BackgroundColor3 = if off then Theme.Panel else Theme.Khaki
			label.TextColor3 = if off then Theme.Dim else Theme.Ink
			stroke.Transparency = if off then 0.85 else 1
			TweenService:Create(label, Theme.Quick, { TextSize = (props.TextSize or 26) * (if hover then 1.06 else 1) }):Play()
		else
			label.TextColor3 = if off then Theme.Dim else Theme.Text
			TweenService:Create(b, Theme.Quick, { BackgroundTransparency = if hover then 0.88 else 1 }):Play()
		end
	end
	b.MouseEnter:Connect(function()
		b:SetAttribute("Hover", true)
	end)
	b.MouseLeave:Connect(function()
		b:SetAttribute("Hover", false)
	end)
	b.AttributeChanged:Connect(look)
	look()
	return b, label
end

-- Full-screen page on the menu background: 1920x1080 content group, big title + red underline, BACK.
function W.page(parent, title)
	local page = new("Frame", {
		Name = title:gsub("%W", "") .. "Page", -- not just the title: home buttons share those names
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = parent,
	})
	local content = new("Frame", {
		Name = "Content",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(1920, 1080),
		BackgroundTransparency = 1,
		Parent = page,
	})
	fit(content)
	local titleLabel = W.text({
		Name = "Title",
		Text = title,
		TextSize = 96,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(90, 56),
		Size = UDim2.fromOffset(1200, 110),
		Parent = content,
	})
	new("Frame", {
		Position = UDim2.fromOffset(96, 172),
		Size = UDim2.fromOffset(84, 5),
		BackgroundColor3 = Theme.Red,
		BorderSizePixel = 0,
		Parent = content,
	})
	local back = W.button({ Text = "BACK", Size = UDim2.fromOffset(200, 56), Position = UDim2.fromOffset(90, 950), Parent = content })
	return page, content, back, titleLabel
end

-- A page's phone layout (phone pass 2026-11-27): a 760x360 canvas (UI/PhoneFit) with BACK + title in its top
-- bar, shown instead of the 1080p `content` while Device.phone(). `bleed` = how far the page runs past the safe area
-- (Menu.root bleeds 120 px). Returns canvas, back button, title label.
function W.phone(page, content, title, bleed)
	local canvas = W.phoneCanvas(page, content, bleed)
	local back = W.button({ Text = "BACK", TextSize = 20, Size = UDim2.fromOffset(96, 48), Parent = canvas })
	local titleLabel = W.text({
		Name = "Title",
		Text = title,
		TextSize = 40,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(112, 0),
		Size = UDim2.fromOffset(420, 48),
		Parent = canvas,
	})
	new("Frame", {
		Position = UDim2.fromOffset(114, 50),
		Size = UDim2.fromOffset(44, 4),
		BackgroundColor3 = Theme.Red,
		BorderSizePixel = 0,
		Parent = canvas,
	})
	return canvas, back, titleLabel
end

-- Just the switching 760x360 canvas (no top bar), for pages laid out their own way (death screen).
function W.phoneCanvas(page, content, bleed)
	bleed = bleed or 0
	local holder = new("Frame", {
		Name = "Phone",
		Position = UDim2.fromOffset(bleed, bleed),
		Size = UDim2.new(1, -2 * bleed, 1, -2 * bleed),
		BackgroundTransparency = 1,
		Parent = page,
	})
	local canvas = new("Frame", { Name = "Canvas", BackgroundTransparency = 1, Parent = holder })
	phoneFit(canvas, 760, 360)
	local function pick()
		local phone = Device.phone()
		content.Visible = not phone
		holder.Visible = phone
	end
	Device.changed(pick)
	pick()
	return canvas
end

-- One row slot: dark panel with a faint outline (lists, cards).
function W.panel(props)
	props.BackgroundColor3 = props.BackgroundColor3 or Theme.Panel
	props.BackgroundTransparency = props.BackgroundTransparency or 0.15
	props.BorderSizePixel = 0
	local f = new("Frame", props)
	new("UIStroke", { Color = Theme.Text, Transparency = 0.88, Thickness = 1, Parent = f })
	return f
end

-- Square headshot of any user (rbxthumb loads in the background).
function W.avatar(userId, props)
	props.Image = ("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150"):format(userId)
	props.BackgroundColor3 = props.BackgroundColor3 or Theme.Ink
	props.BorderSizePixel = 0
	return new("ImageLabel", props)
end

return W
