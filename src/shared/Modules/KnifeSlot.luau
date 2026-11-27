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

function KnifeSlot.isMelee(name: string?): boolean
	local c = name and Weapons[name]
	return type(c) == "table" and c.Melee == true
end

return KnifeSlot
