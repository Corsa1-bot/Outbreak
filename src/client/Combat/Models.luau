-- Real models from ReplicatedStorage.Models when Lane A has landed them, placeholders until then.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Placeholder = require(script.Parent.Placeholder)

local Models = {}

local function find(...)
	local node = ReplicatedStorage:FindFirstChild("Models")
	for _, name in { ... } do
		node = node and node:FindFirstChild(name)
	end
	return node
end

function Models.weapon(name)
	local real = find("Weapons", name)
	return real and real:Clone() or (Placeholder[name] or Placeholder.Long)(name)
end

function Models.arms()
	local real = find("Arms")
	return real and real:Clone() or Placeholder.Arms()
end

return Models
