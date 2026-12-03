-- Glove skins (user 2026-12-03: "not just basic colours ... like how csgo glove skins are and match the theme", then
-- "distinct patterns, cool themes, artwork on some ... super high quality"). Design brief: assets/gloves/BRIEF.md.
-- Merged into Config/Market.Gloves by key (keys are saved as Glove:<Key> in Owned: never rename one).
--   Pattern   the finish's name (shop card)       Rarity   a Config/Skins rarity (its name + colour on the card)
--   Tones     per glove tone (Shared/Modules/GloveSkin): Fabric = the patterned cloth, FabricDark = pads + strap,
--             Leather = palm + finger tips (a grey leather overlay tinted the tone's colour), Plate / Stitch / Velcro
--   Art       a sticker emblem on the back of the hand (image id), or nil
--   Badge     a raised 3D badge there instead, built from Parts by Shared/Modules/GloveSkin ("Laurel")
-- (user 2026-12-03 round 2: "the glove skins themselves are amazing", the emblems "SO bad": Crimson = a simple red
-- spider, Aeri = an anime-girl sticker, Gilded = a 3D gold crest, Dawn = none, Koi scrapped for VOLT)
-- Tiles: tools/skins/glove_recipes.py (Blender, skin_tex.py) + tools/skins/glove_art.py (PIL); renders land in
-- tools/skins/out/gloves. NO blood / gore / red drips in any image (Roblox moderation, 2026-12-01).
local rgb = Color3.fromRGB
local M = Enum.Material

-- uploaded image ids (file name -> id; 0 = not uploaded: that layer is skipped)
local TEX = {
	gl_blackout = 128466837244095, gl_desert = 71262303200731, gl_arctic = 110168752791428, gl_hazard = 102267034506958,
	gl_medic = 116346883835593, gl_nightfall = 131041587943025, gl_bone = 112612142893546, gl_crimson = 108641869822202,
	gl_cryo = 85268554808520, gl_aeri = 104481210323024, gl_gilded = 107229903401017, gl_dawn = 86644987055391,
	gl_recon = 123580942772674, gl_frontline = 136814528490577, gl_viper = 132475490900073, gl_volt = 92012758442881,
	lt_grain = 95932473404151, lt_suede = 75296909282596, lt_grip = 132391472292743, lt_croc = 136204497604841,
	art_hazard = 71667654345326, art_spider = 70437454944058, art_girl = 83527256069941,
}

-- the patterned cloth (Tile = hand widths per tile)
local function cloth(file: string, color: Color3, tile: number, material: Enum.Material?, refl: number?)
	return { Color = color, Material = material or M.SmoothPlastic, Tex = TEX[file], Tile = tile, Reflectance = refl }
end
-- leather with a grain overlay tinted its own colour (grain / suede / grip / croc)
local function leather(color: Color3, kind: string, tile: number?)
	return { Color = color, Material = M.Leather, Tex = TEX["lt_" .. kind], Tile = tile or 0.45, TexColor = color }
end
-- the padded panels on the back of the hand: the same pattern a shade darker (they are most of what you see), so the
-- pattern reads as one printed glove with raised pads (Studio sheet 2026-12-03: solid pads hid the pattern)
local function pad(file: string, color: Color3, tile: number, shade: number, material: Enum.Material?, refl: number?, tint: Color3?)
	local t = cloth(file, color, tile, material, refl)
	local c = tint or Color3.new(1, 1, 1)
	t.TexColor = Color3.new(c.R * shade, c.G * shade, c.B * shade)
	return t
end
-- a cloth tile multiplied by a tint (deepens a pale tile so it reads under the game's bloom)
local function tinted(t, tint: Color3)
	t.TexColor = tint
	return t
end
local function solid(color: Color3, material: Enum.Material?, refl: number?)
	return { Color = color, Material = material or M.SmoothPlastic, Reflectance = refl }
end

local S = {}

S.Blackout = { Pattern = "HEX WEAVE", Rarity = "Uncommon", Tones = {
	Fabric = cloth("gl_blackout", rgb(30, 31, 34), 1.4),
	FabricDark = pad("gl_blackout", rgb(30, 31, 34), 1.4, 0.8),
	Leather = leather(rgb(40, 40, 42), "grain"),
	Plate = solid(rgb(78, 82, 92), M.Metal, 0.15),
	Stitch = solid(rgb(96, 100, 110)),
	Velcro = solid(rgb(12, 12, 14), M.Fabric),
} }
S.Desert = { Pattern = "DIGITAL SAND", Rarity = "Uncommon", Tones = {
	Fabric = cloth("gl_desert", rgb(188, 158, 112), 1.0),
	FabricDark = pad("gl_desert", rgb(188, 158, 112), 1.0, 0.78),
	Leather = leather(rgb(160, 126, 86), "suede"),
	Plate = solid(rgb(104, 88, 62), M.Metal, 0.05),
	Stitch = solid(rgb(232, 216, 178)),
	Velcro = solid(rgb(112, 94, 66), M.Fabric),
} }
S.Arctic = { Pattern = "SPLINTER", Rarity = "Unique", Tones = {
	Fabric = cloth("gl_arctic", rgb(206, 212, 218), 1.1),
	FabricDark = pad("gl_arctic", rgb(206, 212, 218), 1.1, 0.8),
	Leather = leather(rgb(46, 50, 56), "grain"),
	Plate = solid(rgb(58, 64, 72), M.Metal, 0.15),
	Stitch = solid(rgb(62, 72, 86)),
	Velcro = solid(rgb(92, 100, 112), M.Fabric),
} }
S.HazardOrange = { Pattern = "TAPE WRAP", Rarity = "Unique", Art = TEX.art_hazard, Tones = {
	Fabric = cloth("gl_hazard", rgb(226, 110, 30), 1.2),
	FabricDark = pad("gl_hazard", rgb(226, 110, 30), 1.2, 0.8),
	Leather = leather(rgb(40, 38, 36), "grip", 0.35),
	Plate = solid(rgb(236, 120, 28), M.SmoothPlastic, 0.05),
	Stitch = solid(rgb(250, 206, 40)),
	Velcro = solid(rgb(26, 24, 22), M.Fabric),
} }
S.Medic = { Pattern = "QUILTED", Rarity = "Unique", Tones = {
	Fabric = cloth("gl_medic", rgb(70, 120, 200), 1.1),
	FabricDark = pad("gl_medic", rgb(70, 120, 200), 1.1, 0.85),
	Leather = leather(rgb(36, 54, 96), "grain"),
	Plate = solid(rgb(240, 242, 246), M.SmoothPlastic, 0.1),
	Stitch = solid(rgb(255, 255, 255)),
	Velcro = solid(rgb(30, 42, 74), M.Fabric),
} }
S.Nightfall = { Pattern = "DUSK FADE", Rarity = "Unique", Tones = {
	Fabric = cloth("gl_nightfall", rgb(60, 14, 64), 1.6),
	FabricDark = pad("gl_nightfall", rgb(60, 14, 64), 1.6, 0.75),
	Leather = leather(rgb(52, 26, 62), "suede"),
	Plate = solid(rgb(128, 64, 186), M.Metal, 0.2),
	Stitch = solid(rgb(196, 150, 255)),
	Velcro = solid(rgb(18, 8, 22), M.Fabric),
} }
S.Bone = { Pattern = "IVORY CROC", Rarity = "Unique", Tones = {
	Fabric = cloth("gl_bone", rgb(222, 214, 190), 1.6, M.Leather),
	FabricDark = pad("gl_bone", rgb(222, 214, 190), 1.6, 0.85, M.Leather),
	Leather = leather(rgb(128, 96, 64), "croc", 0.5),
	Plate = solid(rgb(64, 50, 38), M.SmoothPlastic),
	Stitch = solid(rgb(96, 74, 52)),
	Velcro = solid(rgb(64, 50, 38), M.Fabric),
} }
S.Crimson = { Pattern = "EMBER WEB", Rarity = "Exclusive", Art = TEX.art_spider, Tones = {
	Fabric = cloth("gl_crimson", rgb(24, 20, 22), 1.3),
	FabricDark = pad("gl_crimson", rgb(24, 20, 22), 1.3, 0.85),
	Leather = leather(rgb(34, 30, 32), "grain"),
	Plate = solid(rgb(44, 44, 48), M.Metal, 0.25),
	Stitch = solid(rgb(214, 30, 40)),
	Velcro = solid(rgb(120, 18, 24), M.Fabric),
} }
S.Cryo = { Pattern = "ICE FACET", Rarity = "Unique", Tones = {
	-- (tinted deeper ice blue: untinted it read like Arctic's white splinter in Play)
	Fabric = tinted(cloth("gl_cryo", rgb(150, 190, 214), 1.1), rgb(140, 200, 255)),
	FabricDark = pad("gl_cryo", rgb(150, 190, 214), 1.1, 0.75, nil, nil, rgb(140, 200, 255)),
	Leather = leather(rgb(52, 74, 96), "grain"),
	Plate = solid(rgb(80, 210, 255), M.Neon),
	Stitch = solid(rgb(120, 220, 255)),
	Velcro = solid(rgb(60, 90, 120), M.Fabric),
} }
S.Aeri = { Pattern = "STITCHED HEARTS", Rarity = "Exclusive", Art = TEX.art_girl, Tones = {
	-- (a deeper pink than the tile: the white-bordered sticker needs the contrast)
	Fabric = tinted(cloth("gl_aeri", rgb(255, 196, 222), 2.0), rgb(255, 168, 210)),
	FabricDark = pad("gl_aeri", rgb(255, 196, 222), 2.0, 0.9, nil, nil, rgb(255, 168, 210)),
	Leather = leather(rgb(206, 172, 236), "suede"),
	Plate = solid(rgb(255, 92, 176), M.SmoothPlastic, 0.1),
	Stitch = solid(rgb(255, 255, 255)),
	Velcro = solid(rgb(255, 140, 200), M.Fabric),
} }
S.Gilded = { Pattern = "GUILLOCHE", Rarity = "Exclusive", Badge = "Laurel", Tones = {
	Fabric = cloth("gl_gilded", rgb(230, 180, 60), 1.0, M.SmoothPlastic, 0.2),
	FabricDark = pad("gl_gilded", rgb(230, 180, 60), 1.0, 0.8, M.SmoothPlastic, 0.2),
	Leather = leather(rgb(30, 26, 22), "grain"),
	Plate = solid(rgb(236, 186, 64), M.Metal, 0.35),
	Stitch = solid(rgb(246, 206, 96)),
	Velcro = solid(rgb(22, 20, 18), M.Fabric),
} }
S.Dawn = { Pattern = "SUNRISE", Rarity = "Exclusive", Tones = {
	Fabric = cloth("gl_dawn", rgb(200, 60, 96), 1.5),
	FabricDark = pad("gl_dawn", rgb(200, 60, 96), 1.5, 0.8),
	Leather = leather(rgb(70, 30, 84), "grain"),
	Plate = solid(rgb(255, 124, 44), M.Metal, 0.2),
	Stitch = solid(rgb(255, 196, 84)),
	Velcro = solid(rgb(56, 20, 78), M.Fabric),
} }
S.Recon = { Pattern = "WOODLAND", Rarity = "Epic", Tones = {
	Fabric = cloth("gl_recon", rgb(80, 92, 56), 1.1),
	FabricDark = pad("gl_recon", rgb(80, 92, 56), 1.1, 0.78),
	Leather = leather(rgb(128, 104, 74), "suede"),
	Plate = solid(rgb(42, 46, 36), M.SmoothPlastic),
	Stitch = solid(rgb(156, 146, 112)),
	Velcro = solid(rgb(50, 60, 38), M.Fabric),
} }
S.Frontline = { Pattern = "TIGER STRIPE", Rarity = "Epic", Tones = {
	Fabric = cloth("gl_frontline", rgb(120, 90, 56), 1.1),
	FabricDark = pad("gl_frontline", rgb(120, 90, 56), 1.1, 0.78),
	Leather = leather(rgb(96, 64, 42), "grain"),
	Plate = solid(rgb(52, 48, 40), M.Metal, 0.05),
	Stitch = solid(rgb(204, 184, 142)),
	Velcro = solid(rgb(70, 60, 44), M.Fabric),
} }
S.Viper = { Pattern = "SNAKESKIN", Rarity = "Epic", Tones = {
	Fabric = cloth("gl_viper", rgb(26, 120, 70), 0.9, M.SmoothPlastic, 0.05),
	FabricDark = pad("gl_viper", rgb(26, 120, 70), 0.9, 0.8, M.SmoothPlastic, 0.05),
	Leather = leather(rgb(176, 188, 90), "croc", 0.5),
	Plate = solid(rgb(20, 24, 20), M.Metal, 0.2),
	Stitch = solid(rgb(186, 230, 80)),
	Velcro = solid(rgb(14, 28, 18), M.Fabric),
} }
-- VOLT (replaces the scrapped KOI, never sold): a dark circuit board, cyan traces, amber power lines, chips
S.Volt = { Pattern = "CIRCUIT TRACE", Rarity = "Epic", Tones = {
	Fabric = cloth("gl_volt", rgb(14, 22, 38), 1.3),
	FabricDark = pad("gl_volt", rgb(14, 22, 38), 1.3, 0.8),
	Leather = leather(rgb(26, 32, 44), "grip", 0.35),
	Plate = solid(rgb(40, 220, 255), M.Neon),
	Stitch = solid(rgb(255, 186, 40)),
	Velcro = solid(rgb(12, 16, 24), M.Fabric),
} }

return S
