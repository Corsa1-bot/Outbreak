-- Party page: share code, squad list with ready states, host START / member READY,
-- join by code, and invite lists (FRIENDS online, players IN THIS SERVER).
local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")

local UI = script.Parent.Parent
local Theme = require(UI.Theme)
local new = require(UI.New)
local W = require(UI.Widgets)
local Notice = require(UI.Notice)
local Net = require(UI.Parent.Net)
local Play = require(game:GetService("ReplicatedStorage").Shared.Config.Play)

local player = Players.LocalPlayer
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

local PartyPage = {}
local party -- last snapshot from the server
local tab = "Friends"
local friendsCache, friendsAt = nil, -math.huge

local function label(parent, text, x, y, w)
	return W.text({
		Text = text,
		TextSize = 22,
		TextColor3 = Theme.Dim,
		TextXAlignment = LEFT,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w or 400, 28),
		Parent = parent,
	})
end

local function codeBox(props)
	return new("TextBox", {
		Text = props.Text or "",
		PlaceholderText = props.PlaceholderText or "",
		PlaceholderColor3 = Theme.Dim,
		ClearTextOnFocus = false,
		TextEditable = props.TextEditable ~= false,
		FontFace = Theme.Font,
		TextSize = props.TextSize,
		TextColor3 = Theme.Khaki,
		TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Center,
		Position = props.Position,
		Size = props.Size,
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = props.BackgroundTransparency or 0.2,
		BorderSizePixel = 0,
		Parent = props.Parent,
	})
end

local function isHost()
	return party ~= nil and party.hostId == player.UserId
end

local function inParty(userId)
	for _, m in (party and party.members) or {} do
		if m.userId == userId then
			return true
		end
	end
	return false
end

-- Row sizes: PC (1080p page) and phone (760x360 canvas) ------------------------
local PC_ROW = { w = 760, h = 76, avatar = 60, ax = 10, textX = 92, lineW = 460, waiting = 22, name = 30, badge = 18, badgeW = 56, badgeH = 24, ready = 24, readyW = 160, kickW = 90, kickH = 40, kick = 18 }
local PHONE_ROW = { w = 400, h = 50, avatar = 38, ax = 6, textX = 54, lineW = 130, waiting = 16, name = 20, badge = 14, badgeW = 42, badgeH = 20, ready = 16, readyW = 100, kickW = 72, kickH = 40, kick = 15 }
local PC_LIST = { textW = 500, h = 72, avatar = 56, textX = 84, name = 26, nameY = 8, nameH = 32, status = 18, statusY = 40, statusH = 24, action = 20, actionW = 140, actionH = 48 }
local PHONE_LIST = { h = 54, avatar = 40, textX = 56, name = 18, nameY = 6, nameH = 22, status = 14, statusY = 28, statusH = 18, action = 16, actionW = 100, actionH = 44 }

-- Squad rows ---------------------------------------------------------------

local squadRows = {}
local function memberRow(parent, y, member, d)
	local row = W.panel({ Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(d.w, d.h), Parent = parent })
	if not member then
		row.BackgroundTransparency = 0.6
		W.text({
			Text = "WAITING FOR PLAYER",
			TextSize = d.waiting,
			TextColor3 = Theme.Dim,
			TextTransparency = 0.3,
			TextXAlignment = LEFT,
			Position = UDim2.fromOffset(d.textX, 0),
			Size = UDim2.fromOffset(400, d.h),
			Parent = row,
		})
		return row
	end
	local pad = (d.h - d.avatar) / 2
	W.avatar(member.userId, { Position = UDim2.fromOffset(d.ax, pad), Size = UDim2.fromOffset(d.avatar, d.avatar), Parent = row })
	local host = member.userId == party.hostId
	local line = new("Frame", {
		Position = UDim2.fromOffset(d.textX, 0),
		Size = UDim2.fromOffset(d.lineW, d.h),
		BackgroundTransparency = 1,
		Parent = row,
	}, {
		new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 12),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	W.text({ Text = member.name:upper(), TextSize = d.name, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, d.h), Parent = line })
	if host then
		local badge = W.text({ Text = "HOST", TextSize = d.badge, TextColor3 = Theme.Ink, LayoutOrder = 1, Size = UDim2.fromOffset(d.badgeW, d.badgeH), Parent = line })
		badge.BackgroundTransparency = 0
		badge.BackgroundColor3 = Theme.Khaki
	end
	local ready = member.ready or host
	W.text({
		Text = if ready then "READY" else "NOT READY",
		TextSize = d.ready,
		TextColor3 = if ready then Theme.Khaki else Theme.Dim,
		TextXAlignment = RIGHT,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, if isHost() and not host then -(d.kickW + 40) else -24, 0, 0),
		Size = UDim2.fromOffset(d.readyW, d.h),
		Parent = row,
	})
	if isHost() and not host then
		local kick = W.button({ Text = "KICK", TextSize = d.kick, Size = UDim2.fromOffset(d.kickW, d.kickH), Position = UDim2.new(1, -(d.kickW + 20), 0, (d.h - d.kickH) / 2), Parent = row })
		kick.Activated:Connect(function()
			Net.fire("Party", "Kick", member.userId)
		end)
	end
	return row
end

-- Invite list rows ------------------------------------------------------------

local function listRow(list, order, userId, name, status, action, onAction, d)
	local row = W.panel({ LayoutOrder = order, Size = UDim2.new(1, -12, 0, d.h), Parent = list })
	local pad = (d.h - d.avatar) / 2
	W.avatar(userId, { Position = UDim2.fromOffset(pad + 2, pad), Size = UDim2.fromOffset(d.avatar, d.avatar), Parent = row })
	W.text({
		Text = name:upper(),
		TextSize = d.name,
		TextXAlignment = LEFT,
		Position = UDim2.fromOffset(d.textX, d.nameY),
		Size = if d.textW then UDim2.fromOffset(d.textW, d.nameH) else UDim2.new(1, -(d.textX + d.actionW + 20), 0, d.nameH),
		Parent = row,
	})
	W.text({
		Text = status,
		FontFace = Theme.Body,
		TextSize = d.status,
		TextColor3 = Theme.Dim,
		TextXAlignment = LEFT,
		Position = UDim2.fromOffset(d.textX, d.statusY),
		Size = if d.textW then UDim2.fromOffset(d.textW, d.statusH) else UDim2.new(1, -(d.textX + d.actionW + 20), 0, d.statusH),
		Parent = row,
	})
	if action then
		local b = W.button({ Text = action, TextSize = d.action, Primary = onAction ~= nil, Size = UDim2.fromOffset(d.actionW, d.actionH), Position = UDim2.new(1, -(d.actionW + 16), 0, (d.h - d.actionH) / 2), Parent = row })
		b:SetAttribute("Disabled", onAction == nil)
		b.Activated:Connect(function()
			if onAction then
				onAction(b)
			end
		end)
	end
end

local function getFriends()
	if friendsCache and os.clock() - friendsAt < 20 then
		return friendsCache
	end
	local ok, list = pcall(function()
		return player:GetFriendsOnlineAsync(50)
	end)
	if not ok then
		ok, list = pcall(player.GetFriendsOnline, player, 50)
	end
	friendsCache, friendsAt = if ok then list else {}, os.clock()
	return friendsCache
end

local function inviteOutside(userId, button)
	task.spawn(function()
		local ok, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, player, userId)
		if not ok or not can then
			Notice.toast("CAN'T INVITE THAT PLAYER", true)
			return
		end
		local options = Instance.new("ExperienceInviteOptions")
		options.InviteUser = userId
		options.PromptMessage = "Join my Outbreak party! Code " .. (party and party.code or "")
		pcall(SocialService.PromptGameInvite, SocialService, player, options)
		button:SetAttribute("Disabled", true)
	end)
end

local function invite(userId, button)
	Net.fire("Party", "Invite", userId)
	button:SetAttribute("Disabled", true)
end

-- targets = { { list, empty, d } } (the PC page's and the phone's): one fetch fills both
local listGen = 0
local function fillList(targets)
	listGen += 1
	local gen = listGen
	local function each(fn)
		for _, t in targets do
			fn(t)
		end
	end
	each(function(t)
		for _, c in t.list:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
	end)
	local function listRows(...)
		local args = table.pack(...)
		each(function(t)
			listRow(t.list, args[1], args[2], args[3], args[4], args[5], args[6], t.d)
		end)
	end
	local function setEmpty(text, visible)
		each(function(t)
			if text then
				t.empty.Text = text
			end
			if visible ~= nil then
				t.empty.Visible = visible
			end
		end)
	end
	local n = 0
	if tab == "Server" then
		for _, p in Players:GetPlayers() do
			if p ~= player then
				n += 1
				local mine = inParty(p.UserId)
				listRows(n, p.UserId, p.DisplayName, "IN THIS SERVER", if mine then "IN PARTY" else "INVITE", if mine then nil else function(b)
					invite(p.UserId, b)
				end)
			end
		end
		setEmpty("NOBODY ELSE IS IN THIS SERVER")
	else
		setEmpty("LOADING FRIENDS...", true)
		local friends = getFriends()
		if gen ~= listGen then
			return
		end
		for _, f in friends do
			n += 1
			local id = f.VisitorId
			local here = Players:GetPlayerByUserId(id)
			local inGame = f.PlaceId == game.PlaceId and f.GameId and f.GameId ~= game.JobId
			local status, action, fn
			if inParty(id) then
				status, action = "IN YOUR PARTY", "IN PARTY"
			elseif here then
				status, action, fn = "IN THIS SERVER", "INVITE", function(b)
					invite(id, b)
				end
			elseif inGame then
				status, action, fn = "PLAYING OUTBREAK", "JOIN", function()
					Net.fire("Party", "Follow", f.GameId)
				end
			else
				status, action, fn = (f.LastLocation or "ONLINE"):upper(), "INVITE", function(b)
					inviteOutside(id, b)
				end
			end
			listRows(n, id, f.DisplayName or f.UserName or "?", status, action, fn)
		end
		setEmpty("NO FRIENDS ONLINE")
	end
	setEmpty(nil, n == 0)
end

-- Build ----------------------------------------------------------------------

-- onStart() (host), onBack()
function PartyPage.build(root, onStart, onBack)
	local page, content, back, title = W.page(root, "PARTY")
	back.Activated:Connect(onBack)
	-- phone (760x360): top bar BACK / PARTY / the code; left the squad + LEAVE / START; right the invite tabs + list
	-- and the join row. No COPY on a phone: the code box itself can be long-pressed.
	local phone, phoneBack, phoneTitle = W.phone(page, content, "PARTY")
	phoneBack.Activated:Connect(onBack)
	phoneTitle.Size = UDim2.fromOffset(250, 48)
	W.text({ Text = "CODE", FontFace = Theme.Body, TextSize = 16, TextColor3 = Theme.Dim, TextXAlignment = RIGHT, Position = UDim2.fromOffset(470, 0), Size = UDim2.fromOffset(80, 48), Parent = phone })
	local phoneCode = codeBox({ TextEditable = false, TextSize = 34, TextXAlignment = RIGHT, BackgroundTransparency = 1, Position = UDim2.fromOffset(560, 0), Size = UDim2.fromOffset(200, 48), Parent = phone })
	local phoneSquadLabel = W.text({ Text = "", TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = LEFT, Position = UDim2.fromOffset(0, 60), Size = UDim2.fromOffset(140, 24), Parent = phone })
	local phoneStatus = W.text({ Text = "", FontFace = Theme.Body, TextSize = 15, TextColor3 = Theme.Khaki, TextXAlignment = RIGHT, Position = UDim2.fromOffset(140, 60), Size = UDim2.fromOffset(260, 24), Parent = phone })
	local phoneSquad = new("Frame", { Position = UDim2.fromOffset(0, 88), Size = UDim2.fromOffset(400, 212), BackgroundTransparency = 1, Parent = phone })

	-- left: code + squad
	label(content, "PARTY CODE", 90, 214)
	local codePanel = W.panel({ Position = UDim2.fromOffset(90, 246), Size = UDim2.fromOffset(760, 100), Parent = content })
	local code = codeBox({
		TextEditable = false,
		TextSize = 72,
		TextXAlignment = LEFT,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(28, 0),
		Size = UDim2.fromOffset(520, 100),
		Parent = codePanel,
	})
	local copy = W.button({ Text = "COPY", Size = UDim2.fromOffset(160, 56), Position = UDim2.fromOffset(578, 22), Parent = codePanel })
	local copyHint = label(content, "", 90, 352, 760)
	copy.Activated:Connect(function()
		-- Roblox has no clipboard API: select the code so Ctrl+C (or long-press on phones) copies it
		code:CaptureFocus()
		code.SelectionStart = 1
		code.CursorPosition = #code.Text + 1
		copyHint.Text = "CODE SELECTED, PRESS CTRL+C TO COPY"
		task.delay(3, function()
			copyHint.Text = ""
		end)
	end)

	local squadLabel = label(content, "SQUAD", 90, 392)
	local squad = new("Frame", { Position = UDim2.fromOffset(90, 424), Size = UDim2.fromOffset(760, 360), BackgroundTransparency = 1, Parent = content })
	local status = W.text({
		Text = "",
		TextSize = 24,
		TextColor3 = Theme.Khaki,
		TextXAlignment = LEFT,
		Position = UDim2.fromOffset(90, 880),
		Size = UDim2.fromOffset(760, 30),
		Parent = content,
	})

	local leave = W.button({ Text = "LEAVE PARTY", Size = UDim2.fromOffset(240, 56), Position = UDim2.fromOffset(310, 950), Parent = content })
	local phoneLeave = W.button({ Text = "LEAVE", TextSize = 20, Size = UDim2.fromOffset(130, 52), Position = UDim2.fromOffset(0, 308), Parent = phone })
	local function leaveParty()
		Net.fire("Party", "Leave")
	end
	leave.Activated:Connect(leaveParty)
	phoneLeave.Activated:Connect(leaveParty)
	local action, actionLabel = W.button({ Text = "START", Primary = true, TextSize = 32, Size = UDim2.fromOffset(280, 72), Position = UDim2.fromOffset(570, 942), Parent = content })
	local phoneAction, phoneActionLabel = W.button({ Text = "START", Primary = true, TextSize = 26, Size = UDim2.fromOffset(258, 52), Position = UDim2.fromOffset(142, 308), Parent = phone })
	local function act()
		if not party or action:GetAttribute("Disabled") then
			return
		end
		if isHost() then
			onStart()
		else
			local me
			for _, m in party.members do
				if m.userId == player.UserId then
					me = m
				end
			end
			Net.fire("Party", "Ready", not (me and me.ready))
		end
	end
	action.Activated:Connect(act)
	phoneAction.Activated:Connect(act)

	-- right: join by code + invite lists
	label(content, "JOIN BY CODE", 1010, 214)
	local function joinRow(parent, boxProps, joinProps)
		boxProps.PlaceholderText = "CODE"
		boxProps.Parent = parent
		local joinBox = codeBox(boxProps)
		new("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Theme.Text, Transparency = 0.75, Parent = joinBox })
		joinBox:GetPropertyChangedSignal("Text"):Connect(function()
			local clean = joinBox.Text:upper():gsub("[^%w]", ""):sub(1, Play.CodeLength)
			if clean ~= joinBox.Text then
				joinBox.Text = clean
			end
		end)
		joinProps.Text, joinProps.Primary, joinProps.Parent = "JOIN", true, parent
		local join = W.button(joinProps)
		join.Activated:Connect(function()
			if #joinBox.Text > 0 then
				Net.fire("Party", "Join", joinBox.Text)
				joinBox.Text = ""
			end
		end)
	end
	joinRow(content, { TextSize = 40, Position = UDim2.fromOffset(1010, 246), Size = UDim2.fromOffset(560, 100) }, { Size = UDim2.fromOffset(240, 100), Position = UDim2.fromOffset(1590, 246) })
	joinRow(phone, { TextSize = 26, Position = UDim2.fromOffset(420, 308), Size = UDim2.fromOffset(200, 52) }, { TextSize = 22, Size = UDim2.fromOffset(128, 52), Position = UDim2.fromOffset(632, 308) })

	local tabs = {}
	local list = new("ScrollingFrame", {
		Position = UDim2.fromOffset(1010, 450),
		Size = UDim2.fromOffset(820, 470),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = Theme.Dim,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = content,
	}, { new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
	local empty = W.text({
		Text = "",
		TextSize = 22,
		TextColor3 = Theme.Dim,
		Position = UDim2.fromOffset(1010, 470),
		Size = UDim2.fromOffset(820, 60),
		Parent = content,
	})
	local phoneList = new("ScrollingFrame", {
		Position = UDim2.fromOffset(420, 108),
		Size = UDim2.fromOffset(340, 190),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = Theme.Dim,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = phone,
	}, { new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
	local phoneEmpty = W.text({
		Text = "",
		TextSize = 16,
		TextColor3 = Theme.Dim,
		TextWrapped = true,
		Position = UDim2.fromOffset(420, 120),
		Size = UDim2.fromOffset(340, 50),
		Parent = phone,
	})
	local targets = { { list = list, empty = empty, d = PC_LIST }, { list = phoneList, empty = phoneEmpty, d = PHONE_LIST } }

	local function refreshList()
		for _, t in tabs do
			t.label.TextColor3 = if t.name == tab then Theme.Text else Theme.Dim
			t.line.Visible = t.name == tab
		end
		task.spawn(fillList, targets)
	end
	for i, info in { { "Friends", "FRIENDS" }, { "Server", "IN THIS SERVER" } } do
		local b = new("TextButton", {
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(1010 + (i - 1) * 240, 384),
			Size = UDim2.fromOffset(220, 50),
			Parent = content,
		})
		local l = W.text({ Text = info[2], TextSize = 26, TextXAlignment = LEFT, Size = UDim2.fromScale(1, 1), Parent = b })
		local line = new("Frame", { Position = UDim2.new(0, 0, 1, -3), Size = UDim2.new(0, 60, 0, 3), BackgroundColor3 = Theme.Khaki, BorderSizePixel = 0, Parent = b })
		table.insert(tabs, { name = info[1], label = l, line = line })
		b.Activated:Connect(function()
			tab = info[1]
			refreshList()
		end)
		-- phone tab: 108 px each, 46 px tall, REFRESH after them
		local pb = new("TextButton", {
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(420 + (i - 1) * 116, 56),
			Size = UDim2.fromOffset(108, 46),
			Parent = phone,
		})
		local pl = W.text({ Text = if info[1] == "Server" then "IN SERVER" else info[2], TextSize = 20, TextXAlignment = LEFT, Size = UDim2.fromScale(1, 1), Parent = pb })
		local pline = new("Frame", { Position = UDim2.new(0, 0, 1, -3), Size = UDim2.new(0, 44, 0, 3), BackgroundColor3 = Theme.Khaki, BorderSizePixel = 0, Parent = pb })
		table.insert(tabs, { name = info[1], label = pl, line = pline })
		pb.Activated:Connect(function()
			tab = info[1]
			refreshList()
		end)
	end
	local refresh = W.button({ Text = "REFRESH", TextSize = 18, Size = UDim2.fromOffset(120, 40), Position = UDim2.fromOffset(1710, 390), Parent = content })
	local phoneRefresh = W.button({ Text = "REFRESH", TextSize = 16, Size = UDim2.fromOffset(100, 46), Position = UDim2.fromOffset(660, 56), Parent = phone })
	local function reload()
		friendsAt = -math.huge
		refreshList()
	end
	refresh.Activated:Connect(reload)
	phoneRefresh.Activated:Connect(reload)
	Players.PlayerAdded:Connect(function()
		if page.Visible and tab == "Server" then
			refreshList()
		end
	end)
	Players.PlayerRemoving:Connect(function()
		if page.Visible and tab == "Server" then
			task.defer(refreshList)
		end
	end)

	function PartyPage.render(snapshot)
		party = snapshot
		if not party then
			return
		end
		title.Text = if party.mode == "Coop" then "CO-OP PARTY" else "PARTY"
		phoneTitle.Text = if party.mode == "Coop" then "CO-OP" else "PARTY"
		code.Text = party.code
		phoneCode.Text = party.code
		squadLabel.Text = ("SQUAD %d/%d"):format(#party.members, party.max)
		phoneSquadLabel.Text = squadLabel.Text
		for _, r in squadRows do
			r:Destroy()
		end
		table.clear(squadRows)
		-- phone rows share 212 px: 4 rows of 50 (2 rows of a co-op party get the same size, top-aligned)
		for i = 1, party.max do
			table.insert(squadRows, memberRow(squad, (i - 1) * 86, party.members[i], PC_ROW))
			table.insert(squadRows, memberRow(phoneSquad, (i - 1) * 54, party.members[i], PHONE_ROW))
		end

		local allReady, me = true, nil
		for _, m in party.members do
			if m.userId == player.UserId then
				me = m
			end
			if not m.ready and m.userId ~= party.hostId then
				allReady = false
			end
		end
		if isHost() then
			actionLabel.Text = "START"
			action:SetAttribute("Disabled", not allReady or party.status == "Launching")
			status.Text = if party.status == "Launching" then "STARTING..." elseif allReady then "" else "WAITING FOR EVERYONE TO READY UP"
		else
			actionLabel.Text = if me and me.ready then "UNREADY" else "READY"
			action:SetAttribute("Disabled", party.status == "Launching")
			status.Text = if party.status == "Picking" then "HOST IS PICKING A MAP"
				elseif party.status == "Launching" then "STARTING..."
				else "WAITING FOR THE HOST TO START"
		end
		phoneActionLabel.Text = actionLabel.Text
		phoneAction:SetAttribute("Disabled", action:GetAttribute("Disabled"))
		phoneStatus.Text = if party.status == "Picking" then "HOST PICKING A MAP"
			elseif status.Text == "WAITING FOR EVERYONE TO READY UP" then "WAITING FOR READY"
			elseif status.Text == "WAITING FOR THE HOST TO START" then "WAITING FOR HOST"
			else status.Text
		if page.Visible then
			refreshList()
		end
	end

	page:GetPropertyChangedSignal("Visible"):Connect(function()
		if page.Visible then
			refreshList()
		end
	end)

	PartyPage.page = page
	return page
end

return PartyPage
