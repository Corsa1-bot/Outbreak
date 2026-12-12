-- The user's own Studio edits to Blackwell (2026-12-12, Team Create v119-v130), recovered from the place version
-- history and re-applied after every build so a rebuild never wipes them again (it did twice: v131 and v134).
-- Props are matched by name + nearest pivot to where they stood (old kit); moves are a world delta from the prop's
-- C0 chunk old -> new (position + YXZ degrees), applied on top of the current build's pose.
-- New hand edits: add a line here (tools/map/user_edits_diff.py turns two place versions into these rows).
local M = {}

M.delete = {
	{ "Armchair_s8", Vector3.new(-57.07, 17.88, 44.69) },
	{ "CardCatalogue", Vector3.new(-49.0, 2.2, 65.0) },
	{ "GasLamp", Vector3.new(80.99, 5.75, -54.57) },
	{ "GasLamp", Vector3.new(95.01, 5.75, -73.54) },
	{ "IronBench_s0", Vector3.new(78.86, 2.27, -57.91) },
	{ "IronBench_s1", Vector3.new(97.1, 1.87, -70.07) },
	{ "WoodChair_s14", Vector3.new(98.06, 1.86, -16.0) },
	{ "WoodChair_s3", Vector3.new(-45.99, 1.89, -22.0) },
}

M.move = {
	{ "BentChair_s7", Vector3.new(-45.22, 3.53, 25.99), {-44.631, 1.781, 26.000, -0.00, -90.00, 0.00}, {-44.613, 1.781, 32.529, 0.00, -24.00, 0.00} },
	{ "Desk_s7", Vector3.new(-41.50, 3.20, 24.39), {-42.400, 1.475, 26.000, -0.00, 90.00, 0.00}, {-42.400, 1.475, 21.700, -0.00, -90.00, 0.00} },
	{ "UprightPiano", Vector3.new(79.00, 5.28, 30.70), {79.000, 4.150, 30.895, -0.00, 0.00, 0.00}, {88.400, 4.150, 30.895, -0.00, 0.00, 0.00} },
	{ "WoodChair_s33", Vector3.new(79.00, 4.32, 28.57), {79.000, 4.318, 28.574, -0.00, 180.00, 0.00}, {83.081, 4.318, 27.363, -0.00, -126.00, 0.00} },
}

-- single chunks the user moved inside a prop (Alt+click): { prop, chunk, prop pivot near, chunk old, chunk new, size scale? }
M.chunks = {
	{ "CardTable_s4", "CardTable_s4_C6", Vector3.new(100.24, 2.7, -15.7), {100.000, 2.525, -16.000, 0, 0, 0}, {100.196, 2.369, -21.139, 0, 0, 0} },
	{ "Colonnade30", "Colonnade30_C4", Vector3.new(45.8, 5.07, -66.0), {42.250, 12.350, -66.000, 0, -90, 0}, {41.725, 11.449, -66.000, 6, -90, 0}, Vector3.new(1, 1, 9.9 / 8.9) },
	{ "Colonnade30", "Colonnade30_C5", Vector3.new(45.8, 5.07, -66.0), {42.250, 12.350, -66.000, 0, -90, 0}, {41.708, 11.608, -66.000, 6, -90, 0}, Vector3.new(1, 3.5 / 2.8, 9.9 / 8.9) },
	{ "Colonnade30", "Colonnade30_C6", Vector3.new(45.8, 5.07, -66.0), {37.800, 13.450, -66.000, 0, -90, 0}, {36.687, 12.025, -66.000, 6, -90, 0} },
	{ "Colonnade30", "Colonnade30_C7", Vector3.new(45.8, 5.07, -66.0), {42.250, 12.050, -66.000, 0, -90, 0}, {42.201, 11.700, -66.000, 6, -90, 0} },
	{ "Gazebo", "Gazebo_C1", Vector3.new(112.0, 15.29, -78.0), {112.000, 9.150, -78.000, 0, 0, 0}, {112.000, 8.750, -78.000, 0, 0, 0} },
}

local function cf(t: { number }): CFrame
	return CFrame.new(t[1], t[2], t[3]) * CFrame.fromEulerAnglesYXZ(math.rad(t[4]), math.rad(t[5]), math.rad(t[6]))
end

local function find(root: Instance, name: string, near: Vector3): Model?
	local best, bestD = nil, 8 -- pivots moved ~2-6 with the new kit; the next same-name prop is 20+ away
	for _, m in root:GetDescendants() do
		if m:IsA("Model") and m.Name == name then
			local d = (m:GetPivot().Position - near).Magnitude
			if d < bestD then
				best, bestD = m, d
			end
		end
	end
	return best
end

function M.apply(root: Instance): (number, { string })
	local n, missing = 0, {}
	for _, row in M.delete do
		local m = find(root, row[1], row[2])
		if m then
			m:Destroy()
			n += 1
		else
			table.insert(missing, "del " .. row[1])
		end
	end
	for _, row in M.move do
		local m = find(root, row[1], row[2])
		if m then
			m:PivotTo(cf(row[4]) * cf(row[3]):Inverse() * m:GetPivot())
			n += 1
		else
			table.insert(missing, "move " .. row[1])
		end
	end
	for _, row in M.chunks do
		local m = find(root, row[1], row[3])
		local c = m and m:FindFirstChild(row[2])
		if c and c:IsA("BasePart") then
			c.CFrame = cf(row[5]) * cf(row[4]):Inverse() * c.CFrame
			if row[6] then
				c.Size *= row[6]
			end
			n += 1
		else
			table.insert(missing, "chunk " .. row[2])
		end
	end
	return n, missing
end

return M
