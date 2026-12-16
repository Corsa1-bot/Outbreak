-- Input + current weapon. Gun slots 1/2 (player attrs Slot1/Slot2, server-set) + knife on 3,
-- quick-knife, reload, hold-to-fire for autos (keys from Settings). Drives the crosshair.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local KnifeSlot = require(ReplicatedStorage.Shared.Modules.KnifeSlot)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Net = require(script.Parent.Parent.Net)
local Viewmodel = require(script.Parent.Viewmodel)
local Gun = require(script.Parent.Gun)
local Knife = require(script.Parent.Knife)
local Melee = require(script.Parent.Melee)
local Crosshair = require(script.Parent.Parent.UI.Crosshair)
local Aim = require(script.Parent.Aim)
local Settings = require(script.Parent.Parent.Settings)
local Diag = require(script.Parent.Parent.Diag)

local player = Players.LocalPlayer
local call = Diag.call
local Key = Enum.KeyCode

local current

local function downed()
	return player:GetAttribute("Downed") == true
end

local function slotWeapon(slot)
	if slot == 3 then
		return "Knife"
	end
	local name = player:GetAttribute("Slot" .. slot)
	return name ~= "" and name or nil
end

local function slotOf(name)
	for slot = 1, 3 do
		if slotWeapon(slot) == name then
			return slot
		end
	end
	return nil
end

local function equip(name, fromServer)
	if not name or not Weapons[name] or name == current then
		return
	end
	-- downed = guns only (the server forces it too)
	if downed() and name == "Knife" and not fromServer then
		return
	end
	local slot = slotOf(name)
	if not fromServer and (not slot or KnifeSlot.inVault(player, name)) then
		return -- not ours, or inside the Vault Cell until we take it back
	end
	current = name
	Gun.set(name)
	Melee.set(name) -- main-slot melee (Tsukiyo / Firebreak / Ripsaw); off for guns + the knife
	player:SetAttribute("Weapon", name)
	if not fromServer then
		Net.fire("Equip", slot)
	end
	Viewmodel.equip(name)
end

-- wheel / Y: next weapon in slot order (empty slots skipped)
local function swapNext(step)
	local at = slotOf(current) or 1
	for i = 1, 3 do
		local name = slotWeapon((at - 1 + step * i) % 3 + 1)
		if name and not (downed() and name == "Knife") and not KnifeSlot.inVault(player, name) then
			return equip(name)
		end
	end
end

local function playing()
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	return not player:GetAttribute("InMenu") and not player:GetAttribute("Choosing")
		and not player:GetAttribute("InSettings") and not player:GetAttribute("InAdmin") and not player:GetAttribute("InVote")
		and not player:GetAttribute("CamOverride") and not player:GetAttribute("InResults") -- spectating / death results
		and humanoid ~= nil and humanoid.Health > 0
end

-- the arms hide only while the view itself is taken (menu, spawn fly-in / spectate, results) or you're dead;
-- panels over the game (settings, admin, the round card) keep them. Every flag re-checks: refreshing on only some
-- left the arms hidden for good when a panel was open at the spawn hand-back.
local function refreshShown()
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	Viewmodel.setShown(not player:GetAttribute("InMenu") and not player:GetAttribute("CamOverride")
		and not player:GetAttribute("InResults") and humanoid ~= nil and humanoid.Health > 0)
end

local Loadout = {}

-- the trigger: shoot / swing / slash; release() lets go of a held auto or a charged swing (also the touch FIRE button)
function Loadout.press()
	if not playing() then
		return
	end
	if current == "Knife" and not downed() then
		Knife.slash()
	elseif Melee.active() then
		if not downed() then
			Melee.press()
		end
	else
		Gun.held = true
		Gun.trigger()
	end
end
function Loadout.release()
	Gun.held = false
	Melee.release()
end
function Loadout.reload()
	if playing() then
		Gun.reload()
	end
end
function Loadout.knife()
	if playing() and not downed() then
		Gun.cancel()
		Melee.release()
		Knife.slash()
	end
end
function Loadout.swap()
	if playing() then
		swapNext(1)
	end
end
Loadout.playing = playing

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not playing() then
		return
	end
	local key = input.KeyCode
	if input.UserInputType == Enum.UserInputType.MouseButton1 or key == Key.ButtonR2 then
		call("press", Loadout.press)
	elseif key == Settings.key("KeyReload") or key == Key.ButtonX then
		Gun.reload()
	elseif (key == Settings.key("KeyKnife") or key == Key.ButtonR1) and not downed() then
		Gun.cancel()
		Melee.release()
		Knife.slash()
	elseif key == Settings.key("KeyInspect") and current == "Knife" and not downed() then
		Knife.inspect()
	elseif key == Settings.key("KeySlot1") then
		equip(slotWeapon(1))
	elseif key == Settings.key("KeySlot2") then
		equip(slotWeapon(2))
	elseif key == Settings.key("KeySlot3") then
		equip(slotWeapon(3))
	elseif key == Key.ButtonY then
		swapNext(1)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Key.ButtonR2 then
		Loadout.release()
	end
end)

UserInputService.InputChanged:Connect(function(input, processed)
	if not processed and input.UserInputType == Enum.UserInputType.MouseWheel and playing() then
		swapNext(input.Position.Z > 0 and -1 or 1)
	end
end)

player:GetAttributeChangedSignal("Weapon"):Connect(function()
	equip(player:GetAttribute("Weapon"), true)
end)
-- the server refused a shot / reload because our predicted Weapon / Mag / Reserve drifted from its own (our local
-- attribute writes stick until the server's value changes): take its numbers (Services/Combat resync)
Net.on("Equip", function(s)
	if type(s) ~= "table" then
		return
	end
	if type(s.weapon) == "string" and s.weapon ~= current and Weapons[s.weapon] then
		Diag.note(("resync weapon %s -> %s"):format(tostring(current), s.weapon))
		equip(s.weapon, true)
	end
	if s.weapon == current and type(s.mag) == "number" and type(s.reserve) == "number" then
		local mag, reserve = player:GetAttribute("Mag"), player:GetAttribute("Reserve")
		if mag ~= s.mag or reserve ~= s.reserve then
			Diag.note(("resync %s ammo %s/%s -> %d/%d"):format(current, tostring(mag), tostring(reserve), s.mag, s.reserve))
			player:SetAttribute("Mag", s.mag)
			player:SetAttribute("Reserve", s.reserve)
		end
	end
end)
for _, attr in { "InMenu", "CamOverride", "InResults", "Choosing", "InSettings", "InAdmin" } do
	player:GetAttributeChangedSignal(attr):Connect(refreshShown)
end

local function onCharacter(character)
	current = nil
	equip(player:GetAttribute("Weapon") or Weapons.Start, true)
	local humanoid = character:WaitForChild("Humanoid")
	humanoid.Died:Connect(function()
		Gun.cancel()
		Gun.held = false
		Melee.release()
		refreshShown()
	end)
	refreshShown()
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then
	task.spawn(onCharacter, player.Character)
end

RunService.RenderStepped:Connect(function(dt)
	local on = playing()
	Aim.blocked = not on
	if not on then
		Gun.held = false
		Melee.release()
	end
	-- each on its own: an error in one is logged (Diag) and the rest still run this frame
	call("spread", Gun.spread, dt)
	call("gunStep", Gun.step)
	call("meleeStep", Melee.step)
	call("crosshair", Crosshair.set, Gun.parts, current == "Knife" or Melee.active(), on, Aim.amount())
end)

return Loadout
