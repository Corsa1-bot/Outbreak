-- Where zombies break into a room that lost its windows (Config.Windows.Seals): up through a floor crack or down out of a
-- torn ceiling. Opens = any of these zones being open turns the spot on. Floor / ceiling heights are found by raycast.
return {
	Warn = 0.8, -- seconds of rumble + dust before the zombie shows
	Rise = 0.95,
	MinPlayer = 10, -- never used with a player this close
	Spots = {
		{ Zone = 1, Opens = { 3, 5 }, Kind = "Crack", X = 8, Z = 38, Yaw = 20 },
		{ Zone = 1, Opens = { 3, 5 }, Kind = "Crack", X = -5, Z = 16, Yaw = -15 },
		{ Zone = 1, Opens = { 3, 5 }, Kind = "Ceiling", X = 10, Z = 24, Yaw = 0 },
		{ Zone = 4, Opens = { 3 }, Kind = "Crack", X = 70, Z = -30, Yaw = 35 },
		{ Zone = 4, Opens = { 3 }, Kind = "Crack", X = 48, Z = -26, Yaw = 80 },
		{ Zone = 4, Opens = { 3 }, Kind = "Ceiling", X = 56, Z = -24, Yaw = 60 },
	},
}
