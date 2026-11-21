-- Tier zombie effects from the server's ZombieFX events: bullets sparking off riot armour, and a Bloater
-- bursting (wet blast, bile chunks, a lingering green gas cloud).
local TweenService = game:GetService("TweenService")

local Net = require(script.Parent.Parent.Net)
local Fx = require(script.Parent.Parent.FX.Fx)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Settings = require(script.Parent.Parent.Settings)

local rng = Random.new()
local BILE = Color3.fromRGB(150, 196, 60)

local sparks = Fx.emitter({
	Texture = "rbxasset://textures/particles/sparkles_main.dds",
	Color = ColorSequence.new(Color3.fromRGB(255, 236, 180), Color3.fromRGB(255, 150, 60)),
	LightEmission = 1,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.18), NumberSequenceKeypoint.new(1, 0.02) }),
	Lifetime = NumberRange.new(0.12, 0.3),
	Speed = NumberRange.new(14, 30),
	SpreadAngle = Vector2.new(40, 40),
	Acceleration = Vector3.new(0, -60, 0),
	Drag = 2,
})
local puff = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(150, 146, 140)),
	LightInfluence = 1,
	Size = NumberSequence.new(0.3, 1.1),
	Transparency = NumberSequence.new(0.5, 1),
	Lifetime = NumberRange.new(0.25, 0.45),
	Speed = NumberRange.new(2, 4),
	SpreadAngle = Vector2.new(30, 30),
})
local splash = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(120, 160, 46), Color3.fromRGB(70, 40, 20)),
	LightInfluence = 1,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0.15) }),
	Lifetime = NumberRange.new(0.5, 1),
	Speed = NumberRange.new(14, 28),
	SpreadAngle = Vector2.new(180, 180),
	Acceleration = Vector3.new(0, -60, 0),
	Rotation = NumberRange.new(0, 360),
})
local gas = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(128, 168, 60), Color3.fromRGB(82, 100, 50)),
	LightInfluence = 0.8,
	LightEmission = 0.15,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 9) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.7, 0.75), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(2.5, 4),
	Speed = NumberRange.new(3, 10),
	SpreadAngle = Vector2.new(180, 180),
	Drag = 2,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-20, 20),
	Acceleration = Vector3.new(0, 0.8, 0),
})

local function spark(pos: Vector3, normal: Vector3)
	Fx.burst(sparks, pos, normal, rng:NextInteger(8, 14))
	Fx.burst(puff, pos, normal, 3)
	Sfx.play("Ricochet", pos)
end

local function burst(pos: Vector3, radius: number)
	local gore = Settings.get("Blood")
	Fx.burst(gas, pos, Vector3.yAxis, 18)
	if gore then
		Fx.burst(splash, pos, Vector3.yAxis, 60)
	end
	-- a lingering cloud that drifts and thins out
	local holder = Instance.new("Part")
	holder.Name = "GasCloud"
	holder.Anchored = true
	holder.CanCollide, holder.CanQuery, holder.CanTouch = false, false, false
	holder.Transparency = 1
	holder.Size = Vector3.new(radius * 0.8, 2, radius * 0.8)
	holder.CFrame = CFrame.new(pos - Vector3.new(0, 1.5, 0))
	holder.Parent = Fx.folder
	local cloud = gas:Clone()
	cloud.Speed = NumberRange.new(0.5, 1.5)
	cloud.Rate = 6
	cloud.Shape = Enum.ParticleEmitterShape.Box
	cloud.Enabled = true
	cloud.Parent = holder
	local light = Instance.new("PointLight")
	light.Color = BILE
	light.Range = radius
	light.Brightness = 2.5
	light.Parent = holder
	TweenService:Create(light, TweenInfo.new(0.6), { Brightness = 0.4 }):Play()
	task.delay(4, function()
		cloud.Rate = 0
		TweenService:Create(light, TweenInfo.new(2), { Brightness = 0 }):Play()
	end)
	task.delay(9, holder.Destroy, holder)
	-- bile splats on the floor around
	if gore then
		for _ = 1, 7 do
			local at = pos + Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * radius * 0.5
			local hit = workspace:Raycast(at + Vector3.new(0, 2, 0), Vector3.new(0, -12, 0))
			if hit then
				Fx.disc(hit.Position, hit.Normal, rng:NextNumber(0.8, 1.8), Color3.fromRGB(88, 112, 34), 20)
			end
		end
	end
	Sfx.play("BloaterPop", pos)
	Sfx.play("GasHiss", pos)
	local d = (workspace.CurrentCamera.CFrame.Position - pos).Magnitude
	if d < radius * 2 then
		local k = 1 - d / (radius * 2)
		FirstPerson.kick(-5 * k, (rng:NextNumber() - 0.5) * 4 * k, (rng:NextNumber() - 0.5) * 6 * k)
	end
end

Net.on("ZombieFX", function(e)
	if type(e) ~= "table" or typeof(e.pos) ~= "Vector3" then
		return
	end
	if e.kind == "Spark" then
		spark(e.pos, typeof(e.normal) == "Vector3" and e.normal or Vector3.yAxis)
	elseif e.kind == "Burst" then
		burst(e.pos, e.radius or 10)
	end
end)

return {}
