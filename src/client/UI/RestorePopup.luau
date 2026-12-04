-- RESTORE LOADOUT offer (user 2026-12-04): after you died and a round brought you back, the guns you lost can come
-- back for 25 Robux. Services/Restore sets player attrs RestoreOffer (server time the offer ends) + RestoreGuns
-- ("A, B"); this card sits low in the middle with a draining bar. B (or a click / tap on the price) asks the server
-- (Market action "restore"), which opens Roblox's purchase dialog; the reply comes back on the Market remote.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local MarketConfig = require(ReplicatedStorage.Shared.Config.Market)
local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local W = require(script.Parent.Widgets)
local Notice = require(script.Parent.Notice)
local gui = require(script.Parent.Hud)
local Net = require(script.Parent.Parent.Net)

local player = Players.LocalPlayer
local KEY = Enum.KeyCode.B

local group = new("Frame", {
	Name = "RestorePopup",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.fromScale(0.5, 0.8),
	Size = UDim2.fromOffset(560, 150),
	BackgroundTransparency = 1,
	Parent = gui,
})
fit(group)

local card = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0),
	Size = UDim2.fromOffset(560, 150),
	BackgroundColor3 = Theme.Ink,
	BackgroundTransparency = 0.15,
	BorderSizePixel = 0,
	Visible = false,
	Parent = group,
}, {
	new("UIStroke", { Color = Theme.Khaki, Thickness = 1.5, Transparency = 0.3 }),
})
local scale = new("UIScale", { Parent = card })
W.text({ Text = "RESTORE LOADOUT", TextSize = 34, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(22, 12), Size = UDim2.fromOffset(330, 40), Parent = card })
local guns = W.text({
	Text = "",
	FontFace = Theme.Body,
	TextSize = 19,
	TextColor3 = Theme.Dim,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
	Position = UDim2.fromOffset(22, 54),
	Size = UDim2.fromOffset(330, 24),
	Parent = card,
})
W.text({
	Text = "Your guns back, levels kept, full ammo",
	FontFace = Theme.Body,
	TextSize = 17,
	TextColor3 = Theme.Dim,
	TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.fromOffset(22, 80),
	Size = UDim2.fromOffset(330, 22),
	Parent = card,
})
local buy, buyLabel = W.button({
	Text = "",
	Primary = true,
	TextSize = 28,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -20, 0, 22),
	Size = UDim2.fromOffset(170, 74),
	Parent = card,
})
local track = new("Frame", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 0, 1, 0),
	Size = UDim2.new(1, 0, 0, 4),
	BackgroundColor3 = Theme.Text,
	BackgroundTransparency = 0.85,
	BorderSizePixel = 0,
	Parent = card,
})
local bar = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Khaki, BorderSizePixel = 0, Parent = track })

local asked = 0
local function ask()
	if not card.Visible or os.clock() - asked < 1 then
		return
	end
	asked = os.clock()
	Net.fire("Market", "restore")
end
buy.Activated:Connect(ask)

local function keyText()
	local k = UserInputService:GetStringForKeyCode(KEY)
	return (k ~= "" and k or KEY.Name)
end

local conn
local function refresh()
	local untilAt = player:GetAttribute("RestoreOffer")
	local on = type(untilAt) == "number" and untilAt > workspace:GetServerTimeNow()
	if on and not card.Visible then
		guns.Text = tostring(player:GetAttribute("RestoreGuns") or "")
		local cfg = MarketConfig.RestoreLoadout
		buyLabel.Text = ("[%s]  %d R$"):format(keyText(), cfg and cfg.Robux or 25)
		card.Visible = true
		scale.Scale = 0.85
		TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		local total = math.max(untilAt - workspace:GetServerTimeNow(), 0.1)
		if conn then
			conn:Disconnect()
		end
		conn = RunService.Heartbeat:Connect(function()
			local left = (player:GetAttribute("RestoreOffer") or 0) - workspace:GetServerTimeNow()
			bar.Size = UDim2.fromScale(math.clamp(left / total, 0, 1), 1)
			if left <= 0 then
				refresh()
			end
		end)
	elseif not on and card.Visible then
		card.Visible = false
		if conn then
			conn:Disconnect()
			conn = nil
		end
	end
end
player:GetAttributeChangedSignal("RestoreOffer"):Connect(refresh)
player:GetAttributeChangedSignal("RestoreGuns"):Connect(function()
	guns.Text = tostring(player:GetAttribute("RestoreGuns") or "")
end)
refresh()

UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == KEY then
		ask()
	end
end)

-- the server's answer (free in Studio, "isn't on sale yet", restored) as a toast while the card is up or just used
Net.on("Market", function(e)
	if type(e) == "table" and type(e.text) == "string" and os.clock() - asked < 60 and not player:GetAttribute("InMenu") then
		Notice.toast(e.text, not e.ok)
	end
end)

return {}
