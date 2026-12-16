-- Which knife the player carries in slot 3: player attr StartKnife = a Config/Weapons key with KnifeSlot (the
-- Customise screen / admin /give set it). The slot, the quick-knife key and the Knife remote stay "Knife"; this
-- picks the stats and the model. Main-slot melee (Config/Weapons Melee) helpers sit here too.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)

local KnifeSlot = {}

function KnifeSlot.key(player: Player): string
	local k = player:GetAttribute("StartKnife")
	local c = type(k) == "string" and Weapons[k]
	return (type(c) == "table" and c.KnifeSlot) and k or "Knife"
end

function KnifeSlot.cfg(player: Player)
	return Weapons[KnifeSlot.key(player)]
end

-- the real key of a held weapon name: slot 3 is always called "Knife", its Vault Cell attrs sit on the knife it really is
-- (Cell_Hawk ...). name nil = the one in the player's hands.
function KnifeSlot.real(player: Player, name: string?): string?
	name = name or player:GetAttribute("Weapon")
	return if name == "Knife" then KnifeSlot.key(player) else name
end

-- is this weapon (slot name or key) inside the Vault Cell? (attr InVault = the real key)
function KnifeSlot.inVault(player: Player, name: string?): boolean
	local vault = player:GetAttribute("InVault")
	return vault ~= nil and vault == KnifeSlot.real(player, name)
end

-- swung, not shot: a main-slot melee or a knife-slot pick
function KnifeSlot.isBlade(name: string?): boolean
	local c = name and Weapons[name]
	return type(c) == "table" and (c.Melee == true or c.KnifeSlot == true)
end

function KnifeSlot.isMelee(name: string?): boolean
	local c = name and Weapons[name]
	return type(c) == "table" and c.Melee == true
end

return KnifeSlot
