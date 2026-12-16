-- Last Stop (Map 1) END: the first-person CLIMB onto the evac helicopter (user 2026-12-15; the arrival before it is
-- World/EvacArrival, for everyone; shots + beats: assets/design/EvacCutscene/SHOTLIST.md). ONE climb a match (user
-- 2026-12-15: "just have the single cutscene when 1 player gets on helicopter and its just 1 players pov"): when the
-- FIRST player uses the ladder prompt, Services/EvacHeli sets EVERY match player's attr EvacCut (server start time) +
-- EvacCutBy (the climber's name) + EvacCutGlove (the climber's glove) and everyone plays this same climb from the
-- climber's POV (the arms wear the climber's glove), letterboxed, HUD + the live viewmodel off (CamOverride), prompts
-- off. Only the climber may skip: SPACE jumps to the end card once seen (attr EvacCutSkip, the climber's only) and tells
-- the server ("CutDone": everyone boards). Everyone is safe + still meanwhile (server: Freeze, ForceField, Aboard).
-- The heli + ladder are the REAL ones' client drawing (World/EvacHeli), steered through EvacHeli.cine: the pose (a small
-- climb, then the lift-off), the ladder's sway (a 2-mode spring: a slow side-to-side pendulum + a quick shudder, kicked
-- by the catch, the zombie's struggle and the shot), the wash feel. The camera, the arms, the zombie all ride that
-- ladder frame, so when it shakes everything shakes with it.
-- Built here: the GAME'S OWN first-person arms (a copy of the live Combat/Viewmodel arms: the player's sleeves + glove
-- kit) gripping the rungs, then the right one drawing the pistol (Models.weapon "Pistol" in its own grip); the jumper (our
-- Walker1, animated by the Blender clips tools/anim/evaczombie: Leap = catch the rung one-handed, Hang = the struggle
-- loop, Fall = the head shot + falling back, landing on its back; the uploaded Animation assets, or World/
-- EvacZombieClips as a fallback); a small heap reaching up under the ladder; breathing + grunts + creaks + wind;
-- downwash grit + streaks past the eye, a vignette, a blur + grade pulse with each breath; the end card.
-- Timeline (s from the press): reach 0.35 | pulls 1.2 2.15 3.1 | leap 3.2, catch 4.0 (slow-mo 3.6-4.15) | look over
-- the right shoulder 3.3 | release 5.35, draw 5.45, SHOT 6.35 | look up 7.75, lift-off 7.95 | black 9.95, card 10.35 | stop 11.75.
-- Studio: workspace DevCutscene = "play" | "skip" | "preview" | "viewer" (as preview, seen as a non-climber: another
-- glove, no skip; Services/EvacHeli); DevCutT = s seeks the running one;
-- DevCutHold = s holds it there (stills).
local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config.EvacHeli)
local HeliPath = require(ReplicatedStorage.Shared.Modules.HeliPath)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Voices = require(ReplicatedStorage.Shared.Config.Voices)
local RadioLines = require(ReplicatedStorage.Shared.Config.Radio).Lines
local EvacHeli = require(script.Parent.EvacHeli)
local C = require(script.Parent.EvacCine)
local Clips = require(script.Parent.EvacZombieClips)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Fx = require(script.Parent.Parent.FX.Fx)
local Blood = require(script.Parent.Parent.FX.Blood)
local GloveKit = require(script.Parent.Parent.Combat.GloveKit)
local SleeveKit = require(script.Parent.Parent.Combat.SleeveKit)
local Models = require(script.Parent.Parent.Combat.Models)
local Theme = require(script.Parent.Parent.UI.Theme)
local new = require(script.Parent.Parent.UI.New)
local fit = require(script.Parent.Parent.UI.Scale)
local W = require(script.Parent.Parent.UI.Widgets)

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local rad = math.rad
local ease, easeIn, easeOut, span, clamp01, backOut = C.ease, C.easeIn, C.easeOut, C.span, C.clamp01, C.backOut
local key = C.key

local T = {
	blend = 0.5, -- from the player's own view onto the ladder
	reachL = 0.5, -- (not before the blend is done: the hands come up from under the view, they never hang at the ladder ahead)
	reachR = 0.75,
	pulls = { 1.2, 2.15, 3.1 }, -- each = one rung up over PULL s
	liftA = 1.6, -- the pilot pulls up a little (the horde is under the ladder)
	liftB = 3.4,
	leap = 3.2, -- the jumper's Leap clip starts (crouch; launch 3.4, catch at clip 0.8)
	look = 3.3, -- look down over the shoulder (on its scream)
	grab = 4.0, -- its hand shuts on the rung: the jolt
	climbA = 4.4, -- the heli climbing away with it on the ladder
	climbB = 7.0,
	release = 5.35, -- the right hand lets go of its rung
	draw = 5.45,
	shot = 6.35,
	lookUp = 7.75,
	lift = 7.95, -- lift-off
	black = 9.95,
	card = 10.35,
	stop = 11.75,
}
local HANG_AT = T.grab + 0.2 -- the Leap clip's end: the Hang loop from here
local PULL = 0.5
local RUNG = 2.238 -- rung spacing (Config/HeliKit Ladder)
local EYE_OUT = 1.6 -- eye off the ladder plane (ladder space: x out from the rungs, y up, z along the rungs)
local EYE0 = -30.3 + 4.6 -- standing on the lot (the bottom rung at -29.7, the lot 0.6 under it)
local HOLD_RUNG = 11 -- the jumper's rung (at our boots after three pulls), by its right end: it hangs off the ladder's side
local ARM_SCALE = 1.3 -- the viewmodel arms at world size for hands on real rungs (1.6 read as giant sleeves)
local ARM_REACH = 2.7 -- shoulder to fist (an R6 arm at the same scale; every rung grip is inside it)
local SHOULDER = Vector3.new(0, -1.45, 1.15) -- off the eye, ladder space (x out, y up, z = the side): just out of frame
local FOV = 70
-- the look over the shoulder (user 2026-12-15 "the camera flips like 180 degrees its too drastic, just a look over
-- shoulder to side and back"): degrees off the ladder, to the right + down; it follows the fall a little
local CLIMB_PITCH, SIDE_YAW, SIDE_PITCH = 17, 38, -50
local FALL_YAW, FALL_PITCH = 44, -54
local DUST = Color3.fromRGB(104, 98, 90)
local CLIP_IDS = { Leap = 91364639979299, Hang = 104694615667270, Fall = 120201286620589 } -- (assets/ids.md)
local PIN = Vector3.new(Clips.pin[1], Clips.pin[2], Clips.pin[3]) -- the rung hand's palm, HRP space, in the Hang
-- the leap in slow motion: cutscene time SLOW_A..SLOW_B plays at SLOW_K (the raw clock runs SLOW_EXTRA s longer)
local SLOW_A, SLOW_B, SLOW_K = 3.6, 4.15, 0.4
local SLOW_EXTRA = (SLOW_B - SLOW_A) * (1 / SLOW_K - 1)
local function tOf(raw: number): number
	if raw < SLOW_A then
		return raw
	end
	local r = SLOW_A + (raw - SLOW_A) * SLOW_K
	return if r <= SLOW_B then r else raw - SLOW_EXTRA
end
local function rawOf(t: number): number
	if t < SLOW_A then
		return t
	end
	return if t <= SLOW_B then SLOW_A + (t - SLOW_A) / SLOW_K else t + SLOW_EXTRA
end

local EvacCutscene = {}
local running = false

-- ---------------------------------------------------------------- the UI (letterbox, black, card, vignette, hints)
local gui = new("ScreenGui", {
	Name = "EvacCutscene",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 55,
	ScreenInsets = Enum.ScreenInsets.None,
	Enabled = false,
	Parent = player:WaitForChild("PlayerGui"),
})
-- vignette: stacked round holes (a huge stroke round a circle darkens everything outside it), each a bit bigger and
-- fainter, so the edge is soft (as Camera/SpawnCam)
local rings = {}
for i = 1, 12 do
	local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 1, Parent = gui })
	new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = f })
	local s = new("UIStroke", { Color = Color3.fromRGB(6, 4, 4), Thickness = 2500, Transparency = 1, Parent = f })
	rings[i] = { f = f, s = s }
end
local function vignette(radius: number, strength: number)
	local half = (gui.AbsoluteSize / 2).Magnitude
	for i, r in rings do
		local d = 2 * half * radius * (1 + (i - 1) * 0.045)
		r.f.Size = UDim2.fromOffset(d, d)
		r.s.Transparency = 1 - strength * 0.13
	end
end
local black = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 2, Parent = gui })
local flash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 244, 226), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 2, Parent = gui })
local bars = {}
for _, y in { 0, 1 } do
	table.insert(bars, new("Frame", {
		AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.new(1, 0, 0, 0),
		BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 3, Parent = gui,
	}))
end
local page = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1920, 1080), BackgroundTransparency = 1, ZIndex = 4, Parent = gui })
fit(page)
local cardTop = W.text({ Text = "LAST STOP", TextSize = 28, TextColor3 = Theme.Khaki, Position = UDim2.fromOffset(0, 384), Size = UDim2.fromOffset(1920, 36), TextTransparency = 1, ZIndex = 4, Parent = page })
local cardMain = W.text({ Text = "ESCAPED", TextSize = 120, Position = UDim2.fromOffset(0, 426), Size = UDim2.fromOffset(1920, 130), TextTransparency = 1, ZIndex = 4, Parent = page })
local cardScale = new("UIScale", { Scale = 1.25, Parent = cardMain })
local cardRule = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(960, 566), Size = UDim2.fromOffset(0, 3), BackgroundColor3 = Theme.Red, BorderSizePixel = 0, ZIndex = 4, Parent = page })
local cardSub = W.text({ Text = "NEXT  -  BLACKWELL ASYLUM QUARANTINE STATION", TextSize = 34, FontFace = Theme.Body, TextColor3 = Theme.Khaki, Position = UDim2.fromOffset(0, 586), Size = UDim2.fromOffset(1920, 44), TextTransparency = 1, ZIndex = 4, Parent = page })
local waitText = W.text({ Text = "", TextSize = 30, FontFace = Theme.Body, TextColor3 = Theme.Khaki, Position = UDim2.fromOffset(0, 930), Size = UDim2.fromOffset(1920, 40), TextTransparency = 1, ZIndex = 4, Parent = page })
local skipHint = W.text({
	Text = "SPACE  SKIP", TextSize = 22, FontFace = Theme.Body, TextColor3 = Theme.Dim, TextXAlignment = Enum.TextXAlignment.Right,
	Position = UDim2.fromOffset(1520, 1010), Size = UDim2.fromOffset(340, 30), Visible = false, ZIndex = 4, Parent = page,
})
-- SKIP on the ESCAPED card (user 2026-12-16): bottom right, for everyone, every time; SPACE / A do the same. In a squad it
-- counts up (the server waits for everyone). The unseen Modal button frees the mouse from the first-person lock meanwhile.
local cardBtn, cardLabel = W.button({ Name = "CardSkip", Text = "SKIP", TextSize = 30, Position = UDim2.fromOffset(1860, 1040), AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(250, 68), Parent = page })
cardBtn.ZIndex, cardLabel.ZIndex = 5, 5
cardBtn.Visible = false
new("TextButton", { Text = "", Modal = true, BackgroundTransparency = 1, Size = UDim2.fromOffset(1, 1), Parent = cardBtn })
-- the radio over the black: the voice + its words along the bottom, no walkie panel (UI/RoundIntro's is under this gui)
local RADIO_GREEN = Color3.fromRGB(150, 214, 120)
local subText = W.text({ Text = "", RichText = true, TextSize = 34, FontFace = Theme.Body, Position = UDim2.fromOffset(310, 890), Size = UDim2.fromOffset(1300, 50), TextTransparency = 1, ZIndex = 4, Parent = page })

-- plays a Config/Radio line; returns its stop (cut short = a quick fade)
local function speak(line): () -> ()
	local voice = Sfx.play(line.Sound)
	Sfx.duck("Music", 0.3, 0.25)
	local live = true
	local function fade(to: number, time: number)
		TweenService:Create(subText, TweenInfo.new(time, Enum.EasingStyle.Quad), { TextTransparency = to }):Play()
	end
	local function stop()
		if not live then
			return
		end
		live = false
		fade(1, 0.2)
		Sfx.duck("Music", 1, 0.8)
		if voice and voice.Parent then
			TweenService:Create(voice, TweenInfo.new(0.25), { Volume = 0 }):Play()
		end
	end
	for i, chunk in line.Chunks do
		task.delay(chunk[1] - (if i > 1 then 0.12 else 0), function()
			if live and i > 1 then
				fade(1, 0.12)
				task.wait(0.12)
			end
			if live then
				subText.Text = ('<font color="#%s"><b>Radio:</b></font>  %s'):format(RADIO_GREEN:ToHex(), chunk[2])
				fade(0, 0.15)
			end
		end)
	end
	task.delay(line.VoiceEnd + 0.4, stop)
	return stop
end

local function card(show: boolean, time: number?)
	local ti = TweenInfo.new(time or (if show then 1.1 else 0.8), Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for _, t in { cardTop, cardMain, cardSub } do
		TweenService:Create(t, ti, { TextTransparency = if show then 0 else 1 }):Play()
	end
	TweenService:Create(cardRule, ti, { Size = UDim2.fromOffset(if show then 560 else 0, 3) }):Play()
	if show then
		cardScale.Scale = 1.25
		TweenService:Create(cardScale, TweenInfo.new(3.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end

-- the card's SKIP up; returns what takes it down
local function cardSkips(): () -> ()
	local state = ReplicatedStorage:FindFirstChild("EvacHeli")
	local pressed = false
	local conns = {}
	local function look()
		local need = state and state:GetAttribute("CardNeed") or 1
		local have = state and state:GetAttribute("CardSkips") or 0
		cardLabel.Text = if need > 1 and have > 0 then ("SKIP  %d / %d"):format(have, need) elseif pressed then "SKIPPING" else "SKIP"
	end
	local function press()
		if pressed then
			return
		end
		pressed = true
		Sfx.play("MenuClick")
		Remotes.get("EvacHeli"):FireServer("CardSkip")
		look()
	end
	table.insert(conns, cardBtn.Activated:Connect(press))
	table.insert(conns, UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
			press()
		end
	end))
	if state then
		for _, k in { "CardSkips", "CardNeed" } do
			table.insert(conns, state:GetAttributeChangedSignal(k):Connect(look))
		end
	end
	look()
	cardBtn.Visible = true
	Players.LocalPlayer:SetAttribute("InCard", true) -- the cursor shows (Camera/FirstPerson)
	return function()
		cardBtn.Visible = false
		Players.LocalPlayer:SetAttribute("InCard", nil)
		for _, c in conns do
			c:Disconnect()
		end
	end
end

-- ---------------------------------------------------------------- the first-person arms (the game's own)
-- A copy of the live Combat/Viewmodel arms (the player's sleeves, the glove they wear: GloveKit's pieces are children of
-- their hosts), its two forearm assemblies only, at world size. Each arm is placed by its grip attachment (RightGrip /
-- LeftGrip: the pistol's handle line through the fist).
-- the glove a climber wears (Config/Market; none or unknown = the default one, as the live viewmodel)
local function gloveOf(key: string?)
	local Market = require(ReplicatedStorage.Shared.Config.Market)
	return Market.GloveByKey[key or ""] or Market.GloveByKey[Market.DefaultGlove]
end

local function copyArms(folder: Instance, glove: string?)
	local ok, Viewmodel = pcall(require, script.Parent.Parent.Combat.Viewmodel)
	local src = (ok and Viewmodel and Viewmodel.arms) or Models.arms()
	local holder = Instance.new("Model")
	holder.Name = "EvacArms"
	local out = {}
	for _, side in { "RightArm", "LeftArm" } do
		local node = src:FindFirstChild(side, true)
		local main = if node and node:IsA("BasePart") then node elseif node then node:FindFirstChildWhichIsA("BasePart") else nil
		if main then
			local was = main.Archivable
			main.Archivable = true
			local copy = main:Clone()
			main.Archivable = was
			copy.Parent = holder
			out[side] = copy
		end
	end
	if src ~= (ok and Viewmodel and Viewmodel.arms) then
		src:Destroy()
	end
	holder:PivotTo(CFrame.new(0, -500, 0)) -- (the copy stood at the live arms' spot, in view, until its first placing)
	holder.Parent = folder
	for _, d in holder:GetDescendants() do
		if d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("Constraint") or d:IsA("BaseScript") or d:IsA("Sound") then
			d:Destroy()
		end
	end
	-- visibility as the live loop keeps it (it won't run on a copy): glove pieces show (their host's Transparency), a
	-- block hand's own block hides under its glove, the melee fist stays off, the detailed hand on
	for _, d in holder:GetDescendants() do
		if d:IsA("BasePart") then
			C.quiet(d, true)
			d.CastShadow = false
			d.LocalTransparencyModifier = 0
			if d.Name:match("^Glove_") then
				local host = d.Parent
				d.Transparency = if host and host:IsA("BasePart") and host.Name ~= "RightFist" then math.min(host.Transparency, d.Transparency) else d.Transparency
			elseif d.Name == "RightFist" or d:FindFirstAncestor("RightFist") then
				d.Transparency = 1
			elseif d:GetAttribute("GloveTip") then
				d.LocalTransparencyModifier = 1
			end
		elseif d:IsA("SurfaceGui") then
			d.Enabled = true
		end
	end
	-- the climber's glove on the copy (the live arms wear OURS: a viewer of another player's climb)
	local theirs = gloveOf(glove)
	if theirs ~= gloveOf(player:GetAttribute("Gloves")) then
		GloveKit.wear(holder, theirs)
	end
	pcall(function()
		holder:ScaleTo(ARM_SCALE)
	end)
	local arms = {}
	for side, main in out do
		local grip = main:FindFirstChild(if side == "RightArm" then "RightGrip" else "LeftGrip", true) :: Attachment?
		if grip then
			local parts, offs = {}, {}
			for _, d in main:GetDescendants() do
				if d:IsA("BasePart") then
					table.insert(parts, d)
					table.insert(offs, main.CFrame:ToObjectSpace(d.CFrame))
				end
			end
			table.insert(parts, main)
			table.insert(offs, CFrame.identity)
			local gl = main.CFrame:ToObjectSpace(grip.WorldCFrame) -- (the grip in main space)
			local axis = Vector3.new(0, 0, if gl.Position.Z >= 0 then 1 else -1) -- main local: toward the hand
			local back = -axis * (main.Size.Z / 2) -- the forearm's elbow end (main space)
			arms[side] = {
				main = main, parts = parts, offs = offs, grip = gl, back = back, axis = axis,
				cfs = table.create(#parts),
				color = main.Color, material = main.Material,
			}
		end
	end
	return arms, holder
end

-- ---------------------------------------------------------------- the jumper's clips
-- The uploaded Animation assets on an Animator, scrubbed (speed 0, TimePosition per frame); World/EvacZombieClips
-- (the same frames from Blender) keyed straight into the Motor6Ds if the assets don't load
local function clipPlayer(z)
	local cp = { mode = "table", tracks = {}, active = nil :: string? }
	local hum = z.hum
	if hum then
		local animator = Instance.new("Animator")
		animator.Parent = hum
		local anims = {}
		for name, id in CLIP_IDS do
			local a = Instance.new("Animation")
			a.AnimationId = "rbxassetid://" .. id
			table.insert(anims, a)
			local ok, tr = pcall(function()
				return animator:LoadAnimation(a)
			end)
			if ok and tr then
				tr.Looped = name == "Hang"
				tr.Priority = Enum.AnimationPriority.Action4
				cp.tracks[name] = tr
			end
		end
		task.spawn(function()
			pcall(function()
				ContentProvider:PreloadAsync(anims)
			end)
		end)
	end
	-- (decided once, before the leap: every track loaded with a length, else the table)
	function cp.decide()
		local all = true
		for name in CLIP_IDS do
			local tr = cp.tracks[name]
			if not tr or tr.Length <= 0 then
				all = false
			end
		end
		cp.mode = if all then "tracks" else "table"
		if cp.mode == "table" and hum then
			local an = hum:FindFirstChildOfClass("Animator")
			if an then
				an:Destroy()
			end
		end
		return cp.mode
	end
	local function tablePose(name: string, ct: number)
		local clip = Clips[name]
		local f = ct * clip.fps
		local n = #clip.low
		if clip.loop then
			f = f % (n - 1)
		end
		f = math.clamp(f, 0, n - 1)
		local i0 = math.floor(f)
		local i1 = math.min(i0 + 1, n - 1)
		local u = f - i0
		for jn, flat in clip.joints do
			local j = z.joints[jn]
			if j then
				local a, b = i0 * 7, i1 * 7
				local ca = CFrame.new(flat[a + 1], flat[a + 2], flat[a + 3], flat[a + 4], flat[a + 5], flat[a + 6], flat[a + 7])
				local cb = CFrame.new(flat[b + 1], flat[b + 2], flat[b + 3], flat[b + 4], flat[b + 5], flat[b + 6], flat[b + 7])
				j.Transform = ca:Lerp(cb, u)
			end
		end
	end
	function cp.set(name: string, ct: number, fade: number?)
		if cp.mode == "tracks" then
			local tr = cp.tracks[name]
			if cp.active ~= name then
				if cp.active and cp.tracks[cp.active] then
					cp.tracks[cp.active]:Stop(fade or 0)
				end
				tr:Play(fade or 0, 1, 0)
				cp.active = name
			end
			tr:AdjustSpeed(0)
			tr.TimePosition = if name == "Hang" then ct % tr.Length else math.clamp(ct, 0, tr.Length - 0.001)
		else
			cp.active = name
			tablePose(name, ct)
		end
	end
	-- the body's lowest point under the HRP at clip time ct (HRP space y)
	function cp.low(name: string, ct: number): number
		local clip = Clips[name]
		local f = math.clamp(ct * clip.fps, 0, #clip.low - 1)
		local i0 = math.floor(f)
		local i1 = math.min(i0 + 1, #clip.low - 1)
		return clip.low[i0 + 1] + (clip.low[i1 + 1] - clip.low[i0 + 1]) * (f - i0)
	end
	return cp
end

-- ---------------------------------------------------------------- the climb
local function play(startServer: number, skippable: boolean, preview: boolean, glove: string?, by: string?)
	if running then
		return
	end
	local state = ReplicatedStorage:FindFirstChild("EvacHeli") :: Folder?
	local hover = state and state:GetAttribute("Hover")
	local T0 = state and state:GetAttribute("T0")
	if typeof(hover) ~= "CFrame" or type(T0) ~= "number" then
		warn("[EvacCutscene] no heli hover to play against")
		return
	end
	running = true
	-- (everything the cleanup undoes is declared here: an error mid-run still hands the game back)
	local folder = Instance.new("Folder")
	folder.Name = "EvacCutscene"
	folder.Parent = Fx.folder
	local conns = {}
	local hiddenChar = {}
	local release: (() -> ())? = nil
	local heldDof = {}
	local cardSkip: (() -> ())? = nil -- takes the card's SKIP down
	local hush: (() -> ())? = nil -- stops the card's radio line
	local ccRef, dofRef, blurRef = nil :: ColorCorrectionEffect?, nil :: DepthOfFieldEffect?, nil :: BlurEffect?
	local aborted = false
	local startCam = camera.CFrame
	player:SetAttribute("CamOverride", true) -- (first: the live viewmodel goes before our copy of its arms is made)
	local function body()

	local skip0 = C.skipList({ folder })
	local frame0 = EvacHeli.frame
	local ladder0 = if frame0 then frame0.ladder else hover * CFrame.new(6, 6.9, -1.6)
	local foot = ladder0 * Vector3.new(0.6, -30.3, 0)
	local gY0 = C.groundY(foot, skip0)
	local outX = Vector3.new(ladder0.XVector.X, 0, ladder0.XVector.Z).Unit -- out from the rungs (flat)
	local alongZ = Vector3.new(ladder0.ZVector.X, 0, ladder0.ZVector.Z).Unit
	local pileC = Vector3.new(foot.X, gY0, foot.Z)

	-- ---- the heap: local copies of the real zombie models reaching up under the ladder (behind the rungs + the
	-- left: the right side stays clear for the jumper's leap + fall, where the climber looks)
	local templates = C.zombieTemplates()
	local heap = {}
	local SLOTS = { -- r, angle (deg from out), crouch, lean, arm up, pitch in, arrive (s)
		{ 3.4, 135, 40, 30, 125, 26, 1.7 }, { 3.6, 190, 36, 28, 120, 24, 1.9 }, { 3.5, 235, 44, 32, 130, 28, 2.1 },
		{ 4.4, 160, 0, 14, 160, 14, 2.2 }, { 4.6, 215, 0, 12, 165, 12, 2.4 }, { 5.4, 125, 0, 10, 150, 10, 2.6 },
		{ 5.6, 105, 0, 12, 158, 12, 2.8 },
	}
	for i, s in SLOTS do
		local tpl = templates[(i - 1) % math.max(#templates, 1) + 1]
		local z = tpl and C.posable(tpl, "EvacHeap" .. i)
		if z then
			z.model.Parent = folder
			local a = rad(s[2])
			local dir = outX * math.cos(a) + alongZ * math.sin(a)
			z.slot = pileC + dir * s[1]
			z.crouch, z.lean, z.up, z.pitch, z.arrive = s[3], s[4], s[5], s[6], s[7]
			z.phase = math.random() * 6
			z.speed = 5 + math.random() * 3
			z.from = pileC + dir * (18 + math.random() * 6)
			z.runFor = 1.0
			z.groanAt = z.arrive + 0.6 + math.random() * 1.5
			z.root.CFrame = CFrame.new(0, -300, 0)
			table.insert(heap, z)
		end
	end

	-- ---- the jumper: our Walker1 (the clips were keyed on its rig)
	local jumper = nil
	do
		local list = C.zombieTemplates({ "Walker" })
		local pick = list[1]
		for _, m in list do
			if m.Name == "Walker1" then
				pick = m
			end
		end
		jumper = pick and C.posable(pick, "EvacJumper")
		if jumper then
			jumper.model.Parent = folder
			jumper.root.CFrame = CFrame.new(0, -300, 0)
			jumper.phase = 1.3
			jumper.speed = 6
			jumper.up, jumper.crouch, jumper.lean = 150, 30, 20
			-- a dark outline keeps the jumper's silhouette off the same-coloured heap under it (look-down reads)
			local hl = Instance.new("Highlight")
			hl.FillTransparency, hl.OutlineTransparency = 1, 0.25
			hl.OutlineColor = Color3.fromRGB(12, 10, 8)
			hl.DepthMode = Enum.HighlightDepthMode.Occluded
			hl.Parent = jumper.model
		end
	end
	local clips = jumper and clipPlayer(jumper)
	local rim = Instance.new("PointLight") -- the searchlight catching the jumper (a cool rim: the subject of the grab)
	rim.Color, rim.Range, rim.Brightness, rim.Shadows = Color3.fromRGB(196, 214, 255), 7, 0, false
	if jumper then
		rim.Parent = jumper.model:FindFirstChild("UpperTorso") or jumper.root
	end

	-- ---- the arms (the game's own) + upper-arm sleeves (the viewmodel arms are forearms only)
	print(("[EvacCut] climb from %s's POV (glove %s, %s)"):format(by or player.DisplayName, glove or "own",
		if skippable then "skippable" else "no skip"))
	local arms, armsModel = copyArms(folder, glove)
	local sleeveCol, sleeveMat = Color3.fromRGB(75, 80, 62), Enum.Material.SmoothPlastic
	if arms.RightArm then
		sleeveCol, sleeveMat = arms.RightArm.color, arms.RightArm.material
	end
	local upper = {}
	for _, side in { "RightArm", "LeftArm" } do
		local u = Instance.new("Part")
		u.Name = side .. "Upper"
		u.Shape = Enum.PartType.Cylinder
		u.Size = Vector3.new(0.9, 0.3, 0.3) * ARM_SCALE
		u.Color, u.Material = sleeveCol:Lerp(Color3.new(0, 0, 0), 0.08), sleeveMat
		C.quiet(u, true)
		u.CastShadow = false
		u.Parent = armsModel
		local e = Instance.new("Part")
		e.Name = side .. "Elbow"
		e.Shape = Enum.PartType.Ball
		e.Size = Vector3.one * 0.36 * ARM_SCALE
		e.Color, e.Material = u.Color, sleeveMat
		C.quiet(e, true)
		e.CastShadow = false
		e.Parent = armsModel
		upper[side] = { part = u, ball = e }
	end
	local HIDE = CFrame.new(0, -500, 0)
	-- the CLIMBING arms (user 2026-12-15: "just use our arm hand models r6 not r15 style going up", then "make sure the
	-- arms arent stretching too much" + "add our glove default look"): the viewmodel's R6 look, one sleeve block + the
	-- block fist in the real glove (Combat/GloveKit, the climber's skin or the default). One fixed size: an arm is
	-- ARM_REACH from the shoulder to the fist and is only moved + turned; the hand never goes past that reach.
	local clothCol, clothMat = sleeveCol, sleeveMat
	do
		local cloth = arms.RightArm and arms.RightArm.main:FindFirstChild("Sleeve", true)
		if cloth and cloth:IsA("BasePart") then
			clothCol, clothMat = cloth.Color, cloth.Material
		end
	end
	local R6W, R6END = 0.36, 0.38
	local blocks = {}
	for _, side in { "RightArm", "LeftArm" } do
		local function blk(name: string, size: Vector3): BasePart
			local q = Instance.new("Part")
			q.Name = name
			q.Size = size
			q.Color, q.Material = clothCol, clothMat
			C.quiet(q, true)
			q.CastShadow = false
			q.CFrame = CFrame.new(0, -500, 0)
			return q
		end
		local fist = blk(side .. "R6Glove", Vector3.new(R6W, R6W, R6END))
		fist:SetAttribute("GloveTip", -Vector3.zAxis)
		fist:SetAttribute("GloveBack", Vector3.yAxis)
		fist:SetAttribute("GloveLeft", side == "LeftArm")
		fist:SetAttribute("GloveArm", R6W)
		fist.Parent = folder
		GloveKit.wear(fist, gloveOf(glove or player:GetAttribute("Gloves")))
		local sleeve = blk(side .. "R6Sleeve", Vector3.new(R6W, R6W, ARM_REACH - R6END / 2))
		sleeve.Parent = folder
		SleeveKit.block(sleeve, -1) -- (the hand's at its -Z end)
		local parts, offs = { fist, sleeve }, { CFrame.identity, CFrame.new(0, 0, R6END / 2 + sleeve.Size.Z / 2 - 0.02) }
		for _, d in fist:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(parts, d)
				table.insert(offs, fist.CFrame:ToObjectSpace(d.CFrame))
			end
		end
		blocks[side] = { parts = parts, offs = offs, cfs = table.create(#parts) }
	end
	local function placeBlocks(side: string, at: Vector3?, dir: Vector3?, up: Vector3?)
		local bk = blocks[side]
		-- z runs from the fist back down the arm (dir), the back of the hand toward `up`
		local cf = if at and dir then CFrame.lookAt(at, at - dir, up or Vector3.yAxis) else HIDE
		for i, off in bk.offs do
			bk.cfs[i] = cf * off
		end
		workspace:BulkMoveTo(bk.parts, bk.cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	local function placeArm(side: string, gripCf: CFrame?, shoulder: Vector3?)
		local _ = shoulder
		local a = arms[side]
		local u = upper[side]
		if not a then
			return
		end
		if not gripCf or not shoulder then
			for i in a.offs do
				a.cfs[i] = HIDE
			end
			workspace:BulkMoveTo(a.parts, a.cfs, Enum.BulkMoveMode.FireCFrameChanged)
			u.part.CFrame, u.ball.CFrame = HIDE, HIDE
			return
		end
		local mainCf = gripCf * a.grip:Inverse()
		for i, off in a.offs do
			a.cfs[i] = mainCf * off
		end
		workspace:BulkMoveTo(a.parts, a.cfs, Enum.BulkMoveMode.FireCFrameChanged)
		-- a short sleeve on past the forearm's elbow end, along its line (a full upper arm from the shoulder ran past
		-- the lens and filled the frame: first-person games show forearms)
		local back = mainCf * a.back
		local along = mainCf:VectorToWorldSpace(-a.axis)
		local tip = back + along * 0.45
		u.part.Size = Vector3.new(0.6, u.part.Size.Y, u.part.Size.Z)
		u.part.CFrame = CFrame.lookAt((back + tip) / 2, tip) * CFrame.Angles(0, math.pi / 2, 0)
		u.ball.CFrame = HIDE
	end

	-- ---- the pistol (in the right hand's own grip)
	local pistol = Models.weapon("Pistol")
	pcall(function()
		pistol:ScaleTo(ARM_SCALE)
	end)
	C.strip(pistol)
	local pGrip = pistol:FindFirstChild("Grip", true) :: Attachment?
	local pMuzzle = pistol:FindFirstChild("Muzzle", true) :: Attachment?
	local pParts, pOffs = {}, {}
	local pBase = (pGrip and pGrip.WorldCFrame) or pistol:GetPivot()
	for _, d in pistol:GetDescendants() do
		if d:IsA("BasePart") then
			C.quiet(d, true)
			d.CastShadow = false
			table.insert(pParts, d)
			table.insert(pOffs, pBase:ToObjectSpace(d.CFrame))
		end
	end
	local muzzleOff = if pMuzzle then pBase:ToObjectSpace(pMuzzle.WorldCFrame) else CFrame.new(0, 0.42 * ARM_SCALE, -0.7 * ARM_SCALE)
	pistol.Parent = folder
	local pCfs = table.create(#pParts)
	-- muzzle layers on a host part moved with the gun: flare core, flame, sparks, smoke, a flash light
	local mHost = Instance.new("Part")
	mHost.Name = "Muzzle"
	mHost.Size = Vector3.one * 0.1
	mHost.Transparency = 1
	C.quiet(mHost, true)
	mHost.Parent = folder
	local mAtt = Instance.new("Attachment")
	mAtt.Parent = mHost
	local function mEmit(props)
		local e = Fx.emitter(props)
		e.Parent = mAtt
		return e
	end
	local mFlare = mEmit({ Texture = "rbxassetid://10598374841", LightEmission = 1, LightInfluence = 0, Brightness = 3, Color = ColorSequence.new(Color3.fromRGB(255, 238, 208)),
		Size = NumberSequence.new(1.5, 0.6), Transparency = NumberSequence.new(0.05, 1), Lifetime = NumberRange.new(0.05, 0.07), Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360), LockedToPart = true })
	local mFlame = mEmit({ Texture = "rbxassetid://89551661338530", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random,
		LightEmission = 1, LightInfluence = 0, Brightness = 2.5, Color = ColorSequence.new(Color3.fromRGB(255, 236, 200), Color3.fromRGB(255, 150, 70)), Size = NumberSequence.new(0.7, 1.1),
		Transparency = NumberSequence.new(0.05, 0.9), Lifetime = NumberRange.new(0.04, 0.06), Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360), LockedToPart = true })
	local mSpark = mEmit({ Texture = "rbxassetid://16171607099", LightEmission = 1, LightInfluence = 0, Brightness = 2, Color = ColorSequence.new(Color3.fromRGB(255, 230, 180), Color3.fromRGB(255, 140, 60)),
		Size = NumberSequence.new(0.08, 0), Squash = NumberSequence.new(1.8), Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(90), EmissionDirection = Enum.NormalId.Front,
		Lifetime = NumberRange.new(0.06, 0.16), Speed = NumberRange.new(14, 30), SpreadAngle = Vector2.new(20, 20), Drag = 4 })
	local mSmoke = mEmit({ Texture = "rbxassetid://13013256540", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		LightInfluence = 0.8, Color = ColorSequence.new(Color3.fromRGB(170, 166, 158)), Size = NumberSequence.new(0.35, 1.8), Transparency = NumberSequence.new(0.55, 1),
		Lifetime = NumberRange.new(0.6, 1.1), Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(18, 18), Drag = 3, Acceleration = Vector3.new(0, 6, 0),
		Rotation = NumberRange.new(0, 360), EmissionDirection = Enum.NormalId.Front })
	local mLight = Instance.new("PointLight")
	mLight.Color, mLight.Range, mLight.Brightness, mLight.Shadows = Color3.fromRGB(255, 196, 130), 16, 0, false
	mLight.Parent = mAtt
	local mBill = Instance.new("BillboardGui") -- (the flash as a timeline card: 1-2 frames, so a still or a hitch can't miss it)
	mBill.Name = "MuzzleCard"
	mBill.Size = UDim2.fromScale(2.4, 2.4)
	mBill.LightInfluence = 0
	mBill.Brightness = 4
	mBill.Enabled = false
	mBill.Adornee = mHost
	mBill.Parent = mHost
	local mImg = Instance.new("ImageLabel")
	mImg.BackgroundTransparency = 1
	mImg.Size = UDim2.fromScale(1, 1)
	mImg.Image = "rbxassetid://10598374841"
	mImg.ImageColor3 = Color3.fromRGB(255, 226, 180)
	mImg.Rotation = 37
	mImg.Parent = mBill
	local casing = Instance.new("Part")
	casing.Name = "Casing"
	casing.Size = Vector3.new(0.07, 0.07, 0.15) * ARM_SCALE
	casing.Color = Color3.fromRGB(196, 158, 78)
	casing.Material = Enum.Material.Metal
	casing.Transparency = 1
	C.quiet(casing, true)
	casing.Parent = folder
	local trA, trB = Instance.new("Attachment"), Instance.new("Attachment")
	trA.Parent, trB.Parent = mHost, workspace.Terrain
	local tracer = Instance.new("Beam")
	tracer.Attachment0, tracer.Attachment1 = trA, trB
	tracer.FaceCamera = true
	tracer.LightEmission, tracer.LightInfluence, tracer.Brightness = 1, 0, 3
	tracer.Color = ColorSequence.new(Color3.fromRGB(255, 226, 170))
	tracer.Width0, tracer.Width1 = 0.05, 0.02
	tracer.Transparency = NumberSequence.new(0.2, 0.7)
	tracer.Enabled = false
	tracer.Parent = mHost

	-- ---- the wash past the eye: grit + dust raining down from the rotor, fast light streaks, debris flecks
	local fill = Instance.new("Part") -- a soft fill on the arms + rungs (backlit they read as black blocks)
	fill.Name = "Fill"
	fill.Size = Vector3.one * 0.1
	fill.Transparency = 1
	C.quiet(fill, true)
	fill.Parent = folder
	local fillLight = Instance.new("PointLight")
	fillLight.Color, fillLight.Range, fillLight.Brightness, fillLight.Shadows = Color3.fromRGB(255, 226, 196), 9, 0, false
	fillLight.Parent = fill
	local rain = Instance.new("Part")
	rain.Name = "WashRain"
	rain.Size = Vector3.new(14, 1, 14)
	rain.Transparency = 1
	C.quiet(rain, true)
	rain.Parent = folder
	local rainE = Fx.emitter({
		Texture = "rbxassetid://80766095500800", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random, FlipbookStartRandom = true,
		Shape = Enum.ParticleEmitterShape.Box, EmissionDirection = Enum.NormalId.Bottom, Rate = 0,
		Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(26, 40), SpreadAngle = Vector2.new(14, 14),
		Size = NumberSequence.new(0.12, 0.5), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.55), NumberSequenceKeypoint.new(1, 1) }),
		Color = ColorSequence.new(DUST:Lerp(Color3.new(0.8, 0.77, 0.7), 0.3)), LightEmission = 0.08, LightInfluence = 0.7,
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-180, 180),
	})
	rainE.Enabled = true
	rainE.Parent = rain
	local rainStreak = Fx.emitter({
		Texture = "rbxassetid://16171607099", Shape = Enum.ParticleEmitterShape.Box, EmissionDirection = Enum.NormalId.Bottom, Rate = 0,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(90),
		Lifetime = NumberRange.new(0.25, 0.45), Speed = NumberRange.new(40, 60), SpreadAngle = Vector2.new(8, 8),
		Size = NumberSequence.new(0.06, 0.02), Transparency = NumberSequence.new(0.6, 1),
		Color = ColorSequence.new(Color3.fromRGB(190, 182, 166)), LightEmission = 0.2, LightInfluence = 0.6,
	})
	rainStreak.Enabled = true
	rainStreak.Parent = rain
	-- the searchlight + door lamp glinting off the grit: bright thin streaks (light catching the wash, not more dust)
	local glint = Fx.emitter({
		Texture = "rbxassetid://16171607099", Shape = Enum.ParticleEmitterShape.Box, EmissionDirection = Enum.NormalId.Bottom, Rate = 0,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(90),
		Lifetime = NumberRange.new(0.12, 0.22), Speed = NumberRange.new(55, 75), SpreadAngle = Vector2.new(10, 10),
		Size = NumberSequence.new(0.05, 0.01), Squash = NumberSequence.new(2.4), Transparency = NumberSequence.new(0.15, 1),
		Color = ColorSequence.new(Color3.fromRGB(255, 236, 206)), LightEmission = 1, LightInfluence = 0, Brightness = 2,
	})
	glint.Enabled = true
	glint.Parent = rain
	-- flecks: bits of leaf + paper whipped past by the wash
	local fleck = Fx.emitter({
		Texture = "rbxassetid://80766095500800", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random, FlipbookStartRandom = true,
		Shape = Enum.ParticleEmitterShape.Box, EmissionDirection = Enum.NormalId.Bottom, Rate = 0,
		Lifetime = NumberRange.new(0.6, 1.0), Speed = NumberRange.new(18, 30), SpreadAngle = Vector2.new(40, 40),
		Size = NumberSequence.new(0.08, 0.05), Transparency = NumberSequence.new(0.1, 0.6),
		Color = ColorSequence.new(Color3.fromRGB(70, 62, 48)), LightInfluence = 0.9, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-400, 400),
	})
	fleck.Enabled = true
	fleck.Parent = rain
	-- the heli's door lamp washing down the ladder (warm, overhead)
	local lamp = Instance.new("Part")
	lamp.Name = "DoorLamp"
	lamp.Size = Vector3.one * 0.2
	lamp.Transparency = 1
	C.quiet(lamp, true)
	lamp.Parent = folder
	local lampLight = Instance.new("SpotLight")
	lampLight.Face = Enum.NormalId.Bottom
	lampLight.Angle, lampLight.Range, lampLight.Brightness, lampLight.Shadows = 62, 40, 0, true
	lampLight.Color = Color3.fromRGB(255, 212, 160)
	lampLight.Parent = lamp

	-- the wind on the ladder (louder up the rope and at lift-off)
	local wind = Sfx.loop("WindLow")
	local windBase = if wind then wind.Volume else 0
	if wind then
		wind.Parent = folder
		wind.Volume = 0
	end

	-- grade, depth of field, blur (ours; a map DoF is held off meanwhile)
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "EvacCut"
	cc.Parent = Lighting
	local dof = Instance.new("DepthOfFieldEffect")
	dof.Name = "EvacCutDof"
	dof.FarIntensity, dof.NearIntensity, dof.FocusDistance, dof.InFocusRadius = 0, 0, 30, 30
	dof.Parent = Lighting
	local blur = Instance.new("BlurEffect")
	blur.Name = "EvacCutBlur"
	blur.Size = 0
	blur.Parent = Lighting
	ccRef, dofRef, blurRef = cc, dof, blur
	for _, e in Lighting:GetChildren() do
		if e:IsA("DepthOfFieldEffect") and e ~= dof and e.Enabled then
			heldDof[e] = true
			e.Enabled = false
		end
	end

	-- ---- take over
	ProximityPromptService.Enabled = false
	release = C.holdGuis(gui)
	gui.Enabled = true
	black.BackgroundTransparency = 1
	flash.BackgroundTransparency = 1
	waitText.TextTransparency = 1
	for _, b in bars do
		TweenService:Create(b, TweenInfo.new(0.5), { Size = UDim2.new(1, 0, 0.1, 0) }):Play()
	end
	skipHint.Visible = skippable
	local t0 = os.clock() - math.max(workspace:GetServerTimeNow() - startServer, 0)
	local skipped = false
	local function jump(to: number) -- (to: cutscene time)
		t0 = os.clock() - rawOf(to)
	end
	table.insert(conns, UserInputService.InputBegan:Connect(function(input)
		if skippable and not skipped and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA or input.UserInputType == Enum.UserInputType.Touch) then
			if tOf(os.clock() - t0) < T.black then
				skipped = true
				jump(T.black)
				skipHint.Visible = false
				if not preview then
					Remotes.get("EvacHeli"):FireServer("CutDone")
				end
			end
		end
	end))
	if RunService:IsStudio() then
		table.insert(conns, workspace:GetAttributeChangedSignal("DevCutT"):Connect(function()
			local to = workspace:GetAttribute("DevCutT")
			if type(to) == "number" then
				workspace:SetAttribute("DevCutT", nil)
				jump(to)
			end
		end))
	end

	-- ---- per-frame state
	local fired = {}
	local function once(name: string, at: number, t: number, fn)
		if t >= at and not fired[name] then
			fired[name] = true
			fn()
		end
	end
	local shake = 0
	local heliRoot = hover
	local function logBeat(name: string, tNow: number, list: { Sound? })
		local own = {}
		for _, x in list do
			table.insert(own, C.sndInfo(x))
		end
		local fr = EvacHeli.frame
		local hs = fr and fr.sounds or {}
		print(("[EvacCut] climb %-9s t=%5.2f | %s | rotor %s wash %s | wind %s"):format(name, tNow,
			if #own > 0 then table.concat(own, " ") else "-", C.sndInfo(hs.HeliRotor), C.sndInfo(hs.HeliWash), C.sndInfo(wind)))
	end
	-- the ladder's shake: a slow side-to-side pendulum (1) + a quick shudder (2) along the rungs, a slow in/out (3)
	local L = { s1 = 0, v1 = 0, s2 = 0, v2 = 0, s3 = 0, v3 = 0 }
	local function kick(side: number, shudder: number, inOut: number)
		L.v1 += side
		L.v2 += shudder
		L.v3 += inOut
	end
	local hitHead: Vector3? = nil
	local shotKick = 0
	local sideYaw, sidePitch = SIDE_YAW, SIDE_PITCH
	local casingPos, casingVel, casingRot = Vector3.zero, Vector3.zero, CFrame.identity
	local fall = nil :: any -- the fall's numbers, set at the shot
	local breathNext, breathK = 0.15, 0 -- the next breath (s) + how laboured (0..1)
	local breathPulse = 0 -- the blur / grade pulse, kicked by each breath
	local heartNext = 99
	local nextKick = HANG_AT

	local function heliPose(t: number): CFrame
		local real = HeliPath.pose(hover, workspace:GetServerTimeNow() - T0)
		local lift = 8.5 * ease(span(t, T.liftA, T.liftB)) + 3.5 * ease(span(t, T.climbA, T.climbB)) + 40 * easeIn(span(t, T.lift, T.lift + 3.2)) ^ 0.75
		local dip = rad(-9) * ease(span(t, T.lift + 0.4, T.lift + 2.4))
		return real * CFrame.new(0, 0, -6 * easeIn(span(t, T.lift, T.lift + 3))) * CFrame.Angles(dip, 0, 0) + Vector3.new(0, lift, 0)
	end
	EvacHeli.cine = {
		pose = function()
			-- (computed inside World/EvacHeli's step, so the heli, the ladder and our camera share one frame)
			heliRoot = heliPose(tOf(os.clock() - t0))
			return heliRoot
		end,
		sway = Vector2.zero,
		feel = 0.85,
	}

	local function eyeY(t: number): number
		local y = EYE0
		for _, p in T.pulls do
			y += RUNG * ease((t - p) / PULL)
		end
		y += RUNG * ease((t - (T.lift + 0.9)) / 0.6)
		return y
	end
	local function rungY(i: number): number
		return -0.6 - (i - 1) * RUNG
	end
	-- each hand's grabs: { time it starts moving, rung } (moves MOVE s, then holds): hand over hand, one rung each pull
	-- (third value: the hand comes up from under the view, it was off the ladder)
	local GRABS = {
		-- (the rung just over the eye: hands at head height, forearms running down out of frame; a rung higher put the
		-- forearms across the lens)
		LeftArm = { { T.reachL, 12 }, { 1.45, 11 }, { 2.33, 10 }, { 3.3, 9 } },
		RightArm = { { T.reachR, 12 }, { 1.77, 11 }, { 2.67, 10 }, { 3.6, 9 }, { 8.6, 8, true } },
	}
	local MOVE = 0.42
	local function shoulderOf(side: string, eye: Vector3, ladderCf: CFrame): Vector3
		return eye + ladderCf:VectorToWorldSpace(Vector3.new(SHOULDER.X, SHOULDER.Y, if side == "RightArm" then -SHOULDER.Z else SHOULDER.Z))
	end
	-- a climbing hand: the fist round its rung, off the bars up to the next one, shut on it again; before its first grab
	-- it comes up from under the view. The arm turns about its shoulder, the reach clamped to the arm (never stretched)
	local turnedAt: { [string]: number } = {} -- the last moment the head was turned away
	local function handPose(side: string, t: number, eye: Vector3, ladderCf: CFrame, away: number)
		local list = GRABS[side]
		local sz = if side == "RightArm" then -1 else 1 -- (our right = ladder -z)
		local function rungAt(i: number): Vector3
			return ladderCf * Vector3.new(0, rungY(i), sz * 0.4)
		end
		local below = eye + ladderCf:VectorToWorldSpace(Vector3.new(-0.8, -2.6, sz * 0.8))
		local pos, prev = below, nil
		local lift = 0
		for _, g in list do
			if t >= g[1] then
				local u = span(t, g[1], g[1] + MOVE)
				local from = if prev and not g[3] then rungAt(prev) else below
				pos = from:Lerp(rungAt(g[2]), ease(u))
				lift = math.sin(math.pi * u)
				pos += ladderCf.XVector * lift * 0.5 -- (off the bars)
			end
			prev = g[2]
		end
		pos += ladderCf.XVector * 0.12 -- (the fist's centre in front of its bar)
		-- (the head turned down past the shoulder, `away` 0..1: the turn swings the view right through the arms, and sliding
		-- them out of its way took them across the frame as a slab (user 2026-12-16, again). Not drawn while it is turned;
		-- when it comes back the hands rise from under the view, onto their rungs)
		if away > 0.03 then
			turnedAt[side] = t
			placeBlocks(side, nil, nil)
			placeArm(side, nil, nil)
			return
		end
		local back = turnedAt[side]
		local up = if back and t >= back then ladderCf.YVector * -2.2 * (1 - ease(span(t, back, back + 0.45))) else Vector3.zero
		pos += up
		local shoulder = shoulderOf(side, eye, ladderCf) + up
		local arm = pos - shoulder
		if arm.Magnitude > ARM_REACH then
			pos = shoulder + arm.Unit * ARM_REACH
		end
		placeBlocks(side, pos, -arm.Unit, ladderCf.XVector:Lerp(ladderCf.YVector, 0.3 + 0.4 * lift))
		placeArm(side, nil, nil)
	end
	local function placePistol(cf: CFrame?)
		for i, off in pOffs do
			pCfs[i] = if cf then cf * off else HIDE
		end
		workspace:BulkMoveTo(pParts, pCfs, Enum.BulkMoveMode.FireCFrameChanged)
		mHost.CFrame = if cf then cf * muzzleOff else HIDE
	end
	placeArm("RightArm", nil, nil)
	placeArm("LeftArm", nil, nil)
	placePistol(nil)

	-- ---- the heap + the jumper
	local function hangAt(ladderCf: CFrame): CFrame
		-- one hand on the rung's right end, its body hanging off the ladder's side, turned up at the climber:
		-- HRP = palm frame * -PIN
		local p = ladderCf * Vector3.new(0.05, rungY(HOLD_RUNG), -0.85)
		local face = (ladderCf.XVector + ladderCf.ZVector * 0.8).Unit
		return CFrame.fromMatrix(p, face:Cross(ladderCf.YVector), ladderCf.YVector, -face) * CFrame.new(-PIN)
	end
	local function zombieFrame(t: number, ladderCf: CFrame, dt: number)
		for _, z in heap do
			if t < z.arrive - z.runFor then
				z.root.CFrame = CFrame.new(0, -300, 0)
				continue
			end
			local u = span(t, z.arrive - z.runFor, z.arrive)
			local flat = z.from:Lerp(z.slot, u)
			local gy = C.groundY(flat, skip0)
			local face = Vector3.new(pileC.X - flat.X, 0, pileC.Z - flat.Z)
			face = if face.Magnitude > 0.1 then face.Unit else outX
			local p = Vector3.new(flat.X, gy + z.lift, flat.Z)
			if u < 1 then
				z.root.CFrame = CFrame.lookAt(p, p + face)
				C.poseRun(z, t)
			else
				z.settle = z.settle or t
				local k = ease(span(t, z.settle, z.settle + 0.5))
				local sway = math.sin(t * 1.3 + z.phase) * 4
				z.root.CFrame = CFrame.lookAt(p, p + face) * CFrame.Angles(rad(-(z.pitch + sway) * k), 0, rad(math.sin(t * 0.9 + z.phase) * 5 * k))
				C.poseReach(z, t, k)
			end
		end
		local z = jumper
		if not z then
			return
		end
		local start = pileC - outX * 0.4 - alongZ * 6.2
		local sp = Vector3.new(start.X, C.groundY(start, skip0) + z.lift, start.Z)
		local standRoot = CFrame.lookAt(sp, sp + alongZ)
		if t < T.leap then
			-- on the heap's edge to our right, clawing up with the others
			if t < 0.4 then
				z.root.CFrame = CFrame.new(0, -300, 0)
			else
				z.root.CFrame = standRoot * CFrame.Angles(rad(-14), 0, 0)
				C.poseReach(z, t, 1)
			end
			return
		end
		if not clips then
			return
		end
		if not fired.decide then
			fired.decide = true
			print("[EvacCut] jumper clips: " .. clips.decide())
		end
		local hang = hangAt(ladderCf)
		if t < HANG_AT then
			-- LEAP: crouch on the spot (clip 0-0.2), then a ballistic arc into the hang (0.2-0.8), the catch jolt to 1.0
			local ct = t - T.leap
			clips.set("Leap", ct)
			local u = span(ct, 0.2, 0.8)
			local from = standRoot.Position
			local p = from:Lerp(hang.Position, easeOut(u) * 0.35 + u * 0.65) + Vector3.new(0, math.sin(math.pi * u) * 1.6, 0)
			z.root.CFrame = if ct < 0.8 then CFrame.new(p) * standRoot.Rotation:Lerp(hang.Rotation, ease(u)) else hang
		elseif t < T.shot then
			-- HANG: one arm on the rung, the struggle loop
			clips.set("Hang", t - HANG_AT, 0.05)
			z.root.CFrame = hang
		else
			-- FALL: the shot snaps the head back, it lets go, tips back and lands on its back
			if not fall then
				local g = 60
				local side = (-outX * 0.3 - alongZ).Unit * 5.5 -- (off to our right, into the look, clear of the heap)
				local landX = hang.Position + side
				local gy = C.groundY(landX, skip0)
				local landY = gy - clips.low("Fall", 0.7)
				local d = math.max(hang.Position.Y - landY, 0.5)
				fall = { from = hang, g = g, tLand = math.sqrt(2 * d / g), gy = gy, out = side / math.max(math.sqrt(2 * d / g), 0.2) }
				print(("[EvacCut] jumper fall: %.1f studs, lands in %.2f s"):format(d, fall.tLand))
			end
			local tau = math.max(t - T.shot - 0.08, 0)
			local ct
			if tau < fall.tLand then
				ct = 0.08 + 0.62 * tau / fall.tLand
			else
				ct = math.min(0.7 + (tau - fall.tLand), 1.8)
			end
			if t - T.shot < 0.08 then
				ct = t - T.shot
			end
			clips.set("Fall", ct, 0.06)
			local tt = math.min(tau, fall.tLand)
			local p = fall.from.Position + fall.out * tt - Vector3.new(0, 0.5 * fall.g * tt * tt, 0)
			if tau >= fall.tLand then
				p = Vector3.new(p.X, fall.gy - clips.low("Fall", ct), p.Z)
				if not fired.thud then
					fired.thud = true
					local a = Sfx.play("BodyThud", p)
					local b = Sfx.play("OrderlyWallHit", p)
					logBeat("land", t, { a, b })
				end
			end
			z.root.CFrame = CFrame.new(p) * fall.from.Rotation
		end
	end

	-- ---- the frame
	local lastT = 0
	local function frame(dtRaw: number)
		local hold = if RunService:IsStudio() then workspace:GetAttribute("DevCutHold") else nil
		if type(hold) == "number" then
			t0 = os.clock() - rawOf(hold) -- (Studio stills: the timeline held, particles + springs run on)
		end
		local t = tOf(os.clock() - t0)
		local dt = math.clamp(t - lastT, 0, 0.1)
		if dt <= 0 then
			dt = math.min(dtRaw, 0.05) * (if type(hold) == "number" then 1 else 0)
		end
		lastT = t
		if not EvacHeli.frame then
			heliRoot = heliPose(t) -- (no live heli drawing: keep our own clock on it)
		end
		local fr = EvacHeli.frame
		local ladderCf = if fr then fr.ladder else hover * CFrame.new(6, 6.9, -1.6)

		-- ---- the ladder's shake (springs; the zombie's struggle drives the slow one while it hangs)
		local hanging = t >= T.grab and t < T.shot
		local drive1, drive3 = 0, 0
		if hanging then
			local w = (t - HANG_AT) / 2.0 * math.pi * 2
			drive1 = 0.16 * math.sin(w + 0.4) + 0.06 * math.sin(2 * w + 1.1)
			drive3 = 0.07 * math.sin(w)
		end
		local sdt = math.min(dt, 1 / 30)
		local steps = math.max(1, math.ceil(sdt / (1 / 240)))
		local h = sdt / steps
		for _ = 1, steps do
			L.v1 += (-2.6 ^ 2 * L.s1 - 2 * 0.14 * 2.6 * L.v1 + drive1) * h
			L.s1 += L.v1 * h
			L.v2 += (-12 ^ 2 * L.s2 - 2 * 0.2 * 12 * L.v2) * h
			L.s2 += L.v2 * h
			L.v3 += (-2.2 ^ 2 * L.s3 - 2 * 0.2 * 2.2 * L.v3 + drive3) * h
			L.s3 += L.v3 * h
		end
		-- (+ the climber's own weight shifting hand to hand, a slow wash swing)
		local climbSway = 0.012 * math.sin(t * 2.9) * span(t, 0.3, 1) * (1 - span(t, T.look, T.look + 0.5))
		EvacHeli.cine.sway = Vector2.new(L.s1 + L.s2 + climbSway + 0.02 * math.sin(t * 1.3), L.s3 + 0.03 * math.sin(t * 1.05 + 1))
		EvacHeli.cine.feel = if t < T.black then 0.85 + 0.15 * span(t, T.lift, T.lift + 1) else 1 - span(t, T.black, T.stop)

		-- ---- the camera: on the ladder, first person
		local y = eyeY(t)
		local wDown = ease(span(t, T.look, T.look + 0.9)) * (1 - ease(span(t, T.lookUp, T.lookUp + 1.3)))
		-- (it never leaves the ladder: the look down turns from where the climber's head is, user 2026-12-15 "camera is too
		-- far out from the ladder")
		local eye = ladderCf * Vector3.new(EYE_OUT, y, 0)
		-- hand-over-hand: the head dips as a hand lets go, rises with the pull
		local bob = 0
		for k, p in T.pulls do
			local u = span(t, p, p + PULL)
			bob += 0.18 * math.sin(math.pi * u) * (if k % 2 == 1 then 1 else -1)
		end
		eye += ladderCf.ZVector * bob * 0.6
		-- the wash buffets the climber: a heavy slow swing + a shudder
		eye += ladderCf.ZVector * (math.sin(t * 0.8) * 0.12) + ladderCf.XVector * (math.sin(t * 1.15 + 2) * 0.07)
		local zHead = if jumper and jumper.head and t >= T.leap then jumper.head.Position else ladderCf * Vector3.new(0.6, rungY(HOLD_RUNG) - 1.2, -1.2)
		-- the look as yaw + pitch off the ladder (both eased: the view turns, it never flips over)
		local wFall = ease(span(t, T.shot + 0.15, T.shot + 0.85))
		-- (while it hangs the look keeps its head in frame as the ladder swings, inside narrow limits)
		local hl = ladderCf:VectorToObjectSpace(zHead - eye)
		local wantYaw = math.clamp(math.deg(math.atan2(-hl.Z, math.max(-hl.X, 0.1))), 24, 42)
		local wantPitch = math.clamp(math.deg(math.atan2(hl.Y, Vector2.new(hl.X, hl.Z).Magnitude)) + 11, -57, -45)
		local k = math.min(dt * 5, 1)
		if t < T.shot then
			sideYaw += (wantYaw - sideYaw) * k
			sidePitch += (wantPitch - sidePitch) * k
		end
		local yaw = (sideYaw + (FALL_YAW - sideYaw) * wFall) * wDown + 2.2 * math.sin(t * 1.4) * (1 - wDown)
		local climbPitch = CLIMB_PITCH + 4 * math.sin(t * 2.3) + 16 * ease(span(t, T.lift, T.lift + 1.6)) -- (up to the heli as it lifts)
		local pitch = climbPitch + (sidePitch + (FALL_PITCH - sidePitch) * wFall - climbPitch) * wDown
		local cp = math.cos(rad(pitch))
		local look = eye + (outX * -math.cos(rad(yaw)) - alongZ * math.sin(rad(yaw))) * cp + Vector3.yAxis * math.sin(rad(pitch))
		local roll = 0
		for k, p in T.pulls do
			roll += rad(3.5) * math.sin(math.pi * span(t, p, p + PULL)) * (if k % 2 == 1 then 1 else -1)
		end
		roll += math.sin(t * 0.9) * rad(1.6) + math.noise(t * 3.1, 9) * rad(1.2)
		roll += L.s2 * 1.2 + L.s1 * 0.6 -- (the ladder's shake through the hands into the head)
		roll += rad(-4) * wDown -- (the head turned over the shoulder)
		local fov = FOV - 5 * wDown * span(t, T.draw, T.shot) + 3 * span(t, T.lift, T.lift + 1.2) -- a push as we aim
		shake = math.max(0, shake - dt * 1.8)
		local j = shake * shake * 0.35
		local camCf = CFrame.lookAt(eye, look, ladderCf.YVector) * CFrame.Angles(0, 0, roll)
		camCf *= CFrame.Angles(math.noise(t * 24, 4) * j * 0.4, math.noise(t * 24, 5) * j * 0.4, math.noise(t * 24, 6) * j * 0.3)
		camCf *= CFrame.new(math.noise(t * 26, 1) * j, math.noise(t * 26, 2) * j, 0)
		shotKick = math.max(0, shotKick - dt * 6)
		camCf *= CFrame.Angles(rad(3.5) * shotKick * shotKick, 0, 0)
		-- in from the player's own view
		local b = ease(span(t, 0, T.blend))
		local shown = if b < 1 then startCam:Lerp(camCf, b) else camCf
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = FOV + (fov - FOV) * b
		camera.CFrame = shown

		-- ---- breathing: laboured, ramping with the climb, sharp on the catch, held for the shot, let out after
		breathK = math.clamp(0.35 + 0.65 * span(t, 0.4, 3.4) - 0.5 * span(t, T.lift + 0.6, T.black), 0, 1)
		local holdBreath = t >= T.shot - 0.55 and t < T.shot + 0.35
		if t >= breathNext and t < T.black and not holdBreath then
			local s = Sfx.play(if breathK > 0.55 then "ClimbBreath" else "LowBreath")
			if s then
				s.Volume *= 0.7 + 0.6 * breathK
			end
			breathPulse = 1
			breathNext = t + (1.25 - 0.5 * breathK) * (0.9 + math.random() * 0.2)
		end
		if holdBreath then
			breathNext = math.max(breathNext, T.shot + 0.35)
		end
		breathPulse = math.max(0, breathPulse - dt * 2.4)
		-- the heart under it once the thing is on the ladder (lub-dub, a quick beat)
		if t >= T.grab and t < T.lookUp and t >= heartNext then
			Sfx.play("LowHeart")
			task.delay(0.22, function()
				local d = Sfx.play("LowHeart")
				if d then
					d.Volume *= 0.6
					d.PlaybackSpeed *= 1.12
				end
			end)
			heartNext = t + 0.62
		elseif t >= T.grab and heartNext == 99 then
			heartNext = t
		end

		-- ---- grade + DoF + blur + vignette
		local tense = clamp01(span(t, T.look, T.grab) - span(t, T.lookUp, T.lift + 1))
		cc.Contrast = 0.12 + 0.06 * tense
		cc.Saturation = -0.12 - 0.1 * tense - 0.06 * breathPulse
		cc.TintColor = Color3.fromRGB(255, 246, 232):Lerp(Color3.fromRGB(255, 226, 214), 0.5 * breathPulse * breathK)
		cc.Brightness = 0.02 + 0.07 * math.min(mLight.Brightness, 4) / 4 - 0.02 * breathPulse
		blur.Size = 1.6 * breathPulse * breathK + 5 * (1 - b) + 3 * math.exp(-((t - T.grab) / 0.12) ^ 2) * (if t >= T.grab - 0.3 then 1 else 0)
		if wDown > 0.4 then
			dof.FarIntensity, dof.FocusDistance, dof.InFocusRadius = 0.28, math.max((zHead - eye).Magnitude, 2), 5
		else
			dof.FarIntensity = math.max(dof.FarIntensity - dt * 0.6, 0.06)
			dof.FocusDistance, dof.InFocusRadius = 6, 10
		end
		vignette(0.98 - 0.1 * tense - 0.05 * breathPulse * breathK, (0.55 + 0.3 * tense + 0.15 * breathPulse) * (1 - ease(span(t, T.black - 0.2, T.black + 0.3))))

		-- ---- arms + pistol
		-- (your own body and whoever stands at the ladder: the view flies off your head and through theirs)
		for _, p in Players:GetPlayers() do
			local c = p.Character
			local r = c and c.PrimaryPart
			if c and (p == player or r and (r.Position - foot).Magnitude < 14) then
				for _, d in c:GetDescendants() do
					if d:IsA("BasePart") or d:IsA("Decal") then
						if hiddenChar[d] == nil then
							hiddenChar[d] = d.LocalTransparencyModifier
						end
						d.LocalTransparencyModifier = 1
					end
				end
			end
		end
		if t < T.blend then
			-- still on the way from the player's own eyes to the ladder: arms drawn now would hang there by themselves
			-- (user 2026-12-16: "his arms that flash for a second")
			for _, side in { "RightArm", "LeftArm" } do
				placeArm(side, nil, nil)
				placeBlocks(side, nil, nil)
			end
			placePistol(nil)
		elseif t < T.black then
			handPose("LeftArm", t, eye, ladderCf, wDown)
			local rightFree = t >= T.release and t < GRABS.RightArm[#GRABS.RightArm][1]
			if rightFree then
				-- the pistol: the arm comes up from the holster under the view (never from the rung across the lens), into the aim, the shot, lowered
				local aimAt = if hitHead and t < T.shot + 0.12 then hitHead :: Vector3 else zHead
				local hip = camCf * CFrame.new(Vector3.new(0.42, -0.3, -0.95) * ARM_SCALE)
				local aim = CFrame.lookAt(hip.Position, aimAt) * CFrame.Angles(rad(2), rad(4), rad(-2))
				local low = camCf * CFrame.new(1.0, -2.3, -0.2) * CFrame.Angles(rad(-70), rad(20), 0)
				local u = backOut(span(t, T.draw, T.draw + 0.5), 1.2)
				local away = ease(span(t, T.lookUp - 0.1, T.lookUp + 0.35))
				local gripCf = low:Lerp(aim, u):Lerp(low, away)
				gripCf *= CFrame.new(0, 0, 0.18 * shotKick) * CFrame.Angles(rad(14) * shotKick, 0, rad(-3) * shotKick) -- recoil
				placeArm("RightArm", gripCf, eye)
				placeBlocks("RightArm", nil, nil)
				placePistol(if t >= T.draw then gripCf else nil)
			else
				handPose("RightArm", t, eye, ladderCf, wDown)
				placePistol(nil)
			end
		else
			placeArm("RightArm", nil, nil)
			placeArm("LeftArm", nil, nil)
			placeBlocks("RightArm", nil, nil)
			placeBlocks("LeftArm", nil, nil)
			placePistol(nil)
		end

		-- ---- the heap + the jumper
		zombieFrame(t, ladderCf, dt)
		for _, z in heap do
			if z.settle and t >= z.groanAt and t < T.black then
				z.groanAt = t + 2.2 + math.random() * 2.4
				C.voice("idle", z.root.Position, 0.9)
			end
		end
		if hanging and jumper and t >= nextKick then
			-- its kicks + the swipe yank the ladder (the shudder)
			nextKick = t + 0.5
			kick(0, (if math.random() < 0.5 then -1 else 1) * 0.12, 0)
			shake = math.max(shake, 0.12)
			local c = Sfx.play("LadderCreak", ladderCf * Vector3.new(0, rungY(HOLD_RUNG), 0))
			if c then
				c.Volume *= 0.6
			end
		end

		-- ---- the wash past the eye (stronger at lift-off)
		fill.CFrame = camCf * CFrame.new(0.3, 0.9, 0.6)
		fillLight.Brightness = if t < T.black then 0.7 else 0
		if t < T.black then
			rain.CFrame = CFrame.new(eye + Vector3.new(0, 7, 0))
			local up = span(t, T.lift, T.lift + 1)
			rainE.Rate = 70 + 90 * up
			rainStreak.Rate = 22 + 40 * up
			glint.Rate = 10 + 18 * up + 10 * tense
			fleck.Rate = 6 + 10 * up
		else
			rainE.Rate, rainStreak.Rate, glint.Rate, fleck.Rate = 0, 0, 0, 0
		end
		lamp.CFrame = heliRoot * CFrame.new(4.6, -0.4, -1.6)
		lampLight.Brightness = if t < T.black then 2.4 else 0
		rim.Brightness = if t >= T.leap - 0.2 and t < T.shot + 1.4 then 3.2 else 0
		local since = t - T.shot
		local flashOn = since >= 0 and since < 0.05
		mBill.Enabled = flashOn
		mBill.Size = UDim2.fromScale(2.4 + since * 20, 2.4 + since * 20)
		mLight.Brightness = if flashOn then 4 * (1 - 0.5 * since / 0.05) else 0
		if wind then
			wind.Volume = windBase * (if t < T.black then 2.5 + 3 * span(t, T.lift, T.lift + 1.5) else 0)
		end

		-- ---- beats: sound + VFX
		once("start", 0, t, function()
			local r = Sfx.play("HeliRope", eye - Vector3.new(0, 1, 0))
			local br = Sfx.play("LowBreath")
			logBeat("start", t, { r, br })
		end)
		for k, p in T.pulls do
			once("pull" .. k, p, t, function()
				local rope = Sfx.play("HeliRope", eye - Vector3.new(0, 1, 0))
				local creak = Sfx.play("LadderCreak", eye - Vector3.new(0, 2, 0))
				local g = Sfx.play("ClimbGrunt")
				local f = Sfx.play("MeleeWhooshLight")
				if f then
					f.Volume *= 0.35
				end
				kick((if k % 2 == 1 then 1 else -1) * 0.025, 0.05, 0)
				logBeat("pull" .. k, t, { rope, creak, g })
				shake = math.max(shake, 0.18)
			end)
		end
		once("leapScream", T.leap + 0.15, t, function()
			if jumper then
				-- its roar on the leap: an alert scream + an attack snarl, pitched down a touch
				local a = C.voice("alert", jumper.root.Position, 1.6, 0.95)
				local b2 = C.voice("attack", jumper.root.Position, 1.2, 0.85)
				local r = Sfx.play("QuakeDraw")
				logBeat("leap", t, { a, b2, r })
			end
		end)
		once("grab", T.grab, t, function()
			-- the catch: the whole ladder yanked sideways + down, a shudder through the rungs
			kick(0.17, 0.5, 0.07)
			shake = 0.8
			local r1 = Sfx.play("HeliRope", eye - Vector3.new(0, 6, 0))
			local r2 = Sfx.play("BodyThud", eye - Vector3.new(0, 8, 0))
			local r3 = Sfx.play("ChainWinch", eye - Vector3.new(0, 4, 0))
			local r4 = Sfx.play("LadderCreak", eye - Vector3.new(0, 5, 0))
			local gasp = Sfx.play("ClimbBreath")
			if gasp then
				gasp.Volume *= 1.4
				gasp.PlaybackSpeed *= 1.08
			end
			breathPulse = 1
			logBeat("grab", t, { r1, r2, r3, r4, gasp })
		end)
		once("snarl", T.grab + 0.9, t, function()
			if jumper then
				C.voice("attack", jumper.root.Position, 1.5, 1.0)
			end
		end)
		once("snarl2", T.grab + 1.9, t, function()
			if jumper then
				C.voice("alert", jumper.root.Position, 1.3, 0.9)
			end
		end)
		once("release", T.release, t, function()
			local g = Sfx.play("GunGrab")
			local c = Sfx.play("LadderCreak", eye)
			kick(-0.03, 0.08, 0)
			logBeat("draw", t, { g, c })
		end)
		once("shot", T.shot, t, function()
			shotKick = 1
			shake = math.max(shake, 0.35)
			local fire = Sfx.play("PistolFire")
			local tail = Sfx.play("GunTailOut")
			if tail then
				tail.Volume *= 3 -- (outdoors, high up: the echo tail carries)
			end
			mFlare:Emit(1)
			mFlame:Emit(2)
			mSpark:Emit(6)
			mSmoke:Emit(4)
			local head = if jumper and jumper.head then jumper.head.Position else mHost.Position - Vector3.new(0, 8, 0)
			hitHead = head
			trB.WorldPosition = head
			tracer.Enabled = true
			task.delay(0.05, function()
				tracer.Enabled = false
			end)
			local d = (head - mHost.Position).Unit
			Blood.hit(head, -d, d, 1)
			local dv = if jumper then C.voice("death", head, 1.4, Voices.Walker.Low) else nil
			logBeat("shot", t, { fire, tail, dv })
			casingPos = mHost.Position
			casingVel = camCf:VectorToWorldSpace(Vector3.new(6, 5, 1))
			casingRot = CFrame.Angles(math.random() * 6, math.random() * 6, 0)
			casing.Transparency = 0
		end)
		once("letgo", T.shot + 0.1, t, function()
			-- its weight comes off: the ladder springs back the other way
			kick(-0.12, 0.3, -0.06)
			Sfx.play("LadderCreak", eye - Vector3.new(0, 6, 0))
		end)
		once("exhale", T.shot + 0.4, t, function()
			local s = Sfx.play("LowBreath")
			if s then
				s.Volume *= 1.6
			end
			breathPulse = 1
		end)
		once("liftoff", T.lift, t, function()
			local th = Sfx.play("SealThud")
			kick(0, 0.15, 0.05)
			shake = math.max(shake, 0.4)
			logBeat("liftoff", t, { th })
		end)
		once("swell", T.black - 1.3, t, function()
			local sw = Sfx.play("QuakeDraw")
			if sw then
				sw.PlaybackSpeed *= 0.8
			end
			logBeat("swell", t, { sw })
		end)
		once("rope2", T.lift + 0.9, t, function()
			Sfx.play("HeliRope", eye)
			Sfx.play("ClimbGrunt")
		end)
		if casing.Transparency < 1 then
			casingVel += Vector3.new(0, -60 * dt, 0)
			casingPos += casingVel * dt
			casingRot *= CFrame.Angles(dt * 22, dt * 9, 0)
			casing.CFrame = CFrame.new(casingPos) * casingRot
			if casingPos.Y < gY0 then
				casing.Transparency = 1
			end
		end

		-- ---- the end: flash, black, card
		flash.BackgroundTransparency = 1 - 0.18 * math.exp(-((t - T.shot) / 0.03) ^ 2) * (if t >= T.shot then 1 else 0)
		black.BackgroundTransparency = 1 - ease(span(t, T.black, T.black + 0.45))
		-- the Blackwell link, from just before the black so its last word lands as the results come; a skipped climb leaves
		-- the card less time: the short line
		once("radio", T.black - 0.8, t, function()
			hush = speak(if skipped then RadioLines.LsHeli5 else RadioLines.LsHeli4)
		end)
		once("card", T.card, t, function()
			card(true)
			skipHint.Visible = false
			if not preview then
				cardSkip = cardSkips()
			end
			local st = Sfx.play("BossCleared")
			local st2 = Sfx.play("BossSting")
			Sfx.duck("SFX", 0.35, 1.2)
			logBeat("card", t, { st, st2 })
		end)
	end
	local warned = false
	RunService:BindToRenderStep("EvacCut", 2000, function(dtRaw)
		local ok, err = pcall(frame, dtRaw)
		if not ok and not warned then
			warned = true
			aborted = true
			warn("[EvacCutscene] frame error, ending it: " .. tostring(err))
		end
	end)

	-- ---- wait for the end
	while not aborted and os.clock() - t0 < rawOf(T.stop) and player.Parent do
		task.wait()
	end
	end -- body

	local ok, err = xpcall(body, debug.traceback)
	if not ok then
		warn("[EvacCutscene] failed: " .. tostring(err))
		aborted = true
	end
	RunService:UnbindFromRenderStep("EvacCut")
	for _, c in conns do
		c:Disconnect()
	end
	EvacHeli.cine = nil
	folder:Destroy()
	for e in heldDof do
		if e.Parent then
			e.Enabled = true
		end
	end
	for _, x in { dofRef, ccRef, blurRef } do
		if x then
			x:Destroy()
		end
	end
	vignette(2, 0)
	if aborted and not preview and player:GetAttribute("Aboard") then
		Remotes.get("EvacHeli"):FireServer("CutDone")
	end

	-- ---- the end: the ESCAPED card stays on black until the results take over (user 2026-12-16: "after the escaped
	-- screen comes up dont go back to the helicopter pov"); a preview goes straight back to play
	while not (preview or aborted) and workspace:GetAttribute("GameState") == "Playing" and player:GetAttribute("Aboard") and player.Parent do
		task.wait()
	end
	if cardSkip then
		cardSkip()
	end
	if hush then
		hush()
	end
	card(false, 0.4)
	Sfx.duck("SFX", 1, 0.6)

	-- ---- hand back (the results screen takes the camera next; a preview goes back to play)
	for d, v in hiddenChar do
		if d.Parent then
			d.LocalTransparencyModifier = v
		end
	end
	for _, b in bars do
		b.Size = UDim2.new(1, 0, 0, 0)
	end
	-- the results (UI/DeathScreen) may own the camera + CamOverride already: leave both to it then
	local resultsUp = not preview and (player:GetAttribute("InResults") == true or workspace:GetAttribute("GameState") ~= "Playing")
	if not resultsUp then
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = 70
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			camera.CameraSubject = hum
		end
	end
	-- (the guis first, then CamOverride off: the attr-driven ones, e.g. UI/Hud under the results, re-sync to their state)
	if release then
		release()
	end
	if not resultsUp then
		player:SetAttribute("CamOverride", nil)
	else
		local hud = player.PlayerGui:FindFirstChild("Hud")
		if hud and hud:IsA("ScreenGui") then
			hud.Enabled = false -- (UI/Hud re-syncs off CamOverride, which the results hold)
		end
	end
	ProximityPromptService.Enabled = true
	TweenService:Create(black, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
	waitText.TextTransparency = 1
	skipHint.Visible = false
	task.delay(0.6, function()
		if not running then
			gui.Enabled = false
		end
	end)
	running = false
end

function EvacCutscene.start()
	local function onCut()
		local at = player:GetAttribute("EvacCut")
		if type(at) ~= "number" then
			return
		end
		local late = workspace:GetServerTimeNow() - at
		if late > 3 or player:GetAttribute("InMenu") then
			return
		end
		local skippable = player:GetAttribute("EvacCutSkip") == true -- (the climber only, seen it before)
		local preview = player:GetAttribute("EvacCutPreview") == true
		local glove = player:GetAttribute("EvacCutGlove")
		local by = player:GetAttribute("EvacCutBy")
		task.spawn(function()
			play(at, skippable, preview, if type(glove) == "string" then glove else nil, if type(by) == "string" then by else nil)
		end)
	end
	player:GetAttributeChangedSignal("EvacCut"):Connect(onCut)
end

return EvacCutscene
