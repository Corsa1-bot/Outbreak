-- Screen blood: red edge vignette (stronger on the side the hit came from, constant at low
-- health) plus blood blobs that run down and fade. Driven by PlayerHurt.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Parent.UI.Theme)
local new = require(script.Parent.Parent.UI.New)
local Net = require(script.Parent.Parent.Net)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Settings = require(script.Parent.Parent.Settings)

local player = Players.LocalPlayer
local MAX_BLOBS = 14

local gui = new("ScreenGui", {
	Name = "ScreenBlood",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 5,
	ScreenInsets = Enum.ScreenInsets.None,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

-- edges: left, right, top, bottom; gradient runs from the screen edge inward
local edges = {}
for _, e in {
	{ side = "left", size = UDim2.fromScale(0.32, 1), pos = UDim2.fromScale(0, 0), anchor = Vector2.zero, rot = 0 },
	{ side = "right", size = UDim2.fromScale(0.32, 1), pos = UDim2.fromScale(1, 0), anchor = Vector2.new(1, 0), rot = 180 },
	{ side = "top", size = UDim2.fromScale(1, 0.32), pos = UDim2.fromScale(0, 0), anchor = Vector2.zero, rot = 90 },
	{ side = "bottom", size = UDim2.fromScale(1, 0.32), pos = UDim2.fromScale(0, 1), anchor = Vector2.new(0, 1), rot = 270 },
} do
	local frame = new("Frame", {
		Size = e.size,
		Position = e.pos,
		AnchorPoint = e.anchor,
		BackgroundColor3 = Theme.Blood,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = gui,
	}, {
		new("UIGradient", {
			Rotation = e.rot,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.5, 0.65),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}),
	})
	edges[e.side] = { frame = frame, hit = 0, shown = -1 }
end

local blobs = {}

local function blob(side)
	if #blobs >= MAX_BLOBS then
		table.remove(blobs, 1):Destroy()
	end
	local size = math.random(50, 150)
	local x = side == "left" and math.random() * 0.22 or side == "right" and 1 - math.random() * 0.22 or math.random()
	local y = side == "top" and math.random() * 0.25 or side == "bottom" and 1 - math.random() * 0.25 or math.random()
	local frame = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(x, y),
		Size = UDim2.fromOffset(size, size * (0.8 + math.random() * 0.4)),
		BackgroundColor3 = Theme.Blood,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		Parent = gui,
	}, { new("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	local drip = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.3 + math.random() * 0.4, 0.6),
		Size = UDim2.new(0, math.max(6, size * 0.14), 0.4, 0),
		BackgroundColor3 = Theme.Blood,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		Parent = frame,
	}, { new("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	table.insert(blobs, frame)

	local life = TweenInfo.new(2.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.4)
	TweenService:Create(drip, TweenInfo.new(3, Enum.EasingStyle.Sine), { Size = UDim2.new(0, drip.Size.X.Offset * 0.7, 1.4, 0) }):Play()
	TweenService:Create(drip, life, { BackgroundTransparency = 1 }):Play()
	local fade = TweenService:Create(frame, life, { BackgroundTransparency = 1 })
	fade:Play()
	fade.Completed:Once(function()
		local i = table.find(blobs, frame)
		if i then
			table.remove(blobs, i)
		end
		frame:Destroy()
	end)
end

Net.on("PlayerHurt", function(info)
	if player:GetAttribute("InMenu") then
		return
	end
	local damage = type(info) == "table" and tonumber(info.damage) or 25
	local strength = math.clamp(damage / 50, 0.3, 1)
	local from = type(info) == "table" and typeof(info.from) == "Vector3" and info.from

	local side = "bottom"
	if from then
		local rel = workspace.CurrentCamera.CFrame:PointToObjectSpace(from)
		if math.abs(rel.X) > math.abs(rel.Z) then
			side = rel.X < 0 and "left" or "right"
		else
			side = rel.Z < 0 and "top" or "bottom"
		end
		FirstPerson.kick(-1.2 * strength, rel.X < 0 and -1.5 or 1.5, (rel.X < 0 and 2 or -2) * strength)
	end
	for name, edge in edges do
		edge.hit = math.max(edge.hit, (name == side and 0.85 or 0.35) * strength)
	end
	for _ = 1, Settings.get("Blood") and math.random(1, 2) + math.floor(strength * 2) or 0 do
		blob(math.random() < 0.7 and side or ({ "left", "right", "top", "bottom" })[math.random(4)])
	end
end)

local function lowHealth()
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or player:GetAttribute("InMenu") then
		return 0
	end
	return (1 - math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1)) ^ 1.6 * 0.75
end

RunService.Heartbeat:Connect(function(dt)
	local base = lowHealth()
	for _, edge in edges do
		edge.hit = math.max(0, edge.hit - dt * 0.7)
		local alpha = math.floor(math.min(base + edge.hit, 0.95) * 50 + 0.5) / 50
		if alpha ~= edge.shown then
			edge.shown = alpha
			edge.frame.BackgroundTransparency = 1 - alpha
		end
	end
end)

return gui
