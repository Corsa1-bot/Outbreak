-- Mystery box visuals (the server runs the rolls: remote "Box", spots in Workspace.Map.Level1.Box).
-- Each BoxSpot_<Name> anchor shows the crate (ReplicatedStorage.Models.MysteryBox, built from box-kit.js) while
-- Active, else the crow's roost (BoxEmptyMesh); the live one leaks light at its seams, has a tall faint glow and "?" marks (BoxFX).
-- Open: the lid swings up, gold light spills out, a hum swells and gun models rise ~1.5 and spin while they cycle
-- (fast -> slow over the event's time). Offer: the last one bobs + spins, the TAKE prompt shows for the buyer only.
-- Take / Expire: it's gone / sinks back, the lid shuts. The light, beam, glow, room lamps and the per-rarity reveal
-- (common pop .. legendary eruption + shake) are World/BoxFX + BoxThemes; this file runs the lid, the guns and the timing. Crow: a crow bursts out cawing. Move: the crate lifts away
-- on its chains into the dark and bursts into feathers. Land: it drops onto the new spot with a thud.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = require(script.Parent.Parent.Net)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local BoxLift = require(script.Parent.BoxLift)
local Fx = require(script.Parent.Parent.FX.Fx)
local BoxFX = require(script.Parent.BoxFX)
local BoxThemes = require(script.Parent.BoxThemes)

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
local function swingLid(v, to, time, ease)
	if v.swing then
		v.swing:Disconnect()
	end
	local from, start = v.angle or 0, os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = math.min((os.clock() - start) / time, 1)
		setLid(v, from + (to - from) * (ease and ease(t) or 1 - (1 - t) ^ 3))
		if t >= 1 then
			conn:Disconnect()
			v.swing = nil
		end
	end)
	v.swing = conn
end

-- the lid kicked open: past its stop and back (back-out ease)
local function kickEase(t)
	local u = t - 1
	return 1 + 2.9 * u * u * u + 1.9 * u * u
end

-- anticipation: the shut lid rattles on its hinge for `time` s, harder toward the kick
local function rattleLid(v, time)
	if v.swing then
		v.swing:Disconnect()
	end
	local start = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = math.min((os.clock() - start) / time, 1)
		setLid(v, math.rad(3) * math.abs(math.sin(t * 46)) * t)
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
		-- the shut lid's top surface: the beam stands on it (never through the crate)
		local lidTop
		local lidG = model:FindFirstChild("Lid")
		if lidG and lidG:IsA("Model") then
			local bc, bs = lidG:GetBoundingBox()
			lidTop = bc.Position.Y + bs.Y / 2 - spot.Position.Y
		elseif lidG and lidG:IsA("BasePart") then
			lidTop = lidG.Position.Y + lidG.Size.Y / 2 - spot.Position.Y
		end
		v.fx = BoxFX.new(spot.CFrame, 7, 2.6, crate and math.max(v.hinge.Position.Y - spot.Position.Y, 1.6) or 2, light, v.marks, lidTop)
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

local function placeFloat(v, roll, now, dt)
	if not (roll.model and roll.model.Parent) then
		return
	end
	local t = now - roll.start
	local up = RISE * math.min(t / 0.6, 1)
	local bob = roll.offer and math.sin(now * 2.2) * 0.12 or 0
	-- the revealed gun's own move (BoxThemes spin / lift): up out of the box, an overshoot, a spin that winds down
	local spin = 1
	if roll.revealAt and roll.th then
		local r = now - roll.revealAt
		up += -0.8 * (1 - math.min(r / 0.3, 1)) ^ 2 + roll.th.lift * (r < 1.2 and math.sin(r / 1.2 * math.pi) or 0)
		spin += roll.th.spin * math.exp(-2.2 * r)
	end
	roll.ang = (roll.ang or now * SPIN) + SPIN * spin * dt
	local cf = v.rise * CFrame.new(0, up + bob, 0) * CFrame.Angles(0, roll.ang, 0) * CFrame.Angles(0, 0, math.rad(8))
	-- centre the gun on its own bounds (the kit origin is the grip)
	local box = roll.model:GetBoundingBox()
	local pivot = roll.model:GetPivot()
	roll.model:PivotTo(cf * box:ToObjectSpace(pivot))
end

local function endRoll(spot, sink)
	local roll = rolls[spot]
	rolls[spot] = nil
	local v = spots[spot]
	if v and v.fx then
		v.fx.endOffer()
	end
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
	local total = ev.time or 4.2
	local crowed = ev.final == "Crow"
	local th = BoxThemes.of(not crowed and ev.final or nil)
	local pause = crowed and 0 or th.pause
	local mine = ev.buyer == player
	local roll = { start = os.clock(), total = total }
	rolls[spot] = roll
	if v.fx then
		v.fx.open(true)
	end
	-- ANTICIPATION (0.22 s): the lid rattles, then KICKS open; then the guns cycle fast -> slow (0.08 -> 0.4 s) and the
	-- build rises (BoxFX k); a rarer gun gets a charged pause (BoxThemes pause) before it shows, right on `total`
	rattleLid(v, 0.22)
	Sfx.play("BoxOpen", spot.Position)
	task.spawn(function()
		task.wait(0.22)
		if rolls[spot] ~= roll then
			return
		end
		swingLid(v, LID_OPEN, 0.45, kickEase)
		Sfx.play("BoxHum", spot.Position)
		if v.fx then
			v.fx.kick()
		end
		local cycle, i = ev.cycle or {}, 0
		local spinEnd = total - pause
		while os.clock() - roll.start < spinEnd - 0.05 and rolls[spot] == roll do
			while RunService:IsStudio() and workspace:GetAttribute("DevBoxFreeze") do
				task.wait(0.1) -- Studio stills: hold the cycling gun too (it swapped away under a frozen frame)
			end
			i += 1
			local key = cycle[(i - 1) % math.max(#cycle, 1) + 1]
			if roll.model then
				roll.model:Destroy()
			end
			roll.model = key and floatModel(key)
			local w = (os.clock() - roll.start) / total
			local tick = Sfx.play("BoxTick", spot.Position)
			if typeof(tick) == "Instance" and tick:IsA("Sound") then
				tick.PlaybackSpeed *= 1 + 0.25 * w * w
			end
			if v.fx then
				v.fx.tick()
			end
			task.wait(math.min(0.08 + 0.32 * (w * total / spinEnd) ^ 2, math.max(spinEnd - (os.clock() - roll.start), 0.03)))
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
		-- the charged pause: the box empty and dark, drawing in
		local left = total - (os.clock() - roll.start)
		if pause > 0 and left > 0.05 and v.fx then
			v.fx.windup(ev.final, mine, left)
		end
		if left > 0 then
			task.wait(left)
		end
		if rolls[spot] ~= roll then
			return
		end
		if crowed then
			roll.crowed = true
			crow(v, v.rise.Position + Vector3.new(0, 1, 0))
		else
			roll.model = floatModel(ev.final)
			roll.revealAt, roll.th = os.clock(), th
			if v.fx then
				v.fx.reveal(v.rise.Position + Vector3.new(0, RISE, 0), ev.final, mine)
				if roll.offer then
					v.fx.offer(roll.model, ev.final)
				end
			end
		end
	end)
end

function handlers.Offer(ev)
	local spot = spotByName(ev.spot)
	local roll = spot and rolls[spot]
	if roll then
		roll.offer = true
		local v = spots[spot]
		-- the reveal usually lands first; if this beat it there, the reveal starts the linger itself
		if roll.revealAt and v and v.fx then
			v.fx.offer(roll.model, ev.gun)
		end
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
		if v.fx then
			v.fx.follow(cf * from:ToObjectSpace(spot.CFrame)) -- the beam rides up with the crate
		end
		if t >= 1 then
			conn:Disconnect()
			if v.fx then
				v.fx.destroy()
				v.fx = nil
			end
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

-- The TAKE prompt is the buyer's only: the server refuses anyone else (Services/Box take) and teammates see it marked
-- NOT YOURS (UI/ActionPrompt, from the prompt's Kind + Buyer attrs). (A client-side prompt.Enabled toggle used to hide
-- it, but the server's Enabled = true replicated right after the attrs and won, so teammates saw a live TAKE prompt.)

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
		-- the live box breathes (BoxFX.step: beam, light, "?" marks, emitters, hum); a roll feeds its build
		local roostAt = 0
		local studio = RunService:IsStudio()
		RunService.Heartbeat:Connect(function(frameDt)
			-- Studio stills: workspace DevBoxFreeze holds the box (beam, glow, gun); with DevFxFreeze (Kit timelines) and
			-- emitter TimeScale 0 it freezes a reveal frame (tools/review/box_cam.luau)
			if studio and workspace:GetAttribute("DevBoxFreeze") then
				return
			end
			local now = os.clock()
			if now >= roostAt then
				roostAt = now + 0.3
				nearRoosts()
			end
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
				local roll = rolls[spot]
				if v.fx then
					if roll and roll.total and not roll.revealAt then
						v.fx.build(math.clamp((now - roll.start) / roll.total, 0, 1) ^ 1.6)
					end
					v.fx.step(now, dt)
				end
				if roll and v.rise then
					placeFloat(v, roll, now, dt)
				end
			end
		end)
	end)
end

return MysteryBox
