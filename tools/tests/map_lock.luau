-- lune run tools/tests/map_lock.luau
-- Map unlocks (src/shared/Config/Play): Blackwell opens at round 20 on Last Stop, admins have it, old Blackwell
-- progress (Patient Files, the vault cutscene, a Blackwell daily) counts as unlocked.
local process = require("@lune/process")
local Play = require("../../src/shared/Config/Play")

local failed = 0
local function check(name, got, want)
	local ok = got == want
	print(("%s %s -> %s"):format(ok and "PASS" or "FAIL", name, tostring(got)))
	if not ok then
		failed += 1
	end
end
local function set(list)
	return function(f)
		return table.find(list, f) ~= nil
	end
end

local ls, bw = Play.map("LastStop"), Play.map("Blackwell")
check("map LastStop", ls ~= nil, true)
check("map Blackwell", bw ~= nil, true)
check("map nil", Play.map(nil), nil)
check("map bogus", Play.map("Nope"), nil)
check("LastStop open", Play.unlocked(ls, set({})), true)
check("Blackwell locked fresh", Play.unlocked(bw, set({})), false)
check("Blackwell admin", Play.unlocked(bw, set({}), true), true)
check("Blackwell flag", Play.unlocked(bw, set({ "Unlock:Blackwell" })), true)
check("Blackwell seen-only flag", Play.unlocked(bw, set({ "UnlockSeen:Blackwell" })), false)
check("nil map", Play.unlocked(nil, set({}), true), false)
check("by LS 19", #Play.unlockedBy("LastStop", 19), 0)
check("by LS 20", Play.unlockedBy("LastStop", 20)[1], "Blackwell")
check("by LS 31 (endless)", Play.unlockedBy("LastStop", 31)[1], "Blackwell")
check("by BW 20", #Play.unlockedBy("Blackwell", 20), 0)
check("had nothing", Play.hadProgress(bw, { "AdminGrant", "Pass:Premium" }, { "LastStop" }), false)
check("had File:3", Play.hadProgress(bw, { "File:3" }, {}), true)
check("had Files (no colon match)", Play.hadProgress(bw, { "Filez" }, {}), false)
check("had SeenVaultCut", Play.hadProgress(bw, { "SeenVaultCut" }, {}), true)
check("had BW daily", Play.hadProgress(bw, {}, { "Blackwell" }), true)
check("LS never grandfathered", Play.hadProgress(ls, { "File:1" }, { "LastStop" }), false)
process.exit(failed)
