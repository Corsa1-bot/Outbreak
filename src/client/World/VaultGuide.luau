-- The vault door's guide on Blackwell (user 2026-12-18: "make the highlight like the other highlights we have in the
-- game and an indicator. once key is in theres a timer floating above on how long to last"). The same language as
-- World/TowerGuide (Map 1's fuse box): lit strokes with a breathing halo, a neon ghost of the part sliding home, and a
-- screen-space chevron + label + distance (a Highlight / AlwaysOnTop billboard can draw nothing, see GunsmithGuide).
--   Stage "ready" (the key is whole, nobody has turned it yet): a brass keyhole plate on the hub (the map's door has
--     none), four corner brackets + a ring of strokes round it, a ghost key sliding into the slot, a light, and the
--     chevron "INSERT THE WARDEN'S KEY" + metres over the keyhole from anywhere it is on screen (gone within NEAR,
--     where the door's own prompt takes over).
--   Stage "cycling" (the key is in, HoldTime s hold-out): a countdown floating over the door: "HOLD THE VAULT",
--     the seconds left, a bar draining; the last 5 s flare white. (World/VaultCutscene's copy owns the door then.)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.WardenKey)
local KeyParts = require(ReplicatedStorage.Shared.Modules.KeyParts)
local Theme = require(script.Parent.Parent.UI.Theme)
local new = require(script.Parent.Parent.UI.New)

local VaultGuide = {}

local player = Players.LocalPlayer
local GLOW = KeyParts.GLOW
local HOT = Color3.fromRGB(255, 190, 120)
local CORE = Color3.fromRGB(255, 132, 48)
local BRASS = Color3.fromRGB(138, 110, 56)
local HALO = "rbxassetid://16171607099" -- soft line glow (World/RadioTower, TowerGuide)
local R = 10 -- the door disc's radius (maps/Blackwell bw_props_b.vault_door)
local HUB = -4.1 -- the hub's front in the door frame D (front = -Z): in front of the wheel rim (-3.8 +- 0.3)
local NEAR = 10
local DRAW = 260
local STUD_M = 0.28
local GHOST_SCALE = 1.2

local state: Instance? = nil
local guide: { model: Model, light: PointLight, halos: { Beam }, ghost: Model, ghostParts: { BasePart }, slot: CFrame, D: CFrame }? = nil

local function findDoor(): Model?
	local level = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Level1")
	local structure = level and level:FindFirstChild("Structure")
	local m = structure and structure:FindFirstChild("VaultDoor", true)
	return if m and m:IsA("Model") then m else nil
end

local function bar(parent: Instance, a: CFrame, size: Vector3, color: Color3, material: Enum.Material?): Part
	return new("Part", {
		Name = "Glow", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Material = material or Enum.Material.Neon, Color = color, Size = size, CFrame = a, Parent = parent,
	})
end

local function soft(a: number): NumberSequence
	a = math.clamp(a, 0, 1)
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, a), NumberSequenceKeypoint.new(0.75, a),
		NumberSequenceKeypoint.new(1, 1),
	})
end

-- a lit stroke from a to b (points in cf's frame): a thin neon core + a soft halo facing the camera (as TowerGuide)
local function stroke(parent: Instance, halos: { Beam }, cf: CFrame, a: Vector3, b: Vector3, thick: number, halo: number)
	local p0, p1 = cf:PointToWorldSpace(a), cf:PointToWorldSpace(b)
	local mid = (p0 + p1) / 2
	local core = bar(parent, CFrame.lookAt(mid, p1, cf.LookVector), Vector3.new(thick, thick, (p1 - p0).Magnitude + thick), CORE)
	local a0, a1 = new("Attachment", { Parent = core }), new("Attachment", { Parent = core })
	a0.WorldPosition, a1.WorldPosition = p0 - (p1 - p0).Unit * halo * 0.25, p1 + (p1 - p0).Unit * halo * 0.25
	table.insert(halos, new("Beam", {
		Attachment0 = a0, Attachment1 = a1, Width0 = halo, Width1 = halo, FaceCamera = true, Segments = 1,
		Texture = HALO, TextureMode = Enum.TextureMode.Stretch, LightEmission = 1, LightInfluence = 0, Brightness = 2,
		Color = ColorSequence.new(GLOW), Transparency = soft(0.4), Parent = core,
	}))
end

local function clear()
	if guide then
		guide.model:Destroy()
		guide = nil
	end
end

local function build()
	local door = findDoor()
	if not door then
		return
	end
	local D = door:GetPivot() * CFrame.new(0, R + 1, 0)
	local m = new("Model", { Name = "VaultGuide" })
	local halos = {}
	-- the keyhole: a brass plate with a black slot, proud of the wheel (never on its plane)
	local zax = CFrame.Angles(0, math.pi / 2, 0)
	local plate = bar(m, D * CFrame.new(0, 0, HUB) * zax, Vector3.new(0.2, 1.7, 1.7), BRASS, Enum.Material.Metal)
	plate.Shape = Enum.PartType.Cylinder
	plate.Name = "KeyholePlate"
	local slot = bar(m, D * CFrame.new(0, 0, HUB - 0.11), Vector3.new(0.3, 0.9, 0.04), Color3.new(0, 0, 0), Enum.Material.SmoothPlastic)
	slot.Name = "Slot"
	-- a ring of strokes round the plate + four corner brackets round the hub (TowerGuide's box brackets)
	local f = D * CFrame.new(0, 0, HUB - 0.16)
	local n, r = 16, 1.15
	for k = 0, n - 1 do
		local a0, a1 = k * math.pi * 2 / n, (k + 1) * math.pi * 2 / n
		stroke(m, halos, f, Vector3.new(math.cos(a0) * r, math.sin(a0) * r, 0), Vector3.new(math.cos(a1) * r, math.sin(a1) * r, 0), 0.05, 0.6)
	end
	local half, arm = 2.1, 0.8
	for _, sx in { -1, 1 } do
		for _, sy in { -1, 1 } do
			local c = Vector3.new(sx * half, sy * half, 0)
			stroke(m, halos, f, c, c - Vector3.new(sx * arm, 0, 0), 0.07, 1.4)
			stroke(m, halos, f, c, c - Vector3.new(0, sy * arm, 0), 0.07, 1.4)
		end
	end
	local light = new("PointLight", { Color = GLOW, Brightness = 2, Range = 10, Shadows = false, Parent = plate })
	-- the ghost key: the whole Warden's Key in neon, tip (+X) into the slot
	local ghost = KeyParts.key({ Blade = true, Seal = true, Chip = true, Core = true }, GHOST_SCALE)
	ghost.Name = "Ghost"
	local ghostParts = {}
	for _, d in ghost:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
			if d.Name == "Root" then
				d.Transparency = 1
			else
				d.Material, d.Color, d.Reflectance = Enum.Material.Neon, GLOW:Lerp(d.Color, 0.35), 0
				table.insert(ghostParts, d)
			end
		elseif d:IsA("Light") then
			d:Destroy()
		end
	end
	ghost.Parent = m
	local hubFront = D * CFrame.new(0, 0, HUB - 0.1)
	local tip = 3.3 * GHOST_SCALE
	local slotCf = CFrame.fromMatrix((hubFront * CFrame.new(0, 0, -(tip - 1.9 * GHOST_SCALE))).Position, D.LookVector * -1, D.UpVector)
	m.Parent = workspace
	guide = { model = m, light = light, halos = halos, ghost = ghost, ghostParts = ghostParts, slot = slotCf, D = D }
end

-- ---------------------------------------------------------------- screen-space: the chevron + the hold-out timer

local gui = new("ScreenGui", {
	Name = "VaultGuide", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 1, Enabled = false,
	Parent = player:WaitForChild("PlayerGui"),
})
local function text(parent: Instance, y: number, h: number, size: number, font: Font, color: Color3): TextLabel
	return new("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, h), Text = "",
		TextSize = size, FontFace = font, TextColor3 = color, Parent = parent,
	}, { new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.2 }) })
end

-- the chevron (as TowerGuide): label, metres, a bobbing arrow pointing down at the keyhole
local pointer = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(300, 70), BackgroundTransparency = 1, Parent = gui })
local pointerScale = new("UIScale", { Parent = pointer })
local label = text(pointer, 0, 22, 20, Theme.Font, HOT)
label.Text = "INSERT THE WARDEN'S KEY"
local dist = text(pointer, 21, 18, 16, Theme.Body, Color3.new(1, 1, 1))
local chev = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(34, 22),
	BackgroundTransparency = 1, Parent = pointer,
})
for _, side in { -1, 1 } do
	new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, side * 6.4, 0.5, 0), Size = UDim2.fromOffset(22, 5),
		Rotation = side * -45, BackgroundColor3 = GLOW, BorderSizePixel = 0, Parent = chev,
	}, { new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.2 }) })
end

-- the timer floating over the door
local timer = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(240, 112), BackgroundTransparency = 1, Parent = gui })
local timerScale = new("UIScale", { Parent = timer })
local kicker = text(timer, 0, 24, 22, Theme.Font, HOT)
kicker.Text = "HOLD THE VAULT"
local secs = text(timer, 22, 66, 64, Theme.Font, Color3.new(1, 1, 1))
local track = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 94), Size = UDim2.fromOffset(200, 8),
	BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.25, BorderSizePixel = 0, Parent = timer,
}, { new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.2 }) })
local fill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = GLOW, BorderSizePixel = 0, Parent = track })

local function busy(): boolean
	return player:GetAttribute("InMenu") == true or player:GetAttribute("CamOverride") == true
end

local function stepReady(cam: Camera)
	local g = guide
	if not g then
		pointer.Visible = false
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hubPos = (g.D * CFrame.new(0, 0, HUB)).Position
	local away = if root then (root.Position - hubPos).Magnitude else 0
	local p, onScreen = cam:WorldToViewportPoint(hubPos + Vector3.new(0, 2.6, 0))
	pointer.Visible = root ~= nil and not busy() and away > NEAR and onScreen and p.Z > 0
	if pointer.Visible then
		dist.Text = ("%dm"):format(math.floor(away * STUD_M + 0.5))
		pointerScale.Scale = math.max(0.6, cam.ViewportSize.Y / 1080)
		pointer.Position = UDim2.fromOffset(p.X, p.Y + math.sin(os.clock() * 4) * 4)
	end
	if (cam.CFrame.Position - hubPos).Magnitude > DRAW then
		return
	end
	local now = os.clock()
	local breathe = 0.5 + 0.5 * math.sin(now * 3.2)
	-- the ghost: waits out in front, slides home, rests, fades (TowerGuide's 2.2 s loop); the ring flares as it lands
	local t = (now % 2.2) / 2.2
	local slide = math.clamp((t - 0.12) / 0.38, 0, 1)
	slide = slide * slide * (3 - 2 * slide)
	local fade = if t < 0.12 then 1 - t / 0.12 elseif t > 0.8 then (t - 0.8) / 0.2 else 0
	local hit = if t > 0.5 then math.exp(-(t - 0.5) * 9) else 0
	g.ghost:PivotTo(g.slot * CFrame.new(-2.4 * (1 - slide), 0, 0))
	for _, d in g.ghostParts do
		d.Transparency = 0.45 + 0.55 * fade
	end
	g.light.Brightness = 1.2 + 1.6 * breathe + 2 * hit
	for _, b in g.halos do
		b.Transparency = soft(0.6 - 0.45 * breathe - 0.3 * hit)
	end
end

local function stepCycle(cam: Camera)
	local s = state :: Instance
	local at = s:GetAttribute("CycleAt")
	local door = findDoor()
	if type(at) ~= "number" or not door then
		timer.Visible = false
		return
	end
	local left = math.max(0, Config.HoldTime - (workspace:GetServerTimeNow() - at))
	local top = (door:GetPivot() * CFrame.new(0, 2 * R + 4.5, -2)).Position
	local p, onScreen = cam:WorldToViewportPoint(top)
	timer.Visible = not busy() and onScreen and p.Z > 0
	if not timer.Visible then
		return
	end
	local whole = math.ceil(left)
	secs.Text = ("0:%02d"):format(whole)
	fill.Size = UDim2.fromScale(left / Config.HoldTime, 1)
	-- the last 5 s: each second lands with a white flare and a small kick
	local frac = left - math.floor(left)
	local kick = if left <= 5 and left > 0 then frac ^ 3 else 0
	secs.TextColor3 = Color3.new(1, 1, 1):Lerp(GLOW, if left <= 5 then 0.35 * (1 - kick) else 0)
	fill.BackgroundColor3 = if left <= 5 then GLOW:Lerp(Color3.new(1, 1, 1), kick) else GLOW
	timerScale.Scale = math.max(0.6, cam.ViewportSize.Y / 1080) * (1 + 0.12 * kick)
	timer.Position = UDim2.fromOffset(p.X, p.Y)
end

local function step()
	local s = state
	if not s then
		return
	end
	local cam = workspace.CurrentCamera
	local stage = s:GetAttribute("Stage")
	if stage == "ready" then
		timer.Visible = false
		stepReady(cam)
	elseif stage == "cycling" then
		pointer.Visible = false
		stepCycle(cam)
	else
		pointer.Visible, timer.Visible = false, false
	end
	gui.Enabled = pointer.Visible or timer.Visible
end

local function refresh()
	local s = state :: Instance
	if s:GetAttribute("Stage") == "ready" then
		if not guide or not guide.model.Parent then
			clear()
			build()
		end
	else
		clear()
	end
end

function VaultGuide.start()
	local s = ReplicatedStorage:WaitForChild("WardenKey", 30)
	if not s or not s:GetAttribute("On") then
		return -- not Blackwell
	end
	state = s
	s:GetAttributeChangedSignal("Stage"):Connect(refresh)
	refresh()
	-- the door can stream in late: try again while the key waits and nothing glows
	task.spawn(function()
		while true do
			task.wait(2)
			if s:GetAttribute("Stage") == "ready" and not guide then
				refresh()
			end
		end
	end)
	RunService:BindToRenderStep("VaultGuide", Enum.RenderPriority.Camera.Value + 5, step)
end

return VaultGuide
