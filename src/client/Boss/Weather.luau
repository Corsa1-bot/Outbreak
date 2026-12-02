-- The sky changes with each boss (user 2026-12-02): Config/Boss Kinds.<kind>.Weather.
--   none   (r5 Behemoth)  nothing changes
--   quake  (r10 Boulder)  near him the screen shakes harder on every step and dust sifts down round you
--   acid   (r15 Swell)    a thin, subtle green rain and a faint sickly tint
--   blood  (r20 Hollow)   a purple moon, purple lightning with thunder, and the same rain in dark red
-- Everything is parts / particles / GUI / colour grading: no images uploaded. Rain stops under a roof (a ray straight up).
-- Weather.start(kind, model) when a boss arrives, Weather.stop(model) when it dies or leaves; Weather.step(model, pos)
-- on each of its footfalls.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Sfx = require(script.Parent.Parent.FX.Sfx)
local Fx = require(script.Parent.Parent.FX.Fx)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)

local Weather = {}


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

-- the rain: a pool of thin glowing streaks round the camera, moved together each frame (BulkMoveTo). A drop that
-- falls below you or drifts out of the box starts again at the top. (2026-12-02: a ParticleEmitter with Squash read as
-- nothing at all in Play, the stretched default sparkle went invisible: the user couldn't see either rain.)
local RAIN_R = 30 -- half-width of the box round the camera
local FALL = Vector3.new(3, -58, 1.5) -- studs/s, a slight slant (user 2026-12-02: a subtle drip, not a downpour)
local TILT = CFrame.lookAt(Vector3.zero, FALL) * CFrame.Angles(-math.pi / 2, 0, 0) -- the streak's long axis along FALL
local HIDE = CFrame.new(0, -1e4, 0)
local function rain(color: Color3, count: number, alpha: number, length: number)
	local folder = Instance.new("Folder")
	folder.Name = "BossRain"
	local drops = {}
	for i = 1, count do
		local d = Instance.new("Part")
		d.Name = "Drop"
		d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
		d.Material = Enum.Material.Neon
		d.Color = color
		d.Transparency = alpha
		d.Size = Vector3.new(0.022, length, 0.022) -- (0.05 read thick: Neon blooms wider than the part)
		d.CFrame = HIDE
		d.Parent = folder
		drops[i] = { part = d }
	end
	folder.Parent = workspace.CurrentCamera
	return folder, drops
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

-- the purple moon: a screen overlay drawn where the sky's own moon is (that one is hidden meanwhile), faded out when a
-- roof or tree is in the way (a ray toward it). (A 3D billboard 900 studs out was swallowed by the fog in Play.)
local MOON_DEG = 13 -- across, with its glow
local function moonDir(): Vector3
	local d = Lighting:GetMoonDirection()
	return if d.Y > 0.15 then d else Vector3.new(-0.55, 0.42, -0.72).Unit
end
local function moon()
	local sg = Instance.new("ScreenGui")
	sg.Name = "BossMoon"
	sg.IgnoreGuiInset = true
	sg.ResetOnSpawn = false
	sg.DisplayOrder = -20 -- under the HUD
	local holder = Instance.new("CanvasGroup")
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.BackgroundTransparency = 1
	holder.GroupTransparency = 1
	holder.Parent = sg
	local function disc(parent, scale, color, alpha)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.Size = UDim2.fromScale(scale, scale)
		f.BackgroundColor3 = color
		f.BackgroundTransparency = alpha
		f.BorderSizePixel = 0
		Instance.new("UICorner", f).CornerRadius = UDim.new(0.5, 0)
		f.Parent = parent
		return f
	end
	-- glow rings, then the face: lit top-left, shadowed bottom-right, darker maria
	disc(holder, 1, Color3.fromRGB(150, 70, 220), 0.88)
	disc(holder, 0.72, Color3.fromRGB(170, 90, 235), 0.75)
	local face = disc(holder, 0.46, Color3.fromRGB(205, 150, 255), 0)
	local g = Instance.new("UIGradient")
	g.Rotation = 45
	g.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(110, 60, 160))
	g.Parent = face
	for _, m in { { 0.38, 0.4, 0.26 }, { 0.62, 0.6, 0.18 }, { 0.42, 0.68, 0.12 } } do
		local mare = disc(face, m[3], Color3.fromRGB(120, 70, 170), 0.55)
		mare.Position = UDim2.fromScale(m[1], m[2])
	end
	sg.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	return sg, holder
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
	local a = { kind = kind, model = model, parts = {}, sounds = {}, rainAt = os.clock() }
	active = a
	local cam = workspace.CurrentCamera
	if kind == "acid" or kind == "blood" then
		local box
		if kind == "acid" then
			-- subtle: fewer, fainter, shorter drops
			box, a.drops = rain(Color3.fromRGB(140, 220, 70), 90, 0.62, 1.1)
			grade.TintColor = Color3.new(1, 1, 1)
			grade.Enabled = true
			tween(grade, 4, { TintColor = Color3.fromRGB(236, 250, 226), Saturation = -0.04 })
			local s = Sfx.loop("RainDrizzle")
			if s then
				table.insert(a.sounds, s)
			end
		else
			box, a.drops = rain(Color3.fromRGB(150, 12, 20), 150, 0.45, 1.3)
			grade.TintColor = Color3.new(1, 1, 1)
			grade.Enabled = true
			tween(grade, 4, { TintColor = Color3.fromRGB(236, 222, 250), Contrast = 0.06, Saturation = -0.05 })
			local s = Sfx.loop("RainHeavy")
			if s then
				table.insert(a.sounds, s)
			end
			local m, holder = moon()
			table.insert(a.parts, m)
			a.moon = holder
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
		a.rainParts, a.rainCFs = {}, {}
	end
	for _, s in a.sounds do
		local full = s.Volume
		s.Volume = 0
		tween(s, 3, { Volume = full })
	end
	-- per frame: rain follows the camera (and stops under a roof), the moon rides the camera, quake dust near the boss
	local roofCheck, covered, moonCheck, moonHidden = 0, false, 0, false
	local rng = Random.new()
	a.conn = RunService.RenderStepped:Connect(function(dt)
		local pos = cam.CFrame.Position
		if a.drops then
			roofCheck -= dt
			if roofCheck <= 0 then
				roofCheck = 0.25
				covered = underRoof(pos)
			end
			-- ramps in over 3 s; under a roof the drops already falling finish and no new ones start
			local live = math.floor(#a.drops * math.clamp((os.clock() - a.rainAt) / 3, 0, 1))
			local parts, cfs = a.rainParts, a.rainCFs
			for i, d in a.drops do
				local p = d.pos
				if p then
					p += FALL * dt
					if p.Y < pos.Y - 9 or math.abs(p.X - pos.X) > RAIN_R or math.abs(p.Z - pos.Z) > RAIN_R then
						p = nil
					end
				end
				if not p and i <= live and not covered then
					-- the first fill spreads through the whole height; after that drops start at the top
					local top = d.started and rng:NextNumber(24, 32) or rng:NextNumber(-8, 32)
					d.started = true
					-- never right in front of your face (close drops read as thick bars)
					local off = Vector3.new(rng:NextNumber(-RAIN_R, RAIN_R), 0, rng:NextNumber(-RAIN_R, RAIN_R))
					if off.Magnitude < 6 then
						off = (off.Magnitude > 0.01 and off.Unit or Vector3.xAxis) * rng:NextNumber(6, 12)
					end
					p = pos + off + Vector3.new(0, top, 0)
				end
				d.pos = p
				parts[i] = d.part
				cfs[i] = p and CFrame.new(p) * TILT or HIDE
			end
			workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
		if a.moon then
			local vp = cam:WorldToViewportPoint(pos + a.moonDir * 1000)
			local px = cam.ViewportSize.Y * MOON_DEG / cam.FieldOfView
			a.moon.Size = UDim2.fromOffset(px, px)
			a.moon.Position = UDim2.fromOffset(vp.X, vp.Y)
			a.moon.Visible = vp.Z > 0
			moonCheck -= dt
			if moonCheck <= 0 then
				moonCheck = 0.1
				roofParams.FilterDescendantsInstances = { cam, workspace:FindFirstChild("Zombies"), game:GetService("Players").LocalPlayer.Character }
				moonHidden = workspace:Raycast(pos, a.moonDir * 700, roofParams) ~= nil
			end
			local fadeIn = math.clamp((os.clock() - a.rainAt) / 4, 0, 1)
			local goal = 1 - (if moonHidden then 0 else 1) * fadeIn
			a.moon.GroupTransparency += (goal - a.moon.GroupTransparency) * math.min(1, dt * 8)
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
	if a.moon then
		tween(a.moon, 3, { GroupTransparency = 1 })
	end
	for _, p in a.parts do
		task.delay(if p.Name == "BossRain" then 0 else 3.2, p.Destroy, p)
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
