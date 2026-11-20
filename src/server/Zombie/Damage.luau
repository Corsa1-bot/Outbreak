-- A player's bullet or knife hitting a zombie: hit zones, gore, kill, points, HitConfirm.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Points = require(ReplicatedStorage.Shared.Config.Points)
local Zombies = require(ReplicatedStorage.Shared.Config.Zombies)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Gore = require(script.Parent.Gore)
local Survivors = require(script.Parent.Parent.Services.Survivors)
local PlayerData = require(script.Parent.Parent.Services.PlayerData)

local Damage = {}

local TORSO = { UpperTorso = true, LowerTorso = true, HumanoidRootPart = true }

function Damage.zone(part: BasePart, pos: Vector3): string
	if part.Name == "Head" then
		return "Head"
	elseif part.Name == "UpperTorso" and part.CFrame:PointToObjectSpace(pos).Y > part.Size.Y * 0.3 then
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
	local dealt = kind == "knife" and amount or amount * Zombies.HitMult[zone]
	local killing = dealt >= hum.Health
	if Gore.hit(zombie, part, dealt, killing, pos, dir) then
		killing = true
	end

	local points, confirm
	if killing then
		zombie:SetAttribute("KillDir", dir)
		zombie:SetAttribute("KillPart", part.Name)
		hum.Health = 0
		if kind == "knife" then
			points, confirm = Points.Knife, "knife"
		elseif zone == "Head" then
			points, confirm = Points.Head, "head"
		else
			points, confirm = Points.Kill, "kill"
		end
		PlayerData.addKill(player)
	else
		hum.Health -= dealt
		points, confirm = Points.Hit, "hit"
	end
	Survivors.addPoints(player, points)
	Remotes.get("HitConfirm"):FireClient(player, { kind = confirm, points = points, pos = pos })
end

return Damage
