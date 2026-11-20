-- Bottom-right: weapon icon, MAG / RESERVE, LOW warning, slot strip (1 pistol, 2 empty, 3 knife).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local icon = require(script.Parent.WeaponIcon)
local Weapons = require(game:GetService("ReplicatedStorage").Shared.Config.Weapons)
local gui = require(script.Parent.Hud)

local player = Players.LocalPlayer
local SLOTS = { { n = 1, weapon = "Pistol", x = 0 }, { n = 2, x = 128 }, { n = 3, weapon = "Knife", x = 214 } }

local box = new("Frame", {
	Name = "Weapon",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.fromScale(0.97, 0.955),
	Size = UDim2.fromOffset(360, 170),
	BackgroundTransparency = 1,
	Parent = gui,
})
fit(box)

local low = new("TextLabel", {
	Text = "LOW",
	FontFace = Theme.Font,
	TextSize = 16,
	TextColor3 = Theme.Text,
	TextXAlignment = Enum.TextXAlignment.Right,
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromScale(1, 0),
	Size = UDim2.fromOffset(80, 20),
	Visible = false,
	Parent = box,
})

local view = new("ViewportFrame", { Position = UDim2.fromOffset(0, 22), Size = UDim2.fromOffset(170, 90), Parent = box })

local ammo = new("Frame", {
	Position = UDim2.fromOffset(186, 22),
	Size = UDim2.fromOffset(174, 86),
	BackgroundTransparency = 1,
	Parent = box,
}, {
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})
local function word(order, size, color, pad)
	return new("TextLabel", {
		LayoutOrder = order,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, size),
		FontFace = order == 1 and Theme.Font or Theme.Body,
		TextSize = size,
		TextColor3 = color,
		TextYAlignment = Enum.TextYAlignment.Bottom,
		BackgroundTransparency = 1,
		Parent = ammo,
	}, { new("UIPadding", { PaddingBottom = UDim.new(0, pad) }) })
end
local mag = word(1, 68, Theme.Text, 0)
local reserve = word(2, 26, Theme.Dim, 10)

local slots = {}
for _, s in SLOTS do
	local frame = new("Frame", {
		Position = UDim2.fromOffset(s.x, 132),
		Size = UDim2.fromOffset(110, 34),
		BackgroundTransparency = 1,
		Parent = box,
	})
	local number = new("TextLabel", {
		Text = tostring(s.n),
		FontFace = Theme.Font,
		TextSize = 18,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(22, 28),
		Parent = frame,
	})
	local underline = new("Frame", {
		Position = UDim2.fromOffset(2, 30),
		Size = UDim2.fromOffset(18, 3),
		BackgroundColor3 = Theme.Khaki,
		BorderSizePixel = 0,
		Parent = frame,
	})
	local vp
	if s.weapon then
		vp = new("ViewportFrame", { Position = UDim2.fromOffset(28, 0), Size = UDim2.fromOffset(72, 32), Parent = frame })
		icon(vp, s.weapon)
	end
	slots[s.n] = { weapon = s.weapon, number = number, underline = underline, vp = vp }
end

local current

local function refreshAmmo()
	local cfg = Weapons[current]
	local gun = cfg and cfg.Mag ~= nil
	ammo.Visible = gun
	if not gun then
		low.Visible = false
		return
	end
	local m = player:GetAttribute("Mag") or cfg.Mag
	mag.Text = tostring(m)
	reserve.Text = "/ " .. (player:GetAttribute("Reserve") or cfg.Reserve)
	low.Visible = m <= math.ceil(cfg.Mag * 0.25)
	mag.TextColor3 = m == 0 and Theme.Red or Theme.Text
end

local function paintSlots()
	-- while downed it's pistol only: the knife slot reads locked
	local downed = player:GetAttribute("Downed") == true
	for _, s in slots do
		local on = s.weapon == current
		local locked = downed and s.weapon == "Knife"
		s.number.TextColor3 = locked and Theme.Red or on and Theme.Khaki or Theme.Dim
		s.underline.Visible = on
		if s.vp then
			s.vp.ImageTransparency = locked and 0.9 or on and 0 or 0.55
		end
	end
end

local function refreshWeapon()
	local name = player:GetAttribute("Weapon") or "Pistol"
	if name == current then
		return
	end
	current = name
	icon(view, name)
	paintSlots()
	refreshAmmo()
end
player:GetAttributeChangedSignal("Downed"):Connect(paintSlots)

player:GetAttributeChangedSignal("Weapon"):Connect(refreshWeapon)
player:GetAttributeChangedSignal("Mag"):Connect(refreshAmmo)
player:GetAttributeChangedSignal("Reserve"):Connect(refreshAmmo)
refreshWeapon()

RunService.Heartbeat:Connect(function()
	if low.Visible then
		low.TextTransparency = 0.5 - 0.5 * math.cos(os.clock() * 7)
	end
end)

return box
