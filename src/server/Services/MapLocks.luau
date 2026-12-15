-- Map unlocks (user 2026-12-14: "map2 is still accessable after round 20 even if they die"). The rule is per map in
-- Config/Play (Unlock = { Map, Round, Text, Had }): maps chain 1 -> 2 -> 3 through the same path.
--   Unlocking: the start of round Unlock.Round on Unlock.Map (workspace Round while GameState Playing, the map from
--     Level1 attr Map, none = LastStop) saves flag "Unlock:<Id>" for everyone in the match (Survivors.list, dead or alive
--     later), saves at once, and sends remote MapLock { kind = "Unlocked", map, name } (the in-match toast). The menu
--     shows a one-time UNLOCKED moment (UI/Play/Unlocked) until the client answers "Seen" (flag "UnlockSeen:<Id>").
--   Grandfather (on load): saved progress only that map gives (Unlock.Had flags: Blackwell's Patient Files "File:<n>",
--     the vault cutscene "SeenVaultCut") or today's progress on one of its dailies = unlocked, saved, no moment.
--   Admins (Admin.perksOn: Studio too, unless workspace DevAsPlayer) have every map.
--   Player attrs for the client: MapsLocked = "Blackwell,..." (locked map ids, "" = none), MapsNew = unseen unlocks.
--   The server is the authority: Party (Solo / Start) asks MapLocks.missing before Launch sends anyone; the map's own
--     place never checks (whoever a party brought in stays).
-- Studio hook: workspace attr DevUnlock = "<MapId>" (unlock it for every player, the fresh-unlock path incl. the
--   toast + menu moment) | "clear" (every player loses every map unlock + seen flag, in memory).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Play = require(ReplicatedStorage.Shared.Config.Play)
local Daily = require(ReplicatedStorage.Shared.Config.Daily)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local PlayerData = require(script.Parent.PlayerData)
local Admin = require(script.Parent.Admin)
local Survivors = require(script.Parent.Survivors)

local MapLocks = {}
local remote = Remotes.get("MapLock")

local function admin(player): boolean
	return Admin.perksOn(player)
end

function MapLocks.has(player, mapId: string): boolean
	return Play.unlocked(Play.map(mapId), function(f)
		return PlayerData.flag(player, f)
	end, admin(player))
end

-- the players of `players` who can't play mapId yet (empty = everyone can)
function MapLocks.missing(players: { Player }, mapId: string): { Player }
	local out = {}
	for _, p in players do
		if not MapLocks.has(p, mapId) then
			table.insert(out, p)
		end
	end
	return out
end

-- "REACH ROUND 20 ON LAST STOP"
function MapLocks.text(mapId: string): string
	local m = Play.map(mapId)
	return m and m.Unlock and m.Unlock.Text or "LOCKED"
end

local function publish(player)
	if not player:GetAttribute("Loaded") then
		return
	end
	local locked, fresh = {}, {}
	for _, m in Play.Maps do
		if m.Unlock and not m.Locked then
			if not MapLocks.has(player, m.Id) then
				table.insert(locked, m.Id)
			elseif PlayerData.flag(player, Play.unlockFlag(m.Id)) and not PlayerData.flag(player, Play.seenFlag(m.Id)) and not admin(player) then
				table.insert(fresh, m.Id)
			end
		end
	end
	player:SetAttribute("MapsLocked", table.concat(locked, ","))
	player:SetAttribute("MapsNew", table.concat(fresh, ","))
end
MapLocks.publish = publish

-- unlock mapId for player; fresh = a real unlock (toast + menu moment), else grandfathered (seen at once)
local function unlock(player, mapId: string, fresh: boolean)
	if PlayerData.flag(player, Play.unlockFlag(mapId)) then
		return false
	end
	PlayerData.setFlag(player, Play.unlockFlag(mapId))
	if not fresh then
		PlayerData.setFlag(player, Play.seenFlag(mapId))
	end
	task.spawn(PlayerData.save, player)
	publish(player)
	if fresh then
		local m = Play.map(mapId)
		remote:FireClient(player, { kind = "Unlocked", map = mapId, name = m and m.Name or mapId })
	end
	return true
end

local function grandfather(player)
	local names = PlayerData.flagNames(player)
	local rec = PlayerData.daily(player)
	local dailyMaps = {}
	if rec and rec.P then
		for k, v in rec.P do
			local c = Daily.ByKey[k]
			if c and c.Map and ((tonumber(v) or 0) > 0 or (rec.Done and rec.Done[k])) then
				table.insert(dailyMaps, c.Map)
			end
		end
	end
	for _, m in Play.Maps do
		if m.Unlock and not PlayerData.flag(player, Play.unlockFlag(m.Id)) and Play.hadProgress(m, names, dailyMaps) then
			unlock(player, m.Id, false)
			print(("[MapLocks] %s already has %s progress: unlocked (grandfathered)"):format(player.Name, m.Id))
		end
	end
	publish(player)
end

local function currentMap(): string
	local map = workspace:FindFirstChild("Map")
	local level = map and map:FindFirstChild("Level1")
	return level and level:GetAttribute("Map") or "LastStop" -- (Last Stop's level carries no Map attr)
end

local function onRound()
	local round = tonumber(workspace:GetAttribute("Round")) or 0
	if workspace:GetAttribute("GameState") ~= "Playing" or round < 1 then
		return
	end
	for _, id in Play.unlockedBy(currentMap(), round) do
		for _, p in Survivors.list() do
			if unlock(p, id, true) then
				print(("[MapLocks] %s reached round %d on %s: %s unlocked"):format(p.Name, round, currentMap(), id))
			end
		end
	end
end

local function devUnlock()
	local cmd = workspace:GetAttribute("DevUnlock")
	if type(cmd) ~= "string" or cmd == "" then
		return
	end
	workspace:SetAttribute("DevUnlock", nil)
	for _, p in Players:GetPlayers() do
		if cmd:lower() == "clear" then
			for _, m in Play.Maps do
				if m.Unlock and not m.Locked then
					PlayerData.clearFlag(p, Play.unlockFlag(m.Id))
					PlayerData.clearFlag(p, Play.seenFlag(m.Id))
				end
			end
			publish(p)
		elseif Play.map(cmd) then
			unlock(p, cmd, true)
		end
	end
	print("[MapLocks] DevUnlock " .. cmd)
end

local function watch(player)
	if player:GetAttribute("Loaded") then
		task.spawn(grandfather, player)
	else
		player:GetAttributeChangedSignal("Loaded"):Connect(function()
			if player:GetAttribute("Loaded") then
				grandfather(player)
			end
		end)
	end
end

function MapLocks.start()
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	workspace:GetAttributeChangedSignal("Round"):Connect(onRound)
	remote.OnServerEvent:Connect(function(player, action, mapId)
		if action == "Seen" and type(mapId) == "string" and Play.map(mapId) and PlayerData.flag(player, Play.unlockFlag(mapId)) then
			if not PlayerData.flag(player, Play.seenFlag(mapId)) then
				PlayerData.setFlag(player, Play.seenFlag(mapId))
				task.spawn(PlayerData.save, player)
			end
			publish(player)
		end
	end)
	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("DevUnlock"):Connect(devUnlock)
		workspace:GetAttributeChangedSignal("DevAsPlayer"):Connect(function()
			for _, p in Players:GetPlayers() do
				publish(p)
			end
		end)
		devUnlock()
	end
end

return MapLocks
