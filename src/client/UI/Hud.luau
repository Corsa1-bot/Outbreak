-- In-game HUD ScreenGui; hidden while the menu is open. Elements mount themselves into it.
local Players = game:GetService("Players")

local new = require(script.Parent.New)

local player = Players.LocalPlayer

local gui = new("ScreenGui", {
	Name = "Hud",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 6,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})
-- inside the device's safe area (phone notch / rounded corners); a PC has no insets, so nothing moves there
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets

local function sync()
	gui.Enabled = not player:GetAttribute("InMenu") and not player:GetAttribute("CamOverride")
end
player:GetAttributeChangedSignal("InMenu"):Connect(sync)
player:GetAttributeChangedSignal("CamOverride"):Connect(sync)
sync()

return gui
