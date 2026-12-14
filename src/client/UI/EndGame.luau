-- END GAME (user 2026-12-14): the red box in the settings panel (Settings/Panel) opens this confirm. It states plainly
-- what ending the run now keeps and loses (Config/EndGame.terms, the same numbers Services/Match.endEarly banks) and
-- the END GAME button counts down 3 s before it can be pressed. KEEP PLAYING, Esc, Backspace, B, P or a click outside
-- backs out. Confirm: off the gunsmith bench first, then the server ends the run (Remotes EndGame) and the results show
-- (UI/DeathScreen on player attr RunEnded). EndGame.available() says when the red box shows: in a match, not during
-- the Blackwell vault cutscene, not once your run is over.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Terms = require(ReplicatedStorage.Shared.Config.EndGame)
local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local W = require(script.Parent.Widgets)
local commas = require(script.Parent.Commas)
local Bench = require(script.Parent.Gunsmith)
local Net = require(script.Parent.Parent.Net)

local player = Players.LocalPlayer
local LEFT = Enum.TextXAlignment.Left

local EndGame = {}
EndGame.onEnded = nil -- set by Settings/Panel: close the settings once the run has ended

-- the red box: Theme.Red fill, off-white Oswald Bold, a darker red edge; attr Disabled greys it (callers check it)
function EndGame.redButton(props)
	local b = new("TextButton", {
		Name = props.Name or "EndGame",
		Text = "",
		AutoButtonColor = false,
		Size = props.Size,
		Position = props.Position or UDim2.new(),
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		BackgroundColor3 = Theme.Red,
		BorderSizePixel = 0,
		Parent = props.Parent,
	})
	local stroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Blood, Thickness = 2, Parent = b })
	local label = W.text({ Text = props.Text, TextSize = props.TextSize or 28, Size = UDim2.fromScale(1, 1), Parent = b })
	local function look()
		local off = b:GetAttribute("Disabled") == true
		local hover = b:GetAttribute("Hover") == true and not off
		TweenService:Create(b, Theme.Quick, {
			BackgroundColor3 = if off then Theme.Blood elseif hover then Theme.Alert else Theme.Red,
		}):Play()
		label.TextColor3 = if off then Theme.Dim else Theme.Text
		stroke.Color = if hover then Theme.Text else Theme.Blood
		stroke.Transparency = if hover then 0.5 else 0
	end
	b.MouseEnter:Connect(function()
		b:SetAttribute("Hover", true)
	end)
	b.MouseLeave:Connect(function()
		b:SetAttribute("Hover", false)
	end)
	b.AttributeChanged:Connect(look)
	look()
	return b, label
end

-- in a match that can still be ended: playing, your run on (SquadSlot = a survivor of this match), no vault cutscene
function EndGame.available(): boolean
	if workspace:GetAttribute("GameState") ~= "Playing" or player:GetAttribute("InMenu") or player:GetAttribute("RunEnded")
		or not player:GetAttribute("SquadSlot") then
		return false
	end
	local key = ReplicatedStorage:FindFirstChild("WardenKey")
	return not (key and key:GetAttribute("CutAt"))
end

local function teammates(): number
	local n = 0
	for _, p in Players:GetPlayers() do
		if p ~= player and p:GetAttribute("SquadSlot") then
			n += 1
		end
	end
	return n
end

local function xpMult(): number
	return (player:GetAttribute("XPPass") or (player:GetAttribute("XPBoostUntil") or 0) > os.time()) and 2 or 1
end

local function terms()
	return Terms.terms(player:GetAttribute("Points") or 0, player:GetAttribute("RunGain") or 0,
		workspace:GetAttribute("Round") or 0, workspace:GetAttribute("Cleared") or 0, xpMult())
end

-- ui -------------------------------------------------------------------------

local gui = new("ScreenGui", {
	Name = "EndGame",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 46, -- over the settings (40) and Quit (45), under the cutscene (55)
	Enabled = false,
	ScreenInsets = Enum.ScreenInsets.None,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})
-- the backdrop: a click outside the box backs out
local backdrop = new("TextButton", {
	Text = "",
	AutoButtonColor = false,
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Theme.Ink,
	BackgroundTransparency = 0.25,
	BorderSizePixel = 0,
	Parent = gui,
})
local box = W.panel({
	Name = "Box",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(860, 560),
	BackgroundTransparency = 0.02,
	Active = true,
	Parent = gui,
})
fit(box)
new("Frame", { Size = UDim2.new(0, 6, 1, 0), BackgroundColor3 = Theme.Red, BorderSizePixel = 0, Parent = box }) -- red strip (toasts, Downed)

local title = W.text({ Text = "", TextSize = 52, TextXAlignment = LEFT, Position = UDim2.fromOffset(48, 30), Size = UDim2.fromOffset(780, 62), Parent = box })
new("Frame", { Position = UDim2.fromOffset(52, 96), Size = UDim2.fromOffset(84, 5), BackgroundColor3 = Theme.Red, BorderSizePixel = 0, Parent = box })
local sub = W.text({
	Text = "",
	FontFace = Theme.Body,
	TextSize = 22,
	TextColor3 = Theme.Dim,
	TextXAlignment = LEFT,
	TextWrapped = true,
	Position = UDim2.fromOffset(52, 114),
	Size = UDim2.fromOffset(770, 56),
	Parent = box,
})

local function column(x, head, color)
	W.text({ Text = head, TextSize = 26, TextColor3 = color, TextXAlignment = LEFT, Position = UDim2.fromOffset(x, 190), Size = UDim2.fromOffset(370, 32), Parent = box })
	new("Frame", { Position = UDim2.fromOffset(x, 226), Size = UDim2.fromOffset(370, 1), BackgroundColor3 = Theme.Text, BackgroundTransparency = 0.85, BorderSizePixel = 0, Parent = box })
	local lines = {}
	for i = 1, 4 do
		lines[i] = W.text({
			Text = "",
			FontFace = Theme.Body,
			TextSize = 22,
			TextXAlignment = LEFT,
			Position = UDim2.fromOffset(x, 234 + (i - 1) * 36),
			Size = UDim2.fromOffset(370, 34),
			Parent = box,
		})
	end
	return lines
end
local keep = column(52, "YOU KEEP", Theme.Khaki)
local lose = column(452, "YOU LOSE", Theme.Alert)

local yes, yesLabel = EndGame.redButton({ Name = "Confirm", Text = "END GAME", TextSize = 30, Size = UDim2.fromOffset(370, 68), Position = UDim2.fromOffset(52, 420), Parent = box })
local no = W.button({ Name = "KeepPlaying", Text = "KEEP PLAYING", TextSize = 30, Size = UDim2.fromOffset(370, 68), Position = UDim2.fromOffset(452, 420), Parent = box })
W.text({
	Text = "ESC OR P: BACK",
	FontFace = Theme.Body,
	TextSize = 18,
	TextColor3 = Theme.Dim,
	TextXAlignment = LEFT,
	Position = UDim2.fromOffset(52, 506),
	Size = UDim2.fromOffset(400, 24),
	Parent = box,
})

local function set(lines, list)
	for i, l in lines do
		local item = list[i]
		l.Text = item and item[1] or ""
		l.TextColor3 = item and item[2] or Theme.Text
	end
end

local function draw()
	local t = terms()
	local mates = teammates()
	local roundText = if t.round > 0 then "ROUND " .. t.round else "THE START"
	title.Text = ("END THE GAME AT %s?"):format(roundText)
	sub.Text = if mates > 0
		then "Counts as dying now: you go back to the menu and your team plays on without you."
		else "Counts as dying now: the match ends and you go back to the menu."
	local k = {
		{ ("+$%s MONEY  (%s POINTS)"):format(commas(t.money), commas(t.points)), Theme.Money },
		{ ("ROUNDS SURVIVED: %d"):format(t.rounds), Theme.Text },
		{ "KILLS + LEVEL XP SO FAR", Theme.Text },
		{ "BATTLE PASS XP SO FAR", Theme.Text },
	}
	local l = {}
	if t.roundXP > 0 then
		table.insert(l, { ("ROUND %d BONUS: %d PASS XP"):format(t.round, t.roundXP), Theme.Text })
	end
	if t.stake > 0 then
		table.insert(l, { ("$%s OF UNSPENT START POINTS"):format(commas(t.stake)), Theme.Text })
	end
	table.insert(l, { "THIS RUN'S GUNS, PERKS + UPGRADES", Theme.Text })
	if mates > 0 then
		table.insert(l, { "YOUR PLACE IN THE TEAM", Theme.Text })
	end
	set(keep, k)
	set(lose, l)
end

-- flow -----------------------------------------------------------------------

local token = 0
local sending = false

local function hide()
	token += 1
	gui.Enabled = false
end

function EndGame.isOpen(): boolean
	return gui.Enabled
end

function EndGame.cancel()
	if gui.Enabled and not sending then
		hide()
	end
end

function EndGame.ask()
	if gui.Enabled or sending or not EndGame.available() then
		return
	end
	token += 1
	local my = token
	gui.Enabled = true
	draw()
	box.Position = UDim2.new(0.5, 0, 0.5, 18)
	TweenService:Create(box, Theme.Fade, { Position = UDim2.fromScale(0.5, 0.5) }):Play()
	yes:SetAttribute("Disabled", true)
	task.spawn(function()
		local ends = os.clock() + Terms.ConfirmDelay
		while my == token do
			if not EndGame.available() then
				hide() -- the match ended, the cutscene began, or you were taken out meanwhile
				return
			end
			local left = math.ceil(ends - os.clock())
			if left > 0 then
				yesLabel.Text = ("END GAME (%d)"):format(left)
			elseif yes:GetAttribute("Disabled") then
				yesLabel.Text = "END GAME"
				yes:SetAttribute("Disabled", false)
			end
			draw() -- points move mid-round
			task.wait(0.1)
		end
	end)
end

local function confirm()
	if not gui.Enabled or sending or yes:GetAttribute("Disabled") then
		return
	end
	sending = true
	token += 1 -- stop the countdown loop
	yesLabel.Text = "ENDING..."
	yes:SetAttribute("Disabled", true)
	-- the gunsmith bench owns the camera: hand it back before the results take it
	if player:GetAttribute("InGunsmith") and Bench.close then
		Bench.close()
		local t = os.clock()
		while player:GetAttribute("InGunsmith") and os.clock() - t < 2 do
			task.wait()
		end
	end
	Net.fire("EndGame")
	local t = os.clock()
	while not player:GetAttribute("RunEnded") and os.clock() - t < 4 do
		task.wait()
	end
	sending = false
	hide()
	if player:GetAttribute("RunEnded") and EndGame.onEnded then
		EndGame.onEnded()
	end
end

yes.Activated:Connect(confirm)
no.Activated:Connect(EndGame.cancel)
backdrop.Activated:Connect(EndGame.cancel)

UserInputService.InputBegan:Connect(function(input)
	local k = input.KeyCode
	if gui.Enabled and (k == Enum.KeyCode.Escape or k == Enum.KeyCode.Backspace or k == Enum.KeyCode.ButtonB) then
		EndGame.cancel()
	end
end)
-- the settings closed under it (CLOSE can't be reached, but a menu or death screen may close them): back out
player:GetAttributeChangedSignal("InSettings"):Connect(function()
	if not player:GetAttribute("InSettings") then
		EndGame.cancel()
	end
end)

return EndGame
