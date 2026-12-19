-- Being near a boss slam: camera kick, blur, washed-out colour, ringing ears with the world muffled,
-- slowed legs and a drifting aim, all fading out together. Concussion.hit(power 0..1, seconds).
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Sfx = require(script.Parent.Parent.FX.Sfx)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Settings = require(script.Parent.Parent.Settings)

local player = Players.LocalPlayer

local blur = Instance.new("BlurEffect")
blur.Name = "Concussion"
blur.Size = 0
blur.Enabled = false
blur.Parent = Lighting

local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "Concussion"
grade.Enabled = false
grade.Parent = Lighting

-- muffles everything but music and UI while the ears ring
local muffle = {}
for _, name in { "SFX", "Ambience" } do
	local eq = Instance.new("EqualizerSoundEffect")
	eq.Name = "Concussion"
	eq.LowGain, eq.MidGain, eq.HighGain = 0, 0, 0
	eq.Enabled = false
	eq.Parent = Sfx.groups[name]
	table.insert(muffle, eq)
end

local Concussion = {}
local power, length, started = 0, 1, -99
local WARM, COLD = Color3.fromRGB(255, 226, 210), Color3.fromRGB(196, 218, 255)
local tint = WARM
local ring
local nextSway = 0

function Concussion.hit(p: number, time: number)
	p = math.clamp(p, 0, 1)
	local left = math.max(0, power * (1 - (os.clock() - started) / length))
	if p < left then
		return -- already worse off
	end
	power, length, started = p, time * (0.5 + 0.5 * p), os.clock()
	tint = WARM
	FirstPerson.kick(-9 * p, (math.random() - 0.5) * 6 * p, (math.random() - 0.5) * 10 * p)
	if ring then
		ring:Destroy()
	end
	ring = Sfx.play("EarRing")
	if ring then
		ring.Volume *= 0.4 + 0.6 * p
	end
	blur.Enabled, grade.Enabled = true, true
	for _, eq in muffle do
		eq.Enabled = true
	end
end

-- Stunned (server attrs StunnedUntil / StunnedSlow: run down by the Boulder's charge): a full-strength concussion plus
-- legs at StunnedSlow x speed for most of it, easing back over the last third
local stunFrom, stunUntil = 0, 0
local function onStun()
	local untilAt = player:GetAttribute("StunnedUntil") or 0
	local left = untilAt - workspace:GetServerTimeNow()
	if left <= 0 then
		return
	end
	-- StunPower / StunTint: the Hollow's roar stuns softer (you still see the fight) and cold
	local p = player:GetAttribute("StunPower") or 1
	local tintKind = player:GetAttribute("StunTint")
	if tintKind == "Sedate" or tintKind == "Legs" then
		-- the Head Doctor's syringes: only the legs (the sedated screen is Boss/HeadDoctor; a dose top-up must not ring the
		-- ears or kick the camera every 0.4 s in a cloud). "Legs": held by the Map 3 bosses (Chief foam, Overgrown web:
		-- their own client modules draw it)
		stunFrom = os.clock() < stunUntil and stunFrom or os.clock()
		stunUntil = os.clock() + left
		return
	end
	stunFrom, stunUntil = os.clock(), os.clock() + left
	power = 0 -- a fresh stun replaces whatever was fading
	Concussion.hit(p, left / 0.9 + 0.3)
	tint = player:GetAttribute("StunTint") == "Cold" and COLD or WARM
	FirstPerson.kick(-14 * p, (math.random() - 0.5) * 10 * p, (math.random() < 0.5 and -1 or 1) * 12 * p)
end
player:GetAttributeChangedSignal("StunnedUntil"):Connect(onStun)

local function stunSlow(): number
	local now = os.clock()
	if now >= stunUntil then
		return 1
	end
	local slow = player:GetAttribute("StunnedSlow") or 0.2
	local a = (now - stunFrom) / math.max(stunUntil - stunFrom, 0.01)
	local back = math.clamp((a - 0.67) / 0.33, 0, 1) -- full stun for two thirds, then the legs come back
	return slow + (1 - slow) * back * back
end

RunService.RenderStepped:Connect(function()
	if power <= 0 then
		local s = stunSlow()
		player:SetAttribute("SlowMult", s < 1 and s or nil)
		return
	end
	local a = (os.clock() - started) / length
	if a >= 1 then
		power = 0
		blur.Enabled, grade.Enabled = false, false
		for _, eq in muffle do
			eq.Enabled = false
		end
		player:SetAttribute("SlowMult", nil)
		return
	end
	-- k: the hit's strength now; the first beat is a white flash, then everything eases back
	local k = power * (1 - a) ^ 1.6
	local flash = math.max(0, 1 - a * 8)
	-- (2026-11-26: was blur 20 + a 0.35 white flash, near-blinding at full power; you must still see the fight)
	blur.Size = (Settings.get("MotionBlur") == false and 6 or 11) * k
	grade.Saturation = -0.45 * k
	grade.Contrast = -0.15 * k
	grade.Brightness = 0.18 * flash * power
	grade.TintColor = Color3.new(1, 1, 1):Lerp(tint, math.min(1, k * (tint == COLD and 2 or 1)))
	for _, eq in muffle do
		eq.HighGain = -40 * k
		eq.MidGain = -14 * k
	end
	if ring then
		ring.Volume = 0.35 * (0.4 + 0.6 * power) * (1 - a) ^ 0.7
	end
	player:SetAttribute("SlowMult", math.min(1 - 0.5 * k, stunSlow()))
	-- the aim drifts: soft random kicks the camera spring smooths into a sway
	if os.clock() >= nextSway then
		nextSway = os.clock() + 0.14
		FirstPerson.kick((math.random() - 0.5) * 3.2 * k, (math.random() - 0.5) * 4 * k, (math.random() - 0.5) * 3 * k)
	end
end)

return Concussion
