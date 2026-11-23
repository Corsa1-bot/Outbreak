-- Lights follow Workspace attr Power (Lane A's power switch):
--   tag PowerLight     -> Light instance (or part holding lights) on only with power
--   tag EmergencyLight -> on (light + neon panel) only before power (dim red)
--   tag PowerNeon      -> part glows (Neon) only with power, dark plastic before
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")

local Sfx = require(script.Parent.Parent.FX.Sfx)
local Look = require(script.Parent.Look)
local PowerOn = require(script.Parent.PowerOn)

local CASCADE = 2.4 -- seconds from the first zone lighting up to the last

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

local function posOf(light)
	local p = light.Parent
	return p and (p:IsA("BasePart") and p.Position or p:IsA("Attachment") and p.WorldPosition) or nil
end

-- a light coming on: a couple of failed strikes, then it settles
local function strike(light, delay)
	task.delay(delay, function()
		if not Power.on() then
			return
		end
		local goal = brightness[light] or Look.grade(light)
		light.Enabled = true
		for _ = 1, math.random(1, 3) do
			light.Brightness = goal * (0.5 + math.random() * 0.5)
			task.wait(0.03 + math.random() * 0.05)
			light.Brightness = 0
			task.wait(0.05 + math.random() * 0.12)
		end
		TweenService:Create(light, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { Brightness = goal }):Play()
	end)
end

-- neon buzzing to life: stutters between dark and lit with a zap, then stays on
local function buzzOn(part, delay)
	task.delay(delay, function()
		if not Power.on() or not part:IsA("BasePart") then
			return
		end
		Sfx.play("NeonOn", part.Position)
		for _ = 1, math.random(3, 6) do
			setNeon(part, true)
			task.wait(0.04 + math.random() * 0.1)
			setNeon(part, false)
			task.wait(0.05 + math.random() * 0.15)
		end
		setNeon(part, true)
	end)
end

-- Power just came on: zone by zone outward from the panel over CASCADE seconds (nearest zone first).
local function cascade()
	local panel = PowerOn.panel()
	local origin = panel and panel.Position or Vector3.zero
	local items = {} -- { kind, inst, pos, zone }
	for _, inst in CollectionService:GetTagged("PowerLight") do
		for _, light in lightsOf(inst) do
			local pos = posOf(light)
			if pos then
				table.insert(items, { "light", light, pos, Look.zoneAt(pos) })
			end
		end
	end
	for _, part in CollectionService:GetTagged("PowerNeon") do
		if part:IsA("BasePart") then
			table.insert(items, { "neon", part, part.Position, Look.zoneAt(part.Position) })
		end
	end
	-- zone order = distance from the panel to the zone's nearest fixture
	local near = {}
	for _, it in items do
		local d = (it[3] - origin).Magnitude
		near[it[4]] = math.min(near[it[4]] or math.huge, d)
	end
	local order = {}
	for zone in near do
		table.insert(order, zone)
	end
	table.sort(order, function(a, b)
		return near[a] < near[b]
	end)
	local rank = {}
	for i, zone in order do
		rank[zone] = i - 1
	end
	local step = CASCADE / math.max(#order - 1, 1)
	for _, it in items do
		local delay = 0.35 + rank[it[4]] * step + math.random() * 0.3
		if it[1] == "light" then
			strike(it[2], delay)
		else
			buzzOn(it[2], delay)
		end
	end
	-- the emergency reds drop out with the clunk
	for _, inst in CollectionService:GetTagged("EmergencyLight") do
		setLights(inst, false, 0.15)
		setNeon(inst, false)
	end
end

function Power.on()
	return workspace:GetAttribute("Power") == true
end

function Power.start()
	apply(0)
	workspace:GetAttributeChangedSignal("Power"):Connect(function()
		if Power.on() then
			PowerOn.power()
			cascade()
		else
			apply(0)
		end
	end)
	-- the lever starts swinging (server time stamp; ignore a stale one from before we joined)
	workspace:GetAttributeChangedSignal("PowerLeverAt"):Connect(function()
		local at = workspace:GetAttribute("PowerLeverAt")
		if type(at) == "number" and workspace:GetServerTimeNow() - at < 2 then
			PowerOn.lever()
		end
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
