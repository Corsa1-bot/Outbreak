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
local ring
local nextSway = 0

function Concussion.hit(p: number, time: number)
	p = math.clamp(p, 0, 1)
	local left = math.max(0, power * (1 - (os.clock() - started) / length))
	if p < left then
		return -- already worse off
	end
	power, length, started = p, time * (0.5 + 0.5 * p), os.clock()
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

RunService.RenderStepped:Connect(function()
	if power <= 0 then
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
	blur.Size = (Settings.get("MotionBlur") == false and 8 or 20) * k
	grade.Saturation = -0.6 * k
	grade.Contrast = -0.2 * k
	grade.Brightness = 0.35 * flash * power
	grade.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(255, 226, 210), k)
	for _, eq in muffle do
		eq.HighGain = -40 * k
		eq.MidGain = -14 * k
	end
	if ring then
		ring.Volume = 0.35 * (0.4 + 0.6 * power) * (1 - a) ^ 0.7
	end
	player:SetAttribute("SlowMult", 1 - 0.5 * k)
	-- the aim drifts: soft random kicks the camera spring smooths into a sway
	if os.clock() >= nextSway then
		nextSway = os.clock() + 0.14
		FirstPerson.kick((math.random() - 0.5) * 3.2 * k, (math.random() - 0.5) * 4 * k, (math.random() - 0.5) * 3 * k)
	end
end)

return Concussion
