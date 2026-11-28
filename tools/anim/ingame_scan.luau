-- Anim Lab in-game reload scan (paste into Studio MCP execute_luau, Client datamodel, during a Solo Play).
-- Server first: anchor the zombies (see vault/anim-study.md). Then:
--   _G.animRun("Patriot", 0) ; _G.animWait(55)        -- EMPTY reload: shoots it dry, scans every u at 0.01
--   _G.animPrep("Patriot", 5) ; <keyPress R> ; _G.animScanRun() ; _G.animWait(50)   -- TAC reload
-- Reports EVERY contact per frame (vault/lessons: not just the worst), minus the contacts the rest pose already has
-- (the hand's own hold, the seated mag in the right grip hand). 'side' = the mag's offset off the WELL axis: the gun's
-- MagWell part's up when it has one (a curved mag body is canted; its own UpVector is not the well).
-- Slap/rack beats: also run _G.animSlap({u...}) - a short or misplaced hit shows no contact at all.
-- The header's 'rest contacts' are NOT automatically fine: a fist wrapping its foregrip is by design, but any arm:* (cuff,
-- watch, sleeve) contact there is a finding in the resting hold itself (review E10: the Mauler's wrist sat in its drum).
-- Traps: don't set FireRateMult tiny (a burst gun's loop then sleeps for hours); a tac reload needs a real R keypress
-- (execute_luau's require is a separate module copy, Gun.reload there does nothing); 'fist max step' ~0 = no reload played.
local p = game.Players.LocalPlayer
local Net = require(p.PlayerScripts.Client.Net)
local RS = game:GetService("RunService")
Net.fire("Party", "Solo", "LastStop")
task.wait(8)
Net.fire("Admin", "god")
task.wait(0.5)

_G.animPrep = function(gunName, keep, gapT) -- gapT: seconds between shots (charge guns like the ArcCoil need ~0.8)
	p:SetAttribute("DevPoseU", nil)
	Net.fire("Admin", "give", gunName)
	task.wait(3)
	for i = 1, 60 do
		if (p:GetAttribute("Mag") or 0) <= (keep or 0) then
			break
		end
		p:SetAttribute("DevShot", workspace.CurrentCamera.CFrame * CFrame.new(0, -2, -5 - i * 0.01))
		task.wait(gapT or 0.3)
	end
	task.wait(0.4)
	if (keep or 0) == 0 and p:GetAttribute("Reloading") ~= true then
		p:SetAttribute("DevShot", workspace.CurrentCamera.CFrame * CFrame.new(0, -2, -5)) -- the dry pull starts the reload
		task.wait(0.2)
	end
	return tostring(p:GetAttribute("Weapon")) .. " mag=" .. tostring(p:GetAttribute("Mag")) .. " reloading=" .. tostring(p:GetAttribute("Reloading"))
end

local function depth(a, b) -- SAT overlap depth of two boxes (0 = apart)
	local ca, cb = a.CFrame, b.CFrame
	local ha, hb = a.Size / 2, b.Size / 2
	local ra = { ca.RightVector, ca.UpVector, ca.LookVector }
	local rb = { cb.RightVector, cb.UpVector, cb.LookVector }
	local axes = { ra[1], ra[2], ra[3], rb[1], rb[2], rb[3] }
	for i = 1, 3 do
		for j = 1, 3 do
			local c = ra[i]:Cross(rb[j])
			if c.Magnitude > 1e-4 then
				table.insert(axes, c.Unit)
			end
		end
	end
	local d, best = cb.Position - ca.Position, 9
	for _, ax in axes do
		local pa = ha.X * math.abs(ax:Dot(ra[1])) + ha.Y * math.abs(ax:Dot(ra[2])) + ha.Z * math.abs(ax:Dot(ra[3]))
		local pb = hb.X * math.abs(ax:Dot(rb[1])) + hb.Y * math.abs(ax:Dot(rb[2])) + hb.Z * math.abs(ax:Dot(rb[3]))
		local o = pa + pb - math.abs(d:Dot(ax))
		if o <= 0 then
			return 0
		end
		best = math.min(best, o)
	end
	return best
end

_G.animAll = function(refU, lo, hi, step)
	local arms = workspace.Camera.Arms
	local gun = arms:FindFirstChildWhichIsA("Model")
	local magMain = gun:FindFirstChild("Mag", true)
	local handle = gun:FindFirstChild("Handle", true) or gun.PrimaryPart
	local fist = arms:FindFirstChild("LeftFist")
	local leftNode = arms:FindFirstChild("LeftArm", true)
	local well = gun:FindFirstChild("MagWell", true) or gun:FindFirstChild("CellWell", true) -- a cylinder cell's own up is sideways
	local function shown(x)
		return x.Transparency < 1 and x.LocalTransparencyModifier < 1
	end
	local magSet, gunParts, rightParts = {}, {}, {}
	if magMain then
		for _, d in { magMain, table.unpack(magMain:GetDescendants()) } do
			if d:IsA("BasePart") then
				magSet[d] = true
			end
		end
	end
	for _, d in gun:GetDescendants() do
		if d:IsA("BasePart") and not magSet[d] then
			table.insert(gunParts, d)
		end
	end
	for _, d in arms:GetDescendants() do
		if d:IsA("BasePart") and not d:IsDescendantOf(gun) and d ~= fist and d.Name ~= "LeftSleeve" and d ~= leftNode
			and not d:IsDescendantOf(leftNode) and d.Name ~= "Root" then
			table.insert(rightParts, d)
		end
	end
	-- the rest of the visible left arm (sleeve, cuff, watch): review E10, a wrist can sit in a drum while the fist is clean
	local armParts = {}
	for _, d in { arms:FindFirstChild("LeftSleeve"), leftNode, table.unpack(leftNode and leftNode:GetDescendants() or {}) } do
		if d and d:IsA("BasePart") then
			table.insert(armParts, d)
		end
	end
	local function frame(u)
		p:SetAttribute("DevPoseU", u)
		RS.RenderStepped:Wait()
		RS.RenderStepped:Wait()
		RS.RenderStepped:Wait()
	end
	local rest, up
	local function contacts()
		local hits, side = {}, 0
		if magMain and shown(magMain) then
			local off = handle.CFrame:ToObjectSpace(magMain.CFrame).Position - rest.Position
			side = (off - up * off:Dot(up)).Magnitude
			for m in magSet do
				if shown(m) then
					if side > 0.004 then
						for _, g in gunParts do
							if shown(g) then
								local dd = depth(m, g)
								if dd > 0.002 then
									hits["mag:" .. m.Name .. "/gun:" .. g.Name] = dd
								end
							end
						end
					end
					for _, g in rightParts do
						if shown(g) then
							local dd = depth(m, g)
							if dd > 0.002 then
								hits["mag:" .. m.Name .. "/R:" .. g.Name] = dd
							end
						end
					end
					-- the fist vs the mag group too: a belt hanging out of a box (the MG slap hit its rounds 0.022 deep)
					if fist and shown(fist) then
						local dd = depth(fist, m)
						if dd > 0.002 then
							hits["fist/mag:" .. m.Name] = dd
						end
					end
				end
			end
		end
		if fist and shown(fist) then
			for _, g in gunParts do
				if shown(g) then
					local dd = depth(fist, g)
					if dd > 0.002 then
						hits["fist/gun:" .. g.Name] = dd
					end
				end
			end
			for _, g in rightParts do
				if shown(g) then
					local dd = depth(fist, g)
					if dd > 0.002 then
						hits["fist/R:" .. g.Name] = dd
					end
				end
			end
		end
		for _, a in armParts do
			if shown(a) then
				for _, g in gunParts do
					if shown(g) then
						local dd = depth(a, g)
						if dd > 0.002 then
							hits["arm:" .. a.Name .. "/gun:" .. g.Name] = dd
						end
					end
				end
				for m in magSet do
					if shown(m) then
						local dd = depth(a, m)
						if dd > 0.002 then
							hits["arm:" .. a.Name .. "/mag:" .. m.Name] = dd
						end
					end
				end
			end
		end
		return hits, side
	end
	frame(refU)
	rest = magMain and handle.CFrame:ToObjectSpace(magMain.CFrame)
	up = (well and handle.CFrame:VectorToObjectSpace(well.CFrame.UpVector)) or (rest and rest.UpVector)
	local base = contacts()
	local lines, worst, moved = {}, { 0, 0, "" }, 0
	local lastFist
	local i0, i1, di = math.floor((lo or 0.02) * 100 + 0.5), math.floor((hi or 0.98) * 100 + 0.5), math.floor((step or 0.01) * 100 + 0.5)
	for i = i0, i1, di do
		local u = i / 100
		frame(u)
		if fist then
			local fp = handle.CFrame:PointToObjectSpace(fist.Position)
			if lastFist then
				moved = math.max(moved, (fp - lastFist).Magnitude)
			end
			lastFist = fp
		end
		local hits, side = contacts()
		local list = {}
		for k, dd in hits do
			if not (base[k] and math.abs(base[k] - dd) < 0.004) then
				table.insert(list, string.format("%s %.3f", k, dd))
				if dd > worst[1] then
					worst = { dd, u, k }
				end
			end
		end
		table.sort(list)
		if #list > 0 then
			table.insert(lines, string.format("%.2f s%.3f: %s", u, side, table.concat(list, ", ")))
		end
	end
	p:SetAttribute("DevPoseU", nil)
	local b = {}
	for k, dd in base do
		table.insert(b, string.format("%s %.3f", k, dd))
	end
	table.sort(b)
	return string.format("%s | axis %s %s | fist max step %.3f | worst %.3f u %.2f %s | rest contacts: %s\n%s", gun.Name,
		well and "MagWell" or "mag-up", up and string.format("(%.2f,%.2f,%.2f)", up.X, up.Y, up.Z) or "-", moved, worst[1],
		worst[2], worst[3], table.concat(b, ", "), #lines > 0 and table.concat(lines, "\n") or "no animated contacts")
end

-- results land in _G.animRes so an MCP timeout can't lose them
-- a hit that must LAND (slap, rack): the fist's nearest parts + gap (negative = overlap) at these u on the running
-- reload. A contact scan can't see a slap that falls short, or one that lands on the wrong part.
local function gap(a, b)
	local ca, cb = a.CFrame, b.CFrame
	local ha, hb = a.Size / 2, b.Size / 2
	local ra = { ca.RightVector, ca.UpVector, ca.LookVector }
	local rb = { cb.RightVector, cb.UpVector, cb.LookVector }
	local axes = { ra[1], ra[2], ra[3], rb[1], rb[2], rb[3] }
	for i = 1, 3 do
		for j = 1, 3 do
			local c = ra[i]:Cross(rb[j])
			if c.Magnitude > 1e-4 then
				table.insert(axes, c.Unit)
			end
		end
	end
	local d, sep = cb.Position - ca.Position, -9
	for _, ax in axes do
		local pa = ha.X * math.abs(ax:Dot(ra[1])) + ha.Y * math.abs(ax:Dot(ra[2])) + ha.Z * math.abs(ax:Dot(ra[3]))
		local pb = hb.X * math.abs(ax:Dot(rb[1])) + hb.Y * math.abs(ax:Dot(rb[2])) + hb.Z * math.abs(ax:Dot(rb[3]))
		sep = math.max(sep, math.abs(d:Dot(ax)) - pa - pb)
	end
	return sep
end
_G.animSlap = function(us)
	local arms = workspace.Camera.Arms
	local gun = arms:FindFirstChildWhichIsA("Model")
	local fist = arms:FindFirstChild("LeftFist")
	local mag = gun:FindFirstChild("Mag", true)
	local out = {}
	for _, u in us do
		p:SetAttribute("DevPoseU", u)
		RS.RenderStepped:Wait()
		RS.RenderStepped:Wait()
		RS.RenderStepped:Wait()
		local rows = {}
		for _, g in gun:GetDescendants() do
			if g:IsA("BasePart") and g.Transparency < 1 then
				local s = gap(fist, g)
				if s < 0.06 then
					table.insert(rows, { s, g.Name .. (mag and g:IsDescendantOf(mag) and "[mag]" or "") })
				end
			end
		end
		table.sort(rows, function(a, b)
			return a[1] < b[1]
		end)
		local t = {}
		for i = 1, math.min(#rows, 4) do
			table.insert(t, string.format("%s %.3f", rows[i][2], rows[i][1]))
		end
		table.insert(out, string.format("u %.3f | %s", u, table.concat(t, "; ")))
	end
	return table.concat(out, "\n")
end

_G.animRes = {}
_G.animRun = function(gunName, keep)
	_G.animRes = {}
	task.spawn(function()
		table.insert(_G.animRes, "== " .. gunName .. " keep " .. keep .. ": " .. _G.animPrep(gunName, keep))
		if keep == 0 then
			table.insert(_G.animRes, _G.animAll(0.99))
		end
		table.insert(_G.animRes, "DONE")
	end)
end
_G.animScanRun = function()
	_G.animRes = {}
	task.spawn(function()
		table.insert(_G.animRes, "reloading=" .. tostring(p:GetAttribute("Reloading")) .. " mag=" .. tostring(p:GetAttribute("Mag")))
		table.insert(_G.animRes, _G.animAll(0.99))
		table.insert(_G.animRes, "DONE")
	end)
end
_G.animWait = function(t)
	local t0 = os.clock()
	while _G.animRes[#_G.animRes] ~= "DONE" and os.clock() - t0 < (t or 50) do
		task.wait(0.3)
	end
	return table.concat(_G.animRes, "\n")
end
return "ready"
