local StarterGui = game:GetService("StarterGui")

if not game:IsLoaded() then
	game.Loaded:Wait()
end

StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)

local Client = script.Parent

require(Client.UI.Menu)
require(Client.UI.RoundCounter)
require(Client.UI.PointsBar)
require(Client.UI.WeaponCard)
require(Client.UI.Hitmarker)
require(Client.UI.RepairPrompt)
require(Client.UI.RoundFlow)
require(Client.Camera.FirstPerson)
require(Client.Combat.Loadout)
require(Client.FX.Blood)
require(Client.FX.ScreenBlood)
require(Client.FX.PointsPopup)
require(Client.FX.Watch)
