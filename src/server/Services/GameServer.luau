-- Which kind of server this is. Public servers = LOBBY (menu only). A reserved server = GAME: no menu,
-- the round starts once the squad from TeleportData is in (or after a timeout), game over sends everyone back.
-- Workspace attr ServerMode = "Lobby" / "Game" / "Studio" (Studio = lobby that plays in place).
-- A player counts as in once their data is loaded (attr Loaded) AND their join loader has fetched the map round the
-- spawn (remote ClientReady -> attr ClientReady; ReplicatedFirst.Loader), or Play.ClientReadyCap s after the data, so
-- the round never starts on an invisible map. Workspace attr LoadFocus = the spawn the loader streams + preloads round.
local Remotes = require(game:GetService("ReplicatedStorage").Shared.Remotes)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Play = require(ReplicatedStorage.Shared.Config.Play)
local Launch = require(script.Parent.Launch)

local GameServer = {}
local expected = {} -- userIds from TeleportData
local started = false

local function loaded(player)
	return player.Parent ~= nil and player:GetAttribute("Loaded") == true and player:GetAttribute("ClientReady") == true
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
	while player.Parent and not player:GetAttribute("Loaded") do
		player:GetAttributeChangedSignal("Loaded"):Wait()
	end
	-- then the client's loader (map round the spawn fetched), capped: a client that never says it still gets in. No
	-- loader in the place (Rojo not yet serving src/first) = nobody will say it: don't wait
	if not game:GetService("ReplicatedFirst"):FindFirstChild("Loader") then
		player:SetAttribute("ClientReady", true)
	end
	local t0 = os.clock()
	while player.Parent and not player:GetAttribute("ClientReady") and os.clock() - t0 < Play.ClientReadyCap do
		task.wait(0.25)
	end
	if player.Parent and not player:GetAttribute("ClientReady") then
		warn(("[GameServer] %s: no ClientReady after %d s, letting them in"):format(player.Name, Play.ClientReadyCap))
		player:SetAttribute("ClientReady", true)
	end
	if not loaded(player) then
		return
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
	local level = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Level1")
	local spawnPart = level and level:FindFirstChild("PlayerSpawn")
	if spawnPart and spawnPart:IsA("BasePart") then
		workspace:SetAttribute("LoadFocus", spawnPart.Position)
	end
	Remotes.get("ClientReady").OnServerEvent:Connect(function(player)
		player:SetAttribute("ClientReady", true)
	end)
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
