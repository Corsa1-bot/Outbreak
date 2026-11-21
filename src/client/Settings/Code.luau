-- Crosshair share codes, e.g. "OB1;c;EAE6DC;h;1;0l;10;0o;0;1b;0". Short key per setting; toggles are 1/0.
local Settings = require(script.Parent)

local KEYS = {
	{ "c", "XColor" }, { "h", "XOutline" }, { "ha", "XOutlineAlpha" }, { "ht", "XOutlineThick" },
	{ "d", "XDot" }, { "da", "XDotAlpha" }, { "ds", "XDotSize" }, { "k", "XKnifeDot" },
	{ "0b", "XIn" }, { "0a", "XInAlpha" }, { "0l", "XInLength" }, { "0t", "XInThick" },
	{ "0o", "XInOffset" }, { "0m", "XInMove" }, { "0f", "XInFire" },
	{ "1b", "XOut" }, { "1a", "XOutAlpha" }, { "1l", "XOutLength" }, { "1t", "XOutThick" },
	{ "1o", "XOutOffset" }, { "1m", "XOutMove" }, { "1f", "XOutFire" },
}
local HEADER = "OB1"

local Code = {}

function Code.encode(): string
	local out = { HEADER }
	for _, pair in KEYS do
		local v = Settings.get(pair[2])
		if type(v) == "boolean" then
			v = v and "1" or "0"
		elseif type(v) == "number" then
			v = ("%g"):format(v)
		end
		table.insert(out, pair[1])
		table.insert(out, v)
	end
	return table.concat(out, ";")
end

-- Applies a code; returns true if it was valid. Unknown keys are skipped, missing ones keep their value.
function Code.apply(text: string): boolean
	local clean = (text or ""):gsub("%s", "")
	local parts = string.split(clean, ";")
	if parts[1] ~= HEADER then
		return false
	end
	local ids = {}
	for _, pair in KEYS do
		ids[pair[1]] = pair[2]
	end
	for i = 2, #parts - 1, 2 do
		local id, raw = ids[parts[i]], parts[i + 1]
		local row = id and Settings.rows[id]
		if row then
			if row.kind == "toggle" then
				Settings.set(id, raw == "1")
			elseif row.kind == "slider" and tonumber(raw) then
				Settings.set(id, math.clamp(tonumber(raw), row.min, row.max))
			elseif row.kind == "color" and #raw == 6 and raw:match("^%x+$") then
				Settings.set(id, raw:upper())
			end
		end
	end
	return true
end

return Code
