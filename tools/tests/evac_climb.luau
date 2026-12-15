-- lune run tools/tests/evac_climb.luau
-- The Last Stop evac's one shared climb (src/server/Services/EvacClimb, driven by Services/EvacHeli): first climber
-- only, everyone watches, the climber's skip only when seen, everyone boards once, the climber leaving changes nothing.
local process = require("@lune/process")
local Climb = require("../../src/server/Services/EvacClimb")

local failed, passed = 0, 0
local function check(name, cond, detail)
	if cond then
		passed += 1
		print("PASS " .. name)
	else
		failed += 1
		print("FAIL " .. name .. (detail and ("  (" .. tostring(detail) .. ")") or ""))
	end
end

-- a tiny model of EvacHeli's use: board(p) at time t, the timer at start + CutTime, CutDone remotes, the leave count
local CUT, MIN = 12.6, 1
local function match(players)
	local m = { s = Climb.new(), leaves = 0, prompt = true, viewers = {} }
	function m.board(p, t, seen)
		if not m.prompt or not Climb.canBoard(m.s) then
			return false
		end
		local ok = Climb.begin(m.s, p, players, t + 0.15, seen)
		if ok then
			m.prompt = false
			m.viewers = m.s.viewers
		end
		return ok
	end
	function m.done()
		if Climb.finish(m.s) then
			m.leaves += 1
		end
	end
	function m.remote(p, t)
		if Climb.canSkip(m.s, p, t, MIN) then
			m.done()
		end
	end
	return m
end

do -- solo: the same as before (one climber, one viewer, the timer ends it, one leave)
	local m = match({ "A" })
	check("solo board", m.board("A", 100, false))
	check("solo viewers = climber", #m.viewers == 1 and m.viewers[1] == "A")
	m.remote("A", 103) -- never seen: the skip is refused
	check("solo unseen skip refused", m.leaves == 0 and Climb.running(m.s))
	m.done() -- the timer
	check("solo one leave", m.leaves == 1)
	m.done()
	check("solo timer twice still one leave", m.leaves == 1)
end

do -- 3 players: the first climber wins the ladder, everyone watches, the second press is refused
	local m = match({ "A", "B", "C" })
	check("first board", m.board("B", 50, false))
	check("second board refused", not m.board("A", 50.2, true))
	check("climber is B", m.s.by == "B")
	check("everyone watches", #m.viewers == 3)
	m.remote("A", 55) -- a viewer can't end it for everyone
	m.remote("C", 55)
	check("viewers can't skip", m.leaves == 0 and Climb.running(m.s))
	m.done()
	check("all boarded once", m.leaves == 1 and not Climb.running(m.s))
	check("board after the climb refused", not m.board("C", 70, true))
end

do -- the climber had seen it: their skip ends it (after the min), then the timer is a no-op
	local m = match({ "A", "B" })
	m.board("A", 10, true)
	m.remote("A", 10.5) -- too early (< MIN after the start at 10.15)
	check("early skip ignored", m.leaves == 0)
	m.remote("A", 12)
	check("climber skip boards everyone", m.leaves == 1)
	m.done()
	check("timer after skip: no 2nd leave", m.leaves == 1)
end

do -- the climber leaves mid-climb: the climb still finishes and the win stands
	local m = match({ "A", "B" })
	m.board("A", 0, false)
	-- (PlayerRemoving: EvacHeli does nothing while running)
	check("running after climber left", Climb.running(m.s))
	m.done()
	check("win stands after climber left", m.leaves == 1)
end

do -- the climber not in the roster (late join edge): still a viewer
	local s = Climb.new()
	Climb.begin(s, "Z", { "A" }, 0, false)
	check("climber added to viewers", #s.viewers == 2 and s.viewers[2] == "Z")
end

do -- the 90 s safety: nobody climbed = win; during / after a climb = none (the climb's end leaves)
	local s = Climb.new()
	check("safety nobody = win", Climb.safety(s) == "win")
	Climb.begin(s, "A", { "A" }, 0, false)
	check("safety while climbing = none", Climb.safety(s) == "none")
	Climb.finish(s)
	check("safety after = none", Climb.safety(s) == "none")
end

print(("%d passed, %d failed"):format(passed, failed))
process.exit(if failed > 0 then 1 else 0)
