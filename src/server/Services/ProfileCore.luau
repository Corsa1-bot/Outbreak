-- The save record's rules, with no Roblox APIs (Services/PlayerData wires them to the DataStore; Lune tests them:
-- tools/tests/save_core.luau). Everything here runs inside UpdateAsync transforms, so it must not yield.
--
-- A record: { Money, Credits, Level, Kills, Codes, Owned, Loadout, Flags, Skills, Pass, BoostUntil, Crates, SkillBonus, FreeDay, ReviveTokens, Daily,
--   Receipts = { [purchaseId] = unix }, Version = n (bumped by every write), Schema, Session = { Job, Id, Time } }
-- Session lock: one server holds a player's record at a time (Session = that server's JobId + a per-join Id, Time = its
-- last write). Another server waits for the holder to release it (the leave save clears Session); a lock whose Time
-- is older than STALE (a crashed server; autosaves refresh it every 60 s) or a wait past WAIT_MAX is taken over.
-- A server whose lock was taken can no longer write (commit returns "lost").
local Core = {}

Core.SCHEMA = 2
Core.STALE = 150 -- s since the holder's last write: a dead server's lock
Core.WAIT_MAX = 30 -- s a joining server waits for a live holder before taking the lock over
Core.RECEIPTS_KEEP = 100 -- newest Robux purchase ids kept (so a retried receipt is never granted twice)
Core.RENAMED = { Knuckler = "Karambit" } -- old unlock key -> new (2026-11-30: the Knuckler became the Karambit)

-- union of two key sets (unlocks / codes / flags only ever grow: a late or old copy can't take one away)
local function union(old, new)
	local out = {}
	if type(old) == "table" then
		for k, v in old do
			out[k] = v
		end
	end
	if type(new) == "table" then
		for k, v in new do
			out[k] = v
		end
	end
	return out
end
Core.union = union

local function num(v, default: number, min: number?): number
	if type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then
		return default
	end
	if min and v < min then
		return min
	end
	return v
end

local function tbl(v)
	return if type(v) == "table" then v else {}
end

-- old keys -> new keys in Owned and the Loadout picks (also the skins picked per weapon)
function Core.migrate(data)
	for old, new in Core.RENAMED do
		local o = data.Owned
		if o[old] ~= nil then
			o[new] = o[new] or o[old]
			o[old] = nil
		end
		for k, v in o do
			if v == old then
				o[k] = new -- (a list-shaped Owned from an early save)
			end
		end
		for slot, k in data.Loadout do
			if k == old then
				data.Loadout[slot] = new
			end
		end
		local skins = data.Loadout.Skins
		if type(skins) == "table" and skins[old] ~= nil then
			skins[new] = skins[new] or skins[old]
			skins[old] = nil
		end
	end
	return data
end

-- a loaded record made safe to use: every field the right type (an old or damaged record can't break a join)
function Core.sanitize(raw, season: number)
	raw = tbl(raw)
	local data = {
		Money = num(raw.Money, 0, 0),
		Credits = num(raw.Credits, 0, 0),
		Level = math.floor(num(raw.Level, 1, 1)),
		Kills = num(raw.Kills, 0, 0),
		Codes = tbl(raw.Codes),
		Owned = tbl(raw.Owned),
		Loadout = tbl(raw.Loadout),
		Flags = tbl(raw.Flags),
		Skills = tbl(raw.Skills),
		BoostUntil = num(raw.BoostUntil, 0, 0),
		Crates = tbl(raw.Crates),
		SkillBonus = num(raw.SkillBonus, 0, 0),
		FreeDay = math.floor(num(raw.FreeDay, 0, 0)), -- the last period the shop's free reward was claimed (Config/Market Free)
		ReviveTokens = math.floor(num(raw.ReviveTokens, 0, 0)), -- paid revives saved for the next death (Services/Revive)
		Receipts = tbl(raw.Receipts),
		Version = num(raw.Version, 0, 0),
	}
	-- battle pass: a new season starts from zero
	local p = tbl(raw.Pass)
	if p.Season ~= season then
		p = { Season = season, XP = 0, Got = {} }
	end
	data.Pass = { Season = season, XP = num(p.XP, 0, 0), Got = tbl(p.Got) }
	-- daily challenges (Services/Daily): the day they were rolled, the 3 keys, progress, finished ones (XP given)
	local d = tbl(raw.Daily)
	local keys, prog, done = {}, {}, {}
	for _, k in ipairs(tbl(d.Keys)) do
		if type(k) == "string" and #keys < 3 then
			table.insert(keys, k)
		end
	end
	for k, v in tbl(d.P) do
		if type(k) == "string" and type(v) == "number" then
			prog[k] = num(v, 0, 0)
		end
	end
	for k, v in tbl(d.Done) do
		if type(k) == "string" and v == true then
			done[k] = true
		end
	end
	data.Daily = { Day = math.floor(num(d.Day, 0, 0)), Keys = keys, P = prog, Done = done }
	return Core.migrate(data)
end

-- UpdateAsync transform for a join: take the lock. Returns (record to write | nil to cancel, "ok" | "locked").
-- session = { Job, Id }; force = the wait is over, take it from a live holder too.
function Core.acquire(old, session, now: number, force: boolean?)
	local rec = if type(old) == "table" then table.clone(old) else { Money = 0, Level = 1, Kills = 0 }
	local s = rec.Session
	if type(s) == "table" and s.Id ~= session.Id and s.Job ~= session.Job and not force then
		if type(s.Time) == "number" and now - s.Time < Core.STALE then
			return nil, "locked"
		end
	end
	rec.Session = { Job = session.Job, Id = session.Id, Time = now }
	rec.Version = num(rec.Version, 0, 0) + 1
	rec.Schema = Core.SCHEMA
	return rec, "ok"
end

-- Config/Grants: add every key of the listed sets (catalogue = { [set name] = { keys } }) to owned. Returns how many
-- were new (0 = nothing to save); unknown set names are skipped.
function Core.applyGrants(owned, sets, catalogue): number
	local added = 0
	for _, name in if type(sets) == "table" then sets else {} do
		for _, k in catalogue[name] or {} do
			if owned[k] ~= true then
				owned[k] = true
				added += 1
			end
		end
	end
	return added
end

-- newest RECEIPTS_KEEP purchase ids of both copies
function Core.mergeReceipts(old, new)
	local all = union(old, new)
	local list = {}
	for id, t in all do
		table.insert(list, { id, if type(t) == "number" then t else 0 })
	end
	if #list <= Core.RECEIPTS_KEEP then
		return all
	end
	table.sort(list, function(a, b)
		return a[2] > b[2]
	end)
	local out = {}
	for i = 1, Core.RECEIPTS_KEEP do
		out[list[i][1]] = list[i][2]
	end
	return out
end

-- UpdateAsync transform for a save. snap = this server's copy, session = { Job, Id }, expected = the Version this
-- server last read / wrote. Returns (record | nil, "ok" | "lost", new Version). release = the leave save (frees the lock).
function Core.commit(old, snap, session, expected: number, now: number, release: boolean?)
	old = tbl(old)
	local s = old.Session
	if type(s) == "table" and s.Id ~= session.Id then
		return nil, "lost", expected -- another server took the record over: never overwrite its copy
	end
	if s == nil and type(old.Version) == "number" and old.Version ~= expected then
		return nil, "lost", expected -- someone saved this record after us (and let it go): ours is older
	end
	local out = table.clone(snap)
	out.Owned = union(old.Owned, snap.Owned)
	for k in Core.RENAMED do
		out.Owned[k] = nil
	end
	out.Codes = union(old.Codes, snap.Codes)
	out.Flags = union(old.Flags, snap.Flags)
	out.Receipts = Core.mergeReceipts(old.Receipts, snap.Receipts)
	out.Version = num(old.Version, expected, 0) + 1
	out.Schema = Core.SCHEMA
	out.Session = if release then nil else { Job = session.Job, Id = session.Id, Time = now }
	return out, "ok", out.Version
end

-- ── an in-memory DataStore with the real one's call shapes (Studio DevMockSave + Lune tests). Values go through a
-- deep copy (the real store serialises: nothing written can be changed afterwards by the caller's tables).
local function deep(v)
	if type(v) ~= "table" then
		return v
	end
	local out = {}
	for k, x in v do
		out[deep(k)] = deep(x)
	end
	return out
end

Core.copy = deep

local Mock = {}
Mock.__index = Mock

function Core.mockStore()
	return setmetatable({ data = {}, writes = 0 }, Mock)
end

function Mock:GetAsync(key)
	return deep(self.data[key])
end

function Mock:SetAsync(key, value)
	self.data[key] = deep(value)
	self.writes += 1
end

function Mock:UpdateAsync(key, fn)
	local new = fn(deep(self.data[key]), nil)
	if new == nil then
		return nil -- cancelled: nothing written
	end
	self.data[key] = deep(new)
	self.writes += 1
	return deep(new)
end

return Core
