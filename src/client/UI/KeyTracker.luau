-- Map 2 HUD: the Warden's Key checklist under the round counter (server Services/WardenKey, ReplicatedStorage.WardenKey
-- attrs, so a late joiner sees the run's progress at once). A checklist, not a craft (user 2026-12-13): one row per part
-- in the order a run meets them (Config/WardenKey List), each with the piece in a small 3D view (Shared/Modules/KeyParts),
-- its name, a second line and a tick box:
--   missing = dark silhouette, empty box, where it comes from (Config From: "ROUND 5 BOSS", "WARDEN'S OFFICE" ...);
--   lying somewhere (a boss drop, the seal on the desk) = the silhouette breathing amber, "<where>  ·  PICK IT UP";
--   ticked = full colour, amber box with a tick, "FOUND BY <NAME>"; the row pulses once when it ticks (the toast +
--   chime come from World/WardenKey's Found news).
-- 4/4 = "THE KEY IS WHOLE" (the vault cutscene follows). Only on Map 2 (state attr On).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config.WardenKey)
local KeyParts = require(ReplicatedStorage.Shared.Modules.KeyParts)
local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local W = require(script.Parent.Widgets)
local hud = require(script.Parent.Hud)

local KeyTracker = {}
local GLOW = KeyParts.GLOW
local WIDTH = 300
local ROW, GAP = 40, 5
local ICON = ROW - 4
local BOX = 22
local HEAD = 26
local DARK = Color3.fromRGB(26, 26, 28)
local FOV = 30
local POSE = CFrame.Angles(0.32, -0.55, 0.12) -- a three-quarter turn so the pieces read as solid, the same for all four

local rows = {}

local function viewport(piece: string, parent: Instance): ViewportFrame
	local vp = new("ViewportFrame", {
		Position = UDim2.fromOffset(2, 2),
		Size = UDim2.fromOffset(ICON, ICON),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(150, 146, 140),
		LightColor = Color3.fromRGB(255, 236, 214),
		LightDirection = Vector3.new(-0.6, -1, -0.8),
		Parent = parent,
	})
	local m = KeyParts.build(piece, 1)
	m:PivotTo(POSE)
	m.Parent = vp
	-- framed on the bounding sphere: every piece fills its square the same
	local _, size = m:GetBoundingBox()
	local r = size.Magnitude / 2
	local dist = r / math.sin(math.rad(FOV / 2)) * 0.92
	local cam = Instance.new("Camera")
	cam.FieldOfView = FOV
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 0, dist), Vector3.zero)
	cam.Parent = vp
	vp.CurrentCamera = cam
	return vp
end

-- a row just ticked: a quick swell + an amber flash fading off it
local function pulse(r)
	r.scale.Scale = 1.07
	TweenService:Create(r.scale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	r.flash.BackgroundTransparency = 0.35
	TweenService:Create(r.flash, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
end

function KeyTracker.start()
	local state = ReplicatedStorage:WaitForChild("WardenKey", 30) :: Folder?
	if not state or not state:GetAttribute("On") then
		return
	end
	local round = hud:WaitForChild("Round", 10)
	local n = #Config.List
	local box = new("Frame", {
		Name = "KeyTracker",
		Position = if round then UDim2.fromOffset(4, 166) else UDim2.new(0.03, 0, 0.25, 0),
		Size = UDim2.fromOffset(WIDTH, HEAD + n * (ROW + GAP) + 22),
		BackgroundTransparency = 1,
		Parent = round or hud,
	})
	W.text({
		Text = "THE WARDEN'S KEY", TextSize = 18, TextColor3 = Theme.Khaki, TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(WIDTH, 22), Parent = box,
	})
	local count = W.text({
		Text = "0/4", TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(WIDTH, 22), Parent = box,
	})
	for i, piece in Config.List do
		local row = new("Frame", {
			Name = piece,
			Position = UDim2.fromOffset(0, HEAD + (i - 1) * (ROW + GAP)),
			Size = UDim2.fromOffset(WIDTH, ROW),
			BackgroundColor3 = Theme.Ink,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
			Parent = box,
		})
		local scale = new("UIScale", { Parent = row })
		local stroke = new("UIStroke", { Color = Theme.Dim, Thickness = 1.5, Transparency = 0.5, Parent = row })
		local flash = new("Frame", {
			Size = UDim2.fromScale(1, 1), BackgroundColor3 = GLOW, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3, Parent = row,
		})
		local vp = viewport(piece, row)
		local name = W.text({
			Text = Config.Names[piece], TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(ICON + 10, 2), Size = UDim2.fromOffset(WIDTH - ICON - BOX - 26, 20), Parent = row,
		})
		local sub = W.text({
			Text = "", TextSize = 13, FontFace = Theme.Body, TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Position = UDim2.fromOffset(ICON + 10, 21), Size = UDim2.fromOffset(WIDTH - ICON - BOX - 26, 16), Parent = row,
		})
		local tick = new("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -9, 0.5, 0),
			Size = UDim2.fromOffset(BOX, BOX),
			BackgroundColor3 = GLOW,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Parent = row,
		})
		local tickStroke = new("UIStroke", { Color = Theme.Dim, Thickness = 1.5, Transparency = 0.3, Parent = tick })
		local mark = W.text({
			Text = "✓", TextSize = 20, TextColor3 = Theme.Ink, Visible = false,
			Size = UDim2.fromScale(1, 1), Parent = tick,
		})
		rows[piece] = {
			row = row, scale = scale, stroke = stroke, flash = flash, vp = vp, name = name, sub = sub,
			tick = tick, tickStroke = tickStroke, mark = mark, had = nil,
		}
	end
	local footer = W.text({
		Text = "", TextSize = 15, TextColor3 = GLOW, TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(0, HEAD + n * (ROW + GAP)), Size = UDim2.fromOffset(WIDTH, 18), Parent = box,
	})

	local function draw()
		local got = 0
		for _, piece in Config.List do
			local r = rows[piece]
			local where = state:GetAttribute(piece) or ""
			local have = where == "Have"
			if have then
				got += 1
			end
			r.vp.ImageColor3 = if have then Color3.new(1, 1, 1) else DARK
			r.vp.ImageTransparency = if have then 0 else 0.15
			r.stroke.Color = if have then GLOW else Theme.Dim
			r.stroke.Transparency = if have then 0.15 else 0.5
			r.name.TextColor3 = if have then Theme.Text else Theme.Dim
			r.sub.Text = if have then "FOUND BY " .. tostring(state:GetAttribute(piece .. "By") or ""):upper()
				elseif where == "World" then (Config.From[piece] or "") .. "  ·  PICK IT UP"
				else Config.From[piece] or ""
			r.sub.TextColor3 = if have then Theme.Khaki elseif where == "World" then GLOW else Theme.Dim
			r.tick.BackgroundTransparency = if have then 0 else 1
			r.tickStroke.Color = if have then GLOW else Theme.Dim
			r.mark.Visible = have
			if have and r.had == false then
				pulse(r)
			end
			r.had = have
		end
		count.Text = ("%d/%d"):format(got, #Config.List)
		count.TextColor3 = if got == #Config.List then GLOW else Theme.Dim
		footer.Text = if got == #Config.List then "THE KEY IS WHOLE" else ""
	end
	for _, piece in Config.List do
		state:GetAttributeChangedSignal(piece):Connect(draw)
		state:GetAttributeChangedSignal(piece .. "By"):Connect(draw)
	end
	draw()
	-- a piece lying somewhere breathes amber in its row
	RunService.Heartbeat:Connect(function()
		if not hud.Enabled then
			return
		end
		local k = 0.5 + 0.5 * math.sin(os.clock() * 3.2)
		for _, piece in Config.List do
			if state:GetAttribute(piece) == "World" then
				rows[piece].vp.ImageColor3 = DARK:Lerp(GLOW, 0.35 + 0.4 * k)
			end
		end
	end)
end

return KeyTracker
