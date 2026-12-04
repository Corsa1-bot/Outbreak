-- The Last Stop bunker, client side (user 2026-12-04; server Services/Bunker, Config/Bunker):
--   workspace attr BunkerAlarm: the two beacons spin red (a SpotLight pair + a visible beam fan on a local rotor, the
--     dome lit) and the siren wails once every SirenGap s, never constantly.
--   remote "Bunker" { kind = "Radio", key }: the radio call, through UI/RoundIntro.radio (panel + subtitle).
--   Door attrs Health / MaxHealth / Armed: a health bar over the door within BarRange; hits clang and spark, and the
--     leaves shudder once it's low.
--   workspace attr BunkerBreachAt: the breach (shudder, flash + boom, dust, sparks, debris, the right leaf slams in on
--     its hinge, the left one tears off and lands on the stairs). A late joiner gets the end pose; cleared = put back.
-- The door and beacon models stream atomically (Build/BunkerBuild); they are looked up again if they stream back in.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config.Bunker)
local Net = require(script.Parent.Parent.Net)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Fx = require(script.Parent.Parent.FX.Fx)
local Theme = require(script.Parent.Parent.UI.Theme)
local RoundIntro = require(script.Parent.Parent.UI.RoundIntro)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)

local player = Players.LocalPlayer
local rng = Random.new()

local RED = Color3.fromRGB(255, 34, 24)
local DOME_OFF = Color3.fromRGB(92, 22, 18)
local BEACON_NEAR = 320 -- the rotors spin within this distance of the camera (perf)
local SY, DW, LEAF_H = 1.0, 4.1, 8.0 -- mirrors Build/BunkerBuild (prop-local)
local RISE, RUN, Z0 = 0.739, 1.1, 5.0

-- the radio calls: subtitle chunks + spoken stretches measured off tools/vo/out/RadioBunker*.ogg (voice from 0.22 s)
local LINES = {
	Power = {
		Sound = "RadioBunkerPower",
		Chunks = {
			{ 0.22, "Power's back." },
			{ 1.94, "There's an old government bunker past the drive-in." },
			{ 5.22, "Whatever's down there, you'll want it. Get to it." },
		},
		Words = { { 0.22, 0.96 }, { 1.94, 4.3 }, { 5.22, 6.16 }, { 6.34, 6.98 }, { 7.92, 8.56 } },
		VoiceEnd = 8.56,
	},
	Near = {
		Sound = "RadioBunkerNear",
		Chunks = {
			{ 0.22, "That's the one." },
			{ 1.94, "Door's sealed tight." },
			{ 3.9, "Shoot it. Break it open." },
		},
		Words = { { 0.22, 1.06 }, { 1.94, 2.96 }, { 3.9, 4.52 }, { 5.44, 6.22 } },
		VoiceEnd = 6.22,
	},
}

local Bunker = {}

local state = {
	root = nil, -- Structure.Bunker
	door = nil, -- its Door model (as streamed in now)
	home = {}, -- [part] = server CFrame of every door part (taken before we move any)
	beacons = {}, -- [Beacon model] = { rotor, base, dome parts, lights, beams }
	posed = false, -- the leaves are in their broken pose
	shake = 0, -- os.clock() until which a low door shudders
}

local function head(): CFrame?
	local root = state.root
	return root and root.WorldPivot
end

-- BEACONS -------------------------------------------------------------------------------------------------------------
local function makeRotor(beacon: Model)
	local domes = {}
	for _, d in beacon:GetDescendants() do
		if d:IsA("BasePart") and d.Name:find("Glow") then
			table.insert(domes, d)
		end
	end
	local centre = (#domes > 0 and domes[1].Position) or beacon:GetPivot().Position + Vector3.new(0, 0.6, 0)
	local rotor = Instance.new("Part")
	rotor.Name = "BunkerRotor"
	rotor.Anchored, rotor.CanCollide, rotor.CanQuery, rotor.CanTouch = true, false, false, false
	rotor.Transparency, rotor.Size = 1, Vector3.one * 0.3
	rotor.CFrame = CFrame.new(centre)
	local lights, beams = {}, {}
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local s = Instance.new("SpotLight")
		s.Face, s.Color, s.Brightness, s.Range, s.Angle, s.Shadows, s.Enabled = face, RED, 0, 40, 34, false, true
		s.Parent = rotor
		table.insert(lights, s)
	end
	local glow = Instance.new("PointLight")
	glow.Color, glow.Brightness, glow.Range, glow.Shadows = RED, 0, 10, false
	glow.Parent = rotor
	table.insert(lights, glow)
	-- the visible fan: a beam out each side, wide and fading at its far end (reads as a swept light cone in the mist)
	local a0 = Instance.new("Attachment")
	a0.Parent = rotor
	for _, dir in { -1, 1 } do
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.6, dir * 16)
		a1.Parent = rotor
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = a0, a1
		b.Width0, b.Width1, b.FaceCamera, b.LightEmission, b.LightInfluence = 0.4, 5, true, 1, 0
		b.Color = ColorSequence.new(RED)
		-- (Play check: at 0.55 the fans washed the whole screen pink up close)
		b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.72), NumberSequenceKeypoint.new(0.6, 0.92), NumberSequenceKeypoint.new(1, 1) })
		b.Segments, b.Enabled = 4, false
		b.Parent = rotor
		table.insert(beams, b)
	end
	rotor.Parent = Fx.folder
	local rec = { rotor = rotor, base = CFrame.new(centre), domes = domes, lights = lights, beams = beams, on = nil,
		phase = (beacon:GetAttribute("Side") or 1) > 0 and math.pi / 2 or 0 }
	state.beacons[beacon] = rec
	beacon.Destroying:Once(function()
		rotor:Destroy()
		state.beacons[beacon] = nil
	end)
	return rec
end

local function setBeacon(rec, on: boolean)
	if rec.on == on then
		return
	end
	rec.on = on
	for _, d in rec.domes do
		d.Material = on and Enum.Material.Neon or Enum.Material.Glass
		d.Color = on and RED or DOME_OFF
	end
	for _, l in rec.lights do
		TweenService:Create(l, TweenInfo.new(on and 0.6 or 0.3), { Brightness = on and (l:IsA("SpotLight") and 4 or 1.6) or 0 }):Play()
	end
	for _, b in rec.beams do
		b.Enabled = on
	end
end

-- SIREN ---------------------------------------------------------------------------------------------------------------
local sirenGen = 0
local function wail()
	local h = head()
	if not h then
		return
	end
	local s = Sfx.play("BunkerSiren", (h * CFrame.new(0, 13, 0)).Position)
	if s then
		-- one rise and fall: fade the tail out instead of a hard cut
		task.delay(4.6, function()
			if s.Parent then
				TweenService:Create(s, TweenInfo.new(1.4, Enum.EasingStyle.Sine), { Volume = 0 }):Play()
			end
		end)
	end
end

local function sirenLoop()
	sirenGen += 1
	local my = sirenGen
	task.spawn(function()
		task.wait(0.6) -- the first wail right as the beacons start
		while sirenGen == my and workspace:GetAttribute("BunkerAlarm") and not workspace:GetAttribute("BunkerBreachAt") do -- quiet once it is open (the beacons keep turning)
			wail()
			task.wait(rng:NextNumber(Config.SirenGap[1], Config.SirenGap[2]))
		end
	end)
end

-- HEALTH BAR ----------------------------------------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "BunkerDoor"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 2
gui.Parent = player:WaitForChild("PlayerGui")

local bar = Instance.new("Frame")
bar.AnchorPoint = Vector2.new(0.5, 1)
bar.Size = UDim2.fromOffset(250, 40)
bar.BackgroundTransparency = 1
bar.Visible = false
bar.Parent = gui
local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Size = UDim2.new(1, 0, 0, 20)
title.FontFace = Theme.Font
title.TextSize = 18
title.TextColor3 = Theme.Text
title.TextStrokeTransparency = 0.5
title.Text = "BUNKER DOOR"
title.Parent = bar
local track = Instance.new("Frame")
track.Position = UDim2.fromOffset(0, 24)
track.Size = UDim2.new(1, 0, 0, 12)
track.BackgroundColor3 = Theme.Ink
track.BackgroundTransparency = 0.25
track.BorderSizePixel = 0
track.Parent = bar
local stroke = Instance.new("UIStroke")
stroke.Color, stroke.Thickness, stroke.Transparency = Theme.Khaki, 1.2, 0.45
stroke.Parent = track
local lag = Instance.new("Frame") -- the chunk just lost, draining after the fill (reads every hit)
lag.Size = UDim2.fromScale(1, 1)
lag.BackgroundColor3 = Color3.fromRGB(250, 226, 170)
lag.BorderSizePixel = 0
lag.Parent = track
local fill = Instance.new("Frame")
fill.Size = UDim2.fromScale(1, 1)
fill.BackgroundColor3 = Theme.Alert
fill.BorderSizePixel = 0
fill.Parent = track

local lastShare = 1
local function showHealth(door: Model)
	local max = door:GetAttribute("MaxHealth") or 1
	local share = math.clamp((door:GetAttribute("Health") or 0) / math.max(1, max), 0, 1)
	if share < lastShare then
		fill.Size = UDim2.fromScale(share, 1)
		TweenService:Create(lag, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.15), { Size = UDim2.fromScale(share, 1) }):Play()
	else
		fill.Size, lag.Size = UDim2.fromScale(share, 1), UDim2.fromScale(share, 1)
	end
	lastShare = share
end

-- DOOR HITS -----------------------------------------------------------------------------------------------------------
local sparks = Fx.emitter({
	Texture = "rbxasset://textures/particles/sparkles_main.dds",
	Color = ColorSequence.new(Color3.fromRGB(255, 214, 140), Color3.fromRGB(255, 120, 40)),
	LightEmission = 1,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22), NumberSequenceKeypoint.new(1, 0) }),
	Lifetime = NumberRange.new(0.25, 0.6),
	Speed = NumberRange.new(14, 30),
	SpreadAngle = Vector2.new(55, 55),
	Acceleration = Vector3.new(0, -60, 0),
	Drag = 2,
})
local dust = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(120, 114, 104)),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 9) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(1.6, 3.2),
	Speed = NumberRange.new(6, 18),
	SpreadAngle = Vector2.new(70, 70),
	Drag = 3,
	RotSpeed = NumberRange.new(-40, 40),
	Rotation = NumberRange.new(0, 360),
	Acceleration = Vector3.new(0, 2, 0),
})

local hitAt = 0
local function onHit(door: Model)
	local hit = door.PrimaryPart
	if not hit or os.clock() - hitAt < 0.07 then
		return
	end
	hitAt = os.clock()
	local h = head()
	local out = h and -h.LookVector or Vector3.zAxis -- the face toward the lot (prop -Z)
	local at = hit.CFrame * CFrame.new(rng:NextNumber(-DW + 0.4, DW - 0.4), rng:NextNumber(-4, 4), -0.32)
	Sfx.play("BunkerDoorHit", at.Position)
	Fx.burst(sparks, at.Position, out, 5)
	if lastShare < 0.3 then
		state.shake = os.clock() + 0.12
	end
end

-- LEAVES --------------------------------------------------------------------------------------------------------------
local function leaf(name: string): Model?
	local door = state.door
	return door and door:FindFirstChild(name)
end

local function remember(door: Model)
	table.clear(state.home)
	for _, p in door:GetDescendants() do
		if p:IsA("BasePart") then
			state.home[p] = p.CFrame
		end
	end
end

-- move a leaf as one piece: from its home pivot to `to` (both world), every part keeps its offset
local function place(m: Model, homePivot: CFrame, to: CFrame)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and state.home[p] then
			p.CFrame = to * homePivot:ToObjectSpace(state.home[p])
		end
	end
end

-- a leaf's home pivot from the remembered parts (its WorldPivot is the hinge as built, stable across streaming)
local function pivotOf(m: Model): CFrame
	return m:GetPivot()
end

-- the end poses (prop-local): the right leaf hangs ~80 deg in on its hinge, sagged; the left one lies on the stairs
local function rightPose(hinge: CFrame, a: number): CFrame
	return hinge * CFrame.Angles(0, math.rad(80) * a, 0) * CFrame.Angles(0, 0, math.rad(-5) * a) + Vector3.new(0, -0.35 * a, 0)
end
local SLOPE = math.atan(RISE / RUN)
local function leftRest(h: CFrame): CFrame
	-- the leaf's centre on the stair slope, top pointing down the flight, a little skewed toward the middle
	local zc = Z0 + 0.6 + (LEAF_H / 2) * math.cos(SLOPE)
	local yc = SY - (zc - Z0) * RISE / RUN + 0.35
	return h * CFrame.new(-1.3, yc, zc) * CFrame.Angles(0, math.rad(9), 0) * CFrame.Angles(math.pi / 2 + SLOPE, 0, 0)
end

local homes = {} -- [leaf] = its home pivot and its home centre frame
local function homeOf(m: Model)
	local rec = homes[m]
	if not rec then
		local pivot = pivotOf(m)
		local sum, n = Vector3.zero, 0
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and state.home[p] then
				sum += state.home[p].Position
				n += 1
			end
		end
		rec = { pivot = pivot, centre = CFrame.new(if n > 0 then sum / n else pivot.Position) * pivot.Rotation }
		homes[m] = rec
	end
	return rec
end

local function restore()
	for p, cf in state.home do
		if p.Parent then
			p.CFrame = cf
		end
	end
	state.posed = false
end

-- t = 0..1 of the throw (0 = home)
local function poseLeaves(t: number, tear: number)
	local h = head()
	if not h then
		return
	end
	local r, l = leaf("LeafR"), leaf("LeafL")
	if r then
		local home = homeOf(r)
		place(r, home.pivot, rightPose(home.pivot, t))
	end
	if l then
		local home = homeOf(l)
		-- along an arc from its home centre to its rest on the stairs, turning as it goes
		local rest = leftRest(h)
		local from = home.centre
		local pos = from.Position:Lerp(rest.Position, tear) + Vector3.new(0, math.sin(tear * math.pi) * 2.2, 0)
		local rot = from.Rotation:Lerp(rest.Rotation, math.min(1, tear * 1.15))
		local centreNow = CFrame.new(pos) * rot
		place(l, home.pivot, centreNow * home.centre:ToObjectSpace(home.pivot))
	end
end

local function finalPose()
	poseLeaves(1, 1)
	state.posed = true
end

local function debris(at: Vector3, inward: Vector3)
	for _ = 1, 14 do
		local p = Instance.new("Part")
		p.Size = Vector3.new(rng:NextNumber(0.3, 1.1), rng:NextNumber(0.2, 0.7), rng:NextNumber(0.3, 1.1))
		p.Material = rng:NextNumber() < 0.5 and Enum.Material.Concrete or Enum.Material.CorrodedMetal
		p.Color = rng:NextNumber() < 0.5 and Color3.fromRGB(128, 124, 116) or Color3.fromRGB(88, 96, 82)
		p.CFrame = CFrame.new(at + Vector3.new(rng:NextNumber(-3, 3), rng:NextNumber(-3, 4), 0)) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
		p.CanQuery, p.CanTouch, p.CastShadow = false, false, false
		p.Parent = Fx.folder
		local out = (rng:NextNumber() < 0.65 and inward or -inward) * rng:NextNumber(14, 34)
		p.AssemblyLinearVelocity = out + Vector3.new(rng:NextNumber(-10, 10), rng:NextNumber(6, 22), rng:NextNumber(-10, 10))
		p.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-12, 12), rng:NextNumber(-12, 12), rng:NextNumber(-12, 12))
		task.delay(3.5, function()
			TweenService:Create(p, TweenInfo.new(1), { Transparency = 1 }):Play()
			task.delay(1.05, p.Destroy, p)
		end)
	end
end

local function breach(fresh: boolean)
	local door, h = state.door, head()
	if not door or not h then
		return
	end
	if not fresh then
		finalPose()
		return
	end
	bar.Visible = false
	local hit = door.PrimaryPart
	local centre = hit and hit.Position or (h * CFrame.new(0, SY + LEAF_H / 2, 0.95)).Position
	local out, inward = -h.LookVector, h.LookVector
	task.spawn(function()
		-- 1. the leaves buckle: a hard shudder, sparks spitting from the seam
		Sfx.play("MetalCreak", centre)
		local t0 = os.clock()
		while os.clock() - t0 < 0.28 do
			for _, name in { "LeafL", "LeafR" } do
				local m = leaf(name)
				if m then
					local home = homeOf(m)
					place(m, home.pivot, home.pivot * CFrame.Angles(rng:NextNumber(-0.035, 0.035), rng:NextNumber(-0.05, 0.05), rng:NextNumber(-0.02, 0.02)))
				end
			end
			Fx.burst(sparks, centre + h.UpVector * rng:NextNumber(-4, 4) + out * 0.4, out, 4)
			task.wait(0.03)
		end
		-- 2. the blow: boom, flash, dust, sparks, chunks
		Sfx.play("BunkerBreach", centre)
		Sfx.play("BunkerBreachBoom", centre)
		local flash = Instance.new("PointLight")
		flash.Color, flash.Brightness, flash.Range, flash.Shadows = Color3.fromRGB(255, 176, 96), 9, 42, false
		local holder = Instance.new("Attachment")
		holder.Parent = Fx.host
		holder.WorldPosition = centre + out * 2
		flash.Parent = holder
		TweenService:Create(flash, TweenInfo.new(0.7, Enum.EasingStyle.Quad), { Brightness = 0 }):Play()
		task.delay(0.8, holder.Destroy, holder)
		Fx.burst(dust, centre + out * 1, out, 26)
		Fx.burst(dust, centre + inward * 3, inward, 18)
		Fx.burst(sparks, centre, out, 60)
		debris(centre, inward)
		local cam = workspace.CurrentCamera
		local d = cam and (cam.CFrame.Position - centre).Magnitude or 999
		if d < 60 then
			local k = 1 - d / 60
			FirstPerson.kick(-2.6 * k, rng:NextNumber(-1, 1) * k, 2 * k)
		end
		-- 3. the leaves go: right slams in on its hinge, left tears free and tumbles onto the stairs
		local t1 = os.clock()
		local landed = false
		while true do
			local a = math.min(1, (os.clock() - t1) / 0.55)
			local b = math.min(1, (os.clock() - t1) / 0.85)
			local swing = 1 - (1 - a) ^ 3 + math.sin(a * math.pi) * 0.12
			local tear = b * b
			poseLeaves(swing, tear)
			if b >= 1 and not landed then
				landed = true
				local rest = leftRest(h).Position
				Sfx.play("CrateSlam", rest)
				Fx.burst(dust, rest, Vector3.yAxis, 10)
			end
			if a >= 1 and b >= 1 then
				break
			end
			RunService.RenderStepped:Wait()
		end
		finalPose()
		-- 4. dust hangs in the opening a while
		local att = Instance.new("Attachment")
		att.Parent = Fx.host
		att.WorldCFrame = Fx.facing(centre, out)
		local hang = dust:Clone()
		hang.Rate, hang.Speed, hang.Enabled = 5, NumberRange.new(1, 4), true
		hang.Parent = att
		task.delay(6, function()
			hang.Enabled = false
			task.delay(4, att.Destroy, att)
		end)
	end)
end

-- PACK-A-PUNCH (placeholder): the prompt shows this player's price for the weapon in hand (attrs set locally)
local function papPrompt(): ProximityPrompt?
	local machine = state.root and state.root:FindFirstChild("PackAPunch")
	return machine and machine:FindFirstChildWhichIsA("ProximityPrompt", true)
end
local function papRefresh()
	local prompt = papPrompt()
	if not prompt then
		return
	end
	local name = player:GetAttribute("Weapon")
	local level = type(name) == "string" and name ~= "" and (player:GetAttribute("Level_" .. name) or 1)
	local cost = level and Config.PapCost[level + 1]
	prompt:SetAttribute("Cost", cost)
	prompt:SetAttribute("Label", cost and "UPGRADE WEAPON" or "MAX LEVEL")
	prompt.ObjectText = cost and ("PACK-A-PUNCH " .. (level + 1 == 2 and "II" or "III")) or "FULLY UPGRADED"
end
local papWatch = nil
local function watchWeapon()
	if papWatch then
		papWatch:Disconnect()
	end
	local name = player:GetAttribute("Weapon")
	papWatch = type(name) == "string" and name ~= "" and player:GetAttributeChangedSignal("Level_" .. name):Connect(papRefresh) or nil
	papRefresh()
end

-- STATE ---------------------------------------------------------------------------------------------------------------
local function acquire()
	local level = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Level1")
	local structure = level and level:FindFirstChild("Structure")
	local root = structure and structure:FindFirstChild("Bunker")
	state.root = root
	local door = root and root:FindFirstChild("Door")
	if door ~= state.door then
		state.door = door
		state.posed = false
		table.clear(homes)
		if door then
			remember(door)
			door:GetAttributeChangedSignal("Health"):Connect(function()
				if door == state.door and door:GetAttribute("Armed") then
					local before = lastShare
					showHealth(door)
					if lastShare < before then
						onHit(door)
					end
				end
			end)
			if workspace:GetAttribute("BunkerBreachAt") then
				finalPose()
			end
		end
	end
	local prompt = papPrompt()
	if prompt and prompt ~= state.pap then
		state.pap = prompt
		papRefresh()
	end
	if root then
		for _, b in root:GetChildren() do
			if b.Name == "Beacon" and b:IsA("Model") and not state.beacons[b] then
				makeRotor(b)
			end
		end
	end
end

function Bunker.start()
	Net.on("Bunker", function(data)
		if type(data) ~= "table" then
			return
		end
		if data.kind == "Radio" and LINES[data.key] then
			RoundIntro.radio(LINES[data.key])
		elseif data.kind == "Pap" and typeof(data.at) == "Vector3" then
			Sfx.play("BoxReveal", data.at) -- (placeholder upgrade cue until the real machine has its own)
			Fx.burst(sparks, data.at + Vector3.new(0, 2.5, 0), Vector3.yAxis, 24)
		end
	end)
	player:GetAttributeChangedSignal("Weapon"):Connect(watchWeapon)
	watchWeapon()
	workspace:GetAttributeChangedSignal("BunkerAlarm"):Connect(function()
		if workspace:GetAttribute("BunkerAlarm") then
			sirenLoop()
		else
			sirenGen += 1
		end
	end)
	if workspace:GetAttribute("BunkerAlarm") then
		sirenLoop()
	end
	workspace:GetAttributeChangedSignal("BunkerBreachAt"):Connect(function()
		acquire()
		local at = workspace:GetAttribute("BunkerBreachAt")
		if at then
			breach(workspace:GetServerTimeNow() - at < 4)
		else
			restore()
			lastShare = 1
		end
	end)
	task.spawn(function()
		while true do
			acquire()
			task.wait(1)
		end
	end)
	RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local alarm = workspace:GetAttribute("BunkerAlarm") == true
		local t = os.clock()
		for _, rec in state.beacons do
			local near = (rec.base.Position - cam.CFrame.Position).Magnitude < BEACON_NEAR
			setBeacon(rec, alarm and near)
			if rec.on then
				rec.rotor.CFrame = rec.base * CFrame.Angles(0, t * math.pi * 2 * Config.BeaconSpin + rec.phase, 0)
			end
		end
		-- the health bar: over the door, on screen, power on, door standing
		local door = state.door
		local hit = door and door.PrimaryPart
		local shown = false
		if hit and door:GetAttribute("Armed") and not workspace:GetAttribute("BunkerBreachAt") then
			local top = hit.Position + hit.CFrame.UpVector * (hit.Size.Y / 2 + 1.6)
			local d = (top - cam.CFrame.Position).Magnitude
			if d < Config.BarRange then
				local p, onScreen = cam:WorldToViewportPoint(top)
				if onScreen then
					shown = true
					bar.Position = UDim2.fromOffset(p.X, p.Y)
					local s = math.clamp(1.25 - d / Config.BarRange * 0.5, 0.75, 1.15)
					bar.Size = UDim2.fromOffset(250 * s, 40)
				end
			end
		end
		if shown and not bar.Visible then
			showHealth(door)
		end
		bar.Visible = shown
		-- a low door shudders on each hit
		if door and not state.posed and t < state.shake then
			for _, name in { "LeafL", "LeafR" } do
				local m = leaf(name)
				if m then
					local home = homeOf(m)
					place(m, home.pivot, home.pivot * CFrame.Angles(rng:NextNumber(-0.012, 0.012), rng:NextNumber(-0.02, 0.02), 0))
				end
			end
			state.wobbling = true
		elseif state.wobbling and not state.posed then
			state.wobbling = false
			restore()
		end
	end)
end

return Bunker
