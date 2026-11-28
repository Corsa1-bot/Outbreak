-- lune run tools/anim/sample_lune.luau <jobs.json>  (from the repo root) -> samples JSON on stdout
-- jobs.json = [{ gun, kind, empty, n, dur, arg = { seat = {x,y,z}, out = {x,y,z}, ... } }]: Vector3s as arrays.
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local process = require("@lune/process")

-- Poses.luau reads a few services at load (the Quarrel's Studio tuning): a stub is enough offline
local stubGame = {
	GetService = function(_, name)
		return name == "RunService" and { IsStudio = function() return false end } or { LocalPlayer = nil }
	end,
}
local env = { CFrame = roblox.CFrame, Vector3 = roblox.Vector3, game = stubGame }
local function load(path)
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end
local Poses = load("src/client/Combat/Poses.luau")
local sample = load("tools/anim/sample.luau")

local out = {}
for _, job in serde.decode("json", fs.readFile(process.args[1])) do
	for k, v in job.arg do
		if type(v) == "table" then
			job.arg[k] = roblox.Vector3.new(v[1], v[2], v[3])
		end
	end
	table.insert(out, sample(Poses, job))
end
print(serde.encode("json", out))
