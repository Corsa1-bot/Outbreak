-- lune run tools/anim/melee_lune.luau : samples src/client/Combat/MeleeMoves.luau exactly as the game does (the Studio-only
-- DevKeys block cut off) and prints grip pos / angles / left shift per move at u = 0, 0.25, contact, 0.75, 1 (JSON).
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local roblox = require("@lune/roblox")
local src = fs.readFile("src/client/Combat/MeleeMoves.luau")
src = src:gsub("%-%- Studio tuning: LocalPlayer attr DevKeys.-\nreturn MeleeMoves", "return MeleeMoves")
local env = setmetatable({ Vector3 = roblox.Vector3, CFrame = roblox.CFrame, math = math }, { __index = _G })
local MM = luau.load(src, { debugName = "MeleeMoves", environment = env })()
local hits = { KnifeSwing1 = 0.34, KnifeSwing2 = 0.333, AxeOverhead = 0.47, AxeCleave = 0.36 / 0.85, AxeJab = 0.14 / 0.5, HawkChop = 0.22 / 0.62, HawkHook = 0.21 / 0.7,
	KarambitSlash = 0.13 / 0.42, KarambitHook = 0.19 / 0.48, KarambitStab = 0.15 / 0.45, KarambitInspect = 0.5, KatanaDiag = 0.2 / 0.55, KatanaFlat = 0.25 / 0.62, KatanaThrust = 0.14 / 0.45 }
local out = {}
for name, hit in hits do
	local rows = {}
	for _, u in { 0, 0.25, hit, 0.75, 1 } do
		local p, r, tw, l, wf, wy = MM.sample(MM[name], u)
		table.insert(rows, { u = u, p = { p.X, p.Y, p.Z }, r = { r.X, r.Y, r.Z }, l = { l.X, l.Y, l.Z }, wf = wf or 0 })
	end
	out[name] = rows
end
print(serde.encode("json", out))
