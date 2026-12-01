-- Small top-right HUD hints, one right-aligned row: [the ability] [C]   OPEN SETTINGS [P] (both follow their rebindable
-- keys). The ability hint (user 2026-12-01: "SLIDE [C]" next to OPEN SETTINGS) shows the picked ability (attr
-- StartAbility, Config/Abilities) and hides with none; while it recharges (local attrs AbilityReadyAt, os.clock, and
-- AbilityCD, Combat/Ability) the key chip fills from the bottom and the name counts the seconds down.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local gui = require(script.Parent.Hud)
local Settings = require(script.Parent.Parent.Settings)
local AbilityCfg = require(ReplicatedStorage.Shared.Config.Abilities)

local player = Players.LocalPlayer

local holder = new("Frame", {
	Name = "SettingsHint",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -28, 0, 34),
	Size = UDim2.fromOffset(760, 44),
	BackgroundTransparency = 1,
	Parent = gui,
}, {
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Top,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 14),
	}),
})
fit(holder)
-- under Roblox's top bar, never on it (user 2026-12-01)
local function placeHolder()
	holder.Position = UDim2.new(1, -28, 0, math.max(34, GuiService.TopbarInset.Height + 10))
end
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(placeHolder)
placeHolder()

-- no keyboard: the touch controls have a settings button instead (and the weapon card takes this corner)
local Device = require(script.Parent.Device)
local function show()
	holder.Visible = not Device.touch()
end
Device.changed(show)
show()

local function chip(order: number)
	return new("TextLabel", {
		LayoutOrder = order,
		Size = UDim2.fromOffset(44, 44),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		FontFace = Theme.Font,
		TextSize = 26,
		TextColor3 = Theme.Text,
		ClipsDescendants = true,
		Parent = holder,
	}, {
		new("UIStroke", { Color = Theme.Text, Transparency = 0.55, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Thickness = 1.5 }),
		new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }),
	})
end
local function words(order: number, text: string)
	return new("TextLabel", {
		LayoutOrder = order,
		Size = UDim2.fromOffset(0, 44),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		FontFace = Theme.Font,
		TextSize = 23,
		TextColor3 = Theme.Text,
		TextTransparency = 0.1,
		TextStrokeTransparency = 0.7,
		Text = text,
		Parent = holder,
	})
end

-- the ability: name, key chip (with the recharge fill behind the letter), a gap before the settings pair
local abilityName = words(1, "")
local abilityKey = chip(2)
local fill = new("Frame", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, -12, 1, 0),
	Size = UDim2.new(1, 24, 0, 0),
	BackgroundColor3 = Theme.Khaki,
	BackgroundTransparency = 0.25,
	BorderSizePixel = 0,
	ZIndex = 0,
	Parent = abilityKey,
})
local gap = new("Frame", { LayoutOrder = 3, Size = UDim2.fromOffset(14, 44), BackgroundTransparency = 1, Parent = holder })
words(4, "OPEN SETTINGS")
local key = chip(5)

Settings.watch("KeySettings", function(name)
	key.Text = name:upper()
end)
Settings.watch("KeyAbility", function(name)
	abilityKey.Text = name:upper()
end)

local function picked()
	local k = player:GetAttribute("StartAbility")
	return AbilityCfg[k] and k or nil
end
local function refresh()
	local k = picked()
	abilityName.Visible, abilityKey.Visible, gap.Visible = k ~= nil, k ~= nil, k ~= nil
end
player:GetAttributeChangedSignal("StartAbility"):Connect(refresh)
refresh()

RunService.RenderStepped:Connect(function()
	local k = picked()
	if not k or not holder.Visible then
		return
	end
	local name = AbilityCfg[k].Name
	local left = (player:GetAttribute("AbilityReadyAt") or 0) - os.clock()
	local cd = player:GetAttribute("AbilityCD") or AbilityCfg[k].Cooldown
	if left > 0 then
		abilityName.Text = ("%s  %d"):format(name, math.ceil(left))
		abilityName.TextTransparency = 0.45
		abilityKey.TextTransparency = 0.45
		fill.Size = UDim2.new(1, 24, 1 - math.clamp(left / cd, 0, 1), 0)
		fill.Visible = true
	else
		abilityName.Text = name
		abilityName.TextTransparency = 0.1
		abilityKey.TextTransparency = 0
		fill.Visible = false
	end
end)

return holder
