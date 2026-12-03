-- "+20" pop-ups for points: plank repairs (RepairPoints) and kills (HitConfirm). Drawn by FX/DamageNumbers' HUD
-- fly-off pool in its "points" style (user 2026-12-03: "slightly larger than the damage text size, thicker outline and
-- in gold"): gold, a step above the headshot number, thicker outline, ~0.9 s, starting above the damage numbers.
-- (They were AlwaysOnTop BillboardGuis, which rendered nothing in Studio Play.)
local Net = require(script.Parent.Parent.Net)
local Settings = require(script.Parent.Parent.Settings)
local DamageNumbers = require(script.Parent.DamageNumbers)

local function show(pos, points)
	if typeof(pos) ~= "Vector3" or type(points) ~= "number" or points <= 0 then
		return
	end
	DamageNumbers.fly(pos, "+" .. points, DamageNumbers.STYLE.points)
end

Net.on("RepairPoints", function(info)
	if type(info) == "table" and Settings.get("Popups") then
		show(info.pos, info.points)
	end
end)

Net.on("HitConfirm", function(info)
	if type(info) == "table" and info.kind ~= "hit" and Settings.get("Popups") then
		show(info.pos, info.points)
	end
end)

return show
