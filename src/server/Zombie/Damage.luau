-- A player's bullet or knife hitting a zombie: hit zones, gore, kill, points, HitConfirm.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Points = require(ReplicatedStorage.Shared.Config.Points)
local Zombies = require(ReplicatedStorage.Shared.Config.Zombies)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Gore = require(script.Parent.Gore)
local Survivors = require(script.Parent.Parent.Services.Survivors)
local PlayerData = require(script.Parent.Parent.Services.PlayerData)
local Upgrades = require(script.Parent.Parent.Services.Upgrades)

local Damage = {}

local TORSO = { UpperTorso = true, LowerTorso = true, HumanoidRootPart = true }

function Damage.zone(part: BasePart, pos: Vector3): string
	if part.Name == "Head" then
		return "Head"
	end
	local localPos = part.CFrame:PointToObjectSpace(pos)
	if part.Name == "UpperTorso" and localPos.Y > part.Size.Y / 2 - 0.5 and math.abs(localPos.X) < part.Size.X * 0.3 then
		return "Head" -- the top of the neck line, right under the jaw
	elseif part.Name == "UpperTorso" and localPos.Y > part.Size.Y * 0.3 then
		return "Neck"
	elseif TORSO[part.Name] then
		return "Torso"
	end
	return "Limb"
end

-- The live zombie model a part belongs to, if any.
function Damage.zombieOf(part: Instance): Model?
	local folder = workspace:FindFirstChild("Zombies")
	local node = part
	while node and node.Parent ~= folder do
		node = node.Parent
	end
	return node
end

function Damage.apply(player: Player, part: BasePart, amount: number, kind: string, pos: Vector3, dir: Vector3)
	local zombie = Damage.zombieOf(part)
	local hum = zombie and zombie:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return
	end
	local zone = Damage.zone(part, pos)
	local mult = Zombies.HitMult[zone] + (zone == "Head" and Upgrades.stat(player, "HeadMultAdd") or 0)
	local dealt = kind == "knife" and amount or amount * mult
	if (workspace:GetAttribute("PowerUpOneShot") or 0) > workspace:GetServerTimeNow() then
		dealt = math.max(dealt, hum.Health) -- One Shot drop
	end
	local killing = dealt >= hum.Health
	if Gore.hit(zombie, part, dealt, killing, pos, dir, player, kind) then
		killing = true
	end

	local points, confirm
	if killing then
		zombie:SetAttribute("KillDir", dir)
		zombie:SetAttribute("KillPart", part.Name)
		hum.Health = 0
		if kind == "knife" then
			points, confirm = Points.Knife, "knife"
			Survivors.heal(player, Upgrades.stat(player, "KnifeHeal"))
		elseif zone == "Head" then
			points, confirm = Points.Head + Upgrades.stat(player, "HeadPointsAdd"), "head"
		else
			points, confirm = Points.Kill, "kill"
		end
		if zombie:GetAttribute("Crawler") then
			points += Upgrades.stat(player, "CrawlerPointsAdd")
		end
		points = math.floor(points * Upgrades.stat(player, "KillPointsMult"))
		Survivors.heal(player, Upgrades.stat(player, "KillHeal"))
		if kind == "bullet" and math.random() < Upgrades.stat(player, "RefundChance") then
			player:SetAttribute("Mag", (player:GetAttribute("Mag") or 0) + 1)
		end
		if math.random() < Upgrades.stat(player, "SplatterChance") then
			Gore.severRandom(zombie, dir)
		end
		PlayerData.addKill(player)
		player:SetAttribute("RunKills", (player:GetAttribute("RunKills") or 0) + 1)
		if confirm == "head" then
			player:SetAttribute("RunHeadshots", (player:GetAttribute("RunHeadshots") or 0) + 1)
		end
	else
		hum.Health -= dealt
		points, confirm = Points.Hit, "hit"
	end
	Survivors.addPoints(player, points)
	Remotes.get("HitConfirm"):FireClient(player, {
		kind = confirm, points = points, pos = pos, normal = -dir, part = part, zombie = zombie,
	})
end

return Damage
