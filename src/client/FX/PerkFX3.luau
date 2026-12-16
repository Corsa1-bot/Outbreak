-- Vault Cell tier III perk effects (user 2026-12-09: "implement tier III going by same rules we did for tier2 making sure
-- it looks good"). Server side: Services/ElementPerks3 fires ZombieFX { kind = ... }. Built on FX/PerkFX's kit (same
-- helpers, templates, the one ZombieFX dispatch), one step up from tier II: bigger, with a build-up beat before the hit
-- where it fits. Tier I (FX/ElementFX, World/ElementStatus) and the gun's tier II look keep running underneath.
-- Lights follow lessons/vfx "burst lights": peak <= 3.2, range <= 18.
--   Zero (Absolute Zero): the cold sucks IN (a frost ring closing on the body), then bursts out: frost disc, shock ring,
--     ice chunks, a frost beam into each zombie it freezes + ice spikes round their feet, deep blue light.
--   Lance (Cryo Lance): an ice spear flies from our muzzle down the line with a frost trail, bursts through every zombie,
--     leaves a row of ice spikes on the floor behind it and shatters on the wall. Build-up: the gun frosts over on the
--     shot before a lance (attr Lance_<gun>).
--   Permafrost: an ice sheet on the floor for its life: frost disc, a pale glaze, crystals round the rim, cold mist.
--   Storm (Thunderstorm): a glowing ring gathers on the floor + crackle (the Delay), then a fat bolt from the sky, a second
--     one on its heels, shock ring, sparks, scorch, ground arcs.
--   Tesla: the stunned body crawls with arcs while it's stunned + a flash on the hit.
--   Dynamo: a spark flies from the arc kill into the shooter's gun.
--   Inferno: a fireball: white-hot core, fire blooming out, a fire disc + shock ring rolling over the floor, embers,
--     charred chunks, a smoke column, scorch.
--   Cinder: a white-hot flare off the head; the body burns at full heat (ElementStatus Heat 1).
--   Phoenix: a pillar of fire up out of the downed player and a ring of flame racing out over the floor.
--   Stagger (Juggernaut): a hot metal flare + dust puff + sparks at the hit.
--   Shrapnel: the body bursts in hot fragments: streaks into each zombie it hits, chips, flung sparks.
--   Titan: a heavy white-hot impact on a boss / armour: big flare, sparks, chips.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local KnifeSlot = require(ReplicatedStorage.Shared.Modules.KnifeSlot)
local Gunsmith = require(ReplicatedStorage.Shared.Modules.Gunsmith)
local Fx = require(script.Parent.Fx)
local Quality = require(script.Parent.Quality)
local Lightning = require(script.Parent.Lightning)
local ElementFX = require(script.Parent.ElementFX)
local K = require(script.Parent.PerkFX).kit

local PerkFX3 = {}
local player = Players.LocalPlayer
local fx, anim, part, floorAt, floorImage, shockRing, fit = K.fx, K.anim, K.part, K.floorAt, K.floorImage, K.shockRing, K.fit
local flash, chunks, iceChunk, spike, sound, near, keys = K.flash, K.chunks, K.iceChunk, K.spike, K.sound, K.near, K.keys
local B, TEX, PUDDLE, rng = K.B, K.TEX, K.PUDDLE, K.rng
local C = K.C
local WHITE, ICE, ICE_BODY, ELEC, ELEC_BODY = C.WHITE, C.ICE, C.ICE_BODY, C.ELEC, C.ELEC_BODY
local FIRE, FIRE_HOT, FIRE_DEEP, METAL_HOT = C.FIRE, C.FIRE_HOT, C.FIRE_DEEP, C.METAL_HOT
local ANY = NumberRange.new(0, 360)
local GRID4, ONESHOT = Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.OneShot

----------------------------------------------------------------------------------------------------------------------
-- templates (built once; Fx.burst pools them)
local T3 = {
	-- a big soft flare (sized per burst by the template; one each)
	zeroFlare = Fx.emitter({ Texture = TEX.flare, LightEmission = 1, LightInfluence = 0, Brightness = 2.6,
		Color = ColorSequence.new(ICE:Lerp(WHITE, 0.6)), Size = keys(0, 4, 0.25, 14, 1, 3), Transparency = keys(0, 0, 1, 1),
		Lifetime = NumberRange.new(0.3, 0.3), Speed = NumberRange.new(0, 0), Rotation = ANY, ZOffset = 1 }),
	-- frost pulled IN towards the body (emitted on a ring, flying at the centre)
	suck = Fx.emitter({ Texture = TEX.glow, LightEmission = 1, LightInfluence = 0, Brightness = 2.4, Color = ColorSequence.new(WHITE, ICE),
		Size = keys(0, 0.25, 1, 0.05), Squash = NumberSequence.new(2), Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(90, 90),
		Lifetime = NumberRange.new(0.16, 0.2), Speed = NumberRange.new(30, 40), SpreadAngle = Vector2.new(6, 6) }),
	stormFlare = Fx.emitter({ Texture = TEX.flare, LightEmission = 1, LightInfluence = 0, Brightness = 3,
		Color = ColorSequence.new(ELEC:Lerp(WHITE, 0.55)), Size = keys(0, 6, 0.2, 18, 1, 3), Transparency = keys(0, 0, 1, 1),
		Lifetime = NumberRange.new(0.25, 0.25), Speed = NumberRange.new(0, 0), Rotation = ANY, ZOffset = 1 }),
	cloud = Fx.emitter({ Texture = TEX.wisps, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightInfluence = 1,
		Color = ColorSequence.new(Color3.fromRGB(70, 66, 92)), Size = keys(0, 4, 1, 10), Transparency = keys(0, 1, 0.3, 0.45, 1, 1),
		Lifetime = NumberRange.new(1.2, 1.8), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(180, 20), Drag = 1,
		Rotation = ANY, RotSpeed = NumberRange.new(-20, 20) }),
	fireCore = Fx.emitter({ Texture = TEX.flare, LightEmission = 1, LightInfluence = 0, Brightness = 2.6,
		Color = ColorSequence.new(FIRE_HOT), Size = keys(0, 5, 0.2, 13, 1, 4), Transparency = keys(0, 0, 0.6, 0.3, 1, 1),
		Lifetime = NumberRange.new(0.32, 0.32), Speed = NumberRange.new(0, 0), Rotation = ANY, ZOffset = 1 }),
	fireBall = Fx.emitter({ Texture = TEX.firePuff, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 1, LightInfluence = 0,
		Brightness = 2.4, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, FIRE_HOT), ColorSequenceKeypoint.new(0.12, FIRE),
			ColorSequenceKeypoint.new(1, FIRE_DEEP) }), Size = keys(0, 2.5, 1, 6), Transparency = keys(0, 0, 0.7, 0.35, 1, 1),
		Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(14, 26), SpreadAngle = Vector2.new(180, 180), Drag = 5,
		Acceleration = Vector3.new(0, 6, 0), Rotation = ANY, RotSpeed = NumberRange.new(-80, 80), ZOffset = 0.5 }),
	smokeColumn = Fx.emitter({ Texture = TEX.darkSmoke, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightInfluence = 1,
		Color = ColorSequence.new(Color3.fromRGB(70, 56, 48), Color3.fromRGB(36, 34, 34)), Size = keys(0, 3, 1, 8),
		Transparency = keys(0, 1, 0.15, 0.55, 1, 1), Lifetime = NumberRange.new(1.6, 2.4), Speed = NumberRange.new(5, 9),
		SpreadAngle = Vector2.new(18, 18), Drag = 0.8, Acceleration = Vector3.new(0, 3, 0), Rotation = ANY, RotSpeed = NumberRange.new(-20, 20) }),
	pillar = Fx.emitter({ Texture = TEX.flame, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0.9, LightInfluence = 0,
		Brightness = 2.2, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, FIRE_HOT), ColorSequenceKeypoint.new(0.4, FIRE),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(70, 40, 30)) }), Size = keys(0, 3, 0.5, 5, 1, 2),
		Transparency = keys(0, 0.3, 0.15, 0, 0.7, 0.4, 1, 1), Lifetime = NumberRange.new(0.6, 0.9), Speed = NumberRange.new(22, 34),
		SpreadAngle = Vector2.new(7, 7), Drag = 1.5, Rotation = NumberRange.new(-20, 20), RotSpeed = NumberRange.new(-40, 40), ZOffset = 0.5 }),
	hotSparks = Fx.emitter({ Texture = TEX.spark, LightEmission = 1, LightInfluence = 0, Brightness = 3,
		Color = ColorSequence.new(METAL_HOT, Color3.fromRGB(255, 150, 60)), Size = keys(0, 0.3, 1, 0),
		Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(90, 90), Lifetime = NumberRange.new(0.25, 0.6), Speed = NumberRange.new(20, 45),
		SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -50, 0), Drag = 1.5 }),
	bigMetal = Fx.emitter({ Texture = TEX.flare, LightEmission = 1, LightInfluence = 0, Brightness = 2.8,
		Color = ColorSequence.new(METAL_HOT), Size = keys(0, 5, 0.3, 7, 1, 0.5), Transparency = keys(0, 0, 1, 1),
		Lifetime = NumberRange.new(0.14, 0.18), Speed = NumberRange.new(0, 0), Rotation = ANY, ZOffset = 1 }),
	-- (LightInfluence 1 grey vanished at night in fog: a little emission, review 2026-12-09)
	dustRing = Fx.emitter({ Texture = TEX.wisps, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightInfluence = 0.5, LightEmission = 0.3,
		Color = ColorSequence.new(Color3.fromRGB(190, 180, 166)), Size = keys(0, 1.2, 1, 3.5), Transparency = keys(0, 0.2, 1, 1),
		Lifetime = NumberRange.new(0.4, 0.7), Speed = NumberRange.new(6, 10), SpreadAngle = Vector2.new(180, 180), Drag = 5,
		Rotation = ANY, RotSpeed = NumberRange.new(-60, 60) }),
}

local function burstAt(e, pos: Vector3, normal: Vector3, n: number)
	Fx.burst(e, pos, normal, Quality.cap(n, 1))
end

-- a glowing beam between two moving ends for `life` s (frost beam, fragment streak): core + soft halo
-- soft = an untextured halo at Brightness 1.5 (TEX.glow is a thin streak: a wide halo never drew, review 2026-12-09)
local function beam(getA: () -> Vector3, getB: () -> Vector3, core: Color3, halo: Color3, w: number, life: number, haloT: number?,
	soft: boolean?)
	local holder = part(Vector3.one * 0.1, CFrame.new(getA()))
	holder.Transparency = 1
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Parent, a1.Parent = holder, holder
	a0.WorldPosition, a1.WorldPosition = getA(), getB()
	local bs = {}
	for i, spec in { { w * 0.22, core, 0, nil }, { w, halo, haloT or 0.35, not soft and TEX.glow or nil } } do
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments = a0, a1, true, 1
		b.Width0, b.Width1 = spec[1], spec[1]
		b.Color, b.LightEmission, b.LightInfluence, b.Brightness = ColorSequence.new(spec[2]), 1, 0, soft and 1.5 or 2
		if spec[4] then
			b.Texture, b.TextureMode = spec[4], Enum.TextureMode.Stretch
		end
		b.ZOffset = i == 1 and 0.1 or 0
		b.Parent = holder
		bs[i] = { b, spec[3], spec[1] }
	end
	anim(life, function(u)
		a0.WorldPosition, a1.WorldPosition = getA(), getB()
		for _, e in bs do
			e[1].Transparency = NumberSequence.new(e[2] + (1 - e[2]) * u)
			e[1].Width0, e[1].Width1 = e[3] * (1 - u * 0.6), e[3] * (1 - u * 0.6)
		end
	end, function()
		holder:Destroy()
	end)
end

-- a mote flying from a to (moving) b on an arc with a trail, `done` at arrival
local function mote(from: Vector3, getTo: () -> Vector3, color: Color3, life: number, lift: number, done: (Vector3) -> ())
	local ball = part(Vector3.one * 0.1, CFrame.new(from))
	ball.Transparency = 1
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, 0.12, 0), Vector3.new(0, -0.12, 0)
	a0.Parent, a1.Parent = ball, ball
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Lifetime, tr.FaceCamera, tr.LightEmission, tr.LightInfluence, tr.Brightness = 0.18, true, 1, 0, 3
	tr.Color, tr.Transparency, tr.Texture = ColorSequence.new(WHITE, color), keys(0, 0, 1, 1), TEX.glow
	tr.Parent = ball
	local glow = Fx.emitter({ Texture = TEX.flare, LightEmission = 1, LightInfluence = 0, Brightness = 2.5,
		Color = ColorSequence.new(color:Lerp(WHITE, 0.4)), Size = keys(0, 0.9, 1, 0.4), Transparency = keys(0, 0.1, 1, 1),
		Lifetime = NumberRange.new(0.06, 0.08), Speed = NumberRange.new(0, 0), Rotation = ANY, Rate = 50, LockedToPart = true })
	glow.Enabled = true
	glow.Parent = ball
	anim(life, function(u)
		local to = getTo()
		local e = u * u * (3 - 2 * u)
		ball.CFrame = CFrame.new(from:Lerp(to, e) + Vector3.yAxis * math.sin(u * math.pi) * lift)
	end, function()
		glow.Enabled = false
		done(ball.Position)
		task.delay(0.25, ball.Destroy, ball)
	end)
end

-- a scorch / burn mark on the floor that fades out: the soft ragged floorFire disc tinted dark (the splat decal read as a
-- hard-rimmed grey disc, review 2026-12-09)
local function scorch(pos: Vector3, normal: Vector3, r: number, color: Color3, life: number)
	floorImage(pos + normal * 0.02, normal, TEX.floorFire, color, r * 0.9, r * 1.3, 0.12, life, life * 0.4, 1)
end

local function charChunk(): BasePart
	local c = part(Vector3.new(rng:NextNumber(0.25, 0.55), rng:NextNumber(0.2, 0.45), rng:NextNumber(0.25, 0.5)), CFrame.new())
	c.Material, c.Color = Enum.Material.Slate, Color3.fromRGB(40, 32, 28)
	return c
end
local function metalChunk(): BasePart
	local c = part(Vector3.new(rng:NextNumber(0.12, 0.3), rng:NextNumber(0.05, 0.12), rng:NextNumber(0.12, 0.3)), CFrame.new())
	c.Material, c.Color, c.Reflectance = Enum.Material.Metal, Color3.fromRGB(120, 116, 112), 0.15
	return c
end

local function bodyPart(x): BasePart?
	return typeof(x) == "Instance" and x:IsA("BasePart") and x or nil
end

----------------------------------------------------------------------------------------------------------------------
-- ICE

-- Absolute Zero: { pos, radius, targets }
function fx.Zero(d)
	local pos = d.pos
	if typeof(pos) ~= "Vector3" or not near(pos) then
		return
	end
	local r = tonumber(d.radius) or 9
	local floor, n = floorAt(pos)
	local fr, flat = fit(floor, r)
	-- 1) the cold sucks in: a frost ring closing on the body, streaks flying at it
	if fr >= 1 then
		floorImage(flat, n, TEX.ring, ICE:Lerp(WHITE, 0.5), fr / 0.82, 0.6, 0.3, 0.32, 0.15, 2.2)
	end
	-- (two waves over 0.3 s: one 0.16 s wave didn't read as a build-up, review 2026-12-09)
	for wave = 0, 1 do
		task.delay(wave * 0.13, function()
			for i = 0, Quality.cap(12, 4) - 1 do
				local a = (i + wave * 0.5) / 12 * math.pi * 2
				local out = Vector3.new(math.cos(a), rng:NextNumber(-0.2, 0.5), math.sin(a)).Unit
				Fx.burst(T3.suck, pos + out * 5.5, -out, 1)
			end
		end)
	end
	burstAt(B.glints, pos, Vector3.yAxis, 10)
	-- 2) then it bursts out
	task.delay(0.3, function()
		burstAt(T3.zeroFlare, pos, Vector3.yAxis, 1)
		burstAt(B.shards, pos, Vector3.yAxis, 26)
		burstAt(B.needles, pos, Vector3.yAxis, 24)
		burstAt(B.flakes, pos, Vector3.yAxis, 26)
		burstAt(B.mist, pos, Vector3.yAxis, 7)
		chunks(pos, 10, iceChunk, 24)
		if fr >= 1 then
			floorImage(flat, n, TEX.floorIce, ICE:Lerp(WHITE, 0.45), 0.5, fr, 0.3, 2.8, 1.5, 1.4, 3)
			shockRing(flat, n, ICE_BODY, 2.8, 0.5, fr, 0.45)
			shockRing(flat, n, WHITE, 1.8, 0.4, fr * 0.6, 0.3)
		end
		for i = 0, Quality.cap(8, 3) - 1 do
			local a = i / 8 * math.pi * 2 + rng:NextNumber(-0.25, 0.25)
			local at, an = floorAt(floor + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(1.8, 3.2), 2)
			spike(at, an, floor, rng:NextNumber(3.4, 4.4), 0.015 * i, 0.7)
		end
		flash(pos, ICE_BODY, 12, 2.2, 0.45)
		-- a frost beam into each zombie it freezes, spikes round their feet
		if type(d.targets) == "table" then
			for i, t in d.targets do
				local tp = bodyPart(t)
				if tp and i <= 6 then
					beam(function()
						return pos
					end, function()
						return tp.Parent and tp.Position or pos
					end, ICE:Lerp(WHITE, 0.3), ICE_BODY, 1.4, 0.35, 0.2)
					burstAt(B.iceFlare, tp.Position, Vector3.yAxis, 1)
					burstAt(B.shards, tp.Position, Vector3.yAxis, 8)
					local tf, tn = floorAt(tp.Position, 0.5)
					for k = 0, 2 do
						local a = k / 3 * math.pi * 2 + rng:NextNumber(0, 1)
						local at, an = floorAt(tf + Vector3.new(math.cos(a), 0, math.sin(a)) * 1.3, 2)
						spike(at, an, tf, rng:NextNumber(2.8, 3.6), 0.05 + 0.02 * k, 0.8)
					end
					burstAt(B.groundMist, tf, tn, 1)
				end
			end
		end
		sound("PerkZero", 0.1, pos)
		sound("PerkFrostCrack", 0.1, pos)
	end)
end

-- Cryo Lance: { from, to, wall (normal) | nil, targets, shooter }
function fx.Lance(d)
	local from, to = d.from, d.to
	if typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" or not (near(from) or near(to)) then
		return
	end
	local mine = d.shooter == player
	if mine then
		from = ElementFX.muzzle(KnifeSlot.real(player) or "") or from
	end
	local dir = to - from
	local len = dir.Magnitude
	if len < 1 then
		return
	end
	dir = dir.Unit
	-- our own spear starts 2.5 studs out (born on the muzzle its tail sat behind the camera: an ice slab over the hand,
	-- review 2026-12-09)
	local start = mine and from + dir * math.min(2.5, len * 0.5) or from
	-- the spear: a long ice shard, white-hot tip, a frost trail
	local spear = part(Vector3.new(0.3, 0.3, 3.2), CFrame.lookAt(start, to))
	-- (hidden on its first frame: end-on at 2.5 studs it was a pale square on the crosshair, review 2026-12-09)
	spear.Material, spear.Color, spear.Transparency, spear.Reflectance = Enum.Material.Ice, Color3.fromRGB(205, 240, 255), mine and 1 or 0.05, 0.2
	local tipA, tailA = Instance.new("Attachment"), Instance.new("Attachment")
	tipA.Position, tailA.Position = Vector3.new(0, 0, -1.6), Vector3.new(0, 0, 1.6)
	tipA.Parent, tailA.Parent = spear, spear
	local up, dn = Instance.new("Attachment"), Instance.new("Attachment")
	up.Position, dn.Position = Vector3.new(0, 0.35, 1.4), Vector3.new(0, -0.35, 1.4)
	up.Parent, dn.Parent = spear, spear
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = up, dn
	tr.Lifetime, tr.FaceCamera, tr.LightEmission, tr.LightInfluence, tr.Brightness = 0.2, true, 1, 0, 2.4
	tr.Color, tr.Transparency, tr.Texture = ColorSequence.new(WHITE, ICE_BODY), keys(0, 0.1, 1, 1), TEX.glow
	tr.WidthScale = keys(0, 1, 1, 0.3)
	tr.Parent = spear
	local tipGlow = Fx.emitter({ Texture = TEX.flare, LightEmission = 1, LightInfluence = 0, Brightness = 2.6,
		Color = ColorSequence.new(ICE:Lerp(WHITE, 0.6)), Size = keys(0, 1.8, 1, 0.8), Transparency = keys(0, 0.1, 1, 1),
		Lifetime = NumberRange.new(0.05, 0.07), Speed = NumberRange.new(0, 0), Rotation = ANY, Rate = 60, LockedToPart = true })
	tipGlow.Enabled = true
	tipGlow.Parent = tipA
	local frost = B.flakes:Clone()
	frost.Rate, frost.Speed, frost.Lifetime = Quality.cap(140, 30), NumberRange.new(1, 4), NumberRange.new(0.5, 0.9)
	frost.Enabled = true
	frost.Parent = tailA
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = ICE_BODY, 9, 1.6, false
	light.Parent = spear
	local speed = 230
	local life = math.max(len / speed, 0.06)
	local targets = {}
	if type(d.targets) == "table" then
		for _, t in d.targets do
			local tp = bodyPart(t)
			if tp then
				table.insert(targets, { p = tp, along = (tp.Position - from):Dot(dir), done = false })
			end
		end
	end
	local nextSpike, side = 10, 1 -- (from 10 studs, alternating sides: one at 6 stood on our crosshair, review 2026-12-09)
	anim(life, function(u)
		local at = start:Lerp(to, u)
		spear.CFrame = CFrame.lookAt(at, at + dir)
		if u > 0 and (at - start).Magnitude > 1.5 then
			spear.Transparency = 0.05
		end
		local along = len * u
		for _, e in targets do
			if not e.done and along >= e.along then
				e.done = true
				local p = e.p.Parent and e.p.Position or at
				burstAt(B.iceFlare, p, -dir, 1)
				burstAt(B.shards, p, dir, 12)
				burstAt(B.needles, p, dir, 8)
				chunks(p, 3, iceChunk, 16)
			end
		end
		-- a row of ice spikes on the floor behind it
		while along >= nextSpike and nextSpike < len - 2 do
			local flatSide = dir:Cross(Vector3.yAxis)
			side = -side
			local pt = from + dir * nextSpike + (flatSide.Magnitude > 0.1 and flatSide.Unit * 2.2 * side or Vector3.zero)
			local base, bn = floorAt(pt, 0.5)
			if (pt - base).Magnitude < 7 then
				-- (near us short ones: tall tips stood over the crosshair line, review 2026-12-09)
				local h = nextSpike < 16 and rng:NextNumber(1.9, 2.3) or rng:NextNumber(2.8, 3.8)
				spike(base, bn, base - dir * 2, h, 0, 0.9)
			end
			nextSpike += rng:NextNumber(3.5, 5)
		end
	end, function()
		tipGlow.Enabled, frost.Enabled, light.Enabled = false, false, false
		spear.Transparency = 1
		-- it shatters on the end
		local n = typeof(d.wall) == "Vector3" and d.wall or -dir
		burstAt(T3.zeroFlare, to + n * 0.4, n, 1)
		burstAt(B.shards, to, n, 20)
		burstAt(B.flakes, to, n, 18)
		burstAt(B.mist, to + n * 0.5, n, 4)
		chunks(to + n * 0.5, 7, iceChunk, 18)
		if typeof(d.wall) == "Vector3" then
			floorImage(to, n, TEX.floorIce, ICE:Lerp(WHITE, 0.4), 0.3, 2.6, 0.15, 2.2, 1.2, 1.3, 2)
		end
		flash(to + n, ICE_BODY, 9, 1.8, 0.3)
		sound("PerkShatter", 0.08, to)
		task.delay(0.35, spear.Destroy, spear)
	end)
	if mine then
		Fx.burst(ElementFX.T.Ice.muzzle, from, dir, 2) -- (a 9-stud flare at our own muzzle washed the screen white)
	else
		burstAt(B.iceFlare, from, dir, 1)
		burstAt(B.needles, from, dir, 6)
	end
	sound("PerkLance", 0.08, mine and nil or from)
end

-- Permafrost: { pos, normal, radius, life }
local sheets = {}
function fx.Permafrost(d)
	local pos = d.pos
	if typeof(pos) ~= "Vector3" or not near(pos) then
		return
	end
	local n = typeof(d.normal) == "Vector3" and d.normal or Vector3.yAxis
	local r, life = tonumber(d.radius) or 4.5, tonumber(d.life) or 6
	while #sheets >= Quality.cap(6, 3) do -- (the server keeps 6 per player: more showed ice that no longer slowed)
		table.remove(sheets, 1).cut()
	end
	-- the ice: a dim blue glaze reaching the slow radius under a glowing frost disc (the texture fades out at ~0.6 of its
	-- radius, so both are drawn oversize; the old splat decal never showed and the disc read grey, review 2026-12-09)
	local glazeP, glaze = floorImage(pos + n * 0.01, n, TEX.floorIce, ICE_BODY, 0.6, r * 1.5, 0.25, life, 0.9, 0.5, -2)
	local discP, img = floorImage(pos, n, TEX.floorIce, ICE:Lerp(ICE_BODY, 0.35), 0.4, r * 1.2, 0.2, life, 0.9, 1.1, 4)
	-- crystals round the rim (not when it lands on a live sheet: 6 stacked made 30 crystals hiding the legs, review
	-- 2026-12-09), mist + glints off it while it lasts
	local crowded = false
	for _, e in sheets do
		if (e.pos - pos).Magnitude < r then
			crowded = true
		end
	end
	for i = 0, crowded and -1 or Quality.cap(5, 2) - 1 do
		local a = i / 5 * math.pi * 2 + rng:NextNumber(-0.4, 0.4)
		local at, an = floorAt(pos + Vector3.new(math.cos(a), 0, math.sin(a)) * r * rng:NextNumber(0.55, 0.85), 2)
		if math.abs(at.Y - pos.Y) < 1 then
			spike(at, an, pos, rng:NextNumber(1.8, 2.6), 0.03 * i, life - 0.8)
		end
	end
	local box = part(Vector3.new(r * 1.4, 0.3, r * 1.4), Fx.facing(pos + n * 0.3, n))
	box.Transparency = 1
	local mist = B.groundMist:Clone()
	mist.Rate, mist.Speed = Quality.cap(3, 1), NumberRange.new(0.5, 1.5)
	mist.Enabled = true
	mist.Parent = box
	local glints = B.glints:Clone()
	glints.Rate, glints.Speed = Quality.cap(5, 1), NumberRange.new(0.5, 2)
	glints.Enabled = true
	glints.Parent = box
	local alive = true
	local entry = { pos = pos }
	function entry.cut()
		if not alive then
			return
		end
		alive = false
		mist.Enabled, glints.Enabled = false, false
		-- (floorImage's own step re-set the image every frame: a cut sheet stayed up its whole life; drop the parts)
		glazeP:Destroy()
		discP:Destroy()
		task.delay(2.2, box.Destroy, box)
		local i = table.find(sheets, entry)
		if i then
			table.remove(sheets, i)
		end
	end
	table.insert(sheets, entry)
	anim(life, function() end, entry.cut)
	burstAt(B.iceFlare, pos + n * 0.6, n, 1)
	burstAt(B.flakes, pos + n * 0.4, n, 10)
	burstAt(B.groundMist, pos, n, 2)
	sound("PerkPermafrost", 0.12, pos)
end

----------------------------------------------------------------------------------------------------------------------
-- ELECTRIC

-- Thunderstorm: { pos (on the floor), radius, delay }
function fx.Storm(d)
	local pos = d.pos
	if typeof(pos) ~= "Vector3" or not near(pos, 220) then
		return
	end
	local r = tonumber(d.radius) or 9
	local delay = math.clamp(tonumber(d.delay) or 0.35, 0, 1)
	local floor, n = floorAt(pos + Vector3.yAxis * 2, 3)
	local fr, flat = fit(floor, r)
	local kit = ElementFX.T.Electric
	-- the build-up: the target ring gathers on the floor, crackles, a dark puff above
	if fr >= 1 then
		floorImage(flat, n, TEX.floorElectric, ELEC:Lerp(WHITE, 0.1), 0.5, fr * 0.8, delay, delay + 0.1, 0.1, 1.2, 90)
	end
	burstAt(T3.cloud, floor + Vector3.yAxis * 16, Vector3.yAxis, 3)
	for k = 0, 2 do
		task.delay(delay * k / 3, function()
			burstAt(kit.sparks, floor + n * 0.3, n, 4)
		end)
	end
	task.delay(delay, function()
		local top = floor + Vector3.new(rng:NextNumber(-4, 4), 70, rng:NextNumber(-4, 4))
		Lightning.bolt(function()
			return top, floor
		end, { color = ELEC_BODY, time = 0.5, width = 2.4, forks = 3, lamp = true, lampRange = 16 })
		task.delay(0.07, function()
			Lightning.bolt(function()
				return top + Vector3.new(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3)), floor
			end, { color = ELEC_BODY, time = 0.35, width = 1.4, forks = 2 })
		end)
		burstAt(T3.stormFlare, floor + n * 1.2, n, 1)
		burstAt(B.elecSparks, floor + n * 0.5, n, 34)
		burstAt(B.elecMotes, floor + n, n, 16)
		burstAt(B.elecSmoke, floor + n, n, 4)
		burstAt(kit.arcs, floor + n, n, 3)
		if fr >= 1 then
			floorImage(flat, n, TEX.floorElectric, ELEC:Lerp(WHITE, 0.3), 1, fr, 0.14, 1, 0.7, 2.6, 50)
			shockRing(flat, n, ELEC_BODY, 3, 0.5, fr, 0.4)
			shockRing(flat, n, WHITE, 2, 0.4, fr * 0.55, 0.25)
		end
		scorch(floor, n, 2.6, Color3.fromRGB(28, 26, 34), 3.5)
		for _ = 1, Quality.cap(5, 2) do
			local a = rng:NextNumber(0, math.pi * 2)
			local hit = floorAt(floor + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(r * 0.4, r * 0.95), 3)
			Lightning.bolt(function()
				return floor + n * 0.4, hit
			end, { color = ELEC_BODY, time = 0.32, width = 0.7, forks = 1 })
			burstAt(kit.sparks, hit, n, 4)
		end
		flash(floor + n * 4, ELEC_BODY, 16, 2.6, 0.45, 0.6)
		sound("PerkStorm", 0.1, floor)
		sound("PerkThunder", 0.4, floor)
	end)
end

-- Tesla Core: { part (the stunned body), time }
local teslaAt = setmetatable({}, { __mode = "k" })
local crawls = 0
function fx.Tesla(d)
	local p = bodyPart(d.part)
	if not p or not near(p.Position, 120) then
		return
	end
	local model = p.Parent
	local now = os.clock()
	if not model or now < (teslaAt[model] or 0) then
		return
	end
	local time = math.clamp(tonumber(d.time) or 0.6, 0.2, 1.2)
	teslaAt[model] = now + time * 0.8
	local kit = ElementFX.T.Electric
	burstAt(kit.flare, p.Position, Vector3.yAxis, 1)
	burstAt(B.elecMotes, p.Position, Vector3.yAxis, 6)
	if crawls < Quality.cap(5, 1) then
		crawls += 1
		Lightning.body(model, kit, ELEC_BODY, time)
		task.delay(time + 0.05, function()
			crawls -= 1
		end)
	end
	sound("PerkTesla", 0.08, p.Position)
end

-- Dynamo: { from = the body's position, to = the shooter's root, shooter }
function fx.Dynamo(d)
	local from, root = d.from, bodyPart(d.to)
	if typeof(from) ~= "Vector3" or not root or not near(from, 90) then
		return
	end
	local mine = d.shooter == player
	local kit = ElementFX.T.Electric
	burstAt(kit.sparks, from, Vector3.yAxis, 4)
	mote(from, function()
		if mine then
			return ElementFX.muzzle(KnifeSlot.real(player) or "") or root.Position
		end
		return root.Parent and root.Position + Vector3.yAxis * 0.5 or from
	end, ELEC_BODY, 0.3, 1.5, function(at)
		if mine then
			Fx.burst(ElementFX.T.ElectricMuzzle, at, Vector3.yAxis, 2) -- (the kit's sparks streaked across our gun)
			ElementFX.flashLight(at, ELEC_BODY, 5, 0.8, 0.1)
		else
			Fx.burst(kit.sparks, at, Vector3.yAxis, 3)
		end
		sound("PerkDynamo", 0.08, mine and nil or at)
	end)
end

----------------------------------------------------------------------------------------------------------------------
-- FIRE

-- Inferno: { pos, radius }
function fx.Inferno(d)
	local pos = d.pos
	if typeof(pos) ~= "Vector3" or not near(pos) then
		return
	end
	local r = tonumber(d.radius) or 9
	local floor, n = floorAt(pos)
	local fr, flat = fit(floor, r)
	burstAt(T3.fireCore, pos, Vector3.yAxis, 1)
	burstAt(T3.fireBall, pos, Vector3.yAxis, 16)
	burstAt(B.fireBloom, pos, Vector3.yAxis, 2)
	burstAt(B.embers, pos, Vector3.yAxis, 26)
	burstAt(T3.hotSparks, pos, Vector3.yAxis, 12)
	chunks(pos, 6, charChunk, 20)
	if fr >= 1 then
		floorImage(flat, n, TEX.floorFire, FIRE, 0.6, fr * 0.85, 0.22, 1.6, 1, 2, 20)
		shockRing(flat, n, FIRE, 2.8, 0.5, fr, 0.4)
		shockRing(flat, n, FIRE_HOT, 2, 0.4, fr * 0.55, 0.25)
	end
	scorch(floor, n, 3, Color3.fromRGB(26, 20, 16), 4)
	task.delay(0.15, function()
		burstAt(T3.smokeColumn, pos + Vector3.yAxis, Vector3.yAxis, 5)
	end)
	flash(pos, FIRE, 14, 2.6, 0.5)
	sound("PerkInferno", 0.12, pos)
end

-- Cinder Rounds: { part = the head }
function fx.Cinder(d)
	local p = bodyPart(d.part)
	if not p or not near(p.Position, 120) then
		return
	end
	-- toward the viewer (burst at the head's centre it sat behind the head, review 2026-12-09)
	local cam = workspace.CurrentCamera.CFrame.Position
	local at = p.Position + ((cam - p.Position).Magnitude > 0.1 and (cam - p.Position).Unit * 0.7 or Vector3.zero)
	burstAt(B.metalFlare, at, Vector3.yAxis, 1)
	burstAt(B.fireBloom, at, Vector3.yAxis, 1)
	burstAt(B.firePuffs, at, Vector3.yAxis, 4)
	burstAt(B.embers, at, Vector3.yAxis, 12)
	ElementFX.flashLight(at, FIRE_HOT, 8, 2, 0.14)
	sound("PerkCinder", 0.07, at)
end

-- Phoenix: { pos, radius, who = the player's root }
function fx.Phoenix(d)
	local pos = d.pos
	if typeof(pos) ~= "Vector3" or not near(pos, 220) then
		return
	end
	local r = tonumber(d.radius) or 18
	local floor, n = floorAt(pos, 0.5)
	local fr, flat = fit(floor, r)
	-- the pillar up out of the player. Our own: no core / fireball on the eye (they washed the screen yellow, review
	-- 2026-12-09); the pillar, the floor ring and the light carry it.
	local root = bodyPart(d.who)
	local own = root ~= nil and player.Character ~= nil and root:IsDescendantOf(player.Character)
	if not own then
		burstAt(T3.fireCore, pos + Vector3.yAxis * 2, Vector3.yAxis, 1)
		burstAt(T3.fireBall, pos, Vector3.yAxis, 10)
	end
	if own then
		-- our own: pillars on a ring 8 studs out, none in front of the view (through the eye, or 3-5 studs off it, the
		-- fire filled the screen, review 2026-12-09)
		local look = workspace.CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1)
		look = look.Magnitude > 0.1 and look.Unit or Vector3.zAxis
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			local out = Vector3.new(math.cos(a), 0, math.sin(a))
			if out:Dot(look) < 0.5 then
				burstAt(T3.pillar, floorAt(floor + out * 8, 3) + n * 0.5, Vector3.yAxis, 3)
			end
		end
	else
		burstAt(T3.pillar, floor + n * 0.5, Vector3.yAxis, 26)
		burstAt(B.embers, pos, Vector3.yAxis, 34)
	end
	-- the flame ring racing out over the floor
	local steps = Quality.cap(5, 3)
	for k = 1, steps do
		task.delay(0.07 * k, function()
			local rad = r * k / steps
			local count = Quality.cap(math.floor(6 + 2.2 * rad), 6)
			for i = 0, count - 1 do
				local a = i / count * math.pi * 2 + rng:NextNumber(-0.1, 0.1)
				local at = floorAt(floor + Vector3.new(math.cos(a), 0, math.sin(a)) * rad, 3)
				Fx.burst(B.firePuffs, at + n * 0.4, n, 1)
			end
		end)
	end
	if fr >= 1 then
		floorImage(flat, n, TEX.floorFire, FIRE, 1, fr, 0.4, 2.2, 1.2, 2.2, 15)
		shockRing(flat, n, FIRE, 3, 0.5, fr, 0.5)
		shockRing(flat, n, FIRE_HOT, 2.2, 0.4, fr * 0.6, 0.3)
	end
	scorch(floor, n, 4, Color3.fromRGB(24, 18, 14), 5)
	if not own then -- (on our eye the smoke darkened the top of the screen)
		task.delay(0.2, function()
			burstAt(T3.smokeColumn, pos + Vector3.yAxis * 2, Vector3.yAxis, 6)
		end)
	end
	flash(pos + Vector3.yAxis * 3, FIRE, 18, 3, 0.7)
	sound("PerkPhoenix", 0.3, pos)
	sound("PerkNapalm", 0.1, pos)
end

----------------------------------------------------------------------------------------------------------------------
-- METAL

-- Juggernaut: { part, dir }
function fx.Stagger(d)
	local p = bodyPart(d.part)
	if not p or not near(p.Position, 110) then
		return
	end
	local dir = typeof(d.dir) == "Vector3" and d.dir or Vector3.zAxis
	local at = p.Position - dir * 0.9 -- (on the hit side: at the torso's centre the body hid it, review 2026-12-09)
	burstAt(T3.bigMetal, at, -dir, 1)
	burstAt(T3.dustRing, at, dir, 6)
	burstAt(T3.hotSparks, at, (Vector3.yAxis * 0.4 - dir).Unit, 12)
	ElementFX.flashLight(at - dir, METAL_HOT, 8, 1.6, 0.1)
	ElementFX.fling(at, (Vector3.yAxis * 0.5 + dir * 0.4).Unit, 3)
	sound("PerkStagger", 0.06, at)
end

-- Shrapnel: { pos, targets }
function fx.Shrapnel(d)
	local pos = d.pos
	if typeof(pos) ~= "Vector3" or not near(pos) then
		return
	end
	burstAt(T3.bigMetal, pos, Vector3.yAxis, 1)
	burstAt(T3.hotSparks, pos, Vector3.yAxis, 20)
	burstAt(ElementFX.T.Metal.chips, pos, Vector3.yAxis, 6)
	burstAt(T3.dustRing, pos, Vector3.yAxis, 4)
	chunks(pos, 6, metalChunk, 22)
	ElementFX.fling(pos, Vector3.yAxis, 6)
	if type(d.targets) == "table" then
		for i, t in d.targets do
			local tp = bodyPart(t)
			if tp and i <= 6 then
				for k = 1, 2 do
					local off = Vector3.new(rng:NextNumber(-0.6, 0.6), rng:NextNumber(-0.4, 0.6), rng:NextNumber(-0.6, 0.6))
					local t0 = os.clock()
					local travel = math.clamp((tp.Position - pos).Magnitude / 120, 0.04, 0.12)
					beam(function()
						local u = math.min((os.clock() - t0) / travel, 1)
						return pos:Lerp(tp.Parent and tp.Position + off or pos, math.max(u - 0.5, 0))
					end, function()
						local u = math.min((os.clock() - t0) / travel, 1)
						return pos:Lerp(tp.Parent and tp.Position + off or pos, u)
					end, Color3.fromRGB(255, 170, 80), Color3.fromRGB(255, 100, 20), 0.3, travel + 0.08, 0.3, true)
				end
				task.delay(0.06, function()
					if tp.Parent then
						burstAt(B.metalFlare, tp.Position, Vector3.yAxis, 1)
						burstAt(T3.hotSparks, tp.Position, Vector3.yAxis, 5)
					end
				end)
			end
		end
	end
	ElementFX.flashLight(pos, METAL_HOT, 10, 2.2, 0.14)
	sound("PerkShrapnel", 0.06, pos)
end

-- Titan: { pos, part }
function fx.Titan(d)
	local pos = d.pos
	if typeof(pos) ~= "Vector3" or not near(pos, 140) then
		return
	end
	local cam = workspace.CurrentCamera.CFrame.Position
	local back = (cam - pos).Magnitude > 0.1 and (cam - pos).Unit or Vector3.yAxis
	burstAt(T3.bigMetal, pos + back * 0.2, back, 1)
	burstAt(T3.hotSparks, pos, back, 14)
	burstAt(ElementFX.T.Metal.chips, pos, back, 5)
	ElementFX.fling(pos, (Vector3.yAxis * 0.5 + back * 0.5).Unit, 4)
	ElementFX.flashLight(pos + back, METAL_HOT, 10, 2.4, 0.12)
	sound("PerkTitan", 0.08, pos)
end

----------------------------------------------------------------------------------------------------------------------
-- living look: Cryo Lance's build-up: on the shot before a lance our gun frosts over (attr Lance_<gun>): an icy
-- Highlight fades onto the viewmodel gun + frost glints and flakes drift off along it. (One glint at the muzzle read as
-- a dot, nothing frosted, review 2026-12-09.)
local frostAt, frostK = 0, 0
local glaze: Highlight? = nil
RunService.RenderStepped:Connect(function(dt)
	local gun = KnifeSlot.real(player)
	local on = type(gun) == "string" and player:GetAttribute("Lance_" .. gun) == true and Gunsmith.perk(player, gun, 3) == "CryoLance"
	local cam = workspace.CurrentCamera
	local model = on and cam:FindFirstChild("Arms") and cam.Arms:FindFirstChild(gun)
	frostK = math.clamp(frostK + (model and dt / 0.3 or -dt / 0.15), 0, 1)
	if frostK > 0 and model then
		if not glaze or not glaze.Parent then
			glaze = Instance.new("Highlight")
			glaze.FillColor, glaze.OutlineColor = ICE:Lerp(WHITE, 0.25), ICE
			glaze.DepthMode = Enum.HighlightDepthMode.Occluded
			glaze.Parent = Fx.highlights -- (a nil Adornee outlines the parent: Fx.highlights draws nothing)
		end
		glaze.Adornee = model
		glaze.FillTransparency = 1 - 0.45 * frostK
		glaze.OutlineTransparency = 1 - 0.5 * frostK
	elseif glaze and frostK <= 0 then
		glaze:Destroy()
		glaze = nil
	elseif glaze then
		glaze.FillTransparency = 1 - 0.45 * frostK
		glaze.OutlineTransparency = 1 - 0.5 * frostK
	end
	local now = os.clock()
	if not model or now < frostAt then
		return
	end
	frostAt = now + 0.08
	local at = ElementFX.muzzle(gun)
	if at then
		local back = -cam.CFrame.LookVector
		local p = at + back * rng:NextNumber(0.1, 0.9) + cam.CFrame.UpVector * 0.06
		Fx.burst(ElementFX.T.Ice.muzzle, p, cam.CFrame.UpVector, 1)
	end
end)

return PerkFX3
