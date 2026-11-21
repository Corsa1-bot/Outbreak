-- Settings that aren't owned by another system: brightness and the FPS counter.
-- (Camera, crosshair, audio, bob, blood, hitmarkers, keys read their settings themselves.)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Settings = require(script.Parent)
local Theme = require(script.Parent.Parent.UI.Theme)
local new = require(script.Parent.Parent.UI.New)

local player = Players.LocalPlayer

-- under the camera so World/Look's own ColorCorrection in Lighting stays untouched
local brightness = new("ColorCorrectionEffect", { Name = "PlayerBrightness", Parent = workspace.CurrentCamera })
Settings.watch("Brightness", function(v)
	brightness.Brightness = (v - 50) / 250
	brightness.Contrast = -(v - 50) / 500
end)
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	brightness.Parent = workspace.CurrentCamera
end)

local fps = new("TextLabel", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -8, 0, 4),
	Size = UDim2.fromOffset(90, 22),
	BackgroundTransparency = 1,
	FontFace = Theme.Body,
	TextSize = 16,
	TextColor3 = Theme.Text,
	TextStrokeTransparency = 0.5,
	TextXAlignment = Enum.TextXAlignment.Right,
	Visible = false,
	Parent = new("ScreenGui", {
		Name = "Fps",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 90,
		Parent = player:WaitForChild("PlayerGui"),
	}),
})

local frames, acc = 0, 0
local conn
Settings.watch("ShowFps", function(on)
	fps.Visible = on
	if on and not conn then
		conn = RunService.RenderStepped:Connect(function(dt)
			frames += 1
			acc += dt
			if acc >= 0.5 then
				fps.Text = math.floor(frames / acc + 0.5) .. " FPS"
				frames, acc = 0, 0
			end
		end)
	elseif not on and conn then
		conn:Disconnect()
		conn = nil
	end
end)

return {}
