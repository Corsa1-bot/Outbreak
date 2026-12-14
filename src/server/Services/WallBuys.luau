-- Wall guns: a chalk board per Config/WallBuys spot (Level1.WallBuys, the client draws the chalk) with a
-- buy prompt. First buy = the gun (empty slot, else it replaces the gun in your hands); buying a gun you
-- carry = ammo refill at its Refill price (refused when full).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local SpotsByMap = { Blackwell = require(ReplicatedStorage.Shared.Config.WallBuysBlackwell) }
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Survivors = require(script.Parent.Survivors)
local Daily = require(script.Parent.Daily)
local Combat = require(script.Parent.Combat)
local DevPrompt = require(script.Parent.DevPrompt)

local WallBuys = {}

local BOARD = Vector3.new(4.6, 2.3, 0.05)

local function emptySlot(player)
	for i = 1, Weapons.GunSlots do
		local name = player:GetAttribute("Slot" .. i)
		if not name or name == "" then
			return i
		end
	end
	-- full: swap out the gun in your hands (or the last one you held, if the knife is out)
	local held = player:GetAttribute("Weapon")
	return Combat.owns(player, held) or Combat.owns(player, player:GetAttribute("LastGun")) or 1
end

local function buy(player, prompt)
	local name = prompt:GetAttribute("Weapon")
	local points = player:GetAttribute("Points") or 0
	if not Survivors.standing(player) then
		return
	end
	local owned = Combat.owns(player, name)
	local cost = owned and prompt:GetAttribute("Refill") or prompt:GetAttribute("Cost")
	if points < cost or (owned and Combat.isFull(player, name)) then
		return
	end
	player:SetAttribute("Points", points - cost)
	Daily.add(player, "WallBuy", 1)
	Daily.spend(player, cost)
	if owned then
		Combat.fill(player, name)
	else
		Combat.give(player, name, emptySlot(player))
	end
	Remotes.get("WallBuy"):FireClient(player, { weapon = name, refill = owned ~= nil, pos = prompt.Parent.Position })
end

function WallBuys.start()
	local map = workspace.Map.Level1:GetAttribute("Map")
	local Spots = SpotsByMap[map] or require(ReplicatedStorage.Shared.Config.WallBuys)
	local folder = Instance.new("Folder")
	folder.Name = "WallBuys"
	for _, spot in Spots do
		local cfg = Weapons[spot.Weapon]
		local n = spot.Normal.Unit
		local board = Instance.new("Part")
		board.Name = "WallBuy_" .. spot.Weapon
		board.Size = BOARD
		board.CFrame = CFrame.lookAt(spot.Pos + n * 0.04, spot.Pos + n * 2)
		board.Anchored, board.CanCollide, board.CanQuery, board.CanTouch, board.CastShadow = true, false, false, false, false
		board.Transparency = 1
		board:SetAttribute("Weapon", spot.Weapon)
		local prompt = Instance.new("ProximityPrompt")
		prompt.Style = Enum.ProximityPromptStyle.Custom
		prompt.ActionText = cfg.Name
		prompt.ObjectText = ""
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 6
		prompt.RequiresLineOfSight = false
		prompt:SetAttribute("Kind", "WallBuy")
		prompt:SetAttribute("Weapon", spot.Weapon)
		prompt:SetAttribute("Label", cfg.Name:upper())
		prompt:SetAttribute("Cost", cfg.Cost)
		prompt:SetAttribute("Refill", cfg.Refill)
		prompt.Parent = board
		prompt.Triggered:Connect(function(player)
			buy(player, prompt)
		end)
		DevPrompt.register(prompt, function(player)
			buy(player, prompt)
		end)
		board.Parent = folder
	end
	folder.Parent = workspace.Map.Level1
end

return WallBuys
