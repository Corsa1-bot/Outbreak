-- Top-centre row: one icon per running timed power-up (Workspace attr PowerUp<Id> = end time),
-- seconds under it and a draining line; blinks for the last 5 s.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Drops = require(ReplicatedStorage.Shared.Config.Drops)
local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local icon = require(script.Parent.DropIcon)
local gui = require(script.Parent.Hud)

local row = new("Frame", {
	Name = "PowerUps",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0.035),
	Size = UDim2.fromOffset(600, 110),
	BackgroundTransparency = 1,
	Parent = gui,
}, {
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 14),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})
fit(row)

local slots = {} -- [id] = { frame, view, secs, bar }

local function slot(id: string)
	local p = Drops.PowerUps[id]
	local colour = Drops.RarityColor[p.Rarity]
	local frame = new("Frame", { Size = UDim2.fromOffset(72, 104), BackgroundTransparency = 1, LayoutOrder = p.Weight, Parent = row })
	local view = new("ViewportFrame", { Size = UDim2.fromOffset(72, 72), Parent = frame })
	icon(view, "PowerUp", id, p.Rarity)
	local secs = new("TextLabel", {
		FontFace = Theme.Font,
		TextSize = 22,
		TextColor3 = Theme.Text,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 70),
		Size = UDim2.fromOffset(72, 24),
		Parent = frame,
	}, { new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.45 }) })
	local track = new("Frame", {
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(10, 98),
		Size = UDim2.fromOffset(52, 4),
		Parent = frame,
	})
	local bar = new("Frame", { BackgroundColor3 = colour, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = track })
	return { frame = frame, view = view, secs = secs, bar = bar }
end

local running = false

local function update(): boolean
	local now = workspace:GetServerTimeNow()
	local any = false
	for id, p in Drops.PowerUps do
		local left = (workspace:GetAttribute("PowerUp" .. id) or 0) - now
		local s = slots[id]
		if left > 0 then
			any = true
			s = s or slot(id)
			slots[id] = s
			s.secs.Text = tostring(math.ceil(left))
			s.bar.Size = UDim2.fromScale(math.clamp(left / p.Duration, 0, 1), 1)
			local hidden = left < 5 and (left * 4) % 1 < 0.35
			s.view.ImageTransparency = hidden and 0.75 or 0
		elseif s then
			s.frame:Destroy()
			slots[id] = nil
		end
	end
	return any
end

local function run()
	if running then
		return
	end
	running = true
	task.spawn(function()
		while update() do
			task.wait(0.1)
		end
		running = false
	end)
end

for id in Drops.PowerUps do
	workspace:GetAttributeChangedSignal("PowerUp" .. id):Connect(run)
end
run()

return row
