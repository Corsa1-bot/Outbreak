local StarterGui = game:GetService("StarterGui")

if not game:IsLoaded() then
	game.Loaded:Wait()
end

StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)

local Client = script.Parent
local UI = Client.UI

require(UI.Menu)
require(UI.RoundCounter)
require(UI.PointsBar)
require(UI.WeaponCard)
