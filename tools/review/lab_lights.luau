-- Map 3 (The Lab) light-fixture support gate, Edit mode, read-only (map3 fix 3, user: "above vault cell light floating":
-- a caged pendant hung in mid-air over the pit, nothing up to the high ceiling). Every hung fixture must be held:
--   * a caged lamp (LabPolish Fixtures CagePlate): its plate's top touches the structure over it, or its own drop rod /
--     cable (HangRod / HangCable) starts there and that hanger's top touches the structure (within GAP)
--   * a wall flood (FloodPlate): its back touches a wall within GAP
--   * a deck lamp (LabFinish DeckLamp Housing / Bracket): its top touches the deck over it within GAP
-- Rays hit the shell (LabShell: walls, roofs, decks). Prints "LIGHT <kind> (x, y, z) gap" and
-- "LAB_LIGHTS CLEAN|FAIL n (fixtures)".
local GAP = 0.2
local S = workspace.Map.Level1.Structure
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { S:FindFirstChild("LabShell") or S }
local fails, n, out = 0, 0, {}
local hangers = {}
for _, d in S:GetDescendants() do
	if d:IsA("BasePart") and (d.Name == "HangRod" or d.Name == "HangCable") then
		table.insert(hangers, d)
	end
end
local function fail(kind: string, p: Vector3, gap: number)
	fails += 1
	table.insert(out, ("LIGHT %s (%.1f, %.1f, %.1f) gap %.2f"):format(kind, p.X, p.Y, p.Z, math.min(gap, 999)))
end
local i = 0
for _, d in S:GetDescendants() do
	if not d:IsA("BasePart") then
		continue
	end
	i += 1
	if i % 2000 == 0 then
		task.wait()
	end
	if d.Name == "CagePlate" then
		n += 1
		local top = d.Position + Vector3.new(0, d.Size.Y / 2, 0)
		local r = workspace:Raycast(top - Vector3.new(0, 0.01, 0), Vector3.new(0, 80, 0), rp)
		local gap = if r then r.Distance - 0.01 else math.huge
		if gap > GAP then
			-- its hanger: a rod / cable standing on the plate whose top meets that structure
			local held = false
			for _, h in hangers do
				local hx = Vector3.new(h.Position.X - top.X, 0, h.Position.Z - top.Z).Magnitude
				local len = h.Size.X -- (rods run along their X)
				local y0, y1 = h.Position.Y - len / 2, h.Position.Y + len / 2
				if hx < 0.1 and math.abs(y0 - top.Y) <= GAP and r and math.abs(y1 - r.Position.Y) <= GAP then
					held = true
					break
				end
			end
			if not held then
				fail("cage", top, gap)
			end
		end
	elseif d.Name == "FloodPlate" then
		n += 1
		local back = d.CFrame.LookVector -- (the plate's -Z faces the wall: cf looks INTO the room)
		local o = d.Position - back * (d.Size.Z / 2 - 0.01)
		local r = workspace:Raycast(o, -back * 10, rp)
		local gap = if r then r.Distance - 0.01 else math.huge
		if gap > GAP then
			fail("flood", o, gap)
		end
	elseif d.Name == "Housing" and d.Parent and d.Parent.Name == "DeckLamp" then
		n += 1
		local top = d.Position + Vector3.new(0, d.Size.Y / 2, 0)
		local r = workspace:Raycast(top - Vector3.new(0, 0.01, 0), Vector3.new(0, 10, 0), rp)
		local gap = if r then r.Distance - 0.01 else math.huge
		if gap > GAP then
			fail("decklamp", top, gap)
		end
	end
end
table.insert(out, ("LAB_LIGHTS %s %d (%d fixtures)"):format(if fails == 0 then "CLEAN" else "FAIL", fails, n))
return table.concat(out, "\n")
