-- Boss acid v3 (Swell: bile green, Hollow: violet). User 2026-11-26: the spit is "not a line coming out, it's a spread
-- splash", and the pool was "not the quality I expect, research first". Method (vault/models-vfx.md, liquid VFX):
--   the spit: a gush of liquid, not a rope. Dome-shaded blobs, stretched along their flight (VelocityParallel + Squash),
--     thrown on the server's exact arc (speed + gravity that land on the same spot), fanned into a cone by spread angle
--     and speed range; fine droplets fan wider, some spill off the lip and fall short, mist round the mouth
--   the hit: a crown of droplets thrown up and out, a burst of fumes, a flash; the gush keeps landing for a beat
--   the pool: an erosion flipbook (spreads in from the impact keeping its lobed edge, dries out the same way) with
--     baked wet shading + meniscus rim, a brighter inner pool, a looping caustic shine so the surface moves, a dark
--     wet stain under it that lingers, bubbles that pop, rising fumes, a light inside; snapped to the ground
--     (raycast); stray drops make small pools round it
--   on you (Melting attr, server time): a sizzling tinted edge on the screen with runs dripping down, pulsing
-- v4 (user 2026-12-14: "wayyyy too little vfx/wow factor ... use our multi layered textures/effects"): a full timeline
--   anticipation (Acid.charge, 0 -> Release): the throat lights up from inside and swells (light + a glowing bile core
--     at the mouth growing with k = w^1.6), bile drools off the jaw faster and faster, sour mist is DRAWN IN to the mouth,
--     a rising gurgle; the build ends in a gag
--   launch: a flare at the mouth, a recoil spray of droplets, a retch, the camera kicked if you are close
--   flight: ONE body (user: the old fan of blobs read as separate pieces side-on): nested spheres (lit core / bile
--     body / rim-lit skin) stretched along the arc and wobbling, a feathered three-layer tail, real drops breaking off
--   impact: a bigger crown, a burn ring racing out over the floor, an upright splash sheet, a fume column, a flash,
--     a sizzle; the camera kicked + tinted if it lands on you
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Fx = require(script.Parent.Parent.FX.Fx)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Kit = require(script.Parent.Kit)

local Acid = {}

local SMOKE_TEX = "rbxassetid://13013256540" -- Grid4x4 smoke flipbook
-- tools/fx/acid_tex2.py (greyscale, tinted here)
local BLOB_TEX = "rbxassetid://121478558843828" -- 2x2 dome-shaded blobs
local MIST_TEX = "rbxassetid://83635367076619"
local BUBBLE_TEX = "rbxassetid://137365852993189"
local POOLS = { -- 4x4 sheets: body = erosion frames 0 (a small core) .. 15 (spread), shine = a 16-frame loop
	{ body = "rbxassetid://139365179517950", shine = "rbxassetid://84906967882879" },
	{ body = "rbxassetid://102655309690027", shine = "rbxassetid://73283352013126" },
}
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

local function with(base, extra)
	local out = table.clone(base)
	for k, v in extra do
		out[k] = v
	end
	return out
end

local function emitters(t)
	local blob = {
		Texture = BLOB_TEX, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop,
		FlipbookFramerate = NumberRange.new(0), FlipbookStartRandom = true, -- each blob keeps one of the four shapes
		Orientation = Enum.ParticleOrientation.VelocityParallel, Color = ColorSequence.new(t.hot, t.mid),
		LightEmission = 0.3, LightInfluence = 0.6, Brightness = 1.4,
	}
	return {
		-- the gush: fat blobs, stretched along the flight, a little wobble in size (squash and stretch)
		gob = Fx.emitter(with(blob, {
			Size = seq({ 0, 0.9 }, { 0.12, 1.9 }, { 0.5, 1.5 }, { 1, 1.6 }), Squash = seq({ 0, -0.3 }, { 0.15, 1 }, { 0.6, 0.5 }, { 1, 0.8 }),
			Transparency = seq({ 0, 0 }, { 0.95, 0 }, { 1, 1 }), Rotation = NumberRange.new(-12, 12),
		})),
		-- droplets: many, small, fanned wider
		drop = Fx.emitter(with(blob, {
			Size = seq({ 0, 0.45 }, { 1, 0.28 }), Squash = seq({ 0, 0.6 }, { 1, 1.3 }), Transparency = seq({ 0, 0 }, { 0.9, 0.05 }, { 1, 1 }),
		})),
		mist = Fx.emitter({
			Texture = MIST_TEX, Color = ColorSequence.new(t.hot, t.mid), LightEmission = 0.4, LightInfluence = 0.5,
			Size = seq({ 0, 1.2 }, { 1, 4.5 }), Transparency = seq({ 0, 0.3 }, { 1, 1 }), Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-60, 60), Lifetime = NumberRange.new(0.3, 0.55), Drag = 4,
		}),
		-- the crown: droplets thrown up and out of the hit
		crown = Fx.emitter(with(blob, {
			Size = seq({ 0, 0.6 }, { 1, 0.2 }), Squash = seq({ 0, 1.4 }, { 1, 0.3 }), Transparency = seq({ 0, 0 }, { 0.8, 0.05 }, { 1, 1 }),
			Lifetime = NumberRange.new(0.35, 0.7), Speed = NumberRange.new(8, 19), SpreadAngle = Vector2.new(60, 60),
			Acceleration = Vector3.new(0, -70, 0),
		})),
		steam = Fx.emitter({
			Texture = SMOKE_TEX, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			Color = ColorSequence.new(t.mid, t.dark), LightEmission = 0.25, LightInfluence = 0.5,
			Size = seq({ 0, 0.6 }, { 1, 2.6 }), Transparency = seq({ 0, 0.65 }, { 1, 1 }), Rotation = NumberRange.new(0, 360),
			Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(0.5, 1.5), Acceleration = Vector3.new(0, 3, 0), Rate = 10,
		}),
		puff = Fx.emitter({
			Texture = SMOKE_TEX, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			Color = ColorSequence.new(t.mid, t.dark), LightEmission = 0.3, LightInfluence = 0.4,
			Size = seq({ 0, 1.5 }, { 1, 5 }), Transparency = seq({ 0, 0.45 }, { 1, 1 }), Rotation = NumberRange.new(0, 360),
			Lifetime = NumberRange.new(0.8, 1.3), Speed = NumberRange.new(3, 7), SpreadAngle = Vector2.new(80, 80), Drag = 2,
		}),
		-- bubbles swell on the surface and pop
		bubble = Fx.emitter({
			Texture = BUBBLE_TEX, Color = ColorSequence.new(t.hot), LightEmission = 0.5, LightInfluence = 0.4,
			Size = seq({ 0, 0.04 }, { 0.8, 0.32 }, { 0.93, 0.4 }, { 1, 0.04 }), Transparency = seq({ 0, 0.3 }, { 0.9, 0.05 }, { 1, 1 }),
			Lifetime = NumberRange.new(0.5, 1.3), Speed = NumberRange.new(0, 0.2), Rate = 12,
			Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		}),
		-- the glowing glob of bile (charge core at the mouth, the head of the gush in flight): locked to its host
		core = Fx.emitter({
			Texture = Kit.TEX.flare, Color = ColorSequence.new(t.hot), LightEmission = 1, LightInfluence = 0,
			Size = seq({ 0, 1 }, { 1, 1 }), Transparency = seq({ 0, 0.15 }, { 1, 1 }), Lifetime = NumberRange.new(0.12, 0.16),
			Rate = 40, LockedToPart = true, Speed = NumberRange.new(0), ZOffset = 0.4,
		}),
		glow = Fx.emitter({
			Texture = MIST_TEX, Color = ColorSequence.new(t.mid), LightEmission = 0.8, LightInfluence = 0,
			Size = seq({ 0, 1 }, { 1, 1 }), Transparency = seq({ 0, 0.55 }, { 1, 1 }), Lifetime = NumberRange.new(0.18, 0.26),
			Rate = 30, LockedToPart = true, Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360),
		}),
		-- sour air drawn in to the mouth while he winds up (Sphere, Inward)
		draw = Fx.emitter({
			Texture = MIST_TEX, Color = ColorSequence.new(t.mid, t.dark), LightEmission = 0.3, LightInfluence = 0.5,
			Size = seq({ 0, 3.2 }, { 1, 0.6 }), Transparency = seq({ 0, 1 }, { 0.35, 0.5 }, { 1, 1 }), Lifetime = NumberRange.new(0.45, 0.6),
			Speed = NumberRange.new(7, 10), Shape = Enum.ParticleEmitterShape.Sphere, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90),
		}),
		-- bile drooling off the jaw (faster as he winds up) / shedding off the glob in flight
		drool = Fx.emitter(with(blob, {
			Size = seq({ 0, 0.32 }, { 1, 0.16 }), Squash = seq({ 0, 1.2 }, { 1, 0.6 }), Transparency = seq({ 0, 0 }, { 0.9, 0.1 }, { 1, 1 }),
			Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(0.5, 2), SpreadAngle = Vector2.new(25, 25),
			Acceleration = Vector3.new(0, -45, 0), EmissionDirection = Enum.NormalId.Bottom,
		})),
		-- the fume column off the hit
		column = Fx.emitter({
			Texture = SMOKE_TEX, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
			Color = ColorSequence.new(t.mid, t.dark), LightEmission = 0.35, LightInfluence = 0.4,
			Size = seq({ 0, 2 }, { 1, 7 }), Transparency = seq({ 0, 0.4 }, { 0.6, 0.7 }, { 1, 1 }), Rotation = NumberRange.new(0, 360),
			RotSpeed = NumberRange.new(-20, 20), Lifetime = NumberRange.new(1.2, 2), Speed = NumberRange.new(6, 12),
			SpreadAngle = Vector2.new(14, 14), Drag = 1.5, Acceleration = Vector3.new(0, 2, 0),
		}),
	}
end
local SETS = { Bile = emitters(TINT.Bile), Void = emitters(TINT.Void) }

local function part(name, size, cf)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Transparency = name, size, cf, 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = Fx.folder
	return p
end

-- a camera-facing ribbon between two attachments `width` apart (feathered band texture): one layer of the glob's tail
local function ribbon(host: BasePart, width: number, life: number, color: Color3, alpha: number, emission: number)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, width / 2, 0), Vector3.new(0, -width / 2, 0)
	a0.Parent, a1.Parent = host, host
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1 = a0, a1
	t.FaceCamera = true
	t.Texture, t.TextureMode = Kit.TEX.band, Enum.TextureMode.Stretch
	t.Lifetime, t.MinLength = life, 0.05
	t.LightEmission, t.LightInfluence = emission, 1 - emission
	t.Color = ColorSequence.new(color)
	t.Transparency = seq({ 0, 1 - alpha }, { 0.4, 1 - alpha * 0.6 }, { 1, 1 })
	t.WidthScale = seq({ 0, 1 }, { 1, 0.3 })
	t.Parent = host
	return t
end

local function light(parent, color, range, brightness)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, brightness, false
	l.Parent = parent
	return l
end

-- the floor under a point (not zombies, players or effects): position + normal
local function ground(p: Vector3): (Vector3?, Vector3?)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = true
	local skip = { Fx.folder }
	local zs = workspace:FindFirstChild("Zombies")
	if zs then
		table.insert(skip, zs)
	end
	for _, pl in Players:GetPlayers() do
		if pl.Character then
			table.insert(skip, pl.Character)
		end
	end
	params.FilterDescendantsInstances = skip
	local hit = workspace:Raycast(p + Vector3.new(0, 2.5, 0), Vector3.new(0, -8, 0), params)
	if hit then
		return hit.Position, hit.Normal
	end
	return nil, nil
end

-- the wind-up, 0 -> release (Brutes watches the Swell's own Spit start: the server tells clients only at the release).
-- k = w^1.6 builds to the gag: the throat lit from inside, a glowing bile core swelling at the mouth, drool speeding up,
-- sour air drawn in, a rising gurgle; a quick gag at the end.
function Acid.charge(model: Model, at: number, release: number, color: string?)
	local head = model:FindFirstChild("Head")
	if not head or not Kit.near(head.Position, 110) then
		return
	end
	local key = TINT[color or ""] and color or "Bile"
	local t, set = TINT[key], SETS[key]
	local scale = model:GetScale()
	local mouth = Instance.new("Attachment")
	mouth.Name = "AcidCharge"
	mouth.Position = Vector3.new(0, -head.Size.Y * 0.28, -head.Size.Z * 0.52)
	mouth.Parent = head
	local core, glow, draw, drool = set.core:Clone(), set.glow:Clone(), set.draw:Clone(), set.drool:Clone()
	for _, e in { core, glow, draw, drool } do
		e.Enabled = true
		e.Parent = mouth
	end
	draw.Rate, drool.Rate = 0, 0
	local lamp = light(head, t.mid, 6, 0)
	local gurgle = Kit.sound("SwellGurgle", head, 90, 10, 1.25)
	local gagged = false
	Kit.timeline(release + 0.15, function(_, _, _)
		local w = math.clamp((workspace:GetServerTimeNow() - at) / release, 0, 1)
		if model:GetAttribute("AnimAt") ~= at or model:GetAttribute("DeadAt") then
			w = 1
		end
		local k = w ^ 1.6
		local r = (0.35 + 1.5 * k) * scale
		core.Size = seq({ 0, r }, { 1, r * 0.8 })
		glow.Size = seq({ 0, r * 2.4 }, { 1, r * 2.8 })
		core.Transparency = seq({ 0, 0.5 - 0.4 * k }, { 1, 1 })
		draw.Rate = 6 + 34 * k
		drool.Rate = 4 + 50 * k
		lamp.Brightness = 0.3 + 2.2 * k
		lamp.Range = (6 + 8 * k) * math.min(scale, 1.4)
		if not gagged and w >= 0.82 then
			gagged = true
			Kit.sound("BloaterPop", head, 80, 8, 0.55, 0.6)
		end
	end, function()
		for _, e in { core, glow, draw, drool } do
			e.Enabled = false
		end
		if gurgle then
			gurgle:Stop()
		end
		TweenService:Create(lamp, TweenInfo.new(0.25), { Brightness = 0 }):Play()
		task.delay(1, function()
			mouth:Destroy()
			lamp:Destroy()
		end)
	end)
end

-- one sphere of the glob (a block + a Sphere SpecialMesh, so it stretches along its flight)
local function ball(name: string, color: Color3, material: Enum.Material, transparency: number)
	local p = part(name, Vector3.one, CFrame.new())
	p.Color, p.Material, p.Transparency = color, material, transparency
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p, m
end

function Acid.spit(e)
	local key = TINT[e.color] and e.color or "Bile"
	local t, set = TINT[key], SETS[key]
	local from, to, T, lob = e.from, e.to, math.max(e.time or 0.6, 0.15), e.lob or 4
	-- The server's arc (Zombie/Boss) is from:Lerp(to, a) + up * 4*lob*a*(1-a) with a = time/T: a throw under gravity
	-- g = 8*lob/T^2 at launch velocity v0 = (to - from)/T + up * 4*lob/T.
	local g = 8 * lob / (T * T)
	local v0 = (to - from) / T + Vector3.new(0, 4 * lob / T, 0)
	local speed = v0.Magnitude
	local mouth = part("AcidMouth", Vector3.one * 0.2, CFrame.lookAt(from, from + v0))
	-- (user 2026-12-14: "the pieces of vfx dont layer well and look off on rotation side like they arent a body of spit
	-- instead individual ... have some parts coming off the spit as it flies") the spit is ONE body: a glob of three
	-- nested spheres (a lit core seen through a translucent bile body inside a rim-lit skin) stretched along its flight
	-- and wobbling, so it reads round from every side; a feathered tail behind it; real drops break off it and fall.
	-- At the mouth: only a short spill off the lip and the mist (no fan of separate blobs).
	local spill = set.drop:Clone()
	spill.EmissionDirection = Enum.NormalId.Front
	spill.SpreadAngle = Vector2.new(22, 22)
	spill.Speed = NumberRange.new(speed * 0.2, speed * 0.4)
	spill.Acceleration = Vector3.new(0, -g, 0)
	spill.Lifetime = NumberRange.new(0.3, 0.55)
	spill.Rate = 50
	spill.Enabled = true
	spill.Parent = mouth
	task.delay(math.min(0.2, T * 0.4), function()
		spill.Enabled = false
	end)
	local mist = set.mist:Clone()
	mist.EmissionDirection = Enum.NormalId.Front
	mist.Speed = NumberRange.new(speed * 0.12, speed * 0.25)
	mist.SpreadAngle = Vector2.new(25, 25)
	mist.Parent = mouth
	mist:Emit(18)
	light(mouth, t.mid, 8, 0.9)
	-- launch: a flare at the mouth, the retch; the camera kicked when it's close
	Kit.flash(from, t.mid, 2.6, 16, 0.3)
	local flare = set.core:Clone()
	flare.LockedToPart, flare.Lifetime = false, NumberRange.new(0.16, 0.22)
	flare.Size = seq({ 0, 2.6 }, { 1, 4.2 })
	flare.Parent = mouth
	flare:Emit(3)
	Kit.sound("SwellGurgle", from, 100, 10, 1.6, 0.9)
	local kick = Kit.felt(from, 30)
	if kick > 0 then
		FirstPerson.kick(-1.2 * kick, 0, 0.6 * kick)
	end
	-- the glob: core (Neon, hot) inside the body (bile, translucent) inside the skin (ForceField: bright at the rim)
	local R = 1.7
	local skin, skinM = ball("AcidSkin", t.hot, Enum.Material.ForceField, 0)
	local body, bodyM = ball("AcidBody", t.mid, Enum.Material.SmoothPlastic, 0.32)
	local core, coreM = ball("AcidCore", t.hot, Enum.Material.Neon, 0.2)
	local lead = part("AcidLead", Vector3.one * 0.2, CFrame.new(from))
	local glow = light(lead, t.mid, 12, 1.6)
	local halo, gdrip, fumes = set.glow:Clone(), set.drool:Clone(), set.steam:Clone()
	halo.Size = seq({ 0, R * 2.2 }, { 1, R * 2.6 })
	halo.Transparency = seq({ 0, 0.72 }, { 1, 1 })
	gdrip.Rate, gdrip.EmissionDirection = 45, Enum.NormalId.Bottom
	fumes.Rate, fumes.Speed, fumes.Size = 26, NumberRange.new(0.2, 1), seq({ 0, 0.8 }, { 1, 2.6 })
	for _, x in { halo, gdrip, fumes } do
		x.Enabled = true
		x.Parent = lead
	end
	-- the tail: the glob's own width, fading back along its path
	ribbon(lead, R * 0.45, 0.1, t.hot, 0.85, 0.9)
	ribbon(lead, R * 0.95, 0.2, t.mid, 0.55, 0.5)
	ribbon(lead, R * 1.5, 0.34, t.dark, 0.35, 0.1)
	-- drops breaking off it: small spheres thrown off the side on their own gravity, stretched along their fall
	local drops = {}
	local lastShed = 0
	local function shed(at: Vector3, vel: Vector3)
		local side = vel:Cross(Vector3.yAxis)
		side = side.Magnitude > 0.01 and side.Unit or Vector3.xAxis
		local r = 0.22 + math.random() * 0.3
		local d, m = ball("AcidDrop", math.random() < 0.4 and t.hot or t.mid, Enum.Material.SmoothPlastic, 0.1)
		local v = vel * (0.35 + math.random() * 0.25) + side * (math.random() * 2 - 1) * 7 + Vector3.new(0, 2 + math.random() * 4, 0)
		table.insert(drops, { p = d, m = m, pos = at + side * (math.random() * 2 - 1) * R * 0.3, v = v, r = r, age = 0, life = 0.5 + math.random() * 0.35 })
	end
	local start = os.clock()
	local last = start
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local dt = math.min(now - last, 0.05)
		last = now
		local a = math.min((now - start) / T, 1)
		local pos = from:Lerp(to, a) + Vector3.new(0, 4 * lob * a * (1 - a), 0)
		local vel = (to - from) / T + Vector3.new(0, 4 * lob * (1 - 2 * a) / T, 0)
		local look = vel.Magnitude > 0.1 and vel.Unit or Vector3.zAxis
		-- swells out of the mouth over the first 12%, stretched along the flight, wobbling (a liquid, not a ball)
		local grow = math.clamp(a / 0.12, 0.35, 1)
		local wob = math.sin(now * 26)
		local along = R * grow * (1.45 + 0.12 * wob)
		local across = R * grow * (0.95 - 0.07 * wob)
		local cf = CFrame.lookAt(pos, pos + look)
		skin.CFrame, body.CFrame = cf, cf
		core.CFrame = cf * CFrame.new(0, 0, along * 0.08) -- (the dense core rides a touch toward the front)
		skinM.Scale = Vector3.new(across * 1.12, across * 1.12, along * 1.1)
		bodyM.Scale = Vector3.new(across, across, along)
		coreM.Scale = Vector3.new(across * 0.5, across * 0.5, along * 0.55)
		lead.CFrame = cf
		if a < 0.97 and now - lastShed > 0.045 then
			lastShed = now
			shed(pos - look * along * 0.35, vel)
		end
		for i = #drops, 1, -1 do
			local d = drops[i]
			d.age += dt
			d.v += Vector3.new(0, -70 * dt, 0)
			d.pos += d.v * dt
			local k = 1 - d.age / d.life
			if k <= 0 then
				d.p:Destroy()
				table.remove(drops, i)
			else
				local dir = d.v.Magnitude > 0.1 and d.v.Unit or Vector3.yAxis
				d.p.CFrame = CFrame.lookAt(d.pos, d.pos + dir)
				local r = d.r * (0.4 + 0.6 * k)
				d.m.Scale = Vector3.new(r, r, r * (1 + math.min(d.v.Magnitude / 25, 1.4)))
				d.p.Transparency = 0.1 + 0.6 * (1 - k) ^ 2
			end
		end
		if a >= 1 then
			for _, x in { skin, body, core } do
				x.Transparency = 1
			end
			for _, x in { halo, gdrip, fumes } do
				x.Enabled = false
			end
			glow.Enabled = false
			if #drops == 0 then
				conn:Disconnect()
				for _, x in { skin, body, core } do
					x:Destroy()
				end
				task.delay(1.2, lead.Destroy, lead) -- (the tail and the shed drips finish first)
			end
		end
	end)
	task.delay(T * 1.1 + 0.3, mouth.Destroy, mouth)
	task.delay(T, function()
		Acid.splash(to, key, e.radius or 6, e.puddle or 5, 0.2)
	end)
	local s = Sfx.play("GasHiss", from)
	if s then
		s.PlaybackSpeed = 1.4
	end
end

-- the pools ---------------------------------------------------------------------------------------------------------------
local FRAME = 256
local GROW, DRY = 0.32, 1.3 -- erosion in / out seconds
local live = {}

local function cell(img: ImageLabel, k: number)
	k = math.clamp(math.floor(k + 0.5), 0, 15)
	img.ImageRectOffset = Vector2.new((k % 4) * FRAME, (k // 4) * FRAME)
end

local function surface(at, normal, size, lift, influence, brightness, spin)
	local p = part("AcidPool", Vector3.new(size, 0.05, size), Fx.facing(at + normal * lift, normal) * spin)
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.LightInfluence, gui.Brightness = Enum.NormalId.Top, influence, brightness
	gui.SizingMode, gui.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 24
	gui.Parent = p
	return p, gui
end

local function image(gui, tex, color, transparency, z, scale)
	local img = Instance.new("ImageLabel")
	img.Image, img.ImageColor3, img.ImageTransparency, img.BackgroundTransparency = tex, color, transparency, 1
	img.ImageRectSize = Vector2.new(FRAME, FRAME)
	img.AnchorPoint, img.Position, img.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(scale, scale)
	img.ZIndex = z
	img.Parent = gui
	return img
end

-- one pool on the floor. small: a stray drop's pool (no shine, no core)
local function pool(at: Vector3, normal: Vector3, size: number, t, life: number, small: boolean?)
	local v = POOLS[math.random(#POOLS)]
	local spin = CFrame.Angles(0, math.random() * math.pi * 2, 0)
	local low, lowGui = surface(at, normal, size * 1.2, 0.02, 0.85, 1, spin)
	local p = { parts = { low }, born = os.clock(), life = math.max(life - DRY * 0.5, GROW) } -- half dried when the burn stops
	-- the burnt wet ground under it: the spread shape, dark, a bit bigger; it stays a moment after the acid dries
	p.stain = image(lowGui, v.body, Color3.fromRGB(12, 14, 9), 1, 1, 1)
	cell(p.stain, 15)
	p.body = image(lowGui, v.body, t.mid, 0, 2, 1 / 1.2)
	if not small then
		local high, highGui = surface(at, normal, size, 0.045, 0.3, 1.15, spin)
		table.insert(p.parts, high)
		-- a brighter pool inside it: the same shape a few frames behind, so it reads deep in the middle
		p.core = image(highGui, v.body, t.hot, 0.45, 1, 0.82)
		p.shine = image(highGui, v.shine, Color3.new(1, 1, 1):Lerp(t.hot, 0.5), 0.62, 2, 1)
		p.phase = math.random(0, 15)
	end
	table.insert(live, p)
	return p
end

RunService.RenderStepped:Connect(function()
	local now = os.clock()
	for i = #live, 1, -1 do
		local p = live[i]
		local age = now - p.born
		local grow = math.clamp(age / GROW, 0, 1)
		local dry = math.clamp((age - p.life) / DRY, 0, 1)
		local k = 15 * (1 - (1 - grow) ^ 2) * (1 - dry) -- spreads fast, settles; dries out back down the frames
		cell(p.body, k)
		p.body.ImageTransparency = dry > 0.92 and 1 or 0
		p.stain.ImageTransparency = 1 - 0.4 * grow * (1 - math.clamp((age - p.life - DRY) / 2, 0, 1))
		if p.core then
			cell(p.core, k - 5)
			p.core.ImageTransparency = k < 5.5 and 1 or 0.45 + 0.08 * math.sin(now * 3 + p.phase)
			cell(p.shine, (math.floor(now * 11) + p.phase) % 16)
			p.shine.ImageTransparency = 0.62 + 0.38 * math.clamp(dry * 3, 0, 1) + 0.6 * (1 - grow)
		end
		if age > p.life + DRY + 2 then
			for _, part in p.parts do
				part:Destroy()
			end
			table.remove(live, i)
		end
	end
end)

function Acid.splash(at: Vector3, key: string, radius: number, life: number, pour: number?)
	local t, set = TINT[key], SETS[key]
	local floor, normal = ground(at)
	at, normal = floor or at, normal or Vector3.yAxis
	-- the hit: a crown of droplets, fumes, a flash; the rest of the gush keeps landing for `pour` seconds
	local host = part("AcidHit", Vector3.one * 0.2, Fx.facing(at + normal * 0.3, normal))
	local crown, puff, mist = set.crown:Clone(), set.puff:Clone(), set.mist:Clone()
	crown.Parent, puff.Parent, mist.Parent = host, host, host
	mist.Speed, mist.SpreadAngle = NumberRange.new(6, 12), Vector2.new(75, 75)
	crown:Emit(56)
	puff:Emit(14)
	mist:Emit(12)
	for i = 1, 3 do
		task.delay((pour or 0.2) * i / 3, function()
			crown:Emit(16)
		end)
	end
	-- a fume column punched up out of it, a burn ring racing over the floor, an upright splash sheet
	local column = set.column:Clone()
	column.Parent = host
	column:Emit(7)
	Kit.floorRing(at, 0.6, radius * 1.5, 0.55, t.mid, 0.8, 1.6)
	Kit.floorRing(at, 0.3, radius * 0.9, 0.35, t.hot, 0.6, 2.2)
	Kit.airRing(at + normal * 1.2, 0.5, radius * 0.9, 0.3, t.hot, 0.35)
	local flash = light(host, t.mid, 18, 2.8)
	TweenService:Create(flash, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0 }):Play()
	Sfx.play("BloaterPop", at)
	local splat = Sfx.play("FleshHit", at)
	if splat then
		splat.PlaybackSpeed = 0.7
	end
	Kit.sound("GasHiss", at, 90, 10, 0.75, 0.8)
	-- landing on / next to you: the camera kicked and the view soured for a moment
	local near = Kit.felt(at, radius * 3)
	if near > 0 then
		FirstPerson.kick(-2.2 * near, 0, 1.2 * near)
		if near > 0.45 then
			Kit.grade(0.5, t.hot, 0.1, -0.2, 4)
		end
	end
	task.delay(2.5, host.Destroy, host)

	-- the pool: its body (no runs) is ~0.3 of the canvas across from the middle, so 3 x radius covers the burn radius
	local size = radius * 3
	pool(at, normal, size, t, life)
	-- stray drops of the fan land round it
	for _ = 1, math.random(4, 6) do
		local a, d = math.random() * math.pi * 2, size * (0.32 + math.random() * 0.22)
		local spot = at + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
		local f, n = ground(spot)
		if f then
			task.delay(0.05 + math.random() * 0.3, pool, f, n, size * (0.14 + math.random() * 0.14), t, life * 0.7, true)
		end
	end
	-- bubbling, steaming, lit from inside
	local fx = part("AcidFumes", Vector3.new(radius * 1.4, 0.1, radius * 1.4), Fx.facing(at + normal * 0.1, normal))
	local bubbles, fumes = set.bubble:Clone(), set.steam:Clone()
	bubbles.Parent, fumes.Parent = fx, fx
	bubbles.Enabled, fumes.Enabled = true, true
	local glow = light(fx, t.mid, radius * 1.3, 0.45)
	local hiss = Sfx.loop("NeonBuzz", fx)
	if hiss then
		hiss.PlaybackSpeed, hiss.Volume = 0.5, 0.35
	end
	task.delay(life, function()
		bubbles.Enabled, fumes.Enabled = false, false
		TweenService:Create(glow, TweenInfo.new(DRY), { Brightness = 0 }):Play()
		task.delay(DRY + 1.5, fx.Destroy, fx)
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
