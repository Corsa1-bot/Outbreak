-- Boss PRESENCE looks (client Boss/Presence; user 2026-12-19: "for all other bosses what we lacked was basic vfx e.g.
-- when they walked, movement, when they did something and generic vfx to emphasise them ... to be unique").
-- One row per boss KIND (Map 3 kinds own rows, keyed by kind, never by the stand-in rig they wear today). Every boss gets
-- the same four layers on one shared system, each row picks its THEME (its own particle pattern, secondary layer,
-- atmosphere, sound) so no two read as a recolour:
--   1 footsteps   floor-fitted puff (Presence: concrete dust / tile grit / dirt / wood / metal / water splash), a fading
--                 mark (crack / scuff / wet / frost / void / drag), a tremble only near (<= 0.7 deg inside 18 studs)
--   2 movement    run scuffs, turn debris, the charge trail, breath, coat flutter, the gather before a lunge / charge
--   3 actions     limb gather in the wind-up, a hit-frame flash + ring + skirt where the ability has none, linger haze
--   4 presence    aura, eye trails on fast head turns, a soft rim light, entrance burst, death release
-- Fields: theme = Presence THEMES key; hue = body colour, core = pale centre, eye = eye trail colour; rim = { colour,
-- brightness } (a SpotLight behind him from the camera's side, Range ~ 10 x scale); weight = footfall weight (1 = the
-- Behemoth's old dust; < 0.5 creeps, >= 1.2 marks the floor); mark = floor mark per step; wet = feet always splash
-- the theme liquid; breath = mouth puff kind; coat = dust shaken off coat parts (attr Layer "Coat" / name *Coat*).
local K = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- MAP 1 (Last Stop): Boss/Brutes already runs their living bodies (breath / crust / bile / scythe wisps); presence adds
-- what they lacked and keeps clear of what Brutes draws.
K.Behemoth = { theme = "Furnace", hue = rgb(255, 128, 48), core = rgb(255, 226, 176), eye = rgb(255, 150, 70),
	rim = { rgb(255, 156, 90), 1.1 }, weight = 1.25, mark = "crack" } -- (hot breath: Brutes)
K.Boulder = { theme = "Landslide", hue = rgb(156, 144, 126), core = rgb(226, 216, 196), eye = rgb(255, 196, 120),
	rim = { rgb(206, 212, 222), 1.0 }, weight = 1.6, mark = "crack", breath = "dust" }
K.Bloat = { theme = "Bile", hue = rgb(150, 212, 60), core = rgb(226, 255, 150), eye = rgb(214, 255, 110),
	rim = { rgb(170, 232, 80), 0.9 }, weight = 1.1, mark = "wet", wet = true, breath = "bile" }
K.Abom = { theme = "Void", hue = rgb(156, 66, 255), core = rgb(246, 226, 255), eye = rgb(222, 176, 255),
	rim = { rgb(176, 96, 255), 1.2 }, weight = 0.75, mark = "void", breath = "void" }

-- MAP 2 (Blackwell): nothing living on their bodies before this
K.Orderly = { theme = "Exertion", hue = rgb(255, 196, 120), core = rgb(255, 238, 206), eye = rgb(255, 214, 150),
	rim = { rgb(255, 200, 130), 0.95 }, weight = 1.2, mark = "scuff", breath = "vapour" }
K.HeadDoctor = { theme = "Sedative", hue = rgb(110, 255, 196), core = rgb(222, 255, 242), eye = rgb(170, 255, 226),
	rim = { rgb(120, 255, 206), 0.9 }, weight = 0.55, mark = "none", breath = "vapour" }
K.Patient = { theme = "Static", hue = rgb(184, 206, 255), core = rgb(240, 246, 255), eye = rgb(220, 234, 255),
	rim = { rgb(190, 210, 255), 0.75 }, weight = 0.35, mark = "drag", breath = "vapour" } -- (it creeps: almost no dust)
K.Warden = { theme = "Keys", hue = rgb(255, 156, 66), core = rgb(255, 226, 184), eye = rgb(255, 186, 104),
	rim = { rgb(255, 176, 96), 1.0 }, weight = 1.35, mark = "crack", breath = "vapour", coat = true }

-- MAP 3 (The Lab): own themes by KIND (their own models are on the way; parts are found by role, never by mesh name)
K.NightGuard = { theme = "Torch", hue = rgb(255, 216, 150), core = rgb(255, 242, 214), eye = rgb(255, 222, 160),
	rim = { rgb(255, 214, 150), 0.7 }, weight = 0.95, mark = "scuff", breath = "vapour" }
K.ContainmentChief = { theme = "Decon", hue = rgb(80, 228, 255), core = rgb(214, 250, 255), eye = rgb(150, 240, 255),
	rim = { rgb(96, 226, 255), 1.0 }, weight = 0.9, mark = "scuff" } -- (sealed suit: his back vents breathe, not a mouth)
K.Overgrown = { theme = "Gas", hue = rgb(164, 255, 110), core = rgb(232, 255, 204), eye = rgb(206, 255, 140),
	rim = { rgb(150, 240, 110), 0.9 }, weight = 0.9, mark = "wet", wet = true, breath = "spores" }
K.Director = { theme = "Cryo", hue = rgb(176, 214, 255), core = rgb(236, 246, 255), eye = rgb(206, 228, 255),
	rim = { rgb(186, 214, 255), 1.0 }, weight = 1.25, mark = "frost", breath = "cryo", coat = true }
-- (the r25 fight is World/LabCore's own giant; this row only dresses the stand-in Behemoth spawned without it)
K.SubjectZero = { theme = "Core", hue = rgb(110, 228, 255), core = rgb(220, 250, 255), eye = rgb(150, 236, 255),
	rim = { rgb(120, 226, 255), 1.2 }, weight = 1.9, mark = "crack" }

-- Shared numbers
local BossFX = {
	Kinds = K,
	Far = 90, -- particles / per-frame work off past this (camera distance)
	RimFar = 110, -- the rim light off past this
	Tremble = { Range = 18, Max = 0.7 }, -- footfall camera tremble (deg) only inside Range
	Marks = 10, -- floor marks alive per boss at most (each a few parts, fading)
	EyeTurn = { On = 150, Off = 90 }, -- head turn speed (deg/s) that draws the eye trails
}

function BossFX.kind(name: string?)
	return K[name or ""]
end

return BossFX
