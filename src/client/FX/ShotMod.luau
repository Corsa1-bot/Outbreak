-- How a gunsmith muzzle device changes a shot (Config/Attachments item .Sound / .Flash): the near shot's
-- layers, the room tail, the distant layer (FX/DistantShot) and the flash size. Used for our own shots (FX/GunFX) and
-- a teammate's (FX/Others) from the shooter's attrs Att_<gun>_Muzzle, so both hear the same thing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local A = require(ReplicatedStorage.Shared.Config.Attachments)
local Sounds = require(ReplicatedStorage.Shared.Config.Sounds)
local Gunsmith = require(ReplicatedStorage.Shared.Modules.Gunsmith)
local Sfx = require(script.Parent.Sfx)

local ShotMod = {}

-- 2026-12-06 (user: "terrible ... a pitch change is not what we need, new silencer noise per gun"): a suppressed shot is
-- now a real suppressed recording per gun (SUPP: family + pitch + volume ~ -6 dB under that gun's own report, measured in
-- Play) + the gun's own mechanism (bolt / action / belt) + a faint muffled ghost of its report so each gun still sounds
-- like itself. A compensator keeps the gun's report and adds a sharp per-gun crack (CompCrack) and a longer tail.
-- tail = room-tail volume, far = distant-layer gain (FX/DistantShot), ghost = the muffled report's volume
ShotMod.KIND = {
	Suppressed = { kind = "Suppressed", tail = 0.3, far = 0.2, ghost = 0.2, ghostEq = { 0, -8, -30 } },
	Comp = { kind = "Comp", vol = 1.12, tail = 1.3, far = 1.1, eq = { 0, 1, 4 } },
}

-- per gun: suppressed family (Config/Sounds Supp*), its volume and pitch; crack = the compensator crack's volume.
-- Tuned in Play (sum of PlaybackLoudness x Volume): suppressed ~40-60% of the plain shot; a comp
-- is a louder, brighter report + a crack you hear on the front of it.
local SUPP = {
	Pistol = { "SuppPistol", 0.074, 1.04, crack = 0.065 },
	Vandal = { "SuppPistol", 0.13, 1.12, crack = 0.115 },
	Sovereign = { "SuppPistol", 0.5, 0.86, crack = 0.428 },
	Warden = { "SuppPistol", 0.23, 0.88, crack = 0.205 },
	SMG = { "SuppSMG", 0.06, 1.06, crack = 0.065 },
	Rattler = { "SuppSMG", 0.05, 1.14, crack = 0.095 },
	Speakeasy = { "SuppSMG", 0.094, 0.94, crack = 0.125 },
	Patriot = { "SuppRifle", 0.18, 1.04, crack = 0.158 },
	Brigand = { "SuppRifle", 0.17, 0.98, crack = 0.18 },
	Kestrel = { "SuppRifle", 0.064, 1.1, crack = 0.068 },
	Ranger = { "SuppRifle", 0.17, 0.88, crack = 0.255 },
	Hammer = { "SuppRifle", 0.15, 0.84, crack = 0.158 },
	MG = { "SuppRifle", 0.14, 0.86, crack = 0.147 },
	Bulwark = { "SuppRifle", 0.14, 0.8, crack = 0.21 },
	Longbow = { "SuppRifle", 0.31, 0.74, crack = 0.33 },
	Shotgun = { "SuppRifle", 0.17, 0.78, crack = 0.222 },
	Mauler = { "SuppRifle", 0.19, 0.82, crack = 0.227 },
}
ShotMod.SUPP = SUPP

-- the device's treatment on `gun` for `src` (a Player, or a Studio Dev teammate rig carrying the same attrs); nil = none
function ShotMod.of(src: Instance?, gun: string?)
	if not src or type(gun) ~= "string" or not A.Guns[gun] then
		return nil
	end
	local id = Gunsmith.fitted(src :: any, gun).Muzzle
	local item = id and A.Items[id]
	return item and item.Sound and ShotMod.KIND[item.Sound] or nil, item and item.Flash or 1
end

local function eqOn(sound: Sound, eq)
	local e = Instance.new("EqualizerSoundEffect")
	e.LowGain, e.MidGain, e.HighGain = eq[1], eq[2], eq[3]
	e.Parent = sound
end

-- a playing copy (never the template a delayed Sfx.play hands back)
local function live(sound: Instance?, name: string): Sound?
	local cfg = Sounds[name]
	if sound and sound:IsA("Sound") and not (cfg and cfg.Delay) then
		return sound
	end
	return nil
end

-- what a layer is: the report (first layer), its boom / tail, a body thump, or the mechanism
local function role(name: string, i: number): string
	if i == 1 then
		return "report"
	elseif name:find("Boom") or name:find("Tail") then
		return "boom"
	elseif name:find("Body") then
		return "body"
	end
	return "mech"
end

-- Play one shot of `gun`: `layers` = its Config/Sounds layers (report first), `mod` = ShotMod.of, `at` = Sfx.play's
-- at, `gain` = an extra volume factor (a teammate's distance fade). Returns the playing copies (for callers' tweaks).
function ShotMod.play(gun: string, layers: { string }, mod, at: any?, gain: number?)
	local k = gain or 1
	local out = {}
	local function add(sound: Instance?, name: string, vol: number, pitch: number?, eq: { number }?)
		local s = live(sound, name)
		if s then
			s.Volume *= vol * k
			if pitch then
				s.PlaybackSpeed *= pitch
			end
			if eq then
				eqOn(s, eq)
			end
			table.insert(out, s)
		end -- (a delayed layer: Sfx hands back the template, which plays at its own volume)
	end
	local supp = mod and mod.kind == "Suppressed" and SUPP[gun]
	if supp then
		add(Sfx.play(supp[1], at), supp[1], supp[2], supp[3])
		for i, name in layers do
			local r = role(name, i)
			if r == "report" then
				add(Sfx.play(name, at), name, mod.ghost, nil, mod.ghostEq)
			elseif r == "body" then
				add(Sfx.play(name, at), name, 0.45, nil, { 0, -4, -12 })
			elseif r == "mech" then
				add(Sfx.play(name, at), name, 1)
			end -- the boom / tail is what a suppressor takes away
		end
		return out
	end
	for _, name in layers do
		add(Sfx.play(name, at), name, mod and mod.vol or 1, nil, mod and mod.eq)
	end
	if mod and mod.kind == "Comp" and SUPP[gun] then
		add(Sfx.play("CompCrack", at), "CompCrack", SUPP[gun].crack, SUPP[gun][3] * 1.04)
	end
	return out
end

-- scale one playing Sfx copy's volume (the room tail)
function ShotMod.scale(sound: Instance?, name: string, k: number)
	local s = live(sound, name)
	if s then
		s.Volume *= k
	end
end

return ShotMod
