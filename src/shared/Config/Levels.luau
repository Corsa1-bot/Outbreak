-- Saved progression.
local Levels = {}

Levels.MoneyPerPoint = 0.1

function Levels.killsGoal(level: number): number
	return 25 * level
end

return Levels
