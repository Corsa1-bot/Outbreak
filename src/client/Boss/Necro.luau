-- THE HOLLOW as a necromancer: the raise (ground cracking and steaming where each skeleton will come up, then a burst of
-- dirt, bone chips and murk as it claws out) and the roar (breath drawn in, then a blast: a ripple of air racing out
-- from the mouth, a breath plume locked to the head, a ring of dust kicked up off the floor, the camera hit by distance).
-- A roar that reaches you: the server stuns you (Concussion: blur, ringing, slow legs) and this adds a cold grip on the
-- screen edges that pulses with the ringing.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Fx = require(script.Parent.Parent.FX.Fx)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Impacts = require(script.Parent.Impacts)

local Necro = {}
local rng = Random.new()

local MIST = "rbxassetid://80766095500800" -- soft puff flipbook (Grid2x2)
local SOUL = Color3.fromRGB(176, 214, 236) -- the cold light in the skeletons' eyes

local function flip(e)
	e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
	e.FlipbookMode = Enum.ParticleFlipbookMode.Random
	return e
end

-- dark earth thrown up where one comes out
local dirt = flip(Fx.emitter({
	Texture = MIST,
	Color = ColorSequence.new(Color3.fromRGB(70, 58, 46), Color3.fromRGB(48, 42, 36)),
	LightInfluence = 1,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(0.5, 3.4), NumberSequenceKeypoint.new(1, 4.6) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.6, 0.6), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(1.1, 1.9),
	Speed = NumberRange.new(9, 17),
	SpreadAngle = Vector2.new(28, 28),
	Drag = 3,
	Acceleration = Vector3.new(0, -6, 0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-40, 40),
}))
-- the cold murk that seeps out of the cracks before and while it rises
local seep = flip(Fx.emitter({
	Texture = MIST,
	Color = ColorSequence.new(Color3.fromRGB(120, 140, 156)),
	LightInfluence = 0.3,
	LightEmission = 0.15,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 3.6) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(1.4, 2.2),
	Rate = 9,
	Enabled = true,
	Speed = NumberRange.new(0.6, 1.8),
	SpreadAngle = Vector2.new(35, 35),
	Acceleration = Vector3.new(0, 1.2, 0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-20, 20),
	Shape = Enum.ParticleEmitterShape.Disc,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
}))
-- the roar's breath: a plume out of the mouth (locked to the head while it lasts)
local breath = flip(Fx.emitter({
	Texture = MIST,
	Color = ColorSequence.new(Color3.fromRGB(150, 162, 172)),
	LightInfluence = 0.6,
	LightEmission = 0.05,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(0.4, 3), NumberSequenceKeypoint.new(1, 6) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(0.5, 0.7), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(0.8, 1.4),
	Rate = 70,
	Enabled = true,
	Speed = NumberRange.new(22, 34),
	SpreadAngle = Vector2.new(16, 16),
	Drag = 2.6,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-60, 60),
	EmissionDirection = Enum.NormalId.Front,
}))
-- the in-breath: specks pulled into the mouth
local draw = Fx.emitter({
	Texture = "rbxasset://textures/particles/sparkles_main.dds",
	Color = ColorSequence.new(Color3.fromRGB(150, 160, 170)),
	LightInfluence = 0.5,
	Size = NumberSequence.new(0.12, 0.04),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.3), NumberSequenceKeypoint.new(1, 0.8) }),
	Lifetime = NumberRange.new(0.5, 0.7),
	Rate = 60,
	Enabled = true,
	Speed = NumberRange.new(-12, -8),
	SpreadAngle = Vector2.new(70, 70),
	EmissionDirection = Enum.NormalId.Front,
})
-- dust kicked off the floor by the blast
local kick = flip(Fx.emitter({
	Texture = MIST,
	Color = ColorSequence.new(Color3.fromRGB(104, 98, 88)),
	LightInfluence = 1,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 5) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(1, 1.8),
	Speed = NumberRange.new(16, 26),
	SpreadAngle = Vector2.new(8, 14),
	Drag = 3,
	Acceleration = Vector3.new(0, 2, 0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-30, 30),
}))

local function floor(pos: Vector3): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { workspace:FindFirstChild("Zombies"), Fx.folder, workspace.CurrentCamera }
	for _, p in Players:GetPlayers() do
		table.insert(ignore, p.Character)
	end
	params.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(pos + Vector3.new(0, 3, 0), Vector3.new(0, -10, 0), params)
	return hit and hit.Position or pos
end

local function part(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = Fx.folder
	return p
end

local function felt(pos: Vector3, range: number): number
	return math.clamp(1 - (workspace.CurrentCamera.CFrame.Position - pos).Magnitude / range, 0, 1)
end

-- ---------------------------------------------------------------- the raise
-- Before: a dark patch of churned earth spreading under each spot, a cold glow in its cracks, murk seeping up.
function Necro.summonWarn(spots: { Vector3 }, at: number)
	local lead = math.max(0.2, at - workspace:GetServerTimeNow())
	for _, spot in spots do
		local g = floor(spot)
		local patch = part("Grave", Vector3.new(0.06, 0.5, 0.5), CFrame.new(g + Vector3.new(0, 0.03, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(34, 28, 24))
		patch.Shape = Enum.PartType.Cylinder
		patch.Transparency = 0.15
		TweenService:Create(patch, TweenInfo.new(lead, Enum.EasingStyle.Quad), { Size = Vector3.new(0.06, 4.6, 4.6) }):Play()
		local glow = part("GraveGlow", Vector3.new(0.05, 0.4, 0.4), patch.CFrame + Vector3.new(0, 0.02, 0), SOUL, Enum.Material.Neon)
		glow.Shape = Enum.PartType.Cylinder
		glow.Transparency = 0.6
		TweenService:Create(glow, TweenInfo.new(lead, Enum.EasingStyle.Quad), { Size = Vector3.new(0.05, 1.6, 1.6), Transparency = 0.35 }):Play()
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = SOUL, 8, 0
		light.Parent = glow
		TweenService:Create(light, TweenInfo.new(lead), { Brightness = 1.4 }):Play()
		local smoke = seep:Clone()
		smoke.Parent = patch
		task.delay(lead + 1.4, function()
			smoke.Enabled = false
			TweenService:Create(glow, TweenInfo.new(0.8), { Transparency = 1 }):Play()
			TweenService:Create(light, TweenInfo.new(0.8), { Brightness = 0 }):Play()
			TweenService:Create(patch, TweenInfo.new(4), { Transparency = 1 }):Play()
			task.delay(4.2, function()
				patch:Destroy()
				glow:Destroy()
			end)
		end)
	end
end

-- The moment they break out: earth thrown up, cracks, bone chips, a crack of breaking ground.
function Necro.summon(spots: { Vector3 }, rise: number)
	for i, spot in spots do
		task.delay((i - 1) * 0.06, function()
			local g = floor(spot)
			Impacts.smash(g, 0.45)
			Fx.burst(dirt, g + Vector3.new(0, 0.3, 0), Vector3.yAxis, 14)
			task.delay(rise * 0.45, Fx.burst, dirt, g + Vector3.new(0, 0.3, 0), Vector3.yAxis, 8)
			for _ = 1, 6 do
				local s = rng:NextNumber(0.12, 0.3)
				local chip = Instance.new("Part")
				chip.Name = "BoneChip"
				chip.Size = Vector3.new(s, s * 0.5, s * 1.6)
				chip.CFrame = CFrame.new(g + Vector3.new(rng:NextNumber(-0.8, 0.8), 0.5, rng:NextNumber(-0.8, 0.8))) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
				chip.Color = Color3.fromRGB(176, 166, 140):Lerp(Color3.fromRGB(90, 80, 64), rng:NextNumber(0, 0.4))
				chip.CanQuery, chip.CanTouch = false, false
				chip.CollisionGroup = "Gibs"
				chip.Parent = Fx.folder
				chip.AssemblyLinearVelocity = Vector3.new(rng:NextNumber(-8, 8), rng:NextNumber(14, 24), rng:NextNumber(-8, 8))
				chip.AssemblyAngularVelocity = rng:NextUnitVector() * 12
				task.delay(rng:NextNumber(2, 3), function()
					TweenService:Create(chip, TweenInfo.new(0.5), { Transparency = 1 }):Play()
					task.delay(0.6, chip.Destroy, chip)
				end)
			end
			local s = Sfx.play("BoneCrack", g)
			if s then
				s.RollOffMaxDistance = 90
			end
		end)
	end
end

-- ---------------------------------------------------------------- the roar
local function mouthAttach(boss: Model): Attachment?
	local head = boss and boss:FindFirstChild("Head")
	if not head then
		return nil
	end
	local a = Instance.new("Attachment")
	a.Name = "Mouth"
	a.Position = Vector3.new(0, -0.2, -head.Size.Z * 0.5)
	a.Parent = head
	return a
end

-- the breath drawn in before the blast
function Necro.howlWarn(boss: Model, at: number)
	local a = mouthAttach(boss)
	if not a then
		return
	end
	local e = draw:Clone()
	e.Parent = a
	task.delay(math.max(0.1, at - workspace:GetServerTimeNow()), function()
		e.Enabled = false
		task.delay(0.8, a.Destroy, a)
	end)
end

-- an air ripple: a ForceField shell swelling out from the mouth, a second flat one racing over the floor
local function ripple(pos: Vector3, radius: number)
	local shell = part("Howl", Vector3.one * 2, CFrame.new(pos), Color3.fromRGB(214, 226, 236), Enum.Material.ForceField)
	shell.Shape = Enum.PartType.Ball
	shell.Transparency = 0.05
	TweenService:Create(shell, TweenInfo.new(0.55, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = Vector3.one * radius * 1.4, Transparency = 1 }):Play()
	task.delay(0.6, shell.Destroy, shell)
	local g = floor(pos - Vector3.new(0, 4, 0))
	local ring = part("HowlRing", Vector3.new(0.5, 2, 2), CFrame.new(g + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(230, 236, 240), Enum.Material.ForceField)
	ring.Shape = Enum.PartType.Cylinder
	TweenService:Create(ring, TweenInfo.new(0.7, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = Vector3.new(0.3, radius * 2, radius * 2), Transparency = 1 }):Play()
	task.delay(0.75, ring.Destroy, ring)
	return g
end

function Necro.howl(boss: Model, pos: Vector3, radius: number)
	local g = ripple(pos, radius)
	task.delay(0.12, ripple, pos, radius * 0.7)
	-- the plume rides the head while the pose holds the blast
	local a = mouthAttach(boss)
	if a then
		local e = breath:Clone()
		e.Parent = a
		task.delay(0.65, function()
			e.Enabled = false
			task.delay(1.5, a.Destroy, a)
		end)
	end
	for i = 1, 16 do
		local ang = (i / 16) * math.pi * 2
		local out = Vector3.new(math.cos(ang), 0.06, math.sin(ang))
		Fx.burst(kick, g + out * 2 + Vector3.new(0, 0.5, 0), out, 2)
	end
	local s = Sfx.play("BossRoar", boss and boss:FindFirstChild("Head") or pos)
	if s then
		s.PlaybackSpeed *= 0.82
		s.RollOffMaxDistance, s.RollOffMinDistance = 320, 24
	end
	local k = felt(pos, radius * 2.5)
	FirstPerson.kick(-6 * k, (rng:NextNumber() - 0.5) * 4 * k, (rng:NextNumber() - 0.5) * 8 * k)
end

-- ---------------------------------------------------------------- hit: a cold grip on the screen edges
local gui, frames
local function overlay()
	gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "Howl", true, false, 5
	frames = {}
	for _, d in { { UDim2.fromScale(1, 0.26), UDim2.fromScale(0, 0), 90 }, { UDim2.fromScale(1, 0.26), UDim2.fromScale(0, 0.74), 270 },
		{ UDim2.fromScale(0.22, 1), UDim2.fromScale(0, 0), 0 }, { UDim2.fromScale(0.22, 1), UDim2.fromScale(0.78, 0), 180 } } do
		local f = Instance.new("Frame")
		f.Size, f.Position, f.BorderSizePixel = d[1], d[2], 0
		f.BackgroundColor3 = Color3.fromRGB(14, 22, 30)
		f.BackgroundTransparency = 1
		local grad = Instance.new("UIGradient")
		grad.Rotation = d[3]
		grad.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
		grad.Parent = f
		f.Parent = gui
		table.insert(frames, f)
	end
	gui.Enabled = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function Necro.start()
	overlay()
	local player = Players.LocalPlayer
	local hitAt, length = -99, 1
	player:GetAttributeChangedSignal("HowlHit"):Connect(function()
		if player:GetAttribute("HowlHit") then
			hitAt = os.clock()
			length = math.max(1, (player:GetAttribute("StunnedUntil") or 0) - workspace:GetServerTimeNow())
			gui.Enabled = true
			FirstPerson.kick(-10, (rng:NextNumber() - 0.5) * 8, (rng:NextNumber() < 0.5 and -1 or 1) * 10)
		end
	end)
	RunService.RenderStepped:Connect(function()
		if not gui.Enabled then
			return
		end
		local a = (os.clock() - hitAt) / length
		if a >= 1 then
			gui.Enabled = false
			return
		end
		-- closes in hard, then breathes with the ringing as it lets go
		local k = (1 - a) ^ 1.3 * (0.85 + 0.15 * math.sin(os.clock() * 9))
		for _, f in frames do
			f.BackgroundTransparency = 1 - 0.85 * k
		end
	end)
end

return Necro
