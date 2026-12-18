-- Wall-buy chalk: each Level1.WallBuys board gets a chalk drawing of its gun (side view, barrel left,
-- traced from the weapon model's parts), a double chalk outline, the gun name and price, and a soft light
-- pool. Affordable = slow pulse + chalk shine; prompt up = steady bright. Buying plays the till.
-- The canvas is a client part over the server's (smaller) board so the text reads from ~25 studs; it and
-- the lamp sit outside Workspace.Map so Look's light grading leaves them alone.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Models = require(script.Parent.Parent.Combat.Models)
local Net = require(script.Parent.Parent.Net)
local Sfx = require(script.Parent.Parent.FX.Sfx)

local WallBuys = {}
local player = Players.LocalPlayer

local PPS = 100 -- SurfaceGui pixels per stud
local CANVAS = Vector2.new(6, 3.8) -- studs, largest board; shrinks to fit the clear wall (FIT_MIN of it)
local FIT_MIN = 0.6
local OFF_WALL = 0.045 -- canvas centre in front of the wall surface (its face sits ~0.02 off: no z-fighting)
local CHALK = Color3.fromRGB(232, 228, 214)
local COST = Color3.fromRGB(246, 214, 120) -- chalk yellow (points)
local SHORT = Color3.fromRGB(214, 110, 96) -- chalk red: can't afford
local FONT = Font.fromEnum(Enum.Font.PermanentMarker)
local rng = Random.new(7)

local fxFolder = Instance.new("Folder")
fxFolder.Name = "WallBuyFX"
fxFolder.Parent = workspace
local boards = {} -- server board -> { cfg, name, light, outline, inner, shine, cost, focus }

-- One chalk rectangle per part: its side-on (z, y) footprint, rotated with the part.
local function strokes(model)
	local list = {}
	local grip = model:FindFirstChild("Grip", true)
	local origin = grip and grip.WorldCFrame or model:GetPivot()
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 1 then
			local cf = origin:ToObjectSpace(p.CFrame)
			-- of the part's three axes, drop the one pointing most out of the side plane
			local axes = { { cf.RightVector, p.Size.X }, { cf.UpVector, p.Size.Y }, { cf.LookVector, p.Size.Z } }
			table.sort(axes, function(a, b)
				return math.abs(a[1].X) < math.abs(b[1].X)
			end)
			local a, b = axes[1], axes[2]
			local u = Vector2.new(a[1].Z, a[1].Y)
			local w, h = a[2] * u.Magnitude, b[2] * Vector2.new(b[1].Z, b[1].Y).Magnitude
			if math.max(w, h) > 0.03 then
				table.insert(list, { pos = Vector2.new(cf.Z, cf.Y), w = w, h = h, rot = -math.deg(math.atan2(u.Y, u.X)) })
			end
		end
	end
	return list
end

local function ghost(name, size, cf)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Parent = fxFolder
	return p
end

-- The clear wall around the anchor. Rays along the wall face (left/right/up/down, a few heights, just off
-- the wall) find the nearest corner, frame, prop or floor; the board slides toward the open side and shrinks
-- (to FIT_MIN) only if the gap is still too small. A grid of depth probes then rejects a doorway (no wall /
-- a different depth). Returns the canvas CFrame on the wall surface and its size.
local MARGIN = 0.45 -- the outer chalk line sat 0.2 off a side wall (Grinder): read as touching
local LAB_SIZE = CANVAS * 0.78
local function fit(board)
	local cf = board.CFrame
	-- Map 3: the kit wall panels are CanQuery off, so the rays below met the shell 0.7 behind them and buried the chalk
	-- (review 2026-12-18). Its config already puts the board on the panel face: draw there, fixed size, backed.
	local level = board.Parent and board.Parent.Parent
	if level and level:GetAttribute("Map") == "Lab" then
		return cf * CFrame.new(0, 0, -0.06), LAB_SIZE
	end
	local n = cf.LookVector
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { fxFolder, board, workspace:FindFirstChild("Zombies"), workspace:FindFirstChild("ClientFX") }
	local function clearance(dir, side)
		local best = 8
		for _, off in { -1.2, 0, 1.2 } do
			for _, out in { 0.3, 1 } do
				local o = cf.Position + n * out + side * off
				local hit = workspace:Raycast(o, dir * 8, params)
				if hit then
					best = math.min(best, (hit.Position - o).Magnitude)
				end
			end
		end
		return best - MARGIN
	end
	local right, up = cf.RightVector, cf.UpVector
	local r, l = clearance(right, up), clearance(-right, up)
	local u, d = clearance(up, right), clearance(-up, right)
	local w = math.clamp(r + l, CANVAS.X * FIT_MIN, CANVAS.X)
	local h = math.clamp(u + d, CANVAS.Y * FIT_MIN, CANVAS.Y)
	local scale = math.min(w / CANVAS.X, h / CANVAS.Y)
	w, h = CANVAS.X * scale, CANVAS.Y * scale
	-- centre inside the clear span: slide toward the open side as little as needed
	local function slide(lo, hi, size)
		local a, b = size / 2 - lo, hi - size / 2
		return a <= b and math.clamp(0, a, b) or (hi - lo) / 2 -- too tight even at FIT_MIN: centre in the gap
	end
	local x = slide(l, r, w)
	local y = slide(d, u, h)
	local function depth(px, py)
		local p = (cf * CFrame.new(px, py, 0)).Position + n * 2
		local hit = workspace:Raycast(p, -n * 4, params)
		return hit and (hit.Position - p):Dot(-n) or nil, hit
	end
	local centre, hit = depth(x, y)
	if not centre then
		return cf * CFrame.new(x, y, -0.02), Vector2.new(w, h)
	end
	for _ = 1, 8 do
		local ok = true
		for ix = -3, 3 do
			for iy = -2, 2 do
				local dd = depth(x + ix / 3 * w / 2, y + iy / 2 * h / 2)
				if not dd or math.abs(dd - centre) > 0.2 then
					ok = false
				end
			end
		end
		if ok or scale <= FIT_MIN then
			break
		end
		scale = math.max(scale - 0.05, FIT_MIN)
		w, h = CANVAS.X * scale, CANVAS.Y * scale
	end
	-- hit = the wall point behind the (slid) centre
	return CFrame.new(hit.Position + n * OFF_WALL) * cf.Rotation, Vector2.new(w, h)
end

-- Last Stop (user 2026-12-16: "the backdrop of all weapons on wall should be black like the ones in the diner"): a
-- black board in a steel frame behind the chalk, like ls_diner_dress.py's chalkboard. The other four have theirs modelled.
local BACKED = { SMG = true, Shotgun = true, Ranger = true, Speakeasy = true }
local SNUG = { SMG = 0.76 } -- between the coffee bar and the fire extinguisher
local function backing(cf: CFrame, size: Vector2)
	local function slab(name, w, h, d, x, y, z, color, material)
		local p = ghost(name, Vector3.new(w, h, d), cf * CFrame.new(x, y, z))
		p.Transparency, p.Color, p.Material = 0, color, material
	end
	local black, steel = Color3.fromRGB(15, 16, 17), Color3.fromRGB(62, 64, 66)
	local w, h = size.X + 0.1, size.Y + 0.1
	slab("BoardBack", w, h, 0.3, 0, 0, 0.18, black, Enum.Material.SmoothPlastic)
	for e = -1, 1, 2 do
		slab("BoardFrame", 0.13, h + 0.26, 0.42, e * (w / 2 + 0.065), 0, 0.15, steel, Enum.Material.Metal)
		slab("BoardFrame", w, 0.13, 0.42, 0, e * (h / 2 + 0.065), 0.15, steel, Enum.Material.Metal)
	end
end

local function draw(board)
	local name = board:GetAttribute("Weapon")
	local cfg = Weapons[name]
	if not cfg or boards[board] then
		return
	end
	local model = Models.weapon(name)
	local parts = strokes(model)
	model:Destroy()

	local canvasCF, size = fit(board)
	if SNUG[name] and workspace:FindFirstChild("LastStop", true) then
		size *= SNUG[name]
	end
	local lab = board.Parent and board.Parent.Parent and board.Parent.Parent:GetAttribute("Map") == "Lab"
	if lab or BACKED[name] and workspace:FindFirstChild("LastStop", true) then -- the Lab: a black board hides the panel's boxes
		backing(canvasCF, size)
	end
	local canvas = ghost("Canvas_" .. name, Vector3.new(size.X, size.Y, 0.05), canvasCF)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Chalk"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PPS * CANVAS.X / size.X -- a smaller board keeps the same layout in px, drawn denser (was inverted: the drawing spilled past small boards)
	-- mostly self-lit chalk so it reads in the dark; the light pool adds the rest
	gui.LightInfluence = 0.35
	gui.Brightness = 1.4
	gui.MaxDistance = 120
	gui.Parent = canvas
	local width, height = CANVAS.X * PPS, CANVAS.Y * PPS -- layout in full-size pixels (PPS scales it to fit)

	-- hand-drawn double outline
	local function box(inset, thickness, transparency, rot)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.Size = UDim2.fromOffset(width - inset * 2, height - inset * 2)
		f.Rotation = rot
		f.BackgroundTransparency = 1
		local stroke = Instance.new("UIStroke")
		stroke.Color = CHALK
		stroke.Thickness = thickness
		stroke.Transparency = transparency
		stroke.Parent = f
		f.Parent = gui
		return stroke
	end
	local outline = box(10, 9, 0.2, 0.4)
	local inner = box(28, 4, 0.5, -0.3)

	-- the gun traced in the top part of the board
	local lo, hi = Vector2.new(math.huge, math.huge), Vector2.new(-math.huge, -math.huge)
	for _, s in parts do
		local r = math.max(s.w, s.h) / 2
		lo = lo:Min(s.pos - Vector2.one * r)
		hi = hi:Max(s.pos + Vector2.one * r)
	end
	local span = hi - lo
	local scale = math.min(width * 0.72 / span.X, height * 0.34 / span.Y)
	local centre = (lo + hi) / 2
	local art = Instance.new("Frame")
	art.BackgroundTransparency = 1
	art.Size = UDim2.fromScale(1, 1)
	art.Parent = gui
	for _, s in parts do
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromOffset(width / 2 + (s.pos.X - centre.X) * scale, height * 0.25 - (s.pos.Y - centre.Y) * scale)
		f.Size = UDim2.fromOffset(math.max(s.w * scale, 2), math.max(s.h * scale, 2))
		f.Rotation = s.rot + rng:NextNumber(-1.2, 1.2)
		f.BackgroundColor3 = CHALK
		f.BackgroundTransparency = rng:NextNumber(0.86, 0.93)
		f.BorderSizePixel = 0
		-- its chalk edge: four plain bars, not a UIStroke. Strokes don't batch: a board was ~175 draws (500 of the hall's
		-- 1,170, through the walls too), plain frames of one gun go out together: ~6
		local t, faint = rng:NextNumber(1.4, 2.4), rng:NextNumber(0.2, 0.45)
		local w, h = f.Size.X.Offset, f.Size.Y.Offset
		for _, r in { { -t, -t, w + 2 * t, t }, { -t, h, w + 2 * t, t }, { -t, 0, t, h }, { w, 0, t, h } } do
			local bar = Instance.new("Frame")
			bar.Position, bar.Size = UDim2.fromOffset(r[1], r[2]), UDim2.fromOffset(r[3], r[4])
			bar.BackgroundColor3, bar.BackgroundTransparency, bar.BorderSizePixel = CHALK, faint, 0
			bar.Parent = f
		end
		f.Parent = art
	end

	local function text(t, y, size, color)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.AnchorPoint = Vector2.new(0.5, 0)
		l.Position = UDim2.fromOffset(width / 2, y)
		l.Size = UDim2.fromOffset(width - 40, size)
		l.FontFace = FONT
		l.Text = t
		l.TextSize = size
		l.TextColor3 = color
		l.Rotation = rng:NextNumber(-1.5, 1.5)
		l.Parent = gui
		return l
	end
	text(cfg.Name:upper(), height * 0.45, 92, CHALK)
	local cost = text(tostring(cfg.Cost), height * 0.45 + 98, 84, COST)

	-- chalk-dust shine that sweeps across while you can afford it
	local clip = Instance.new("Frame")
	clip.BackgroundTransparency = 1
	clip.ClipsDescendants = true
	clip.Size = UDim2.fromScale(1, 1)
	clip.Parent = gui
	local shine = Instance.new("Frame")
	shine.BackgroundColor3 = CHALK
	shine.BorderSizePixel = 0
	shine.AnchorPoint = Vector2.new(0.5, 0.5)
	shine.Size = UDim2.fromScale(0.3, 1.8)
	shine.Rotation = 20
	shine.Visible = false
	shine.Parent = clip
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.8), NumberSequenceKeypoint.new(1, 1) })
	g.Parent = shine

	-- soft pool on the wall from just above and in front of it
	local at = (canvasCF * CFrame.new(0, size.Y / 2 + 0.7, -2.2)).Position
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Front
	light.Angle = 80
	light.Range = 7
	light.Brightness = 0.5
	light.Color = Color3.fromRGB(255, 238, 210)
	light.Shadows = false
	light.Parent = ghost("Lamp_" .. name, Vector3.one * 0.2, CFrame.lookAt(at, canvasCF.Position))

	boards[board] = {
		cfg = cfg, name = name, light = light, outline = outline, inner = inner, shine = shine, cost = cost, focus = false,
		board = board, prompt = board:FindFirstChildWhichIsA("ProximityPrompt"),
	}
	board.Destroying:Connect(function()
		boards[board] = nil
		canvas:Destroy()
		light.Parent:Destroy()
	end)
end

local function owned(name)
	return player:GetAttribute("Slot1") == name or player:GetAttribute("Slot2") == name
end

-- affordable: pulse + shine; owned: the board sells ammo; prompt up: steady bright outline + pool
local NEAR_BOARD = 70 -- studs: closer boards animate every frame
local slowAt = 0
local function step()
	local points = player:GetAttribute("Points") or 0
	local t = os.clock()
	local wave = (math.sin(t * 3) + 1) / 2
	local sweep = (t % 3.2) / 1.1 -- 1.1 s across, then a pause
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	-- perf pass 2026-12-03: boards further than NEAR_BOARD aren't animated every frame, only refreshed 4 times a second
	-- (the chalk pulse can't be told apart from there); the cost text is written only when it changes
	local camAt = workspace.CurrentCamera.CFrame.Position
	local slow = t - slowAt > 0.25
	if slow then
		slowAt = t
	end
	for _, b in boards do
		local far = (b.board.Position - camAt).Magnitude > NEAR_BOARD
		if far and not slow then
			continue
		end
		-- the prompt ignores line of sight: only offer it from the board's side of the wall (local change)
		if b.prompt and root then
			b.prompt.Enabled = (root.Position - b.board.Position):Dot(b.board.CFrame.LookVector) > 0.3
		end
		local mine = owned(b.name)
		local price = mine and b.cfg.Refill or b.cfg.Cost
		local can = points >= price
		local text = mine and ("AMMO " .. price) or tostring(price)
		if b.costText ~= text then
			b.costText = text
			b.cost.Text = text
		end
		b.cost.TextColor3 = can and COST or SHORT
		if b.focus then
			b.light.Brightness = 0.95
			b.outline.Transparency, b.outline.Thickness = 0, 12
		elseif can then
			b.light.Brightness = 0.45 + 0.4 * wave
			b.outline.Transparency, b.outline.Thickness = 0.35 - 0.3 * wave, 9
		else
			b.light.Brightness = 0.3
			b.outline.Transparency, b.outline.Thickness = 0.45, 9
		end
		b.inner.Transparency = b.outline.Transparency + 0.3
		b.shine.Visible = can and not b.focus and sweep < 1
		b.shine.Position = UDim2.fromScale(-0.3 + sweep * 1.6, 0.5)
	end
end

function WallBuys.start()
	task.spawn(function()
		local level = workspace:WaitForChild("Map"):WaitForChild("Level1")
		local folder = level:WaitForChild("WallBuys", 60)
		if not folder then
			return
		end
		for _, b in folder:GetChildren() do
			draw(b)
		end
		folder.ChildAdded:Connect(draw)
	end)
	RunService.Heartbeat:Connect(step)
	local function focus(prompt, on)
		local b = boards[prompt.Parent]
		if b then
			b.focus = on
		end
	end
	ProximityPromptService.PromptShown:Connect(function(prompt)
		focus(prompt, true)
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt)
		focus(prompt, false)
	end)
	Net.on("WallBuy", function()
		Sfx.play("GunGrab") -- the till is World/BuySounds
	end)
end

return WallBuys
