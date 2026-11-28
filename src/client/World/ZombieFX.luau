-- Tier zombie effects from the server's ZombieFX events: bullets sparking off riot armour, a Bloater bursting (flash,
-- blast, chunks + gibs, bile on the screen), and the toxic clouds (FX/ToxicCloud) from Services/Gas.
local TweenService = game:GetService("TweenService")

local Net = require(script.Parent.Parent.Net)
local Fx = require(script.Parent.Parent.FX.Fx)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Settings = require(script.Parent.Parent.Settings)
local ToxicCloud = require(script.Parent.Parent.FX.ToxicCloud)

local rng = Random.new()
local BILE = Color3.fromRGB(150, 196, 60)

local sparks = Fx.emitter({
	Texture = "rbxasset://textures/particles/sparkles_main.dds",
	Color = ColorSequence.new(Color3.fromRGB(255, 236, 180), Color3.fromRGB(255, 150, 60)),
	LightEmission = 1,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.18), NumberSequenceKeypoint.new(1, 0.02) }),
	Lifetime = NumberRange.new(0.12, 0.3),
	Speed = NumberRange.new(14, 30),
	SpreadAngle = Vector2.new(40, 40),
	Acceleration = Vector3.new(0, -60, 0),
	Drag = 2,
})
local puff = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(150, 146, 140)),
	LightInfluence = 1,
	Size = NumberSequence.new(0.3, 1.1),
	Transparency = NumberSequence.new(0.5, 1),
	Lifetime = NumberRange.new(0.25, 0.45),
	Speed = NumberRange.new(2, 4),
	SpreadAngle = Vector2.new(30, 30),
})
local splash = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(120, 160, 46), Color3.fromRGB(70, 40, 20)),
	LightInfluence = 1,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0.15) }),
	Lifetime = NumberRange.new(0.5, 1),
	Speed = NumberRange.new(14, 28),
	SpreadAngle = Vector2.new(180, 180),
	Acceleration = Vector3.new(0, -60, 0),
	Rotation = NumberRange.new(0, 360),
})
local gas = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(128, 168, 60), Color3.fromRGB(82, 100, 50)),
	LightInfluence = 0.8,
	LightEmission = 0.15,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 9) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.7, 0.75), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(2.5, 4),
	Speed = NumberRange.new(3, 10),
	SpreadAngle = Vector2.new(180, 180),
	Drag = 2,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-20, 20),
	Acceleration = Vector3.new(0, 0.8, 0),
})

local function spark(pos: Vector3, normal: Vector3)
	Fx.burst(sparks, pos, normal, rng:NextInteger(8, 14))
	Fx.burst(puff, pos, normal, 3)
	Sfx.play("Ricochet", pos)
end

-- user 2026-11-26: "the explosion needs to be bigger, more impact, the same VFX after death as the boss, parts flying on
-- screen as it blows up". A flash + boom, a blast of gas thrown out, bile chunks and gibs flung out (physical, some of
-- them straight at your face if you're close), bile splattered over your screen, a hard camera kick; then the
-- server's toxic cloud (Services/Gas -> FX/ToxicCloud) swells where it stood.
local BLOB_TEX = "rbxassetid://121478558843828" -- tools/fx/acid_tex2.py: 2x2 dome-shaded blobs
local SPLAT_TEX = "rbxassetid://139365179517950" -- acid_pool_a: frame 15 (bottom right) is a whole splat
local SMOKE_TEX = "rbxassetid://13346862770" -- soft photographic billows (Grid4x4): the bile blast cloud
local HOT, DARK = Color3.fromRGB(205, 240, 100), Color3.fromRGB(62, 80, 28)
local FLESH = { Color3.fromRGB(122, 62, 52), Color3.fromRGB(90, 42, 36), Color3.fromRGB(146, 166, 66), Color3.fromRGB(78, 94, 38) }

local function nseq(...)
	local list = {}
	for i, k in { ... } do
		list[i] = NumberSequenceKeypoint.new(k[1], k[2])
	end
	return NumberSequence.new(list)
end

local chunks = Fx.emitter({
	Texture = BLOB_TEX, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop,
	FlipbookFramerate = NumberRange.new(0), FlipbookStartRandom = true, Orientation = Enum.ParticleOrientation.VelocityParallel,
	Color = ColorSequence.new(HOT, BILE), LightEmission = 0.15, LightInfluence = 0.8,
	Size = nseq({ 0, 0.9 }, { 1, 0.45 }), Squash = nseq({ 0, 1.2 }, { 1, 0.3 }), Transparency = nseq({ 0, 0 }, { 0.85, 0.05 }, { 1, 1 }),
	Lifetime = NumberRange.new(0.6, 1.1), Speed = NumberRange.new(18, 42), SpreadAngle = Vector2.new(180, 180),
	Acceleration = Vector3.new(0, -70, 0), Drag = 0.4,
})
local blast = Fx.emitter({
	Texture = SMOKE_TEX, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
	Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, HOT), ColorSequenceKeypoint.new(0.3, BILE), ColorSequenceKeypoint.new(1, DARK) }),
	LightEmission = 0.35, LightInfluence = 0.6, Size = nseq({ 0, 2.5 }, { 1, 10 }), Transparency = nseq({ 0, 0.15 }, { 0.6, 0.5 }, { 1, 1 }),
	Lifetime = NumberRange.new(0.8, 1.3), Speed = NumberRange.new(14, 28), SpreadAngle = Vector2.new(180, 180), Drag = 4,
	Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90),
})
local flash = Fx.emitter({
	Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(Color3.fromRGB(240, 255, 190)),
	LightEmission = 1, LightInfluence = 0, Size = nseq({ 0, 5 }, { 1, 14 }), Transparency = nseq({ 0, 0 }, { 1, 1 }),
	Lifetime = NumberRange.new(0.14, 0.2), Speed = NumberRange.new(0),
})

local splatGui = Instance.new("ScreenGui")
splatGui.Name, splatGui.IgnoreGuiInset, splatGui.ResetOnSpawn, splatGui.DisplayOrder = "BurstSplat", true, false, 6
splatGui.ScreenInsets = Enum.ScreenInsets.None
splatGui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")

-- bile that hits the lens: splats pop on, then slide down and thin out
local function screenSplats(pos: Vector3, radius: number)
	local cam = workspace.CurrentCamera
	local off = pos - cam.CFrame.Position
	local d = off.Magnitude
	if d > radius * 1.8 or cam.CFrame.LookVector:Dot(off.Unit) < -0.3 then
		return
	end
	local near = 1 - d / (radius * 1.8)
	for i = 1, math.floor(2 + 5 * near) do
		task.delay(d / 70 + i * 0.035, function()
			local img = Instance.new("ImageLabel")
			img.Image, img.BackgroundTransparency = SPLAT_TEX, 1
			img.ImageRectSize, img.ImageRectOffset = Vector2.new(256, 256), Vector2.new(768, 768)
			img.ImageColor3 = BILE:Lerp(DARK, rng:NextNumber(0, 0.45))
			img.ImageTransparency = rng:NextNumber(0.05, 0.25)
			img.SizeConstraint = Enum.SizeConstraint.RelativeYY
			img.AnchorPoint = Vector2.new(0.5, 0.5)
			img.Position = UDim2.fromScale(rng:NextNumber(0.12, 0.88), rng:NextNumber(0.12, 0.8))
			img.Rotation = rng:NextNumber(0, 360)
			img.Size = UDim2.fromScale(0, 0)
			img.Parent = splatGui
			local s = rng:NextNumber(0.25, 0.5) * (0.6 + 0.6 * near)
			TweenService:Create(img, TweenInfo.new(0.07, Enum.EasingStyle.Back), { Size = UDim2.fromScale(s, s) }):Play()
			local hold = rng:NextNumber(1.2, 2)
			TweenService:Create(img, TweenInfo.new(hold + 1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = img.Position + UDim2.fromScale(0, rng:NextNumber(0.06, 0.14)), ImageTransparency = 1,
			}):Play()
			task.delay(hold + 1.3, img.Destroy, img)
		end)
	end
end

-- chunks of it flung out for real (they bounce and roll); close up, a few come straight at your face
local function gibs(pos: Vector3, gore: boolean)
	local camPos = workspace.CurrentCamera.CFrame.Position
	local near = (camPos - pos).Magnitude < 24
	for i = 1, 12 do
		local p = Instance.new("Part")
		p.Shape = i % 3 == 0 and Enum.PartType.Ball or Enum.PartType.Block
		local s = rng:NextNumber(0.3, 0.75)
		p.Size = p.Shape == Enum.PartType.Ball and Vector3.one * s or Vector3.new(s, s * rng:NextNumber(0.5, 1.1), s * rng:NextNumber(0.6, 1.4))
		p.Color = FLESH[gore and rng:NextInteger(1, #FLESH) or rng:NextInteger(3, 4)]
		p.Material = Enum.Material.SmoothPlastic
		p.CanQuery, p.CanTouch, p.CastShadow, p.CanCollide = false, false, false, true
		p.CFrame = CFrame.new(pos + rng:NextUnitVector() * 0.6) * CFrame.Angles(rng:NextNumber(0, 6.3), rng:NextNumber(0, 6.3), 0)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(0, s * 0.3, 0), Vector3.new(0, -s * 0.3, 0)
		a0.Parent, a1.Parent = p, p
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a0, a1
		trail.Color = ColorSequence.new(BILE, DARK)
		trail.Transparency = nseq({ 0, 0.25 }, { 1, 1 })
		trail.Lifetime, trail.LightInfluence, trail.FaceCamera = 0.22, 0.8, true
		trail.Parent = p
		p.Parent = Fx.folder
		if near and i <= 4 then
			local aim = camPos + rng:NextUnitVector() * 1.4 - pos
			p.AssemblyLinearVelocity = aim.Unit * rng:NextNumber(40, 55) + Vector3.new(0, 3, 0)
		else
			local flat = rng:NextUnitVector() * Vector3.new(1, 0, 1)
			p.AssemblyLinearVelocity = (flat.Unit + Vector3.new(0, rng:NextNumber(0.4, 1.3), 0)).Unit * rng:NextNumber(20, 38)
		end
		p.AssemblyAngularVelocity = rng:NextUnitVector() * rng:NextNumber(8, 20)
		task.delay(rng:NextNumber(5, 7), function()
			TweenService:Create(p, TweenInfo.new(0.8), { Transparency = 1 }):Play()
			task.delay(0.9, p.Destroy, p)
		end)
	end
end

local function burst(pos: Vector3, radius: number)
	local gore = Settings.get("Blood")
	Fx.burst(flash, pos, Vector3.yAxis, 2)
	Fx.burst(blast, pos, Vector3.yAxis, 26)
	Fx.burst(gas, pos, Vector3.yAxis, 14)
	Fx.burst(chunks, pos, Vector3.yAxis, 40)
	if gore then
		Fx.burst(splash, pos, Vector3.yAxis, 70)
	end
	gibs(pos, gore)
	screenSplats(pos, radius)
	local holder = Instance.new("Part")
	holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch, holder.Transparency = true, false, false, false, 1
	holder.Size, holder.CFrame = Vector3.one * 0.2, CFrame.new(pos)
	holder.Parent = Fx.folder
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = HOT, radius * 3, 8, false
	light.Parent = holder
	TweenService:Create(light, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Brightness = 0 }):Play()
	task.delay(0.6, holder.Destroy, holder)
	-- bile splats on the floor around
	if gore then
		for _ = 1, 10 do
			local at = pos + Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * radius * 0.6
			local hit = workspace:Raycast(at + Vector3.new(0, 2, 0), Vector3.new(0, -12, 0))
			if hit then
				Fx.disc(hit.Position, hit.Normal, rng:NextNumber(1, 2.4), Color3.fromRGB(88, 112, 34), 20)
			end
		end
	end
	local boom = Sfx.play("BossBoom", pos)
	if boom then
		boom.PlaybackSpeed, boom.Volume = 1.35, 0.8
	end
	Sfx.play("BloaterPop", pos)
	Sfx.play("FleshHit", pos)
	local d = (workspace.CurrentCamera.CFrame.Position - pos).Magnitude
	if d < radius * 2.5 then
		local k = 1 - d / (radius * 2.5)
		FirstPerson.kick(-12 * k, (rng:NextNumber() - 0.5) * 8 * k, (rng:NextNumber() - 0.5) * 12 * k)
		task.delay(0.12, function()
			FirstPerson.kick(4 * k, (rng:NextNumber() - 0.5) * 4 * k, (rng:NextNumber() - 0.5) * 5 * k)
		end)
	end
end

Net.on("ZombieFX", function(e)
	if type(e) ~= "table" or typeof(e.pos) ~= "Vector3" then
		return
	end
	if e.kind == "Spark" then
		spark(e.pos, typeof(e.normal) == "Vector3" and e.normal or Vector3.yAxis)
	elseif e.kind == "Burst" then
		burst(e.pos, e.radius or 10)
	elseif e.kind == "Cloud" and type(e.r0) == "number" and type(e.r1) == "number" then
		ToxicCloud.spawn(e)
	end
end)

return {}
