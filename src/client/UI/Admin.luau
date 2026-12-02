-- Admin test tools (only for players the server marked Admin = true; the server re-checks every command):
-- chat commands /round N, /spawn Spec, /god, /points N, /ammo, /give Key, /level N, /money N, and a small ADMIN panel on
-- the left edge in a match. F2 or ` opens/closes it and frees the mouse (first person locks it, so the tab
-- can't be clicked otherwise).
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local Notice = require(script.Parent.Notice)
local Net = require(script.Parent.Parent.Net)

local player = Players.LocalPlayer

local function send(command: string, arg)
	Net.fire("Admin", command, arg)
end

Net.on("Admin", function(e)
	if type(e) == "table" and type(e.text) == "string" then
		Notice.toast(e.text, e.error)
	end
end)

local function chatCommands()
	for _, spec in { { "round", "/round" }, { "spawn", "/spawn" }, { "god", "/god" }, { "points", "/points" }, { "ammo", "/ammo" }, { "give", "/give" }, { "level", "/level" }, { "money", "/money" }, { "credits", "/credits" }, { "skin", "/skin" } } do
		local cmd = Instance.new("TextChatCommand")
		cmd.Name = "Admin_" .. spec[1]
		cmd.PrimaryAlias = spec[2]
		cmd.Triggered:Connect(function(_, text)
			local arg = string.match(text, "^%S+%s+(.-)%s*$")
			send(spec[1], arg ~= "" and arg or nil)
		end)
		cmd.Parent = TextChatService
	end
end

local function button(parent, text: string, order: number, onClick, width: number?)
	local b = new("TextButton", {
		Text = text,
		FontFace = Theme.Font,
		TextSize = 15,
		TextColor3 = Theme.Text,
		AutoButtonColor = true,
		BackgroundColor3 = Theme.Panel,
		BorderSizePixel = 0,
		LayoutOrder = order,
		Size = UDim2.fromOffset(width or 108, 26),
		Parent = parent,
	}, { new("UIStroke", { Color = Theme.Khaki, Transparency = 0.6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
	b.Activated:Connect(onClick)
	return b
end

local function panel()
	local gui = new("ScreenGui", {
		Name = "AdminPanel",
		ResetOnSpawn = false,
		DisplayOrder = 30,
		Enabled = false,
		Parent = player:WaitForChild("PlayerGui"),
	})
	local open = false
	local body
	local tab = new("TextButton", {
		Text = "ADMIN [F2]",
		FontFace = Theme.Font,
		TextSize = 14,
		TextColor3 = Theme.Ink,
		BackgroundColor3 = Theme.Khaki,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, -150),
		Size = UDim2.fromOffset(84, 22),
		Parent = gui,
	})
	-- a scrolling list (user 2026-11-27: "cant scroll down on admin command"): from under the tab to near the screen
	-- bottom, the canvas grows with the buttons (GUNS + unfolds ~40 more); mouse wheel / scrollbar / touch drag
	body = new("ScrollingFrame", {
		Visible = false,
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.new(0, 0, 0.5, -136),
		Size = UDim2.new(0, 252, 0.5, 120), -- to 16 px above the bottom edge
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = Theme.Khaki,
		VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		Parent = gui,
	}, {
		new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }),
		new("UIGridLayout", { CellSize = UDim2.fromOffset(108, 26), CellPadding = UDim2.fromOffset(8, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	-- open = panel shown + mouse free (FirstPerson reads InAdmin); closing gives the mouse back to the camera
	local function setOpen(v: boolean)
		open = v and gui.Enabled
		body.Visible = open
		player:SetAttribute("InAdmin", open)
	end
	tab.Activated:Connect(function()
		setOpen(not open)
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed and UserInputService:GetFocusedTextBox() then
			return -- typing in chat or the round box
		end
		if input.KeyCode == Enum.KeyCode.F2 or input.KeyCode == Enum.KeyCode.Backquote then
			setOpen(not open)
		end
	end)

	local box = new("TextBox", {
		PlaceholderText = "round #",
		Text = "",
		ClearTextOnFocus = false,
		FontFace = Theme.Font,
		TextSize = 15,
		TextColor3 = Theme.Text,
		PlaceholderColor3 = Theme.Dim,
		BackgroundColor3 = Theme.Panel,
		BorderSizePixel = 0,
		LayoutOrder = 1,
		Parent = body,
	})
	local function round()
		return workspace:GetAttribute("Round") or 0
	end
	button(body, "GO TO ROUND", 2, function()
		send("round", box.Text)
	end)
	button(body, "NEXT ROUND", 3, function()
		send("round", round() + 1)
	end)
	button(body, "NEXT BOSS", 4, function()
		send("round", (round() // 5 + 1) * 5)
	end)
	button(body, "SPAWN BOSS", 5, function()
		send("spawn", "Boss")
	end)
	button(body, "SPAWN CRAWLER", 6, function()
		send("spawn", "Walker:Crawler")
	end)
	button(body, "GOD MODE", 7, function()
		send("god")
	end)
	button(body, "+5000 PTS", 8, function()
		send("points", 5000)
	end)
	button(body, "+50K PTS", 9, function()
		send("points", 50000)
	end)
	button(body, "MAX AMMO", 10, function()
		send("ammo")
	end)
	button(body, "MAX LEVEL", 11, function()
		send("level", #Weapons.Levels)
	end)

	-- one GIVE button per gun, folded away behind GUNS so the panel stays short
	local keys = {}
	for key, cfg in Weapons do
		if type(cfg) == "table" and (cfg.Mag or cfg.Melee or cfg.KnifeSlot) then -- guns, main-slot melee, knife-slot picks
			table.insert(keys, key)
		end
	end
	table.sort(keys, function(a, b)
		return Weapons[a].Name < Weapons[b].Name
	end)
	local guns = {}
	for i, key in keys do
		local b = button(body, string.upper(Weapons[key].Name), 20 + i, function()
			send("give", key)
		end)
		b.BackgroundColor3 = Theme.Ink
		b.Visible = false
		table.insert(guns, b)
	end
	button(body, "GUNS +", 12, function()
		for _, b in guns do
			b.Visible = not b.Visible
		end
	end)

	-- SKINS +: put any skin on the weapon in your hands (or none), unlocked for you (user 2026-12-02: "admin panel add the
	-- option to swap skins"); server: /skin <Key|None>
	local SkinCfg = require(game:GetService("ReplicatedStorage").Shared.Config.Skins)
	local skinButtons = {}
	local none = button(body, "NO SKIN", 100, function()
		send("skin", "None")
	end)
	none.BackgroundColor3 = Theme.Ink
	none.Visible = false
	table.insert(skinButtons, none)
	for i, sk in SkinCfg.List do
		local b = button(body, sk.Name, 100 + i, function()
			send("skin", sk.Key)
		end)
		b.BackgroundColor3 = Theme.Ink
		b.Visible = false
		table.insert(skinButtons, b)
	end
	button(body, "SKINS +", 13, function()
		for _, b in skinButtons do
			b.Visible = not b.Visible
		end
	end)

	-- STEPS +: the three footstep styles to choose from (user 2026-12-02), for everyone on the server
	local StepCfg = require(game:GetService("ReplicatedStorage").Shared.Config.Footsteps)
	local stepButtons = {}
	for i, key in { "Boots", "Tactical", "Scuff" } do
		local b = button(body, StepCfg.Styles[key].Label, 200 + i, function()
			send("steps", key)
		end)
		b.BackgroundColor3 = Theme.Ink
		b.Visible = false
		table.insert(stepButtons, b)
	end
	button(body, "STEPS +", 14, function()
		for _, b in stepButtons do
			b.Visible = not b.Visible
		end
	end)

	local function refresh()
		gui.Enabled = workspace:GetAttribute("GameState") == "Playing"
		if not gui.Enabled and open then
			setOpen(false)
		end
	end
	workspace:GetAttributeChangedSignal("GameState"):Connect(refresh)
	refresh()
end

local started = false
local function check()
	if started or not player:GetAttribute("Admin") then
		return
	end
	started = true
	chatCommands()
	panel()
end
player:GetAttributeChangedSignal("Admin"):Connect(check)
check()

return {}
