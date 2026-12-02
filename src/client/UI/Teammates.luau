-- Teammates (user 2026-12-02): over every other player's head their name and a health bar (DOWNED in red when they
-- are down), seen through walls so you can find your squad; a speaker icon beside the name while they talk.
-- Proximity voice: Roblox spatial voice (VoiceChatService, Audio API: each player's mic plays from their own
-- character, so you hear people from where they stand). Your mic follows the "Microphone on" setting and the Toggle
-- microphone key (Settings VoiceMic / KeyMic); a small mic tag at the bottom of your screen shows it (and lights up
-- while you talk). Speaking is read from each player's AudioDeviceInput through an AudioAnalyzer.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local W = require(script.Parent.Widgets)
local Settings = require(script.Parent.Parent.Settings)

local me = Players.LocalPlayer
local TALK = 0.015 -- AudioAnalyzer RmsLevel above this = talking

local Teammates = {}

-- ── the speaker icon (drawn from frames: a box, a cone, two sound arcs)
local function speaker(parent, size)
	local holder = new("Frame", { Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, Parent = parent })
	local c = Color3.fromRGB(120, 230, 120)
	new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.new(0.22, 0, 0.36, 0), BackgroundColor3 = c, BorderSizePixel = 0, Parent = holder })
	-- the cone: a square turned 45 deg, half hidden behind a clipper
	local clip = new("Frame", { Position = UDim2.new(0.18, 0, 0.12, 0), Size = UDim2.new(0.28, 0, 0.76, 0), BackgroundTransparency = 1, ClipsDescendants = true, Parent = holder })
	new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, 0, 0.5, 0), Size = UDim2.fromScale(1.05, 1.05), SizeConstraint = Enum.SizeConstraint.RelativeYY, Rotation = 45, BackgroundColor3 = c, BorderSizePixel = 0, Parent = clip })
	-- arcs: rings clipped to their right half
	local arcs = {}
	for i, r in { 0.42, 0.72 } do
		local half = new("Frame", { Position = UDim2.new(0.5, 0, 0.5 - r / 2, 0), Size = UDim2.new(r / 2 + 0.05, 0, r, 0), BackgroundTransparency = 1, ClipsDescendants = true, Parent = holder })
		local ring = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromScale(2 * (r / 2) / (r / 2 + 0.05), 1), BackgroundTransparency = 1, Parent = half }, {
			new("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			new("UIStroke", { Color = c, Thickness = 2 }),
		})
		arcs[i] = ring
	end
	return holder, arcs
end

-- ── a tag per other player
local tags = {} -- player -> { gui, name, fill, back, state, icon, arcs, analyzer, wire }

local function attachVoice(player, tag)
	local input = player:FindFirstChildOfClass("AudioDeviceInput")
	if not input or tag.input == input then
		return
	end
	tag.input = input
	if tag.analyzer then
		tag.analyzer:Destroy()
	end
	local an = Instance.new("AudioAnalyzer")
	an.Name = "TalkMeter"
	local wire = Instance.new("Wire")
	wire.SourceInstance = input
	wire.TargetInstance = an
	wire.Parent = an
	an.Parent = player
	tag.analyzer = an
end

local function build(player, character)
	local head = character:WaitForChild("Head", 10)
	local hum = character:WaitForChild("Humanoid", 10)
	if not head or not hum then
		return
	end
	local old = tags[player]
	if old and old.gui then
		old.gui:Destroy()
	end
	local gui = new("BillboardGui", {
		Name = "TeammateTag", Adornee = head, AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 400,
		Size = UDim2.fromOffset(170, 46), StudsOffsetWorldSpace = Vector3.new(0, 1.9, 0), ResetOnSpawn = false,
		Parent = me:WaitForChild("PlayerGui"),
	})
	local row = new("Frame", { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Parent = gui }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local icon, arcs = speaker(row, 18)
	icon.LayoutOrder = 1
	icon.Visible = false
	local name = W.text({ Text = player.DisplayName, TextSize = 18, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 24), LayoutOrder = 2, Parent = row })
	new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.2, Parent = name })
	local back = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 28), Size = UDim2.fromOffset(110, 7), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.25, BorderSizePixel = 0, Parent = gui }, {
		new("UIStroke", { Color = Theme.Ink, Thickness = 1, Transparency = 0.3 }),
	})
	local fill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(110, 210, 110), BorderSizePixel = 0, Parent = back })
	local state = W.text({ Text = "DOWNED", TextSize = 15, TextColor3 = Theme.Alert, Visible = false, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 26), Size = UDim2.fromOffset(120, 18), Parent = gui })
	new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.2, Parent = state })
	local tag = { gui = gui, name = name, fill = fill, back = back, state = state, icon = icon, arcs = arcs, hum = hum }
	tags[player] = tag
	attachVoice(player, tag)
end

local function watch(player)
	if player == me then
		return
	end
	if player.Character then
		task.spawn(build, player, player.Character)
	end
	player.CharacterAdded:Connect(function(c)
		build(player, c)
	end)
	player.ChildAdded:Connect(function(c)
		if c:IsA("AudioDeviceInput") and tags[player] then
			attachVoice(player, tags[player])
		end
	end)
end

-- ── your mic
local function myInput()
	return me:FindFirstChildOfClass("AudioDeviceInput")
end
local micTag = new("ScreenGui", { Name = "MicTag", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 5, Parent = me:WaitForChild("PlayerGui") })
local mic = W.text({ Text = "", TextSize = 16, TextColor3 = Theme.Dim, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.fromOffset(240, 20), Visible = false, Parent = micTag })
new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.3, Parent = mic })
local myMeter

local function applyMic()
	local input = myInput()
	if input then
		input.Muted = Settings.get("VoiceMic") == false
		if not myMeter or myMeter.Parent == nil then
			myMeter = Instance.new("AudioAnalyzer")
			myMeter.Name = "MyTalkMeter"
			local wire = Instance.new("Wire")
			wire.SourceInstance = input
			wire.TargetInstance = myMeter
			wire.Parent = myMeter
			myMeter.Parent = me
		end
	end
	-- only in a co-op / squad game (user 2026-12-02): never in the menu or a solo run
	mic.Visible = input ~= nil and me:GetAttribute("InMenu") ~= true and (workspace:GetAttribute("SquadSize") or 1) > 1
end

function Teammates.start()
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(p)
		local t = tags[p]
		if t then
			if t.gui then
				t.gui:Destroy()
			end
			if t.analyzer then
				t.analyzer:Destroy()
			end
		end
		tags[p] = nil
	end)
	Settings.watch("VoiceMic", applyMic)
	me.ChildAdded:Connect(function(c)
		if c:IsA("AudioDeviceInput") then
			applyMic()
		end
	end)
	me:GetAttributeChangedSignal("InMenu"):Connect(applyMic)
	workspace:GetAttributeChangedSignal("SquadSize"):Connect(applyMic)
	applyMic()
	UserInputService.InputBegan:Connect(function(input, gp)
		if gp or input.KeyCode ~= Settings.key("KeyMic") then
			return
		end
		Settings.set("VoiceMic", not Settings.get("VoiceMic"))
	end)
	local t = 0
	RunService.RenderStepped:Connect(function(dt)
		t += dt
		local inMatch = workspace:GetAttribute("GameState") == "Playing"
		for p, tag in tags do
			local hum = tag.hum
			if tag.gui and hum and hum.Parent then
				tag.gui.Enabled = inMatch
				local h = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
				tag.fill.Size = UDim2.fromScale(h, 1)
				tag.fill.BackgroundColor3 = Color3.fromRGB(220, 70, 60):Lerp(Color3.fromRGB(110, 210, 110), h)
				local down = p:GetAttribute("Downed") == true
				tag.back.Visible = not down
				tag.state.Visible = down
				local talking = tag.analyzer ~= nil and tag.analyzer.RmsLevel > TALK
				tag.icon.Visible = talking
				if talking then
					-- the arcs pulse while they talk
					for i, a in tag.arcs do
						local s = a:FindFirstChildOfClass("UIStroke")
						if s then
							s.Transparency = 0.2 + 0.6 * (0.5 + 0.5 * math.sin(t * 10 - i))
						end
					end
				end
			end
		end
		if mic.Visible then
			local on = Settings.get("VoiceMic") ~= false
			local talking = on and myMeter and myMeter.RmsLevel > TALK
			mic.Text = (if on then "MIC ON" else "MIC OFF") .. "  ·  " .. Settings.key("KeyMic").Name
			mic.TextColor3 = if talking then Color3.fromRGB(120, 230, 120) elseif on then Theme.Dim else Theme.Alert
		end
	end)
end

return Teammates
