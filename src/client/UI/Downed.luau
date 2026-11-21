-- Downed (contract round 4): "YOU'RE DOWN" panel bottom-centre with seconds left + draining bar,
-- red-tinted, drained colour. Crawl speed + low camera come from Combat/Movement; pistol-only
-- from Combat/Loadout. Player attrs: Downed, DownedUntil (server time), BeingRevived.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)

local player = Players.LocalPlayer
local survival = ReplicatedStorage.Shared.Config:FindFirstChild("Survival")
local BLEED_OUT = survival and require(survival).BleedOut or 45

local gui = new("ScreenGui", {
	Name = "Downed",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 7,
	ScreenInsets = Enum.ScreenInsets.None,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Enabled = false,
	Parent = player:WaitForChild("PlayerGui"),
})

local tint = new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Theme.Blood,
	BackgroundTransparency = 0.82,
	BorderSizePixel = 0,
	Parent = gui,
})

local panel = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.fromScale(0.5, 0.9),
	Size = UDim2.fromOffset(560, 132),
	BackgroundColor3 = Theme.Ink,
	BackgroundTransparency = 0.04,
	BorderSizePixel = 0,
	Parent = gui,
}, { new("UIStroke", { Color = Theme.Text, Transparency = 0.9 }) })
fit(panel)

-- red accent strip on the left edge, like the health bar
new("Frame", { Size = UDim2.new(0, 4, 1, 0), BackgroundColor3 = Theme.Red, BorderSizePixel = 0, Parent = panel })

local function text(props)
	props.BackgroundTransparency = 1
	props.FontFace = props.FontFace or Theme.Font
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	return new("TextLabel", props)
end

local title = text({ Text = "YOU'RE DOWN", TextSize = 44, TextColor3 = Theme.Text, Position = UDim2.fromOffset(26, 14), Size = UDim2.fromOffset(380, 50), Parent = panel })
local hint = text({
	Text = "Crawl to cover - a teammate can revive you.",
	FontFace = Theme.Body,
	TextSize = 20,
	TextColor3 = Theme.Dim,
	Position = UDim2.fromOffset(26, 64),
	Size = UDim2.fromOffset(420, 26),
	Parent = panel,
})
local seconds = text({
	TextSize = 56,
	TextColor3 = Theme.Red,
	TextXAlignment = Enum.TextXAlignment.Right,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -24, 0, 12),
	Size = UDim2.fromOffset(120, 60),
	Parent = panel,
})
text({
	Text = "SECONDS",
	FontFace = Theme.Body,
	TextSize = 14,
	TextColor3 = Theme.Dim,
	TextXAlignment = Enum.TextXAlignment.Right,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -24, 0, 70),
	Size = UDim2.fromOffset(120, 18),
	Parent = panel,
})
local track = new("Frame", {
	Position = UDim2.new(0, 26, 1, -22),
	Size = UDim2.new(1, -50, 0, 6),
	BackgroundColor3 = Theme.Text,
	BackgroundTransparency = 0.85,
	BorderSizePixel = 0,
	Parent = panel,
})
local bar = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Red, BorderSizePixel = 0, Parent = track })

local saturation -- the night look's value, restored when you get up

local function colourCorrection()
	return Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
end

local function setDowned(on)
	gui.Enabled = on
	local cc = colourCorrection()
	if cc then
		if on then
			saturation = saturation or cc.Saturation
			TweenService:Create(cc, TweenInfo.new(0.6), { Saturation = -0.7 }):Play()
		elseif saturation then
			TweenService:Create(cc, TweenInfo.new(0.6), { Saturation = saturation }):Play()
			saturation = nil
		end
	end
	-- the revive prompt sits on our own root part: never show or trigger it ourselves
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if on and root then
		for _, d in root:GetDescendants() do
			if d:IsA("ProximityPrompt") then
				d.Enabled = false
			end
		end
	end
	if on then
		panel.Position = UDim2.fromScale(0.5, 1.05)
		TweenService:Create(panel, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.9) }):Play()
	end
end

local function sync()
	local on = player:GetAttribute("Downed") == true and not player:GetAttribute("InMenu")
		and not player:GetAttribute("CamOverride")
	if on ~= gui.Enabled then
		setDowned(on)
	end
end
player:GetAttributeChangedSignal("Downed"):Connect(sync)
player:GetAttributeChangedSignal("InMenu"):Connect(sync)
player:GetAttributeChangedSignal("CamOverride"):Connect(sync)
sync()

RunService.Heartbeat:Connect(function()
	if not gui.Enabled then
		return
	end
	local untilTime = player:GetAttribute("DownedUntil")
	local left = typeof(untilTime) == "number" and math.max(0, untilTime - workspace:GetServerTimeNow()) or 0
	seconds.Text = tostring(math.ceil(left))
	bar.Size = UDim2.fromScale(math.clamp(left / BLEED_OUT, 0, 1), 1)

	local reviving = player:GetAttribute("BeingRevived") == true
	title.Text = reviving and "BEING REVIVED" or "YOU'RE DOWN"
	title.TextColor3 = reviving and Theme.Khaki or Theme.Text
	hint.Text = reviving and "Hold still - a teammate is getting you up." or "Crawl to cover - a teammate can revive you."
	-- pulse the tint with a slow heartbeat
	tint.BackgroundTransparency = 0.8 + 0.06 * math.sin(os.clock() * 4)
end)

return gui
