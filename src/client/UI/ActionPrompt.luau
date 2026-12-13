-- Our look for every Custom-style ProximityPrompt (repair, doors, debris, box, perk, power, revive).
-- HUD style, no panel: a key box that fills while held, then LABEL + cost on one line, a small
-- dim line under it, and a thin progress line. Attrs Kind/Cost/Label come from the prompt or its
-- parent/grandparent; windows add Planks/MaxPlanks. Cost turns red while you can't afford it.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local gui = require(script.Parent.Hud)

local player = Players.LocalPlayer
local LEFT = Enum.TextXAlignment.Left

local stack = new("Frame", {
	Name = "Prompts",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.45, 0.6),
	Size = UDim2.fromOffset(420, 200),
	BackgroundTransparency = 1,
	Parent = gui,
}, {
	new("UIListLayout", { Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center }),
})
fit(stack)

local function attr(prompt, name)
	local node = prompt
	for _ = 1, 3 do
		if not node then
			return nil
		end
		local v = node:GetAttribute(name)
		if v ~= nil then
			return v
		end
		node = node.Parent
	end
	return nil
end

local function windowOf(prompt)
	local node = prompt.Parent
	while node and node ~= workspace do
		if node:GetAttribute("Planks") ~= nil then
			return node
		end
		node = node.Parent
	end
	return nil
end

local function ownRevive(prompt)
	return player.Character ~= nil and prompt:IsDescendantOf(player.Character)
end

local function keyLabel(prompt, inputType)
	if inputType == Enum.ProximityPromptInputType.Gamepad then
		return nil, UserInputService:GetImageForKeyCode(prompt.GamepadKeyCode)
	elseif inputType == Enum.ProximityPromptInputType.Touch then
		return "TAP"
	end
	local key = UserInputService:GetStringForKeyCode(prompt.KeyboardKeyCode)
	return key ~= "" and key or prompt.KeyboardKeyCode.Name
end

-- outlined text so labels read over bright scenes without a panel behind them
local function text(props)
	props.BackgroundTransparency = 1
	props.FontFace = props.FontFace or Theme.Font
	props.TextXAlignment = props.TextXAlignment or LEFT
	return new("TextLabel", props, { new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.35 }) })
end

local open = {}

local function build(prompt, inputType)
	local row = new("Frame", {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 50),
		BackgroundTransparency = 1,
		Parent = stack,
	}, {
		new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 12),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local scale = new("UIScale", { Parent = row })

	local key = new("TextButton", {
		LayoutOrder = 1,
		AutoButtonColor = false,
		Text = "",
		Size = UDim2.fromOffset(42, 42),
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = row,
	}, { new("UIStroke", { Color = Theme.Khaki, Thickness = 1.5 }) })
	local fill = new("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 0),
		BackgroundColor3 = Theme.Khaki,
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Parent = key,
	})
	local keyText, image = keyLabel(prompt, inputType)
	if image then
		new("ImageLabel", { Image = image, BackgroundTransparency = 1, Position = UDim2.fromOffset(7, 7), Size = UDim2.fromOffset(28, 28), Parent = key })
	else
		new("TextLabel", {
			Text = keyText,
			FontFace = Theme.Font,
			TextSize = #keyText > 1 and 15 or 24,
			TextColor3 = Theme.Text,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 2,
			Parent = key,
		})
	end

	local column = new("Frame", {
		LayoutOrder = 2,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 46),
		BackgroundTransparency = 1,
		Parent = row,
	})
	local top = new("Frame", {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 26),
		BackgroundTransparency = 1,
		Parent = column,
	}, {
		new("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			Padding = UDim.new(0, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local action = text({ LayoutOrder = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 26), TextSize = 27, TextColor3 = Theme.Text, Parent = top })
	local cost = text({ LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 26), TextSize = 27, TextColor3 = Theme.Khaki, Parent = top })
	local info = text({
		FontFace = Theme.Body,
		AutomaticSize = Enum.AutomaticSize.X,
		Position = UDim2.fromOffset(0, 27),
		Size = UDim2.fromOffset(0, 17),
		TextSize = 17,
		TextColor3 = Theme.Dim,
		Parent = column,
	})
	local track = new("Frame", {
		Position = UDim2.fromOffset(0, 45),
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = Theme.Text,
		BackgroundTransparency = 0.85,
		BorderSizePixel = 0,
		Parent = column,
	})
	local bar = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.Khaki, BorderSizePixel = 0, Parent = track })

	local entry = { row = row, connections = {} }
	local window = windowOf(prompt)
	local lastPlanks

	local function pulse()
		scale.Scale = 1.08
		TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	entry.pulse = pulse

	local function refresh()
		local label = attr(prompt, "Label")
		local price = tonumber(attr(prompt, "Cost"))
		-- wall buy you already carry: it sells ammo instead
		local gun = attr(prompt, "Kind") == "WallBuy" and attr(prompt, "Weapon")
		local owned = gun and (player:GetAttribute("Slot1") == gun or player:GetAttribute("Slot2") == gun)
		if owned then
			label = tostring(label) .. " AMMO"
			price = tonumber(attr(prompt, "Refill"))
		end
		action.Text = tostring(label or (prompt.ActionText ~= "" and prompt.ActionText) or "Repair"):upper()
		-- a mystery box gun someone else rolled (user 2026-12-04): shown, but only the buyer can take it (Services/Box)
		local buyer = attr(prompt, "Buyer")
		local notMine = attr(prompt, "Kind") == "BoxTake" and buyer ~= nil and buyer ~= player.UserId
		if notMine then
			price = nil
		end

		local paid = price ~= nil and price > 0
		local short = paid and (player:GetAttribute("Points") or 0) < price
		cost.Visible = paid
		cost.Text = paid and tostring(price) or ""
		cost.TextColor3 = short and Theme.Red or Theme.Khaki

		local planks = window and window:GetAttribute("Planks")
		if lastPlanks and planks and planks > lastPlanks then
			pulse()
		end
		lastPlanks = planks
		info.TextColor3 = short and Theme.Red or Theme.Dim
		if notMine then
			info.Text = "NOT YOURS"
			info.TextColor3 = Theme.Red
		elseif planks then
			info.Text = ("PLANKS %d/%d"):format(planks, window:GetAttribute("MaxPlanks") or 6)
		elseif short then
			info.Text = "NOT ENOUGH POINTS"
		elseif owned then
			info.Text = "REFILL AMMO"
		elseif gun then
			info.Text = "BUY WEAPON"
		elseif attr(prompt, "Kind") == "Revive" then
			info.Text = "HOLD TO REVIVE"
		else
			info.Text = prompt.ObjectText:upper()
		end
		info.Visible = info.Text ~= ""
	end
	refresh()
	for _, name in { "Points", "Slot1", "Slot2" } do
		table.insert(entry.connections, player:GetAttributeChangedSignal(name):Connect(refresh))
	end
	if window then
		table.insert(entry.connections, window:GetAttributeChangedSignal("Planks"):Connect(refresh))
	end
	-- an info line that changes on its own (Map 2 vault door KEY PARTS n/4) redraws too
	table.insert(entry.connections, prompt:GetPropertyChangedSignal("ObjectText"):Connect(refresh))
	local node = prompt
	for _ = 1, 3 do
		if node then
			for _, name in { "Cost", "Label", "Refill", "Buyer", "Kind" } do
				table.insert(entry.connections, node:GetAttributeChangedSignal(name):Connect(refresh))
			end
			node = node.Parent
		end
	end

	-- touch / click: the key box is the button
	local pressed = false
	key.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			pressed = true
			prompt:InputHoldBegin()
		end
	end)
	key.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			pressed = false
			prompt:InputHoldEnd()
		end
	end)

	local function held()
		return pressed
			or UserInputService:IsKeyDown(prompt.KeyboardKeyCode)
			or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, prompt.GamepadKeyCode)
	end

	function entry.hold(on)
		-- the hold "ends" when the prompt triggers, but repair keeps going while the key stays down
		if not on and held() then
			task.spawn(function()
				while held() and row.Parent do
					task.wait(0.05)
				end
				if row.Parent then
					entry.hold(false)
				end
			end)
			return
		end
		local time = on and math.max(prompt.HoldDuration, 0.05) or 0.12
		local style = TweenInfo.new(time, Enum.EasingStyle.Linear)
		TweenService:Create(fill, style, { Size = UDim2.fromScale(1, on and 1 or 0) }):Play()
		TweenService:Create(bar, style, { Size = UDim2.fromScale(on and 1 or 0, 1) }):Play()
	end

	scale.Scale = 0.9
	TweenService:Create(scale, Theme.Quick, { Scale = 1 }):Play()
	return entry
end

ProximityPromptService.PromptShown:Connect(function(prompt, inputType)
	if prompt.Style ~= Enum.ProximityPromptStyle.Custom or open[prompt] then
		return
	end
	-- the revive prompt on your own downed body: hide it and don't let E trigger it
	if ownRevive(prompt) then
		prompt.Enabled = false
		return
	end
	open[prompt] = build(prompt, inputType)
end)

ProximityPromptService.PromptHidden:Connect(function(prompt)
	local entry = open[prompt]
	if entry then
		open[prompt] = nil
		for _, c in entry.connections do
			c:Disconnect()
		end
		entry.row:Destroy()
	end
end)

ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
	if open[prompt] then
		open[prompt].hold(true)
	end
end)

ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt)
	if open[prompt] then
		open[prompt].hold(false)
	end
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if open[prompt] then
		open[prompt].pulse()
	end
end)

return stack
