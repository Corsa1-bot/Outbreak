-- The Last Stop evac's ONE shared climb (user 2026-12-15: "just have the single cutscene when 1 player gets on
-- helicopter and its just 1 players pov on the ladder not all"). Pure state, no engine calls: Services/EvacHeli drives
-- it, tools/tests/evac_climb.luau checks it offline (lune run).
--   The FIRST player to use the ladder is the climber; every player in the match watches that one climb from the
--   climber's POV, nobody else can board after it starts, and when it ends (its timer, or the climber skipping it if
--   they had seen it before) EVERYONE counts as boarded, once. The climber leaving mid-climb changes nothing.
local EvacClimb = {}

export type State = {
	by: any?, -- the climber (a Player in the game; any value offline)
	start: number?, -- server time the climb started
	skippable: boolean, -- the climber had seen it before
	viewers: { any }, -- everyone who plays it (the climber included)
	done: boolean,
}

function EvacClimb.new(): State
	return { by = nil, start = nil, skippable = false, viewers = {}, done = false }
end

-- the ladder can take a climber (nobody has used it yet)
function EvacClimb.canBoard(s: State): boolean
	return s.by == nil
end

-- the first climber starts the climb for everyone in `viewers` (the climber is added if missing). False = taken.
function EvacClimb.begin(s: State, climber: any, viewers: { any }, start: number, skippable: boolean): boolean
	if s.by ~= nil then
		return false
	end
	s.by, s.start, s.skippable, s.done = climber, start, skippable == true, false
	s.viewers = {}
	local has = false
	for _, v in viewers do
		table.insert(s.viewers, v)
		has = has or v == climber
	end
	if not has then
		table.insert(s.viewers, climber)
	end
	return true
end

function EvacClimb.running(s: State): boolean
	return s.by ~= nil and not s.done
end

-- a "CutDone" from `who` at server time `t`: only the climber, only if they could skip, not in the first minSkip s
function EvacClimb.canSkip(s: State, who: any, t: number, minSkip: number): boolean
	return EvacClimb.running(s) and who == s.by and s.skippable and t - (s.start :: number) >= minSkip
end

-- the climb is over: true the first time only (everyone boards -> the heli leaves -> the win, once)
function EvacClimb.finish(s: State): boolean
	if not EvacClimb.running(s) then
		return false
	end
	s.done = true
	return true
end

-- the BoardWait safety (Config/EvacHeli, nobody climbed in time): "none" while / after a climb (its own end leaves),
-- "win" when nobody ever climbed
function EvacClimb.safety(s: State): string
	if s.by ~= nil then
		return "none"
	end
	return "win"
end

return EvacClimb
