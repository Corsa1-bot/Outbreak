-- Per-player settings (Config/Settings): loaded on request, cleaned, saved when the player leaves.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Config = require(ReplicatedStorage.Shared.Config.Settings)

local store = DataStoreService:GetDataStore("Settings_v1")
local rows = {}
for _, row in Config.Rows do
	if row.id then
		rows[row.id] = row
	end
end

local Settings = {}
local cache = {} -- player -> clean table (nil = not loaded yet)
local dirty = {}
local lastSave = {}

local function clean(id, value)
	local row = rows[id]
	if not row or type(value) ~= type(row.default) then
		return nil
	end
	if row.kind == "slider" then
		if value ~= value then
			return nil
		end
		return math.clamp(value, row.min, row.max)
	elseif row.kind == "choice" then
		return table.find(row.options, value) and value or nil
	elseif row.kind == "color" then
		return #value == 6 and value:match("^%x+$") and value:upper() or nil
	elseif row.kind == "key" then
		local ok = #value < 32 and pcall(function()
			return Enum.KeyCode[value]
		end)
		return ok and value or nil
	end
	return value
end

local function cleanAll(data)
	local out = {}
	if type(data) == "table" then
		for id in rows do
			local v = clean(id, data[id])
			if v ~= nil then
				out[id] = v
			end
		end
	end
	return out
end

local function load(player)
	local ok, data = pcall(store.GetAsync, store, "u" .. player.UserId)
	cache[player] = cleanAll(ok and data or nil)
	return cache[player]
end

local function save(player)
	if dirty[player] and cache[player] then
		dirty[player] = nil
		pcall(store.SetAsync, store, "u" .. player.UserId, cache[player])
	end
end

function Settings.start()
	Remotes.get("Settings").OnServerEvent:Connect(function(player)
		Remotes.get("Settings"):FireClient(player, cache[player] or load(player))
	end)
	Remotes.get("SaveSettings").OnServerEvent:Connect(function(player, data)
		if not cache[player] or os.clock() - (lastSave[player] or 0) < 0.5 then
			return
		end
		lastSave[player] = os.clock()
		cache[player] = cleanAll(data)
		dirty[player] = true
	end)
	Players.PlayerRemoving:Connect(function(player)
		save(player)
		cache[player], dirty[player], lastSave[player] = nil, nil, nil
	end)
	game:BindToClose(function()
		for _, p in Players:GetPlayers() do
			task.spawn(save, p)
		end
	end)
end

return Settings
