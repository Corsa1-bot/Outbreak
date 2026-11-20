-- Server entry point: boots every service in order.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

local Services = script.Parent.Services
for _, name in { "Physics", "PlayerData", "Survivors", "Windows", "Zombies", "Combat", "Match" } do
	require(Services[name]).start()
end

print(("[Outbreak] server started (v%s)"):format(Config.Version))
