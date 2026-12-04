-- Round pacing (BO1/BO2 style). r = round, n = players.
local Rounds = {}

Rounds.MaxAlive = 24
-- join -> the round-1 Start event: the spawn fly-in hands control back at join + ~2.4 s (client Camera/SpawnCam), then a
-- ~1.5 s quiet beat before the radio comm (the client also waits for the fly-in + RoundIntro AFTER_CAM if it runs late)
Rounds.FirstDelay = 3.9
-- round-end flow (contract): banner times in seconds; the upgrade pick itself is Config.Upgrades.PickTime
Rounds.SurvivedTime = 2
Rounds.ChosenTime = 2
Rounds.StartTime = 2.5
-- round 1 only, instead of StartTime: the Evac Command radio call (6.7 s), then the ROUND 1 reveal (hits at 7.1,
-- gone ~10.2) (client UI/RoundIntro); FirstSpawnGap counts from the end of it
Rounds.IntroTime = 10.2
-- (user 2026-12-03: "as each round starts give a few seconds before zombies spawn") quiet seconds after the round
-- banner / round-1 intro / boss card before the first zombie; boss summons wait too. ZombiesLeft shows meanwhile.
Rounds.SpawnGap = 4
-- round 1 gets longer to settle in after the intro (user 2026-12-03: "zombies initial spawn is still too quick for
-- round 1"), then 1.7 s sooner (user 2026-12-03: "have zombies start coming in 1.7s earlier"): counted from the end of
-- the intro; join -> first zombie ~ FirstDelay + IntroTime + FirstSpawnGap = ~22.4 s (ROUND 1 hit -> first zombie ~11.4 s)
Rounds.FirstSpawnGap = 8.3

local SOLO = { 6, 8, 13, 18, 24, 27, 28, 28, 29 }

-- Zombie base health: +40 a round to round 9, then a growing percentage that TAPERS (user 2026-12-02: "later rounds the
-- zombies get a bit too strong ... slow the percentages down"): +10% at round 10, 0.35 points less each round after,
-- never under +3%. Round 20 ~1,000 HP, 30 ~1,570, 40 ~2,110 (was 1,090 / 2,830 / 7,340 at a flat 10%).
-- Pistol (30 x torso 1.25): round 1 = 3 body shots / 1 headshot, round 5 = 7 body shots / 2 headshots.
function Rounds.health(r: number): number
	if r < 10 then
		return 100 + 40 * (r - 1)
	end
	local h = 420
	for k = 10, r do
		h *= 1 + math.max(0.03, 0.10 - 0.0035 * (k - 10))
	end
	return math.floor(h)
end

-- zombies per round = the solo count x the number of players (user 2026-12-03: "if its duo then double the zombies")
function Rounds.count(r: number, n: number): number
	local solo = if r < 10 then SOLO[r] else 24 + math.floor(0.09 * r * r)
	return solo * math.max(1, n)
end

-- how many can be up at once: 24 solo, +8 per extra player (the total above still spawns, just over time)
function Rounds.maxAlive(n: number): number
	return Rounds.MaxAlive + 8 * math.max(0, n - 1)
end

function Rounds.spawnDelay(r: number): number
	return math.max(0.5, 2 - 0.15 * (r - 1))
end

-- Co-op swarm (user 2026-12-04: "zombies don't spawn in fast enough when playing quads ... they don't swarm enough for
-- the early rounds"): #512 multiplied the count by players but kept one zombie per spawnDelay, so a quad round 1 (24)
-- trickled in over 48 s. Now a group of one per player spawns together at different windows, then spawnDelay, never
-- under GroupGap per zombie: quad round 1 = 4 every 2 s (24 in ~12 s), quad round 11+ = 4 a second. Solo unchanged.
Rounds.GroupGap = 0.25

function Rounds.groupSize(n: number): number
	return math.max(1, n)
end

function Rounds.groupDelay(r: number, group: number): number
	return math.max(Rounds.spawnDelay(r), Rounds.GroupGap * group)
end

-- Pick "Walk" / "Jog" / "Sprint" for a walker this round.
-- The bunker breach (Services/Bunker, user 2026-12-04 "zombies begin coming very fast spawn for that round"): the rest
-- of that round gets Extra more zombies per player, spawn gaps x DelayMult and AliveAdd more on the map at once.
Rounds.Rush = { Extra = 6, DelayMult = 0.3, AliveAdd = 8 }

function Rounds.speed(r: number): string
	local roll = math.random()
	if r >= 8 and roll < math.min(0.8, 0.3 + 0.1 * (r - 8)) then
		return "Sprint"
	end
	if r >= 4 and roll < math.min(0.9, 0.25 * (r - 3)) then
		return "Jog"
	end
	return "Walk"
end

return Rounds
