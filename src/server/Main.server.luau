-- Server entry point: boots every service in order.
local T0 = os.clock()
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

Players.CharacterAutoLoads = false -- PLAY spawns you; set first so nobody auto-spawns on the roof
local Config = require(ReplicatedStorage.Shared.Config)

require(script.Parent.Build.BuildModels).ensure()
require(script.Parent.Build.BuildDrops).ensure()

-- every player is the Operator (user 2026-12-02: "this will be our player model ... teammates see it"): the Claude
-- Design rig (Models.Characters.Operator) becomes the StarterCharacter. Its body parts are invisible hit boxes with the
-- kit welded on; the root, torso and head collide (no walking through walls); Roblox's own name / health tag is off
-- (UI/Teammates draws ours).
do
	local StarterPlayer = game:GetService("StarterPlayer")
	local op = ReplicatedStorage.Models.Characters:FindFirstChild("Operator")
	if op then
		local old = StarterPlayer:FindFirstChild("StarterCharacter")
		if old then
			old:Destroy()
		end
		local c = op:Clone()
		c.Name = "StarterCharacter"
		for _, n in { "HumanoidRootPart", "UpperTorso", "LowerTorso", "Head" } do
			local p = c:FindFirstChild(n)
			if p then
				p.CanCollide = true
				p.Anchored = false
			end
		end
		for _, d in c:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = false
			end
		end
		local hum = c:FindFirstChildOfClass("Humanoid")
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		-- 6.14 studs tall as built, a head over a standard Roblox avatar (~5.2): teammates looked too big (user 2026-12-02)
		c:ScaleTo(0.85)
		c.Parent = StarterPlayer
	end
end

local Services = script.Parent.Services
for _, name in { "ClientLog", "DevPrompt", "Freeze", "CeilingCaps", "Physics", "PlayerData", "Settings", "Daily", "Session", "Codes", "Upgrades", "Survivors", "LabHooks", "WallBuys", "Unlocks", "Windows", "Combat", "Gunsmith", "Box", "Drops", "Zombies", "Bunker", "VaultCell", "Progress", "WardenEgg", "Sedate", "WardenKey", "Radio", "EndChoice", "Lab", "LabLift", "RadioTower", "EvacHeli", "Pickups", "LightsOut", "Match", "Launch", "MapLocks", "Party", "GameServer", "Admin", "Receipts", "Restore", "Revive", "Shop", "Market", "Skills", "Abilities", "HeldGun", "Jukebox", "DevBench", "LabCore" } do
	require(Services[name]).start()
end

print(("[Outbreak] server started (v%s) in %.2f s, %.2f s game time"):format(Config.Version, os.clock() - T0, time()))
