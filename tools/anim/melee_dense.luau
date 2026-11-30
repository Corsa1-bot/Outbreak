-- lune run tools/anim/melee_dense.luau [step] : every melee move sampled exactly as the game (MeleeMoves.sample) at
-- u = 0..1 in `step` (default 0.005); JSON { Move = { {u, p{3}, r{3}, tw, l{3}}, ... } } for tools/anim/melee_gate.py
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local step = tonumber(process.args[1]) or 0.005
local src = fs.readFile("src/client/Combat/MeleeMoves.luau")
src = src:gsub("%-%- Studio tuning: LocalPlayer attr DevKeys.-\nreturn MeleeMoves", "return MeleeMoves")
local env = setmetatable({ Vector3 = roblox.Vector3, CFrame = roblox.CFrame, math = math }, { __index = _G })
local MM = luau.load(src, { debugName = "MeleeMoves", environment = env })()
local out = {}
for _, name in { "KnifeSwing1", "KnifeSwing2", "AxeOverhead", "AxeCleave", "AxeJab", "HawkChop", "HawkHook", "KarambitSlash", "KarambitHook", "KarambitStab", "KarambitInspect", "KatanaDiag", "KatanaFlat", "KatanaThrust" } do
	local rows, n = {}, math.floor(1 / step + 0.5)
	for i = 0, n do
		local u = i / n
		local p, r, tw, l, wf, wy = MM.sample(MM[name], u)
		table.insert(rows, { u, { p.X, p.Y, p.Z }, { r.X, r.Y, r.Z }, tw or 0, { l.X, l.Y, l.Z }, wf or 0, wy or 0 })
	end
	out[name] = rows
end
print(serde.encode("json", out))
