-- Carried items on the HUD, every map (server Services/Pickups): bottom right, over the weapon card, only while you hold
-- something. ADRENALINE xN [G] (KeySyringe uses one: Items remote "use") with a draining bar while it runs, and
-- DEFIB (spent on its own when you go down). The Items remote's "file" opens UI/PatientFile; "got" / "full" toast.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Cfg = require(ReplicatedStorage.Shared.Config.Items)
local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local gui = require(script.Parent.Hud)
local Notice = require(script.Parent.Notice)
local PatientFile = require(script.Parent.PatientFile)
local Settings = require(script.Parent.Parent.Settings)
local Net = require(script.Parent.Parent.Net)
local Sfx = require(script.Parent.Parent.FX.Sfx)

local player = Players.LocalPlayer

local AMBER = Color3.fromRGB(235, 120, 40)
local DEFIB = Color3.fromRGB(205, 182, 60)

local ItemSlots = {}

local col = new("Frame", {
	Name = "Items",
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.fromScale(0.97, 0.78),
	Size = UDim2.fromOffset(260, 110),
	BackgroundTransparency = 1,
	Parent = gui,
}, {
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})
fit(col)

local function chip(order: number, colour: Color3)
	local f = new("Frame", {
		Size = UDim2.fromOffset(240, 40),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		LayoutOrder = order,
		Visible = false,
		Parent = col,
	})
	new("Frame", { Size = UDim2.new(0, 5, 1, 0), BackgroundColor3 = colour, BorderSizePixel = 0, Parent = f })
	local label = new("TextLabel", {
		FontFace = Theme.Font,
		TextSize = 20,
		TextColor3 = Theme.Text,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(16, 0),
		Size = UDim2.new(1, -24, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = f,
	})
	local bar = new("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 5, 1, 0),
		Size = UDim2.new(0, 0, 0, 3),
		BackgroundColor3 = colour,
		BorderSizePixel = 0,
		Parent = f,
	})
	return f, label, bar
end

local synFrame, synLabel, synBar = chip(1, AMBER)
local defFrame, defLabel = chip(2, DEFIB)

local function refresh()
	local n = player:GetAttribute("Syringes") or 0
	local running = (player:GetAttribute("AdrenalineUntil") or 0) > workspace:GetServerTimeNow()
	synFrame.Visible = n > 0 or running
	synLabel.Text = ("ADRENALINE  x%d   [%s]"):format(n, Settings.key("KeySyringe").Name)
	defFrame.Visible = player:GetAttribute("Defib") == true
	defLabel.Text = "DEFIBRILLATOR   SELF-REVIVE"
end

local function onItems(what, a, b, c, d)
	if what == "file" and type(a) == "number" then
		PatientFile.show(a, b == true, tonumber(c) or 0, tonumber(d) or 0)
	elseif what == "got" then
		Sfx.play("PickupDing")
		Notice.toast(if a == "Defib" then "DEFIBRILLATOR: YOU GET BACK UP ONCE" else ("ADRENALINE SYRINGE  [%s] TO USE"):format(Settings.key("KeySyringe").Name), false)
	elseif what == "full" then
		Notice.toast(if a == "Defib" then "YOU ALREADY CARRY A DEFIBRILLATOR" else ("YOU CAN CARRY %d SYRINGES"):format(Cfg.Syringe.Carry), true)
	end
end

function ItemSlots.start()
	PatientFile.start()
	Net.on("Items", onItems)
	for _, attr in { "Syringes", "Defib", "AdrenalineUntil" } do
		player:GetAttributeChangedSignal(attr):Connect(refresh)
	end
	refresh()
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or input.KeyCode ~= Settings.key("KeySyringe") or player:GetAttribute("InMenu") then
			return
		end
		if (player:GetAttribute("Syringes") or 0) > 0 and not player:GetAttribute("Downed") then
			Net.fire("Items", "use", "Syringe")
		end
	end)
	RunService.Heartbeat:Connect(function()
		local left = (player:GetAttribute("AdrenalineUntil") or 0) - workspace:GetServerTimeNow()
		if left > 0 then
			synBar.Size = UDim2.new(math.clamp(left / Cfg.Syringe.Time, 0, 1), -5, 0, 3)
		elseif synBar.Size.X.Scale > 0 then
			synBar.Size = UDim2.new(0, 0, 0, 3)
			refresh()
		end
	end)
end

return ItemSlots
