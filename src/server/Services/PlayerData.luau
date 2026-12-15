-- Saved progression, one DataStore record per player (PlayerData_v1 "u<userId>"; its rules: Services/ProfileCore):
-- Money, Credits, Level, Kills (+ KillsGoal attr), redeemed Codes, Owned unlocks (Config/Shop keys, "Skin:K",
-- "Glove:K"), Loadout picks (Gun/Knife/Ability/Gloves/Skins), Flags (passes, AdminGrant), Skills, battle Pass, BoostUntil,
-- Crates, SkillBonus and the Robux Receipts already granted.
-- (user 2026-12-01: "once bought its theirs"; 2026-12-03: "everything they unlock needs to save for the next time")
--   * Load: UpdateAsync takes the session lock (another server still saving you = wait for it; dead lock = take over),
--     retried with backoff; a failed load kicks (live) or runs NoSave (Studio).
--   * Save: UpdateAsync with a session-id + version check (a server that lost the lock never overwrites), unlocks /
--     codes / flags merged so they only grow; one write at a time per player (asks meanwhile coalesce); every 60 s,
--     on every buy / unlock / gift / level-up, on leave (frees the lock), and at shutdown (BindToClose waits).
--   * Robux: PlayerData.receipt grants once per PurchaseId and returns true only after the save that holds it.
--   * Config/Grants: listed players get whole catalogue sets added to Owned and saved on every join (permanent).
--   * Admins own every skin, glove, finisher and Customise item: worked out from the catalogues (setAdminAll), never
--     saved per item, so new items are included. What an admin GIVES someone is a normal saved unlock.
-- Studio: the real DataStore is off (NoSave). Workspace attr DevMockSave = true (set in Edit before Play) uses an
-- in-memory store instead, with hooks DevRejoin / DevLockTest / DevReceipt (see devHooks) for round-trip tests.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Levels = require(ReplicatedStorage.Shared.Config.Levels)
local Market = require(ReplicatedStorage.Shared.Config.Market)
local SkinConfig = require(ReplicatedStorage.Shared.Config.Skins)
local ShopConfig = require(ReplicatedStorage.Shared.Config.Shop)
local Grants = require(ReplicatedStorage.Shared.Config.Grants)
local Core = require(script.Parent.ProfileCore)

local STUDIO = RunService:IsStudio()
local MOCK = STUDIO and workspace:GetAttribute("DevMockSave") == true
local JOB = if game.JobId ~= "" then game.JobId else "studio-" .. HttpService:GenerateGUID(false)
local store = if MOCK then Core.mockStore() else DataStoreService:GetDataStore("PlayerData_v1")
local SIZE_WARN = 3000000 -- a record is capped at 4 MB; ours is a few KB

local PlayerData = {}
local codes = {} -- player -> { [code] = true }
local owned = {} -- player -> { [key] = true }
local loadout = {} -- player -> { Gun = key?, Knife = key?, ... }
local flags = {} -- player -> { [name] = true }
local skills = {} -- player -> { [node key] = true } (Services/Skills)
local pass = {} -- player -> { Season, Got } (battle pass; its XP lives in attr PassXP)
local daily = {} -- player -> { Day, Keys = { 3 keys }, P = { [key] = progress }, Done = { [key] = true } } (Services/Daily)
local crates = {} -- player -> { [crate key] = count } (bought / won crates waiting to be opened)
local receipts = {} -- player -> { [purchaseId] = unix } (Robux purchases already granted)
local sess = {} -- player -> { Job, Id, Version } (the lock this server holds)
local saveState = {} -- player -> { want, done, ok, running, release, released }
local adminAll = setmetatable({}, { __mode = "k" }) -- player -> true: owns every catalogue item (Services/Admin)
local leaving = {} -- userId -> true while this server's leave save for them runs
local left = setmetatable({}, { __mode = "k" }) -- player -> true once PlayerRemoving fired
local pending = 0

local function key(player)
	return "u" .. player.UserId
end

-- every ownable key in the catalogues (built once: new skins / gloves / finishers / items are in it automatically)
local ALL
local function allKeys()
	if not ALL then
		ALL = {}
		for _, s in SkinConfig.List do
			ALL["Skin:" .. s.Key] = true
		end
		for _, g in Market.Gloves do
			ALL["Glove:" .. g.Key] = true
		end
		for _, f in Market.Finishers do
			ALL["Finisher:" .. f.Key] = true
		end
		for _, list in { ShopConfig.Starters, ShopConfig.Abilities } do
			for _, it in list do
				ALL[it.Key] = true
			end
		end
	end
	return ALL
end

-- Config/Grants sets -> their keys in the current catalogues
local function grantCatalogue()
	local c = { AllSkins = {}, AllBundles = {}, AllGloves = {} }
	for _, s in SkinConfig.List do
		table.insert(c.AllSkins, "Skin:" .. s.Key)
	end
	for _, b in Market.Bundles do
		for _, item in b.Items do
			table.insert(c.AllBundles, item)
		end
	end
	for _, g in Market.Gloves do
		table.insert(c.AllGloves, "Glove:" .. g.Key)
	end
	return c
end

-- ── load: take the lock (waiting for a server that is still saving this player), retried with backoff
local function load(player, session)
	local t0 = os.clock()
	local fails, polls = 0, 0
	while true do
		local status, rec
		local ok, err = pcall(store.UpdateAsync, store, key(player), function(old)
			rec, status = Core.acquire(old, session, os.time(), os.clock() - t0 > Core.WAIT_MAX)
			return rec
		end)
		if ok and status == "ok" and rec then
			if os.clock() - t0 > 1 then
				print(("[PlayerData] %s loaded after waiting %.1f s for the session lock"):format(player.Name, os.clock() - t0))
			end
			return rec
		end
		if not player.Parent then
			return nil
		end
		if ok then
			polls += 1 -- locked by another server: it is saving them right now (teleport) or died
			task.wait(if polls <= 3 then 1 else 3)
		else
			fails += 1
			warn("[PlayerData] load failed for", player.Name, err)
			if STUDIO or fails >= 5 then
				return nil
			end
			task.wait(2 ^ fails)
		end
	end
end

-- a point-in-time copy (deep: a buy or receipt landing while the write is in flight can't mix into it half-done)
local function snapshot(player)
	return Core.copy({
		Money = player:GetAttribute("Money"),
		Credits = player:GetAttribute("Credits"),
		Level = player:GetAttribute("Level"),
		Kills = player:GetAttribute("Kills"),
		Codes = codes[player],
		Owned = owned[player],
		Loadout = loadout[player],
		Flags = flags[player],
		Skills = skills[player],
		-- the shop (Services/Market): battle pass progress + the XP boost's end (unix)
		Pass = pass[player] and { Season = pass[player].Season, XP = player:GetAttribute("PassXP") or 0, Got = pass[player].Got } or nil,
		BoostUntil = player:GetAttribute("XPBoostUntil"),
		Crates = crates[player],
		Daily = daily[player], -- today's daily challenges (Services/Daily)
		SkillBonus = player:GetAttribute("SkillBonus"), -- extra skill points an admin gave (Services/Admin gift)
		FreeDay = player:GetAttribute("FreeDay"), -- the shop's free reward: last period claimed (Services/Market)
		Receipts = receipts[player],
	})
end

-- one UpdateAsync save; false = not written (store down, or the lock is gone)
local function write(player, data, release: boolean): boolean
	local s = sess[player]
	if not s then
		return false
	end
	local size = #HttpService:JSONEncode(data)
	if size > SIZE_WARN then
		warn(("[PlayerData] %s's record is %d bytes (cap 4 MB)"):format(player.Name, size))
	end
	for i = 1, 4 do
		local status, version
		local ok, err = pcall(store.UpdateAsync, store, key(player), function(old)
			local out
			out, status, version = Core.commit(old, data, s, s.Version, os.time(), release)
			return out
		end)
		if ok and status == "ok" then
			s.Version = version
			return true
		end
		if ok and status == "lost" then
			warn("[PlayerData] another server took", player.Name, "'s record: this server stops saving them")
			saveState[player].released = true
			if player.Parent then
				player:Kick("Your data was opened on another server. Please rejoin.")
			end
			return false
		end
		warn("[PlayerData] save failed for", player.Name, err)
		if i < 4 then
			task.wait(1.5 * i)
		end
	end
	return false
end

local function canSave(player): boolean
	local st = saveState[player]
	return player:GetAttribute("Loaded") == true and not player:GetAttribute("NoSave") and owned[player] ~= nil
		and st ~= nil and not st.released
end

-- Save now (coalesced: asks during a running save are covered by one more write straight after it). Returns true
-- once a write that started after this call has succeeded. Safe to task.spawn from anywhere.
function PlayerData.save(player): boolean
	if not canSave(player) then
		return false
	end
	local st = saveState[player]
	st.want += 1
	local mine = st.want
	if st.running then
		while st.done < mine and st.running do
			task.wait(0.1)
		end
		return st.done >= mine and st.ok
	end
	st.running = true
	pending += 1
	while st.done < st.want and not st.released do
		local gen = st.want
		local release = st.release == true
		local ok = write(player, snapshot(player), release)
		st.done, st.ok = gen, ok
		if ok and release then
			st.released = true -- the lock is free: this server writes this player no more
		end
	end
	st.running = false
	pending -= 1
	return st.done >= mine and st.ok == true
end

-- the leave save: writes the latest copy and frees the lock
local function finalSave(player)
	local st = saveState[player]
	if not st or st.released then
		return
	end
	st.release = true
	PlayerData.save(player)
end

-- ── Robux receipts (Services/Receipts): grant(player) -> boolean runs once per purchaseId (kept in the record), then
-- the record is saved; true only when that save landed (Roblox retries a NotProcessedYet; a retry never grants twice).
function PlayerData.receipt(player, purchaseId: string, grant): boolean
	local rec = receipts[player]
	if not rec or not canSave(player) then
		return false
	end
	purchaseId = tostring(purchaseId)
	if not rec[purchaseId] then
		if not grant(player) then
			return false
		end
		rec[purchaseId] = os.time()
	end
	return PlayerData.save(player)
end

function PlayerData.hasReceipt(player, purchaseId: string): boolean
	return receipts[player] ~= nil and receipts[player][tostring(purchaseId)] ~= nil
end

-- XP multiplier: 2 with the 2x XP pass or while the 1-hour boost runs (Services/Market sets the attrs)
function PlayerData.xpMult(player): number
	return (player:GetAttribute("XPPass") or (player:GetAttribute("XPBoostUntil") or 0) > os.time()) and 2 or 1
end

-- battle pass XP (x the XP multiplier unless flat: daily challenges); Services/Market watches PassXP and hands out the
-- tier rewards
function PlayerData.addPassXP(player, amount: number, flat: boolean?)
	if pass[player] then
		player:SetAttribute("PassXP", (player:GetAttribute("PassXP") or 0) + amount * (if flat then 1 else PlayerData.xpMult(player)))
	end
end

-- the daily challenges record (a table you may write; nil until loaded)
function PlayerData.daily(player)
	return daily[player]
end

-- the battle pass record { Season, Got = { ["F3"] = true, ["P3"] = true } } (a table you may write)
function PlayerData.pass(player)
	return pass[player]
end

-- crates you own: count, add (n may be negative), and the attr the SHOP reads
function PlayerData.publishCrates(player)
	local list = {}
	for k, n in crates[player] or {} do
		if n > 0 then
			table.insert(list, k .. "=" .. n)
		end
	end
	table.sort(list)
	player:SetAttribute("Crates", table.concat(list, ","))
end

function PlayerData.crates(player, k: string): number
	return crates[player] and crates[player][k] or 0
end

function PlayerData.addCrates(player, k: string, n: number)
	if crates[player] then
		crates[player][k] = math.max(0, (crates[player][k] or 0) + n)
		PlayerData.publishCrates(player)
	end
end

-- level XP: n kills (x the XP multiplier); every level reached is saved straight away
function PlayerData.addKills(player, n: number)
	local kills, level = player:GetAttribute("Kills"), player:GetAttribute("Level")
	if type(kills) ~= "number" or type(level) ~= "number" then
		return -- not loaded yet
	end
	kills += n * PlayerData.xpMult(player)
	local was = level
	while kills >= Levels.killsGoal(level) do
		kills -= Levels.killsGoal(level)
		level += 1
		player:SetAttribute("Level", level)
		player:SetAttribute("KillsGoal", Levels.killsGoal(level))
	end
	player:SetAttribute("Kills", kills)
	if level > was then
		task.spawn(PlayerData.save, player)
	end
end

function PlayerData.addKill(player)
	PlayerData.addKills(player, 1)
	PlayerData.addPassXP(player, Market.Pass.XP.Kill)
end

function PlayerData.hasCode(player, code: string): boolean
	return codes[player] ~= nil and codes[player][code] == true
end

function PlayerData.addCode(player, code: string)
	if codes[player] then
		codes[player][code] = true
	end
end

-- owns an unlock: bought / won / given (saved), or an admin (every catalogue item, worked out, not saved)
function PlayerData.owns(player, k: string): boolean
	if owned[player] == nil then
		return false
	end
	return owned[player][k] == true or (adminAll[player] == true and allKeys()[k] == true)
end

-- saved unlocks only (an admin's computed ones left out)
function PlayerData.ownsSaved(player, k: string): boolean
	return owned[player] ~= nil and owned[player][k] == true
end

function PlayerData.grant(player, k: string)
	if owned[player] then
		owned[player][k] = true
	end
end

-- Services/Admin: an admin owns every catalogue item while on = true
function PlayerData.setAdminAll(player, on: boolean)
	adminAll[player] = on or nil
end

-- every catalogue key (Shop.publish lists finishers from it)
function PlayerData.allKeys()
	return allKeys()
end

-- the saved Customise picks (a table you may write: Gun/Knife keys)
function PlayerData.loadout(player)
	return loadout[player]
end

-- the learned skill-tree nodes (a table you may write)
function PlayerData.skills(player)
	return skills[player]
end

function PlayerData.flag(player, name: string): boolean
	return flags[player] ~= nil and flags[player][name] == true
end

function PlayerData.setFlag(player, name: string)
	if flags[player] then
		flags[player][name] = true
	end
end

-- every saved flag name the player holds (Services/MapLocks' grandfather check)
function PlayerData.flagNames(player): { string }
	local out = {}
	for name, on in flags[player] or {} do
		if on == true then
			table.insert(out, name)
		end
	end
	return out
end

-- Studio dev hooks only (MapLocks DevUnlock "clear"): a save merges flags as a union, so a stored flag comes back
function PlayerData.clearFlag(player, name: string)
	if flags[player] then
		flags[player][name] = nil
	end
end

function PlayerData.addMoney(player, amount: number)
	player:SetAttribute("Money", (player:GetAttribute("Money") or 0) + amount)
end

local function clearTables(player)
	codes[player], owned[player], loadout[player], flags[player] = nil, nil, nil, nil
	skills[player], pass[player], crates[player], receipts[player] = nil, nil, nil, nil
	daily[player] = nil
	sess[player], saveState[player] = nil, nil
end

local function onJoin(player)
	-- rejoined this same server while its leave save still runs: wait for it (it frees the lock)
	while leaving[player.UserId] do
		task.wait(0.1)
	end
	local session = { Job = JOB, Id = HttpService:GenerateGUID(false) }
	local raw = load(player, session)
	if not player.Parent or left[player] then
		-- left while loading: let the lock go again (nothing of theirs changed here)
		if raw then
			pcall(store.UpdateAsync, store, key(player), function(old)
				return (Core.commit(old, old or {}, session, raw.Version, os.time(), true))
			end)
		end
		return
	end
	if not raw then
		if not STUDIO then
			player:Kick("Couldn't load your data. Please rejoin.")
			return
		end
		raw = { Money = 0, Level = 1, Kills = 0 }
		player:SetAttribute("NoSave", true)
		warn("[PlayerData] Studio NoSave session for", player.Name, "(workspace DevMockSave = true for an in-memory store)")
	end
	local data = Core.sanitize(raw, Market.Pass.Season)
	sess[player] = { Job = session.Job, Id = session.Id, Version = data.Version }
	saveState[player] = { want = 0, done = 0, ok = true, running = false }
	player:SetAttribute("Money", data.Money)
	player:SetAttribute("Credits", data.Credits) -- premium currency (Robux; skins, crates, bundles)
	player:SetAttribute("Level", data.Level)
	player:SetAttribute("Kills", data.Kills)
	player:SetAttribute("KillsGoal", Levels.killsGoal(data.Level))
	codes[player] = data.Codes
	owned[player] = data.Owned
	loadout[player] = data.Loadout
	flags[player] = data.Flags
	skills[player] = data.Skills
	pass[player] = { Season = data.Pass.Season, Got = data.Pass.Got }
	player:SetAttribute("PassXP", data.Pass.XP)
	player:SetAttribute("XPBoostUntil", data.BoostUntil)
	player:SetAttribute("FreeDay", data.FreeDay)
	crates[player] = data.Crates
	daily[player] = data.Daily
	receipts[player] = data.Receipts
	PlayerData.publishCrates(player)
	player:SetAttribute("SkillBonus", if data.SkillBonus > 0 then data.SkillBonus else nil)
	-- permanent grants (Config/Grants): written into Owned and saved (Studio mock: DevGrantUser stands in for the id)
	local uid = if MOCK and workspace:GetAttribute("DevGrantUser") then workspace:GetAttribute("DevGrantUser") else player.UserId
	local sets = Grants[uid]
	local granted = if sets then Core.applyGrants(owned[player], sets, grantCatalogue()) else 0
	if sets then
		print(("[PlayerData] Grants for %s (%s): %d new item(s)"):format(player.Name, table.concat(sets, ", "), granted))
	end
	player:SetAttribute("Loaded", true)
	if granted > 0 then
		task.spawn(PlayerData.save, player)
	end
end

local function onLeave(player)
	left[player] = true
	leaving[player.UserId] = true
	pending += 1
	finalSave(player)
	clearTables(player)
	pending -= 1
	leaving[player.UserId] = nil
end

-- ── Studio round-trip hooks (DevMockSave only; the in-memory store, never the real one)
local function devHooks()
	local Receipts
	-- DevRejoin = userId: leave (final save, lock freed, every saved attr wiped) then join again from the store
	workspace:GetAttributeChangedSignal("DevRejoin"):Connect(function()
		local p = Players:GetPlayerByUserId(tonumber(workspace:GetAttribute("DevRejoin")) or 0)
		workspace:SetAttribute("DevRejoin", nil)
		if not p or not p:GetAttribute("Loaded") then
			return
		end
		onLeave(p)
		p:SetAttribute("Loaded", nil)
		for _, a in { "Money", "Credits", "Level", "Kills", "PassXP", "XPBoostUntil", "FreeDay" } do
			p:SetAttribute(a, 0)
		end
		p:SetAttribute("SkillBonus", nil)
		p:SetAttribute("Crates", "")
		task.wait(0.2)
		left[p] = nil
		onJoin(p)
		workspace:SetAttribute("DevRejoinDone", os.clock())
	end)
	-- DevLockTest = userId: a second "server" tries to open the record this one holds, and to save over it
	workspace:GetAttributeChangedSignal("DevLockTest"):Connect(function()
		local p = Players:GetPlayerByUserId(tonumber(workspace:GetAttribute("DevLockTest")) or 0)
		workspace:SetAttribute("DevLockTest", nil)
		if not p or not sess[p] then
			return
		end
		local other = { Job = "other-server", Id = "other-session" }
		local st1, st2
		store:UpdateAsync(key(p), function(old)
			local rec
			rec, st1 = Core.acquire(old, other, os.time(), false)
			return rec
		end)
		store:UpdateAsync(key(p), function(old)
			local out
			out, st2 = Core.commit(old, { Money = 1, Level = 1, Kills = 0 }, other, 0, os.time(), false)
			return out
		end)
		local stored = store:GetAsync(key(p))
		workspace:SetAttribute("DevLockResult", ("open=%s save=%s holder=%s money=%s"):format(
			tostring(st1), tostring(st2), stored and stored.Session and stored.Session.Job == JOB and "this" or "other",
			tostring(stored and stored.Money)))
	end)
	-- DevDump = userId: the stored record as JSON in workspace DevDumpResult (what a rejoin would load)
	workspace:GetAttributeChangedSignal("DevDump"):Connect(function()
		local id = tonumber(workspace:GetAttribute("DevDump")) or 0
		workspace:SetAttribute("DevDump", nil)
		workspace:SetAttribute("DevDumpResult", HttpService:JSONEncode(store:GetAsync("u" .. id) or {}))
	end)
	-- DevReceipt = "<userId>|<purchaseId>": a Robux receipt for 500 Credits through Services/Receipts (as Roblox
	-- calls it; sent twice with one id it must grant once)
	workspace:GetAttributeChangedSignal("DevReceipt"):Connect(function()
		local id, pid = string.match(tostring(workspace:GetAttribute("DevReceipt") or ""), "^(%d+)|(.+)$")
		workspace:SetAttribute("DevReceipt", nil)
		if not id then
			return
		end
		Receipts = Receipts or require(script.Parent.Receipts)
		local decision = Receipts.process({ PlayerId = tonumber(id), ProductId = Receipts.DEV_PRODUCT, PurchaseId = pid })
		workspace:SetAttribute("DevReceiptResult", decision.Name)
	end)
end

function PlayerData.start()
	Players.PlayerAdded:Connect(onJoin)
	for _, p in Players:GetPlayers() do
		task.spawn(onJoin, p)
	end
	Players.PlayerRemoving:Connect(onLeave)
	game:BindToClose(function()
		-- every player's leave save at once (each frees its lock); Roblox gives BindToClose 30 s in all
		for _, p in Players:GetPlayers() do
			task.spawn(finalSave, p)
		end
		local t0 = os.clock()
		task.wait(0.5)
		while pending > 0 and os.clock() - t0 < 27 do
			task.wait(0.2)
		end
	end)
	-- background autosave (also refreshes the lock's Time, so a live server's lock never looks dead)
	task.spawn(function()
		while true do
			task.wait(60)
			for _, p in Players:GetPlayers() do
				task.spawn(PlayerData.save, p)
			end
		end
	end)
	if MOCK then
		warn("[PlayerData] DevMockSave: saving to an in-memory store (Studio only)")
		devHooks()
	end
end

return PlayerData
