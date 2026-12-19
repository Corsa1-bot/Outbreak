-- tools/review/lab_core.luau: the Reactor Core's connection gate (map3 core rework, user: "a lot of parts that aren't
-- connected properly like the beams to the main containment cell"). Every structural member (attr Member, ends EndA /
-- EndB: Build/LabCoreDress tags the clamp arms, their sockets + flanges, bridge stringers, knee brackets, flight
-- stringers, coolant mains) must touch a support at BOTH ends: some point of its end cap (9 samples across its
-- section) lies within .1 of another part (shell, deck, wall, column, socket ...).
-- Run in Studio (Edit) after a rebuild: loadstring this source; it returns the report (LAB_CORE CLEAN | FAIL n).
local L = workspace.Map.Level1
local TOL = 0.1
local parts = {}
for _, p in L:GetDescendants() do
	if p:IsA("BasePart") and (p.Transparency < 0.95 or p.CanCollide) and p.Size.Magnitude > 0.3 then
		table.insert(parts, p)
	end
end
local function dist(p: BasePart, q: Vector3): number
	local o = p.CFrame:PointToObjectSpace(q)
	local h = p.Size / 2
	if p:IsA("Part") and (p :: Part).Shape == Enum.PartType.Cylinder then -- (along X, radius min(Y, Z) / 2)
		local r = math.min(h.Y, h.Z)
		local ax = math.max(0, math.abs(o.X) - h.X)
		local rr = math.max(0, Vector2.new(o.Y, o.Z).Magnitude - r)
		return Vector2.new(ax, rr).Magnitude
	end
	local d = Vector3.new(math.max(0, math.abs(o.X) - h.X), math.max(0, math.abs(o.Y) - h.Y), math.max(0, math.abs(o.Z) - h.Z))
	return d.Magnitude
end
local out, fails, n = {}, 0, 0
for _, m in L:GetDescendants() do
	if not (m:IsA("BasePart") and m:GetAttribute("Member")) then
		continue
	end
	n += 1
	local a, b = m:GetAttribute("EndA"), m:GetAttribute("EndB")
	-- the section axes: the two smaller of the part's axes
	local cf, s = m.CFrame, m.Size
	local axes = { { cf.RightVector, s.X }, { cf.UpVector, s.Y }, { cf.LookVector, s.Z } }
	table.sort(axes, function(x, y)
		return x[2] < y[2]
	end)
	local u, hu, v, hv = axes[1][1], axes[1][2] / 2, axes[2][1], axes[2][2] / 2
	local near = {}
	for _, p in parts do
		if p ~= m and ((p.Position - a).Magnitude < p.Size.Magnitude / 2 + 6 or (p.Position - b).Magnitude < p.Size.Magnitude / 2 + 6) then
			table.insert(near, p)
		end
	end
	for _, e in { { a, b }, { b, a } } do
		local E, dir = e[1], (e[1] - e[2]).Unit
		local best = math.huge
		for _, i in { -1, 0, 1 } do
			for _, j in { -1, 0, 1 } do
				local q = E - dir * 0.05 + u * hu * i * 0.98 + v * hv * j * 0.98
				for _, p in near do
					local d = dist(p, q)
					if d < best then
						best = d
					end
				end
			end
		end
		if best > TOL then
			fails += 1
			table.insert(out, ("LOOSE %s/%s end (%.1f, %.1f, %.1f) gap %.2f"):format(m.Parent and m.Parent.Name or "?", m.Name, E.X, E.Y, E.Z, if best == math.huge then 999 else best))
		end
	end
end
-- wall mounts (attr WallMount: base plates, knee plates, beacons, vents, pipe clips, flanges; LookVector = away from the
-- wall): the back face's centre within .05 of the shell wall (map3 core review C2/C3: beacons + clamp plates stood
-- .10-.16 off it), the front face clear of it (not buried)
local shell = {}
for _, p in L.Structure.LabShell:GetDescendants() do
	if p:IsA("BasePart") and Vector2.new(p.Position.X, p.Position.Z - 354).Magnitude > 55 then
		table.insert(shell, p)
	end
end
local nw = 0
for _, m in L:GetDescendants() do
	if not (m:IsA("BasePart") and m:GetAttribute("WallMount")) then
		continue
	end
	nw += 1
	local h = m.Size / 2
	local function wallDist(q: Vector3): number
		local best = math.huge
		for _, p in shell do
			if (p.Position - q).Magnitude < p.Size.Magnitude / 2 + 2 then
				best = math.min(best, dist(p, q))
			end
		end
		return best
	end
	local back = wallDist(m.CFrame * Vector3.new(0, 0, h.Z))
	local frontIn = wallDist(m.CFrame * Vector3.new(0, 0, -h.Z)) < 0.005
	if back > 0.05 or frontIn then
		fails += 1
		table.insert(out, ("OFFWALL %s/%s (%.1f, %.1f, %.1f) back gap %.2f%s"):format(m.Parent and m.Parent.Name or "?", m.Name, m.Position.X, m.Position.Y, m.Position.Z, if back == math.huge then 999 else back, if frontIn then " BURIED" else ""))
	end
end
table.insert(out, ("LAB_CORE %s %d (%d members, %d ends, %d wall mounts)"):format(if fails == 0 then "CLEAN" else "FAIL", fails, n, n * 2, nw))
return table.concat(out, "\n")
