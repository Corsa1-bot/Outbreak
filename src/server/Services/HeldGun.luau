-- The gun a player is holding, in their character's right hand, so teammates can see it (user 2026-12-02 co-op: "can't
-- see what players are holding gun wise ... it doesn't even feel like you're playing duo/quad"). Follows the Weapon
-- attribute into char attr Holding; each OTHER client draws a copy of ReplicatedStorage.Models.Weapons[name] in the hand
-- (Shared/Modules/HeldGun via FX/Others); the owner's own client draws none (first person shows the viewmodel).
-- Also the teammate pose state (2026-12-03): the owner's client sends (flags, pitch) on remote Pose when they change
-- (sprint / crouch / slide / aim flags from FX/Others, look pitch in 3 deg steps, <= 10/s); stored as char attrs Pose +
-- Pitch so every other client can pose them (FX/Others).
-- Skins (2026-12-03, #515): the owner's player attrs Skin_<name> say the skin; every other client puts it on the copy
-- it builds (FX/Others).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeldGun = {}

local Held = require(ReplicatedStorage.Shared.Modules.HeldGun)
local KnifeSlot = require(ReplicatedStorage.Shared.Modules.KnifeSlot)

-- what a character holds: char attr Holding. Every client builds the model itself (Shared/Modules/HeldGun, FX/Others);
-- the server used to clone it here, and each swap replicated a 100-380 part gun to everyone (co-op desync 2026-12-03).
-- (Also used by the Studio Dev teammates in workspace.DevMates.)
function HeldGun.attach(char, name)
	local old = char:FindFirstChild("HeldGun")
	if old then
		old:Destroy() -- (a server-built one from before)
	end
	char:SetAttribute("Holding", if char:FindFirstChild("RightHand") and Held.source(name) then name else nil)
end

local function build(player)
	local char = player.Character
	if char then
		-- the knife slot holds the player's own knife (StartKnife: the Karambit / Hawk), not always the plain Knife (#515)
		local name = player:GetAttribute("Weapon")
		HeldGun.attach(char, if name == "Knife" then KnifeSlot.key(player) else name)
	end
end

local poseAt = {} -- player -> os.clock() of the last accepted Pose
local function onPose(player, flags, pitch)
	if type(flags) ~= "number" or type(pitch) ~= "number" or flags ~= flags or pitch ~= pitch then
		return
	end
	local now = os.clock()
	if now - (poseAt[player] or 0) < 0.05 then
		return
	end
	poseAt[player] = now
	local char = player.Character
	if not char then
		return
	end
	char:SetAttribute("Pose", bit32.band(math.floor(flags), 15))
	char:SetAttribute("Pitch", math.clamp(math.floor(pitch + 0.5), -80, 80))
end

local function watch(player)
	player:GetAttributeChangedSignal("Weapon"):Connect(function()
		build(player)
	end)
	player:GetAttributeChangedSignal("StartKnife"):Connect(function()
		if player:GetAttribute("Weapon") == "Knife" then
			build(player)
		end
	end)
	player.CharacterAdded:Connect(function(char)
		char:WaitForChild("RightHand", 10)
		build(player)
	end)
	if player.Character then
		build(player)
	end
end

function HeldGun.start()
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(p)
		poseAt[p] = nil
	end)
	require(ReplicatedStorage.Shared.Remotes).get("Pose").OnServerEvent:Connect(onPose)
end

return HeldGun
