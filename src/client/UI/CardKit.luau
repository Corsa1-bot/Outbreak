-- The shop / Customise card look, shared (user 2026-12-14: the SKILLS page restyled "to match our customise/shop style"):
-- one copy of the pieces UI/Customize and UI/Skills build their cards from, so they can't drift apart.
--   Kit.txt(props)            a W.text that starts blank (a TextLabel's default text is "Label")
--   Kit.shadowed(props)       big white text with a dark drop shadow (card names); the shadow follows Text
--   Kit.backdrop(card, color, noPool?) the card dressing: colour wash, light pool (the item's pedestal; noPool = leave it
--                             off on cards with no item), faint slanted light bands, bottom shade, accent line on top (in
--                             a CanvasGroup at ZIndex 1). Returns recolour(color).
--   Kit.lift(card, stroke?, rest?) hover: Back-eased lift (<= 12 px growth), stroke brightens, MenuHover
--   Kit.stamp(parent, text, w, h, pos, z, pop?) the red rubber stamp (ACQUIRED / EQUIPPED / LEARNED); pop = slams on
--   Kit.padlock(parent, size, color, props?) a frame-built padlock (shackle ring + body + keyhole); props: Position,
--                             AnchorPoint, ZIndex (the map lock chip, UI/Play/Maps)
--   Colours: CARD_BG, GOLD/GOLD2 (gold buttons), GREEN/GREEN2 (BUY / EQUIP), GREY/GREY2 (can't / done), INK (stamp red)
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local W = require(script.Parent.Widgets)
local Sfx = require(script.Parent.Parent.FX.Sfx)

local rgb = Color3.fromRGB
local Kit = {
	CARD_BG = rgb(16, 17, 20),
	GOLD = Theme.Money,
	GOLD2 = rgb(238, 136, 28),
	GREEN = rgb(132, 236, 78),
	GREEN2 = rgb(52, 160, 40),
	GREY = rgb(78, 79, 84),
	GREY2 = rgb(54, 55, 60),
	INK = rgb(208, 52, 42),
	LIFT_IN = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
}

function Kit.txt(props)
	props.Text = props.Text or ""
	return W.text(props)
end

function Kit.shadowed(props)
	local shadow = table.clone(props)
	shadow.TextColor3 = Theme.Ink
	shadow.TextTransparency = 0.3
	shadow.Position = props.Position + UDim2.fromOffset(3, 4)
	shadow.Name = "Shadow"
	local s = Kit.txt(shadow)
	local t = Kit.txt(props)
	t:GetPropertyChangedSignal("Text"):Connect(function()
		s.Text = t.Text
	end)
	return t
end

function Kit.backdrop(card, color: Color3, noPool: boolean?)
	local cg = new("CanvasGroup", { Name = "Backdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Kit.CARD_BG, BorderSizePixel = 0, ZIndex = 1, Parent = card })
	local wash = new("Frame", { Name = "Wash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BorderSizePixel = 0, Parent = cg }, {
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(0.45, 0.6), NumberSequenceKeypoint.new(0.75, 0.8), NumberSequenceKeypoint.new(1, 0.95),
		}) }),
	})
	local pool = not noPool and new("Frame", { Name = "Pool", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.66), Size = UDim2.fromScale(0.9, 0.22), BackgroundColor3 = color:Lerp(Color3.new(1, 1, 1), 0.2), BackgroundTransparency = 0.8, BorderSizePixel = 0, Parent = cg }, {
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(0, 1) }),
	})
	for i, x in { 0.12, 0.4, 0.62, 0.88 } do
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.5), Size = UDim2.new(0, 26 + (i % 3) * 30, 2.2, 0), Rotation = 24,
			BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.95, BorderSizePixel = 0, Parent = cg,
		})
	end
	new("Frame", { Name = "ShadeB", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = cg }, {
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.62, 1), NumberSequenceKeypoint.new(1, 0.3) }) }),
	})
	local accent = new("Frame", { Name = "Accent", Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = color, BorderSizePixel = 0, Parent = cg })
	return function(c: Color3)
		wash.BackgroundColor3 = c
		if pool then
			pool.BackgroundColor3 = c:Lerp(Color3.new(1, 1, 1), 0.2)
		end
		accent.BackgroundColor3 = c
	end
end

function Kit.lift(card: GuiObject, stroke: UIStroke?, rest: number?)
	local sc = new("UIScale", { Parent = card })
	local up = 1 + math.min(0.03, 12 / card.Size.X.Offset)
	card.MouseEnter:Connect(function()
		Sfx.play("MenuHover")
		TweenService:Create(sc, Kit.LIFT_IN, { Scale = up }):Play()
		if stroke then
			TweenService:Create(stroke, Theme.Quick, { Transparency = 0.1 }):Play()
		end
	end)
	card.MouseLeave:Connect(function()
		TweenService:Create(sc, Theme.Quick, { Scale = 1 }):Play()
		if stroke then
			TweenService:Create(stroke, Theme.Quick, { Transparency = rest or 0.7 }):Play()
		end
	end)
	return sc
end

function Kit.stamp(parent, text: string, w: number, h: number, pos: UDim2, z: number, pop: boolean?)
	local box = new("Frame", {
		Name = "Stamp", AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromOffset(w, h), Rotation = -8,
		BackgroundColor3 = Kit.INK, BackgroundTransparency = 0.88, BorderSizePixel = 0, ZIndex = z, Parent = parent,
	})
	new("UIStroke", { Color = Kit.INK, Thickness = math.max(2, h * 0.07), Parent = box })
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -h * 0.24, 1, -h * 0.24), BackgroundTransparency = 1, ZIndex = z, Parent = box }, {
		new("UIStroke", { Color = Kit.INK, Thickness = math.max(1, h * 0.035) }),
	})
	Kit.txt({ Text = text, TextSize = math.floor(h * 0.62), TextColor3 = Kit.INK, Size = UDim2.fromScale(1, 1), ZIndex = z, Parent = box })
	if pop then
		local sc = new("UIScale", { Scale = 2.2, Parent = box })
		TweenService:Create(sc, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 1 }):Play()
		task.delay(0.16, function()
			Sfx.play("CrateClunk")
		end)
	end
	return box
end

function Kit.padlock(parent, size: number, color: Color3, props)
	props = props or {}
	local z = props.ZIndex or 1
	local h = new("Frame", { Name = "Padlock", AnchorPoint = props.AnchorPoint or Vector2.zero, Position = props.Position or UDim2.new(), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, ZIndex = z, Parent = parent })
	local ring = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0.58, 0.62), BackgroundTransparency = 1, ZIndex = z, Parent = h })
	new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = ring })
	new("UIStroke", { Color = color, Thickness = math.max(2, size * 0.11), Parent = ring })
	local body = new("Frame", { Position = UDim2.fromScale(0.04, 0.42), Size = UDim2.fromScale(0.92, 0.58), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z + 1, Parent = h })
	new("UICorner", { CornerRadius = UDim.new(0, math.max(2, size * 0.08)), Parent = body })
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.16, 0.42), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, ZIndex = z + 2, Parent = body })
	return h
end

return Kit
