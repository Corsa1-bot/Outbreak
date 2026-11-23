-- Lights follow Workspace attr Power (Lane A's power switch):
--   tag PowerLight     -> Light instance (or part holding lights) on only with power
--   tag EmergencyLight -> on (light + neon panel) only before power (dim red)
--   tag PowerNeon      -> part glows (Neon) only with power, dark plastic before
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")

local Sfx = require(script.Parent.Parent.FX.Sfx)
local Look = require(script.Parent.Look)

local Power = {}

local brightness = {} -- light -> authored brightness
local neonColor = {} -- part -> authored colour
local watched = {} -- tagged inst -> true once we follow its late (streamed) lights

local function lightsOf(inst)
	if inst:IsA("Light") then
		return { inst }
	end
	local list = {}
	for _, d in inst:GetDescendants() do
		if d:IsA("Light") then
			table.insert(list, d)
		end
	end
	return list
end

local function setLights(inst, on, time)
	for _, light in lightsOf(inst) do
		brightness[light] = brightness[light] or Look.grade(light)
		light.Enabled = true
		local goal = on and brightness[light] or 0
		if time > 0 then
			TweenService:Create(light, TweenInfo.new(time, Enum.EasingStyle.Quad), { Brightness = goal }):Play()
		else
			light.Brightness = goal
		end
	end
end

local function setNeon(part, on)
	if not part:IsA("BasePart") then
		return
	end
	neonColor[part] = neonColor[part] or Look.glowColor(part) -- capped so big glows don't clip to white
	part.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
	part.Color = on and neonColor[part] or neonColor[part]:Lerp(Color3.new(0, 0, 0), 0.6)
end

-- With StreamingEnabled a tagged model can arrive before its lights: apply to them as they stream in.
local function watch(inst, isOn)
	if watched[inst] or inst:IsA("Light") then
		return
	end
	watched[inst] = true
	inst.DescendantAdded:Connect(function(d)
		if d:IsA("Light") then
			setLights(d, isOn(), 0)
		end
	end)
end

local function apply(time)
	local on = workspace:GetAttribute("Power") == true
	for _, inst in CollectionService:GetTagged("PowerLight") do
		setLights(inst, on, time)
		watch(inst, Power.on)
	end
	for _, inst in CollectionService:GetTagged("EmergencyLight") do
		setLights(inst, not on, time)
		setNeon(inst, not on)
		watch(inst, function()
			return not Power.on()
		end)
	end
	for _, part in CollectionService:GetTagged("PowerNeon") do
		setNeon(part, on)
	end
end

function Power.on()
	return workspace:GetAttribute("Power") == true
end

function Power.start()
	apply(0)
	workspace:GetAttributeChangedSignal("Power"):Connect(function()
		if Power.on() then
			Sfx.play("PowerOn")
		end
		apply(1.5)
	end)
	CollectionService:GetInstanceAddedSignal("PowerLight"):Connect(function(inst)
		setLights(inst, Power.on(), 0)
		watch(inst, Power.on)
	end)
	CollectionService:GetInstanceAddedSignal("EmergencyLight"):Connect(function(inst)
		setLights(inst, not Power.on(), 0)
		setNeon(inst, not Power.on())
		watch(inst, function()
			return not Power.on()
		end)
	end)
	CollectionService:GetInstanceAddedSignal("PowerNeon"):Connect(function(part)
		setNeon(part, Power.on())
	end)
end

return Power
