-- Spawn fly-in (user 2026-12-02: "camera going into body -> keep this but make it more dramatic like from further out
-- going in, more intense VFX + streaks as it enters the player's body"). When the menu closes into a match the camera
-- opens on a high, wide shot of the area round you (picked by raycasts so it never starts inside a wall or above a
-- roof), holds while the fade clears, then dives along a curve into your head with eased acceleration: FOV opening
-- up, speed streaks rushing out from the centre, a tightening vignette, a little blur and shake. On entry: a white flash,
-- a shock ring, a brightness punch, an FOV punch back in, a camera jolt and a whoosh + thud, and you have control.
-- ~2.45 s in all. Click / Space / gamepad A skips to the last beat of the dive.
-- Owns the camera through the CamOverride attr (HUD, viewmodel and FirstPerson stand aside, like the death screen).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")

local Settings = require(script.Parent.Parent.Settings)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local FirstPerson = require(script.Parent.FirstPerson)

local player = Players.LocalPlayer

local HOLD = 0.5 -- the wide shot while the menu's fade clears
local DIVE = 1.5
local AFTER = 0.45 -- flash / ring / FOV punch, already in control
local SKIP_TO = HOLD + DIVE - 0.16
local WANT_DIST = 72
local MIN_DIST = 14
local LINES = 64

local SpawnCam = { running = false, handedAt = nil :: number? } -- handedAt = os.clock() of the last hand-back

-- overlay -------------------------------------------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "SpawnCam"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 45 -- under the menu fade (50), over the HUD
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local rng = Random.new()

-- streaks: thin lines rushing out from the middle
local streaks = {}
for i = 1, LINES do
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0, 0.5)
	f.BorderSizePixel = 0
	f.BackgroundColor3 = if i % 5 == 0 then Color3.fromRGB(255, 214, 160) else Color3.fromRGB(236, 242, 250)
	f.BackgroundTransparency = 1
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.55, 0.3), NumberSequenceKeypoint.new(1, 0) })
	g.Parent = f
	f.Parent = gui
	streaks[i] = { f = f, angle = (i / LINES) * math.pi * 2 + rng:NextNumber(-0.05, 0.05), phase = rng:NextNumber(),
		speed = rng:NextNumber(1.4, 2.4), width = rng:NextNumber(1.5, 4), gate = rng:NextNumber() }
end

-- vignette: stacked round holes (a huge stroke round a circle darkens everything outside it); each layer a bit bigger
-- and fainter, so the edge is soft
local rings = {}
for i = 1, 6 do
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = f
	local s = Instance.new("UIStroke")
	s.Color = Color3.fromRGB(4, 4, 8)
	s.Thickness = 2500
	s.Transparency = 1
	s.Parent = f
	f.Parent = gui
	rings[i] = { f = f, s = s }
end

-- shock ring on entry
local shock = Instance.new("Frame")
shock.AnchorPoint = Vector2.new(0.5, 0.5)
shock.Position = UDim2.fromScale(0.5, 0.5)
shock.BackgroundTransparency = 1
shock.BorderSizePixel = 0
local shockCorner = Instance.new("UICorner")
shockCorner.CornerRadius = UDim.new(1, 0)
shockCorner.Parent = shock
local shockStroke = Instance.new("UIStroke")
shockStroke.Color = Color3.fromRGB(255, 236, 205)
shockStroke.Transparency = 1
shockStroke.Parent = shock
shock.Parent = gui

local flash = Instance.new("Frame")
flash.Size = UDim2.fromScale(1, 1)
flash.BorderSizePixel = 0
flash.BackgroundColor3 = Color3.fromRGB(255, 246, 232)
flash.BackgroundTransparency = 1
flash.ZIndex = 5
flash.Parent = gui

-- path ----------------------------------------------------------------------------------------------------------------
local function rayParams(char)
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	p.FilterDescendantsInstances = { char, workspace.CurrentCamera }
	p.RespectCanCollide = false -- see-through-nothing: lattice ceilings and props count
	return p
end

-- how far you can see from `from` along `dir` (unit), skipping see-through triggers (indoors that can be a low run down the room)
local function clearDist(from: Vector3, dir: Vector3, len: number, params: RaycastParams): number
	-- (always recast from `from`: a ray started at a skipped part's surface can begin inside a roof mesh and miss it,
	-- which flew the Last Stop dive through the shop roof)
	local skip = table.clone(params.FilterDescendantsInstances)
	for _ = 1, 10 do
		local hit = workspace:Raycast(from, dir * len, params)
		if not hit then
			return len
		end
		local part = hit.Instance
		-- invisible colliders stand in for mesh walls with no collision (Last Stop's Colliders.WallNNN), and the
		-- ceiling caps sit under real ceilings: only see-through triggers don't block
		if part:IsA("BasePart") and (part.Transparency < 0.95 or part.CanCollide) then
			return (hit.Position - from).Magnitude
		end
		table.insert(skip, part)
		params.FilterDescendantsInstances = skip
	end
	return 0
end

-- the widest clear view of you: high behind, swung a bit to the side
local function pickStart(head: Vector3, fwd: Vector3, char: Model)
	local best, bestScore, bestDist = nil, -1, 0
	local back = -fwd
	for _, yaw in { 25, -25, 50, -50, 0, 90, -90, 140, -140 } do
		for _, elev in { 34, 26, 46, 18, 60, 10, 4 } do
			local flat = CFrame.fromAxisAngle(Vector3.yAxis, math.rad(yaw)) * back
			local dir = (flat * math.cos(math.rad(elev)) + Vector3.yAxis * math.sin(math.rad(elev))).Unit
			local d = clearDist(head, dir, WANT_DIST, rayParams(char))
			local score = d * (1 - math.abs(yaw) / 400) * (1 - math.abs(elev - 32) / 120)
			if score > bestScore then
				best, bestScore, bestDist = dir, score, d
			end
		end
	end
	return head + best * math.max(bestDist - 2.5, 3), bestDist
end

local function bezier(a, b, c, d, t)
	local u = 1 - t
	return a * (u * u * u) + b * (3 * u * u * t) + c * (3 * u * t * t) + d * (t * t * t)
end

local function smooth(e0, e1, x)
	local t = math.clamp((x - e0) / (e1 - e0), 0, 1)
	return t * t * (3 - 2 * t)
end

-- eased acceleration: a slow push that builds to a rush (continuous speed from the hold's drift)
local function ease(u)
	return 0.1 * u + 0.9 * u ^ 3.2
end

-- run -----------------------------------------------------------------------------------------------------------------
local blur, cc
local function effects(on)
	if on then
		blur = blur or Instance.new("BlurEffect")
		blur.Name, blur.Size, blur.Parent = "SpawnCamBlur", 0, Lighting
		cc = cc or Instance.new("ColorCorrectionEffect")
		cc.Name, cc.Brightness, cc.Contrast, cc.Saturation, cc.Parent = "SpawnCamCC", 0, 0, 0, Lighting
	else
		if blur then
			blur.Parent = nil
		end
		if cc then
			cc.Parent = nil
		end
	end
end

local function drawStreaks(amount, dt)
	local size = gui.AbsoluteSize
	local half = size / 2
	local reach = half.Magnitude
	for _, l in streaks do
		l.phase = (l.phase + dt * l.speed * (0.5 + 2.2 * amount)) % 1
		if amount < 0.02 or l.gate > 0.15 + 0.85 * amount then
			l.f.BackgroundTransparency = 1
			continue
		end
		local r0 = reach * (0.18 + 0.7 * l.phase)
		local len = reach * (0.08 + 0.42 * amount) * (0.4 + l.phase)
		local dir = Vector2.new(math.cos(l.angle), math.sin(l.angle))
		local p = half + dir * r0
		l.f.Position = UDim2.fromOffset(p.X, p.Y)
		l.f.Size = UDim2.fromOffset(len, l.width * (0.7 + amount))
		l.f.Rotation = math.deg(l.angle)
		l.f.BackgroundTransparency = 1 - math.min(0.9, 0.95 * amount * math.sin(l.phase * math.pi))
	end
end

-- radius as a share of the screen's half-diagonal (1.4 = off screen), strength 0..1
local function drawVignette(radius, strength)
	local half = (gui.AbsoluteSize / 2).Magnitude
	for i, r in rings do
		local d = 2 * half * radius * (1 + (i - 1) * 0.11)
		r.f.Size = UDim2.fromOffset(d, d)
		r.s.Transparency = 1 - strength * 0.3
	end
end

local function drawShock(k) -- 0..1 through the ring's life, nil = hidden
	if not k then
		shockStroke.Transparency = 1
		return
	end
	local h = gui.AbsoluteSize.Y
	local d = h * (0.1 + 1.6 * (1 - (1 - k) ^ 3))
	shock.Size = UDim2.fromOffset(d, d)
	shockStroke.Thickness = 3 + 22 * (1 - k)
	shockStroke.Transparency = 0.15 + 0.85 * k
end

function SpawnCam.play()
	if SpawnCam.running or player:GetAttribute("CamOverride") then
		return
	end
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (head and root and hum) then
		return
	end
	SpawnCam.running = true
	player:SetAttribute("CamOverride", true)
	-- no moving while the camera flies in (user 2026-12-03): the controls are off and the body is held in place
	-- until the hand-back
	local controls
	-- (FindFirstChild: our place has no PlayerModule, and a WaitForChild(.., 2) here held the whole fly-in back 2 s;
	-- the anchored root keeps you in place either way)
	local scripts = player:FindFirstChild("PlayerScripts")
	local module = scripts and scripts:FindFirstChild("PlayerModule")
	if module then
		pcall(function()
			controls = require(module):GetControls()
		end)
	end
	if controls then
		controls:Disable()
	end
	local wasAnchored = root.Anchored
	root.Anchored = true
	local frozen = true
	local function release()
		if not frozen then
			return
		end
		frozen = false
		if root.Parent then
			root.Anchored = wasAnchored
		end
		if controls then
			controls:Enable()
		end
	end

	local look = root.CFrame.LookVector
	local fwd = Vector3.new(look.X, 0, look.Z)
	fwd = if fwd.Magnitude > 0.01 then fwd.Unit else Vector3.zAxis
	local eye = head.Position + Vector3.new(0, 0.2, 0)
	local p0, dist = pickStart(eye, fwd, char)
	-- the last stretch comes in from just behind and above the head, along where you face
	local inDist = math.min(9, clearDist(eye, (-fwd + Vector3.yAxis * 0.3).Unit, 9, rayParams(char)) - 0.5)
	local p2 = eye + (-fwd + Vector3.yAxis * 0.3).Unit * math.max(inDist, 1)
	if dist < MIN_DIST then
		p2 = eye + (p0 - eye) * 0.25
	end
	local p1 = p0:Lerp(p2, 0.45) + Vector3.yAxis * 2
	local p3 = eye
	-- the curve must stay clear too (Last Stop spawns you indoors: the way in is a window or door); else fly the
	-- straight clear line
	local last = p0
	for i = 1, 24 do
		local q = bezier(p0, p1, p2, p3, i / 24)
		local step = q - last
		if step.Magnitude > 0.05 and (clearDist(last, step.Unit, step.Magnitude, rayParams(char)) < step.Magnitude - 0.05
			or clearDist(q, -step.Unit, step.Magnitude, rayParams(char)) < step.Magnitude - 0.05) then
			p1, p2 = p0:Lerp(eye, 0.4), p0:Lerp(eye, 0.85)
			break
		end
		last = q
	end
	local parts = {}
	for _, d in char:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			table.insert(parts, d)
		end
	end
	local function bodyFade(v)
		for _, d in parts do
			d.LocalTransparencyModifier = v
		end
	end
	local baseFov = Settings.get("Fov")
	local shake = Settings.get("Shake")

	local camera = workspace.CurrentCamera
	-- the camera stays Custom underneath, so its first-person zoom settles during the flight and nothing jumps or
	-- zooms on hand-back; we draw over it after the camera module every frame
	camera.CameraType = Enum.CameraType.Custom
	camera.CameraSubject = hum
	effects(true)
	gui.Enabled = true
	flash.BackgroundTransparency = 1

	local t0 = os.clock()
	local handed = false
	local function skipNow()
		if os.clock() - t0 < SKIP_TO then
			t0 = os.clock() - SKIP_TO
		end
	end
	local skip = UserInputService.InputBegan:Connect(function(input)
		local k = input.KeyCode
		if input.UserInputType == Enum.UserInputType.MouseButton1 or k == Enum.KeyCode.Space or k == Enum.KeyCode.ButtonA then
			skipNow()
		end
	end)
	-- Studio test hook (key injection doesn't reach a running game): set the DevSkipCam attr on the player
	local devSkip = RunService:IsStudio() and player:GetAttributeChangedSignal("DevSkipCam"):Connect(skipNow)

	local function handBack()
		handed = true
		release()
		SpawnCam.handedAt = os.clock()
		skip:Disconnect()
		if devSkip then
			devSkip:Disconnect()
		end
		camera.CFrame = CFrame.lookAt(p3, p3 + fwd)
		camera.FieldOfView = baseFov
		bodyFade(1) -- first person: the camera module's own fade already counts you as hidden
		if hum.Parent then
			camera.CameraSubject = hum
		end
		player:SetAttribute("CamOverride", nil)
		gui.DisplayOrder = 7 -- over the HUD's (6) for the flash
		-- entry: flash, shock, thud, jolt
		flash.BackgroundTransparency = 0.05
		FirstPerson.kick(-5, 0, 4)
		local boom = Sfx.play("BossBoom")
		if boom then
			boom.Volume *= 0.45
			boom.PlaybackSpeed *= 1.25
		end
		local thud = Sfx.play("HeavyImpact")
		if thud then
			thud.Volume *= 1.6
		end
	end

	local whooshed, rushed = false, false
	RunService:BindToRenderStep("SpawnCam", Enum.RenderPriority.Camera.Value + 25, function(dt)
		local t = os.clock() - t0
		if not char.Parent or hum.Health <= 0 then
			t = HOLD + DIVE + AFTER -- died or reset: end it
			if not handed then
				handed = true
				release()
				skip:Disconnect()
				if devSkip then
					devSkip:Disconnect()
				end
				player:SetAttribute("CamOverride", nil)
			end
		end
		if t < HOLD + DIVE then
			-- flight
			-- land exactly where the first-person camera sits (it runs underneath; the eye is below the head's middle on
			-- our small model), so the hand-back doesn't step
			local live = camera.CFrame.Position
			if (live - eye).Magnitude < 2 then
				p3 = p3:Lerp(live, 0.35)
			end
			local u = math.clamp((t - HOLD) / DIVE, 0, 1)
			local s = if t < HOLD then 0.03 * (t / HOLD) else 0.03 + 0.97 * ease(u)
			local pos = bezier(p0, p1, p2, p3, s)
			local speed = if t < HOLD then 0 else (0.1 + 2.88 * u ^ 2.2) -- d(ease)/du, 0..~3
			local rush = math.clamp(speed / 3, 0, 1)
			-- look at you, turning to look where you face over the last stretch
			local aim = eye:Lerp(eye + fwd * 60, smooth(0.5, 0.97, u))
			local cf = CFrame.lookAt(pos, aim)
			-- a twist through the dive and a shake that builds with speed
			local roll = math.sin(u * math.pi) * math.rad(9) * (1 - smooth(0.85, 1, u))
			local n = t * 31
			local jit = rush * rush * 0.012 * shake
			cf *= CFrame.Angles(math.noise(n, 0.3) * jit, math.noise(n, 7.1) * jit, roll + math.noise(n, 3.7) * jit * 0.6)
			camera.CFrame = cf
			-- the body shows until the camera is about to enter the head (the module hides it; we draw over that)
			bodyFade(math.clamp((2.4 - (pos - eye).Magnitude) / 1.4, 0, 1))
			camera.FieldOfView = 56 + (104 - 56) * smooth(0.15, 0.95, u) * (1 - smooth(0.97, 1, u) * 0.2)
			drawStreaks(rush, dt)
			drawVignette(1.45 - 0.8 * smooth(0.1, 1, u), smooth(0, 0.6, u))
			blur.Size = 9 * smooth(0.55, 1, u) * (if Settings.get("MotionBlur") then 1 else 0.5)
			cc.Contrast = 0.15 * smooth(0.3, 1, u)
			cc.Saturation = -0.15 * smooth(0.3, 1, u)
			if not whooshed and t >= HOLD then
				whooshed = true
				local w = Sfx.play("CamWhoosh")
				if w then
					w.PlaybackSpeed *= 0.7
					w.Volume *= 1.4
				end
			end
			if not rushed and t >= HOLD + DIVE - 0.16 then -- (its pass-by peaks ~0.08 s in: lands on the entry)
				rushed = true
				Sfx.play("DashRush")
			end
			return
		end
		if not handed then
			handBack()
		end
		-- after: in control; the flash, ring and punches fade out on top of the normal first-person camera
		local a = math.clamp((t - HOLD - DIVE) / AFTER, 0, 1)
		if a >= 1 then
			RunService:UnbindFromRenderStep("SpawnCam")
			gui.Enabled = false
			gui.DisplayOrder = 45
			effects(false)
			drawShock(nil)
			SpawnCam.running = false
			return
		end
		flash.BackgroundTransparency = 0.05 + 0.95 * smooth(0, 0.7, a)
		drawShock(math.min(a / 0.8, 1))
		drawStreaks(math.max(0, 1 - a * 3), dt)
		drawVignette(0.65 + 0.8 * smooth(0, 0.8, a), 1 - smooth(0, 0.8, a))
		blur.Size = 9 * (1 - smooth(0, 0.5, a))
		cc.Brightness = 0.35 * (1 - smooth(0, 0.6, a))
		cc.Contrast = 0.25 * (1 - smooth(0, 0.8, a))
		cc.Saturation = -0.15 * (1 - a)
		-- FOV punch: snaps in tight and springs back out (on top of FirstPerson's FOV for this frame)
		camera.FieldOfView += -16 * (1 - a) ^ 2 * math.cos(a * 7) * shake
	end)
end

function SpawnCam.start()
	local wasInMenu = player:GetAttribute("InMenu") == true
	player:GetAttributeChangedSignal("InMenu"):Connect(function()
		local now = player:GetAttribute("InMenu") == true
		local was = wasInMenu
		wasInMenu = now
		if was and not now and workspace:GetAttribute("GameState") ~= "Lobby" then
			-- the server spawned you just before the menu closed; give the character a moment if it's late
			local deadline = os.clock() + 2
			while not (player.Character and player.Character:FindFirstChild("Head")) and os.clock() < deadline do
				task.wait()
			end
			if player:GetAttribute("InMenu") ~= true then
				SpawnCam.play()
			end
		end
	end)
end

return SpawnCam
