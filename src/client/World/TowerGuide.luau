-- Where the radio tower parts go (user 2026-12-15: "you need to highlight the box when player has a part so they know
-- where to place it"). While the team carries a part that is not in yet (ReplicatedStorage.RadioTower attr <piece> =
-- "Have"), every player sees, on Last Stop's fuse box:
--   1. glowing corner brackets round the box's opening, their halo breathing, and a light inside the cabinet
--   2. on each carried part's own socket: a ring in the shape of its hole + a ghost of the part sliding into it
--   3. an orange chevron + the part's name + the distance over the box from anywhere on the map (screen-space: a
--      Highlight / AlwaysOnTop billboard can draw nothing, see World/GunsmithGuide), gone once the prompt takes over
-- Markers (Root attachments): RepairPanel (the box front), Socket1-4 (mid hole, -Z out to the player).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.RadioTower)
local TowerParts = require(ReplicatedStorage.Shared.Modules.TowerParts)
local Theme = require(script.Parent.Parent.UI.Theme)
local new = require(script.Parent.Parent.UI.New)

local TowerGuide = {}

local player = Players.LocalPlayer
local GLOW = TowerParts.GLOW
local HOT = Color3.fromRGB(255, 190, 120)
local CORE = Color3.fromRGB(255, 132, 48)
local HALO = "rbxassetid://16171607099" -- soft line glow (World/RadioTower)
local NEAR = 10 -- studs: the box's own prompt takes over from the chevron
local DRAW = 260 -- studs: the glow is not animated further away
local STUD_M = 0.28
-- the box's door opening, from RepairPanel (assets/design/RadioTower/tower_props.py CAB / OPEN)
local W, H = 4.25, 4.75
local FRAME = CFrame.new(0, -0.3, -1.24)
local ARM = 1.15 -- length of a corner bracket's arm

type Guide = { box: Model, light: PointLight, halos: { Beam }, sockets: { [string]: { model: Model, ghost: Model, at: CFrame, half: number, ring: { BasePart }, halo: { Beam } } }, pos: Vector3 }
local guide: Guide? = nil
local state: Instance? = nil
local level: Instance? = nil

local function bar(parent: Instance, a: CFrame, size: Vector3, color: Color3): Part
	return new("Part", {
		Name = "Glow", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Material = Enum.Material.Neon, Color = color, Size = size, CFrame = a, Parent = parent,
	})
end

-- a halo's transparency: a in the middle, nothing left at its ends (a flat end reads as a cut-off block)
local function soft(a: number): NumberSequence
	a = math.clamp(a, 0, 1)
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, a), NumberSequenceKeypoint.new(0.75, a),
		NumberSequenceKeypoint.new(1, 1),
	})
end

-- a lit stroke from a to b (points in cf's frame): a thin neon core + a soft halo facing the camera
local function stroke(parent: Instance, halos: { Beam }, cf: CFrame, a: Vector3, b: Vector3, thick: number, halo: number): BasePart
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
	return core
end

-- the outline of each socket's collar (x, y in the socket's frame), a little outside it
local function outline(piece: string): { Vector3 }
	local out = {}
	local n, r, turn = 14, 0.35, 0
	if piece == "Battery" then
		n, r, turn = 4, 0.4, math.pi / 4
	elseif piece == "Valve" then
		n, r = 6, 0.37
	elseif piece == "Card" then
		return { Vector3.new(0.15, 0.37, 0), Vector3.new(-0.15, 0.37, 0), Vector3.new(-0.15, -0.37, 0), Vector3.new(0.15, -0.37, 0) }
	end
	for k = 0, n - 1 do
		local a = turn + k * math.pi * 2 / n
		table.insert(out, Vector3.new(math.cos(a) * r, math.sin(a) * r, 0))
	end
	return out
end

local function tower(): (Instance?, CFrame?)
	for _, d in level and level:GetDescendants() or {} do
		if d.Name == "RadioTower" and d:IsA("Model") and not d:GetAttribute("Placeholder") then
			local root = d.PrimaryPart or d:FindFirstChild("Root")
			local spot = root and root:FindFirstChild("RepairPanel")
			if spot and spot:IsA("Attachment") then
				return root, spot.WorldCFrame
			end
		end
	end
	return nil, nil
end

local function carried(): { string }
	local out = {}
	if state and state:GetAttribute("Stage") ~= "live" then
		for _, piece in Config.Parts do
			if state:GetAttribute(piece) == "Have" then
				table.insert(out, piece)
			end
		end
	end
	return out
end

local function clear()
	if guide then
		guide.box:Destroy()
		guide = nil
	end
end

local function socket(g: Guide, root: Instance, piece: string)
	local a = root:FindFirstChild("Socket" .. Config.Socket[piece])
	if not a or not a:IsA("Attachment") then
		return
	end
	local at = a.WorldCFrame
	local m = new("Model", { Name = "Socket" .. piece, Parent = g.box })
	local ring, halo = {}, {}
	local pts = outline(piece)
	for k, p in pts do
		table.insert(ring, stroke(m, halo, at * CFrame.new(0, 0, 0.1), p, pts[k % #pts + 1], 0.04, 0.55))
	end
	local ghost = TowerParts.build(piece, Config.SeatScale[piece])
	ghost.Name = "Ghost"
	for _, d in ghost:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "Root" then
			d.Material, d.Color, d.Reflectance = Enum.Material.Neon, GLOW:Lerp(d.Color, 0.35), 0
		elseif d:IsA("Light") then
			d:Destroy()
		end
	end
	ghost.Parent = m
	g.sockets[piece] = { model = m, ghost = ghost, at = at, half = ghost:GetAttribute("Half") or 0.4, ring = ring, halo = halo }
end

-- build / update / remove the glow to match what the team carries
local function refresh()
	local want = carried()
	if #want == 0 then
		clear()
		return
	end
	if not guide then
		local root, spot = tower()
		if not root or not spot then
			return
		end
		local cf = spot * FRAME
		local box = new("Model", { Name = "TowerGuide" })
		local halos = {}
		for _, sx in { -1, 1 } do
			for _, sy in { -1, 1 } do
				local c = Vector3.new(sx * W / 2, sy * H / 2, 0)
				stroke(box, halos, cf, c, c - Vector3.new(sx * ARM, 0, 0), 0.07, 1.7)
				stroke(box, halos, cf, c, c - Vector3.new(0, sy * ARM, 0), 0.07, 1.7)
			end
		end
		local host = bar(box, spot * CFrame.new(0, 0.9, -1), Vector3.one * 0.05, HOT)
		host.Transparency = 1
		local light = new("PointLight", { Color = GLOW, Brightness = 2, Range = 9, Shadows = false, Parent = host })
		box.Parent = workspace
		guide = { box = box, light = light, halos = halos, sockets = {}, pos = cf.Position }
		;(guide :: any).root = root
	end
	local g = guide :: Guide
	for piece, s in g.sockets do
		if not table.find(want, piece) then
			s.model:Destroy()
			g.sockets[piece] = nil
		end
	end
	for _, piece in want do
		if not g.sockets[piece] then
			socket(g, (g :: any).root, piece)
		end
	end
end

-- ---------------------------------------------------------------- the chevron (as World/GunsmithGuide)

local gui = new("ScreenGui", {
	Name = "TowerGuide", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 1, Enabled = false,
	Parent = player:WaitForChild("PlayerGui"),
})
local holder = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(260, 70), BackgroundTransparency = 1, Parent = gui })
local scale = new("UIScale", { Parent = holder })
local function text(y: number, size: number, font: Font, color: Color3): TextLabel
	return new("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, size + 2), Text = "",
		TextSize = size, FontFace = font, TextColor3 = color, Parent = holder,
	}, { new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.2 }) })
end
local label = text(0, 20, Theme.Font, HOT)
local dist = text(21, 16, Theme.Body, Color3.new(1, 1, 1))
local chev = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(34, 22),
	BackgroundTransparency = 1, Parent = holder,
})
for _, side in { -1, 1 } do
	new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, side * 6.4, 0.5, 0), Size = UDim2.fromOffset(22, 5),
		Rotation = side * -45, BackgroundColor3 = GLOW, BorderSizePixel = 0, Parent = chev,
	}, { new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.2 }) })
end

local function chevron(g: Guide, cam: Camera)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local h = char and char:FindFirstChildOfClass("Humanoid")
	local busy = player:GetAttribute("InMenu") or player:GetAttribute("CamOverride") or player:GetAttribute("Downed")
	if busy or not (root and h and h.Health > 0) then
		gui.Enabled = false
		return
	end
	local away = ((root :: BasePart).Position - g.pos).Magnitude
	local p, onScreen = cam:WorldToViewportPoint(g.pos + Vector3.new(0, 4.2, 0))
	gui.Enabled = away > NEAR and onScreen and p.Z > 0
	if gui.Enabled then
		local want = carried()
		label.Text = if #want == 1 then "INSTALL " .. Config.Names[want[1]] else ("INSTALL %d TOWER PARTS"):format(#want)
		dist.Text = ("%dm"):format(math.floor(away * STUD_M + 0.5))
		scale.Scale = math.max(0.6, cam.ViewportSize.Y / 1080)
		holder.Position = UDim2.fromOffset(p.X, p.Y + math.sin(os.clock() * 4) * 4)
	end
end

local function step()
	local g = guide
	if not g then
		gui.Enabled = false
		return
	end
	local cam = workspace.CurrentCamera
	chevron(g, cam)
	if (cam.CFrame.Position - g.pos).Magnitude > DRAW then
		return
	end
	local now = os.clock()
	local breathe = 0.5 + 0.5 * math.sin(now * 3.2)
	g.light.Brightness = 1.2 + 1.6 * breathe
	for _, b in g.halos do
		b.Transparency = soft(0.6 - 0.45 * breathe)
	end
	-- the ghost: waits out in front, slides in, rests in the hole, fades
	local t = (now % 2.2) / 2.2
	local slide = math.clamp((t - 0.12) / 0.38, 0, 1)
	slide = slide * slide * (3 - 2 * slide)
	local fade = if t < 0.12 then 1 - t / 0.12 elseif t > 0.8 then (t - 0.8) / 0.2 else 0
	local hit = math.exp(-math.max(t - 0.5, 0) * 9) * (if t > 0.5 then 1 else 0) -- the ring flares as the ghost goes home
	for piece, s in g.sockets do
		s.ghost:PivotTo(TowerParts.seatCFrame(piece, s.half, s.at, 1.1 * (1 - slide)))
		for _, d in s.ghost:GetChildren() do
			if d:IsA("BasePart") and d.Name ~= "Root" then
				d.Transparency = 0.5 + 0.5 * fade
			end
		end
		for _, b in s.halo do
			b.Transparency = soft(0.5 - 0.2 * breathe - 0.3 * hit)
		end
	end
end

function TowerGuide.start()
	local s = ReplicatedStorage:WaitForChild("RadioTower", 30)
	if not s or not s:GetAttribute("On") then
		return -- not Last Stop
	end
	state = s
	level = workspace:WaitForChild("Map"):WaitForChild("Level1")
	s.AttributeChanged:Connect(refresh)
	-- the tower can stream in late, or be rebuilt: try again while a part is carried and nothing glows
	task.spawn(function()
		while true do
			if not guide or not (guide :: any).root:IsDescendantOf(workspace) then
				clear()
				refresh()
			end
			task.wait(2)
		end
	end)
	RunService:BindToRenderStep("TowerGuide", Enum.RenderPriority.Camera.Value + 5, step)
end

return TowerGuide
