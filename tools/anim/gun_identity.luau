-- Lane B: proves a melee-only change leaves every gun byte-identical (lead 2026-11-28).
-- lune run tools/anim/gun_identity.luau [base ref, default origin/main]   (from the repo root)
-- 1. the gun pose / FX files are unchanged vs the base (Poses, GunFX, Muzzle, Reload, Aim, Recoil if present);
-- 2. in Viewmodel.luau every table line keyed by a gun name (a Weapons entry without Melee) is identical, and no
--    gun's line was added or removed.
local process = require("@lune/process")
local fs = require("@lune/fs")
local base = process.args[1] or "origin/main"

local function show(path)
	local r = process.exec("git", { "show", base .. ":" .. path })
	return r.ok and r.stdout or nil
end

local failed = 0
for _, f in { "Poses", "GunFX", "Muzzle", "Reload", "Aim", "Recoil" } do
	local path = "src/client/Combat/" .. f .. ".luau"
	local old = show(path)
	local now = fs.isFile(path) and fs.readFile(path) or nil
	if old ~= now then
		print("CHANGED " .. path)
		failed += 1
	end
end

-- gun names: top-level Weapons entries ("\tName = {") whose body has no "Melee = true", minus the knife-slot melees
-- (KnifeSlot: Karambit / Hawk; the plain Knife stays in, it must not change either) and the Levels table
local SKIP = { Karambit = true, Knuckler = true, Hawk = true, Levels = true, Knife = true } -- (the plain knife re-keyed by the user 2026-11-30)
local weapons = fs.readFile("src/shared/Config/Weapons.luau")
local guns = {}
for name, body in weapons:gmatch("\n\t(%w+) = (%b{})") do
	if not body:find("Melee = true", 1, true) and not SKIP[name] then
		table.insert(guns, name)
	end
end

local function keyed(src, name)
	local out = {}
	for line in (src .. "\n"):gmatch("([^\n]*)\n") do
		if line:match("^%s*" .. name .. " = ") or line:match("^%s*%[\"" .. name .. "\"%] = ") then
			table.insert(out, line)
		end
	end
	return table.concat(out, "\n")
end
local oldVM = show("src/client/Combat/Viewmodel.luau") or ""
local newVM = fs.readFile("src/client/Combat/Viewmodel.luau")
for _, g in guns do
	if keyed(oldVM, g) ~= keyed(newVM, g) then
		print("CHANGED Viewmodel entry for gun " .. g)
		failed += 1
	end
end
print(string.format("%d guns checked (%s); %s", #guns, table.concat(guns, ", "), failed == 0 and "IDENTICAL" or failed .. " differences"))
process.exit(failed == 0 and 0 or 1)
