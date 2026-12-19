-- Map 3 (The Lab) objective guide, the Map 2 language (World/VaultGuide, World/TowerGuide): server Services/Lab publishes
-- ReplicatedStorage.Lab attrs Goal ("item:<id>,..." | "hook:<Kind>[:<Id>],...") + GoalText; this draws
--   * the OBJECTIVE line under the round counter (UI/KeyTracker's spot: the Lab has no key checklist): GoalText, or what
--     your carried item is for ("INSERT THE COOLANT CELL" ...);
--   * a screen-space chevron + label + metres over each goal on screen (up to 3; gone within NEAR, the prompt takes over);
--     carrying an item points you at where it goes (Cell -> CoolantRig, Rod -> RodLoad, Keycard -> LiftKeySlot (server-derived when the map has none));
--   * a lit ring of strokes with a breathing halo on the floor round a hook goal (the hooks are invisible parts);
--   * a floating timer over the work in progress: the upload (UPLOADING 64% / PAUSED: STAY CLOSE), the rod lowering,
--     the core defence (HOLD THE CORE 0:32), the lift boarding (EVERYONE ON THE LIFT 2/3).
-- Items lying in the world are outlined by World/ItemGlow.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Lab)
local Theme = require(script.Parent.Parent.UI.Theme)
local new = require(script.Parent.Parent.UI.New)
local W = require(script.Parent.Parent.UI.Widgets)
local hud = require(script.Parent.Parent.UI.Hud)

local LabGuide = {}

local player = Players.LocalPlayer
local GLOW = Color3.fromRGB(150, 236, 255)
local HOT = Color3.fromRGB(255, 196, 120)
local HALO = "rbxassetid://16171607099" -- soft line glow (World/VaultGuide, TowerGuide)
local NEAR = 9
local DRAW = 220
local STUD_M = 0.28
local MAXPTR = 3

local state: Folder
local level: Instance

local CARRY = {
	Cell = { goal = "hook:CoolantRig", text = "INSERT THE COOLANT CELL AT THE RIG" },
	Rod = { goal = "hook:RodLoad", text = "LOAD THE ROD AT THE CRANE" },
	Keycard = { goal = "hook:LiftKeySlot", text = "SWIPE THE KEYCARD AT THE LIFT" },
}

local function busy(): boolean
	return player:GetAttribute("InMenu") == true or player:GetAttribute("CamOverride") == true
		or workspace:GetAttribute("GameState") ~= "Playing"
end

local found = {} -- ["Kind|Id"] = BasePart (cleared when a hook streams in)
local function hook(kind: string, id: string?): BasePart?
	local key = kind .. "|" .. (id or "")
	local hit = found[key]
	if hit and hit.Parent then
		return hit
	end
	local hooks = level:FindFirstChild("LabHooks")
	for _, p in hooks and hooks:GetDescendants() or {} do
		if p:IsA("BasePart") and p:GetAttribute("Kind") == kind and (not id or tostring(p:GetAttribute("Id")) == id) then
			found[key] = p
			return p
		end
	end
	return nil
end

-- a goal token -> the world point to mark + the hook (nil for an item)
local function resolve(token: string): (Vector3?, BasePart?)
	local what, a, b = token:match("^(%a+):([%w_]+):?([%w_]*)$")
	if what == "item" then
		local items = level:FindFirstChild("LabItems")
		local m = items and items:FindFirstChild(a)
		if m and m:IsA("Model") then
			return m:GetPivot().Position, nil
		end
	elseif what == "hook" and a then
		local h = hook(a, if b ~= "" then b else nil)
		if h then
			return h.Position, h
		end
	end
	return nil, nil
end

local function carried(): (string?, string?)
	local id = player:GetAttribute("LabCarry")
	if type(id) ~= "string" then
		return nil, nil
	end
	local kind = id:match("^(%a+)")
	return id, kind
end

-- what this player should go for: goal tokens + the line
local function goal(): ({ string }, string)
	local _, kind = carried()
	local c = kind and CARRY[kind]
	-- (the rod's crane is behind the Rod Bay door: while that is shut the shared goal marks its panel first)
	local bayShut = state:GetAttribute("Door_RodBayDoor") == "sealed" or state:GetAttribute("Door_RodBayDoor") == "ready"
	if c and (kind ~= "Keycard" or state:GetAttribute("LiftPower")) and (kind ~= "Rod" or not bayShut) then
		return { c.goal }, c.text
	end
	local list = {}
	for t in tostring(state:GetAttribute("Goal") or ""):gmatch("[^,]+") do
		table.insert(list, t)
	end
	local text = tostring(state:GetAttribute("GoalText") or "")
	if c then
		text = ("YOU CARRY THE %s  ·  %s"):format(Config.Items[kind].Name, text)
	end
	return list, text
end

-- ---------------------------------------------------------------- the HUD line
local box, line
local function mountLine()
	local round = hud:WaitForChild("Round", 10)
	box = new("Frame", {
		Name = "LabObjective", Position = if round then UDim2.fromOffset(4, 166) else UDim2.new(0.03, 0, 0.25, 0),
		Size = UDim2.fromOffset(320, 64), BackgroundTransparency = 1, Visible = false, Parent = round or hud,
	})
	W.text({
		Text = "OBJECTIVE", TextSize = 18, TextColor3 = Theme.Khaki, TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(320, 22), Parent = box,
	})
	line = W.text({
		Text = "", TextSize = 16, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, Position = UDim2.fromOffset(0, 24),
		Size = UDim2.fromOffset(320, 40), Parent = box,
	})
end

-- ---------------------------------------------------------------- screen-space: chevrons + the timer
local gui = new("ScreenGui", {
	Name = "LabGuide", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 1, Parent = player:WaitForChild("PlayerGui"),
})
local function text(parent: Instance, y: number, h: number, size: number, font: Font, color: Color3): TextLabel
	return new("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, h), Text = "",
		TextSize = size, FontFace = font, TextColor3 = color, Parent = parent,
	}, { new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.2 }) })
end

local pointers = {}
for i = 1, MAXPTR do
	local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(320, 70), BackgroundTransparency = 1, Visible = false, Parent = gui })
	local lbl = text(f, 0, 22, 20, Theme.Font, HOT)
	local dist = text(f, 21, 18, 16, Theme.Body, Color3.new(1, 1, 1))
	local chev = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.fromOffset(34, 22), BackgroundTransparency = 1, Parent = f })
	for _, side in { -1, 1 } do
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, side * 6.4, 0.5, 0), Size = UDim2.fromOffset(22, 5),
			Rotation = side * -45, BackgroundColor3 = GLOW, BorderSizePixel = 0, Parent = chev,
		}, { new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.2 }) })
	end
	pointers[i] = { frame = f, label = lbl, dist = dist, scale = new("UIScale", { Parent = f }) }
end

local timer = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(260, 112), BackgroundTransparency = 1, Visible = false, Parent = gui })
local timerScale = new("UIScale", { Parent = timer })
local kicker = text(timer, 0, 24, 22, Theme.Font, HOT)
local big = text(timer, 22, 66, 64, Theme.Font, Color3.new(1, 1, 1))
local track = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 94), Size = UDim2.fromOffset(220, 8),
	BackgroundColor3 = Theme.Ink, BackgroundTransparency = 0.25, BorderSizePixel = 0, Parent = timer,
}, { new("UIStroke", { Color = Theme.Ink, Thickness = 1.5, Transparency = 0.2 }) })
local fill = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = GLOW, BorderSizePixel = 0, Parent = track })

-- ---------------------------------------------------------------- the floor ring round a hook goal
local rings = {} -- [hook] = { model, halos, light }

local function soft(a: number): NumberSequence
	a = math.clamp(a, 0, 1)
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, a), NumberSequenceKeypoint.new(0.75, a), NumberSequenceKeypoint.new(1, 1),
	})
end

local function ring(h: BasePart)
	local m = new("Model", { Name = "LabGoalRing" })
	local halos = {}
	local floor = h.CFrame * CFrame.new(0, -h.Size.Y / 2 + 0.15, 0)
	local r = math.clamp(math.max(h.Size.X, h.Size.Z) / 2 + 1.2, 2.5, 14)
	local n = math.clamp(math.floor(r * 3), 14, 36)
	for k = 0, n - 1 do
		if k % 2 == 0 then -- a dashed ring
			local a0, a1 = k * math.pi * 2 / n, (k + 1) * math.pi * 2 / n
			local p0 = floor:PointToWorldSpace(Vector3.new(math.cos(a0) * r, 0, math.sin(a0) * r))
			local p1 = floor:PointToWorldSpace(Vector3.new(math.cos(a1) * r, 0, math.sin(a1) * r))
			local core = new("Part", {
				Name = "Glow", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
				Material = Enum.Material.Neon, Color = GLOW, Size = Vector3.new(0.08, 0.08, (p1 - p0).Magnitude),
				CFrame = CFrame.lookAt((p0 + p1) / 2, p1), Parent = m,
			})
			local at0, at1 = new("Attachment", { Parent = core }), new("Attachment", { Parent = core })
			at0.WorldPosition, at1.WorldPosition = p0, p1
			table.insert(halos, new("Beam", {
				Attachment0 = at0, Attachment1 = at1, Width0 = 0.9, Width1 = 0.9, FaceCamera = true, Segments = 1, Texture = HALO,
				TextureMode = Enum.TextureMode.Stretch, LightEmission = 1, LightInfluence = 0, Brightness = 2,
				Color = ColorSequence.new(GLOW), Transparency = soft(0.4), Parent = core,
			}))
		end
	end
	local holder = new("Part", {
		Name = "Light", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1,
		Size = Vector3.one, CFrame = floor * CFrame.new(0, 2, 0), Parent = m,
	})
	local light = new("PointLight", { Color = GLOW, Brightness = 1.5, Range = math.min(r * 2, 18), Shadows = false, Parent = holder })
	m.Parent = workspace
	rings[h] = { model = m, halos = halos, light = light }
end

-- ---------------------------------------------------------------- the timer's subject
local function timerSpec(): (BasePart?, string?, string?, number?, boolean?)
	local stage = state:GetAttribute("Stage")
	local now = workspace:GetServerTimeNow()
	local up = state:GetAttribute("Uploading")
	if type(up) == "string" then
		local p = state:GetAttribute(up) or 0
		local paused = state:GetAttribute("UploadPaused") == true
		return hook("Terminal", up), if paused then "UPLOAD PAUSED: STAY CLOSE" else "UPLOADING " .. up, ("%d%%"):format(math.floor(p * 100)), p, paused
	elseif stage == "lower" then
		local at, T = state:GetAttribute("LowerAt"), state:GetAttribute("LowerTime")
		if type(at) == "number" and type(T) == "number" then
			local a = math.clamp((now - at) / T, 0, 1)
			return hook("RodSlot"), "THE ROD IS LOWERING", ("%d%%"):format(math.floor(a * 100)), a, false
		end
	elseif stage == "defend" then
		local left, T = state:GetAttribute("DefendLeft"), state:GetAttribute("DefendTime")
		if type(left) == "number" and type(T) == "number" then
			local paused = state:GetAttribute("DefendPaused") == true
			local s = math.ceil(left)
			return hook("RodSlot"), if paused then "GET BACK TO THE CORE" else "HOLD THE CORE", ("%d:%02d"):format(s // 60, s % 60), left / T, paused
		end
	elseif stage == "board" then
		local b = tostring(state:GetAttribute("Board") or "0/0")
		local n, m = b:match("(%d+)/(%d+)")
		local a = if n and tonumber(m) and tonumber(m) > 0 then tonumber(n) / tonumber(m) else 0
		return hook("LiftPlatform"), "EVERYONE ON THE LIFT", b, a, false
	end
	return nil, nil, nil, nil, nil
end

-- ---------------------------------------------------------------- per frame
local function step()
	local cam = workspace.CurrentCamera
	local tokens, txt = goal()
	if line then
		line.Text = txt
		box.Visible = txt ~= "" and not busy()
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local wantRings = {}
	local used = 0
	local t = os.clock()
	local breathe = 0.5 + 0.5 * math.sin(t * 3.2)
	for _, tok in tokens do
		local pos, h = resolve(tok)
		if pos then
			if h then
				wantRings[h] = true
			end
			local away = if root then (root.Position - pos).Magnitude else 0
			local p, on = cam:WorldToViewportPoint(pos + Vector3.new(0, 3, 0))
			if used < MAXPTR and not busy() and root and away > NEAR and on and p.Z > 0 then
				used += 1
				local ptr = pointers[used]
				ptr.frame.Visible = true
				ptr.label.Text = if used == 1 then txt else ""
				ptr.dist.Text = ("%dm"):format(math.floor(away * STUD_M + 0.5))
				ptr.scale.Scale = math.max(0.6, cam.ViewportSize.Y / 1080)
				ptr.frame.Position = UDim2.fromOffset(p.X, p.Y + math.sin(t * 4 + used) * 4)
			end
		end
	end
	for i = used + 1, MAXPTR do
		pointers[i].frame.Visible = false
	end
	-- rings: build the wanted, drop the rest, breathe the ones near the camera
	for h, r in rings do
		if not wantRings[h] or busy() then
			r.model:Destroy()
			rings[h] = nil
		end
	end
	if not busy() then
		for h in wantRings do
			if not rings[h] then
				ring(h)
			end
			local r = rings[h]
			if (cam.CFrame.Position - h.Position).Magnitude < DRAW then
				r.light.Brightness = 0.8 + 1.4 * breathe
				for _, b in r.halos do
					b.Transparency = soft(0.65 - 0.45 * breathe)
				end
			end
		end
	end
	-- the timer
	local th, kick, bigText, frac, paused = timerSpec()
	if th and not busy() then
		local p, on = cam:WorldToViewportPoint(th.Position + Vector3.new(0, th.Size.Y / 2 + 5, 0))
		timer.Visible = on and p.Z > 0
		if timer.Visible then
			kicker.Text = kick or ""
			kicker.TextColor3 = if paused then Color3.fromRGB(255, 120, 90) else HOT
			big.Text = bigText or ""
			fill.Size = UDim2.fromScale(math.clamp(frac or 0, 0, 1), 1)
			fill.BackgroundColor3 = if paused then HOT else GLOW
			timerScale.Scale = math.max(0.6, cam.ViewportSize.Y / 1080)
			timer.Position = UDim2.fromOffset(p.X, p.Y)
		end
	else
		timer.Visible = false
	end
end

function LabGuide.start()
	local s = ReplicatedStorage:WaitForChild("Lab", 30)
	if not s or not s:GetAttribute("On") then
		gui:Destroy()
		return -- not Map 3
	end
	state = s :: Folder
	level = workspace:WaitForChild("Map"):WaitForChild("Level1")
	task.spawn(mountLine)
	RunService:BindToRenderStep("LabGuide", Enum.RenderPriority.Camera.Value + 5, step)
end

return LabGuide
