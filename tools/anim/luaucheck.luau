-- lune run tools/anim/luaucheck.luau <file.luau> [...]: compile each file (syntax errors only, no Roblox needed).
-- Run it on every edited Luau file before a Studio sync (a comment that swallowed a ',' broke the whole client once).
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local bad = 0
for _, path in process.args do
	local ok, err = pcall(luau.compile, fs.readFile(path))
	print((ok and "ok   " or "FAIL ") .. path .. (ok and "" or ("\n  " .. tostring(err))))
	if not ok then
		bad += 1
	end
end
process.exit(bad)
