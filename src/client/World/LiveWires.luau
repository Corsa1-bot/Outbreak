-- The cut wires in the floor cracks and torn ceilings (Build/Remodel: tag LiveWires, attachments SparkTip<n>): every few
-- seconds one end near you arcs - a stutter of blue-white light, falling sparks, a crackle.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Fx = require(script.Parent.Parent.FX.Fx)
local Sfx = require(script.Parent.Parent.FX.Sfx)

local NEAR = 60
local TEX = "rbxasset://textures/particles/sparkles_main.dds"
local HOT, WARM = Color3.fromRGB(214, 236, 255), Color3.fromRGB(255, 176, 84)

local DROPS = Fx.emitter({
	Texture = TEX, Color = ColorSequence.new(HOT, WARM), LightEmission = 1, LightInfluence = 0,
	Orientation = Enum.ParticleOrientation.VelocityParallel,
	Size = NumberSequence.new(0.1, 0), Squash = NumberSequence.new(1.8, 2.4),
	Lifetime = NumberRange.new(0.35, 0.9), Speed = NumberRange.new(3, 10), SpreadAngle = Vector2.new(70, 70),
	Acceleration = Vector3.new(0, -34, 0), Drag = 1,
})
local SMOKE = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(120, 124, 128)), LightInfluence = 0.6,
	Size = NumberSequence.new(0.15, 0.9),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.75), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(0.8, 1.5), Speed = NumberRange.new(0.5, 1.4), SpreadAngle = Vector2.new(25, 25),
	Acceleration = Vector3.new(0, 1.5, 0), Rotation = NumberRange.new(0, 360),
})

local rng = Random.new()
local LiveWires = {}

function LiveWires.arc(model: Instance)
	local tips = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Attachment") and d.Name:match("^SparkTip") then
			table.insert(tips, d)
		end
	end
	if #tips == 0 then
		return
	end
	local tip = tips[rng:NextInteger(1, #tips)]
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = HOT, 9, 0, false
	light.Parent = tip
	Sfx.play("PowerSparks", tip.WorldPosition)
	local pops = rng:NextInteger(2, 4)
	for _ = 1, pops do
		light.Brightness = rng:NextNumber(1.5, 3)
		Fx.burst(DROPS, tip.WorldPosition, Vector3.yAxis, rng:NextInteger(4, 9))
		task.wait(rng:NextNumber(0.03, 0.07))
		light.Brightness = 0
		task.wait(rng:NextNumber(0.04, 0.16))
	end
	Fx.burst(SMOKE, tip.WorldPosition, Vector3.yAxis, 2)
	light:Destroy()
end

function LiveWires.start()
	local due = {}
	local check = 0
	RunService.Heartbeat:Connect(function(dt)
		check += dt
		if check < 0.25 then
			return
		end
		check = 0
		local now, camera = os.clock(), workspace.CurrentCamera
		for _, m in CollectionService:GetTagged("LiveWires") do
			if not due[m] then
				due[m] = now + rng:NextNumber(1, 6)
			elseif now >= due[m] then
				due[m] = now + rng:NextNumber(3, 9)
				if (m:GetPivot().Position - camera.CFrame.Position).Magnitude < NEAR then
					task.spawn(LiveWires.arc, m)
				end
			end
		end
	end)
end

return LiveWires
