-- The player abilities' own effects (user 2026-12-01, round 2: the slam needs "more unique vfx", the scream "more vfx",
-- "more sound waves vfx" and "stun vfx around zombies it stuns"). Layered on top of the bosses' effects they were
-- copied from (Boss/Impacts slam, Boss/Necro ripples), in the players' own colour: a hot amber for the slam's force,
-- a pale cold blue for the scream's sound.
--   AbilityFX.slam(ground, radius)        glowing fissures racing out, an amber shock dome, a flat force ring, a flash
--                                         pillar, embers and a lingering heat glow in the cracks
--   AbilityFX.scream(mouth, look, radius, time, mine)  sound-wave rings rolling forward out of the mouth for the
--                                         whole roar, floor rings pulsing round you, and (yours only) rings on the screen
--   Stun swirl: every zombie with attr StunnedUntil in the future (Services/Abilities) gets a spinning ring of little
--   sparks over its head until it wears off (the slam's stagger too).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Fx = require(script.Parent.Fx)

local AbilityFX = {}

-- (the maps' grading greens pale yellows: these sit well into orange so they read amber on screen)
local AMBER = Color3.fromRGB(235, 70, 15)
local HOT = Color3.fromRGB(255, 130, 40)
local WAVE = Color3.fromRGB(190, 222, 255)
local rng = Random.new()

local function part(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Size, p.CFrame, p.Color, p.Material = size, cf, color, material
	p.Parent = Fx.folder
	return p
end

local function tween(obj: Instance, time: number, props, style: Enum.EasingStyle?, dir: Enum.EasingDirection?)
	local t = TweenService:Create(obj, TweenInfo.new(time, style or Enum.EasingStyle.Quart, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local function floorRay(pos: Vector3)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip = { Fx.folder, workspace.CurrentCamera }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(skip, p.Character)
		end
	end
	local z = workspace:FindFirstChild("Zombies")
	if z then
		table.insert(skip, z)
	end
	params.FilterDescendantsInstances = skip
	return workspace:Raycast(pos + Vector3.new(0, 2, 0), Vector3.new(0, -10, 0), params)
end

local embers = Fx.emitter({
	Texture = "rbxasset://textures/particles/sparkles_main.dds",
	Color = ColorSequence.new(HOT, AMBER),
	LightEmission = 1,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(0.5, 1.1),
	Speed = NumberRange.new(18, 34),
	SpreadAngle = Vector2.new(70, 70),
	Drag = 2.5,
	Acceleration = Vector3.new(0, -30, 0),
})
local heat = Fx.emitter({
	Texture = "rbxasset://textures/particles/smoke_main.dds",
	Color = ColorSequence.new(Color3.fromRGB(255, 190, 120), Color3.fromRGB(120, 100, 90)),
	LightEmission = 0.4,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 7) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(0.6, 1),
	Speed = NumberRange.new(5, 10),
	SpreadAngle = Vector2.new(25, 25),
	Drag = 3,
	Rotation = NumberRange.new(0, 360),
})

-- ---------------------------------------------------------------- ground slam
function AbilityFX.slam(at: Vector3, radius: number)
	local hit = floorRay(at)
	local g = hit and hit.Position or at
	local up = hit and hit.Normal or Vector3.yAxis
	local base = CFrame.fromMatrix(g, up:Cross(Vector3.zAxis).Magnitude > 0.1 and up:Cross(Vector3.zAxis).Unit or Vector3.xAxis, up)
	-- the flash pillar: a hot column straight up out of the hit, gone in a blink
	local pillar = part("SlamPillar", Vector3.new(14, 1.6, 1.6), base * CFrame.new(0, 7, 0) * CFrame.Angles(0, 0, math.pi / 2), HOT, Enum.Material.Neon)
	pillar.Shape = Enum.PartType.Cylinder
	pillar.Transparency = 0.15
	tween(pillar, 0.28, { Size = Vector3.new(18, 0.1, 0.1), Transparency = 1 })
	task.delay(0.3, pillar.Destroy, pillar)
	-- the shock dome: a force bubble swelling out over the hit
	local dome = part("SlamDome", Vector3.one * 3, base, AMBER, Enum.Material.ForceField)
	dome.Shape = Enum.PartType.Ball
	tween(dome, 0.55, { Size = Vector3.one * radius * 2.1, Transparency = 1 })
	task.delay(0.6, dome.Destroy, dome)
	-- a flat neon force ring hugging the floor, outracing the dust
	local ring = part("SlamRing", Vector3.new(0.12, 2, 2), base * CFrame.new(0, 0.15, 0) * CFrame.Angles(0, 0, math.pi / 2), AMBER, Enum.Material.ForceField)
	ring.Shape = Enum.PartType.Cylinder
	tween(ring, 0.42, { Size = Vector3.new(0.05, radius * 2.2, radius * 2.2), Transparency = 1 })
	task.delay(0.45, ring.Destroy, ring)
	local inner = part("SlamDisc", Vector3.new(0.1, 1, 1), base * CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, math.pi / 2), HOT, Enum.Material.Neon)
	inner.Shape = Enum.PartType.Cylinder
	tween(inner, 0.25, { Size = Vector3.new(0.05, radius * 0.7, radius * 0.7), Transparency = 1 })
	task.delay(0.3, inner.Destroy, inner)
	-- fissures: glowing cracks racing out in a star, cooling from white-hot to ember, then fading
	local n = 9
	for i = 1, n do
		local ang = (i / n) * math.pi * 2 + rng:NextNumber(-0.18, 0.18)
		local len = radius * rng:NextNumber(0.45, 0.8)
		local w = rng:NextNumber(0.25, 0.45)
		local dir = CFrame.Angles(0, ang, 0)
		local crack = part("SlamFissure", Vector3.new(w, 0.08, 0.2), base * dir * CFrame.new(0, 0.05, -0.2), HOT, Enum.Material.Neon)
		tween(crack, 0.16, { Size = Vector3.new(w, 0.08, len), CFrame = base * dir * CFrame.new(0, 0.05, -len / 2) })
		task.delay(0.16, function()
			tween(crack, 0.5, { Color = AMBER }, Enum.EasingStyle.Sine)
			task.delay(0.9, function()
				tween(crack, 0.8, { Color = Color3.fromRGB(90, 40, 20), Transparency = 1 }, Enum.EasingStyle.Sine)
				task.delay(0.85, crack.Destroy, crack)
			end)
		end)
		-- a fork off each crack
		if i % 2 == 0 then
			local at2 = len * rng:NextNumber(0.35, 0.6)
			local fork = CFrame.Angles(0, ang + rng:NextNumber(0.35, 0.6) * (rng:NextNumber() < 0.5 and -1 or 1), 0)
			local fl = len * 0.4
			local f = part("SlamFissure", Vector3.new(w * 0.6, 0.07, 0.1), base * dir * CFrame.new(0, 0.05, -at2) * dir:Inverse() * fork, HOT, Enum.Material.Neon)
			local root = base * dir * CFrame.new(0, 0.05, -at2) * dir:Inverse() * fork
			task.delay(0.1, function()
				tween(f, 0.14, { Size = Vector3.new(w * 0.6, 0.07, fl), CFrame = root * CFrame.new(0, 0, -fl / 2) })
				task.delay(0.6, function()
					tween(f, 0.9, { Color = Color3.fromRGB(90, 40, 20), Transparency = 1 }, Enum.EasingStyle.Sine)
					task.delay(0.95, f.Destroy, f)
				end)
			end)
		end
	end
	-- embers and a heat haze up out of the hit
	Fx.burst(embers, g + up * 0.3, up, 46)
	Fx.burst(heat, g + up * 0.5, up, 10)
	-- the light: a white-amber flash that cools
	local holder = part("SlamLight", Vector3.one * 0.2, base * CFrame.new(0, 2, 0), HOT, Enum.Material.SmoothPlastic)
	holder.Transparency = 1
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Shadows = HOT, 9, radius * 1.6, false
	light.Parent = holder
	tween(light, 0.7, { Brightness = 0, Color = AMBER })
	task.delay(0.75, holder.Destroy, holder)
end

-- Slipstream (skill tree): a short burning streak on the floor behind a slide
function AbilityFX.trail(a: Vector3, b: Vector3)
	local hit = floorRay(b)
	local g = hit and hit.Position or b - Vector3.new(0, 3, 0)
	local d = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local len = math.max(d.Magnitude, 1)
	local cf = CFrame.lookAt(g + Vector3.new(0, 0.08, 0) - d / 2, g + Vector3.new(0, 0.08, 0) + (d.Magnitude > 0.05 and d.Unit or Vector3.zAxis))
	local streak = part("SlideFire", Vector3.new(1.4, 0.1, len), cf, AMBER, Enum.Material.Neon)
	streak.Transparency = 0.15
	tween(streak, 0.9, { Size = Vector3.new(0.3, 0.05, len), Transparency = 1, Color = Color3.fromRGB(120, 30, 10) }, Enum.EasingStyle.Sine)
	task.delay(0.95, streak.Destroy, streak)
	Fx.burst(embers, g + Vector3.new(0, 0.2, 0), Vector3.yAxis, 4)
end

-- ---------------------------------------------------------------- scream
local function waveRing(mouth: Vector3, look: Vector3, i: number)
	-- a thin ring facing along the look, rolling forward and widening (a sound wave you can see)
	local cf = CFrame.lookAt(mouth, mouth + look)
	local r = part("ScreamWave", Vector3.new(0.08, 1.2, 1.2), cf * CFrame.new(0, 0, -3) * CFrame.Angles(0, math.pi / 2, 0), WAVE, Enum.Material.ForceField)
	r.Shape = Enum.PartType.Cylinder
	r.Transparency = 0
	local reach = 14 + (i % 3) * 3
	tween(r, 0.75, { Size = Vector3.new(0.05, reach, reach), CFrame = cf * CFrame.new(0, 0, -reach * 0.9) * CFrame.Angles(0, math.pi / 2, 0), Transparency = 1 }, Enum.EasingStyle.Quad)
	task.delay(0.8, r.Destroy, r)
end

local function floorPulse(center: Vector3, radius: number)
	local hit = floorRay(center)
	local g = hit and hit.Position or center - Vector3.new(0, 3, 0)
	local ring = part("ScreamFloor", Vector3.new(0.1, 2, 2), CFrame.new(g + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2), WAVE, Enum.Material.ForceField)
	ring.Shape = Enum.PartType.Cylinder -- (ForceField: only the rim glows; a Neon cylinder is a solid disc under you)
	tween(ring, 0.8, { Size = Vector3.new(0.05, radius * 2, radius * 2), Transparency = 1 })
	task.delay(0.85, ring.Destroy, ring)
	local shell = part("ScreamShell", Vector3.one * 2, CFrame.new(center), WAVE, Enum.Material.ForceField)
	shell.Shape = Enum.PartType.Ball
	tween(shell, 0.7, { Size = Vector3.one * radius * 1.5, Transparency = 1 })
	task.delay(0.75, shell.Destroy, shell)
end

-- the screen: pale rings swelling out from the middle with the roar (only on the screamer's own screen)
local screenGui
local function screenRing(strength: number)
	if not screenGui then
		screenGui = Instance.new("ScreenGui")
		screenGui.Name = "ScreamWaves"
		screenGui.IgnoreGuiInset = true
		screenGui.ResetOnSpawn = false
		screenGui.DisplayOrder = 3
		screenGui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	end
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.52)
	f.Size = UDim2.fromScale(0.1, 0.1)
	f.SizeConstraint = Enum.SizeConstraint.RelativeYY
	f.BackgroundTransparency = 1
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = f
	local stroke = Instance.new("UIStroke")
	stroke.Color = WAVE
	stroke.Thickness = 10 * strength
	stroke.Transparency = 0.55
	stroke.Parent = f
	f.Parent = screenGui
	tween(f, 0.7, { Size = UDim2.fromScale(2.4, 2.4) }, Enum.EasingStyle.Quad)
	tween(stroke, 0.7, { Transparency = 1, Thickness = 2 }, Enum.EasingStyle.Quad)
	task.delay(0.72, f.Destroy, f)
end

-- head: the screamer's Head (the waves follow it as you move); time: how long the roar lasts
function AbilityFX.scream(head: BasePart?, from: Vector3, look: Vector3, radius: number, time: number, mine: boolean)
	local t0 = os.clock()
	local i = 0
	task.spawn(function()
		while os.clock() - t0 < time do
			i += 1
			local pos = head and head.Parent and head.Position or from
			local dir = look
			if mine then
				dir = workspace.CurrentCamera.CFrame.LookVector
			elseif head and head.Parent then
				dir = head.CFrame.LookVector
			end
			local fade = 1 - math.max(0, (os.clock() - t0) - (time - 0.6)) / 0.6
			if fade > 0.05 then
				waveRing(pos + dir * 0.6, dir, i)
				if i % 3 == 1 then
					floorPulse(pos, radius * (0.6 + 0.4 * fade))
				end
				if mine and i % 2 == 1 then
					screenRing(fade * (i == 1 and 1.6 or 1))
				end
			end
			task.wait(0.13)
		end
	end)
end

-- ---------------------------------------------------------------- stun swirl over staggered zombies
local SWIRL_N = 4
local swirls = {} -- zombie -> { head, parts, ring, untilT }
local MAX_SWIRLS = 30

local function makeSwirl(zombie: Model, head: BasePart, untilT: number)
	local count = 0
	for _ in swirls do
		count += 1
	end
	if count >= MAX_SWIRLS then
		return
	end
	local s = { head = head, untilT = untilT, parts = {}, phase = rng:NextNumber(0, math.pi * 2), born = os.clock() }
	for k = 1, SWIRL_N do
		local p = part("StunSpark", Vector3.one * 0.18, head.CFrame, k % 2 == 0 and HOT or Color3.fromRGB(255, 240, 150), Enum.Material.Neon)
		p.Shape = Enum.PartType.Ball
		s.parts[k] = p
	end
	local ring = part("StunRing", Vector3.new(0.04, 2, 2), head.CFrame, Color3.fromRGB(255, 220, 120), Enum.Material.ForceField)
	ring.Shape = Enum.PartType.Cylinder
	s.ring = ring
	swirls[zombie] = s
end

local function dropSwirl(zombie)
	local s = swirls[zombie]
	if not s then
		return
	end
	swirls[zombie] = nil
	for _, p in s.parts do
		p:Destroy()
	end
	s.ring:Destroy()
end

-- find newly staggered zombies a few times a second
task.spawn(function()
	while true do
		task.wait(0.15)
		local folder = workspace:FindFirstChild("Zombies")
		local now = workspace:GetServerTimeNow()
		if folder then
			for _, z in folder:GetChildren() do
				local untilT = z:GetAttribute("StunnedUntil")
				-- asleep under THE LULLABY's gas: FX/WeaponFX draws the sleep look instead of the swirl
				if type(untilT) == "number" and untilT > now + 0.1 and not ((z:GetAttribute("SleepUntil") or 0) > now) then
					local s = swirls[z]
					if s then
						s.untilT = untilT
					else
						local head = z:FindFirstChild("Head")
						local hum = z:FindFirstChildOfClass("Humanoid")
						if head and hum and hum.Health > 0 then
							makeSwirl(z, head, untilT)
						end
					end
				end
			end
		end
	end
end)

RunService.RenderStepped:Connect(function()
	if next(swirls) == nil then
		return
	end
	local now = workspace:GetServerTimeNow()
	local t = os.clock()
	for z, s in swirls do
		local hum = z:FindFirstChildOfClass("Humanoid")
		if not z.Parent or not s.head.Parent or not hum or hum.Health <= 0 or now >= s.untilT then
			dropSwirl(z)
			continue
		end
		-- grows in, shrinks out over the last 0.3 s
		local grow = math.min(1, (t - s.born) / 0.2, (s.untilT - now) / 0.3)
		local top = s.head.Position + Vector3.new(0, s.head.Size.Y * 0.5 + 0.9, 0)
		local r = 0.85 * grow
		for k, p in s.parts do
			local a = s.phase + t * 5.5 + (k / SWIRL_N) * math.pi * 2
			p.CFrame = CFrame.new(top + Vector3.new(math.cos(a) * r, math.sin(a * 2 + k) * 0.12, math.sin(a) * r))
			p.Size = Vector3.one * 0.18 * grow
		end
		s.ring.CFrame = CFrame.new(top) * CFrame.Angles(math.sin(t * 3 + s.phase) * 0.18, 0, math.pi / 2 + math.cos(t * 2.6 + s.phase) * 0.18)
		s.ring.Size = Vector3.new(0.04, 2 * grow, 2 * grow)
	end
end)

return AbilityFX
