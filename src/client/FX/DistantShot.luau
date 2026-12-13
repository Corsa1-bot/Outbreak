-- Teammates' gunshots heard from far away (user 2026-12-04: "when players are shooting in distance, have a distanced
-- shot play so you can hear it from far away"). A shot's own fire sound (FX/Sfx, Inverse roll-off, silent past 60
-- studs) is the NEAR layer; past ~50 studs it crossfades into a DISTANT layer: the same take low-passed
-- (EqualizerSoundEffect: highs cut, lows lifted), pitched down a little, with a reverb tail, arriving late by the speed
-- of sound (343 m/s, 1 stud = 0.28 m), audible to 400 studs. The tone is per gun class (pistol / rifle / LMG / shotgun
-- / sniper / explosive); energy weapons (Arc Coil, Gale) have none.
-- No new uploads: the Creator Store's licensed library has no distant-gunshot takes (searched 2026-12-04).
-- Cheap: a fixed pool of Quality.cap(8, 3) sounds with their effects made once; each shot takes the oldest slot, so at
-- most that many play at once whatever the squad fires. Volume is ours (roll-off off inside 400), panning stays 3D.
local TweenService = game:GetService("TweenService")

local Sfx = require(script.Parent.Sfx)
local Fx = require(script.Parent.Fx)
local Quality = require(script.Parent.Quality)

local DistantShot = {}

local NEAR_OUT = { 48, 75 } -- the near layer fades out over these studs (its own roll-off ends at 60)
local FAR_IN = { 45, 78 } -- the distant layer fades in over these
local FAR_OUT = { 330, 400 } -- and out over these
local LEVEL = 0.15 -- distant layer at 60 studs, x the take's own volume ...
local DROP = 0.5 -- ... falling as (60 / d) ^ DROP (0.1 / 0.6 measured ~0.01 at 300 studs on the pistol: too faint)
local STUD_SECONDS = 0.28 / 343 -- sound travel time per stud

-- per class: eq (low, mid, high dB), pitch x, gain x, reverb decay s
local CLASS = {
	pistol = { eq = { 2, -8, -28 }, pitch = 0.92, gain = 1, decay = 1.2 },
	rifle = { eq = { 3, -6, -24 }, pitch = 0.9, gain = 1.2, decay = 1.6 },
	lmg = { eq = { 4, -6, -24 }, pitch = 0.88, gain = 1.25, decay = 1.7 },
	shotgun = { eq = { 5, -8, -26 }, pitch = 0.88, gain = 1.1, decay = 1.8 },
	sniper = { eq = { 4, -5, -20 }, pitch = 0.85, gain = 1.6, decay = 2.4 },
	explosive = { eq = { 6, -8, -30 }, pitch = 0.8, gain = 1.6, decay = 2.6 },
}
local OF = {
	Pistol = "pistol", Warden = "pistol", Sovereign = "pistol", Vandal = "pistol", SMG = "pistol", Speakeasy = "pistol",
	Ranger = "rifle", Patriot = "rifle", Rattler = "rifle", Kestrel = "rifle", Bulwark = "rifle", Brigand = "rifle",
	MG = "lmg", Hammer = "lmg",
	Shotgun = "shotgun", Coachgun = "shotgun", Mauler = "shotgun",
	Longbow = "sniper",
	Thumper = "explosive", Quarrel = "explosive", Nova = "explosive", Lullaby = "explosive",
}

local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

-- the near layer's weight for a shot at `from` (1 = untouched, 0 = don't play it)
function DistantShot.near(from: Vector3): number
	return 1 - smooth(NEAR_OUT[1], NEAR_OUT[2], (from - workspace.CurrentCamera.CFrame.Position).Magnitude)
end

-- the pool
local slots = {}
local nextSlot = 1
local function slot()
	local n = Quality.cap(8, 3)
	nextSlot = (nextSlot - 1) % n + 1
	local s = slots[nextSlot]
	if not s then
		local at = Instance.new("Attachment")
		at.Name = "DistantShot"
		at.Parent = Fx.host
		local sound = Instance.new("Sound")
		sound.RollOffMode = Enum.RollOffMode.Linear
		sound.RollOffMinDistance, sound.RollOffMaxDistance = 1000, 1001 -- (no roll-off: the volume is set here)
		sound.Parent = at
		local eq = Instance.new("EqualizerSoundEffect")
		eq.Priority = 1
		eq.Parent = sound
		local verb = Instance.new("ReverbSoundEffect")
		verb.Priority = 0
		verb.Density, verb.Diffusion, verb.DryLevel, verb.WetLevel = 0.8, 0.9, -2, -5
		verb.Parent = sound
		s = { at = at, sound = sound, eq = eq, verb = verb, token = 0 }
		slots[nextSlot] = s
	end
	nextSlot += 1
	return s
end

-- the distant layer of `gun`'s shot (fire = its Config/Sounds name) from `from`; nothing when near or out of reach
-- gain: an extra volume factor (a suppressor's FX/ShotMod .far: it barely carries)
function DistantShot.play(gun: string?, fire: string?, from: Vector3, gain: number?)
	local class = gun and CLASS[OF[gun] or ""]
	if not class or not fire then
		return
	end
	local d = (from - workspace.CurrentCamera.CFrame.Position).Magnitude
	local w = smooth(FAR_IN[1], FAR_IN[2], d) * (1 - smooth(FAR_OUT[1], FAR_OUT[2], d))
	if w < 0.02 then
		return
	end
	local template, cfg, startAt = Sfx.take(fire)
	if not template then
		return
	end
	local s = slot()
	s.token += 1
	local token = s.token
	task.delay(d * STUD_SECONDS, function()
		if s.token ~= token then
			return -- (the slot went to a newer shot meanwhile)
		end
		local sound = s.sound
		if s.fade then
			s.fade:Cancel()
			s.fade = nil
		end
		sound:Stop()
		s.at.WorldPosition = from
		sound.SoundId = template.SoundId
		sound.SoundGroup = template.SoundGroup
		sound.PlaybackSpeed = (cfg.Pitch or 1) * class.pitch * (1 + (math.random() * 2 - 1) * 0.02)
		sound.Volume = template.Volume * class.gain * LEVEL * (60 / math.max(d, 60)) ^ DROP * w * (gain or 1)
		s.eq.LowGain, s.eq.MidGain, s.eq.HighGain = class.eq[1], class.eq[2], class.eq[3]
		s.verb.DecayTime = class.decay
		sound.TimePosition = startAt
		sound:Play()
		if cfg.Length then
			-- a take with more shots after the first: fade it out after the first instead of a hard cut (a soft tail)
			task.delay(cfg.Length / sound.PlaybackSpeed, function()
				if s.token == token then
					local fade = TweenService:Create(sound, TweenInfo.new(0.45), { Volume = 0 })
					s.fade = fade
					fade.Completed:Once(function(state)
						if state == Enum.PlaybackState.Completed and s.token == token then
							sound:Stop() -- (not playing on silently to the take's end)
						end
					end)
					fade:Play()
				end
			end)
		end
	end)
end

return DistantShot
