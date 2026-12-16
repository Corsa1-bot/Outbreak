-- The Vault Cell's looks (Services/VaultCell runs the use; Config/VaultCell the timings). Everything follows the
-- machine's attrs, so a late joiner sees the right moment:
--   Idle: the round door stands OPEN, the tray out, the coolant low and icy, the screen says INSERT WEAPON.
--   Choosing: the screen asks for the pick, the lamp blinks.
--   Working (from StartAt): the gun lies on the tray, the tray slides in and the door swings shut -> SLAM, the bolts
--   ratchet home and COLD ICE DUST bursts out of the round seam; then the timer runs on the screen while the coolant
--   tubes fill in the element's colour, the porthole and the seam glow it, frost leaks from the seam, the amber lamp
--   spins, the hum + energy field play; then the door swings open in a cold fog blast with an element-coloured shock
--   shimmer, sparks and a flash, the tray slides out and the upgraded gun lifts out and floats, glowing.
--   Ready: the gun keeps floating (orbit trails) until its owner presses E; it then flies to them. The big screen
--     counts down Config.ClaimTime (red + ticking for the last 5 s); untaken -> Lost: the gun crumbles to sparks.
-- The build-up / release / ready VFX (arcs, coils, room lamps, alarm...) live in World/VaultCellFX.
-- The prompt is set per player here (price for the gun in hand; TAKE WEAPON for the owner when Ready; else hidden).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local KnifeSlot = require(ReplicatedStorage.Shared.Modules.KnifeSlot)
local Config = require(ReplicatedStorage.Shared.Config.VaultCell)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Fx = require(script.Parent.Parent.FX.Fx)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local VaultCellFX = require(script.Parent.VaultCellFX)
local Landmarks = require(script.Parent.Landmarks)

local VaultCell = {}

local player = Players.LocalPlayer
local IS_STUDIO = RunService:IsStudio()
local OPEN = math.rad(105) -- the door's resting swing
local ICE = Color3.fromRGB(143, 227, 255)
local AMBER = Color3.fromRGB(255, 160, 48)
local ROMAN = { "I", "II", "III" }
local IDLE_FILL = 0.14
local SEAL_R = 1.5 -- the door seam's radius when the kit has no SealRing size
local SEAM_POINTS = 24

-- cold dust: soft white-blue smoke that hugs the seam and sinks (cold air), and glitter flecks. Mostly self-lit: under
-- the amber lamps a lit cloud read as warm sand (review 2026-12-07)
local DUST = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(214, 236, 255), Color3.fromRGB(150, 196, 236)),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1.7) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(0.4, 0.6), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(1, 2), Speed = NumberRange.new(1.2, 3.2), Drag = 3.5, SpreadAngle = Vector2.new(14, 14),
	Acceleration = Vector3.new(0, -1.4, 0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40),
	LightEmission = 0.3, LightInfluence = 0.1,
})
local GLITTER = Fx.emitter({
	Texture = "rbxasset://textures/particles/sparkles_main.dds",
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.18), NumberSequenceKeypoint.new(1, 0) }),
	Transparency = NumberSequence.new(0.1, 1), Lifetime = NumberRange.new(0.6, 1.3), Speed = NumberRange.new(2, 7),
	Drag = 2, SpreadAngle = Vector2.new(35, 35), Acceleration = Vector3.new(0, -2, 0), LightEmission = 1, LightInfluence = 0,
})
local SPARKS = Fx.emitter({
	Texture = "rbxasset://textures/particles/sparkles_main.dds",
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) }),
	Transparency = NumberSequence.new(0, 1), Lifetime = NumberRange.new(0.4, 0.9), Speed = NumberRange.new(10, 22),
	Drag = 4, SpreadAngle = Vector2.new(70, 70), Acceleration = Vector3.new(0, -20, 0), LightEmission = 1, LightInfluence = 0,
})
local BUBBLES = Fx.emitter({
	Texture = "rbxasset://textures/particles/sparkles_main.dds",
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.08), NumberSequenceKeypoint.new(1, 0.14) }),
	Transparency = NumberSequence.new(0.2, 1), Lifetime = NumberRange.new(0.8, 1.6), Speed = NumberRange.new(1.5, 3),
	SpreadAngle = Vector2.new(6, 6), LightEmission = 1, LightInfluence = 0, LockedToPart = false,
})

local m -- state for the machine we drive, see acquire()

local function elementColor(): Color3
	local e = m and Config.Elements[m.model:GetAttribute("Element") or ""]
	return e and e.Color or ICE
end

local function serverNow()
	return workspace:GetServerTimeNow()
end

-- PROMPT --------------------------------------------------------------------------------------------------------------
local function refreshPrompt()
	local prompt = m and m.prompt
	if not prompt then
		return
	end
	local state = m.model:GetAttribute("State")
	if state == "Ready" then
		prompt.Enabled = m.model:GetAttribute("Owner") == player.UserId
		prompt:SetAttribute("Cost", nil)
		prompt:SetAttribute("Label", "TAKE WEAPON")
		prompt.ObjectText = "VAULT CELL"
		return
	end
	prompt.Enabled = state == "Idle"
	local gun = KnifeSlot.real(player)
	local mine = type(gun) == "string" and gun ~= ""
		and (player:GetAttribute("Slot1") == gun or player:GetAttribute("Slot2") == gun or KnifeSlot.key(player) == gun)
	local times = mine and (player:GetAttribute("Cell_" .. gun) or 0) or nil
	local cost = times and Config.Costs[times + 1]
	prompt:SetAttribute("Cost", cost)
	if not mine then
		prompt:SetAttribute("Label", "HOLD A WEAPON")
		prompt.ObjectText = "VAULT CELL"
	elseif not cost then
		prompt:SetAttribute("Label", "FULLY UPGRADED")
		prompt.ObjectText = "VAULT CELL III"
	else
		prompt:SetAttribute("Label", times == 0 and "INSERT WEAPON" or "UPGRADE AGAIN")
		prompt.ObjectText = "VAULT CELL " .. ROMAN[times + 1]
	end
end

local cellWatch
local function watchGun()
	if cellWatch then
		cellWatch:Disconnect()
		cellWatch = nil
	end
	local gun = KnifeSlot.real(player)
	if type(gun) == "string" and gun ~= "" then
		cellWatch = player:GetAttributeChangedSignal("Cell_" .. gun):Connect(refreshPrompt)
	end
	refreshPrompt()
end

-- BUILD THE CLIENT BITS -----------------------------------------------------------------------------------------------
local function anchorAll(model: Model)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		end
	end
end

local function attr(name: string, default: Vector3): Vector3
	local v = m.model:GetAttribute("M_" .. name)
	return typeof(v) == "Vector3" and v or default
end

local function setupScreen()
	local face = m.model:FindFirstChild("ScreenFace", true)
	if not (face and face:IsA("BasePart")) then
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "VaultScreen"
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0
	gui.Brightness = 2
	gui.CanvasSize = Vector2.new(320, 140)
	gui.Adornee = face
	gui.Parent = face
	local function label(y, h, size)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position, l.Size = UDim2.fromOffset(0, y), UDim2.new(1, 0, 0, h)
		l.FontFace = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold)
		l.TextSize = size
		l.TextColor3 = ICE
		l.Parent = gui
		return l
	end
	m.screenBig = label(18, 80, 74)
	m.screenSmall = label(98, 30, 24)
end

local function setupSeam()
	-- emitters spaced round the door seam, each pointing outward and a little forward
	local centre = attr("SealRing", attr("Bore", Vector3.new(0, 3.3, -1.9)))
	m.seam = {}
	for i = 1, SEAM_POINTS do
		local a = (i - 1) / SEAM_POINTS * math.pi * 2
		local radial = Vector3.new(math.cos(a), math.sin(a), 0)
		local local_ = centre + radial * SEAL_R + Vector3.new(0, 0, -0.1)
		local dir = (radial + Vector3.new(0, 0, -0.6)).Unit
		local att = Instance.new("Attachment")
		att.Parent = Fx.host
		att.WorldCFrame = Fx.facing(m.at * local_, m.at:VectorToWorldSpace(dir))
		local dust, glitter = DUST:Clone(), GLITTER:Clone()
		dust.Parent, glitter.Parent = att, att
		table.insert(m.seam, { att = att, dust = dust, glitter = glitter })
	end
	-- the fog blast out of the bore when it opens
	local bore = Instance.new("Attachment")
	bore.Parent = Fx.host
	bore.WorldCFrame = Fx.facing(m.at * (centre + Vector3.new(0, 0, -0.3)), m.at.LookVector) -- out of the door (-Z = LookVector)
	local fog = DUST:Clone()
	fog.Speed, fog.SpreadAngle, fog.Lifetime = NumberRange.new(3, 6), Vector2.new(24, 24), NumberRange.new(1.2, 2.2)
	fog.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 2.8) })
	fog.Parent = bore
	local sparks = SPARKS:Clone()
	sparks.Parent = bore
	m.bore = { att = bore, fog = fog, sparks = sparks, centre = centre }
	-- the light inside the bore (through the porthole and the seam while it works; the flash when it opens)
	local inner = Instance.new("Attachment")
	inner.Parent = Fx.host
	inner.WorldPosition = m.at * (centre + Vector3.new(0, 0, 0.8))
	local light = Instance.new("PointLight")
	light.Range, light.Brightness, light.Shadows, light.Enabled = 6, 0, false, true -- Range 12 flooded the whole room
	light.Parent = inner
	m.light = light
	m.extras = { bore, inner }
end

local function setupTubes()
	m.fills = {}
	for _, name in { "FillL", "FillR" } do
		local g = m.model:FindFirstChild(name)
		local p = g and g:FindFirstChildWhichIsA("BasePart")
		if p then
			local axis = p.Shape == Enum.PartType.Cylinder and p.CFrame.RightVector or p.CFrame.UpVector
			local up = axis.Y < 0 and -axis or axis
			local len = p.Shape == Enum.PartType.Cylinder and p.Size.X or p.Size.Y
			local att = Instance.new("Attachment")
			att.Parent = Fx.host
			att.WorldCFrame = Fx.facing(p.Position - up * (len / 2 - 0.1), up)
			local bubbles = BUBBLES:Clone()
			bubbles.Lifetime = NumberRange.new(len / 2.5 * 0.8, len / 2.5)
			bubbles.Parent = att
			table.insert(m.fills, { part = p, home = p.CFrame, size = p.Size, up = up, len = len, cyl = p.Shape == Enum.PartType.Cylinder, bubbles = bubbles, att = att })
			table.insert(m.extras, att)
		end
	end
end

local function setFill(f: number, color: Color3)
	-- Neon blooms a pale colour to white: the coolant is the element colour at full saturation
	local h, sat = color:ToHSV()
	color = Color3.fromHSV(h, math.min(1, sat * 1.5 + 0.25), 0.85)
	for _, t in m.fills do
		local h = math.max(t.len * f, 0.02)
		t.part.Size = if t.cyl then Vector3.new(h, t.size.Y, t.size.Z) else Vector3.new(t.size.X, h, t.size.Z)
		t.part.CFrame = t.home + t.up * ((h - t.len) / 2)
		t.part.Color = color
		t.part.Transparency = f < 0.005 and 1 or 0
	end
end

local function makeGun(gun: string?)
	if m.gun then
		m.gun:Destroy()
		m.gun = nil
	end
	local weapons = ReplicatedStorage:FindFirstChild("Models") and ReplicatedStorage.Models:FindFirstChild("Weapons")
	local src = weapons and type(gun) == "string" and weapons:FindFirstChild(gun)
	if not (src and src:IsA("Model")) then
		return
	end
	local g = src:Clone()
	anchorAll(g)
	local _, size = g:GetBoundingBox()
	local longest = math.max(size.X, size.Y, size.Z)
	-- every gun reads at the same size on the tray (a pistol at real size was a dark speck in the bore)
	g:ScaleTo(g:GetScale() * 2.3 / longest)
	-- lying on its side on the tray, muzzle into the bore (machine +Z = the gun's -Z turned round)
	local box, bsize = g:GetBoundingBox()
	m.gunOffset = box:ToObjectSpace(g:GetPivot())
	-- rest the gun ON the pads: on its side the gun's own X is up, so its centre sits half its X size over the pad tops
	-- (one fixed offset sank every gun by a different amount)
	local rest = attr("GunRest", Vector3.new(0, 2.95, -2.3))
	local padTop
	for _, p in (m.tray and m.tray:GetDescendants()) or {} do
		if p:IsA("BasePart") and p.Name:match("^RestPad") then
			-- the pads are tilted (+-26 deg): the top is the highest corner, not centre + Size.Y / 2
			local rel = m.at:ToObjectSpace(p.CFrame)
			local r10, r11, r12 = select(7, rel:GetComponents()) -- the rotation's Y row
			local top = rel.Y + (math.abs(r10) * p.Size.X + math.abs(r11) * p.Size.Y + math.abs(r12) * p.Size.Z) / 2
			padTop = math.max(padTop or -math.huge, top)
		end
	end
	m.gunRest = if padTop then Vector3.new(rest.X, padTop + bsize.X / 2 + 0.02, rest.Z) else rest + Vector3.new(0, 0.3, 0)
	g.Parent = Fx.folder
	local hl = Instance.new("Highlight")
	hl.FillTransparency, hl.OutlineTransparency = 1, 1
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = g
	local light = Instance.new("PointLight")
	light.Range, light.Brightness, light.Shadows, light.Enabled = 7, 0, false, true
	light.Parent = g.PrimaryPart or g:FindFirstChildWhichIsA("BasePart", true)
	m.gun, m.gunGlow, m.gunLight = g, hl, light
end

local function ease(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

local function placeGun(trayShift: number)
	if not m.gun then
		return
	end
	local cf = m.at * CFrame.new(m.gunRest + Vector3.new(0, 0, trayShift)) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, 0, math.rad(90))
	m.gun:PivotTo(cf * m.gunOffset)
end

-- the reveal: the upgraded gun lifts off the tray to just in front of the bore, upright, and turns slowly (lying in
-- the bore it only showed its butt end-on). u = 0..1 of the lift.
local function floatGun(u: number, now: number)
	if not m.gun then
		return
	end
	local lie = CFrame.new(m.gunRest) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(0, 0, math.rad(90))
	-- high enough that the hanging grip clears the tray lip while it spins (0.1 cut through the tray)
	local up = CFrame.new(m.bore.centre + Vector3.new(0, 1.0 + math.sin(now * 2.2) * 0.08, -1.3))
		* CFrame.Angles(0, now * 1.4, 0) * CFrame.Angles(0, 0, math.rad(8))
	-- slide straight out of the bore first, then rise and turn upright (a straight line cut through the bore wall)
	local out, rise = ease(u / 0.55), ease((u - 0.45) / 0.55)
	local a, b = lie.Position, up.Position
	local pos = Vector3.new(a.X + (b.X - a.X) * rise, a.Y + (b.Y - a.Y) * rise, a.Z + (b.Z - a.Z) * out)
	m.gun:PivotTo(m.at * (CFrame.new(pos) * lie.Rotation:Lerp(up.Rotation, rise)) * m.gunOffset)
end

-- POSES ---------------------------------------------------------------------------------------------------------------
local function doorAngle(open01: number)
	if m.door then
		m.door:PivotTo(m.doorHome * CFrame.Angles(0, m.doorSign * OPEN * open01, 0))
	end
end

local function trayIn(in01: number): number
	local shift = m.trayDepth * in01
	if m.tray then
		m.tray:PivotTo(m.trayHome * CFrame.new(0, 0, shift))
	end
	return shift
end

local function setPorthole(color: Color3?, on: boolean)
	for _, p in m.portholes do
		p.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
		p.Color = on and color or p:GetAttribute("HomeColor")
		p.Transparency = on and 0.2 or 0.7
	end
end

-- the idle machine is alive (user 2026-12-09: "the pack a punch isnt really standing out"): the porthole and coolant
-- glow and slowly cycle the 4 element colours (with the pendant bulb + beacon, World/Landmarks), the bore lights the tray, bubbles
-- rise, a low hum, and a puff of cold vapour from the seam now and then
local IDLE_HUM = 0.3
local function idleAlive(now: number, dt: number)
	local col = Landmarks.idleColor(now)
	local pulse = 0.82 + 0.18 * math.sin(now * 1.6)
	for _, p in m.portholes do
		p.Material = Enum.Material.Neon
		p.Color = col:Lerp(Color3.new(), 1 - pulse * 0.8)
		p.Transparency = 0.35
	end
	setFill(0.34 + 0.03 * math.sin(now * 0.9), col)
	for _, t in m.fills do
		t.bubbles.Enabled = true
		t.bubbles.Rate = 3
		t.bubbles.Color = ColorSequence.new(Color3.new(1, 1, 1), col)
	end
	m.light.Color, m.light.Brightness = col, 0.9 * pulse
	if not m.idleHum and m.bore then
		m.idleHum = Sfx.loop("VaultHum", m.bore.att)
		if m.idleHum then
			m.idleHum.Volume = 0
		end
	end
	if m.idleHum then
		m.idleHum.Volume = math.min(IDLE_HUM, m.idleHum.Volume + dt * 0.3)
	end
	m.puffAt = m.puffAt or now + 4
	if now >= m.puffAt then
		m.puffAt = now + 7 + math.random() * 5
		local base = math.random(1, #m.seam)
		for k = 0, 3 do
			local s = m.seam[(base + k * 2 - 1) % #m.seam + 1]
			s.dust:Emit(2)
		end
		local hiss = Sfx.play("VaultHiss", m.bore and m.bore.att) -- (VaultHiss has no Delay: this is the played clone)
		if typeof(hiss) == "Instance" and hiss:IsA("Sound") then
			hiss.Volume *= 0.4 -- a quiet idle breath, not the working hiss
		end
	end
end
local function stopIdle()
	if m.idleHum then
		m.idleHum:Destroy()
		m.idleHum = nil
	end
	m.puffAt = nil
end

local function idlePose()
	doorAngle(1)
	trayIn(0)
	setFill(IDLE_FILL, ICE)
	setPorthole(nil, false)
	m.light.Brightness = 0
	for _, s in m.seam do
		s.dust.Rate = 0
		s.dust.Enabled = false
	end
	for _, t in m.fills do
		t.bubbles.Enabled = false
	end
	if m.gun then
		m.gun:Destroy()
		m.gun = nil
	end
	if m.lamp then
		m.lamp:PivotTo(m.lampHome)
	end
	m.lampLight.Enabled = false
	if m.screenBig then
		m.screenBig.Text, m.screenBig.TextColor3 = "READY", ICE
		m.screenSmall.Text = "INSERT WEAPON"
	end
end

-- one-shots, fired as the clock crosses them
local function slam()
	local col = elementColor()
	Sfx.play("VaultSlam", m.bore.att)
	Sfx.play("VaultBolts", m.bore.att)
	Sfx.play("VaultHiss", m.bore.att)
	for _, s in m.seam do
		s.dust:Emit(5)
		s.glitter.Color = ColorSequence.new(col)
		s.glitter:Emit(3)
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and (root.Position - m.at.Position).Magnitude < 16 then
		FirstPerson.kick(1.4, 0, 0.6)
	end
	m.hum = Sfx.loop("VaultHum", m.bore.att)
	m.field = Sfx.loop("VaultField", m.bore.att)
end

local function stopLoops()
	for _, k in { "hum", "field" } do
		if m[k] then
			m[k]:Destroy()
			m[k] = nil
		end
	end
end

local function blast()
	local col = elementColor()
	stopLoops()
	Sfx.play("VaultHiss", m.bore.att)
	Sfx.play("VaultDone", m.bore.att)
	Sfx.play("VaultBolts", m.bore.att)
	m.bore.fog:Emit(40)
	m.bore.sparks.Color = ColorSequence.new(col)
	m.bore.sparks:Emit(60)
	for _, s in m.seam do
		s.dust:Emit(8)
		s.glitter.Color = ColorSequence.new(col)
		s.glitter:Emit(4)
	end
	-- the shock shimmer: a force-field ball that swells out of the bore and fades
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Material = Enum.Material.ForceField
	ball.Color = col
	ball.Anchored, ball.CanCollide, ball.CanTouch, ball.CanQuery, ball.CastShadow = true, false, false, false, false
	ball.Size = Vector3.one * 2
	ball.CFrame = m.at * CFrame.new(m.bore.centre)
	ball.Parent = Fx.folder
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local u = (os.clock() - t0) / 0.6
		if u >= 1 then
			conn:Disconnect()
			ball:Destroy()
			return
		end
		ball.Size = Vector3.one * (2 + 14 * (1 - (1 - u) ^ 3))
		ball.Transparency = u
	end)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and (root.Position - m.at.Position).Magnitude < 16 then
		FirstPerson.kick(2, 0, -0.8)
	end
end

local function tick()
	Sfx.play("VaultTick", m.bore.att)
	if m.screenBig then
		m.screenBig.TextSize = 86
		task.delay(0.12, function()
			if m and m.screenBig then
				m.screenBig.TextSize = 74
			end
		end)
	end
end

local function step()
	if not m or not m.model.Parent then
		return
	end
	local state = m.model:GetAttribute("State")
	local now = os.clock()
	local dt = math.min(now - (m.lastStep or now), 0.1)
	local D, Wk, S = Config.DoorTime, Config.Work, Config.ShowTime
	local t = serverNow() - (m.model:GetAttribute("StartAt") or serverNow())
	-- Studio: workspace attr DevVaultT (s since StartAt) freezes the run at that moment for captures
	local hold = IS_STUDIO and workspace:GetAttribute("DevVaultT")
	if type(hold) == "number" then
		t = hold
	end
	-- the lamp: spins while busy (faster as the timer runs out), blinks while someone chooses
	if m.lamp then
		local busy = state == "Working"
		local k = busy and math.clamp((t - D) / Wk, 0, 1) ^ 1.6 or 0
		m.lampAngle = (m.lampAngle or 0) + (busy and 4 + 10 * k or 0) * dt
		if busy then
			m.lamp:PivotTo(m.lampHome * CFrame.Angles(0, m.lampAngle, 0))
		end
		m.lampLight.Enabled = busy or (state == "Choosing" and now % 0.8 < 0.4)
		m.lampLight.Brightness = 4 + 4 * k
	end
	m.lastStep = now
	if state == "Idle" or state == nil then
		idleAlive(now, dt)
		return
	end
	stopIdle()
	if state ~= "Working" and state ~= "Ready" then
		return
	end
	local fx = VaultCellFX.active(m)
	local last = m.lastT or -1
	m.lastT = t
	local col = elementColor()
	if t < D then
		-- tray in, then the door swings shut (accelerating into the slam)
		local shift = trayIn(ease(t / (D * 0.6)))
		placeGun(shift)
		local u = math.clamp((t - D * 0.3) / (D * 0.7), 0, 1)
		doorAngle(1 - u * u)
		setFill(IDLE_FILL, ICE)
	elseif t < D + Wk then
		if last < D then
			doorAngle(0)
			placeGun(trayIn(1))
			if last >= 0 and t - D < 0.5 then
				slam()
			elseif not m.hum then
				m.hum = Sfx.loop("VaultHum", m.bore.att)
			end
			setPorthole(col, true)
			for _, s in m.seam do
				s.dust.Rate, s.dust.Enabled = 1.2, true
			end
			for _, f in m.fills do
				f.bubbles.Color, f.bubbles.Rate, f.bubbles.Enabled = ColorSequence.new(col:Lerp(Color3.new(1, 1, 1), 0.5)), 6, true
			end
			VaultCellFX.begin(m, col)
		end
		local w = (t - D) / Wk
		if fx then
			VaultCellFX.work(m, w, D + Wk - t, dt, now, t - D)
		end
		for _, f in m.fills do
			f.bubbles.Rate = 6 + 30 * w * w
		end
		setFill(IDLE_FILL + (1 - IDLE_FILL) * ease(w), ICE:Lerp(col, math.min(w * 3, 1)))
		m.light.Color = col
		m.light.Brightness = 0.8 + math.sin(now * 9) * 0.25 + w * 0.45
		local left = math.ceil(D + Wk - t)
		if m.screenBig then
			m.screenBig.Text = ("00:%02d"):format(math.max(left, 0))
			m.screenBig.TextColor3 = col
			m.screenSmall.Text = if w < 0.75 then "UPGRADING " .. tostring(m.model:GetAttribute("Gun") or ""):upper()
				elseif now % 0.5 < 0.25 then "CORE CRITICAL" else ""
			if w >= 0.75 then
				m.screenBig.TextColor3 = if now % 0.25 < 0.125 then Color3.new(1, 1, 1) else col
			end
		end
		if left <= 3 and math.ceil(D + Wk - last) ~= left and last >= D then
			tick()
		end
	else
		local o = t - D - Wk
		if last < D + Wk then
			if not m.fx.kit then
				VaultCellFX.begin(m, col) -- joined after the door shut
			end
			for _, s in m.seam do
				s.dust.Enabled = false
			end
			for _, f in m.fills do
				f.bubbles.Enabled = false
			end
			setPorthole(nil, false)
			if last >= 0 and o < 0.5 then
				blast()
				VaultCellFX.blast(m)
				m.light.Brightness = 3
			else
				stopLoops()
			end
			if m.gunGlow then
				m.gunGlow.OutlineColor, m.gunGlow.FillColor = col, col
				m.gunGlow.OutlineTransparency, m.gunGlow.FillTransparency = 0, 0.7
				m.gunLight.Color, m.gunLight.Brightness = col, 3
			end
		end
		doorAngle(1 - (1 - math.clamp(o / D, 0, 1)) ^ 2)
		local shift = trayIn(1 - ease((o - D * 0.4) / (D * 0.6)))
		if o < D then
			placeGun(shift)
		else
			floatGun((o - D) / 0.6, now)
		end
		m.light.Brightness = math.max(m.light.Brightness - 0.12, 0)
		local drain = math.clamp((o - D) / S, 0, 1)
		setFill(1 - (1 - IDLE_FILL) * drain, col:Lerp(ICE, drain))
		if m.gunGlow then
			m.gunGlow.FillTransparency = 0.6 + 0.3 * math.sin(now * 6)
		end
		if fx then
			VaultCellFX.after(m, dt, now, if o >= D and m.gun then (m.gun:GetBoundingBox()).Position else nil)
		end
		if m.screenBig then
			m.screenBig.Text, m.screenBig.TextColor3 = "DONE", col
			local mine = state == "Ready" and m.model:GetAttribute("Owner") == player.UserId
			m.screenSmall.Text = if mine then (if now % 1 < 0.6 then "PRESS E TO TAKE IT" else "")
				else ("%s · %s"):format(tostring(m.model:GetAttribute("Gun") or ""):upper(),
					tostring(m.model:GetAttribute("Pick") or ""):upper())
			-- untaken it's lost (Config.ClaimTime): the seconds left on the big screen, red + ticking for the last 5
			local ends = state == "Ready" and m.model:GetAttribute("ReadyEnds")
			if ends then
				local secs = math.max(math.ceil(ends - serverNow()), 0)
				m.screenBig.Text = ("00:%02d"):format(secs)
				m.screenBig.TextColor3 = if secs <= 5 and now % 0.5 < 0.25 then Color3.fromRGB(255, 70, 60) else col
				if secs <= 5 and secs ~= m.readySecs and mine then
					tick()
				end
				m.readySecs = secs
			end
		end
	end
end

-- not taken in time (Services/VaultCell.lose): the gun flickers red-hot, crumbles to sparks and dust and is gone
local function dissolve(g: Model)
	local parts = {}
	for _, d in g:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, { part = d, base = d.Transparency })
		end
	end
	local hl = g:FindFirstChildOfClass("Highlight")
	local light = g:FindFirstChildWhichIsA("PointLight", true)
	local at = (g:GetBoundingBox()).Position
	local from, scale = g:GetPivot(), g:GetScale()
	local red = Color3.fromRGB(220, 34, 12)
	Sfx.play("VaultHiss", m.bore.att)
	Sfx.play("VaultArc", m.bore.att)
	local t0 = os.clock()
	local burst = false
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local u = (os.clock() - t0) / 1.2
		if u >= 1 or not g.Parent then
			conn:Disconnect()
			g:Destroy()
			return
		end
		local flick = math.random() < 0.5
		if hl then
			-- red-hot, not pink: a deep orange-red fill that flickers toward yellow-white (white mixed into red read salmon)
			hl.FillColor = red:Lerp(Color3.fromRGB(255, 200, 90), flick and 0.6 or 0)
			hl.OutlineColor = Color3.fromRGB(255, 120, 40)
			hl.FillTransparency, hl.OutlineTransparency = 0.1 + 0.6 * u, 0.3 * u
		end
		if light then
			light.Color, light.Brightness = red, (flick and 4 or 1.5) * (1 - u)
		end
		-- holds, shudders, then crumbles: fades + shrinks + sinks in the second half
		local gone = math.clamp((u - 0.45) / 0.55, 0, 1)
		if gone > 0 and not burst and m then
			burst = true
			m.bore.sparks.Color = ColorSequence.new(red, Color3.fromRGB(90, 90, 90))
			m.bore.sparks:Emit(40)
			m.bore.fog:Emit(14)
			Sfx.play("VaultArc", m.bore.att)
		end
		for _, p in parts do
			p.part.Transparency = p.base + (1 - p.base) * gone
		end
		local shake = (1 - gone) * 0.05
		g:ScaleTo(math.max(scale * (1 - 0.6 * gone), 0.01))
		g:PivotTo(CFrame.new(from.Position + Vector3.new(math.random() * shake, -0.4 * gone, math.random() * shake)) * from.Rotation)
	end)
	return at
end

-- the owner took it: the gun zips from the machine to them, shrinking, and is gone
local function flyHome(g: Model, ownerId: number?)
	local owner = ownerId and Players:GetPlayerByUserId(ownerId)
	local root = owner and owner.Character and owner.Character:FindFirstChild("HumanoidRootPart")
	local from = g:GetPivot()
	local scale = g:GetScale()
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local u = (os.clock() - t0) / 0.28
		if u >= 1 or not g.Parent then
			conn:Disconnect()
			g:Destroy()
			return
		end
		local to = if root and root.Parent then root.Position + Vector3.new(0, 1, 0) else from.Position
		g:ScaleTo(math.max(scale * (1 - u * 0.85), 0.01))
		g:PivotTo(CFrame.new(from.Position:Lerp(to, u * u)) * from.Rotation)
	end)
end

local function onState()
	if not m then
		return
	end
	refreshPrompt()
	local state = m.model:GetAttribute("State")
	local was = m.state
	m.state = state
	if state == "Lost" then
		stopLoops()
		VaultCellFX.stop(m)
		if m.gun then
			local g = m.gun
			m.gun = nil
			dissolve(g)
		end
		if m.screenBig then
			m.screenBig.Text, m.screenBig.TextColor3 = "LOST", Color3.fromRGB(255, 70, 60)
			m.screenSmall.Text = "NOT TAKEN IN TIME"
		end
	elseif state == "Idle" or state == nil then
		stopLoops()
		m.lastT = nil
		if was == "Ready" and m.gun then
			-- taken: the gun flies to its owner instead of vanishing (idlePose would destroy it)
			local g = m.gun
			m.gun = nil
			flyHome(g, m.lastOwner)
		end
		VaultCellFX.stop(m)
		idlePose()
	elseif state == "Choosing" then
		if m.screenBig then
			-- the chooser has the cards over the screen: a glowing screen cut through the card header
			local mine = m.model:GetAttribute("Owner") == player.UserId
			m.screenBig.Text, m.screenBig.TextColor3 = if mine then "" else "SELECT", AMBER
			m.screenSmall.Text = if mine then ""
				elseif (m.model:GetAttribute("Tier") or 1) == 1 then "CHOOSE AN ELEMENT" else "CHOOSE AN ADDITION"
		end
	elseif state == "Working" then
		m.lastT = nil
		makeGun(m.model:GetAttribute("Gun"))
		placeGun(0)
	elseif state == "Ready" and not m.gun then
		makeGun(m.model:GetAttribute("Gun")) -- joined while it waits to be taken
	end
	m.lastOwner = m.model:GetAttribute("Owner") or m.lastOwner
end

local function release()
	if not m then
		return
	end
	stopLoops()
	stopIdle()
	VaultCellFX.release(m)
	for _, c in m.conns do
		c:Disconnect()
	end
	for _, s in m.seam or {} do
		s.att:Destroy()
	end
	for _, a in m.extras or {} do
		a:Destroy()
	end
	if m.gun then
		m.gun:Destroy()
	end
	m = nil
end

local function acquire()
	local level = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Level1")
	local structure = level and level:FindFirstChild("Structure")
	local bunker = structure and structure:FindFirstChild("Bunker")
	local model = bunker and bunker:FindFirstChild("VaultCell") or structure and structure:FindFirstChild("VaultCell") -- Map 2: no bunker
	if m and m.model == model then
		return
	end
	release()
	if not (model and model:FindFirstChild("Collider") and model:FindFirstChild("Door")) then
		return
	end
	local at = model.WorldPivot
	m = { model = model, at = at, conns = {}, portholes = {} }
	m.prompt = model:FindFirstChildWhichIsA("ProximityPrompt", true)
	m.door = model:FindFirstChild("Door")
	m.tray = model:FindFirstChild("Tray")
	m.lamp = model:FindFirstChild("Lamp")
	m.doorHome = m.door.WorldPivot
	m.trayHome = m.tray and m.tray.WorldPivot or CFrame.identity
	m.lampHome = m.lamp and m.lamp.WorldPivot or CFrame.identity
	m.trayDepth = math.max(attr("GunIn", Vector3.zero).Z - attr("GunRest", Vector3.zero).Z, 0)
	if m.trayDepth < 0.5 then
		m.trayDepth = 2.4
	end
	-- the door swings so its free edge comes forward (machine -Z)
	local centre = m.doorHome:PointToObjectSpace((m.door:GetBoundingBox()).Position)
	local function frontZ(sign)
		local p = m.doorHome * CFrame.Angles(0, sign * OPEN, 0) * centre
		return at:PointToObjectSpace(p).Z
	end
	m.doorSign = frontZ(1) < frontZ(-1) and 1 or -1
	for _, p in m.door:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("Slot") == "Glass" then
			p:SetAttribute("HomeColor", p.Color)
			table.insert(m.portholes, p)
		end
	end
	-- the lamp's light
	local lampPart = m.lamp and m.lamp:FindFirstChildWhichIsA("BasePart")
	local spot = Instance.new("SpotLight")
	spot.Color, spot.Brightness, spot.Range, spot.Angle, spot.Face, spot.Shadows = AMBER, 4, 22, 50, Enum.NormalId.Front, false
	spot.Enabled = false
	spot.Parent = lampPart or model.Collider
	m.lampLight = spot
	setupSeam()
	setupTubes()
	setupScreen()
	m.sealR = SEAL_R
	VaultCellFX.setup(m)
	table.insert(m.conns, model:GetAttributeChangedSignal("State"):Connect(onState))
	table.insert(m.conns, model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(workspace) then
			release()
		end
	end))
	onState()
end

function VaultCell.start()
	task.spawn(function()
		while true do
			acquire()
			task.wait(1)
		end
	end)
	RunService.RenderStepped:Connect(step)
	if IS_STUDIO then
		require(script.Parent.VaultCellDev).start() -- the test bench's camera presets + report (skill dawn-vaultcell-test)
	end
	player:GetAttributeChangedSignal("Weapon"):Connect(watchGun)
	for _, name in { "Slot1", "Slot2", "Points" } do
		player:GetAttributeChangedSignal(name):Connect(refreshPrompt)
	end
	watchGun()
end

return VaultCell
