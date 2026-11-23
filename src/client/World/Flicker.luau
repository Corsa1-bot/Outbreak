-- Flickering fixtures: anything tagged "Flicker" (a Light, or a part holding lights + glow parts) keeps
-- flickering before AND after power. Irregular: long steady gaps (3-25 s, mostly short, now and then long)
-- broken by a burst - a stutter of quick drops, a dropout (dark 0.4-1.5 s, then sputters back) or a dim
-- wobble - each with a buzz at the fixture. A fixture that is also a PowerLight stays dark until power.
-- Lane A's FX_* parts (fires, flares) burn instead: a continuous firelight wobble, never power-gated;
-- attr Siren = true (the cruiser bar) swaps red/blue. Only fixtures within RANGE of the camera are
-- touched, 20 times a second.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Sfx = require(script.Parent.Parent.FX.Sfx)
local Look = require(script.Parent.Look)

local RANGE = 90
local STEP = 1 / 20

local Flicker = {}

local fixtures = {} -- inst -> state

local function gated(inst, light)
	return CollectionService:HasTag(inst, "PowerLight") or CollectionService:HasTag(light, "PowerLight")
		or (light.Parent and CollectionService:HasTag(light.Parent, "PowerLight"))
end

local function powered(state)
	return not state.gated or workspace:GetAttribute("Power") == true
end

local function gap()
	local r = math.random()
	return 3 + r * r * 22
end

-- a burst = a list of { time offset, level } steps
local function burst()
	local steps, t = {}, 0
	local kind = math.random()
	if kind < 0.55 then -- stutter
		for _ = 1, math.random(3, 7) do
			table.insert(steps, { t, math.random() < 0.6 and 0.08 or 0.55 })
			t += 0.04 + math.random() * 0.08
			table.insert(steps, { t, 1 })
			t += 0.03 + math.random() * 0.1
		end
	elseif kind < 0.8 then -- dropout, then sputter back
		table.insert(steps, { 0, 0 })
		t = 0.4 + math.random() * 1.1
		for _ = 1, math.random(2, 3) do
			table.insert(steps, { t, 0.7 })
			t += 0.05 + math.random() * 0.06
			table.insert(steps, { t, 0.05 })
			t += 0.06 + math.random() * 0.1
		end
	else -- dim wobble
		for _ = 1, math.random(4, 8) do
			table.insert(steps, { t, 0.4 + math.random() * 0.4 })
			t += 0.06 + math.random() * 0.08
		end
	end
	table.insert(steps, { t, 1 })
	return steps, kind < 0.55 and "FlickerBuzz" or "LightFlicker"
end

local function addLight(state, inst, light)
	state.gated = state.gated or gated(inst, light)
	table.insert(state.lights, { light = light, base = Look.grade(light) })
end

local SIREN = { Color3.fromRGB(255, 40, 40), Color3.fromRGB(50, 90, 255) }

local function track(inst)
	local state = { lights = {}, glows = {}, next = os.clock() + math.random() * 6, level = 1 }
	state.fire = inst.Name:match("^FX_") ~= nil and not inst:GetAttribute("Siren")
	state.siren = inst:GetAttribute("Siren") == true
	local function add(d)
		if d:IsA("Light") then
			addLight(state, inst, d)
		elseif d:IsA("BasePart") and d.Material == Enum.Material.Neon then
			table.insert(state.glows, d)
		end
	end
	add(inst)
	for _, d in inst:GetDescendants() do
		add(d)
	end
	inst.DescendantAdded:Connect(add)
	state.pos = inst:IsA("BasePart") and inst.Position or (inst.Parent and inst.Parent:IsA("BasePart") and inst.Parent.Position)
		or (inst:IsA("Model") and inst:GetPivot().Position)
	fixtures[inst] = state
end

local function show(state, level)
	if level == state.level then
		return
	end
	state.level = level
	for _, l in state.lights do
		l.light.Brightness = l.base * level
	end
	for _, g in state.glows do
		g.Transparency = level < 0.5 and 0.6 or 0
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
			if state.pos and (state.fire or state.siren) and (state.pos - cam).Magnitude < RANGE then
				if state.siren then
					-- red / blue, swapping a few times a second with a short double-flash
					local phase = (now * 2.6) % 2
					local colour = SIREN[phase < 1 and 1 or 2]
					local on = (phase % 1) < 0.42 or ((phase % 1) > 0.55 and (phase % 1) < 0.8)
					for _, l in state.lights do
						l.light.Color = colour
						l.light.Brightness = on and l.base or l.base * 0.15
					end
					for _, g in state.glows do
						g.Color = colour
					end
				else
					-- firelight: smooth random wobble around the base, a deeper dip now and then
					state.t = (state.t or math.random() * 10) + STEP * (1.5 + math.random())
					local wobble = 0.82 + 0.12 * math.sin(state.t * 3.1) + 0.08 * math.sin(state.t * 7.3) + (math.random() - 0.5) * 0.12
					if math.random() < 0.01 then
						wobble *= 0.6
					end
					for _, l in state.lights do
						l.light.Brightness = l.base * wobble
					end
				end
			elseif state.pos and powered(state) and (state.pos - cam).Magnitude < RANGE then
				if not state.steps and now >= state.next then
					local sound
					state.steps, sound = burst()
					state.start, state.i = now, 1
					Sfx.play(sound, state.pos)
				end
				if state.steps then
					local step = state.steps[state.i]
					while step and now - state.start >= step[1] do
						show(state, step[2])
						state.i += 1
						step = state.steps[state.i]
					end
					if not step then
						state.steps = nil
						state.next = now + gap()
						show(state, 1)
					end
				end
			end
		end
	end)
end

return Flicker
