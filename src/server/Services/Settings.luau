-- Per-player settings (Config/Settings): loaded on request, cleaned, saved when the player leaves.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Config = require(ReplicatedStorage.Shared.Config.Settings)

-- (an unpublished place file, e.g. a Map 3 test build, has no DataStore: defaults, never saved, instead of an error
-- that stops every service after this one in Main)
local storeOk, store = pcall(DataStoreService.GetDataStore, DataStoreService, "Settings_v1")
if not storeOk then
	warn("[Settings] no DataStore here: defaults only, nothing saved")
	store = nil
end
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

local STUDIO = game:GetService("RunService"):IsStudio()
local noSave = {} -- player -> true: the stored settings couldn't be read, so never overwrite them with defaults
local saving = 0

local function load(player)
	if not store then
		noSave[player] = true
		cache[player] = cleanAll(nil)
		return cache[player]
	end
	local ok, data
	for i = 1, (if STUDIO then 1 else 3) do
		ok, data = pcall(store.GetAsync, store, "u" .. player.UserId)
		if ok then
			break
		end
		task.wait(i)
	end
	noSave[player] = not ok or nil
	cache[player] = cleanAll(ok and data or nil)
	return cache[player]
end

-- UpdateAsync (the whole table: settings are only ever changed by their one player), retried
local function save(player)
	if not (dirty[player] and cache[player]) or noSave[player] then
		return
	end
	dirty[player] = nil
	local data = cache[player]
	saving += 1
	for i = 1, 3 do
		local ok, err = pcall(store.UpdateAsync, store, "u" .. player.UserId, function()
			return data
		end)
		if ok then
			break
		end
		warn("[Settings] save failed for", player.Name, err)
		if STUDIO then
			break
		end
		task.wait(i)
	end
	saving -= 1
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
		if not dirty[player] then
			-- saved ~10 s after the first change too (a lobby -> game teleport then finds it), not only on leave
			task.delay(10, function()
				if player.Parent then
					save(player)
				end
			end)
		end
		dirty[player] = true
	end)
	Players.PlayerRemoving:Connect(function(player)
		save(player)
		cache[player], dirty[player], lastSave[player], noSave[player] = nil, nil, nil, nil
	end)
	game:BindToClose(function()
		for _, p in Players:GetPlayers() do
			task.spawn(save, p)
		end
		local t0 = os.clock()
		task.wait(0.2)
		while saving > 0 and os.clock() - t0 < 25 do
			task.wait(0.2)
		end
	end)
end

return Settings
