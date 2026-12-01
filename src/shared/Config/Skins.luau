-- Weapon skins (user 2026-12-01): bought once, then usable on any gun. Each is one seamless tile made in Blender
-- (tools/skins/skin_tex.py) and wrapped onto every part of a gun by Shared/Modules/Skin.
--   Texture   uploaded image id (RGBA: alpha 0 = a cut-out where the part's own colour shows)
--   Glow      the colour the skinned parts take under the cut-outs (Neon: they glow); nil = no cut-outs
--   Base      the parts' colour + material when there is no glow (shows only at texture edges / seams)
--   Trim      the plain colour of tiny parts (screws, ridges: a pattern on them is noise)
--   Tile      the tile's size as a share of the gun's height (its middle dimension), so the cells are the same size
--             on a pistol and an MG
-- Rarity order: Basic, Uncommon, Unique, Epic, Legendary, Exclusive. The full set of 20 comes after the test skin.
return {
	Rarities = {
		{ Name = "BASIC", Color = Color3.fromRGB(200, 200, 200) },
		{ Name = "UNCOMMON", Color = Color3.fromRGB(90, 200, 110) },
		{ Name = "UNIQUE", Color = Color3.fromRGB(80, 160, 255) },
		{ Name = "EPIC", Color = Color3.fromRGB(190, 90, 255) },
		{ Name = "LEGENDARY", Color = Color3.fromRGB(255, 190, 60) },
		{ Name = "EXCLUSIVE", Color = Color3.fromRGB(255, 70, 90) },
	},
	List = {
		{
			Key = "NeonLattice",
			Name = "NEON LATTICE",
			Rarity = "EPIC",
			Price = 0, -- test skin
			Texture = 121180241127884, -- tools/skins/out/neon_lattice.png
			Glow = Color3.fromRGB(255, 60, 190),
			Trim = Color3.fromRGB(16, 12, 20),
			Tile = 1.1,
		},
	},
}
