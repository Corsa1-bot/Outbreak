-- Map 2 zombie types + items, client effects (server Zombie/Kinds, Services/Pickups, Services/Survivors defib):
--   ZombieFX "NurseHeal": a green-white ring off the nurse + a fading beam to every zombie she heals + a sparkle on each
--   ZombieFX "VentRattle" / "VentDrop": the ceiling grate shakes and creaks (the tell), then a clank, dust pouring out
--     of the hole and a thud + dust ring where the crawler lands
--   zombie attr Charge (a Straitjacket winding up): dust kicked up at its feet; attr Woke (a Sleeper): the bed creaks
--   player attrs KnockAt / KnockVec / KnockTime (a Straitjacket hit us): our root is shoved back (a LinearVelocity
--     easing off, like Combat/Ability's dash drive) + a camera jolt + a thud
--   player attr DefibAt (a defibrillator stood someone up): ours = a white flash + zap + jolt; a teammate's = sparks
--   player attr AdrenalineUntil (our syringe): a warm, sharper grade while it lasts + the injection hiss
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local Net = require(script.Parent.Parent.Net)
local Fx = require(script.Parent.Parent.FX.Fx)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local DustPuff = require(script.Parent.Parent.FX.DustPuff)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)

local player = Players.LocalPlayer
local rng = Random.new()

local HEAL = Color3.fromRGB(205, 255, 225)
local HEAL_DEEP = Color3.fromRGB(110, 230, 160)

local AsylumFX = {}

local dust = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(150, 146, 136)),
	LightInfluence = 1,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 2.2) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(0.9, 1.6),
	Speed = NumberRange.new(4, 9),
	SpreadAngle = Vector2.new(25, 25),
	Acceleration = Vector3.new(0, -6, 0),
	Drag = 2,
})
local ring = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(140, 136, 126)),
	LightInfluence = 1,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1.8) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(0.6, 1),
	Speed = NumberRange.new(8, 14),
	SpreadAngle = Vector2.new(85, 85),
	Drag = 4,
})
local sparkle = Fx.emitter({
	Texture = "rbxasset://textures/particles/sparkles_main.dds",
	Color = ColorSequence.new(HEAL, HEAL_DEEP),
	LightEmission = 0.8,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0.05) }),
	Lifetime = NumberRange.new(0.4, 0.8),
	Speed = NumberRange.new(2, 5),
	SpreadAngle = Vector2.new(180, 180),
	Acceleration = Vector3.new(0, 4, 0),
})
local zap = Fx.emitter({
	Texture = "rbxasset://textures/particles/sparkles_main.dds",
	Color = ColorSequence.new(Color3.fromRGB(220, 240, 255), Color3.fromRGB(120, 180, 255)),
	LightEmission = 1,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0.02) }),
	Lifetime = NumberRange.new(0.15, 0.35),
	Speed = NumberRange.new(10, 24),
	SpreadAngle = Vector2.new(180, 180),
})

local HUSH_NEAR = 55 -- studs: a vent tell / a Sleeper stirring this close hushes the world (Sfx.hush)

local function near(pos: Vector3, within: number): number
	local cam = workspace.CurrentCamera
	local d = cam and (cam.CFrame.Position - pos).Magnitude or math.huge
	return math.clamp(1 - d / within, 0, 1)
end

local function bodyPos(z: Instance?): Vector3?
	local p = z and (z:FindFirstChild("UpperTorso") or z:FindFirstChild("HumanoidRootPart"))
	return p and p:IsA("BasePart") and p.Position or nil
end

-- ── Nurse ──
local function nurseHeal(e)
	local from = e.pos
	local r = typeof(e.radius) == "number" and e.radius or 20
	-- the ring: a ForceField cylinder (rings read as rings, neon cylinders as solid discs) growing out over the floor
	local disc = Instance.new("Part")
	disc.Anchored, disc.CanCollide, disc.CanQuery, disc.CanTouch, disc.CastShadow = true, false, false, false, false
	disc.Shape = Enum.PartType.Cylinder
	disc.Material = Enum.Material.ForceField
	disc.Color = HEAL
	disc.Size = Vector3.new(0.3, 1, 1)
	disc.CFrame = CFrame.new(from - Vector3.new(0, 2.4, 0)) * CFrame.Angles(0, 0, math.rad(90))
	disc.Parent = Fx.folder
	TweenService:Create(disc, TweenInfo.new(0.7, Enum.EasingStyle.Quad), { Size = Vector3.new(0.3, r * 2, r * 2), Transparency = 1 }):Play()
	task.delay(0.75, disc.Destroy, disc)
	Fx.burst(sparkle, from, Vector3.yAxis, 10)
	local a0 = Instance.new("Attachment")
	a0.WorldPosition = from
	a0.Parent = Fx.host
	local beams = {}
	for _, z in type(e.targets) == "table" and e.targets or {} do
		local to = bodyPos(z)
		local host = typeof(z) == "Instance" and (z:FindFirstChild("UpperTorso") or z:FindFirstChild("HumanoidRootPart"))
		if to and host then
			local a1 = Instance.new("Attachment")
			a1.Parent = host
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1 = a0, a1
			b.Color = ColorSequence.new(HEAL, HEAL_DEEP)
			b.LightEmission, b.LightInfluence = 1, 0
			b.Width0, b.Width1 = 0.35, 0.18
			b.FaceCamera = true
			b.CurveSize0 = rng:NextNumber(-1.5, 1.5)
			b.Segments = 12
			b.Parent = Fx.host
			table.insert(beams, { b, a1 })
			Fx.burst(sparkle, to, Vector3.yAxis, 8)
		end
	end
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local a = math.min(1, (os.clock() - t0) / 0.7)
		for _, pair in beams do
			pair[1].Transparency = NumberSequence.new(0.15 + 0.85 * a)
		end
		if a >= 1 then
			conn:Disconnect()
			for _, pair in beams do
				pair[1]:Destroy()
				pair[2]:Destroy()
			end
			a0:Destroy()
		end
	end)
end

-- ── Vent Crawler ──
local function ventGrate(name: string?): Model?
	local level = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Level1")
	local vents = level and level:FindFirstChild("Vents")
	local vent = vents and name and vents:FindFirstChild(name)
	return vent and vent:FindFirstChild("Grate")
end

local function rattle(e)
	local grate = ventGrate(e.vent)
	local time = typeof(e.time) == "number" and e.time or 1
	-- the world holds its breath through the tell; the drop hits at full (user pick 2026-12-14)
	if near(e.pos, HUSH_NEAR) > 0 then
		Sfx.hush(time)
	end
	Sfx.play("MetalCreak", e.pos)
	task.delay(time * 0.45, Sfx.play, "MetalClank", e.pos)
	Fx.burst(dust, e.pos - Vector3.new(0, 0.3, 0), -Vector3.yAxis, 4)
	if not grate then
		return
	end
	local home = {}
	for _, p in grate:GetDescendants() do
		if p:IsA("BasePart") then
			home[p] = p.CFrame
		end
	end
	local t0 = os.clock()
	while os.clock() - t0 < time do
		local k = (os.clock() - t0) / time
		local jolt = CFrame.new(rng:NextNumber(-0.05, 0.05), rng:NextNumber(-0.08, 0) * k, rng:NextNumber(-0.05, 0.05))
			* CFrame.Angles(rng:NextNumber(-0.03, 0.03) * k, 0, rng:NextNumber(-0.03, 0.03) * k)
		for p, cf in home do
			p.CFrame = cf * jolt
		end
		task.wait(0.05)
	end
	for p, cf in home do
		p.CFrame = cf
	end
end

local function drop(e)
	Sfx.play("MetalClank", e.pos)
	Sfx.play("DustFall", e.pos)
	Fx.burst(dust, e.pos - Vector3.new(0, 0.4, 0), -Vector3.yAxis, 14)
	DustPuff.at(e.pos - Vector3.new(0, 0.4, 0), -Vector3.yAxis, "medium") -- years of dust out of the duct
	local floor = typeof(e.floor) == "Vector3" and e.floor or nil
	if floor then
		task.delay(typeof(e.time) == "number" and e.time or 0.45, function()
			Sfx.play("BodyThud", floor)
			Sfx.play("Debris", floor)
			Fx.burst(ring, floor + Vector3.new(0, 0.3, 0), Vector3.yAxis, 12)
			DustPuff.at(floor + Vector3.new(0, 0.3, 0), Vector3.yAxis, "small")
			local k = near(floor, 22)
			if k > 0 then
				FirstPerson.kick(-3 * k, 0, (rng:NextNumber() - 0.5) * 3 * k)
			end
		end)
	end
end

-- ── knockback (a Straitjacket's charge hit us) ──
local knockLv, knockAtt
local function knocked()
	local at = player:GetAttribute("KnockAt")
	local vec = player:GetAttribute("KnockVec")
	if type(at) ~= "number" or typeof(vec) ~= "Vector3" or workspace:GetServerTimeNow() - at > 1 then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local time = player:GetAttribute("KnockTime") or 0.35
	if knockLv then
		knockLv:Destroy()
		knockAtt:Destroy()
	end
	knockAtt = Instance.new("Attachment")
	knockAtt.Name = "KnockDrive"
	knockAtt.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Name = "KnockDrive"
	lv.Attachment0 = knockAtt
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	lv.PrimaryTangentAxis, lv.SecondaryTangentAxis = Vector3.xAxis, Vector3.zAxis
	lv.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	lv.MaxPlanarAxesForce = Vector2.new(1e5, 1e5) -- (Plane mode reads MaxPlanarAxesForce)
	lv.PlaneVelocity = Vector2.new(vec.X, vec.Z)
	lv.Parent = root
	knockLv = lv
	root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, vec.Y, root.AssemblyLinearVelocity.Z)
	FirstPerson.kick(-9, (rng:NextNumber() - 0.5) * 6, (rng:NextNumber() - 0.5) * 10)
	Sfx.play("BodyThud")
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local a = (os.clock() - t0) / time
		if a >= 1 or lv ~= knockLv or not lv.Parent then
			conn:Disconnect()
			if lv == knockLv then
				lv:Destroy()
				knockAtt:Destroy()
				knockLv, knockAtt = nil, nil
			end
			return
		end
		local k = (1 - a) ^ 2 -- eases off
		lv.PlaneVelocity = Vector2.new(vec.X * k, vec.Z * k)
	end)
end

-- ── defibrillator ──
local flash = Instance.new("ScreenGui")
flash.Name = "DefibFlash"
flash.IgnoreGuiInset = true
flash.DisplayOrder = 30
flash.ResetOnSpawn = false
local white = Instance.new("Frame")
white.Size = UDim2.fromScale(1, 1)
white.BackgroundColor3 = Color3.fromRGB(235, 244, 255)
white.BackgroundTransparency = 1
white.BorderSizePixel = 0
white.Parent = flash
flash.Parent = player:WaitForChild("PlayerGui")

local function shocked(p: Player)
	local at = p:GetAttribute("DefibAt")
	if type(at) ~= "number" or workspace:GetServerTimeNow() - at > 2 then
		return
	end
	local chest = p.Character and (p.Character:FindFirstChild("UpperTorso") or p.Character:FindFirstChild("HumanoidRootPart"))
	local pos = chest and chest.Position
	Sfx.play("ElecZap", pos)
	if pos then
		Fx.burst(zap, pos, Vector3.yAxis, 24)
	end
	if p == player then
		Sfx.play("PowerArc")
		white.BackgroundTransparency = 0.05
		TweenService:Create(white, TweenInfo.new(0.7, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
		FirstPerson.kick(-14, (rng:NextNumber() - 0.5) * 8, (rng:NextNumber() - 0.5) * 14)
	end
end

-- ── adrenaline ──
local grade
local function adrenaline()
	local untilAt = player:GetAttribute("AdrenalineUntil")
	if type(untilAt) ~= "number" then
		return
	end
	local left = untilAt - workspace:GetServerTimeNow()
	if left <= 0 then
		return
	end
	Sfx.play("GasHiss")
	if not grade then
		grade = Instance.new("ColorCorrectionEffect")
		grade.Name = "Adrenaline"
		grade.Saturation, grade.Contrast, grade.TintColor = 0, 0, Color3.new(1, 1, 1)
		grade.Parent = Lighting
	end
	TweenService:Create(grade, TweenInfo.new(0.25), { Saturation = 0.22, Contrast = 0.1, TintColor = Color3.fromRGB(255, 238, 222) }):Play()
	FirstPerson.kick(-2, 0, 0)
	task.delay(left, function()
		if (player:GetAttribute("AdrenalineUntil") or 0) <= workspace:GetServerTimeNow() + 0.05 and grade then
			TweenService:Create(grade, TweenInfo.new(0.8), { Saturation = 0, Contrast = 0, TintColor = Color3.new(1, 1, 1) }):Play()
		end
	end)
end

-- ── zombie attrs: a Straitjacket winding up, a Sleeper waking ──
local watched = {}
local function watchZombie(z: Instance)
	if watched[z] or not z:IsA("Model") then
		return
	end
	local kind = z:GetAttribute("Type") or z.Name
	if kind ~= "Straitjacket" and kind ~= "Sleeper" then
		return
	end
	watched[z] = true
	z:GetAttributeChangedSignal("Charge"):Connect(function()
		local root = z:FindFirstChild("HumanoidRootPart")
		if root then
			Fx.burst(ring, root.Position - Vector3.new(0, 2.6, 0), Vector3.yAxis, 6)
		end
	end)
	-- Stir (server, ~1 s before a quiet wake): the world goes silent, then the bed creaks and it gasps awake
	z:GetAttributeChangedSignal("Stir"):Connect(function()
		local p = bodyPos(z)
		local t = z:GetAttribute("StirTime")
		if p and near(p, HUSH_NEAR) > 0 then
			Sfx.hush(typeof(t) == "number" and t or 1)
		end
	end)
	z:GetAttributeChangedSignal("Woke"):Connect(function()
		local p = bodyPos(z)
		if p then
			Sfx.play("MetalCreak", p)
		end
	end)
	z.Destroying:Once(function()
		watched[z] = nil
	end)
end

function AsylumFX.start()
	Net.on("ZombieFX", function(e)
		if type(e) ~= "table" or typeof(e.pos) ~= "Vector3" then
			return
		end
		if e.kind == "NurseHeal" then
			nurseHeal(e)
		elseif e.kind == "VentRattle" then
			task.spawn(rattle, e)
		elseif e.kind == "VentDrop" then
			drop(e)
		end
	end)
	player:GetAttributeChangedSignal("KnockAt"):Connect(knocked)
	player:GetAttributeChangedSignal("AdrenalineUntil"):Connect(adrenaline)
	local function watchPlayer(p: Player)
		p:GetAttributeChangedSignal("DefibAt"):Connect(function()
			shocked(p)
		end)
	end
	Players.PlayerAdded:Connect(watchPlayer)
	for _, p in Players:GetPlayers() do
		watchPlayer(p)
	end
	task.spawn(function()
		local folder = workspace:WaitForChild("Zombies", 60)
		if folder then
			folder.ChildAdded:Connect(watchZombie)
			for _, z in folder:GetChildren() do
				watchZombie(z)
			end
		end
	end)
end

return AsylumFX
