-- Fire/listen without yielding the caller; Remotes.get waits until the server has made the remote.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = {}
local Remotes

local function remote(name)
	Remotes = Remotes or require(ReplicatedStorage.Shared.Remotes)
	return Remotes.get(name)
end

function Net.fire(name, ...)
	local args = table.pack(...)
	task.spawn(function()
		remote(name):FireServer(table.unpack(args, 1, args.n))
	end)
end

function Net.on(name, fn)
	task.spawn(function()
		remote(name).OnClientEvent:Connect(fn)
	end)
end

return Net
