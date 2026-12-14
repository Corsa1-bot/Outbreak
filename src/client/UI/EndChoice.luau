-- The global ESCAPE / ENDLESS choice screen (server Services/EndChoice, Config/EndChoice: the vote rule). Every map's
-- ending opens the same screen; the map supplies its title + labels (ReplicatedStorage.EndChoice attrs).
-- Look (the game's UI: UI/EndGame, UI/KeyTracker): a dark panel with the red strip, a big condensed-caps title, two
-- big choice cards side by side (ESCAPE: red accent; ENDLESS: khaki), each a one-line description and its vote count,
-- the player's own pick outlined; a timer bar draining over the vote time, the seconds left and the rule under it.
-- Click a card (the mouse is freed while it's up) or press 1 / 2 (Q / E are taken); a vote can change until it closes.
-- The result flashes on the winning card for a moment, then the screen fades.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config.EndChoice)
local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local W = require(script.Parent.Widgets)
local Net = require(script.Parent.Parent.Net)
local Sfx = require(script.Parent.Parent.FX.Sfx)

local player = Players.LocalPlayer
local LEFT = Enum.TextXAlignment.Left

local EndChoice = {}
local state: Folder?

local gui = new("ScreenGui", {
	Name = "EndChoice",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 44, -- over the HUD + round cards, under the settings / END GAME (46) and cutscenes (55)
	Enabled = false,
	ScreenInsets = Enum.ScreenInsets.None,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})
new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.45, BorderSizePixel = 0, Parent = gui })
local box = W.panel({
	Name = "Box",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(1000, 520),
	BackgroundTransparency = 0.04,
	Parent = gui,
})
fit(box)
new("Frame", { Size = UDim2.new(0, 6, 1, 0), BackgroundColor3 = Theme.Red, BorderSizePixel = 0, Parent = box })
local title = W.text({ Text = "", TextSize = 56, TextXAlignment = LEFT, Position = UDim2.fromOffset(48, 26), Size = UDim2.fromOffset(900, 66), Parent = box })
new("Frame", { Position = UDim2.fromOffset(52, 96), Size = UDim2.fromOffset(84, 5), BackgroundColor3 = Theme.Red, BorderSizePixel = 0, Parent = box })
W.text({
	Text = "CHOOSE TOGETHER", FontFace = Theme.Body, TextSize = 22, TextColor3 = Theme.Dim, TextXAlignment = LEFT,
	Position = UDim2.fromOffset(52, 110), Size = UDim2.fromOffset(600, 28), Parent = box,
})
-- the free mouse while the screen is up (first person locks it otherwise)
local modal = new("TextButton", { Text = "", Modal = true, BackgroundTransparency = 1, Size = UDim2.fromOffset(1, 1), Parent = box })

local function card(x: number, accent: Color3, key: string)
	local b = new("TextButton", {
		Text = "", AutoButtonColor = false,
		Position = UDim2.fromOffset(x, 156), Size = UDim2.fromOffset(436, 220),
		BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.2, BorderSizePixel = 0, Parent = box,
	})
	local stroke = new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Dim, Thickness = 2, Transparency = 0.5, Parent = b })
	new("Frame", { Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = accent, BorderSizePixel = 0, Parent = b })
	local flash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = accent, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3, Parent = b })
	local label = W.text({ Text = "", TextSize = 64, TextColor3 = Theme.Text, TextXAlignment = LEFT, Position = UDim2.fromOffset(26, 26), Size = UDim2.fromOffset(300, 74), Parent = b })
	W.text({ Text = "[" .. key .. "]", FontFace = Theme.Body, TextSize = 22, TextColor3 = Theme.Dim, Position = UDim2.new(1, -66, 0, 22), Size = UDim2.fromOffset(46, 28), Parent = b })
	local desc = W.text({
		Text = "", FontFace = Theme.Body, TextSize = 22, TextColor3 = Theme.Khaki, TextXAlignment = LEFT, TextWrapped = true,
		Position = UDim2.fromOffset(28, 104), Size = UDim2.fromOffset(390, 56), Parent = b,
	})
	local votes = W.text({ Text = "", TextSize = 26, TextColor3 = accent, TextXAlignment = LEFT, Position = UDim2.fromOffset(28, 170), Size = UDim2.fromOffset(390, 32), Parent = b })
	b.MouseEnter:Connect(function()
		b:SetAttribute("Hover", true)
	end)
	b.MouseLeave:Connect(function()
		b:SetAttribute("Hover", false)
	end)
	return { button = b, stroke = stroke, flash = flash, label = label, desc = desc, votes = votes, accent = accent }
end
local escape = card(52, Theme.Red, "1")
local endless = card(512, Theme.Khaki, "2")

local barBack = new("Frame", { Position = UDim2.fromOffset(52, 404), Size = UDim2.fromOffset(896, 8), BackgroundColor3 = Theme.Text, BackgroundTransparency = 0.85, BorderSizePixel = 0, Parent = box })
local bar = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.Red, BorderSizePixel = 0, Parent = barBack })
local timer = W.text({ Text = "", TextSize = 26, TextXAlignment = LEFT, Position = UDim2.fromOffset(52, 422), Size = UDim2.fromOffset(300, 32), Parent = box })
W.text({
	Text = "MOST VOTES WINS  ·  A TIE ESCAPES", FontFace = Theme.Body, TextSize = 20, TextColor3 = Theme.Dim,
	TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(448, 424), Size = UDim2.fromOffset(500, 28), Parent = box,
})
local foot = W.text({
	Text = "", FontFace = Theme.Body, TextSize = 20, TextColor3 = Theme.Dim, TextXAlignment = LEFT,
	Position = UDim2.fromOffset(52, 462), Size = UDim2.fromOffset(896, 28), Parent = box,
})

local function plural(n: number): string
	return ("%d VOTE%s"):format(n, if n == 1 then "" else "S")
end

local function draw()
	local s = state
	if not s then
		return
	end
	title.Text = tostring(s:GetAttribute("Title") or Config.Defaults.Title)
	escape.label.Text = tostring(s:GetAttribute("EscapeLabel") or Config.Defaults.EscapeLabel)
	escape.desc.Text = tostring(s:GetAttribute("EscapeDesc") or Config.Defaults.EscapeDesc)
	endless.label.Text = tostring(s:GetAttribute("EndlessLabel") or Config.Defaults.EndlessLabel)
	endless.desc.Text = tostring(s:GetAttribute("EndlessDesc") or Config.Defaults.EndlessDesc)
	escape.votes.Text = plural(s:GetAttribute("Escape") or 0)
	endless.votes.Text = plural(s:GetAttribute("Endless") or 0)
	local mine = player:GetAttribute("EndVote")
	for _, c in { { escape, "escape" }, { endless, "endless" } } do
		local cd, v = c[1], c[2]
		local picked = mine == v
		local hover = cd.button:GetAttribute("Hover") == true
		cd.stroke.Color = if picked then cd.accent elseif hover then Theme.Text else Theme.Dim
		cd.stroke.Transparency = if picked then 0 elseif hover then 0.3 else 0.5
		cd.stroke.Thickness = if picked then 3 else 2
		cd.button.BackgroundTransparency = if picked then 0.05 else 0.2
	end
	local voted = (s:GetAttribute("Escape") or 0) + (s:GetAttribute("Endless") or 0)
	foot.Text = ("%d OF %d VOTED%s"):format(voted, s:GetAttribute("Voters") or 0, if mine then "  ·  YOU PICKED " .. tostring(mine):upper() else "")
end

local function vote(v: string)
	if not gui.Enabled or not state or not state:GetAttribute("Open") then
		return
	end
	Net.fire("EndChoice", { vote = v })
	Sfx.play("PickupDing")
end
escape.button.Activated:Connect(function()
	vote("escape")
end)
endless.button.Activated:Connect(function()
	vote("endless")
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not gui.Enabled then
		return
	end
	if input.KeyCode == Enum.KeyCode.One then
		vote("escape")
	elseif input.KeyCode == Enum.KeyCode.Two then
		vote("endless")
	end
end)

local token = 0
local function show()
	if not state or player:GetAttribute("InMenu") or not player:GetAttribute("SquadSlot") then
		return
	end
	token += 1
	local my = token
	gui.Enabled = true
	modal.Visible = true
	escape.flash.BackgroundTransparency, endless.flash.BackgroundTransparency = 1, 1
	box.Position = UDim2.new(0.5, 0, 0.5, 18)
	TweenService:Create(box, Theme.Fade, { Position = UDim2.fromScale(0.5, 0.5) }):Play()
	draw()
	task.spawn(function()
		local s = state :: Folder
		while my == token and s:GetAttribute("Open") do
			local left = math.max(0, (s:GetAttribute("EndsAt") or 0) - workspace:GetServerTimeNow())
			bar.Size = UDim2.fromScale(left / Config.VoteTime, 1)
			timer.Text = ("%d S"):format(math.ceil(left))
			draw()
			task.wait(0.1)
		end
	end)
end

local function result(r: string?)
	local my = token
	modal.Visible = false
	local c = if r == "endless" then endless else escape
	if gui.Enabled then
		timer.Text = (if r == "endless" then endless.label.Text else escape.label.Text) .. " WINS"
		bar.Size = UDim2.fromScale(0, 1)
		c.flash.BackgroundTransparency = 0.3
		TweenService:Create(c.flash, TweenInfo.new(0.9, Enum.EasingStyle.Quad), { BackgroundTransparency = 0.8 }):Play()
		task.wait(2.2)
	end
	if my == token then
		gui.Enabled = false
	end
end

function EndChoice.start()
	state = ReplicatedStorage:WaitForChild("EndChoice", 30) :: Folder?
	if not state then
		return
	end
	Net.on("EndChoice", function(data)
		if type(data) ~= "table" then
			return
		end
		if data.kind == "Open" then
			show()
		elseif data.kind == "Result" then
			draw()
			task.spawn(result, data.result)
		end
	end)
	for _, a in { "Escape", "Endless", "Voters", "Title" } do
		state:GetAttributeChangedSignal(a):Connect(draw)
	end
	player:GetAttributeChangedSignal("EndVote"):Connect(draw)
	escape.button.AttributeChanged:Connect(draw)
	endless.button.AttributeChanged:Connect(draw)
	-- joined (or back from the menu) while it is open
	if state:GetAttribute("Open") then
		show()
	end
	player:GetAttributeChangedSignal("InMenu"):Connect(function()
		if player:GetAttribute("InMenu") then
			gui.Enabled = false
		elseif state and state:GetAttribute("Open") then
			show()
		end
	end)
	workspace:GetAttributeChangedSignal("GameState"):Connect(function()
		if workspace:GetAttribute("GameState") ~= "Playing" then
			token += 1
			gui.Enabled = false
		end
	end)
end

return EndChoice
