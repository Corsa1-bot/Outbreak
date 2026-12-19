-- Round-1 match intro (user 2026-12-03: "when player spawns in, wait a few seconds then say round 1 with a dramatic
-- sound effect and a radio comm in a radio voice saying 'Last until dawn...'"). Played by UI/RoundFlow on the round-1
-- Start event, once per match. Radio first, then the title (user 2026-12-03: "have radio play before the round 1
-- appears on screen so its in order"). Waits for the spawn fly-in (Camera/SpawnCam) to hand control back + AFTER_CAM s:
--   0.0  RADIO COMM: walkie panel crackles in on the left, speaker waves pulse while words are spoken, the Evac
--        Command call plays (music ducked under it; user 2026-12-03: "make it a few seconds longer at the start make a
--        script relevant and end it with the line we have now", then "should be 6 s") with the bottom subtitle in 2
--        chunks timed to the words (0.22 / 2.85), gone 0.3 s after the last word (6.19)
--   6.7  the radio clicks off (music back up)
--   7.1  ROUND 1 slams in on a dark band (whoosh from 6.9, metal slam + low boom, flash, shards, camera jolt)
--   8.1  the round-start music sting; 9.7 ROUND 1 fades, gone ~10.2 = Rounds.IntroTime (then Rounds.FirstSpawnGap)
-- Blackwell (Map 2) plays its own call instead (Config/Radio Lines.Intro, user 2026-12-14: where they are, the dead
-- power, the Warden's Key + the vault): 6.94 s of voice, so every beat after it lands 0.75 s later there.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local fit = require(script.Parent.Scale)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local SpawnCam = require(script.Parent.Parent.Camera.SpawnCam)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local RadioConfig = require(ReplicatedStorage.Shared.Config.Radio)

local player = Players.LocalPlayer

local AFTER_CAM = 1.4 -- the quiet beat after the fly-in before the radio (the server's FirstDelay matches it)
local OFF_AFTER = 0.51 -- the radio clicks off this long after the last word (Last Stop: 6.19 -> 6.7, clip 6.60 s)
-- the call (Config/Sounds RadioIntro, asset 113284220955081, 6.60 s clip, voice 0.22-6.19 s): subtitle chunks from
-- the words' measured start times (tools/vo/out/RadioIntro6.ogg envelope), and the spoken stretches (waves + lamp)
local CHUNKS = {
	{ 0.22, "Any survivors, this is Evac Command." },
	{ 2.85, "We can't reach you before sunrise... Last until dawn..." },
}
local WORDS = { { 0.2, 1.05 }, { 1.2, 2.4 }, { 2.85, 4.6 }, { 5.0, 6.19 } }
local VOICE_END = 6.19
local SUB_AFTER = 0.3 -- the subtitle leaves this long after the voice ends
local SUB_FADE = 0.2
local RADIO_GREEN = Color3.fromRGB(150, 214, 120)
local BIG = 1.75 -- TextSize stops at 100: the title is drawn at 100 and scaled up (~175 px on 1080p)

local gui = new("ScreenGui", {
	Name = "RoundIntro",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 8,
	Enabled = false,
	ScreenInsets = Enum.ScreenInsets.None,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

local function label(props)
	props.BackgroundTransparency = 1
	props.FontFace = props.FontFace or Theme.Font
	props.TextColor3 = props.TextColor3 or Theme.Text
	return new("TextLabel", props)
end

-- fade helpers: remember each piece's shown transparency, tween between it and invisible
local FIELDS = {
	TextLabel = { "TextTransparency", "BackgroundTransparency" },
	Frame = { "BackgroundTransparency" },
	UIStroke = { "Transparency" },
}
local function remember(g)
	local looks = {}
	for _, d in g:GetDescendants() do
		local fields = FIELDS[d.ClassName]
		if fields then
			local look = {}
			for _, f in fields do
				look[f] = d[f]
			end
			looks[d] = look
		end
	end
	return looks
end
local function fadeTo(looks, shown, time, skip)
	local info = TweenInfo.new(time, Enum.EasingStyle.Quad)
	for d, look in looks do
		if skip and skip[d] then
			continue
		end
		local goal = {}
		for f, v in look do
			goal[f] = if shown then v else 1
		end
		if time <= 0 then
			for f, v in goal do
				d[f] = v
			end
		else
			TweenService:Create(d, info, goal):Play()
		end
	end
end

-- ROUND 1 reveal ------------------------------------------------------------------------------------------------------
local reveal = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.34),
	Size = UDim2.fromOffset(1920, 400),
	BackgroundTransparency = 1,
	Parent = gui,
})
fit(reveal)
local band = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.new(1, 0, 0, 300),
	BackgroundColor3 = Theme.Ink,
	BackgroundTransparency = 0.25,
	BorderSizePixel = 0,
	Parent = reveal,
}, {
	new("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.22, 0.15), NumberSequenceKeypoint.new(0.78, 0.15), NumberSequenceKeypoint.new(1, 1),
		}),
	}),
})
local rules = {}
for i, y in { 0.5 - 140 / 400, 0.5 + 140 / 400 } do
	rules[i] = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, y),
		Size = UDim2.fromOffset(1200, 3),
		BackgroundColor3 = Theme.Alert,
		BorderSizePixel = 0,
		Parent = reveal,
	}, {
		new("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0), NumberSequenceKeypoint.new(0.75, 0), NumberSequenceKeypoint.new(1, 1),
			}),
		}),
	})
end
local kicker = label({
	Text = "THE NIGHT BEGINS",
	TextSize = 26,
	TextColor3 = Theme.Khaki,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 74),
	Size = UDim2.fromOffset(800, 30),
	Parent = reveal,
})
local word = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(1200 / BIG, 190 / BIG),
	BackgroundTransparency = 1,
	Parent = reveal,
})
local pop = new("UIScale", { Scale = BIG, Parent = word })
-- red offset copy behind (the boss card's hot misprint), the title on top
local wordBack = label({ TextSize = 100, TextColor3 = Theme.Red, TextTransparency = 0.25, Position = UDim2.fromOffset(4, 3), Size = UDim2.fromScale(1, 1), Parent = word })
local wordTop = label({ TextSize = 100, Size = UDim2.fromScale(1, 1), Parent = word })
new("UIStroke", { Color = Theme.Ink, Thickness = 2, Transparency = 0.3, Parent = wordTop })
local count = label({
	TextSize = 36,
	TextColor3 = Theme.Alert,
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 298),
	Size = UDim2.fromOffset(800, 42),
	Parent = reveal,
})
new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.3, Parent = count })
local revealLooks = remember(reveal)

local flash = new("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = Color3.fromRGB(255, 240, 225),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 4,
	Parent = gui,
})

-- RADIO COMM panel ----------------------------------------------------------------------------------------------------
local radio = new("Frame", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.fromScale(0.03, 0.6),
	Size = UDim2.fromOffset(300, 104),
	BackgroundColor3 = Theme.Ink,
	BackgroundTransparency = 0.2,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Parent = gui,
}, {
	new("UIStroke", { Color = Theme.Khaki, Thickness = 1.5, Transparency = 0.55 }),
	new("Frame", { Size = UDim2.new(0, 5, 1, 0), BackgroundColor3 = RADIO_GREEN, BorderSizePixel = 0 }),
})
fit(radio)
-- walkie-talkie icon: body, antenna, grille, a lit tx lamp
local icon = new("Frame", { Position = UDim2.fromOffset(22, 14), Size = UDim2.fromOffset(76, 76), BackgroundTransparency = 1, Parent = radio })
new("Frame", { Position = UDim2.fromOffset(12, 22), Size = UDim2.fromOffset(34, 52), BackgroundColor3 = Theme.Khaki, BorderSizePixel = 0, Parent = icon }, {
	new("UICorner", { CornerRadius = UDim.new(0, 5) }),
})
new("Frame", { Position = UDim2.fromOffset(16, 2), Size = UDim2.fromOffset(5, 22), BackgroundColor3 = Theme.Khaki, BorderSizePixel = 0, Parent = icon })
for i = 0, 3 do
	new("Frame", { Position = UDim2.fromOffset(17, 44 + i * 6), Size = UDim2.fromOffset(24, 2), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = icon })
end
new("Frame", { Position = UDim2.fromOffset(17, 28), Size = UDim2.fromOffset(24, 10), BackgroundColor3 = Theme.Ink, BorderSizePixel = 0, Parent = icon })
local lamp = new("Frame", { Position = UDim2.fromOffset(35, 30), Size = UDim2.fromOffset(5, 5), BackgroundColor3 = RADIO_GREEN, BorderSizePixel = 0, Parent = icon })
-- speaker waves: three right-hand arcs (rings clipped to their right half) pulsing outward
local waves = {}
for i = 1, 3 do
	local clip = new("Frame", { Position = UDim2.fromOffset(46, 48 - 8 * i), Size = UDim2.fromOffset(8 * i + 2, 16 * i), BackgroundTransparency = 1, ClipsDescendants = true, Parent = icon })
	local ring = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(16 * i, 16 * i), BackgroundTransparency = 1, Parent = clip }, {
		new("UICorner", { CornerRadius = UDim.new(1, 0) }),
	})
	waves[i] = new("UIStroke", { Color = RADIO_GREEN, Thickness = 2.5, Transparency = 1, Parent = ring })
end
local header = label({
	Text = "RADIO  ·  CH 7",
	TextSize = 18,
	TextColor3 = RADIO_GREEN,
	TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.fromOffset(112, 28),
	Size = UDim2.fromOffset(170, 22),
	Parent = radio,
})
label({
	Text = "INCOMING",
	FontFace = Theme.Body,
	TextSize = 16,
	TextColor3 = Theme.Dim,
	TextXAlignment = Enum.TextXAlignment.Left,
	Position = UDim2.fromOffset(112, 52),
	Size = UDim2.fromOffset(170, 20),
	Parent = radio,
})
-- signal bars, top right
local bars = {}
for i = 1, 4 do
	bars[i] = new("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromOffset(244 + (i - 1) * 9, 70),
		Size = UDim2.fromOffset(6, 5 + i * 4),
		BackgroundColor3 = RADIO_GREEN,
		BorderSizePixel = 0,
		Parent = radio,
	})
end
-- the line itself, as a subtitle at the bottom centre (user 2026-12-03: "add subtitles at bottom when radio is on ...
-- then it goes away after its said"): "Radio:" in the radio green, the words in white, on a soft dark backing that
-- hugs the text; it fades in as the voice starts and out just after it ends
local subtitle = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.fromScale(0.5, 0.86),
	Size = UDim2.fromOffset(1100, 56),
	BackgroundTransparency = 1,
	Parent = gui,
})
fit(subtitle)
local SUB_BACK = 0.4
local subBack = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.fromScale(0.5, 1),
	Size = UDim2.fromOffset(0, 50),
	AutomaticSize = Enum.AutomaticSize.X,
	BackgroundColor3 = Theme.Ink,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Parent = subtitle,
}, {
	new("UICorner", { CornerRadius = UDim.new(0, 4) }),
	new("UIPadding", { PaddingLeft = UDim.new(0, 22), PaddingRight = UDim.new(0, 22) }),
})
local caption = label({
	Text = "",
	RichText = true,
	FontFace = Theme.Body,
	TextSize = 30,
	TextColor3 = Color3.new(1, 1, 1),
	TextTransparency = 1,
	Size = UDim2.fromScale(0, 1),
	AutomaticSize = Enum.AutomaticSize.X,
	Parent = subBack,
})
local function subtitleText(text, who: string?)
	-- who = the line's Label (Map 3's facility PA says "PA:"), else "Radio:"
	return ('<font color="#%s"><b>%s:</b></font>  %s'):format(RADIO_GREEN:ToHex(), who or "Radio", text)
end
local function showSubtitle(on)
	local info = TweenInfo.new(SUB_FADE, Enum.EasingStyle.Quad)
	TweenService:Create(subBack, info, { BackgroundTransparency = if on then SUB_BACK else 1 }):Play()
	TweenService:Create(caption, info, { TextTransparency = if on then 0 else 1 }):Play()
end
-- static: thin bright bars flickering across the panel
local static = {}
for i = 1, 9 do
	static[i] = new("Frame", {
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = Color3.fromRGB(220, 230, 215),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = radio,
	})
end
local radioLooks = remember(radio)
radioLooks[radio] = { BackgroundTransparency = radio.BackgroundTransparency }
for d in radioLooks do
	if d.ClassName == "Frame" and table.find(static, d) then
		radioLooks[d] = nil -- the flicker drives these itself
	end
end
for _, s in waves do
	radioLooks[s] = nil
end

local function hideAll()
	fadeTo(revealLooks, false, 0)
	fadeTo(radioLooks, false, 0)
	for _, s in static do
		s.BackgroundTransparency = 1
	end
	for _, s in waves do
		s.Transparency = 1
	end
	reveal.Visible, radio.Visible = false, false
	subBack.BackgroundTransparency, caption.TextTransparency = 1, 1
end
hideAll()

local rng = Random.new()

local function shards()
	local c = reveal.AbsolutePosition + reveal.AbsoluteSize / 2 - gui.AbsolutePosition
	for _ = 1, 22 do
		local size = rng:NextInteger(5, 13)
		local bit = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(c.X + rng:NextNumber(-260, 260), c.Y + rng:NextNumber(-40, 40)),
			Size = UDim2.fromOffset(size, size),
			Rotation = rng:NextInteger(0, 90),
			BackgroundColor3 = if rng:NextNumber() < 0.6 then Theme.Khaki else Theme.Alert,
			BorderSizePixel = 0,
			ZIndex = 3,
			Parent = gui,
		})
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(160, 420)
		local t = TweenService:Create(bit, TweenInfo.new(rng:NextNumber(0.6, 0.95), Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			Position = bit.Position + UDim2.fromOffset(math.cos(a) * d, math.sin(a) * d * 0.6),
			Rotation = bit.Rotation + rng:NextInteger(-200, 200),
			BackgroundTransparency = 1,
		})
		t:Play()
		t.Completed:Once(function()
			bit:Destroy()
		end)
	end
end

-- static burst on key-up / key-down: the bars and the panel itself flicker for `time` s
local function crackle(time, strength)
	local ends = os.clock() + time
	while os.clock() < ends do
		for _, s in static do
			if rng:NextNumber() < 0.45 * strength then
				s.Position = UDim2.new(0, 0, rng:NextNumber(0, 1), 0)
				s.Size = UDim2.new(rng:NextNumber(0.3, 1), 0, 0, rng:NextInteger(1, 4))
				s.BackgroundTransparency = rng:NextNumber(0.2, 0.7)
			else
				s.BackgroundTransparency = 1
			end
		end
		radio.BackgroundTransparency = 0.2 + rng:NextNumber(0, 0.35) * strength
		task.wait(0.035)
	end
	for _, s in static do
		s.BackgroundTransparency = 1
	end
	radio.BackgroundTransparency = 0.2
end

-- a call: { Sound, Chunks = { {start s, text}, ... }, Words = { {from, to}, ... }, VoiceEnd } (times from the clip start)
local INTRO = { Sound = "RadioIntro", Chunks = CHUNKS, Words = WORDS, VoiceEnd = VOICE_END }

-- this map's round-1 call
local function introLine()
	local map = workspace:FindFirstChild("Map")
	local level = map and map:FindFirstChild("Level1")
	if level and level:GetAttribute("Map") == "Blackwell" then
		return RadioConfig.Lines.Intro
	end
	if level and level:GetAttribute("Map") == "Lab" then
		return RadioConfig.Lines.LabIntro -- (Map 3: Evac Command on the lab, not Last Stop's "Last until dawn")
	end
	return INTRO
end

-- Studio: one line per call start / end, for the queue check (no overlaps, lengths)
local function logCall(what, key, line, at: number?)
	if RunService:IsStudio() then
		print(("[RadioQ] %s %s t=%.2f voice=%.2f lag=%.2f"):format(what, tostring(key), os.clock(), line.VoiceEnd, os.clock() - (at or os.clock())))
	end
end

local function radioComm(stop, line)
	line = line or INTRO
	radio.Visible = true
	fadeTo(radioLooks, true, 0.12)
	radio.Position = UDim2.new(0.03, -30, 0.6, 0)
	TweenService:Create(radio, TweenInfo.new(0.25, Enum.EasingStyle.Quart), { Position = UDim2.fromScale(0.03, 0.6) }):Play()
	Sfx.duck("Music", 0.3, 0.25)
	local voice = Sfx.play(line.Sound)
	if not voice then
		Sfx.play("RadioSquelch") -- (the voice clip carries its own squelch; until it is uploaded, the pack's one)
	end
	task.spawn(crackle, 0.22, 1)
	local t0 = os.clock()
	-- the subtitle: fades in with the first chunk, swaps text with a quick dip between chunks, fades out after the call
	for i, chunk in line.Chunks do
		task.delay(chunk[1] - (if i > 1 then 0.12 else 0), function()
			if i > 1 then
				TweenService:Create(caption, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { TextTransparency = 1 }):Play()
				task.wait(0.12)
				caption.Text = subtitleText(chunk[2], line.Label)
				TweenService:Create(caption, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { TextTransparency = 0 }):Play()
			else
				caption.Text = subtitleText(chunk[2], line.Label)
				showSubtitle(true)
			end
		end)
	end
	task.delay(line.VoiceEnd + SUB_AFTER, showSubtitle, false)
	-- waves pulse, the lamp and signal bars jitter while the voice speaks
	while not stop.now do
		local t = os.clock() - t0
		local talking = false
		for _, w in line.Words do
			if t >= w[1] and t <= w[2] + 0.1 then
				talking = true
				break
			end
		end
		for i, s in waves do
			local k = (t * 2.6 - (i - 1) * 0.28) % 1
			s.Transparency = if talking then 0.15 + 0.85 * k else 0.85
		end
		lamp.BackgroundTransparency = if talking and (t * 9) % 1 < 0.6 then 0 else 0.6
		for i, b in bars do
			b.BackgroundTransparency = if rng:NextNumber() < 0.12 * i then 0.75 else 0.05
		end
		task.wait()
	end
	for _, s in waves do
		s.Transparency = 1
	end
	Sfx.duck("Music", 1, 0.8)
	crackle(0.16, 0.8)
	TweenService:Create(radio, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(0.03, -20, 0.6, 0) }):Play()
	fadeTo(radioLooks, false, 0.18)
	task.wait(0.2)
	radio.Visible = false
end

local RoundIntro = {}
local arrived = {} -- keys that came in this match (StaleAfter); cleared by the round-1 intro
local introOn = false -- the round-1 intro is playing (a mid-match call waits for it)

-- Yields for the whole intro (UI/RoundFlow runs it in its queue). data = the round-1 Start event.
function RoundIntro.play(data)
	table.clear(arrived) -- a new match: StaleAfter starts over
	-- after the fly-in has handed back (it may still be starting: the menu fades first)
	local deadline = os.clock() + 12
	while (SpawnCam.running or player:GetAttribute("CamOverride") or player:GetAttribute("InMenu")) and os.clock() < deadline do
		task.wait(0.1)
	end
	if player:GetAttribute("InMenu") then
		return
	end
	while os.clock() < (SpawnCam.handedAt or 0) + AFTER_CAM do
		task.wait(0.05)
	end
	gui.Enabled = true
	introOn = true
	player:SetAttribute("FlowBusy", true)
	local t0 = os.clock()
	local function waitUntil(t)
		local left = t0 + t - os.clock()
		if left > 0 then
			task.wait(left)
		end
	end

	-- 1. the radio comm, played out in full
	local line = introLine()
	local RADIO_OFF = line.VoiceEnd + OFF_AFTER
	local SLAM_AT = RADIO_OFF + 0.4 -- ROUND 1 hits ~0.4 s after the radio clicks off
	local STING_AT = SLAM_AT + 1.0
	local FADE_AT = SLAM_AT + 2.6
	local stop = { now = false }
	local radioDone = false
	logCall("start", "Intro", line)
	task.spawn(function()
		radioComm(stop, line)
		radioDone = true
		logCall("end", "Intro", line)
	end)
	waitUntil(RADIO_OFF)
	stop.now = true

	-- 2. ROUND 1: the title drops in from big and hits ~0.4 s after the radio clicks off
	local n = tonumber(data.zombies) or 0
	local text = "ROUND " .. tostring(data.round or 1)
	wordTop.Text, wordBack.Text = text, text
	count.Text = n == 1 and "1 ZOMBIE" or n .. " ZOMBIES"
	for _, r in rules do
		r.Size = UDim2.fromOffset(0, 3)
	end
	waitUntil(SLAM_AT - 0.2)
	reveal.Visible = true
	pop.Scale = BIG * 2.6
	-- (the kicker and the count come in just after the hit)
	fadeTo(revealLooks, true, 0.1, { [kicker] = true, [count] = true })
	TweenService:Create(pop, TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.In), { Scale = BIG }):Play()
	local rush = Sfx.play("CamWhoosh")
	if rush then
		rush.PlaybackSpeed *= 0.8
	end
	waitUntil(SLAM_AT)
	-- the hit: slam + boom on contact
	Sfx.play("Round1Slam")
	Sfx.play("Round1Boom")
	flash.BackgroundTransparency = 0.55
	TweenService:Create(flash, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
	FirstPerson.kick(-1.6, 0, 1.4)
	shards()
	pop.Scale = BIG * 0.94
	TweenService:Create(pop, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = BIG }):Play()
	for _, r in rules do
		TweenService:Create(r, TweenInfo.new(0.7, Enum.EasingStyle.Quart), { Size = UDim2.fromOffset(1400, 3) }):Play()
	end
	-- a short shake on the card
	task.spawn(function()
		for k = 1, 10 do
			local a = (1 - k / 10) * 9
			word.Position = UDim2.new(0.5, rng:NextNumber(-a, a), 0.5, rng:NextNumber(-a, a))
			task.wait(0.03)
		end
		word.Position = UDim2.fromScale(0.5, 0.5)
	end)
	task.wait(0.15)
	TweenService:Create(kicker, TweenInfo.new(0.4), { TextTransparency = 0 }):Play()
	TweenService:Create(count, TweenInfo.new(0.4), { TextTransparency = 0 }):Play()

	-- 3. the round-start sting (user 2026-12-02: "sound music when each round starts"), then the title goes
	waitUntil(STING_AT)
	Sfx.play("RoundStart")
	waitUntil(FADE_AT)
	TweenService:Create(pop, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = BIG * 0.92 }):Play()
	fadeTo(revealLooks, false, 0.45)
	task.wait(0.5)
	while not radioDone do
		task.wait()
	end
	hideAll()
	gui.Enabled = false
	introOn = false
	player:SetAttribute("FlowBusy", false)
end

-- A mid-match radio call (World/Bunker: the bunker calls; World/Radio: the Blackwell + Last Stop tower calls), same
-- panel + subtitle as the intro's; queued, one at a time (never two at once), after the intro if it's playing.
-- line = { Sound, Chunks, Words, VoiceEnd } (see INTRO) + optional queue fields (Config/Radio):
--   SkipIf = { workspace attr = value }: dropped if it holds when its turn comes;
--   MaxWait = s it may wait before it's out of date and dropped (default Config/Radio MaxWait; Last Stop's calls 6);
--   Group = a newer call of the same group replaces one still waiting (the tower installs -> the next install / LsLive);
--   StaleAfter = { key, ... }: dropped once one of those calls has come in this match (a later step happened: LsChoice
--   after the vote's LsHeli1 / LsEndless);
--   Priority = rank among waiting calls (default 0; Last Stop's tower calls 1, so an older bunker call can't hold them up);
--   Must = rank 2 and never dropped (but by StaleAfter): cuts in ahead of every waiting call once the one playing
--   ends: the escape choice + helicopter calls (2026-12-15 fast run: ~15 s late behind install + bunker calls).
-- key = a name for the Studio [RadioQ] log (start/end/skip/drop, lag = s since the call arrived).
local queue, calling = {}, false
local function after(l): boolean
	for _, k in l.StaleAfter or {} do
		if arrived[k] then
			return true
		end
	end
	return false
end
local function stale(item): boolean
	local l = item.line
	if after(l) then
		return true
	end
	if not l.Must and os.clock() - item.at > (l.MaxWait or RadioConfig.MaxWait) then
		return true
	end
	for attr, value in l.SkipIf or {} do
		if workspace:GetAttribute(attr) == value then
			return true
		end
	end
	return false
end
function RoundIntro.radio(line, key)
	local item = { line = line, key = key or line.Sound, at = os.clock() }
	arrived[item.key] = true
	for i = #queue, 1, -1 do
		if after(queue[i].line) then
			logCall("drop", queue[i].key, queue[i].line, queue[i].at)
			table.remove(queue, i)
		end
	end
	if after(line) then
		logCall("drop", item.key, line, item.at)
		return
	end
	if line.Group then
		for i = #queue, 1, -1 do
			if queue[i].line.Group == line.Group then
				logCall("drop", queue[i].key, queue[i].line, queue[i].at)
				table.remove(queue, i)
			end
		end
	end
	table.insert(queue, item)
	if calling then
		return
	end
	calling = true
	task.spawn(function()
		while #queue > 0 do
			while introOn do
				for _, q in queue do
					q.at = os.clock() -- (the intro's wait doesn't count towards MaxWait)
				end
				task.wait(0.2)
			end
			-- the next call: the highest rank waiting (Must 2, else Priority or 0), oldest first within a rank
			local best, bestRank = 1, -1
			for i, q in queue do
				local r = if q.line.Must then 2 else q.line.Priority or 0
				if r > bestRank then
					best, bestRank = i, r
				end
			end
			local item = table.remove(queue, best)
			local l = item.line
			if stale(item) then
				logCall("skip", item.key, l, item.at)
			elseif not player:GetAttribute("InMenu") then
				gui.Enabled = true
				local stop = { now = false }
				task.delay(l.VoiceEnd + 0.45, function()
					stop.now = true
				end)
				logCall("start", item.key, l, item.at)
				radioComm(stop, l)
				logCall("end", item.key, l)
				if not introOn then
					gui.Enabled = false
				end
			end
		end
		calling = false
	end)
end

-- never over the menu
player:GetAttributeChangedSignal("InMenu"):Connect(function()
	if player:GetAttribute("InMenu") then
		gui.Enabled = false
	end
end)

return RoundIntro
