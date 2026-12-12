--!nocheck
-- Zombie crowd / stair test harness (skill dawn-studio-test, "Zombie AI"). Paste into execute_luau, SERVER context, while
-- Playing (joined, Admin god + open + nospawns). Edit PRESET (or add a test) first. It runs in the background and writes
-- one line per test to _G.__log ending "DONE"; read it with:
--   local t=os.clock() while os.clock()-t<95 and _G.__log[#_G.__log]~="DONE" do task.wait(1) end return table.concat(_G.__log,"\n")
-- Per test: the player is held (anchored) at `player`, N fresh Chase zombies are put on raycast floor round `from`, and it
-- logs how many reach the goal floor (`reached(y)`), median/max time, the longest still spell and where, relocates
-- (workspace DevAI = true adds AIReloc reasons). A solo walker run gives the bare walk time to compare crowd times with.
-- After: _G.keepAlive = false, workspace DevAI nil, stop Play, TestLock nil.

local PRESET = "Blackwell" -- "Blackwell" | "BlackwellSeal" | "BlackwellNav" | "LastStop" | "LastStopConcession"
local KINDS = { "Walker", "Walker", "Walker", "Runner", "Runner", "Walker" }
local RUNS = 1 -- each preset this many times (0 watchdog relocations over 3 runs = a nav fix passes)

local PRESETS = {
	-- Blackwell (Map 2), coordinates from maps/Blackwell/bw_map.py WALKS. 2026-12-11 rework (no Floor 2, west stair gone):
	-- the kept raised parts (grand stair landing: centre + west flight; theatre gallery: two pit stairs), the collapsed east
	-- flight (LandingEast: the player stands on the landing right over BrokenStairBlock - nobody may stall under it), the
	-- grand descent both ways. #568 baseline for the descent: up 6/6 median 6.8 s, down 6/6 9.1 s.
	Blackwell = {
		{ name = "LandingUp", player = Vector3.new(-6, 9, 30), from = Vector3.new(0, 1, -14), reached = function(y) return y > 7 end },
		{ name = "LandingDown", player = Vector3.new(0, 1, -14), from = Vector3.new(-4, 9, 30), reached = function(y) return y < 4.5 end },
		{ name = "LandingEast", player = Vector3.new(16, 9, 27.5), from = Vector3.new(18, 1, 2), reached = function(y) return y > 7 end },
		{ name = "GalleryUp", player = Vector3.new(-30, 17, 66), from = Vector3.new(0, 1, 54), reached = function(y) return y > 15 end },
		{ name = "GalleryDown", player = Vector3.new(0, 1, 54), from = Vector3.new(-30, 17, 70), reached = function(y) return y < 4.5 end },
		{ name = "DescentUp", player = Vector3.new(79, 1, 40), from = Vector3.new(79, -17, 88), reached = function(y) return y > 1.5 end },
		{ name = "DescentDown", player = Vector3.new(79, -17, 88), from = Vector3.new(79, 1, 40), reached = function(y) return y < -13 end },
	},
	-- Blackwell Sub-Level B seal (Services/Progress): the player held on the Sub-Level B floor under the morgue, the crowd in
	-- the morgue. Sealed (Admin open does not open zone 9) = 0/6 must get down; after DevSeal "open" they should.
	-- The SubLevelSeal anchor is in BlackwellHooks since the 2026-12-11 rework (crowd starts east of the Vault Cell plinth).
	BlackwellSeal = {
		-- (inside the Sub-Level B box only: a zombie falling out of the world elsewhere passes y -30 too)
		{ name = "SealDown", player = Vector3.new(-24, -45, 112), from = Vector3.new(8, -17, 64), reached = function(y, p)
			return y < -30 and y > -50 and math.abs(p.X) < 40 and p.Z > 48 and p.Z < 122
		end },
	},
	-- Blackwell navigation (2026-12-12). own = true: the zombies come in through the game's own spawn picker (windows,
	-- ground spawns) like a wave, not placed; `setup` runs first. Watchdog relocations are the number to watch (0 = pass).
	-- SubBOpen: Sub-Level B opened (DevSeal) with zones 2-8 shut, player at the gunsmith. Before the fix 3/8 zombies stood on
	-- the theatre floor at (-31..-34, 3, 50) (zone 9 ground spawns put at world y 3) and were watchdog-relocated.
	-- Hall*: crowds past the grand stair foot and the lift shaft (x ~ -2). Never start a crowd at (-22..11, 26..30): that is
	-- the sealed hollow inside the GrandStair mesh under the landing (a start there reads as 6 watchdog relocations).
	BlackwellNav = {
		{ name = "SubBOpen", own = true, secs = 60, setup = function() workspace:SetAttribute("DevSeal", "open"); task.wait(8) end,
			player = Vector3.new(-51.3, 1, -18), reached = function(y, p) return (Vector3.new(p.X, 0, p.Z) - Vector3.new(-51.3, 0, -18)).Magnitude < 6 end },
		{ name = "HallNW2S", player = Vector3.new(0, 1, -20), from = Vector3.new(-27, 1, 30), reached = function(y, p) return (Vector3.new(p.X, 0, p.Z) - Vector3.new(0, 0, -20)).Magnitude < 5 end },
		{ name = "HallNE2S", player = Vector3.new(0, 1, -20), from = Vector3.new(27, 1, 30), reached = function(y, p) return (Vector3.new(p.X, 0, p.Z) - Vector3.new(0, 0, -20)).Magnitude < 5 end },
		{ name = "HallMid2S", player = Vector3.new(0, 1, -20), from = Vector3.new(-2, 1, 10), reached = function(y, p) return (Vector3.new(p.X, 0, p.Z) - Vector3.new(0, 0, -20)).Magnitude < 5 end },
		{ name = "HallS2Mid", player = Vector3.new(-2, 1, 10), from = Vector3.new(0, 1, -24), reached = function(y, p) return (Vector3.new(p.X, 0, p.Z) - Vector3.new(-2, 0, 10)).Magnitude < 5 end },
	},
	-- Last Stop drive-in Concession stand (zone 7; run Admin "open" from the CLIENT first: zone 7 is shut in rounds 1-2 and a
	-- crowd in a shut zone has no path out). The navmesh ran through the stand's thin walls: paths went in at its north wall,
	-- the crowd jammed at (62-69, 3, 89) by Window_7_3 (main 2026-12-12: 10 watchdog relocations in a 212 s wave; ConcWindow
	-- 5/6 relocated). Fixed by BuildLevel2 NAV_BODIES (a box the navmesh sees): 0.
	LastStopConcession = {
		{ name = "ConcWindow", player = Vector3.new(1.5, 1, 27), from = Vector3.new(66, 1, 94), secs = 60,
			reached = function(y, p) return (Vector3.new(p.X, 0, p.Z) - Vector3.new(1.5, 0, 27)).Magnitude < 6 end },
		{ name = "ConcSouth", own = true, secs = 60, player = Vector3.new(75, 1, 66),
			reached = function(y, p) return (Vector3.new(p.X, 0, p.Z) - Vector3.new(75, 0, 66)).Magnitude < 6 end },
		{ name = "ConcPocket", own = true, secs = 60, player = Vector3.new(70, 1, 94),
			reached = function(y, p) return (Vector3.new(p.X, 0, p.Z) - Vector3.new(70, 0, 94)).Magnitude < 6 end },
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
workspace:SetAttribute("DevAI", true) -- relocations leave their reason in AIReloc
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

-- own spawns: whatever the spawn picker gives (window ones climb in first), bosses dropped
local function spawnOwn(kinds)
	local before, list = {}, {}
	for _, z in workspace.Zombies:GetChildren() do before[z] = true end
	for _, k in kinds do workspace:SetAttribute("DevSpawn", k); task.wait(0.4) end
	task.wait(1)
	for _, z in workspace.Zombies:GetChildren() do
		if not before[z] and not z:GetAttribute("Boss") and z:FindFirstChild("HumanoidRootPart") then table.insert(list, z) end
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
	if T.setup then T.setup() end
	local list
	if T.own then
		list = spawnOwn(kinds)
	else
		list = spawnChasers(kinds, #kinds)
		for i, z in list do place(z, T.from + Vector3.new(((i - 1) % 3 - 1) * 2.5, 0, ((i - 1) // 3) * 3 - 1.5)) end
	end
	local up, still, maxStill, where, last = {}, {}, {}, {}, {}
	local t0 = os.clock()
	while os.clock() - t0 < (T.secs or 40) do
		local dt = task.wait(0.25)
		local done = 0
		for i, z in list do
			local r = z:FindFirstChild("HumanoidRootPart")
			if r then
				if not up[i] and T.reached(r.Position.Y, r.Position) then up[i] = os.clock() - t0 end
				if up[i] then done += 1 end
				-- a stall counts only > 6 from the player (god-mode crowds stop at the player)
				local far = (r.Position - hrp.Position).Magnitude > 6
				if not up[i] and far and last[i] and (r.Position - last[i]).Magnitude < 0.25 then still[i] = (still[i] or 0) + dt else still[i] = 0 end
				if still[i] > (maxStill[i] or 0) then
					maxStill[i], where[i] = still[i], string.format("(%.0f,%.0f,%.0f)", r.Position.X, r.Position.Y, r.Position.Z)
				end
				last[i] = r.Position
			end
		end
		if done == #list then break end
	end
	local times, worst, at, relocs, watch = {}, 0, "-", {}, 0
	for i, z in list do
		if up[i] then table.insert(times, up[i]) end
		if (maxStill[i] or 0) > worst then worst, at = maxStill[i], where[i] end
		local r = z:GetAttribute("AIReloc")
		if r then
			table.insert(relocs, r)
			for _ in string.gmatch(r, "watchdog") do watch += 1 end
		end
	end
	table.sort(times)
	table.insert(_G.__log, string.format("%s reached %d/%d median %.1f max %.1f longestStill %.2f@%s watchdog %d relocs[%s]", T.name, #times,
		#list, times[(#times + 1) // 2] or -1, times[#times] or -1, worst, at, watch, table.concat(relocs, ",")))
end

task.spawn(function()
	for k = 1, RUNS do
		for _, T in PRESETS[PRESET] do
			run(T, KINDS)
			if RUNS > 1 then _G.__log[#_G.__log] = "run" .. k .. " " .. _G.__log[#_G.__log] end
		end
	end
	table.insert(_G.__log, "DONE")
end)
return "started " .. PRESET
