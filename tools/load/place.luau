-- Own test place = a map place file + this checkout's code (skill dawn-load-test).
-- lune run tools/load/place.luau <map.rbxl> <rojo-built.rbxl> <out.rbxl>
-- Takes the map file (workspace, Lighting, ReplicatedStorage.Models ...) and swaps in the code roots from the rojo build:
-- ReplicatedFirst.Loader, ReplicatedStorage.Shared, ServerScriptService.Server, StarterPlayerScripts.Client.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local mapPath, codePath, outPath = process.args[1], process.args[2], process.args[3]
assert(mapPath and codePath and outPath, "usage: place.luau <map.rbxl> <code.rbxl> <out.rbxl>")
local map = roblox.deserializePlace(fs.readFile(mapPath))
local code = roblox.deserializePlace(fs.readFile(codePath))

local function swap(service: string, path: { string })
	local src = code:GetService(service)
	local dst = map:GetService(service)
	for i = 1, #path - 1 do
		src = src:FindFirstChild(path[i])
		local d = dst:FindFirstChild(path[i])
		if not d then
			d = roblox.Instance.new(src.ClassName)
			d.Name = path[i]
			d.Parent = dst
		end
		dst = d
	end
	local name = path[#path]
	local old = dst:FindFirstChild(name)
	while old do
		old:Destroy()
		old = dst:FindFirstChild(name)
	end
	local new = src:FindFirstChild(name)
	assert(new, service .. "." .. name .. " missing in the code place")
	new.Parent = dst
	print(("swapped %s.%s"):format(service, table.concat(path, ".")))
end

swap("ReplicatedFirst", { "Loader" })
swap("ReplicatedStorage", { "Shared" })
swap("ServerScriptService", { "Server" })
swap("StarterPlayer", { "StarterPlayerScripts", "Client" })
fs.writeFile(outPath, roblox.serializePlace(map))
print("wrote " .. outPath)
