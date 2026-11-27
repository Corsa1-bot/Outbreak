-- Touch controls (phone / tablet, no keyboard): FIRE (hold), AIM (toggle), RELOAD, KNIFE, SWAP, RUN, CROUCH and a
-- settings button. Movement + jump stay Roblox's own (thumbstick bottom-left, jump bottom-right); looking = drag
-- anywhere else (the default touch camera). The cluster is laid out around the jump button in real pixels, so every
-- target stays >= 48 px and nothing sits on the thumbstick side. Shown only while playing on a touch device.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local Device = require(script.Parent.Device)
local Combat = script.Parent.Parent.Combat
local Loadout = require(Combat.Loadout)
local Aim = require(Combat.Aim)
local Movement = require(Combat.Movement)
local Panel = require(script.Parent.Parent.Settings.Panel)

local player = Players.LocalPlayer

local gui = new("ScreenGui", {
	Name = "Touch",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 7, -- over the HUD (6), under the menu (10)
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Enabled = false,
	Parent = player:WaitForChild("PlayerGui"),
})
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets

-- a round button; held = true for press/release (FIRE), else tapped
local buttons = {}
local function button(id, label, onPress, onRelease)
	local b = new("TextButton", {
		Name = id,
		AnchorPoint = Vector2.new(0.5, 0.5),
		AutoButtonColor = false,
		BackgroundColor3 = Theme.Ink,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		FontFace = Theme.Font,
		Text = label,
		TextColor3 = Theme.Text,
		TextScaled = true,
		Parent = gui,
	}, {
		new("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		new("UIStroke", { Color = Theme.Text, Transparency = 0.45, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
		new("UIPadding", { PaddingLeft = UDim.new(0.2, 0), PaddingRight = UDim.new(0.2, 0), PaddingTop = UDim.new(0.3, 0), PaddingBottom = UDim.new(0.3, 0) }),
		new("UITextSizeConstraint", { MinTextSize = 11, MaxTextSize = 22 }),
	})
	-- track the finger itself: a thumb that slides off the button still lets go when it lifts
	b.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		b.BackgroundTransparency = 0.1
		onPress()
		local conn
		conn = input:GetPropertyChangedSignal("UserInputState"):Connect(function()
			if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
				conn:Disconnect()
				b.BackgroundTransparency = 0.35
				if onRelease then
					onRelease()
				end
			end
		end)
	end)
	buttons[id] = b
	return b
end

button("Fire", "FIRE", Loadout.press, Loadout.release)
button("Aim", "AIM", function()
	Aim.held = not Aim.held
end)
button("Reload", "RELOAD", Loadout.reload)
button("Knife", "KNIFE", Loadout.knife)
button("Swap", "SWAP", Loadout.swap)
button("Run", "RUN", Movement.toggleSprint)
button("Crouch", "CROUCH", Movement.toggleCrouch)
button("Settings", "SETTINGS", function()
	Panel.open()
end)

-- Roblox's touch jump button (TouchGui): 70 px on a short side <= 500, else 120; its frame sits at
-- (1, -1.5 * size - 10, 1, -size - 20). The cluster goes left of and above it, in the safe area's pixels.
local function layout()
	local size = gui.AbsoluteSize
	if size.X < 1 then
		return
	end
	local short = math.min(size.X, size.Y)
	local J = short <= 500 and 70 or 120
	local jx, jy = size.X - J - 10, size.Y - J / 2 - 20 -- jump button centre
	local F = math.clamp(J * 1.25, 84, 140) -- FIRE
	local gap = math.max(10, F * 0.12)
	local function put(id, d, x, y)
		local b = buttons[id]
		b.Size = UDim2.fromOffset(d, d)
		b.Position = UDim2.fromOffset(x, y)
	end
	local fx, fy = jx - J / 2 - F / 2 - gap, jy - F * 0.3
	put("Fire", F, fx, fy)
	local r = math.max(52, F * 0.62)
	local rx, ry = jx, jy - J / 2 - r / 2 - gap
	put("Reload", r, rx, ry)
	local a = math.max(56, F * 0.7)
	local ax, ay = fx - F / 2 - a / 2 - gap, jy
	put("Aim", a, ax, ay)
	local k = math.max(52, F * 0.6)
	local ky = fy - F / 2 - k / 2 - gap
	put("Knife", k, fx, ky)
	local sy = ry - r / 2 - k / 2 - gap
	put("Swap", k, rx, sy)
	local m = math.max(48, F * 0.55)
	put("Run", m, ax, ky)
	put("Crouch", m, ax, ky - k / 2 - m / 2 - gap)
	-- settings above SWAP (Play, iPhone 14: at 42 % height it overlapped SWAP), under the weapon card
	local g = math.max(48, F * 0.5)
	put("Settings", g, rx, sy - k / 2 - g / 2 - gap)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

-- shown while playing on a touch device; downed = pistol only (no knife / run / crouch); lit = toggled on
local function playing()
	return Loadout.playing() and not player:GetAttribute("InMenu") and not player:GetAttribute("Choosing")
		and not player:GetAttribute("InSettings") and not player:GetAttribute("InAdmin")
end
RunService.RenderStepped:Connect(function()
	local on = Device.touch() and playing()
	if gui.Enabled ~= on then
		gui.Enabled = on
		if not on then
			Loadout.release()
		end
	end
	if not on then
		return
	end
	local downed = player:GetAttribute("Downed") == true
	buttons.Knife.Visible = not downed
	buttons.Run.Visible = not downed
	buttons.Crouch.Visible = not downed
	buttons.Aim.TextColor3 = Aim.held and Theme.Red or Theme.Text
	buttons.Run.TextColor3 = Movement.sprintOn() and Theme.Red or Theme.Text
	buttons.Crouch.TextColor3 = Movement.crouchOn() and Theme.Red or Theme.Text
end)

-- the settings panel opens over a touch-only HUD (no [P] key there)
GuiService.MenuOpened:Connect(function()
	Loadout.release()
end)

return gui
