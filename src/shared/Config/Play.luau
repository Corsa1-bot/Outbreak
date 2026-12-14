-- Play flow: modes, maps, lobby/game server timings.
return {
	Modes = {
		Solo = { Name = "SOLO", Max = 1 },
		Coop = { Name = "CO-OP", Max = 2 },
		Party = { Name = "PARTY", Max = 4 },
	},

	-- Maps in card order. Every map names its own place (MapPlaceId): never nil, or picking it from another map's place lands in that place.
	Maps = {
		{ Id = "LastStop", Name = "LAST STOP", Difficulty = 1, Image = "rbxassetid://97978590464766", MapPlaceId = 133933929729161 }, -- its own place id (2026-12-14: nil meant "this place", so from Blackwell's menu LAST STOP went to Blackwell)
		-- Map 2 lives in its own place (playtest-reviewer PASS 2026-12-11, maps/Blackwell/REVIEW.md); card art = the grand hall
		-- render (assets/ui/maps/Blackwell.png, user pick 2026-12-14)
		{ Id = "Blackwell", Name = "BLACKWELL ASYLUM", Difficulty = 2, Image = "rbxassetid://81033220736115", MapPlaceId = 101407940904614 },
		{ Locked = true },
		{ Locked = true },
		{ Locked = true },
	},
	MaxDifficulty = 5,

	CodeLength = 5,
	CodeChars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789",
	CodeLifetime = 6 * 3600, -- seconds a party code stays findable from other lobby servers
	InviteTime = 20,
	ArrivalTimeout = 30, -- game server: start without whoever hasn't arrived by then
	ClientReadyCap = 30, -- game server: s after a player's data loads that we wait for their loader's ClientReady
	ReturnFallback = 60, -- game server: seconds after game over before everyone left is sent to the lobby
	TeleportRetries = 3,
}
