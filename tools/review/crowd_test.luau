--!nocheck
-- Zombie crowd / stair test harness (skill dawn-studio-test, "Zombie AI"). Paste into execute_luau, SERVER context, while
-- Playing (joined, Admin god + open + nospawns). Edit PRESET (or add a test) first. It runs in the background and writes
-- one line per test to _G.__log ending "DONE"; read it with:
--   local t=os.clock() while os.clock()-t<95 and _G.__log[#_G.__log]~="DONE" do task.wait(1) end return table.concat(_G.__log,"\n")
-- Per test: the player is held (anchored) at `player`, N fresh Chase zombies are put on raycast floor round `from`, and it
-- logs how many reach the goal floor (`reached(y)`), median/max time, the longest still spell and where, relocates
-- (workspace DevAI = true adds AIReloc reasons). A solo walker run gives the bare walk time to compare crowd times with.
-- After: _G.keepAlive = false, workspace DevAI nil, stop Play, TestLock nil.

local PRESET = "Blackwell" -- "Blackwell" | "BlackwellSeal" | "LastStop"
local KINDS = { "Walker", "Walker", "Walker", "Runner", "Runner", "Walker" }

local PRESETS = {
	-- Blackwell (Map 2), coordinates from maps/Blackwell/bw_map.py WALKS. 2026-12-11 baseline (#568): west up 6/6
	-- (runners ~7 s, walkers ~19 s = solo walk time), west down 6/6 median 7.6 s, descent up 6/6 median 6.8 s, down 6/6 9.1 s.
	Blackwell = {
		{ name = "WestUp", player = Vector3.new(-55, 17, 44), from = Vector3.new(-43, 1, 37), reached = function(y) return y > 17 end },
		{ name = "WestDown", player = Vector3.new(-43, 1, 38), from = Vector3.new(-55, 17, 44), reached = function(y) return y < 4.5 end },
		{ name = "DescentUp", player = Vector3.new(79, 1, 40), from = Vector3.new(79, -17, 88), reached = function(y) return y > 1.5 end },
		{ name = "DescentDown", player = Vector3.new(79, -17, 88), from = Vector3.new(79, 1, 40), reached = function(y) return y < -13 end },
		-- grand stair (not here yet): the round-3 review ran 20 to F2 at (30,19,-8), landing stall max 0.00 s; add it once its
		-- F1 start spot is checked with a raycast
	},
	-- Blackwell Sub-Level B seal (Services/Progress): the player held on the Sub-Level B floor under the morgue, the crowd in
	-- the morgue. Sealed (Admin open does not open zone 9) = 0/6 must get down; after DevSeal "open" they should.
	-- Needs the SubLevelSeal anchor over the morgue stair well (temp anchor: DevAnchors part, skill dawn-studio-test).
	BlackwellSeal = {
		-- (inside the Sub-Level B box only: a zombie falling out of the world elsewhere passes y -30 too)
		{ name = "SealDown", player = Vector3.new(-24, -45, 112), from = Vector3.new(0, -17, 74), reached = function(y, p)
			return y < -30 and y > -50 and math.abs(p.X) < 40 and p.Z > 48 and p.Z < 122
		end },
	},
	-- Last Stop motel west walkway (#568: 10/10, median 5.2-6.0 s, 0 s under the player)
	LastStop = {
		{ name = "MotelWest", player = Vector3.new(97, 13.2, -13.5), from = Vector3.new(77, 2, 16), reached = function(y) return y > 11.5 end },
	},
}

local plr = game.Players:GetPlayers()[1]
_G.__log = {}
_G.keepAlive = true
workspace:SetAttribute("NoSpawns", true)
task.spawn(function()
	while _G.keepAlive do
		local h = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
		if h then h.MaxHealth = 1e6; h.Health = 1e6 end
		task.wait(0.5)
	end
end)

local function place(model, at)
	local p = RaycastParams.new(); p.CollisionGroup = "ZombieSight"
	local f = workspace:Raycast(at + Vector3.new(0, 4, 0), Vector3.new(0, -12, 0), p)
	local stand = model.Humanoid.HipHeight + model.HumanoidRootPart.Size.Y / 2
	model.HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
	model:PivotTo(CFrame.new((f and f.Position or at) + Vector3.new(0, stand, 0)))
end

-- only spawned zombies already chasing and unanchored (window spawns mid-vault tween back)
local function spawnChasers(kinds, n)
	local list = {}
	for _ = 1, 4 do
		local before = {}
		for _, z in workspace.Zombies:GetChildren() do before[z] = true end
		for _, k in kinds do workspace:SetAttribute("DevSpawn", k); task.wait(0.12) end
		task.wait(3)
		for _, z in workspace.Zombies:GetChildren() do
			if not before[z] and not z:GetAttribute("Boss") and z:FindFirstChild("HumanoidRootPart") then
				if z:GetAttribute("State") == "Chase" and not z.HumanoidRootPart.Anchored and #list < n then table.insert(list, z) else z:Destroy() end
			end
		end
		if #list >= n then break end
	end
	return list
end

local function run(T, kinds)
	for _, z in workspace.Zombies:GetChildren() do z:Destroy() end
	local hrp = plr.Character.HumanoidRootPart
	hrp.Anchored = false
	place(plr.Character, T.player)
	task.wait(0.5)
	hrp.Anchored = true
	local list = spawnChasers(kinds, #kinds)
	for i, z in list do place(z, T.from + Vector3.new(((i - 1) % 3 - 1) * 2.5, 0, ((i - 1) // 3) * 3 - 1.5)) end
	local up, still, maxStill, where, last = {}, {}, {}, {}, {}
	local t0 = os.clock()
	while os.clock() - t0 < 40 do
		local dt = task.wait(0.25)
		local done = 0
		for i, z in list do
			local r = z:FindFirstChild("HumanoidRootPart")
			if r then
				if not up[i] and T.reached(r.Position.Y, r.Position) then up[i] = os.clock() - t0 end
				if up[i] then done += 1 end
				if not up[i] and last[i] and (r.Position - last[i]).Magnitude < 0.25 then still[i] = (still[i] or 0) + dt else still[i] = 0 end
				if still[i] > (maxStill[i] or 0) then
					maxStill[i], where[i] = still[i], string.format("(%.0f,%.0f,%.0f)", r.Position.X, r.Position.Y, r.Position.Z)
				end
				last[i] = r.Position
			end
		end
		if done == #list then break end
	end
	local times, worst, at, relocs = {}, 0, "-", {}
	for i, z in list do
		if up[i] then table.insert(times, up[i]) end
		if (maxStill[i] or 0) > worst then worst, at = maxStill[i], where[i] end
		if z:GetAttribute("AIReloc") then table.insert(relocs, z:GetAttribute("AIReloc")) end
	end
	table.sort(times)
	table.insert(_G.__log, string.format("%s reached %d/%d median %.1f max %.1f longestStill %.2f@%s relocs[%s]", T.name, #times, #list,
		times[(#times + 1) // 2] or -1, times[#times] or -1, worst, at, table.concat(relocs, ",")))
end

task.spawn(function()
	for _, T in PRESETS[PRESET] do
		run(T, KINDS)
	end
	table.insert(_G.__log, "DONE")
end)
return "started " .. PRESET
