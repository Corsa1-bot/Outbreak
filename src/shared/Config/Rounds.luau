-- Round pacing (BO1/BO2 style). r = round, n = players.
local Rounds = {}

Rounds.MaxAlive = 24
Rounds.FirstDelay = 3
-- round-end flow (contract): banner times in seconds; the upgrade pick itself is Config.Upgrades.PickTime
Rounds.SurvivedTime = 2
Rounds.ChosenTime = 2
Rounds.StartTime = 2.5

local SOLO = { 6, 8, 13, 18, 24, 27, 28, 28, 29 }

-- Zombie base health: +40 a round to round 9, then +10% a round (every round is a bit tougher,
-- so damage upgrades matter). Pistol (30 x torso 1.25): round 1 = 3 body shots / 1 headshot,
-- round 5 = 7 body shots / 2 headshots.
function Rounds.health(r: number): number
	if r < 10 then
		return 100 + 40 * (r - 1)
	end
	return math.floor(420 * 1.1 ^ (r - 9))
end

function Rounds.count(r: number, n: number): number
	if r < 10 then
		return math.floor(SOLO[r] * (1 + 0.5 * (n - 1)))
	end
	if n <= 1 then
		return 24 + math.floor(0.09 * r * r)
	end
	return 24 + math.floor((n - 1) * 0.18 * r * r)
end

function Rounds.spawnDelay(r: number): number
	return math.max(0.5, 2 - 0.15 * (r - 1))
end

-- Pick "Walk" / "Jog" / "Sprint" for a walker this round.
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
