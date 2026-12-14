-- Sends players from the lobby into a game: a fresh reserved server of this place (or the map's own place).
-- Studio can't teleport, so there the round starts right here instead (old PLAY behaviour).
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Play = require(ReplicatedStorage.Shared.Config.Play)
local Match = require(script.Parent.Match)

local Launch = {}
local attempts = {} -- player -> retries used after TeleportInitFailed

local event = Remotes.get("PartyEvent")

local function tellAll(players, data)
	for _, p in players do
		if p.Parent then
			event:FireClient(p, data)
		end
	end
end

local function mapById(id)
	for _, map in Play.Maps do
		if map.Id == id and not map.Locked then
			return map
		end
	end
	return nil
end

function Launch.mapOk(id): boolean
	return mapById(id) ~= nil
end

local function teleport(placeId, players, options)
	for i = 1, Play.TeleportRetries do
		local ok, err = pcall(TeleportService.TeleportAsync, TeleportService, placeId, players, options)
		if ok then
			return true
		end
		warn("[Launch] teleport failed:", err)
		task.wait(i)
	end
	return false
end

-- Start the round in this server and close the menu (Studio, and game servers once the squad is in).
function Launch.play(player)
	if Match.join(player) then
		event:FireClient(player, { kind = "Go" })
	end
end

-- A squad starting together: the spawn formation is sized for all of them (back to back, triangle, grid).
function Launch.playAll(players)
	Match.expect(#players)
	for _, p in players do
		Launch.play(p)
	end
end

function Launch.send(players, mode, mapId): boolean
	if RunService:IsStudio() then
		Launch.playAll(players)
		return true
	end
	local map = mapById(mapId)
	local ids = {}
	for _, p in players do
		table.insert(ids, p.UserId)
		attempts[p] = 0
	end
	local options = Instance.new("TeleportOptions")
	options.ReservedServerId = HttpService:GenerateGUID(false)
	options:SetTeleportData({ mode = mode, map = map.Id, partyIds = ids })
	tellAll(players, { kind = "Teleporting", text = "LOADING " .. map.Name, map = map.Id }) -- map: the teleport screen's card
	if teleport(map.MapPlaceId or game.PlaceId, players, options) then
		return true
	end
	tellAll(players, { kind = "TeleportFailed", text = "COULDN'T START THE GAME, TRY AGAIN" })
	return false
end

-- Party code from another lobby, or following a friend: go to that exact lobby server.
function Launch.toServer(player, placeId, jobId, data, text)
	if RunService:IsStudio() then
		event:FireClient(player, { kind = "Error", text = "CAN'T SWITCH SERVERS IN STUDIO" })
		return
	end
	local options = Instance.new("TeleportOptions")
	options.ServerInstanceId = jobId
	if data then
		options:SetTeleportData(data)
	end
	attempts[player] = Play.TeleportRetries -- joining a lobby isn't retried: the server may be gone
	event:FireClient(player, { kind = "Teleporting", text = text })
	if not teleport(placeId, { player }, options) then
		event:FireClient(player, { kind = "TeleportFailed", text = "COULDN'T REACH THAT SERVER" })
	end
end

-- Back to a public lobby server (game over in a game server).
function Launch.toLobby(players)
	for _, p in players do
		attempts[p] = 0
	end
	tellAll(players, { kind = "Teleporting", text = "RETURNING TO LOBBY" })
	return teleport(game.PlaceId, players, nil)
end

-- Teleports can fail after they start; retry the same destination a few times (Roblox SafeTeleport pattern).
local function onInitFailed(player, result, message, placeId, options)
	local used = attempts[player] or Play.TeleportRetries
	local retry = result == Enum.TeleportResult.Flooded or result == Enum.TeleportResult.Failure
	warn(("[Launch] %s teleport failed: %s %s"):format(player.Name, result.Name, message))
	if retry and used < Play.TeleportRetries then
		attempts[player] = used + 1
		task.wait(if result == Enum.TeleportResult.Flooded then 15 else 1 + used)
		if player.Parent then
			teleport(placeId, { player }, options)
		end
		return
	end
	local text = if result == Enum.TeleportResult.GameFull then "THAT SERVER IS FULL" else "TELEPORT FAILED, TRY AGAIN"
	event:FireClient(player, { kind = "TeleportFailed", text = text })
end

function Launch.start()
	TeleportService.TeleportInitFailed:Connect(onInitFailed)
	game:GetService("Players").PlayerRemoving:Connect(function(p)
		attempts[p] = nil
	end)
end

return Launch
