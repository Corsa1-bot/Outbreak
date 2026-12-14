-- lune run tools/tests/save_core.luau
-- Save record rules (src/server/Services/ProfileCore) against the in-memory store: session lock between two servers,
-- save -> leave -> load round trips for every kind of data, merges, migration, receipts, version check.
local process = require("@lune/process")
local Core = require("../../src/server/Services/ProfileCore")

local SEASON = 1
local failed, passed = 0, 0
local function check(name, cond, detail)
	if cond then
		passed += 1
		print("PASS " .. name)
	else
		failed += 1
		print("FAIL " .. name .. (detail and ("  (" .. tostring(detail) .. ")") or ""))
	end
end

-- a "server": the same calls PlayerData makes (UpdateAsync + Core transforms)
local function server(store, job)
	local S = { job = job }
	function S.open(key, now, force)
		local session = { Job = job, Id = job .. "-" .. tostring(now) }
		local status, rec
		store:UpdateAsync(key, function(old)
			rec, status = Core.acquire(old, session, now, force)
			return rec
		end)
		if status ~= "ok" then
			return nil, status
		end
		local data = Core.sanitize(rec, SEASON)
		S.session = { Job = job, Id = session.Id, Version = data.Version }
		return data, status
	end
	function S.save(data, now, release)
		local status, version
		store:UpdateAsync("u1", function(old)
			local out
			out, status, version = Core.commit(old, data, S.session, S.session.Version, now, release)
			return out
		end)
		if status == "ok" then
			S.session.Version = version
		end
		return status
	end
	return S
end

local function snap(d)
	return {
		Money = d.Money, Credits = d.Credits, Level = d.Level, Kills = d.Kills, Codes = d.Codes, Owned = d.Owned,
		Loadout = d.Loadout, Flags = d.Flags, Skills = d.Skills, Pass = d.Pass, BoostUntil = d.BoostUntil,
		Crates = d.Crates, SkillBonus = d.SkillBonus, ReviveTokens = d.ReviveTokens, Receipts = d.Receipts,
	}
end

-- 1. a new player, then one session's worth of every kind of data, saved on leave, loaded by another server
do
	local store = Core.mockStore()
	local A, B = server(store, "A"), server(store, "B")
	local d = A.open("u1", 1000)
	check("new player loads with defaults", d and d.Money == 0 and d.Level == 1 and d.Credits == 0)
	check("new record holds A's lock", store.data.u1.Session.Job == "A")
	-- a purchase: a bundle for Credits (Market), a Customise item for Money (Shop), a crate in the stash
	d.Credits = 2000 - 1500
	d.Owned["Skin:SpiderWeb"], d.Owned["Glove:Crimson"] = true, true
	d.Money = 9000 - 5000
	d.Owned.Karambit = true
	d.Loadout.Knife = "Karambit"
	d.Loadout.Skins = { Pistol = "SpiderWeb" }
	d.Crates.Field = 2
	-- an admin give (Services/Admin gift): a skin, Credits, skill points
	d.Owned["Skin:Gold"] = true
	d.Credits += 1000
	d.SkillBonus = 3
	-- a battle pass reward (tier 2 free = Credits:50, tier 4 free = Glove:Blackout)
	d.Pass.XP = 420
	d.Pass.Got.F2, d.Pass.Got.F4 = true, true
	d.Credits += 50
	d.Owned["Glove:Blackout"] = true
	-- a level-up + a learned skill + a code + a Robux receipt
	d.Level, d.Kills = 3, 7
	d.Skills.LightFeet = true
	d.Codes.DAWN = true
	d.Flags.XPPass = true
	d.BoostUntil = 5000
	d.Receipts["purchase-1"] = 1000
	d.ReviveTokens = 1 -- a revive receipt that landed after the respawn (Services/Revive)
	check("autosave writes", A.save(snap(d), 1060) == "ok")
	-- B tries to open while A still has the player (a teleport before A's leave save): locked
	local _, st = B.open("u1", 1070)
	check("second server can't open a held record", st == "locked", st)
	check("leave save writes + frees the lock", A.save(snap(d), 1080, true) == "ok" and store.data.u1.Session == nil)
	local e = B.open("u1", 1081)
	check("other server opens it after the release", e ~= nil)
	check("purchase survived (Credits, bundle skin + glove)", e.Credits == 1550 and e.Owned["Skin:SpiderWeb"] and e.Owned["Glove:Crimson"], e.Credits)
	check("purchase survived (Money item, crate stash)", e.Money == 4000 and e.Owned.Karambit and e.Crates.Field == 2)
	check("loadout picks survived", e.Loadout.Knife == "Karambit" and e.Loadout.Skins.Pistol == "SpiderWeb")
	check("admin give survived (skin + skill points)", e.Owned["Skin:Gold"] and e.SkillBonus == 3)
	check("pass reward survived (XP, Got, glove)", e.Pass.XP == 420 and e.Pass.Got.F2 and e.Pass.Got.F4 and e.Owned["Glove:Blackout"])
	check("level-up survived", e.Level == 3 and e.Kills == 7)
	check("skill survived", e.Skills.LightFeet == true)
	check("code, flag, boost, receipt survived", e.Codes.DAWN and e.Flags.XPPass and e.BoostUntil == 5000 and e.Receipts["purchase-1"] == 1000)
	check("revive token survived", e.ReviveTokens == 1, e.ReviveTokens)
	-- writes: A open, A autosave, A leave, B open (B's refused open wrote nothing)
	check("version counts every write (a refused open writes nothing)", e.Version == 4 and store.writes == 4, e.Version)
	-- A (lock gone) must never write again
	check("old server can't save after another took it", A.save(snap(d), 1090) == "lost")
	-- B's lock: A can't take it over while it is fresh, can when it is stale, or when forced after the wait
	check("fresh lock blocks", select(2, A.open("u1", 1100)) == "locked")
	check("forced take-over after the wait", A.open("u1", 1100, true) ~= nil and store.data.u1.Session.Job == "A")
	check("B is locked out after the take-over", B.save(snap(e), 1110) == "lost")
	check("stale lock (dead server) is taken", B.open("u1", 1100 + Core.STALE + 1) ~= nil and store.data.u1.Session.Job == "B")
end

-- 2. merges: unlocks / codes / flags only grow; Money etc. are this server's copy
do
	local store = Core.mockStore()
	store.data.u1 = { Money = 10, Level = 2, Kills = 0, Owned = { A = true }, Codes = { X = true }, Flags = { F = true } }
	local A = server(store, "A")
	local d = A.open("u1", 1)
	d.Owned = { B = true }
	d.Codes = {}
	d.Money = 3
	A.save(snap(d), 2, true)
	local r = store.data.u1
	check("unlocks merged, never dropped", r.Owned.A and r.Owned.B)
	check("codes / flags kept", r.Codes.X and r.Flags.F)
	check("money is the server's copy", r.Money == 3)
end

-- 3. old saves: no Session / Version, the Knuckler key, damaged fields, a past season
do
	local store = Core.mockStore()
	store.data.u1 = { Money = 0 / 0, Level = "7", Kills = -4, Owned = { Knuckler = true }, Loadout = { Knife = "Knuckler", Skins = { Knuckler = "Gold" } },
		Pass = { Season = 0, XP = 900, Got = { F1 = true } } }
	local A = server(store, "A")
	local d = A.open("u1", 1)
	check("damaged numbers -> defaults", d.Money == 0 and d.Level == 1 and d.Kills == 0)
	check("Knuckler -> Karambit (owned, pick, skin pick)", d.Owned.Karambit and not d.Owned.Knuckler and d.Loadout.Knife == "Karambit" and d.Loadout.Skins.Karambit == "Gold")
	check("past season pass resets", d.Pass.XP == 0 and next(d.Pass.Got) == nil and d.Pass.Season == SEASON)
	A.save(snap(d), 2)
	check("saved record has no Knuckler key (merge drops it)", store.data.u1.Owned.Knuckler == nil and store.data.u1.Owned.Karambit)
	-- an old-code server (no Session / Version fields) wrote in between: still saves
	store.data.u1.Session, store.data.u1.Version = nil, nil
	check("save after an old-code write", A.save(snap(d), 3) == "ok")
	-- someone (new code) saved after us and released: our older copy must not land
	store.data.u1.Session, store.data.u1.Version = nil, 99
	check("version check stops an older copy", A.save(snap(d), 4) == "lost")
end

-- 4. receipts keep the newest 100 ids; the store hands out copies
do
	local old, new = {}, {}
	for i = 1, 80 do
		old["o" .. i] = i
		new["n" .. i] = 1000 + i
	end
	local m = Core.mergeReceipts(old, new)
	local n, oldest = 0, math.huge
	for _, t in m do
		n += 1
		oldest = math.min(oldest, t)
	end
	check("receipts trimmed to the newest " .. Core.RECEIPTS_KEEP, n == Core.RECEIPTS_KEEP and oldest == 61, n .. " " .. oldest)
	local store = Core.mockStore()
	store:SetAsync("k", { a = { b = 1 } })
	local got = store:GetAsync("k")
	got.a.b = 2
	check("store values are copies", store:GetAsync("k").a.b == 1)
end

-- 5. Config/Grants: a listed player gets whole sets written into Owned and saved; idempotent; new items on next join;
-- still owned after the entry is gone
do
	local Grants = require("../../src/shared/Config/Grants")
	local sets = Grants[10589337931]
	check("10589337931 is listed for skins, bundles, gloves", sets and table.find(sets, "AllSkins") and table.find(sets, "AllBundles") and table.find(sets, "AllGloves"))
	local cat = { AllSkins = { "Skin:A", "Skin:B" }, AllBundles = { "Skin:B", "Glove:X" }, AllGloves = { "Glove:X", "Glove:Y" } }
	local store = Core.mockStore()
	local A = server(store, "A")
	local d = A.open("u1", 1)
	local n = Core.applyGrants(d.Owned, sets, cat)
	check("first join grants every item once (no dupes)", n == 4, n)
	A.save(snap(d), 2, true)
	local B = server(store, "B")
	local e = B.open("u1", 3)
	check("grants survive save -> load", e.Owned["Skin:A"] and e.Owned["Skin:B"] and e.Owned["Glove:X"] and e.Owned["Glove:Y"])
	check("next join adds nothing (idempotent)", Core.applyGrants(e.Owned, sets, cat) == 0)
	table.insert(cat.AllSkins, "Skin:New")
	check("a new catalogue skin is granted on the next join", Core.applyGrants(e.Owned, sets, cat) == 1 and e.Owned["Skin:New"])
	B.save(snap(e), 4, true)
	local f = server(store, "C").open("u1", 5)
	check("still owned with the entry removed (no grants applied)", f.Owned["Skin:New"] and f.Owned["Glove:Y"])
end

print(("%d passed, %d failed"):format(passed, failed))
process.exit(failed)
