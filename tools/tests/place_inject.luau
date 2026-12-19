-- lune run tools/tests/place_inject.luau <place.rbxl> <worktree>: replace every Rojo-mapped script Source in a SAVED place with the
-- worktree's (dawn-zombie-type 6). Only scripts already in the place: a NEW module needs a fresh rojo build of the place.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local place, root = process.args[1], process.args[2]
local game = roblox.deserializePlace(fs.readFile(place))
local n = 0
local function walk(inst, dir)
	for _, c in inst:GetChildren() do
		if c:IsA("LuaSourceContainer") then
			local base = dir .. "/" .. c.Name
			local cands = { base .. ".luau", base .. ".server.luau", base .. ".client.luau", base .. "/init.luau", base .. "/init.server.luau", base .. "/init.client.luau" }
			for _, f in cands do
				if fs.isFile(f) then
					local src = fs.readFile(f)
					if c.Source ~= src then
						c.Source = src
						n += 1
					end
					break
				end
			end
		end
		if fs.isDir(dir .. "/" .. c.Name) then
			walk(c, dir .. "/" .. c.Name)
		end
	end
end
walk(game:GetService("ServerScriptService").Server, root .. "/src/server")
walk(game:GetService("StarterPlayer").StarterPlayerScripts.Client, root .. "/src/client")
walk(game:GetService("ReplicatedStorage").Shared, root .. "/src/shared")
fs.writeFile(place, roblox.serializePlace(game))
print("updated " .. n)
