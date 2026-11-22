-- Flickering fixtures: anything tagged "Flicker" (a Light, or a part holding lights + glow parts)
-- stutters now and then. Only fixtures within RANGE of the camera are touched, 20 times a second.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Sfx = require(script.Parent.Parent.FX.Sfx)
local Look = require(script.Parent.Look)

local RANGE = 90
local STEP = 1 / 20

local Flicker = {}

local fixtures = {} -- inst -> state

local function track(inst)
	local state = { lights = {}, glows = {}, next = os.clock() + math.random() * 6, dark = false }
	local parts = inst:IsA("BasePart") and { inst } or {}
	for _, d in inst:GetDescendants() do
		if d:IsA("Light") then
			table.insert(state.lights, { light = d, base = Look.grade(d) })
		elseif d:IsA("BasePart") and d.Material == Enum.Material.Neon then
			table.insert(state.glows, d)
		end
	end
	if inst:IsA("Light") then
		table.insert(state.lights, { light = inst, base = Look.grade(inst) })
	end
	for _, p in parts do
		if p.Material == Enum.Material.Neon then
			table.insert(state.glows, p)
		end
	end
	inst.DescendantAdded:Connect(function(d)
		if d:IsA("Light") then
			table.insert(state.lights, { light = d, base = Look.grade(d) })
		elseif d:IsA("BasePart") and d.Material == Enum.Material.Neon then
			table.insert(state.glows, d)
		end
	end)
	state.pos = inst:IsA("BasePart") and inst.Position or (inst.Parent and inst.Parent:IsA("BasePart") and inst.Parent.Position)
		or (inst:IsA("Model") and inst:GetPivot().Position)
	fixtures[inst] = state
end

local function show(state, level)
	for _, l in state.lights do
		l.light.Brightness = l.base * level
	end
	local dark = level < 0.5
	if dark ~= state.dark then
		state.dark = dark
		for _, g in state.glows do
			g.Transparency = dark and 0.6 or 0
		end
	end
end

function Flicker.start()
	for _, inst in CollectionService:GetTagged("Flicker") do
		track(inst)
	end
	CollectionService:GetInstanceAddedSignal("Flicker"):Connect(track)
	CollectionService:GetInstanceRemovedSignal("Flicker"):Connect(function(inst)
		fixtures[inst] = nil
	end)

	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < STEP then
			return
		end
		acc = 0
		local cam = workspace.CurrentCamera.CFrame.Position
		local now = os.clock()
		for _, state in fixtures do
			if state.pos and (state.pos - cam).Magnitude < RANGE then
				if now >= state.next then
					-- a burst: a few quick drops, then a long steady gap
					state.burst = math.random(2, 5)
					state.next = now + 4 + math.random() * 8
					if math.random() < 0.5 then
						Sfx.play("LightFlicker", state.pos)
					end
				end
				if state.burst and state.burst > 0 then
					state.burst -= 1
					show(state, math.random() < 0.6 and 0.1 or 0.7)
				elseif state.dark or state.burst == 0 then
					state.burst = nil
					show(state, 1)
				end
			end
		end
	end)
end

return Flicker
