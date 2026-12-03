-- Which kind of server this is. Public servers = LOBBY (menu only). A reserved server = GAME: no menu,
-- the round starts once the squad from TeleportData is in (or after a timeout), game over sends everyone back.
-- Workspace attr ServerMode = "Lobby" / "Game" / "Studio" (Studio = lobby that plays in place).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Play = require(ReplicatedStorage.Shared.Config.Play)
local Launch = require(script.Parent.Launch)

local GameServer = {}
local expected = {} -- userIds from TeleportData
local started = false

local function loaded(player)
	return player.Parent ~= nil and player:GetAttribute("Loaded") == true
end

local function count()
	local inCount = 0
	for _, p in Players:GetPlayers() do
		if loaded(p) then
			inCount += 1
		end
	end
	workspace:SetAttribute("SquadIn", inCount)
	workspace:SetAttribute("SquadSize", math.max(#expected, inCount))
end

local function begin()
	if started then
		return
	end
	started = true
	local squad = {}
	for _, p in Players:GetPlayers() do -- (join order: the spawn formation's slot order)
		if loaded(p) then
			table.insert(squad, p)
		end
	end
	Launch.playAll(squad)
end

local function tryBegin()
	count()
	for _, id in expected do
		local p = Players:GetPlayerByUserId(id)
		if not p or not loaded(p) then
			return
		end
	end
	begin()
end

local function onJoin(player)
	local data = player:GetJoinData().TeleportData
	if #expected == 0 and type(data) == "table" and type(data.partyIds) == "table" then
		for _, id in data.partyIds do
			if type(id) == "number" then
				table.insert(expected, id)
			end
		end
		workspace:SetAttribute("Mode", data.mode)
		task.delay(Play.ArrivalTimeout, begin)
	end
	while player.Parent and not loaded(player) do
		player:GetAttributeChangedSignal("Loaded"):Wait()
	end
	if started then
		Launch.play(player) -- late arrival joins the running game
	else
		tryBegin()
	end
end

-- Game over (Match goes back to "Lobby"): the results screen's RETURN button sends you home
-- (Launch.toLobby); whoever is still here after a while goes anyway. Keep trying if it fails.
local function sendHome()
	task.wait(Play.ReturnFallback)
	while #Players:GetPlayers() > 0 and workspace:GetAttribute("GameState") == "Lobby" do
		Launch.toLobby(Players:GetPlayers())
		task.wait(15)
	end
end

function GameServer.start()
	local isGame = game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
	if RunService:IsStudio() then
		workspace:SetAttribute("ServerMode", "Studio")
		return
	end
	workspace:SetAttribute("ServerMode", if isGame then "Game" else "Lobby")
	if not isGame then
		return
	end
	Players.PlayerAdded:Connect(onJoin)
	for _, p in Players:GetPlayers() do
		task.spawn(onJoin, p)
	end
	Players.PlayerRemoving:Connect(function()
		task.defer(count)
	end)
	workspace:GetAttributeChangedSignal("GameState"):Connect(function()
		if started and workspace:GetAttribute("GameState") == "Lobby" then
			task.spawn(sendHome)
		end
	end)
end

return GameServer
