-- Weapon skins (user 2026-12-01): bought once, then usable on any gun (chosen per gun on the Customise screen). Each is
-- one seamless tile made in Blender (tools/skins/skin_tex.py + recipes.py, renders in tools/skins/out) and wrapped onto
-- each gun by Shared/Modules/Skin: its biggest panels (+ body-coloured lines) take the pattern, the next tier the Accent colour, other paint the Trim
-- tone, hardware keeps the gun's own finish.
-- NO blood / gore / flesh in any tile: a blood-splatter tile got the account a Roblox moderation warning (2026-12-01).
--   File      the tile's file in tools/skins/out (Texture = its uploaded image id)
--   Glow      the colour the patterned parts take under the cut-outs (Neon: they glow); nil = no cut-outs
--   Finish    { Color, Reflectance, Streak, Sheen }: a polished metal (Chrome / Gold): real Reflectance, brushed streaks
--             tinted Streak, and a highlight band in Sheen sweeping along the weapon (Shared/Modules/Skin)
--   Accent    the solid colour of the second tier of parts
--   Trim      the tone of the gun's leftover paint (accent lines, trim, round paint): the mean of the tile's 5-30 %
--             darkest pixels (tools/skins/skin_tones.luau measures it from the upload). Finish skins use their metal.
--   Tile      the tile's size as a share of the gun's height (its middle dimension): same cell size on every gun
--   Price     in Money; Credits = the price in Credits (bought with Robux later). Exclusive: Credits only.
local R = {
	Basic = { Name = "BASIC", Color = Color3.fromRGB(196, 196, 196), Price = 2500, Credits = 60 },
	Uncommon = { Name = "UNCOMMON", Color = Color3.fromRGB(96, 206, 110), Price = 6000, Credits = 150 },
	Unique = { Name = "UNIQUE", Color = Color3.fromRGB(80, 160, 255), Price = 14000, Credits = 300 },
	Epic = { Name = "EPIC", Color = Color3.fromRGB(186, 92, 255), Price = 30000, Credits = 600 },
	Legendary = { Name = "LEGENDARY", Color = Color3.fromRGB(255, 186, 50), Price = 75000, Credits = 1500 },
	Exclusive = { Name = "EXCLUSIVE", Color = Color3.fromRGB(255, 64, 88), Price = nil, Credits = 2500 },
}

local function skin(key, name, rarity, file, texture, opts)
	local s = { Key = key, Name = name, Rarity = rarity, File = file, Texture = texture, Price = R[rarity].Price, Credits = R[rarity].Credits }
	for k, v in opts do
		s[k] = v
	end
	return s
end

local rgb = Color3.fromRGB
return {
	Rarities = R,
	Order = { "Basic", "Uncommon", "Unique", "Epic", "Legendary", "Exclusive" },
	List = {
		-- BASIC: plain patterns, no glow
		skin("UrbanCamo", "URBAN CAMO", "Basic", "urban_camo", 131840140304255, { Trim = rgb(60, 63, 68), Accent = rgb(46, 48, 52), Tile = 1.2 }),
		skin("DesertTiger", "DESERT TIGER", "Basic", "desert_tiger", 94938045812412, { Trim = rgb(40, 27, 17), Accent = rgb(92, 66, 38), Tile = 1.2 }),
		skin("Woodland", "WOODLAND", "Basic", "woodland", 98711775572708, { Trim = rgb(49, 59, 34), Accent = rgb(44, 52, 32), Tile = 1.2 }),
		skin("CarbonFibre", "CARBON FIBRE", "Basic", "carbon_fibre", 125947259212613, { Trim = rgb(34, 36, 40), Accent = rgb(26, 26, 30), Tile = 0.8 }),
		skin("ArcticDigital", "ARCTIC DIGITAL", "Basic", "arctic_digital", 78301831694473, { Trim = rgb(170, 179, 187), Accent = rgb(70, 78, 88), Tile = 1.1 }),
		-- UNCOMMON: richer patterns, no glow
		skin("SpiderWeb", "CRIMSON WEB", "Uncommon", "spider_web", 120906968964279, { Trim = rgb(90, 6, 12), Accent = rgb(30, 4, 8), Tile = 1.1 }),
		skin("RustBucket", "RUST BUCKET", "Uncommon", "rust_bucket", 135285658715228, { Trim = rgb(72, 73, 79), Accent = rgb(70, 40, 24), Tile = 1.1 }),
		skin("Hazard", "HAZARD", "Uncommon", "hazard", 133626808873355, { Trim = rgb(22, 20, 17), Accent = rgb(24, 22, 20), Tile = 1.4 }),
		skin("CobaltRipple", "COBALT RIPPLE", "Uncommon", "cobalt_ripple", 113200417388944, { Trim = rgb(15, 41, 110), Accent = rgb(14, 26, 70), Tile = 1.2 }),
		skin("CopperPatina", "COPPER PATINA", "Uncommon", "copper_patina", 131345013307637, { Trim = rgb(180, 98, 51), Accent = rgb(60, 40, 28), Tile = 1.2 }),
		-- UNIQUE: glowing cut-outs
		skin("ToxicCells", "TOXIC CELLS", "Unique", "toxic_cells", 124452844385194, { Glow = rgb(110, 255, 60), Trim = rgb(7, 21, 8), Accent = rgb(12, 28, 12), Tile = 1.1 }),
		skin("Circuit", "CIRCUIT", "Unique", "circuit", 118870420223588, { Glow = rgb(60, 230, 255), Trim = rgb(6, 25, 20), Accent = rgb(8, 30, 26), Tile = 1.3 }),
		skin("Marble", "BLACK MARBLE", "Unique", "marble", 91322527807237, { Glow = rgb(255, 196, 90), Trim = rgb(12, 12, 15), Accent = rgb(16, 16, 18), Tile = 1.2 }),
		skin("Frostbite", "FROSTBITE", "Unique", "frostbite", 100934643310048, { Glow = rgb(110, 210, 255), Trim = rgb(107, 142, 184), Accent = rgb(60, 100, 140), Tile = 1.2 }),
		-- EPIC
		skin("NeonLattice", "NEON LATTICE", "Epic", "neon_lattice", 121180241127884, { Glow = rgb(255, 60, 190), Trim = rgb(17, 13, 21), Accent = rgb(16, 12, 20), Tile = 1.1 }),
		skin("Inferno", "INFERNO", "Epic", "inferno", 127904925109951, { Glow = rgb(255, 120, 30), Trim = rgb(28, 20, 18), Accent = rgb(20, 14, 12), Tile = 1.1 }),
		skin("Galaxy", "GALAXY", "Epic", "galaxy", 73507713374318, { Glow = rgb(210, 180, 255), Trim = rgb(29, 12, 67), Accent = rgb(14, 8, 30), Tile = 1.2 }),
		-- LEGENDARY
		skin("Prism", "PRISM", "Legendary", "prism", 133040157975115, { Glow = rgb(235, 235, 255), Trim = rgb(122, 101, 200), Accent = rgb(30, 22, 48), Tile = 1.2 }),
		-- 2026-12-02 set (user: "unique skins, look at CS:GO and Valorant skins", a CHROME and a GOLD, 10 more)
		skin("Damascus", "DAMASCUS", "Uncommon", "damascus", 98039116176412, { Trim = rgb(56, 58, 65), Accent = rgb(30, 32, 36), Tile = 1.0 }),
		skin("HeatTreated", "HEAT TREATED", "Unique", "heat_treated", 130632677622801, { Trim = rgb(76, 97, 163), Accent = rgb(40, 42, 48), Tile = 1.2 }),
		skin("GildedTiger", "GILDED TIGER", "Unique", "gilded_tiger", 118637908104529, { Trim = rgb(101, 39, 12), Accent = rgb(60, 26, 8), Tile = 1.2 }),
		skin("OilSlick", "OIL SLICK", "Unique", "oil_slick", 123180286396817, { Trim = rgb(22, 37, 50), Accent = rgb(12, 12, 16), Tile = 1.1 }),
		skin("Ronin", "RONIN", "Unique", "ronin", 106886575942231, { Trim = rgb(138, 18, 21), Accent = rgb(20, 14, 14), Tile = 1.2 }),
		skin("Vanguard", "VANGUARD", "Unique", "vanguard", 122251478144787, { Glow = rgb(60, 220, 255), Trim = rgb(16, 25, 56), Accent = rgb(255, 120, 30), Tile = 1.4 }),
		skin("SunsetFade", "SUNSET FADE", "Epic", "sunset_fade", 79532642276934, { Trim = rgb(99, 49, 182), Accent = rgb(40, 20, 70), Tile = 1.6 }),
		skin("Glitch", "GLITCH", "Epic", "glitch", 118665159236782, { Glow = rgb(255, 40, 180), Trim = rgb(8, 7, 14), Accent = rgb(10, 8, 16), Tile = 1.1 }),
		skin("Sentinel", "SENTINEL", "Epic", "sentinel", 123205063683291, { Trim = rgb(152, 116, 93), Accent = rgb(22, 22, 26), Tile = 1.4 }),
		skin("Spectre", "SPECTRE", "Epic", "spectre", 105953834354854, { Glow = rgb(180, 120, 255), Trim = rgb(24, 8, 47), Accent = rgb(14, 8, 26), Tile = 1.1 }),
		skin("Chrome", "CHROME", "Epic", "brushed", 112125382358493, { Finish = { Color = rgb(236, 240, 246), Reflectance = 0.7, Streak = rgb(255, 255, 255), Sheen = rgb(255, 255, 255) }, Accent = rgb(60, 64, 72), Tile = 1.0 }),
		skin("Gold", "GOLD", "Legendary", "brushed", 112125382358493, { Finish = { Color = rgb(255, 200, 70), Reflectance = 0.45, Streak = rgb(255, 236, 160), Sheen = rgb(255, 246, 210) }, Accent = rgb(110, 76, 20), Tile = 1.0 }),
		-- AERI bundle (user 2026-12-02: "a pink girly bundle ... pastel pink, some neon, kawaii, cute anime girls, a heart
		-- with a bow like a sticker"): 2D tiles drawn by tools/skins/aeri_tiles.py
		skin("AeriNeon", "AERI", "Epic", "aeri_neon", 101297586208868, { Glow = rgb(255, 60, 170), Trim = rgb(243, 180, 212), Accent = rgb(255, 170, 205), Tile = 1.3 }),
		skin("Kawaii", "KAWAII", "Legendary", "aeri_kawaii", 80205070744076, { Glow = rgb(255, 80, 170), Trim = rgb(237, 193, 227), Accent = rgb(200, 160, 240), Tile = 1.7 }),
		skin("HeartBow", "HEART BOW", "Unique", "aeri_heartbow", 130453644085785, { Trim = rgb(248, 174, 211), Accent = rgb(255, 120, 180), Tile = 1.5 }),
		-- EXCLUSIVE (Credits only)
		-- (2026-12-02: reworked for the new name; the key stays "Outbreak" so it stays owned)
		skin("Outbreak", "DAWNBREAKER", "Exclusive", "dawnbreaker", 91063411633585, { Glow = rgb(255, 200, 90), Trim = rgb(47, 28, 83), Accent = rgb(20, 16, 40), Tile = 1.2 }),
	},
}
