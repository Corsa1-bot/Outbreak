-- Leaving: END GAME ends your run in a match (Match.endEarly); QUIT kicks with a goodbye (Roblox can't close the client); RETURN TO LOBBY on the death
-- screen teleports a game server's player back to a public lobby (lobby/Studio servers: the client opens the menu).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Launch = require(script.Parent.Launch)
local Match = require(script.Parent.Match)
local Play = require(ReplicatedStorage.Shared.Config.Play)

local Session = {}
local returning = {}

function Session.start()
	Remotes.get("Quit").OnServerEvent:Connect(function(player)
		player:Kick("Thanks for playing Outbreak! Your progress is saved. See you next time.")
	end)
	-- END GAME (settings): the run ends for this player (Match.endEarly). Leaving a co-op game server: the results show,
	-- then the lobby like a game over (RETURN TO LOBBY sooner); solo, the game over sends everyone home as usual.
	Remotes.get("EndGame").OnServerEvent:Connect(function(player)
		local ok, others = Match.endEarly(player)
		if ok and others and workspace:GetAttribute("ServerMode") == "Game" then
			task.delay(Play.ReturnFallback + 8, function()
				if player.Parent and player:GetAttribute("RunEnded") and not returning[player] then
					Launch.toLobby({ player })
				end
			end)
		end
	end)
	Remotes.get("ReturnToLobby").OnServerEvent:Connect(function(player)
		if workspace:GetAttribute("ServerMode") ~= "Game" or returning[player] then
			return
		end
		returning[player] = true
		Launch.toLobby({ player })
		task.delay(10, function()
			returning[player] = nil
		end)
	end)
end

return Session
