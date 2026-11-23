-- The power-on moment (contract with Lane A, round 6):
--   Workspace attr PowerLeverAt (server time) = the lever starts its 0.4 s swing down -> PowerOn.lever():
--     heavy clunk, a burst of sparks + jagged arcs + a cold flash at the lever pivot (Level1 "PowerLever"
--     model), smoke curling off it, embers falling, camera jolt
--   Workspace attr Power -> true (the lever has landed) -> PowerOn.power(): generator hum + toast;
--     World/Power cascades the lights on. A build without the lever event plays both on Power.
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Fx = require(script.Parent.Parent.FX.Fx)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Notice = require(script.Parent.Parent.UI.Notice)

local PowerOn = {}

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local ARC_COLOR = Color3.fromRGB(176, 214, 255)

-- spark streaks: fast, gravity, drag, white-hot -> orange
local SPARKS = Fx.emitter({
	Texture = SPARK,
	Color = ColorSequence.new(Color3.fromRGB(255, 244, 220), Color3.fromRGB(255, 140, 40)),
	LightEmission = 1,
	LightInfluence = 0,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.16), NumberSequenceKeypoint.new(1, 0) }),
	Lifetime = NumberRange.new(0.35, 0.9),
	Speed = NumberRange.new(10, 24),
	SpreadAngle = Vector2.new(65, 65),
	Acceleration = Vector3.new(0, -45, 0),
	Drag = 2.5,
	Orientation = Enum.ParticleOrientation.VelocityParallel,
	Squash = NumberSequence.new(-2.5),
})
-- embers: slower, longer, fall to the floor
local EMBERS = Fx.emitter({
	Texture = SPARK,
	Color = ColorSequence.new(Color3.fromRGB(255, 170, 70), Color3.fromRGB(200, 60, 20)),
	LightEmission = 1,
	LightInfluence = 0,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.07), NumberSequenceKeypoint.new(1, 0.02) }),
	Lifetime = NumberRange.new(1.2, 2.2),
	Speed = NumberRange.new(2, 6),
	SpreadAngle = Vector2.new(80, 80),
	Acceleration = Vector3.new(0, -12, 0),
	Drag = 1,
})
-- smoke curling off the panel
local SMOKE_E = Fx.emitter({
	Texture = SMOKE,
	Color = ColorSequence.new(Color3.fromRGB(90, 94, 98)),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.55), NumberSequenceKeypoint.new(1, 1) }),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 3) }),
	Lifetime = NumberRange.new(2, 3.2),
	Speed = NumberRange.new(0.6, 1.6),
	SpreadAngle = Vector2.new(25, 25),
	Acceleration = Vector3.new(0.4, 1.4, 0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-30, 30),
	LightInfluence = 1,
})

local leverAt = -math.huge -- os.clock() of the last lever() play

function PowerOn.panel()
	local level = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Level1")
	local lever = level and level:FindFirstChild("PowerLever", true)
	if lever and lever:IsA("Model") then
		return lever:GetPivot()
	end
	local sw = level and level:FindFirstChild("Buyables") and level.Buyables:FindFirstChild("PowerSwitch")
	return sw and sw.CFrame or nil
end

-- jagged arcs: a few beams between points on the panel, re-shaped every frame for `time` s
local function arcs(cf, root, time)
	local beams = {}
	for i = 1, 3 do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = root, root
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = a0, a1
		b.Color = ColorSequence.new(ARC_COLOR)
		b.LightEmission, b.LightInfluence = 1, 0
		b.FaceCamera = true
		b.Segments = 6
		b.Width0, b.Width1 = 0.07, 0.03
		b.Transparency = NumberSequence.new(0.05)
		b.Parent = root
		beams[i] = { a0 = a0, a1 = a1, beam = b }
	end
	local start = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		if t > time then
			conn:Disconnect()
			for _, x in beams do
				x.beam:Destroy()
				x.a0:Destroy()
				x.a1:Destroy()
			end
			return
		end
		local on = math.random() < 0.75 - t / time * 0.5
		for _, x in beams do
			local r = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
			x.a0.WorldPosition = cf.Position + r * 0.9
			x.a1.WorldPosition = cf.Position + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 1.4
			x.beam.CurveSize0, x.beam.CurveSize1 = (math.random() - 0.5) * 1.6, (math.random() - 0.5) * 1.6
			x.beam.Enabled = on
		end
	end)
end

-- the power has landed: hum + toast (and the panel burst if the lever event never came)
function PowerOn.power()
	if os.clock() - leverAt > 3 then
		PowerOn.lever()
	end
	Notice.toast("POWER RESTORED")
	Sfx.play("PowerUpHum")
end

-- the breaker is thrown: the burst at the lever
function PowerOn.lever()
	leverAt = os.clock()
	local cf = PowerOn.panel()
	if not cf then
		return
	end
	local pos = cf.Position
	Sfx.play("BreakerClunk", pos)
	task.delay(0.08, Sfx.play, "PowerSparks", pos)
	task.delay(0.12, Sfx.play, "PowerArc", pos)

	-- everything locked to one anchored part at the panel face
	local root = Instance.new("Part")
	root.Name = "PowerOnFX"
	root.Anchored, root.CanCollide, root.CanQuery, root.CanTouch, root.CastShadow = true, false, false, false, false
	root.Transparency = 1
	root.Size = Vector3.one * 0.2
	root.CFrame = cf
	root.Parent = Fx.folder

	local up = Instance.new("Attachment") -- emitters spray along its UpVector (world up at the panel)
	up.Parent = root
	local sparks, embers, smoke = SPARKS:Clone(), EMBERS:Clone(), SMOKE_E:Clone()
	sparks.Parent, embers.Parent, smoke.Parent = up, up, up
	sparks:Emit(45)
	embers:Emit(18)
	-- a sputter of smaller bursts for ~1.2 s
	sparks.Rate, sparks.Enabled = 24, true
	smoke.Rate, smoke.Enabled = 6, true
	task.delay(1.2, function()
		sparks.Enabled = false
	end)
	task.delay(2.4, function()
		smoke.Enabled = false
	end)

	-- cold flash: a bright point light that pops and stutters out
	local light = Instance.new("PointLight")
	light.Color = ARC_COLOR
	light.Range = 16
	light.Brightness = 4
	light.Shadows = false
	light.Parent = root
	task.spawn(function()
		for _ = 1, 6 do
			light.Brightness = 1 + math.random() * 3
			task.wait(0.04 + math.random() * 0.06)
		end
		TweenService:Create(light, TweenInfo.new(0.5), { Brightness = 0 }):Play()
	end)
	arcs(cf, root, 0.9)

	-- the jolt: a hard kick, then two smaller aftershocks
	FirstPerson.kick(2.2, (math.random() - 0.5) * 2, (math.random() - 0.5) * 3)
	task.delay(0.18, FirstPerson.kick, -1, (math.random() - 0.5) * 1.2, (math.random() - 0.5) * 2)
	task.delay(0.4, FirstPerson.kick, 0.6, 0, (math.random() - 0.5) * 1)

	task.delay(4, root.Destroy, root)
end

return PowerOn
