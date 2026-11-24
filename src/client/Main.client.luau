local StarterGui = game:GetService("StarterGui")

if not game:IsLoaded() then
	game.Loaded:Wait()
end

StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)

local Client = script.Parent

require(Client.Settings.Apply)
require(Client.UI.Menu)
require(Client.Settings.Panel)
require(Client.UI.Quit)
require(Client.UI.MenuCodes)
require(Client.UI.DeathScreen)
require(Client.UI.SettingsHint)
require(Client.UI.Skills)
require(Client.UI.Play.Flow)
require(Client.UI.RoundCounter)
require(Client.UI.PointsBar)
require(Client.UI.WeaponCard)
require(Client.UI.Hitmarker)
require(Client.UI.ActionPrompt)
require(Client.UI.RoundFlow)
require(Client.UI.Downed)
require(Client.UI.DropPopup)
require(Client.UI.PowerUpTimers)
require(Client.UI.Admin)
require(Client.Camera.FirstPerson)
require(Client.Combat.Loadout)
require(Client.FX.Blood)
require(Client.FX.WeaponFX).start()
require(Client.FX.ScreenBlood)
require(Client.FX.PointsPopup)
require(Client.FX.Watch)

local World = Client.World
require(World.Look).start()
require(World.Power).start()
require(World.Flicker).start()
require(World.Ambience).start()
require(World.Drops).start()
require(World.WallBuys).start()
require(World.MysteryBox).start()
require(World.Crawlers).start()
require(World.ZombieFX)
require(Client.Boss).start()
