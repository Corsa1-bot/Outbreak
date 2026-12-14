-- END GAME (settings panel -> UI/EndGame confirm -> Services/Match.endEarly; decision vault/game.md 2026-12-14).
-- Ending a run early counts as dying right now, never better: the money a death would bank from your points, EXCEPT the
-- part of the 500 starting points you never spent (banked = min(Points held, points earned this run), earned incl.
-- Double Take = player attr RunGain), else start + END GAME at once would be free money. Rounds survived = rounds fully
-- cleared (workspace attr Cleared); mid-round the round's battle pass bonus (Market.Pass.XP.Round) is lost, as on a death.
-- Level kills and battle pass XP already earned were saved live and stay. Solo: the match ends. Co-op: you leave, the
-- team plays on (no host in a game server: anyone can go).
local Levels = require(script.Parent.Levels)
local Market = require(script.Parent.Market)

local EndGame = {
	ConfirmDelay = 3, -- s the confirm button counts down before it can be pressed
}

-- points: Points held now; gain: RunGain (points earned this run); round: workspace Round; cleared: workspace Cleared;
-- xpMult: the player's XP multiplier (1 or 2)
function EndGame.terms(points: number, gain: number, round: number, cleared: number, xpMult: number)
	points = math.max(0, math.floor(points))
	gain = math.max(0, math.floor(gain))
	local banked = math.min(points, gain)
	local money = math.floor(banked * Levels.MoneyPerPoint)
	return {
		money = money, -- $ banked now
		points = banked, -- the points that bank
		stake = math.floor(points * Levels.MoneyPerPoint) - money, -- $ a death would also have banked (unspent start points)
		rounds = math.max(0, cleared), -- ROUNDS SURVIVED on the results
		roundXP = if round > cleared then Market.Pass.XP.Round * xpMult else 0, -- battle pass XP the round in progress forfeits
		round = round,
	}
end

return EndGame
