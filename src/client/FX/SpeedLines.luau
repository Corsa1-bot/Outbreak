-- Speed streaks (user 2026-12-01, the slide and dash "streaks / motion blur / a lot of camera work"): thin white lines
-- rushing out from the middle of the screen toward the edges, like wind past your eyes. SpeedLines.amount (0..1) is set
-- every frame by Combat/Ability; at 0 nothing is drawn. Each line has its own angle, speed and phase; more amount = more
-- lines, longer, brighter, faster. `focus` (screen offset, -1..1) shifts the centre toward where you're heading.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local SpeedLines = { amount = 0, focus = Vector2.zero }

local COUNT = 44
local gui = Instance.new("ScreenGui")
gui.Name = "SpeedLines"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 4
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local rng = Random.new()
local lines = {}
for i = 1, COUNT do
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0, 0.5)
	f.BorderSizePixel = 0
	f.BackgroundColor3 = Color3.fromRGB(236, 240, 246)
	f.BackgroundTransparency = 1
	local grad = Instance.new("UIGradient") -- thin at the inner end, solid toward the screen edge
	grad.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.6, 0.35), NumberSequenceKeypoint.new(1, 0.1) })
	grad.Parent = f
	f.Parent = gui
	lines[i] = { f = f, angle = (i / COUNT) * math.pi * 2 + rng:NextNumber(-0.06, 0.06), phase = rng:NextNumber(), speed = rng:NextNumber(1.6, 2.6),
		width = rng:NextNumber(1.5, 3.2), gate = rng:NextNumber() }
end

local shown = false
RunService.RenderStepped:Connect(function(dt)
	local a = math.clamp(SpeedLines.amount, 0, 1)
	if a < 0.01 then
		if shown then
			for _, l in lines do
				l.f.BackgroundTransparency = 1
			end
			shown = false
		end
		return
	end
	shown = true
	local size = gui.AbsoluteSize
	local half = size / 2
	local reach = half.Magnitude
	local c = half + Vector2.new(SpeedLines.focus.X * half.X * 0.25, SpeedLines.focus.Y * half.Y * 0.25)
	for _, l in lines do
		l.phase = (l.phase + dt * l.speed * (0.6 + 1.4 * a)) % 1
		local on = l.gate < 0.25 + 0.75 * a -- fewer lines when slower
		if not on then
			l.f.BackgroundTransparency = 1
			continue
		end
		local r0 = reach * (0.32 + 0.55 * l.phase)
		local len = reach * (0.1 + 0.28 * a) * (0.5 + l.phase)
		local dir = Vector2.new(math.cos(l.angle), math.sin(l.angle))
		local p = c + dir * r0
		l.f.Position = UDim2.fromOffset(p.X, p.Y)
		l.f.Size = UDim2.fromOffset(len, l.width)
		l.f.Rotation = math.deg(l.angle)
		-- fade in from the middle, out as it leaves the screen
		local fade = math.sin(l.phase * math.pi)
		l.f.BackgroundTransparency = 1 - math.min(0.8, 0.68 * a * fade) -- (user 2026-12-01: the slide's a bit more prominent)
	end
end)

return SpeedLines
