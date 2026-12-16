-- The Vault Cell card pop-up (user 2026-12-06): remote VaultCell { kind = "Choose", gun, tier, element, cost } from
-- Services/VaultCell. Time 1: 4 ELEMENT cards (Ice / Electric / Fire / Metal, Config/VaultCell.Elements: colour wash,
-- big glowing icon, name, one line). Times 2 and 3: 3 cards on that element's path (Config/VaultCell.Perks). Under
-- each card: the base stat boost every use gives too (every tier's picks are live). Click or 1-4 to pick, CANCEL / Backspace to back out (nothing is
-- charged until a pick). Sets the player attr Choosing while open (frees the mouse, holds fire).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local KnifeSlot = require(ReplicatedStorage.Shared.Modules.KnifeSlot)
local Config = require(ReplicatedStorage.Shared.Config.VaultCell)
local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local W = require(script.Parent.Widgets)
local fit = require(script.Parent.Scale)
local Net = require(script.Parent.Parent.Net)
local Sfx = require(script.Parent.Parent.FX.Sfx)

local VaultCards = {}

local player = Players.LocalPlayer
local ROMAN = { "I", "II", "III" }
local CARD = Vector2.new(330, 470)
local GAP = 28

local gui = new("ScreenGui", { Name = "VaultCards", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 14, Enabled = false, Parent = player:WaitForChild("PlayerGui") })
local shade = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = gui })
local ui = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1920, 1080), BackgroundTransparency = 1, Parent = gui })
fit(ui)

local function txt(props)
	props.Text = props.Text or ""
	return W.text(props)
end
local kicker = txt({ FontFace = Theme.Body, TextSize = 26, TextColor3 = Theme.Dim, Position = UDim2.fromOffset(0, 168), Size = UDim2.fromOffset(1920, 32), Parent = ui })
local title = txt({ TextSize = 64, Position = UDim2.fromOffset(0, 198), Size = UDim2.fromOffset(1920, 76), Parent = ui })
local rule = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(960, 278), Size = UDim2.fromOffset(120, 5), BorderSizePixel = 0, BackgroundColor3 = Theme.Khaki, Parent = ui })
local costText = txt({ TextSize = 30, TextColor3 = Theme.Money, Position = UDim2.fromOffset(0, 292), Size = UDim2.fromOffset(1920, 36), Parent = ui })
local cancelB = W.button({ Text = "CANCEL", TextSize = 28, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(240, 60), Position = UDim2.fromOffset(960, 905), Parent = ui })
local timeBar = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(960, 980), Size = UDim2.fromOffset(240, 4), BorderSizePixel = 0, BackgroundColor3 = Theme.Khaki, Parent = ui })
local hint = txt({ FontFace = Theme.Body, TextSize = 22, TextColor3 = Theme.Dim, Position = UDim2.fromOffset(0, 860), Size = UDim2.fromOffset(1920, 28), Parent = ui })

local cards = {}
local function makeCard(i)
	local holder = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(CARD.X, CARD.Y), BackgroundTransparency = 1, Parent = ui })
	local button = new("TextButton", {
		Text = "", AutoButtonColor = false, Selectable = true, ClipsDescendants = true,
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, Parent = holder,
	})
	new("UICorner", { CornerRadius = UDim.new(0, 6), Parent = button })
	local c = {
		holder = holder,
		button = button,
		scale = new("UIScale", { Parent = holder }),
		stroke = new("UIStroke", { Thickness = 2, Transparency = 0.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = button }),
		-- the element's deep colour washing up from the bottom, and a lit band across the top
		wash = new("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, Parent = button }, {
			new("UIGradient", { Rotation = -90, Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.6, 0.55), NumberSequenceKeypoint.new(1, 1),
			}) }),
		}),
		band = new("Frame", { Size = UDim2.new(1, 0, 0, 6), BorderSizePixel = 0, Parent = button }),
		number = txt({ TextSize = 22, TextColor3 = Theme.Dim, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(18, 16), Size = UDim2.fromOffset(60, 26), Parent = button }),
		badge = txt({ FontFace = Theme.Body, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(CARD.X - 218, 18), Size = UDim2.fromOffset(200, 22), Parent = button }),
		glow = new("ImageLabel", { BackgroundTransparency = 1, ImageTransparency = 0.5, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CARD.X / 2, 150), Size = UDim2.fromOffset(300, 300), ScaleType = Enum.ScaleType.Fit, Parent = button }),
		icon = new("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CARD.X / 2, 150), Size = UDim2.fromOffset(150, 150), ScaleType = Enum.ScaleType.Fit, Parent = button }),
		plus = txt({ TextSize = 80, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(CARD.X / 2 + 70, 205), Size = UDim2.fromOffset(80, 60), Parent = button }),
		name = txt({ TextSize = 44, TextWrapped = true, Position = UDim2.fromOffset(16, 254), Size = UDim2.fromOffset(CARD.X - 32, 100), Parent = button }),
		desc = txt({ FontFace = Theme.Body, TextSize = 25, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(26, 352), Size = UDim2.fromOffset(CARD.X - 52, 80), Parent = button }),
		proto = txt({ FontFace = Theme.Body, TextSize = 17, TextColor3 = Theme.Dim, Position = UDim2.fromOffset(0, CARD.Y - 34), Size = UDim2.fromOffset(CARD.X, 22), Parent = button }),
		flash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 5, Parent = button }),
	}
	cards[i] = c
	return c
end
for i = 1, 4 do
	makeCard(i)
end

local open -- { tier, options = { {id, name, desc, color, deep, icon} }, picked, t0 }

local function look(c, hot)
	if not c.option then
		return
	end
	local info = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(c.scale, info, { Scale = hot and 1.05 or 1 }):Play()
	TweenService:Create(c.stroke, info, { Transparency = hot and 0 or 0.5, Thickness = hot and 3 or 2 }):Play()
	TweenService:Create(c.glow, info, { ImageTransparency = hot and 0.1 or 0.5, Size = hot and UDim2.fromOffset(340, 340) or UDim2.fromOffset(300, 300) }):Play()
	TweenService:Create(c.wash, info, { BackgroundTransparency = hot and 0 or 0.25 }):Play()
end

local function close()
	if not open then
		return
	end
	open = nil
	player:SetAttribute("Choosing", false)
	local t = TweenService:Create(shade, Theme.Fade, { BackgroundTransparency = 1 })
	t:Play()
	for _, c in cards do
		TweenService:Create(c.scale, TweenInfo.new(0.2), { Scale = 0.9 }):Play()
	end
	task.delay(0.22, function()
		if not open then
			gui.Enabled = false
		end
	end)
end

local function burst(c, color)
	local centre = c.holder.AbsolutePosition + c.holder.AbsoluteSize / 2 - gui.AbsolutePosition
	for _ = 1, 22 do
		local size = math.random(6, 14)
		local bit = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(centre.X, centre.Y),
			Size = UDim2.fromOffset(size, size), Rotation = math.random(0, 90),
			BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = 6, Parent = gui,
		})
		local a = math.random() * math.pi * 2
		local d = 160 + math.random() * 220
		local t = TweenService:Create(bit, TweenInfo.new(0.6 + math.random() * 0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(centre.X + math.cos(a) * d, centre.Y + math.sin(a) * d),
			Rotation = bit.Rotation + math.random(-180, 180), BackgroundTransparency = 1,
		})
		t:Play()
		t.Completed:Once(function()
			bit:Destroy()
		end)
	end
end

local function pick(i)
	local c = cards[i]
	if not open or open.picked or not c.option or not c.holder.Visible then
		return
	end
	open.picked = i
	Net.fire("VaultCell", { kind = "Pick", id = c.option.id })
	Sfx.play("CardPick")
	Sfx.play("RevealEpic")
	c.flash.BackgroundTransparency = 0.1
	TweenService:Create(c.flash, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
	burst(c, c.option.color)
	for j, other in cards do
		if j ~= i then
			TweenService:Create(other.button, Theme.Fade, { BackgroundTransparency = 0.6 }):Play()
			TweenService:Create(other.scale, Theme.Fade, { Scale = 0.94 }):Play()
		end
	end
	look(c, true)
	task.delay(0.75, close)
end

local function cancel()
	if open and not open.picked then
		Net.fire("VaultCell", { kind = "Cancel" })
		Sfx.play("MenuClick")
		close()
	end
end

for i, c in cards do
	c.button.MouseEnter:Connect(function()
		if open and not open.picked then
			Sfx.play("CardHover")
			look(c, true)
		end
	end)
	c.button.MouseLeave:Connect(function()
		if open and not open.picked then
			look(c, false)
		end
	end)
	c.button.SelectionGained:Connect(function()
		if open and not open.picked then
			look(c, true)
		end
	end)
	c.button.SelectionLost:Connect(function()
		if open and not open.picked then
			look(c, false)
		end
	end)
	c.button.Activated:Connect(function()
		pick(i)
	end)
end
cancelB.Activated:Connect(cancel)

local KEYS = { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4 }
UserInputService.InputBegan:Connect(function(input)
	if not open or open.picked then
		return
	end
	if KEYS[input.KeyCode] then
		pick(KEYS[input.KeyCode])
	elseif input.KeyCode == Enum.KeyCode.Backspace or input.KeyCode == Enum.KeyCode.ButtonB then
		cancel()
	end
end)

local function options(tier: number, element: string?, gun: string?)
	local list = {}
	local blade = KnifeSlot.isBlade(gun) and Config.MeleeCards or {} -- a melee's own wording
	if tier == 1 then
		for _, key in Config.Order do
			local e = Config.Elements[key]
			table.insert(list, { id = key, name = e.Name, desc = blade[key] and blade[key].Desc or e.Tag, color = e.Color, deep = e.Deep, icon = e.Icon, glow = e.Glow })
		end
	else
		local e = element and Config.Elements[element]
		for _, perk in (e and Config.Perks[element][tier]) or {} do
			local b = blade[perk.Id] or {}
			table.insert(list, { id = perk.Id, name = b.Name or perk.Name, desc = b.Desc or perk.Desc, color = e.Color, deep = e.Deep, icon = e.Icon, glow = e.Glow, plus = true })
		end
	end
	return list
end

function VaultCards.show(data)
	local tier = tonumber(data.tier) or 1
	local list = options(tier, data.element, data.gun)
	if #list == 0 then
		return
	end
	open = { tier = tier, t0 = os.clock() }
	local e = data.element and Config.Elements[data.element]
	kicker.Text = ("VAULT CELL · %s · UPGRADE %s OF 3"):format(tostring(data.gun or ""):upper(), ROMAN[tier] or tostring(tier))
	title.Text = tier == 1 and "CHOOSE AN ELEMENT" or ("%s PATH · CHOOSE AN ADDITION"):format(e and e.Name or "")
	rule.BackgroundColor3 = e and e.Color or Theme.Khaki
	costText.Text = ("COST %d"):format(tonumber(data.cost) or 0)
	hint.Text = ("PRESS 1-%d OR CLICK A CARD"):format(#list)
	local width = #list * CARD.X + (#list - 1) * GAP
	for i, c in cards do
		local o = list[i]
		c.option = o
		c.holder.Visible = o ~= nil
		if not o then
			continue
		end
		c.holder.Position = UDim2.fromOffset(960 - width / 2 + CARD.X / 2 + (i - 1) * (CARD.X + GAP), 360)
		c.button.BackgroundTransparency = 0
		c.wash.BackgroundColor3 = o.deep
		c.wash.BackgroundTransparency = 0.25
		c.band.BackgroundColor3 = o.color
		c.stroke.Color = o.color
		c.icon.Image, c.glow.Image = o.icon, o.glow or o.icon
		c.icon.ImageColor3, c.glow.ImageColor3 = o.color, o.color
		c.plus.Text = o.plus and "+" or ""
		c.plus.TextColor3 = o.color
		c.number.Text = tostring(i)
		c.badge.Text = o.plus and (ROMAN[tier] .. " · " .. (e and e.Name or "")) or "ELEMENT"
		c.badge.TextColor3 = o.color
		c.name.Text = o.name
		c.name.TextColor3 = o.color
		c.desc.Text = o.desc
		c.desc.TextColor3 = Theme.Text
		-- (user 2026-12-08: "every pack a punch will upgrade base stats"; tier III went live 2026-12-09, PROTOTYPE gone)
		c.proto.Text = "+ BASE STATS BOOSTED"
		c.proto.TextColor3 = o.color
		c.glow.ImageTransparency, c.glow.Size = 0.5, UDim2.fromOffset(300, 300)
		c.stroke.Transparency, c.stroke.Thickness = 0.5, 2
		-- pop in one after another
		c.scale.Scale = 0.6
		c.holder.Position += UDim2.fromOffset(0, 60)
		local home = c.holder.Position - UDim2.fromOffset(0, 60)
		task.delay(0.06 * (i - 1), function()
			TweenService:Create(c.scale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			TweenService:Create(c.holder, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = home }):Play()
		end)
	end
	shade.BackgroundTransparency = 1
	TweenService:Create(shade, Theme.Fade, { BackgroundTransparency = 0.45 }):Play()
	gui.Enabled = true
	player:SetAttribute("Choosing", true)
	Sfx.play("CamWhoosh")
	-- the time left to choose
	local mine = open
	task.spawn(function()
		while open == mine do
			local left = 1 - (os.clock() - mine.t0) / Config.ChooseTime
			timeBar.Size = UDim2.fromOffset(240 * math.max(left, 0), 4)
			if left <= 0 then
				close()
				break
			end
			task.wait()
		end
	end)
end

function VaultCards.start()
	Net.on("VaultCell", function(data)
		if type(data) ~= "table" then
			return
		end
		if data.kind == "Choose" then
			VaultCards.show(data)
		elseif data.kind == "Close" then
			close()
		end
	end)
	-- going down or into a menu closes it (the server cancels the use itself)
	for _, attr in { "InMenu", "CamOverride" } do
		player:GetAttributeChangedSignal(attr):Connect(function()
			if player:GetAttribute(attr) then
				close()
			end
		end)
	end
end

return VaultCards
