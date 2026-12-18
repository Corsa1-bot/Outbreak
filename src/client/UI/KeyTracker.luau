-- Map 2 HUD: the Warden's Key checklist under the round counter (server Services/WardenKey, ReplicatedStorage.WardenKey
-- attrs, so a late joiner sees the run's progress at once). A checklist, not a craft (user 2026-12-13): one row per part
-- in the order a run meets them (Config/WardenKey List), each with the piece in a small 3D view (Shared/Modules/KeyParts),
-- its name, a second line and a tick box:
--   missing = the piece in grey (desaturated, dimmed, still readable), empty box, where it comes from (Config From:
--     "ROUND 5 BOSS", "WARDEN'S OFFICE" ...);
--   lying somewhere (a boss drop, the seal on the desk) = the grey piece breathing amber, "<where>  ·  PICK IT UP";
--   ticked = full colour, amber box with a tick, "FOUND BY <NAME>"; the row pulses once when it ticks (the toast +
--   chime come from World/WardenKey's Found news).
-- 4/4 = "THE KEY IS WHOLE" (the vault cutscene follows). Only on Map 2 (state attr On).
-- The same checklist serves Map 1's radio tower (user 2026-12-14): "TOWER PARTS n/4" from ReplicatedStorage.RadioTower
-- (server Services/RadioTower, Config/RadioTower, models Shared/Modules/TowerParts); a part there is ticked when picked
-- up ("Have": FOUND BY <NAME>) and stays ticked once installed ("In": IN THE TOWER). mount(cfg, state) draws either.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config.WardenKey)
local KeyParts = require(ReplicatedStorage.Shared.Modules.KeyParts)
local TowerConfig = require(ReplicatedStorage.Shared.Config.RadioTower)
local TowerParts = require(ReplicatedStorage.Shared.Modules.TowerParts)
local Theme = require(script.Parent.Theme)
local new = require(script.Parent.New)
local W = require(script.Parent.Widgets)
local hud = require(script.Parent.Hud)

local KeyTracker = {}
local GLOW = KeyParts.GLOW -- (= TowerParts.GLOW)
local WIDTH = 300
local ROW, GAP = 46, 5
local ICON = ROW - 4
local BOX = 22
local HEAD = 26
local FOV = 30
local FILL = 0.86 -- the piece's widest side takes this much of its square
local POSE = CFrame.Angles(0.32, -0.55, 0.12) -- a three-quarter turn so the pieces read as solid, the same for all four
-- icon look (user 2026-12-14: "the image is dark of the model and you cant actually make out what it is"): Metal has
-- nothing to reflect in a ViewportFrame and draws near black, so the icon copy is SmoothPlastic; a bright neutral
-- ambient + a warm key light from the front-top; a lit backdrop well behind it so the silhouette reads on the dark row
local MISSING_TINT = Color3.fromRGB(205, 205, 210) -- a missing piece: grey (colours desaturated) and a touch dimmed
local LYING_TINT = Color3.fromRGB(255, 190, 140)

local function grey(c: Color3): Color3
	local l = 0.3 * c.R + 0.59 * c.G + 0.11 * c.B
	l = 0.22 + l * 0.85 -- lifted so the darkest iron still separates from the well
	return Color3.new(l, l, l)
end

local function viewport(build: (string) -> Model, piece: string, parent: Instance)
	-- the well: a soft top-lit gradient (fill white: UIGradient Color multiplies it)
	local well = new("Frame", {
		Position = UDim2.fromOffset(2, 2),
		Size = UDim2.fromOffset(ICON, ICON),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = parent,
	}, {
		new("UICorner", { CornerRadius = UDim.new(0, 4) }),
		new("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(86, 82, 76)),
				ColorSequenceKeypoint.new(0.55, Color3.fromRGB(58, 55, 51)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(34, 32, 30)),
			}),
		}),
	})
	local vp = new("ViewportFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(178, 178, 184),
		LightColor = Color3.fromRGB(255, 244, 228),
		LightDirection = Vector3.new(-0.35, -0.8, -1), -- travels from the camera's upper right into the scene
		Parent = well,
	})
	local m = build(piece)
	local colours = {}
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			if p.Material ~= Enum.Material.Neon then
				p.Material = Enum.Material.SmoothPlastic
				p.Reflectance = 0
			end
			colours[p] = p.Color
		end
	end
	m:PivotTo(POSE)
	-- framed on the piece's real extent seen from the camera (every part's corners), centred, filling FILL of the square
	local corners = {}
	local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
	for p in colours do
		local h = p.Size / 2
		for _, s in { Vector3.new(1, 1, 1), Vector3.new(1, 1, -1), Vector3.new(1, -1, 1), Vector3.new(1, -1, -1), Vector3.new(-1, 1, 1), Vector3.new(-1, 1, -1), Vector3.new(-1, -1, 1), Vector3.new(-1, -1, -1) } do
			local c = p.CFrame:PointToWorldSpace(h * s)
			table.insert(corners, c)
			lo, hi = lo:Min(c), hi:Max(c)
		end
	end
	local mid = (lo + hi) / 2
	m:PivotTo(CFrame.new(-mid) * POSE)
	local t = math.tan(math.rad(FOV / 2)) * FILL
	local dist = 0
	for _, c in corners do
		c -= mid
		dist = math.max(dist, c.Z + math.abs(c.X) / t, c.Z + math.abs(c.Y) / t)
	end
	m.Parent = vp
	local cam = Instance.new("Camera")
	cam.FieldOfView = FOV
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 0, dist), Vector3.zero)
	cam.Parent = vp
	vp.CurrentCamera = cam
	-- found = its own colours; missing = greyscale
	local function setFound(found: boolean)
		for p, c in colours do
			p.Color = if found then c else grey(c) -- (the core's neon too: a missing piece is all grey)
		end
	end
	return vp, setFound
end

-- a row just ticked: a quick swell + an amber flash fading off it
local function pulse(r)
	r.scale.Scale = 1.07
	TweenService:Create(r.scale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	r.flash.BackgroundTransparency = 0.35
	TweenService:Create(r.flash, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
end

-- cfg: { title, list, names, from, build(piece) -> Model, have(where) -> bool, sub(piece, where, by)?, footer(got, n)? }
local function mount(cfg, state: Folder)
	local rows = {}
	local round = hud:WaitForChild("Round", 10)
	local n = #cfg.list
	local box = new("Frame", {
		Name = "KeyTracker",
		Position = if round then UDim2.fromOffset(4, 166) else UDim2.new(0.03, 0, 0.25, 0),
		Size = UDim2.fromOffset(WIDTH, HEAD + n * (ROW + GAP) + 22),
		BackgroundTransparency = 1,
		Parent = round or hud,
	})
	W.text({
		Text = cfg.title, TextSize = 18, TextColor3 = Theme.Khaki, TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(WIDTH, 22), Parent = box,
	})
	local count = W.text({
		Text = "0/4", TextSize = 18, TextColor3 = Theme.Dim, TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(WIDTH, 22), Parent = box,
	})
	for i, piece in cfg.list do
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
		local vp, setFound = viewport(cfg.build, piece, row)
		local name = W.text({
			Text = cfg.names[piece], TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left,
			Position = UDim2.fromOffset(ICON + 10, 5), Size = UDim2.fromOffset(WIDTH - ICON - BOX - 26, 20), Parent = row,
		})
		local sub = W.text({
			Text = "", TextSize = 13, FontFace = Theme.Body, TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Position = UDim2.fromOffset(ICON + 10, 25), Size = UDim2.fromOffset(WIDTH - ICON - BOX - 26, 16), Parent = row,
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
			row = row, scale = scale, stroke = stroke, flash = flash, vp = vp, setFound = setFound, name = name, sub = sub,
			tick = tick, tickStroke = tickStroke, mark = mark, had = nil,
		}
	end
	local footer = W.text({
		Text = "", TextSize = 15, TextColor3 = GLOW, TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(0, HEAD + n * (ROW + GAP)), Size = UDim2.fromOffset(WIDTH, 18), Parent = box,
	})

	local lastGot, lastTick = 0, 0
	local function draw()
		local got = 0
		for _, piece in cfg.list do
			local r = rows[piece]
			local where = state:GetAttribute(piece) or ""
			local have = cfg.have(where)
			if have then
				got += 1
			end
			if r.had ~= have then
				r.setFound(have)
			end
			r.vp.ImageColor3 = if have then Color3.new(1, 1, 1) elseif where == "World" then LYING_TINT else MISSING_TINT
			r.vp.ImageTransparency = if have then 0 else 0.1
			r.stroke.Color = if have then GLOW else Theme.Dim
			r.stroke.Transparency = if have then 0.15 else 0.5
			r.name.TextColor3 = if have then Theme.Text else Theme.Dim
			local by = tostring(state:GetAttribute(piece .. "By") or ""):upper()
			r.sub.Text = (cfg.sub and cfg.sub(piece, where, by)) or (if have then "FOUND BY " .. by
				elseif where == "World" then (cfg.from[piece] or "") .. "  ·  PICK IT UP"
				else cfg.from[piece] or "")
			r.sub.TextColor3 = if have then Theme.Khaki elseif where == "World" then GLOW else Theme.Dim
			r.tick.BackgroundTransparency = if have then 0 else 1
			r.tickStroke.Color = if have then GLOW else Theme.Dim
			r.mark.Visible = have
			if have and r.had == false then
				pulse(r)
			end
			r.had = have
		end
		lastGot = got
		count.Text = ("%d/%d"):format(got, n)
		count.TextColor3 = if got == n then GLOW else Theme.Dim
		footer.Text = if cfg.footer then cfg.footer(got, n) elseif got == n then "THE KEY IS WHOLE" else ""
	end
	for _, piece in cfg.list do
		state:GetAttributeChangedSignal(piece):Connect(draw)
		state:GetAttributeChangedSignal(piece .. "By"):Connect(draw)
	end
	draw()
	-- a piece lying somewhere breathes amber in its row
	RunService.Heartbeat:Connect(function()
		if not hud.Enabled then
			return
		end
		if cfg.ticking and cfg.ticking() and os.clock() - lastTick > 0.25 then -- (a countdown in the footer)
			lastTick = os.clock()
			footer.Text = cfg.footer(lastGot, n)
		end
		local k = 0.5 + 0.5 * math.sin(os.clock() * 3.2)
		for _, piece in cfg.list do
			if state:GetAttribute(piece) == "World" then
				rows[piece].vp.ImageColor3 = MISSING_TINT:Lerp(LYING_TINT, k)
			end
		end
	end)
	if cfg.watch then
		for _, attr in cfg.watch do
			state:GetAttributeChangedSignal(attr):Connect(draw)
		end
	end
end

function KeyTracker.start()
	-- Map 1 (Last Stop): the radio tower's parts
	task.spawn(function()
		local tower = ReplicatedStorage:WaitForChild("RadioTower", 30) :: Folder?
		if not tower or not tower:GetAttribute("On") then
			return
		end
		mount({
			title = "TOWER PARTS",
			list = TowerConfig.List,
			names = TowerConfig.Names,
			from = TowerConfig.From,
			build = function(piece)
				return TowerParts.build(piece, 1)
			end,
			have = function(where)
				return where == "Have" or where == "In"
			end,
			sub = function(_, where, by)
				if where == "In" then
					return "IN THE TOWER"
				elseif where == "Have" then
					return "FOUND BY " .. by .. "  ·  TO THE TOWER"
				end
				return nil
			end,
			footer = function(got, n)
				if tower:GetAttribute("Stage") == "live" then
					-- (the escape / endless vote waits for the round to end: Services/RadioTower ChoiceWait)
					return if tower:GetAttribute("ChoiceWait") then "TOWER LIVE: HOLD OUT TILL THE ROUND ENDS" else "THE TOWER IS LIVE"
				end
				return if got == n then "INSTALL THEM IN THE TOWER" else ""
			end,
			watch = { "Stage", "ChoiceWait" },
		}, tower)
	end)
	-- Map 2 (Blackwell): the Warden's Key
	local state = ReplicatedStorage:WaitForChild("WardenKey", 30) :: Folder?
	if not state or not state:GetAttribute("On") then
		return
	end
	mount({
		title = "THE WARDEN'S KEY",
		list = Config.List,
		names = Config.Names,
		from = Config.From,
		build = function(piece)
			return KeyParts.build(piece, 1)
		end,
		have = function(where)
			return where == "Have"
		end,
		-- the vault ending (Services/WardenKey): key whole -> to the vault, INSERT -> hold it while the door draws its bolts -> vote
		footer = function(got, n)
			local stage = state:GetAttribute("Stage")
			if stage == "cycling" then
				local left = Config.HoldTime - (workspace:GetServerTimeNow() - (state:GetAttribute("CycleAt") or 0))
				return ("HOLD THE VAULT  0:%02d"):format(math.clamp(math.ceil(left), 0, 59))
			elseif stage == "ready" then
				return "TAKE THE KEY TO THE VAULT: SUB-LEVEL B"
			elseif stage == "choice" then
				return "THE VAULT IS UNLOCKED"
			elseif state:GetAttribute("Endless") then
				return "ENDLESS: THE VAULT STAYS SHUT"
			elseif state:GetAttribute("ChoiceWait") then
				return "KEY WHOLE: HOLD OUT TILL THE ROUND ENDS"
			end
			return if got == n then "THE KEY IS WHOLE" else ""
		end,
		watch = { "Stage", "ChoiceWait", "Endless" },
		ticking = function()
			return state:GetAttribute("Stage") == "cycling"
		end,
	}, state)
end

return KeyTracker
