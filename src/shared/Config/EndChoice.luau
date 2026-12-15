-- The global ESCAPE / ENDLESS choice (user 2026-12-14: "the escape choice is a global UI across all maps as all maps
-- will have an endless mode"). Server Services/EndChoice, client UI/EndChoice; a map opens it with EndChoice.open.
-- THE VOTE RULE: every player in the match (Survivors, downed and dead included) gets the screen and one vote they can
-- change until it closes; it closes after VoteTime s or as soon as everyone has voted. More ESCAPE votes than ENDLESS
-- = ESCAPE; more ENDLESS = ENDLESS; a TIE (0-0 included: nobody voted) = ESCAPE, the run's goal.
-- While it is open the horde holds still (Services/Freeze, as the admin freeze: no spawns, no damage).
-- ENDLESS: the match goes on as usual; every round cleared after the choice pays its battle pass XP x EndlessXPMult
-- (the round bonus + boss kills; Match / Zombie/Damage ask EndChoice.xpMult()).
local EndChoice = {}

EndChoice.VoteTime = 20
EndChoice.EndlessXPMult = 1.25
-- ESCAPE won at a round break: the next round waits at most this long for the escape sequence to win the run
-- (Last Stop's heli has its own safety win well inside this; a dev "open" on another map has no sequence)
EndChoice.EscapeHoldMax = 240
EndChoice.Defaults = {
	Title = "THE WAY OUT IS OPEN",
	EscapeLabel = "ESCAPE",
	EscapeDesc = "CALL THE HELICOPTER AND END THE RUN",
	EndlessLabel = "ENDLESS",
	EndlessDesc = "KEEP FIGHTING FOR MORE XP",
}

-- the vote rule (pure: checked offline, lune run tools/tests/end_choice.luau)
function EndChoice.result(escape: number, endless: number): string
	return if endless > escape then "endless" else "escape"
end

return EndChoice
