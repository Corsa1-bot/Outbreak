-- Vault Cell tier II perk effects (user 2026-12-08: "flashy, good vfx a good build up onto the tier1 effects without
-- diminishing tier1"). Server side: Services/ElementPerks + Services/Elements fire ZombieFX { kind = ... }. The tier I
-- look (FX/ElementFX shots + World/ElementStatus bodies) keeps running underneath; these are the bigger beats on top,
-- in the same hue families. Each is a short timeline: flash -> burst -> ring rolling out -> linger.
--   Shatter: a frozen body bursts: white flare, ice chunks tumbling out, shard spray, a frost ring rolling over the
--     floor, frost lances (ice bolts) into every zombie it caught, cold light, mist.
--   Nova: an empty reload: a frost disc floods out under the player, a shock ring, a ring of ice spikes punching up out
--     of the floor at the freeze radius (they hold, then sink), mist + flakes round the rim.
--   Discharge (Overcharge): a violet flash, a fat bolt into each zombie it hit + bolts striking the floor round it, a
--     shock ring, sparks, a strobing light. Build-up: our gun's muzzle crackles more and more as Charge_<gun> fills.
--   Static: a quick bolt from the holder's chest into the zombie it zaps; the holder's body / our muzzle crackles idly.
--   Napalm: burning fuel on the floor for its life: a glowing puddle, flames + embers + smoke off it, firelight.
--   Wildfire: a fireball arcing from a burning zombie to the one it lights, a flame burst where it lands.
--   Ricochet: a spark flare off the wall + a white-hot streak into the zombie, sparks flung off.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local KnifeSlot = require(ReplicatedStorage.Shared.Modules.KnifeSlot)
local Vault = require(ReplicatedStorage.Shared.Config.VaultCell)
local Gunsmith = require(ReplicatedStorage.Shared.Modules.Gunsmith)
local Fx = require(script.Parent.Fx)
local Sfx = require(script.Parent.Sfx)
local Quality = require(script.Parent.Quality)
local Lightning = require(script.Parent.Lightning)
local ElementFX = require(script.Parent.ElementFX)
local Net = require(script.Parent.Parent.Net)

local PerkFX = {}
local player = Players.LocalPlayer
local rng = Random.new()

local WHITE = Color3.new(1, 1, 1)
local ICE, ICE_BODY, ICE_DEEP = Vault.Elements.Ice.Color, Color3.fromRGB(80, 196, 255), Color3.fromRGB(150, 214, 255)
local ELEC, ELEC_BODY = Vault.Elements.Electric.Color, Color3.fromRGB(128, 84, 255)
local FIRE, FIRE_HOT, FIRE_DEEP = Color3.fromRGB(255, 112, 30), Color3.fromRGB(255, 220, 150), Color3.fromRGB(150, 40, 12)
local METAL_HOT = Color3.fromRGB(255, 236, 200)
local ANY = NumberRange.new(0, 360)
local GRID4, ONESHOT = Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.OneShot
local CULL = 170
local TEX = {
	glow = "rbxassetid://16171607099",
	flare = "rbxassetid://10598374841",
	wisps = "rbxassetid://13013256540",
	darkSmoke = "rbxassetid://126533699507957",
	flake = "rbxassetid://109953014584937",
	shard = "rbxassetid://92335526505778",
	sparkle = "rbxasset://textures/particles/sparkles_main.dds",
	spark = "rbxassetid://124590371473978",
	firePuff = "rbxassetid://15810777518",
	fireBloom = "rbxassetid://10762392932",
	flame = "rbxassetid://13344777062",
	shock = "rbxassetid://128003806311039",
	floorIce = "rbxassetid://128307078300343", -- RGBA floor discs (World/VaultCellThemes)
	floorElectric = "rbxassetid://82039502637463",
	floorFire = "rbxassetid://114445036245301",
	splat = "rbxassetid://113958952775450", -- acid_splat: a white puddle, tinted
	ring = "rbxassetid://139032865080266", -- perk_shock_ring.png (tools/fx/perk_tex.py): RGBA, soft ragged rim
}

local function keys(...)
	local list = {}
	for i = 1, select("#", ...), 2 do
		table.insert(list, NumberSequenceKeypoint.new((select(i, ...)), (select(i + 1, ...))))
	end
	return NumberSequence.new(list)
end
local function near(pos: Vector3, far: number?): boolean
	return (pos - workspace.CurrentCamera.CFrame.Position).Magnitude < (far or CULL)
end
local heardAt = {}
local function sound(name: string, gap: number, at)
	local now = os.clock()
	if now - (heardAt[name] or 0) >= gap then
		heardAt[name] = now
		Sfx.play(name, at)
	end
end

----------------------------------------------------------------------------------------------------------------------
-- templates (built once; Fx.burst pools them)
local B = {
	-- ice
	iceFlare = Fx.emitter({ Texture = TEX.flare, LightEmission = 1, LightInfluence = 0, Brightness = 2.4,
		Color = ColorSequence.new(ICE:Lerp(WHITE, 0.55)), Size = keys(0, 3, 0.3, 9, 1, 2), Transparency = keys(0, 0, 1, 1),
		Lifetime = NumberRange.new(0.22, 0.22), Speed = NumberRange.new(0, 0), Rotation = ANY, ZOffset = 1 }),
	shards = Fx.emitter({ Texture = TEX.shard, LightEmission = 0.5, LightInfluence = 0.5, Brightness = 1.8,
		Color = ColorSequence.new(Color3.fromRGB(205, 238, 255)), Size = keys(0, 0.5, 1, 0.25), Lifetime = NumberRange.new(0.7, 1.2),
		Speed = NumberRange.new(16, 30), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -46, 0), Drag = 0.6,
		Rotation = ANY, RotSpeed = NumberRange.new(-500, 500) }),
	needles = Fx.emitter({ Texture = TEX.glow, LightEmission = 1, LightInfluence = 0, Brightness = 2.6, Color = ColorSequence.new(WHITE, ICE),
		Size = keys(0, 0.3, 1, 0), Squash = NumberSequence.new(2), Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(90, 90),
		Lifetime = NumberRange.new(0.25, 0.5), Speed = NumberRange.new(30, 55), SpreadAngle = Vector2.new(180, 180), Drag = 3 }),
	mist = Fx.emitter({ Texture = TEX.wisps, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0.35, LightInfluence = 0.1,
		Color = ColorSequence.new(Color3.fromRGB(228, 246, 255)), Size = keys(0, 2, 1, 6.5), Transparency = keys(0, 0.3, 1, 1),
		Lifetime = NumberRange.new(1, 1.7), Speed = NumberRange.new(5, 11), SpreadAngle = Vector2.new(180, 180), Drag = 3,
		Rotation = ANY, RotSpeed = NumberRange.new(-40, 40) }),
	groundMist = Fx.emitter({ Texture = TEX.wisps, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0.3, LightInfluence = 0.15,
		Color = ColorSequence.new(Color3.fromRGB(222, 244, 255)), Size = keys(0, 1.5, 1, 5), Transparency = keys(0, 0.35, 1, 1),
		Lifetime = NumberRange.new(1.2, 2), Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(70, 70), Drag = 2,
		Acceleration = Vector3.new(0, -1, 0), Rotation = ANY, RotSpeed = NumberRange.new(-25, 25) }),
	flakes = Fx.emitter({ Texture = TEX.flake, LightEmission = 1, LightInfluence = 0, Brightness = 1.5, Color = ColorSequence.new(WHITE, ICE),
		Size = keys(0, 0.3, 1, 0.08), Transparency = keys(0, 0.05, 1, 1), Lifetime = NumberRange.new(0.9, 1.6),
		Speed = NumberRange.new(4, 12), SpreadAngle = Vector2.new(180, 180), Drag = 2.5, Acceleration = Vector3.new(0, -3, 0),
		Rotation = ANY, RotSpeed = NumberRange.new(-200, 200) }),
	glints = Fx.emitter({ Texture = TEX.sparkle, LightEmission = 1, LightInfluence = 0, Brightness = 2, Color = ColorSequence.new(WHITE),
		Size = keys(0, 0.4, 1, 0), Lifetime = NumberRange.new(0.3, 0.7), Speed = NumberRange.new(4, 12),
		SpreadAngle = Vector2.new(180, 180), Drag = 4 }),
	-- electric
	elecFlare = Fx.emitter({ Texture = TEX.flare, LightEmission = 1, LightInfluence = 0, Brightness = 2.6,
		Color = ColorSequence.new(ELEC:Lerp(WHITE, 0.45)), Size = keys(0, 4, 0.25, 12, 1, 2), Transparency = keys(0, 0, 1, 1),
		Lifetime = NumberRange.new(0.2, 0.2), Speed = NumberRange.new(0, 0), Rotation = ANY, ZOffset = 1 }),
	elecSparks = Fx.emitter({ Texture = TEX.spark, LightEmission = 1, LightInfluence = 0, Brightness = 3,
		Color = ColorSequence.new(WHITE, ELEC), Size = keys(0, 0.35, 1, 0), Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(90, 90),
		Lifetime = NumberRange.new(0.3, 0.7), Speed = NumberRange.new(18, 40), SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -40, 0), Drag = 1.5 }),
	elecMotes = Fx.emitter({ Texture = TEX.sparkle, LightEmission = 1, LightInfluence = 0, Brightness = 2, Color = ColorSequence.new(WHITE, ELEC),
		Size = keys(0, 0.25, 1, 0), Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(2, 6),
		SpreadAngle = Vector2.new(180, 180), Drag = 2, Acceleration = Vector3.new(0, 2, 0) }),
	elecSmoke = Fx.emitter({ Texture = TEX.wisps, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightInfluence = 1,
		Color = ColorSequence.new(Color3.fromRGB(110, 106, 130)), Size = keys(0, 1.5, 1, 4.5), Transparency = keys(0, 0.6, 1, 1),
		Lifetime = NumberRange.new(1, 1.6), Speed = NumberRange.new(2, 4), SpreadAngle = Vector2.new(180, 180), Drag = 2,
		Acceleration = Vector3.new(0, 2, 0), Rotation = ANY, RotSpeed = NumberRange.new(-30, 30) }),
	-- fire
	fireBloom = Fx.emitter({ Texture = TEX.fireBloom, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid8x8, FlipbookMode = ONESHOT,
		LightEmission = 0.6, LightInfluence = 0, Brightness = 1.4, Color = ColorSequence.new(Color3.fromRGB(255, 180, 130)),
		Size = keys(0, 2.5, 1, 4), Transparency = keys(0, 0, 0.5, 0.2, 1, 1), Lifetime = NumberRange.new(0.55, 0.55),
		Speed = NumberRange.new(1, 1), Rotation = ANY, ZOffset = 0.6 }),
	firePuffs = Fx.emitter({ Texture = TEX.firePuff, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 1, LightInfluence = 0,
		Brightness = 2.6, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, FIRE_HOT), ColorSequenceKeypoint.new(0.35, FIRE),
			ColorSequenceKeypoint.new(1, FIRE_DEEP) }), Size = keys(0, 1, 1, 2.6), Transparency = keys(0, 0.1, 0.7, 0.3, 1, 1),
		Lifetime = NumberRange.new(0.5, 0.8), Speed = NumberRange.new(4, 9), SpreadAngle = Vector2.new(70, 70), Drag = 4,
		Acceleration = Vector3.new(0, 7, 0), Rotation = ANY, RotSpeed = NumberRange.new(-60, 60), ZOffset = 0.5 }),
	embers = Fx.emitter({ Texture = TEX.glow, LightEmission = 1, LightInfluence = 0, Brightness = 2.4,
		Color = ColorSequence.new(Color3.fromRGB(255, 220, 140), Color3.fromRGB(235, 80, 18)), Size = keys(0, 0.12, 1, 0),
		Squash = NumberSequence.new(2.2), Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(90, 90), Lifetime = NumberRange.new(0.5, 1.1),
		Speed = NumberRange.new(8, 18), SpreadAngle = Vector2.new(70, 70), Drag = 2.5, Acceleration = Vector3.new(0, 5, 0) }),
	-- metal
	metalFlare = Fx.emitter({ Texture = TEX.flare, LightEmission = 1, LightInfluence = 0, Brightness = 2.4,
		Color = ColorSequence.new(METAL_HOT), Size = keys(0, 3.2, 1, 0.4), Transparency = keys(0, 0, 1, 1),
		Lifetime = NumberRange.new(0.08, 0.12), Speed = NumberRange.new(0, 0), Rotation = ANY, ZOffset = 1 }),
}

-- living emitters for napalm puddles (cloned per puddle)
local PUDDLE = {
	flame = Fx.emitter({ Texture = TEX.flame, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0.85, LightInfluence = 0,
		Brightness = 1.8, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, FIRE_HOT), ColorSequenceKeypoint.new(0.45, FIRE),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(60, 40, 30)) }), Size = keys(0, 1.3, 0.4, 3, 1, 1),
		Transparency = keys(0, 0.4, 0.15, 0.05, 0.6, 0.4, 0.85, 1, 1, 1), Lifetime = NumberRange.new(0.5, 0.9),
		Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(8, 8), Acceleration = Vector3.new(0, 8, 0), Drag = 1,
		Rotation = NumberRange.new(-15, 15), RotSpeed = NumberRange.new(-25, 25), ZOffset = 0.4,
		Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume }),
	embers = Fx.emitter({ Texture = TEX.sparkle, LightEmission = 1, LightInfluence = 0, Brightness = 2,
		Color = ColorSequence.new(Color3.fromRGB(255, 210, 120), Color3.fromRGB(220, 60, 14)), Size = keys(0, 0.14, 1, 0),
		Lifetime = NumberRange.new(0.9, 1.8), Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(30, 30), Drag = 1.2,
		Acceleration = Vector3.new(0, 5, 0), Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume }),
	smoke = Fx.emitter({ Texture = TEX.darkSmoke, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightInfluence = 1,
		Color = ColorSequence.new(Color3.fromRGB(80, 64, 54), Color3.fromRGB(40, 38, 38)), Size = keys(0, 1.4, 1, 4),
		Transparency = keys(0, 1, 0.2, 0.72, 1, 1), Lifetime = NumberRange.new(1.4, 2.2), Speed = NumberRange.new(2.5, 4),
		SpreadAngle = Vector2.new(12, 12), Acceleration = Vector3.new(0, 2, 0), Rotation = ANY, RotSpeed = NumberRange.new(-20, 20),
		Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume }),
}

----------------------------------------------------------------------------------------------------------------------
-- a tiny timeline runner: anim(life, step(u, dt), done?) every frame until u reaches 1
local anims = {}
local function anim(life: number, step: (number, number) -> (), done: (() -> ())?)
	table.insert(anims, { t0 = os.clock(), life = life, step = step, done = done })
end
local function part(size: Vector3, cf: CFrame): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.CFrame = size, cf
	p.Parent = Fx.folder
	return p
end

-- the floor under a point (the map only), else the point
local floorParams = RaycastParams.new()
floorParams.FilterType = Enum.RaycastFilterType.Exclude
-- (characters live straight in Workspace: the Nova ray from a player's root hit its own legs and the disc floated at
-- waist height, review 2026-12-08. Every character is skipped, and any other body hit is cast past.)
local function floorAt(pos: Vector3, up: number?): (Vector3, Vector3)
	local skip = { Fx.folder, workspace.CurrentCamera, workspace:FindFirstChild("Zombies") or Fx.folder }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(skip, p.Character)
		end
	end
	floorParams.FilterDescendantsInstances = skip
	local from = pos + Vector3.yAxis * (up or 1.5)
	for _ = 1, 3 do
		local hit = workspace:Raycast(from, Vector3.new(0, -14, 0), floorParams)
		if not hit then
			break
		end
		local model = hit.Instance:FindFirstAncestorOfClass("Model")
		if not (model and model:FindFirstChildOfClass("Humanoid")) then
			return hit.Position, hit.Normal
		end
		table.insert(skip, model)
		floorParams.FilterDescendantsInstances = skip
	end
	return pos - Vector3.yAxis * 2.9, Vector3.yAxis -- (no floor found: about a root's height down)
end

-- a glowing image on the floor (SurfaceGui, LightInfluence 0: lessons/vfx "glowing floor graphics"), grows r0 -> r1 in
-- `grow` s, holds, fades out over the last `fade` s of `life`
local function floorImage(pos: Vector3, normal: Vector3, image: string, color: Color3, r0: number, r1: number, grow: number,
	life: number, fade: number, glow: number, spin: number?)
	local p = part(Vector3.new(r0 * 2, 0.05, r0 * 2), Fx.facing(pos + normal * 0.06, normal))
	p.Transparency = 1
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.LightInfluence, gui.Brightness, gui.CanvasSize = Enum.NormalId.Top, 0, glow, Vector2.new(512, 512)
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.Parent = p
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency, img.Image, img.ImageColor3 = 1, image, color
	img.AnchorPoint, img.Position, img.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1)
	img.Rotation = rng:NextNumber(0, 360)
	img.Parent = gui
	local base = p.CFrame
	anim(life, function(u, dt)
		local t = u * life
		local k = math.min(t / grow, 1)
		local r = r0 + (r1 - r0) * (1 - (1 - k) ^ 3)
		p.Size = Vector3.new(r * 2, 0.05, r * 2)
		p.CFrame = base
		img.ImageTransparency = t > life - fade and (t - (life - fade)) / fade or 0
		if spin then
			img.Rotation += spin * dt
		end
	end, function()
		p:Destroy()
	end)
	return p, img
end

-- a ForceField shock ring lying on the floor (VaultRing mesh; colour from VertexColor, > 1 glows hotter)
-- a shock ring rolling out over the floor: the soft RGBA ring image (tools/fx/perk_tex.py) on a floor SurfaceGui. (The
-- ForceField VaultRing mesh ignores alpha: its hard outer circle read as a decal, review 2026-12-08.) The image's rim
-- sits at 0.82 of its radius, so the part is sized r1 / 0.82.
local function shockRing(pos: Vector3, normal: Vector3, color: Color3, gain: number, r0: number, r1: number, life: number)
	if r1 < 1 then
		return
	end
	r0 = math.min(r0, r1 * 0.5)
	floorImage(pos + normal * 0.04, normal, TEX.ring, color, r0 / 0.82, r1 / 0.82, life, life, life * 0.75, gain)
end

-- the radius a flat floor graphic can have round `floor` before the ground steps away from it (> 0.5 studs up or down:
-- a flat disc floated over a ditch / sank into a rise, review 2026-12-08)
-- (0 = not even 1.5 studs fit: skip the disc, keep the rest). The height is the median of the ground 1.5 studs round,
-- not the point itself: a pebble under the centre (+0.6) skipped every Nova disc at the bench (2026-12-08). Returns the
-- radius and the floor to draw on.
local function fit(floor: Vector3, r: number): (number, Vector3)
	local ys = {}
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		table.insert(ys, (floorAt(floor + Vector3.new(math.cos(a), 0, math.sin(a)) * 1.5, 3)).Y)
	end
	table.sort(ys)
	local mid = (ys[4] + ys[5]) / 2
	if math.abs(mid - floor.Y) > 0.5 then
		floor = Vector3.new(floor.X, mid, floor.Z)
	end
	local keep = 0
	local radii = { 1.5, 2.5 }
	for _, f in { 0.35, 0.6, 0.85, 1 } do
		if r * f > 2.5 then
			table.insert(radii, r * f)
		end
	end
	for _, rad in radii do
		if rad > r then
			break
		end
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			local at = floorAt(floor + Vector3.new(math.cos(a), 0, math.sin(a)) * rad, 3)
			if math.abs(at.Y - floor.Y) > 0.5 then
				return keep, floor
			end
		end
		keep = rad
	end
	return keep, floor
end

-- a light that flashes and dies; flicker > 0 strobes it
local function flash(pos: Vector3, color: Color3, range: number, peak: number, life: number, flicker: number?)
	local p = part(Vector3.one * 0.1, CFrame.new(pos))
	p.Transparency = 1
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, peak, false
	l.Parent = p
	anim(life, function(u)
		local f = flicker and (1 - flicker + flicker * rng:NextNumber()) or 1
		l.Brightness = peak * (1 - u) ^ 2 * f
	end, function()
		p:Destroy()
	end)
end

-- solid chunks tumbling out of a point (ice / debris): anchored parts on a hand-rolled ballistic path, spinning,
-- shrinking away at the end (physics parts would collide with players)
local function chunks(pos: Vector3, n: number, make: () -> BasePart, speed: number)
	for _ = 1, Quality.cap(n, 2) do
		local c = make()
		c.CFrame = CFrame.new(pos) -- (made at the origin: it sat at 0,0,0 until its first step, review 2026-12-09)
		local v = (Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(0.4, 1.3), rng:NextNumber(-1, 1))).Unit * speed * rng:NextNumber(0.6, 1.1)
		local spin = CFrame.Angles(rng:NextNumber(-9, 9), rng:NextNumber(-9, 9), rng:NextNumber(-9, 9))
		local at, rot = pos, CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6))
		local size = c.Size
		local life = rng:NextNumber(0.8, 1.2)
		anim(life, function(u, dt)
			v += Vector3.new(0, -60, 0) * dt
			local hit = workspace:Raycast(at, v * dt, floorParams)
			if hit then
				v = (v - 2 * v:Dot(hit.Normal) * hit.Normal) * 0.3
				at = hit.Position + hit.Normal * 0.1
			else
				at += v * dt
			end
			rot = rot:Lerp(rot * spin, math.min(dt * 2, 1))
			c.CFrame = CFrame.new(at) * rot
			c.Size = size * (u < 0.7 and 1 or 1 - (u - 0.7) / 0.3 * 0.9)
		end, function()
			c:Destroy()
		end)
	end
end
local function iceChunk(): BasePart
	local c = part(Vector3.new(rng:NextNumber(0.3, 0.7), rng:NextNumber(0.3, 0.8), rng:NextNumber(0.3, 0.6)), CFrame.new())
	c.Material, c.Color, c.Transparency, c.Reflectance = Enum.Material.Ice, Color3.fromRGB(200, 236, 255), 0.2, 0.1
	return c
end

-- an ice spike punching up out of the floor (a tall CornerWedge reads as a jagged spike), tilted out from `centre`.
-- Fully up it stands 0.85 h above the floor (it used to rest half buried: 1-stud spikes read as pebbles, review 2026-12-09)
local function spike(base: Vector3, normal: Vector3, centre: Vector3, h: number, delay: number, hold: number)
	if normal.Y < 0.7 then
		normal = Vector3.yAxis -- (a rock face's normal laid one sideways under the floor)
	end
	local w = h * rng:NextNumber(0.28, 0.4)
	local s = Instance.new("CornerWedgePart")
	s.Anchored, s.CanCollide, s.CanQuery, s.CanTouch, s.CastShadow = true, false, false, false, false
	s.Material, s.Color, s.Transparency, s.Reflectance = Enum.Material.Ice, Color3.fromRGB(186, 230, 255), 0.12, 0.12
	s.Size = Vector3.new(w, h, w)
	local out = (base - centre) * Vector3.new(1, 0, 1)
	out = out.Magnitude > 0.01 and out.Unit or Vector3.xAxis
	local axis = normal:Cross(out)
	local tilt = CFrame.fromAxisAngle(axis.Magnitude > 0.01 and axis.Unit or Vector3.zAxis, -rng:NextNumber(0.2, 0.5))
	local up = Fx.facing(base, normal) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
	local rest = CFrame.new(up.Position) * tilt * up.Rotation
	s.CFrame = rest * CFrame.new(0, -h * 0.6, 0) -- (centre 0.6 h under: hidden)
	s.Parent = Fx.folder
	local life = delay + 0.12 + hold + 0.45
	anim(life, function(u)
		local t = u * life - delay
		local k
		if t < 0 then
			k = 0
		elseif t < 0.12 then
			k = 1 - (1 - t / 0.12) ^ 3
		elseif t < 0.12 + hold then
			k = 1
		else
			k = 1 - (t - 0.12 - hold) / 0.45
		end
		s.CFrame = rest * CFrame.new(0, -h * 0.6 + h * 0.95 * k, 0)
		s.Transparency = t > 0.12 + hold and 0.12 + 0.88 * (1 - k) or 0.12
	end, function()
		s:Destroy()
	end)
end

----------------------------------------------------------------------------------------------------------------------
-- the effects
local fx = {}

-- Shatter: { pos, radius, targets }
function fx.Shatter(d)
	local pos = d.pos
	if typeof(pos) ~= "Vector3" or not near(pos) then
		return
	end
	local r = tonumber(d.radius) or 11
	local floor, n = floorAt(pos)
	Fx.burst(B.iceFlare, pos, Vector3.yAxis, 1)
	Fx.burst(B.shards, pos, Vector3.yAxis, 22)
	Fx.burst(B.needles, pos, Vector3.yAxis, 18)
	Fx.burst(B.glints, pos, Vector3.yAxis, 14)
	Fx.burst(B.mist, pos, Vector3.yAxis, 5)
	Fx.burst(B.flakes, pos, Vector3.yAxis, 22)
	chunks(pos, 9, iceChunk, 22)
	local fr, flat = fit(floor, r)
	if fr >= 1 then
		floorImage(flat, n, TEX.floorIce, ICE:Lerp(WHITE, 0.3), 0.5, math.min(r * 0.65, fr), 0.25, 2.4, 1.4, 1.2, 4)
	end
	shockRing(flat, n, ICE_BODY, 2.4, 0.5, fr, 0.45)
	shockRing(flat, n, WHITE, 1.6, 0.3, fr * 0.55, 0.3)
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local at, an = floorAt(floor + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(2, 3.5), 2)
		spike(at, an, floor, rng:NextNumber(2.2, 3.4), 0.02 * i, 0.5)
	end
	flash(pos, ICE_BODY, 9, 1.8, 0.35) -- (5 / 22, then 3.2 / 18, washed the whole street blue: review <= +15% frame value)
	-- frost lances into everyone it caught
	if type(d.targets) == "table" then
		for i, t in d.targets do
			if typeof(t) == "Instance" and t:IsA("BasePart") and i <= 8 then
				Lightning.bolt(function()
					return pos, t.Position
				end, { color = ICE_BODY, time = 0.28, width = 0.8, forks = 1 })
				Fx.burst(B.glints, t.Position, Vector3.yAxis, 5)
				Fx.burst(ElementFX.T.Ice.shards, t.Position, Vector3.yAxis, 6)
			end
		end
	end
	sound("PerkShatter", 0.05, pos)
	sound("PerkFrostCrack", 0.1, pos)
end

-- Nova: { pos, radius, freeze } round a player
function fx.Nova(d)
	local pos = d.pos
	if typeof(pos) ~= "Vector3" or not near(pos) then
		return
	end
	local r, fr = tonumber(d.radius) or 14, tonumber(d.freeze) or 7
	local floor, n = floorAt(pos, 0.5)
	local rr, flat = fit(floor, r)
	if rr >= 1 then
		floorImage(flat, n, TEX.floorIce, ICE:Lerp(WHITE, 0.4), 1, rr, 0.35, 3.2, 1.6, 1.3, 3)
	end
	shockRing(flat, n, ICE_BODY, 2.6, 0.5, rr, 0.5)
	shockRing(flat, n, WHITE, 1.8, 0.4, math.min(fr, rr), 0.28)
	Fx.burst(B.iceFlare, floor + n * 1.5, n, 1)
	Fx.burst(B.glints, floor + n, n, 16)
	-- the spike ring at the freeze radius, a looser ring further out; they rise in a wave from the front
	local count = Quality.cap(14, 6)
	for i = 0, count - 1 do
		local a = i / count * math.pi * 2 + rng:NextNumber(-0.12, 0.12)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local base, bn = floorAt(floor + dir * fr * rng:NextNumber(0.85, 1.05), 2)
		spike(base, bn, floor, rng:NextNumber(3, 4.6), fr / 60 + rng:NextNumber(0, 0.04), 0.9)
		Fx.burst(B.groundMist, base, n, 1)
	end
	for i = 0, Quality.cap(9, 3) - 1 do
		local a = (i + 0.5) / 9 * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local base, bn = floorAt(floor + dir * r * rng:NextNumber(0.7, 0.9), 2)
		spike(base, bn, floor, rng:NextNumber(1.8, 2.8), r / 50 + rng:NextNumber(0, 0.06), 0.6)
		Fx.burst(B.flakes, base + n, n, 4)
	end
	Fx.burst(B.mist, floor + n * 0.8, n, 6)
	flash(floor + n * 3, ICE_BODY, 10, 1.8, 0.4)
	sound("PerkNova", 0.2, pos)
	sound("PerkFrostCrack", 0.1, pos)
end

-- Discharge: { pos, radius, targets }
local bodyCrawls = 0
function fx.Discharge(d)
	local pos = d.pos
	if typeof(pos) ~= "Vector3" or not near(pos) then
		return
	end
	local r = tonumber(d.radius) or 12
	local floor, n = floorAt(pos)
	local kit = ElementFX.T.Electric
	Fx.burst(B.elecFlare, pos, Vector3.yAxis, 1)
	Fx.burst(B.elecSparks, pos, Vector3.yAxis, 26)
	Fx.burst(B.elecMotes, pos, Vector3.yAxis, 14)
	Fx.burst(kit.arcs, pos, Vector3.yAxis, 3)
	Fx.burst(B.elecSmoke, floor + n, n, 3)
	local fr, flat = fit(floor, r)
	if fr >= 1 then
		floorImage(flat, n, TEX.floorElectric, ELEC:Lerp(WHITE, 0.2), 1, math.min(r * 0.7, fr), 0.12, 0.9, 0.6, 2.4, 40)
	end
	shockRing(flat, n, ELEC_BODY, 3, 0.5, fr, 0.35)
	flash(pos, ELEC_BODY, 10, 1.8, 0.4, 0.7) -- (6 / 26, then 2.6 / 16 + the bolt lamp, flooded the street violet)
	local first = true
	if type(d.targets) == "table" then
		for i, t in d.targets do
			if typeof(t) == "Instance" and t:IsA("BasePart") and i <= 7 then
				Lightning.bolt(function()
					return pos, t.Position
				end, { color = ELEC_BODY, time = 0.42, width = 1.25, forks = 2, lamp = first, lampRange = 10 })
				first = false
				Fx.burst(kit.flare, t.Position, Vector3.yAxis, 1)
				Fx.burst(kit.sparks, t.Position, Vector3.yAxis, 5)
				local model = t.Parent
				if model and model:IsA("Model") and bodyCrawls < Quality.cap(4, 1) then
					bodyCrawls += 1
					Lightning.body(model, kit, ELEC_BODY, 0.7)
					task.delay(0.75, function()
						bodyCrawls -= 1
					end)
				end
			end
		end
	end
	-- strikes on the floor round it
	for _ = 1, Quality.cap(5, 2) do
		local a = rng:NextNumber(0, math.pi * 2)
		local hit = floorAt(floor + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(r * 0.3, r * 0.85), 3)
		Lightning.bolt(function()
			return pos, hit
		end, { color = ELEC_BODY, time = 0.3, width = 0.8, forks = 1 })
		Fx.burst(kit.sparks, hit, n, 4)
	end
	sound("PerkDischarge", 0.1, pos)
	sound("PerkZap", 0.05, pos)
end

-- Static: { from = the holder's root, to = the zombie's torso }
local staticLampAt = 0
function fx.Static(d)
	local a, b = d.from, d.to
	if typeof(a) ~= "Instance" or typeof(b) ~= "Instance" or not a:IsA("BasePart") or not b:IsA("BasePart") or not near(b.Position, 120) then
		return
	end
	local mine = player.Character and a:IsDescendantOf(player.Character)
	-- our own zaps light the view at most every 0.6 s (one lamp per zap strobed it violet, review 2026-12-08)
	local lamp = mine and os.clock() - staticLampAt >= 0.6
	if lamp then
		staticLampAt = os.clock()
	end
	Lightning.bolt(function()
		-- from our own muzzle in first person (from the chest the bolt starts behind the camera), else the holder's chest
		local from = mine and ElementFX.muzzle(KnifeSlot.real(player) or "") or (a.Position + Vector3.yAxis * 0.8)
		return from, b.Position
	end, { color = ELEC_BODY, time = 0.2, width = mine and 0.5 or 0.75, forks = 1, lamp = lamp, lampRange = 8, thin = mine })
	local kit = ElementFX.T.Electric
	Fx.burst(kit.flare, b.Position, Vector3.yAxis, 1)
	Fx.burst(kit.forks, b.Position, Vector3.yAxis, 1)
	Fx.burst(B.elecSparks, b.Position, Vector3.yAxis, 8)
	sound("PerkStatic", 0.06, b.Position)
end

-- Napalm: { pos, normal, radius, life }
local puddles = {}
function fx.Napalm(d)
	local pos = d.pos
	if typeof(pos) ~= "Vector3" or not near(pos) then
		return
	end
	local n = typeof(d.normal) == "Vector3" and d.normal or Vector3.yAxis
	local r, life = tonumber(d.radius) or 4.5, tonumber(d.life) or 5
	while #puddles >= Quality.cap(10, 3) do
		local old = table.remove(puddles, 1)
		old.cut()
	end
	-- the fuel: a dark wet splat (lit) under a glowing burning disc
	local base = part(Vector3.new(r * 2.2, 0.05, r * 2.2), Fx.facing(pos + n * 0.04, n))
	base.Transparency = 1
	local dec = Instance.new("Decal")
	dec.Face, dec.Texture, dec.Color3, dec.Transparency = Enum.NormalId.Top, TEX.splat, Color3.fromRGB(40, 22, 10), 0.15
	dec.Parent = base
	local _, glowImg = floorImage(pos, n, TEX.splat, Color3.fromRGB(255, 120, 30), 0.4, r, 0.18, life, 0.8, 2.6)
	floorImage(pos, n, TEX.floorFire, FIRE, 0.4, r * 0.85, 0.2, life, 0.9, 1.8, 10)
	-- flames over the whole puddle
	local box = part(Vector3.new(r * 1.5, 0.3, r * 1.5), Fx.facing(pos + n * 0.3, n))
	box.Transparency = 1
	local emit = {}
	for key, rate in { flame = 34 * r / 4.5, embers = 12, smoke = 2.5 } do
		local e = PUDDLE[key]:Clone()
		e.Rate = Quality.cap(rate, 1)
		e.Enabled = true
		e.Parent = box
		emit[key] = e
	end
	-- firelight: one per cluster, 2 lit puddles at most (6 stacked lights turned the ground orange, review 2026-12-08)
	local lit, litCount = true, 0
	for _, o in puddles do
		if o.lit then
			litCount += 1
			if (o.pos - pos).Magnitude < 4.5 then
				lit = false
			end
		end
	end
	lit = lit and litCount < 2
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows, l.Enabled = Color3.fromRGB(255, 130, 50), r * 2.2, 0, false, lit
	l.Parent = box
	local alive = true
	local entry = { pos = pos, lit = lit }
	function entry.cut()
		if not alive then
			return
		end
		alive = false
		entry.lit = false
		for _, e in emit do
			e.Enabled = false
		end
		l.Enabled = false
		dec.Transparency = 1
		glowImg.ImageTransparency = 1
		task.delay(2.5, function()
			box:Destroy()
			base:Destroy()
		end)
		local i = table.find(puddles, entry)
		if i then
			table.remove(puddles, i)
		end
	end
	table.insert(puddles, entry)
	local seed = rng:NextNumber(0, 100)
	anim(life, function(u)
		if not alive then
			return
		end
		local t = u * life
		local k = math.min(t / 0.25, 1) * (t > life - 0.8 and (life - t) / 0.8 or 1)
		l.Brightness = (2 + 0.5 * math.noise(seed, os.clock() * 6)) * k
		dec.Transparency = 0.15 + 0.85 * (1 - k)
		for key, e in emit do
			if key ~= "smoke" then
				e.Rate = Quality.cap(key == "flame" and 34 * r / 4.5 or 12, 1) * k
			end
		end
	end, entry.cut)
	-- the splash it lands with
	Fx.burst(B.fireBloom, pos + n * 0.8, n, 1)
	Fx.burst(B.firePuffs, pos + n * 0.5, n, 5)
	Fx.burst(B.embers, pos + n * 0.3, n, 10)
	flash(pos + n * 1.5, FIRE, 9, 2, 0.3)
	sound("PerkNapalm", 0.12, pos)
end

-- Wildfire: { from, to } burning zombie -> the one it lights
function fx.Wildfire(d)
	local a, b = d.from, d.to
	if typeof(a) ~= "Instance" or typeof(b) ~= "Instance" or not a:IsA("BasePart") or not b:IsA("BasePart") or not near(b.Position, 140) then
		return
	end
	local ball = part(Vector3.one * 0.2, CFrame.new(a.Position))
	ball.Transparency = 1
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, 0.5, 0), Vector3.new(0, -0.5, 0)
	a0.Parent, a1.Parent = ball, ball
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Lifetime, tr.FaceCamera, tr.LightEmission, tr.LightInfluence, tr.Brightness = 0.3, true, 1, 0, 4
	tr.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, FIRE_HOT), ColorSequenceKeypoint.new(0.4, FIRE), ColorSequenceKeypoint.new(1, FIRE_DEEP) })
	tr.Transparency = keys(0, 0, 1, 1)
	tr.WidthScale = keys(0, 1, 1, 0.2)
	tr.Texture = TEX.glow
	tr.Parent = ball
	local puff = B.firePuffs:Clone()
	puff.Rate, puff.Speed, puff.Lifetime, puff.Size = 80, NumberRange.new(0.5, 1.5), NumberRange.new(0.3, 0.5), keys(0, 1.7, 1, 0.5)
	puff.Enabled = true
	puff.Parent = a0
	-- a white-hot core riding the ball
	local core = Fx.emitter({ Texture = TEX.flare, LightEmission = 1, LightInfluence = 0, Brightness = 2.5,
		Color = ColorSequence.new(FIRE_HOT), Size = keys(0, 2.4, 1, 1.2), Transparency = keys(0, 0.1, 1, 1),
		Lifetime = NumberRange.new(0.08, 0.12), Speed = NumberRange.new(0, 0), Rotation = ANY, Rate = 40, LockedToPart = true })
	core.Enabled = true
	core.Parent = ball
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = FIRE, 10, 2, false
	l.Parent = ball
	local from = a.Position
	-- (0.2 s / 1.5 studs high hid the ball behind the bodies, review 2026-12-08)
	local life = math.clamp((b.Position - from).Magnitude / 18, 0.35, 0.6)
	anim(life, function(u)
		local to = b.Parent and b.Position or from
		local p = from:Lerp(to, u) + Vector3.yAxis * math.sin(u * math.pi) * math.max((to - from).Magnitude * 0.4, 2.5)
		ball.CFrame = CFrame.new(p)
	end, function()
		puff.Enabled, core.Enabled = false, false
		local at = ball.Position
		Fx.burst(B.fireBloom, at, Vector3.yAxis, 1)
		Fx.burst(B.firePuffs, at, Vector3.yAxis, 4)
		Fx.burst(B.embers, at, Vector3.yAxis, 8)
		flash(at, FIRE, 8, 1.8, 0.3)
		task.delay(0.45, ball.Destroy, ball)
	end)
	sound("PerkWildfire", 0.1, a.Position)
end

-- Ricochet: { from = Vector3 off the wall, to = the zombie's part }
function fx.Ricochet(d)
	local a, b = d.from, d.to
	if typeof(a) ~= "Vector3" or typeof(b) ~= "Instance" or not b:IsA("BasePart") or not near(a) then
		return
	end
	local to = b.Position
	local dir = (to - a)
	if dir.Magnitude < 0.5 then
		return
	end
	Fx.burst(B.metalFlare, a, -dir.Unit, 1)
	ElementFX.fling(a, (Vector3.yAxis * 0.5 - dir.Unit * 0.3).Unit, 5)
	Fx.burst(ElementFX.T.Metal.chips, a, -dir.Unit, 4)
	-- the streak: a white-hot core + an orange halo, gone in a blink
	local holder = part(Vector3.one * 0.1, CFrame.new(a))
	holder.Transparency = 1
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Parent, a1.Parent = holder, holder
	a0.WorldPosition, a1.WorldPosition = a, to
	local beams = {}
	for i, spec in { { 0.08, METAL_HOT, 0 }, { 0.35, Color3.fromRGB(255, 150, 60), 0.5 } } do
		local bm = Instance.new("Beam")
		bm.Attachment0, bm.Attachment1, bm.FaceCamera, bm.Segments = a0, a1, true, 1
		bm.Width0, bm.Width1 = spec[1], spec[1] * 0.5
		bm.Color, bm.LightEmission, bm.LightInfluence, bm.Brightness = ColorSequence.new(spec[2]), 1, 0, 2
		bm.ZOffset = i == 1 and 0.1 or 0
		bm.Parent = holder
		beams[i] = { bm, spec[3] }
	end
	anim(0.16, function(u)
		a1.WorldPosition = b.Parent and b.Position or to
		for _, e in beams do
			e[1].Transparency = NumberSequence.new(e[2] + (1 - e[2]) * u)
		end
	end, function()
		holder:Destroy()
	end)
	Fx.burst(B.metalFlare, to, dir.Unit, 1)
	ElementFX.fling(to, (Vector3.yAxis * 0.6 + dir.Unit * 0.3).Unit, 3)
	ElementFX.flashLight(a, METAL_HOT, 10, 2.5, 0.12)
	sound("PerkRicochet", 0.05, a)
end

Net.on("ZombieFX", function(data)
	if type(data) == "table" and type(data.kind) == "string" and fx[data.kind] then
		fx[data.kind](data)
	end
end)

----------------------------------------------------------------------------------------------------------------------
-- living looks: Overcharge build-up at our muzzle, the Static field round holders
local crackleAt, staticAt = 0, {}
-- (review 2026-12-08: thin bolts only, no glow / sheet (they swept a fat ribbon over the hand), pointing out along the
-- barrel's forward half and never within 5 deg of the crosshair; one muzzle light per 0.5 s)
local lightAt, lastK = 0, 0
local function muzzleCrackle(gun: string, k: number, rising: boolean)
	local at = ElementFX.muzzle(gun)
	if not at then
		return
	end
	local cam = workspace.CurrentCamera.CFrame
	local fwd = cam.LookVector
	local reach = 0.25 + 0.45 * k
	local to
	for _ = 1, 6 do
		local d = rng:NextUnitVector()
		if d:Dot(fwd) < 0.2 then
			d = (d + fwd * (0.2 - d:Dot(fwd) + rng:NextNumber(0, 0.6))).Unit
		end
		local p = at + d * reach
		local toEye = (p - cam.Position)
		if toEye.Magnitude > 0.8 and toEye.Unit:Dot(fwd) < math.cos(math.rad(5)) then
			to = p
			break
		end
	end
	if not to then
		return
	end
	local kit = ElementFX.T.Electric
	Lightning.bolt(function()
		local m = ElementFX.muzzle(gun) or at
		return m, m + (to - at)
	end, { color = ELEC_BODY, time = 0.09 + 0.06 * k, width = 0.05 + 0.07 * k, forks = 0, thin = true })
	if k > 0.5 then
		Fx.burst(kit.sparks, at, (to - at).Unit, k > 0.85 and 2 or 1)
	end
	local now = os.clock()
	if k > 0.85 and now - lightAt >= 0.5 then
		lightAt = now
		ElementFX.flashLight(at, ELEC_BODY, 6, 1, 0.1)
	end
	if rising then
		sound("PerkCharge", 0.15, nil)
	end
end

-- Studio only: workspace attr DevFxPause = true holds every running timeline and particle (captures)
local studio = RunService:IsStudio()
if studio then
	workspace:GetAttributeChangedSignal("DevFxPause"):Connect(function()
		local scale = workspace:GetAttribute("DevFxPause") and 0 or 1
		for _, e in workspace:GetDescendants() do
			if e:IsA("ParticleEmitter") then
				e.TimeScale = scale
			end
		end
	end)
end
RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	if studio and workspace:GetAttribute("DevFxPause") then
		for _, a in anims do
			a.t0 += dt
		end
		return
	end
	for i = #anims, 1, -1 do
		local a = anims[i]
		local u = (now - a.t0) / a.life
		if u >= 1 then
			table.remove(anims, i)
			a.step(1, dt)
			if a.done then
				a.done()
			end
		else
			a.step(u, dt)
		end
	end
	-- Overcharge: the charge crackles at our muzzle, faster + bigger as it fills (Charge_<gun> 0-1 from the server)
	local gun = KnifeSlot.real(player)
	if type(gun) == "string" then
		local perk = Gunsmith.perk(player, gun, 2)
		if perk == "Overcharge" then
			local k = player:GetAttribute("Charge_" .. gun) or 0 -- (the server drops it after ~3 s without a hit)
			local rising = k > lastK
			lastK = k
			if k >= 0.3 and now >= crackleAt then
				crackleAt = now + (0.45 - 0.37 * (k - 0.3) / 0.7) * rng:NextNumber(0.7, 1.3)
				muzzleCrackle(gun, k, rising)
			end
		elseif perk == "Static" and now >= crackleAt then
			crackleAt = now + rng:NextNumber(0.5, 1)
			muzzleCrackle(gun, 0.35, false)
		end
	end
end)

-- other players carrying a Static gun: small arcs crawl over their body now and then
task.spawn(function()
	local kit = ElementFX.T.Electric
	while true do
		task.wait(0.35)
		for _, p in Players:GetPlayers() do
			local gun = KnifeSlot.real(p)
			local char = p.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if p ~= player and type(gun) == "string" and root and near(root.Position, 80) and Gunsmith.perk(p, gun, 2) == "Static"
				and os.clock() >= (staticAt[p] or 0) then
				staticAt[p] = os.clock() + rng:NextNumber(0.4, 1.1)
				Lightning.body(char, kit, ELEC_BODY, 0.25)
			end
		end
		for p in staticAt do
			if not p.Parent then
				staticAt[p] = nil
			end
		end
	end
end)

-- the kit FX/PerkFX3 (tier III) builds on: same helpers, templates and dispatch table (fx[kind] = draw(data))
PerkFX.kit = {
	fx = fx, anim = anim, part = part, floorAt = floorAt, floorImage = floorImage, shockRing = shockRing, fit = fit,
	flash = flash, chunks = chunks, iceChunk = iceChunk, spike = spike, sound = sound, near = near, keys = keys,
	B = B, TEX = TEX, PUDDLE = PUDDLE, floorParams = floorParams, rng = rng,
	C = { WHITE = WHITE, ICE = ICE, ICE_BODY = ICE_BODY, ICE_DEEP = ICE_DEEP, ELEC = ELEC, ELEC_BODY = ELEC_BODY, FIRE = FIRE,
		FIRE_HOT = FIRE_HOT, FIRE_DEEP = FIRE_DEEP, METAL_HOT = METAL_HOT },
}

return PerkFX
