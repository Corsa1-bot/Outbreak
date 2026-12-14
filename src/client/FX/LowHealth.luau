-- Low health (user pick 2026-12-14): below LOW of max health, while standing (UI/Downed owns the downed screen + its
-- pulse), the world goes a little muffled (an EQ on the SFX + Ambience groups, never UI), our own heavy breathing and a
-- slow heartbeat come in (Body group: no reverb, no muffle) that quickens as the health drops, and the screen edges
-- darken (dark edges under FX/ScreenBlood's red ones), throbbing with each beat. All of it eases out as health comes back.
-- LowHealth.k = the strength now (0..1), for Studio checks.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Sfx = require(script.Parent.Sfx)
local bloodGui = require(script.Parent.ScreenBlood)

local LOW = 0.3 -- of max health
local FULL = 0.05 -- at or under this: full strength
local RISE, FALL, DOWNED = 0.6, 1.6, 0.3 -- seconds to ease in / out / out when downed
local BPM = { 58, 112 } -- just under LOW .. at FULL
local MUFFLE = { High = -12, Mid = -3, Low = 1 } -- dB at full strength
local DARK = 0.6 -- edge opacity at full strength

local player = Players.LocalPlayer
local LowHealth = {}
LowHealth.k = 0

local muffles = {}
for _, name in { "SFX", "Ambience" } do
	local eq = Instance.new("EqualizerSoundEffect")
	eq.Name = "LowHealth"
	eq.LowGain, eq.MidGain, eq.HighGain = 0, 0, 0
	eq.Enabled = false
	eq.Parent = Sfx.groups[name]
	table.insert(muffles, eq)
end

-- dark edges, the same gradient frames as ScreenBlood's red ones, drawn under them
local edges = {}
for _, e in {
	{ UDim2.fromScale(0.36, 1), UDim2.fromScale(0, 0), Vector2.zero, 0 },
	{ UDim2.fromScale(0.36, 1), UDim2.fromScale(1, 0), Vector2.new(1, 0), 180 },
	{ UDim2.fromScale(1, 0.36), UDim2.fromScale(0, 0), Vector2.zero, 90 },
	{ UDim2.fromScale(1, 0.36), UDim2.fromScale(0, 1), Vector2.new(0, 1), 270 },
} do
	local f = Instance.new("Frame")
	f.Name = "LowHealthEdge"
	f.Size, f.Position, f.AnchorPoint = e[1], e[2], e[3]
	f.BackgroundColor3 = Color3.new(0, 0, 0)
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.ZIndex = 0
	local g = Instance.new("UIGradient")
	g.Rotation = e[4]
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.55, 0.7),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Parent = f
	f.Parent = bloodGui
	table.insert(edges, f)
end

local function target(): (number, boolean)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or hum.MaxHealth <= 0 or player:GetAttribute("InMenu") then
		return 0, false
	end
	if player:GetAttribute("Downed") then
		return 0, true
	end
	local r = hum.Health / hum.MaxHealth
	if r >= LOW then
		return 0, false
	end
	return 0.3 + 0.7 * math.clamp((LOW - r) / (LOW - FULL), 0, 1), false
end

local k, lastK, pulse, shown = 0, 0, 0, -1
local nextBeat, nextBreath = 0, 0

local function beat(strength: number)
	local lub = Sfx.play("LowHeart")
	if lub then
		lub.Volume *= strength
	end
	task.delay(0.24, function()
		local dub = Sfx.play("LowHeart")
		if dub then
			dub.Volume *= strength * 0.6
			dub.PlaybackSpeed *= 1.12
		end
	end)
	pulse = 1
end

RunService.Heartbeat:Connect(function(dt)
	local want, downed = target()
	local time = if want > k then RISE elseif downed then DOWNED else FALL
	k += math.clamp(want - k, -dt / time, dt / time)
	if k < 0.002 then
		k = 0
	end
	LowHealth.k = k
	local now = os.clock()
	if k > 0 and want > 0 then
		if now >= nextBeat then
			nextBeat = now + 60 / (BPM[1] + (BPM[2] - BPM[1]) * math.clamp((k - 0.3) / 0.7, 0, 1))
			beat(k)
		end
		if now >= nextBreath then
			nextBreath = now + 3.4 - 1.4 * k + math.random() * 0.5
			local s = Sfx.play("LowBreath")
			if s then
				s.Volume *= k
			end
		end
	else
		-- the first beat comes right away the next time
		nextBeat, nextBreath = now + 0.15, now + 0.6
	end
	if k ~= lastK then
		lastK = k
		for _, eq in muffles do
			eq.Enabled = k > 0
			eq.HighGain, eq.MidGain, eq.LowGain = MUFFLE.High * k, MUFFLE.Mid * k, MUFFLE.Low * k
		end
	end
	pulse = math.max(0, pulse - dt * 2.5)
	local alpha = math.floor(DARK * k * (0.82 + 0.18 * pulse) * 50 + 0.5) / 50
	if alpha ~= shown then
		shown = alpha
		for _, f in edges do
			f.BackgroundTransparency = 1 - alpha
		end
	end
end)

return LowHealth
