-- Performance mode (Settings PerfMode, user 2026-12-03: "add performance mode in settings"): for weak PCs and phones.
-- Looks only, applied live, everything put back when it's switched off. Gameplay is untouched: all of this is
-- local rendering (nothing here replicates or changes a hit, a hitbox or a timer the server keeps).
--   * FX/Quality pins its lowest budget (fewer casings, drops, decals, tracers, voices; smaller bursts)
--   * the expensive post effects go (bloom, blur, depth of field, sun rays); the map grade (Look's ColorCorrection),
--     the Atmosphere and the feedback tints (gas, concussion, brightness) stay, so it still looks like DAWN
--   * motion blur off (FX/MotionBlur)
--   * no shadows from the game's lights, none from zombies, corpses and gibs
--   * world particle emitters at RATE of their rate (the first-person gun's own flashes are kept)
--   * corpses and gibs leave the screen sooner (Quality.lifeScale: casings and mags too)
--   * detail distances shorter (Quality.distanceScale; zombie eye glows already follow Quality.low)
local Lighting = game:GetService("Lighting")

local Settings = require(script.Parent.Parent.Settings)

local PerfMode = {}

local RATE = 0.4
local CORPSE_HIDE = 3 -- s after death (the server keeps the body 8 s: Config.Zombies.CorpseTime)
local GIB_HIDE = 4 -- s (the server keeps a severed limb 12 s: Zombie/Gore)
local HEAVY = { "BloomEffect", "BlurEffect", "DepthOfFieldEffect", "SunRaysEffect" }

local on = false
local conns = {}
-- instance -> { prop -> the owner's value }: what we overrode, put back when it's switched off. An owner that writes
-- the property again while we hold it (Concussion's blur, a Look re-grade) has its new value kept as the one to restore.
local held = setmetatable({}, { __mode = "k" })
local writing = false

local function hold(inst: Instance, prop: string, value: any)
	local h = held[inst]
	if not h then
		h = {}
		held[inst] = h
	end
	if h[prop] == nil then
		h[prop] = (inst :: any)[prop]
		table.insert(conns, inst:GetPropertyChangedSignal(prop):Connect(function()
			if writing or not on then
				return
			end
			local now = (inst :: any)[prop]
			if now ~= value then
				h[prop] = now
				writing = true
				(inst :: any)[prop] = value
				writing = false
			end
		end))
	end
	writing = true
	(inst :: any)[prop] = value
	writing = false
end

-- particle rates follow their owner's writes (ToxicCloud, BoxLift, BoxFX set rates every frame or on state)
local function holdRate(e: ParticleEmitter)
	local h = held[e]
	if not h then
		h = {}
		held[e] = h
	end
	if h.Rate ~= nil then
		return
	end
	h.Rate = e.Rate
	local mine = e.Rate * RATE
	table.insert(conns, e:GetPropertyChangedSignal("Rate"):Connect(function()
		if writing or not on then
			return
		end
		if math.abs(e.Rate - mine) > 1e-3 then
			h.Rate = e.Rate
			mine = e.Rate * RATE
			writing = true
			e.Rate = mine
			writing = false
		end
	end))
	writing = true
	e.Rate = mine
	writing = false
end

local function isHeavy(inst: Instance): boolean
	for _, class in HEAVY do
		if inst:IsA(class) then
			return true
		end
	end
	return false
end

local function effect(inst: Instance)
	if isHeavy(inst) then
		hold(inst, "Enabled", false)
	end
end

local function hideLater(model: Instance, after: number)
	task.delay(after, function()
		if on and model.Parent then
			-- a local reparent only: the server still owns and later destroys it
			model.Parent = nil
		end
	end)
end

local function zombie(z: Instance)
	local hum = z:FindFirstChildOfClass("Humanoid") or z:WaitForChild("Humanoid", 5)
	if not hum or not on then
		return
	end
	if hum.Health <= 0 then
		hideLater(z, CORPSE_HIDE)
		return
	end
	table.insert(conns, hum.Died:Once(function()
		hideLater(z, CORPSE_HIDE)
	end))
end

local function camera(): Instance?
	return workspace.CurrentCamera
end

local function worldThing(d: Instance)
	if d:IsA("Light") then
		-- after Look grades a newly streamed light (same frame), so the graded value is the one put back
		task.defer(function()
			if on and d.Parent then
				hold(d, "Shadows", false)
			end
		end)
	elseif d:IsA("ParticleEmitter") then
		local cam = camera()
		if not (cam and d:IsDescendantOf(cam)) then
			holdRate(d)
		end
	elseif d:IsA("PostEffect") and d.Parent == camera() then
		effect(d)
	end
end

local function noShadow(root: Instance)
	local function part(d)
		if d:IsA("BasePart") and d.CastShadow then
			hold(d, "CastShadow", false)
		end
	end
	for _, d in root:GetDescendants() do
		part(d)
	end
	table.insert(conns, root.DescendantAdded:Connect(part))
end

local function folder(name: string, fn: (Instance) -> ())
	local f = workspace:FindFirstChild(name)
	if f then
		fn(f)
	else
		table.insert(conns, workspace.ChildAdded:Connect(function(c)
			if c.Name == name and on then
				fn(c)
			end
		end))
	end
end

local function enable()
	for _, c in Lighting:GetChildren() do
		effect(c)
	end
	table.insert(conns, Lighting.ChildAdded:Connect(effect))
	local cam = camera()
	for _, c in cam and cam:GetChildren() or {} do
		effect(c)
	end
	for _, d in workspace:GetDescendants() do
		if d:IsA("Light") then
			hold(d, "Shadows", false)
		elseif d:IsA("ParticleEmitter") and not (cam and d:IsDescendantOf(cam)) then
			holdRate(d)
		end
	end
	table.insert(conns, workspace.DescendantAdded:Connect(worldThing))
	folder("Zombies", function(f)
		noShadow(f)
		for _, z in f:GetChildren() do
			task.spawn(zombie, z)
		end
		table.insert(conns, f.ChildAdded:Connect(function(z)
			task.spawn(zombie, z)
		end))
	end)
	folder("Gibs", function(f)
		noShadow(f)
		for _, g in f:GetChildren() do
			hideLater(g, GIB_HIDE)
		end
		table.insert(conns, f.ChildAdded:Connect(function(g)
			hideLater(g, GIB_HIDE)
		end))
	end)
end

local function disable()
	for _, c in conns do
		c:Disconnect()
	end
	table.clear(conns)
	writing = true
	for inst, h in held do
		for prop, value in h do
			pcall(function()
				(inst :: any)[prop] = value
			end)
		end
	end
	writing = false
	table.clear(held)
end

function PerfMode.start()
	Settings.watch("PerfMode", function(v)
		v = v == true
		if v == on then
			return
		end
		on = v
		if on then
			enable()
		else
			disable()
		end
		game:GetService("Players").LocalPlayer:SetAttribute("PerfMode", on) -- (for anything that only reads attrs)
	end)
end

return PerfMode
