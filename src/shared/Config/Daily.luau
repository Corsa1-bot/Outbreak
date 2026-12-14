-- Daily challenges (user 2026-12-14: "instead of weekly should be daily"). Three a day per player, one from each
-- tier (Easy / Medium / Hard), picked from the pools below by a seeded roll of (UserId, UTC day): rejoining, or another
-- server, shows the same three. They reset at 00:00 UTC (the same clock as the shop's free reward). Progress comes from
-- game events (Services/Daily.add, hooked into kills, rounds, bosses, revives, the box, the gunsmith, the Vault Cell);
-- finishing one adds its XP to the battle pass once (flat: the 2x XP pass / boost doesn't double it).
-- Balance (Config/Market Pass: 100 XP a tier, a 30-45 min match ~ round 12-15 / 300-450 solo kills / 300-900 pass XP):
-- Easy (75 XP) is done inside one normal match, Medium (125) usually is too, Hard (200) takes a long run or two
-- matches. All three = 400 XP a day = 4 tiers.
-- Template fields: Key (saved; never rename a live one), Text (the row), Event, Goal, and filters:
--   Class = a Config/Shop SkinGroups name (kills with that kind of weapon), Head = headshot kills only,
--   Max = progress is the highest value seen (reach round N), Map = only counts on that map (Level1 attr Map),
--   Weight = how often it's picked within its tier (default 2).
-- Events (Services/Daily.add): Kill (ctx { class, head }), Round (n = the round just survived), Boss (every survivor
-- when a boss dies), Revive (the reviver), Box (a box roll that gives a gun; the crow's refund doesn't count),
-- Gunsmith (an attachment bought), Vault (a Vault Cell upgrade paid for).
local Shop = require(script.Parent.Shop)

local Daily = {}

Daily.Day = 86400 -- seconds in a challenge day (UTC)
Daily.Tiers = {
	{ Name = "Easy", XP = 75 },
	{ Name = "Medium", XP = 125 },
	{ Name = "Hard", XP = 200 },
}

Daily.Pools = {
	Easy = {
		{ Key = "Kills150", Text = "KILL 150 ZOMBIES", Event = "Kill", Goal = 150 },
		{ Key = "Heads25", Text = "25 HEADSHOT KILLS", Event = "Kill", Head = true, Goal = 25 },
		{ Key = "Round8", Text = "REACH ROUND 8", Event = "Round", Max = true, Goal = 8 },
		{ Key = "Box2", Text = "ROLL THE MYSTERY BOX TWICE", Event = "Box", Goal = 2 },
		{ Key = "Pistol40", Text = "40 PISTOL KILLS", Event = "Kill", Class = "PISTOLS", Goal = 40 },
		{ Key = "Melee15", Text = "15 MELEE KILLS", Event = "Kill", Class = "MELEE", Goal = 15 },
	},
	Medium = {
		{ Key = "Kills300", Text = "KILL 300 ZOMBIES", Event = "Kill", Goal = 300 },
		{ Key = "Heads75", Text = "75 HEADSHOT KILLS", Event = "Kill", Head = true, Goal = 75 },
		{ Key = "Round12", Text = "REACH ROUND 12", Event = "Round", Max = true, Goal = 12 },
		{ Key = "Boss1", Text = "KILL A BOSS", Event = "Boss", Goal = 1 },
		{ Key = "Smg75", Text = "75 SMG KILLS", Event = "Kill", Class = "SMGS", Goal = 75 },
		{ Key = "Shotgun60", Text = "60 SHOTGUN KILLS", Event = "Kill", Class = "SHOTGUNS", Goal = 60 },
		{ Key = "Rifle75", Text = "75 RIFLE KILLS", Event = "Kill", Class = "RIFLES", Goal = 75 },
		{ Key = "Gunsmith2", Text = "BUY 2 GUNSMITH PARTS", Event = "Gunsmith", Goal = 2 },
		{ Key = "Revive1", Text = "REVIVE A TEAMMATE", Event = "Revive", Goal = 1, Weight = 1 }, -- (co-op only)
	},
	Hard = {
		{ Key = "Kills600", Text = "KILL 600 ZOMBIES", Event = "Kill", Goal = 600 },
		{ Key = "Heads150", Text = "150 HEADSHOT KILLS", Event = "Kill", Head = true, Goal = 150 },
		{ Key = "Round18", Text = "REACH ROUND 18", Event = "Round", Max = true, Goal = 18 },
		{ Key = "Boss3", Text = "KILL 3 BOSSES", Event = "Boss", Goal = 3 },
		{ Key = "Vault1", Text = "UPGRADE A GUN AT THE VAULT CELL", Event = "Vault", Goal = 1 },
		{ Key = "Heavy150", Text = "150 HEAVY OR SPECIAL KILLS", Event = "Kill", Class = "HEAVY", Also = "SPECIALS", Goal = 150 },
		{ Key = "Blackwell10", Text = "SURVIVE 10 ROUNDS AT BLACKWELL", Event = "Round", Map = "Blackwell", Goal = 10, Weight = 1 },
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

-- the three challenge keys for this player on this day: one per tier, a seeded weighted pick (Park-Miller), the same on
-- every server
function Daily.pick(userId: number, day: number): { string }
	local s = ((math.abs(userId) % 1000003) * 7919 + day * 104729) % 2147483647
	if s <= 0 then
		s += 2147483646
	end
	local function nextInt(n: number): number
		s = (s * 48271) % 2147483647
		return s % n
	end
	nextInt(1) -- (stir once: close seeds give close first draws)
	local out = {}
	for _, t in Daily.Tiers do
		local pool, total = Daily.Pools[t.Name], 0
		for _, c in pool do
			total += c.Weight or 2
		end
		local r = nextInt(total)
		for _, c in pool do
			r -= c.Weight or 2
			if r < 0 then
				table.insert(out, c.Key)
				break
			end
		end
	end
	return out
end

-- does event (ev, ctx) move challenge c? ctx: { class, head, map }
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
	if c.Map and ctx.map ~= c.Map then
		return false
	end
	return true
end

return Daily
