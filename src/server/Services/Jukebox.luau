-- The diner jukebox (user 2026-12-02: "juke box in corner of the diner, offer an option to play music when power is on,
-- 500 points, a random jazz song"). The JukeboxB prop gets a prompt: NEEDS POWER until workspace Power is on, then
-- PLAY JUKEBOX for 500 points. A random track from the list (never the one just played) plays from the jukebox in 3D,
-- for everyone near; while it plays the prompt is off and the neon pulses.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Survivors = require(script.Parent.Survivors)
local DevPrompt = require(script.Parent.DevPrompt)
local Daily = require(script.Parent.Daily)

local Jukebox = {}

local COST = 500
-- free, verified Creator Store jazz (APM / DistroKid official)
local TRACKS = {
	1845341094, -- Chill Jazz (APM)
	105647451905847, -- City Lights Swing
	135242814447458, -- Uptown Stroll
	112264709514001, -- Bossa Breeze
	140349625136896, -- Coffee Shop Jazz Hour
	101443293051695, -- Smooth Ambient Jazz Piano & Gentle Trumpet
	117496769617516, -- Elevator Jazz Easy Listening Groove
	140331368291861, -- Cozy Autumn Cafe Vibes
}

function Jukebox.start()
	local node = workspace:FindFirstChild("Map")
	for _, name in { "Level1", "Structure", "LastStop", "Diner", "JukeboxB" } do
		node = node and node:FindFirstChild(name)
	end
	local box = node
	if not box then
		warn("[Jukebox] no Map.Level1.Structure.LastStop.Diner.JukeboxB: no jukebox this server")
		return
	end
	local cf, size
	if box:IsA("Model") then
		cf, size = box:GetBoundingBox()
	elseif box:IsA("BasePart") then
		cf, size = box.CFrame, box.Size
	else
		return
	end
	local anchor = Instance.new("Part")
	anchor.Name = "JukeboxPrompt"
	anchor.Size = size
	anchor.CFrame = cf
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch, anchor.CastShadow = true, false, false, false, false
	anchor.Transparency = 1
	anchor.Parent = box

	local prompt = Instance.new("ProximityPrompt")
	prompt.Style = Enum.ProximityPromptStyle.Custom
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 6
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Kind", "Jukebox")
	prompt.Parent = anchor

	local sound = Instance.new("Sound")
	sound.Name = "Music"
	sound.Volume = 0.6
	sound.RollOffMinDistance = 12
	sound.RollOffMaxDistance = 90
	sound.Parent = anchor

	local neon = {} -- [part] = its own Transparency, put back after the pulse
	for _, d in box:GetDescendants() do
		if d:IsA("BasePart") and d.Material == Enum.Material.Neon then
			neon[d] = d.Transparency
		end
	end
	local last, playing, pulses, token = nil, false, {}, 0
	local refresh

	-- the music is over (ended, stopped, failed to load): pulses off, neon back as it was, prompt back on
	local function finish()
		token += 1
		if sound.IsPlaying then
			sound:Stop()
		end
		for _, t in pulses do
			t:Cancel()
		end
		table.clear(pulses)
		for p, tr in neon do
			p.Transparency = tr
		end
		if playing then
			playing = false
			refresh()
		end
	end

	function refresh()
		if not workspace:GetAttribute("Power") then
			if playing then -- the power went off (a new game): the music stops
				finish()
				return
			end
			prompt.Enabled = true
			prompt:SetAttribute("Label", "JUKEBOX - NEEDS POWER")
			prompt:SetAttribute("Cost", nil)
		else
			prompt.Enabled = not playing
			prompt:SetAttribute("Label", "PLAY JUKEBOX")
			prompt:SetAttribute("Cost", COST)
		end
	end

	local function play(player)
		if playing or not workspace:GetAttribute("Power") or not Survivors.standing(player) then
			return
		end
		local points = player:GetAttribute("Points") or 0
		if points < COST then
			return
		end
		player:SetAttribute("Points", points - COST)
		Daily.spend(player, COST)
		local pick
		repeat
			pick = TRACKS[math.random(#TRACKS)]
		until pick ~= last or #TRACKS < 2
		last = pick
		sound.SoundId = "rbxassetid://" .. pick
		sound.TimePosition = 0
		sound:Play()
		playing = true
		refresh()
		-- the neon pulses with the music
		for p, tr in neon do
			local t = TweenService:Create(p, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = math.min(1, tr + 0.35) })
			t:Play()
			table.insert(pulses, t)
		end
		-- a track that never loads would hold the jukebox forever: give it 10 s, then free it
		token += 1
		local mine = token
		task.delay(10, function()
			if mine == token and playing and not sound.IsLoaded then
				finish()
			end
		end)
	end

	sound.Ended:Connect(finish)
	prompt.Triggered:Connect(play)
	DevPrompt.register(prompt, play)
	workspace:GetAttributeChangedSignal("Power"):Connect(refresh)
	refresh()
	-- (a new match resets: the music stops when the round flow clears the map's power)
	Players.PlayerRemoving:Connect(function()
		if #Players:GetPlayers() <= 1 then
			finish()
		end
	end)
end

return Jukebox
