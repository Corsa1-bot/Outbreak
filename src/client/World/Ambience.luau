-- Client ambience for Map 1:
--   * night bed + low wind (2D), quieter indoors (zones 1, 2, 4)
--   * hums: parts/attachments tagged "Hum" with attr Sound ("FluorescentHum"/"FridgeHum"/"NeonBuzz"),
--     only alive within HUM_RANGE of the camera
--   * distant groans now and then while a game is running
--   * dust motes floating around the camera, fog patches on parts tagged "FogPatch" (distance-culled)
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Sfx = require(script.Parent.Parent.FX.Sfx)
local Fx = require(script.Parent.Parent.FX.Fx)
local Look = require(script.Parent.Look)
local Settings = require(script.Parent.Parent.Settings)

local HUM_RANGE = 45
local FOG_RANGE = 160
local INDOOR = { [1] = true, [2] = true, [4] = true }

local Ambience = {}

local MOTES = Fx.emitter({
	Texture = "rbxasset://textures/particles/sparkles_main.dds",
	Color = ColorSequence.new(Color3.fromRGB(214, 206, 188)),
	Size = NumberSequence.new(0.06),
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.55),
		NumberSequenceKeypoint.new(0.7, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	}),
	Lifetime = NumberRange.new(6, 10),
	Rate = 14,
	Speed = NumberRange.new(0.05, 0.25),
	SpreadAngle = Vector2.new(180, 180),
	Acceleration = Vector3.new(0, 0.03, 0),
	RotSpeed = NumberRange.new(-20, 20),
	LightEmission = 0.2,
	LightInfluence = 1,
	Enabled = true,
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
})

local FOG = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(70, 84, 86)),
	Size = NumberSequence.new(10, 18),
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.4, 0.86),
		NumberSequenceKeypoint.new(1, 1),
	}),
	Lifetime = NumberRange.new(12, 18),
	Rate = 0.5,
	Speed = NumberRange.new(0.2, 0.6),
	SpreadAngle = Vector2.new(180, 10),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-4, 4),
	LightInfluence = 1,
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
})

local hums = {} -- holder -> Sound or false
local fogs = {} -- part -> emitter

local function holderPos(inst)
	if inst:IsA("Attachment") then
		return inst.WorldPosition
	elseif inst:IsA("BasePart") then
		return inst.Position
	end
	return nil
end

local function addFog(part)
	if part:IsA("BasePart") and not fogs[part] then
		local e = FOG:Clone()
		e.Enabled = false
		e.Parent = part
		fogs[part] = e
	end
end

function Ambience.start()
	local bed = Sfx.loop("NightBed")
	local wind = Sfx.loop("WindLow")
	local bedVolume = bed and bed.Volume or 0
	local windVolume = wind and wind.Volume or 0

	local motes = Instance.new("Part")
	motes.Name = "Motes"
	motes.Anchored, motes.CanCollide, motes.CanQuery, motes.CanTouch = true, false, false, false
	motes.Transparency = 1
	motes.Size = Vector3.new(36, 14, 36)
	motes.Parent = Fx.folder
	local motesEmitter = MOTES:Clone()
	motesEmitter.Parent = motes
	Settings.watch("Particles", function(on)
		motesEmitter.Enabled = on
	end)

	for _, inst in CollectionService:GetTagged("Hum") do
		hums[inst] = false
	end
	CollectionService:GetInstanceAddedSignal("Hum"):Connect(function(inst)
		hums[inst] = false
	end)
	CollectionService:GetInstanceRemovedSignal("Hum"):Connect(function(inst)
		if hums[inst] then
			hums[inst]:Destroy()
		end
		hums[inst] = nil
	end)
	for _, part in CollectionService:GetTagged("FogPatch") do
		addFog(part)
	end
	CollectionService:GetInstanceAddedSignal("FogPatch"):Connect(addFog)

	local nextGroan = os.clock() + 15
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.5 then
			return
		end
		acc = 0
		local cam = workspace.CurrentCamera.CFrame.Position
		motes.CFrame = CFrame.new(cam)

		local inside = INDOOR[Look.zone or 0]
		if bed then
			bed.Volume += ((inside and bedVolume * 0.35 or bedVolume) - bed.Volume) * 0.3
		end
		if wind then
			wind.Volume += ((inside and windVolume * 0.4 or windVolume) - wind.Volume) * 0.3
		end

		for inst, sound in hums do
			local pos = holderPos(inst)
			local near = pos and (pos - cam).Magnitude < HUM_RANGE
			if near and not sound then
				hums[inst] = Sfx.loop(inst:GetAttribute("Sound") or "FluorescentHum", inst) or false
			elseif not near and sound then
				sound:Destroy()
				hums[inst] = false
			end
		end

		for part, e in fogs do
			e.Enabled = Settings.get("Particles") and (part.Position - cam).Magnitude < FOG_RANGE
		end

		if workspace:GetAttribute("GameState") == "Playing" and os.clock() > nextGroan then
			nextGroan = os.clock() + 18 + math.random() * 24
			local a = math.random() * math.pi * 2
			Sfx.play("DistantGroan", cam + Vector3.new(math.cos(a), 0, math.sin(a)) * (30 + math.random() * 15))
		end
	end)
end

return Ambience
