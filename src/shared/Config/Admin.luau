-- Who may use the admin test commands (/round, /spawn, /god, /points and the ADMIN panel).
-- Checked on the server only. The place owner (the user, or the owning group's owner rank 255) is always an
-- admin, and so is everyone in a Studio play test.
return {
	UserIds = {}, -- extra admins by userId, e.g. { 12345678 }
	Group = { Id = 64639297, MinRank = 254 }, -- Modal Studios; ranks at or above MinRank are admins (0 Id = off)
	MaxRound = 200,
	MaxPoints = 1000000, -- most points one /points call can give
}
