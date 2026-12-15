-- A map unlocked (Services/MapLocks): in a match = a toast "BLACKWELL ASYLUM UNLOCKED" (remote MapLock "Unlocked");
-- in the menu = a one-time moment, the next time the home screen is up: the map's art in a CardKit card, the red
-- UNLOCKED stamp slams on, the rule it took, a slanted green PLAY and a CLOSE. Either closes it and tells the server
-- "Seen" (flag UnlockSeen:<Id>), so it never shows twice. Pending ones = player attr MapsNew ("Blackwell,...").
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Play = require(game:GetService("ReplicatedStorage").Shared.Config.Play)

local UI = script.Parent.Parent
local Theme = require(UI.Theme)
local new = require(UI.New)
local Kit = require(UI.CardKit)
local Slant = require(UI.Slant)
local Menu = require(UI.Menu)
local Notice = require(UI.Notice)
local Net = require(UI.Parent.Net)
local Sfx = require(UI.Parent.FX.Sfx)
local fit = require(UI.Scale)

local player = Players.LocalPlayer
local Unlocked = {}
local showing = false

local function menuUp(): boolean
	return player:GetAttribute("InMenu") == true and Menu.gui.Enabled and workspace:GetAttribute("ServerMode") ~= "Game"
		and Menu.home.Visible
end

local function show(map, onPlay)
	showing = true
	Sfx.play("LockUnlock")
	local cover = new("TextButton", {
		Name = "MapUnlocked", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 50, Parent = Menu.root,
	})
	TweenService:Create(cover, Theme.Fade, { BackgroundTransparency = 0.25 }):Play()
	-- laid out at 1920x1080, scaled to the screen (UI/Scale)
	local stage = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1920, 1080), BackgroundTransparency = 1, ZIndex = 51, Parent = cover })
	fit(stage)
	local card = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(960, 500), Size = UDim2.fromOffset(820, 470),
		BackgroundColor3 = Kit.CARD_BG, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 51, Parent = stage,
	})
	local stroke = new("UIStroke", { Color = Theme.Khaki, Thickness = 3, Transparency = 0.2, Parent = card })
	local sc = new("UIScale", { Scale = 0.85, Parent = card })
	TweenService:Create(sc, Kit.LIFT_IN, { Scale = 1 }):Play()
	new("ImageLabel", { Image = map.Image, ScaleType = Enum.ScaleType.Crop, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 52, Parent = card })
	new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 53, Parent = card }, {
		new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Theme.Ink), Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.4, 1), NumberSequenceKeypoint.new(0.6, 0.6), NumberSequenceKeypoint.new(1, 0.05),
		}) }),
	})
	new("Frame", { Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = Theme.Khaki, BorderSizePixel = 0, ZIndex = 54, Parent = card })
	Kit.txt({ Text = "NEW MAP", TextSize = 24, TextColor3 = Theme.Khaki, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(34, 22), Size = UDim2.fromOffset(400, 30), ZIndex = 55, Parent = card })
	Kit.shadowed({ Text = map.Name .. " UNLOCKED", TextSize = 60, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 34, 1, -170), Size = UDim2.new(1, -68, 0, 70), ZIndex = 55, Parent = card })
	Kit.txt({ Text = "YOU REACHED ROUND " .. map.Unlock.Round .. " ON " .. ((Play.map(map.Unlock.Map) or { Name = map.Unlock.Map }).Name), TextSize = 22, TextColor3 = Theme.Dim, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.new(0, 34, 1, -96), Size = UDim2.new(1, -68, 0, 28), ZIndex = 55, Parent = card })
	task.delay(0.25, function()
		if card.Parent then
			Kit.stamp(card, "UNLOCKED", 300, 74, UDim2.new(1, -190, 0, 110), 56, true)
		end
	end)
	-- buttons under the card
	local done = false
	local function close(play: boolean)
		if done then
			return
		end
		done = true
		Net.fire("MapLock", "Seen", map.Id)
		Sfx.play("MenuClick")
		TweenService:Create(cover, Theme.Quick, { BackgroundTransparency = 1 }):Play()
		TweenService:Create(sc, Theme.Quick, { Scale = 0.9 }):Play()
		task.delay(0.12, function()
			cover:Destroy()
			showing = false
			if play then
				onPlay()
			end
		end)
	end
	local playBtn, content = Slant.button({ Name = "Play", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(850, 760), Size = UDim2.fromOffset(240, 60), Color = Kit.GREEN, Color2 = Kit.GREEN2, Slant = 16, ZIndex = 56, Parent = stage })
	Kit.txt({ Text = "PLAY IT", TextSize = 32, TextColor3 = Theme.Ink, Size = UDim2.fromScale(1, 1), ZIndex = 58, Parent = content })
	local closeBtn = new("TextButton", { Name = "Close", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(1110, 760), Size = UDim2.fromOffset(200, 60), BackgroundTransparency = 1, ZIndex = 56, Parent = stage })
	new("UIStroke", { Color = Theme.Text, Thickness = 2, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = closeBtn })
	Kit.txt({ Text = "CLOSE", TextSize = 28, Size = UDim2.fromScale(1, 1), ZIndex = 57, Parent = closeBtn })
	playBtn.Activated:Connect(function()
		close(true)
	end)
	closeBtn.Activated:Connect(function()
		close(false)
	end)
	cover.Activated:Connect(function()
		close(false)
	end)
	return stroke
end

-- onPlay(): open the PLAY page
function Unlocked.start(onPlay)
	local function check()
		if showing or not menuUp() then
			return
		end
		local id = string.split(player:GetAttribute("MapsNew") or "", ",")[1]
		local map = id and Play.map(id)
		if map and map.Unlock then
			show(map, onPlay)
		end
	end
	player:GetAttributeChangedSignal("MapsNew"):Connect(check)
	player:GetAttributeChangedSignal("InMenu"):Connect(function()
		task.delay(0.8, check)
	end)
	Menu.home:GetPropertyChangedSignal("Visible"):Connect(function()
		task.delay(0.3, check)
	end)
	task.delay(2, check)
	Net.on("MapLock", function(data)
		if type(data) == "table" and data.kind == "Unlocked" and player:GetAttribute("InMenu") ~= true then -- (in the menu the moment shows instead)
			Sfx.play("LockUnlock")
			Notice.toast(tostring(data.name) .. " UNLOCKED", false)
		end
	end)
end

return Unlocked
