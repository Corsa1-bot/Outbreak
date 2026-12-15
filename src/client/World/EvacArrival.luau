-- Last Stop (Map 1) evac ARRIVAL cinematic (user 2026-12-15: "when helicopter is coming in thats when the cinematic
-- should play and the ladder drops down then its players POV afterwards ... zombies start spawning just before it goes
-- into player POV"). Every player in the match watches it at once, off ReplicatedStorage.EvacHeli T0 (the call): the
-- heli itself is the REAL one (World/EvacHeli draws it from Modules/HeliPath, whose fly-in IS this flight), so its
-- rotor blur, downwash, searchlight, ladder unroll + every rotor sound stay locked to it; this module films it.
-- Server Services/EvacHeli freezes the round meanwhile (nobody hurt or targeted), plays radio LsHeli1-3 over it (the
-- radio box stays up: UI/RoundIntro is not held), and spawns the boarding horde at Config.HordeAt.
-- Shots (s from the call; assets/design/EvacCutscene/SHOTLIST.md): 1 FLYBY 0-5.1 (telephoto -> wide as it passes
-- over) | 2 SHOULDER 5.1-9.2 (a spring off the cabin roof through the turn + flare) | 3 LADDER 9.2-12.9 (low at the
-- ladder foot, the ladder unrolling down into the lens: #666's push-in, kept) | 4 HORDE 12.9-14.6 (a crane up toward
-- where the horde comes from, runners in the distance) | black dip, then the player's own view.
-- Studio: workspace DevHeli = "call" (the real call; "call 9" starts it 9 s in), DevCutHold = s holds the camera.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config.EvacHeli)
local HeliPath = require(ReplicatedStorage.Shared.Modules.HeliPath)
local EvacHeli = require(script.Parent.EvacHeli)
local C = require(script.Parent.EvacCine)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Fx = require(script.Parent.Parent.FX.Fx)
local new = require(script.Parent.Parent.UI.New)

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local rad = math.rad
local ease, span, clamp01 = C.ease, C.span, C.clamp01

local T = {
	pass = 4.0, -- the heli right over the flyby camera (Config.Keys)
	shot2 = 5.1, -- (the tail has swung round by then: the shoulder camera never whips with it)
	hover = Config.FlyTime, -- 9.2
	ladder = Config.FlyTime + Config.LadderAt, -- 9.4: the unroll (World/EvacHeli, off state LadderAt)
	shot4 = 12.9,
	out = Config.ArrivalTime - 0.4,
	stop = Config.ArrivalTime, -- 14.6
}
local EYE_OUT = 1.6 -- eye off the ladder plane (ladder space: x out from the rungs, y down the ladder, z along them)
local EYE0 = -30.3 + 4.6 -- standing on the lot (the bottom rung at -29.7, the lot 0.6 under it)
local FLYBY_EYE = Vector3.new(3, 0, 6) -- hover-local (scanned in Studio for #666: open lot, 23 off the pass)
local DUST = Color3.fromRGB(104, 98, 90)

local EvacArrival = {}
local running = false

local gui = new("ScreenGui", {
	Name = "EvacArrival",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 54,
	ScreenInsets = Enum.ScreenInsets.None,
	Enabled = false,
	Parent = player:WaitForChild("PlayerGui"),
})
local black = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 5, Parent = gui })
local bars = {}
for _, y in { 0, 1 } do
	table.insert(bars, new("Frame", {
		AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.new(1, 0, 0, 0),
		BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 3, Parent = gui,
	}))
end

local function play(T0: number, hover: CFrame)
	if running then
		return
	end
	running = true
	local folder = Instance.new("Folder")
	folder.Name = "EvacArrival"
	folder.Parent = Fx.folder
	local conns = {}
	local release: (() -> ())? = nil
	local cc, dof
	local baseSpeed = {}
	local aborted = false
	local savedLook = camera.CFrame
	local function body()

	local skip0 = C.skipList({ folder })
	local footXZ = (hover * CFrame.new(6, -22.8, -1.6)).Position
	local gY = C.groundY(footXZ, skip0)
	local pileC = Vector3.new(footXZ.X, gY, footXZ.Z)
	local flyEyeW = hover * Vector3.new(FLYBY_EYE.X, 0, FLYBY_EYE.Z)
	flyEyeW = Vector3.new(flyEyeW.X, C.groundY(flyEyeW, skip0) + 1.6, flyEyeW.Z)

	-- where the horde comes from: the nearest zombie spawn point (flat), else down the lot
	local hordeDir = hover:VectorToWorldSpace(Vector3.new(0, 0, -1))
	do
		local best = math.huge
		local level = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Level1")
		local spawns = level and level:FindFirstChild("Spawns")
		for _, s in spawns and spawns:GetChildren() or {} do
			if s:IsA("BasePart") then
				local d = Vector3.new(s.Position.X - pileC.X, 0, s.Position.Z - pileC.Z)
				if d.Magnitude > 20 and d.Magnitude < best then
					best = d.Magnitude
					hordeDir = d.Unit
				end
			end
		end
	end

	-- the runners (local copies of the real models) sprinting in from there in shot 4
	local runners = {}
	local templates = C.zombieTemplates({ "Runner", "Walker", "Feral" })
	for i = 1, 7 do
		local tpl = templates[(i - 1) % math.max(#templates, 1) + 1]
		local z = tpl and C.posable(tpl, "ArrivalRunner" .. i)
		if z then
			z.model.Parent = folder
			local a = (i - 4) * rad(9) + (math.random() - 0.5) * rad(6)
			local dir = CFrame.fromAxisAngle(Vector3.yAxis, a):VectorToWorldSpace(hordeDir)
			z.from = pileC + dir * (50 + math.random() * 16)
			z.speed = 15 + math.random() * 4
			z.phase = math.random() * 6
			z.root.CFrame = CFrame.new(0, -300, 0)
			table.insert(runners, z)
		end
	end

	-- the flyby's rotor wash on the lot: dust kicked up + out under the heli, grit thrown with it
	local washG = Instance.new("Part")
	washG.Name = "WashGround"
	washG.Size = Vector3.new(18, 0.4, 18)
	washG.Transparency = 1
	C.quiet(washG, true)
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

	-- grade + depth of field
	cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "EvacArrival"
	cc.Parent = Lighting
	dof = Instance.new("DepthOfFieldEffect")
	dof.Name = "EvacArrivalDof"
	dof.FarIntensity, dof.NearIntensity, dof.FocusDistance, dof.InFocusRadius = 0, 0, 30, 30
	dof.Parent = Lighting
	for _, e in Lighting:GetChildren() do
		if e:IsA("DepthOfFieldEffect") and e ~= dof and e.Enabled then
			e.Enabled = false
			table.insert(conns, { Disconnect = function()
				if e.Parent then
					e.Enabled = true
				end
			end } :: any)
		end
	end

	-- ---- take over (the radio box stays: its calls play over the shots)
	player:SetAttribute("CamOverride", true)
	ProximityPromptService.Enabled = false
	C.controls(false)
	release = C.holdGuis(gui, { RoundIntro = true })
	gui.Enabled = true
	black.BackgroundTransparency = 1
	for _, b in bars do
		TweenService:Create(b, TweenInfo.new(0.5), { Size = UDim2.new(1, 0, 0.1, 0) }):Play()
	end
	EvacHeli.cine = { feel = 0.3 }

	local fired = {}
	local function once(name: string, at: number, t: number, fn)
		if t >= at and not fired[name] then
			fired[name] = true
			fn()
		end
	end
	local function logBeat(name: string, tNow: number, list: { Sound? })
		local own = {}
		for _, x in list do
			table.insert(own, C.sndInfo(x))
		end
		local hs = EvacHeli.frame and EvacHeli.frame.sounds or {}
		print(("[EvacCut] arrival %-9s t=%5.2f | %s | heli far %s rotor %s turbine %s wash %s"):format(name, tNow,
			if #own > 0 then table.concat(own, " ") else "-", C.sndInfo(hs.HeliFar), C.sndInfo(hs.HeliRotor), C.sndInfo(hs.HeliTurbine), C.sndInfo(hs.HeliWash)))
	end
	local shake = 0
	local lookSm: Vector3? = nil
	local followPos: Vector3? = nil
	local lastHeli: Vector3? = nil
	local heliVel = Vector3.zero
	local lastDist = math.huge
	local heliSounds: { Sound }? = nil
	local lastT = -1
	local ladderEnd: CFrame? = nil -- the ladder shot's last camera (shot 4 starts from it)

	local function frame(dtRaw: number)
		local t = workspace:GetServerTimeNow() - T0
		local hold = if RunService:IsStudio() then workspace:GetAttribute("DevCutHold") else nil
		local camT = if type(hold) == "number" then hold else t
		local dt = if lastT >= 0 then math.clamp(t - lastT, 1 / 240, 0.1) else dtRaw
		lastT = t
		local fr = EvacHeli.frame
		local heliRoot = if fr then fr.root else HeliPath.pose(hover, t)
		heliVel = if lastHeli then heliVel:Lerp((heliRoot.Position - lastHeli) / dt, 0.3) else Vector3.zero
		lastHeli = heliRoot.Position
		local ladderCf = if fr then fr.ladder else hover * CFrame.new(6, 6.9, -1.6)
		-- the wash roar by shot (the downwash itself stays World/EvacHeli's)
		EvacHeli.cine.feel = if camT < T.shot2 then 0.3 + 0.7 * math.exp(-((camT - T.pass) / 0.5) ^ 2)
			elseif camT < T.hover then 0.55
			else 0.8
		-- doppler on the rotor loops while it flies (closing speed vs the camera)
		if fr and t < T.hover + 0.5 then
			if not heliSounds then
				heliSounds = {}
				local model = workspace:FindFirstChild("EvacHeli")
				for _, s in model and model:GetDescendants() or {} do
					if s:IsA("Sound") then
						table.insert(heliSounds, s)
					end
				end
			end
			for _, s in heliSounds :: { Sound } do
				baseSpeed[s] = baseSpeed[s] or s.PlaybackSpeed
				local toCam = (camera.CFrame.Position - heliRoot.Position)
				local vr = if toCam.Magnitude > 0.1 then heliVel:Dot(toCam.Unit) else 0
				s.PlaybackSpeed = baseSpeed[s] * math.clamp(1 + vr / 260, 0.78, 1.25)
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
		local eye, look, up = flyEyeW, heliRoot.Position, Vector3.yAxis
		local fov, roll = 70, 0
		local eyeL = ladderCf * Vector3.new(EYE_OUT, EYE0, 0)
		if camT < T.shot2 then
			-- 1 FLYBY: low + still on the lot; a long lens on the far heli opening wide as it roars over, the pan lagging
			local target = heliRoot.Position + Vector3.new(0, 4, 0) + heliVel * 0.06
			lookSm = if lookSm then lookSm:Lerp(target, math.min(dt * 7.5, 1)) else target
			look = lookSm :: Vector3
			roll = rad(6) + rad(4) * math.exp(-((camT - T.pass) / 0.4) ^ 2)
			fov = 34 + 32 * ease(span(camT, 0.5, 3.7)) -- (66: the pass is ~23 up)
			local dNow = (heliRoot.Position - flyEyeW).Magnitude
			if dNow > lastDist and lastDist < 45 and not fired.closest then
				fired.closest = true
				shake = 1
				logBeat("closest", t, { Sfx.play("CamWhoosh") })
				print(("[EvacCut] arrival closest pass %.1f studs"):format(lastDist))
			end
			lastDist = dNow
			once("pass", T.pass - 0.35, camT, function()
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
		elseif camT < T.hover then
			-- 2 SHOULDER: a spring off the right shoulder of the cabin roof, looking ahead + down over the nose
			local want = heliRoot * Vector3.new(9, 7.5, 14)
			local lookW = heliRoot * Vector3.new(-2, -13, -40)
			if not followPos then
				followPos, lookSm = want, lookW
			end
			followPos = (followPos :: Vector3):Lerp(want, math.min(dt * 9, 1))
			lookSm = (lookSm :: Vector3):Lerp(lookW, math.min(dt * 5, 1))
			eye, look = followPos :: Vector3, lookSm :: Vector3
			up = heliRoot.UpVector:Lerp(Vector3.yAxis, 0.55)
			fov = 66
			eye += Vector3.new(math.noise(t * 31, 1), math.noise(t * 31, 2), math.noise(t * 31, 3)) * 0.05
			once("shoulder", T.shot2, camT, function()
				logBeat("shoulder", t, {})
			end)
		elseif camT < T.shot4 then
			-- 3 LADDER: low at the ladder foot, easing in under the hover as the ladder unrolls down into the lens
			local u = ease(span(camT, T.hover, T.shot4))
			local startEye = eyeL + ladderCf.XVector * 4.2 - Vector3.new(0, 0.5, 0) - ladderCf.ZVector * 1.6
			local endEye = eyeL + ladderCf.XVector * 1.3 - Vector3.new(0, 0.2, 0)
			eye = C.clearEye(eyeL + ladderCf.XVector * 1.3, startEye:Lerp(endEye, u), skip0)
			local lookA = eyeL - ladderCf.XVector * 1.5 + Vector3.new(0, 2, 0) -- (~22 deg up: the heli + the drop above)
			local lookB = ladderCf * Vector3.new(-1.2, EYE0 + 2.4, 0) -- the lowest rungs landing in front of us
			look = lookA:Lerp(lookB, ease(span(camT, T.ladder + 1.6, T.shot4)))
			fov = 64 + 6 * u
			eye += Vector3.new(math.noise(t * 7, 4), math.noise(t * 7, 5), 0) * 0.04
			ladderEnd = CFrame.lookAt(eye, look)
			once("ladderShot", T.hover, camT, function()
				logBeat("ladder", t, {})
			end)
		else
			-- 4 HORDE: crane up off the ladder foot, turning to where they come from; runners in the distance
			local u = ease(span(camT, T.shot4, T.shot4 + 1.2))
			local from = ladderEnd or CFrame.lookAt(eyeL, eyeL + hordeDir)
			local craneEye = pileC - hordeDir * 5 + Vector3.new(0, 4.6, 0)
			craneEye = C.clearEye(pileC + Vector3.new(0, 1.6, 0), craneEye, skip0)
			eye = from.Position:Lerp(craneEye, u)
			local lookH = pileC + hordeDir * 32 + Vector3.new(0, 1.2, 0)
			look = (from.Position + from.LookVector * 10):Lerp(lookH, u)
			fov = 70 - 8 * u
			roll = rad(-3) * u
		end
		shake = math.max(0, shake - dt * 1.8)
		local j = shake * shake * 0.35
		local camCf = CFrame.lookAt(eye, look, up) * CFrame.Angles(0, 0, roll)
		camCf *= CFrame.Angles(math.noise(t * 24, 4) * j * 0.4, math.noise(t * 24, 5) * j * 0.4, math.noise(t * 24, 6) * j * 0.3)
		camCf *= CFrame.new(math.noise(t * 26, 1) * j, math.noise(t * 26, 2) * j, 0)
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = fov
		camera.CFrame = camCf

		-- ---- grade + DoF
		cc.Contrast, cc.Saturation, cc.TintColor, cc.Brightness = 0.12, -0.12, Color3.fromRGB(255, 246, 232), 0.02
		if camT < T.shot2 then
			dof.FarIntensity, dof.FocusDistance, dof.InFocusRadius = 0.12, math.clamp((heliRoot.Position - eye).Magnitude, 20, 400), 60
		elseif camT >= T.shot4 then
			dof.FarIntensity, dof.FocusDistance, dof.InFocusRadius = 0.3, 30, 14
		else
			dof.FarIntensity = math.max(dof.FarIntensity - dt * 0.6, 0)
		end

		-- ---- the flyby wash on the ground under the heli (by its height over the lot)
		if camT < T.shot2 + 0.6 then
			local under = Vector3.new(heliRoot.Position.X, C.groundY(heliRoot.Position, skip0), heliRoot.Position.Z)
			local h = heliRoot.Position.Y - under.Y
			local k = clamp01((26 - h) / 12) * clamp01(1 - (heliRoot.Position - flyEyeW).Magnitude / 140)
			washG.CFrame = CFrame.new(under + Vector3.new(0, 0.3, 0))
			washDust.Rate = 160 * k
			washGrit.Rate = 220 * k
		else
			washDust.Rate, washGrit.Rate = 0, 0
		end

		-- ---- the runners
		for _, z in runners do
			if camT < T.shot4 - 0.2 then
				z.root.CFrame = CFrame.new(0, -300, 0)
				continue
			end
			local d = (camT - (T.shot4 - 0.2)) * z.speed
			local to = Vector3.new(pileC.X - z.from.X, 0, pileC.Z - z.from.Z)
			local flat = z.from + to.Unit * math.min(d, to.Magnitude - 4)
			local gy = C.groundY(flat, skip0)
			local p = Vector3.new(flat.X, gy + z.lift, flat.Z)
			z.root.CFrame = CFrame.lookAt(p, p + to.Unit) * CFrame.Angles(rad(-10), 0, 0)
			C.poseRun(z, camT)
		end

		-- ---- beats
		once("horde", T.shot4 - 0.5, camT, function()
			local a = C.voice("alert", pileC + hordeDir * 45 + Vector3.new(0, 2, 0), 1.3)
			local r = Sfx.play("QuakeDraw")
			logBeat("horde", t, { a, r })
		end)
		once("horde2", T.shot4 + 0.5, camT, function()
			C.voice("alert", pileC + hordeDir * 38 + Vector3.new(6, 2, 0), 1.4, 0.92)
			C.voice("attack", pileC + hordeDir * 40 + Vector3.new(-6, 2, 0), 1.2)
		end)
		once("stinger", T.out - 0.1, camT, function()
			local s = Sfx.play("SealThud")
			shake = math.max(shake, 0.35)
			logBeat("handback", t, { s })
		end)
		-- black: a dip over the cut in (0 -> 0.12 down, up by 0.75) and over the hand-back
		local dipIn = if t < 0.12 then ease(t / 0.12) else 1 - ease(span(t, 0.12, 0.75))
		black.BackgroundTransparency = 1 - math.max(dipIn, ease(span(t, T.out, T.out + 0.25)))
	end

	local warned = false
	RunService:BindToRenderStep("EvacArrival", 2000, function(dtRaw)
		local ok, err = pcall(frame, dtRaw)
		if not ok and not warned then
			warned = true
			aborted = true
			warn("[EvacArrival] frame error, ending it: " .. tostring(err))
		end
	end)
	while not aborted and workspace:GetServerTimeNow() - T0 < T.stop and player.Parent and workspace:GetAttribute("GameState") == "Playing" do
		task.wait()
	end
	end -- body

	local ok, err = xpcall(body, debug.traceback)
	if not ok then
		warn("[EvacArrival] failed: " .. tostring(err))
	end
	RunService:UnbindFromRenderStep("EvacArrival")
	for _, c in conns do
		c:Disconnect()
	end
	if EvacHeli.cine and not EvacHeli.cine.pose then
		EvacHeli.cine = nil
	end
	for s, v in baseSpeed do
		if s.Parent then
			s.PlaybackSpeed = v
		end
	end
	folder:Destroy()
	if cc then
		cc:Destroy()
	end
	if dof then
		dof:Destroy()
	end
	-- ---- hand back: the player's own view (black covers the cut), the look they had before it
	black.BackgroundTransparency = 0
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = 70
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		camera.CameraSubject = hum
	end
	camera.CFrame = savedLook
	for _, b in bars do
		TweenService:Create(b, TweenInfo.new(0.35), { Size = UDim2.new(1, 0, 0, 0) }):Play()
	end
	if release then
		release()
	end
	player:SetAttribute("CamOverride", nil)
	C.controls(true)
	ProximityPromptService.Enabled = true
	TweenService:Create(black, TweenInfo.new(0.45), { BackgroundTransparency = 1 }):Play()
	print("[EvacCut] arrival hand back")
	task.delay(0.5, function()
		if not running then
			gui.Enabled = false
		end
	end)
	running = false
end

function EvacArrival.start()
	local state = ReplicatedStorage:WaitForChild("EvacHeli", 60) :: Folder?
	if not state or not state:GetAttribute("On") then
		return
	end
	local function check()
		local T0, hover = state:GetAttribute("T0"), state:GetAttribute("Hover")
		if type(T0) ~= "number" or typeof(hover) ~= "CFrame" or running then
			return
		end
		local t = workspace:GetServerTimeNow() - T0
		if t > Config.ArrivalTime - 1 or player:GetAttribute("InMenu") or workspace:GetAttribute("GameState") ~= "Playing" then
			return
		end
		task.spawn(play, T0, hover)
	end
	state:GetAttributeChangedSignal("T0"):Connect(function()
		task.defer(check)
	end)
	check()
end

return EvacArrival
