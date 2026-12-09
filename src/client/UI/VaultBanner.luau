-- Vault Cell news for everyone (Services/VaultCell, remote VaultCell):
--   { kind = "Made", gun, element, tier, by, owner }: a tier III was just made (user 2026-12-07: "message appears on all
--     players screen saying <x> III has been made ... top middle of screen with camera shake"). A banner drops in at the
--     top middle in the element's colour ("FIRE PISTOL III HAS BEEN MADE" / "BY <NAME>"), the camera shakes, a boom.
--   { kind = "Lost", gun }: to the owner only: their untaken gun is gone (a red toast).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config.VaultCell)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local W = require(script.Parent.Widgets)
local Notice = require(script.Parent.Notice)
local Net = require(script.Parent.Parent.Net)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)

local VaultBanner = {}
local player = Players.LocalPlayer
local HOLD = 4.5 -- s on screen

local gui = new("ScreenGui", {
	Name = "VaultBanner",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 35,
	ScreenInsets = Enum.ScreenInsets.None,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})
local top = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0),
	Size = UDim2.fromOffset(1920, 300),
	BackgroundTransparency = 1,
	Parent = gui,
})
fit(top)
local panel = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromOffset(960, 150),
	Size = UDim2.fromOffset(980, 132),
	BackgroundColor3 = Theme.Ink,
	BackgroundTransparency = 0.12,
	BorderSizePixel = 0,
	Visible = false,
	Parent = top,
})
new("UIGradient", {
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.18, 0), NumberSequenceKeypoint.new(0.82, 0), NumberSequenceKeypoint.new(1, 1),
	}),
	Parent = panel,
})
local scale = new("UIScale", { Parent = panel })
local lines = {}
for _, y in { 0, 1 } do
	table.insert(lines, new("Frame", {
		AnchorPoint = Vector2.new(0.5, y),
		Position = UDim2.new(0.5, 0, y, 0),
		Size = UDim2.new(0.8, 0, 0, 3),
		BorderSizePixel = 0,
		Parent = panel,
	}))
end
local caption = W.text({ TextSize = 24, Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 10), Parent = panel })
local headline = W.text({ TextSize = 50, Size = UDim2.new(1, 0, 0, 58), Position = UDim2.fromOffset(0, 38), Parent = panel })
local stroke = new("UIStroke", { Thickness = 2, Transparency = 0.35, Parent = headline })
local byline = W.text({
	TextSize = 22, FontFace = Theme.Body, Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 96),
	TextColor3 = Theme.Khaki, Parent = panel,
})

local shown = 0

-- a heavy rumble: a few kicks over ~0.7 s, the first the hardest
local function shake()
	task.spawn(function()
		for i = 1, 7 do
			local a = 1.6 * (1 - (i - 1) / 7)
			FirstPerson.kick((math.random() - 0.5) * 2 * a, (math.random() - 0.5) * 2 * a, (math.random() - 0.5) * a)
			task.wait(0.1)
		end
	end)
end

-- the panel, for any big top-middle news (World/GunsmithGuide uses it for "GUNSMITH UNLOCKED"):
--   { caption, headline, byline, color, sounds = { names }, shake = bool }
function VaultBanner.show(o)
	local col = o.color or Theme.Khaki
	shown += 1
	local id = shown
	caption.Text = o.caption or ""
	caption.TextColor3 = col
	headline.Text = o.headline or ""
	headline.TextColor3 = Color3.new(1, 1, 1)
	stroke.Color = col
	byline.Text = o.byline or ""
	for _, l in lines do
		l.BackgroundColor3 = col
	end
	panel.Size = UDim2.fromOffset(math.max(980, #headline.Text * 30 + 160), 132)
	-- slams in big, settles; a flash of the element colour behind the text
	-- a running power-up's timer row sits top-centre (UI/PowerUpTimers): drop under it instead of covering it
	local row = player.PlayerGui:FindFirstChild("PowerUps", true)
	panel.Position = UDim2.fromOffset(960, if row and row:FindFirstChildWhichIsA("Frame") then 270 else 150)
	panel.Visible = true
	panel.BackgroundTransparency = 0.12
	scale.Scale = 1.5
	panel.BackgroundColor3 = col
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(panel, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundColor3 = Theme.Ink }):Play()
	for _, t in { caption, headline, byline } do
		t.TextTransparency = 0
	end
	stroke.Transparency = 0.35
	if o.shake then
		shake()
	end
	for _, name in o.sounds or {} do
		Sfx.play(name)
	end
	-- the headline's glow breathes while it's up
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		if shown ~= id then
			conn:Disconnect()
			return
		end
		stroke.Transparency = 0.2 + 0.3 * (0.5 + 0.5 * math.sin((os.clock() - t0) * 5))
	end)
	task.delay(HOLD, function()
		if shown ~= id then
			return
		end
		local fade = TweenInfo.new(0.5)
		TweenService:Create(panel, fade, { BackgroundTransparency = 1 }):Play()
		for _, t in { caption, headline, byline } do
			TweenService:Create(t, fade, { TextTransparency = 1 }):Play()
		end
		TweenService:Create(stroke, fade, { Transparency = 1 }):Play()
		task.wait(0.5)
		if shown == id then
			panel.Visible = false
			conn:Disconnect()
		end
	end)
end

function VaultBanner.made(data)
	local el = Config.Elements[data.element or ""]
	local gun = Weapons[data.gun or ""]
	local gunName = (gun and gun.Name or tostring(data.gun or "WEAPON")):upper()
	VaultBanner.show({
		caption = "VAULT CELL III",
		headline = ("%s %s III HAS BEEN MADE"):format(el and el.Name or "", gunName),
		byline = if data.owner == player.UserId then "BY YOU" else "BY " .. tostring(data.by or "A SURVIVOR"):upper(),
		color = el and el.Color or Theme.Khaki,
		sounds = { "VaultDone", "VaultSurge" },
		shake = true,
	})
end

function VaultBanner.start()
	Net.on("VaultCell", function(data)
		if type(data) ~= "table" then
			return
		end
		if data.kind == "Made" then
			VaultBanner.made(data)
		elseif data.kind == "Lost" then
			local gun = Weapons[data.gun or ""]
			Notice.toast(("YOUR %s WAS LOST: NOT TAKEN IN TIME"):format((gun and gun.Name or "GUN"):upper()), true)
		end
	end)
end

return VaultBanner
