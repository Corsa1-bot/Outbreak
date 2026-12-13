--!nocheck
-- Zombie entry + pathing bench (skill dawn-studio-test, "Zombie pathing"). Paste into execute_luau, SERVER, while Playing
-- (joined solo, Admin "god" + "open" fired from the CLIENT first). Runs in the background; read with:
--   local t=os.clock() while os.clock()-t<100 and _G.__log[#_G.__log]~="DONE" do task.wait(1) end return table.concat(_G.__log,"\n")
-- Per run: the player is held (anchored, god) at the zone's spot, every window is boarded back up (6 planks), N zombies
-- come in through the game's own spawn picker (workspace DevSpawn, like a wave: weighted by distance, open zones only),
-- and it logs per zone + N:
--   arrive  reached n/N, mean + median seconds from each zombie's spawn to within 6 studs (flat) of the player
--   stuck   per minute: still spells > 4 s further than 8 from the player + brain relocations (AIReloc: wedged / leash /
--           watchdog) + watchdog removals; worst spot
--   cost    Zombie/Mover counters over the run (workspace MoverStats, DevAI): path plans per zombie-second, wall ms per plan
--           (upper bound: ComputeAsync yields), ComputeAsync calls per plan, NoPath share, steering ms per frame
--   by entry  median arrival per spawn point used (the nearest Level1.Spawns point at first sight)
-- After: _G.keepAlive = false, workspace DevAI / NoSpawns nil, stop Play, TestLock nil.
local MAP = "Blackwell"
local N_LIST = { 24, 48 }
local SECS = 75
local KINDS = { "Walker", "Walker", "Runner" }
local GAP = 0.15 -- seconds between spawns (a stress test; 0.5 = a solo late round, 0.25 = a quad wave)
local SPOTS = {
	Blackwell = {
		{ zone = "Z1 hall", at = Vector3.new(0, 1, -20) },
		{ zone = "Z2 loggia", at = Vector3.new(88, 1, -23) },
		{ zone = "Z3 rec", at = Vector3.new(100, 1, 18) },
		{ zone = "Z4 ward", at = Vector3.new(-73, 1, 14) },
		{ zone = "Z5 theatre", at = Vector3.new(-14, 1, 62) },
		{ zone = "Z8 morgue", at = Vector3.new(10, -17, 82) },
	},
}
local ONLY = nil -- e.g. { ["Z1 hall"] = true } to rerun one zone

local plr = game.Players:GetPlayers()[1]
_G.__log = {}
_G.keepAlive = true
workspace:SetAttribute("NoSpawns", true)
workspace:SetAttribute("DevAI", true)
task.spawn(function()
	while _G.keepAlive do
		local h = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
		if h then h.MaxHealth = 1e6; h.Health = 1e6 end
		task.wait(0.5)
	end
end)

local function stats()
	local s = workspace:GetAttribute("MoverStats") or ""
	local t = {}
	for k, v in string.gmatch(s, "(%w+)=([%d%.]+)") do t[k] = tonumber(v) end
	return t
end

local function place(model, at)
	local p = RaycastParams.new(); p.CollisionGroup = "ZombieSight"
	local f = workspace:Raycast(at + Vector3.new(0, 4, 0), Vector3.new(0, -12, 0), p)
	local stand = model.Humanoid.HipHeight + model.HumanoidRootPart.Size.Y / 2
	model.HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
	model:PivotTo(CFrame.new((f and f.Position or at) + Vector3.new(0, stand, 0)))
end

local function reboard()
	local level = workspace.Map.Level1
	for _ = 1, 6 do
		for _, w in level.Windows:GetChildren() do
			if (w:GetAttribute("Planks") or 6) < 6 then
				workspace:SetAttribute("DevPrompt", w.Name)
				task.wait(0.05)
			end
		end
		task.wait(0.1)
	end
end

local function nearestSpawn(pos)
	local best, bd = "?", math.huge
	for _, s in workspace.Map.Level1.Spawns:GetChildren() do
		local d = (s.Position - pos).Magnitude
		local e = s:GetAttribute("Exit")
		if typeof(e) == "Vector3" then d = math.min(d, (e - pos).Magnitude) end
		if d < bd then best, bd = s.Name, d end
	end
	return best
end

local function median(t)
	if #t == 0 then return -1 end
	table.sort(t)
	return t[(#t + 1) // 2]
end

local function run(S, n)
	for _, z in workspace.Zombies:GetChildren() do z:Destroy() end
	local hrp = plr.Character.HumanoidRootPart
	hrp.Anchored = false
	place(plr.Character, S.at)
	task.wait(0.4)
	hrp.Anchored = true
	reboard()
	local s0 = stats()
	local t0 = os.clock()
	local list, born, from = {}, {}, {}
	local known = {}
	task.spawn(function()
		for i = 1, n do
			workspace:SetAttribute("DevSpawn", KINDS[(i - 1) % #KINDS + 1])
			task.wait(GAP)
		end
	end)
	local reached, still, maxStill, where, last, stuckEvents, gone = {}, {}, {}, {}, {}, 0, 0
	local zombieSecs = 0
	while os.clock() - t0 < SECS and not _G.benchStop do
		local dt = task.wait(0.25)
		for _, z in workspace.Zombies:GetChildren() do
			if not known[z] and not z:GetAttribute("Boss") and z:FindFirstChild("HumanoidRootPart") then
				known[z] = true
				table.insert(list, z)
				born[z] = os.clock()
				from[z] = nearestSpawn(z.HumanoidRootPart.Position)
			end
		end
		local done = 0
		for _, z in list do
			local r = z.Parent and z:FindFirstChild("HumanoidRootPart")
			if not r then
				if not reached[z] and not z:GetAttribute("_gone") then z:SetAttribute("_gone", true); gone += 1 end
				continue
			end
			zombieSecs += dt
			local off = r.Position - hrp.Position
			local flat = Vector3.new(off.X, 0, off.Z).Magnitude
			if not reached[z] and flat < 6 and math.abs(off.Y) < 5 then reached[z] = os.clock() - born[z] end
			if reached[z] then done += 1 end
			local moving = last[z] and (r.Position - last[z]).Magnitude >= 0.25
			-- (tearing planks off a window is work, not a stall)
			if not reached[z] and flat > 8 and last[z] and not moving and not r.Anchored and z:GetAttribute("State") ~= "Tear" then
				still[z] = (still[z] or 0) + dt
				if still[z] > 4 and still[z] - dt <= 4 then
					stuckEvents += 1
					where[#where + 1] = string.format("(%.0f,%.0f,%.0f)", r.Position.X, r.Position.Y, r.Position.Z)
				end
			else
				still[z] = 0
			end
			maxStill[z] = math.max(maxStill[z] or 0, still[z] or 0)
			last[z] = r.Position
		end
		if #list >= n and done == #list then break end
	end
	local secs = os.clock() - t0
	local s1 = stats()
	local times, byEntry, relocs, why = {}, {}, 0, {}
	for _, z in list do
		if reached[z] then
			table.insert(times, reached[z])
			byEntry[from[z]] = byEntry[from[z]] or {}
			table.insert(byEntry[from[z]], reached[z])
		end
		local r = z:GetAttribute("AIReloc")
		if r then for w in string.gmatch(r, "%a+") do relocs += 1; why[w] = (why[w] or 0) + 1 end end
	end
	local sum = 0
	for _, t in times do sum += t end
	local d = function(k) return (s1[k] or 0) - (s0[k] or 0) end
	local plans = d("plans")
	table.insert(_G.__log, string.format(
		"%s N=%d | arrive %d/%d mean %.1f median %.1f | stuck/min %.1f (still4s %d reloc %d removed %d) worst %s | cost plans/zs %.2f ms/plan %.1f computes/plan %.2f noPath %d%% steer ms/frame %.3f unsticks %d",
		S.zone, n, #times, #list, #times > 0 and sum / #times or -1, median(table.clone(times)),
		(stuckEvents + relocs + gone) / (secs / 60), stuckEvents, relocs, gone, where[1] or "-",
		plans / math.max(zombieSecs, 1), plans > 0 and d("planMs") / plans or 0, plans > 0 and d("computes") / plans or 0,
		plans > 0 and math.floor(100 * d("noPath") / plans) or 0, d("frames") > 0 and d("stepMs") / d("frames") or 0, d("unsticks")))
	local e = {}
	for name, ts in byEntry do table.insert(e, string.format("%s:%d@%.0f", name, #ts, median(ts))) end
	table.sort(e)
	local wy = {}
	for k, v in why do table.insert(wy, k .. "=" .. v) end
	table.insert(_G.__log, "  by entry " .. table.concat(e, " ") .. " | reloc " .. table.concat(wy, " ") .. " | stalls " .. table.concat(where, " ", 1, math.min(#where, 6)))
	for _, z in workspace.Zombies:GetChildren() do z:Destroy() end
	task.wait(1)
end

_G.benchStop = false -- set true to end the bench early
task.spawn(function()
	for _, n in N_LIST do
		for _, S in SPOTS[MAP] do
			if (not ONLY or ONLY[S.zone]) and not _G.benchStop then
				local ok, err = pcall(run, S, n)
				if not ok then table.insert(_G.__log, S.zone .. " ERROR " .. tostring(err)) end
			end
		end
	end
	table.insert(_G.__log, "DONE")
end)
return "started " .. MAP
