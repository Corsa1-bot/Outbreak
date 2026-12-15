-- Lobby parties: create, join by code or invite, ready up, host starts. Launch sends the group off.
-- Codes are also kept in MemoryStore so a player in another lobby server can find the host's server.
local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Play = require(ReplicatedStorage.Shared.Config.Play)
local Launch = require(script.Parent.Launch)
local MapLocks = require(script.Parent.MapLocks)

local Party = {}
local parties = {} -- code -> party
local partyOf = {} -- player -> party
local lastInvite = {} -- inviter -> os.clock()
local rng = Random.new()
local codeMap = not RunService:IsStudio() and MemoryStoreService:GetHashMap("PartyCodes") or nil

local event = Remotes.get("PartyEvent")

local function tell(player, data)
	event:FireClient(player, data)
end

local function fail(player, text)
	tell(player, { kind = "Error", text = text })
end

local function snapshot(party)
	local members = {}
	for _, p in party.members do
		-- locked: the maps this member can't play yet (Services/MapLocks), so the host's map page shows who lacks one
		table.insert(members, { userId = p.UserId, name = p.DisplayName, ready = party.ready[p] == true, locked = p:GetAttribute("MapsLocked") or "" })
	end
	return {
		code = party.code,
		mode = party.mode,
		max = Play.Modes[party.mode].Max,
		hostId = party.host.UserId,
		status = party.status,
		members = members,
	}
end

local function sync(party)
	local data = { kind = "State", party = snapshot(party) }
	for _, p in party.members do
		tell(p, data)
	end
end

local function newCode()
	local chars = Play.CodeChars
	while true do
		local code = ""
		for _ = 1, Play.CodeLength do
			local i = rng:NextInteger(1, #chars)
			code ..= chars:sub(i, i)
		end
		if not parties[code] then
			return code
		end
	end
end

local function remember(code)
	if codeMap then
		task.spawn(pcall, codeMap.SetAsync, codeMap, code, { placeId = game.PlaceId, jobId = game.JobId }, Play.CodeLifetime)
	end
end

local function forget(code)
	if codeMap then
		task.spawn(pcall, codeMap.RemoveAsync, codeMap, code)
	end
end

local function leave(player)
	local party = partyOf[player]
	if not party then
		return
	end
	partyOf[player] = nil
	party.ready[player] = nil
	table.remove(party.members, table.find(party.members, player))
	if player.Parent then
		tell(player, { kind = "State", party = nil })
	end
	if #party.members == 0 then
		parties[party.code] = nil
		forget(party.code)
		return
	end
	if party.host == player then
		party.host = party.members[1]
		party.ready[party.host] = true
	end
	party.status = nil
	sync(party)
end

local function join(player, code)
	local party = parties[code]
	if not party then
		return false
	end
	if partyOf[player] == party then
		return true
	end
	if #party.members >= Play.Modes[party.mode].Max then
		fail(player, "THAT PARTY IS FULL")
	elseif party.status == "Launching" then
		fail(player, "THAT PARTY ALREADY STARTED")
	else
		leave(player)
		table.insert(party.members, player)
		partyOf[player] = party
		party.ready[player] = false
		sync(party)
	end
	return true
end

-- A code from another lobby server: hop over there and join on arrival (see arrived).
local function joinRemote(player, code)
	local ok, where = false, nil
	if codeMap then
		ok, where = pcall(codeMap.GetAsync, codeMap, code)
	end
	if not ok or type(where) ~= "table" or where.jobId == game.JobId then
		fail(player, "CODE NOT FOUND")
		return
	end
	Launch.toServer(player, where.placeId, where.jobId, { joinCode = code }, "JOINING PARTY")
end

local actions = {}

-- a map not everyone has unlocked is refused here, whatever the client showed (the server is the authority)
local function lockedFor(player, group, mapId): boolean
	local lacking = MapLocks.missing(group, mapId)
	if #lacking == 0 then
		return false
	end
	local map = Play.map(mapId)
	local what = (map and map.Name or mapId) .. " IS LOCKED"
	if #group == 1 and lacking[1] == player then
		fail(player, what .. ": " .. MapLocks.text(mapId))
	else
		local names = {}
		for _, p in lacking do
			table.insert(names, p.DisplayName:upper())
		end
		fail(player, ("%s FOR %s: %s"):format(what, table.concat(names, ", "), MapLocks.text(mapId)))
	end
	return true
end

function actions.Solo(player, mapId)
	if Launch.mapOk(mapId) and not partyOf[player] and not lockedFor(player, { player }, mapId) then
		Launch.send({ player }, "Solo", mapId)
	end
end

function actions.Create(player, mode)
	if not Play.Modes[mode] or mode == "Solo" then
		return
	end
	leave(player)
	local party = { code = newCode(), mode = mode, host = player, members = { player }, ready = { [player] = true } }
	parties[party.code] = party
	partyOf[player] = party
	remember(party.code)
	sync(party)
end

function actions.Join(player, code)
	if type(code) ~= "string" or #code > 20 then
		return
	end
	code = code:upper():gsub("[^%w]", "")
	if #code ~= Play.CodeLength then
		fail(player, "CODES ARE " .. Play.CodeLength .. " CHARACTERS")
	elseif not join(player, code) then
		joinRemote(player, code)
	end
end

function actions.Leave(player)
	leave(player)
end

function actions.Ready(player, on)
	local party = partyOf[player]
	if party and party.host ~= player and party.status ~= "Launching" then
		party.ready[player] = on == true
		sync(party)
	end
end

-- Host is on the map screen: members see "HOST IS PICKING A MAP".
function actions.Picking(player, on)
	local party = partyOf[player]
	if party and party.host == player and party.status ~= "Launching" then
		party.status = if on == true then "Picking" else nil
		sync(party)
	end
end

function actions.Start(player, mapId)
	local party = partyOf[player]
	if not party or party.host ~= player or party.status == "Launching" or not Launch.mapOk(mapId) then
		return
	end
	for _, p in party.members do
		if not party.ready[p] then
			fail(player, "EVERYONE HAS TO BE READY")
			return
		end
	end
	if lockedFor(player, party.members, mapId) then
		return
	end
	party.status = "Launching"
	sync(party)
	local group = table.clone(party.members)
	if Launch.send(group, party.mode, mapId) then
		for _, p in group do
			partyOf[p] = nil
		end
		parties[party.code] = nil
		forget(party.code)
	elseif parties[party.code] then
		party.status = nil
		sync(party)
	end
end

function actions.Kick(player, userId)
	local party = partyOf[player]
	local target = type(userId) == "number" and Players:GetPlayerByUserId(userId)
	if party and party.host == player and target and target ~= player and partyOf[target] == party then
		leave(target)
		fail(target, "YOU WERE REMOVED FROM THE PARTY")
	end
end

function actions.Invite(player, userId)
	local party = partyOf[player]
	local target = type(userId) == "number" and Players:GetPlayerByUserId(userId)
	if not party or not target or target == player or partyOf[target] == party then
		return
	end
	if os.clock() - (lastInvite[player] or 0) < 1 then
		return
	end
	lastInvite[player] = os.clock()
	tell(target, { kind = "Invite", code = party.code, mode = party.mode, from = player.DisplayName, fromId = player.UserId })
	tell(player, { kind = "Info", text = "INVITE SENT TO " .. target.DisplayName:upper() })
end

-- Friend list JOIN: hop into the friend's lobby server (servers of this place only).
function actions.Follow(player, jobId)
	if type(jobId) == "string" and jobId ~= game.JobId and #jobId <= 64 then
		Launch.toServer(player, game.PlaceId, jobId, nil, "JOINING FRIEND")
	end
end

local function onAction(player, action, arg)
	local fn = type(action) == "string" and actions[action]
	if fn and workspace:GetAttribute("ServerMode") ~= "Game" then
		fn(player, arg)
	end
end

-- Arrived in this lobby with a code typed in another server.
local function arrived(player)
	local data = player:GetJoinData().TeleportData
	if type(data) ~= "table" or type(data.joinCode) ~= "string" then
		return
	end
	while player.Parent and not player:GetAttribute("Loaded") do
		task.wait(0.5)
	end
	if player.Parent and not join(player, data.joinCode) then
		fail(player, "THAT PARTY IS GONE")
	end
end

local function watchLocks(player)
	player:GetAttributeChangedSignal("MapsLocked"):Connect(function()
		local party = partyOf[player]
		if party then
			sync(party)
		end
	end)
end

function Party.start()
	Remotes.get("Party").OnServerEvent:Connect(onAction)
	Players.PlayerAdded:Connect(arrived)
	Players.PlayerAdded:Connect(watchLocks)
	for _, p in Players:GetPlayers() do
		watchLocks(p)
	end
	Players.PlayerRemoving:Connect(function(player)
		leave(player)
		lastInvite[player] = nil
	end)
end

return Party
