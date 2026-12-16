-- Bottom-right: weapon name + level, icon, MAG / RESERVE, LOW warning, slot strip (gun slots 1-2 from
-- player attrs Slot1/Slot2, 3 knife).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local icon = require(script.Parent.WeaponIcon)
local KnifeSlot = require(game:GetService("ReplicatedStorage").Shared.Modules.KnifeSlot)
local Weapons = require(game:GetService("ReplicatedStorage").Shared.Config.Weapons)
local VaultCell = require(game:GetService("ReplicatedStorage").Shared.Config.VaultCell)
local gui = require(script.Parent.Hud)

local player = Players.LocalPlayer
local SLOTS = { { n = 1, x = 0 }, { n = 2, x = 128 }, { n = 3, weapon = "Knife", x = 214 } }

local box = new("Frame", {
	Name = "Weapon",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.fromScale(0.97, 0.955),
	Size = UDim2.fromOffset(360, 170),
	BackgroundTransparency = 1,
	Parent = gui,
})
fit(box)

-- a phone: the bottom-right corner is the jump button + the touch FIRE cluster, so the card goes top-right
local Device = require(script.Parent.Device)
local function place()
	if Device.touch() then
		box.AnchorPoint, box.Position = Vector2.new(1, 0), UDim2.fromScale(0.97, 0.03)
	else
		box.AnchorPoint, box.Position = Vector2.new(1, 1), UDim2.fromScale(0.97, 0.955)
	end
end
Device.changed(place)
place()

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

local title = new("TextLabel", {
	FontFace = Theme.Font,
	TextSize = 18,
	TextColor3 = Theme.Text,
	TextXAlignment = Enum.TextXAlignment.Left,
	RichText = true,
	BackgroundTransparency = 1,
	Size = UDim2.fromOffset(260, 20),
	Parent = box,
}, { new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.35 }) })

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
	-- transparent from the start: an empty slot never gets an icon and showed as a grey box
	local vp = new("ViewportFrame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(28, 0), Size = UDim2.fromOffset(72, 32), Parent = frame })
	slots[s.n] = { n = s.n, weapon = s.weapon, fixed = s.weapon, number = number, underline = underline, vp = vp }
end

local current

-- same as Combat.magSize: level share + the pistol-sized MagAdd upgrade scaled to the gun
local function magSize(name)
	local cfg = Weapons[name]
	local level = Weapons.Levels[player:GetAttribute("Level_" .. name) or 1] or Weapons.Levels[1]
	return math.floor(cfg.Mag * (level.Mag or 1)) + math.floor((player:GetAttribute("MagAdd") or 0) * cfg.Mag / Weapons.Pistol.Mag + 0.5)
end

-- what the slot-3 knife really is (StartKnife: Knife / Karambit / Hawk)
local function shown(name)
	return name == "Knife" and KnifeSlot.key(player) or name
end

local function refreshTitle()
	local cfg = Weapons[shown(current)]
	local name = type(cfg) == "table" and cfg.Name or tostring(current)
	-- the Vault Cell tier rides the name in its element's colour: "PATRIOT II" (user 2026-12-08)
	local tier = player:GetAttribute("Cell_" .. tostring(shown(current)))
	local el = VaultCell.Elements[player:GetAttribute("Element_" .. tostring(shown(current))) or ""]
	local numeral = type(tier) == "number" and ({ "I", "II", "III" })[tier]
	local tag = ""
	if numeral then
		tag = ('  <font color="#%s">%s</font>'):format(el and el.Color:ToHex() or "C4BA98", numeral)
	end
	title.Text = name:upper() .. tag
end

local function refreshAmmo()
	local cfg = Weapons[current]
	local gun = type(cfg) == "table" and cfg.Mag ~= nil
	local fuel = type(cfg) == "table" and cfg.Fuel ~= nil -- the Ripsaw's tank, as a percentage
	ammo.Visible = gun or fuel
	if fuel then
		local f = math.floor(player:GetAttribute("Fuel_" .. current) or 0)
		mag.Text = tostring(f)
		reserve.Text = "% FUEL"
		low.Visible = f <= 25
		mag.TextColor3 = f == 0 and Theme.Red or Theme.Text
		return
	end
	if not gun then
		low.Visible = false
		return
	end
	local m = player:GetAttribute("Mag") or cfg.Mag
	mag.Text = tostring(m)
	reserve.Text = "/ " .. (player:GetAttribute("Reserve") or cfg.Reserve)
	low.Visible = m <= math.ceil(magSize(current) * 0.25)
	mag.TextColor3 = m == 0 and Theme.Red or Theme.Text
end

local function paintSlots()
	-- while downed it's pistol only: the knife slot reads locked; a gun inside the Vault Cell reads locked too
	local downed = player:GetAttribute("Downed") == true
	local vault = player:GetAttribute("InVault")
	for _, s in slots do
		local on = s.weapon == current
		local locked = (downed and s.weapon == "Knife") or (vault ~= nil and s.weapon ~= nil and shown(s.weapon) == vault)
		s.number.TextColor3 = locked and Theme.Red or on and Theme.Khaki or Theme.Dim
		s.underline.Visible = on
		s.vp.ImageTransparency = locked and 0.9 or on and 0 or 0.55
	end
end

local function refreshSlots()
	for _, s in slots do
		local name = s.fixed or player:GetAttribute("Slot" .. s.n)
		name = name ~= "" and name or nil
		if name ~= s.weapon or not s.drawn or (name and shown(name) ~= s.drawnAs) then
			s.weapon, s.drawn, s.drawnAs = name, true, name and shown(name)
			if name then
				icon(s.vp, shown(name))
			else
				s.vp:ClearAllChildren()
			end
		end
	end
	paintSlots()
end

local function refreshWeapon()
	local name = player:GetAttribute("Weapon") or Weapons.Start
	if name == current or not Weapons[name] then
		return
	end
	current = name
	icon(view, shown(name))
	refreshTitle()
	paintSlots()
	refreshAmmo()
end
for _, attr in { "Slot1", "Slot2" } do
	player:GetAttributeChangedSignal(attr):Connect(refreshSlots)
end
player:GetAttributeChangedSignal("StartKnife"):Connect(function()
	refreshSlots()
	if current == "Knife" then
		icon(view, shown(current))
		refreshTitle()
	end
end)
player.AttributeChanged:Connect(function(attr)
	if attr == "Fuel_" .. tostring(current) then
		refreshAmmo()
	end
	if attr:sub(1, 5) == "Cell_" or attr:sub(1, 8) == "Element_" then
		refreshTitle()
		refreshAmmo()
		if attr == "Cell_" .. tostring(shown(current)) and (player:GetAttribute(attr) or 0) >= 1 then
			-- a new Vault Cell tier: the name pops
			title.TextSize = 30
			TweenService:Create(title, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { TextSize = 18 }):Play()
		end
	end
end)
refreshSlots()
player:GetAttributeChangedSignal("Downed"):Connect(paintSlots)
player:GetAttributeChangedSignal("InVault"):Connect(paintSlots)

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
