-- Mystery box reveal tiers (user 2026-12-14: "when unpacking a rarer gun ... different vfx dependent on the gun rarity,
-- nova unlock should have crazy animation and shake ... but make it match on theme"). World/BoxFX runs the shared base
-- (beam, glow, room lamps, light, shake, rings, ribbons, the gun's linger glow); each tier here sets what rides on it.
-- The game's rarity names + colours (Config/Drops RarityColor), the gun -> tier map in Config/Box.Rarity.
--   col       the tier's hue (Common keeps the box's own gold: grey reads dead on a gold crate)
--   pause     s of charged hold before the gun shows (the last cycling gun is gone, the box draws in)
--   flash     beam / seam light pop on the reveal; erupt = the beam's surge (width + brightness), eruptFade its decay /s
--   hold      the beam + box light keep the tier hue while the gun is on offer (share of the lerp)
--   light     { peak, time } the reveal's light flash (Kit.flash caps 3.2 / 18)
--   pop/streaks/up   burst counts: core flare, sparks out of the opening, streaks shooting up the beam
--   ribbons   light trails weaving up round the gun; orbit = trails that keep circling it until it is taken
--   ring      floor shock rings { r1, time, n }; air = the standing ring you see from the front
--   sparks / chunks / dust   ballistic sparks, wood splinters, a dust ring kicked flat over the floor
--   shake     { me = deg + s for the buyer, near = deg for anyone within reach }; fov = the buyer's FOV punch
--   room      the lamps round the box: dim (during the pause), surge (x base at the hit), tint share, time (s)
--   glow      the gun's linger look until taken: Highlight fill / outline transparency, motes rate
--   spin/lift the gun's own reveal move: spin boost (x the idle spin, decays) and a rise overshoot (studs)
--   sounds    the reveal stings, charge = the build through the pause (start offset so its swell lands on the hit)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fx = require(script.Parent.Parent.FX.Fx)
local Box = require(ReplicatedStorage.Shared.Config.Box)
local Drops = require(ReplicatedStorage.Shared.Config.Drops)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)

local Themes = {}

local GOLD = Color3.fromRGB(255, 206, 128)
local WHITE = Color3.fromRGB(255, 246, 228)
local TEX = {
	flare = "rbxassetid://10598374841", -- round flash
	spark = "rbxassetid://124590371473978", -- thin hot line, head up: VelocityParallel + Rotation 90
}

local function seq(...)
	local list = {}
	for i, k in { ... } do
		list[i] = NumberSequenceKeypoint.new(k[1], k[2])
	end
	return NumberSequence.new(list)
end

-- the tier's own burst templates (built once: Fx.burst pools per template)
local function kit(col: Color3)
	local deep = col:Lerp(Color3.new(0, 0, 0), 0.35)
	return {
		-- the core pop: white on the hit frame, the tier hue as it swells and goes
		pop = Fx.emitter({
			Texture = TEX.flare, LightEmission = 1, LightInfluence = 0, Brightness = 2,
			Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.25, col), ColorSequenceKeypoint.new(1, deep) }),
			Size = seq({ 0, 1.2 }, { 0.3, 4.5 }, { 1, 6 }), Transparency = seq({ 0, 0 }, { 0.3, 0.45 }, { 1, 1 }),
			Lifetime = NumberRange.new(0.35, 0.5), Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360),
		}),
		-- sparks out of the opening, cooling into the hue
		streak = Fx.emitter({
			Texture = TEX.spark, LightEmission = 1, LightInfluence = 0, Orientation = Enum.ParticleOrientation.VelocityParallel,
			Rotation = NumberRange.new(90),
			Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.4, col), ColorSequenceKeypoint.new(1, deep) }),
			Size = seq({ 0, 0.32 }, { 1, 0.05 }), Transparency = seq({ 0, 0 }, { 0.7, 0.25 }, { 1, 1 }),
			Lifetime = NumberRange.new(0.3, 0.65), Speed = NumberRange.new(12, 24), SpreadAngle = Vector2.new(42, 42),
			Acceleration = Vector3.new(0, -30, 0), Drag = 1.5,
		}),
		-- streaks racing up the beam
		up = Fx.emitter({
			Texture = TEX.spark, LightEmission = 1, LightInfluence = 0, Orientation = Enum.ParticleOrientation.VelocityParallel,
			Rotation = NumberRange.new(90),
			Color = ColorSequence.new(WHITE:Lerp(col, 0.4), col),
			Size = seq({ 0, 0.45 }, { 1, 0.1 }), Transparency = seq({ 0, 0.1 }, { 0.75, 0.35 }, { 1, 1 }),
			Lifetime = NumberRange.new(0.8, 1.5), Speed = NumberRange.new(26, 46), SpreadAngle = Vector2.new(4, 4), Drag = 0.4,
		}),
		-- motes that drift up off the offered gun (its linger)
		mote = Fx.emitter({
			Texture = TEX.flare, LightEmission = 1, LightInfluence = 0,
			Color = ColorSequence.new(WHITE:Lerp(col, 0.5), col),
			Size = seq({ 0, 0.05 }, { 0.2, 0.16 }, { 1, 0.02 }), Transparency = seq({ 0, 1 }, { 0.15, 0.2 }, { 0.8, 0.5 }, { 1, 1 }),
			Lifetime = NumberRange.new(1.2, 2.2), Speed = NumberRange.new(0.6, 1.6), SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, 1.4, 0), Drag = 0.8,
			Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		}),
	}
end

Themes.TIERS = {
	-- a clean small pop in the box's own gold: the music-box note, a few sparks, one ribbon
	Common = {
		rank = 1, col = GOLD, pause = 0, flash = 0.7, erupt = 0.25, eruptFade = 3, hold = 0,
		light = { 1.2, 0.35 }, pop = 1, streaks = 6, up = 3, ribbons = 1,
		spin = 1.5, lift = 0.1, sounds = { "BoxReveal" },
	},
	-- brighter: the beam flashes blue and a cold spiral climbs it; chimes over the note; the gun keeps a faint blue rim
	Rare = {
		-- (review 2026-12-14: Rare read dimmer than Common - a blue light lights less than gold: brighter, longer, a lamp blink)
		rank = 2, col = Drops.RarityColor.Rare, pause = 0.15, flash = 1.2, erupt = 0.9, eruptFade = 1.4, hold = 0.3,
		light = { 2.8, 0.6 }, pop = 2, streaks = 10, up = 10, ribbons = 2, climb = 2,
		room = { dim = 1, surge = 0.4, tint = 0.7, time = 0.7 },
		glow = { fill = 0.88, outline = 0.55, motes = 3 },
		spin = 3, lift = 0.25, sounds = { "BoxReveal", "BoxRare" },
	},
	-- stronger: a short hold, a floor shock ring + air ring in violet, the lamps blink violet, the camera nudges
	Epic = {
		rank = 3, col = Drops.RarityColor.Epic, pause = 0.4, flash = 1.3, erupt = 1.2, eruptFade = 1.1, hold = 0.5,
		light = { 3.2, 0.8 }, pop = 2, streaks = 16, up = 16, ribbons = 3, climb = 2,
		ring = { r1 = 10, time = 0.8, n = 1 }, air = { r1 = 5, time = 0.55 }, dust = 14,
		shake = { me = 1.3, meTime = 0.5, near = 0.45, reach = 22 }, fov = 4,
		room = { dim = 0.7, surge = 0.7, tint = 0.8, time = 1 },
		glow = { fill = 0.8, outline = 0.4, motes = 6 },
		spin = 5, lift = 0.45, sounds = { "BoxReveal", "BoxEpicHit", "BoxEpicShimmer" },
	},
	-- the big one (the Nova, the Arc Coil): the box goes dark and draws everything in, the lamps die down, a build swells;
	-- then the beam erupts amber-gold, two floor shock rings + an air ring, sparks + splinters + a dust ring, the lamps
	-- surge and settle amber, a heavy shake for the buyer (light for those near); the gun keeps circling trails + motes
	Legendary = {
		rank = 4, col = Drops.RarityColor.Legendary, pause = 0.9, flash = 1.8, erupt = 2.6, eruptFade = 0.7, hold = 0.8,
		light = { 3.2, 1.1 }, pop = 3, streaks = 22, up = 30, ribbons = 3, orbit = 2, climb = 3,
		ring = { r1 = 16, time = 1.1, n = 2 }, air = { r1 = 8, time = 0.7 }, dust = 26, sparks = 14, chunks = 6,
		shake = { me = 3.2, meTime = 1.1, near = 0.8, reach = 36 }, fov = 9, grade = true,
		room = { dim = 0.15, surge = 1.4, tint = 0.9, time = 1.6, keep = 0.3 },
		glow = { fill = 0.65, outline = 0.15, motes = 12 },
		spin = 9, lift = 0.9, sounds = { "BoxLegendBoom", "BoxLegendSting", "BoxLegendTail" }, charge = "BoxCharge",
	},
}

for name, th in Themes.TIERS do
	th.name = name
	th.kit = kit(th.col)
end

-- the reveal tier for a gun key
function Themes.of(key: string?)
	local name = key and Box.Rarity and Box.Rarity[key]
	if not name and key then
		local cfg = Weapons[key]
		name = type(cfg) == "table" and (cfg.Wonder and "Legendary" or cfg.Cost and "Common") or "Rare"
	end
	return Themes.TIERS[name or "Common"] or Themes.TIERS.Common
end

return Themes
