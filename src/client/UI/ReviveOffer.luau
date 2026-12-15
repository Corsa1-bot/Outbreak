-- The paid REVIVE offer (user 2026-12-14; Services/Revive, Config/Revive). Over the death screen (spectating) or the
-- downed screen when the whole team is down: a big gold slanted REVIVE · R$ N button (the shop's buy button look:
-- stripes + a glint every few seconds), the revives left, and while the game over is held (workspace attr ReviveHold
-- = server time it ends) a countdown ring with "REVIVE TO CONTINUE". Player attrs: ReviveOffer (the price; nil = no
-- offer), Revives (used this match).
-- Click or B -> Revive:FireServer("buy"): the server opens Roblox's purchase dialog; its reply comes back on the same
-- remote as a toast. SKIP (user 2026-12-14) -> Revive:FireServer("skip"): the offer goes for this life (attr
-- ReviveSkipped); when every fallen player in the held game over skipped, the game over comes at once.
-- Co-op: never while merely downed (teammates revive free), only once you bled out; held game over = everyone down.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config.Revive)
local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local Kit = require(script.Parent.CardKit)
local Slant = require(script.Parent.Slant)
local Notice = require(script.Parent.Notice)
local W = require(script.Parent.Widgets)
local Net = require(script.Parent.Parent.Net)

local player = Players.LocalPlayer
local KEY = Enum.KeyCode.B
local LEFT = Enum.TextXAlignment.Left
local W_ALL, H_ALL = 720, 236
local TICKS = 24

local gui = new("ScreenGui", {
	Name = "ReviveOffer",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 31, -- over the death screen (30) and the downed screen (7)
	Enabled = false,
	ScreenInsets = Enum.ScreenInsets.None,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

local group = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.63), -- under the death info, over the downed panel
	Size = UDim2.fromOffset(W_ALL, H_ALL),
	BackgroundTransparency = 1,
	Parent = gui,
})
fit(group)
local pop = new("UIScale", { Parent = group })

new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Theme.Ink,
	BackgroundTransparency = 0.2,
	BorderSizePixel = 0,
	Parent = group,
}, {
	new("UIStroke", { Color = Kit.GOLD, Thickness = 1.5, Transparency = 0.45 }),
	new("Frame", { Size = UDim2.new(0, 5, 1, 0), BackgroundColor3 = Kit.GOLD, BorderSizePixel = 0 }), -- gold edge
})
-- frees the mouse (first person / spectate hold it) while there is a button to press
local modal = new("TextButton", { Text = "", Modal = true, BackgroundTransparency = 1, Size = UDim2.fromOffset(1, 1), Visible = false, Parent = group })

-- countdown ring (held game over only): TICKS gold ticks round the seconds, going dark as time runs out
local ring = new("Frame", { Position = UDim2.fromOffset(28, 34), Size = UDim2.fromOffset(168, 168), BackgroundTransparency = 1, Parent = group })
local ticks = {}
for i = 1, TICKS do
	local a = (i - 1) / TICKS * math.pi * 2
	ticks[i] = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, math.sin(a) * 72, 0.5, -math.cos(a) * 72),
		Size = UDim2.fromOffset(6, 18),
		Rotation = math.deg(a),
		BackgroundColor3 = Kit.GOLD,
		BorderSizePixel = 0,
		Parent = ring,
	})
end
local secs = Kit.txt({ TextSize = 64, TextColor3 = Theme.Text, Position = UDim2.fromOffset(0, 40), Size = UDim2.fromOffset(168, 66), Parent = ring })
Kit.txt({ Text = "SECONDS", FontFace = Theme.Body, TextSize = 15, TextColor3 = Theme.Dim, Position = UDim2.fromOffset(0, 104), Size = UDim2.fromOffset(168, 20), Parent = ring })

-- the text + button block (slides left of centre when the ring shows)
local block = new("Frame", { Size = UDim2.fromOffset(490, H_ALL), BackgroundTransparency = 1, Parent = group })
local title = Kit.shadowed({ TextSize = 44, TextXAlignment = LEFT, Position = UDim2.fromOffset(0, 14), Size = UDim2.fromOffset(470, 50), Parent = block })
local sub = Kit.txt({ FontFace = Theme.Body, TextSize = 20, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(2, 64), Size = UDim2.fromOffset(470, 26), Parent = block })
local btn, content, _, gleam = Slant.button({
	Name = "Revive",
	Position = UDim2.fromOffset(0, 102),
	Size = UDim2.fromOffset(350, 86),
	Color = Kit.GOLD,
	Color2 = Kit.GOLD2,
	Slant = 26,
	Stripes = 3,
	Shimmer = true,
	ZIndex = 2,
	Parent = block,
})
local label = Kit.txt({ TextSize = 40, Size = UDim2.fromScale(1, 1), ZIndex = 4, Parent = content })
new("UIStroke", { Color = Theme.Ink, Transparency = 0.5, Thickness = 1.5, Parent = label })
-- SKIP: the plain outline button beside it (house W.button)
local skipBtn = W.button({ Text = "SKIP", TextSize = 28, Position = UDim2.fromOffset(364, 112), Size = UDim2.fromOffset(116, 66), Parent = block })
local foot = Kit.txt({ FontFace = Theme.Body, TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(2, 198), Size = UDim2.fromOffset(470, 24), Parent = block })

local refresh -- (below)
local skippedAt = -10 -- pressed SKIP: hidden at once (the server's ReviveSkipped follows)
local asked = 0
local function ask()
	if not gui.Enabled or not btn.Visible or os.clock() - asked < 1.2 then
		return
	end
	asked = os.clock()
	label.Text = "..."
	Net.fire("Revive", "buy")
end
btn.Activated:Connect(ask)
skipBtn.Activated:Connect(function()
	if gui.Enabled and btn.Visible then
		skippedAt = os.clock()
		Net.fire("Revive", "skip")
		refresh()
	end
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == KEY then
		ask()
	end
end)
Net.on("Revive", function(data)
	if type(data) == "table" and type(data.text) == "string" then
		Notice.toast(data.text, not data.ok)
	end
	asked = 0
end)

local function keyText()
	local k = UserInputService:GetStringForKeyCode(KEY)
	return if k ~= "" then k else KEY.Name
end

local conn
local shown = false
refresh = function()
	local offer = player:GetAttribute("ReviveOffer")
	local hold = workspace:GetAttribute("ReviveHold")
	local held = type(hold) == "number" and hold > workspace:GetServerTimeNow()
	local inRun = workspace:GetAttribute("GameState") == "Playing" and not player:GetAttribute("RunEnded") and not player:GetAttribute("InMenu")
	-- (hidden the moment SKIP is pressed; the server's attr takes over within 0.2 s)
	local skipping = player:GetAttribute("ReviveSkipped") == true or os.clock() - skippedAt < 1.5
	local on = inRun and not skipping and (type(offer) == "number" or held)
	-- the mouse is free while there is a button to press (Camera/FirstPerson)
	player:SetAttribute("InRevive", on and type(offer) == "number" or nil)
	if not on then
		if shown then
			shown = false
			gui.Enabled = false
			if conn then
				conn:Disconnect()
				conn = nil
			end
		end
		return
	end
	local canBuy = type(offer) == "number"
	local left = Config.Max - (player:GetAttribute("Revives") or 0)
	ring.Visible = held
	block.Position = UDim2.fromOffset(if held then 214 else (W_ALL - 450) / 2, 0)
	title.Text = if held then "REVIVE TO CONTINUE" elseif canBuy then "GET BACK IN" else ""
	if not canBuy then
		title.Text = "TEAM DOWN"
		sub.Text = "Only a teammate's revive can keep the run going."
	else
		sub.Text = "On your feet now: full health, every gun refilled."
	end
	btn.Visible, modal.Visible, skipBtn.Visible = canBuy, canBuy, canBuy
	if canBuy and (label.Text ~= "..." or os.clock() - asked > 3) then
		label.Text = ("REVIVE · R$ %d"):format(offer)
	end
	foot.Text = if canBuy then ("[%s] OR CLICK   ·   %d OF %d REVIVES LEFT THIS MATCH"):format(keyText(), left, Config.Max) else ""
	if not shown then
		shown = true
		gui.Enabled = true
		pop.Scale = 0.85
		TweenService:Create(pop, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		conn = RunService.Heartbeat:Connect(function()
			local h = workspace:GetAttribute("ReviveHold")
			if type(h) == "number" then
				local t = math.max(h - workspace:GetServerTimeNow(), 0)
				secs.Text = tostring(math.ceil(t))
				local lit = math.ceil(t / Config.HoldTime * TICKS)
				for i, f in ticks do
					f.BackgroundColor3 = if i <= lit then (if t < 4 then Theme.Red else Kit.GOLD) else Kit.GREY2
				end
			end
			-- the buy button's glint every few seconds (UI/SkinShop's idle shimmer)
			local u = (os.clock() % 3) / 0.8
			gleam.Offset = Vector2.new(if u <= 1 then -1.5 + 3 * u else -1.5, 0)
		end)
	end
end

for _, a in { "ReviveOffer", "Revives", "ReviveSkipped", "RunEnded", "InMenu" } do
	player:GetAttributeChangedSignal(a):Connect(refresh)
end
for _, a in { "ReviveHold", "GameState" } do
	workspace:GetAttributeChangedSignal(a):Connect(refresh)
end
-- (the hold's end is a time, not a change: re-check once a second)
task.spawn(function()
	while true do
		task.wait(0.5)
		refresh()
	end
end)
refresh()

return gui
