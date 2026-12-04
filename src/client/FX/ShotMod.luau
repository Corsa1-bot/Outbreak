-- How a gunsmith muzzle device changes a shot (Config/Attachments item .Sound / .Flash): the near fire sound's volume,
-- pitch and EQ, the room tail, the distant layer (FX/DistantShot) and the flash size. Used for our own shots (FX/GunFX)
-- and a teammate's (FX/Others) from the shooter's attrs Att_<gun>_Muzzle, so both hear the same thing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local A = require(ReplicatedStorage.Shared.Config.Attachments)
local Sounds = require(ReplicatedStorage.Shared.Config.Sounds)
local Gunsmith = require(ReplicatedStorage.Shared.Modules.Gunsmith)

local ShotMod = {}

-- vol / pitch on the near shot, eq = { low, mid, high } dB, tail = room-tail volume, far = distant-layer gain
ShotMod.KIND = {
	-- a muffled thump: much quieter, a touch higher, the crack cut, short tail, carries little
	Suppressed = { vol = 0.42, pitch = 1.07, eq = { -1, -6, -16 }, tail = 0.35, far = 0.2 },
	-- a sharper, slightly harder crack
	Comp = { vol = 1.08, pitch = 1.05, eq = { -2, 1, 4 }, tail = 1, far = 1 },
}

-- the device's treatment on `gun` for `src` (a Player, or a Studio Dev teammate rig carrying the same attrs); nil = none
function ShotMod.of(src: Instance?, gun: string?)
	if not src or type(gun) ~= "string" or not A.Guns[gun] then
		return nil
	end
	local id = Gunsmith.fitted(src :: any, gun).Muzzle
	local item = id and A.Items[id]
	return item and item.Sound and ShotMod.KIND[item.Sound] or nil, item and item.Flash or 1
end

-- treat one playing Sfx copy (never the template a delayed Sfx.play hands back)
function ShotMod.treat(sound: Instance?, name: string, mod)
	if not mod or not sound or not sound:IsA("Sound") then
		return
	end
	local cfg = Sounds[name]
	if cfg and cfg.Delay then
		return
	end
	sound.Volume *= mod.vol
	sound.PlaybackSpeed *= mod.pitch
	local eq = Instance.new("EqualizerSoundEffect")
	eq.LowGain, eq.MidGain, eq.HighGain = mod.eq[1], mod.eq[2], mod.eq[3]
	eq.Parent = sound
end

-- scale one playing Sfx copy's volume (the room tail)
function ShotMod.scale(sound: Instance?, name: string, k: number)
	local cfg = Sounds[name]
	if sound and sound:IsA("Sound") and not (cfg and cfg.Delay) then
		sound.Volume *= k
	end
end

return ShotMod
