-- Optic mesh scan (review F14). execute_luau in Play, CLIENT, Studio synced to the branch, after the gun is out
-- (dawn-vaultcell-test bench or any match): every optic on each gun in GUNS is fitted on a clone with
-- AttachModels.apply (the real build, OpticTidy included) and checked for z-fighting:
--   same-facing planar faces (block faces, cylinder end caps) of two parts with a different look within TOL that overlap,
--   and concentric cylinder walls on one radius. Also lists the stave rings (count >= 5) so a faceted 6/8-stave ring shows.
-- Baseline 2026-12-08: 0 on Patriot / Pistol / MG / SMG / Vandal, every ring 24 and even (no "!UNEVEN": a ring whose
-- staves differ in size is notched).
local GUNS = { "Patriot", "Pistol", "MG", "SMG", "Vandal" }
local OPTICS = { "MiniDot", "RedDot", "Holo", "Prism4x", "Scope6x" }
local TOL = 0.0018 -- (OpticTidy COPLANAR)
local SCALE = { Pistol = 0.85, Sovereign = 0.9, Vandal = 0.85, Warden = 0.9 } -- (AttachModels SCALE)

local function faces(p)
	local cf, s = p.CFrame, p.Size
	local round = p:IsA("Part") and p.Shape == Enum.PartType.Cylinder
	local out = {}
	for i, a in { { cf.RightVector, s.X }, { cf.UpVector, s.Y }, { cf.LookVector, s.Z } } do
		if not round or i == 1 then
			for _, sg in { 1, -1 } do
				table.insert(out, { n = a[1] * sg, c = p.Position + a[1] * sg * a[2] / 2 })
			end
		end
	end
	return out
end
local function ext(p, dir)
	local cf, s = p.CFrame, p.Size
	return math.abs(cf.RightVector:Dot(dir)) * s.X / 2 + math.abs(cf.UpVector:Dot(dir)) * s.Y / 2 + math.abs(cf.LookVector:Dot(dir)) * s.Z / 2
end
local function same(a, b)
	return a.Color == b.Color and a.Material == b.Material and a.Transparency == b.Transparency
end
local function scan(parts, k)
	local hits = {}
	for i = 1, #parts do
		local a = parts[i]
		for j = i + 1, #parts do
			local b = parts[j]
			if same(a, b) or a:FindFirstChildOfClass("SpecialMesh") or b:FindFirstChildOfClass("SpecialMesh") then
				continue
			end
			if (a.Position - b.Position).Magnitude > (a.Size.Magnitude + b.Size.Magnitude) / 2 then
				continue
			end
			for _, fa in faces(a) do
				for _, fb in faces(b) do
					local d = math.abs((fa.c - fb.c):Dot(fa.n))
					if fa.n:Dot(fb.n) > 0.9995 and d < TOL * k * 0.999 then
						local ok = true
						for _, ax in { a.CFrame.RightVector, a.CFrame.UpVector, a.CFrame.LookVector } do
							if math.abs(ax:Dot(fa.n)) < 0.5 and ext(a, ax) + ext(b, ax) - math.abs((b.Position - a.Position):Dot(ax)) < 0.001 * k then
								ok = false
							end
						end
						if ok then
							table.insert(hits, ("%s/%s %.4f"):format(a.Name:sub(4), b.Name:sub(4), d))
						end
					end
				end
			end
			local ca = a:IsA("Part") and a.Shape == Enum.PartType.Cylinder
			local cb = b:IsA("Part") and b.Shape == Enum.PartType.Cylinder
			if ca and cb and math.abs(a.CFrame.RightVector:Dot(b.CFrame.RightVector)) > 0.9995 then
				local off = b.Position - a.Position
				local axial = off:Dot(a.CFrame.RightVector)
				local radial = (off - a.CFrame.RightVector * axial).Magnitude
				local dr = math.abs(math.min(a.Size.Y, a.Size.Z) - math.min(b.Size.Y, b.Size.Z)) / 2
				if radial < 0.0005 * k and dr < TOL * k * 0.999 and math.abs(axial) < (a.Size.X + b.Size.X) / 2 - 0.001 * k then
					table.insert(hits, ("%s/%s wall %.4f"):format(a.Name:sub(4), b.Name:sub(4), dr))
				end
			end
		end
	end
	return hits
end

local AM = require(game.ReplicatedStorage.Shared.Modules.AttachModels)
local held = workspace.CurrentCamera:FindFirstChild("Arms")
local out = {}
for _, gun in GUNS do
	local line = {}
	for _, id in OPTICS do
		local src = (held and held:FindFirstChild(gun)) or game.ReplicatedStorage.Models.Weapons:FindFirstChild(gun)
		if not src then
			table.insert(line, id .. ":nomodel")
			continue
		end
		local m = src:Clone()
		m.Parent = workspace
		local ok = pcall(AM.apply, m, gun, { Optic = id })
		local parts, rings, sizes = {}, {}, {}
		local f = m:FindFirstChild("Attachments")
		if f then
			for _, c in f:GetChildren() do
				if c:IsA("BasePart") and c.Transparency < 1 then
					table.insert(parts, c)
					local base = c.Name:sub(4):match("^(.-)%d+$")
					if base then
						rings[base] = (rings[base] or 0) + 1
						-- a ring's staves must stay one size (a part-grown ring is notched)
						local sz = sizes[base]
						local v = Vector3.new(table.unpack((function()
							local t = { c.Size.X, c.Size.Y, c.Size.Z }
							table.sort(t)
							return t
						end)()))
						if not sz then
							sizes[base] = { lo = v, hi = v }
						else
							sz.lo, sz.hi = sz.lo:Min(v), sz.hi:Max(v)
						end
					end
				end
			end
		end
		local h = scan(parts, SCALE[gun] or 1)
		local rl = {}
		for base, n in rings do
			if n >= 5 then
				local sz = sizes[base]
				local spread = (sz.hi - sz.lo)
				local uneven = math.max(spread.X, spread.Y, spread.Z) > 0.0005
				table.insert(rl, base .. n .. (uneven and ("!UNEVEN %.4f"):format(math.max(spread.X, spread.Y, spread.Z)) or ""))
			end
		end
		table.insert(line, ("%s:%s%d%s (%s)"):format(id, ok and "" or "ERR ", #h, #h > 0 and " [" .. table.concat(h, ", ") .. "]" or "", table.concat(rl, " ")))
		m:Destroy()
	end
	table.insert(out, gun .. "  " .. table.concat(line, "  "))
end
return table.concat(out, "\n")
