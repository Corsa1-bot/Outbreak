-- Server entry point: boots every service in order.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

Players.CharacterAutoLoads = false -- PLAY spawns you; set first so nobody auto-spawns on the roof
local Config = require(ReplicatedStorage.Shared.Config)

require(script.Parent.Build.BuildModels).ensure()
require(script.Parent.Build.BuildDrops).ensure()

local Services = script.Parent.Services
for _, name in { "DevPrompt", "CeilingCaps", "Physics", "PlayerData", "Settings", "Session", "Codes", "Upgrades", "Survivors", "WallBuys", "Unlocks", "Windows", "Combat", "Box", "Drops", "Zombies", "Match", "Launch", "Party", "GameServer", "Admin", "Receipts", "Shop", "Market", "Skills", "Abilities" } do
	require(Services[name]).start()
end

print(("[Outbreak] server started (v%s)"):format(Config.Version))
