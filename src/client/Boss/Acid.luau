-- Boss acid (Bloat: bile green, Abomination: violet). Layers per vault/models-vfx.md:
--   the glob: a bright core in a wet translucent shell, dripping and steaming along a lobbed arc, a light that moves with it
--   the hit: droplets flung out (they fall), a steam burst, a flash
--   the puddle: a wet sheen on the floor that bubbles and steams, lit from inside, shrinking away when it is spent
--   on you (Melting attr, server time): a sizzling tinted edge on the screen with runs dripping down, pulsing
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Fx = require(script.Parent.Parent.FX.Fx)
local Sfx = require(script.Parent.Parent.FX.Sfx)

local Acid = {}

local SMOKE_TEX = "rbxassetid://13013256540" -- Grid4x4 smoke flipbook
local SPARK_TEX = "rbxasset://textures/particles/sparkles_main.dds"
local TINT = {
	Bile = { hot = Color3.fromRGB(200, 255, 110), mid = Color3.fromRGB(130, 220, 50), dark = Color3.fromRGB(46, 84, 20) },
	Void = { hot = Color3.fromRGB(236, 200, 255), mid = Color3.fromRGB(170, 80, 255), dark = Color3.fromRGB(58, 18, 92) },
}

local function seq(...)
	local list = {}
	for i, k in { ... } do
		list[i] = NumberSequenceKeypoint.new(k[1], k[2])
	end
	return NumberSequence.new(list)
end

local function emitters(t)
	return {
		drip = Fx.emitter({
			Texture = SPARK_TEX, Color = ColorSequence.new(t.hot, t.mid), LightEmission = 0.8, LightInfluence = 0.2,
			Size = seq({ 0, 0.22 }, { 1, 0.05 }), Transparency = seq({ 0, 0 }, { 0.8, 0.2 }, { 1, 1 }),
			Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(0.5, 2), SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -40, 0), Rate = 40,
		}),
		steam = Fx.emitter({
			Texture = SMOKE_TEX, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			Color = ColorSequence.new(t.mid, t.dark), LightEmission = 0.25, LightInfluence = 0.5,
			Size = seq({ 0, 0.6 }, { 1, 2.4 }), Transparency = seq({ 0, 0.6 }, { 1, 1 }), Rotation = NumberRange.new(0, 360),
			Lifetime = NumberRange.new(0.6, 1.1), Speed = NumberRange.new(0.5, 1.5), Acceleration = Vector3.new(0, 3, 0), Rate = 16,
		}),
		splash = Fx.emitter({
			Texture = SPARK_TEX, Color = ColorSequence.new(t.hot, t.mid), LightEmission = 0.9, LightInfluence = 0.2,
			Size = seq({ 0, 0.35 }, { 1, 0.08 }), Transparency = seq({ 0, 0 }, { 0.7, 0.15 }, { 1, 1 }),
			Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(10, 22), SpreadAngle = Vector2.new(70, 70),
			Acceleration = Vector3.new(0, -60, 0), Drag = 1,
		}),
		puff = Fx.emitter({
			Texture = SMOKE_TEX, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			Color = ColorSequence.new(t.mid, t.dark), LightEmission = 0.3, LightInfluence = 0.4,
			Size = seq({ 0, 2 }, { 1, 6 }), Transparency = seq({ 0, 0.35 }, { 1, 1 }), Rotation = NumberRange.new(0, 360),
			Lifetime = NumberRange.new(0.9, 1.5), Speed = NumberRange.new(4, 9), SpreadAngle = Vector2.new(80, 80), Drag = 2,
		}),
		bubble = Fx.emitter({
			Texture = SPARK_TEX, Color = ColorSequence.new(t.hot), LightEmission = 0.7, LightInfluence = 0.3,
			Size = seq({ 0, 0.05 }, { 0.6, 0.3 }, { 1, 0.4 }), Transparency = seq({ 0, 0.2 }, { 0.85, 0.2 }, { 1, 1 }),
			Lifetime = NumberRange.new(0.4, 0.9), Speed = NumberRange.new(0.2, 1), SpreadAngle = Vector2.new(10, 10), Rate = 18,
			Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		}),
	}
end
local SETS = { Bile = emitters(TINT.Bile), Void = emitters(TINT.Void) }

local function part(name, shape, size, cf, color, material, transparency)
	local p = Instance.new("Part")
	p.Name, p.Shape, p.Size, p.CFrame = name, shape or Enum.PartType.Block, size, cf
	p.Color, p.Material, p.Transparency = color, material or Enum.Material.SmoothPlastic, transparency or 0
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = Fx.folder
	return p
end

local function light(parent, color, range, brightness)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, brightness, false
	l.Parent = parent
	return l
end

-- user 2026-11-26: "a ball shooting out instead of a VFX stream". The spit is now a liquid stream: a run of Beams (wet
-- stream texture, flowing) along the lob arc, head racing ahead, tail leaving the mouth a beat later, so for a moment
-- the whole arc is one rope of acid; droplets rain off it, a spray bursts from the mouth, steam trails the head.
local STREAM_TEX = "rbxassetid://77209575844762" -- tools/fx/acid_tex.py acid_stream.png (white, tinted here)
local SPLAT_TEX = "rbxassetid://113958952775450" -- acid_splat.png
local POINTS = 9

function Acid.spit(e)
	local key = TINT[e.color] and e.color or "Bile"
	local t, set = TINT[key], SETS[key]
	local from, to, time, lob = e.from, e.to, math.max(e.time or 0.6, 0.15), e.lob or 4
	local function at(a)
		return from:Lerp(to, a) + Vector3.new(0, 4 * lob * a * (1 - a), 0)
	end
	local tailDelay = math.min(0.22, time * 0.45) -- how long the mouth keeps pouring after the head leaves
	local host = part("AcidStream", nil, Vector3.one * 0.2, CFrame.new(from), t.mid, nil, 1)
	local atts, beams = {}, {}
	for i = 1, POINTS do
		local a = Instance.new("Attachment")
		a.Parent = host
		atts[i] = a
	end
	for i = 1, POINTS - 1 do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = atts[i], atts[i + 1]
		b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = STREAM_TEX, Enum.TextureMode.Wrap, 2.6, -2.2
		b.Color = ColorSequence.new(t.mid, t.hot)
		b.LightEmission, b.LightInfluence = 0.55, 0.35
		b.FaceCamera, b.Segments = true, 2
		-- thin at the tail (i = 1), fat at the head
		local w0, w1 = 0.35 + 0.75 * (i - 1) / (POINTS - 1), 0.35 + 0.75 * i / (POINTS - 1)
		b.Width0, b.Width1 = w0, w1
		b.Transparency = NumberSequence.new(0.08)
		b.Parent = host
		beams[i] = b
	end
	-- the head: droplets, steam and a light that travel with it
	local headAtt = atts[POINTS]
	-- (Fx.emitter makes them disabled: the old glob never switched its drips / steam on, so it read as bare balls)
	local drip, steam = set.drip:Clone(), set.steam:Clone()
	drip.Enabled, steam.Enabled = true, true
	drip.Parent, steam.Parent = headAtt, headAtt
	local midDrip = set.drip:Clone()
	midDrip.Rate, midDrip.Enabled = 25, true
	midDrip.Parent = atts[math.ceil(POINTS / 2)]
	local glow = light(headAtt, t.mid, 10, 1.1)
	-- the spray out of the mouth, along the first stretch of the arc
	local dir0 = (at(0.05) - from).Unit
	local mouth = part("AcidMouth", nil, Vector3.one * 0.2, CFrame.lookAt(from, from + dir0), t.mid, nil, 1)
	local spray = set.splash:Clone()
	spray.EmissionDirection = Enum.NormalId.Front
	spray.SpreadAngle = Vector2.new(18, 18)
	spray.Speed = NumberRange.new(8, 16)
	spray.Rate = 90
	spray.Enabled = true
	spray.Parent = mouth
	spray:Emit(14)
	local mouthSteam = set.steam:Clone()
	mouthSteam.Enabled = true
	mouthSteam.Parent = mouth
	light(mouth, t.mid, 8, 0.9)

	local start = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local now = os.clock() - start
		local head = math.min(now / time, 1)
		local tail = math.clamp((now - tailDelay) / time, 0, 1)
		head = 1 - (1 - head) ^ 1.15 -- a touch faster off the lip
		for i = 1, POINTS do
			local u = tail + (head - tail) * (i - 1) / (POINTS - 1)
			atts[i].WorldPosition = at(u)
		end
		if now > tailDelay * 0.8 then
			spray.Enabled, mouthSteam.Enabled = false, false
		end
		-- the rope thins as the last of it lands
		local fade = math.clamp((now - time) / tailDelay, 0, 1)
		for i, b in beams do
			b.Transparency = NumberSequence.new(0.08 + 0.85 * fade)
		end
		if tail >= 1 then
			conn:Disconnect()
			drip.Enabled, steam.Enabled, midDrip.Enabled = false, false, false
			for _, b in beams do
				b.Enabled = false
			end
			glow:Destroy()
			task.delay(1.2, host.Destroy, host)
			task.delay(1.2, mouth.Destroy, mouth)
		end
	end)
	task.delay(time, function()
		Acid.splash(to, key, e.radius or 6, e.puddle or 5)
	end)
	local s = Sfx.play("GasHiss", from)
	if s then
		s.PlaybackSpeed = 1.4
	end
end

function Acid.splash(at: Vector3, key: string, radius: number, life: number)
	local t, set = TINT[key], SETS[key]
	local host = part("AcidHit", nil, Vector3.one * 0.2, CFrame.new(at + Vector3.new(0, 0.3, 0)), t.mid, nil, 1)
	local splash, puff = set.splash:Clone(), set.puff:Clone()
	splash.Parent, puff.Parent = host, host
	splash:Emit(40)
	puff:Emit(12)
	local flash = light(host, t.mid, 16, 2)
	TweenService:Create(flash, TweenInfo.new(0.5), { Brightness = 0 }):Play()
	Sfx.play("BloaterPop", at)
	task.delay(2, host.Destroy, host)
	-- the puddle: a splat texture lying on the floor (lobes, flung runs and droplets, a wet highlight), a brighter wet
	-- core on top, bubbling and steaming, lit from inside; it spreads out fast and shrinks away when spent
	local size = radius * 3.6 -- the texture's pool fills ~half its square (so ~0.9 x the burn radius), its runs reach the edge
	local spin = CFrame.Angles(0, math.random() * math.pi * 2, 0)
	local pool = part("AcidPuddle", nil, Vector3.new(size, 0.05, size), CFrame.new(at + Vector3.new(0, 0.04, 0)) * spin, t.mid, nil, 1)
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.LightInfluence, gui.Brightness = Enum.NormalId.Top, 0.45, 1.4
	gui.SizingMode, gui.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 24
	gui.Parent = pool
	local splat = Instance.new("ImageLabel")
	splat.Image, splat.ImageColor3, splat.BackgroundTransparency = SPLAT_TEX, t.mid, 1
	splat.Size = UDim2.fromScale(1, 1)
	splat.Parent = gui
	local wet = Instance.new("ImageLabel")
	wet.Image, wet.ImageColor3, wet.ImageTransparency, wet.BackgroundTransparency = SPLAT_TEX, t.hot, 0.55, 1
	wet.AnchorPoint, wet.Position, wet.Size, wet.Rotation = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.55, 0.55), math.random(0, 359)
	wet.Parent = gui
	local fx = part("AcidFumes", nil, Vector3.new(radius * 1.4, 0.1, radius * 1.4), CFrame.new(at + Vector3.new(0, 0.1, 0)), t.mid, nil, 1)
	local bubbles, fumes = set.bubble:Clone(), set.steam:Clone()
	bubbles.Parent, fumes.Parent = fx, fx
	bubbles.EmissionDirection, fumes.EmissionDirection = Enum.NormalId.Top, Enum.NormalId.Top
	fumes.Rate = 10
	bubbles.Enabled, fumes.Enabled = true, true
	local glow = light(fx, t.mid, radius * 1.3, 0.45) -- (was 1.2 x 2.2r: it lit the whole forecourt)
	local hiss = Sfx.loop("NeonBuzz", fx)
	if hiss then
		hiss.PlaybackSpeed, hiss.Volume = 0.5, 0.35
	end
	pool.Size = Vector3.new(size * 0.25, 0.05, size * 0.25)
	TweenService:Create(pool, TweenInfo.new(0.3, Enum.EasingStyle.Quart), { Size = Vector3.new(size, 0.05, size) }):Play()
	task.delay(life - 0.8, function()
		bubbles.Enabled, fumes.Enabled = false, false
		local out = TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(pool, out, { Size = Vector3.new(size * 0.7, 0.05, size * 0.7) }):Play()
		TweenService:Create(splat, out, { ImageTransparency = 1 }):Play()
		TweenService:Create(wet, out, { ImageTransparency = 1 }):Play()
		TweenService:Create(glow, TweenInfo.new(0.8), { Brightness = 0 }):Play()
		task.delay(1.6, function()
			pool:Destroy()
			fx:Destroy()
		end)
	end)
end

-- the screen while you melt
local gui, edge, runs, hiss
local function overlay()
	if gui then
		return
	end
	gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "Melt", true, false, 5
	edge = Instance.new("Frame")
	edge.Size, edge.BackgroundTransparency, edge.BorderSizePixel = UDim2.fromScale(1, 1), 1, 0
	edge.Parent = gui
	-- four soft edges (gradients) make the vignette
	for _, d in { { UDim2.fromScale(1, 0.2), UDim2.fromScale(0, 0), 90 }, { UDim2.fromScale(1, 0.2), UDim2.fromScale(0, 0.8), 270 },
		{ UDim2.fromScale(0.16, 1), UDim2.fromScale(0, 0), 0 }, { UDim2.fromScale(0.16, 1), UDim2.fromScale(0.84, 0), 180 } } do
		local f = Instance.new("Frame")
		f.Size, f.Position, f.BorderSizePixel, f.BackgroundColor3 = d[1], d[2], 0, Color3.new(1, 1, 1)
		local g = Instance.new("UIGradient")
		g.Rotation = d[3]
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
		g.Parent = f
		f.Parent = edge
	end
	runs = {}
	for k = 1, 7 do
		local r = Instance.new("Frame")
		r.BorderSizePixel, r.AnchorPoint = 0, Vector2.new(0.5, 0)
		r.Size = UDim2.new(0, 6 + (k % 3) * 3, 0, 0)
		r.Position = UDim2.fromScale((k - 0.5) / 7 + (k % 2 == 0 and 0.03 or -0.02), 0)
		r.BackgroundColor3 = Color3.new(1, 1, 1)
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		g.Parent = r
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = r
		r.Parent = edge
		runs[k] = r
	end
	gui.Enabled = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

function Acid.start()
	overlay()
	local player = Players.LocalPlayer
	local shown = false
	RunService.RenderStepped:Connect(function()
		local untilAt = player:GetAttribute("Melting") or 0
		local left = untilAt - workspace:GetServerTimeNow()
		local on = left > 0
		if on ~= shown then
			shown = on
			gui.Enabled = on
			if on then
				local t = TINT[player:GetAttribute("MeltColor")] or TINT.Bile
				for _, f in edge:GetDescendants() do
					if f:IsA("Frame") then
						f.BackgroundColor3 = t.mid
					end
				end
				hiss = hiss or Sfx.loop("GasHiss")
			elseif hiss then
				hiss:Destroy()
				hiss = nil
			end
		end
		if on then
			local pulse = 0.5 + 0.5 * math.sin(os.clock() * 7)
			edge.Position = UDim2.fromOffset(0, 0)
			for _, f in edge:GetChildren() do
				f.BackgroundTransparency = 0.4 + 0.25 * pulse
			end
			for k, r in runs do
				local grow = (os.clock() * (0.25 + k * 0.04) + k * 0.37) % 1
				r.Size = UDim2.new(0, r.Size.X.Offset, grow * 0.6, 0)
			end
		end
	end)
end

return Acid
