-- The Vault Cell's per-element looks (user 2026-12-07: "each upgrade the colour scheme needs to be different ... and the
-- background vfx ... electric volts that spark out, ice particles and chills that come out and flood the floor").
-- World/VaultCellFX runs the shared base (seam ring, swirl, wrap-round coils, room dim, alarm, emergency pulse,
-- tremble, shock rings, vents); each theme here swaps what rides on it:
--   look:     body colour (energy), core colour, VertexColor gain, coil / seam texture, floor disc image, lamps' tint
--   room:     lamp(s, i, f, dim, k, climax, now, dt, tick) -> how the room's lamps behave (strobe / cold / fire / brownout)
--   begin:    the theme's own living layers (motes, floor fog, pour, flame tongues, magnet shards) -> f.own (cleaned up)
--   work:     secondary bursts through the build (arcs / frost / flame licks / grinder sparks), its sounds
--   converge: the last 0.35 s pull onto the door hub
--   blast:    the release burst
-- Element of the use = the machine's Element attr (tier 1 = the pick, tier 2+ = the gun's element).
-- Templates are built once per theme (Fx.burst pools per template: a new template per use would grow the pool).
local Fx = require(script.Parent.Parent.FX.Fx)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Lightning = require(script.Parent.Parent.FX.Lightning)

local Themes = {}

local rng = Random.new()
local WHITE = Color3.new(1, 1, 1)
local GRID4, ONESHOT = Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.OneShot
local ANY = NumberRange.new(0, 360)
local ALL = Vector2.new(180, 180)

local TEX = {
	energy = "rbxassetid://75662060254457", -- tools/fx/vault_tex.py
	shock = "rbxassetid://128003806311039",
	frost = "rbxassetid://128102834684597", -- ice_frost.png
	fire = "rbxassetid://116329085947431", -- fire_flow.png
	flux = "rbxassetid://78353830312413", -- metal_flux.png
	frostFloor = "rbxassetid://109954621596345", -- frost_floor.png
	floorIce = "rbxassetid://128307078300343", -- floor_*.png: RGBA discs for the floor SurfaceGui
	floorElectric = "rbxassetid://82039502637463",
	floorFire = "rbxassetid://114445036245301",
	floorMetal = "rbxassetid://116007842830802",
	flake = "rbxassetid://109953014584937", -- snowflake.png
	shard = "rbxassetid://92335526505778", -- shard.png (RGBA, lit)
	streak = "rbxassetid://16171607099",
	glow = "rbxassetid://16171607099",
	wisps = "rbxassetid://13013256540", -- 4x4 curling smoke
	darkSmoke = "rbxassetid://126533699507957", -- 4x4 thick smoke (Thumper)
	flame = "rbxassetid://13344777062", -- 4x4 flame tongue (Thumper)
	fireball = "rbxassetid://17703378809", -- 4x4 fireball (Thumper)
	sparkle = "rbxasset://textures/particles/sparkles_main.dds",
}

local function keys(...)
	local list = {}
	for i = 1, select("#", ...), 2 do
		table.insert(list, NumberSequenceKeypoint.new((select(i, ...)), (select(i + 1, ...))))
	end
	return NumberSequence.new(list)
end

local function colors(...)
	local list, n = {}, select("#", ...)
	for i = 1, n do
		list[i] = ColorSequenceKeypoint.new((i - 1) / (n - 1), (select(i, ...)))
	end
	return ColorSequence.new(list)
end

local function ease(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

-- the energy body colour: the hue pushed to >= 0.8 saturation (pale colours burn to white additively)
local function saturate(col: Color3): Color3
	local h, s, v = col:ToHSV()
	return Color3.fromHSV(h, math.max(s, 0.8), math.max(v, 0.9))
end

-- one throttled sound per theme event
local function zap(f, name: string, gap: number, at)
	local now = os.clock()
	if now - (f.zapAt or 0) > gap then
		f.zapAt = now
		Sfx.play(name, at)
	end
end

-- a living emitter of the theme's own, on a new attachment (machine space) -> cleaned up by VaultCellFX.stop
local function own(f, api, m, local_: Vector3, dir: Vector3?, props)
	local a = api.att(m, local_, dir)
	local e = Fx.emitter(props)
	e.Parent = a
	e.Enabled = true
	table.insert(f.own, a)
	return e
end

-- the lamps' default stutter (used by Electric's strobe and as the base of the others)
local function stutter(s, dt, tick, chance, deep)
	if tick and s.dip <= 0 and rng:NextNumber() < chance then
		s.dip = rng:NextNumber(0.04, 0.12 + 0.1 * deep)
		s.dipTo = rng:NextNumber(0, 0.35)
	end
	if s.dip > 0 then
		s.dip -= dt
		return s.dipTo
	end
	return 1
end

-- ELECTRIC ---------------------------------------------------------------------------------------------------------------
-- volts: arcs tube -> seam -> lamp, spark sprays off the seam, and in the climax bolts jump OUT of the machine onto the
-- floor round it; static ring on the floor; the room strobes
local ELEC = Color3.fromRGB(176, 146, 255)
Themes.Electric = {
	body = saturate(ELEC), core = ELEC:Lerp(WHITE, 0.7), gain = 3, tex = TEX.energy, floorImg = TEX.floorElectric,
	lampTint = ELEC, surgeTint = 0.6, floorR = { 3.6, 6 }, floorOn = 0.8, floorGlow = 2.6, floorSpin = 24,
	motes = { Texture = TEX.glow, Color = colors(ELEC:Lerp(WHITE, 0.5), saturate(ELEC)), Acceleration = Vector3.new(0, 1.2, 0) },
	fog = { Color = ColorSequence.new(Color3.fromRGB(196, 186, 255)) },
	vent = { Color = ColorSequence.new(Color3.fromRGB(232, 228, 255):Lerp(saturate(ELEC), 0.3)) },
	lamp = function(s, i, f, dim, k, climax, now, dt, tick)
		return dim * stutter(s, dt, tick, 0.015 + 0.03 * k + 0.25 * climax, climax), 0.35
	end,
	begin = function(m, f, api) end,
	work = function(m, f, api, k, climax, now)
		local th = f.th
		if now >= f.arcAt then
			api.randomArc(m, k, th.body)
			f.arcAt = now + math.max(1.4 - 1.3 * k - 0.05 * climax, 0.04) * rng:NextNumber(0.6, 1.4)
		end
		-- spark sprays off the seam
		if now >= (f.sprayAt or 0) and k > 0.15 then
			local a = rng:NextNumber(0, math.pi * 2)
			local p = api.rim(m, a)
			local out = m.at:VectorToWorldSpace(Vector3.new(math.cos(a), math.sin(a), -0.6).Unit)
			Fx.burst(f.kit.sparks, m.at * p, out, 3 + math.floor(8 * k))
			f.sprayAt = now + (1.2 - 0.9 * k) * rng:NextNumber(0.5, 1.3)
		end
		-- the climax: volts leave the machine and strike the floor round it
		if climax > 0 and now >= (f.outAt or 0) then
			local a = rng:NextNumber(-2.4, 2.4)
			local r = rng:NextNumber(3.6, 6.2)
			local floor = Vector3.new(math.sin(a) * r, 0.05, -1.4 - math.cos(a) * r)
			api.arc(m, api.rim(m), floor, 0.6 + 0.4 * climax, th.body, false)
			Fx.burst(f.kit.sparks, m.at * floor, Vector3.yAxis, 6)
			f.outAt = now + (0.45 - 0.3 * climax) * rng:NextNumber(0.6, 1.4)
		end
	end,
	converge = function(m, f, api, now)
		if now - f.arcAt > 0.05 then
			f.arcAt = now
			local from = rng:NextNumber() < 0.5 and api.pick(f.corners) or (f.tubeTops[1] and api.pick(f.tubeTops) or f.lampFoot)
			api.arc(m, from, api.hub(m), 1, f.th.body, rng:NextNumber() < 0.3)
		end
	end,
	blast = function(m, f, api)
		for i = 1, 3 do
			Fx.burst(f.kit.arcs, m.at * api.rim(m, i * 2.1), Vector3.yAxis, 2)
		end
		Fx.burst(f.kit.flare, m.at * m.bore.centre, Vector3.yAxis, 2)
		Fx.burst(f.kit.sparks, m.at * api.hub(m), m.at.LookVector * -1, 30)
	end,
}

-- ICE ----------------------------------------------------------------------------------------------------------------------
-- cold: frost crystals puff off the seam, heavy cold vapour pours out of the door's foot and floods the floor (the fog
-- spreads to ~11 studs), a frost front creeps out across the floor, snow drifts down through the machine; the lamps go
-- cold and steady with slow shallow flickers; the release throws ice shards and a vapour skirt
local ICE = Color3.fromRGB(143, 227, 255)
local ICE_BODY = saturate(ICE)
local iceKit
local function getIceKit()
	iceKit = iceKit or {
		flakes = Fx.emitter({ Texture = TEX.flake, LightEmission = 0.9, LightInfluence = 0.1, Brightness = 1.6,
			Color = colors(WHITE, ICE), Size = keys(0, 0.08, 0.2, 0.32, 1, 0.06), Transparency = keys(0, 1, 0.15, 0.05, 1, 1),
			Lifetime = NumberRange.new(0.8, 1.6), Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(40, 40), Drag = 3,
			Acceleration = Vector3.new(0, -1.5, 0), Rotation = ANY, RotSpeed = NumberRange.new(-180, 180) }),
		glints = Fx.emitter({ Texture = TEX.sparkle, LightEmission = 1, LightInfluence = 0, Color = ColorSequence.new(WHITE),
			Size = keys(0, 0.2, 1, 0), Lifetime = NumberRange.new(0.2, 0.5), Speed = NumberRange.new(3, 8), SpreadAngle = ALL, Drag = 4 }),
		chill = Fx.emitter({ Texture = TEX.wisps, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0.3, LightInfluence = 0.12,
			Color = ColorSequence.new(Color3.fromRGB(214, 240, 255)), Size = keys(0, 0.6, 1, 2.8), Transparency = keys(0, 1, 0.2, 0.5, 1, 1),
			Lifetime = NumberRange.new(1.2, 2), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(30, 30), Drag = 2,
			Acceleration = Vector3.new(0, -3, 0), Rotation = ANY, RotSpeed = NumberRange.new(-40, 40) }),
		shards = Fx.emitter({ Texture = TEX.streak, LightEmission = 1, LightInfluence = 0, Brightness = 2.5, Color = colors(WHITE, ICE),
			Size = keys(0, 0.34, 1, 0), Squash = NumberSequence.new(1.9), Orientation = Enum.ParticleOrientation.VelocityParallel,
			Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(18, 36), SpreadAngle = Vector2.new(70, 70), Drag = 2,
			Acceleration = Vector3.new(0, -40, 0) }),
		skirt = Fx.emitter({ Texture = TEX.wisps, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0.35, LightInfluence = 0.1,
			Color = ColorSequence.new(Color3.fromRGB(220, 244, 255)), Size = keys(0, 1.5, 1, 5.5), Transparency = keys(0, 0.3, 1, 1),
			Lifetime = NumberRange.new(0.9, 1.5), Speed = NumberRange.new(18, 28), SpreadAngle = Vector2.new(0, 180), Drag = 4,
			EmissionDirection = Enum.NormalId.Front, Rotation = ANY }),
		suck = Fx.emitter({ Texture = TEX.streak, LightEmission = 1, LightInfluence = 0, Brightness = 2, Color = colors(WHITE, ICE_BODY),
			Size = keys(0, 0, 1, 0.24), Squash = NumberSequence.new(1.7), Orientation = Enum.ParticleOrientation.VelocityParallel,
			Lifetime = NumberRange.new(0.14, 0.2), Speed = NumberRange.new(-22, -15), SpreadAngle = ALL }),
	}
	return iceKit
end
Themes.Ice = {
	body = ICE_BODY, core = ICE:Lerp(WHITE, 0.7), gain = 2.2, tex = TEX.frost, coilTex = TEX.energy, floorImg = TEX.floorIce,
	lampTint = Color3.fromRGB(110, 185, 255), surgeTint = 0.75, alarm = 0.4, floorR = { 2.4, 9.5 }, floorOn = 0.8, floorGlow = 1.1, floorSpin = 1.5,
	floorCol = ICE:Lerp(WHITE, 0.35),
	motes = { Texture = TEX.flake, Color = colors(WHITE, ICE), Acceleration = Vector3.new(0, -0.7, 0),
		Size = keys(0, 0, 0.15, 0.16, 1, 0.05), Brightness = 1.3 },
	fog = { Color = ColorSequence.new(Color3.fromRGB(206, 238, 255)), LightEmission = 0.35, LightInfluence = 0.25,
		Size = keys(0, 2, 1, 6.5), Transparency = keys(0, 1, 0.25, 0.5, 1, 1) },
	vent = { Color = ColorSequence.new(Color3.fromRGB(226, 246, 255)), LightEmission = 0.3, LightInfluence = 0.15 },
	flood = true, -- the floor fog spreads out over the room
	lamp = function(s, i, f, dim, k, climax, now, dt, tick)
		-- cold and steady: a deeper dim with slow shallow frost flickers, no strobe
		if tick and s.dip <= 0 and rng:NextNumber() < 0.008 + 0.02 * k + 0.06 * climax then
			s.dip = rng:NextNumber(0.12, 0.3)
			s.dipTo = rng:NextNumber(0.35, 0.65)
		end
		local level = dim * (1 - 0.3 * k)
		if s.dip > 0 then
			s.dip -= dt
			level *= s.dipTo
		end
		return level, 0.85
	end,
	begin = function(m, f, api)
		local kit = getIceKit()
		f.pour = own(f, api, m, m.bore.centre + Vector3.new(0, -2.05, -0.55), Vector3.new(0, -0.7, -0.7), {
			Texture = TEX.wisps, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0.3, LightInfluence = 0.12,
			Color = ColorSequence.new(Color3.fromRGB(214, 240, 255)), Size = keys(0, 0.5, 1, 3.2), Transparency = keys(0, 1, 0.2, 0.45, 1, 1),
			Lifetime = NumberRange.new(1.4, 2.2), Speed = NumberRange.new(0.8, 2), SpreadAngle = Vector2.new(35, 35), Drag = 1.5,
			Acceleration = Vector3.new(0, -2.5, 0), Rotation = ANY, RotSpeed = NumberRange.new(-30, 30), Rate = 0,
		})
		f.pourKit = kit
	end,
	work = function(m, f, api, k, climax, now)
		local kit = getIceKit()
		f.pour.Rate = k > 0.12 and (2 + 14 * k + 8 * climax) or 0
		if now >= f.arcAt then
			-- frost puffs off the seam; in the climax also off the wrap-round coils, all round the machine
			local a = rng:NextNumber(0, math.pi * 2)
			local out = m.at:VectorToWorldSpace(Vector3.new(math.cos(a), math.sin(a), -0.8).Unit)
			local at = m.at * api.rim(m, a)
			Fx.burst(kit.flakes, at, out, 3 + math.floor(7 * k))
			Fx.burst(kit.glints, at, out, 2 + math.floor(4 * k))
			Fx.burst(kit.chill, at, out, 1)
			if climax > 0 then
				local b = rng:NextNumber(0, math.pi * 2)
				local side = Vector3.new(math.cos(b) * 3.3, rng:NextNumber(1, 5.5), -0.3 + math.sin(b) * 3.3)
				Fx.burst(kit.flakes, m.at * side, m.at:VectorToWorldSpace(Vector3.new(math.cos(b), 0.2, math.sin(b))), 6)
				Fx.burst(kit.chill, m.at * side, Vector3.yAxis, 1)
			end
			zap(f, "VaultFrost", 0.55, m.bore.att)
			f.arcAt = now + math.max(1.2 - 1.05 * k - 0.05 * climax, 0.07) * rng:NextNumber(0.6, 1.4)
		end
	end,
	converge = function(m, f, api, now)
		local kit = getIceKit()
		if now - f.arcAt > 0.05 then
			f.arcAt = now
			local hub = m.at * api.hub(m)
			Fx.burst(kit.suck, hub, Vector3.yAxis, 6)
			Fx.burst(kit.glints, hub, Vector3.yAxis, 3)
		end
	end,
	blast = function(m, f, api)
		local kit = getIceKit()
		local hub, fwd = m.at * api.hub(m), m.at.LookVector * -1
		Fx.burst(kit.shards, hub, fwd, 40)
		Fx.burst(kit.flakes, hub, fwd, 30)
		Fx.burst(kit.glints, hub, fwd, 20)
		Fx.burst(kit.skirt, m.at * Vector3.new(0, 0.3, -3), Vector3.yAxis, 24)
		Sfx.play("VaultFreeze", m.bore.att)
	end,
}

-- FIRE ---------------------------------------------------------------------------------------------------------------------
-- heat: flame tongues lick out round the seam (more and taller as it builds), embers stream up through the machine,
-- dark smoke rolls out of the vents and lies low on the floor, a scorch glow spreads under it; the lamps flicker like
-- firelight with flare-ups in the climax; the release is a fireball out of the door
local FIRE = Color3.fromRGB(255, 122, 48)
local FIRE_BODY = saturate(FIRE)
local fireKit
local function getFireKit()
	fireKit = fireKit or {
		flame = Fx.emitter({ Texture = TEX.flame, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0.8, LightInfluence = 0,
			Brightness = 1.6, Color = colors(Color3.fromRGB(255, 232, 178), Color3.fromRGB(255, 128, 40), Color3.fromRGB(130, 40, 10)),
			Size = keys(0, 0.7, 1, 1.9), Transparency = keys(0, 0.15, 0.7, 0.3, 1, 1), Lifetime = NumberRange.new(0.35, 0.6),
			Speed = NumberRange.new(3, 7), SpreadAngle = Vector2.new(25, 25), Drag = 3, Acceleration = Vector3.new(0, 8, 0),
			Rotation = NumberRange.new(-25, 25) }),
		fireball = Fx.emitter({ Texture = TEX.fireball, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0.75, LightInfluence = 0,
			Brightness = 1.4, Color = colors(Color3.fromRGB(255, 226, 170), Color3.fromRGB(255, 140, 50), Color3.fromRGB(110, 40, 16)),
			Size = keys(0, 2, 0.3, 4.5, 1, 5.5), Transparency = keys(0, 0, 0.7, 0.2, 1, 1), Lifetime = NumberRange.new(0.45, 0.7),
			Speed = NumberRange.new(4, 10), SpreadAngle = Vector2.new(45, 45), Drag = 4, Rotation = ANY, RotSpeed = NumberRange.new(-60, 60) }),
		embers = Fx.emitter({ Texture = TEX.sparkle, LightEmission = 1, LightInfluence = 0, Brightness = 2,
			Color = colors(Color3.fromRGB(255, 210, 120), Color3.fromRGB(220, 60, 14)), Size = keys(0, 0.16, 1, 0),
			Lifetime = NumberRange.new(1, 2.2), Speed = NumberRange.new(3, 10), SpreadAngle = Vector2.new(60, 60), Drag = 2.5,
			Acceleration = Vector3.new(0, 3, 0) }),
		smoke = Fx.emitter({ Texture = TEX.darkSmoke, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightInfluence = 1,
			Color = colors(Color3.fromRGB(110, 74, 50), Color3.fromRGB(46, 43, 42)), Size = keys(0, 1.5, 1, 5),
			Transparency = keys(0, 0.3, 0.5, 0.5, 1, 1), Lifetime = NumberRange.new(1.4, 2.4), Speed = NumberRange.new(2, 5),
			SpreadAngle = Vector2.new(50, 50), Drag = 2, Acceleration = Vector3.new(0, 3, 0), Rotation = ANY, RotSpeed = NumberRange.new(-25, 25) }),
		flare = Fx.emitter({ Texture = "rbxassetid://10598374841", LightEmission = 1, LightInfluence = 0, Brightness = 2,
			Color = ColorSequence.new(Color3.fromRGB(255, 210, 150)), Size = keys(0, 3.5, 1, 0.5), Transparency = keys(0, 0.15, 1, 1),
			Lifetime = NumberRange.new(0.08, 0.14), Speed = NumberRange.new(0, 0), Rotation = ANY }),
	}
	return fireKit
end
Themes.Fire = {
	body = FIRE_BODY, core = Color3.fromRGB(255, 226, 170), gain = 2.6, tex = TEX.fire, floorImg = TEX.floorFire,
	lampTint = Color3.fromRGB(255, 140, 60), floorR = { 2.8, 5.2 }, floorOn = 0.75, floorGlow = 2, floorSpin = 8,
	motes = { Texture = TEX.sparkle, Color = colors(Color3.fromRGB(255, 214, 130), Color3.fromRGB(230, 70, 16)),
		Acceleration = Vector3.new(0, 3.5, 0), Size = keys(0, 0.18, 1, 0), Brightness = 2.2 },
	fog = { Color = ColorSequence.new(Color3.fromRGB(70, 60, 56)), LightEmission = 0, LightInfluence = 1,
		Transparency = keys(0, 1, 0.3, 0.78, 1, 1) },
	vent = { Texture = TEX.darkSmoke, Color = colors(Color3.fromRGB(120, 84, 60), Color3.fromRGB(50, 46, 44)), LightEmission = 0, LightInfluence = 1 },
	lamp = function(s, i, f, dim, k, climax, now, dt, tick)
		-- firelight: a constant uneven flicker, flare-ups in the climax
		local flick = 0.72 + 0.28 * math.noise(i * 1.7, now * 6) + 0.12 * math.noise(i * 3.1, now * 17)
		if tick and s.dip <= 0 and rng:NextNumber() < 0.08 * climax then
			s.dip = rng:NextNumber(0.06, 0.16)
			s.dipTo = rng:NextNumber(1.4, 1.9)
		end
		local level = dim * flick
		if s.dip > 0 then
			s.dip -= dt
			level *= s.dipTo
		end
		return level, 0.5
	end,
	begin = function(m, f, api)
		local kit = getFireKit()
		-- flame tongues licking out of the seam at 8 points round it (off until the build)
		f.tongues = {}
		for i = 1, 8 do
			local a = (i - 0.5) / 8 * math.pi * 2
			local dir = Vector3.new(math.cos(a) * 0.6, math.sin(a) * 0.6 + 0.35, -0.7)
			local e = own(f, api, m, api.rim(m, a), dir, {})
			for _, prop in { "Texture", "FlipbookLayout", "FlipbookMode", "LightEmission", "LightInfluence", "Brightness", "Color",
				"Size", "Transparency", "Lifetime", "Speed", "SpreadAngle", "Drag", "Acceleration", "Rotation" } do
				e[prop] = kit.flame[prop]
			end
			e.Rate = 0
			table.insert(f.tongues, e)
		end
		f.crackle = Sfx.loop("FireCrackle", m.bore.att)
		if f.crackle then
			f.crackle.Volume = 0
			table.insert(f.own, f.crackle)
		end
	end,
	work = function(m, f, api, k, climax, now)
		local kit = getFireKit()
		local on = ease((k - 0.08) / 0.3)
		for i, e in f.tongues do
			e.Rate = on * (1.5 + 9 * k + 6 * climax) * (0.6 + 0.4 * math.noise(i, now * 0.8))
			e.Size = keys(0, 0.5 + 0.6 * k, 1, 1.2 + 1.6 * k)
		end
		if f.crackle then
			f.crackle.Volume = 0.15 + 0.45 * k
		end
		if now >= f.arcAt then
			-- a lick: a bigger tongue out of the seam, embers spat with it
			local a = rng:NextNumber(0, math.pi * 2)
			local out = m.at:VectorToWorldSpace(Vector3.new(math.cos(a) * 0.6, math.sin(a) * 0.6 + 0.3, -0.75).Unit)
			local at = m.at * api.rim(m, a)
			Fx.burst(kit.flame, at, out, 2 + math.floor(3 * k))
			Fx.burst(kit.embers, at, out, 4 + math.floor(10 * k))
			if climax > 0 then
				Fx.burst(kit.smoke, m.at * Vector3.new(rng:NextNumber(-2.5, 2.5), 6.4, -0.5), Vector3.yAxis, 1)
			end
			zap(f, "VaultFlame", 0.35, m.bore.att)
			f.arcAt = now + math.max(1.0 - 0.85 * k - 0.05 * climax, 0.08) * rng:NextNumber(0.6, 1.4)
		end
	end,
	converge = function(m, f, api, now)
		local kit = getFireKit()
		if now - f.arcAt > 0.06 then
			f.arcAt = now
			local hub = m.at * api.hub(m)
			Fx.burst(kit.flare, hub, Vector3.yAxis, 1)
			Fx.burst(kit.flame, hub, m.at.LookVector * -1, 2)
		end
	end,
	blast = function(m, f, api)
		local kit = getFireKit()
		local hub, fwd = m.at * api.hub(m), m.at.LookVector * -1
		Fx.burst(kit.fireball, hub, fwd, 6)
		Fx.burst(kit.flame, hub, fwd, 10)
		Fx.burst(kit.embers, hub, fwd, 40)
		Fx.burst(kit.smoke, hub + Vector3.new(0, 1, 0), Vector3.yAxis, 8)
		Fx.burst(kit.flare, hub, Vector3.yAxis, 2)
		Sfx.play("VaultFireBurst", m.bore.att)
	end,
}

-- METAL --------------------------------------------------------------------------------------------------------------------
-- steel: a molten-hot seam on a cool steel field, grinder-spark showers rip off the seam and bounce on the floor,
-- magnetised shards are pulled in onto the machine from all round, a flux ring turns on the floor; every shower draws the
-- room's power (all lamps dip together, a brownout), a heavy rhythmic thrum in the climax; the release sprays sparks
-- and shards everywhere
local STEEL = Color3.fromRGB(128, 160, 212)
local HOT = Color3.fromRGB(255, 196, 120)
local metalKit
local function getMetalKit()
	metalKit = metalKit or {
		sparks = Fx.emitter({ Texture = TEX.streak, LightEmission = 1, LightInfluence = 0, Brightness = 3,
			Color = colors(Color3.fromRGB(255, 248, 220), Color3.fromRGB(255, 160, 50), Color3.fromRGB(190, 60, 10)),
			Size = keys(0, 0.28, 1, 0), Squash = NumberSequence.new(2.2), Orientation = Enum.ParticleOrientation.VelocityParallel,
			Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(14, 28), SpreadAngle = Vector2.new(12, 12), Drag = 1.2,
			Acceleration = Vector3.new(0, -45, 0) }),
		bounce = Fx.emitter({ Texture = TEX.streak, LightEmission = 1, LightInfluence = 0, Brightness = 2.5,
			Color = colors(Color3.fromRGB(255, 220, 150), Color3.fromRGB(220, 90, 20)), Size = keys(0, 0.12, 1, 0),
			Squash = NumberSequence.new(1.6), Orientation = Enum.ParticleOrientation.VelocityParallel,
			Lifetime = NumberRange.new(0.2, 0.5), Speed = NumberRange.new(3, 9), SpreadAngle = Vector2.new(70, 70), Drag = 2,
			Acceleration = Vector3.new(0, -40, 0) }),
		spray = Fx.emitter({ Texture = TEX.streak, LightEmission = 1, LightInfluence = 0, Brightness = 3,
			Color = colors(Color3.fromRGB(255, 248, 220), Color3.fromRGB(255, 150, 40)), Size = keys(0, 0.24, 1, 0),
			Squash = NumberSequence.new(1.9), Orientation = Enum.ParticleOrientation.VelocityParallel,
			Lifetime = NumberRange.new(0.5, 1.2), Speed = NumberRange.new(16, 34), SpreadAngle = ALL, Drag = 1.5,
			Acceleration = Vector3.new(0, -45, 0) }),
		shards = Fx.emitter({ Texture = TEX.shard, LightEmission = 0.15, LightInfluence = 1, Size = keys(0, 0.3, 1, 0.2),
			Transparency = keys(0, 0, 0.85, 0, 1, 1), Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(8, 18),
			SpreadAngle = Vector2.new(80, 80), Drag = 1.5, Acceleration = Vector3.new(0, -30, 0), Rotation = ANY,
			RotSpeed = NumberRange.new(-500, 500) }),
		suck = Fx.emitter({ Texture = TEX.shard, LightEmission = 0.2, LightInfluence = 1, Size = keys(0, 0.26, 1, 0.1),
			Lifetime = NumberRange.new(0.16, 0.22), Speed = NumberRange.new(-20, -14), SpreadAngle = ALL, Rotation = ANY,
			RotSpeed = NumberRange.new(-600, 600) }),
		smoke = Fx.emitter({ Texture = TEX.wisps, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightInfluence = 1,
			Color = ColorSequence.new(Color3.fromRGB(96, 98, 104)), Size = keys(0, 1, 1, 3.6), Transparency = keys(0, 0.45, 1, 1),
			Lifetime = NumberRange.new(1, 1.8), Speed = NumberRange.new(1.5, 3), SpreadAngle = Vector2.new(40, 40),
			Acceleration = Vector3.new(0, 2.5, 0), Rotation = ANY, RotSpeed = NumberRange.new(-30, 30) }),
	}
	return metalKit
end

local function shower(m, f, api, k, a: number?)
	local kit = getMetalKit()
	a = a or (rng:NextNumber() < 0.7 and rng:NextNumber(math.pi * 1.05, math.pi * 1.95) or rng:NextNumber(0, math.pi * 2))
	local radial = Vector3.new(math.cos(a), math.sin(a), 0)
	-- off the seam tangentially, like a grinding wheel, angled out of the door
	local tangent = Vector3.new(-math.sin(a), math.cos(a), 0) * (rng:NextNumber() < 0.5 and 1 or -1)
	local dir = (tangent + radial * 0.35 + Vector3.new(0, 0, -0.55)).Unit
	local p = api.rim(m, a)
	Fx.burst(kit.sparks, m.at * p, m.at:VectorToWorldSpace(dir), 8 + math.floor(22 * k))
	-- they land and bounce a beat later
	local land = Vector3.new(p.X + dir.X * 2.2, 0.06, p.Z + dir.Z * 2.2 - 0.8)
	task.delay(0.22, function()
		Fx.burst(kit.bounce, m.at * land, Vector3.yAxis, 6 + math.floor(8 * k))
	end)
	zap(f, "VaultGrind", 0.3, m.bore.att)
	-- the shower draws power: every lamp dips together
	f.brown = rng:NextNumber(0.07, 0.14 + 0.08 * k)
end

Themes.Metal = {
	body = STEEL, core = HOT, gain = 2.4, tex = TEX.energy, coilTex = TEX.energy, floorImg = TEX.floorMetal,
	ringCol = Color3.fromRGB(255, 104, 18), -- a molten seam on a cool steel field
	helixCol = Color3.fromRGB(140, 175, 235),
	lampTint = Color3.fromRGB(160, 185, 230), alarm = 0.55, floorR = { 3.6, 4.8 }, floorOn = 0.85, floorGlow = 2.2, floorSpin = 40,
	motes = { Texture = TEX.sparkle, Color = colors(HOT, Color3.fromRGB(255, 150, 50)), Acceleration = Vector3.new(0, -2, 0),
		Size = keys(0, 0.1, 1, 0), Brightness = 2 },
	fog = { Color = ColorSequence.new(Color3.fromRGB(88, 90, 96)), LightEmission = 0, LightInfluence = 1,
		Transparency = keys(0, 1, 0.3, 0.75, 1, 1) },
	vent = { Color = ColorSequence.new(Color3.fromRGB(120, 122, 128)), LightEmission = 0, LightInfluence = 1 },
	lamp = function(s, i, f, dim, k, climax, now, dt, tick)
		-- a dark workshop: the lamps sink as it builds so the sparks + the grinder's own light carry the room
		local level = dim * (1 - 0.45 * k)
		if (f.brown or 0) > 0 then
			level *= 0.3
		end
		if climax > 0 then
			-- the heavy thrum: every lamp throbs together, 3x a second
			local thrum = 0.5 + 0.5 * math.sin(now * math.pi * 2 * 3)
			level *= 1 - 0.55 * climax * thrum
		end
		return level, 0.8 -- 0.5 cancelled to grey against the warm base lamps (review M1)
	end,
	begin = function(m, f, api)
		-- magnetised shards pulled in onto the machine from a cylinder round it (ShapeInOut Inward)
		local shell = Instance.new("Part")
		shell.Anchored, shell.CanCollide, shell.CanTouch, shell.CanQuery, shell.Transparency = true, false, false, false, 1
		shell.Shape = Enum.PartType.Cylinder
		shell.Size = Vector3.new(6, 8.6, 8.6)
		shell.CFrame = m.at * CFrame.new(0, 3.2, -0.6) * CFrame.Angles(0, 0, math.pi / 2)
		shell.Parent = Fx.folder
		table.insert(f.own, shell)
		local e = Fx.emitter({ Texture = TEX.shard, LightEmission = 0.15, LightInfluence = 1, Size = keys(0, 0.2, 1, 0.12),
			Transparency = keys(0, 1, 0.15, 0, 0.9, 0, 1, 1), Lifetime = NumberRange.new(0.9, 1.3), Speed = NumberRange.new(1.4, 2.6),
			Shape = Enum.ParticleEmitterShape.Cylinder, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
			ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, Rotation = ANY, RotSpeed = NumberRange.new(-400, 400), Rate = 0 })
		e.Parent = shell
		e.Enabled = true
		f.magnet = e
		-- the grinding point: runs round the seam throwing a continuous fan of sparks, lighting the room orange
		local g = api.att(m, api.rim(m, 0))
		table.insert(f.own, g)
		local kit = getMetalKit()
		local fan = Fx.emitter({})
		for _, prop in { "Texture", "LightEmission", "LightInfluence", "Brightness", "Color", "Size", "Squash", "Orientation",
			"Lifetime", "Speed", "SpreadAngle", "Drag", "Acceleration" } do
			fan[prop] = kit.sparks[prop]
		end
		fan.SpreadAngle = Vector2.new(18, 18)
		fan.Rate, fan.Enabled = 0, true
		fan.Parent = g
		local hot = Fx.emitter({ Texture = "rbxassetid://10598374841", LightEmission = 1, LightInfluence = 0, Brightness = 3,
			Color = ColorSequence.new(Color3.fromRGB(255, 230, 180)), Size = keys(0, 1.6, 1, 0.6), Transparency = keys(0, 0.2, 1, 1),
			Lifetime = NumberRange.new(0.05, 0.09), Speed = NumberRange.new(0, 0), Rotation = ANY, LockedToPart = true, Rate = 0 })
		hot.Enabled = true
		hot.Parent = g
		local glow = Instance.new("PointLight")
		glow.Color, glow.Range, glow.Brightness, glow.Shadows = Color3.fromRGB(255, 150, 60), 6, 0, false
		glow.Parent = g
		f.grinder = { att = g, fan = fan, hot = hot, glow = glow, a = math.pi * 1.5 }
	end,
	work = function(m, f, api, k, climax, now, dt)
		f.brown = math.max((f.brown or 0) - dt, 0)
		f.magnet.Rate = k > 0.1 and (3 + 30 * k + 20 * climax) or 0
		-- the grinding point creeps round the seam, faster as it builds
		local gr = f.grinder
		local on = ease((k - 0.15) / 0.25)
		gr.a += dt * (0.6 + 2.6 * k)
		local radial = Vector3.new(math.cos(gr.a), math.sin(gr.a), 0)
		local tangent = Vector3.new(-math.sin(gr.a), math.cos(gr.a), 0)
		gr.att.WorldCFrame = Fx.facing(m.at * api.rim(m, gr.a), m.at:VectorToWorldSpace((tangent + radial * 0.3 + Vector3.new(0, 0, -0.5)).Unit))
		gr.fan.Rate = on * (40 + 160 * k + 80 * climax)
		gr.hot.Rate = on * 40
		gr.glow.Brightness = on * (0.75 + 1.25 * k) * (0.6 + 0.4 * rng:NextNumber())
		if now >= f.arcAt then
			shower(m, f, api, k)
			if climax > 0.3 and rng:NextNumber() < 0.6 then
				shower(m, f, api, k)
			end
			if climax > 0 then
				Fx.burst(getMetalKit().smoke, m.at * Vector3.new(rng:NextNumber(-2.5, 2.5), 6.3, -0.5), Vector3.yAxis, 1)
			end
			f.arcAt = now + math.max(1.1 - 0.95 * k - 0.05 * climax, 0.08) * rng:NextNumber(0.6, 1.4)
		end
	end,
	converge = function(m, f, api, now)
		local kit = getMetalKit()
		if now - f.arcAt > 0.05 then
			f.arcAt = now
			local hub = m.at * api.hub(m)
			Fx.burst(kit.suck, hub, Vector3.yAxis, 6)
			Fx.burst(kit.bounce, hub, m.at.LookVector * -1, 4)
		end
	end,
	blast = function(m, f, api)
		local kit = getMetalKit()
		local hub, fwd = m.at * api.hub(m), m.at.LookVector * -1
		Fx.burst(kit.spray, hub, fwd, 70)
		Fx.burst(kit.shards, hub, fwd, 24)
		Fx.burst(kit.smoke, hub + Vector3.new(0, 1, 0), Vector3.yAxis, 6)
		Sfx.play("MetalCreak", m.bore.att)
	end,
}

-- the electric kit (arcs, forks, flare, sparks) for every theme's Lightning use, one per colour
local lightningKits = {}
function Themes.kit(element: string, col: Color3)
	lightningKits[element] = lightningKits[element] or Lightning.kit(col)
	return lightningKits[element]
end

function Themes.get(element: string?)
	return Themes[element or ""] or Themes.Electric
end

Themes.TEX = TEX
return Themes
