-- Mystery box visuals (the server runs the rolls: remote "Box", spots in Workspace.Map.Level1.Box).
-- Each BoxSpot_<Name> anchor shows the crate (ReplicatedStorage.Models.MysteryBox, built from box-kit.js) while
-- Active, else the crow's roost (BoxEmptyMesh); the live one leaks light at its seams, has a tall faint glow and "?" marks (BoxFX).
-- Open: the lid swings up, gold light spills out, a hum swells and gun models rise ~1.5 and spin while they cycle
-- (fast -> slow over the event's time). Offer: the last one bobs + spins, the TAKE prompt shows for the buyer only.
-- Take / Expire: it's gone / sinks back, the lid shuts. Crow: a crow bursts out cawing. Move: the crate lifts away
-- on its chains into the dark and bursts into feathers. Land: it drops onto the new spot with a thud.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Net = require(script.Parent.Parent.Net)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local BoxLift = require(script.Parent.BoxLift)
local Fx = require(script.Parent.Parent.FX.Fx)
local BoxFX = require(script.Parent.BoxFX)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)

local MysteryBox = {}

local player = Players.LocalPlayer
local GOLD = Color3.fromRGB(255, 214, 140)
local MARK = Color3.fromRGB(255, 240, 200)
local LID_OPEN = math.rad(100)
local RISE = 1.5
local SPIN = 1.6 -- rad/s

local FEATHERS = Fx.emitter({
	Texture = "rbxasset://textures/particles/smoke_main.dds",
	Color = ColorSequence.new(Color3.fromRGB(28, 28, 30)),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0.15) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.8, 0.2), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(1.5, 3),
	Speed = NumberRange.new(4, 10),
	SpreadAngle = Vector2.new(180, 180),
	Acceleration = Vector3.new(0, -3, 0),
	Drag = 2,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-200, 200),
	LightInfluence = 1,
})

local spots = {} -- spot part -> { model, lid = {parts}, hinge, light, fx, marks }
local FAR_BOX = 80 -- studs: further boxes animate at 4 Hz (perf pass 2026-12-03)

local function anchorAll(model)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, d.Size.Magnitude > 0.5
		end
	end
end

-- a "?" on each QPanel, on the panel's outward face (its thinnest axis, pointing away from the crate centre)
local FACES = {
	{ Enum.NormalId.Right, Vector3.xAxis }, { Enum.NormalId.Top, Vector3.yAxis }, { Enum.NormalId.Back, Vector3.zAxis },
}
local function mark(panel, centre)
	local s = panel.Size
	local axis = (s.X <= s.Y and s.X <= s.Z) and 1 or (s.Y <= s.Z and 2 or 3)
	local face, dir = FACES[axis][1], FACES[axis][2]
	if panel.CFrame:VectorToWorldSpace(dir):Dot(panel.Position - centre) < 0 then
		face = ({ Enum.NormalId.Left, Enum.NormalId.Bottom, Enum.NormalId.Front })[axis]
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.LightInfluence = 0 -- the one sanctioned bright glow on the map
	gui.Brightness = 2
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 100
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Text = "?"
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = MARK
	t.Parent = gui
	gui.Parent = panel
	return t
end

-- the lid's parts, each with its offset from the hinge, so it can swing as one
local function lidParts(model, hinge)
	local lid = model:FindFirstChild("Lid", true)
	local list = {}
	if lid then
		for _, p in { lid, table.unpack(lid:GetDescendants()) } do
			if p:IsA("BasePart") then
				table.insert(list, { part = p, rel = hinge:ToObjectSpace(p.CFrame) })
			end
		end
	end
	return list
end

local function setLid(v, angle)
	local turn = v.hinge * CFrame.Angles(angle, 0, 0)
	for _, l in v.lid do
		l.part.CFrame = turn * l.rel
	end
	v.angle = angle
end

-- a new swing replaces the one in flight (two at once fight and the later-ending one wins)
local function swingLid(v, to, time)
	if v.swing then
		v.swing:Disconnect()
	end
	local from, start = v.angle or 0, os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = math.min((os.clock() - start) / time, 1)
		setLid(v, from + (to - from) * (1 - (1 - t) ^ 3))
		if t >= 1 then
			conn:Disconnect()
			v.swing = nil
		end
	end)
	v.swing = conn
end

-- build the visual for a spot: the full crate while Active, else just its pallet
local function show(spot)
	local old = spots[spot]
	if old then
		old.model:Destroy()
		if old.fx then
			old.fx.destroy()
		end
	end
	local template = ReplicatedStorage:FindFirstChild("Models") and ReplicatedStorage.Models:FindFirstChild("MysteryBox")
	if not template then
		return
	end
	local active = spot:GetAttribute("Active") == true
	local model = template:Clone()
	anchorAll(model)
	-- the kit was built at the origin (pallet bottom centre), front along -Z: place that on the spot
	model:PivotTo(spot.CFrame * model:GetPivot())
	local v = { model = model, angle = 0 }
	local meshes = ReplicatedStorage:FindFirstChild("MysteryBoxMesh") -- the modelled box (Build/Remodel): replaces the part-built crate
	local empty = ReplicatedStorage:FindFirstChild("BoxEmptyMesh")
	if not active and empty then
		-- the crow's roost: the crossed-out sign, its nest, the pallet (maps/LastStop/ls_props8 box_empty2)
		model:Destroy()
		model = empty:Clone()
		anchorAll(model)
		model:PivotTo(spot.CFrame)
		v.model, v.roost = model, true
	elseif not active then
		for _, n in { "Crate", "Lid" } do
			local g = model:FindFirstChild(n)
			if g then
				g:Destroy()
			end
		end
	else
		local function marker(name)
			local a = model:FindFirstChild(name, true)
			return a and a.WorldCFrame
		end
		v.hinge = marker("LidHinge") or spot.CFrame
		local lightPos = marker("LightAt")
		if meshes then
			for name, at in { Crate = v.hinge * CFrame.new(0, -2.05, -1.25), Lid = v.hinge } do
				local g = model:FindFirstChild(name)
				if g then
					g:Destroy()
				end
				local m = meshes[name]:Clone()
				anchorAll(m)
				m:PivotTo(at)
				m.Parent = model
			end
		end
		v.rise = marker("GunRise") or spot.CFrame + Vector3.new(0, 2.6, 0)
		v.lid = lidParts(model, v.hinge)
		local lightAt = model:FindFirstChild("LightAt", true)
		if not lightAt then -- it went with the old crate
			lightAt = Instance.new("Attachment")
			lightAt.Parent = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
			lightAt.WorldCFrame = lightPos or spot.CFrame + Vector3.new(0, 2, 0)
		end
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = GOLD, 12, 0.6, false
		light.Parent = lightAt or model.PrimaryPart
		v.light = light
		local centre = model:GetBoundingBox().Position
		v.marks = {}
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d.Name:match("^QPanel") then
				table.insert(v.marks, mark(d, centre))
			end
		end
		local crate = model:FindFirstChild("Crate")
		v.fx = BoxFX.new(spot.CFrame, 7, 2.6, crate and math.max(v.hinge.Position.Y - spot.Position.Y, 1.6) or 2)
	end
	model.Parent = not v.roost and Fx.folder or nil -- roosts: only the nearest ones are drawn (nearRoosts)
	spots[spot] = v
	return v
end

-- Triangle budget: a roost is ~2000 triangles, so only the nearest ROOSTS within ROOST_NEAR studs are in the world.
-- A drawn one keeps its place until another is clearly nearer (ROOST_SWAP), so two at the same distance don't flicker.
local ROOSTS, ROOST_NEAR, ROOST_SWAP = 2, 95, 8
local function nearRoosts()
	local at, list = workspace.CurrentCamera.CFrame.Position, {}
	for spot, v in spots do
		if v.roost then
			local d = (spot.Position - at).Magnitude - (v.model.Parent and ROOST_SWAP or 0)
			table.insert(list, { v = v, d = d })
		end
	end
	table.sort(list, function(a, b)
		return a.d < b.d
	end)
	for i, item in list do
		local want = i <= ROOSTS and item.d < ROOST_NEAR and Fx.folder or nil
		if item.v.model.Parent ~= want then
			item.v.model.Parent = want
		end
	end
end

local function spotByName(name)
	for spot in spots do
		if spot.Name == "BoxSpot_" .. name or spot.Name == name then
			return spot
		end
	end
	return nil
end

-- a floating gun model for the roll
local function floatModel(key)
	local weapons = ReplicatedStorage:FindFirstChild("Models") and ReplicatedStorage.Models:FindFirstChild("Weapons")
	local src = weapons and weapons:FindFirstChild(key)
	if not src then
		return nil
	end
	local m = src:Clone()
	anchorAll(m)
	m:ScaleTo(1.6) -- real size read tiny over a 7-stud crate
	m.Parent = Fx.folder
	return m
end

local rolls = {} -- spot -> { model, start, offer }

local function placeFloat(v, roll, now)
	if not (roll.model and roll.model.Parent) then
		return
	end
	local t = now - roll.start
	local up = RISE * math.min(t / 0.6, 1)
	local bob = roll.offer and math.sin(now * 2.2) * 0.12 or 0
	local cf = v.rise * CFrame.new(0, up + bob, 0) * CFrame.Angles(0, now * SPIN, 0) * CFrame.Angles(0, 0, math.rad(8))
	-- centre the gun on its own bounds (the kit origin is the grip)
	local box = roll.model:GetBoundingBox()
	local pivot = roll.model:GetPivot()
	roll.model:PivotTo(cf * box:ToObjectSpace(pivot))
end

local function endRoll(spot, sink)
	local roll = rolls[spot]
	rolls[spot] = nil
	local v = spots[spot]
	if roll and roll.model then
		if sink and v then
			local m, start = roll.model, os.clock()
			local from = m:GetPivot()
			local conn
			conn = RunService.RenderStepped:Connect(function()
				local t = math.min((os.clock() - start) / 0.9, 1)
				m:PivotTo(from * CFrame.new(0, -RISE * 1.3 * t, 0))
				if t >= 1 then
					conn:Disconnect()
					m:Destroy()
				end
			end)
		else
			roll.model:Destroy()
		end
	end
	-- shut only after a roll really ended (Open calls this to clear a stale roll; closing then shut the fresh
	-- lid 0.7 s into the open), and not if a new roll has started by the time the delay runs
	if v and roll then
		task.delay(sink and 0.8 or 0.2, function()
			if rolls[spot] or spots[spot] ~= v then
				return
			end
			swingLid(v, 0, 0.5)
			if v.fx then
				v.fx.open(false)
			end
			Sfx.play("BoxClose", spot.Position)
			TweenService:Create(v.light, TweenInfo.new(0.6), { Brightness = 0.6 }):Play()
		end)
	end
end

local function crow(v, at)
	Sfx.play("CrowCaw", at)
	Sfx.play("CrowFlap", at)
	if v.fx then
		v.fx.burst()
		v.fx.open(false)
	end
	local burst = Instance.new("Attachment")
	burst.WorldPosition = at
	burst.Parent = workspace.Terrain
	local e = FEATHERS:Clone()
	e.Parent = burst
	e:Emit(40)
	task.delay(4, burst.Destroy, burst)
end

local handlers = {}

function handlers.Open(ev)
	local spot = spotByName(ev.spot)
	local v = spot and spots[spot]
	if not v or not v.hinge then
		return
	end
	endRoll(spot)
	swingLid(v, LID_OPEN, 0.55)
	if v.fx then
		v.fx.open(true)
	end
	Sfx.play("BoxOpen", spot.Position)
	Sfx.play("BoxHum", spot.Position)
	TweenService:Create(v.light, TweenInfo.new(0.5), { Brightness = 2.4 }):Play()
	local roll = { start = os.clock() }
	rolls[spot] = roll
	-- swap fast, then slower and slower (0.08 s -> 0.4 s) until the final one
	task.spawn(function()
		local cycle, total, i = ev.cycle or {}, ev.time or 4.2, 0
		local elapsed = 0
		while elapsed < total - 0.05 and rolls[spot] == roll do
			i += 1
			local key = cycle[(i - 1) % math.max(#cycle, 1) + 1]
			if roll.model then
				roll.model:Destroy()
			end
			roll.model = key and floatModel(key)
			Sfx.play("BoxTick", spot.Position)
			if v.fx then
				v.fx.tick()
			end
			local gap = 0.08 + 0.32 * (elapsed / total) ^ 2
			elapsed += gap
			task.wait(gap)
		end
		if rolls[spot] ~= roll then
			-- ended under us (Take/Expire/Crow): never leave the last cycling gun floating
			if roll.model then
				roll.model:Destroy()
				roll.model = nil
			end
			return
		end
		if roll.model then
			roll.model:Destroy()
			roll.model = nil
		end
		if ev.final == "Crow" then
			roll.crowed = true
			crow(v, v.rise.Position + Vector3.new(0, 1, 0))
		else
			roll.model = floatModel(ev.final)
			Sfx.play("BoxReveal", spot.Position)
			if v.fx then
				local cfg = Weapons[ev.final]
				v.fx.reveal(v.rise.Position + Vector3.new(0, RISE, 0), cfg and cfg.Wonder and Color3.fromRGB(120, 235, 255) or nil)
			end
		end
	end)
end

function handlers.Offer(ev)
	local spot = spotByName(ev.spot)
	local roll = spot and rolls[spot]
	if roll then
		roll.offer = true
	end
end

function handlers.Take(ev)
	local spot = spotByName(ev.spot)
	if spot then
		endRoll(spot, false)
	end
end

function handlers.Expire(ev)
	local spot = spotByName(ev.spot)
	if spot then
		endRoll(spot, true)
	end
end

function handlers.Crow(ev)
	-- the crow bursts out at the end of the roll; the server's Crow often lands before the client's cycle loop
	-- ends, so it clears the last gun and bursts here if the loop hasn't. The lid stays up while the box leaves
	local spot = spotByName(ev.spot)
	local roll = spot and rolls[spot]
	if roll then
		rolls[spot] = nil
		if roll.model then
			roll.model:Destroy()
			roll.model = nil
		end
		local v = spots[spot]
		if v and v.rise and not roll.crowed then
			roll.crowed = true
			crow(v, v.rise.Position + Vector3.new(0, 1, 0))
		end
	end
end

function handlers.Move(ev)
	local spot = spotByName(ev.from)
	local v = spot and spots[spot]
	if not v then
		return
	end
	v.moving = true -- Active turns false right behind this event: the lift below ends with show()
	Sfx.play("ChainLift", spot.Position)
	if v.fx then
		v.fx.destroy()
		v.fx = nil
	end
	-- rise on its chains into the dark, then a burst of feathers and it's gone
	local m, start = v.model, os.clock()
	local from = m:GetPivot()
	local lift = math.min((ev.time or 8) * 0.45, 3.5)
	local fx = BoxLift.start(spot.Position, from, m:GetExtentsSize())
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = math.min((os.clock() - start) / lift, 1)
		local cf = from * CFrame.new(math.sin(t * 9) * 0.15 * t, 22 * t * t, 0) * CFrame.Angles(0, 0, math.sin(t * 7) * 0.08)
		m:PivotTo(cf)
		fx.update(cf, t)
		if t >= 1 then
			conn:Disconnect()
			fx.finish(cf.Position)
			crow(v, cf.Position)
			show(spot) -- Active is false by now: back to the bare pallet
		end
	end)
end

function handlers.Land(ev)
	local spot = spotByName(ev.spot)
	if not spot then
		return
	end
	local v = show(spot)
	if not v then
		return
	end
	local m = v.model
	local rest = m:GetPivot()
	m:PivotTo(rest * CFrame.new(0, 8, 0))
	local start = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = math.min((os.clock() - start) / 0.45, 1)
		m:PivotTo(rest * CFrame.new(0, 8 * (1 - t * t), 0))
		if t >= 1 then
			conn:Disconnect()
			Sfx.play("BoxThud", spot.Position)
		end
	end)
end

-- the TAKE prompt is for the buyer only (the server refuses anyone else anyway): Box sets Kind + Buyer on the prompt
local function watchPrompt(spot)
	local function update(prompt)
		local buyer = prompt:GetAttribute("Buyer") or spot:GetAttribute("Buyer")
		prompt.Enabled = prompt:GetAttribute("Kind") ~= "BoxTake" or buyer == player.UserId
	end
	local function watch(d)
		if d:IsA("ProximityPrompt") then
			d:GetAttributeChangedSignal("Kind"):Connect(function()
				update(d)
			end)
			d:GetAttributeChangedSignal("Buyer"):Connect(function()
				update(d)
			end)
			update(d)
		end
	end
	for _, d in spot:GetDescendants() do
		watch(d)
	end
	spot.DescendantAdded:Connect(watch)
end

function MysteryBox.start()
	task.spawn(function()
		local map = workspace:WaitForChild("Map", 60)
		local level = map and map:WaitForChild("Level1", 60)
		local folder = level and level:WaitForChild("Box", 60)
		if not folder then
			return
		end
		ReplicatedStorage:WaitForChild("Models"):WaitForChild("MysteryBox", 60)
		local function add(spot)
			if spot:IsA("BasePart") and spot.Name:match("^BoxSpot_") then
				show(spot)
				watchPrompt(spot)
				spot:GetAttributeChangedSignal("Active"):Connect(function()
					-- Land/Move animate the change themselves; this catches joins mid-match and resets
					local v = spots[spot]
					if not rolls[spot] and not (v and v.moving and not spot:GetAttribute("Active")) then
						show(spot)
					end
				end)
			end
		end
		for _, spot in folder:GetChildren() do
			add(spot)
		end
		folder.ChildAdded:Connect(add)
		Net.on("Box", function(ev)
			local fn = type(ev) == "table" and handlers[ev.kind]
			if fn then
				fn(ev)
			end
		end)
		-- the live box breathes: "?" marks and light pulse slowly
		local roostAt = 0
		RunService.Heartbeat:Connect(function(frameDt)
			local now = os.clock()
			if now >= roostAt then
				roostAt = now + 0.3
				nearRoosts()
			end
			local pulse = 0.5 + 0.5 * math.sin(now * 1.6)
			local camAt = workspace.CurrentCamera.CFrame.Position
			for spot, v in spots do
				-- (perf pass 2026-12-03) a box far off breathes 4 times a second, not every frame (its light beams
				-- fade over seconds; from there nobody tells); a roll always runs every frame
				local dt = frameDt
				if not rolls[spot] and (spot.Position - camAt).Magnitude > FAR_BOX then
					if now - (v.slowAt or 0) < 0.25 then
						continue
					end
					dt = math.min(now - (v.slowAt or now), 0.5)
					v.slowAt = now
				else
					v.slowAt = now
				end
				if v.marks then
					for _, t in v.marks do
						t.TextTransparency = 0.05 + 0.25 * pulse
					end
				end
				if v.fx then
					v.fx.step(now, dt)
				end
				local roll = rolls[spot]
				if roll and v.rise then
					placeFloat(v, roll, now)
				end
			end
		end)
	end)
end

return MysteryBox
