-- The sky changes with each boss (user 2026-12-02): Config/Boss Kinds.<kind>.Weather.
--   none   (r5 Behemoth)  nothing changes
--   quake  (r10 Boulder)  near him the screen shakes harder on every step and dust sifts down round you
--   acid   (r15 Swell)    a thin, subtle green rain and a faint sickly tint
--   blood  (r20 Hollow)   a purple moon, purple lightning with thunder, and the same rain in dark red
-- Everything is particles / GUI / colour grading: no images uploaded. Rain stops under a roof (a ray straight up).
-- Weather.start(kind, model) when a boss arrives, Weather.stop(model) when it dies or leaves; Weather.step(model, pos)
-- on each of its footfalls.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Sfx = require(script.Parent.Parent.FX.Sfx)
local Fx = require(script.Parent.Parent.FX.Fx)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)

local Weather = {}

local RAIN_UP = 46 -- the rain box hangs this far above the camera
local RAIN_BOX = 70 -- (110 at 140/s read as a few stray drops in Play)

local active -- { kind, model, conn, parts = {}, sounds = {} }

local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "BossWeather"
grade.Enabled = false
grade.Parent = Lighting

local function tween(o, t, goal)
	local tw = TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Quad), goal)
	tw:Play()
	return tw
end

local roofParams = RaycastParams.new()
roofParams.FilterType = Enum.RaycastFilterType.Exclude
local function underRoof(pos: Vector3): boolean
	local ignore = { workspace.CurrentCamera }
	for _, name in { "Zombies", "Drops", "FX" } do
		local f = workspace:FindFirstChild(name)
		if f then
			table.insert(ignore, f)
		end
	end
	local me = game:GetService("Players").LocalPlayer.Character
	if me then
		table.insert(ignore, me)
	end
	roofParams.FilterDescendantsInstances = ignore
	return workspace:Raycast(pos, Vector3.new(0, 60, 0), roofParams) ~= nil
end

-- falling streaks from a flat box that follows the camera
local function rain(color: Color3, rate: number, glow: number, alpha: number)
	local box = Instance.new("Part")
	box.Name = "BossRain"
	box.Anchored, box.CanCollide, box.CanQuery, box.CanTouch, box.CastShadow = true, false, false, false, false
	box.Transparency = 1
	box.Size = Vector3.new(RAIN_BOX, 1, RAIN_BOX)
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(color)
	e.LightEmission = glow
	e.LightInfluence = 1 - glow
	e.Orientation = Enum.ParticleOrientation.VelocityParallel
	e.Size = NumberSequence.new(0.09)
	e.Squash = NumberSequence.new(2.6) -- thin and long: a streak, not a dot
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, alpha), NumberSequenceKeypoint.new(0.9, alpha), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.9, 1.1)
	e.Speed = NumberRange.new(62, 72)
	e.EmissionDirection = Enum.NormalId.Bottom
	e.SpreadAngle = Vector2.new(3, 3)
	e.Acceleration = Vector3.new(1.5, 0, 0.8) -- a slight slant
	e.Rate = rate
	e.Parent = box
	box.Parent = workspace.CurrentCamera
	return box, e
end

-- dust sifting down round you (quake), a few motes at a time
local dust = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(128, 118, 102)),
	LightInfluence = 1,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1.6) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.35), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(1.6, 2.4),
	Speed = NumberRange.new(2, 5),
	SpreadAngle = Vector2.new(30, 30),
	Acceleration = Vector3.new(0, -6, 0),
	Drag = 1.5,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-40, 40),
})
local grit = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(92, 84, 72)),
	LightInfluence = 1,
	Size = NumberSequence.new(0.12),
	Lifetime = NumberRange.new(0.8, 1.2),
	Speed = NumberRange.new(0, 2),
	SpreadAngle = Vector2.new(20, 20),
	Acceleration = Vector3.new(0, -40, 0),
})

-- the purple moon: a GUI disc on a far billboard that rides with the camera (depth-tested, so roofs and trees hide it),
-- where the sky's own moon is (that one is hidden meanwhile)
local MOON_FAR = 900
local function moonDir(): Vector3
	local d = Lighting:GetMoonDirection()
	return if d.Y > 0.15 then d else Vector3.new(-0.55, 0.42, -0.72).Unit
end
local function moon()
	local anchor = Instance.new("Part")
	anchor.Name = "BossMoon"
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch, anchor.CastShadow = true, false, false, false, false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(170, 170) -- studs at MOON_FAR: about 11 degrees across with its glow
	bb.LightInfluence = 0
	bb.MaxDistance = 1e5
	bb.AlwaysOnTop = false
	bb.Parent = anchor
	local function disc(scale, color, alpha)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.Size = UDim2.fromScale(scale, scale)
		f.BackgroundColor3 = color
		f.BackgroundTransparency = alpha
		f.BorderSizePixel = 0
		Instance.new("UICorner", f).CornerRadius = UDim.new(0.5, 0)
		f.Parent = bb
		return f
	end
	-- glow rings, then the face: lit top-left, shadowed bottom-right, two darker maria
	disc(1, Color3.fromRGB(150, 70, 220), 0.9)
	disc(0.72, Color3.fromRGB(170, 90, 235), 0.8)
	local face = disc(0.48, Color3.fromRGB(205, 150, 255), 0)
	local g = Instance.new("UIGradient")
	g.Rotation = 45
	g.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(110, 60, 160))
	g.Parent = face
	for _, m in { { 0.38, 0.4, 0.26 }, { 0.62, 0.6, 0.18 }, { 0.42, 0.68, 0.12 } } do
		local mare = Instance.new("Frame")
		mare.AnchorPoint = Vector2.new(0.5, 0.5)
		mare.Position = UDim2.fromScale(m[1], m[2])
		mare.Size = UDim2.fromScale(m[3], m[3])
		mare.BackgroundColor3 = Color3.fromRGB(120, 70, 170)
		mare.BackgroundTransparency = 0.55
		mare.BorderSizePixel = 0
		Instance.new("UICorner", mare).CornerRadius = UDim.new(0.5, 0)
		mare.Parent = face
	end
	anchor.Parent = workspace.CurrentCamera
	return anchor, bb
end

-- one lightning strike: a double flash of purple light over everything, thunder a beat later
local function strike(a)
	if not a.flash then
		return
	end
	local function flash(peak)
		a.flash.Brightness = peak
		a.flash.TintColor = Color3.fromRGB(225, 200, 255)
		tween(a.flash, 0.35, { Brightness = 0, TintColor = Color3.new(1, 1, 1) })
	end
	flash(0.45)
	task.delay(0.12, flash, 0.3)
	task.delay(0.35 + math.random() * 0.8, function()
		if active == a then
			Sfx.play("Thunder")
		end
	end)
end

function Weather.start(kind: string?, model: Model)
	if active then
		Weather.stop(active.model) -- a newer boss takes the sky
	end
	if not kind or kind == "none" then
		return
	end
	local a = { kind = kind, model = model, parts = {}, sounds = {} }
	active = a
	local cam = workspace.CurrentCamera
	local rainEmitter, rainRate
	if kind == "acid" or kind == "blood" then
		local box, e
		if kind == "acid" then
			box, e = rain(Color3.fromRGB(150, 230, 80), 420, 0.35, 0.5)
			grade.TintColor = Color3.new(1, 1, 1)
			grade.Enabled = true
			tween(grade, 4, { TintColor = Color3.fromRGB(236, 250, 226), Saturation = -0.04 })
			local s = Sfx.loop("RainDrizzle")
			if s then
				table.insert(a.sounds, s)
			end
		else
			box, e = rain(Color3.fromRGB(120, 8, 14), 750, 0.1, 0.3)
			grade.TintColor = Color3.new(1, 1, 1)
			grade.Enabled = true
			tween(grade, 4, { TintColor = Color3.fromRGB(236, 222, 250), Contrast = 0.06, Saturation = -0.05 })
			local s = Sfx.loop("RainHeavy")
			if s then
				table.insert(a.sounds, s)
			end
			local m = moon()
			table.insert(a.parts, m)
			a.moonDir = moonDir()
			local sky = Lighting:FindFirstChildOfClass("Sky")
			if sky then
				a.sky, a.skyMoon = sky, sky.MoonAngularSize
				sky.MoonAngularSize = 0
			end
			-- the lightning's flash
			a.flash = Instance.new("ColorCorrectionEffect")
			a.flash.Name = "BossLightning"
			a.flash.Parent = Lighting
			table.insert(a.parts, a.flash)
			task.spawn(function()
				task.wait(2.5)
				while active == a do
					strike(a)
					task.wait(7 + math.random() * 9)
				end
			end)
		end
		table.insert(a.parts, box)
		rainEmitter, rainRate = e, e.Rate
		e.Rate = 0 -- (Rate isn't tweenable: ramped in over 3 s in the loop below)
		a.rainAt = os.clock()
	end
	for _, s in a.sounds do
		local full = s.Volume
		s.Volume = 0
		tween(s, 3, { Volume = full })
	end
	-- per frame: rain follows the camera (and stops under a roof), the moon rides the camera, quake dust near the boss
	local roofCheck, covered = 0, false
	a.conn = RunService.RenderStepped:Connect(function(dt)
		local pos = cam.CFrame.Position
		for _, p in a.parts do
			if p:IsA("BasePart") then
				if p.Name == "BossRain" then
					p.CFrame = CFrame.new(pos + Vector3.new(0, RAIN_UP, 0))
				elseif p.Name == "BossMoon" then
					p.CFrame = CFrame.new(pos + a.moonDir * MOON_FAR)
				end
			end
		end
		if rainEmitter then
			roofCheck -= dt
			if roofCheck <= 0 then
				roofCheck = 0.25
				covered = underRoof(pos)
			end
			local ramp = math.clamp((os.clock() - a.rainAt) / 3, 0, 1)
			local goal = covered and 0 or rainRate * ramp
			rainEmitter.Rate += (goal - rainEmitter.Rate) * math.min(1, dt * 3)
		end
		if kind == "quake" and model.Parent then
			local root = model:FindFirstChild("HumanoidRootPart")
			local d = root and (root.Position - pos).Magnitude or 1e9
			a.dustAt = (a.dustAt or 0) - dt
			if d < 60 and a.dustAt <= 0 then
				local k = 1 - d / 60
				a.dustAt = 0.35 - 0.25 * k
				local off = Vector3.new(math.random(-14, 14), math.random(7, 12), math.random(-14, 14))
				Fx.burst(dust, pos + off, -Vector3.yAxis, math.ceil(3 * k))
				-- a constant low tremor this close to him
				FirstPerson.kick(0.25 * k * (math.random() - 0.5), 0, 0.5 * k * (math.random() - 0.5))
			end
		end
	end)
end

-- each footfall (Boss/init calls this): the quake boss shakes the screen harder and knocks dust and grit loose round you
function Weather.step(model: Model, at: Vector3)
	local a = active
	if not a or a.model ~= model or a.kind ~= "quake" then
		return
	end
	local pos = workspace.CurrentCamera.CFrame.Position
	local d = (at - pos).Magnitude
	if d > 70 then
		return
	end
	local k = 1 - d / 70
	FirstPerson.kick(-2.2 * k, 0, (math.random() < 0.5 and -1 or 1) * 1.6 * k)
	for _ = 1, math.ceil(4 * k) do
		local off = Vector3.new(math.random(-12, 12), math.random(6, 11), math.random(-12, 12))
		Fx.burst(dust, pos + off, -Vector3.yAxis, 4)
		Fx.burst(grit, pos + off, -Vector3.yAxis, 3)
	end
	if k > 0.45 then
		Sfx.play("DustFall")
	end
end

function Weather.stop(model: Model?)
	local a = active
	if not a or (model and a.model ~= model) then
		return
	end
	active = nil
	if a.conn then
		a.conn:Disconnect()
	end
	if a.sky then
		local sky, size = a.sky, a.skyMoon
		task.delay(3, function()
			sky.MoonAngularSize = size
		end)
	end
	for _, p in a.parts do
		local e = p:FindFirstChildOfClass("ParticleEmitter")
		if e then
			e.Rate = 0
		end
		local bb = p:FindFirstChildOfClass("BillboardGui")
		if bb then
			for _, f in bb:GetDescendants() do
				if f:IsA("Frame") then
					tween(f, 3, { BackgroundTransparency = 1 })
				end
			end
		end
		task.delay(3.2, p.Destroy, p)
	end
	for _, s in a.sounds do
		tween(s, 3, { Volume = 0 })
		task.delay(3.1, s.Destroy, s)
	end
	tween(grade, 4, { TintColor = Color3.new(1, 1, 1), Contrast = 0, Saturation = 0 })
	task.delay(4.1, function()
		if not active then
			grade.Enabled = false
		end
	end)
end

return Weather
