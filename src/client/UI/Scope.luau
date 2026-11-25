-- Sniper scope (guns with Scope = true, the Longbow): past SHOW of the aim-in the lens takes over - a round picture in a
-- dark tube with a lit reticle (fine cross, mil ticks, a holdover ladder, a red centre); the viewmodel hides itself then.
-- The tube shifts a little against the turn of your head (parallax) and opens up from small as you come onto it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Aim = require(script.Parent.Parent.Combat.Aim)

local player = Players.LocalPlayer

local Scope = {}
Scope.SHOW = 0.85 -- aim amount where the scope view takes over

local INK, GLOW = Color3.fromRGB(8, 9, 10), Color3.fromRGB(255, 58, 40)

local gui = Instance.new("ScreenGui")
gui.Name = "Scope"
gui.IgnoreGuiInset = true
gui.DisplayOrder = -1 -- under the HUD
gui.ResetOnSpawn = false
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local function frame(parent, size, pos, color, transparency)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BackgroundColor3 = color or INK
	f.BackgroundTransparency = transparency or 0
	f.BorderSizePixel = 0
	f.Size, f.Position = size, pos or UDim2.fromScale(0.5, 0.5)
	f.Parent = parent
	return f
end
local function ring(parent, scale, thickness, color, transparency)
	local f = frame(parent, UDim2.fromScale(scale, scale), nil, INK, 1)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	local s = Instance.new("UIStroke")
	s.Thickness, s.Color, s.Transparency = thickness, color, transparency
	s.Parent = f
	return f
end

-- the lens: a round hole, everything outside it painted black by a very thick stroke; then the inside of the tube as
-- rings that get lighter toward a thin steel lip, and a soft shade creeping in from the edge
local lens = ring(gui, 0.92, 2400, Color3.new(0, 0, 0), 0)
lens.SizeConstraint = Enum.SizeConstraint.RelativeYY
ring(lens, 0.995, 7, Color3.fromRGB(22, 23, 25), 0)
ring(lens, 0.985, 3, Color3.fromRGB(58, 60, 62), 0.25)
for i = 1, 10 do
	ring(lens, 0.985 - i * 0.012, 8, Color3.new(0, 0, 0), 0.42 + i * 0.055)
end

local reticle = frame(lens, UDim2.fromScale(1, 1), nil, INK, 1)
local C = UDim2.fromScale
-- fine cross with a gap in the middle, stout posts outside it
for _, s in { -1, 1 } do
	frame(reticle, UDim2.new(0.2, 0, 0, 2), C(0.5 + s * 0.12, 0.5))
	frame(reticle, UDim2.new(0.27, 0, 0, 7), C(0.5 + s * 0.355, 0.5))
	frame(reticle, UDim2.new(0.02, 0, 0, 3), C(0.5 + s * 0.215, 0.5))
end
frame(reticle, UDim2.new(0, 2, 0.2, 0), C(0.5, 0.38))
frame(reticle, UDim2.new(0, 2, 0.24, 0), C(0.5, 0.64))
frame(reticle, UDim2.new(0, 7, 0.22, 0), C(0.5, 0.13))
frame(reticle, UDim2.new(0, 7, 0.2, 0), C(0.5, 0.86))
-- mil ticks on the cross (every second one longer), holdover ladder below
for k = 1, 8 do
	local long = k % 2 == 0
	for _, s in { -1, 1 } do
		frame(reticle, UDim2.new(0, 2, long and 0.022 or 0.012, 0), C(0.5 + s * k * 0.0245, 0.5))
		frame(reticle, UDim2.new(long and 0.022 or 0.012, 0, 0, 2), C(0.5, 0.5 + s * k * 0.0245))
	end
end
for k = 1, 4 do
	local y, w = 0.5 + 0.049 * (k + 0.5), 0.075 - k * 0.013
	frame(reticle, UDim2.new(w, 0, 0, 2), C(0.5, y))
	for _, s in { -1, 1 } do
		frame(reticle, UDim2.new(0, 2, 0.012, 0), C(0.5 + s * w / 2, y))
		for d = 1, 3 do
			local dot = frame(reticle, UDim2.fromOffset(4, 4), C(0.5 + s * (w / 2 + d * 0.0245), y))
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(0.5, 0)
			round.Parent = dot
		end
	end
end
-- lit centre
local dot = frame(reticle, UDim2.fromOffset(5, 5), nil, GLOW)
local dotRound = Instance.new("UICorner")
dotRound.CornerRadius = UDim.new(0.5, 0)
dotRound.Parent = dot
for _, s in { -1, 1 } do
	frame(reticle, UDim2.new(0.012, 0, 0, 2), C(0.5 + s * 0.013, 0.5), GLOW, 0.15)
	frame(reticle, UDim2.new(0, 2, 0.012, 0), C(0.5, 0.5 + s * 0.013), GLOW, 0.15)
end

-- true while the held gun is scoped in (Viewmodel hides the model, Crosshair can hide itself)
function Scope.active()
	local cfg = Weapons[player:GetAttribute("Weapon")]
	return type(cfg) == "table" and cfg.Scope == true and Aim.amount() >= Scope.SHOW
end

local last, open = nil, 0
local shift = Vector2.zero
RunService.RenderStepped:Connect(function(dt)
	local on = Scope.active()
	gui.Enabled = on
	if not on then
		last, open, shift = nil, 0, Vector2.zero
		return
	end
	local look = workspace.CurrentCamera.CFrame
	if last then
		local x, y = last:ToObjectSpace(look):ToEulerAnglesYXZ()
		shift += Vector2.new(y, x) * 0.35
	end
	last = look
	shift *= math.exp(-dt * 12)
	open = math.min(1, open + dt * 9)
	local size = 0.8 + 0.12 * (1 - (1 - open) ^ 3)
	lens.Size = UDim2.fromScale(size, size)
	lens.Position = UDim2.fromScale(0.5 + math.clamp(shift.X, -0.03, 0.03), 0.5 + math.clamp(shift.Y, -0.03, 0.03))
	-- the reticle stays on the bullet: it moves against the tube
	reticle.Position = UDim2.new(0.5 - math.clamp(shift.X, -0.03, 0.03) * gui.AbsoluteSize.X / math.max(lens.AbsoluteSize.X, 1), 0,
		0.5 - math.clamp(shift.Y, -0.03, 0.03) * gui.AbsoluteSize.Y / math.max(lens.AbsoluteSize.Y, 1), 0)
end)

return Scope
