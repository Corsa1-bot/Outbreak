-- Remotes.get(name): server creates them, clients wait for them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NAMES = {
	"Party", "PartyEvent", "Fire", "Knife", "Reload", "Equip", "HitConfirm", "Gore", "PlayerHurt",
	"RoundEvent", "UpgradeOffer", "UpgradePick", "UpgradeChosen", "RepairPoints", "DropPicked",
	"Settings", "SaveSettings", "Quit", "ReturnToLobby", "RedeemCode", "CodeResult",
	"Boss", "ZombieFX", "Admin", "WallBuy", "WeaponFX", "Box", "Shop", "Ability", "AbilityFX", "Skills", "Market", "OthersShot", "Pose", "Plank",
}

local folder
if RunService:IsServer() then
	folder = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder")
	folder.Name = "Remotes"
	for _, name in NAMES do
		if not folder:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
	end
	folder.Parent = ReplicatedStorage
else
	folder = ReplicatedStorage:WaitForChild("Remotes")
end

local Remotes = {}

function Remotes.get(name: string): RemoteEvent
	return folder:WaitForChild(name)
end

return Remotes
