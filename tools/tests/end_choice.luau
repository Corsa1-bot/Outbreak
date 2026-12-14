-- lune run tools/tests/end_choice.luau
-- The global escape / endless vote rule (src/shared/Config/EndChoice): most votes wins, a tie (0-0 too) = ESCAPE.
local process = require("@lune/process")
local EndChoice = require("../../src/shared/Config/EndChoice")

local failed = 0
for _, c in {
	{ 0, 0, "escape" }, { 1, 0, "escape" }, { 0, 1, "endless" }, { 1, 1, "escape" }, { 2, 1, "escape" },
	{ 1, 2, "endless" }, { 2, 2, "escape" }, { 0, 4, "endless" }, { 3, 1, "escape" },
} do
	local got = EndChoice.result(c[1], c[2])
	local ok = got == c[3]
	print(("%s escape %d endless %d -> %s"):format(ok and "PASS" or "FAIL", c[1], c[2], got))
	if not ok then
		failed += 1
	end
end
assert(EndChoice.VoteTime == 20 and EndChoice.EndlessXPMult > 1, "numbers")
process.exit(failed)
