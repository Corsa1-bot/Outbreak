-- lune run tools/tests/lab_config.luau (from the repo root)
-- Map 3 (src/shared/Config/Lab): the per-round tables cover r1-25, clamps only ever snap more, the PA keys exist, the
-- boss drops cover every tier, the PA lines build. Prints the round table (containment / restraints / bpm / PA).
local process = require("@lune/process")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
-- (Config/Lab uses Color3: loaded with Lune's Roblox types in its environment)
local Lab = luau.load(fs.readFile("src/shared/Config/Lab.luau"), {
	debugName = "Config/Lab", environment = { Color3 = roblox.Color3 }, injectGlobals = true,
})()

local failed = 0
local function check(name, ok, info)
	print(("%s %s%s"):format(ok and "PASS" or "FAIL", name, info and (" -> " .. tostring(info)) or ""))
	if not ok then
		failed += 1
	end
end

check("containment covers 25 rounds", #Lab.Containment == 25, #Lab.Containment)
check("bpm covers 25 rounds", #Lab.Bpm == 25, #Lab.Bpm)
check("r25 containment 0", Lab.at(Lab.Containment, 25) == 0)
check("past the end = the last", Lab.at(Lab.Containment, 40) == 0)
check("r14 goes UP (full power)", Lab.Containment[14] > Lab.Containment[13])
local last = 0
local mono = true
for r = 1, 30 do
	local s = Lab.snapped(r)
	mono = mono and s >= last
	last = s
end
check("clamps only snap more", mono)
check("r18 none snapped", Lab.snapped(18) == 0)
check("r19 one snapped", Lab.snapped(19) == 1)
check("r25 all snapped", Lab.snapped(25) == Lab.ClampCount)
for r, key in Lab.RoundPA do
	check(("round %d PA %s exists"):format(r, key), Lab.PA[key] ~= nil)
end
for tier = 1, 4 do
	check(("tier %d gives something"):format(tier), Lab.Tiers[tier] ~= nil, Lab.Tiers[tier])
end
for kind, it in Lab.Items do
	check(("item %s named"):format(kind), type(it.Name) == "string" and typeof(it.Color) == "Color3")
end
local line = Lab.paLine(Lab.PA.Nominal)
check("PA line builds", line.VoiceEnd > 1 and line.Chunks[1][2] == Lab.PA.Nominal, line.VoiceEnd)

print("round  containment  restraints  bpm  PA")
for r = 1, 25 do
	print(("%5d  %10d%%  %8d/6  %3d  %s"):format(r, Lab.at(Lab.Containment, r), Lab.ClampCount - Lab.snapped(r), Lab.at(Lab.Bpm, r), Lab.RoundPA[r] or ""))
end
process.exit(failed)
