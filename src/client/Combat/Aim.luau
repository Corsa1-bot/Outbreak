-- Aim down sights: right mouse / L2, held or toggled (AdsMode setting). Aim.amount() is 0 (hip) .. 1 (sights), sprung.
-- Upgrade attrs: AimSpeedMult (faster in), Sight ("" = iron sights, "...4x" = 4x zoom).
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Spring = require(ReplicatedStorage.Shared.Modules.Spring)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Gunsmith = require(ReplicatedStorage.Shared.Modules.Gunsmith)
local Settings = require(script.Parent.Parent.Settings)

local player = Players.LocalPlayer
local IS_STUDIO = game:GetService("RunService"):IsStudio()
local IRON_ZOOM = 1.25
local SIGHTS = { Reflex = 1.35, Holo = 1.5 }
local SCOPE_ZOOM = 6 -- guns with Scope = true (UI/Scope draws the lens)
local BASE_SPEED = 12 -- was 16: a third longer to aim in (user 2026-12-16), so aim-speed perks + optics are felt

local Aim = { held = false, blocked = false }

local amount = Spring.new(0, BASE_SPEED, 1)

-- a toggled aim doesn't survive death or the menu
player.CharacterAdded:Connect(function()
	Aim.held = false
end)
player:GetAttributeChangedSignal("InMenu"):Connect(function()
	Aim.held = false
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton2 or input.KeyCode == Enum.KeyCode.ButtonL2 then
		Aim.held = Settings.get("AdsMode") ~= "TOGGLE" or not Aim.held
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if (input.UserInputType == Enum.UserInputType.MouseButton2 or input.KeyCode == Enum.KeyCode.ButtonL2)
		and Settings.get("AdsMode") ~= "TOGGLE" then
		Aim.held = false
	end
end)

function Aim.zoom()
	local held = Weapons[player:GetAttribute("Weapon")]
	if type(held) == "table" and held.Scope then
		return held.ScopeZoom or SCOPE_ZOOM
	end
	-- a bench optic (Config/Attachments Zoom)
	local fitted = type(held) == "table" and Gunsmith.cfg(player, player:GetAttribute("Weapon")).SightZoom
	if fitted then
		return fitted
	end
	local sight = player:GetAttribute("Sight")
	if type(sight) ~= "string" then
		return IRON_ZOOM
	end
	return SIGHTS[sight] or tonumber(sight:match("(%d+%.?%d*)[xX]")) or IRON_ZOOM
end

-- Call once per frame (Viewmodel does). `allowed` = false while reloading, knifing, in menus.
function Aim.update(dt, allowed)
	local key = player:GetAttribute("Weapon")
	local held = type(Weapons[key]) == "table" and Gunsmith.cfg(player, key) or nil
	local gunSpeed = held and held.AdsSpeed or 1
	amount.speed = BASE_SPEED * gunSpeed * (player:GetAttribute("AimSpeedMult") or 1)
	-- (Studio tests: player attr DevAim = true holds the aim)
	local aiming = Aim.held or (IS_STUDIO and player:GetAttribute("DevAim") == true)
	amount.target = (aiming and allowed and not Aim.blocked) and 1 or 0
	local a = math.clamp(amount:update(dt), 0, 1)
	Aim.value = a
	return a
end

function Aim.amount()
	return Aim.value or 0
end

return Aim
