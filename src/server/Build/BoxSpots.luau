-- Edit-time: BoxSpots.build() puts one handle per mystery box spot in workspace.Map.BoxSpots. Move / turn / copy / delete
-- them by hand: Services/Box reads them when the game starts. The arrow is the side the player stands at; attribute
-- Start = true is where the box begins. Existing handles are left alone (they are the user's).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cfg = require(ReplicatedStorage.Shared.Config.Box)

local BoxSpots = {}

local function looks(model, name, size, cf, color, transparency)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, name == "Handle", false, false
	p.Size, p.CFrame, p.Color, p.Transparency = size, cf, color, transparency
	p.Material = Enum.Material.Neon
	p.Parent = model
	return p
end

function BoxSpots.build(): number
	local folder = workspace.Map:FindFirstChild("BoxSpots")
	if folder then
		return #folder:GetChildren()
	end
	folder = Instance.new("Folder")
	folder.Name = "BoxSpots"
	for _, s in Cfg.Spots do
		local m = Instance.new("Model")
		m.Name = s.Name
		local cf = CFrame.new(s.Pos) * CFrame.Angles(0, math.rad(s.Yaw), 0)
		local color = s.Start and Color3.fromRGB(255, 190, 60) or Color3.fromRGB(80, 220, 255)
		local base = looks(m, "Handle", Cfg.Size, cf * CFrame.new(0, Cfg.Size.Y / 2, 0), color, 0.45)
		looks(m, "Front", Vector3.new(0.5, 0.2, 2.4), cf * CFrame.new(0, 0.2, -Cfg.Size.Z / 2 - 1.3), color, 0)
		looks(m, "Front", Vector3.new(1.4, 0.2, 0.5), cf * CFrame.new(0, 0.2, -Cfg.Size.Z / 2 - 2.3), color, 0)
		local gui = Instance.new("BillboardGui")
		gui.Size, gui.StudsOffset, gui.AlwaysOnTop = UDim2.fromOffset(170, 30), Vector3.new(0, 3, 0), true
		local label = Instance.new("TextLabel")
		label.Size, label.BackgroundTransparency, label.TextScaled = UDim2.fromScale(1, 1), 1, true
		label.Text, label.TextColor3, label.Font = "BOX: " .. s.Name, color, Enum.Font.GothamBold
		label.TextStrokeTransparency = 0.3
		label.Parent = gui
		gui.Parent = base
		m.PrimaryPart = base
		if s.Start then
			m:SetAttribute("Start", true)
		end
		m.Parent = folder
	end
	folder.Parent = workspace.Map
	return #Cfg.Spots
end

return BoxSpots
