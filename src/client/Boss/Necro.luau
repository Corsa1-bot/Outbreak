-- THE HOLLOW as a necromancer: the raise (ground cracking and steaming where each skeleton will come up, then a burst of
-- dirt, bone chips and murk as it claws out) and the roar (breath drawn in, then a blast: a ripple of air racing out
-- from the mouth, a breath plume locked to the head, a ring of dust kicked up off the floor, the camera hit by distance).
-- A roar that reaches you: the server stuns you (Concussion: blur, ringing, slow legs) and this adds a cold grip on the
-- screen edges that pulses with the ringing.
-- Scream v2 (2026-12-13, user: "scream needs work on final boss"; never a human yell). The boss's roar only (the players'
-- Scream ability calls howl quiet and keeps the old light version):
--   anticipation (Release + Lead ~1.65 s): a backwards wind-suck; air streaks + mist pulled into her mouth from 14 studs,
--     floor dust dragged inward toward her feet, the lamps round her sag and go violet, the view draws in (FOV -),
--     a tremble growing underfoot.
--   climax (blast): a violet-white flare at the mouth, the lamps SURGE, two floor shock rings + an air ring + two
--     ForceField shells + a Glass shell (the air bends), dust ring, grit off the ceiling, chunks + cracks under her,
--     roar low + screech high + a tonal boom, camera: kick + FOV punch + a grade hit (contrast, blur, cold).
--   hold (Hold s): the lamps stutter violet on every pulse, a small ring each pulse, the scream keeps sounding.
--   release/linger: the lamps settle back, dust hangs, grit trickles.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Fx = require(script.Parent.Parent.FX.Fx)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Impacts = require(script.Parent.Impacts)
local Kit = require(script.Parent.Kit)
local Room = require(script.Parent.Room)

local Necro = {}
local rng = Random.new()

local MIST = "rbxassetid://80766095500800" -- soft puff flipbook (Grid2x2)
local SOUL = Color3.fromRGB(176, 214, 236) -- the cold light in the skeletons' eyes
local VIOLET = Color3.fromRGB(150, 110, 255) -- her scream's light (cold violet; pale core -> violet -> deep indigo)
local VIOLET_PALE = Color3.fromRGB(226, 214, 255)

local function flip(e)
	e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2
	e.FlipbookMode = Enum.ParticleFlipbookMode.Random
	return e
end

-- dark earth thrown up where one comes out
local dirt = flip(Fx.emitter({
	Texture = MIST,
	Color = ColorSequence.new(Color3.fromRGB(70, 58, 46), Color3.fromRGB(48, 42, 36)),
	LightInfluence = 1,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(0.5, 3.4), NumberSequenceKeypoint.new(1, 4.6) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.6, 0.6), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(1.1, 1.9),
	Speed = NumberRange.new(9, 17),
	SpreadAngle = Vector2.new(28, 28),
	Drag = 3,
	Acceleration = Vector3.new(0, -6, 0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-40, 40),
}))
-- churned grave earth: dark soft puffs lying flat on the floor, rolling outward
local earth = flip(Fx.emitter({
	Texture = MIST,
	Color = ColorSequence.new(Color3.fromRGB(78, 64, 48), Color3.fromRGB(50, 42, 34)),
	LightInfluence = 0.7,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 4.5) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.08), NumberSequenceKeypoint.new(0.8, 0.3), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(1.2, 1.8),
	Rate = 45,
	Speed = NumberRange.new(0.4, 0.8),
	SpreadAngle = Vector2.new(4, 4),
	Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-25, 25),
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
	Enabled = true,
}))
-- clods of earth flung up and falling back
local clods = Fx.emitter({
	Texture = "rbxasset://textures/particles/sparkles_main.dds",
	Color = ColorSequence.new(Color3.fromRGB(56, 46, 36)),
	LightInfluence = 1,
	Size = NumberSequence.new(0.3, 0.12),
	Lifetime = NumberRange.new(0.8, 1.3),
	Speed = NumberRange.new(10, 18),
	SpreadAngle = Vector2.new(40, 40),
	Acceleration = Vector3.new(0, -60, 0),
	Rotation = NumberRange.new(0, 360),
})
-- the cold light's visible source: an additive glow in the crack centre
local soul = flip(Fx.emitter({
	Texture = MIST, -- soft (the sparkle texture showed sharp 4-point glints up close)
	Color = ColorSequence.new(Color3.fromRGB(120, 186, 255)),
	LightEmission = 1,
	LightInfluence = 0,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 2.5) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.35), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(0.6, 1),
	Rate = 12,
	Speed = NumberRange.new(0.3, 0.8),
	SpreadAngle = Vector2.new(20, 20),
	Enabled = true,
}))
local RISE_AFTER = 1.6 -- the churn keeps going while it climbs out (Config Summon.Rise)

-- the cold murk that seeps out of the cracks before and while it rises
local seep = flip(Fx.emitter({
	Texture = MIST,
	Color = ColorSequence.new(Color3.fromRGB(120, 140, 156)),
	LightInfluence = 0.3,
	LightEmission = 0.3,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 3.6) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.35), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(1.4, 2.2),
	Rate = 16,
	Enabled = true,
	Speed = NumberRange.new(0.6, 1.8),
	SpreadAngle = Vector2.new(35, 35),
	Acceleration = Vector3.new(0, 1.2, 0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-20, 20),
	Shape = Enum.ParticleEmitterShape.Disc,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
}))
-- the roar's breath: a plume out of the mouth (locked to the head while it lasts)
local breath = flip(Fx.emitter({
	Texture = MIST,
	Color = ColorSequence.new(Color3.fromRGB(150, 162, 172)),
	LightInfluence = 0.6,
	LightEmission = 0.05,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(0.4, 3), NumberSequenceKeypoint.new(1, 6) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(0.5, 0.7), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(0.8, 1.4),
	Rate = 70,
	Enabled = true,
	Speed = NumberRange.new(22, 34),
	SpreadAngle = Vector2.new(16, 16),
	Drag = 2.6,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-60, 60),
	EmissionDirection = Enum.NormalId.Front,
}))
-- the in-breath: soft breath-mist pulled in from all round the head
local draw = flip(Fx.emitter({
	Texture = MIST,
	Color = ColorSequence.new(Color3.fromRGB(130, 155, 180)), -- blue-grey, kept under ~190 so shop tubes don't blow it white
	LightInfluence = 0,
	LightEmission = 0.5,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 0.6) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.05), NumberSequenceKeypoint.new(1, 0.7) }),
	Lifetime = NumberRange.new(0.6, 0.75),
	Rate = 55, -- overlapping near-opaque puffs at 100 stacked into a white flare
	Speed = NumberRange.new(4, 5), -- reaches the mouth at the end of its life instead of shooting through
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-60, 60),
	Shape = Enum.ParticleEmitterShape.Sphere,
	ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
	Enabled = true,
}))
-- dust kicked off the floor by the blast
local kick = flip(Fx.emitter({
	Texture = MIST,
	Color = ColorSequence.new(Color3.fromRGB(104, 98, 88)),
	LightInfluence = 1,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 5) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(1, 1.8),
	Speed = NumberRange.new(16, 26),
	SpreadAngle = Vector2.new(8, 14),
	Drag = 3,
	Acceleration = Vector3.new(0, 2, 0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-30, 30),
}))

-- the in-breath's air: thin streaks pulled into her mouth from all round (velocity-aligned, upright texture: Rotation 90)
local suck = Fx.emitter({
	Texture = Kit.TEX.needle,
	Color = ColorSequence.new(VIOLET_PALE, VIOLET),
	LightEmission = 0.8, LightInfluence = 0,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.14), NumberSequenceKeypoint.new(1, 0.05) }),
	Squash = NumberSequence.new(-1.6),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.35), NumberSequenceKeypoint.new(1, 0.8) }),
	Orientation = Enum.ParticleOrientation.VelocityParallel,
	Rotation = NumberRange.new(90),
	Lifetime = NumberRange.new(0.5, 0.6),
	Speed = NumberRange.new(22, 26), -- 14-stud sphere / ~0.55 s: they reach the mouth as they die
	Rate = 40,
	Shape = Enum.ParticleEmitterShape.Sphere,
	ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
	Enabled = true,
})
-- the blast's hot core at the mouth (first frames only)
local core = Fx.emitter({
	Texture = Kit.TEX.flare,
	Color = ColorSequence.new(VIOLET_PALE, VIOLET),
	LightEmission = 1, LightInfluence = 0,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 7), NumberSequenceKeypoint.new(1, 1) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(0.16, 0.22),
	Speed = NumberRange.new(0),
	Rotation = NumberRange.new(0, 360),
})
-- grit shaken off the ceiling by the blast
local grit = Fx.emitter({
	Texture = Kit.TEX.needle,
	Color = ColorSequence.new(Color3.fromRGB(150, 142, 128)),
	LightInfluence = 0.8,
	Size = NumberSequence.new(0.08),
	Squash = NumberSequence.new(-1.2),
	Orientation = Enum.ParticleOrientation.VelocityParallel,
	Rotation = NumberRange.new(90),
	Lifetime = NumberRange.new(0.6, 1.1),
	Speed = NumberRange.new(2, 6),
	Acceleration = Vector3.new(0, -40, 0),
	EmissionDirection = Enum.NormalId.Bottom,
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
	Rate = 70,
})

local function floor(pos: Vector3): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { workspace:FindFirstChild("Zombies"), Fx.folder, workspace.CurrentCamera }
	for _, p in Players:GetPlayers() do
		table.insert(ignore, p.Character)
	end
	params.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(pos + Vector3.new(0, 3, 0), Vector3.new(0, -10, 0), params)
	return hit and hit.Position or pos
end

local function part(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = Fx.folder
	return p
end

local function felt(pos: Vector3, range: number): number
	return math.clamp(1 - (workspace.CurrentCamera.CFrame.Position - pos).Magnitude / range, 0, 1)
end

-- ---------------------------------------------------------------- the raise
-- Before: earth churning (dark soft puffs laid flat on the floor, spreading), cracks running out, a cold light
-- welling up through them and murk seeping out. All of it lets go once the skeleton is out.
function Necro.summonWarn(spots: { Vector3 }, at: number)
	local lead = math.max(0.2, at - workspace:GetServerTimeNow())
	for _, spot in spots do
		local g = floor(spot)
		local host = part("Grave", Vector3.new(3.5, 0.4, 3.5), CFrame.new(g + Vector3.new(0, 0.25, 0)), Color3.new())
		host.Transparency = 1
		local churn = earth:Clone()
		churn.Parent = host
		local smoke = seep:Clone()
		smoke.Parent = host
		local glow = soul:Clone()
		glow.Parent = host
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = Color3.fromRGB(110, 180, 255), 11, 0, false
		light.Parent = host
		TweenService:Create(light, TweenInfo.new(lead * 0.7, Enum.EasingStyle.Quad), { Brightness = 7.5 }):Play()
		-- earth-dark (not black tape), at two scales so the split reads as broken ground, not one star of bars
		task.delay(lead * 0.2, Impacts.cracks, g, Vector3.yAxis, 3.4, Color3.fromRGB(62, 52, 42))
		task.delay(lead * 0.55, Impacts.cracks, g + Vector3.new(0.4, 0, -0.3), Vector3.yAxis, 1.8, Color3.fromRGB(48, 40, 33))
		task.delay(lead + RISE_AFTER, function()
			churn.Enabled, smoke.Enabled, glow.Enabled = false, false, false
			TweenService:Create(light, TweenInfo.new(0.6), { Brightness = 0 }):Play()
			task.delay(2.5, host.Destroy, host)
		end)
	end
end

-- The moment they break out: earth thrown up, cracks, bone chips, a crack of breaking ground.
function Necro.summon(spots: { Vector3 }, rise: number)
	for i, spot in spots do
		task.delay((i - 1) * 0.06, function()
			local g = floor(spot)
			Fx.burst(dirt, g + Vector3.new(0, 0.3, 0), Vector3.yAxis, 16)
			Fx.burst(clods, g + Vector3.new(0, 0.3, 0), Vector3.yAxis, 22)
			-- earth keeps pouring off it the whole way up
			for k = 1, 4 do
				task.delay(rise * k / 5, Fx.burst, dirt, g + Vector3.new(0, 0.3 + k * 0.6, 0), Vector3.yAxis, 5)
				task.delay(rise * k / 5, Fx.burst, clods, g + Vector3.new(0, 0.3 + k * 0.8, 0), Vector3.yAxis, 8)
			end
			for _ = 1, 10 do
				local s = rng:NextNumber(0.22, 0.45)
				local chip = Instance.new("Part")
				chip.Name = "BoneChip"
				chip.Size = Vector3.new(s, s * 0.5, s * 1.6)
				chip.CFrame = CFrame.new(g + Vector3.new(rng:NextNumber(-0.8, 0.8), 0.5, rng:NextNumber(-0.8, 0.8))) * CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
				chip.Color = Color3.fromRGB(176, 166, 140):Lerp(Color3.fromRGB(90, 80, 64), rng:NextNumber(0, 0.4))
				chip.CanQuery, chip.CanTouch = false, false
				chip.CollisionGroup = "Gibs"
				chip.Parent = Fx.folder
				chip.AssemblyLinearVelocity = Vector3.new(rng:NextNumber(-8, 8), rng:NextNumber(14, 24), rng:NextNumber(-8, 8))
				chip.AssemblyAngularVelocity = rng:NextUnitVector() * 12
				task.delay(rng:NextNumber(2, 3), function()
					TweenService:Create(chip, TweenInfo.new(0.5), { Transparency = 1 }):Play()
					task.delay(0.6, chip.Destroy, chip)
				end)
			end
			local s = Sfx.play("BoneCrack", g)
			if s then
				s.RollOffMaxDistance = 90
			end
		end)
	end
end

-- ---------------------------------------------------------------- the roar
local function mouthAttach(boss: Model): Attachment?
	local head = boss and boss:FindFirstChild("Head")
	if not head then
		return nil
	end
	local a = Instance.new("Attachment")
	a.Name = "Mouth"
	a.Position = Vector3.new(0, -0.2, -head.Size.Z * 0.5)
	a.Parent = head
	return a
end

local blast
local screamLights -- the lamps round her from the in-breath to the end of the held scream

-- the breath drawn in before the blast: mist pulled into the head from a 6-stud sphere round it; with a Lead (the boss's
-- scream v2): air streaks from 14 studs, floor dust dragged in, lamps sag violet, the view draws in, the floor trembles
function Necro.howlWarn(boss: Model, at: number, lead: number?)
	local head = boss and boss:FindFirstChild("Head")
	if not head then
		return
	end
	local span = math.max(0.1, at - workspace:GetServerTimeNow())
	if lead and lead > 0 then
		local big = Instance.new("Part")
		big.Name = "InhaleWide"
		big.Shape = Enum.PartType.Ball
		big.Size = Vector3.one * 14
		big.Transparency = 1
		big.CanCollide, big.CanQuery, big.CanTouch, big.Massless = false, false, false, true
		big.CFrame = head.CFrame
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = head, big
		w.Parent = big
		big.Parent = Fx.folder
		local streaks = suck:Clone()
		streaks.Parent = big
		Kit.sound("HollowInhale", head, 200, 16)
		local g = floor(head.Position - Vector3.new(0, 4, 0))
		-- floor dust dragged inward, three rings tightening
		for ring = 0, 2 do
			task.delay(span * ring / 3, function()
				for i = 1, 10 do
					local ang = (i / 10) * math.pi * 2 + ring * 0.3
					local out = Vector3.new(math.cos(ang), 0, math.sin(ang))
					Fx.burst(kick, g + out * (11 - ring * 2.5) + Vector3.new(0, 0.4, 0), -out + Vector3.new(0, 0.05, 0), 1)
				end
			end)
		end
		if screamLights then
			Room.release(screamLights)
		end
		local h = Room.grab(head.Position, 55)
		screamLights = h
		local t0 = os.clock()
		h.phase = "inhale"
		Room.drive(h, function(s)
			local t = os.clock() - t0
			if h.phase == "inhale" then
				local k = math.clamp(t / span, 0, 1) ^ 1.6
				s.light.Brightness = s.base * (1 - 0.6 * k) * (1 - 0.15 * k * (math.noise(s.seed, t * 14) + 0.5))
				s.light.Color = s.color:Lerp(VIOLET, 0.6 * k)
			elseif h.phase == "blast" then
				-- surge, then a violet stutter through the held scream, a short pulse dip on each beat
				local b = os.clock() - h.blastAt
				local surge = b < 0.12 and 1.9 or b < 0.5 and 1.9 - (b - 0.12) * 2.4 or 1
				local beat = h.beatAt and math.max(0, 1 - (os.clock() - h.beatAt) / 0.35) or 0
				local stutter = math.noise(s.seed, b * 16) > 0.25 and 0.35 or 1
				local level = b < 0.5 and surge or stutter * (1 - 0.5 * beat)
				s.light.Brightness = s.base * level
				s.light.Color = s.color:Lerp(VIOLET, b < 0.5 and 0.3 or 0.55)
			else
				local k = math.clamp((os.clock() - h.endAt) / 1.2, 0, 1)
				s.light.Brightness = s.base * (0.6 + 0.4 * k)
				s.light.Color = s.color:Lerp(VIOLET, 0.55 * (1 - k))
			end
		end)
		task.delay(span + 12, function() -- (safety: never hold the lamps if the blast never came)
			if screamLights == h and h.phase == "inhale" then
				Room.release(h)
				screamLights = nil
			end
		end)
		-- (ends past the blast so the blast's punch starts from the drawn-in view, not a jump back to 0)
		Kit.fov(-5 * Kit.felt(head.Position, 70), span + 0.4, span / (span + 0.4))
		Kit.timeline(span, function(u)
			local k = Kit.felt(head.Position, 40)
			if k > 0 then
				local a = 0.45 * k * u ^ 1.6
				FirstPerson.kick((rng:NextNumber() - 0.5) * a, (rng:NextNumber() - 0.5) * a, (rng:NextNumber() - 0.5) * a)
			end
		end, function()
			streaks.Enabled = false
			task.delay(0.7, big.Destroy, big)
		end)
	end
	local ball = Instance.new("Part")
	ball.Name = "Inhale"
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.one * 6
	ball.Transparency = 1
	ball.CanCollide, ball.CanQuery, ball.CanTouch, ball.Massless = false, false, false, true
	ball.CFrame = head.CFrame
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = head, ball
	weld.Parent = ball
	ball.Parent = Fx.folder
	local e = draw:Clone()
	e.Parent = ball
	task.delay(span, function()
		e.Enabled = false
		task.delay(0.7, ball.Destroy, ball)
	end)
end

-- an air ripple: a ForceField shell swelling out from the mouth, a second flat one racing over the floor
local function ripple(pos: Vector3, radius: number)
	local shell = part("Howl", Vector3.one * 2, CFrame.new(pos), Color3.fromRGB(214, 226, 236), Enum.Material.ForceField)
	shell.Shape = Enum.PartType.Ball
	shell.Transparency = 0.05
	TweenService:Create(shell, TweenInfo.new(0.95, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = Vector3.one * radius * 1.4, Transparency = 1 }):Play()
	task.delay(1, shell.Destroy, shell)
	local g = floor(pos - Vector3.new(0, 4, 0))
	local ring = part("HowlRing", Vector3.new(0.5, 2, 2), CFrame.new(g + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromRGB(230, 236, 240), Enum.Material.ForceField)
	ring.Shape = Enum.PartType.Cylinder
	TweenService:Create(ring, TweenInfo.new(1.1, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = Vector3.new(0.3, radius * 2, radius * 2), Transparency = 1 }):Play()
	task.delay(1.15, ring.Destroy, ring)
	return g
end

-- scream v2's climax (the boss only): core, light surge, shock rings, bent air, dust/grit/chunks/cracks, layered sound,
-- camera + grade, then the lamps stutter through the hold and settle back
blast = function(boss: Model?, pos: Vector3, g: Vector3, radius: number, hold: number)
	local head = boss and boss:FindFirstChild("Head")
	Fx.burst(core, pos, Vector3.yAxis, 2)
	Kit.flash(pos, VIOLET_PALE, 3.2, 18, 0.6, true)
	Kit.floorRing(g, 1, radius * 1.1, 0.55, VIOLET_PALE, 0.85, 2)
	task.delay(0.1, Kit.floorRing, g, 1, radius * 0.75, 0.9, VIOLET, 0.6, 1.4)
	Kit.airRing(pos, 1, radius * 0.6, 0.5, VIOLET_PALE, 0.55)
	-- bent air: a glass shell swelling out (refracts what is behind it), a beat behind the ForceField ripples
	local glass = part("HowlBend", Vector3.one * 3, CFrame.new(pos), Color3.fromRGB(200, 196, 220), Enum.Material.Glass)
	glass.Shape = Enum.PartType.Ball
	glass.Transparency = 0.55
	TweenService:Create(glass, TweenInfo.new(0.8, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Size = Vector3.one * radius, Transparency = 1 }):Play()
	task.delay(0.85, glass.Destroy, glass)
	-- the ground: cracks + chunks under her, a second dust ring further out
	Impacts.cracks(g, Vector3.yAxis, 5, Color3.fromRGB(30, 26, 32))
	Kit.chunks(g + Vector3.new(0, 0.4, 0), 12, 1, Color3.fromRGB(96, 90, 84), Enum.Material.Concrete)
	task.delay(0.08, function()
		for i = 1, 14 do
			local ang = (i / 14) * math.pi * 2 + 0.2
			local out = Vector3.new(math.cos(ang), 0.05, math.sin(ang))
			Fx.burst(kick, g + out * 7 + Vector3.new(0, 0.5, 0), out, 1)
		end
	end)
	-- grit pouring off the ceiling over a wide patch, for the length of the scream
	local ceil = Kit.ceiling(pos, 40)
	if ceil then
		local host = Kit.host(CFrame.new(ceil.Position - Vector3.new(0, 0.4, 0)), hold + 4, Vector3.new(radius * 0.9, 0.2, radius * 0.9))
		local e = grit:Clone()
		e.Parent = host
		e.Enabled = true
		task.delay(math.max(1.2, hold * 0.8), function()
			e.Enabled = false
		end)
		Kit.sound("CeilingGrit", ceil.Position, 120, 14)
		task.delay(0.25, Kit.sound, "Debris", ceil.Position, 120, 14, 0.8)
	end
	-- the lamps: surge, stutter through the hold, settle
	local h = screamLights
	if h then
		h.phase, h.blastAt = "blast", os.clock()
		task.delay(hold + 0.4, function()
			if screamLights == h then
				h.phase, h.endAt = "settle", os.clock()
				task.delay(1.3, function()
					Room.release(h)
					if screamLights == h then
						screamLights = nil
					end
				end)
			end
		end)
	else
		Room.flicker(pos, 55, 1.4, 0.9)
	end
	-- sound: the roar low, the screech high, a tonal boom under both
	local at = head or pos
	Kit.sound("HollowScream", at, 320, 24)
	Kit.sound("HollowShriek", at, 300, 24)
	Kit.sound("HollowBlast", pos, 320, 24)
	-- camera: FOV punch + a grade hit, by distance
	local k = Kit.felt(pos, radius * 2.5)
	if k > 0 then
		Kit.fov(9 * k, 0.9)
		Kit.grade(1.1, Color3.fromRGB(214, 200, 255), 0.35 * k, -0.35 * k, 10 * k, 0.05 * k)
	end
end

-- quiet: no roar (the players' Scream brings its own human voice, Combat/Ability)
function Necro.howl(boss: Model, pos: Vector3, radius: number, hold: number?, quiet: boolean?)
	local g = ripple(pos, radius)
	task.delay(0.12, ripple, pos, radius * 0.7)
	-- the plume rides the head while the pose holds the blast (and the whole held scream, user 2026-12-01)
	local a = mouthAttach(boss)
	if a then
		local e = breath:Clone()
		e.Parent = a
		task.delay(0.65 + (hold or 0), function()
			e.Enabled = false
			task.delay(1.5, a.Destroy, a)
		end)
	end
	if hold and hold > 0 and not quiet then
		-- the scream goes on: the roar keeps sounding under the pulses (Necro.pulse), fading out at the end
		local head = boss and boss:FindFirstChild("Head")
		for i = 1, math.floor(hold / 1.6) do
			task.delay(i * 1.6 - 0.3, function()
				if boss and boss.Parent then
					local s2 = Sfx.play("HollowScream", head or pos)
					if s2 then
						s2.PlaybackSpeed *= 0.78 + 0.05 * (i % 2)
						s2.Volume *= 0.75 - 0.12 * i
						s2.RollOffMaxDistance, s2.RollOffMinDistance = 320, 24
					end
				end
			end)
		end
	end
	for i = 1, 16 do
		local ang = (i / 16) * math.pi * 2
		local out = Vector3.new(math.cos(ang), 0.06, math.sin(ang))
		Fx.burst(kick, g + out * 2 + Vector3.new(0, 0.5, 0), out, 2)
	end
	local k = felt(pos, radius * 2.5)
	FirstPerson.kick(-6 * k, (rng:NextNumber() - 0.5) * 4 * k, (rng:NextNumber() - 0.5) * 8 * k)
	if not quiet then
		blast(boss, pos, g, radius, hold or 0)
	end
end

-- one beat of the held scream: a smaller ripple and dust off the floor, the air shaking where you stand
function Necro.pulse(boss: Model, pos: Vector3, radius: number)
	local g = ripple(pos, radius * 0.75)
	for i = 1, 10 do
		local ang = (i / 10) * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local out = Vector3.new(math.cos(ang), 0.06, math.sin(ang))
		Fx.burst(kick, g + out * 2 + Vector3.new(0, 0.5, 0), out, 1)
	end
	local k = felt(pos, radius * 2)
	FirstPerson.kick(-1.6 * k, (rng:NextNumber() - 0.5) * 2 * k, (rng:NextNumber() - 0.5) * 3 * k)
	if screamLights then
		screamLights.beatAt = os.clock()
	end
	Kit.floorRing(g, 1, radius * 0.6, 0.6, VIOLET, 0.45, 1.2)
end

-- ---------------------------------------------------------------- hit: a cold grip on the screen edges
local gui, frames
local function overlay()
	gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "Howl", true, false, 5
	frames = {}
	for _, d in { { UDim2.fromScale(1, 0.26), UDim2.fromScale(0, 0), 90 }, { UDim2.fromScale(1, 0.26), UDim2.fromScale(0, 0.74), 270 },
		{ UDim2.fromScale(0.22, 1), UDim2.fromScale(0, 0), 0 }, { UDim2.fromScale(0.22, 1), UDim2.fromScale(0.78, 0), 180 } } do
		local f = Instance.new("Frame")
		f.Size, f.Position, f.BorderSizePixel = d[1], d[2], 0
		f.BackgroundColor3 = Color3.fromRGB(26, 58, 96)
		f.BackgroundTransparency = 1
		local grad = Instance.new("UIGradient")
		grad.Rotation = d[3]
		grad.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
		grad.Parent = f
		f.Parent = gui
		table.insert(frames, f)
	end
	gui.Enabled = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function Necro.start()
	overlay()
	local player = Players.LocalPlayer
	local hitAt, length = -99, 1
	player:GetAttributeChangedSignal("HowlHit"):Connect(function()
		if player:GetAttribute("HowlHit") then
			hitAt = os.clock()
			length = math.max(1, (player:GetAttribute("StunnedUntil") or 0) - workspace:GetServerTimeNow())
			gui.Enabled = true
			FirstPerson.kick(-10, (rng:NextNumber() - 0.5) * 8, (rng:NextNumber() < 0.5 and -1 or 1) * 10)
		end
	end)
	RunService.RenderStepped:Connect(function()
		if not gui.Enabled then
			return
		end
		local a = (os.clock() - hitAt) / length
		if a >= 1 then
			gui.Enabled = false
			return
		end
		-- closes in hard, then breathes with the ringing as it lets go
		local k = (1 - a) ^ 1.3 * (0.85 + 0.15 * math.sin(os.clock() * 9))
		for _, f in frames do
			f.BackgroundTransparency = 1 - 0.75 * k
		end
	end)
end

return Necro
