-- Leaving: QUIT kicks with a goodbye (Roblox can't close the client); RETURN TO LOBBY on the death
-- screen teleports a game server's player back to a public lobby (lobby/Studio servers: the client opens the menu).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Launch = require(script.Parent.Launch)

local Session = {}
local returning = {}

function Session.start()
	Remotes.get("Quit").OnServerEvent:Connect(function(player)
		player:Kick("Thanks for playing Outbreak! Your progress is saved. See you next time.")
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
