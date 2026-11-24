-- Sniper scope (guns with Scope = true, the Longbow): past SHOW of the aim-in the screen goes black outside a round
-- lens with a fine reticle (thin cross + 2 mil dots each way); the viewmodel hides itself at the same point (Viewmodel).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Aim = require(script.Parent.Parent.Combat.Aim)

local player = Players.LocalPlayer

local Scope = {}
Scope.SHOW = 0.85 -- aim amount where the scope view takes over

local gui = Instance.new("ScreenGui")
gui.Name = "Scope"
gui.IgnoreGuiInset = true
gui.DisplayOrder = -1 -- under the HUD
gui.ResetOnSpawn = false
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

-- the lens: a round hole, everything outside it painted black by a very thick stroke
local lens = Instance.new("Frame")
lens.AnchorPoint = Vector2.new(0.5, 0.5)
lens.Position = UDim2.fromScale(0.5, 0.5)
lens.Size = UDim2.fromScale(0.9, 0.9)
lens.SizeConstraint = Enum.SizeConstraint.RelativeYY
lens.BackgroundTransparency = 1
lens.Parent = gui
local round = Instance.new("UICorner")
round.CornerRadius = UDim.new(0.5, 0)
round.Parent = lens
local dark = Instance.new("UIStroke")
dark.Thickness = 2000
dark.Color = Color3.new(0, 0, 0)
dark.Parent = lens
-- a soft dark rim just inside the lens edge
local rim = Instance.new("UIStroke")
local rimFrame = Instance.new("Frame")
rimFrame.AnchorPoint = Vector2.new(0.5, 0.5)
rimFrame.Position = UDim2.fromScale(0.5, 0.5)
rimFrame.Size = UDim2.fromScale(0.985, 0.985)
rimFrame.BackgroundTransparency = 1
rimFrame.Parent = lens
local rimRound = round:Clone()
rimRound.Parent = rimFrame
rim.Thickness = 14
rim.Transparency = 0.45
rim.Color = Color3.new(0, 0, 0)
rim.Parent = rimFrame

local function line(size, pos)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BackgroundColor3 = Color3.new(0, 0, 0)
	f.BorderSizePixel = 0
	f.Size = size
	f.Position = pos
	f.Parent = lens
	return f
end
-- thin cross, thicker posts toward the edge, mil dots
line(UDim2.new(1, 0, 0, 1), UDim2.fromScale(0.5, 0.5))
line(UDim2.new(0, 1, 1, 0), UDim2.fromScale(0.5, 0.5))
for _, side in { -1, 1 } do
	line(UDim2.new(0.3, 0, 0, 4), UDim2.fromScale(0.5 + side * 0.35, 0.5))
	line(UDim2.new(0, 4, 0.3, 0), UDim2.fromScale(0.5, 0.5 + side * 0.35))
	for _, d in { 0.06, 0.12 } do
		local h = line(UDim2.fromOffset(5, 5), UDim2.fromScale(0.5 + side * d, 0.5))
		local v = line(UDim2.fromOffset(5, 5), UDim2.fromScale(0.5, 0.5 + side * d))
		for _, dot in { h, v } do
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0.5, 0)
			c.Parent = dot
		end
	end
end

-- true while the held gun is scoped in (Viewmodel hides the model, Crosshair can hide itself)
function Scope.active()
	local cfg = Weapons[player:GetAttribute("Weapon")]
	return type(cfg) == "table" and cfg.Scope == true and Aim.amount() >= Scope.SHOW
end

RunService.RenderStepped:Connect(function()
	gui.Enabled = Scope.active()
end)

return Scope
