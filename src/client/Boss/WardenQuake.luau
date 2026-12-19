-- THE WARDEN's KEY QUAKE (P3 shockwave): VFX + sound (server: Zombie/Bosses/Warden quake(); pose: BossPose QUAKE).
-- Reworked 2026-12-14 (user: "the ground smash is great but the actual ability is too slow and doesnt have enough vfx,
-- wow factor"): ONE explosive beat (WindUp 1.2, was 2.4), the impact kept, everything round it layered (dawn-vfx 1b).
-- Clip time ct = server time since the warn (e.at); S = QuakeSlam 1.2. Charge k = ((ct - 0.1) / 0.88)^1.6.
-- ANTICIPATION 0-0.16  he snaps the club into both hands and drops into a crouch. The three lines RIP out from the impact
--             spot (dark lane + molten seam + soft glow bed, full length by 0.3 s), a deep growl + rubble grind, the
--             ambience hushes, the lamps start to sag.
-- BUILD 0.16-0.98  the heave: the club CHARGES in layers: hot shell (Highlight) -> white-hot inner glow -> energy
--             filaments crawling grip -> tip -> wide molten haze; a flare swelling at the bit, arcs crawling up the
--             shaft (<= 3, Poisson 2 -> 18/s), sparks dripping off it, embers, motes drawn INTO the bit; a light on the
--             room from the bit; dust lifting off the floor round him and pebbles rising; the lamps dim, tint deep
--             molten and stutter -> strobe; a reverse wind-suck riser; camera tremble near. Lines lock at 0.6 (hot flash).
-- PEAK 0.98-1.2  the club at full glow, the lamps drawn nearly out (the breath before the hit), FOV pulls in.
-- CLIMAX 1.2  the slam (kept as the user liked it: flare, flash, shock ring, air ring, chunks, sparks, cracks, boom +
--             clank, kick + FOV) + a white-hot inner ring, a wide dust ring, a dust wall rolling out, a big flare card,
--             floor slabs, a molten splash, an ember column, the pebbles flung out, a glowing crater rim, plaster off the
--             ceiling, a decaying shake by distance, the lamps surge then buzz back.
-- RELEASE 1.2-~3.1  each line TEARS open at Speed 30: a zig-zag white-hot fissure + forks over a glow bed and a dark
--             scorched lip, rock slabs heaved up along its edges, chunks / dust / sparks / keys at the front, a light
--             riding the front, embers + heat haze rising behind it, a rolling crumble.
-- LINGER ~4.5  fissures cool white -> molten -> dark red -> a black scar that fades, slabs settle, embers thin out.
-- Budget: pooled fissure pieces + slabs + arcs; <= 3 arcs alive; per-frame charge work + particles culled past FAR;
-- the Particles setting drops the emitters (lines, fissures, lights, sounds stay: they are the gameplay read).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Fx = require(script.Parent.Parent.FX.Fx)
local DustPuff = require(script.Parent.Parent.FX.DustPuff)
local Quality = require(script.Parent.Parent.FX.Quality)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Settings = require(script.Parent.Parent.Settings)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Kit = require(script.Parent.Kit)
local Room = require(script.Parent.Room)
local Impacts = require(script.Parent.Impacts)
local Pose = require(ReplicatedStorage.Shared.Modules.BossPose)

local Quake = {}
local rng = Kit.rng
local TEX = Kit.TEX
local SOFT = "rbxassetid://102261162149236" -- box_beam3 (tools/fx/box_tex.py): soft across, grey on black
local MOLTEN = Color3.fromRGB(255, 120, 40)
local WHITEHOT = Color3.fromRGB(255, 226, 180)
local HOTCORE = Color3.fromRGB(255, 176, 84)
local DEEP = Color3.fromRGB(255, 84, 28) -- the room tint (lerp >= 0.8: lessons/vfx)
local EMBERRED = Color3.fromRGB(150, 36, 12)
local SCAR = Color3.fromRGB(16, 8, 4)
local STONE = Color3.fromRGB(86, 80, 72)
local BRASSC = Color3.fromRGB(176, 141, 72)
-- THE DIRECTOR (Map 3, BossKind "Director") swings a ripped reactor cable, not a key: the same beat in cold reactor cyan
-- (the coupling head ARCS instead of glowing white-hot, the cracks run electric cyan-white, sparks are cyan; never warm or
-- red). Every colour below goes through a palette P: WARM = the Warden exactly as before, COLD = the Director.
local WARM = { cold = false, white = WHITEHOT, molten = MOLTEN, core = HOTCORE, deep = DEEP, ember = EMBERRED,
	arcHot = Color3.fromRGB(255, 246, 222), ring = Color3.fromRGB(255, 170, 110), air = Color3.fromRGB(220, 200, 180),
	grade = Color3.fromRGB(255, 226, 196) }
local COLD = { cold = true, white = Color3.fromRGB(222, 250, 255), molten = Color3.fromRGB(34, 220, 255),
	core = Color3.fromRGB(140, 238, 255), deep = Color3.fromRGB(16, 132, 210), ember = Color3.fromRGB(14, 52, 96),
	arcHot = Color3.fromRGB(236, 252, 255), ring = Color3.fromRGB(150, 228, 255), air = Color3.fromRGB(196, 222, 236),
	grade = Color3.fromRGB(205, 238, 255) }
local function palette(boss): any
	return (typeof(boss) == "Instance" and boss:GetAttribute("BossKind") == "Director") and COLD or WARM
end
local FAR = 160 -- particles / per-frame charge work off past this (camera distance)

local quakes = {} -- boss -> the wind-up being drawn

local function flat(v: Vector3): Vector3
	return v * Vector3.new(1, 0, 1)
end

local function particles(): boolean
	return Settings.get("Particles") ~= false
end

local function seq(...)
	return Kit.seq(...)
end

-- A light made at Brightness 0 and driven up later stayed DARK (Future lighting, Studio 2026-12-14: b 2 on the club lit
-- nothing until Enabled was toggled): start it a hair on and toggle it once the next frames
local function wake(l: Light): Light
	for _, at in { 0.05, 0.3 } do
		task.delay(at, function()
			if l.Parent then
				l.Enabled = false
				task.wait()
				l.Enabled = true
			end
		end)
	end
	return l
end

local function cseq(...)
	local a = { ... }
	local k = {}
	for i = 1, #a, 2 do
		table.insert(k, ColorSequenceKeypoint.new(a[i], a[i + 1]))
	end
	return ColorSequence.new(k)
end

-- ---------------------------------------------------------------- templates
local embers = Kit.emitter({
	Texture = TEX.needle,
	Color = ColorSequence.new(WHITEHOT, MOLTEN),
	LightEmission = 1, LightInfluence = 0,
	Size = NumberSequence.new(0.09, 0.02),
	Squash = NumberSequence.new(-0.6),
	Orientation = Enum.ParticleOrientation.VelocityParallel,
	Rotation = NumberRange.new(90),
	Lifetime = NumberRange.new(0.4, 0.8),
	Speed = NumberRange.new(2, 5),
	SpreadAngle = Vector2.new(60, 60),
	Acceleration = Vector3.new(0, 6, 0),
	Drag = 1.5,
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
	Rate = 0,
})
-- the bit's head as a VOLUME (dawn-vfx 1b), inside out, each fading into the next: white core flare < hot inner glow <
-- big soft halo < a slow-turning flare star < heat haze rising off it. (ZOffset >= 1: the bit rides up against the
-- ceiling, the halo would cut flat on it; user 2026-12-14 "the glow is still a small dot on the club")
local tipCore = Kit.emitter({
	Texture = TEX.flare,
	Color = ColorSequence.new(WHITEHOT),
	LightEmission = 1, LightInfluence = 0,
	Size = NumberSequence.new(1),
	Transparency = seq(0, 0.1, 1, 1),
	Lifetime = NumberRange.new(0.1, 0.14),
	Speed = NumberRange.new(0),
	Rotation = NumberRange.new(0, 360),
	LockedToPart = true,
	ZOffset = 2,
	Brightness = 6,
	Rate = 0,
})
local SMOKE = "rbxasset://textures/particles/smoke_main.dds" -- (a soft round blob: additive = a glow ball)
local tipInner = Kit.emitter({
	Texture = SMOKE,
	Color = ColorSequence.new(WHITEHOT, HOTCORE),
	LightEmission = 1, LightInfluence = 0,
	Size = NumberSequence.new(2),
	Transparency = seq(0, 0.3, 0.5, 0.35, 1, 1),
	Lifetime = NumberRange.new(0.16, 0.22),
	Speed = NumberRange.new(0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-90, 90),
	LockedToPart = true,
	ZOffset = 1.6,
	Brightness = 3,
	Rate = 0,
})
local tipHalo = Kit.emitter({
	Texture = SMOKE,
	Color = ColorSequence.new(HOTCORE, DEEP),
	LightEmission = 1, LightInfluence = 0,
	Size = NumberSequence.new(2),
	Transparency = seq(0, 0.5, 0.5, 0.58, 1, 1),
	Lifetime = NumberRange.new(0.22, 0.3),
	Speed = NumberRange.new(0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-40, 40),
	LockedToPart = true,
	ZOffset = 1.2,
	Brightness = 2.2,
	Rate = 0,
})
local tipStar = Kit.emitter({ -- the slow-turning flare: long-lived, few, big
	Texture = TEX.flare,
	Color = ColorSequence.new(HOTCORE, MOLTEN),
	LightEmission = 1, LightInfluence = 0,
	Size = NumberSequence.new(4),
	Transparency = seq(0, 1, 0.3, 0.55, 0.7, 0.6, 1, 1),
	Lifetime = NumberRange.new(0.7, 0.9),
	Speed = NumberRange.new(0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-24, 24),
	LockedToPart = true,
	ZOffset = 1.4,
	Brightness = 2,
	Rate = 0,
})
local tipHaze = Kit.emitter({ -- heat haze curling up off the bit, lit from inside
	Texture = TEX.wisps,
	Color = ColorSequence.new(MOLTEN, Color3.fromRGB(110, 46, 20)),
	LightEmission = 0.7, LightInfluence = 0,
	Size = seq(0, 1.5, 1, 5),
	Transparency = seq(0, 1, 0.25, 0.6, 1, 1),
	Lifetime = NumberRange.new(0.6, 0.9),
	Speed = NumberRange.new(1, 2.5),
	SpreadAngle = Vector2.new(180, 180),
	Acceleration = Vector3.new(0, 7, 0),
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-40, 40),
	ZOffset = 1,
	Rate = 0,
}, "4x4")
-- embers spiralling up round him: rise off a ring; the host turns, LockedToPart carries them round (a spiral)
local swirl = Kit.emitter({
	Texture = TEX.flare,
	Color = cseq(0, WHITEHOT, 0.3, HOTCORE, 1, DEEP),
	LightEmission = 1, LightInfluence = 0,
	Size = seq(0, 0.9, 0.7, 0.7, 1, 0), -- (the flare card is mostly its centre: 0.35 read as nothing at 25 studs)
	Transparency = seq(0, 1, 0.1, 0, 0.8, 0.2, 1, 1),
	Lifetime = NumberRange.new(1.1, 1.6),
	Speed = NumberRange.new(0.3, 1),
	EmissionDirection = Enum.NormalId.Top,
	Acceleration = Vector3.new(0, 9, 0),
	Drag = 0.6,
	Shape = Enum.ParticleEmitterShape.Cylinder,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
	LockedToPart = true,
	Brightness = 3,
	Rate = 0,
})
-- dust + grit drawn in off a wide ring toward his feet (Cylinder surface, inward)
local suckDust = Kit.emitter({
	Texture = TEX.mist,
	Color = ColorSequence.new(Color3.fromRGB(132, 120, 104)),
	LightInfluence = 0.8,
	Size = seq(0, 3.2, 1, 1.2),
	Transparency = seq(0, 1, 0.25, 0.35, 0.8, 0.45, 1, 1),
	Lifetime = NumberRange.new(0.9, 1.2),
	Speed = NumberRange.new(7, 10),
	EmissionDirection = Enum.NormalId.Top,
	Acceleration = Vector3.new(0, 2.5, 0),
	Shape = Enum.ParticleEmitterShape.Cylinder,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
	ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-40, 40),
	Rate = 0,
}, "2x2")
local suckGrit = Kit.emitter({
	Texture = TEX.mist,
	Color = ColorSequence.new(Color3.fromRGB(58, 50, 42)),
	LightInfluence = 1,
	Size = seq(0, 0.4, 1, 0.25),
	Transparency = seq(0, 0, 0.85, 0, 1, 1),
	Lifetime = NumberRange.new(0.7, 0.9),
	Speed = NumberRange.new(10, 14),
	EmissionDirection = Enum.NormalId.Top,
	Acceleration = Vector3.new(0, 6, 0),
	Shape = Enum.ParticleEmitterShape.Cylinder,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
	ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
	Rotation = NumberRange.new(0, 360),
	Rate = 0,
}, "2x2")
-- motes drawn into the bit off a sphere round it (power being pulled in)
local motes = Kit.emitter({
	Texture = TEX.needle,
	Color = ColorSequence.new(MOLTEN, WHITEHOT),
	LightEmission = 1, LightInfluence = 0,
	Size = seq(0, 0.06, 1, 0.11),
	Squash = NumberSequence.new(-1),
	Transparency = seq(0, 1, 0.3, 0.25, 1, 0),
	Orientation = Enum.ParticleOrientation.VelocityParallel,
	Rotation = NumberRange.new(90),
	Lifetime = NumberRange.new(0.22, 0.26),
	Speed = NumberRange.new(14, 15),
	Shape = Enum.ParticleEmitterShape.Sphere,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
	ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
	LockedToPart = true,
	Rate = 0,
})
-- dust lifting off the floor round him while he draws power (lit warm by the club light)
local lift = Kit.emitter({
	Texture = TEX.mist,
	Color = ColorSequence.new(Color3.fromRGB(124, 116, 104)),
	LightInfluence = 0.85,
	Size = seq(0, 1.2, 1, 3.6),
	Transparency = seq(0, 1, 0.25, 0.7, 1, 1),
	Lifetime = NumberRange.new(1.1, 1.7),
	Speed = NumberRange.new(0.8, 2.4),
	EmissionDirection = Enum.NormalId.Top,
	Acceleration = Vector3.new(0, 1.6, 0),
	Drag = 1,
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-20, 20),
	Rate = 0,
}, "2x2")
local dust = Kit.emitter({
	Texture = TEX.mist,
	Color = ColorSequence.new(Color3.fromRGB(120, 112, 100), Color3.fromRGB(84, 78, 70)),
	LightInfluence = 0.9,
	Size = seq(0, 1.4, 1, 5.5),
	Transparency = seq(0, 0.45, 1, 1),
	Lifetime = NumberRange.new(1.2, 2),
	Speed = NumberRange.new(8, 16),
	SpreadAngle = Vector2.new(30, 8),
	Drag = 3,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-25, 25),
}, "2x2")
-- the dust wall rolling out low off the slam (8 bursts round it)
local wall = Kit.emitter({
	Texture = TEX.mist,
	Color = ColorSequence.new(Color3.fromRGB(130, 120, 106), Color3.fromRGB(90, 84, 76)),
	LightInfluence = 0.85,
	Size = seq(0, 1.6, 1, 6.5),
	Transparency = seq(0, 0.4, 0.6, 0.75, 1, 1),
	Lifetime = NumberRange.new(1.0, 1.6),
	Speed = NumberRange.new(26, 40),
	SpreadAngle = Vector2.new(14, 6),
	Drag = 4,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-30, 30),
}, "2x2")
local puff = Kit.emitter({
	Texture = TEX.mist,
	Color = ColorSequence.new(Color3.fromRGB(122, 114, 102)),
	LightInfluence = 0.9,
	Size = seq(0, 1.1, 1, 3.6),
	Transparency = seq(0, 0.5, 1, 1),
	Lifetime = NumberRange.new(0.8, 1.3),
	Speed = NumberRange.new(4, 9),
	SpreadAngle = Vector2.new(50, 50),
	Drag = 3,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-30, 30),
}, "2x2")
local flare = Kit.emitter({
	Texture = TEX.flare,
	Color = ColorSequence.new(WHITEHOT, MOLTEN),
	LightEmission = 1, LightInfluence = 0,
	Size = seq(0, 4, 1, 1),
	Transparency = seq(0, 0.1, 1, 1),
	Lifetime = NumberRange.new(0.12, 0.18),
	Speed = NumberRange.new(0),
})
-- the hit frame's big flash card (only the first ~0.15 s are white: lessons)
local bigFlare = Kit.emitter({
	Texture = TEX.flare,
	Color = cseq(0, Color3.new(1, 1, 1), 0.4, WHITEHOT, 1, MOLTEN),
	LightEmission = 1, LightInfluence = 0,
	Size = seq(0, 11, 1, 4),
	Transparency = seq(0, 0, 1, 1),
	Lifetime = NumberRange.new(0.14, 0.18),
	Speed = NumberRange.new(0),
	ZOffset = 1,
})
-- a column of embers thrown up by the slam
local emberBurst = Kit.emitter({
	Texture = TEX.needle,
	Color = ColorSequence.new(WHITEHOT, MOLTEN),
	LightEmission = 1, LightInfluence = 0,
	Size = NumberSequence.new(0.11, 0.03),
	Squash = NumberSequence.new(-0.8),
	Orientation = Enum.ParticleOrientation.VelocityParallel,
	Rotation = NumberRange.new(90),
	Lifetime = NumberRange.new(0.8, 1.4),
	Speed = NumberRange.new(8, 20),
	SpreadAngle = Vector2.new(35, 35),
	Acceleration = Vector3.new(0, -8, 0),
	Drag = 1.4,
})
-- heat haze off an open fissure: dark smoke lit orange from below, rising slowly
local haze = Kit.emitter({
	Texture = TEX.wisps,
	Color = ColorSequence.new(Color3.fromRGB(150, 70, 34), Color3.fromRGB(60, 54, 50)),
	LightEmission = 0.25, LightInfluence = 0.2,
	Size = seq(0, 0.8, 1, 2.6),
	Transparency = seq(0, 1, 0.2, 0.8, 1, 1),
	Lifetime = NumberRange.new(1.0, 1.6),
	Speed = NumberRange.new(1, 2.5),
	EmissionDirection = Enum.NormalId.Top,
	Acceleration = Vector3.new(0, 1.2, 0),
	Shape = Enum.ParticleEmitterShape.Box,
	ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-20, 20),
	Rate = 0,
}, "4x4")

-- the Director's variants of the templates above: every warm keypoint swapped for its cold twin (made once: Fx.burst
-- pools by template)
local SWAP = {
	[WHITEHOT:ToHex()] = COLD.white, [MOLTEN:ToHex()] = COLD.molten, [HOTCORE:ToHex()] = COLD.core,
	[DEEP:ToHex()] = COLD.deep, [EMBERRED:ToHex()] = COLD.ember,
	[Color3.fromRGB(110, 46, 20):ToHex()] = Color3.fromRGB(16, 56, 90),
	[Color3.fromRGB(150, 70, 34):ToHex()] = Color3.fromRGB(26, 86, 124),
}
local COLDT = {}
for _, t in { embers, tipCore, tipInner, tipHalo, tipStar, tipHaze, swirl, motes, flare, bigFlare, emberBurst, haze } do
	local c = t:Clone()
	local kps = {}
	for _, kp in t.Color.Keypoints do
		table.insert(kps, ColorSequenceKeypoint.new(kp.Time, SWAP[kp.Value:ToHex()] or kp.Value))
	end
	c.Color = ColorSequence.new(kps)
	COLDT[t] = c
end
-- (the Director's hit frame washed a third of the screen white-cyan on his pale coat, review 2026-12-19: his flash card is
-- smaller, never pure white, and his slam flash / screen grade run lower; the Warden's stay as they were)
do
	local c = COLDT[bigFlare]
	c.Color = cseq(0, COLD.white, 0.4, COLD.core, 1, COLD.molten)
	c.Size = seq(0, 4.5, 1, 2)
	c.Transparency = seq(0, 0.35, 1, 1)
	local f = COLDT[flare]
	f.Size = seq(0, 2.6, 1, 0.8)
	f.Transparency = seq(0, 0.25, 1, 1)
end
local function tpl(P, t)
	return P.cold and COLDT[t] or t
end
-- the Director's sparks: cyan spark streaks (upright texture: VelocityParallel + Rotation 90), falling
local zapsQ = Kit.emitter({
	Texture = TEX.spark,
	Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, COLD.white), ColorSequenceKeypoint.new(0.4, COLD.molten),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(20, 90, 170)) }),
	LightEmission = 1, LightInfluence = 0,
	Size = NumberSequence.new(0.22, 0.06),
	Squash = NumberSequence.new(-0.8),
	Orientation = Enum.ParticleOrientation.VelocityParallel,
	Rotation = NumberRange.new(90),
	Lifetime = NumberRange.new(0.25, 0.55),
	Speed = NumberRange.new(10, 26),
	SpreadAngle = Vector2.new(55, 55),
	Acceleration = Vector3.new(0, -60, 0),
	Drag = 1.2,
	Brightness = 2,
})
-- sparks in the palette: Kit.sparks (warm) or a cyan burst (cold)
local function sparks(P, pos: Vector3, count: number, d: Vector3, speed: number, spread: number)
	if P.cold then
		Fx.burst(zapsQ, pos, (d.Magnitude > 1e-3 and d or Vector3.yAxis).Unit, math.ceil(count * 1.5))
	else
		Kit.sparks(pos, count, d, speed, spread)
	end
end

-- ---------------------------------------------------------------- pools
local pools = {} -- name -> { parts }
local function take(name: string, size: Vector3, color: Color3, material: Enum.Material?): Part
	local list = pools[name]
	local p = list and table.remove(list)
	if p then
		p.Size, p.Color, p.Transparency = size, color, 0
		if material then
			p.Material = material
		end
		return p
	end
	return Kit.part(name, size, CFrame.new(), color, material)
end
local function give(p: BasePart)
	local list = pools[p.Name]
	if not list then
		list = {}
		pools[p.Name] = list
	end
	if #list < 220 and p.Parent then
		p.Transparency = 1
		p.CFrame = CFrame.new(0, -500, 0)
		table.insert(list, p)
	else
		p:Destroy()
	end
end

-- a soft glow bed lying on a flat part (SurfaceGui: glows without lighting; bright down the middle, gone at the sides)
local function glowBed(p: BasePart, color: Color3, bright: number)
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.LightInfluence, gui.Brightness, gui.CanvasSize = Enum.NormalId.Top, 0, bright, Vector2.new(64, 64)
	local f = Instance.new("Frame")
	f.Size, f.BorderSizePixel, f.BackgroundColor3 = UDim2.fromScale(1, 1), 0, color
	f.BackgroundTransparency = 0
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.6),
		NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(0.7, 0.6), NumberSequenceKeypoint.new(1, 1) })
	g.Parent = f
	f.Parent = gui
	gui.Parent = p
	p.Transparency = 1
	return gui, f
end

-- ---------------------------------------------------------------- ground lines
-- floor points every stud from `from` along d: follows the floor up a step and DOWN stairs (a crack runs on down a
-- flight; a level strip from his feet floated over every tread: lessons/vfx), stops at a wall
local function drape(from: Vector3, d: Vector3, length: number): { Vector3 }
	local params = Kit.params()
	local pts = {}
	local prev: Vector3? = nil
	for k = 0, math.max(1, math.ceil(length)) do
		local p = from + d * math.min(length, k)
		local y = prev and prev.Y or from.Y
		local r = workspace:Raycast(Vector3.new(p.X, y + 1.6, p.Z), Vector3.new(0, -9.6, 0), params)
		if not r or r.Normal.Y < 0.5 then
			break
		end
		if prev and workspace:Raycast(prev + Vector3.new(0, 1.2, 0), flat(r.Position - prev), params) then
			break
		end
		table.insert(pts, r.Position)
		prev = r.Position
	end
	return pts
end

-- runs of the drape: { a, b, d0 (distance of a along the line), len }; level stretches merge into one piece
local function runs(pts: { Vector3 }): { any }
	local out = {}
	local i = 1
	while i < #pts do
		local j = i + 1
		local dy = pts[j].Y - pts[i].Y
		while j < #pts and math.abs((pts[j + 1].Y - pts[j].Y) - dy) < 0.05 do
			j += 1
		end
		table.insert(out, { a = pts[i], b = pts[j], d0 = i - 1, len = j - i })
		i = j
	end
	return out
end

-- one telegraph line drawn as pieces over its runs: dark lane, glow bed and the molten seam, filled out to `fill` studs
local function heatCol(P, h: number): Color3
	return P.molten:Lerp(P.core, 0.5 * h) -- (the seam only; hotter = wider + more opaque, never yellower: lime on screen)
end
local function drawLine(L, rs, fill: number, width: number, lane: number, glow: number, seamA: number, seamW: number, heat: number, P)
	for n, r in rs do
		local piece = L.pieces[n]
		if not piece then
			local s = take("QuakeLane", Vector3.new(1, 0.04, 1), SCAR)
			local g = Kit.part("QuakeGlow", Vector3.new(1, 0.05, 1), CFrame.new())
			local gui, frame = glowBed(g, P.molten, 3.5)
			local m = take("QuakeSeam", Vector3.new(0.22, 0.05, 1), P.molten, Enum.Material.Neon)
			piece = { lane = s, glow = g, gui = gui, frame = frame, seam = m }
			L.pieces[n] = piece
		end
		local dir = (r.b - r.a)
		local len = dir.Magnitude
		local shown = math.clamp(fill - r.d0, 0, r.len) / math.max(r.len, 1e-3) * len
		piece.lane.Transparency = 1 - lane
		Kit.segment(piece.lane, r.a, r.b, width * 1.1, 0.04)
		if shown > 0.05 then
			local b = r.a + dir.Unit * shown
			Kit.segment(piece.glow, r.a, b, width * 0.9, 0.06)
			piece.frame.BackgroundTransparency = 1 - glow
			piece.frame.BackgroundColor3 = P.molten -- (the bed stays MOLTEN at 3.5: a hotter colour or Brightness 4.7+ read lime-yellow)
			piece.gui.Brightness = 3.5
			Kit.segment(piece.seam, r.a, b, seamW, 0.08)
			piece.seam.Transparency = 1 - seamA
			piece.seam.Color = heatCol(P, heat)
		else
			piece.glow.CFrame = CFrame.new(0, -500, 0)
			piece.seam.Transparency = 1
		end
	end
	for n = #rs + 1, #L.pieces do -- (a shorter drape this time)
		local piece = L.pieces[n]
		piece.lane.Transparency, piece.seam.Transparency = 1, 1
		piece.glow.CFrame = CFrame.new(0, -500, 0)
	end
end

-- the three crack lines on the floor toward you, ripping out from the impact spot in 0.3 s, following his aim until
-- he commits (Commit x WindUp), then a hot flash + clink and a faster pulse until the slam
local function quakeLines(e, q, lag: number)
	local boss = e.boss
	local P = palette(boss)
	local root = boss:FindFirstChild("HumanoidRootPart")
	local n, fan, reach, length, width = e.lines or 3, e.fan or 20, e.reach or 7.2, e.length or 56, e.width or 3.2
	local time, commit = e.time or 1.2, e.commit or 0.5
	local lines = {}
	for i = 1, n do
		lines[i] = { pieces = {}, rs = {} }
	end
	local origin, dir
	local locked = false
	local lastDrape = -1
	q.stopLines = Kit.timeline(time + 0.35, function(_, t)
		local ct = t + lag
		if (ct < time * commit or not origin) and root and root.Parent then
			local look = flat(root.CFrame.LookVector)
			if look.Magnitude > 0.1 then
				local g = Kit.floor(root.Position, 16)
				local feet = g and g.Position or Vector3.new(root.Position.X, e.floor or root.Position.Y, root.Position.Z)
				origin, dir = feet + look.Unit * reach, look.Unit
			end
		elseif not locked and origin then
			locked = true
			lastDrape = -1 -- (one last drape on the locked aim)
			Kit.flash(origin + Vector3.new(0, 1, 0), P.molten, 1.8, 16, 0.3)
			Kit.sound(P.cold and "ArcZap" or "ChainClink", origin, 100, 12, 0.6, 0.8)
		end
		if not origin then
			return
		end
		q.origin, q.dir = origin, dir
		-- re-lay the drapes at most every 0.1 s while aiming (3 x ~56 x 2 rays)
		if lastDrape < 0 or (not locked and ct - lastDrape > 0.1) then
			lastDrape = ct
			for i = 1, n do
				local a = math.rad((i - (n + 1) / 2) * fan)
				local d = CFrame.Angles(0, a, 0) * dir
				lines[i].rs = runs(drape(origin + Vector3.new(0, 0.2, 0), d, length))
			end
		end
		local k = math.clamp(ct / time, 0, 1)
		local fade = ct > time and math.max(0, 1 - (ct - time) / 0.3) or 1
		local rip = math.clamp(ct / 0.3, 0, 1) -- the seam rips out to the end in 0.3 s
		rip = 1 - (1 - rip) ^ 2
		local pulse = 0.5 + 0.5 * math.sin(ct * (10 + 26 * k))
		for i = 1, n do
			local hot = locked
			local heat = (hot and 0.35 or 0) + 0.65 * k * k -- (white-hot by the slam: they glow hotter as the club peaks)
			drawLine(lines[i], lines[i].rs, rip * length + 1, width,
				0.5 * math.min(1, ct / 0.15) * fade, -- dark lane
				math.min(1, 0.35 + 0.45 * pulse * k + 0.25 * heat) * fade, -- glow bed
				math.min(1, 0.45 + 0.35 * pulse * k + 0.3 * heat) * fade, -- seam
				0.2 + 0.2 * heat + 0.06 * pulse * k, heat, P)
		end
	end, function()
		for _, L in lines do
			for _, piece in L.pieces do
				give(piece.lane)
				give(piece.seam)
				piece.glow:Destroy()
			end
		end
	end)
end

-- ---------------------------------------------------------------- arcs crawling up the club + leaping to the floor (pooled, <= 5 alive)
local ARC_N = 7
local arcHost: Part? = nil
local arcs = {}
local function arcBeam(a0, a1, w, color, alpha, z, soft)
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1 = a0, a1
	b.Width0, b.Width1 = w, w
	b.FaceCamera, b.Segments = true, 1
	b.LightEmission, b.LightInfluence = 1, 0
	b.Texture, b.TextureMode = soft and SOFT or "", Enum.TextureMode.Stretch
	b.Color = ColorSequence.new(color)
	b.Transparency = NumberSequence.new(alpha)
	b.Brightness, b.ZOffset = 2, z
	b.Enabled = false
	b.Parent = arcHost
	return b
end
local function arcSet()
	if arcHost and arcHost.Parent then
		return arcs
	end
	arcHost = Kit.part("QuakeArcs", Vector3.one * 0.1, CFrame.new())
	arcHost.Transparency = 1
	table.clear(arcs)
	for k = 1, 5 do
		local z = { atts = {}, hot = {}, core = {}, glow = {}, on = false, w = 1 }
		for i = 0, ARC_N do
			local a = Instance.new("Attachment")
			a.Parent = arcHost
			z.atts[i] = a
		end
		for i = 1, ARC_N do
			z.hot[i] = arcBeam(z.atts[i - 1], z.atts[i], 0.07, Color3.fromRGB(255, 246, 222), 0, 1.1)
			z.core[i] = arcBeam(z.atts[i - 1], z.atts[i], 0.22, HOTCORE, 0.1, 1.05)
			z.glow[i] = arcBeam(z.atts[i - 1], z.atts[i], 0.8, MOLTEN, 0.3, 1, true)
		end
		arcs[k] = z
	end
	return arcs
end
-- the pooled arcs in a palette (set before each charge)
local function arcTint(set, P)
	for _, z in set do
		for i = 1, ARC_N do
			z.hot[i].Color = ColorSequence.new(P.arcHot)
			z.core[i].Color = ColorSequence.new(P.core)
			z.glow[i].Color = ColorSequence.new(P.molten)
		end
	end
end
local function arcOff(z)
	z.on = false
	for i = 1, ARC_N do
		z.hot[i].Enabled, z.core[i].Enabled, z.glow[i].Enabled = false, false, false
	end
end
-- a jagged path a -> b (sharp alternating kinks, ends pinned)
local function jag(a: Vector3, b: Vector3, n: number, amp: number): { Vector3 }
	local d = b - a
	local along = d.Magnitude > 1e-3 and d.Unit or Vector3.yAxis
	local p1 = along:Cross(math.abs(along.Y) < 0.9 and Vector3.yAxis or Vector3.xAxis).Unit
	local p2 = along:Cross(p1)
	local pts = {}
	local sign = rng:NextNumber() < 0.5 and -1 or 1
	for i = 0, n do
		local off = Vector3.zero
		if i > 0 and i < n then
			sign = -sign
			off = p1 * sign * rng:NextNumber(0.45, 1) * amp + p2 * rng:NextNumber(-0.5, 0.5) * amp
		end
		pts[i] = a + d * (i / n) + off
	end
	return pts
end
local function arcForm(z, now: number)
	z.formed = now
	local u = (now - z.t0) / z.life
	local fade = 1 - u * u
	local a, b = z.ends()
	local pts = jag(a, b, ARC_N, math.clamp((b - a).Magnitude * 0.09, 0.08, 1.4))
	for i = 0, ARC_N do
		z.atts[i].WorldPosition = pts[i]
	end
	local flick = rng:NextNumber(0.75, 1.15) * z.w
	for i = 1, ARC_N do
		z.hot[i].Width0, z.hot[i].Width1 = 0.07 * fade * flick, 0.07 * fade * flick
		z.core[i].Width0, z.core[i].Width1 = 0.22 * fade * flick, 0.22 * fade * flick
		z.glow[i].Width0, z.glow[i].Width1 = 0.8 * fade * z.w, 0.8 * fade * z.w
		z.hot[i].Enabled, z.core[i].Enabled, z.glow[i].Enabled = true, true, true
	end
end

-- ---------------------------------------------------------------- the club charging
-- his club (WardenBoss KeyClub: KeyGrip / KeyTip markers) or, on the stand-in, his right hand with a made-up axis
local function clubOf(boss: Instance): (BasePart?, Attachment?, Attachment?)
	local club = boss:FindFirstChild("KeyClub")
	local grip = club and club:FindFirstChild("KeyGrip")
	local tip = club and club:FindFirstChild("KeyTip")
	if club and club:IsA("BasePart") and grip and grip:IsA("Attachment") and tip and tip:IsA("Attachment") then
		return club, grip, tip
	end
	local hand = boss:FindFirstChild("RightHand")
	if hand and hand:IsA("BasePart") then
		local g = hand:FindFirstChild("QuakeGrip") or Instance.new("Attachment")
		g.Name, g.Parent = "QuakeGrip", hand
		local t = hand:FindFirstChild("QuakeTip") or Instance.new("Attachment")
		t.Name, t.Position, t.Parent = "QuakeTip", Vector3.new(0, -3, 0), hand
		return hand, g :: Attachment, t :: Attachment
	end
	return nil, nil, nil
end

local function charge(boss: Instance, q, lag: number, slamAt: number)
	local root = boss:FindFirstChild("HumanoidRootPart") :: BasePart
	local P = palette(boss)
	local club, grip, tip = clubOf(boss)
	if not (club and grip and tip) then
		return
	end
	local parts = {} -- made here, gone on stop
	local function own(x)
		table.insert(parts, x)
		return x
	end
	-- the club's axis: the pommel end (past the grip) -> the bit
	local butt = own(Instance.new("Attachment"))
	butt.Name = "QuakeButt"
	butt.Position = grip.Position - (tip.Position - grip.Position) * 0.55
	butt.Parent = club
	local function beam(w0, w1, color, alpha, tex, z, speed, len, bright)
		local b = own(Instance.new("Beam"))
		b.Attachment0, b.Attachment1 = butt, tip
		b.FaceCamera, b.Segments = true, 10
		b.Width0, b.Width1 = w0, w1
		b.Color = color
		b.LightEmission, b.LightInfluence, b.Brightness = 1, 0, bright
		b.Texture = tex
		b.TextureMode = len and Enum.TextureMode.Wrap or Enum.TextureMode.Stretch
		b.TextureLength = len or 1
		b.TextureSpeed = speed or 0
		b.ZOffset = z
		b:SetAttribute("A", alpha)
		b.Transparency = NumberSequence.new(1)
		b.Parent = club
		return b
	end
	-- glow layers inside out (alpha keys fade both ends: the pommel faint, the bit brightest)
	local rod = beam(0.55, 0.95, cseq(0, P.core, 1, P.white), 0.3, "", 0.08, nil, nil, 3) -- the hot rod itself
	local inner = beam(1.6, 2.8, cseq(0, P.molten, 0.6, P.core, 1, P.white), 0.1, TEX.needle, 0.05, nil, nil, 6)
	local body = beam(1.8, 3.0, cseq(0, P.deep, 1, P.molten), 0.3, TEX.energy, 0.02, 2.6, 1.6, 3)
	local outer = beam(4.0, 6.5, cseq(0, P.deep, 1, P.molten), 0.55, SMOKE, 0, nil, nil, 2)
	local function alpha(b, k: number, breath: number)
		local a = 1 - (1 - b:GetAttribute("A")) * k * breath
		b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, math.min(1, a + 0.25)),
			NumberSequenceKeypoint.new(0.8, a), NumberSequenceKeypoint.new(1, math.min(1, a + 0.1)) })
	end
	local hl = own(Instance.new("Highlight"))
	hl.Adornee = boss:FindFirstChild("KeyClub") or club
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.FillColor, hl.OutlineColor = P.molten, P.white
	hl.FillTransparency, hl.OutlineTransparency = 1, 1
	hl.Parent = Fx.highlights
	local light = own(Instance.new("PointLight"))
	light.Color, light.Brightness, light.Range, light.Shadows = P.molten, 0.05, 8, false
	light.Parent = grip -- (on the bit it lit nothing: the bit sits up against the ceiling shell; Studio 2026-12-14)
	wake(light)
	-- (Fx.emitter templates come Enabled = false: every clone that streams is switched on here)
	local bitFx = {}
	for _, t in { tipCore, tipInner, tipHalo, tipStar, tipHaze } do
		local c = own(tpl(P, t):Clone())
		c.Parent, c.Enabled = tip, true
		table.insert(bitFx, c)
	end
	local core, inner2, halo, star, hz = bitFx[1], bitFx[2], bitFx[3], bitFx[4], bitFx[5]
	local em = own(tpl(P, embers):Clone())
	em.Parent = club
	em.Enabled = true
	local pull = own(Kit.host(tip.WorldCFrame, nil, Vector3.one * 7))
	pull.Shape = Enum.PartType.Ball
	local mo = tpl(P, motes):Clone()
	mo.Parent, mo.Enabled = pull, true
	-- three hot streaks spiralling in to the bit off a wide orbit (the power being wound in), each cycle on a new tilt
	local spirals = {}
	for k = 1, 3 do
		local sp = own(Kit.host(CFrame.new(tip.WorldPosition), nil, Vector3.one * 0.1))
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(0, 0.22, 0), Vector3.new(0, -0.22, 0)
		a0.Parent, a1.Parent = sp, sp
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime, tr.MinLength = 0.2, 0
		tr.FaceCamera = true
		tr.LightEmission, tr.LightInfluence, tr.Brightness = 1, 0, 3
		tr.WidthScale = NumberSequence.new(1, 0.1)
		tr.Color = ColorSequence.new(P.white, P.molten)
		tr.Transparency = NumberSequence.new(0.15, 1)
		tr.Enabled = false
		tr.Parent = sp
		spirals[k] = { p = sp, tr = tr, t0 = -k * 0.15, tilt = CFrame.identity, len = 0.45 }
	end
	-- the floor round him: dust lifting, pebbles rising
	local g = Kit.floor(root.Position, 16)
	local feet = g and g.Position or root.Position - Vector3.new(0, 6.9, 0)
	local ring = own(Kit.host(CFrame.new(feet + Vector3.new(0, 0.3, 0)), nil, Vector3.new(13, 0.4, 13)))
	-- a heat ring on the floor under him (glows without lighting) + a low warm light so the dust and pebbles read
	local disc = own(Kit.part("QuakeHeat", Vector3.new(6, 0.05, 6), CFrame.new(feet + Vector3.new(0, 0.07, 0))))
	disc.Transparency = 1
	local hg = Instance.new("SurfaceGui")
	hg.Face, hg.LightInfluence, hg.Brightness, hg.CanvasSize = Enum.NormalId.Top, 0, 1.6, Vector2.new(256, 256)
	hg.Parent = disc
	local heat = Instance.new("ImageLabel")
	heat.Size, heat.BackgroundTransparency, heat.Image, heat.ImageColor3 = UDim2.fromScale(1, 1), 1, TEX.ring, P.deep
	heat.ImageTransparency = 1
	heat.Parent = hg
	local feetLight = Instance.new("PointLight")
	feetLight.Color, feetLight.Brightness, feetLight.Range, feetLight.Shadows = P.molten, 0.05, 11, false
	feetLight.Parent = ring
	wake(feetLight)
	local li = lift:Clone()
	li.Parent, li.Enabled = ring, true
	-- embers spiralling up round him (a turning ring host) + dust and grit drawn in off a wide ring to his feet
	local swirlHost = own(Kit.host(CFrame.new(feet + Vector3.new(0, 0.6, 0)), nil, Vector3.new(10, 0.5, 10)))
	local sw = tpl(P, swirl):Clone()
	sw.Parent, sw.Enabled = swirlHost, true
	local suckHost = own(Kit.host(CFrame.new(feet + Vector3.new(0, 0.35, 0)), nil, Vector3.new(24, 0.4, 24)))
	local sd = suckDust:Clone()
	sd.Parent, sd.Enabled = suckHost, true
	local sg = suckGrit:Clone()
	sg.Parent, sg.Enabled = suckHost, true
	local keyBits = {} -- his belt keys: arcs jump to them
	local kr = boss:FindFirstChild("KeyRing")
	for _, x in kr and kr:GetChildren() or {} do
		if x:IsA("BasePart") then
			table.insert(keyBits, x)
		end
	end
	local floorCol = g and g.Instance:IsA("BasePart") and g.Instance.Color or STONE
	local pebbles = {}
	local farFx = not Kit.near(root.Position, FAR)
	if not farFx and particles() then
		for i = 1, math.floor(16 * Quality.scale() + 0.5) do
			local a = rng:NextNumber(0, math.pi * 2)
			local r = rng:NextNumber(2.6, 7.5)
			local at = feet + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			local f = Kit.floor(at + Vector3.new(0, 1, 0), 4)
			if f and math.abs(f.Position.Y - feet.Y) < 1.5 then
				local s = rng:NextNumber(0.3, 0.75)
				local p = Kit.part("Pebble", Vector3.new(s, s * rng:NextNumber(0.5, 0.9), s * rng:NextNumber(0.7, 1.2)),
					CFrame.new(f.Position + Vector3.new(0, s * 0.3, 0)), floorCol:Lerp(Color3.new(0, 0, 0), rng:NextNumber(0, 0.3)), Enum.Material.Slate)
				table.insert(pebbles, { p = p, base = p.CFrame, k0 = rng:NextNumber(0.15, 0.6), h = rng:NextNumber(1, 3.4),
					spin = rng:NextUnitVector() * rng:NextNumber(1, 3), seed = rng:NextNumber(0, 100) })
			end
		end
	end
	q.pebbles = pebbles
	-- the room: dim + tint deep molten, stutter -> strobe, drawn nearly out at the peak (released on the slam)
	q.lamps = Room.grab(root.Position, 56)
	q.k, q.peak = 0, 0
	local t0 = os.clock()
	Room.drive(q.lamps, function(s)
		local u = os.clock() - t0 + lag
		local k, peak = q.k, q.peak
		local level = 1 - 0.6 * k -- (the room sinks so the club is the brightest thing in it; warm, never cold grey)
		level *= 1 - 0.85 * (q.pulse or 0) -- (the charge BEATS: every lamp drops together as the club gulps; faster to the peak)
		local n = math.noise(s.seed, u * (3 + 24 * k))
		if n > 0.5 - 0.2 * k then -- (+ a lamp of its own stuttering now and then)
			level *= 0.3 + 0.4 * (1 - k)
		end
		level *= 1 - 0.9 * peak
		s.light.Brightness = s.base * level
		s.light.Color = s.color:Lerp(P.deep, 0.85 * math.min(1, k * 1.4))
	end)
	-- sound: a deep growl + rubble grind under it, a reverse wind-suck drawn in to the hit, the ambience hushed
	local head = boss:FindFirstChild("Head") or root
	Kit.sound("QuakeStrain", head, 140, 14)
	if P.cold then -- (the coupling comes alive: a hard crackle + the live buzz under the strain)
		Kit.sound("ElecZap", tip.WorldPosition, 120, 12, 0.85, 0.7)
		local buzz = Sfx.loop("ElecBuzz", club)
		if buzz then
			own(buzz)
			buzz.RollOffMinDistance, buzz.RollOffMaxDistance = 8, 90
			task.delay(slamAt + 0.1, function()
				if buzz.Parent then
					buzz:Destroy()
				end
			end)
		end
	end
	Kit.sound("QuakeRumble", root, 150, 16)
	local suck = Kit.sound("QuakeDraw", root, 160, 16)
	if Kit.near(root.Position, 60) then
		Sfx.hush(slamAt + 0.1)
	end
	local nextArc, arcSound, lastDrip = 0, 0, 0
	local lastBeat, lastRing = -1, 0
	local fovDone = false
	local set = (not farFx) and arcSet() or {}
	arcTint(set, P)
	local function axis(s: number): Vector3
		return butt.WorldPosition:Lerp(tip.WorldPosition, s)
	end
	-- (the Director's charge head over his pale coat washed the top third of the screen white-cyan at the peak, review
	-- 2026-12-19: his halo / star / light run smaller; the Warden's stay as the user picked them)
	local cs = P.cold and 0.55 or 1
	q.stopHeat = Kit.timeline(slamAt + 0.6, function(_, t)
		local ct = t + lag
		local k = math.clamp((ct - 0.1) / (0.98 - 0.1), 0, 1) ^ 1.6
		local peak = math.clamp((ct - 0.98) / (slamAt - 0.98), 0, 1)
		local after = ct > slamAt and math.max(0, 1 - (ct - slamAt) / 0.25) or 1 -- (the glow dumps into the floor)
		q.k, q.peak = k * after, peak * after
		local flick = 0.9 + 0.1 * math.sin(ct * 31) * math.sin(ct * 17)
		local breath = 0.85 + 0.15 * math.sin(ct * 9)
		local kk = k * after
		-- the beat: 7 gulps over the build, each closer (0.24 s apart -> 0.08), then a flutter at the peak
		local bu = math.clamp((ct - 0.1) / 0.88, 0, 1)
		local phase = 7 * bu ^ 1.5
		local idx = math.floor(phase)
		local pulse = (bu > 0 and bu < 1) and (1 - math.min(1, (phase - idx) / 0.35)) ^ 2 or 0
		if peak > 0 then
			pulse = math.max(pulse, (0.5 + 0.5 * math.sin(ct * 70)) * 0.7)
		end
		pulse *= after * (ct < slamAt and 1 or 0)
		q.pulse = pulse
		if idx ~= lastBeat and bu > 0 and bu < 1 then
			lastBeat = idx
			if not farFx and particles() and os.clock() - lastRing > 0.1 then
				lastRing = os.clock()
				Kit.floorRing(feet, 1.5, 6 + 7 * k, 0.4, P.core, 0.55 + 0.35 * k, 3)
			end
		end
		hl.FillColor = P.molten:Lerp(P.core, kk):Lerp(P.white, 0.6 * peak)
		hl.FillTransparency = 1 - (0.45 + 0.4 * peak) * kk * flick
		hl.OutlineTransparency = 1 - 0.8 * kk
		alpha(rod, kk * kk, flick)
		alpha(inner, kk * flick, 1)
		alpha(body, kk, breath)
		alpha(outer, kk, 0.8 + 0.2 * breath)
		body.TextureSpeed = 2.6 + 5 * kk
		light.Brightness = (2.6 + 2.2 * pulse) * kk * flick * (P.cold and 0.65 or 1) -- (a warm pool on HIM and the ceiling over him, flaring on each
		light.Range = 7 + 5 * kk -- gulp as the lamps drop; user pick 2026-12-14 "Bright, and push it more")
		feetLight.Brightness = (2 + 1.5 * pulse) * kk * breath
		hg.Brightness = 2 + 3 * kk + 3 * pulse
		heat.ImageColor3 = P.deep:Lerp(P.core, math.min(1, 0.6 * pulse + 0.5 * peak))
		heat.ImageTransparency = 1 - math.min(1, (0.75 + 0.25 * pulse) * kk * breath)
		local hs = 6 + 9 * kk + 2.5 * pulse
		heat.Parent.Parent.Size = Vector3.new(hs, 0.05, hs)
		heat.Rotation = ct * 40
		light.Color = P.molten:Lerp(P.white, 0.4 * peak)
		local on = particles() and not farFx
		local lit = on and kk > 0.05
		local swell = kk + 0.25 * pulse * kk + 0.35 * peak -- (the head breathes with each gulp)
		local nf = 1
		if P.cold then
			-- (his slam swings the charged head down past the eye of whoever he aims at: inside its halo the whole screen
			-- went white, review 2026-12-19: the whole head shrinks as it nears the camera)
			local cam = workspace.CurrentCamera
			local cd = cam and (cam.CFrame.Position - tip.WorldPosition).Magnitude or 99
			nf = math.clamp((cd - 3) / 12, 0.12, 1)
		end
		core.Rate = lit and 40 or 0
		core.Size = NumberSequence.new((1.5 + 4 * swell * (P.cold and 0.75 or 1)) * nf)
		inner2.Rate = lit and 30 or 0
		inner2.Size = NumberSequence.new((1.5 + 5 * swell) * nf)
		halo.Rate = lit and 18 or 0
		halo.Size = NumberSequence.new((2.5 + 11 * swell * cs) * nf)
		star.Rate = lit and 4 + 4 * kk or 0
		star.Size = NumberSequence.new((4 + 10 * swell) * cs * nf)
		hz.Rate = lit and 16 * kk or 0
		em.Rate = on and 55 * kk or 0
		swirlHost.CFrame = CFrame.new(feet + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, ct * (1.6 + 2.4 * k), 0)
		sw.Rate = on and 70 * kk or 0
		sd.Rate = on and (12 + 30 * pulse) * kk or 0
		sg.Rate = on and (20 + 50 * pulse) * kk or 0
		pull.CFrame = tip.WorldCFrame
		for _, sp in spirals do
			local u = (ct - sp.t0) / sp.len
			if u >= 1 or u < 0 then -- a new orbit: jump without drawing a streak across
				sp.t0, sp.len = ct, rng:NextNumber(0.38, 0.5)
				sp.tilt = CFrame.Angles(rng:NextNumber(-0.9, 0.9), rng:NextNumber(0, 6.3), rng:NextNumber(-0.9, 0.9))
				sp.tr.Enabled = false
				sp.tr:Clear()
				u = 0
			elseif kk > 0.25 and on and ct < slamAt then
				sp.tr.Enabled = true
			elseif ct >= slamAt then
				sp.tr.Enabled = false
			end
			local r = 0.5 + 5 * (1 - u) ^ 1.6
			local a = u * math.pi * 2 * 1.6
			sp.p.CFrame = CFrame.new(tip.WorldPosition + (sp.tilt * Vector3.new(math.cos(a) * r, -1.2 * (1 - u), math.sin(a) * r)))
			sp.tr.Transparency = NumberSequence.new(1 - 0.85 * math.min(1, kk * 1.3), 1)
		end
		mo.Rate = on and (kk > 0.2 and 80 * kk or 0) or 0
		li.Rate = on and 20 * kk or 0
		-- pebbles: each lifts when the charge passes its threshold, hangs bobbing and shivering harder to the peak
		for _, pb in pebbles do
			if pb.p.Parent and not pb.thrown then
				local e = math.clamp((k - pb.k0) / 0.35, 0, 1)
				e = e * e * (3 - 2 * e)
				local shiver = (0.03 + 0.08 * peak) * e
				local bob = math.sin(ct * 3 + pb.seed) * 0.12 * e
				local inward = (feet - pb.base.Position) * Vector3.new(0.22, 0, 0.22) * e -- (drawn toward him)
				pb.p.CFrame = (pb.base + inward) * CFrame.new(math.noise(pb.seed, ct * 18) * shiver, pb.h * e + bob, math.noise(pb.seed + 7, ct * 18) * shiver)
					* CFrame.Angles(pb.spin.X * ct * e, pb.spin.Y * ct * e, pb.spin.Z * ct * e)
			end
		end
		-- camera: tremble near, rising; FOV drawn in for the peak
		local near = Kit.felt(root.Position, 24)
		if near > 0 and ct < slamAt then
			local a = 0.55 * near * (0.3 * k + 0.7 * peak) ^ 1.5
			FirstPerson.kick((rng:NextNumber() - 0.5) * a, (rng:NextNumber() - 0.5) * a, (rng:NextNumber() - 0.5) * a)
		end
		if not fovDone and peak > 0 then
			fovDone = true
			local f = Kit.felt(root.Position, 60)
			if f > 0 then
				Kit.fov(-2.5 * f, slamAt - 0.98 + 0.05, 0.9)
			end
		end
		if suck then
			suck.PlaybackSpeed = 0.85 + 0.35 * k
			if ct > slamAt - 0.03 then
				suck.Volume = 0
			end
		end
		if farFx or ct >= slamAt then
			for _, z in set do
				if z.on then
					arcOff(z)
				end
			end
			return
		end
		-- arcs crawling up the shaft toward the bit (Poisson, sparse -> busy), sparks dripping off the bit
		local now = os.clock()
		for _, z in set do
			if z.on then
				if now - z.t0 >= z.life then
					arcOff(z)
				elseif now - z.formed >= 0.035 then
					arcForm(z, now)
				end
			end
		end
		if kk > 0.08 and now >= nextArc then
			local rate = (3 + 22 * kk ^ 1.2 + 12 * peak + 10 * pulse) * math.max(Quality.scale(), 0.4)
			nextArc = now - math.log(1 - rng:NextNumber() * 0.999) / rate
			for _, z in set do
				if not z.on then
					local s1 = rng:NextNumber(0.1, 0.75)
					local s2 = math.min(1.02, s1 + rng:NextNumber(0.25, 0.55))
					local r1, r2 = rng:NextUnitVector() * rng:NextNumber(0.2, 0.35), rng:NextUnitVector() * rng:NextNumber(0.25, 0.6)
					z.ends = function()
						return axis(s1) + r1, axis(s2) + r2
					end
					z.w = 1
					local roll = rng:NextNumber()
					local life = rng:NextNumber(0.07, 0.14)
					if roll < (P.cold and 0.35 or 0.15) then -- off the bit into the air (the Director's coupling arcs MORE: it's live)
						s1, s2 = 0.95, 1.0
						r2 = rng:NextUnitVector() * rng:NextNumber(1.2, 2.2)
					elseif roll < 0.15 + 0.3 * kk then -- down to the floor round his feet (a hot spot + sparks where it lands)
						local a = rng:NextNumber(0, math.pi * 2)
						local r = rng:NextNumber(2.5, 7)
						local gp = feet + Vector3.new(math.cos(a) * r, 0.1, math.sin(a) * r)
						local from = rng:NextNumber(0.3, 0.9)
						z.ends = function()
							return axis(from), gp
						end
						z.w, life = 1.8, rng:NextNumber(0.1, 0.17)
						sparks(P, gp, 3, Vector3.yAxis, 10, 0.9)
						Kit.flash(gp + Vector3.new(0, 0.5, 0), P.core, 1.2, 7, 0.12)
					elseif roll < 0.6 then -- to a belt key or a hanging pebble
						local pb = pebbles[rng:NextInteger(1, math.max(1, #pebbles))]
						local key = keyBits[rng:NextInteger(1, math.max(1, #keyBits))]
						local to = (rng:NextNumber() < 0.5 and key) or (pb and pb.p) or key
						if to then
							local from = rng:NextNumber(0.2, 0.7)
							z.ends = function()
								return axis(from), to.Position
							end
							z.w = 1.4
						end
					end
					z.on, z.t0, z.life = true, now, life
					arcForm(z, now)
					if now - arcSound > 0.14 then
						arcSound = now
						Kit.sound(P.cold and "ArcZap" or "BoxZap", tip.WorldPosition, 60, 6, 0.7, P.cold and 0.45 or nil)
					end
					break
				end
			end
		end
		if kk > 0.45 and now - lastDrip > 0.16 - 0.08 * peak and on then
			lastDrip = now
			sparks(P, tip.WorldPosition, 1, Vector3.new(0, -0.2, 0) + rng:NextUnitVector() * 0.4, 9, 0.6)
		end
	end, function()
		for _, z in set do
			arcOff(z)
		end
		em.Enabled, mo.Enabled, li.Enabled, sw.Enabled, sd.Enabled, sg.Enabled = false, false, false, false, false, false
		for _, c in bitFx do
			c.Enabled = false
		end
		q.pulse = 0
		for _, sp in spirals do
			sp.tr.Enabled = false
		end
		hl:Destroy()
		light:Destroy()
		feetLight:Destroy()
		disc:Destroy()
		for _, x in { rod, inner, body, outer, butt } do
			x:Destroy()
		end
		task.delay(1.8, function()
			for _, x in parts do
				if x.Parent then
					x:Destroy()
				end
			end
		end)
		for _, pb in pebbles do -- (never thrown: the slam didn't come)
			if pb.p.Parent and not pb.thrown then
				pb.p:Destroy()
			end
		end
		if q.lamps then
			Room.release(q.lamps)
		end
	end)
end

function Quake.warn(e)
	local boss = e.boss
	local root = typeof(boss) == "Instance" and boss:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local old = quakes[boss]
	if old then
		Quake.drop(boss)
	end
	local q = {}
	quakes[boss] = q
	local lag = type(e.at) == "number" and math.clamp(workspace:GetServerTimeNow() - e.at, 0, 0.4) or 0
	quakeLines(e, q, lag)
	charge(boss, q, lag, Pose.QuakeSlam)
end

-- ---------------------------------------------------------------- the slam
local function throwPebbles(q, at: Vector3)
	for _, pb in q and q.pebbles or {} do
		local p = pb.p
		if p.Parent then
			pb.thrown = true
			p.Anchored = false
			p.CanQuery, p.CanTouch, p.CollisionGroup = false, false, "Gibs"
			local out = flat(p.Position - at)
			out = out.Magnitude > 0.1 and out.Unit or rng:NextUnitVector()
			p.AssemblyLinearVelocity = out * rng:NextNumber(18, 34) + Vector3.new(0, rng:NextNumber(10, 22), 0)
			p.AssemblyAngularVelocity = rng:NextUnitVector() * rng:NextNumber(8, 18)
			task.delay(rng:NextNumber(1.4, 2.2), function()
				TweenService:Create(p, TweenInfo.new(0.5), { Size = p.Size * 0.1, Transparency = 1 }):Play()
				task.delay(0.6, p.Destroy, p)
			end)
		end
	end
end

-- a glowing crater rim at the impact, cooling (RGBA ring image on the floor)
local function crater(at: Vector3, P)
	local p = Kit.part("QuakeCrater", Vector3.new(6, 0.05, 6), CFrame.new(at + Vector3.new(0, 0.09, 0)))
	p.Transparency = 1
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.LightInfluence, gui.Brightness, gui.CanvasSize = Enum.NormalId.Top, 0, 2.6, Vector2.new(256, 256)
	gui.Parent = p
	local img = Instance.new("ImageLabel")
	img.Size, img.BackgroundTransparency, img.Image = UDim2.fromScale(1, 1), 1, TEX.ring
	img.Rotation = rng:NextNumber(0, 360)
	img.Parent = gui
	Kit.timeline(2.6, function(u)
		img.ImageColor3 = P.white:Lerp(P.molten, math.min(1, u * 3)):Lerp(P.ember, math.max(0, u * 1.6 - 0.6))
		img.ImageTransparency = math.clamp((u - 0.35) / 0.65, 0, 1)
		gui.Brightness = 2.6 * (1 - 0.6 * u)
	end, function()
		p:Destroy()
	end)
end

-- ---------------------------------------------------------------- the cracks
-- one crack tearing open along a line: a fissure (zig-zag white-hot core + forks) over a glow bed and a dark scorched
-- lip, slabs heaved up along its edges, the front throwing chunks / dust / sparks / keys under a light, embers + heat
-- haze rising behind it; then it cools white -> molten -> dark red -> a black scar and fades. travel = length / speed
local function crack(origin: Vector3, d: Vector3, length: number, speed: number, i: number, P)
	local pts = drape(origin + Vector3.new(0, 0.2, 0), d, length)
	if #pts < 2 then
		return
	end
	length = math.min(length, #pts - 1)
	local time = length / speed
	local near = Kit.near(origin, FAR)
	local fxOn = near and particles()
	local host = Kit.host(CFrame.new(origin), nil, Vector3.new(0.5, 0.5, 0.5))
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Shadows = P.molten, 0.05, 15, false
	light.Parent = host
	wake(light)
	local snd = i == 2 and Kit.sound("GroundCrack", host, 140, 14) or nil
	-- the bed behind the front: dark lip + glow, one piece per run (stairs = several)
	local rs = runs(pts)
	local beds = {}
	for n, r in rs do
		local lip = take("QuakeLip", Vector3.new(1, 0.04, 1), SCAR)
		local g = Kit.part("QuakeBed", Vector3.new(1, 0.05, 1), CFrame.new())
		local _, frame = glowBed(g, P.molten, 3.4)
		beds[n] = { r = r, lip = lip, glow = g, frame = frame }
		lip.CFrame = CFrame.new(0, -500, 0)
		g.CFrame = CFrame.new(0, -500, 0)
	end
	-- embers + heat haze along the open stretch (one box host from the impact to the front)
	local strip = Kit.host(CFrame.new(origin), nil, Vector3.new(1.2, 0.3, 1))
	local em = tpl(P, embers):Clone()
	em.Speed = NumberRange.new(1.5, 4)
	em.Lifetime = NumberRange.new(0.7, 1.3)
	em.SpreadAngle = Vector2.new(25, 25)
	em.EmissionDirection = Enum.NormalId.Top
	em.Parent = strip
	em.Enabled = fxOn
	local hz = tpl(P, haze):Clone()
	hz.Parent = strip
	hz.Enabled = fxOn
	local side = d:Cross(Vector3.yAxis).Unit
	local segs, slabs = {}, {}
	local lastSeg, lastSlab, lastBurst = 0, 0, 0
	local slabSide = rng:NextNumber() < 0.5 and -1 or 1
	local floorCol = STONE
	do
		local f = Kit.floor(origin + Vector3.new(0, 1, 0), 4)
		if f and f.Instance:IsA("BasePart") then
			floorCol = f.Instance.Color
		end
	end
	local function along(s: number): Vector3
		return Kit.alongLine(pts, math.min(s, #pts - 1)) or pts[#pts]
	end
	local life = time + 2.9
	Kit.timeline(life, function(_, t)
		local s = math.min(t * speed, length)
		local at = along(s)
		host.CFrame = CFrame.new(at + Vector3.new(0, 0.7, 0))
		-- the front light rides it, ramping in as the slam flash dies
		light.Brightness = t < time and 3.2 * math.min(1, t / 0.15) * (0.85 + 0.15 * math.sin(t * 40)) or math.max(0, 3.2 * (1 - (t - time) / 0.4))
		-- beds fill out to the front, then cool
		local cool = math.clamp((t - time * 0.6) / 2.2, 0, 1)
		for _, b in beds do
			local r = b.r
			local shown = math.clamp(s - r.d0, 0, r.len)
			if shown > 0.05 then
				local dir = (r.b - r.a)
				local e = r.a + dir.Unit * (shown / r.len * dir.Magnitude)
				Kit.segment(b.lip, r.a, e, 1.5, 0.04)
				Kit.segment(b.glow, r.a, e, 3.2, 0.06) -- (2.2 read as a thin line at 20 studs)
				b.lip.Transparency = 0.3 + 0.7 * math.clamp((t - time - 1.6) / 1.2, 0, 1)
				b.frame.BackgroundColor3 = P.molten:Lerp(P.ember, cool)
				b.frame.BackgroundTransparency = 1 - 0.88 * (1 - cool)
			end
		end
		local open = math.max(s, 0.5)
		strip.CFrame = CFrame.lookAt((origin + at) / 2 + Vector3.new(0, 0.3, 0), at + Vector3.new(0, 0.3, 0))
		strip.Size = Vector3.new(1.2, 0.3, open)
		local heat = t < time and 1 or math.max(0, 1 - (t - time) / 1.6)
		em.Rate = math.min(45, 1.4 * open) * heat * Quality.scale()
		hz.Rate = math.min(14, 0.35 * open) * heat * Quality.scale()
		if t < time then
			-- the fissure: a zig-zag segment every ~1.3 studs, a little off the line, white-hot, wider at birth
			while lastSeg + 1.3 <= s do
				local a = along(lastSeg) + side * rng:NextNumber(-0.45, 0.45)
				local b = along(lastSeg + 1.3) + side * rng:NextNumber(-0.45, 0.45)
				local w = rng:NextNumber(0.28, 0.5)
				local seg = take("Crack", Vector3.new(w, 0.05, 1), P.white, Enum.Material.Neon)
				Kit.segment(seg, a, b, w, 0.07)
				seg.Size += Vector3.new(0, 0, 0.15)
				table.insert(segs, { p = seg, born = t, w = w })
				if rng:NextNumber() < 0.4 then -- a fork off it
					local f = b + (side * (rng:NextNumber() < 0.5 and -1 or 1) + d * 0.6).Unit * rng:NextNumber(0.8, 1.8)
					local fg = Kit.floor(f + Vector3.new(0, 1, 0), 4)
					f = fg and fg.Position or f
					local fork = take("Crack", Vector3.new(0.16, 0.05, 1), P.white, Enum.Material.Neon)
					Kit.segment(fork, b, f, 0.16, 0.07)
					table.insert(segs, { p = fork, born = t, w = 0.16 })
				end
				lastSeg += 1.3
			end
			-- slabs heaved up along the edges, alternating sides
			while near and lastSlab + 2.1 <= s do
				lastSlab += 2.1
				slabSide = -slabSide
				local base = along(lastSlab) + side * slabSide * rng:NextNumber(0.9, 1.4)
				local sz = Vector3.new(rng:NextNumber(0.9, 1.5), rng:NextNumber(0.22, 0.38), rng:NextNumber(1.1, 1.9))
				local slab = take("QuakeSlab", sz, floorCol:Lerp(Color3.new(0, 0, 0), rng:NextNumber(0.05, 0.3)), Enum.Material.Slate)
				local yaw = CFrame.lookAt(Vector3.zero, d) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0)
				table.insert(slabs, { p = slab, born = t, base = CFrame.new(base) * yaw, side = slabSide,
					tilt = math.rad(rng:NextNumber(24, 40)), lift = rng:NextNumber(0.25, 0.5), sz = sz })
			end
			-- the debris thrown up at the front
			if fxOn and t - lastBurst > 0.08 then
				lastBurst = t
				Kit.chunks(at, 2, 0.6, floorCol, Enum.Material.Slate, Vector3.new(0, 1, 0) + d * 0.3, 0.9)
				Fx.burst(puff, at, (Vector3.yAxis + d * 0.4).Unit, 1)
				Fx.burst(tpl(P, flare), at + Vector3.new(0, 0.3, 0), Vector3.yAxis, 1)
				if rng:NextNumber() < (P.cold and 0.8 or 0.55) then -- (the Director's crack runs live: sparks all along it)
					sparks(P, at + Vector3.new(0, 0.2, 0), 2, Vector3.new(0, 1, 0) + d * 0.5, 24, 0.6)
				end
				if P.cold and rng:NextNumber() < 0.12 then
					Kit.sound("BoxZap", at, 50, 6, 0.8)
				end
				if not P.cold and rng:NextNumber() < 0.25 then -- loose keys flung out of the crack
					Kit.chunks(at, 1, 0.6, BRASSC, Enum.Material.Metal, Vector3.new(0, 1, 0), 0.5)
				end
			end
		end
		-- the fissure cools: white-hot -> orange -> dark red -> gone; thinner as it cools
		for _, g in segs do
			local age = t - g.born
			local c = math.clamp(age / 1.8, 0, 1)
			g.p.Color = P.white:Lerp(P.molten, math.min(1, c * 2)):Lerp(P.ember, math.max(0, c * 2 - 1))
			g.p.Transparency = math.clamp((age - 1.5) / 1.2, 0, 1) * 0.9 + 0.1 * c
			local w = g.w * (1 - 0.4 * c)
			if math.abs(g.p.Size.X - w) > 0.01 then
				g.p.Size = Vector3.new(w, 0.05, g.p.Size.Z)
			end
		end
		-- slabs: pop up in 0.12 s (tipped out from the crack), settle back over ~1.5 s, fade out at the end
		for _, sb in slabs do
			local age = t - sb.born
			local up = age < 0.12 and (age / 0.12) ^ 0.5 or math.max(0.3, 1 - (age - 0.12) / 1.5 * 0.7)
			local cf = sb.base * CFrame.new(0, -sb.sz.Y * 0.45 + sb.lift * up, 0)
				* CFrame.new(-sb.side * sb.sz.X / 2, 0, 0) * CFrame.Angles(0, 0, -sb.side * sb.tilt * up) * CFrame.new(sb.side * sb.sz.X / 2, 0, 0)
			sb.p.CFrame = cf
			sb.p.Transparency = math.clamp((t - (life - 0.6)) / 0.5, 0, 1)
		end
	end, function()
		for _, g in segs do
			give(g.p)
		end
		for _, sb in slabs do
			give(sb.p)
		end
		for _, b in beds do
			give(b.lip)
			b.glow:Destroy()
		end
		if snd then
			TweenService:Create(snd, TweenInfo.new(0.3), { Volume = 0 }):Play()
		end
		em.Enabled, hz.Enabled = false, false
		task.delay(1.7, strip.Destroy, strip)
		task.delay(0.4, host.Destroy, host)
	end)
end

function Quake.slam(e)
	local q = quakes[e.boss]
	if q and q.stopLines then
		q.stopLines()
	end
	if q and q.lamps then
		Room.release(q.lamps)
		q.lamps = nil
	end
	quakes[e.boss] = nil
	if typeof(e.origin) ~= "Vector3" or type(e.lines) ~= "table" then
		return
	end
	local at = e.origin
	local P = palette(e.boss)
	local fxOn = particles() and Kit.near(at, FAR)
	local f = Kit.floor(at + Vector3.new(0, 1, 0), 4)
	local floorCol = f and f.Instance:IsA("BasePart") and f.Instance.Color or STONE
	-- the slam the user liked (kept): white-hot core, a shock ring on the floor + one in the air, chunks, cracks, boom + clank
	-- (the Director's slam lands next to whoever he aimed at: within ~14 studs of YOUR eye the flash cards fill the screen
	-- white, review 2026-12-19: up close his hit reads by the ring, the cracks and the sparks, the cards stay out)
	local cam = workspace.CurrentCamera
	local close = P.cold and cam and (cam.CFrame.Position - at).Magnitude < 14
	if not close then
		Fx.burst(tpl(P, flare), at + Vector3.new(0, 0.6, 0), Vector3.yAxis, 2)
	end
	Kit.flash(at + Vector3.new(0, 1.5, 0), P.cold and P.core or P.white, P.cold and 1.2 or 3.2, P.cold and 12 or 18, 0.45)
	Kit.floorRing(at, 1, 18, 0.55, P.ring, 0.35, 1.2)
	Kit.airRing(at + Vector3.new(0, 1.2, 0), 2, 12, 0.35, P.air, 0.6)
	Kit.chunks(at, 10, 1.1, STONE, Enum.Material.Slate)
	sparks(P, at + Vector3.new(0, 0.5, 0), 8, Vector3.yAxis, 30, 0.9)
	Impacts.cracks(at, Vector3.yAxis, 7, Color3.fromRGB(28, 24, 20))
	local h = Kit.host(CFrame.new(at + Vector3.new(0, 0.4, 0)), 3)
	local dd = dust:Clone()
	dd.Parent = h
	dd:Emit(14)
	Kit.sound("ClubSlam", at, 220, 22)
	Kit.sound("ClubClank", at, 160, 16)
	if P.cold then -- (the coupling earths into the floor: the short + the power-line crack)
		Kit.sound("ElecZap", at, 220, 20, 0.75)
		task.delay(0.05, Kit.sound, "PowerSparks", at, 160, 16)
	end
	-- ...and round it: the hit frame's flash card, a white-hot inner ring racing out, a slow wide dust ring, a dust wall,
	-- slabs of floor, a molten splash, an ember column, the pebbles flung, a glowing crater rim, plaster off the ceiling
	if not close then
		Fx.burst(tpl(P, bigFlare), at + Vector3.new(0, 1.4, 0), Vector3.yAxis, 1)
	end
	Kit.floorRing(at, 0.5, 9, 0.22, P.white, 1, 3)
	Kit.floorRing(at, 2, 30, 1.1, Color3.fromRGB(150, 138, 120), 0.5, 0.7)
	crater(at, P)
	throwPebbles(q, at)
	if fxOn then
		for k = 0, 7 do
			local a = k / 8 * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
			Fx.burst(wall, at + Vector3.new(0, 0.6, 0), Vector3.new(math.cos(a), 0.12, math.sin(a)).Unit, 2)
		end
		Kit.chunks(at, 5, 1.25, floorCol, Enum.Material.Slate, Vector3.yAxis, 1.9)
		sparks(P, at + Vector3.new(0, 0.4, 0), 10, Vector3.yAxis, 36, 1.1)
		Fx.burst(tpl(P, emberBurst), at + Vector3.new(0, 0.5, 0), Vector3.yAxis, 26)
		DustPuff.sift(at)
	end
	task.delay(0.06, Kit.sound, "QuakeRumble", at, 150, 16, 1.25)
	-- the camera: kick + FOV punch (kept) + a decaying shake, all by distance; a warm flash on the screen close in
	local k = Kit.felt(at, 60)
	if k > 0 then
		FirstPerson.kick(-9 * k, (rng:NextNumber() - 0.5) * 6 * k, (rng:NextNumber() - 0.5) * 8 * k)
		Kit.fov(4 * k, 0.5, 0.06)
		Kit.timeline(0.6, function(u)
			local a = 1.4 * k * (1 - u) ^ 2
			FirstPerson.kick((rng:NextNumber() - 0.5) * a, (rng:NextNumber() - 0.5) * a, (rng:NextNumber() - 0.5) * a * 0.6)
		end)
		if k > 0.45 then
			Kit.grade(0.35, P.grade, P.cold and 0.08 or 0.18, 0.1, 0, (P.cold and 0.07 or 0.14) * k)
		end
	end
	-- the lamps round it: surge hot on the hit, drop out, buzz back
	local lamps = Room.grab(at, 56)
	local t0 = os.clock()
	local steps = {}
	for _, s in lamps.lights do
		local list, tt = {}, 0.08
		while tt < 0.9 do
			table.insert(list, { tt, rng:NextNumber() < 0.5 and rng:NextNumber(0.1, 0.4) or 1 })
			tt += rng:NextNumber(0.03, 0.1)
		end
		steps[s] = list
	end
	Room.drive(lamps, function(s)
		local u = os.clock() - t0
		if u < 0.07 then
			s.light.Brightness = s.base * 1.7
			s.light.Color = s.color:Lerp(P.white, 0.5)
			return
		end
		local level = 1
		for _, st in steps[s] or {} do
			if st[1] <= u then
				level = st[2]
			else
				break
			end
		end
		local back = math.min(1, (u - 0.07) / 0.8)
		s.light.Brightness = s.base * (level * (0.6 + 0.4 * back))
		s.light.Color = s.color:Lerp(P.deep, 0.6 * (1 - back))
	end)
	task.delay(0.95, Room.release, lamps)
	for i, l in e.lines do
		if typeof(l.dir) == "Vector3" and type(l.length) == "number" then
			crack(at, l.dir, l.length, e.speed or 30, i, P)
		end
	end
end

function Quake.drop(boss: Instance)
	local q = quakes[boss]
	if not q then
		return
	end
	if q.stopHeat then
		q.stopHeat()
	end
	if q.stopLines then
		q.stopLines()
	end
	if q.lamps then
		Room.release(q.lamps)
	end
	quakes[boss] = nil
end

return Quake
