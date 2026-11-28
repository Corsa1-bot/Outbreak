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
		if type(v) == "table" and type(v[1]) == "number" then
			job.arg[k] = roblox.Vector3.new(v[1], v[2], v[3])
		end
	end
	if job.arg.hinge then -- break-action: Viewmodel's foreAt (the fore-end hold at a break) + the BREAK keys
		local a = job.arg
		local hingeG, angle, hand = a.hinge, a.breakAngle, a.hand
		a.foreAt = function(open)
			return (roblox.CFrame.new(hingeG) * roblox.CFrame.Angles(-angle * open, 0, 0) * roblox.CFrame.new(-hingeG)):PointToWorldSpace(hand)
		end
		a.boreBack = roblox.CFrame.Angles(-angle, 0, 0) * roblox.Vector3.new(0, 0, 1)
		local seats = {}
		for _, v in a.seats do
			table.insert(seats, roblox.Vector3.new(v[1], v[2], v[3]))
		end
		a.seat, a.seats, a.single = seats, nil, #seats == 1
		local keys = {}
		for k, v in Poses.BREAK do
			keys[k] = v
		end
		a.keys = keys
	end
	table.insert(out, sample(Poses, job))
end
print(serde.encode("json", out))
