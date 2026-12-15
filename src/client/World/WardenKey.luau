-- Map 2 Warden's Key, client side (server Services/WardenKey, Config/WardenKey; HUD UI/KeyTracker; door World/VaultCutscene):
--   pickups in Level1.KeyParts turn slowly, bob and hum (World/PickupSpin, shared with Map 1's tower parts);
--   remote WardenKey news: a part ticked off = a toast + chime for everyone (the HUD checklist pulses its row:
--     UI/KeyTracker); a boss drop = a toast (the radio calls: server Services/Radio); the final-round retry = a banner
--     (UI/VaultBanner).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.WardenKey)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Notice = require(script.Parent.Parent.UI.Notice)
local VaultBanner = require(script.Parent.Parent.UI.VaultBanner)
local Net = require(script.Parent.Parent.Net)
local PickupSpin = require(script.Parent.PickupSpin)

local player = Players.LocalPlayer
local RED = Color3.fromRGB(198, 36, 32)

local WardenKey = {}
local state: Folder?

local function inMatch(): boolean
	return not player:GetAttribute("InMenu")
end

-- ---------------------------------------------------------------- news

local function onNews(data)
	if type(data) ~= "table" or not inMatch() then
		return
	end
	local name = Config.Names[data.piece or ""] or ""
	if data.kind == "Found" then
		local n = data.n or 0
		Notice.toast(("%s  ✓  %d/4"):format(name, n), false)
		Sfx.play("KeyPickup")
	elseif data.kind == "Loot" then
		Notice.toast(("THE %s FELL: PICK IT UP"):format(name), false)
		Sfx.play("PickupDing")
	elseif data.kind == "Retry" then
		VaultBanner.show({
			caption = ("ROUND %d"):format(data.round or Config.FinalRound),
			headline = "THE WARDEN STANDS",
			byline = "THE TEAM FELL: THE ROUND STARTS OVER",
			color = RED,
			sounds = { "VaultDoorBoom" },
			shake = true,
		})
	end
end

function WardenKey.start()
	state = ReplicatedStorage:WaitForChild("WardenKey", 30) :: Folder?
	if not state or not state:GetAttribute("On") then
		return -- not Map 2
	end
	local level = workspace:WaitForChild("Map"):WaitForChild("Level1")
	task.spawn(function()
		local parts = level:WaitForChild("KeyParts", 30)
		if not parts then
			return
		end
		PickupSpin.watch(parts) -- turning + humming (shared with Map 1's tower parts)
	end)
	Net.on("WardenKey", onNews)
end

return WardenKey
