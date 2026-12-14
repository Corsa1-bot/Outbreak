-- Daily challenges (Config/Daily): three a day per player (one Easy, one Medium, one Hard), rolled from (UserId, UTC
-- day) so every server shows the same three, saved in the profile (PlayerData.daily: Day, Keys, P = progress, Done).
-- Game services report events with Daily.add(player, event, n, ctx); a challenge reaching its goal adds its XP to the
-- battle pass once (Done[key], flat XP) and saves. The client reads attr Daily = "day;key:progress:done;..." (UI/PassPanel
-- draws the rows and toasts a finish).
-- Studio Dev hooks (workspace attrs, cleared once read):
--   DevDaily = "<userId> <slot 1-3> <n>"  sets that challenge's progress to n (through the real path: XP once)
--   DevDailyDay = k                       shifts the challenge day k days ahead for everyone (a new roll; 0 = today)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Cfg = require(ReplicatedStorage.Shared.Config.Daily)
local PlayerData = require(script.Parent.PlayerData)

local Daily = {}
local shift = 0 -- Studio only (DevDailyDay): days added to today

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
	return level and level:GetAttribute("Map")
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

-- an event: ev = "Kill" | "Round" | "Boss" | "Revive" | "Box" | "Gunsmith" | "Vault"; n = how many (Round: the round
-- number); ctx = { class = SkinGroups name, head = bool } for kills
function Daily.add(player: Player, ev: string, n: number?, ctx)
	local rec = current(player)
	if not rec then
		return
	end
	ctx = ctx or {}
	ctx.map = ctx.map or mapName()
	n = n or 1
	local changed = false
	for _, k in rec.Keys do
		local c = Cfg.ByKey[k]
		if c and not rec.Done[k] and Cfg.counts(c, ev, ctx) then
			local was = rec.P[k] or 0
			setProgress(player, rec, c, if c.Max then math.max(was, n) else was + (if c.Map and ev == "Round" then 1 else n))
			changed = changed or rec.P[k] ~= was
		end
	end
	if changed then
		publish(player, rec)
	end
end

-- a kill: its weapon class (Config/Shop SkinGroups; melee hits count as MELEE whatever is held) and whether a headshot
function Daily.kill(player: Player, kind: string, head: boolean)
	local class = if kind == "knife" then "MELEE" else Cfg.ClassOf[player:GetAttribute("Weapon") or ""]
	Daily.add(player, "Kill", 1, { class = class, head = head })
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
