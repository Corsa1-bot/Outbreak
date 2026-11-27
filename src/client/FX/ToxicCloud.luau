-- Toxic clouds (server Services/Gas: the Swell's death, the Bloater's burst). User 2026-11-26: "improve the look of
-- this cloud as it expands slowly then goes away after 10 s, and the effect on the player screen / in game".
-- Layers (vault/models-vfx.md quality bar: layered, continuous, nothing pops):
--   billows   big soft smoke flipbook puffs filling a dome that swells with the server's radius, slowly turning and
--             rising, fading in and out (no hard birth / death)
--   ground    flat mist sheets lying on the floor (VelocityPerpendicular), spreading past the billows' foot
--   curls     smaller, quicker wisps rolling off the edge
--   spores    glowing motes drifting up through it
--   light     a sick glow inside, breathing
-- After Time - 4.5 s nothing new is born, so it thins out and is gone at ~Time.
-- In it (GasUntil attribute, server time): the screen goes sick: a tinted haze, a soft blur, a pulsing edge, the colour
-- drained toward the gas, a choking jolt now and then; it eases in and out.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local Fx = require(script.Parent.Fx)
local Sfx = require(script.Parent.Sfx)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)

local ToxicCloud = {}

-- each layer its own sheet (user 2026-11-27: one smoke flipbook was doing every effect). All Grid4x4.
local BILLOW_TEX = "rbxassetid://13346862770" -- soft photographic billows (VFX plugin library "Smoke 2")
local FOG_TEX = "rbxassetid://89816655384560" -- low textured fog for the floor layer
local WISP_TEX = "rbxassetid://13013256540" -- thin curling wisps (the gun smoke sheet) for the curls off the edge
local SPARK_TEX = "rbxasset://textures/particles/sparkles_main.dds"
local TINT = {
	Bile = { hot = Color3.fromRGB(196, 240, 90), mid = Color3.fromRGB(122, 170, 52), dark = Color3.fromRGB(58, 74, 30) },
	Void = { hot = Color3.fromRGB(226, 190, 255), mid = Color3.fromRGB(150, 84, 220), dark = Color3.fromRGB(52, 26, 80) },
}

local function seq(...)
	local list = {}
	for i, k in { ... } do
		list[i] = NumberSequenceKeypoint.new(k[1], k[2])
	end
	return NumberSequence.new(list)
end

local function holder(size, cf)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Transparency = "ToxicCloud", size, cf, 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = Fx.folder
	return p
end

local function radiusAt(e, age)
	local k = math.clamp(age / e.grow, 0, 1)
	k = 1 - (1 - k) ^ 2
	return e.r0 + (e.r1 - e.r0) * k
end

function ToxicCloud.spawn(e)
	local t = TINT[e.color] or TINT.Bile
	local pos, life = e.pos, e.time or 10
	-- the dome the billows fill, and a flat disc on the floor for the ground mist
	local dome = holder(Vector3.one, CFrame.new(pos))
	local floor = holder(Vector3.one, CFrame.new(pos + Vector3.new(0, 0.4, 0)))
	local billow = Fx.emitter({
		Texture = BILLOW_TEX, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, t.hot), ColorSequenceKeypoint.new(0.35, t.mid), ColorSequenceKeypoint.new(1, t.dark) }),
		LightEmission = 0.3, LightInfluence = 0.45, Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Transparency = seq({ 0, 1 }, { 0.15, 0.32 }, { 0.75, 0.45 }, { 1, 1 }), Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-14, 14), Lifetime = NumberRange.new(3.2, 4.4), Speed = NumberRange.new(0.3, 1.2),
		SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 0.5, 0), Drag = 0.6,
	})
	local ground = Fx.emitter({
		Texture = FOG_TEX, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Color = ColorSequence.new(t.mid, t.dark), LightEmission = 0.25, LightInfluence = 0.5,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, -- moving up = lying flat on the floor
		Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Transparency = seq({ 0, 1 }, { 0.25, 0.38 }, { 0.7, 0.5 }, { 1, 1 }), Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-8, 8), Lifetime = NumberRange.new(4, 5.5), Speed = NumberRange.new(0.05, 0.15),
	})
	local curls = Fx.emitter({
		Texture = WISP_TEX, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Color = ColorSequence.new(t.mid, t.dark), LightEmission = 0.3, LightInfluence = 0.5,
		Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Size = seq({ 0, 1 }, { 1, 3.5 }), Transparency = seq({ 0, 1 }, { 0.2, 0.6 }, { 1, 1 }), Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-60, 60), Lifetime = NumberRange.new(1.6, 2.4), Speed = NumberRange.new(1.5, 3),
		Acceleration = Vector3.new(0, 1.2, 0), Drag = 1.2, EmissionDirection = Enum.NormalId.Top,
	})
	local spores = Fx.emitter({
		Texture = SPARK_TEX, Color = ColorSequence.new(t.hot), LightEmission = 1, LightInfluence = 0,
		Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Size = seq({ 0, 0 }, { 0.2, 0.16 }, { 0.8, 0.12 }, { 1, 0 }), Transparency = seq({ 0, 0.2 }, { 1, 0.6 }),
		Lifetime = NumberRange.new(2, 3.2), Speed = NumberRange.new(0.2, 0.8), SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, 0.6, 0),
	})
	billow.Parent, curls.Parent, spores.Parent = dome, dome, dome
	ground.Parent = floor
	billow.Enabled, ground.Enabled, curls.Enabled, spores.Enabled = true, true, true, true
	local glow = Instance.new("PointLight")
	glow.Color, glow.Shadows = t.mid, false
	glow.Parent = dome
	-- the first gout: thick right away
	local function shape(r)
		dome.Size = Vector3.new(r * 1.7, r * 0.8, r * 1.7)
		dome.Position = pos + Vector3.new(0, r * 0.35, 0)
		floor.Size = Vector3.new(r * 2.2, 0.3, r * 2.2)
		billow.Size = seq({ 0, r * 0.35 }, { 0.4, r * 0.75 }, { 1, r * 0.95 })
		ground.Size = seq({ 0, r * 0.7 }, { 1, r * 1.1 })
		billow.Rate, ground.Rate, curls.Rate, spores.Rate = 6 + r * 1.1, 1.5 + r * 0.2, 3 + r * 0.4, 6 + r * 0.8
		glow.Range = r * 1.5
	end
	shape(e.r0)
	billow:Emit(18)
	ground:Emit(6)
	local hiss = Sfx.loop("GasHiss", dome)
	if hiss then
		hiss.Volume, hiss.PlaybackSpeed = 0.3, 0.55
	end
	local born = os.clock()
	local lastShape = -1
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local age = os.clock() - born
		local thinning = age > life - 4.5
		if not thinning and age - lastShape > 0.2 then
			lastShape = age
			shape(radiusAt(e, age))
		end
		local fade = math.clamp((age - (life - 4.5)) / 4.5, 0, 1)
		glow.Brightness = (0.9 + 0.3 * math.sin(age * 2.1)) * (1 - fade) * math.clamp(age / 0.4, 0, 1)
		if thinning and billow.Enabled then
			billow.Enabled, ground.Enabled, curls.Enabled, spores.Enabled = false, false, false, false
			if hiss then
				hiss:Destroy()
				hiss = nil
			end
		end
		if age > life + 1.5 then
			conn:Disconnect()
			dome:Destroy()
			floor:Destroy()
		end
	end)
end

-- the screen while you're in it ------------------------------------------------------------------------------------------
local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "InGas", true, false, 4
gui.ScreenInsets = Enum.ScreenInsets.None
local haze = Instance.new("Frame")
haze.Size, haze.BorderSizePixel, haze.BackgroundTransparency = UDim2.fromScale(1, 1), 0, 1
haze.Parent = gui
local edges = {}
for _, d in { { UDim2.fromScale(1, 0.34), UDim2.fromScale(0, 0), 90 }, { UDim2.fromScale(1, 0.34), UDim2.fromScale(0, 0.66), 270 },
	{ UDim2.fromScale(0.3, 1), UDim2.fromScale(0, 0), 0 }, { UDim2.fromScale(0.3, 1), UDim2.fromScale(0.7, 0), 180 } } do
	local f = Instance.new("Frame")
	f.Size, f.Position, f.BorderSizePixel, f.BackgroundTransparency = d[1], d[2], 0, 1
	local g = Instance.new("UIGradient")
	g.Rotation = d[3]
	g.Transparency = seq({ 0, 0 }, { 0.55, 0.7 }, { 1, 1 })
	g.Parent = f
	f.Parent = gui
	table.insert(edges, f)
end
gui.Parent = player:WaitForChild("PlayerGui")
local tint = Instance.new("ColorCorrectionEffect")
tint.Name = "InGasTint"
tint.Parent = Lighting
local blur = Instance.new("BlurEffect")
blur.Name, blur.Size = "InGasBlur", 0
blur.Parent = Lighting

local k = 0
local nextCough = 0
RunService.RenderStepped:Connect(function(dt)
	local inside = (player:GetAttribute("GasUntil") or 0) > workspace:GetServerTimeNow()
	k += ((inside and 1 or 0) - k) * math.min(dt * (inside and 2.5 or 1.2), 1) -- in fast, out slow
	if k < 0.005 then
		k = 0
	end
	local t = TINT[player:GetAttribute("GasColor")] or TINT.Bile
	local pulse = 0.5 + 0.5 * math.sin(os.clock() * 2.4)
	gui.Enabled = k > 0
	haze.BackgroundColor3 = t.mid
	haze.BackgroundTransparency = 1 - 0.16 * k
	for _, f in edges do
		f.BackgroundColor3 = t.dark:Lerp(t.mid, 0.5)
		f.BackgroundTransparency = 1 - (0.55 + 0.2 * pulse) * k
	end
	tint.TintColor = Color3.new(1, 1, 1):Lerp(t.hot, 0.35 * k)
	tint.Saturation = -0.25 * k
	tint.Contrast = 0.08 * k
	blur.Size = 5 * k
	-- a choking jolt now and then
	if k > 0.3 then
		local now = os.clock()
		if now > nextCough then
			nextCough = now + 1.6 + math.random() * 1.2
			FirstPerson.kick(-1.6 * k, (math.random() - 0.5) * k, (math.random() - 0.5) * 2 * k)
		end
	end
end)

return ToxicCloud
