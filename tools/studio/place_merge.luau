-- Own test place without Rojo: a copy of a map place (e.g. Outbreak-lab/Lab.rbxl) with ALL its code swapped for your
-- worktree's (rojo build). Never touches the port-34872 serve or anyone's Studio.
--   rojo build default.project.json -o <tmp>/code.rbxl
--   lune run tools/studio/place_merge.luau <base.rbxl> <tmp>/code.rbxl <out.rbxl>
-- Then open <out.rbxl> in Studio (Start-Process RobloxStudioBeta.exe '"<out>"'). Re-run after every code change (close
-- the place first). Replaces ReplicatedFirst.Loader, ReplicatedStorage.Shared, ServerScriptService.Server,
-- StarterPlayerScripts.Client; everything else (map, baked Models, Lighting) stays the base place's.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")

local basePath, codePath, outPath = process.args[1], process.args[2], process.args[3]
assert(basePath and codePath and outPath, "usage: place_merge.luau <base.rbxl> <code.rbxl> <out.rbxl>")
local base = roblox.deserializePlace(fs.readFile(basePath))
local code = roblox.deserializePlace(fs.readFile(codePath))

local function swap(service: string, path: { string })
	local from, to = code:GetService(service), base:GetService(service)
	for i = 1, #path - 1 do
		from = from:FindFirstChild(path[i])
		to = to:FindFirstChild(path[i])
		assert(from and to, service .. "." .. table.concat(path, ".") .. " missing")
	end
	local name = path[#path]
	local new = from:FindFirstChild(name)
	assert(new, "code place has no " .. service .. "." .. table.concat(path, "."))
	local old = to:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	new.Parent = to
	print("swapped", service .. "." .. table.concat(path, "."))
end

swap("ReplicatedFirst", { "Loader" })
swap("ReplicatedStorage", { "Shared" })
swap("ServerScriptService", { "Server" })
swap("StarterPlayer", { "StarterPlayerScripts", "Client" })
fs.writeFile(outPath, roblox.serializePlace(base))
print("wrote", outPath)
