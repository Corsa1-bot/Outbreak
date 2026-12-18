-- Map 3 END (assets/design/Map3/PLAN.md: "the lift rises past the dead giant -> doors open on sunrise -> You survived
-- until DAWN"): server Services/Lab sets ReplicatedStorage.Lab attr RideAt (server time) when everyone is aboard; every
-- client plays this, then Match shows the results (Lab.finish waits Config.Lift.RideTime + EndCardTime).
-- Built like World/VaultEnding (its camera conventions): player attr CamOverride, prompts + controls off, every other
-- ScreenGui held (EvacCine.holdGuis), a Scriptable camera, a letterbox + grade, our own body hidden, everything local and
-- handed back at the end. FIRST CUT (TODO polish pass: the lift car model, the giant's body seen below once LabCore
-- leaves one, voiced PA, sound design; screenshot-first with the user).
-- Timeline (s): 0-1 in from black on the platform, looking back over the core | 0.6 clunk + jolt | 1-11 the rise
-- from LiftPlatform to LiftTop (eased), the view tipping down to CoreCentre (the giant below) then up | 11 the stop,
-- a jolt | 11.6-13 turn to the doors | 13-15 the doors part on a sunrise (a warm sky + sun, the grade warms) |
-- 15-16.5 a push forward into fade-to-white | 16.5 "YOU SURVIVED UNTIL DAWN" on white, held through the end card.
-- Hooks (Level1.LabHooks): LiftPlatform, LiftTop (facing = the doors' way out), CoreCentre; missing ones fall back to the
-- player's own position.
-- Studio: workspace attr DevLabRide = "play" (local only, no win) | "" stops.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Lab)
local C = require(script.Parent.EvacCine)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Fx = require(script.Parent.Parent.FX.Fx)
local new = require(script.Parent.Parent.UI.New)
local Theme = require(script.Parent.Parent.UI.Theme)

local LabEnding = {}
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local ease, span = C.ease, C.span
local EYE = 4.85
local running = false
local stopReq = false

local gui = new("ScreenGui", { Name = "LabEnding", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 50, Enabled = false, Parent = player:WaitForChild("PlayerGui") })
local bars = {}
for _, top in { true, false } do
	table.insert(bars, new("Frame", {
		AnchorPoint = Vector2.new(0, if top then 0 else 1), Position = UDim2.fromScale(0, if top then 0 else 1), Size = UDim2.new(1, 0, 0.1, 0),
		BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = gui,
	}))
end
local black = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = gui })
local white = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 250, 240), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 5, Parent = gui })
local card = new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromScale(0.9, 0.12), BackgroundTransparency = 1,
	Text = "YOU SURVIVED UNTIL", TextScaled = true, FontFace = Theme.Font, TextColor3 = Color3.fromRGB(40, 34, 30), TextTransparency = 1, ZIndex = 6, Parent = gui,
})
local dawn = new("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.6), Size = UDim2.fromScale(0.9, 0.2), BackgroundTransparency = 1,
	Text = "DAWN", TextScaled = true, FontFace = Theme.Font, TextColor3 = Color3.fromRGB(235, 120, 40), TextTransparency = 1, ZIndex = 6, Parent = gui,
})

local function hook(kind: string): BasePart?
	local level = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Level1")
	local hooks = level and level:FindFirstChild("LabHooks")
	for _, p in hooks and hooks:GetDescendants() or {} do
		if p:IsA("BasePart") and p:GetAttribute("Kind") == kind then
			return p
		end
	end
	return nil
end

-- the sunrise past the doors: a warm sky card, a sun, two door leaves that part (all local, in Fx.folder)
local function sunrise(folder: Instance, top: CFrame): (Part, Part, PointLight)
	local function part(props): Part
		props.Anchored, props.CanCollide, props.CanQuery, props.CanTouch, props.CastShadow = true, false, false, false, false
		props.Parent = folder
		return new("Part", props)
	end
	local sky = part({ Name = "Sky", Size = Vector3.new(220, 120, 1), CFrame = top * CFrame.new(0, 20, -140), Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 196, 140) })
	local sg = new("SurfaceGui", { Face = Enum.NormalId.Back, LightInfluence = 0, Brightness = 2, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 4, Parent = sky })
	local f = new("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), Parent = sg })
	new("UIGradient", {
		Rotation = 90, Parent = f,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(120, 150, 210)), ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 190, 130)),
			ColorSequenceKeypoint.new(0.62, Color3.fromRGB(255, 150, 70)), ColorSequenceKeypoint.new(1, Color3.fromRGB(70, 50, 50)),
		}),
	})
	local sun = part({ Name = "Sun", Shape = Enum.PartType.Ball, Size = Vector3.one * 14, CFrame = top * CFrame.new(10, 4, -132), Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 236, 190) })
	local light = new("PointLight", { Color = Color3.fromRGB(255, 200, 150), Brightness = 0, Range = 60, Shadows = false, Parent = part({ Name = "Glow", Transparency = 1, Size = Vector3.one, CFrame = top * CFrame.new(0, EYE, -6) }) })
	local _ = sun
	local left = part({ Name = "DoorL", Size = Vector3.new(5, 12, 0.5), CFrame = top * CFrame.new(-2.5, 6, -7), Material = Enum.Material.DiamondPlate, Color = Color3.fromRGB(70, 74, 80) })
	local right = part({ Name = "DoorR", Size = Vector3.new(5, 12, 0.5), CFrame = top * CFrame.new(2.5, 6, -7), Material = Enum.Material.DiamondPlate, Color = Color3.fromRGB(70, 74, 80) })
	return left, right, light
end

local function play()
	if running then
		return
	end
	running = true
	stopReq = false
	local folder = Instance.new("Folder")
	folder.Name = "LabEnding"
	folder.Parent = Fx.folder
	player:SetAttribute("CamOverride", true)
	ProximityPromptService.Enabled = false
	C.controls(false)
	local release = C.holdGuis(gui)
	gui.Enabled = true
	black.BackgroundTransparency, white.BackgroundTransparency, card.TextTransparency, dawn.TextTransparency = 0, 1, 1, 1
	local hidden = {}
	if player.Character then
		for _, d in player.Character:GetDescendants() do
			if d:IsA("BasePart") or d:IsA("Decal") then
				hidden[d] = d.LocalTransparencyModifier
				d.LocalTransparencyModifier = 1
			end
		end
	end
	local cc = new("ColorCorrectionEffect", { Name = "LabEndingGrade", TintColor = Color3.fromRGB(220, 230, 255), Saturation = -0.2, Contrast = 0.15, Parent = Lighting })
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local plat, topHook, centre = hook("LiftPlatform"), hook("LiftTop"), hook("CoreCentre")
	local here = if root then root.Position else camera.CFrame.Position
	local base = if plat then plat.CFrame * CFrame.new(0, -plat.Size.Y / 2, 0) else CFrame.new(here - Vector3.new(0, 3, 0))
	local top = if topHook then topHook.CFrame * CFrame.new(0, -topHook.Size.Y / 2, 0) else base * CFrame.new(0, 60, 0)
	local outward = top.LookVector * Vector3.new(1, 0, 1)
	outward = if outward.Magnitude > 0.01 then outward.Unit else Vector3.new(0, 0, -1)
	top = CFrame.lookAt(top.Position, top.Position + outward)
	local core = if centre then centre.Position else base.Position - outward * 80
	local y0, y1 = base.Position.Y + EYE, top.Position.Y + EYE
	local xz = Vector3.new(base.Position.X, 0, base.Position.Z)
	local doorL, doorR, glow = sunrise(folder, top)
	local homeL, homeR = doorL.CFrame, doorR.CFrame
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 70
	Sfx.play("MetalClank")
	local hum = Sfx.loop("ChainLift", folder)
	local t0 = os.clock()
	local T = Config.Lift.RideTime
	local clank2 = false
	while not stopReq do
		local t = os.clock() - t0
		-- fades
		black.BackgroundTransparency = ease(span(t, 0, 1))
		-- height + the jolts
		local rise = ease(span(t, 1, 11))
		local y = y0 + (y1 - y0) * rise
		local jolt = math.exp(-math.max(0, t - 0.6) * 7) * math.sin(math.max(0, t - 0.6) * 40) * 0.12 * (if t > 0.6 then 1 else 0)
			+ (if t > 11 then math.exp(-(t - 11) * 6) * math.sin((t - 11) * 38) * 0.18 else 0)
		if t > 11 and not clank2 then
			clank2 = true
			Sfx.play("MetalClank")
		end
		local eye = Vector3.new(xz.X, y + jolt, xz.Z)
		-- the look: back over the core, tipping down to the giant, then round to the doors
		local toCore = (core - eye)
		local lookCore = eye + Vector3.new(toCore.X, toCore.Y * (0.35 + 0.65 * ease(span(t, 2, 7))) * (1 - ease(span(t, 7.5, 11))), toCore.Z)
		local lookDoor = eye + outward * 20
		local turn = ease(span(t, 11.6, 13))
		local at = lookCore:Lerp(lookDoor, turn)
		local cf = CFrame.lookAt(eye, at)
		-- the doors part, the sunrise floods in, a push forward
		local open = ease(span(t, 13, 15))
		doorL.CFrame = homeL * CFrame.new(-4.6 * open, 0, 0)
		doorR.CFrame = homeR * CFrame.new(4.6 * open, 0, 0)
		glow.Brightness = 3 * open
		cc.TintColor = Color3.fromRGB(220, 230, 255):Lerp(Color3.fromRGB(255, 226, 190), open)
		cc.Brightness = 0.12 * open
		local push = ease(span(t, 15, 16.5))
		camera.CFrame = cf + outward * 4 * push * turn
		white.BackgroundTransparency = 1 - ease(span(t, 15.2, 16.5))
		card.TextTransparency = 1 - ease(span(t, 16.4, 17.2))
		dawn.TextTransparency = 1 - ease(span(t, 16.9, 17.8))
		if t >= T + Config.Lift.EndCardTime then
			break
		end
		RunService.RenderStepped:Wait()
	end
	-- hand everything back
	if hum then
		hum:Destroy()
	end
	cc:Destroy()
	folder:Destroy()
	for d, v in hidden do
		if d.Parent then
			d.LocalTransparencyModifier = v
		end
	end
	gui.Enabled = false
	release()
	C.controls(true)
	ProximityPromptService.Enabled = true
	camera.CameraType = Enum.CameraType.Custom
	local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if h then
		camera.CameraSubject = h
	end
	camera.FieldOfView = 70
	player:SetAttribute("CamOverride", nil)
	running = false
end

function LabEnding.start()
	workspace:GetAttributeChangedSignal("DevLabRide"):Connect(function()
		local v = workspace:GetAttribute("DevLabRide")
		if type(v) == "string" and v ~= "" then
			task.spawn(play)
		else
			stopReq = true
		end
	end)
	local s = ReplicatedStorage:WaitForChild("Lab", 30)
	if not s or not s:GetAttribute("On") then
		return
	end
	s:GetAttributeChangedSignal("RideAt"):Connect(function()
		local at = s:GetAttribute("RideAt")
		if type(at) ~= "number" then
			return
		end
		task.wait(math.max(0, at - workspace:GetServerTimeNow()))
		if not player:GetAttribute("InMenu") then
			play()
		end
	end)
end

return LabEnding
