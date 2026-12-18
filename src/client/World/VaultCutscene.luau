-- Map 2 ending: the Warden's Key opens the vault door at the back of Sub-Level B (PDF page 4 "DEATH: ... a short cutscene
-- shows it grinding open and Map 3 loads"; Map 3 isn't built, so a TO BE CONTINUED / MAP 3 card, then the server's win
-- results). Server Services/WardenKey sets ReplicatedStorage.WardenKey attr CutAt (server time); every client in the
-- match plays it from there (a late joiner more than 3 s late skips it). Player attr VaultCutSkip (seen it before,
-- saved flag) = SPACE / tap skips to the card.
-- Timeline (s): 0-3.0 wide on the door under the red alarm, the whole key flies in and slides into the hub (clank);
--   3.0-5.2 close: the key turns, the wheel spins, the 12 locking bolts draw back one by one (ratchets);
--   5.2-9.0 wide: the door unseats (steam ring + air burst), grinds open on its hinge (dust off the top), white light
--   floods out of the vault and the room's red alarm turns to white; a slam at the stop;
--   9.0-10.0 push into the light, fade to white; then the walk into Map 3 (World/VaultEnding, Config/WardenKey
--   WalkInTime; not when skipped), then the end card (EndCardTime).
-- The door: the map's VaultDoor model (colour-split meshes) has its steel pieces hidden locally and a Part-built copy
-- (disc, brass ring, bolts, wheel, hinge) drawn in their place, so its pieces can move; the concrete surround stays.
-- Everything is restored when the state's CutAt clears (new match / DevKey reset).
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config.WardenKey)
local KeyParts = require(ReplicatedStorage.Shared.Modules.KeyParts)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Fx = require(script.Parent.Parent.FX.Fx)
local Theme = require(script.Parent.Parent.UI.Theme)
local new = require(script.Parent.Parent.UI.New)
local fit = require(script.Parent.Parent.UI.Scale)
local W = require(script.Parent.Parent.UI.Widgets)
local VaultEnding = require(script.Parent.VaultEnding)

local player = Players.LocalPlayer
local GLOW = KeyParts.GLOW
local ALARM = Color3.fromRGB(255, 42, 30)
local WHITE = Color3.fromRGB(255, 250, 240)
local R = 10 -- the door disc's radius (maps/Blackwell bw_props_b.vault_door)
local KEY_SCALE = 2.2
local T_END = 10

local VaultCutscene = {}
local running = false
local opened = false -- the door copy is up (stays open after the cutscene until a reset)
local skipTo = nil :: number?
local copy: Model?
local hidden = {} -- [part] = its Transparency
local lights = {} -- [Light] = { Color, Brightness }
local cc: ColorCorrectionEffect?

-- ---------------------------------------------------------------- end card

local gui = new("ScreenGui", {
	Name = "VaultCutscene",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 55,
	ScreenInsets = Enum.ScreenInsets.None,
	Enabled = false,
	Parent = player:WaitForChild("PlayerGui"),
})
local flash = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Parent = gui })
local bars = {}
for _, y in { 0, 1 } do -- letterbox
	table.insert(bars, new("Frame", {
		AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.new(1, 0, 0, 0),
		BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, Parent = gui,
	}))
end
local page = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1920, 1080), BackgroundTransparency = 1, Parent = gui })
fit(page)
local cardTop = W.text({ Text = "THE WARDEN'S KEY OPENED THE VAULT", TextSize = 28, TextColor3 = Theme.Khaki, Position = UDim2.fromOffset(0, 380), Size = UDim2.fromOffset(1920, 36), TextTransparency = 1, Parent = page })
local cardMain = W.text({ Text = "TO BE CONTINUED", TextSize = 100, Position = UDim2.fromOffset(0, 430), Size = UDim2.fromOffset(1920, 120), TextTransparency = 1, Parent = page })
local cardScale = new("UIScale", { Scale = 1.3, Parent = cardMain })
local cardSub = W.text({ Text = "MAP 3", TextSize = 56, TextColor3 = GLOW, Position = UDim2.fromOffset(0, 560), Size = UDim2.fromOffset(1920, 70), TextTransparency = 1, Parent = page })
local cardRule = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(960, 548), Size = UDim2.fromOffset(0, 3), BackgroundColor3 = GLOW, BorderSizePixel = 0, Parent = page })
local skipHint = W.text({
	Text = "SPACE  SKIP", TextSize = 22, FontFace = Theme.Body, TextColor3 = Theme.Dim, TextXAlignment = Enum.TextXAlignment.Right,
	Position = UDim2.fromOffset(1520, 1000), Size = UDim2.fromOffset(340, 30), Visible = false, Parent = page,
})

local function card(show: boolean)
	local ti = TweenInfo.new(if show then 1.1 else 0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for _, t in { cardTop, cardMain, cardSub } do
		TweenService:Create(t, ti, { TextTransparency = if show then 0 else 1 }):Play()
	end
	TweenService:Create(cardRule, ti, { Size = UDim2.fromOffset(if show then 520 else 0, 3) }):Play()
	if show then
		cardScale.Scale = 1.3
		TweenService:Create(cardScale, TweenInfo.new(3.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end

-- ---------------------------------------------------------------- the door copy

local function findDoor(): Model?
	local level = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Level1")
	local m = level and level.Structure:FindFirstChild("VaultDoor", true)
	return if m and m:IsA("Model") then m else nil
end

local function part(m: Model, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?, cyl: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = if cyl then Enum.PartType.Cylinder else Enum.PartType.Block
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.Metal
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = m
	return p
end

local ZAX = CFrame.Angles(0, math.pi / 2, 0) -- cylinder axis onto Z

-- the copy, in the door's centre frame D (front = -Z); groups: Disc (swings), Wheel (spins, swings), Bolts (slide in,
-- swing), Fixed (hinge block, the light behind). Each moving part keeps its rest offset from D.
local rig = nil :: any

local function buildCopy(door: Model)
	local F = door:GetPivot()
	local D = F * CFrame.new(0, R + 1, 0)
	local cols = {}
	for _, p in door:GetChildren() do
		if p:IsA("BasePart") then
			cols[p.Name:match("_(C%d)$") or p.Name] = p
		end
	end
	local function col(k: string, fallback: Color3): Color3
		return cols[k] and cols[k].Color or fallback
	end
	local steel, steel2, ring, bolt, wheel = col("C0", Color3.fromRGB(105, 113, 120)), col("C4", Color3.fromRGB(112, 120, 128)),
		col("C2", Color3.fromRGB(134, 142, 149)), col("C7", Color3.fromRGB(154, 162, 170)), col("C6", Color3.fromRGB(123, 131, 139))
	local brass, brass2 = col("C5", Color3.fromRGB(138, 110, 56)), col("C3", Color3.fromRGB(104, 87, 53))
	local m = Instance.new("Model")
	m.Name = "VaultDoorCopy"
	local disc, wheelParts, bolts = {}, {}, {}
	local function add(list, p: BasePart)
		table.insert(list, { part = p, rest = D:ToObjectSpace(p.CFrame) })
	end
	-- the light beyond the door: black at rest, white once it opens (+ a spot shining out into the arena)
	local glow = part(m, "Beyond", Vector3.new(0.2, 2 * R + 3.4, 2 * R + 3.4), D * CFrame.new(0, 0, -0.25) * ZAX, Color3.new(0, 0, 0), Enum.Material.SmoothPlastic, true)
	local spot = Instance.new("SpotLight")
	spot.Face = Enum.NormalId.Right -- the cylinder's +X = -Z after the turn = out into the room
	spot.Angle, spot.Range, spot.Brightness, spot.Color, spot.Shadows = 100, 60, 0, WHITE, true
	spot.Parent = glow
	-- the frame: the map's steel steps aside with the door, and the concrete surround's hole (r R + 1.4) is wider than the
	-- disc, so a fixed steel jamb fills r R..R + 1.5 (user 2026-12-18: "gaps on side of vault": the antechamber's light
	-- showed through round the disc during the hold-out)
	for k = 0, 35 do
		local a = k * math.pi * 2 / 36
		local w = 2 * math.pi * (R + 0.75) / 36 + 0.12
		part(m, "Jamb", Vector3.new(1.5, w, 2.6), D * CFrame.Angles(0, 0, a) * CFrame.new(R + 0.75, 0, -1.3), steel2)
	end
	-- the disc: a stepped steel slab, a brass locking ring, a front plate
	add(disc, part(m, "Disc", Vector3.new(1.6, 2 * R, 2 * R), D * CFrame.new(0, 0, -1.4) * ZAX, steel, nil, true))
	add(disc, part(m, "Disc2", Vector3.new(0.8, 2 * R - 1.2, 2 * R - 1.2), D * CFrame.new(0, 0, -2.6) * ZAX, steel2, nil, true))
	add(disc, part(m, "Face", Vector3.new(0.5, 2 * R - 4, 2 * R - 4), D * CFrame.new(0, 0, -3.15) * ZAX, ring, nil, true))
	for k = 0, 23 do
		local a = k * math.pi * 2 / 24
		add(disc, part(m, "Ring", Vector3.new(2.5, 0.7, 0.7), D * CFrame.Angles(0, 0, a) * CFrame.new(R - 1, 0, -3.05) * CFrame.Angles(0, 0, math.pi / 2), brass))
	end
	add(disc, part(m, "Hub", Vector3.new(1.4, 1.6, 1.6), D * CFrame.new(0, 0, -3.3) * ZAX, brass, nil, true))
	add(disc, part(m, "Keyhole", Vector3.new(0.3, 0.9, 0.08), D * CFrame.new(0, 0, -4.04), Color3.new(0, 0, 0), Enum.Material.SmoothPlastic))
	-- 12 locking bolts reaching out into the frame (they draw back toward the centre)
	for k = 0, 11 do
		local a = k * math.pi * 2 / 12
		local b = part(m, "Bolt", Vector3.new(2.2, 0.9, 0.9), D * CFrame.Angles(0, 0, a) * CFrame.new(R + 0.2, 0, -1.6), bolt, nil, true)
		table.insert(bolts, { part = b, rest = D:ToObjectSpace(b.CFrame), dir = Vector3.new(math.cos(a), math.sin(a), 0) })
	end
	-- the wheel: a rim of 18 segments, 6 spokes, the hub boss (spins about the door axis)
	for k = 0, 17 do
		local a = k * math.pi * 2 / 18
		add(wheelParts, part(m, "Rim", Vector3.new(0.95, 0.6, 0.6), D * CFrame.Angles(0, 0, a) * CFrame.new(2.6, 0, -3.8) * CFrame.Angles(0, 0, math.pi / 2), wheel))
	end
	for k = 0, 5 do
		local a = k * math.pi / 3
		add(wheelParts, part(m, "Spoke", Vector3.new(2.6, 0.38, 0.38), D * CFrame.Angles(0, 0, a) * CFrame.new(1.3, 0, -3.7), wheel, nil, true))
	end
	add(wheelParts, part(m, "Boss", Vector3.new(0.3, 2.1, 2.1), D * CFrame.new(0, 0, -3.72) * ZAX, brass2, nil, true)) -- (a collar round the hub: never on the hub's front plane)
	part(m, "Hinge", Vector3.new(2.6, 6, 2.4), D * CFrame.new(R + 0.8, 0, -1.4), steel2)
	for _, y in { -2, 2 } do
		part(m, "HingePin", Vector3.new(0.5, 1.4, 0.5), D * CFrame.new(R + 0.8, y, -2.8), brass)
	end
	-- the steam ring round the rim + the dust off the top
	local steam = {}
	for k = 0, 15 do
		local a = k * math.pi * 2 / 16
		local at = Instance.new("Attachment")
		at.CFrame = glow.CFrame:ToObjectSpace(D * CFrame.Angles(0, 0, a) * CFrame.new(R + 0.1, 0, -1.2) * CFrame.Angles(0, 0, -math.pi / 2))
		at.Parent = glow
		local e = Fx.emitter({
			Color = ColorSequence.new(Color3.fromRGB(220, 222, 226)),
			LightEmission = 0.15, LightInfluence = 0.6,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 5) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) }),
			Lifetime = NumberRange.new(1.4, 2.4), Speed = NumberRange.new(6, 11), SpreadAngle = Vector2.new(25, 25),
			Drag = 2.5, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40), Rate = 0,
		})
		e.Parent = at
		table.insert(steam, e)
	end
	local dustAt = Instance.new("Attachment")
	dustAt.CFrame = glow.CFrame:ToObjectSpace(D * CFrame.new(0, R + 2.4, -2.5))
	dustAt.Parent = glow
	local dust = Fx.emitter({
		Color = ColorSequence.new(Color3.fromRGB(120, 112, 100)),
		LightInfluence = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 2.4) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(1.8, 2.8), Speed = NumberRange.new(0.5, 2), Acceleration = Vector3.new(0, -9, 0),
		SpreadAngle = Vector2.new(70, 20), Rate = 0, EmissionDirection = Enum.NormalId.Bottom,
	})
	dust.Parent = dustAt
	-- the key itself, waiting out of shot
	local key = KeyParts.key({ Blade = true, Seal = true, Chip = true, Core = true }, KEY_SCALE)
	key.Parent = m
	m.Parent = Fx.folder
	copy = m
	rig = { D = D, disc = disc, wheel = wheelParts, bolts = bolts, glow = glow, spot = spot, steam = steam, dust = dust, key = key }
	-- the map's own steel pieces step aside (the concrete surround stays)
	for _, p in door:GetDescendants() do
		if p:IsA("BasePart") and p.Material ~= Enum.Material.Concrete then
			hidden[p] = p.Transparency
			p.Transparency = 1
		end
	end
end

-- door pose: unseat (0-1, out along -Z), swing (0-1 of the full turn), spin (wheel radians), bolts (0-1 drawn back)
local SWING = math.rad(-102)
local HINGE = Vector3.new(R + 0.4, 0, -0.6)
local function pose(unseat: number, swing: number, spin: number, boltsIn: number)
	local D = rig.D
	local hingeCf = CFrame.new(HINGE) * CFrame.Angles(0, SWING * swing, 0) * CFrame.new(-HINGE) * CFrame.new(0, 0, -0.6 * unseat)
	for _, e in rig.disc do
		e.part.CFrame = D * hingeCf * e.rest
	end
	local spinCf = CFrame.Angles(0, 0, spin)
	for _, e in rig.wheel do
		e.part.CFrame = D * hingeCf * spinCf * e.rest
	end
	for _, e in rig.bolts do
		e.part.CFrame = D * hingeCf * CFrame.new(-e.dir * 1.3 * boltsIn) * e.rest
	end
	return hingeCf
end

local function grabLights(centre: Vector3)
	local level = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Level1")
	for _, l in level and level:GetDescendants() or {} do
		if l:IsA("Light") and l.Enabled then
			local host = l.Parent
			local pos = if host and host:IsA("Attachment") then host.WorldPosition elseif host and host:IsA("BasePart") then host.Position else nil
			if pos and (pos - centre).Magnitude < 80 then
				lights[l] = { l.Color, l.Brightness }
			end
		end
	end
end

local function restore()
	for p, t in hidden do
		if p.Parent then
			p.Transparency = t
		end
	end
	table.clear(hidden)
	for l, v in lights do
		if l.Parent then
			l.Color, l.Brightness = v[1], v[2]
		end
	end
	table.clear(lights)
	if copy then
		copy:Destroy()
		copy = nil
	end
	if cc then
		cc:Destroy()
		cc = nil
	end
	rig = nil
	opened = false
end

-- ---------------------------------------------------------------- the run

local function ease(a: number): number
	a = math.clamp(a, 0, 1)
	return a * a * (3 - 2 * a)
end
local function span(t: number, a: number, b: number): number
	return math.clamp((t - a) / (b - a), 0, 1)
end

local function play(startAt: number)
	if running then
		return
	end
	local door = findDoor()
	if not door then
		warn("[VaultCutscene] no VaultDoor in the map")
		return
	end
	running = true
	restore()
	buildCopy(door)
	opened = true
	local D = rig.D
	local centre = D.Position
	grabLights(centre)
	cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "VaultCut"
	cc.Parent = Lighting
	player:SetAttribute("CamOverride", true)
	ProximityPromptService.Enabled = false
	gui.Enabled = true
	flash.BackgroundTransparency = 1
	for _, b in bars do
		TweenService:Create(b, TweenInfo.new(0.6), { Size = UDim2.new(1, 0, 0.09, 0) }):Play()
	end
	skipTo = nil
	local canSkip = player:GetAttribute("VaultCutSkip") == true
	skipHint.Visible = canSkip
	local skipConn = UserInputService.InputBegan:Connect(function(input)
		if canSkip and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA or input.UserInputType == Enum.UserInputType.Touch) then
			skipTo = T_END
		end
	end)
	-- key frame: tip (+X key) into the door (+Z world), flat faces vertical; the hub's front (keyhole) at -4.05
	local hubFront = D * CFrame.new(0, 0, -4.05)
	local keyLen = 3.3 * KEY_SCALE
	local inserted = CFrame.fromMatrix((hubFront * CFrame.new(0, 0, -(keyLen - 1.9 * KEY_SCALE))).Position, D.LookVector * -1, D.UpVector)
	local aligned = inserted * CFrame.new(-3.2, 0, 0)
	local start = aligned * CFrame.new(-9, -2.5, 4) * CFrame.Angles(0.5, -0.6, 0.9)
	local fired = {}
	local function once(name: string, t: number, now: number, fn)
		if now >= t and not fired[name] then
			fired[name] = true
			if t >= startAt - 0.05 then -- (a cut that starts late, CutFrom after a hold-out, skips the beats before it)
				fn()
			end
		end
	end
	local t0 = os.clock() - startAt
	local cam = workspace.CurrentCamera
	local function at(off: Vector3): Vector3
		return D * off -- door frame: x right (to the hinge), y up, -z out into the arena
	end
	local shake = 0
	RunService:BindToRenderStep("VaultCut", 2000, function()
		local t = os.clock() - t0
		if skipTo and t < skipTo then
			t0 -= skipTo - t
			t = skipTo
		end
		-- the key: flies in (0.4-2.2), slides home (2.2-2.9), turns (3.0-3.6)
		local k
		if t < 2.2 then
			local a = ease(span(t, 0.4, 2.2))
			k = start:Lerp(aligned, a)
		elseif t < 2.9 then
			local a = span(t, 2.2, 2.9)
			k = aligned:Lerp(inserted, a * a)
		else
			k = inserted * CFrame.Angles(ease(span(t, 3.0, 3.6)) * math.pi / 2, 0, 0)
		end
		-- the door
		local spin = ease(span(t, 3.4, 4.8)) * math.pi * 3
		local boltsIn = 0
		for i = 0, 11 do -- one by one round the rim
			boltsIn += ease(span(t, 3.9 + i * 0.09, 4.3 + i * 0.09)) / 12
		end
		local unseat = ease(span(t, 5.2, 5.7))
		local swing = ease(span(t, 5.7, 8.7))
		local hingeCf = pose(unseat, swing, spin, boltsIn)
		rig.key:PivotTo(if t >= 2.9 then D * hingeCf * D:ToObjectSpace(k) else k)
		local glowA = span(t, 5.6, 8.2)
		rig.glow.Material = if glowA > 0 then Enum.Material.Neon else Enum.Material.SmoothPlastic
		rig.glow.Color = Color3.new(0, 0, 0):Lerp(WHITE, glowA)
		rig.spot.Brightness = 7 * glowA
		-- the room: red alarm (pulsing) until the door moves, then the white from inside takes it
		local alarm = (1 - span(t, 5.4, 7.5)) * (0.65 + 0.35 * math.sin(t * 7))
		for l, v in lights do
			l.Color = v[1]:Lerp(ALARM, alarm * 0.85):Lerp(WHITE, glowA * 0.7)
			l.Brightness = v[2] * (0.6 + 0.6 * alarm + 0.5 * glowA)
		end
		if cc then
			cc.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(255, 196, 190), alarm * 0.6)
			cc.Brightness = 0.12 * glowA + 0.25 * span(t, 8.8, 10)
			cc.Contrast = 0.1 * alarm
		end
		-- sounds + bursts on their beats
		once("alarm", 0.05, t, function()
			Sfx.play("VaultDoorAlarm")
		end)
		once("in", 2.9, t, function()
			Sfx.play("VaultKeyIn")
			shake = 0.5
		end)
		once("turn", 3.6, t, function()
			Sfx.play("VaultKeyTurn")
		end)
		for i, bt in { 3.95, 4.3, 4.65 } do
			once("bolts" .. i, bt, t, function()
				Sfx.play("VaultBoltsBack")
				shake = 0.35
			end)
		end
		once("unseat", 5.2, t, function()
			Sfx.play("VaultUnseat")
			for _, e in rig.steam do
				e:Emit(5)
				e.Rate = 6
			end
			shake = 0.8
		end)
		once("grind", 5.6, t, function()
			Sfx.play("VaultDoorGrind")
			rig.dust.Rate = 26
		end)
		once("steamoff", 7.0, t, function()
			for _, e in rig.steam do
				e.Rate = 0
			end
		end)
		once("dustoff", 8.4, t, function()
			rig.dust.Rate = 0
		end)
		once("slam", 8.7, t, function()
			Sfx.play("VaultDoorSlam")
			Sfx.play("VaultDoorBoom")
			shake = 1
		end)
		-- the camera: three shots and a push into the light
		local eye, look
		if t < 3.0 then
			local a = ease(span(t, 0, 3.0))
			eye = at(Vector3.new(-9, -5.5, -27)):Lerp(at(Vector3.new(-5, -4, -19)), a)
			look = at(Vector3.new(0, -1, -3)):Lerp(at(Vector3.new(0, 0, -4)), a)
		elseif t < 5.2 then
			local a = ease(span(t, 3.0, 5.2))
			eye = at(Vector3.new(-4.5, 1.6, -9.5)):Lerp(at(Vector3.new(-3.2, 1.2, -8.2)), a)
			look = at(Vector3.new(0.6, 0, -4))
		elseif t < 9.0 then
			local a = ease(span(t, 5.2, 9.0))
			-- from the side away from the hinge (the door swings out toward +x), inside the Sub-Level B pillars (they block x < -10)
			eye = at(Vector3.new(-8, -4, -32)):Lerp(at(Vector3.new(-6, -4, -26)), a)
			look = at(Vector3.new(1, -1, -2))
		else
			local a = ease(span(t, 9.0, 10.0))
			eye = at(Vector3.new(-6, -4, -26)):Lerp(at(Vector3.new(-1, -1, -6)), a)
			look = at(Vector3.new(1, -1, -2)):Lerp(at(Vector3.new(0, 0, 12)), a)
		end
		shake = math.max(0, shake - 1 / 60 * 2.2)
		local j = shake * 0.12
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = 62
		cam.CFrame = CFrame.lookAt(eye, look) * CFrame.new(math.noise(t * 23, 1) * j, math.noise(t * 23, 2) * j, 0)
		-- white out into the card
		flash.BackgroundTransparency = 1 - span(t, 9.2, 10.0)
	end)
	while os.clock() - t0 < T_END and player.Parent do
		task.wait()
	end
	RunService:UnbindFromRenderStep("VaultCut")
	skipConn:Disconnect()
	skipHint.Visible = false
	pose(1, 1, math.pi * 3, 1) -- the door stays open behind the card
	-- white -> black, then the walk through the open door into Map 3 (World/VaultEnding: the antechamber, the Subject's
	-- drop + dash, a hard cut; skipped with the door), then the card: TO BE CONTINUED / MAP 3
	local skipped = skipTo ~= nil
	flash.BackgroundTransparency = 0
	TweenService:Create(flash, TweenInfo.new(0.9), { BackgroundColor3 = Color3.new(0, 0, 0) }):Play()
	task.wait(0.5)
	if not skipped then
		task.wait(0.4)
		local ok, err = pcall(VaultEnding.run)
		if not ok then
			warn("[VaultCutscene] the walk-in failed: " .. tostring(err))
		end
		player:SetAttribute("CamOverride", true) -- (it handed the camera back: the card is still ours)
		ProximityPromptService.Enabled = false
	end
	card(true)
	task.wait(Config.EndCardTime - 0.9)
	card(false)
	for _, b in bars do
		b.Size = UDim2.new(1, 0, 0, 0)
	end
	-- hand back: the results screen (server GameOver) takes the camera next; a preview (DevKey cutscene) goes home
	cam.CameraType = Enum.CameraType.Custom
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		cam.CameraSubject = hum
	end
	player:SetAttribute("CamOverride", nil)
	ProximityPromptService.Enabled = true
	TweenService:Create(flash, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
	task.delay(0.7, function()
		if not running then
			gui.Enabled = false
		end
		flash.BackgroundColor3 = Color3.new(1, 1, 1)
	end)
	running = false
end

-- ---------------------------------------------------------------- the final stand

-- Services/WardenKey Stage "cycling" (user 2026-12-17): the key sits turned in the hub and the door draws its 12 bolts
-- one by one over Config.HoldTime (the door is the timer), the wheel creeping round, the room's lamps pulsing red, a
-- klaxon every 10 s. No camera: the team is fighting. play() takes the door over from CutFrom when CutAt comes.
local cycleConn: RBXScriptConnection? = nil
local function stopCycle(keep: boolean)
	if cycleConn then
		cycleConn:Disconnect()
		cycleConn = nil
		if not keep and not running then
			restore()
		end
	end
end

local function cycle(at: number)
	if running or cycleConn then
		return
	end
	local door = findDoor()
	if not door then
		return
	end
	restore()
	buildCopy(door)
	opened = true
	local D = rig.D
	grabLights(D.Position)
	local hubFront = D * CFrame.new(0, 0, -4.05)
	local keyLen = 3.3 * KEY_SCALE
	local inserted = CFrame.fromMatrix((hubFront * CFrame.new(0, 0, -(keyLen - 1.9 * KEY_SCALE))).Position, D.LookVector * -1, D.UpVector)
	local step = Config.HoldTime / 12
	local fired = {}
	cycleConn = RunService.Heartbeat:Connect(function()
		if running or not rig then
			return stopCycle(true) -- (play() rebuilt the door)
		end
		local t = workspace:GetServerTimeNow() - at
		rig.key:PivotTo(inserted * CFrame.Angles(ease(span(t, 0.3, 0.9)) * math.pi / 2, 0, 0))
		for i, e in rig.bolts do
			local b = ease(span(t, (i - 0.6) * step, (i - 0.6) * step + 0.7))
			e.part.CFrame = D * CFrame.new(-e.dir * 1.3 * b) * e.rest
			if b > 0 and not fired[i] then
				fired[i] = true
				Sfx.play("VaultBoltsBack")
				local s = rig.steam[(i - 1) % #rig.steam + 1]
				if s then
					s:Emit(3)
				end
			end
		end
		local spin = CFrame.Angles(0, 0, math.clamp(t / Config.HoldTime, 0, 1) * math.pi * 3)
		for _, e in rig.wheel do
			e.part.CFrame = D * spin * e.rest
		end
		local k = math.floor(t / 10)
		if t >= 0 and not fired["k" .. k] then
			fired["k" .. k] = true
			Sfx.play(if k == 0 then "VaultKeyTurn" else "VaultDoorAlarm")
		end
		local alarm = 0.65 + 0.35 * math.sin(t * 7)
		for l, v in lights do
			l.Color = v[1]:Lerp(ALARM, alarm * 0.85)
			l.Brightness = v[2] * (0.6 + 0.6 * alarm)
		end
	end)
end

-- the keyhole while the key waits for it (Stage "ready", user 2026-12-18 "highlight the key hole so players know where
-- to put it"): the map's door has no keyhole of its own, so a brass plate with a slot sits on the hub in front of the
-- wheel, a pulsing orange halo + light behind it and an outline, gone once the key goes in (the copy takes over)
local mark: Model? = nil
local markConn: RBXScriptConnection? = nil
local function showMark(on: boolean)
	if markConn then
		markConn:Disconnect()
		markConn = nil
	end
	if mark then
		mark:Destroy()
		mark = nil
	end
	local door = on and findDoor()
	if not door then
		return
	end
	local D = door:GetPivot() * CFrame.new(0, R + 1, 0)
	local m = Instance.new("Model")
	m.Name = "KeyholeMark"
	local halo = part(m, "Halo", Vector3.new(0.1, 2.6, 2.6), D * CFrame.new(0, 0, -3.9) * ZAX, GLOW, Enum.Material.Neon, true)
	local plate = part(m, "Plate", Vector3.new(0.2, 1.7, 1.7), D * CFrame.new(0, 0, -3.95) * ZAX, Color3.fromRGB(138, 110, 56), Enum.Material.Metal, true)
	part(m, "Slot", Vector3.new(0.3, 0.9, 0.06), D * CFrame.new(0, 0, -4.08), Color3.new(0, 0, 0), Enum.Material.SmoothPlastic)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = GLOW, 9, 1.5, false
	light.Parent = plate
	local hl = Instance.new("Highlight")
	hl.FillTransparency, hl.OutlineColor, hl.OutlineTransparency = 1, GLOW, 0
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Adornee = m
	hl.Parent = m
	m.Parent = Fx.folder
	mark = m
	markConn = RunService.Heartbeat:Connect(function()
		local k = 0.5 + 0.5 * math.sin(os.clock() * 4)
		halo.Transparency = 0.45 - 0.4 * k
		light.Brightness = 0.6 + 1.6 * k
		hl.OutlineTransparency = 0.5 - 0.5 * k
	end)
end

function VaultCutscene.start()
	local state = ReplicatedStorage:WaitForChild("WardenKey", 30) :: Folder?
	if not state or not state:GetAttribute("On") then
		return
	end
	local function onCut()
		local at = state:GetAttribute("CutAt")
		if type(at) ~= "number" then
			if not running and opened then
				restore()
			end
			return
		end
		local late = workspace:GetServerTimeNow() - at
		if late > 3 or player:GetAttribute("InMenu") then
			return
		end
		task.spawn(function()
			if late < 0 then
				task.wait(-late)
			end
			play(math.max(0, late) + (state:GetAttribute("CutFrom") or 0))
		end)
	end
	state:GetAttributeChangedSignal("CutAt"):Connect(onCut)
	onCut()
	local function onCycle()
		local at = state:GetAttribute("CycleAt")
		if type(at) == "number" and state:GetAttribute("Stage") == "cycling" and not player:GetAttribute("InMenu") then
			cycle(at)
		elseif type(at) ~= "number" then
			stopCycle(false)
		end
	end
	state:GetAttributeChangedSignal("CycleAt"):Connect(onCycle)
	onCycle()
	local function onStage()
		showMark(state:GetAttribute("Stage") == "ready")
	end
	state:GetAttributeChangedSignal("Stage"):Connect(onStage)
	onStage()
end

return VaultCutscene
