-- Admin test tools (only for players the server marked Admin = true; the server re-checks every command):
-- chat commands /round N, /spawn Spec, /god, /points N, /ammo, /give Key, /level N, /money N ..., and the ADMIN MENU.
-- The menu (user 2026-12-07: "rework the admin panel so it comes up on the screen as a menu, simple low cost but
-- efficient, the current one is hard to navigate"): F2 or ` opens a centred window (frees the mouse) with tabs down the
-- left - ROUND, SPAWN, CAMERA, ME, GIVE, WORLD - and one page of labelled button grids per tab. Built once; a tab
-- switch only flips Visible. Toggles show their state (lit = on). CAMERA = Camera/Freecam (F3), the spectator camera
-- for cinematic shots; SPAWN puts any zombie / boss where you look (G in freecam).
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local Notice = require(script.Parent.Notice)
local Net = require(script.Parent.Parent.Net)
local Freecam = require(script.Parent.Parent.Camera.Freecam)

local player = Players.LocalPlayer

local ON = Color3.fromRGB(64, 112, 70) -- a lit toggle / the picked option
local SUB = Color3.fromRGB(16, 17, 20)

local function send(command: string, arg)
	Net.fire("Admin", command, arg)
end

Net.on("Admin", function(e)
	if type(e) == "table" and type(e.text) == "string" then
		Notice.toast(e.text, e.error)
	end
	if type(e) == "table" and type(e.log) == "table" then -- /errors: the list goes to the F9 client log
		for _, line in e.log do
			print("[errors] " .. tostring(line))
		end
	end
end)

local function chatCommands()
	for _, spec in { { "round", "/round" }, { "spawn", "/spawn" }, { "god", "/god" }, { "points", "/points" }, { "ammo", "/ammo" }, { "give", "/give" }, { "level", "/level" }, { "money", "/money" }, { "credits", "/credits" }, { "skin", "/skin" }, { "freeze", "/freeze" }, { "errors", "/errors" } } do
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

local function fmt(v: Vector3): string
	return string.format("%.1f,%.1f,%.1f", v.X, v.Y, v.Z)
end

local function menu()
	local gui = new("ScreenGui", {
		Name = "AdminPanel",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 30,
		Enabled = false,
		Parent = player:WaitForChild("PlayerGui"),
	})
	local window = new("Frame", {
		Visible = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(660, 440),
		BackgroundColor3 = Theme.Ink,
		BorderSizePixel = 0,
		Parent = gui,
	}, {
		new("UIStroke", { Color = Theme.Khaki, Transparency = 0.35, Thickness = 1.5 }),
	})
	-- fits small screens (the window is 660x440 at 1080p and never taller than 90% of the screen)
	local scale = new("UIScale", { Parent = window })
	local function fit()
		local view = workspace.CurrentCamera.ViewportSize
		scale.Scale = math.clamp(math.min(view.Y * 0.9 / 440, view.X * 0.95 / 660, view.Y / 800), 0.55, 1.3)
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()

	-- header: title, the key hint, close
	new("TextLabel", {
		Text = "ADMIN",
		FontFace = Theme.Font,
		TextSize = 22,
		TextColor3 = Theme.Khaki,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.fromOffset(200, 28),
		Parent = window,
	})
	local hint = new("TextLabel", {
		Text = "F2 close   ·   F3 freecam",
		FontFace = Theme.Body,
		TextSize = 14,
		TextColor3 = Theme.Dim,
		TextXAlignment = Enum.TextXAlignment.Right,
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -48, 0, 10),
		Size = UDim2.fromOffset(360, 24),
		Parent = window,
	})
	local close = new("TextButton", {
		Text = "X",
		FontFace = Theme.Font,
		TextSize = 18,
		TextColor3 = Theme.Text,
		BackgroundColor3 = Theme.Panel,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 8),
		Size = UDim2.fromOffset(30, 28),
		Parent = window,
	})
	new("Frame", { -- the header rule
		BackgroundColor3 = Theme.Khaki,
		BackgroundTransparency = 0.7,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 44),
		Size = UDim2.new(1, 0, 0, 1),
		Parent = window,
	})
	local tabs = new("Frame", {
		BackgroundColor3 = SUB,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, 45),
		Size = UDim2.new(0, 132, 1, -45),
		Parent = window,
	}, {
		new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
		new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }),
	})
	local pages = {}
	local tabButtons = {}

	local function showTab(name: string)
		for n, page in pages do
			page.Visible = n == name
		end
		for n, b in tabButtons do
			b.BackgroundColor3 = n == name and Theme.Khaki or Theme.Panel
			b.TextColor3 = n == name and Theme.Ink or Theme.Text
		end
	end

	local function page(name: string, order: number)
		local b = new("TextButton", {
			Text = name,
			FontFace = Theme.Font,
			TextSize = 17,
			TextColor3 = Theme.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
			AutoButtonColor = true,
			BackgroundColor3 = Theme.Panel,
			BorderSizePixel = 0,
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, 38),
			Parent = tabs,
		}, { new("UIPadding", { PaddingLeft = UDim.new(0, 12) }) })
		b.Activated:Connect(function()
			showTab(name)
		end)
		tabButtons[name] = b
		local p = new("ScrollingFrame", {
			Visible = false,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(132, 45),
			Size = UDim2.new(1, -132, 1, -45),
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ScrollBarThickness = 6,
			ScrollBarImageColor3 = Theme.Khaki,
			VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
			Parent = window,
		}, {
			new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
			new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 12) }),
		})
		pages[name] = p
		return p
	end

	-- a labelled block of buttons on a page: returns the grid to fill
	local orderOf = {}
	local function section(p, title: string, small: boolean?)
		orderOf[p] = (orderOf[p] or 0) + 1
		new("TextLabel", {
			Text = title,
			FontFace = Theme.Font,
			TextSize = 13,
			TextColor3 = Theme.Dim,
			TextXAlignment = Enum.TextXAlignment.Left,
			BackgroundTransparency = 1,
			LayoutOrder = orderOf[p] * 2 - 1,
			Size = UDim2.new(1, 0, 0, 18),
			Parent = p,
		})
		return new("Frame", {
			BackgroundTransparency = 1,
			LayoutOrder = orderOf[p] * 2,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Parent = p,
		}, {
			new("UIGridLayout", {
				CellSize = small and UDim2.fromOffset(118, 30) or UDim2.fromOffset(160, 36),
				CellPadding = UDim2.fromOffset(6, 6),
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
		})
	end

	local function button(parent, text: string, onClick, order: number?)
		local b = new("TextButton", {
			Text = text,
			FontFace = Theme.Font,
			TextSize = 15,
			TextColor3 = Theme.Text,
			TextTruncate = Enum.TextTruncate.AtEnd,
			AutoButtonColor = true,
			BackgroundColor3 = Theme.Panel,
			BorderSizePixel = 0,
			LayoutOrder = order or 0,
			Parent = parent,
		}, { new("UIStroke", { Color = Theme.Khaki, Transparency = 0.7, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
		b.Activated:Connect(onClick)
		return b
	end
	local function lit(b: TextButton, on: boolean)
		b.BackgroundColor3 = on and ON or Theme.Panel
	end

	-- open = window shown + mouse free (FirstPerson reads InAdmin); closing gives the mouse back to the camera
	local open = false
	local function setOpen(v: boolean)
		open = v and gui.Enabled
		window.Visible = open
		player:SetAttribute("InAdmin", open)
	end
	close.Activated:Connect(function()
		setOpen(false)
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed and UserInputService:GetFocusedTextBox() then
			return -- typing in chat or the round box
		end
		if input.KeyCode == Enum.KeyCode.F2 or input.KeyCode == Enum.KeyCode.Backquote then
			setOpen(not open)
		elseif input.KeyCode == Enum.KeyCode.F3 and gui.Enabled then
			Freecam.set(not Freecam.on)
			if Freecam.on then
				setOpen(false)
			end
		end
	end)

	local function round()
		return workspace:GetAttribute("Round") or 0
	end

	-- ROUND ---------------------------------------------------------------------------------------------------------
	local pRound = page("ROUND", 1)
	local g = section(pRound, "JUMP")
	local box = new("TextBox", {
		PlaceholderText = "round #",
		Text = "",
		ClearTextOnFocus = false,
		FontFace = Theme.Font,
		TextSize = 15,
		TextColor3 = Theme.Text,
		PlaceholderColor3 = Theme.Dim,
		BackgroundColor3 = SUB,
		BorderSizePixel = 0,
		LayoutOrder = 1,
		Parent = g,
	})
	button(g, "GO TO ROUND", function()
		send("round", box.Text)
	end, 2)
	button(g, "NEXT ROUND", function()
		send("round", round() + 1)
	end, 3)
	button(g, "NEXT BOSS ROUND", function()
		send("round", (round() // 5 + 1) * 5)
	end, 4)
	g = section(pRound, "CONTROL")
	local freeze = button(g, "FREEZE ROUND", function()
		send("freeze")
	end, 1)
	local stop = button(g, "STOP SPAWNS", function()
		send("nospawns")
	end, 2)
	button(g, "CLEAR ZOMBIES", function()
		send("clear")
	end, 3)
	button(g, "OPEN ALL DOORS", function()
		send("open")
	end, 4)
	-- Last Stop's ending at once (user 2026-12-15): power + every tower part in -> the tower goes live, the vote opens
	-- when the round ends (server /tower: Services/RadioTower.installAll). Only shown where the map has the tower.
	local towerRow = section(pRound, "LAST STOP ENDING")
	towerRow:FindFirstChildOfClass("UIGridLayout").CellSize = UDim2.fromOffset(240, 36)
	local towerBtn = button(towerRow, "TOWER: INSTALL ALL PARTS", function()
		send("tower")
	end, 1)
	task.spawn(function()
		local tower = ReplicatedStorage:WaitForChild("RadioTower", 30)
		local function towerState()
			local shown = tower ~= nil and tower:GetAttribute("On") == true
			towerRow.Visible = shown
			for _, c in pRound:GetChildren() do
				if c:IsA("TextLabel") and c.LayoutOrder == towerRow.LayoutOrder - 1 then
					c.Visible = shown -- (the section's title)
				end
			end
			local live = shown and tower:GetAttribute("Stage") == "live"
			towerBtn.Text = if live then "TOWER IS LIVE" else "TOWER: INSTALL ALL PARTS"
			lit(towerBtn, live)
		end
		if tower then
			tower:GetAttributeChangedSignal("On"):Connect(towerState)
			tower:GetAttributeChangedSignal("Stage"):Connect(towerState)
		end
		towerState()
	end)
	-- Blackwell's ending at once (user 2026-12-18): every Warden's Key piece in (server /key: WardenKey.giveAll, the vote
	-- opens at the round's break) + the round 15 Sub-Level B seal open (server /seal). Only shown on Blackwell.
	local keyRow = section(pRound, "BLACKWELL ENDING")
	keyRow:FindFirstChildOfClass("UIGridLayout").CellSize = UDim2.fromOffset(240, 36)
	local keyBtn = button(keyRow, "KEY: ALL 4 PARTS", function()
		send("key")
	end, 1)
	local sealBtn = button(keyRow, "OPEN SUB-LEVEL B (R15)", function()
		send("seal")
	end, 2)
	task.spawn(function()
		local key = ReplicatedStorage:WaitForChild("WardenKey", 30)
		local function keyState()
			local shown = key ~= nil and key:GetAttribute("On") == true
			keyRow.Visible = shown
			for _, c in pRound:GetChildren() do
				if c:IsA("TextLabel") and c.LayoutOrder == keyRow.LayoutOrder - 1 then
					c.Visible = shown -- (the section's title)
				end
			end
			local whole = shown and (key:GetAttribute("Stage") or "parts") ~= "parts"
			keyBtn.Text = if whole then "KEY IS WHOLE" else "KEY: ALL 4 PARTS"
			lit(keyBtn, whole)
			local open = shown and workspace:GetAttribute("SealOpen") == true
			sealBtn.Text = if open then "SUB-LEVEL B OPEN" else "OPEN SUB-LEVEL B (R15)"
			lit(sealBtn, open)
		end
		if key then
			key:GetAttributeChangedSignal("On"):Connect(keyState)
			key:GetAttributeChangedSignal("Stage"):Connect(keyState)
		end
		workspace:GetAttributeChangedSignal("SealOpen"):Connect(keyState)
		keyState()
	end)
	local tag = new("TextLabel", {
		Text = "ROUND FROZEN",
		FontFace = Theme.Font,
		TextSize = 16,
		TextColor3 = Theme.Ink,
		BackgroundColor3 = Color3.fromRGB(120, 200, 255),
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 96),
		Size = UDim2.fromOffset(150, 24),
		Visible = false,
		Parent = gui,
	})
	local function worldState()
		local frozen = workspace:GetAttribute("Frozen") == true
		tag.Visible = frozen and not Freecam.uiHidden
		freeze.Text = frozen and "UNFREEZE" or "FREEZE ROUND"
		lit(freeze, frozen)
		local none = workspace:GetAttribute("NoSpawns") == true
		stop.Text = none and "SPAWNS STOPPED" or "STOP SPAWNS"
		lit(stop, none)
	end
	workspace:GetAttributeChangedSignal("Frozen"):Connect(worldState)
	workspace:GetAttributeChangedSignal("NoSpawns"):Connect(worldState)

	-- SPAWN ---------------------------------------------------------------------------------------------------------
	-- pick a mob + how many, then SPAWN AT WINDOWS (the round's normal way in) or WHERE I LOOK (the floor under the
	-- crosshair; in freecam G does the same without opening the menu)
	local pSpawn = page("SPAWN", 2)
	local ZCfg = require(ReplicatedStorage.Shared.Config.Zombies)
	local BossCfg = require(ReplicatedStorage.Shared.Config.Boss)
	local pick, count = "Walker", 1
	local pickButtons, countButtons = {}, {}
	local function showPick()
		for spec, b in pickButtons do
			lit(b, spec == pick)
		end
		for n, b in countButtons do
			lit(b, n == count)
		end
	end
	g = section(pSpawn, "ZOMBIE", true)
	local kinds = {}
	for kind in ZCfg.Types do
		table.insert(kinds, kind)
	end
	table.sort(kinds, function(a, b)
		return (ZCfg.Types[a].FromRound or 0) < (ZCfg.Types[b].FromRound or 0) or ((ZCfg.Types[a].FromRound or 0) == (ZCfg.Types[b].FromRound or 0) and a < b)
	end)
	table.insert(kinds, 2, "Walker:Crawler")
	for i, spec in kinds do
		pickButtons[spec] = button(g, string.upper(spec == "Walker:Crawler" and "Crawler" or spec), function()
			pick = spec
			showPick()
		end, i)
	end
	g = section(pSpawn, "BOSS", true)
	local bosses = table.clone(BossCfg.Order)
	for kind in BossCfg.Kinds do
		if not table.find(bosses, kind) then
			table.insert(bosses, kind)
		end
	end
	for i, kind in bosses do
		local spec = "Boss:" .. kind
		pickButtons[spec] = button(g, string.upper(kind), function()
			pick = spec
			count = 1
			showPick()
		end, i)
	end
	g = section(pSpawn, "HOW MANY", true)
	for i, n in { 1, 3, 5, 10 } do
		countButtons[n] = button(g, "x" .. n, function()
			count = string.sub(pick, 1, 4) == "Boss" and 1 or n
			showPick()
		end, i)
	end
	local function spawnHere()
		local at, cam = Freecam.aim()
		if not at then
			Notice.toast("Aim at the floor first", true)
			return
		end
		send("spawnat", pick .. "@" .. fmt(at) .. "@" .. fmt(cam) .. "@" .. count)
	end
	Freecam.onSpawnKey = spawnHere
	g = section(pSpawn, "SPAWN")
	button(g, "WHERE I LOOK", spawnHere, 1)
	button(g, "AT THE WINDOWS", function()
		for _ = 1, count do
			send("spawn", pick)
		end
	end, 2)
	showPick()

	-- CAMERA (Camera/Freecam) ---------------------------------------------------------------------------------------
	local pCam = page("CAMERA", 3)
	g = section(pCam, "SPECTATOR CAMERA")
	local fcButton = button(g, "FREECAM  [F3]", function()
		Freecam.set(not Freecam.on)
		if Freecam.on then
			setOpen(false)
		end
	end, 1)
	local uiButton = button(g, "HIDE UI  [H]", function()
		Freecam.setUiHidden(not Freecam.uiHidden)
	end, 2)
	local bodyButton = button(g, "HIDE MY BODY", function()
		Freecam.hideBody = not Freecam.hideBody
		if not Freecam.hideBody then
			for _, d in player.Character and player.Character:GetDescendants() or {} do
				if d:IsA("BasePart") or d:IsA("Decal") then
					d.LocalTransparencyModifier = 0
				end
			end
		end
		Freecam.changed:Fire()
	end, 3)
	local smoothButton = button(g, "SMOOTH MOVE", function()
		Freecam.smooth = not Freecam.smooth
		Freecam.changed:Fire()
	end, 4)
	button(g, "MOVE ME HERE", function()
		Freecam.bringBody()
	end, 5)
	g = section(pCam, "FLY SPEED (wheel)", true)
	local speedButtons = {}
	for i, s in { { "SLOW", 5 }, { "NORMAL", 16 }, { "FAST", 45 }, { "VERY FAST", 110 } } do
		speedButtons[s[2]] = button(g, s[1], function()
			Freecam.speed = s[2]
			Freecam.changed:Fire()
		end, i)
	end
	g = section(pCam, "LENS (Z / X zoom)", true)
	for i, f in { 30, 50, 70, 90 } do
		button(g, f .. "° FOV", function()
			Freecam.fov = f
		end, i)
	end
	g = section(pCam, "KEYS")
	new("TextLabel", {
		Text = "WASD move · E/Space up · Q/Ctrl down · Shift fast · mouse look · wheel speed · Z/X zoom · H hide UI · G spawn picked mob · F2 menu",
		FontFace = Theme.Body,
		TextSize = 14,
		TextColor3 = Theme.Text,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		BackgroundTransparency = 1,
		Parent = g,
	})
	g.UIGridLayout.CellSize = UDim2.new(1, 0, 0, 40)
	local function camState()
		fcButton.Text = Freecam.on and "EXIT FREECAM  [F3]" or "FREECAM  [F3]"
		lit(fcButton, Freecam.on)
		lit(uiButton, Freecam.uiHidden)
		lit(bodyButton, Freecam.hideBody)
		lit(smoothButton, Freecam.smooth)
		for s, b in speedButtons do
			lit(b, s == Freecam.speed)
		end
		worldState()
	end
	Freecam.changed.Event:Connect(camState)

	-- ME --------------------------------------------------------------------------------------------------------------
	local pMe = page("ME", 4)
	g = section(pMe, "CHEATS")
	local god = button(g, "GOD MODE", function()
		send("god")
	end, 1)
	player:GetAttributeChangedSignal("DevGod"):Connect(function()
		lit(god, player:GetAttribute("DevGod") == true)
	end)
	lit(god, player:GetAttribute("DevGod") == true)
	button(g, "MAX AMMO", function()
		send("ammo")
	end, 2)
	button(g, "+5,000 PTS", function()
		send("points", 5000)
	end, 3)
	button(g, "+50K PTS", function()
		send("points", 50000)
	end, 4)
	button(g, "MAX GUN LEVEL", function()
		send("level", #Weapons.Levels)
	end, 5)
	local keys = {}
	for key, cfg in Weapons do
		if type(cfg) == "table" and (cfg.Mag or cfg.Melee or cfg.KnifeSlot) then -- guns, main-slot melee, knife-slot picks
			table.insert(keys, key)
		end
	end
	table.sort(keys, function(a, b)
		return Weapons[a].Name < Weapons[b].Name
	end)
	g = section(pMe, "PUT IN MY HANDS", true)
	for i, key in keys do
		button(g, string.upper(Weapons[key].Name), function()
			send("give", key)
		end, i)
	end
	local SkinCfg = require(ReplicatedStorage.Shared.Config.Skins)
	g = section(pMe, "SKIN ON THIS GUN", true)
	button(g, "NO SKIN", function()
		send("skin", "None")
	end, 0)
	for i, sk in SkinCfg.List do
		button(g, string.upper(sk.Name), function()
			send("skin", sk.Key)
		end, i)
	end

	-- GIVE (to anyone in the server, saved like a purchase) ----------------------------------------------------------
	local pGive = page("GIVE", 5)
	g = section(pGive, "PLAYER (click to change)")
	local targetId = player.UserId
	local to
	local function showTarget()
		local p = Players:GetPlayerByUserId(targetId)
		to.Text = "TO: " .. string.upper(p and p.Name or player.Name)
	end
	to = button(g, "", function()
		local list = Players:GetPlayers()
		table.sort(list, function(a, b)
			return a.Name:lower() < b.Name:lower()
		end)
		local at = 0
		for i, p in list do
			if p.UserId == targetId then
				at = i
			end
		end
		targetId = list[at % #list + 1].UserId
		showTarget()
	end, 1)
	to.BackgroundColor3 = Color3.fromRGB(70, 60, 30)
	Players.PlayerRemoving:Connect(function(p)
		if p.UserId == targetId then
			targetId = player.UserId
			showTarget()
		end
	end)
	showTarget()
	local function gifts(title: string, items: { { string } })
		local grid = section(pGive, title, true)
		for i, it in items do
			button(grid, it[1], function()
				send("gift", targetId .. "|" .. it[2])
			end, i)
		end
	end
	gifts("CASH", {
		{ "+1,000 CREDITS", "Credits:1000" }, { "+10K CREDITS", "Credits:10000" },
		{ "+10K MONEY", "Money:10000" }, { "+100K MONEY", "Money:100000" },
		{ "+1 SKILL PT", "Skill:1" }, { "+5 SKILL PTS", "Skill:5" },
	})
	local ShopCfg = require(ReplicatedStorage.Shared.Config.Shop)
	local MarketCfg = require(ReplicatedStorage.Shared.Config.Market)
	local perkItems = {}
	for _, it in ShopCfg.Abilities do
		table.insert(perkItems, { string.upper(it.Name), "Item:" .. it.Key })
	end
	for _, it in ShopCfg.Starters do
		if it.Price > 0 then
			table.insert(perkItems, { "UNLOCK " .. string.upper(it.Name), "Item:" .. it.Key })
		end
	end
	gifts("PERKS + STARTERS", perkItems)
	local skinItems = {}
	for _, sk in SkinCfg.List do
		table.insert(skinItems, { string.upper(sk.Name), "Skin:" .. sk.Key })
	end
	gifts("SKINS", skinItems)
	local gloveItems = {}
	for _, gl in MarketCfg.Gloves do
		if gl.Credits ~= 0 then
			table.insert(gloveItems, { string.upper(gl.Name) .. (if gl.Pattern then " " .. string.upper(gl.Pattern) else ""), "Glove:" .. gl.Key })
		end
	end
	gifts("GLOVES", gloveItems)
	local gunItems = {}
	for _, key in keys do
		table.insert(gunItems, { string.upper(Weapons[key].Name), "Weapon:" .. key })
	end
	gifts("GUN (this match)", gunItems)

	-- WORLD -----------------------------------------------------------------------------------------------------------
	local pWorld = page("WORLD", 6)
	local StepCfg = require(ReplicatedStorage.Shared.Config.Footsteps)
	g = section(pWorld, "FOOTSTEPS (everyone)")
	for i, key in { "Boots", "Tactical", "Scuff" } do
		button(g, string.upper(StepCfg.Styles[key].Label), function()
			send("steps", key)
		end, i)
	end
	g = section(pWorld, "DEBUG")
	button(g, "ERRORS (F9)", function()
		send("errors")
	end, 1)

	showTab("ROUND")
	camState()
	hint.Text = "F2 close   ·   F3 freecam   ·   G spawn"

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
	menu()
end
player:GetAttributeChangedSignal("Admin"):Connect(check)
check()

return {}
