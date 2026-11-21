-- Leaving: QUIT kicks with a goodbye (Roblox can't close the client), saves run on PlayerRemoving.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Session = {}

function Session.start()
	Remotes.get("Quit").OnServerEvent:Connect(function(player)
		player:Kick("Thanks for playing Outbreak! Your progress is saved. See you next time.")
	end)
end

return Session
