-- Input + current weapon. Slot 1 pistol, 3 knife, quick-knife, reload (keys from Settings). Drives the crosshair.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Net = require(script.Parent.Parent.Net)
local Viewmodel = require(script.Parent.Viewmodel)
local Gun = require(script.Parent.Gun)
local Knife = require(script.Parent.Knife)
local Crosshair = require(script.Parent.Parent.UI.Crosshair)
local Aim = require(script.Parent.Aim)
local Settings = require(script.Parent.Parent.Settings)

local player = Players.LocalPlayer
local Key = Enum.KeyCode

local SLOTS = {}
for name, w in Weapons do
	SLOTS[w.Slot] = name
end

local current

local function downed()
	return player:GetAttribute("Downed") == true
end

local function equip(name, fromServer)
	if not Weapons[name] or name == current then
		return
	end
	-- downed = pistol only (the server forces it too)
	if downed() and name ~= "Pistol" and not fromServer then
		return
	end
	Gun.cancel()
	current = name
	Gun.active = name == "Pistol"
	player:SetAttribute("Weapon", name)
	if not fromServer then
		Net.fire("Equip", Weapons[name].Slot)
	end
	Viewmodel.equip(name)
end

local function swapNext()
	equip(current == SLOTS[1] and SLOTS[3] or SLOTS[1])
end

local function playing()
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return not player:GetAttribute("InMenu") and not player:GetAttribute("Choosing")
		and not player:GetAttribute("InSettings") and humanoid ~= nil and humanoid.Health > 0
end

local function refreshShown()
	Viewmodel.setShown(playing())
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not playing() then
		return
	end
	local key = input.KeyCode
	if input.UserInputType == Enum.UserInputType.MouseButton1 or key == Key.ButtonR2 then
		if current == "Knife" and not downed() then
			Knife.slash()
		else
			Gun.trigger()
		end
	elseif key == Settings.key("KeyReload") or key == Key.ButtonX then
		Gun.reload()
	elseif (key == Settings.key("KeyKnife") or key == Key.ButtonR1) and not downed() then
		Gun.cancel()
		Knife.slash()
	elseif key == Settings.key("KeySlot1") then
		equip(SLOTS[1])
	elseif key == Settings.key("KeySlot3") then
		equip(SLOTS[3])
	elseif key == Key.ButtonY then
		swapNext()
	end
end)

UserInputService.InputChanged:Connect(function(input, processed)
	if not processed and input.UserInputType == Enum.UserInputType.MouseWheel and playing() then
		swapNext()
	end
end)

player:GetAttributeChangedSignal("Weapon"):Connect(function()
	equip(player:GetAttribute("Weapon"), true)
end)
player:GetAttributeChangedSignal("InMenu"):Connect(refreshShown)

local function onCharacter(character)
	current = nil
	equip(player:GetAttribute("Weapon") or "Pistol", true)
	local humanoid = character:WaitForChild("Humanoid")
	humanoid.Died:Connect(function()
		Gun.cancel()
		refreshShown()
	end)
	refreshShown()
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then
	task.spawn(onCharacter, player.Character)
end

RunService.RenderStepped:Connect(function(dt)
	Aim.blocked = not playing()
	Gun.spread(dt)
	Crosshair.set(Gun.parts, current == "Knife", playing(), Aim.amount())
end)

return {}
