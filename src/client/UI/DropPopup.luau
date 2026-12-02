-- Centred at the top of the screen (user 2026-12-02): the drops you (or the team) just picked up. Each pickup is its own
-- card (the icon spinning above, NAME in its rarity colour, the effect line under it) in a centred row: a new card
-- grows in from nothing, so the ones already showing slide aside to make room instead of being stacked on top
-- ("they shouldn't overlap, have them next to each other pushing the other one to the side"); each leaves the same way.
-- A pickup ding, and the announcer's voice for power-ups.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Drops = require(ReplicatedStorage.Shared.Config.Drops)
local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local icon = require(script.Parent.DropIcon)
local gui = require(script.Parent.Hud)
local Net = require(script.Parent.Parent.Net)
local Sfx = require(script.Parent.Parent.FX.Sfx)

local HOLD = 3.4
local CARD_W = 340
local MAX_CARDS = 4

local group = new("Frame", {
	Name = "DropPopup",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 60),
	Size = UDim2.fromOffset(1500, 260),
	BackgroundTransparency = 1,
	Parent = gui,
})
fit(group)
-- the row of cards; while a round message is up (RoundFlow sets FlowBusy on the local player) it shrinks up to a strip at the
-- very top so it never covers "ROUND N" / "BOSS ROUND" / the upgrade banner (user 2026-12-02)
local row = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0),
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Parent = group,
}, {
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Top,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	}),
})
local rowScale = new("UIScale", { Parent = row })
local function dodge()
	local on = game:GetService("Players").LocalPlayer:GetAttribute("FlowBusy") == true
	local info = TweenInfo.new(0.3, Enum.EasingStyle.Quad)
	TweenService:Create(rowScale, info, { Scale = on and 0.55 or 1 }):Play()
	TweenService:Create(row, info, { Position = UDim2.new(0.5, 0, 0, on and -48 or 0) }):Play()
end
game:GetService("Players").LocalPlayer:GetAttributeChangedSignal("FlowBusy"):Connect(dodge)

local order = 0
local cards = {}

local function label(props, parent)
	local l = new("TextLabel", props)
	l.TextXAlignment = Enum.TextXAlignment.Center
	l.BackgroundTransparency = 1
	l.TextWrapped = true
	new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.45, Parent = l })
	l.Parent = parent
	return l
end

local function fade(c, t: number, info: TweenInfo)
	for _, l in { c.name, c.desc } do
		TweenService:Create(l, info, { TextTransparency = t }):Play()
		TweenService:Create(l:FindFirstChildOfClass("UIStroke"), info, { Transparency = 0.45 + 0.55 * t }):Play()
	end
	TweenService:Create(c.view, info, { ImageTransparency = t }):Play()
end

local function leave(c)
	if c.gone then
		return
	end
	c.gone = true
	fade(c, 1, Theme.Fade)
	TweenService:Create(c.slot, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = UDim2.fromOffset(0, 250) }):Play()
	task.delay(0.4, function()
		if c.spin then
			c.spin:Disconnect()
		end
		c.slot:Destroy()
		table.remove(cards, table.find(cards, c) or 0)
	end)
end

local function show(data)
	order += 1
	-- the slot grows from 0 wide (the row re-centres and the others slide aside); the card inside stays full width
	local slot = new("Frame", { LayoutOrder = order, Size = UDim2.fromOffset(0, 250), BackgroundTransparency = 1, ClipsDescendants = false, Parent = row })
	local item = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -40), Size = UDim2.fromOffset(CARD_W, 250), BackgroundTransparency = 1, Parent = slot })
	local view = new("ViewportFrame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CARD_W / 2, 64), Size = UDim2.fromOffset(50, 50), BackgroundTransparency = 1, Parent = item })
	local name = label({ FontFace = Theme.Font, TextSize = 52, Position = UDim2.fromOffset(0, 128), Size = UDim2.fromOffset(CARD_W, 62) }, item)
	local desc = label({ FontFace = Theme.Body, TextSize = 24, TextColor3 = Theme.Text, Position = UDim2.fromOffset(0, 190), Size = UDim2.fromOffset(CARD_W, 56), TextYAlignment = Enum.TextYAlignment.Top }, item)
	local c = { slot = slot, item = item, view = view, name = name, desc = desc }
	table.insert(cards, c)
	-- too many at once: the oldest leaves early
	if #cards > MAX_CARDS then
		leave(cards[1])
	end

	local model = icon(view, data.kind, data.id, data.rarity)
	name.Text = string.upper(data.name)
	desc.Text = data.desc
	local colour = Drops.RarityColor[data.rarity] or Theme.Text

	fade(c, 1, TweenInfo.new(0))
	fade(c, 0, TweenInfo.new(0.2))
	TweenService:Create(slot, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(CARD_W, 250) }):Play()
	TweenService:Create(item, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, 0) }):Play()
	TweenService:Create(view, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(124, 124) }):Play()
	-- quick white flash on the name, then its rarity colour
	name.TextColor3 = Color3.new(1, 1, 1)
	TweenService:Create(name, TweenInfo.new(0.5), { TextColor3 = colour }):Play()
	-- the pickup ding, and for a power-up the announcer calling it out (Config/Sounds Announce<Id>, quiet)
	Sfx.play("PickupDing")
	if data.kind == "PowerUp" then
		task.delay(0.15, Sfx.play, "Announce" .. tostring(data.id))
	end

	if model then
		local base = model:GetPivot()
		local t = 0
		c.spin = RunService.RenderStepped:Connect(function(dt)
			t += dt
			model:PivotTo(base * CFrame.Angles(0, t * 1.6, 0))
		end)
	end
	task.delay(HOLD, leave, c)
end

Net.on("DropPicked", show)

return group
