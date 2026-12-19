-- Vault Cell element rounds (user 2026-12-07, tier I; server side Services/Elements): what an element gun's shots look
-- and sound like, for our own shots (Combat/Gun -> ElementFX.own) and everyone else's (FX/Others -> ElementFX.shot).
-- Per bullet, one hue family each (white-hot core -> element body -> soft halo):
--   Ice: pale streak + a frost vapour line that spreads and fades; impacts: ice shards, frost puff, a cold glint.
--   Electric: violet streak + a jagged bolt along the shot (one every 0.09 s); impacts: forked crackle, sparks.
--   Fire: hot orange streak + a heat line, embers dropped along it; impacts: a flame lick, embers, a wisp of smoke.
--   Metal: a heavy white-hot slug + a grey vapour trail; impacts: a hard flare + a few ballistic sparks that bounce.
-- Arcs between zombies (ZombieFX { kind = "Arc", from, to, a, b } from Services/Elements): a bolt that stays on both
-- bodies, crackle on the struck one. Status on bodies (chill, ice shell, flames): World/ElementStatus.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local KnifeSlot = require(ReplicatedStorage.Shared.Modules.KnifeSlot)
local Vault = require(ReplicatedStorage.Shared.Config.VaultCell)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Gunsmith = require(ReplicatedStorage.Shared.Modules.Gunsmith)
local Fx = require(script.Parent.Fx)
local Sfx = require(script.Parent.Sfx)
local Quality = require(script.Parent.Quality)
local Lightning = require(script.Parent.Lightning)
local Net = require(script.Parent.Parent.Net)

local ElementFX = {}
local player = Players.LocalPlayer
local rng = Random.new()

local WHITE = Color3.new(1, 1, 1)
local ICE, ICE_BODY = Vault.Elements.Ice.Color, Color3.fromRGB(80, 196, 255)
local ELEC, ELEC_BODY = Vault.Elements.Electric.Color, Color3.fromRGB(128, 84, 255)
local FIRE, FIRE_HOT = Color3.fromRGB(255, 112, 30), Color3.fromRGB(255, 220, 150)
local METAL_HOT = Color3.fromRGB(255, 236, 200)
local ANY = NumberRange.new(0, 360)
local GRID4, ONESHOT = Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.OneShot
local TEX = {
	glow = "rbxassetid://16171607099", -- (a thin vertical streak, not a round glow: VelocityParallel / beams only)
	flare = "rbxassetid://10598374841",
	wisps = "rbxassetid://13013256540",
	flame = "rbxassetid://13344777062",
	fireBloom = "rbxassetid://10762392932", -- VFX library 'explosion3' 8x8: a photographic fireball swelling + dimming to smoke
	firePuff = "rbxassetid://15810777518", -- VFX library 'fire_1_sheet' 4x4: a soft flame puff growing + breaking up
	darkSmoke = "rbxassetid://126533699507957",
	flake = "rbxassetid://109953014584937",
	sparkle = "rbxasset://textures/particles/sparkles_main.dds",
}
local CULL = 160 -- studs: others' shots past this get the streak only
-- Studio only: workspace attr DevFxSlow = k stretches tracer / trail lives k times (captures can't catch a 0.05 s streak)
local function slow(): number
	return RunService:IsStudio() and workspace:GetAttribute("DevFxSlow") or 1
end

local function keys(...)
	local list = {}
	for i = 1, select("#", ...), 2 do
		table.insert(list, NumberSequenceKeypoint.new((select(i, ...)), (select(i + 1, ...))))
	end
	return NumberSequence.new(list)
end
local function colors(a, b)
	return ColorSequence.new(a, b)
end

-- the element on a shooter's gun (a Player, or a Dev teammate rig carrying the same attrs)
function ElementFX.of(shooter: Instance?, gun: string?): string?
	if not shooter or type(gun) ~= "string" then
		return nil
	end
	local tier, el = Gunsmith.vault(shooter :: any, gun)
	return tier >= 1 and el or nil
end

----------------------------------------------------------------------------------------------------------------------
-- impact templates (built once; Fx.burst pools them)
local T = {
	Ice = {
		shards = Fx.emitter({ Texture = TEX.glow, LightEmission = 1, LightInfluence = 0, Brightness = 2.2, Color = colors(WHITE, ICE),
			Size = keys(0, 0.22, 1, 0), Squash = NumberSequence.new(1.8), Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(90, 90),
			Lifetime = NumberRange.new(0.25, 0.5), Speed = NumberRange.new(10, 22), SpreadAngle = Vector2.new(55, 55), Drag = 2,
			Acceleration = Vector3.new(0, -40, 0) }),
		-- (snowflake.png is grey on black: LightEmission 1 or its black square shows, user 2026-12-07)
		flakes = Fx.emitter({ Texture = TEX.flake, LightEmission = 1, LightInfluence = 0, Brightness = 1.4, Color = colors(WHITE, ICE),
			Size = keys(0, 0.18, 1, 0.05), Transparency = keys(0, 0.1, 1, 1), Lifetime = NumberRange.new(0.5, 1),
			Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(60, 60), Drag = 3, Acceleration = Vector3.new(0, -2, 0),
			Rotation = ANY, RotSpeed = NumberRange.new(-180, 180) }),
		puff = Fx.emitter({ Texture = TEX.wisps, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0.3, LightInfluence = 0.12,
			Color = ColorSequence.new(Color3.fromRGB(214, 240, 255)), Size = keys(0, 0.5, 1, 2.2), Transparency = keys(0, 0.45, 1, 1),
			Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(1.5, 3.5), SpreadAngle = Vector2.new(35, 35), Drag = 3,
			Acceleration = Vector3.new(0, -2, 0), Rotation = ANY, RotSpeed = NumberRange.new(-40, 40) }),
		-- the muzzle: a couple of tiny cold glints only (user 2026-12-07: "make the particles smaller that come out of gun
		-- barrel so its not as noticeable")
		muzzle = Fx.emitter({ Texture = TEX.sparkle, LightEmission = 1, LightInfluence = 0, Color = colors(WHITE, ICE),
			Size = keys(0, 0.06, 1, 0), Lifetime = NumberRange.new(0.12, 0.25), Speed = NumberRange.new(2, 5),
			SpreadAngle = Vector2.new(25, 25), Drag = 5 }),
		flare = Fx.emitter({ Texture = TEX.flare, LightEmission = 1, LightInfluence = 0, Brightness = 1.6,
			Color = ColorSequence.new(ICE:Lerp(WHITE, 0.4)), Size = keys(0, 2, 1, 0.3), Transparency = keys(0, 0.2, 1, 1),
			Lifetime = NumberRange.new(0.07, 0.11), Speed = NumberRange.new(0, 0), Rotation = ANY }),
	},
	Electric = Lightning.kit(ELEC_BODY),
	ElectricMuzzle = Fx.emitter({ Texture = TEX.sparkle, LightEmission = 1, LightInfluence = 0, Color = colors(WHITE, ELEC),
		Size = keys(0, 0.05, 1, 0), Lifetime = NumberRange.new(0.12, 0.25), Speed = NumberRange.new(2, 5),
		SpreadAngle = Vector2.new(25, 25), Drag = 5 }),
	-- Fire hit (user 2026-12-07: the old one "is just a still image"): the layers are flipbooks that play through.
	-- 0-0.1 s hot flare flash -> 0-0.4 s a photographic fireball swelling + dimming -> 0.05-0.6 s soft
	-- flame puffs thrown out of the hit, growing + breaking up -> embers streaking off -> thin smoke (+ a light flash)
	Fire = {
		-- hot core flash: the round flare (the 2x2 'explosionfire' sheet showed its cell square; TEX.glow is a needle)
		flash = Fx.emitter({ Texture = TEX.flare, LightEmission = 1, LightInfluence = 0, Brightness = 1.6,
			Color = ColorSequence.new(FIRE_HOT), Size = keys(0, 0.6, 1, 1.2), Transparency = keys(0, 0, 1, 1),
			Lifetime = NumberRange.new(0.1, 0.1), Speed = NumberRange.new(0, 0), Rotation = ANY, ZOffset = 0.7 }),
		-- (the toon 'AmazingFlameImpact' bloom read as a pale cartoon swirl on a shirt: photographic fireball instead)
		bloom = Fx.emitter({ Texture = TEX.fireBloom, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid8x8, FlipbookMode = ONESHOT,
			LightEmission = 0.5, LightInfluence = 0, Brightness = 1.2, Color = ColorSequence.new(Color3.fromRGB(255, 180, 130)),
			Size = keys(0, 1.2, 1, 1.7), Transparency = keys(0, 0, 0.5, 0.2, 1, 1), Lifetime = NumberRange.new(0.4, 0.4),
			Speed = NumberRange.new(0.6, 0.6), -- (bullet-hit size: ~1 stud of fire, not a grenade)
			Rotation = ANY, ZOffset = 0.6 }),
		puffs = Fx.emitter({ Texture = TEX.firePuff, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 1,
			LightInfluence = 0, Brightness = 2.6, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, FIRE_HOT),
				ColorSequenceKeypoint.new(0.35, FIRE), ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 40, 12)) }),
			Size = keys(0, 0.5, 1, 1.5), Transparency = keys(0, 0.1, 0.7, 0.3, 1, 1), Lifetime = NumberRange.new(0.5, 0.6),
			Speed = NumberRange.new(3, 6), SpreadAngle = Vector2.new(40, 40), Drag = 4, Acceleration = Vector3.new(0, 6, 0),
			Rotation = ANY, RotSpeed = NumberRange.new(-60, 60), ZOffset = 0.5 }),
		embers = Fx.emitter({ Texture = TEX.glow, LightEmission = 1, LightInfluence = 0, Brightness = 2.4,
			Color = colors(Color3.fromRGB(255, 220, 140), Color3.fromRGB(235, 80, 18)), Size = keys(0, 0.09, 1, 0),
			Squash = NumberSequence.new(2.2), Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(90, 90),
			Lifetime = NumberRange.new(0.35, 0.8), Speed = NumberRange.new(6, 14), SpreadAngle = Vector2.new(55, 55), Drag = 3,
			Acceleration = Vector3.new(0, 4, 0) }),
		muzzle = Fx.emitter({ Texture = TEX.sparkle, LightEmission = 1, LightInfluence = 0, Color = colors(Color3.fromRGB(255, 220, 140), FIRE),
			Size = keys(0, 0.05, 1, 0), Lifetime = NumberRange.new(0.12, 0.25), Speed = NumberRange.new(2, 5),
			SpreadAngle = Vector2.new(25, 25), Drag = 5 }),
		-- slow drifting sparks: shed along the heat line (the hit's streaking embers are too fast there)
		drift = Fx.emitter({ Texture = TEX.sparkle, LightEmission = 1, LightInfluence = 0, Brightness = 2,
			Color = colors(Color3.fromRGB(255, 210, 120), Color3.fromRGB(220, 60, 14)), Size = keys(0, 0.1, 1, 0),
			Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(60, 60), Drag = 2,
			Acceleration = Vector3.new(0, 3, 0) }),
		smoke = Fx.emitter({ Texture = TEX.wisps, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0, LightInfluence = 1,
			Color = ColorSequence.new(Color3.fromRGB(120, 110, 104)), Size = keys(0, 0.6, 1, 2), Transparency = keys(0, 0.7, 1, 1),
			Lifetime = NumberRange.new(0.8, 1.1), Speed = NumberRange.new(1, 2), SpreadAngle = Vector2.new(25, 25), Drag = 2,
			Acceleration = Vector3.new(0, 3, 0), Rotation = ANY, RotSpeed = NumberRange.new(-30, 30) }),
	},
	Metal = {
		flare = Fx.emitter({ Texture = TEX.flare, LightEmission = 1, LightInfluence = 0, Brightness = 2.2,
			Color = ColorSequence.new(METAL_HOT), Size = keys(0, 2.4, 1, 0.3), Transparency = keys(0, 0.05, 1, 1),
			Lifetime = NumberRange.new(0.05, 0.09), Speed = NumberRange.new(0, 0), Rotation = ANY }),
		chips = Fx.emitter({ Texture = TEX.glow, LightEmission = 0, LightInfluence = 1, Color = ColorSequence.new(Color3.fromRGB(90, 92, 96)),
			Size = keys(0, 0.1, 1, 0.06), Lifetime = NumberRange.new(0.4, 0.7), Speed = NumberRange.new(6, 14),
			SpreadAngle = Vector2.new(50, 50), Acceleration = Vector3.new(0, -50, 0), Rotation = ANY }),
		dust = Fx.emitter({ Texture = TEX.wisps, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0, LightInfluence = 1,
			Color = ColorSequence.new(Color3.fromRGB(170, 172, 176)), Size = keys(0, 0.4, 1, 1.6), Transparency = keys(0, 0.55, 1, 1),
			Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(1.5, 3), SpreadAngle = Vector2.new(30, 30), Drag = 3,
			Rotation = ANY }),
	},
}

----------------------------------------------------------------------------------------------------------------------
-- ballistic sparks (Metal): pooled bodies drawing a thin Trail, gravity + one or two bounces (lessons: sparks are a few
-- fast trails, never a dense particle shower)
local SPARK_MAX = 28
local sparkHost = Instance.new("Part")
sparkHost.Name = "ElementSparks"
sparkHost.Anchored, sparkHost.CanCollide, sparkHost.CanQuery, sparkHost.CanTouch, sparkHost.Transparency = true, false, false, false, 1
sparkHost.Size = Vector3.one * 0.2
sparkHost.Parent = Fx.folder
local sparks = { live = {}, free = {} }
local sparkParams = RaycastParams.new()
sparkParams.FilterType = Enum.RaycastFilterType.Exclude
local SPARK_HOT, SPARK_MID, SPARK_COLD = Color3.fromRGB(255, 250, 230), Color3.fromRGB(255, 170, 70), Color3.fromRGB(190, 50, 20)
for _ = 1, SPARK_MAX do
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Parent, a1.Parent = sparkHost, sparkHost
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Lifetime, tr.MinLength, tr.FaceCamera = 0.06, 0, true
	tr.LightEmission, tr.LightInfluence, tr.Brightness = 1, 0, 5
	tr.Transparency = NumberSequence.new(0, 1)
	tr.WidthScale = NumberSequence.new(1, 0.15)
	tr.Enabled = false
	tr.Parent = sparkHost
	table.insert(sparks.free, { a0 = a0, a1 = a1, tr = tr })
end

local function fling(pos: Vector3, dir: Vector3, n: number)
	n = Quality.cap(n, 1)
	for _ = 1, n do
		local sp = table.remove(sparks.free)
		if not sp then
			return
		end
		local jitter = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.4, 1), rng:NextNumber(-1, 1)) * 0.75
		sp.p = pos
		sp.v = (dir + jitter).Unit * rng:NextNumber(16, 34)
		sp.age, sp.life, sp.bounces = 0, rng:NextNumber(0.35, 0.8), 0
		sp.a0.WorldPosition, sp.a1.WorldPosition = pos, pos + Vector3.yAxis * 0.05
		sp.tr:Clear()
		sp.tr.Enabled = true
		table.insert(sparks.live, sp)
	end
end

local GRAV = Vector3.new(0, -52, 0)
local function stepSparks(dt: number)
	if #sparks.live == 0 then
		return
	end
	sparkParams.FilterDescendantsInstances = { Fx.folder, workspace.CurrentCamera, player.Character, workspace:FindFirstChild("Zombies") }
	for i = #sparks.live, 1, -1 do
		local sp = sparks.live[i]
		sp.age += dt
		local u = sp.age / sp.life
		if u >= 1 or sp.bounces >= 2 then
			sp.tr.Enabled = false
			table.remove(sparks.live, i)
			table.insert(sparks.free, sp)
			continue
		end
		sp.v = (sp.v + GRAV * dt) * (1 - 0.4 * dt)
		local step = sp.v * dt
		local hit = workspace:Raycast(sp.p, step, sparkParams)
		if hit then
			local n = hit.Normal
			sp.v = (sp.v - 2 * sp.v:Dot(n) * n) * 0.35
			sp.p = hit.Position + n * 0.04
			sp.bounces += 1
		else
			sp.p += step
		end
		local w = 0.05 * (1 - 0.7 * u)
		sp.a0.WorldPosition, sp.a1.WorldPosition = sp.p, sp.p + Vector3.yAxis * w
		sp.tr.Color = ColorSequence.new(u < 0.3 and SPARK_HOT:Lerp(SPARK_MID, u / 0.3) or SPARK_MID:Lerp(SPARK_COLD, (u - 0.3) / 0.7))
		sp.tr.Brightness = 5 * (1 - 0.6 * u)
	end
end

----------------------------------------------------------------------------------------------------------------------
-- the streak: a pooled neon part flying muzzle -> hit (like FX/Others' tracers, element-coloured, per-element width)
local STREAK = {
	-- thinner + shorter-lived (user 2026-12-07: "tracers last for way too long in the air ... thin out the bullet tracers")
	Ice = { color = ICE_BODY, width = 0.045, len = 5 }, -- Neon blooms: a pale tint reads white
	Electric = { color = ELEC:Lerp(WHITE, 0.25), width = 0.045, len = 5 },
	Fire = { color = FIRE, width = 0.05, len = 5 },
	Metal = { color = METAL_HOT, width = 0.065, len = 6 },
}
local flying = {} -- { part, from, dir, len, t0, dur }
local spareStreaks = {}
local MAX_STREAKS = 40

local function streak(el: string, from: Vector3, to: Vector3, follow: (() -> Vector3)?, followTo: (() -> Vector3)?)
	local s = STREAK[el]
	local len = (to - from).Magnitude
	if len < 0.5 or #flying >= Quality.cap(MAX_STREAKS, 10) then
		return
	end
	local p = table.remove(spareStreaks)
	if not p then
		p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.Neon
	end
	p.Color = s.color
	p.Size = Vector3.new(s.width, s.width, math.min(len, s.len))
	local dir = (to - from).Unit
	p.CFrame = CFrame.lookAt(from + dir * p.Size.Z / 2, to)
	p.Parent = workspace.CurrentCamera
	table.insert(flying, { p, from, dir, len, os.clock(), math.clamp(len / 650, 0.035, 0.11) * slow(), follow, followTo })
end

local function stepStreaks()
	local now = os.clock()
	for i = #flying, 1, -1 do
		local f = flying[i]
		local p, from, dir, len = f[1], f[2], f[3], f[4]
		if f[7] then -- our own: from the muzzle now to the hit carried along with us (see ElementFX.own)
			local to = f[8]()
			from = f[7]()
			local d = to - from
			if d.Magnitude > 0.05 then
				dir, len = d.Unit, d.Magnitude
			end
		end
		local u = (now - f[5]) / f[6]
		if u >= 1 then
			p.Parent = nil
			table.insert(spareStreaks, p)
			table.remove(flying, i)
		else
			local head = math.min(len, len * u + p.Size.Z)
			p.CFrame = CFrame.lookAt(from + dir * (head - p.Size.Z / 2), from + dir * (head + 1))
		end
	end
end

-- the line it leaves: two pooled beams (thin core + wide soft halo) muzzle -> hit, fading over life; per element how
-- it grows and whether it glows (Metal's vapour is lit by the room, not glowing)
local LINE = {
	-- cores 30% white, not 60% (user 2026-12-08: "change the tracer to colour of the upgrade": they read white)
	Ice = { core = ICE:Lerp(WHITE, 0.3), halo = ICE_BODY, life = 0.16, w0 = 0.06, w1 = 0.3, haloT = 0.6, glow = 1 },
	Electric = { core = ELEC:Lerp(WHITE, 0.3), halo = ELEC_BODY, life = 0.1, w0 = 0.12, w1 = 0.18, haloT = 0.62, glow = 1 },
	Fire = { core = FIRE_HOT, halo = FIRE, life = 0.14, w0 = 0.06, w1 = 0.2, haloT = 0.65, glow = 1 },
	-- (a little emissive: a purely lit grey vapour vanished at night)
	Metal = { core = Color3.fromRGB(236, 238, 242), halo = Color3.fromRGB(196, 202, 212), life = 0.2, w0 = 0.05, w1 = 0.28, haloT = 0.72, glow = 0.4 },
}
local lines = {} -- live { holder, a0, a1, core, halo, t0, cfg }
local spareLines = {}
local MAX_LINES = 24

local function line(el: string, from: Vector3, to: Vector3, follow: (() -> Vector3)?, followTo: (() -> Vector3)?, lifeK: number?)
	local c = LINE[el]
	if #lines >= Quality.cap(MAX_LINES, 6) or (to - from).Magnitude < 1 then
		return
	end
	local l = table.remove(spareLines)
	if not l then
		local holder = Instance.new("Part")
		holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch = true, false, false, false
		holder.Transparency, holder.Size = 1, Vector3.one * 0.1
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = holder, holder
		local function beam(z)
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1 = a0, a1
			b.FaceCamera, b.Segments = true, 1
			if z == 0 then -- the halo is soft across; the core stays solid (a stretched glow fades at both ends: invisible)
				b.Texture, b.TextureMode = TEX.glow, Enum.TextureMode.Stretch
			end
			b.ZOffset = z
			b.Parent = holder
			return b
		end
		l = { holder = holder, a0 = a0, a1 = a1, core = beam(0.1), halo = beam(0) }
	end
	l.cfg, l.t0, l.life, l.follow, l.followTo = c, os.clock(), c.life * (lifeK or 1) * slow(), follow, followTo
	l.holder.CFrame = CFrame.new(from)
	l.a0.WorldPosition, l.a1.WorldPosition = from, to
	l.core.Color, l.halo.Color = ColorSequence.new(c.core), ColorSequence.new(c.halo)
	for _, b in { l.core, l.halo } do
		b.LightEmission, b.LightInfluence, b.Brightness = c.glow, 1 - c.glow, 1 + 0.3 * c.glow
	end
	l.holder.Parent = Fx.folder
	table.insert(lines, l)
end

local function stepLines()
	local now = os.clock()
	for i = #lines, 1, -1 do
		local l = lines[i]
		local c = l.cfg
		local u = (now - l.t0) / l.life
		if u >= 1 then
			l.holder.Parent = nil
			table.insert(spareLines, l)
			table.remove(lines, i)
			continue
		end
		if l.follow then
			-- our own line starts at the gun's muzzle every frame (user 2026-12-08: a world-fixed start was left behind
			-- when turning / strafing, so the tracer seemed to come from out of view, not from the gun)
			l.a0.WorldPosition = l.follow()
		end
		if l.followTo then
			l.a1.WorldPosition = l.followTo()
		end
		local e = 1 - (1 - u) ^ 2 -- fast spread, slow end
		local w = c.w0 + (c.w1 - c.w0) * e
		l.halo.Width0, l.halo.Width1 = w * 0.12, w -- thin at the muzzle (right in front of the camera)
		l.halo.Transparency = NumberSequence.new(c.haloT + (1 - c.haloT) * u)
		local cw = 0.022 * (1 - u)
		l.core.Width0, l.core.Width1 = cw * 0.3, cw
		l.core.Transparency = NumberSequence.new(math.min(1, u * 2.2))
	end
end

-- a short light flash on the room at a hit (pooled PointLights, faded here)
local LIGHTS = 4
local lightPool = {} -- { att, light, t0, life, peak }
for _ = 1, LIGHTS do
	local att = Instance.new("Attachment")
	att.Parent = sparkHost
	local l = Instance.new("PointLight")
	l.Shadows, l.Enabled = false, false
	l.Parent = att
	table.insert(lightPool, { att = att, light = l, t0 = 0, life = 0, peak = 0 })
end
local lightNext = 1
local function flashLight(pos: Vector3, color: Color3, range: number, peak: number, life: number)
	local f = lightPool[lightNext]
	lightNext = lightNext % LIGHTS + 1
	f.att.WorldPosition = pos
	f.light.Color, f.light.Range, f.light.Brightness, f.light.Enabled = color, range, peak, true
	f.t0, f.life, f.peak = os.clock(), life * slow(), peak
end
local function stepLights()
	local now = os.clock()
	for _, f in lightPool do
		if f.light.Enabled then
			local u = (now - f.t0) / f.life
			if u >= 1 then
				f.light.Enabled = false
			else
				f.light.Brightness = f.peak * (1 - u) ^ 2
			end
		end
	end
end

RunService.RenderStepped:Connect(function(dt)
	stepLights()
	if #flying > 0 then
		stepStreaks()
	end
	if #lines > 0 then
		stepLines()
	end
	stepSparks(dt)
end)

----------------------------------------------------------------------------------------------------------------------
-- sounds, throttled per kind (an SMG's 12 shots a second would stack the layer into a drone)
local heardAt = {}
local function sound(name: string, gap: number, at)
	local now = os.clock()
	if now - (heardAt[name] or 0) < gap then
		return
	end
	heardAt[name] = now
	Sfx.play(name, at)
end

local SHOT_SOUND = { Ice = "ElemIceShot", Electric = "ElemElecShot", Fire = "ElemFireShot", Metal = "ElemMetalShot" }
local HIT_SOUND = { Ice = "ElemIceHit", Electric = "ElemElecHit", Fire = "ElemFireHit", Metal = "ElemMetalHit" }

local boltAt = 0
local function shotLook(el: string, from: Vector3, to: Vector3, near: boolean, follow: (() -> Vector3)?,
	followTo: (() -> Vector3)?, lifeK: number?)
	streak(el, from, to, follow, followTo)
	if not near then
		return
	end
	if el == "Electric" then
		local now = os.clock()
		if now - boltAt >= 0.09 then
			boltAt = now
			Lightning.bolt(function()
				return follow and follow() or from, followTo and followTo() or to
			end, { color = ELEC_BODY, time = 0.08, width = 0.3, forks = 0 })
		else
			line(el, from, to, follow, followTo, lifeK)
		end
	else
		line(el, from, to, follow, followTo, lifeK)
		if el == "Fire" and Quality.scale() > 0.5 then
			-- embers shed along the heat line
			local d = to - from
			local len = d.Magnitude
			for k = 1, math.clamp(math.floor(len / 12), 0, 3) do -- (not the first 8 studs: big stars in your face)
				Fx.burst(T.Fire.drift, from + d * rng:NextNumber(math.min(8 / len, 0.9), 0.95), Vector3.yAxis, 1)
			end
		end
	end
end

-- a small burst at the muzzle on top of the gun's own flash
local function muzzle(el: string, at: Vector3, dir: Vector3)
	if el == "Ice" then
		Fx.burst(T.Ice.muzzle, at, dir, 2)
	elseif el == "Electric" then
		Fx.burst(T.ElectricMuzzle, at, dir, 2) -- (the kit's sparks were big stars by the slide)
	elseif el == "Fire" then
		Fx.burst(T.Fire.muzzle, at, dir, 2) -- tiny glints only (user: muzzle bits 'not noticeable')
	end
end

-- one element impact (on a body or the world)
function ElementFX.impact(el: string, pos: Vector3, normal: Vector3, body: boolean?)
	local t = T[el]
	if not t then
		return
	end
	-- sprites as big as the hit sit off a wall / floor by about their radius, or the surface cuts them flat
	local off = pos + normal * (body and 0.15 or 0.6)
	if el == "Ice" then
		Fx.burst(t.flare, off, normal, 1)
		Fx.burst(t.shards, pos, normal, body and 4 or 6)
		Fx.burst(t.flakes, pos, normal, 3)
		Fx.burst(t.puff, off, normal, 1)
	elseif el == "Electric" then
		Fx.burst(t.flare, off, normal, 1)
		Fx.burst(t.forks, pos, normal, 1)
		Fx.burst(t.sparks, pos, normal, body and 3 or 5)
	elseif el == "Fire" then
		Fx.burst(t.flash, off, normal, 1)
		Fx.burst(t.bloom, off, normal, 1)
		Fx.burst(t.puffs, off, normal, body and 2 or 3)
		Fx.burst(t.embers, pos + normal * 0.15, normal, body and 4 or 6)
		if not body then -- (on a body the smoke read as a black hole in the chest)
			Fx.burst(t.smoke, off, normal, 1)
		end
		flashLight(off, FIRE, 9, 2.2, 0.16)
	elseif el == "Metal" then
		Fx.burst(t.flare, off, normal, 1)
		fling(pos + normal * 0.1, (normal * 0.3 + Vector3.yAxis * 0.5).Unit, body and 2 or 4) -- up + aside, not back at the eye
		if not body then
			Fx.burst(t.chips, pos, normal, 3)
			Fx.burst(t.dust, pos, normal, 1)
		end
	end
	sound(HIT_SOUND[el], 0.07, pos)
end

-- where our own round leaves: the viewmodel gun's Muzzle (GunFX knows it once it has equipped one), else a point low
-- right of the eye (a trail from the eye itself is seen end-on: invisible)
local function ownMuzzle(gun: string): Vector3?
	if KnifeSlot.isBlade(gun) then -- a blade's "muzzle" is its tip
		local arms = workspace.CurrentCamera:FindFirstChild("Arms")
		local held = arms and arms:FindFirstChild(gun)
		local tip = held and held:FindFirstChild("Tip", true)
		if tip and tip:IsA("Attachment") then
			return tip.WorldPosition
		end
	end
	local at = require(script.Parent.GunFX).muzzleAt()
	if at then
		return at
	end
	local cam = workspace.CurrentCamera
	local model = cam:FindFirstChild("Arms") and cam.Arms:FindFirstChild(gun)
	local m = model and model:FindFirstChild("Muzzle", true)
	if m and m:IsA("Attachment") then
		return m.WorldPosition
	end
	return (cam.CFrame * CFrame.new(0.45, -0.4, -1.4)).Position
end

-- our own shot (Combat/Gun, after the Fire remote): shots = { {dir, hit, hitPos, ...} }, results = the first casts
-- ONE tracer per trigger pull (user 2026-12-07: a Patriot burst drew 3 "in random directions ... dont do so many
-- tracers"): the round nearest the crosshair, and at most one per TRACER_GAP (a burst / full-auto stream = one line)
local TRACER_GAP = 0.25
local tracerAt = setmetatable({}, { __mode = "k" }) -- shooter -> os.clock() of their last element tracer

local function endOf(s, origin: Vector3, range: number): Vector3
	-- the furthest zombie the round carried into (Metal's pierce), else the first hit, else out to range
	local to = typeof(s[3]) == "Vector3" and s[3] or origin + s[1] * range
	for k = 1, 4 do
		if typeof(s[3 + 2 * k]) == "Vector3" then
			to = s[3 + 2 * k]
		end
	end
	return to
end

function ElementFX.own(gun: string, origin: Vector3, shots)
	local el = ElementFX.of(player, gun)
	if not el or not shots[1] then
		if not el then
			require(script.Parent.Tracer).own(gun, origin, shots) -- a plain gun: the shared plain tracer
		end
		return
	end
	local clock = os.clock()
	if clock - (tracerAt[player] or -math.huge) >= TRACER_GAP then
		tracerAt[player] = clock
		local look = workspace.CurrentCamera.CFrame.LookVector
		local best, bestDot = shots[1], -2
		for _, s in shots do
			local d = s[1]:Dot(look)
			if d > bestDot then
				best, bestDot = s, d
			end
		end
		local from = ownMuzzle(gun) or origin
		local to = endOf(best, origin, math.min((Weapons[gun] and Weapons[gun].Range) or 200, 300))
		-- point blank (the hit nearer than the muzzle along the aim): no line, it would draw back at the camera
		if (to - origin):Dot(look) > (from - origin):Dot(look) + 0.5 then
			-- the hit end moves along with the camera for the line's short life (user 2026-12-09: "tracers mis align when
			-- hitting floor and appear on sides of screen": a floor hit is 4-8 studs off, so strafing 0.15 s slid it ~25 deg
			-- across the view). Position only: turning still sweeps it with the world, like its impact.
			-- (a near hit's line is short-lived: carried with us, it drifted off its world-fixed impact, review 2026-12-09)
			local cam0 = workspace.CurrentCamera.CFrame.Position
			local d = (to - origin).Magnitude
			shotLook(el, from, to, true, function()
				return ownMuzzle(gun) or from
			end, function()
				return to + (workspace.CurrentCamera.CFrame.Position - cam0)
			end, math.clamp(d / 12, 0.45, 1))
		end
		muzzle(el, from, best[1])
	end
	sound(SHOT_SOUND[el], 0.06)
end

-- someone else's shot (FX/Others): their element look along each tracer, an impact at each end
function ElementFX.shot(shooter: Instance?, gun: string?, from: Vector3, ends): boolean
	local el = ElementFX.of(shooter, gun)
	if not el then
		return false
	end
	local cam = workspace.CurrentCamera.CFrame.Position
	local near = (from - cam).Magnitude < CULL
	local clock = os.clock()
	local line = clock - (tracerAt[shooter :: Instance] or -math.huge) >= TRACER_GAP -- one tracer per pull, as our own
	for i, to in ends do
		if typeof(to) == "Vector3" and i <= 4 then
			if line then
				line = false
				tracerAt[shooter :: Instance] = clock
				shotLook(el, from, to, near)
			end
			if near and (to - cam).Magnitude < CULL then
				local d = (to - from)
				ElementFX.impact(el, to, d.Magnitude > 0.01 and -d.Unit or Vector3.yAxis, false)
			end
		end
	end
	if near then
		sound(SHOT_SOUND[el], 0.1, from)
	end
	return true
end

-- shared with FX/PerkFX (tier II): the impact kits, ballistic sparks, the pooled flash lights, our own muzzle
ElementFX.T, ElementFX.fling, ElementFX.flashLight, ElementFX.muzzle = T, fling, flashLight, ownMuzzle

----------------------------------------------------------------------------------------------------------------------
-- arcs between zombies (Services/Elements): the bolt rides both bodies; the struck one crackles a moment. Chain
-- Lightning (tier II) hops are fatter with an extra fork, so the chain reads as a step up from the tier I arc.
local crawlAt = {} -- zombie -> os.clock() of its last body crawl
local crawls = 0
Net.on("ZombieFX", function(data)
	if type(data) ~= "table" or data.kind ~= "Arc" then
		return
	end
	local a, b = data.from, data.to
	if typeof(a) ~= "Instance" or typeof(b) ~= "Instance" or not a:IsA("BasePart") or not b:IsA("BasePart") then
		return
	end
	local cam = workspace.CurrentCamera.CFrame.Position
	if (b.Position - cam).Magnitude > CULL then
		return
	end
	Lightning.bolt(function()
		return a.Position, b.Position
	end, { color = ELEC_BODY, time = data.chain and 0.3 or 0.24, width = data.chain and 1 or 0.7, forks = data.chain and 2 or 1,
		lamp = data.chain == 1 })
	local kit = T.Electric
	Fx.burst(kit.flare, b.Position, Vector3.yAxis, 1)
	Fx.burst(kit.forks, b.Position, Vector3.yAxis, 1)
	Fx.burst(kit.sparks, b.Position, Vector3.yAxis, 3)
	local model = data.b
	local now = os.clock()
	if typeof(model) == "Instance" and model:IsA("Model") and crawls < Quality.cap(3, 1) and now - (crawlAt[model] or 0) > 0.6 then
		crawlAt[model] = now
		crawls += 1
		Lightning.body(model, kit, ELEC_BODY, 0.4)
		task.delay(0.45, function()
			crawls -= 1
			crawlAt[model] = nil
		end)
	end
	sound("ElemArc", 0.08, b.Position)
end)

return ElementFX
