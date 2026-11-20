-- Remotes live in ReplicatedStorage.Remotes (made by the server, see vault/contract.md).
-- Calls wait for the remote, so the client works before the server side lands.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = {}

local function remote(name)
	return ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(name)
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
