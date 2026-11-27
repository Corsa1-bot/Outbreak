-- Death + results. Dying while teammates still stand = spectate them until you respawn next round.
-- Game over = "YOU DIED!" results over a slow orbit of the map (run stats, coming soon, codes, group),
-- until RETURN TO LOBBY. Sets local attrs CamOverride (camera is ours) and InResults (results are up).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Play = require(ReplicatedStorage.Shared.Config.Play)
local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local commas = require(script.Parent.Commas)
local W = require(script.Parent.Widgets)
local Redeem = require(script.Parent.Redeem)
local Menu = require(script.Parent.Menu)
local Net = require(script.Parent.Parent.Net)
local Device = require(script.Parent.Device)

local player = Players.LocalPlayer
local LEFT = Enum.TextXAlignment.Left
local ORBIT_TIME = 110 -- seconds per lap

local COMING_SOON = {
	"MORE MAPS",
	"SPECIAL ZOMBIES",
	"NEW BOSSES",
	"PERK MACHINES",
	"ELEMENTS",
	"RUN MODIFIERS",
	"EASTER EGGS",
	"SKILL TREE",
	"GUN SKINS",
	"WALL BUYS + NEW GUNS",
}

local gui = new("ScreenGui", {
	Name = "DeathScreen",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 30,
	Enabled = false,
	-- laid out inside the device safe area (the phone layout must clear the notch); the dim backdrop bleeds past it.
	-- A PC has no insets.
	ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
	ClipToDeviceSafeArea = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

-- results --------------------------------------------------------------------

local results = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = gui })
-- dark on the left where the text sits, the map shows through on the right
new("Frame", {
	Position = UDim2.fromOffset(-120, -120),
	Size = UDim2.new(1, 240, 1, 240),
	BackgroundColor3 = Theme.Ink,
	BorderSizePixel = 0,
	Parent = results,
}, {
	new("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.08),
			NumberSequenceKeypoint.new(0.5, 0.25),
			NumberSequenceKeypoint.new(1, 0.6),
		}),
	}),
})
-- the mouse must be free over the results (first-person lock otherwise holds it)
new("TextButton", { Text = "", Modal = true, BackgroundTransparency = 1, Size = UDim2.fromOffset(1, 1), Parent = results })

local content = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(1920, 1080),
	BackgroundTransparency = 1,
	Parent = results,
})
fit(content)

W.text({ Text = "GAME OVER", TextSize = 24, TextColor3 = Theme.Khaki, TextXAlignment = LEFT, Position = UDim2.fromOffset(120, 64), Size = UDim2.fromOffset(600, 30), Parent = content })
W.text({ Text = "YOU DIED!", TextSize = 150, TextXAlignment = LEFT, Position = UDim2.fromOffset(112, 88), Size = UDim2.fromOffset(1200, 160), Parent = content })
new("Frame", { Position = UDim2.fromOffset(122, 254), Size = UDim2.fromOffset(84, 5), BackgroundColor3 = Theme.Red, BorderSizePixel = 0, Parent = content })

-- stats row: big number over a small label
local STATS = {
	{ "RunRounds", "ROUNDS SURVIVED" },
	{ "RunKills", "KILLS" },
	{ "RunHeadshots", "HEADSHOTS" },
	{ "RunPoints", "POINTS EARNED" },
	{ "RunMoney", "MONEY BANKED" },
}
local statLabels = {}
for i, stat in STATS do
	local x = 120 + (i - 1) * 300
	local value = W.text({
		Text = "0",
		TextSize = 72,
		TextXAlignment = LEFT,
		TextColor3 = stat[1] == "RunMoney" and Theme.Money or Theme.Text,
		Position = UDim2.fromOffset(x, 300),
		Size = UDim2.fromOffset(280, 80),
		Parent = content,
	})
	W.text({
		Text = stat[2],
		FontFace = Theme.Body,
		TextSize = 20,
		TextColor3 = Theme.Dim,
		TextXAlignment = LEFT,
		Position = UDim2.fromOffset(x + 2, 380),
		Size = UDim2.fromOffset(280, 26),
		Parent = content,
	})
	if i > 1 then
		new("Frame", { Position = UDim2.fromOffset(x - 24, 316), Size = UDim2.fromOffset(1, 84), BackgroundColor3 = Theme.Text, BackgroundTransparency = 0.85, BorderSizePixel = 0, Parent = content })
	end
	statLabels[stat[1]] = value
end

-- coming soon list (two columns)
W.text({ Text = "COMING TO OUTBREAK", TextSize = 22, TextColor3 = Theme.Khaki, TextXAlignment = LEFT, Position = UDim2.fromOffset(120, 470), Size = UDim2.fromOffset(600, 30), Parent = content })
for i, line in COMING_SOON do
	local col, row = (i - 1) // 5, (i - 1) % 5
	W.text({
		Text = line,
		TextSize = 34,
		TextXAlignment = LEFT,
		Position = UDim2.fromOffset(120 + col * 440, 512 + row * 52),
		Size = UDim2.fromOffset(430, 48),
		Parent = content,
	})
end

-- right column: code + group
local codePanel = W.panel({ Position = UDim2.fromOffset(1140, 470), Size = UDim2.fromOffset(660, 200), Parent = content })
W.text({ Text = "ENTER CODE", TextSize = 30, TextXAlignment = LEFT, Position = UDim2.fromOffset(28, 18), Size = UDim2.fromOffset(400, 40), Parent = codePanel })
local codeBox = new("TextBox", {
	PlaceholderText = "TYPE A CODE",
	PlaceholderColor3 = Theme.Dim,
	Text = "",
	ClearTextOnFocus = false,
	FontFace = Theme.Font,
	TextSize = 26,
	TextColor3 = Theme.Text,
	BackgroundColor3 = Theme.Ink,
	BackgroundTransparency = 0.1,
	BorderSizePixel = 0,
	Position = UDim2.fromOffset(28, 72),
	Size = UDim2.fromOffset(400, 60),
	Parent = codePanel,
}, { new("UIStroke", { Color = Theme.Text, Transparency = 0.75, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
local redeem = W.button({ Text = "REDEEM", Primary = true, Size = UDim2.fromOffset(190, 60), Position = UDim2.fromOffset(444, 72), Parent = codePanel })
local codeStatus = W.text({ Text = "", FontFace = Theme.Body, TextSize = 20, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(28, 146), Size = UDim2.fromOffset(600, 30), Parent = codePanel })

local groupPanel = W.panel({ Position = UDim2.fromOffset(1140, 694), Size = UDim2.fromOffset(660, 150), Parent = content })
W.text({ Text = "JOIN THE GROUP", TextSize = 30, TextXAlignment = LEFT, Position = UDim2.fromOffset(28, 18), Size = UDim2.fromOffset(400, 40), Parent = groupPanel })
W.text({ Text = "Modal Studios: news, updates and new codes first.", FontFace = Theme.Body, TextSize = 20, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(28, 62), Size = UDim2.fromOffset(400, 60), TextWrapped = true, Parent = groupPanel })
local join, joinLabel = W.button({ Text = "JOIN GROUP", Size = UDim2.fromOffset(190, 60), Position = UDim2.fromOffset(444, 45), Parent = groupPanel })
Redeem.code(codeBox, redeem, codeStatus)
Redeem.group(join, joinLabel)

local back = W.button({ Text = "RETURN TO LOBBY", Primary = true, TextSize = 30, Size = UDim2.fromOffset(460, 76), Position = UDim2.fromOffset(120, 900), Parent = content })
local autoText = W.text({ Text = "", FontFace = Theme.Body, TextSize = 20, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(604, 924), Size = UDim2.fromOffset(600, 30), Parent = content })

-- phone results (phone pass 2026-11-27): 760x360 canvas. YOU DIED, the five run stats in one row, one code row
-- (code / REDEEM / JOIN GROUP), RETURN TO LOBBY. The coming-soon list stays on the PC layout.
local phone = W.phoneCanvas(results, content)
W.text({ Text = "GAME OVER", TextSize = 16, TextColor3 = Theme.Khaki, TextXAlignment = LEFT, Size = UDim2.fromOffset(300, 20), Parent = phone })
W.text({ Text = "YOU DIED!", TextSize = 60, TextXAlignment = LEFT, Position = UDim2.fromOffset(-2, 18), Size = UDim2.fromOffset(500, 66), Parent = phone })
new("Frame", { Position = UDim2.fromOffset(2, 86), Size = UDim2.fromOffset(44, 4), BackgroundColor3 = Theme.Red, BorderSizePixel = 0, Parent = phone })
local phoneStats = {}
for i, stat in STATS do
	local x = (i - 1) * 154
	phoneStats[stat[1]] = W.text({
		Text = "0",
		TextSize = 36,
		TextXAlignment = LEFT,
		TextColor3 = stat[1] == "RunMoney" and Theme.Money or Theme.Text,
		Position = UDim2.fromOffset(x, 106),
		Size = UDim2.fromOffset(146, 42),
		Parent = phone,
	})
	W.text({
		Text = if stat[1] == "RunRounds" then "ROUNDS" elseif stat[1] == "RunPoints" then "POINTS" elseif stat[1] == "RunMoney" then "BANKED" else stat[2],
		FontFace = Theme.Body,
		TextSize = 15,
		TextColor3 = Theme.Dim,
		TextXAlignment = LEFT,
		Position = UDim2.fromOffset(x + 1, 148),
		Size = UDim2.fromOffset(146, 20),
		Parent = phone,
	})
	if i > 1 then
		new("Frame", { Position = UDim2.fromOffset(x - 10, 112), Size = UDim2.fromOffset(1, 52), BackgroundColor3 = Theme.Text, BackgroundTransparency = 0.85, BorderSizePixel = 0, Parent = phone })
	end
end
local phoneCode = new("TextBox", {
	PlaceholderText = "ENTER CODE",
	PlaceholderColor3 = Theme.Dim,
	Text = "",
	ClearTextOnFocus = false,
	FontFace = Theme.Font,
	TextSize = 22,
	TextColor3 = Theme.Text,
	BackgroundColor3 = Theme.Ink,
	BackgroundTransparency = 0.1,
	BorderSizePixel = 0,
	Position = UDim2.fromOffset(0, 196),
	Size = UDim2.fromOffset(300, 52),
	Parent = phone,
}, { new("UIStroke", { Color = Theme.Text, Transparency = 0.75, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
local phoneRedeem = W.button({ Text = "REDEEM", TextSize = 20, Size = UDim2.fromOffset(140, 52), Position = UDim2.fromOffset(312, 196), Parent = phone })
local phoneJoin, phoneJoinLabel = W.button({ Text = "JOIN GROUP", TextSize = 20, Size = UDim2.fromOffset(170, 52), Position = UDim2.fromOffset(464, 196), Parent = phone })
local phoneCodeStatus = W.text({ Text = "", FontFace = Theme.Body, TextSize = 15, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(2, 252), Size = UDim2.fromOffset(632, 20), Parent = phone })
Redeem.code(phoneCode, phoneRedeem, phoneCodeStatus)
Redeem.group(phoneJoin, phoneJoinLabel)
local phoneBack = W.button({ Text = "RETURN TO LOBBY", Primary = true, TextSize = 26, Size = UDim2.fromOffset(330, 62), Position = UDim2.fromOffset(0, 292), Parent = phone })
local phoneAuto = W.text({ Text = "", FontFace = Theme.Body, TextSize = 16, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(348, 292), Size = UDim2.fromOffset(412, 62), Parent = phone })
autoText:GetPropertyChangedSignal("Text"):Connect(function()
	phoneAuto.Text = autoText.Text
end)

-- spectate ------------------------------------------------------------------

local spectate = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 40),
	Size = UDim2.fromOffset(900, 200),
	BackgroundTransparency = 1,
	Visible = false,
	Parent = gui,
})
fit(spectate)
W.text({ Text = "YOU DIED!", TextSize = 72, Size = UDim2.fromOffset(900, 80), Parent = spectate })
local watching = W.text({ Text = "", TextSize = 28, TextColor3 = Theme.Khaki, Position = UDim2.fromOffset(0, 84), Size = UDim2.fromOffset(900, 36), Parent = spectate })
local hint = W.text({
	Text = "YOU'RE BACK NEXT ROUND IF YOUR TEAM SURVIVES   ·   CLICK / ARROWS: NEXT PLAYER",
	FontFace = Theme.Body,
	TextSize = 20,
	TextColor3 = Theme.Dim,
	Position = UDim2.fromOffset(0, 124),
	Size = UDim2.fromOffset(900, 28),
	Parent = spectate,
})
-- phones: the spectate banner only reaches ~0.6x, so its lines grow and the hint says TAP
local function spectateLook()
	local phone = Device.phone()
	watching.TextSize = if phone then 40 else 28
	watching.Size = UDim2.fromOffset(900, if phone then 48 else 36)
	hint.Position = UDim2.fromOffset(0, if phone then 136 else 124)
	hint.TextSize = if phone then 30 else 20
	hint.Size = UDim2.fromOffset(900, if phone then 40 else 28)
	hint.Text = if phone then "BACK NEXT ROUND IF YOUR TEAM SURVIVES  ·  TAP: NEXT PLAYER" else "YOU'RE BACK NEXT ROUND IF YOUR TEAM SURVIVES   ·   CLICK / ARROWS: NEXT PLAYER"
end
Device.changed(spectateLook)
spectateLook()

-- camera ---------------------------------------------------------------------

local mode -- nil, "spectate", "results"
local target -- player being spectated
local orbit -- {center, radius, height, start}
local bound = false

local function aliveTeammates()
	local list = {}
	for _, p in Players:GetPlayers() do
		local hum = p ~= player and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 and p.Character:FindFirstChild("HumanoidRootPart") then
			table.insert(list, p)
		end
	end
	return list
end

local function nextTarget(step)
	local list = aliveTeammates()
	if #list == 0 then
		target = nil
		watching.Text = "WAITING FOR THE ROUND TO END"
		return
	end
	local i = table.find(list, target) or 0
	target = list[(i - 1 + step) % #list + 1]
	watching.Text = "SPECTATING " .. target.DisplayName:upper()
end

-- orbit just outside the playable zones (zone models in Level1.Structure carry attr Zone)
local function mapOrbit()
	local lo, hi
	local level = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Level1")
	local structure = level and level:FindFirstChild("Structure")
	for _, m in structure and structure:GetChildren() or {} do
		-- a zone whose box hasn't streamed in has no parts (its bounding box would sit at the origin)
		if m:IsA("Model") and m:GetAttribute("Zone") and m:FindFirstChildWhichIsA("BasePart", true) then
			local cf, size = m:GetBoundingBox()
			lo = lo and lo:Min(cf.Position - size / 2) or cf.Position - size / 2
			hi = hi and hi:Max(cf.Position + size / 2) or cf.Position + size / 2
		end
	end
	lo, hi = lo or Vector3.new(-60, 0, -40), hi or Vector3.new(60, 18, 40)
	local size = hi - lo
	local radius = math.clamp(Vector2.new(size.X, size.Z).Magnitude * 0.55, 50, 160)
	return { center = (lo + hi) / 2, radius = radius, height = radius * 0.38, start = os.clock() }
end

local lastCf
local function updateCamera(dt)
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	local goal
	if mode == "results" then
		local t = os.clock() - orbit.start
		local a = t / ORBIT_TIME * math.pi * 2
		local pos = orbit.center + Vector3.new(math.cos(a) * orbit.radius, orbit.height + math.sin(t * 0.21) * 6, math.sin(a) * orbit.radius)
		local look = orbit.center + Vector3.new(math.sin(t * 0.13) * 10, 4, math.cos(t * 0.11) * 10)
		goal = CFrame.lookAt(pos, look)
		camera.FieldOfView = 55
	else
		local root = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
		if not root then
			nextTarget(1)
			return
		end
		local back = root.CFrame * CFrame.new(1.5, 3.2, 9)
		goal = CFrame.lookAt(back.Position, root.Position + Vector3.new(0, 1.8, 0))
		camera.FieldOfView = 70
	end
	lastCf = lastCf and lastCf:Lerp(goal, math.min(dt * 4, 1)) or goal
	camera.CFrame = lastCf
end

local function takeCamera(on)
	player:SetAttribute("CamOverride", on)
	if on and not bound then
		lastCf, bound = nil, true
		RunService:BindToRenderStep("DeathCam", Enum.RenderPriority.Camera.Value + 20, updateCamera)
	elseif not on and bound then
		RunService:UnbindFromRenderStep("DeathCam")
		bound = false
		local camera = workspace.CurrentCamera
		camera.CameraType = Enum.CameraType.Custom
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			camera.CameraSubject = hum
		end
	end
end

-- flow -----------------------------------------------------------------------

local countToken = 0
local function countUp()
	countToken += 1
	local token = countToken
	local start = os.clock()
	while token == countToken do
		local a = math.min((os.clock() - start) / 1.4, 1)
		local e = 1 - (1 - a) ^ 3
		for _, stat in STATS do
			local v = math.floor((player:GetAttribute(stat[1]) or 0) * e + 0.5)
			statLabels[stat[1]].Text = (stat[1] == "RunMoney" and "+$" or "") .. commas(v)
			phoneStats[stat[1]].Text = statLabels[stat[1]].Text
		end
		if a >= 1 then
			break
		end
		task.wait()
	end
end

local function showSpectate()
	if mode then
		return
	end
	mode = "spectate"
	gui.Enabled, spectate.Visible, results.Visible = true, true, false
	target = nil
	nextTarget(1)
	takeCamera(true)
end

local function hideSpectate()
	if mode == "spectate" then
		mode = nil
		gui.Enabled, spectate.Visible = false, false
		takeCamera(false)
	end
end

local autoToken = 0
local function showResults()
	mode = "results"
	player:SetAttribute("InResults", true)
	gui.Enabled, spectate.Visible, results.Visible = true, false, true
	orbit = mapOrbit()
	takeCamera(true)
	codeStatus.Text = ""
	phoneCodeStatus.Text = ""
	content.Position = UDim2.new(0.5, 0, 0.5, 30)
	TweenService:Create(content, TweenInfo.new(0.8, Enum.EasingStyle.Quint), { Position = UDim2.fromScale(0.5, 0.5) }):Play()
	task.spawn(countUp)
	-- a game server sends everyone back after a while anyway (GameServer); show when
	autoToken += 1
	local token = autoToken
	autoText.Text = ""
	if workspace:GetAttribute("ServerMode") == "Game" then
		task.spawn(function()
			-- Match holds GameOver 8 s before Lobby, then GameServer waits ReturnFallback
			for s = Play.ReturnFallback + 8, 1, -1 do
				if token ~= autoToken then
					return
				end
				autoText.Text = ("Back to the lobby in %ds"):format(s)
				task.wait(1)
			end
		end)
	end
end

local function closeResults()
	autoToken += 1
	mode = nil
	gui.Enabled, results.Visible = false, false
	takeCamera(false)
	player:SetAttribute("InResults", false)
end

local function returnToLobby()
	if mode ~= "results" then
		return
	end
	if workspace:GetAttribute("ServerMode") == "Game" then
		Net.fire("ReturnToLobby") -- the teleport cover (Play/Flow) takes it from here
		autoText.Text = "Returning to the lobby..."
	else
		-- open the menu first and drop the results once it is up, so the mouse is never locked in between
		Menu.open()
		local t = os.clock()
		while not player:GetAttribute("InMenu") and os.clock() - t < 2 do
			task.wait()
		end
		closeResults()
	end
end
back.Activated:Connect(returnToLobby)
phoneBack.Activated:Connect(returnToLobby)

UserInputService.InputBegan:Connect(function(input, processed)
	if mode ~= "spectate" or processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
		or input.KeyCode == Enum.KeyCode.Right or input.KeyCode == Enum.KeyCode.ButtonR1 then
		nextTarget(1)
	elseif input.KeyCode == Enum.KeyCode.Left or input.KeyCode == Enum.KeyCode.ButtonL1 then
		nextTarget(-1)
	end
end)

local function onCharacter(character)
	hideSpectate()
	local hum = character:WaitForChild("Humanoid")
	hum.Died:Connect(function()
		if workspace:GetAttribute("GameState") == "Playing" and not player:GetAttribute("InMenu") then
			-- a beat on your own body first
			task.delay(1.5, function()
				if workspace:GetAttribute("GameState") == "Playing" and hum.Health <= 0 then
					showSpectate()
				end
			end)
		end
	end)
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then
	task.spawn(onCharacter, player.Character)
end

workspace:GetAttributeChangedSignal("GameState"):Connect(function()
	local state = workspace:GetAttribute("GameState")
	-- only players who were in the run get results (not someone idling on the menu)
	if state == "GameOver" and not player:GetAttribute("InMenu") then
		showResults()
	elseif state == "Playing" and mode == "results" then
		closeResults()
	end
end)

return gui
