-- Remotes.get(name): server creates them, clients wait for them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NAMES = {
	"Party", "PartyEvent", "Fire", "Knife", "Reload", "Equip", "HitConfirm", "Gore", "PlayerHurt",
	"RoundEvent", "UpgradeOffer", "UpgradePick", "UpgradeChosen", "RepairPoints", "DropPicked",
	"Settings", "SaveSettings", "Quit", "ReturnToLobby", "EndGame", "RedeemCode", "CodeResult",
	"Boss", "ZombieFX", "Admin", "WallBuy", "WeaponFX", "Box", "Shop", "Ability", "AbilityFX", "Skills", "Market", "OthersShot", "Pose", "Plank", "ClientLog", "Bunker", "Gunsmith", "VaultCell", "WardenKey",
	"Lab", -- Map 3 objective news (Services/Lab -> World/Lab): { kind, item?, by?, ... }
	"Radio", -- Map 2 objective radio calls (Services/Radio -> World/Radio)
	"Items", -- Map 2 pickups (Services/Pickups): use a syringe; file notes, pickup toasts
	"Revive", -- paid REVIVE (Services/Revive): client "buy"; server replies { ok, text }
	"RadioTower", -- Map 1 radio tower news (Services/RadioTower -> World/RadioTower)
	"EndChoice", -- the global escape / endless vote (Services/EndChoice <-> UI/EndChoice)
	"EvacHeli", -- Last Stop evac helicopter news (Services/EvacHeli -> World/EvacHeli): { kind = "Board", name }
	"MapLock", -- map unlocks (Services/MapLocks <-> UI/Play): server { kind = "Unlocked", map, name }; client "Seen", mapId
	"ClientReady", -- the join loader finished (ReplicatedFirst.Loader -> Services/GameServer starts the round)
	"LabCore", -- Map 3 core giant one-shot cues (Services/LabCore -> World/LabCore): { k = name, ... }
	"HitReject", -- a zombie hit the shooter's client showed that the server refused (Services/Combat -> UI/Hitmarker): { zombie, why }
}
-- cosmetic per-shot / per-hit traffic goes unreliable (2026-12-03 co-op desync): a dropped one is a missing tracer or
-- blood puff, and it never queues the reliable stream (shots, hits, spawns) behind it on a slow connection
local UNRELIABLE = { OthersShot = true, Gore = true }

local folder
if RunService:IsServer() then
	folder = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder")
	folder.Name = "Remotes"
	for _, name in NAMES do
		local class = UNRELIABLE[name] and "UnreliableRemoteEvent" or "RemoteEvent"
		local old = folder:FindFirstChild(name)
		if old and old.ClassName ~= class then
			old:Destroy()
			old = nil
		end
		if not old then
			local remote = Instance.new(class)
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
