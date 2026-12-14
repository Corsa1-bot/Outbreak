-- The Last Stop bosses' living bodies (user 2026-12-14: "improve the map 1 bosses' ... sound, and their VFX ... to the
-- quality now on map 2"; Config Fx = "Brutes"). Each has its own always-on layers, rooted in the body part they come
-- from, each its own emitter at its own speed (dawn-vfx 1b), brighter / faster while he rages, off past 90 studs:
--   BEHEMOTH  hot breath: a fog puff out of the mouth on every exhale (faster when he runs), sparks in it once enraged;
--             a low ember haze off the shoulders
--   BOULDER   the crust: fine grit trickling off the arms and back, pebbles dropping off on the heavier moves, a dust
--             veil sifting round the torso; his crust grinding under the growl (BoulderGrind loop)
--   SWELL     the gut: bile drips off the jaw and belly, a slow toxic haze hugging him, a gurgle loop; the spit's
--             wind-up (Acid.charge) when his Spit starts
--   HOLLOW    the scythes leave thin violet wisps in the air (trails on both forearms), dark motes rising off the head
local RunService = game:GetService("RunService")

local Fx = require(script.Parent.Parent.FX.Fx)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Quality = require(script.Parent.Parent.FX.Quality)
local Kit = require(script.Parent.Kit)
local Acid = require(script.Parent.Acid)
local BossConfig = require(game:GetService("ReplicatedStorage").Shared.Config.Boss)

local Brutes = {}
local live = {} -- model -> { stop }
local FAR = 90

local function att(part: BasePart?, pos: Vector3, name: string?): Attachment?
	if not part then
		return nil
	end
	local a = Instance.new("Attachment")
	a.Name = name or "BruteFx"
	a.Position = pos
	a.Parent = part
	return a
end

-- a continuous emitter on an attachment (Rate scaled by the device budget); returns it + its base rate
local function stream(a: Attachment?, props, grid: string?)
	if not a then
		return nil
	end
	local e = Kit.emitter(props, grid)
	e.Parent = a
	return e
end

local function surface(part: BasePart?, props, grid: string?)
	-- emitted off the part's surface (a status on a body reads only from its skin: lessons/vfx "Budget")
	if not part then
		return nil
	end
	local e = Kit.emitter(props, grid)
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	e.ZOffset = 0.6
	e.Parent = part
	return e
end

local KINDS = {}

KINDS.Behemoth = function(model, add, onTick)
	local head = model:FindFirstChild("Head")
	local mouth = head and att(head, Vector3.new(0, -head.Size.Y * 0.22, -head.Size.Z * 0.5))
	local breath = stream(mouth, {
		Texture = Kit.TEX.mist,
		Color = ColorSequence.new(Color3.fromRGB(196, 190, 182)),
		LightInfluence = 0.6,
		Size = Kit.seq(0, 0.5, 1, 2.6),
		Transparency = Kit.seq(0, 0.7, 0.3, 0.6, 1, 1),
		Lifetime = NumberRange.new(0.8, 1.3),
		Speed = NumberRange.new(3, 5),
		SpreadAngle = Vector2.new(18, 18),
		Drag = 2.5,
		Acceleration = Vector3.new(0, 1.5, 0),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-30, 30),
		EmissionDirection = Enum.NormalId.Front,
	}, "2x2")
	local embers = stream(mouth, {
		Texture = Kit.TEX.spark,
		Color = ColorSequence.new(Color3.fromRGB(255, 214, 150), Color3.fromRGB(255, 80, 30)),
		LightEmission = 1,
		LightInfluence = 0,
		Size = Kit.seq(0, 0.14, 1, 0.04),
		Transparency = Kit.seq(0, 0, 0.7, 0.2, 1, 1),
		Lifetime = NumberRange.new(0.35, 0.7),
		Speed = NumberRange.new(6, 11),
		SpreadAngle = Vector2.new(22, 22),
		Acceleration = Vector3.new(0, -8, 0),
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		EmissionDirection = Enum.NormalId.Front,
	})
	local torso = model:FindFirstChild("UpperTorso")
	local haze = surface(torso, {
		Texture = Kit.TEX.mist,
		Color = ColorSequence.new(Color3.fromRGB(255, 120, 60)),
		LightEmission = 0.4,
		LightInfluence = 0.3,
		Size = Kit.seq(0, 1.2, 1, 2.6),
		Transparency = Kit.seq(0, 1, 0.3, 0.9, 1, 1),
		Lifetime = NumberRange.new(1.4, 2.2),
		Speed = NumberRange.new(0.4, 1),
		Acceleration = Vector3.new(0, 1.6, 0),
		Rate = 3,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-15, 15),
	}, "2x2")
	add(haze, 3)
	local nextBreath = 0
	onTick(function(now, rage, running, near)
		if near and now >= nextBreath and breath then
			nextBreath = now + (running and 1.1 or 2.3) * (rage and 0.8 or 1) + math.random() * 0.4
			breath:Emit(rage and 6 or 4)
			if rage and embers then
				embers:Emit(5)
			end
		end
	end)
end

KINDS.Boulder = function(model, add, onTick)
	local grit = {
		Texture = Kit.TEX.shard,
		Color = ColorSequence.new(Color3.fromRGB(110, 102, 92), Color3.fromRGB(80, 74, 66)),
		LightInfluence = 1,
		Size = Kit.seq(0, 0.16, 1, 0.1),
		Lifetime = NumberRange.new(0.6, 1.0),
		Speed = NumberRange.new(0.2, 1),
		Acceleration = Vector3.new(0, -45, 0),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-200, 200),
		Rate = 5,
	}
	for _, n in { "LeftUpperArm", "RightUpperArm", "UpperTorso" } do
		local e = surface(model:FindFirstChild(n), grit)
		add(e, n == "UpperTorso" and 6 or 3)
	end
	local veil = surface(model:FindFirstChild("UpperTorso"), {
		Texture = Kit.TEX.mist,
		Color = ColorSequence.new(Color3.fromRGB(132, 124, 112)),
		LightInfluence = 0.9,
		Size = Kit.seq(0, 1.5, 1, 3.4),
		Transparency = Kit.seq(0, 1, 0.35, 0.86, 1, 1),
		Lifetime = NumberRange.new(1.6, 2.4),
		Speed = NumberRange.new(0.2, 0.6),
		Acceleration = Vector3.new(0, -1.2, 0),
		Rate = 2.5,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-10, 10),
	}, "2x2")
	add(veil, 2.5)
	local torso = model:FindFirstChild("UpperTorso")
	local pebbles = surface(torso, {
		Texture = Kit.TEX.shard,
		Color = ColorSequence.new(Color3.fromRGB(96, 90, 82)),
		LightInfluence = 1,
		Size = Kit.seq(0, 0.34, 1, 0.26),
		Lifetime = NumberRange.new(0.8, 1.2),
		Speed = NumberRange.new(1, 3),
		Acceleration = Vector3.new(0, -70, 0),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-260, 260),
	})
	local grind = torso and Sfx.loop("BoulderGrind", torso)
	local last = nil
	onTick(function(_, _, _)
		-- a heavier move (an attack starting) knocks pebbles loose
		local anim = model:GetAttribute("AnimAt")
		if anim ~= last then
			last = anim
			if pebbles and model:GetAttribute("Anim") ~= "Move" then
				pebbles:Emit(6)
			end
		end
	end, function()
		if grind then
			grind:Destroy()
		end
	end)
end

KINDS.Bloat = function(model, add, onTick)
	local head = model:FindFirstChild("Head")
	local torso = model:FindFirstChild("UpperTorso")
	local drip = {
		Texture = Kit.TEX.splat,
		Color = ColorSequence.new(Color3.fromRGB(170, 230, 70), Color3.fromRGB(90, 140, 30)),
		LightEmission = 0.35,
		LightInfluence = 0.6,
		Size = Kit.seq(0, 0.18, 1, 0.1),
		Transparency = Kit.seq(0, 0.1, 1, 0.4),
		Lifetime = NumberRange.new(0.5, 0.8),
		Speed = NumberRange.new(0, 0.5),
		Acceleration = Vector3.new(0, -55, 0),
		Rate = 3,
	}
	local jaw = head and att(head, Vector3.new(0, -head.Size.Y * 0.35, -head.Size.Z * 0.45))
	add(stream(jaw, drip), 3)
	local belly = torso and att(torso, Vector3.new(0, -torso.Size.Y * 0.3, -torso.Size.Z * 0.48))
	local bd = table.clone(drip)
	bd.Rate = 2
	add(stream(belly, bd), 2)
	local haze = surface(torso, {
		Texture = Kit.TEX.mist,
		Color = ColorSequence.new(Color3.fromRGB(150, 200, 80)),
		LightEmission = 0.15,
		LightInfluence = 0.35,
		Size = Kit.seq(0, 2.2, 1, 5),
		Transparency = Kit.seq(0, 1, 0.3, 0.88, 1, 1),
		Lifetime = NumberRange.new(2.2, 3.2),
		Speed = NumberRange.new(0.3, 0.8),
		Acceleration = Vector3.new(0, -0.4, 0),
		Rate = 2,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-8, 8),
	}, "2x2")
	add(haze, 2)
	local gurgle = torso and Sfx.loop("SwellGurgle", torso)
	-- the spit's wind-up (Acid.charge): the server only tells clients at the release, so the body watches its own Spit
	local spitAt
	onTick(function(_, _, _, near)
		if near and model:GetAttribute("Anim") == "Spit" then
			local at = model:GetAttribute("AnimAt")
			if at ~= spitAt then
				spitAt = at
				local S = BossConfig.kind("Bloat").Spit
				Acid.charge(model, at, S.Release or 0.62, S.Color)
			end
		end
	end, function()
		if gurgle then
			gurgle:Destroy()
		end
	end)
end

KINDS.Abom = function(model, add, onTick)
	local trails = {}
	for _, n in { "LeftLowerArm", "RightLowerArm" } do
		local arm = model:FindFirstChild(n)
		if arm then
			local a0 = att(arm, Vector3.new(0, -arm.Size.Y / 2, 0))
			local a1 = att(arm, Vector3.new(0, -arm.Size.Y * 0.28, 0))
			local t = Instance.new("Trail")
			t.Attachment0, t.Attachment1 = a0, a1
			t.Lifetime = 0.35
			t.MinLength = 0.08
			t.LightEmission = 1
			t.LightInfluence = 0
			t.Color = ColorSequence.new(Color3.fromRGB(220, 170, 255), Color3.fromRGB(120, 50, 200))
			t.Transparency = Kit.seq(0, 0.55, 1, 1)
			t.WidthScale = Kit.seq(0, 1, 1, 0.2)
			t.Parent = arm
			table.insert(trails, t)
		end
	end
	local head = model:FindFirstChild("Head")
	local motes = stream(head and att(head, Vector3.zero), {
		Texture = Kit.TEX.wisps,
		Color = ColorSequence.new(Color3.fromRGB(70, 30, 110)),
		LightEmission = 0.2,
		LightInfluence = 0.5,
		Size = Kit.seq(0, 0.8, 1, 2.2),
		Transparency = Kit.seq(0, 1, 0.3, 0.72, 1, 1),
		Lifetime = NumberRange.new(1.2, 1.8),
		Speed = NumberRange.new(0.5, 1.5),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, 2.2, 0),
		Rate = 4,
		Rotation = NumberRange.new(0, 360),
	}, "4x4")
	add(motes, 4)
	onTick(function(_, _, _, near)
		for _, t in trails do
			t.Enabled = near
		end
	end)
end

function Brutes.track(model: Model, _cfg)
	local kind = model:GetAttribute("BossKind")
	local build = KINDS[kind]
	if not build or live[model] then
		return
	end
	local emitters, ticks, ends = {}, {}, {}
	local function add(e, rate)
		if e then
			table.insert(emitters, { e, rate })
		end
	end
	build(model, add, function(fn, finish)
		table.insert(ticks, fn)
		if finish then
			table.insert(ends, finish)
		end
	end)
	local root = model:FindFirstChild("HumanoidRootPart")
	local conn = RunService.Heartbeat:Connect(function()
		if not root or not root.Parent then
			return
		end
		local near = Kit.near(root.Position, FAR) and not model:GetAttribute("DeadAt")
		local rage = model:GetAttribute("Rage") == true
		local scale = Quality.scale() * (rage and 1.6 or 1)
		for _, x in emitters do
			x[1].Enabled = near
			x[1].Rate = x[2] * scale
		end
		if near then
			local now = os.clock()
			for _, fn in ticks do
				fn(now, rage, model:GetAttribute("Running") == true, near)
			end
		else
			for _, fn in ticks do
				fn(os.clock(), rage, false, false)
			end
		end
	end)
	live[model] = function()
		conn:Disconnect()
		for _, x in emitters do
			x[1].Enabled = false
		end
		for _, f in ends do
			f()
		end
	end
end

function Brutes.untrack(model: Model)
	local stop = live[model]
	live[model] = nil
	if stop then
		stop()
	end
end

return Brutes
