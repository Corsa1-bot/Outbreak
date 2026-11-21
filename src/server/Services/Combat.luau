-- Weapon remotes: checks the client's shots and stabs, ammo, reload and slot changes.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Survivors = require(script.Parent.Survivors)
local Upgrades = require(script.Parent.Upgrades)
local Damage = require(script.Parent.Parent.Zombie.Damage)

-- Fallbacks if Config/Weapons (lane B) is missing a field.
local DEFAULT = {
	Pistol = { Damage = 30, Mag = 8, Reserve = 80, Rate = 6, Reload = 1.6, ReloadEmpty = 2.0, Range = 400 },
	Knife = { Damage = 150, Range = 6, Cooldown = 0.6 },
}
local SLOTS = { [1] = "Pistol", [3] = "Knife" }

local Combat = {}
local last = {}
local weapons = {}

local function stat(weapon: string, key: string)
	local t = weapons[weapon]
	if key == "Rate" and t and t.RPM then
		return t.RPM / 60
	end
	return t and t[key] or DEFAULT[weapon][key]
end

local function stamp(player, key: string, gap: number): boolean
	local t = last[player] or {}
	last[player] = t
	local now = os.clock()
	if now - (t[key] or 0) < gap then
		return false
	end
	t[key] = now
	return true
end

-- Solid level geometry only (planks and window blockers let bullets through; opened doors stop counting).
local function mapParams()
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Map.Level1.Structure }
	params.RespectCanCollide = true
	return params
end

function Combat.magSize(player): number
	return stat("Pistol", "Mag") + Upgrades.stat(player, "MagAdd")
end

-- Phase 1 has no wall buys or drops yet, so the reserve tops up each round.
function Combat.refill(player)
	local full = stat("Pistol", "Reserve") + Upgrades.stat(player, "ReserveAdd")
	player:SetAttribute("Reserve", math.max(player:GetAttribute("Reserve") or 0, full))
end

-- Full Load drop: mag and reserve topped up.
function Combat.fillAmmo(player)
	player:SetAttribute("Mag", math.max(player:GetAttribute("Mag") or 0, Combat.magSize(player)))
	Combat.refill(player)
end

function Combat.loadout(player)
	player:SetAttribute("Weapon", "Pistol")
	player:SetAttribute("Mag", Combat.magSize(player))
	player:SetAttribute("Reserve", stat("Pistol", "Reserve") + Upgrades.stat(player, "ReserveAdd"))
	player:SetAttribute("Reloading", false)
end

local function onFire(player, weaponId, origin, dir, hit, hitPos)
	if weaponId ~= "Pistol" or typeof(origin) ~= "Vector3" or typeof(dir) ~= "Vector3" or dir.Magnitude < 0.5 then
		return
	end
	local _, root = Survivors.body(player)
	if not root or player:GetAttribute("Weapon") ~= "Pistol" or player:GetAttribute("Reloading") then
		return
	end
	local mag = player:GetAttribute("Mag")
	local rate = stat("Pistol", "Rate") * Upgrades.stat(player, "FireRateMult")
	if mag <= 0 or not stamp(player, "fire", 0.75 / rate) then
		return
	end
	player:SetAttribute("Mag", mag - 1)

	if (origin - root.Position).Magnitude > 8 or typeof(hit) ~= "Instance" or typeof(hitPos) ~= "Vector3" then
		return
	end
	if not hit:IsA("BasePart") or not hit:IsDescendantOf(workspace.Zombies) then
		return
	end
	dir = dir.Unit
	local to = hitPos - origin
	if to.Magnitude > stat("Pistol", "Range") or to.Unit:Dot(dir) < 0.97 then
		return
	end
	if (hit.Position - hitPos).Magnitude > hit.Size.Magnitude + 5 then
		return
	end
	if workspace:Raycast(origin, to * 0.97, mapParams()) then
		return
	end
	local damage = stat("Pistol", "Damage") * Upgrades.stat(player, "DamageMult")
	if mag == 1 then
		damage *= Upgrades.stat(player, "LastRoundMult")
	end
	Damage.apply(player, hit, damage, "bullet", hitPos, dir)
end

local function onKnife(player, hit, hitPos)
	local _, root = Survivors.standing(player) -- downed: pistol only
	if not root or not stamp(player, "knife", stat("Knife", "Cooldown") * 0.8) then
		return
	end
	if typeof(hit) ~= "Instance" or not hit:IsA("BasePart") or not hit:IsDescendantOf(workspace.Zombies) then
		return
	end
	-- reach is measured to the nearest point of the part, not its centre: a 12-stud boss's torso centre is
	-- well over knife range away even when you're stabbing him in the gut
	local inside = hit.CFrame:PointToObjectSpace(root.Position)
	local half = hit.Size / 2
	local nearest = hit.CFrame:PointToWorldSpace(Vector3.new(
		math.clamp(inside.X, -half.X, half.X), math.clamp(inside.Y, -half.Y, half.Y), math.clamp(inside.Z, -half.Z, half.Z)))
	if (nearest - root.Position).Magnitude > stat("Knife", "Range") * Upgrades.stat(player, "KnifeRangeMult") + 4 then
		return
	end
	local pos = typeof(hitPos) == "Vector3" and hitPos or hit.Position
	local dir = (hit.Position - root.Position).Unit
	Damage.apply(player, hit, stat("Knife", "Damage") * Upgrades.stat(player, "KnifeDamageMult"), "knife", pos, dir)
end

local function onReload(player, weaponId)
	if weaponId ~= "Pistol" or not Survivors.body(player) or player:GetAttribute("Reloading") then
		return
	end
	local mag, reserve, size = player:GetAttribute("Mag"), player:GetAttribute("Reserve"), Combat.magSize(player)
	if mag >= size or reserve <= 0 or player:GetAttribute("Weapon") ~= "Pistol" then
		return
	end
	player:SetAttribute("Reloading", true)
	local token = os.clock()
	player:SetAttribute("ReloadToken", token)
	local time = (mag == 0 and stat("Pistol", "ReloadEmpty") or stat("Pistol", "Reload")) * Upgrades.stat(player, "ReloadMult")
	task.delay(time, function()
		if player:GetAttribute("ReloadToken") ~= token or player:GetAttribute("Weapon") ~= "Pistol" then
			return
		end
		local take = math.min(size - player:GetAttribute("Mag"), player:GetAttribute("Reserve"))
		player:SetAttribute("Mag", player:GetAttribute("Mag") + take)
		player:SetAttribute("Reserve", player:GetAttribute("Reserve") - take)
		player:SetAttribute("Reloading", false)
	end)
end

local function onEquip(player, slot)
	local weapon = SLOTS[slot]
	if not weapon or not Survivors.isPlaying(player) or not stamp(player, "equip", 0.1) then
		return
	end
	if player:GetAttribute("Downed") and weapon ~= "Pistol" then
		return
	end
	player:SetAttribute("Weapon", weapon)
	player:SetAttribute("Reloading", false)
	player:SetAttribute("ReloadToken", nil)
end

function Combat.start()
	local module = ReplicatedStorage.Shared.Config:FindFirstChild("Weapons")
	if module then
		local ok, t = pcall(require, module)
		weapons = ok and t or {}
	end
	Remotes.get("Fire").OnServerEvent:Connect(onFire)
	Remotes.get("Knife").OnServerEvent:Connect(onKnife)
	Remotes.get("Reload").OnServerEvent:Connect(onReload)
	Remotes.get("Equip").OnServerEvent:Connect(onEquip)
	game:GetService("Players").PlayerRemoving:Connect(function(p)
		last[p] = nil
	end)
end

return Combat
