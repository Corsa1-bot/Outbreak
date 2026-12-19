-- Map 3 (The Lab) sign gate, Edit mode, read-only (map3 published review: "too many signs", "so in the way", "the signs
-- look too ai"). Every part under Level1.Structure carrying a SurfaceGui with text is a sign. Kinds:
--   name  = DoorName / LevelPlate / StaffOnly / PowerPlate / BrakePlate / CarPlate (a door's, a landing's, a device's own
--           label: not counted; DoorScreen = a story door panel's live status screen, self-lit like any LCD), board = the boards' own parts (PlanBoard, Menu, Cork, Sheet, Header, Slip, Note),
--   way   = WaySign, other = anything else with words.
-- Gates: way + other <= 3 per zone; no sign off a wall (a ray back from its text face finds a surface within 1.5: else
-- HANGING); no sign with a self-lit look (SurfaceGui LightInfluence < .5) except the plan boards; Oswald / the boards'
-- fonts only. Prints "SIGNS Z<n> way a other b", "HANGING ...", "LIT ...", and "LAB_SIGNS CLEAN|FAIL n".
local level = workspace.Map.Level1
local NAME = { DoorName = true, LevelPlate = true, StaffOnly = true, PowerPlate = true, BrakePlate = true, CarPlate = true, DoorScreen = true }
local SCREEN = { DoorScreen = true } -- (a device's live screen: self-lit is right)
local BOARD = { PlanBoard = true, Menu = true, Cork = true, Sheet = true, Header = true, Slip = true, Note = true }
local NORMAL = {
	[Enum.NormalId.Front] = Vector3.new(0, 0, -1), [Enum.NormalId.Back] = Vector3.new(0, 0, 1), [Enum.NormalId.Left] = Vector3.new(-1, 0, 0),
	[Enum.NormalId.Right] = Vector3.new(1, 0, 0), [Enum.NormalId.Top] = Vector3.new(0, 1, 0), [Enum.NormalId.Bottom] = Vector3.new(0, -1, 0),
}
local forced = {}
for _, d in level:GetDescendants() do
	if d:IsA("BasePart") and not d.CanQuery and d.Transparency < 0.95 then
		d.CanQuery = true
		table.insert(forced, d)
	end
end
local per: { [string]: { way: number, other: number, list: { string } } } = {}
local fails, out = 0, {}
for _, g in level.Structure:GetDescendants() do
	if not (g:IsA("SurfaceGui") and g.Parent and g.Parent:IsA("BasePart")) then
		continue
	end
	local words = ""
	for _, t in g:GetDescendants() do
		if t:IsA("TextLabel") and t.Text ~= "" then
			words ..= t.Text .. " "
		end
	end
	if words == "" then
		continue
	end
	local p = g.Parent :: BasePart
	local kind = if NAME[p.Name] then "name" elseif BOARD[p.Name] then "board" elseif p.Name == "WaySign" then "way" else "other"
	local zm = p:FindFirstAncestorWhichIsA("Model")
	local zone = "?"
	local a = p
	while a and a ~= level do
		if a.Name:match("^Z%d+$") then
			zone = a.Name
			break
		end
		a = a.Parent :: any
	end
	local _ = zm
	per[zone] = per[zone] or { way = 0, other = 0, list = {} }
	if kind == "way" or kind == "other" then
		per[zone][kind] += 1
		table.insert(per[zone].list, ("%s '%s'"):format(p.Name, words:sub(1, 30)))
	end
	-- on a wall: a ray from just in front of the text face back through the part
	local n = p.CFrame:VectorToWorldSpace(NORMAL[g.Face])
	if kind ~= "board" and math.abs(n.Y) < 0.5 then
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { p }
		local hit = workspace:Raycast(p.Position + n * 0.2, -n * (1.5 + p.Size.Z), params)
		if not hit then
			fails += 1
			table.insert(out, ("HANGING %s '%s' %s (%s)"):format(p.Name, words:sub(1, 24), tostring(p.Position), zone))
		end
	end
	if g.LightInfluence < 0.5 and p.Name ~= "PlanBoard" and not SCREEN[p.Name] then
		fails += 1
		table.insert(out, ("LIT %s '%s' %s (self-lit: LightInfluence %.2f)"):format(p.Name, words:sub(1, 24), tostring(p.Position), g.LightInfluence))
	end
end
for _, d in forced do
	d.CanQuery = false
end
local zs = {}
for z in per do
	table.insert(zs, z)
end
table.sort(zs)
for _, z in zs do
	local c = per[z]
	local bad = c.way + c.other > 3
	if bad then
		fails += 1
	end
	table.insert(out, ("SIGNS %s way %d other %d%s%s"):format(z, c.way, c.other, if bad then "  OVER 3" else "", if #c.list > 0 then "  [" .. table.concat(c.list, "; ") .. "]" else ""))
end
table.insert(out, ("LAB_SIGNS %s %d"):format(if fails == 0 then "CLEAN" else "FAIL", fails))
local text = table.concat(out, "\n")
print(text)
_G.LAB_SIGNS = fails
return text
