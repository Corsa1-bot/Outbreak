-- Map 2 item overlap check (Server, Play, read-only; user 2026-12-13 "syringe still spawning in items"). Paste into
-- execute_luau (Server). For every lying item in Level1.Pickups + Level1.Fuses it samples points through the item's
-- body (its main part's box, 5 x 3 x 3) and tests them against the OBB of every visible map part <= 14 studs (any
-- CanQuery / CanCollide: rays and GetPartBoundsInBox skip CanQuery-false props like DeskScreen, desk lamps, the tape
-- recorders' meshes). Room shells and other big meshes are skipped (their box holds the whole room).
--   OTHER = inside a part of another model (the real "in an item" case); OWN = inside a box of the prop it lies on
--   (coarse for meshes: check by eye); FLOAT = nothing under its middle within 0.3.
-- Returns one line per item + "placed N, overlapping K (other), own J, float F".
local level = workspace.Map.Level1
local MAXDIM, MARGIN = 14, 0.02

local parts = {}
for _, p in level.Structure:GetDescendants() do
	if p:IsA("BasePart") and p.Transparency < 0.95 and math.max(p.Size.X, p.Size.Y, p.Size.Z) <= MAXDIM then
		table.insert(parts, p)
	end
end

local MAIN = { AdrenalineSyringe = "Barrel", Defibrillator = "Case" }
local function mainOf(m: Model): BasePart?
	local n = MAIN[m.Name] or (m:GetAttribute("File") and "Folder") or "Body"
	return m:FindFirstChild(n) :: BasePart? or m.PrimaryPart
end

local function inside(p: BasePart, pt: Vector3): boolean
	local o = p.CFrame:PointToObjectSpace(pt)
	local h = p.Size / 2
	return math.abs(o.X) < h.X - MARGIN and math.abs(o.Y) < h.Y - MARGIN and math.abs(o.Z) < h.Z - MARGIN
end

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { level.Structure }
rp.RespectCanCollide = false

local lines, placed, other, own, float = {}, 0, 0, 0, 0
local items = {}
for _, f in { "Pickups", "Fuses" } do
	local folder = level:FindFirstChild(f)
	for _, m in folder and folder:GetChildren() or {} do
		if m:IsA("Model") then
			table.insert(items, m)
		end
	end
end
for _, m in items do
	local body = mainOf(m)
	if body then
		placed += 1
		local cf, size = m:GetBoundingBox()
		local base = m:GetPivot().Position
		local under = workspace:Raycast(cf.Position, Vector3.new(0, -(size.Y / 2 + 0.3), 0), rp)
		local surfModel = under and under.Instance:FindFirstAncestorOfClass("Model")
		local hitOther, hitOwn = {}, {}
		for ix = -2, 2 do
			for iy = -1, 1 do
				for iz = -1, 1 do
					local pt = cf * Vector3.new(ix / 2 * size.X * 0.45, iy * size.Y * 0.3, iz * size.Z * 0.3)
					for _, p in parts do
						if (p.Position - pt).Magnitude < p.Size.Magnitude / 2 + 0.1 and inside(p, pt) then
							local pm = p:FindFirstAncestorOfClass("Model")
							if surfModel and pm == surfModel then
								hitOwn[p.Name] = true
							else
								hitOther[(pm and pm.Name or "?") .. "." .. p.Name] = true
							end
						end
					end
				end
			end
		end
		local o, w = {}, {}
		for k in hitOther do
			table.insert(o, k)
		end
		for k in hitOwn do
			table.insert(w, k)
		end
		local tag = if #o > 0 then "OTHER" elseif #w > 0 then "OWN" elseif not under then "FLOAT" else "ok"
		if #o > 0 then
			other += 1
		elseif #w > 0 then
			own += 1
		elseif not under then
			float += 1
		end
		table.insert(lines, ("%-5s %s%s at (%.1f, %.2f, %.1f) on %s %s %s"):format(tag, m.Name, if m:GetAttribute("Dropped") then "(drop)" else "",
			base.X, base.Y, base.Z, surfModel and surfModel.Name or (under and under.Instance.Name or "-"), table.concat(o, ","), if #w > 0 then "own:" .. table.concat(w, ",") else ""))
	end
end
table.sort(lines)
return table.concat(lines, "\n") .. ("\nplaced %d, overlapping %d (other), own %d, float %d"):format(placed, other, own, float)
