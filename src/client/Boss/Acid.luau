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

function Acid.spit(e)
	local key = TINT[e.color] and e.color or "Bile"
	local t, set = TINT[key], SETS[key]
	local from, to, time, lob = e.from, e.to, math.max(e.time or 0.6, 0.15), e.lob or 4
	-- the glob
	local core = part("AcidCore", Enum.PartType.Ball, Vector3.one * 0.9, CFrame.new(from), t.hot, Enum.Material.Neon)
	local shell = part("AcidShell", Enum.PartType.Ball, Vector3.one * 1.6, CFrame.new(from), t.mid, Enum.Material.Glass, 0.45)
	local glow = light(core, t.mid, 10, 1.2)
	local drip, steam = set.drip:Clone(), set.steam:Clone()
	drip.Parent, steam.Parent = shell, shell
	local start = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local a = math.min((os.clock() - start) / time, 1)
		local pos = from:Lerp(to, a) + Vector3.new(0, 4 * lob * a * (1 - a), 0)
		local wob = 1 + 0.12 * math.sin(os.clock() * 30)
		core.CFrame, shell.CFrame = CFrame.new(pos), CFrame.new(pos)
		shell.Size = Vector3.new(1.6 * wob, 1.6 / wob, 1.6 * wob)
		if a >= 1 then
			conn:Disconnect()
			drip.Enabled, steam.Enabled = false, false
			core:Destroy()
			task.delay(1, shell.Destroy, shell)
			shell.Transparency = 1
			glow:Destroy()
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
	-- the puddle: a sheen + a darker rim, bubbling, steaming, lit from inside; shrinks away at the end
	local sheen = part("AcidPuddle", Enum.PartType.Cylinder, Vector3.new(0.08, radius * 2, radius * 2), CFrame.new(at + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, 0, math.rad(90)), t.mid, Enum.Material.Neon, 0.72)
	local rim = part("AcidRim", Enum.PartType.Cylinder, Vector3.new(0.06, radius * 2.25, radius * 2.25), CFrame.new(at + Vector3.new(0, 0.04, 0)) * CFrame.Angles(0, 0, math.rad(90)), t.dark, Enum.Material.SmoothPlastic, 0.3)
	local bubbles, fumes = set.bubble:Clone(), set.steam:Clone()
	bubbles.Parent, fumes.Parent = sheen, sheen
	bubbles.EmissionDirection, fumes.EmissionDirection = Enum.NormalId.Right, Enum.NormalId.Right -- the cylinder's axis is up
	fumes.Rate = 10
	local glow = light(sheen, t.mid, radius * 1.3, 0.45) -- (was 1.2 x 2.2r: it lit the whole forecourt)
	local hiss = Sfx.loop("NeonBuzz", sheen)
	if hiss then
		hiss.PlaybackSpeed, hiss.Volume = 0.5, 0.35
	end
	for _, p in { sheen, rim } do
		p.Size = Vector3.new(p.Size.X, 0.2, 0.2)
		TweenService:Create(p, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { Size = Vector3.new(p.Size.X, (p == rim and radius * 2.25 or radius * 2), (p == rim and radius * 2.25 or radius * 2)) }):Play()
	end
	task.delay(life - 0.8, function()
		bubbles.Enabled, fumes.Enabled = false, false
		for _, p in { sheen, rim } do
			TweenService:Create(p, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = Vector3.new(p.Size.X, 0.3, 0.3), Transparency = 1 }):Play()
		end
		TweenService:Create(glow, TweenInfo.new(0.8), { Brightness = 0 }):Play()
		task.delay(1.6, function()
			sheen:Destroy()
			rim:Destroy()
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
