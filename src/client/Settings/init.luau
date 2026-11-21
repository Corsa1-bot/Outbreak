-- The local player's settings: defaults from Config.Settings, loaded from and saved to the server.
-- Settings.watch(id, fn) calls fn(value) now and on every change.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config.Settings)
local Net = require(script.Parent.Net)

local SAVE_DELAY = 1.5

local Settings = { rows = {} }

local values = {}
local watchers = {}
local anyWatchers = {}
local saveToken = 0

for _, row in Config.Rows do
	if row.id then
		values[row.id] = row.default
		Settings.rows[row.id] = row
	end
end

local function changed(id)
	for _, fn in watchers[id] or {} do
		task.spawn(fn, values[id])
	end
	for _, fn in anyWatchers do
		task.spawn(fn, id)
	end
end

local function save()
	saveToken += 1
	local token = saveToken
	task.delay(SAVE_DELAY, function()
		if token == saveToken then
			Net.fire("SaveSettings", values)
		end
	end)
end

function Settings.get(id)
	return values[id]
end

function Settings.set(id, value)
	if values[id] == nil or values[id] == value or type(value) ~= type(values[id]) then
		return
	end
	values[id] = value
	changed(id)
	save()
end

function Settings.default(id)
	return Settings.rows[id].default
end

function Settings.watch(id, fn)
	watchers[id] = watchers[id] or {}
	table.insert(watchers[id], fn)
	task.spawn(fn, values[id])
end

-- fn(id) on any change
function Settings.onAny(fn)
	table.insert(anyWatchers, fn)
end

function Settings.key(id): Enum.KeyCode
	local ok, key = pcall(function()
		return Enum.KeyCode[values[id]]
	end)
	return ok and key or Enum.KeyCode[Settings.default(id)]
end

-- Hit/kill colour that stays readable for the chosen colourblind mode.
local ALERT = {
	OFF = Color3.fromRGB(198, 36, 32),
	DEUTERANOPIA = Color3.fromRGB(60, 150, 255),
	PROTANOPIA = Color3.fromRGB(60, 150, 255),
	TRITANOPIA = Color3.fromRGB(255, 60, 150),
}
function Settings.alertColor(): Color3
	return ALERT[values.Colorblind] or ALERT.OFF
end

Net.on("Settings", function(saved)
	if type(saved) ~= "table" then
		return
	end
	for id, value in saved do
		if values[id] ~= nil and type(value) == type(values[id]) and values[id] ~= value then
			values[id] = value
			changed(id)
		end
	end
end)
Net.fire("Settings")

return Settings
