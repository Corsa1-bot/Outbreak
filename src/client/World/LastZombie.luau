-- Last zombie of a round: a red outline seen through walls and a small arrow above its head pointing down, so nobody
-- hunts the map for it. The boss has its own bar and is left alone.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Theme = require(script.Parent.Parent.UI.Theme)
local new = require(script.Parent.Parent.UI.New)

local player = Players.LocalPlayer
local target, highlight, board, arrow

local function clear()
	if highlight then
		highlight:Destroy()
		board:Destroy()
	end
	target, highlight, board, arrow = nil, nil, nil, nil
end

-- two bars meeting at the bottom, ink outline
local function chevron(s, parent)
	local holder = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = parent })
	for _, side in { -1, 1 } do
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, side * 6.4 * s, 0.5, 0),
			Size = UDim2.fromOffset(20 * s, 5 * s),
			Rotation = side * -45,
			BackgroundColor3 = Theme.Alert,
			BorderSizePixel = 0,
			Parent = holder,
		}, { new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.2 }) })
	end
	return holder
end

local function mark(zombie)
	local head = zombie:FindFirstChild("Head") or zombie:FindFirstChild("HumanoidRootPart")
	if not head then
		return
	end
	target = zombie
	highlight = new("Highlight", {
		Name = "LastZombie",
		Adornee = zombie,
		DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
		FillColor = Theme.Red,
		FillTransparency = 0.8,
		OutlineColor = Theme.Alert,
		OutlineTransparency = 0.1,
		Parent = player.PlayerGui,
	})
	local s = math.max(0.5, workspace.CurrentCamera.ViewportSize.Y / 1080)
	board = new("BillboardGui", {
		Name = "LastZombieArrow",
		Adornee = head,
		Size = UDim2.fromOffset(48 * s, 48 * s),
		StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0),
		AlwaysOnTop = true,
		LightInfluence = 0,
		ResetOnSpawn = false,
		Parent = player.PlayerGui, -- billboards don't draw inside a ScreenGui
	})
	arrow = chevron(s, board)
end

local function find()
	if workspace:GetAttribute("ZombiesLeft") ~= 1 then
		return nil
	end
	local folder = workspace:FindFirstChild("Zombies")
	for _, z in folder and folder:GetChildren() or {} do
		local hum = z:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 and not z:GetAttribute("Boss") then
			return z
		end
	end
	return nil
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	if arrow then
		arrow.Position = UDim2.fromOffset(0, math.sin(os.clock() * 4) * 4) -- slow bob
	end
	acc += dt
	if acc < 0.25 then
		return
	end
	acc = 0
	local z = find()
	if z ~= target or (target and (not target.Parent or not board.Adornee or not board.Adornee.Parent)) then
		clear()
		if z then
			mark(z)
		end
	end
end)

return true
