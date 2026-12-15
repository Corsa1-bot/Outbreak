-- Last Stop (Map 1) END CUTSCENE: the climb onto the evac helicopter (user 2026-12-15; reference study + shot list:
-- assets/design/EvacCutscene/research.md, SHOTLIST.md). Server Services/EvacHeli sets the climber's player attr EvacCut
-- (server start time) when they use the ladder prompt; only THAT player plays it (local), letterboxed, HUD + viewmodel
-- off (CamOverride), prompts off; SPACE skips to the end card once seen (attr EvacCutSkip) and tells the server
-- ("CutDone"). The climber is safe from the press (server: ForceField, Aboard = the zombies skip them).
-- The heli is the REAL one's client drawing (World/EvacHeli), steered through EvacHeli.cine (pose, the ladder's re-drop,
-- extra sway, wind feel), so the rotor blur, downwash, searchlight, exhaust, lights and rotor sounds stay locked to it.
-- Everything else is local and built here: a stand-in of the player's body, first-person arms (the viewmodel's Arms
-- model x ARM_SCALE, two-bone IK onto the rungs), the pistol (Models.weapon("Pistol")), a horde of local copies of the
-- real zombie models posed procedurally (keep anims simple), downwash dust past the eye, muzzle flash + light + smoke +
-- a casing, a grade + depth of field, the end card.
-- Shots (s from the press): 1 FLYBY 0-3 | 2 SHOULDER 3-7.6 | 3 PUSH-IN 7.6-10.4 (the ladder re-drops) | 4 CLIMB 10.4-14.4
-- | 5 GRAB 14.4-16 | 6 PISTOL 16-18.4 | 7 LIFT-OFF 18.4-20.6, black + card 20.6-22.4 | OUTRO door cam until the results.
-- Studio: workspace DevCutscene = "play" | "skip" | "preview" (Services/EvacHeli); DevCutT = s jumps the running one there
-- (a capture aid: it is the same timeline, just seeked).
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
local EvacHeli = require(script.Parent.EvacHeli)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Fx = require(script.Parent.Parent.FX.Fx)
local Blood = require(script.Parent.Parent.FX.Blood)
local Models = require(script.Parent.Parent.Combat.Models)
local Theme = require(script.Parent.Parent.UI.Theme)
local new = require(script.Parent.Parent.UI.New)
local fit = require(script.Parent.Parent.UI.Scale)
local W = require(script.Parent.Parent.UI.Widgets)

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local rad = math.rad

local T = {
	pass = 2.1, -- the heli right over the flyby camera
	shot2 = 3.0,
	hoverAt = 7.6, -- the flight lands on the real hover pose
	ladder = 7.9, -- the ladder re-unrolls (Config.UnrollTime)
	pov = 10.4, -- the push-in reaches the eye
	reachL = 11.0,
	reachR = 11.35,
	pulls = { 11.85, 12.8, 13.75 }, -- each = one rung up over PULL s
	liftA = 12.2, -- the pilot pulls up a little (the horde is under the ladder)
	liftB = 14.0,
	leap = 14.05, -- the jumper leaves the heap
	grab = 14.45, -- ... and catches the bottom rung: the jolt
	look = 14.1, -- look down at it (on its scream: we see the leap land in the slow-mo)
	release = 16.0, -- the right hand lets go of its rung
	draw = 16.1,
	shot = 17.0,
	lookUp = 18.4,
	lift = 18.6, -- lift-off
	black = 20.6,
	card = 21.0,
	stop = Config.CutTime, -- 22.4: the server counts us aboard here
}
local PULL = 0.5
local RUNG = 2.238 -- rung spacing (Config/HeliKit Ladder)
local EYE_OUT = 1.6 -- eye off the ladder plane
local ARM_SCALE = 1.6 -- the viewmodel arms at world size for hands on real rungs
local FOV = 70
local DUST = Color3.fromRGB(104, 98, 90)
-- the leap in slow motion: cutscene time SLOW_A..SLOW_B plays at SLOW_K (the raw clock runs SLOW_EXTRA s longer)
local SLOW_A, SLOW_B, SLOW_K = 14.15, 14.65, 0.4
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

-- the flight (hover-local, Yaw 0 = nose -Z, ladder on +X; y from the hover Root, the lot ~23.4 below): a low pass over
-- the flyby camera, a banked left turn over the lot (inside the drive-in screen at z 38+), the flare into the hover
local KEYS = {
	{ -1.05, Vector3.new(14, 28, -370) },
	{ 0.0, Vector3.new(14, 22, -260) },
	{ 1.05, Vector3.new(14, 13, -112) },
	{ 1.6, Vector3.new(13, 9, -48) }, -- (crests the motel roof, world y ~22 at z -36..-84)
	{ 2.1, Vector3.new(12, -6, -8) }, -- dives into the lot past the camera
	{ 2.95, Vector3.new(8, -5, 18) },
	{ 3.75, Vector3.new(-10, -2, 28) },
	{ 4.7, Vector3.new(-22, 0, 18) },
	{ 5.75, Vector3.new(-14, 1, 10) },
	{ 6.8, Vector3.new(-4, 0.4, 4) },
	{ 7.6, Vector3.new(0, 0, 0) },
	{ 8.4, Vector3.new(0, 0, 0) },
}
local FLYBY_EYE = Vector3.new(3, 0, 6) -- (scanned in Studio: open lot, nothing within 10 studs of the view to the roof line / pass, 17 off the pass)

local EvacCutscene = {}
local running = false

-- ---------------------------------------------------------------- small maths

local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end
local function ease(x: number): number
	x = clamp01(x)
	return x * x * (3 - 2 * x)
end
local function easeOut(x: number): number
	x = clamp01(x)
	return 1 - (1 - x) ^ 3
end
local function easeIn(x: number): number
	x = clamp01(x)
	return x * x * x
end
local function span(t: number, a: number, b: number): number
	return clamp01((t - a) / (b - a))
end
-- back-out (a small overshoot)
local function backOut(x: number, k: number?): number
	x = clamp01(x)
	local c = k or 1.4
	return 1 + (c + 1) * (x - 1) ^ 3 + c * (x - 1) ^ 2
end

-- Hermite through the time keys (finite-difference tangents): C1 smooth, speeds follow the key spacing
local function flyPos(t: number): Vector3
	t = math.clamp(t, KEYS[2][1], KEYS[#KEYS - 1][1])
	for i = 2, #KEYS - 2 do
		local t1, t2 = KEYS[i][1], KEYS[i + 1][1]
		if t <= t2 then
			local p0, p1, p2, p3 = KEYS[i - 1][2], KEYS[i][2], KEYS[i + 1][2], KEYS[i + 2][2]
			local dt = t2 - t1
			local m1 = (p2 - p0) / (t2 - KEYS[i - 1][1]) * dt
			local m2 = (p3 - p1) / (KEYS[i + 2][1] - t1) * dt
			local u = (t - t1) / dt
			local u2, u3 = u * u, u * u * u
			return p1 * (2 * u3 - 3 * u2 + 1) + m1 * (u3 - 2 * u2 + u) + p2 * (-2 * u3 + 3 * u2) + m2 * (u3 - u2)
		end
	end
	return KEYS[#KEYS - 1][2]
end

-- hover-local flight CFrame: heading along the velocity, nose down at speed, nose up braking, banked into the turn
-- (the HeliPath.flyLocal rules, a little harder for the camera); the attitude is averaged over +-0.3 s (the key
-- joins are only C1, so a raw acceleration snaps the nose and the bank)
local function vel(x: number): Vector3
	return (flyPos(x + 0.04) - flyPos(x - 0.04)) / 0.08
end
local function attitude(t: number): (number, number, number)
	local v = vel(t)
	local a = (vel(t + 0.22) - vel(t - 0.22)) / 0.44
	local vh = Vector3.new(v.X, 0, v.Z)
	local speed = vh.Magnitude
	local w = math.clamp((speed - 3) / 14, 0, 1)
	local yaw = if speed > 1e-3 then math.atan2(-vh.X, -vh.Z) * w else 0
	local fwd = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))
	local right = Vector3.new(math.cos(yaw), 0, -math.sin(yaw))
	local pitch = math.clamp(-speed * 0.15 - a:Dot(fwd) * 0.6, -14, 16)
	local roll = math.clamp(-a:Dot(right) * 1.15, -30, 30)
	return yaw, pitch, roll
end
local function flyLocal(t: number): CFrame
	local yaw = attitude(t)
	local pitch, roll = 0, 0
	for _, o in { -0.3, -0.15, 0, 0.15, 0.3 } do
		local _, pt, rl = attitude(t + o)
		pitch += pt / 5
		roll += rl / 5
	end
	return CFrame.new(flyPos(t)) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(rad(pitch), 0, rad(roll))
end

-- two-bone IK: the elbow for a shoulder S reaching H (upper L1, fore L2), bending toward `pole`
local function elbowAt(S: Vector3, H: Vector3, L1: number, L2: number, pole: Vector3): Vector3
	local d = H - S
	local len = math.clamp(d.Magnitude, 0.05, L1 + L2 - 0.001)
	local dir = d.Unit
	local a = (L1 * L1 - L2 * L2 + len * len) / (2 * len)
	local hgt = math.sqrt(math.max(L1 * L1 - a * a, 0))
	local side = pole - dir * pole:Dot(dir)
	side = if side.Magnitude > 1e-4 then side.Unit else Vector3.yAxis
	return S + dir * a + side * hgt
end

-- ---------------------------------------------------------------- the UI (letterbox, black, card, hints)

local gui = new("ScreenGui", {
	Name = "EvacCutscene",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 55,
	ScreenInsets = Enum.ScreenInsets.None,
	Enabled = false,
	Parent = player:WaitForChild("PlayerGui"),
})
local black = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = gui })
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

-- ---------------------------------------------------------------- builders

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function skipList(extra: { Instance }?): { Instance }
	local list = { Fx.folder, camera }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	for _, n in { "Zombies", "EvacHeli", "Gibs" } do
		local f = workspace:FindFirstChild(n)
		if f then
			table.insert(list, f)
		end
	end
	for _, e in extra or {} do
		table.insert(list, e)
	end
	return list
end

local function groundY(pos: Vector3, skip: { Instance }): number
	rayParams.FilterDescendantsInstances = skip
	local hit = workspace:Raycast(pos + Vector3.new(0, 30, 0), Vector3.new(0, -80, 0), rayParams)
	return if hit then hit.Position.Y else pos.Y
end

local function quiet(p: BasePart, anchored: boolean)
	p.Anchored = anchored
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.Massless = true
end

local function strip(m: Instance)
	for _, d in m:GetDescendants() do
		if d:IsA("BaseScript") or d:IsA("Sound") or d:IsA("ProximityPrompt") or d:IsA("BillboardGui") or d:IsA("ForceField") then
			d:Destroy()
		elseif d:IsA("Animator") then
			d:Destroy()
		end
	end
end

-- a posable copy of a character model: every joint a Motor6D (Transform keyed in code), the root anchored
local function posable(src: Model, name: string): any
	local was = src.Archivable
	src.Archivable = true
	local m = src:Clone()
	src.Archivable = was
	if not m then
		return nil
	end
	m.Name = name
	strip(m)
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.PlatformStand = true
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		hum.BreakJointsOnDeath = false
		hum.RequiresNeck = false
	end
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		m:Destroy()
		return nil
	end
	-- avatar rigs carry AnimationConstraints: real Motor6Ds so the joints can be keyed (as Zombie/Rig toMotors)
	for _, c in m:GetDescendants() do
		if c:IsA("AnimationConstraint") and c.Attachment0 and c.Attachment1 then
			local motor = Instance.new("Motor6D")
			motor.Name = c.Name
			motor.Part0, motor.Part1 = c.Attachment0.Parent :: BasePart, c.Attachment1.Parent :: BasePart
			motor.C0, motor.C1 = c.Attachment0.CFrame, c.Attachment1.CFrame
			motor.Parent = c.Attachment1.Parent
		end
	end
	for _, c in m:GetDescendants() do
		if c:IsA("AnimationConstraint") or c:IsA("BallSocketConstraint") then
			c:Destroy()
		end
	end
	local joints = {}
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			quiet(d, d == root)
			d.LocalTransparencyModifier = 0 -- (a first-person body is hidden locally: its clone would be too)
			if d.Name == "Blocker" then
				d:Destroy()
			end
		elseif d:IsA("Motor6D") then
			joints[d.Name] = d
		end
	end
	for _, d in m:GetDescendants() do
		if d:IsA("PointLight") then
			d.Shadows = false
		end
	end
	m.PrimaryPart = root
	-- the root's height over the feet (for standing it on the ground)
	local cf, size = m:GetBoundingBox()
	local lift = root.Position.Y - (cf.Position.Y - size.Y / 2)
	-- arm reach straight up from the root (shoulder height + arm length), for hanging off a rung
	local reach = 3.4
	local ut, sh, hand = m:FindFirstChild("UpperTorso") :: BasePart?, joints.RightShoulder, m:FindFirstChild("RightHand") :: BasePart?
	if ut and sh and hand then
		local s = (ut.CFrame * sh.C0).Position
		reach = (s.Y - root.Position.Y) + (s - (hand.Position - Vector3.new(0, hand.Size.Y / 2, 0))).Magnitude
	end
	return { model = m, root = root, joints = joints, lift = lift, reach = reach, head = m:FindFirstChild("Head") }
end

local function key(rig, name: string, x: number, y: number?, z: number?)
	local j = rig.joints[name]
	if j then
		j.Transform = CFrame.Angles(rad(x), rad(y or 0), rad(z or 0))
	end
end

-- ---- zombie poses (R15 joints; +X shoulder = arm forward/up, -X knee = bend, +X neck = look up, -X waist = lean in)
local function poseReach(z, t: number, k: number)
	local ph = z.phase
	local a = math.sin(t * z.speed + ph)
	local b = math.sin(t * z.speed * 1.13 + ph + 1.9)
	local up = z.up or 150
	key(z, "RightShoulder", (up + 14 * a) * k, 6 * b, (14 + 8 * b) * k)
	key(z, "LeftShoulder", (up - 14 * a) * k, -6 * a, (-14 - 8 * a) * k)
	key(z, "RightElbow", (24 + 18 * b) * k)
	key(z, "LeftElbow", (24 - 18 * a) * k)
	key(z, "RightWrist", 20 * a * k)
	key(z, "LeftWrist", -20 * b * k)
	key(z, "Neck", (34 + 8 * b) * k, 10 * a, 6 * b)
	key(z, "Waist", (-z.lean + 5 * a) * k + 8 * (1 - k), 6 * b)
	local crouch = z.crouch or 0
	key(z, "RightHip", (10 + crouch) * k + 6 * a, 0, 4)
	key(z, "LeftHip", (14 + crouch) * k - 6 * a, 0, -4)
	key(z, "RightKnee", -(16 + crouch * 1.4) * k - 6 * math.max(a, 0))
	key(z, "LeftKnee", -(18 + crouch * 1.4) * k - 6 * math.max(-a, 0))
end

local function poseRun(z, t: number)
	local s = math.sin(t * 11 + z.phase)
	local c = math.cos(t * 11 + z.phase)
	key(z, "RightHip", 38 * s)
	key(z, "LeftHip", -38 * s)
	key(z, "RightKnee", -30 - 34 * math.max(-c, 0))
	key(z, "LeftKnee", -30 - 34 * math.max(c, 0))
	key(z, "RightShoulder", 70 - 30 * s, 0, 12)
	key(z, "LeftShoulder", 70 + 30 * s, 0, -12)
	key(z, "RightElbow", 40)
	key(z, "LeftElbow", 40)
	key(z, "Waist", -22, 6 * s)
	key(z, "Neck", 18, -6 * s)
end

local function poseHang(z, t: number, k: number)
	local s = math.sin(t * 7.5 + z.phase)
	local c = math.sin(t * 5.3 + z.phase + 1)
	key(z, "RightShoulder", 172 * k + 4 * s, 0, 10)
	key(z, "LeftShoulder", 172 * k - 4 * s, 0, -10)
	key(z, "RightElbow", 12 + 10 * s)
	key(z, "LeftElbow", 12 - 10 * s)
	key(z, "RightWrist", 0)
	key(z, "LeftWrist", 0)
	key(z, "Neck", 40 + 6 * c, 8 * s)
	key(z, "Waist", -6 + 4 * c)
	key(z, "RightHip", 28 * s + 10)
	key(z, "LeftHip", -28 * s + 14)
	key(z, "RightKnee", -24 - 30 * math.max(s, 0))
	key(z, "LeftKnee", -24 - 30 * math.max(-s, 0))
end

local function poseFall(z, t: number)
	local s = math.sin(t * 13 + z.phase)
	key(z, "RightShoulder", 150 + 30 * s, 0, 40)
	key(z, "LeftShoulder", 150 - 30 * s, 0, -40)
	key(z, "RightElbow", 30)
	key(z, "LeftElbow", 30)
	key(z, "Neck", -30)
	key(z, "Waist", 14)
	key(z, "RightHip", 50 + 20 * s)
	key(z, "LeftHip", 30 - 20 * s)
	key(z, "RightKnee", -40)
	key(z, "LeftKnee", -60)
end

local function poseLimp(z)
	key(z, "RightShoulder", 120, 0, 50)
	key(z, "LeftShoulder", 60, 0, -60)
	key(z, "RightElbow", 20)
	key(z, "LeftElbow", 40)
	key(z, "Neck", -20, 30)
	key(z, "Waist", 6)
	key(z, "RightHip", 30)
	key(z, "LeftHip", 10)
	key(z, "RightKnee", -30)
	key(z, "LeftKnee", -10)
end

local function zombieTemplates(): { Model }
	local list = {}
	local models = ReplicatedStorage:FindFirstChild("Models")
	local zs = models and models:FindFirstChild("Zombies")
	for _, name in { "Walker", "Runner", "Feral" } do
		local node = zs and zs:FindFirstChild(name)
		if node and node:IsA("Folder") then
			for _, v in node:GetChildren() do
				if v:IsA("Model") then
					table.insert(list, v)
				end
			end
		elseif node and node:IsA("Model") then
			table.insert(list, node)
		end
	end
	if #list == 0 then
		-- (fallback: copies of live zombies)
		local live = workspace:FindFirstChild("Zombies")
		for _, z in live and live:GetChildren() or {} do
			if z:IsA("Model") and not z:GetAttribute("Boss") then
				table.insert(list, z)
				if #list >= 3 then
					break
				end
			end
		end
	end
	return list
end

-- a zombie voice take (Config/Voices row { id, start, end, gain }) at a spot
local function voice(set: string, at: Vector3, vol: number, pitch: number?): Sound?
	local v = Voices.Walker
	local list = v[set]
	if not list or #list == 0 then
		return nil
	end
	local take = list[math.random(#list)]
	local a = Instance.new("Attachment")
	a.WorldPosition = at
	a.Parent = workspace.Terrain
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. take[1]
	s.Volume = vol * (take[4] or 1)
	s.PlaybackSpeed = (pitch or v.Pitch or 1) * (0.94 + math.random() * 0.12)
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 10
	s.RollOffMaxDistance = 140
	s.TimePosition = take[2]
	s.Parent = a
	local dist = Instance.new("DistortionSoundEffect")
	dist.Level = v.Rough or 0.2
	dist.Parent = s
	s:Play()
	task.delay((take[3] - take[2]) / s.PlaybackSpeed + 0.05, function()
		a:Destroy()
	end)
	return s
end

-- [EvacCut] beat log: every layer that should be sounding, with IsPlaying + Volume (nobody can listen to a Studio run)
local function sndInfo(s: Sound?): string
	if not s then
		return "-"
	end
	return ("%s(%s %.2f)"):format(s.Name, if s.IsPlaying then "on" else "OFF", s.Volume)
end

-- ---------------------------------------------------------------- the run

local function play(startServer: number, skippable: boolean, preview: boolean)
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
	local hiddenChar = {} -- (preview) our real body, hidden locally
	local heldGuis = {} -- every other ScreenGui we hid (upgrade picker, radio, round banners...)
	local heldDof = {}
	local baseSpeed = {}
	local ccRef, dofRef = nil :: ColorCorrectionEffect?, nil :: DepthOfFieldEffect?
	local aborted = false
	local char = player.Character
	local function body()

	-- ---- the stand-in of our body (cloned before the server moves it into the cabin)
	local stand = char and posable(char, "EvacStandIn")
	if stand then
		stand.model.Parent = folder
		for _, d in stand.model:GetDescendants() do
			if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and d.Transparency < 1 then
				d:SetAttribute("Was", d.Transparency)
			end
		end
	end

	-- ---- world numbers (hover frame)
	local restLadder = hover * CFrame.new(6, 6.9, -1.6)
	local ladderTop = restLadder.Position
	local footXZ = (hover * CFrame.new(6, -22.8, -1.6)).Position
	local skip0 = skipList({ folder })
	local gY = groundY(footXZ, skip0) -- the lot under the ladder
	local G = gY - hover.Position.Y -- the ground in hover-local y
	local flyEyeW = hover * Vector3.new(FLYBY_EYE.X, 0, FLYBY_EYE.Z)
	flyEyeW = Vector3.new(flyEyeW.X, groundY(flyEyeW, skip0) + 1.6, flyEyeW.Z)

	-- ---- the horde (local copies of the real zombie models)
	local templates = zombieTemplates()
	local pileC = (hover * CFrame.new(6.6, 0, -1.6)).Position
	pileC = Vector3.new(pileC.X, gY, pileC.Z)
	local zombies = {}
	local SLOTS = {
		-- r, angle (deg from +X hover), up (raised on the others), crouch, lean, arrive (s), arm raise, body pitch in (deg)
		-- (the outer ring lands first, the inner + the raised ones once we are up the ladder: none in the eye's way)
		-- a heap of bodies, not a ring of heads: crouched ones bent over the ladder foot, climbers on their backs tipped
		-- in, two lying flat over the lot crawling up, the reachers standing round it, the top three on the crown
		{ 1.3, 20, 0, 50, 34, 12.7, 120, 30 }, { 1.5, 110, 0, 46, 30, 12.8, 115, 28 }, { 1.4, 200, 0, 52, 36, 12.9, 118, 32 },
		{ 1.3, 290, 0, 44, 30, 13.0, 125, 30 },
		{ 2.0, 60, 1.0, 10, 22, 13.1, 165, 36 }, { 2.1, 150, 1.2, 8, 20, 13.2, 168, 38 }, { 2.0, 240, 1.1, 12, 24, 13.25, 162, 34 },
		{ 2.2, 330, 1.0, 10, 22, 13.3, 166, 36 },
		{ 2.8, 15, 0.55, 0, 10, 12.6, 150, 64 }, { 2.9, 195, 0.6, 0, 10, 12.7, 150, 66 },
		{ 3.7, 90, 0, 0, 12, 11.7, 160, 12 }, { 3.8, 180, 0, 0, 14, 11.9, 150, 14 }, { 4.0, 270, 0, 0, 10, 12.2, 165, 10 },
		{ 3.5, 0, 0, 6, 12, 12.4, 158, 12 }, { 4.7, 230, 0, 0, 10, 12.0, 150, 8 },
		{ 0.9, 80, 2.0, 0, 18, 13.4, 172, 16 }, { 0.7, 260, 2.3, 0, 16, 13.5, 170, 12 },
		{ 0.5, 340, 2.6, 0, 14, 13.6, 175, 10 }, -- (the jumper)
	}
	local JUMPER = #SLOTS
	for i, s in SLOTS do
		local tpl = templates[(i - 1) % math.max(#templates, 1) + 1]
		local z = tpl and posable(tpl, "EvacZombie" .. i)
		if z then
			z.model.Parent = folder
			local a = rad(s[2])
			local dir = hover:VectorToWorldSpace(Vector3.new(math.cos(a), 0, math.sin(a)))
			z.slot = pileC + dir * s[1]
			z.up, z.crouch, z.lean, z.arrive = s[7], s[4], s[5], s[6]
			z.raise = s[3]
			z.pitch = s[8] or 6
			z.phase = math.random() * 6
			z.speed = 5 + math.random() * 3
			local far = 44 + math.random() * 20 -- (~2.5-3.4 s out: the horde is seen running in during the push-in)
			local a2 = a + (math.random() - 0.5) * 0.9
			z.from = pileC + hover:VectorToWorldSpace(Vector3.new(math.cos(a2), 0, math.sin(a2))) * far
			z.runFor = far / 19
			z.mode = "wait"
			z.groanAt = z.arrive + 0.4 + math.random() * 1.5
			z.root.CFrame = CFrame.new(0, -300, 0)
			table.insert(zombies, z)
		end
	end
	local jumper = zombies[JUMPER] or zombies[#zombies]
	-- the searchlight catching the jumper (a cool rim off the heap: the subject of the grab)
	local rim = Instance.new("PointLight")
	rim.Color, rim.Range, rim.Brightness, rim.Shadows = Color3.fromRGB(196, 214, 255), 7, 0, false
	if jumper then
		rim.Parent = jumper.model:FindFirstChild("UpperTorso") or jumper.root
	end

	-- ---- first-person arms (the viewmodel's Arms model, world size) + the pistol
	local armsSrc = Models.arms()
	pcall(function()
		armsSrc:ScaleTo(ARM_SCALE)
	end)
	local armsRoot = armsSrc:FindFirstChild("Root") :: BasePart
	local arms = {}
	local sleeveCol, sleeveMat = Color3.fromRGB(75, 80, 62), Enum.Material.Fabric
	for _, side in { "RightArm", "LeftArm" } do
		local main = armsSrc:FindFirstChild(side) :: BasePart?
		local grip = main and main:FindFirstChild(if side == "RightArm" then "RightGrip" else "LeftGrip") :: Attachment?
		if main and grip and armsRoot then
			sleeveCol, sleeveMat = main.Color, main.Material
			local parts, offs = {}, {}
			for _, d in main:GetDescendants() do
				if d:IsA("BasePart") then
					table.insert(parts, d)
					table.insert(offs, main.CFrame:ToObjectSpace(d.CFrame))
				end
			end
			table.insert(parts, main)
			table.insert(offs, CFrame.identity)
			local gl = grip.CFrame -- in main space
			local axis = Vector3.new(0, 0, if gl.Position.Z >= 0 then 1 else -1) -- main local: toward the hand
			local back = -axis * (main.Size.Z / 2)
			arms[side] = {
				main = main, parts = parts, offs = offs, grip = gl, axis = axis,
				rest = armsRoot.CFrame:ToObjectSpace(main.CFrame), -- (the viewmodel's two-handed pistol hold, root = camera space)
				fore = (gl.Position - back).Magnitude,
				cfs = table.create(#parts),
				-- the trigger finger + thumb stick out of a fist on a rung: folded away (hidden) while climbing
				point = (function()
					local list = {}
					for _, q in parts do
						if q.Name:match("^Index") or q.Name:match("^Thumb") then
							table.insert(list, q)
						end
					end
					return list
				end)(),
			}
		end
	end
	for _, d in armsSrc:GetDescendants() do
		if d:IsA("BasePart") then
			quiet(d, true)
			d.CastShadow = false
		end
	end
	for _, n in { "RightFist", "Root" } do
		local x = armsSrc:FindFirstChild(n)
		if x then
			x:Destroy()
		end
	end
	armsSrc.Parent = folder
	-- upper arms: a sleeve block + an elbow ball each (the viewmodel arms are forearms only)
	local upper = {}
	for _, side in { "RightArm", "LeftArm" } do
		local u = Instance.new("Part")
		u.Name = side .. "Upper"
		u.Size = Vector3.new(0.3, 0.3, 1) * ARM_SCALE
		u.Color, u.Material = sleeveCol, sleeveMat
		quiet(u, true)
		u.CastShadow = false
		u.Parent = armsSrc
		local e = Instance.new("Part")
		e.Name = side .. "Elbow"
		e.Shape = Enum.PartType.Ball
		e.Size = Vector3.one * 0.31 * ARM_SCALE
		e.Color, e.Material = sleeveCol, sleeveMat
		quiet(e, true)
		e.CastShadow = false
		e.Parent = armsSrc
		upper[side] = { part = u, ball = e }
	end
	local L1 = 1.0 * ARM_SCALE

	-- the shirt: sleeves in the player's own top colour (the viewmodel's right arm too, for the pistol)
	local torso = char and (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")) :: BasePart?
	local shirtCol = if torso then torso.Color else sleeveCol
	local gloveCol = Color3.fromRGB(64, 66, 60) -- (charcoal-olive tactical glove: apart from the wooden rungs)
	do
		local ra = armsSrc:FindFirstChild("RightArm") :: BasePart?
		for _, q in if ra then ra:GetDescendants() else {} do
			if q:IsA("BasePart") and (q.Name:match("^Sleeve") or q.Name:match("^Fold")) then
				q.Color = shirtCol
			end
		end
		if ra then
			ra.Color = shirtCol
		end
		upper.RightArm.part.Color, upper.RightArm.ball.Color = shirtCol, shirtCol
	end

	-- climbing arms, built here: shirt sleeves (upper, elbow, forearm), a glove cuff, a gloved hand whose fingers curl
	-- over the rung and the thumb under it (the viewmodel hand is a pistol grip: a box on a bar)
	local FINGER_X = { -0.135, -0.045, 0.045, 0.135 }
	local FINGER_L = { { 0.1, 0.08, 0.065 }, { 0.115, 0.09, 0.07 }, { 0.11, 0.085, 0.07 }, { 0.09, 0.07, 0.06 } }
	local FORE = 1.45
	local function cPart(name: string, col: Color3, mat: Enum.Material, shape: Enum.PartType?): BasePart
		local q = Instance.new("Part")
		q.Name = name
		q.Color, q.Material = col, mat
		if shape then
			q.Shape = shape
		end
		q.Size = Vector3.one * 0.1
		quiet(q, true)
		q.CastShadow = false
		q.Parent = folder
		return q
	end
	local CYL = Enum.PartType.Cylinder
	local sleeveC = shirtCol:Lerp(Color3.new(0, 0, 0), 0.15) -- (the shirt, a touch down for the night; smooth: fabric noise crawls this close)
	local cuffCol = Color3.fromRGB(54, 54, 50)
	local padCol = gloveCol:Lerp(Color3.new(0, 0, 0), 0.35)
	local climb = {}
	for _, side in { "RightArm", "LeftArm" } do
		local r = {
			-- (rounded: cylinders + joint balls; blocks read as boxes this close to the lens)
			upper = cPart("CUpper", sleeveC, Enum.Material.SmoothPlastic, CYL),
			elbow = cPart("CElbow", sleeveC, Enum.Material.SmoothPlastic, Enum.PartType.Ball),
			fore = cPart("CFore", sleeveC, Enum.Material.SmoothPlastic, CYL),
			roll = cPart("CRoll", sleeveC:Lerp(Color3.new(0, 0, 0), 0.2), Enum.Material.SmoothPlastic, CYL),
			cuff = cPart("CCuff", cuffCol, Enum.Material.Leather, CYL),
			back = cPart("CBack", gloveCol, Enum.Material.Leather),
			heel = cPart("CHeel", gloveCol, Enum.Material.Leather, Enum.PartType.Ball),
			fingers = {},
			joints = {},
			thumb = { cPart("CThumb1", gloveCol, Enum.Material.Leather, CYL), cPart("CThumb2", gloveCol, Enum.Material.Leather, CYL) },
		}
		r.elbow.Size = Vector3.one * 0.44
		r.heel.Size = Vector3.one * 0.2
		for f = 1, 4 do
			r.fingers[f], r.joints[f] = {}, {}
			for k = 1, 3 do
				r.fingers[f][k] = cPart("CFinger" .. f .. k, gloveCol:Lerp(Color3.new(1, 1, 1), 0.03 * k), Enum.Material.Leather, CYL)
				r.joints[f][k] = cPart("CKnuckle" .. f .. k, if k == 1 then padCol else gloveCol, Enum.Material.Leather, Enum.PartType.Ball)
				r.joints[f][k].Size = Vector3.one * (if k == 1 then 0.1 else 0.082)
			end
		end
		local all = { r.upper, r.elbow, r.fore, r.roll, r.cuff, r.back, r.heel }
		for f = 1, 4 do
			for k = 1, 3 do
				table.insert(all, r.fingers[f][k])
				table.insert(all, r.joints[f][k])
			end
		end
		table.insert(all, r.thumb[1])
		table.insert(all, r.thumb[2])
		r.all, r.cfs = all, table.create(#all)
		climb[side] = r
	end
	local HIDE = CFrame.new(0, -500, 0)
	-- a block from a to b (width w along the hand's x, thickness th), its face toward `out`
	local function seg(q: BasePart, a: Vector3, b: Vector3, w: number, th: number, out: Vector3): CFrame
		local len = math.max((b - a).Magnitude, 0.02)
		local look = (b - a) / len
		local n = out - look * out:Dot(look)
		n = if n.Magnitude > 1e-4 then n.Unit else Vector3.yAxis
		if q.Shape == Enum.PartType.Cylinder then
			local d = math.min(w, th)
			q.Size = Vector3.new(len, d, d)
			return CFrame.fromMatrix((a + b) / 2, look, n)
		end
		q.Size = Vector3.new(w, th, len)
		return CFrame.fromMatrix((a + b) / 2, look:Cross(n), n, -look)
	end
	-- y-z plane turn about the hand's x (deg; + curls a finger: up -> away from the climber -> down)
	local function turn(d: Vector3, deg: number): Vector3
		local c, s = math.cos(rad(deg)), math.sin(rad(deg))
		return Vector3.new(d.X, d.Y * c + d.Z * s, -d.Y * s + d.Z * c)
	end
	local function hideClimb(side: string)
		local r = climb[side]
		for i in r.all do
			r.cfs[i] = HIDE
		end
		workspace:BulkMoveTo(r.all, r.cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	-- hf: the hand frame on the bar (x along it, y up the ladder, z back toward the climber); curl 0 open .. 1 shut
	local function poseClimb(side: string, hf: CFrame, curl: number, cam: CFrame)
		local r = climb[side]
		local sx = if side == "RightArm" then 1 else -1
		local xi = -sx -- (the thumb's side: inward, toward the other hand)
		local W = Vector3.new(0, -0.13, 0.34) -- wrist
		local K = Vector3.new(0, 0.12, 0.08) -- the knuckle line over the near top of the bar (radius 0.075)
		local cfs, n = r.cfs, 0
		local function put(cf: CFrame)
			n += 1
			cfs[n] = cf
		end
		local function wcf(cf: CFrame): CFrame
			return hf * cf
		end
		-- the arm: shoulder -> elbow (IK) -> wrist
		local Ww = hf * W
		local S = cam * Vector3.new(0.95 * sx, -1.3, 0.75)
		local pole = cam:VectorToWorldSpace(Vector3.new(0.9 * sx, -1, 0.3))
		local E = elbowAt(S, Ww, L1, FORE, pole)
		local outW = cam.UpVector
		local foreDir = (Ww - E).Unit
		put(seg(r.upper, S, E, 0.46, 0.46, outW))
		put(CFrame.new(E))
		put(seg(r.fore, E, Ww - foreDir * 0.2, 0.34, 0.34, outW))
		put(seg(r.roll, Ww - foreDir * 0.42, Ww - foreDir * 0.28, 0.38, 0.38, outW))
		put(seg(r.cuff, Ww - foreDir * 0.22, Ww + foreDir * 0.03, 0.28, 0.28, outW))
		-- the back of the hand: wrist -> knuckles, its face out (up + back)
		put(wcf(seg(r.back, W + Vector3.new(0, 0.02, 0), K, 0.34, 0.09, Vector3.new(0, 0.7, 0.7))))
		put(hf * CFrame.new(xi * 0.07, -0.09, 0.27)) -- (the heel of the palm, rounding the wrist)
		-- the fingers: from the knuckles over the bar and down its far side, each joint bending with curl
		local d0 = (K - W).Unit
		for f = 1, 4 do
			local p = K + Vector3.new(FINGER_X[f], 0, 0)
			local d = turn(d0, 40 * curl) -- (fitted offline: the segments ride ~0.125 off the bar's axis, tips at its far side)
			for k = 1, 3 do
				local q = p + d * FINGER_L[f][k]
				put(wcf(seg(r.fingers[f][k], p, q, 0.082, 0.078, turn(d, 90))))
				put(hf * CFrame.new(p)) -- (the knuckle / joint ball at its root)
				p = q
				d = turn(d, ({ 40, 40, 30 })[k] * curl)
			end
		end
		-- the thumb: from the heel of the hand, under the bar
		local tp = Vector3.new(xi * 0.17, -0.03, 0.22)
		local td = Vector3.new(xi * 0.25, -0.55, -0.8).Unit
		for k = 1, 2 do
			local q = tp + td * ({ 0.11, 0.09 })[k]
			put(wcf(seg(r.thumb[k], tp, q, 0.088, 0.085, turn(td, -90))))
			tp = q
			td = turn(td, -34 * curl)
		end
		workspace:BulkMoveTo(r.all, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end

	local pistol = Models.weapon("Pistol")
	pcall(function()
		pistol:ScaleTo(ARM_SCALE)
	end)
	strip(pistol)
	local pGrip = pistol:FindFirstChild("Grip", true) :: Attachment?
	local pMuzzle = pistol:FindFirstChild("Muzzle", true) :: Attachment?
	local pParts, pOffs = {}, {}
	local pBase = (pGrip and pGrip.WorldCFrame) or pistol:GetPivot()
	for _, d in pistol:GetDescendants() do
		if d:IsA("BasePart") then
			quiet(d, true)
			d.CastShadow = false
			table.insert(pParts, d)
			table.insert(pOffs, pBase:ToObjectSpace(d.CFrame))
		end
	end
	local muzzleOff = if pMuzzle then pBase:ToObjectSpace(pMuzzle.WorldCFrame) else CFrame.new(0, 0.42 * ARM_SCALE, -0.7 * ARM_SCALE)
	pistol.Parent = folder
	local pCfs = table.create(#pParts)
	-- muzzle layers on a host part we move with the gun: flare core, flame, sparks, smoke, a flash light
	local mHost = Instance.new("Part")
	mHost.Name = "Muzzle"
	mHost.Size = Vector3.one * 0.1
	mHost.Transparency = 1
	quiet(mHost, true)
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
	-- the spent casing
	local casing = Instance.new("Part")
	casing.Name = "Casing"
	casing.Size = Vector3.new(0.07, 0.07, 0.15) * ARM_SCALE
	casing.Color = Color3.fromRGB(196, 158, 78)
	casing.Material = Enum.Material.Metal
	casing.Transparency = 1
	quiet(casing, true)
	casing.Parent = folder
	-- a hot tracer streak muzzle -> head (one frame-ish)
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

	-- downwash dust streaming past the eye (first person): a box above the camera raining fine grit down + out
	-- a soft fill on the arms + rungs (the searchlight + cabin spill; backlit they read as black blocks)
	local fill = Instance.new("Part")
	fill.Name = "Fill"
	fill.Size = Vector3.one * 0.1
	fill.Transparency = 1
	quiet(fill, true)
	fill.Parent = folder
	local fillLight = Instance.new("PointLight")
	fillLight.Color, fillLight.Range, fillLight.Brightness, fillLight.Shadows = Color3.fromRGB(255, 226, 196), 9, 0, false
	fillLight.Parent = fill
	local rain = Instance.new("Part")
	rain.Name = "WashRain"
	rain.Size = Vector3.new(14, 1, 14)
	rain.Transparency = 1
	quiet(rain, true)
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

	-- the flyby's rotor wash on the lot: dust kicked up + out under the heli, grit and chips thrown with it
	local washG = Instance.new("Part")
	washG.Name = "WashGround"
	washG.Size = Vector3.new(18, 0.4, 18)
	washG.Transparency = 1
	quiet(washG, true)
	washG.Parent = folder
	local washDust = Fx.emitter({
		Texture = "rbxassetid://80766095500800", FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random, FlipbookStartRandom = true,
		Shape = Enum.ParticleEmitterShape.Box, EmissionDirection = Enum.NormalId.Top, Rate = 0,
		Lifetime = NumberRange.new(1.2, 2.2), Speed = NumberRange.new(14, 30), SpreadAngle = Vector2.new(80, 80), Drag = 1.6,
		Acceleration = Vector3.new(0, 1.5, 0), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.5), NumberSequenceKeypoint.new(1, 9) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.55), NumberSequenceKeypoint.new(1, 1) }),
		Color = ColorSequence.new(DUST), LightEmission = 0.05, LightInfluence = 0.85, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60),
	})
	washDust.Enabled = true
	washDust.Parent = washG
	local washGrit = Fx.emitter({
		Texture = "rbxassetid://16171607099", Shape = Enum.ParticleEmitterShape.Box, EmissionDirection = Enum.NormalId.Top, Rate = 0,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(90),
		Lifetime = NumberRange.new(0.4, 0.9), Speed = NumberRange.new(26, 44), SpreadAngle = Vector2.new(70, 70),
		Acceleration = Vector3.new(0, -40, 0), Size = NumberSequence.new(0.1, 0.03), Transparency = NumberSequence.new(0.2, 1),
		Color = ColorSequence.new(Color3.fromRGB(150, 140, 122)), LightEmission = 0.1, LightInfluence = 0.8,
	})
	washGrit.Enabled = true
	washGrit.Parent = washG

	-- the heli's door lamp washing down the ladder (warm, overhead in the climb)
	local lamp = Instance.new("Part")
	lamp.Name = "DoorLamp"
	lamp.Size = Vector3.one * 0.2
	lamp.Transparency = 1
	quiet(lamp, true)
	lamp.Parent = folder
	local lampLight = Instance.new("SpotLight")
	lampLight.Face = Enum.NormalId.Bottom
	lampLight.Angle, lampLight.Range, lampLight.Brightness, lampLight.Shadows = 62, 40, 0, true
	lampLight.Color = Color3.fromRGB(255, 212, 160)
	lampLight.Parent = lamp

	-- the muzzle flash as a timeline card (on for the 1-2 frames after the shot, so a still or a hitch can't miss it)
	local mBill = Instance.new("BillboardGui")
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
	mImg.Parent = mBill

	-- the wind on the ladder (louder up the rope and at lift-off)
	local wind = Sfx.loop("WindLow")
	local windBase = if wind then wind.Volume else 0
	if wind then
		wind.Parent = folder
		wind.Volume = 0
	end

	-- grade + depth of field (our own; a map DoF is held off meanwhile)
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "EvacCut"
	cc.Parent = Lighting
	local dof = Instance.new("DepthOfFieldEffect")
	dof.Name = "EvacCutDof"
	dof.FarIntensity, dof.NearIntensity, dof.FocusDistance, dof.InFocusRadius = 0, 0, 30, 30
	dof.Parent = Lighting
	ccRef, dofRef = cc, dof
	for _, e in Lighting:GetChildren() do
		if e:IsA("DepthOfFieldEffect") and e ~= dof and e.Enabled then
			heldDof[e] = true
			e.Enabled = false
		end
	end

	-- the winch: its yellow drum cap + stripes over the rolled ladder read as a little figure on the roof (lead review)
	local dulled = {}
	local heliModel = workspace:FindFirstChild("EvacHeli")
	for _, n in { "WinchDrumCap", "WinchStripeA", "WinchStripeB" } do
		local q = heliModel and heliModel:FindFirstChild(n, true) :: BasePart?
		if q then
			dulled[q] = q.Color
			q.Color = Color3.fromRGB(58, 60, 56)
		end
	end
	table.insert(conns, { Disconnect = function()
		for q, c in dulled do
			if q.Parent then
				q.Color = c
			end
		end
		local fr = EvacHeli.frame
		for _, q in if fr then fr.rungs else {} do
			q.LocalTransparencyModifier = 0
		end
		for _, rope in if fr then fr.ropes or {} else {} do
			rope.part.LocalTransparencyModifier = 0
		end
	end } :: any)

	-- ---- take over
	player:SetAttribute("CamOverride", true)
	ProximityPromptService.Enabled = false
	for _, g in player.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g ~= gui and g.Enabled and g.Name ~= "Fade" then
			heldGuis[g] = true
			g.Enabled = false
		end
	end
	table.insert(conns, player.PlayerGui.DescendantAdded:Connect(function(g)
		if g:IsA("ScreenGui") and g.Parent == player.PlayerGui then
			task.defer(function()
				if running and g.Enabled and g ~= gui then
					heldGuis[g] = true
					g.Enabled = false
				end
			end)
		end
	end))
	-- (a gui switching itself on mid-run, e.g. the upgrade pick at a round end, is held too)
	for g in heldGuis do
		table.insert(conns, g:GetPropertyChangedSignal("Enabled"):Connect(function()
			if running and g.Enabled then
				g.Enabled = false
			end
		end))
	end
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
			local t = tOf(os.clock() - t0)
			if t < T.black then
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
	local sway, swayV = 0, 0 -- the ladder's extra swing (rad, the jolt spring)
	local shake = 0
	local camPos, camLook = flyEyeW, hover.Position
	local followPos: Vector3? = nil
	local lookSm: Vector3? = nil
	local heliRoot = hover
	local lastHeli = hover.Position
	local heliVel = Vector3.zero
	local heliSounds = nil :: { Sound }?
	local function logBeat(name: string, tNow: number, list: { Sound? })
		local own = {}
		for _, x in list do
			table.insert(own, sndInfo(x))
		end
		local fr = EvacHeli.frame
		local hs = fr and fr.sounds or {}
		print(("[EvacCut] %-11s t=%5.2f | %s | heli far %s rotor %s turbine %s wash %s | wind %s"):format(name, tNow,
			if #own > 0 then table.concat(own, " ") else "-", sndInfo(hs.HeliFar), sndInfo(hs.HeliRotor), sndInfo(hs.HeliTurbine), sndInfo(hs.HeliWash), sndInfo(wind)))
	end
	local minDist, lastDist = math.huge, math.huge
	local hang = nil :: CFrame? -- the jumper's hold on the ladder (ladder space)
	local fallPos, fallVel, fallRot = Vector3.zero, Vector3.zero, 0
	local shotDir = Vector3.new(0, -1, 0)
	local shotKick = 0
	local hitHead: Vector3? = nil
	local casingPos, casingVel, casingRot = Vector3.zero, Vector3.zero, CFrame.identity
	local liveLadderAt = workspace:GetServerTimeNow() - (os.clock() - t0) + T.ladder

	local function heliPose(t: number): CFrame
		local real = HeliPath.pose(hover, workspace:GetServerTimeNow() - T0)
		local lift = 6 * ease(span(t, T.liftA, T.liftB)) + 40 * easeIn(span(t, T.lift, T.lift + 3.2)) ^ 0.75
		local dip = rad(-9) * ease(span(t, T.lift + 0.4, T.lift + 2.4))
		if t < T.hoverAt then
			local fly = hover * flyLocal(t)
			local b = ease(span(t, T.hoverAt - 0.9, T.hoverAt))
			return fly:Lerp(real, b)
		end
		return real * CFrame.new(0, 0, -6 * easeIn(span(t, T.lift, T.lift + 3))) * CFrame.Angles(dip, 0, 0) + Vector3.new(0, lift, 0)
	end
	EvacHeli.cine = {
		pose = function()
			-- (computed here, inside World/EvacHeli's step, so the heli and our camera use the same frame)
			heliRoot = heliPose(tOf(os.clock() - t0))
			return heliRoot
		end,
		ladderAt = liveLadderAt,
		sway = Vector2.zero,
		feel = 0.4,
	}

	-- eye on the ladder: ladder space (x out from the rungs, y down the ladder, z along the rungs)
	local EYE0 = -30.3 + 4.6 -- standing on the lot (ladder space y: the bottom rung -29.7, the lot 0.6 under it)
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
	-- each hand's grabs: { time it starts moving, rung } (moves 0.4 s, then holds)
	local GRABS = {
		-- (reach ~1.9 over the eye: each hand goes up during a pull, the next rung coming into reach)
		-- (each hand rides the rung just over the eye: after every pull one hand, then the other, goes up one)
		LeftArm = { { T.reachL, 12 }, { 12.1, 11 }, { 12.98, 10 }, { 13.95, 9 } },
		RightArm = { { T.reachR, 12 }, { 12.42, 11 }, { 13.32, 10 }, { 14.25, 9 }, { 19.45, 8 } },
	}
	local MOVE = 0.42

	local function placeArm(side: string, gripCf: CFrame, shoulder: Vector3, pole: Vector3)
		local a = arms[side]
		if not a then
			return
		end
		local mainCf = gripCf * a.grip:Inverse()
		for i, off in a.offs do
			a.cfs[i] = mainCf * off
		end
		workspace:BulkMoveTo(a.parts, a.cfs, Enum.BulkMoveMode.FireCFrameChanged)
		local back = mainCf * (-a.axis * (a.main.Size.Z / 2))
		local u = upper[side]
		-- the elbow sits at the forearm's back end; the upper arm runs to it from the shoulder (pushed back if short)
		local d = back - shoulder
		local len = math.max(d.Magnitude, 0.1)
		local s = if len > L1 * 1.25 then back - d.Unit * L1 * 1.25 else shoulder
		local mid = (s + back) / 2
		u.part.Size = Vector3.new(u.part.Size.X, u.part.Size.Y, (back - s).Magnitude + 0.2)
		u.part.CFrame = CFrame.lookAt(mid, back, pole)
		u.ball.CFrame = CFrame.new(back)
	end

	-- a climbing hand: on its rung (fingers shut over the bar), opening as it lets go, travelling up off the bars, and
	-- shutting on the next one; before its first grab it comes up from under the view
	local function handPose(side: string, t: number, cam: CFrame, ladderCf: CFrame)
		local list = GRABS[side]
		local sz = if side == "RightArm" then -1 else 1 -- ladder z of this hand (our right = -z)
		local function rungAt(i: number): Vector3
			return ladderCf * Vector3.new(0, rungY(i), sz * 0.48)
		end
		local below = cam * Vector3.new(-sz * 0.55, -2.4, -0.3) -- out of frame under the view
		local pos, prev, curl = below, nil, 0.3
		for _, g in list do
			if t >= g[1] then
				local u = span(t, g[1], g[1] + MOVE)
				local from = if prev then rungAt(prev) else below
				pos = from:Lerp(rungAt(g[2]), ease(u)) + ladderCf.XVector * math.sin(math.pi * u) * 0.45 -- off the bars
				curl = if prev then 1 - 0.85 * math.sin(math.pi * math.min(u * 1.15, 1)) else 0.3 + 0.7 * ease((u - 0.6) / 0.4)
			end
			prev = g[2]
		end
		-- the hand frame: x along the bar, y up the ladder, z back toward us; the wrist tips while it travels
		local tip = rad(18) * math.sin(math.pi * clamp01(curl < 1 and (1 - curl) or 0))
		local hf = CFrame.fromMatrix(pos, -ladderCf.ZVector, ladderCf.YVector, ladderCf.XVector) * CFrame.Angles(tip, 0, 0)
		-- the shoulders hang off the body (upright, facing the rungs), not the view: looking down must not swing them in
		local p0 = cam.Position
		local body = CFrame.lookAt(p0, p0 - ladderCf.XVector, ladderCf.YVector)
		poseClimb(side, hf, curl, body)
	end

	local function fistShut(side: string, shut: boolean)
		local a = arms[side]
		if a and a.shut ~= shut then
			a.shut = shut
			for _, q in a.point do
				q.LocalTransparencyModifier = if shut then 1 else 0
			end
		end
	end
	local function hideArms()
		for _, a in arms do
			for i in a.offs do
				a.cfs[i] = CFrame.new(0, -500, 0)
			end
			workspace:BulkMoveTo(a.parts, a.cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
		for _, u in upper do
			u.part.CFrame = CFrame.new(0, -500, 0)
			u.ball.CFrame = CFrame.new(0, -500, 0)
		end
	end
	local function placePistol(cf: CFrame?)
		for i, off in pOffs do
			pCfs[i] = if cf then cf * off else CFrame.new(0, -500, 0)
		end
		workspace:BulkMoveTo(pParts, pCfs, Enum.BulkMoveMode.FireCFrameChanged)
		mHost.CFrame = if cf then cf * muzzleOff else CFrame.new(0, -500, 0)
	end
	hideArms()
	hideClimb("RightArm")
	hideClimb("LeftArm")
	placePistol(nil)

	local function standInAt(ladderCf: CFrame)
		if not stand then
			return
		end
		-- stood at the ladder foot, facing the rungs (-x ladder), head turned up at the heli
		local eye = ladderCf * Vector3.new(EYE_OUT, EYE0, 0)
		local feetY = gY
		local face = -ladderCf.XVector
		face = Vector3.new(face.X, 0, face.Z).Unit
		local rootPos = Vector3.new(eye.X, feetY + stand.lift, eye.Z) - face * 0.2
		stand.root.CFrame = CFrame.lookAt(rootPos, rootPos + face)
		key(stand, "Neck", 32)
		key(stand, "Waist", 6)
		key(stand, "RightShoulder", 10, 0, 6)
		key(stand, "LeftShoulder", 10, 0, -6)
	end
	local function standInFade(dist: number)
		if not stand then
			return
		end
		local k = clamp01((dist - 0.9) / 1.6) -- gone as the camera reaches the head
		for _, d in stand.model:GetDescendants() do
			if d:IsA("BasePart") then
				local was = d:GetAttribute("Was")
				if was ~= nil then
					d.Transparency = 1 - (1 - was) * k
				end
			elseif d:IsA("Decal") then
				d.Transparency = 1 - k
			end
		end
	end

	local function zombieFrame(t: number, ladderCf: CFrame, dt: number)
		for _, z in zombies do
			if z == jumper and t >= T.leap then
				continue
			end
			if t < z.arrive - z.runFor then
				z.root.CFrame = CFrame.new(0, -300, 0)
				continue
			end
			if z.mode == "wait" then
				z.mode = "run"
			end
			local u = span(t, z.arrive - z.runFor, z.arrive)
			local flat = z.from:Lerp(z.slot, u)
			local gy = groundY(flat, skip0)
			local face = Vector3.new(pileC.X - flat.X, 0, pileC.Z - flat.Z)
			face = if face.Magnitude > 0.1 then face.Unit else Vector3.zAxis
			if u < 1 then
				z.root.CFrame = CFrame.lookAt(Vector3.new(flat.X, gy + z.lift, flat.Z), Vector3.new(flat.X, gy + z.lift, flat.Z) + face)
				poseRun(z, t)
			else
				if z.mode ~= "pile" then
					z.mode = "pile"
					z.settle = t
				end
				local k = ease(span(t, z.settle, z.settle + 0.5))
				local bob = math.sin(t * z.speed * 0.7 + z.phase) * 0.15
				local raise = z.raise * k
				local p = Vector3.new(z.slot.X, gy + z.lift + raise + bob, z.slot.Z)
				local sway = math.sin(t * 1.3 + z.phase) * 4
				z.root.CFrame = CFrame.lookAt(p, p + face) * CFrame.Angles(rad(-(z.pitch + sway) * k), 0, rad(math.sin(t * 0.9 + z.phase) * 5 * k))
				poseReach(z, t, k)
			end
		end
		-- the jumper: a leap off the heap top, the hang on the bottom rung, the climb to the next, the shot, the fall
		local z = jumper
		if not z or t < T.leap then
			return
		end
		local holdRung = if t < 15.4 then 12 else 11 -- (the leap lands high: two rungs over the heap, big under our boots)
		local reachUp = z.reach * 0.97
		local swing = math.sin(t * 3.1) * 0.06 * (1 - span(t, T.grab, T.grab + 2.5)) + math.sin(t * 1.9 + 1) * 0.03
		local holdCf = ladderCf * CFrame.new(0.75, rungY(holdRung) + 0.1, 0.05) * CFrame.Angles(0, 0, swing) * CFrame.new(0, -reachUp, 0)
		-- facing the rungs like us (its back out)
		holdCf = CFrame.lookAt(holdCf.Position, holdCf.Position - ladderCf.XVector, ladderCf.YVector)
		if t < T.grab then
			local u = span(t, T.leap, T.grab)
			local from = Vector3.new(z.slot.X, groundY(z.slot, skip0) + z.lift + z.raise, z.slot.Z)
			local to = holdCf.Position
			local p = from:Lerp(to, easeOut(u)) + Vector3.new(0, math.sin(math.pi * u) * 2.2, 0)
			z.root.CFrame = CFrame.lookAt(p, p + ladderCf.XVector) * CFrame.Angles(rad(12 * (1 - u)), 0, 0)
			poseReach(z, t, 1)
			key(z, "RightShoulder", 178, 0, 14)
			key(z, "LeftShoulder", 176, 0, -14)
			key(z, "Neck", 62)
			key(z, "Waist", 16)
		elseif t < T.shot + 0.12 then
			-- hanging; the climb to rung 11 (15.4) is a quick lunge up
			local lunge = ease(span(t, 15.4, 15.75))
			local cfA = ladderCf * CFrame.new(0.75, rungY(12) + 0.1, 0.05) * CFrame.Angles(0, 0, swing) * CFrame.new(0, -reachUp, 0)
			local p = cfA.Position:Lerp(holdCf.Position, lunge)
			local snap = if t > T.shot then ease(span(t, T.shot, T.shot + 0.1)) else 0
			-- hanging by both hands from the rung, its face up at us (back to the rungs)
			z.root.CFrame = CFrame.lookAt(p, p + ladderCf.XVector, ladderCf.YVector) * CFrame.Angles(rad(10 + 30 * snap), 0, 0)
			poseHang(z, t, 1)
			key(z, "RightShoulder", 176, 0, 16)
			key(z, "LeftShoulder", 176, 0, -16)
			key(z, "Neck", 58 + 6 * math.sin(t * 9) - 100 * snap, 10 * math.sin(t * 5))
			key(z, "Waist", 14 + 4 * math.sin(t * 6))
			fallPos = p
			fallVel = Vector3.zero
		else
			-- released: falls back into the heap, tumbling, arms up
			local dtF = math.min(dt, 1 / 30)
			if not fired.kick then
				-- knocked back off the ladder: along the shot, out from under us, a little up first
				fired.kick = true
				fallVel = shotDir * 9 + ladderCf.XVector * 7 + Vector3.new(0, 7, 0)
			end
			fallVel += Vector3.new(0, -70 * dtF, 0)
			fallPos += fallVel * dtF
			local floor = gY + z.lift + 1.6
			if fallPos.Y <= floor then
				fallPos = Vector3.new(fallPos.X, floor, fallPos.Z)
				if not fired.thud then
					fired.thud = true
					Sfx.play("BodyThud", fallPos)
					Sfx.play("OrderlyWallHit", fallPos)
					shake = math.max(shake, 0.15)
				end
				poseLimp(z)
			else
				fallRot += dtF * 4.2
				poseFall(z, t)
			end
			z.root.CFrame = CFrame.lookAt(fallPos, fallPos + ladderCf.XVector) * CFrame.Angles(-math.min(fallRot, 1.6), 0, 0)
		end
	end

	-- ---- the frame
	local lastT = 0
	local function frame(dtRaw: number)
		local hold = if RunService:IsStudio() then workspace:GetAttribute("DevCutHold") else nil
		if type(hold) == "number" then
			t0 = os.clock() - rawOf(hold) -- (Studio stills: the timeline held, particles + physics run on)
		end
		local t = tOf(os.clock() - t0)
		local dt = math.clamp(t - lastT, 0, 0.1)
		if dt <= 0 then
			dt = dtRaw
		end
		lastT = t
		if not EvacHeli.frame then
			heliRoot = heliPose(t) -- (no live heli drawing: keep our own clock on it)
		end
		heliVel = heliVel:Lerp((heliRoot.Position - lastHeli) / math.max(dt, 1 / 240), 0.3)
		lastHeli = heliRoot.Position
		local fr = EvacHeli.frame
		local ladderCf = if fr then fr.ladder else hover * CFrame.new(6, 6.9, -1.6)
		-- the ladder's jolt spring
		swayV += (-sway * 60 - swayV * 5.5) * dt
		sway += swayV * dt
		-- the rope ladder never hangs still in the wash: a slow swing + a quicker wobble, the jolt spring on top
		local wash = if t >= T.ladder then 1 else 0
		EvacHeli.cine.sway = Vector2.new(sway * 0.4 + wash * (0.03 * math.sin(t * 1.3) + 0.012 * math.sin(t * 3.7)),
			sway + wash * (0.045 * math.sin(t * 1.05 + 1) + 0.015 * math.sin(t * 4.1)))
		-- wind / wash feel (the roar)
		local feel = if t < T.shot2 then 0.3 + 0.7 * math.exp(-((t - T.pass) / 0.5) ^ 2)
			elseif t < T.hoverAt then 0.55
			elseif t < T.black then 0.85 + 0.15 * span(t, T.lift, T.lift + 1)
			else 1 - span(t, T.black, T.stop)
		EvacHeli.cine.feel = feel
		EvacHeli.cine.ladderAt = workspace:GetServerTimeNow() - t + T.ladder -- (follows our clock: a skip / seek moves it too)

		-- doppler on the rotor loops while it flies (closing speed vs the camera)
		if fr and t < T.hoverAt + 0.5 then
			if not heliSounds then
				heliSounds = {}
				local model = workspace:FindFirstChild("EvacHeli")
				for _, s in model and model:GetDescendants() or {} do
					if s:IsA("Sound") then
						table.insert(heliSounds, s)
					end
				end
			end
			for _, s in heliSounds do
				do
					baseSpeed[s] = baseSpeed[s] or s.PlaybackSpeed
					local toCam = (camera.CFrame.Position - heliRoot.Position)
					local vr = if toCam.Magnitude > 0.1 then heliVel:Dot(toCam.Unit) else 0
					s.PlaybackSpeed = baseSpeed[s] * math.clamp(1 + vr / 260, 0.78, 1.25)
				end
			end
		elseif next(baseSpeed) then
			for s, v in baseSpeed do
				if s.Parent then
					s.PlaybackSpeed = v
				end
			end
			table.clear(baseSpeed)
		end

		-- ---- the camera
		local fov = FOV
		local eye, look, up = camPos, camLook, Vector3.yAxis
		local roll = 0
		local firstPerson = t >= T.pov
		if t < T.shot2 then
			-- 1 FLYBY: still + low; a lagging whip-pan after the heli, a little dutch
			eye = flyEyeW
			local target = heliRoot.Position + Vector3.new(0, 4, 0) + heliVel * 0.06
			lookSm = if lookSm then lookSm:Lerp(target, math.min(dt * 7.5, 1)) else target
			look = lookSm :: Vector3
			roll = rad(6) + rad(4) * math.exp(-((t - T.pass) / 0.4) ^ 2)
			fov = 74
			local dNow = (heliRoot.Position - flyEyeW).Magnitude
			minDist = math.min(minDist, dNow)
			if dNow > lastDist and lastDist < 45 and not fired.closest then
				-- the closest point: a hard shake hit + the downwash slam
				fired.closest = true
				shake = 1
				local h = Sfx.play("CamWhoosh")
				logBeat("closest", t, { h })
				print(("[EvacCut] closest pass %.1f studs"):format(lastDist))
			end
			lastDist = dNow
			once("pass", T.pass - 0.35, t, function()
				local w = Sfx.play("MeleeWhooshHeavy")
				if w then
					w.PlaybackSpeed = 0.42
					w.Volume *= 1.6
				end
				local b = Sfx.play("BossSweep")
				if b then
					b.PlaybackSpeed = 0.5
				end
				shake = 0.55
				logBeat("flyby", t, { w, b })
			end)
		elseif t < T.hoverAt then
			-- 2 SHOULDER: a spring off the right shoulder of the cabin roof, looking ahead + down over the nose
			local want = heliRoot * Vector3.new(9, 7.5, 14)
			local lookW = heliRoot * Vector3.new(-2, -13, -40)
			if not followPos or t < T.shot2 + dt * 1.5 then
				followPos = want
				lookSm = lookW
			end
			followPos = (followPos :: Vector3):Lerp(want, math.min(dt * 9, 1))
			lookSm = (lookSm :: Vector3):Lerp(lookW, math.min(dt * 5, 1))
			eye, look = followPos :: Vector3, lookSm :: Vector3
			up = heliRoot.UpVector:Lerp(Vector3.yAxis, 0.55)
			fov = 66
			eye += Vector3.new(math.noise(t * 31, 1), math.noise(t * 31, 2), math.noise(t * 31, 3)) * 0.05
		elseif t < T.pov then
			-- 3 PUSH-IN: from over the stand-in's shoulder into its head as the ladder drops in front
			local eyeL = ladderCf * Vector3.new(EYE_OUT, EYE0, 0)
			local u = ease(span(t, T.hoverAt, T.pov))
			-- low over the right shoulder (behind = +x ladder): the head low in frame, the heli + the unrolling ladder above
			local startEye = eyeL + ladderCf.XVector * 4.2 - Vector3.new(0, 0.5, 0) - ladderCf.ZVector * 1.6
			eye = startEye:Lerp(eyeL, u)
			local lookA = eyeL - ladderCf.XVector * 1.5 + Vector3.new(0, 2, 0) -- (~22 deg up: the head low, the rungs drop in from the top)
			local lookB = ladderCf * Vector3.new(-1.6, EYE0 + 1.7, 0) -- (= the climb's first look: no pop at the cut to the eye)
			look = lookA:Lerp(lookB, ease(span(t, T.hoverAt + 1.2, T.pov)))
			fov = 66 + 4 * u
			standInFade((eye - eyeL).Magnitude)
		else
			-- 4-7 FIRST PERSON on the ladder
			local y = eyeY(t)
			eye = ladderCf * Vector3.new(EYE_OUT, y, 0)
			-- look target: up the rungs (climb), down at the jumper (grab, pistol), up at the heli (lift-off)
			local climbLook = ladderCf * Vector3.new(-1.6, y + 1.7 + 0.25 * math.sin(t * 2.3), 0.12 * math.sin(t * 1.4))
			local zHead = if jumper and jumper.head then jumper.head.Position else ladderCf * Vector3.new(0.6, rungY(14) - 1, 0)
			local downLook = zHead + Vector3.new(0, 0.2, 0)
			local upLook = heliRoot * Vector3.new(3, 0.5, -1.6)
			local wDown = backOut(span(t, T.look, T.look + 0.75), 1.1) * (1 - ease(span(t, T.lookUp, T.lookUp + 0.8)))
			local wUp = ease(span(t, T.lookUp, T.lookUp + 0.8))
			look = climbLook:Lerp(downLook, wDown)
			look = look:Lerp(upLook, wUp)
			-- never dead vertical: keep the look >= 12 deg off straight up/down
			local dir = (look - eye)
			local flatLen = Vector3.new(dir.X, 0, dir.Z).Magnitude
			local minFlat = math.abs(dir.Y) * math.tan(rad(12))
			if flatLen < minFlat then
				local out = ladderCf.XVector * -1
				look += Vector3.new(out.X, 0, out.Z).Unit * (minFlat - flatLen)
			end
			-- roll toward the pulling hand, a breath, the jolt
			for k, p in T.pulls do
				local u = span(t, p, p + PULL)
				roll += rad(3) * math.sin(math.pi * u) * (if k % 2 == 1 then 1 else -1)
			end
			roll += math.sin(t * 1.7) * rad(0.6)
			-- the wash buffets the climber: a heavy slow roll + a shudder, the eye swung on the rope
			roll += math.sin(t * 0.9) * rad(1.8) + math.noise(t * 3.1, 9) * rad(1.4)
			eye += ladderCf.ZVector * (math.sin(t * 0.8) * 0.14) + ladderCf.XVector * (math.sin(t * 1.15 + 2) * 0.08)
			fov = FOV - 4 * wDown * span(t, T.draw, T.shot) -- a slight push as we aim
			up = ladderCf.YVector
		end
		shake = math.max(0, shake - dt * 1.8)
		local j = shake * shake * 0.35
		local camCf = CFrame.lookAt(eye, look, up) * CFrame.Angles(0, 0, roll)
		camCf *= CFrame.Angles(math.noise(t * 24, 4) * j * 0.4, math.noise(t * 24, 5) * j * 0.4, math.noise(t * 24, 6) * j * 0.3)
		camCf *= CFrame.new(math.noise(t * 26, 1) * j, math.noise(t * 26, 2) * j, 0)
		-- recoil kick
		shotKick = math.max(0, shotKick - dt * 6)
		camCf *= CFrame.Angles(rad(3.5) * shotKick * shotKick, 0, 0)
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = fov
		camera.CFrame = camCf
		camPos, camLook = eye, look

		-- ---- grade + DoF per shot
		cc.Contrast = 0.12
		cc.Saturation = -0.12
		cc.TintColor = Color3.fromRGB(255, 246, 232)
		cc.Brightness = 0.02 + 0.07 * math.min(mLight.Brightness, 4) / 4 -- (a lift, not a white-out)
		if t >= T.hoverAt and t < T.pov and stand then
			dof.FarIntensity, dof.FocusDistance, dof.InFocusRadius = 0.35, math.max((eye - stand.root.Position).Magnitude, 2), 8
		elseif t >= T.look and t < T.lookUp then
			dof.FarIntensity, dof.FocusDistance, dof.InFocusRadius = 0.25, 9, 7
		else
			dof.FarIntensity = math.max(dof.FarIntensity - dt * 0.6, 0)
		end

		-- ---- the stand-in + the ladder
		if t < T.pov + 0.2 then
			standInAt(if t < T.hoverAt then restLadder else ladderCf)
			if t < T.hoverAt then
				standInFade(99)
			end
		elseif stand then
			stand.root.CFrame = CFrame.new(0, -300, 0)
		end
		if preview and char then
			for _, d in char:GetDescendants() do
				if d:IsA("BasePart") or d:IsA("Decal") then
					if hiddenChar[d] == nil then
						hiddenChar[d] = d.LocalTransparencyModifier
					end
					d.LocalTransparencyModifier = 1
				end
			end
		end

		-- ---- arms + pistol
		if firstPerson and t < T.black then
			hideArms() -- (the viewmodel arm only holds the pistol; the climbing arms are built above)
			handPose("LeftArm", t, camCf, ladderCf)
			local rightFree = t >= T.release and t < GRABS.RightArm[#GRABS.RightArm][1]
			if rightFree then
				-- the pistol: down out of frame -> drawn up from low right -> aimed at the head -> the shot -> lowered
				local zHead = if jumper and jumper.head then jumper.head.Position else eye - Vector3.new(0, 8, 0)
				if hitHead and t < T.shot + 0.12 then
					zHead = hitHead -- (then the muzzle follows it down: a frozen aim swings the arm up into the lens as we track the fall)
				end
				local hip = camCf * CFrame.new(Vector3.new(0.32, -0.36, -0.85) * ARM_SCALE)
				local aim = CFrame.lookAt(hip.Position, zHead) * CFrame.Angles(rad(2), rad(4), rad(-2))
				local low = camCf * CFrame.new(0.9, -2.2, -0.2) * CFrame.Angles(rad(-70), rad(20), 0)
				local u = backOut(span(t, T.draw, T.draw + 0.45), 1.2)
				local away = ease(span(t, T.lookUp - 0.1, T.lookUp + 0.35))
				local gripCf = low:Lerp(aim, u):Lerp(low, away)
				-- recoil: back + muzzle up
				gripCf *= CFrame.new(0, 0, 0.18 * shotKick) * CFrame.Angles(rad(14) * shotKick, 0, rad(-3) * shotKick)
				if t < T.draw then
					gripCf = low
				end
				local shoulder = camCf * Vector3.new(0.95, -1.3, 0.75)
				fistShut("RightArm", false)
				hideClimb("RightArm")
				placeArm("RightArm", gripCf, shoulder, camCf:VectorToWorldSpace(Vector3.new(0.9, -1, 0.3)))
				placePistol(gripCf)
			else
				handPose("RightArm", t, camCf, ladderCf)
				placePistol(nil)
			end
		else
			hideArms()
			hideClimb("RightArm")
			hideClimb("LeftArm")
			placePistol(nil)
		end

		-- ---- the horde + the jumper
		zombieFrame(t, ladderCf, dt)
		for _, z in zombies do
			if z.mode == "pile" and t >= z.groanAt and t < T.black then
				z.groanAt = t + 2.2 + math.random() * 2.4
				voice("idle", z.root.Position, 0.9)
			end
		end

		-- ---- the wash rain past the eye (first person; stronger at lift-off)
		fill.CFrame = camCf * CFrame.new(0.3, 0.9, 0.6)
		fillLight.Brightness = if firstPerson and t < T.black then 0.7 else 0
		if firstPerson and t < T.black then
			rain.CFrame = CFrame.new(eye + Vector3.new(0, 7, 0))
			rainE.Rate = 70 + 90 * span(t, T.lift, T.lift + 1)
			rainStreak.Rate = 18 + 40 * span(t, T.lift, T.lift + 1)
		else
			rainE.Rate, rainStreak.Rate = 0, 0
		end
		-- the flyby wash on the ground under the heli (by its height over the lot)
		if t < T.shot2 + 0.6 then
			local under = Vector3.new(heliRoot.Position.X, groundY(heliRoot.Position, skip0), heliRoot.Position.Z)
			local h = heliRoot.Position.Y - under.Y
			local k = clamp01((26 - h) / 12) * clamp01(1 - (heliRoot.Position - flyEyeW).Magnitude / 140)
			washG.CFrame = CFrame.new(under + Vector3.new(0, 0.3, 0))
			washDust.Rate = 160 * k
			washGrit.Rate = 220 * k
		else
			washDust.Rate, washGrit.Rate = 0, 0
		end
		-- the rolled ladder bundle at the winch: out of sight until it drops
		if fr then
			local bundle = t < T.ladder
			if fr.rungs[1] then
				fr.rungs[1].LocalTransparencyModifier = if bundle then 1 else 0
			end
			for _, rope in fr.ropes or {} do
				rope.part.LocalTransparencyModifier = if bundle then 1 else 0
			end
		end
		-- the door lamp overhead
		lamp.CFrame = heliRoot * CFrame.new(4.6, -0.4, -1.6)
		lampLight.Brightness = if t >= T.hoverAt and t < T.black then 2.4 else 0
		-- the jumper's rim: on from the leap until it lands
		rim.Brightness = if t >= T.leap - 0.2 and t < T.shot + 1.2 then 3.2 else 0
		-- the muzzle: card + light for ~1-2 frames after the shot
		local since = t - T.shot
		local flashOn = since >= 0 and since < 0.05
		mBill.Enabled = flashOn
		mBill.Size = UDim2.fromScale(2.4 + since * 20, 2.4 + since * 20)
		mImg.Rotation = 37
		mLight.Brightness = if flashOn then 4 * (1 - 0.5 * since / 0.05) else 0
		-- the wind
		if wind then
			wind.Volume = windBase * (if firstPerson and t < T.black then 2.5 + 3 * span(t, T.lift, T.lift + 1.5) else 0.6 * feel)
		end

		-- ---- beats: sound + VFX
		once("ladderDrop", T.ladder, t, function()
			logBeat("ladder", t, { Sfx.play("HeliLadder", ladderTop) })
		end)
		once("shoulder", T.shot2, t, function()
			logBeat("shoulder", t, {})
		end)
		once("horde", 9.2, t, function()
			logBeat("horde", t, { voice("alert", pileC + Vector3.new(14, 2, 6), 1.0) })
		end)
		once("horde2", 10.6, t, function()
			voice("alert", pileC + Vector3.new(-10, 2, 12), 1.1)
		end)
		for k, p in T.pulls do
			once("pull" .. k, p, t, function()
				local rope = Sfx.play("HeliRope", eye - Vector3.new(0, 1, 0))
				local f = Sfx.play("MeleeWhooshLight")
				if f then
					f.Volume *= 0.4
				end
				logBeat("pull" .. k, t, { rope, f })
				shake = math.max(shake, 0.18)
			end)
		end
		once("grabL", T.reachL + MOVE, t, function()
			Sfx.play("HeliRope", eye)
		end)
		once("riser", T.grab - 1.2, t, function()
			logBeat("riser", t, { Sfx.play("QuakeDraw") })
		end)
		once("leapScream", T.leap, t, function()
			if jumper then
				-- the roar on the leap: its own alert scream + an attack snarl layered, pitched down a touch
				local a = voice("alert", jumper.root.Position, 1.6, 0.95)
				local b = voice("attack", jumper.root.Position, 1.2, 0.85)
				logBeat("leap", t, { a, b })
			end
		end)
		once("grab", T.grab, t, function()
			swayV += 1.6
			shake = 0.75
			local r1 = Sfx.play("HeliRope", eye - Vector3.new(0, 6, 0))
			local r2 = Sfx.play("BodyThud", eye - Vector3.new(0, 8, 0))
			local r3 = Sfx.play("ChainWinch", eye - Vector3.new(0, 4, 0))
			logBeat("grab", t, { r1, r2, r3 })
		end)
		once("snarl", 15.3, t, function()
			if jumper then
				voice("attack", jumper.root.Position, 1.5, 1.0)
			end
		end)
		once("lunge", 15.4, t, function()
			swayV += 0.7
			shake = math.max(shake, 0.3)
			Sfx.play("HeliRope", eye - Vector3.new(0, 5, 0))
		end)
		once("release", T.release, t, function()
			Sfx.play("GunGrab")
		end)
		once("shot", T.shot, t, function()
			shotKick = 1
			shake = math.max(shake, 0.35)
			local fire = Sfx.play("PistolFire")
			local tail = Sfx.play("GunTailOut")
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
			local dir = (head - mHost.Position).Unit
			shotDir = dir
			Blood.hit(head, -dir, dir, 1)
			local dv = if jumper then voice("death", head, 1.4, Voices.Walker.Low) else nil
			logBeat("shot", t, { fire, tail, dv })
			-- the casing: out of the ejection side, up and right, falling past the zombie
			casingPos = mHost.Position
			casingVel = camCf:VectorToWorldSpace(Vector3.new(6, 5, 1))
			casingRot = CFrame.Angles(math.random() * 6, math.random() * 6, 0)
			casing.Transparency = 0
		end)
		once("letgo", T.shot + 0.14, t, function()
			swayV -= 0.9
		end)
		once("liftoff", T.lift, t, function()
			local th = Sfx.play("SealThud")
			shake = math.max(shake, 0.4)
			logBeat("liftoff", t, { th })
		end)
		once("swell", T.black - 1.3, t, function()
			-- the music swell into the card
			local sw = Sfx.play("QuakeDraw")
			if sw then
				sw.PlaybackSpeed *= 0.8
			end
			logBeat("swell", t, { sw })
		end)
		once("rope2", T.lift + 0.9, t, function()
			Sfx.play("HeliRope", eye)
		end)
		if casing.Transparency < 1 then
			casingVel += Vector3.new(0, -60 * dt, 0)
			casingPos += casingVel * dt
			casingRot *= CFrame.Angles(dt * 22, dt * 9, 0)
			casing.CFrame = CFrame.new(casingPos) * casingRot
			if casingPos.Y < gY then
				casing.Transparency = 1
			end
		end

		-- ---- the end: flash, black, card
		flash.BackgroundTransparency = 1 - 0.18 * math.exp(-((t - T.shot) / 0.03) ^ 2) * (if t >= T.shot then 1 else 0)
		black.BackgroundTransparency = 1 - ease(span(t, T.black, T.black + 0.45))
		once("card", T.card, t, function()
			card(true)
			skipHint.Visible = false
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
	for s, v in baseSpeed do
		if s.Parent then
			s.PlaybackSpeed = v
		end
	end
	folder:Destroy()
	for e in heldDof do
		if e.Parent then
			e.Enabled = true
		end
	end
	if dofRef then
		dofRef:Destroy()
	end
	if ccRef then
		ccRef:Destroy()
	end
	if aborted and not preview and player:GetAttribute("Aboard") then
		Remotes.get("EvacHeli"):FireServer("CutDone")
	end

	-- ---- OUTRO: the door cam riding the real heli until the results take over (preview: straight back to play)
	local function done(): boolean
		if preview or aborted then
			return true
		end
		return workspace:GetAttribute("GameState") ~= "Playing" or not player:GetAttribute("Aboard") or not player.Parent
	end
	if not done() then
		RunService:BindToRenderStep("EvacCutOutro", 2000, function()
			local fr = EvacHeli.frame
			if not fr then
				return
			end
			local root = fr.root :: CFrame
			local t = os.clock()
			local eye = root * Vector3.new(5.2, 1.4, 2.2) -- (just outside the door plane, x 4.05: from inside, the floor filled the frame)
			local look = root * Vector3.new(26, -24, -16)
			camera.CameraType = Enum.CameraType.Scriptable
			camera.FieldOfView = 68
			camera.CFrame = CFrame.lookAt(eye, look, root.UpVector:Lerp(Vector3.yAxis, 0.6))
				* CFrame.Angles(math.noise(t * 9, 1) * 0.004, math.noise(t * 9, 2) * 0.004, 0)
			-- who is still on the ground
			local left = 0
			for _, p in Players:GetPlayers() do
				local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
				if p ~= player and not p:GetAttribute("Aboard") and h and h.Health > 0 then
					left += 1
				end
			end
			local gone = state and state:GetAttribute("GoneAt")
			waitText.Text = if gone then "HEADING NORTH" elseif left > 0 then ("WAITING FOR %d MORE SURVIVOR%s"):format(left, if left == 1 then "" else "S") else "HOLD ON"
		end)
		task.wait(0.4)
		card(false, 1.2)
		TweenService:Create(black, TweenInfo.new(1.4), { BackgroundTransparency = 1 }):Play()
		TweenService:Create(waitText, TweenInfo.new(1.4), { TextTransparency = 0 }):Play()
		while not done() do
			task.wait(0.1)
		end
		RunService:UnbindFromRenderStep("EvacCutOutro")
	else
		task.wait(0.6)
		card(false, 0.6)
	end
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
	for g in heldGuis do
		if g.Parent then
			g.Enabled = true
		end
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
	-- (a fresh `running` check above runs after this line: the gui stays off unless a new run started)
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
		local skippable = player:GetAttribute("EvacCutSkip") == true
		local preview = player:GetAttribute("EvacCutPreview") == true
		task.spawn(function()
			play(at, skippable, preview)
		end)
	end
	player:GetAttributeChangedSignal("EvacCut"):Connect(onCut)
end

return EvacCutscene
