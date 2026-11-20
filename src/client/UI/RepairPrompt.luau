-- Our own look for Custom-style ProximityPrompts (window repair): key box, action text,
-- hold-progress fill and a planks N/6 readout from the window's Planks/MaxPlanks attributes.
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local gui = require(script.Parent.Hud)

local LEFT = Enum.TextXAlignment.Left

local stack = new("Frame", {
	Name = "Prompts",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.45, 0.6),
	Size = UDim2.fromOffset(300, 200),
	BackgroundTransparency = 1,
	Parent = gui,
}, {
	new("UIListLayout", { Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center }),
})
fit(stack)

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

local function keyLabel(prompt, inputType)
	if inputType == Enum.ProximityPromptInputType.Gamepad then
		return nil, UserInputService:GetImageForKeyCode(prompt.GamepadKeyCode)
	elseif inputType == Enum.ProximityPromptInputType.Touch then
		return "TAP"
	end
	local key = UserInputService:GetStringForKeyCode(prompt.KeyboardKeyCode)
	return key ~= "" and key or prompt.KeyboardKeyCode.Name
end

local open = {}

local function build(prompt, inputType)
	local box = new("Frame", {
		Size = UDim2.fromOffset(260, 64),
		BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		Parent = stack,
	}, { new("UIStroke", { Color = Theme.Text, Transparency = 0.85 }) })

	local key = new("TextButton", {
		AutoButtonColor = false,
		Text = "",
		Position = UDim2.fromOffset(10, 10),
		Size = UDim2.fromOffset(44, 44),
		BackgroundColor3 = Theme.Ink,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = box,
	}, { new("UIStroke", { Color = Theme.Khaki, Thickness = 1.5 }) })
	local fill = new("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 0),
		BackgroundColor3 = Theme.Khaki,
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		Parent = key,
	})
	local text, image = keyLabel(prompt, inputType)
	if image then
		new("ImageLabel", { Image = image, BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(28, 28), Parent = key })
	else
		new("TextLabel", {
			Text = text,
			FontFace = Theme.Font,
			TextSize = #text > 1 and 16 or 26,
			TextColor3 = Theme.Text,
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Parent = key,
		})
	end

	local action = new("TextLabel", {
		Text = (prompt.ActionText ~= "" and prompt.ActionText or "Repair"):upper(),
		FontFace = Theme.Font,
		TextSize = 24,
		TextColor3 = Theme.Text,
		TextXAlignment = LEFT,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(68, 8),
		Size = UDim2.fromOffset(180, 28),
		Parent = box,
	})
	local planks = new("TextLabel", {
		FontFace = Theme.Body,
		TextSize = 16,
		TextColor3 = Theme.Dim,
		TextXAlignment = LEFT,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(68, 36),
		Size = UDim2.fromOffset(180, 20),
		Parent = box,
	})
	local bar = new("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(0, 0, 0, 3),
		BackgroundColor3 = Theme.Khaki,
		BorderSizePixel = 0,
		Parent = box,
	})

	local entry = { box = box, connections = {} }
	local window = windowOf(prompt)
	local last
	local function refresh()
		local n = window and window:GetAttribute("Planks")
		if last and n and n > last then
			entry.pulse()
		end
		last = n
		local max = window and (window:GetAttribute("MaxPlanks") or 6)
		planks.Visible = n ~= nil
		planks.Text = n and ("PLANKS %d/%d"):format(n, max) or ""
		action.Text = (prompt.ActionText ~= "" and prompt.ActionText or "Repair"):upper()
	end
	refresh()
	if window then
		table.insert(entry.connections, window:GetAttributeChangedSignal("Planks"):Connect(refresh))
	end
	table.insert(entry.connections, prompt:GetPropertyChangedSignal("ActionText"):Connect(refresh))

	-- touch: the key box is the button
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
		-- the hold "ends" when the prompt triggers, but the server keeps repairing while the key
		-- stays down: keep the box full until it's really released
		if not on and held() then
			task.spawn(function()
				while held() and box.Parent do
					task.wait(0.05)
				end
				if box.Parent then
					entry.hold(false)
				end
			end)
			return
		end
		local time = on and prompt.HoldDuration or 0.12
		TweenService:Create(fill, TweenInfo.new(time, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, on and 1 or 0) }):Play()
		TweenService:Create(bar, TweenInfo.new(time, Enum.EasingStyle.Linear), { Size = UDim2.new(on and 1 or 0, 0, 0, 3) }):Play()
	end

	-- the server keeps repairing while the key stays held; flash once per plank
	function entry.pulse()
		box.BackgroundColor3 = Theme.Khaki
		TweenService:Create(box, Theme.Fade, { BackgroundColor3 = Theme.Panel }):Play()
	end

	box.Size = UDim2.fromOffset(240, 58)
	TweenService:Create(box, Theme.Quick, { Size = UDim2.fromOffset(260, 64) }):Play()
	return entry
end

ProximityPromptService.PromptShown:Connect(function(prompt, inputType)
	if prompt.Style ~= Enum.ProximityPromptStyle.Custom or open[prompt] then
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
		entry.box:Destroy()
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
