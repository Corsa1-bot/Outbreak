-- Play flow: modes, maps, lobby/game server timings. Map unlocks (user 2026-12-14): a map with Unlock = { Map, Round,
-- Text, Had } opens for good once the player reaches Round on Map (start of that round, dead or alive later; Services/
-- MapLocks); Had = saved flags (exact, or a prefix ending in ":") that only playing this map gives = already unlocked
-- (grandfather), as is progress on a daily challenge of this map. Admins + Studio (unless DevAsPlayer) have every map.
local Play = {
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
		{ Id = "Blackwell", Name = "BLACKWELL ASYLUM", Difficulty = 2, Image = "rbxassetid://81033220736115", MapPlaceId = 101407940904614,
			Unlock = { Map = "LastStop", Round = 20, Text = "REACH ROUND 20 ON LAST STOP", Had = { "File:", "SeenVaultCut" } } },
		-- Map 3 THE LAB (assets/design/Map3/PLAN.md): built in Outbreak-lab/Lab.rbxl, moved into its own place 2026-12-18 (the
		-- user's "Map3Lab"); card art = the core column with the giant's silhouette (Play capture, assets/ids.md)
		{ Id = "Lab", Name = "THE LAB", Difficulty = 3, Image = "rbxassetid://139019880620418", MapPlaceId = 70810823156477,
			Unlock = { Map = "Blackwell", Round = 20, Text = "REACH ROUND 20 ON BLACKWELL", Had = { "SeenVaultCut" } } },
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

-- ── map unlocks (pure: tools/tests/map_lock.luau)
function Play.map(id: string?)
	for _, m in Play.Maps do
		if id and m.Id == id and not m.Locked then
			return m
		end
	end
	return nil
end

function Play.unlockFlag(id: string): string
	return "Unlock:" .. id
end

function Play.seenFlag(id: string): string
	return "UnlockSeen:" .. id
end

-- has(flagName) -> bool; admin = every map
function Play.unlocked(map, has: (string) -> boolean, admin: boolean?): boolean
	return map ~= nil and not map.Locked and (map.Unlock == nil or admin == true or has(Play.unlockFlag(map.Id)))
end

-- reaching `round` on map `onMap` unlocks these map ids (a Locked slot never: Map 3 until it is published)
function Play.unlockedBy(onMap: string, round: number): { string }
	local out = {}
	for _, m in Play.Maps do
		if m.Unlock and not m.Locked and m.Unlock.Map == onMap and round >= m.Unlock.Round then
			table.insert(out, m.Id)
		end
	end
	return out
end

-- grandfather: flagNames = every saved flag the player holds; dailyMaps = the maps of daily challenges they have
-- progress on today
function Play.hadProgress(map, flagNames: { string }, dailyMaps: { string }): boolean
	if not map.Unlock then
		return false
	end
	for _, rule in map.Unlock.Had or {} do
		local prefix = rule:sub(-1) == ":"
		for _, f in flagNames do
			if f == rule or (prefix and f:sub(1, #rule) == rule) then
				return true
			end
		end
	end
	return table.find(dailyMaps, map.Id) ~= nil
end

return Play
