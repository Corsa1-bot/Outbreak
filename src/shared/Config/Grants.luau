-- Permanent unlock grants per player (Services/PlayerData, on every join): UserId -> grant sets. Each join adds every
-- item of the CURRENT catalogues in those sets to the player's saved Owned and saves it, so they keep it for good even
-- if their entry is removed later, and new catalogue items reach them on their next join while they are listed.
-- (Admins differ: their "own everything" is worked out on join and never saved.)
--   AllSkins    every weapon skin (Config/Skins)
--   AllBundles  every item in every bundle (Config/Market.Bundles: skins + gloves)
--   AllGloves   every glove (Config/Market.Gloves)
return {
	[10589337931] = { "AllSkins", "AllBundles", "AllGloves" }, -- (user 2026-12-03)
	[3487780986] = { "AllSkins", "AllBundles", "AllGloves" }, -- (user 2026-12-04)
	[1403112023] = { "AllSkins", "AllBundles", "AllGloves" }, -- (user 2026-12-04)
	[109191221] = { "AllSkins", "AllBundles", "AllGloves" }, -- (user 2026-12-04)
}
