-- Attachment fit scan (gunsmith merge gate). Paste into execute_luau. Edit: every gun in Config/Attachments with every
-- item it takes (sets built so each item shows once per gun), fitted on a clone of its source model, the same geometry
-- the viewmodel / HeldGun / bench use. Play (Client): set LIVE to a model path (a teammate's HeldGun) to scan that one.
-- Per attachment piece:
--   FLOAT  = not touching the gun through any chain of pieces (0.006 studs grown);
--   BURIED = more than 70 % of its sample points inside gun parts (wasted / clipped into the body);
-- Per gun part: POKE = 5-95 % of its sample points inside one attachment piece (sticks through it), irons skipped;
--   a part that only leaves the piece along the bore (the barrel tip in a muzzle device's back) is a sleeve, not a poke.
-- Prints counts per gun and every finding. Box tests (cylinders / wedges counted as their boxes: conservative).
-- Touching is an exact box overlap (separating axes), not GetPartsInPart: that misses welded pieces in Edit.
-- Modules are required from clones (Edit keeps a module's first require cached, so a synced edit would not show).
local LIVE = nil -- e.g. workspace.DevMates.Mate1.HeldGun
local RS = game:GetService("ReplicatedStorage")
local A = require(RS.Shared.Config.Attachments:Clone())
local AttachModels = require(RS.Shared.Modules.AttachModels:Clone())
local function options(gun: string, slot: string)
	local out = {}
	for _, id in A.Order do
		if A.Items[id].Slot == slot and table.find(A.Guns[gun], id) then
			table.insert(out, id)
		end
	end
	return out
end

-- do two boxes (the first grown by `pad` each side) overlap? separating-axis test over the 15 axes
local function overlap(a: BasePart, b: BasePart, pad: number): boolean
	local ca, cb = a.CFrame, b.CFrame
	local ha, hb = a.Size / 2 + Vector3.one * pad, b.Size / 2
	local ax = { ca.XVector, ca.YVector, ca.ZVector }
	local bx = { cb.XVector, cb.YVector, cb.ZVector }
	local d = cb.Position - ca.Position
	local axes = {}
	for _, v in ax do
		table.insert(axes, v)
	end
	for _, v in bx do
		table.insert(axes, v)
	end
	for _, u in ax do
		for _, v in bx do
			local c = u:Cross(v)
			if c.Magnitude > 1e-4 then
				table.insert(axes, c.Unit)
			end
		end
	end
	for _, n in axes do
		local ra = math.abs(ax[1]:Dot(n)) * ha.X + math.abs(ax[2]:Dot(n)) * ha.Y + math.abs(ax[3]:Dot(n)) * ha.Z
		local rb = math.abs(bx[1]:Dot(n)) * hb.X + math.abs(bx[2]:Dot(n)) * hb.Y + math.abs(bx[3]:Dot(n)) * hb.Z
		if math.abs(d:Dot(n)) > ra + rb then
			return false
		end
	end
	return true
end

local function inside(p: BasePart, pt: Vector3): boolean
	local l = p.CFrame:PointToObjectSpace(pt)
	local h = p.Size / 2
	return math.abs(l.X) <= h.X and math.abs(l.Y) <= h.Y and math.abs(l.Z) <= h.Z
end
local function samples(p: BasePart)
	local out = {}
	for _, x in { -0.4, 0, 0.4 } do
		for _, y in { -0.4, 0, 0.4 } do
			for _, z in { -0.4, 0, 0.4 } do
				table.insert(out, p.CFrame:PointToWorldSpace(p.Size * Vector3.new(x, y, z)))
			end
		end
	end
	return out
end

local function scan(model: Model)
	local folder = model:FindFirstChild("Attachments")
	local pieces, gunParts = {}, {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			if folder and d:IsDescendantOf(folder) then
				table.insert(pieces, d)
			elseif d.Transparency < 0.95 then
				table.insert(gunParts, d)
			end
		end
	end
	local touchGun, links = {}, {}
	for _, p in pieces do
		links[p] = {}
		for _, q in pieces do
			if q ~= p and overlap(p, q, 0.006) then
				table.insert(links[p], q)
			end
		end
		for _, g in gunParts do
			if overlap(p, g, 0.006) then
				touchGun[p] = true
				break
			end
		end
	end
	local reached, queue = {}, {}
	for p in touchGun do
		reached[p] = true
		table.insert(queue, p)
	end
	while #queue > 0 do
		local p = table.remove(queue)
		for _, q in links[p] do
			if not reached[q] then
				reached[q] = true
				table.insert(queue, q)
			end
		end
	end
	local findings = {}
	for _, p in pieces do
		if not reached[p] then
			table.insert(findings, "FLOAT " .. p.Name)
		end
		local pts, n = samples(p), 0
		for _, pt in pts do
			for _, g in gunParts do
				if inside(g, pt) then
					n += 1
					break
				end
			end
		end
		if n / #pts > 0.7 and not p.Name:match("Collar") then
			table.insert(findings, string.format("BURIED %s %d%%", p.Name, n / #pts * 100))
		end
	end
	local grip = model:FindFirstChild("Grip", true)
	local bore = if grip and grip:IsA("Attachment") then grip.WorldCFrame.LookVector else Vector3.zAxis
	-- every sample point inside the piece on its two axes across the bore (it only leaves along the bore)
	local function sleeved(p: BasePart, pts): boolean
		local cf, h = p.CFrame, p.Size / 2
		local along, best = 1, 0
		for i, v in { cf.XVector, cf.YVector, cf.ZVector } do
			if math.abs(v:Dot(bore)) > best then
				along, best = i, math.abs(v:Dot(bore))
			end
		end
		for _, pt in pts do
			local l = cf:PointToObjectSpace(pt)
			local ok = (along == 1 or math.abs(l.X) <= h.X) and (along == 2 or math.abs(l.Y) <= h.Y) and (along == 3 or math.abs(l.Z) <= h.Z)
			if not ok then
				return false
			end
		end
		return true
	end
	for _, g in gunParts do
		local pts = samples(g)
		for _, p in pieces do
			if p.Transparency < 0.5 then
				local n = 0
				for _, pt in pts do
					if inside(p, pt) then
						n += 1
					end
				end
				local f = n / #pts
				if f > 0.05 and f < 0.95 and g.Size.Magnitude > 0.05 and not sleeved(p, pts) then
					table.insert(findings, string.format("POKE %s through %s %d%%", g.Name, p.Name, f * 100))
					break
				end
			end
		end
	end
	return #pieces, findings
end

if LIVE then
	local n, f = scan(LIVE)
	return string.format("LIVE %s: %d pieces, %d findings\n%s", LIVE:GetFullName(), n, #f, table.concat(f, "\n"))
end

local area = Instance.new("Folder")
area.Name = "_AttScan"
area.Parent = workspace
local report, total, bad = {}, 0, 0
for gun in A.Guns do
	local src = RS.Models.Weapons:FindFirstChild(gun)
	if src then
		local opts, sets = {}, 0
		for _, slot in A.Slots do
			opts[slot] = options(gun, slot)
			sets = math.max(sets, #opts[slot])
		end
		for i = 1, sets do
			local ids = {}
			for _, slot in A.Slots do
				local o = opts[slot]
				if #o > 0 then
					ids[slot] = o[math.min(i, #o)]
				end
			end
			local m = src:Clone()
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
				end
			end
			m:PivotTo(CFrame.new(0, 600, 0))
			m.Parent = area
			AttachModels.apply(m, gun, ids)
			local n, f = scan(m)
			total += 1
			local list = {}
			for _, slot in A.Slots do
				table.insert(list, ids[slot] or "-")
			end
			if #f > 0 then
				bad += 1
				table.insert(report, string.format("%s [%s] %d pieces: %s", gun, table.concat(list, ","), n, table.concat(f, "; ")))
			end
			m:Destroy()
		end
		task.wait()
	end
end
area:Destroy()
return string.format("%d gun sets scanned, %d with findings\n%s", total, bad, table.concat(report, "\n"))
