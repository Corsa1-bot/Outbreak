-- Daily challenges (user 2026-12-14: "instead of weekly should be daily"; then "create a long list of dailys that rotate
-- every 24hours"). Three a day per player, one per tier (Easy / Medium / Hard), rolled per (UserId, UTC day) by
-- Daily.pick, so rejoining or another server shows the same three. They reset at 00:00 UTC (the shop's free-reward
-- clock); a new day drops the old day's progress. Rotation rules (Daily.pick): the three are always different event
-- types, at most one map-only challenge a day, and no challenge comes back for the same player within 3 days.
-- Progress comes from game events at their server spots (Services/Daily.add; table in Services/Daily's header);
-- finishing one adds its XP to the battle pass once (flat: the 2x XP pass / boost doesn't double it).
-- Balance (Config/Market Pass: 100 XP a tier; a 30-45 min match ~ round 12-15, 300-450 solo kills, ~40k points, ~10
-- power-ups, ~12 boost drops): Easy (75 XP) is done inside one normal match, Medium (125) usually is too, Hard (200)
-- takes a long run or two matches. All three = 400 XP a day = 4 tiers.
-- Template fields: Key (saved; never rename a live one), Text (the row, map-only ones name the map), Event, Goal, and:
--   Class = a Config/Shop SkinGroups name (Also = a second one), Head = headshot kills, Type = a zombie Type
--   (Config/Zombies), Crawler = crawling zombies, Wall = wall-buy guns (Weapons Cost), Cell = a Vault Cell gun,
--   Id = one power-up (Config/Drops PowerUps), Clean = nobody / you not down, MinRound + Secs = a round from MinRound
--   cleared within Secs, Max = progress is the highest value seen (reach round N), Map = only counts on that map
--   ("LastStop" / "Blackwell"; Level1 attr Map, none = LastStop), Weight = how often it's picked (default 2).
local Shop = require(script.Parent.Shop)

local Daily = {}

Daily.Day = 86400 -- seconds in a challenge day (UTC)
Daily.Epoch = 20800 -- the first rotation day (2026-12-13): Daily.pick plays the rotation forward from here
Daily.NoRepeat = 3 -- a challenge never comes back to the same player inside this many days
Daily.Tiers = {
	{ Name = "Easy", XP = 75 },
	{ Name = "Medium", XP = 125 },
	{ Name = "Hard", XP = 200 },
}

Daily.Pools = {
	Easy = {
		{ Key = "Kills150", Text = "KILL 150 ZOMBIES", Event = "Kill", Goal = 150 },
		{ Key = "Heads25", Text = "25 HEADSHOT KILLS", Event = "Kill", Head = true, Goal = 25 },
		{ Key = "Pistol40", Text = "40 PISTOL KILLS", Event = "Kill", Class = "PISTOLS", Goal = 40 },
		{ Key = "Melee15", Text = "15 MELEE KILLS", Event = "Kill", Class = "MELEE", Goal = 15 },
		{ Key = "Wall40", Text = "40 KILLS WITH WALL-BUY GUNS", Event = "Kill", Wall = true, Goal = 40 },
		{ Key = "Runner20", Text = "KILL 20 RUNNERS", Event = "Kill", Type = "Runner", Goal = 20 },
		{ Key = "Crawler10", Text = "KILL 10 CRAWLERS", Event = "Kill", Crawler = true, Goal = 10 },
		{ Key = "Round8", Text = "REACH ROUND 8", Event = "Round", Max = true, Goal = 8 },
		{ Key = "Clean3", Text = "3 ROUNDS WITHOUT GOING DOWN", Event = "Round", Clean = true, Goal = 3 },
		{ Key = "Box2", Text = "ROLL THE MYSTERY BOX TWICE", Event = "Box", Goal = 2 },
		{ Key = "Gunsmith1", Text = "BUY A GUNSMITH PART", Event = "Gunsmith", Goal = 1 },
		{ Key = "WallBuy2", Text = "BUY 2 WALL GUNS OR REFILLS", Event = "WallBuy", Goal = 2 },
		{ Key = "Open1", Text = "OPEN A DOOR OR CLEAR DEBRIS", Event = "Open", Goal = 1 },
		{ Key = "Power1", Text = "GET THE POWER ON", Event = "Power", Goal = 1 },
		{ Key = "PowerUp3", Text = "PICK UP 3 POWER-UPS", Event = "PowerUp", Goal = 3 },
		{ Key = "Boost3", Text = "PICK UP 3 BOOST DROPS", Event = "Boost", Goal = 3 },
		{ Key = "Repair20", Text = "NAIL 20 BOARDS ON WINDOWS", Event = "Repair", Goal = 20 },
		{ Key = "Spend5k", Text = "SPEND 5,000 POINTS", Event = "Spend", Goal = 5000 },
		{ Key = "Earn10k", Text = "EARN 10,000 POINTS", Event = "Earn", Goal = 10000 },
		{ Key = "MatchLS", Text = "PLAY A MATCH AT LAST STOP", Event = "Match", Map = "LastStop", Goal = 1 },
		{ Key = "MatchBW", Text = "PLAY A MATCH AT BLACKWELL", Event = "Match", Map = "Blackwell", Goal = 1 },
		{ Key = "Fuse1BW", Text = "FIND A FUSE AT BLACKWELL", Event = "Fuse", Map = "Blackwell", Goal = 1, Weight = 1 },
	},
	Medium = {
		{ Key = "Kills300", Text = "KILL 300 ZOMBIES", Event = "Kill", Goal = 300 },
		{ Key = "Heads75", Text = "75 HEADSHOT KILLS", Event = "Kill", Head = true, Goal = 75 },
		{ Key = "Smg75", Text = "75 SMG KILLS", Event = "Kill", Class = "SMGS", Goal = 75 },
		{ Key = "Shotgun60", Text = "60 SHOTGUN KILLS", Event = "Kill", Class = "SHOTGUNS", Goal = 60 },
		{ Key = "Rifle75", Text = "75 RIFLE KILLS", Event = "Kill", Class = "RIFLES", Goal = 75 },
		{ Key = "Wall100", Text = "100 KILLS WITH WALL-BUY GUNS", Event = "Kill", Wall = true, Goal = 100 },
		{ Key = "Brute15", Text = "KILL 15 BRUTES", Event = "Kill", Type = "Brute", Goal = 15 },
		{ Key = "Feral20", Text = "KILL 20 FERALS", Event = "Kill", Type = "Feral", Goal = 20 },
		{ Key = "Crawler30", Text = "KILL 30 CRAWLERS", Event = "Kill", Crawler = true, Goal = 30 },
		{ Key = "Round12", Text = "REACH ROUND 12", Event = "Round", Max = true, Goal = 12 },
		{ Key = "Clean6", Text = "6 ROUNDS WITHOUT GOING DOWN", Event = "Round", Clean = true, Goal = 6 },
		{ Key = "Fast8", Text = "CLEAR A ROUND 8+ IN UNDER 90 S", Event = "Round", MinRound = 8, Secs = 90, Goal = 1 },
		{ Key = "Boss1", Text = "KILL A BOSS", Event = "Boss", Goal = 1 },
		{ Key = "Gunsmith2", Text = "BUY 3 GUNSMITH PARTS", Event = "Gunsmith", Goal = 3 },
		{ Key = "Revive1", Text = "REVIVE A TEAMMATE", Event = "Revive", Goal = 1, Weight = 1 }, -- (co-op only)
		{ Key = "Open3", Text = "OPEN 3 DOORS OR DEBRIS", Event = "Open", Goal = 3 },
		{ Key = "PowerUp8", Text = "PICK UP 8 POWER-UPS", Event = "PowerUp", Goal = 8 },
		{ Key = "FullLoad1", Text = "PICK UP A FULL LOAD", Event = "PowerUp", Id = "FullLoad", Goal = 1 },
		{ Key = "Boost8", Text = "PICK UP 8 BOOST DROPS", Event = "Boost", Goal = 8 },
		{ Key = "Repair60", Text = "NAIL 60 BOARDS ON WINDOWS", Event = "Repair", Goal = 60 },
		{ Key = "Spend15k", Text = "SPEND 15,000 POINTS", Event = "Spend", Goal = 15000 },
		{ Key = "Earn25k", Text = "EARN 25,000 POINTS", Event = "Earn", Goal = 25000 },
		{ Key = "Rounds10LS", Text = "SURVIVE 10 ROUNDS AT LAST STOP", Event = "Round", Map = "LastStop", Goal = 10 },
		{ Key = "Nurse10BW", Text = "KILL 10 NURSES AT BLACKWELL", Event = "Kill", Type = "Nurse", Map = "Blackwell", Goal = 10, Weight = 1 },
		{ Key = "Strait15BW", Text = "KILL 15 STRAITJACKETS AT BLACKWELL", Event = "Kill", Type = "Straitjacket", Map = "Blackwell", Goal = 15, Weight = 1 },
		{ Key = "Fuse3BW", Text = "FIND 3 FUSES AT BLACKWELL", Event = "Fuse", Map = "Blackwell", Goal = 3, Weight = 1 },
	},
	Hard = {
		{ Key = "Kills600", Text = "KILL 600 ZOMBIES", Event = "Kill", Goal = 600 },
		{ Key = "Heads150", Text = "150 HEADSHOT KILLS", Event = "Kill", Head = true, Goal = 150 },
		{ Key = "Heavy150", Text = "150 HEAVY OR SPECIAL KILLS", Event = "Kill", Class = "HEAVY", Also = "SPECIALS", Goal = 150 },
		{ Key = "Melee60", Text = "60 MELEE KILLS", Event = "Kill", Class = "MELEE", Goal = 60 },
		{ Key = "ShotHead40", Text = "40 SHOTGUN HEADSHOT KILLS", Event = "Kill", Class = "SHOTGUNS", Head = true, Goal = 40 },
		{ Key = "Armoured25", Text = "KILL 25 ARMOURED ZOMBIES", Event = "Kill", Type = "Armoured", Goal = 25 },
		{ Key = "Bloater10", Text = "KILL 10 BLOATERS", Event = "Kill", Type = "Bloater", Goal = 10 },
		{ Key = "Cell75", Text = "75 KILLS WITH A VAULT CELL GUN", Event = "Kill", Cell = true, Goal = 75 },
		{ Key = "Round18", Text = "REACH ROUND 18", Event = "Round", Max = true, Goal = 18 },
		{ Key = "Clean10", Text = "10 ROUNDS WITHOUT GOING DOWN", Event = "Round", Clean = true, Goal = 10 },
		{ Key = "Fast12", Text = "CLEAR A ROUND 12+ IN UNDER 2 MIN", Event = "Round", MinRound = 12, Secs = 120, Goal = 1 },
		{ Key = "Boss3", Text = "KILL 3 BOSSES", Event = "Boss", Goal = 3 },
		{ Key = "BossClean", Text = "KILL A BOSS WITH NOBODY DOWN", Event = "Boss", Clean = true, Goal = 1 },
		{ Key = "Vault1", Text = "UPGRADE A GUN AT THE VAULT CELL", Event = "Vault", Goal = 1 },
		{ Key = "PowerUp15", Text = "PICK UP 15 POWER-UPS", Event = "PowerUp", Goal = 15 },
		{ Key = "Spend35k", Text = "SPEND 35,000 POINTS", Event = "Spend", Goal = 35000 },
		{ Key = "Earn60k", Text = "EARN 60,000 POINTS", Event = "Earn", Goal = 60000 },
		{ Key = "Round20LS", Text = "REACH ROUND 20 AT LAST STOP", Event = "Round", Max = true, Map = "LastStop", Goal = 20 },
		{ Key = "Blackwell10", Text = "SURVIVE 10 ROUNDS AT BLACKWELL", Event = "Round", Map = "Blackwell", Goal = 10, Weight = 1 },
		{ Key = "PowerBW", Text = "TURN ON THE POWER AT BLACKWELL", Event = "Power", Map = "Blackwell", Goal = 1, Weight = 1 },
		{ Key = "KeyPart2BW", Text = "FIND 2 WARDEN'S KEY PARTS AT BLACKWELL", Event = "KeyPart", Map = "Blackwell", Goal = 2, Weight = 1 },
		{ Key = "Vent15BW", Text = "KILL 15 VENT CRAWLERS AT BLACKWELL", Event = "Kill", Type = "VentCrawler", Map = "Blackwell", Goal = 15, Weight = 1 },
		{ Key = "Sleeper5BW", Text = "KILL 5 SLEEPERS AT BLACKWELL", Event = "Kill", Type = "Sleeper", Map = "Blackwell", Goal = 5, Weight = 1 },
	},
}

-- lookups: Key -> template (+ its Tier and XP); weapon key -> its SkinGroups name
Daily.ByKey = {}
for i, t in Daily.Tiers do
	for _, c in Daily.Pools[t.Name] do
		c.Tier, c.XP = i, t.XP
		Daily.ByKey[c.Key] = c
	end
end
Daily.ClassOf = {}
for _, g in Shop.SkinGroups do
	for _, k in g.Keys do
		Daily.ClassOf[k] = g.Name
	end
end

-- the UTC day number for a unix time
function Daily.day(now: number): number
	return now // Daily.Day
end

-- a seeded stream for (player, day): Park-Miller, the same on every server and in Lune
local function stream(userId: number, day: number)
	local s = ((math.abs(userId) % 1000003) * 7919 + day * 104729) % 2147483647
	if s <= 0 then
		s += 2147483646
	end
	local function nextInt(n: number): number
		s = (s * 48271) % 2147483647
		return s % n
	end
	nextInt(1) -- (stir once: close seeds give close first draws)
	return nextInt
end

-- one day's three, given the keys of the days before it (recent = { [key] = true })
local function rollDay(userId: number, day: number, recent): { string }
	local nextInt = stream(userId, day)
	local out, events, mapped = {}, {}, false
	for _, t in Daily.Tiers do
		local function choose(strict: boolean)
			local cands, total = {}, 0
			for _, c in Daily.Pools[t.Name] do
				if not events[c.Event] and not (c.Map and mapped) and not (strict and recent[c.Key]) then
					table.insert(cands, c)
					total += c.Weight or 2
				end
			end
			if total == 0 then
				return nil
			end
			local r = nextInt(total)
			for _, c in cands do
				r -= c.Weight or 2
				if r < 0 then
					return c
				end
			end
			return cands[#cands]
		end
		local c = choose(true) or choose(false) -- (never empty with these pools; relaxed only as a safety net)
		if c then
			table.insert(out, c.Key)
			events[c.Event] = true
			mapped = mapped or c.Map ~= nil
		end
	end
	return out
end

-- the three challenge keys for this player on this day. The rotation is played forward from Epoch (one roll a day,
-- each avoiding the days before it), so every day's three are fixed and the no-repeat rule holds across days.
local cache = {} -- userId -> { day = n, keys = { [day] = keys } } (one player's latest run)
function Daily.pick(userId: number, day: number): { string }
	local c = cache[userId]
	if c and c.keys[day] then
		return c.keys[day]
	end
	local start = math.min(day, Daily.Epoch)
	local keys = {}
	for d = start, day do
		local recent = {}
		for back = 1, Daily.NoRepeat - 1 do
			for _, k in keys[d - back] or {} do
				recent[k] = true
			end
		end
		keys[d] = rollDay(userId, d, recent)
	end
	cache[userId] = { keys = keys }
	return keys[day]
end

-- does event (ev, ctx) move challenge c? ctx: { class, head, type, crawler, wall, cell, id, clean, round, secs, map }
function Daily.counts(c, ev: string, ctx): boolean
	if c.Event ~= ev then
		return false
	end
	ctx = ctx or {}
	if c.Head and not ctx.head then
		return false
	end
	if c.Class and ctx.class ~= c.Class and ctx.class ~= c.Also then
		return false
	end
	if (c.Type and ctx.type ~= c.Type) or (c.Crawler and not ctx.crawler) or (c.Wall and not ctx.wall) or (c.Cell and not ctx.cell) then
		return false
	end
	if (c.Id and ctx.id ~= c.Id) or (c.Clean and not ctx.clean) then
		return false
	end
	if c.Secs and ((ctx.round or 0) < (c.MinRound or 0) or (ctx.secs or math.huge) > c.Secs) then
		return false
	end
	if c.Map and ctx.map ~= c.Map then
		return false
	end
	return true
end

return Daily
