-- Play flow: modes, maps, lobby/game server timings.
return {
	Modes = {
		Solo = { Name = "SOLO", Max = 1 },
		Coop = { Name = "CO-OP", Max = 2 },
		Party = { Name = "PARTY", Max = 4 },
	},

	-- Maps in card order. PlaceId = nil means this place (reserved server); a future map can live in its own place.
	Maps = {
		{ Id = "LastStop", Name = "LAST STOP", Difficulty = 1, Image = "rbxassetid://97978590464766", MapPlaceId = nil },
		{ Locked = true },
		{ Locked = true },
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
	ReturnFallback = 60, -- game server: seconds after game over before everyone left is sent to the lobby
	TeleportRetries = 3,
}
