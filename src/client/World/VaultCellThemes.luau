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
--   after:    (optional) the release's own course after the door opens (since = s since the blast): Electric's room
--             discharge, Ice's lingering mist, Fire's ring of fire, Metal's dripping sparks
--   loops:    { name, volume at k 0, at k 1, + in the climax } sound beds under the build; tail = s they fade after it
--   shake / blastKick / screen / strobeTail: Ice's earlier tremble + frost vignette, Electric's discharge strobe
-- Element of the use = the machine's Element attr (tier 1 = the pick, tier 2+ = the gun's element).
-- Templates are built once per theme (Fx.burst pools per template: a new template per use would grow the pool).
local Fx = require(script.Parent.Parent.FX.Fx)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local Lightning = require(script.Parent.Parent.FX.Lightning)

local Themes = {}

local rng = Random.new()
-- a release burst's count x the upgrade tier's drama (VaultCellFX TIER: tier II / III blow bigger)
local function n(f, count: number): number
	return math.round(count * (f.drama or 1) ^ 1.3)
end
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
	spark = "rbxassetid://124590371473978", -- spark.png: thin white-hot line, head up (VelocityParallel)
	frostVignette = "rbxassetid://115855329831922", -- frost_vignette.png: screen-edge frost (RGBA)
}

-- a ray filter that ignores the machine, our own effects and every character (Electric's discharge)
local function roomParams(m)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip = { m.model, Fx.folder }
	for _, p in game:GetService("Players"):GetPlayers() do
		if p.Character then
			table.insert(skip, p.Character)
		end
	end
	local z = workspace:FindFirstChild("Zombies")
	if z then
		table.insert(skip, z)
	end
	params.FilterDescendantsInstances = skip
	return params
end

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
	lampTint = ELEC, surgeTint = 0.6, topTint = 0.5, floorR = { 3.6, 6 }, floorOn = 0.8, floorGlow = 2.6, floorSpin = 24,
	loops = { { "ElecBuzz", 0.15, 0.9, 0.2 }, { "ElecTesla", 0, 0.25, 0.9 } },
	tail = 1.6, strobeTail = 1.1, blastKick = 0.6,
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
			f.sprayAt = now + math.max(1.2 - 0.9 * k, 0.12) * rng:NextNumber(0.5, 1.3) -- floored: tier III k > 1 (review T3)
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
			Fx.burst(f.kit.arcs, m.at * api.rim(m, i * 2.1), Vector3.yAxis, n(f, 2))
		end
		Fx.burst(f.kit.flare, m.at * m.bore.centre, Vector3.yAxis, n(f, 4))
		Fx.burst(f.kit.sparks, m.at * api.hub(m), m.at.LookVector, n(f, 60))
		f.voltAt, f.voltParams = 0, roomParams(m)
		f.voltLampAt = os.clock() + 0.3 -- the first lit bolt waits for the beacon light to go out (<= 4 lights, review F4)
		Sfx.play("ElecBlast", m.bore.att)
		Sfx.play("ElecZap", m.bore.att)
	end,
	-- the discharge (user 2026-12-07: "an electrical explosion where volts come out of the machine and fill the room for
	-- a second"): for 1.1 s bolts leave the machine every ~0.05 s and strike the walls, ceiling and floor all round
	after = function(m, f, api, since)
		if since > 1.1 * (f.drama or 1) or os.clock() < (f.voltAt or 0) then
			return
		end
		f.voltAt = os.clock() + rng:NextNumber(0.035, 0.07)
		local origin = m.at * Vector3.new(0, 3.2, -1.2)
		local dir = m.at:VectorToWorldSpace(Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.55, 0.9), rng:NextNumber(-1, 0.3))).Unit
		local hit = workspace:Raycast(origin, dir * 22, f.voltParams)
		local to = hit and hit.Position or origin + dir * 14
		local from = rng:NextNumber() < 0.5 and api.hub(m) or api.rim(m)
		-- one lit bolt at a time (each lit bolt carries its own PointLight: overlapping ones made 5 lights, review F4)
		local lit = os.clock() > (f.voltLampAt or 0)
		if lit then
			f.voltLampAt = os.clock() + 0.5
		end
		api.arc(m, from, m.at:PointToObjectSpace(to), 1, f.th.body, lit)
		Fx.burst(f.kit.flare, to, Vector3.yAxis, 1)
		if rng:NextNumber() < 0.25 then
			Sfx.play("ElecZap", to)
		end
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
		flakes = Fx.emitter({ Texture = TEX.flake, LightEmission = 1, LightInfluence = 0, Brightness = 1.6,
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
			Size = keys(0, 0.34, 1, 0), Squash = NumberSequence.new(1.9), Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(90, 90),
			Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(18, 36), SpreadAngle = Vector2.new(70, 70), Drag = 2,
			Acceleration = Vector3.new(0, -40, 0) }),
		skirt = Fx.emitter({ Texture = TEX.wisps, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0.35, LightInfluence = 0.1,
			Color = ColorSequence.new(Color3.fromRGB(220, 244, 255)), Size = keys(0, 2, 1, 8.5), Transparency = keys(0, 0.25, 1, 1),
			Lifetime = NumberRange.new(1.4, 2.4), Speed = NumberRange.new(22, 34), SpreadAngle = Vector2.new(0, 180), Drag = 3,
			EmissionDirection = Enum.NormalId.Front, Rotation = ANY }),
		-- the release's mist explosion (user 2026-12-07 "more of a mist explosion as it comes out")
		mist = Fx.emitter({ Texture = TEX.wisps, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0.4, LightInfluence = 0.1,
			Color = ColorSequence.new(Color3.fromRGB(228, 246, 255)), Size = keys(0, 2.5, 0.4, 7, 1, 11),
			Transparency = keys(0, 0.2, 0.5, 0.45, 1, 1), Lifetime = NumberRange.new(1.8, 3), Speed = NumberRange.new(16, 30),
			SpreadAngle = Vector2.new(70, 70), Drag = 2.2, Acceleration = Vector3.new(0, 0.6, 0), Rotation = ANY,
			RotSpeed = NumberRange.new(-40, 40) }),
		suck = Fx.emitter({ Texture = TEX.streak, LightEmission = 1, LightInfluence = 0, Brightness = 2, Color = colors(WHITE, ICE_BODY),
			Size = keys(0, 0, 1, 0.24), Squash = NumberSequence.new(1.7), Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(90, 90),
			Lifetime = NumberRange.new(0.14, 0.2), Speed = NumberRange.new(-22, -15), SpreadAngle = ALL }),
	}
	return iceKit
end
Themes.Ice = {
	body = ICE_BODY, core = ICE:Lerp(WHITE, 0.7), gain = 2.2, tex = TEX.frost, coilTex = TEX.energy, floorImg = TEX.floorIce,
	lampTint = Color3.fromRGB(110, 185, 255), surgeTint = 0.75, alarm = 0.4, topLamp = 0.35, topTint = 0.85, floorR = { 2.4, 9.5 }, floorOn = 0.8, floorGlow = 1.1, floorSpin = 1.5,
	floorCol = ICE:Lerp(WHITE, 0.35),
	motes = { Texture = TEX.flake, Color = colors(WHITE, ICE), Acceleration = Vector3.new(0, -0.7, 0),
		Size = keys(0, 0, 0.15, 0.16, 1, 0.05), Brightness = 1.3 },
	fog = { Color = ColorSequence.new(Color3.fromRGB(206, 238, 255)), LightEmission = 0.35, LightInfluence = 0.25,
		Size = keys(0, 2, 1, 6.5), Transparency = keys(0, 1, 0.25, 0.5, 1, 1) },
	vent = { Color = ColorSequence.new(Color3.fromRGB(226, 246, 255)), LightEmission = 0.3, LightInfluence = 0.15 },
	flood = true, -- the floor fog spreads out over the room
	loops = { { "IceWind", 0.25, 1, 0.3 }, { "IceCreak", 0.1, 0.7, 0.3 } },
	tail = 3, blastKick = 1.1,
	shake = { from = 0.25, gain = 1.25 }, -- the cold rattles you earlier and harder (user 2026-12-07)
	-- frost creeps in from the screen's edges the closer you stand (user 2026-12-07 "screen gets colder on outskirts")
	screen = { image = TEX.frostVignette, color = Color3.fromRGB(178, 226, 255), tint = Color3.fromRGB(180, 216, 255), reach = 30 },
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
			if rng:NextNumber() < 0.25 + 0.3 * k then
				Sfx.play("IceCrack", m.at * api.rim(m))
			end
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
		local hub, fwd = m.at * api.hub(m), m.at.LookVector
		Fx.burst(kit.shards, hub, fwd, n(f, 40))
		Fx.burst(kit.flakes, hub, fwd, n(f, 30))
		Fx.burst(kit.glints, hub, fwd, n(f, 20))
		Fx.burst(kit.skirt, m.at * Vector3.new(0, 0.3, -3), Vector3.yAxis, n(f, 36))
		Fx.burst(kit.mist, hub, fwd, n(f, 30))
		Fx.burst(kit.mist, m.at * Vector3.new(0, 4, -1), Vector3.yAxis, n(f, 12))
		task.delay(0.18, function()
			Fx.burst(kit.mist, hub, fwd, n(f, 18))
			for _, e in f.vents or {} do
				e:Emit(n(f, 20))
			end
		end)
		Sfx.play("VaultFreeze", m.bore.att)
		Sfx.play("IceMist", m.bore.att)
		Sfx.play("IceShatter", m.bore.att)
	end,
	-- the mist hangs on the floor and keeps spreading for a few seconds
	after = function(m, f, api, since)
		f.fog.Rate = 36 * math.max(0, 1 - since / 3.5)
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
	loops = { { "FireCrackle", 0.25, 0.9, 0.2 }, { "FireRoar", 0, 0.5, 0.7 } },
	tail = 3.6, blastKick = 0.7,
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
	end,
	work = function(m, f, api, k, climax, now)
		local kit = getFireKit()
		local on = ease((k - 0.08) / 0.3)
		for i, e in f.tongues do
			e.Rate = on * (1.5 + 9 * k + 6 * climax) * (0.6 + 0.4 * math.noise(i, now * 0.8))
			e.Size = keys(0, 0.5 + 0.6 * k, 1, 1.2 + 1.6 * k)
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
			if rng:NextNumber() < 0.2 + 0.3 * k then
				Sfx.play("FireWhoosh", at)
			end
			f.arcAt = now + math.max(1.0 - 0.85 * k - 0.05 * climax, 0.08) * rng:NextNumber(0.6, 1.4)
		end
	end,
	converge = function(m, f, api, now)
		local kit = getFireKit()
		if now - f.arcAt > 0.06 then
			f.arcAt = now
			local hub = m.at * api.hub(m)
			Fx.burst(kit.flare, hub, Vector3.yAxis, 1)
			Fx.burst(kit.flame, hub, m.at.LookVector, 2)
		end
	end,
	blast = function(m, f, api)
		local kit = getFireKit()
		local hub, fwd = m.at * api.hub(m), m.at.LookVector
		Fx.burst(kit.fireball, hub, fwd, n(f, 6))
		Fx.burst(kit.flame, hub, fwd, n(f, 10))
		Fx.burst(kit.embers, hub, fwd, n(f, 40))
		Fx.burst(kit.smoke, hub + Vector3.new(0, 1, 0), Vector3.yAxis, n(f, 8))
		Fx.burst(kit.flare, hub, Vector3.yAxis, n(f, 2))
		task.delay(0.3, function()
			Fx.burst(kit.fireball, hub, fwd, n(f, 4))
			Fx.burst(kit.flame, hub, fwd, n(f, 8))
		end)
		Sfx.play("VaultFireBurst", m.bore.att)
		Sfx.play("FireBlast", m.bore.att)
		-- the ring of fire (user 2026-12-07: "flames make a ring of fire around the machine that floods the floor, spreads
		-- across, then disappears"): flame jets on a ring that rolls out over the floor, a burning band behind it, one
		-- orange light; the door keeps belching flame for 2 s
		local carrier = Instance.new("Part")
		carrier.Anchored, carrier.CanCollide, carrier.CanTouch, carrier.CanQuery, carrier.Transparency = true, false, false, false, 1
		carrier.Size, carrier.CFrame = Vector3.one * 0.2, m.at * CFrame.new(0, 0.15, -1.2)
		carrier.Parent = Fx.folder
		table.insert(f.own, carrier)
		local ring = { carrier = carrier, outer = {}, inner = {} }
		local function jet(list, props)
			local a = Instance.new("Attachment")
			a.Parent = carrier
			local e = Fx.emitter(props)
			e:SetAttribute("Late", true)
			e.Rate, e.Enabled = 0, true
			e.Parent = a
			table.insert(list, { att = a, e = e })
		end
		local flameProps = {
			Texture = TEX.flame, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0.8, LightInfluence = 0, Brightness = 1.7,
			Color = colors(Color3.fromRGB(255, 232, 178), Color3.fromRGB(255, 128, 40), Color3.fromRGB(130, 40, 10)),
			Size = keys(0, 1, 1, 2.6), Transparency = keys(0, 0.15, 0.7, 0.35, 1, 1), Lifetime = NumberRange.new(0.4, 0.7),
			Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(20, 20), Drag = 2, Acceleration = Vector3.new(0, 9, 0),
			Rotation = NumberRange.new(-25, 25), EmissionDirection = Enum.NormalId.Top,
		}
		for _ = 1, 28 do
			jet(ring.outer, flameProps)
		end
		flameProps.Size = keys(0, 0.7, 1, 1.6)
		for _ = 1, 14 do
			jet(ring.inner, flameProps)
		end
		ring.embers = Fx.emitter({})
		for _, prop in { "Texture", "LightEmission", "LightInfluence", "Brightness", "Color", "Size", "Lifetime", "Speed",
			"SpreadAngle", "Drag", "Acceleration" } do
			ring.embers[prop] = kit.embers[prop]
		end
		ring.embers.Shape = Enum.ParticleEmitterShape.Disc
		ring.embers.EmissionDirection = Enum.NormalId.Top
		ring.embers.Rate, ring.embers.Enabled = 0, true
		ring.embers:SetAttribute("Late", true)
		ring.embers.Parent = carrier
		ring.door = own(f, api, m, api.hub(m), Vector3.new(0, 0.15, -1), flameProps)
		ring.door:SetAttribute("Late", true)
		ring.door.Size, ring.door.Speed, ring.door.Acceleration = keys(0, 1.2, 1, 3.4), NumberRange.new(6, 12), Vector3.new(0, 5, 0)
		ring.door.SpreadAngle = Vector2.new(25, 25)
		for _, d in ring.door.Parent:GetChildren() do
			d:SetAttribute("Late", true)
		end
		f.fireRing = ring
	end,
	after = function(m, f, api, since)
		local ring = f.fireRing
		if not ring then
			return
		end
		local u = math.clamp(since / 1.4, 0, 1)
		local r = 3.4 + 8 * (f.drama or 1) ^ 0.6 * (1 - (1 - u) ^ 2) -- rolls out fast, slows at the edge (further on tier II / III)
		local life = since < 1.4 * (f.drama or 1) and 1 or math.max(0, 1 - (since - 1.4 * (f.drama or 1)) / 1.8)
		for i, j in ring.outer do
			local a = (i - 0.5) / #ring.outer * math.pi * 2
			j.att.Position = Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			j.e.Rate = 24 * life * (0.75 + 0.25 * math.noise(i * 0.7, since * 3))
		end
		for i, j in ring.inner do
			local a = (i - 0.5) / #ring.inner * math.pi * 2 + 0.2
			local ri = 2.6 + (r - 2.6) * 0.55
			j.att.Position = Vector3.new(math.cos(a) * ri, 0, math.sin(a) * ri)
			j.e.Rate = 12 * life
		end
		ring.embers.Shape = Enum.ParticleEmitterShape.Disc
		ring.carrier.Size = Vector3.new(r * 2, 0.2, r * 2)
		ring.embers.Rate = 40 * life
		ring.door.Rate = 45 * math.max(0, 1 - since / 2)
		-- the scorch disc rides out under the ring, then cools
		f.floorPart.Size = Vector3.new(r * 2.2, 0.05, r * 2.2)
		f.floorImg.ImageTransparency = 1 - 0.85 * life
	end,
}

-- METAL --------------------------------------------------------------------------------------------------------------------
-- steel. Sparks remade twice on the user's word (2026-12-07: "the sparks are terrible", then "remake it entirely, look at
-- the sparks other games use, more spread across the room with more gaps"): no particle showers. A pool of little
-- ballistic sparks, each a body we move ourselves drawing a thin white-hot Trail; every hammer blow flings only a few,
-- fast and wide, so each one reads on its own; they arc across the room, cool from white to orange to red, hit the
-- floor / walls (raycast) and skip along before they die. Heavy CLANKS with a hot flash at the hit, steam rolling round
-- the machine's base, every blow dips the room's power (a brownout), a heavy thrum in the climax; the release flings a
-- big burst right across the room + a steam blast + a metal slam.
local STEEL = Color3.fromRGB(128, 160, 212)
local HOT = Color3.fromRGB(255, 196, 120)
local SPARK_MAX = 80
local SPARK_HOT = Color3.fromRGB(255, 250, 228)
local SPARK_MID = Color3.fromRGB(255, 170, 60)
local SPARK_COLD = Color3.fromRGB(200, 60, 18)
local metalKit
local function getMetalKit()
	metalKit = metalKit or {
		flash = Fx.emitter({ Texture = "rbxassetid://10598374841", LightEmission = 1, LightInfluence = 0, Brightness = 3,
			Color = ColorSequence.new(Color3.fromRGB(255, 236, 190)), Size = keys(0, 1.6, 1, 0.3), Transparency = keys(0, 0.1, 1, 1),
			Lifetime = NumberRange.new(0.05, 0.09), Speed = NumberRange.new(0, 0), Rotation = ANY }),
		shards = Fx.emitter({ Texture = TEX.shard, LightEmission = 0.15, LightInfluence = 1, Size = keys(0, 0.3, 1, 0.2),
			Transparency = keys(0, 0, 0.85, 0, 1, 1), Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(8, 18),
			SpreadAngle = Vector2.new(80, 80), Drag = 1.5, Acceleration = Vector3.new(0, -30, 0), Rotation = ANY,
			RotSpeed = NumberRange.new(-500, 500) }),
		steam = Fx.emitter({ Texture = TEX.wisps, FlipbookLayout = GRID4, FlipbookMode = ONESHOT, LightEmission = 0.15,
			LightInfluence = 0.55, Color = ColorSequence.new(Color3.fromRGB(214, 220, 228)), Size = keys(0, 1.2, 1, 5),
			Transparency = keys(0, 1, 0.15, 0.45, 1, 1), Lifetime = NumberRange.new(1.4, 2.4), Speed = NumberRange.new(2, 6),
			SpreadAngle = Vector2.new(50, 50), Drag = 2, Acceleration = Vector3.new(0, 1.8, 0), Rotation = ANY,
			RotSpeed = NumberRange.new(-35, 35) }),
	}
	return metalKit
end

-- the spark pool: built per run (lives in f.own), every spark a pair of attachments + a thin Trail
local function sparkPool(m, f)
	if f.sparks then
		return f.sparks
	end
	local host = Instance.new("Part")
	host.Anchored, host.CanCollide, host.CanTouch, host.CanQuery, host.Transparency = true, false, false, false, 1
	host.Size, host.CFrame = Vector3.one * 0.2, CFrame.new(m.at.Position)
	host.Parent = Fx.folder
	table.insert(f.own, host)
	local pool = { live = {}, free = {}, params = roomParams(m) }
	for _ = 1, SPARK_MAX do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = host, host
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime, tr.MinLength, tr.FaceCamera = 0.07, 0, true
		tr.LightEmission, tr.LightInfluence, tr.Brightness = 1, 0, 5
		tr.Transparency = NumberSequence.new(0, 1)
		tr.WidthScale = NumberSequence.new(1, 0.15)
		tr.Enabled = false
		tr.Parent = host
		table.insert(pool.free, { a0 = a0, a1 = a1, tr = tr })
	end
	f.sparks = pool
	return pool
end

-- fling n sparks from pos (world) roughly along dir, spread = cone looseness (0 tight .. 1 any way)
local function fling(m, f, pos: Vector3, dir: Vector3, n: number, speed: NumberRange, spread: number)
	local pool = sparkPool(m, f)
	for _ = 1, n do
		local sp = table.remove(pool.free)
		if not sp then
			return
		end
		local jitter = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)) * spread
		sp.p = pos
		sp.v = (dir + jitter).Unit * rng:NextNumber(speed.Min, speed.Max)
		sp.age, sp.life, sp.bounces = 0, rng:NextNumber(0.9, 2.2), 0
		sp.a0.WorldPosition, sp.a1.WorldPosition = pos, pos + Vector3.yAxis * 0.06
		sp.tr:Clear()
		sp.tr.Color = ColorSequence.new(SPARK_HOT)
		sp.tr.Enabled = true
		table.insert(pool.live, sp)
	end
end

-- move every live spark: gravity + drag, bounce off whatever it hits (floor skips, walls), cool, die
local GRAV = Vector3.new(0, -48, 0)
local function stepSparks(f, dt: number)
	local pool = f.sparks
	if not pool then
		return
	end
	for i = #pool.live, 1, -1 do
		local sp = pool.live[i]
		sp.age += dt
		local u = sp.age / sp.life
		if u >= 1 or (sp.bounces >= 4) then
			sp.tr.Enabled = false
			table.remove(pool.live, i)
			table.insert(pool.free, sp)
			continue
		end
		sp.v = (sp.v + GRAV * dt) * (1 - 0.35 * dt)
		local step = sp.v * dt
		local hit = workspace:Raycast(sp.p, step, pool.params)
		if hit then
			local n = hit.Normal
			sp.v = (sp.v - 2 * sp.v:Dot(n) * n) * (n.Y > 0.7 and 0.42 or 0.3)
			if n.Y > 0.7 then
				-- skipping along the floor: keep most of the slide, lose the bounce
				sp.v = Vector3.new(sp.v.X * 1.4, sp.v.Y, sp.v.Z * 1.4)
			end
			sp.p = hit.Position + n * 0.04
			sp.bounces += 1
		else
			sp.p += step
		end
		local w = 0.07 * (1 - 0.7 * u)
		sp.a0.WorldPosition, sp.a1.WorldPosition = sp.p, sp.p + Vector3.yAxis * w
		sp.tr.Color = ColorSequence.new(u < 0.35 and SPARK_HOT:Lerp(SPARK_MID, u / 0.35) or SPARK_MID:Lerp(SPARK_COLD, (u - 0.35) / 0.65))
		sp.tr.Brightness = 5 * (1 - 0.6 * u)
	end
end

-- where a hammer blow lands (machine space) + the way its sparks fly out
local function hitPoint(f, api, m)
	local roll = rng:NextNumber()
	local p
	if roll < 0.3 then
		p = api.rim(m)
	elseif roll < 0.55 and #f.tubeTops > 0 then
		p = api.pick(f.tubeTops)
	elseif roll < 0.7 then
		p = api.pick(f.corners)
	else
		local side = rng:NextNumber() < 0.5 and -1 or 1
		p = Vector3.new(side * 2.85, rng:NextNumber(1, 5.8), rng:NextNumber(-1.6, 1))
	end
	local out = Vector3.new(p.X, 0, p.Z + 0.5)
	out = out.Magnitude > 0.1 and out.Unit or Vector3.new(0, 0, -1)
	return p, (out + Vector3.new(0, 0.45 + rng:NextNumber(0, 0.6), 0) + Vector3.new(0, 0, -0.3)).Unit
end

local function clank(m, f, api, k: number)
	local kit = getMetalKit()
	local p, dir = hitPoint(f, api, m)
	local at = m.at * p
	-- a handful, fast and wide: they cross the room with gaps between them
	fling(m, f, at, m.at:VectorToWorldSpace(dir), 4 + math.floor(6 * k), NumberRange.new(20, 40), 0.55)
	Fx.burst(kit.flash, at, Vector3.yAxis, 1)
	if os.clock() - (f.clankAt or 0) > 0.07 then
		f.clankAt = os.clock()
		Sfx.play("MetalClank", at)
		if rng:NextNumber() < 0.3 then
			Sfx.play("MetalSizzle", at)
		end
	end
	if rng:NextNumber() < 0.25 then
		Fx.burst(kit.steam, m.at * Vector3.new(rng:NextNumber(-2.6, 2.6), 6.2, -0.5), Vector3.yAxis, 2)
	end
	-- each blow draws power: every lamp dips together
	f.brown = rng:NextNumber(0.06, 0.12 + 0.06 * k)
end

Themes.Metal = {
	body = STEEL, core = HOT, gain = 2.4, tex = TEX.energy, coilTex = TEX.energy, floorImg = TEX.floorMetal,
	ringCol = Color3.fromRGB(255, 104, 18), -- a molten seam on a cool steel field
	helixCol = Color3.fromRGB(140, 175, 235),
	lampTint = Color3.fromRGB(160, 185, 230), alarm = 0.3, surgeTint = 0.8, topLamp = 0.45, topTint = 0.9, floorR = { 3.6, 4.8 }, floorOn = 0.85, floorGlow = 2.2, floorSpin = 40,
	loops = { { "MetalSizzle", 0, 0.3, 0.3 } },
	tail = 1.8, blastKick = 0.8,
	motes = { Texture = TEX.sparkle, Color = colors(HOT, Color3.fromRGB(255, 150, 50)), Acceleration = Vector3.new(0, -2, 0),
		Size = keys(0, 0.1, 1, 0), Brightness = 2 },
	-- a pale steam mist on the floor round the machine
	fog = { Color = ColorSequence.new(Color3.fromRGB(206, 212, 220)), LightEmission = 0.12, LightInfluence = 0.55,
		Transparency = keys(0, 1, 0.3, 0.6, 1, 1) },
	vent = { Color = ColorSequence.new(Color3.fromRGB(214, 220, 228)), LightEmission = 0.1, LightInfluence = 0.6 },
	lamp = function(s, i, f, dim, k, climax, now, dt, tick)
		-- a dark workshop: the lamps sink as it builds so the sparks carry the room
		local level = dim * (1 - 0.45 * k)
		if (f.brown or 0) > 0 then
			level *= 0.3
		end
		if climax > 0 then
			-- the heavy thrum: every lamp throbs together, 3x a second
			local thrum = 0.5 + 0.5 * math.sin(now * math.pi * 2 * 3)
			level *= 1 - 0.55 * climax * thrum
		end
		return math.max(level, 0.25), 0.8 -- 0.5 cancelled to grey against the warm base lamps (review M1); the floor keeps
		-- the steel hue under the red beacon (review F3)
	end,
	begin = function(m, f, api)
		f.sparks = nil
		sparkPool(m, f)
		-- steam rolling out round the machine's base
		local base = Instance.new("Part")
		base.Anchored, base.CanCollide, base.CanTouch, base.CanQuery, base.Transparency = true, false, false, false, 1
		base.Size, base.CFrame = Vector3.new(7, 0.2, 6.4), m.at * CFrame.new(0, 0.4, -0.6)
		base.Parent = Fx.folder
		table.insert(f.own, base)
		local kit = getMetalKit()
		local e = Fx.emitter({})
		for _, prop in { "Texture", "FlipbookLayout", "FlipbookMode", "LightEmission", "LightInfluence", "Color", "Size",
			"Transparency", "Lifetime", "Speed", "SpreadAngle", "Drag", "Acceleration", "Rotation", "RotSpeed" } do
			e[prop] = kit.steam[prop]
		end
		e.Shape, e.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Surface
		e.Speed = NumberRange.new(1, 3)
		e.Rate, e.Enabled = 0, true
		e.Parent = base
		f.steam = e
	end,
	work = function(m, f, api, k, climax, now, dt)
		f.brown = math.max((f.brown or 0) - dt, 0)
		f.steam.Rate = 2 + 14 * k + 10 * climax
		if now >= f.arcAt then
			clank(m, f, api, k)
			if climax > 0.3 and rng:NextNumber() < 0.5 then
				clank(m, f, api, k)
			end
			f.arcAt = now + math.max(0.95 - 0.75 * k - 0.05 * climax, 0.14) * rng:NextNumber(0.6, 1.4)
		end
		stepSparks(f, dt)
	end,
	converge = function(m, f, api, now, dt)
		if now - f.arcAt > 0.08 then
			f.arcAt = now
			local hub = m.at * api.hub(m)
			fling(m, f, hub, m.at:VectorToWorldSpace(Vector3.new(0, 0.5, -1).Unit), 3, NumberRange.new(14, 26), 0.7)
			Fx.burst(getMetalKit().flash, hub, Vector3.yAxis, 1)
		end
		stepSparks(f, dt or 1 / 60)
	end,
	blast = function(m, f, api)
		local kit = getMetalKit()
		local hub, fwd = m.at * api.hub(m), m.at.LookVector
		-- one big throw right across the room, still loose enough to see each spark
		fling(m, f, hub, (fwd + Vector3.yAxis * 0.5).Unit, n(f, 34), NumberRange.new(24, 48), 0.9)
		Fx.burst(kit.shards, hub, fwd, n(f, 20))
		Fx.burst(kit.flash, hub, Vector3.yAxis, n(f, 3))
		Fx.burst(kit.steam, hub, fwd, n(f, 16))
		Fx.burst(kit.steam, m.at * Vector3.new(0, 0.5, -2.5), Vector3.yAxis, n(f, 12))
		Sfx.play("MetalSlam", m.bore.att)
		Sfx.play("MetalClank", m.bore.att)
		Sfx.play("MetalCreak", m.bore.att)
	end,
	-- the hot metal keeps spitting a few sparks, they finish their flight; the steam keeps rolling
	after = function(m, f, api, since, dt)
		if since < 1.6 and os.clock() >= (f.dripAt or 0) then
			f.dripAt = os.clock() + rng:NextNumber(0.15, 0.35)
			local p, dir = hitPoint(f, api, m)
			fling(m, f, m.at * p, m.at:VectorToWorldSpace(dir), 2, NumberRange.new(12, 24), 0.5)
		end
		stepSparks(f, dt or 1 / 60)
		if f.steam then
			f.steam.Rate = 22 * math.max(0, 1 - since / 2.5)
		end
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
