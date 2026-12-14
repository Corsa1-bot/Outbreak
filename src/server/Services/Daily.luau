-- Daily challenges (Config/Daily): three a day per player (one Easy, one Medium, one Hard), rolled from (UserId, UTC
-- day) so every server shows the same three, saved in the profile (PlayerData.daily: Day, Keys, P = progress, Done).
-- Game services report events with Daily.add(player, event, n, ctx); a challenge reaching its goal adds its XP to the
-- battle pass once (Done[key], flat XP) and saves. The client reads attr Daily = "day;key:progress:done;..." (UI/PassPanel
-- draws the rows and toasts a finish). A new UTC day rolls new ones (also mid-session, checked every 30 s) and drops
-- the old day's progress. Events and where they are reported (all server side, at the spot that pays / counts):
--   Kill      Zombie/Damage.apply, the killing blow   Daily.kill (class, head, zombie Type, crawler, wall-buy, Vault Cell)
--   Round     Match, round survived (n = round)       ctx secs (round time), clean (you weren't downed this round)
--   Boss      Zombie/Damage.apply, boss killed        every survivor; ctx clean = nobody down
--   Revive    Survivors, the revive prompt            the reviver
--   Box       Box, a roll that gives a gun            (the crow's refund roll doesn't count)
--   Gunsmith  Gunsmith, an attachment bought          Vault  VaultCell, an upgrade paid for
--   WallBuy   WallBuys, a gun or refill bought        Open   Unlocks, a door / debris bought
--   Power     Unlocks.open, the power switch          every survivor in the match
--   PowerUp   Drops, a team power-up picked up (id)   Boost  Drops, a boost picked up (the picker)
--   Repair    Windows, a board nailed                 Fuse   Progress, a Blackwell fuse picked up
--   KeyPart   WardenKey, a key part picked up         every survivor (team progress)
--   Spend     Box / Gunsmith / VaultCell / WallBuys / Unlocks / Jukebox: points paid (n)
--   Earn      Survivors.addPoints: points credited (n, doubles included)
--   Match     Match, round 1 starts (ctx map)         every survivor
-- Studio Dev hooks (workspace attrs, cleared once read):
--   DevDaily = "<userId> <slot 1-3> <n>"  sets that challenge's progress to n (through the real path: XP once)
--   DevDailyDay = k                       shifts the challenge day k days ahead for everyone (a new roll; 0 = today)
--   DevDailyKeys = "<userId> K1,K2,K3"    puts those three challenges up today (progress cleared)
--   DevDailyProbe = true                  logs every event reaching Daily.add on the player's attr DailyProbe (JSON)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local Cfg = require(ReplicatedStorage.Shared.Config.Daily)
local PlayerData = require(script.Parent.PlayerData)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)

local Daily = {}
local shift = 0 -- Studio only (DevDailyDay): days added to today
local pending = setmetatable({}, { __mode = "k" }) -- player -> a publish is queued
local probing, probe = false, setmetatable({}, { __mode = "k" }) -- Studio DevDailyProbe

local function today(): number
	return Cfg.day(os.time()) + shift
end

local function publish(player, rec)
	local parts = { tostring(rec.Day) }
	for _, k in rec.Keys do
		table.insert(parts, ("%s:%d:%d"):format(k, math.floor(rec.P[k] or 0), if rec.Done[k] then 1 else 0))
	end
	player:SetAttribute("Daily", table.concat(parts, ";"))
end

-- the record for today (a new day: a fresh roll, progress cleared); nil until the profile is loaded
local function current(player)
	local rec = PlayerData.daily(player)
	if not rec then
		return nil
	end
	local day = today()
	local valid = #rec.Keys == 3
	for _, k in rec.Keys do
		valid = valid and Cfg.ByKey[k] ~= nil
	end
	if rec.Day ~= day or not valid then
		rec.Day, rec.Keys, rec.P, rec.Done = day, Cfg.pick(player.UserId, day), {}, {}
		publish(player, rec)
	end
	return rec
end

local function mapName(): string?
	local map = workspace:FindFirstChild("Map")
	local level = map and map:FindFirstChild("Level1")
	return level and level:GetAttribute("Map") or "LastStop" -- (Last Stop's level carries no Map attr)
end

-- move a challenge's progress to `value`; reaching the goal gives its XP once
local function setProgress(player, rec, c, value: number)
	if rec.Done[c.Key] then
		return
	end
	rec.P[c.Key] = math.clamp(value, 0, c.Goal)
	if rec.P[c.Key] >= c.Goal then
		rec.Done[c.Key] = true
		PlayerData.addPassXP(player, c.XP, true)
		task.spawn(PlayerData.save, player)
	end
end

-- an event (the list in the header); n = how many (Round: the round number, Spend / Earn: points); ctx = filters
-- (Config/Daily.counts)
function Daily.add(player: Player, ev: string, n: number?, ctx)
	local rec = current(player)
	if not rec then
		return
	end
	ctx = ctx or {}
	ctx.map = ctx.map or mapName()
	n = n or 1
	if probing then
		-- Studio DevDailyProbe: every event that reached here, by type (+ the filters it carried), on attr DailyProbe
		local tags = { ev }
		for _, f in { "class", "type", "id" } do
			if ctx[f] then
				table.insert(tags, tostring(ctx[f]))
			end
		end
		for _, f in { "head", "crawler", "wall", "cell", "clean" } do
			if ctx[f] then
				table.insert(tags, f)
			end
		end
		local tag = table.concat(tags, ".")
		local mine = probe[player] or {}
		probe[player] = mine
		mine[tag] = (mine[tag] or 0) + n
		player:SetAttribute("DailyProbe", HttpService:JSONEncode(mine))
	end
	local changed, finished = false, false
	for _, k in rec.Keys do
		local c = Cfg.ByKey[k]
		if c and not rec.Done[k] and Cfg.counts(c, ev, ctx) then
			local was = rec.P[k] or 0
			setProgress(player, rec, c, if c.Max then math.max(was, n) else was + (if ev == "Round" then 1 else n))
			changed = changed or rec.P[k] ~= was
			finished = finished or rec.Done[k] == true
		end
	end
	if changed then
		-- (points and kills tick many times a second: publish at most every 0.5 s, a finish at once)
		if finished then
			publish(player, rec)
		elseif not pending[player] then
			pending[player] = true
			task.delay(0.5, function()
				pending[player] = nil
				local r = PlayerData.daily(player)
				if r and player.Parent then
					publish(player, r)
				end
			end)
		end
	end
end

-- a kill: the weapon's class (Config/Shop SkinGroups; melee hits count as MELEE whatever is held), headshot, the
-- zombie's Type / crawling, a wall-buy gun (Config/Weapons Cost), a Vault Cell gun (attr Cell_<gun> >= 1)
function Daily.kill(player: Player, zombie: Model, kind: string, head: boolean)
	local gun = player:GetAttribute("Weapon") or ""
	local melee = kind == "knife"
	Daily.add(player, "Kill", 1, {
		class = if melee then "MELEE" else Cfg.ClassOf[gun],
		head = head,
		type = zombie:GetAttribute("Type"),
		crawler = zombie:GetAttribute("Crawler") == true,
		wall = not melee and Weapons[gun] ~= nil and Weapons[gun].Cost ~= nil,
		cell = not melee and (player:GetAttribute("Cell_" .. gun) or 0) >= 1,
	})
end

-- rounds: Match calls roundStart at each round's start and roundEnd(players, round) when it is survived; Survivors
-- calls down when a player goes down (a clean round = you never went down in it)
local roundAt, downed = 0, {}
function Daily.roundStart(round: number, players)
	roundAt, downed = os.clock(), {}
	if round == 1 then
		for _, p in players do
			Daily.add(p, "Match", 1)
		end
	end
end

function Daily.down(player: Player)
	downed[player] = true
end

function Daily.roundEnd(players, round: number)
	local secs = os.clock() - roundAt
	for _, p in players do
		Daily.add(p, "Round", round, { secs = secs, round = round, clean = not downed[p] })
	end
end

-- a boss died: every survivor; clean = nobody in the match is down right now
function Daily.boss(players)
	local clean = true
	for _, p in players do
		clean = clean and p:GetAttribute("Downed") ~= true
	end
	for _, p in players do
		Daily.add(p, "Boss", 1, { clean = clean })
	end
end

-- points paid at a buy (Box, Gunsmith, VaultCell, WallBuys, Unlocks)
function Daily.spend(player: Player, points: number)
	if points > 0 then
		Daily.add(player, "Spend", points)
	end
end

-- a team-wide event (power on, a key part): every player in the match
function Daily.team(ev: string, players)
	for _, p in players do
		Daily.add(p, ev, 1)
	end
end

local function refresh(player)
	local rec = current(player)
	if rec then
		publish(player, rec)
	end
end

function Daily.start()
	local function watch(player)
		player:GetAttributeChangedSignal("Loaded"):Connect(function()
			if player:GetAttribute("Loaded") then
				refresh(player)
			end
		end)
		if player:GetAttribute("Loaded") then
			refresh(player)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	-- midnight UTC while someone sits in the lobby: roll their new three
	task.spawn(function()
		while true do
			task.wait(30)
			for _, p in Players:GetPlayers() do
				if p:GetAttribute("Loaded") then
					current(p)
				end
			end
		end
	end)
	if not RunService:IsStudio() then
		return
	end
	workspace:GetAttributeChangedSignal("DevDaily"):Connect(function()
		local v = workspace:GetAttribute("DevDaily")
		if type(v) ~= "string" then
			return
		end
		workspace:SetAttribute("DevDaily", nil)
		local uid, slot, n = string.match(v, "^(%-?%d+)%s+(%d)%s+(%d+)$")
		local p = Players:GetPlayerByUserId(tonumber(uid) or 0)
		local rec = p and current(p)
		local c = rec and Cfg.ByKey[rec.Keys[tonumber(slot) or 0] or ""]
		if c then
			setProgress(p, rec, c, tonumber(n) or 0)
			publish(p, rec)
		end
	end)
	-- DevDailyProbe = true: log every event (attr DailyProbe, JSON); DevDailyKeys = "<userId> K1,K2,K3" sets today's three
	probing = workspace:GetAttribute("DevDailyProbe") == true
	workspace:GetAttributeChangedSignal("DevDailyProbe"):Connect(function()
		probing = workspace:GetAttribute("DevDailyProbe") == true
	end)
	workspace:GetAttributeChangedSignal("DevDailyKeys"):Connect(function()
		local v = workspace:GetAttribute("DevDailyKeys")
		if type(v) ~= "string" then
			return
		end
		workspace:SetAttribute("DevDailyKeys", nil)
		local uid, list = string.match(v, "^(%-?%d+)%s+(.+)$")
		local p = Players:GetPlayerByUserId(tonumber(uid) or 0)
		local rec = p and current(p)
		local keys = list and string.split(list, ",") or {}
		for _, k in keys do
			if not Cfg.ByKey[k] then
				return warn("[Daily] DevDailyKeys: no challenge " .. k)
			end
		end
		if rec and #keys == 3 then
			rec.Keys, rec.P, rec.Done = keys, {}, {}
			publish(p, rec)
		end
	end)
	workspace:GetAttributeChangedSignal("DevDailyDay"):Connect(function()
		local v = workspace:GetAttribute("DevDailyDay")
		if type(v) ~= "number" then
			return
		end
		workspace:SetAttribute("DevDailyDay", nil)
		shift = math.floor(v)
		for _, p in Players:GetPlayers() do
			refresh(p)
		end
	end)
end

return Daily
