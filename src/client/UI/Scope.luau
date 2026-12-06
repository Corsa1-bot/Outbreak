-- Sniper scope (guns with Scope = true, the Longbow) and the bench's magnified optics (Config/Attachments Zoom >= 3: the
-- 4x Combat Scope, the 6x Marksman Scope): past SHOW of the aim-in the lens takes over - a round picture in a dark tube
-- with the optic's lit reticle (sniper: fine cross, mil ticks, holdover ladder, red centre; 4x: the ACOG chevron over a
-- drop line, a faint amber tint, a smaller window); the viewmodel hides itself then. (The camera's zoom would blow the
-- gun model up, so a magnified optic is a lens view, PF style, not the model's own glass.)
-- The tube shifts a little against the turn of your head (parallax) and opens up from small as you come onto it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Attachments = require(ReplicatedStorage.Shared.Config.Attachments)
local Gunsmith = require(ReplicatedStorage.Shared.Modules.Gunsmith)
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

-- the 4x Combat Scope (CoD Scout Combat Optic / ACOG TA31): a lit red chevron, its tip on the aim point, a thin black drop
-- line under it with shrinking range bars, short black posts at the sides; the glass a faint amber
local chevron = frame(lens, UDim2.fromScale(1, 1), nil, INK, 1)
chevron.Visible = false
local tint = frame(chevron, UDim2.fromScale(1, 1), nil, Color3.fromRGB(255, 190, 90), 0.94)
local tintRound = Instance.new("UICorner")
tintRound.CornerRadius = UDim.new(0.5, 0)
tintRound.Parent = tint
for _, s in { -1, 1 } do
	local arm = frame(chevron, UDim2.new(0.085, 0, 0, 5), C(0.5 + s * 0.028, 0.534), GLOW) -- (the arms meet at the lens centre: the aim point)
	arm.Rotation = s * 52
	frame(chevron, UDim2.new(0.26, 0, 0, 6), C(0.5 + s * 0.37, 0.5))
end
frame(chevron, UDim2.new(0, 2, 0.3, 0), C(0.5, 0.71))
for k, w in { 0.07, 0.055, 0.042, 0.03 } do
	frame(chevron, UDim2.new(w, 0, 0, 2), C(0.5, 0.56 + k * 0.06))
end
local sniper = reticle

-- the reticle view for what's held: "sniper" (Scope = true guns, the 6x), "chevron" (the 4x), else nil
local function kind(): string?
	local key = player:GetAttribute("Weapon")
	local cfg = Weapons[key]
	if type(cfg) ~= "table" then
		return nil
	end
	if cfg.Scope == true then
		return "sniper"
	end
	local id = Attachments.Guns[key] and Gunsmith.fitted(player, key).Optic
	local item = id and Attachments.Items[id]
	if item and (item.Zoom or 1) >= 3 then
		return if item.Reticle == "chevron" then "chevron" else "sniper"
	end
	return nil
end
local LENS = { sniper = 0.92, chevron = 0.8 } -- (the prism's window is smaller than a long scope's)

-- true while the held gun is scoped in (Viewmodel hides the model, Crosshair can hide itself)
function Scope.active()
	return Aim.amount() >= Scope.SHOW and kind() ~= nil
end

local last, open = nil, 0
local shift = Vector2.zero
RunService.RenderStepped:Connect(function(dt)
	local k = Aim.amount() >= Scope.SHOW and kind() or nil
	gui.Enabled = k ~= nil
	if not k then
		last, open, shift = nil, 0, Vector2.zero
		return
	end
	sniper.Visible, chevron.Visible = k == "sniper", k == "chevron"
	reticle = if k == "chevron" then chevron else sniper
	local look = workspace.CurrentCamera.CFrame
	if last then
		local x, y = last:ToObjectSpace(look):ToEulerAnglesYXZ()
		shift += Vector2.new(y, x) * 0.35
	end
	last = look
	shift *= math.exp(-dt * 12)
	open = math.min(1, open + dt * 9)
	local size = LENS[k] * (0.87 + 0.13 * (1 - (1 - open) ^ 3))
	lens.Size = UDim2.fromScale(size, size)
	lens.Position = UDim2.fromScale(0.5 + math.clamp(shift.X, -0.03, 0.03), 0.5 + math.clamp(shift.Y, -0.03, 0.03))
	-- the reticle stays on the bullet: it moves against the tube
	reticle.Position = UDim2.new(0.5 - math.clamp(shift.X, -0.03, 0.03) * gui.AbsoluteSize.X / math.max(lens.AbsoluteSize.X, 1), 0,
		0.5 - math.clamp(shift.Y, -0.03, 0.03) * gui.AbsoluteSize.Y / math.max(lens.AbsoluteSize.Y, 1), 0)
end)

return Scope
