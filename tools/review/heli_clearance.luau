-- Last Stop evac fly-in: how close does the heli come to the map? (Studio Edit, execute_luau; read only: the probes are
-- local parts under CurrentCamera, removed at the end.) Samples Modules/HeliPath every STEP s of the fly-in, and grows the
-- hull / tail / tail-fin / rotor-disc probes until each touches something visible (MAX = the widest gap looked for).
-- KEYS = nil -> Config/EvacHeli Keys as synced; or paste a candidate { { t, Vector3 }, ... } list.
local KEYS = nil
local STEP, MAX = 0.05, 16
local RS = game:GetService("ReplicatedStorage")
local cam = workspace.CurrentCamera
local level = workspace.Map.Level1
local box = Instance.new("Folder")
box.Name = "HeliScan"
box.Parent = cam
local ok, res = pcall(function()
	-- fresh copies of the modules, so a candidate path never touches the real ones (and no stale require cache)
	local cfgM = Instance.new("ModuleScript")
	cfgM.Source = RS.Shared.Config.EvacHeli.Source
	cfgM.Name = "Cfg"
	cfgM.Parent = box
	local cfg = require(cfgM)
	if KEYS then
		cfg.Keys = KEYS
	end
	local pathM = Instance.new("ModuleScript")
	pathM.Source = RS.Shared.Modules.HeliPath.Source:gsub("ReplicatedStorage%.Shared%.Config%.EvacHeli", "script.Parent.Cfg")
	pathM.Parent = box
	local path = require(pathM)
	-- the hover (Services/EvacHeli findHover)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { level.Structure, workspace.Terrain }
	local hit = workspace:Raycast(Vector3.new(cfg.Hover.X + 6, 200, cfg.Hover.Z - 1.6), Vector3.new(0, -400, 0), rp)
	local hover = CFrame.new(cfg.Hover.X, hit.Position.Y + 22.8 + cfg.LadderClear, cfg.Hover.Z)
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Include
	-- (render-only shells, CanQuery off, e.g. the VACANCY sign: queryable local ghosts of the tall ones)
	local ghosts = Instance.new("Folder")
	for _, q in level:GetDescendants() do
		if q:IsA("BasePart") and not q.CanQuery and q.Transparency < 0.95 and q.Position.Y + q.ExtentsSize.Y / 2 > 6 then
			local arch = q.Archivable
			q.Archivable = true
			local g = q:Clone()
			q.Archivable = arch
			g:ClearAllChildren()
			g.CanQuery, g.Anchored, g.Parent = true, true, ghosts
		end
	end
	ghosts.Parent = box
	op.FilterDescendantsInstances = { level, ghosts }
	op.MaxParts = 400
	local probes = {}
	local function probe(name, size, at, disc)
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.Transparency = true, false, 1
		p.Shape = if disc then Enum.PartType.Cylinder else Enum.PartType.Block
		p.Parent = box
		table.insert(probes, { name = name, p = p, size = size, at = if disc then at * CFrame.Angles(0, 0, math.pi / 2) else at, best = MAX, t = 0, hit = "-" })
	end
	probe("hull", Vector3.new(9, 11.6, 21), CFrame.new(0, 4, -2.4))
	probe("boom", Vector3.new(6, 7.5, 21), CFrame.new(0, 4.2, 18.5))
	probe("fin", Vector3.new(7, 8, 6), CFrame.new(0, 8.4, 30.5))
	probe("rotor", Vector3.new(0.6, 40, 40), CFrame.new(0, 10.5, 0), true)
	local function touch(pr, pose, g)
		pr.p.Size = pr.size + Vector3.one * g * 2
		pr.p.CFrame = pose * pr.at
		for _, q in workspace:GetPartsInPart(pr.p, op) do
			if q.Transparency < 0.95 then
				return q
			end
		end
		return nil
	end
	local bySec = {}
	local n = 0
	for t = 0, cfg.FlyTime, STEP do
		local pose = path.pose(hover, t)
		for _, pr in probes do
			local s = math.floor(t * 2) / 2
			bySec[s] = bySec[s] or { MAX, "" }
			local h = touch(pr, pose, math.min(bySec[s][1], MAX))
			if h then
				local lo, hi = 0, bySec[s][1]
				if touch(pr, pose, 0) then
					hi = 0
				else
					for _ = 1, 6 do
						local m = (lo + hi) / 2
						if touch(pr, pose, m) then hi = m else lo = m end
					end
				end
				h = touch(pr, pose, hi) or h
				if hi < bySec[s][1] then
					bySec[s] = { hi, ("%s vs %s/%s top %.1f at t %.2f, heli %s"):format(pr.name, h.Parent.Name, h.Name, h.Position.Y + h.ExtentsSize.Y / 2, t, tostring(Vector3.new(math.round(pose.X), math.round(pose.Y), math.round(pose.Z)))) }
				end
			end
		end
		n += 1
		if n % 10 == 0 then
			task.wait()
		end
	end
	local out, min = { "hover " .. tostring(hover.Position) }, MAX
	for s = 0, cfg.FlyTime, 0.5 do
		local b = bySec[s]
		if b then
			min = math.min(min, b[1])
			table.insert(out, ("t %.1f  gap %.1f  %s"):format(s, b[1], b[2]))
		end
	end
	table.insert(out, ("MIN %.2f"):format(min))
	return table.concat(out, "\n")
end)
box:Destroy()
return res
