-- THE WARDEN'S SECRET (Blackwell easter egg), client half (server: Services/WardenEgg, build: Build/BlackwellSecret).
-- Everything is driven by attrs on Level1...WardenSecret:
--   Rec1Pos..Rec3Pos: the recorders. Until the secret is open each one hisses faintly (heard within ~10 studs).
--   Play = "order|kind|serverTime": a log plays from that recorder (tape: the voice + subtitles for anyone within
--     45 studs) or the tape chews (static burst).
--   Solved = serverTime: (fresh only) the bookcase grinds back through the false wall and slides aside (DoorClosed /
--     DoorBack / DoorOpen; the server snaps it open after), dust falls, everyone gets the banner, anyone in the office
--     gets a short camera shot of it.
--   Taken = name: a toast.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Sfx = require(script.Parent.Parent.FX.Sfx)
local Fx = require(script.Parent.Parent.FX.Fx)
local Theme = require(script.Parent.Parent.UI.Theme)
local Notice = require(script.Parent.Parent.UI.Notice)
local VaultBanner = require(script.Parent.Parent.UI.VaultBanner)

local WardenEgg = {}
local player = Players.LocalPlayer

local SEDATE = Color3.fromRGB(150, 205, 165)
local HEAR = 45 -- subtitles for anyone this close to the playing recorder
local OFFICE_MIN, OFFICE_MAX = Vector3.new(-62, 15, 36), Vector3.new(-36, 31, 48)
local SHOT_FROM, SHOT_AT = Vector3.new(-46.5, 22.8, 44.8), Vector3.new(-56.5, 20.6, 43.6)

-- the logs (tools/vo/tape.py printed the timings: seconds from the clip's start)
local TAPES = {
	TapeHollis1 = { who = "DR. HOLLIS", lines = {
		{ 0.82, "Doctor Hollis." }, { 2.21, "October the third." }, { 3.68, "More jars came up from under the morgue, still cold." },
		{ 7.27, "The Warden says, don't ask." }, { 9.65, "Patient eleven took the first dose tonight... and slept for nine days." },
	}, ends = 14.9 },
	TapeWarden = { who = "THE WARDEN", lines = {
		{ 0.82, "Warden's log." }, { 2.18, "October twenty-first." }, { 3.97, "Eleven woke up." },
		{ 5.27, "He doesn't breathe, and he won't stay down." },
		{ 8.19, "I've had the vault bricked shut... and locked the doctor's sleeping gun away, where only I will find it." },
	}, ends = 15 },
	TapeHollis2 = { who = "DR. HOLLIS", lines = {
		{ 0.82, "Hollis." }, { 1.8, "November ninth." }, { 3.18, "The drawers knock at night now." },
		{ 5.15, "That vault door was here before the asylum was." }, { 8.43, "Something down there is waiting for a key." },
		{ 11.08, "If anyone hears this... the Warden's wall." }, { 14.09, "Behind the books." },
	}, ends = 16.2 },
}
local BY_ORDER = { "TapeHollis1", "TapeWarden", "TapeHollis2" }
local DATES = { "3 OCT", "21 OCT", "9 NOV" }

local folder: Instance?

local function inOffice(): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local p = root and root.Position
	return p ~= nil and p.X > OFFICE_MIN.X and p.X < OFFICE_MAX.X and p.Y > OFFICE_MIN.Y and p.Y < OFFICE_MAX.Y
		and p.Z > OFFICE_MIN.Z and p.Z < OFFICE_MAX.Z
end

local function near(pos: Vector3, r: number): boolean
	local cam = workspace.CurrentCamera
	return cam ~= nil and (cam.CFrame.Position - pos).Magnitude <= r
end

-- subtitles: a dark strip low in the middle, the tape's tag over the line
local gui = Instance.new("ScreenGui")
gui.Name = "TapeSubtitles"
gui.ResetOnSpawn = false
gui.DisplayOrder = 30
gui.IgnoreGuiInset = true
local strip = Instance.new("Frame")
strip.AnchorPoint = Vector2.new(0.5, 1)
strip.Position = UDim2.new(0.5, 0, 0.86, 0)
strip.Size = UDim2.fromScale(0.62, 0.095)
strip.BackgroundColor3 = Theme.Ink
strip.BackgroundTransparency = 0.35
strip.BorderSizePixel = 0
strip.Visible = false
strip.Parent = gui
local head = Instance.new("TextLabel")
head.BackgroundTransparency = 1
head.Size = UDim2.fromScale(1, 0.34)
head.FontFace = Theme.Font
head.TextScaled = true
head.TextColor3 = Theme.Khaki
head.Parent = strip
local body = Instance.new("TextLabel")
body.BackgroundTransparency = 1
body.Position = UDim2.fromScale(0.03, 0.36)
body.Size = UDim2.fromScale(0.94, 0.58)
body.FontFace = Theme.Body
body.TextScaled = true
body.TextColor3 = Theme.Text
body.TextWrapped = true
body.Parent = strip
local playing = 0

local function subtitles(order: number, pos: Vector3)
	local tape = TAPES[BY_ORDER[order]]
	if not tape then
		return
	end
	playing += 1
	local id = playing
	local t0 = os.clock()
	head.Text = ("TAPE  -  %s  -  %s"):format(DATES[order], tape.who)
	body.Text = ""
	task.spawn(function()
		local i = 0
		while playing == id do
			local t = os.clock() - t0
			if t >= tape.ends then
				break
			end
			while tape.lines[i + 1] and t >= tape.lines[i + 1][1] do
				i += 1
				body.Text = tape.lines[i][2]
			end
			strip.Visible = i > 0 and near(pos, HEAR)
			task.wait(0.05)
		end
		if playing == id then
			strip.Visible = false
		end
	end)
end

-- the hiss on every recorder until the secret is open
local hiss = {}
local function hissing(on: boolean)
	for order = 1, 3 do
		local pos = folder and folder:GetAttribute(("Rec%dPos"):format(order))
		if on and not hiss[order] and typeof(pos) == "Vector3" then
			local at = Instance.new("Attachment")
			at.Name = "TapeHiss" .. order
			at.Parent = workspace.Terrain
			at.WorldPosition = pos
			Sfx.loop("TapeHiss", at)
			hiss[order] = at
		elseif not on and hiss[order] then
			hiss[order]:Destroy()
			hiss[order] = nil
		end
	end
end

local function onPlay()
	local raw = folder and folder:GetAttribute("Play")
	if type(raw) ~= "string" then
		return
	end
	local order, kind, t = raw:match("^(%d)|(%a+)|([%d%.]+)$")
	order, t = tonumber(order), tonumber(t)
	if not order or not t or workspace:GetServerTimeNow() - t > 2 then
		return -- a late joiner: the log already played
	end
	local pos = folder:GetAttribute(("Rec%dPos"):format(order))
	if typeof(pos) ~= "Vector3" then
		return
	end
	if kind == "tape" then
		Sfx.play(BY_ORDER[order], pos)
		subtitles(order, pos)
	else
		playing += 1 -- any log still on screen stops
		strip.Visible = false
		Sfx.play("TapeStatic", pos)
	end
end

-- dust shaken loose round the bookcase as it moves
local DUST = Fx.emitter({
	Texture = "rbxassetid://13013256540", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
	LightInfluence = 1, Color = ColorSequence.new(Color3.fromRGB(150, 140, 122)), Size = NumberSequence.new(0.6, 2.4),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(1.2, 2.2), Speed = NumberRange.new(0.5, 2), SpreadAngle = Vector2.new(60, 60),
	Acceleration = Vector3.new(0, -1.5, 0), Drag = 1.5, Rotation = NumberRange.new(0, 360),
})
local GRIT = Fx.emitter({
	Texture = "rbxasset://textures/particles/sparkles_main.dds", LightInfluence = 1, Color = ColorSequence.new(Color3.fromRGB(170, 160, 140)),
	Size = NumberSequence.new(0.08, 0), Lifetime = NumberRange.new(0.6, 1.1), Speed = NumberRange.new(0, 1), SpreadAngle = Vector2.new(30, 30),
	Acceleration = Vector3.new(0, -22, 0),
})

local function dustAlong(z0: number, z1: number, y: number, x: number, n: number)
	for i = 0, n - 1 do
		local z = z0 + (z1 - z0) * (i + 0.5) / n
		Fx.burst(DUST, Vector3.new(x, y, z), Vector3.yAxis, 2)
		Fx.burst(GRIT, Vector3.new(x, y, z), -Vector3.yAxis, 4)
	end
end

local function smooth(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

-- the bookcase: shudders, grinds straight back through the wall, a clunk, then slides aside behind it
local function openDoor()
	local f = folder :: Instance
	local ref = f:FindFirstChild("Door") :: ObjectValue?
	local door = ref and ref.Value :: Model?
	local closed, back, open = f:GetAttribute("DoorClosed"), f:GetAttribute("DoorBack"), f:GetAttribute("DoorOpen")
	if typeof(closed) ~= "CFrame" or typeof(back) ~= "CFrame" or typeof(open) ~= "CFrame" then
		return
	end
	local mid = closed.Position + Vector3.new(0.9, 4.7, 0)
	Sfx.play("SealGrind", mid)
	Sfx.play("DustFall", mid)
	dustAlong(40.2, 46.7, 25.5, -55.5, 6)
	local t0 = os.clock()
	local thudded = false
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local cf
		if t < 0.5 then
			cf = closed * CFrame.new(math.sin(t * 90) * 0.03, 0, math.sin(t * 70) * 0.02)
		elseif t < 1.8 then
			cf = closed:Lerp(back, smooth((t - 0.5) / 1.3)) * CFrame.new(0, 0, math.sin(t * 40) * 0.01)
		elseif t < 2.05 then
			cf = back
			if not thudded then
				thudded = true
				Sfx.play("SealThud", back.Position + Vector3.new(0, 3, 0))
				dustAlong(40.2, 46.7, 16.3, -55.8, 4)
			end
		elseif t < 3.6 then
			cf = back:Lerp(open, smooth((t - 2.05) / 1.55))
		else
			cf = open
			conn:Disconnect()
		end
		if door and door.Parent then
			door:PivotTo(cf)
		end
	end)
end

-- a short shot of the wall for anyone standing in the office (the HUD and gun stand aside: CamOverride)
local function cutscene()
	if not inOffice() or player:GetAttribute("CamOverride") then
		return
	end
	local cam = workspace.CurrentCamera
	local from = cam.CFrame
	local shot = CFrame.lookAt(SHOT_FROM, SHOT_AT)
	player:SetAttribute("CamOverride", true)
	local t0 = os.clock()
	RunService:BindToRenderStep("WardenEggCam", Enum.RenderPriority.Camera.Value + 20, function()
		local t = os.clock() - t0
		cam.CameraType = Enum.CameraType.Scriptable
		if t < 0.7 then
			cam.CFrame = from:Lerp(shot, smooth(t / 0.7))
		elseif t < 4.3 then
			cam.CFrame = shot * CFrame.Angles(0, math.rad((t - 0.7) * -0.8), 0)
		elseif t < 4.8 then
			cam.CFrame = shot:Lerp(from, smooth((t - 4.3) / 0.5))
		else
			RunService:UnbindFromRenderStep("WardenEggCam")
			cam.CameraType = Enum.CameraType.Custom
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				cam.CameraSubject = hum
			end
			player:SetAttribute("CamOverride", nil)
		end
	end)
end

local function onSolved()
	local t = folder and folder:GetAttribute("Solved")
	hissing(type(t) ~= "number")
	if type(t) ~= "number" or workspace:GetServerTimeNow() - t > 3 then
		return -- shut again (a reset), or opened before we came
	end
	openDoor()
	cutscene()
	task.delay(1.2, function()
		VaultBanner.show({
			caption = "BLACKWELL ASYLUM",
			headline = "THE WARDEN'S SECRET FOUND",
			byline = "THE LULLABY WAITS IN HIS OFFICE",
			color = SEDATE,
			sounds = { "RevealLegendary" },
		})
	end)
end

function WardenEgg.start()
	task.spawn(function()
		local level
		repeat
			local map = workspace:FindFirstChild("Map")
			level = map and map:FindFirstChild("Level1")
			if not level then
				task.wait(1)
			end
		until level
		if level:GetAttribute("Map") ~= "Blackwell" then
			return
		end
		local structure = level:WaitForChild("Structure", 30)
		local bw = structure and structure:WaitForChild("Blackwell", 30)
		folder = bw and bw:WaitForChild("WardenSecret", 30)
		if not folder then
			return
		end
		gui.Parent = player:WaitForChild("PlayerGui")
		local f = folder :: Instance
		f:GetAttributeChangedSignal("Play"):Connect(onPlay)
		f:GetAttributeChangedSignal("Solved"):Connect(onSolved)
		f:GetAttributeChangedSignal("Taken"):Connect(function()
			local who = f:GetAttribute("Taken")
			if type(who) == "string" and not player:GetAttribute("InMenu") then
				Notice.toast(("%s TOOK THE LULLABY"):format(who:upper()), false)
			end
		end)
		hissing(type(f:GetAttribute("Solved")) ~= "number")
	end)
end

return WardenEgg
