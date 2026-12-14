-- REVIVE after death for Robux (user 2026-12-14: "add a REVIVE option after death for robux"; Services/Revive,
-- client UI/ReviveOffer). Dead in a match (or everyone down = the team wiped) -> a gold REVIVE button; buying it puts
-- you back on your feet near a teammate (or the map's spawn), full health, guns refilled, points + perks kept.
-- The price climbs per match: 1st, 2nd, 3rd revive. Max 3 per match.
return {
	-- Developer product ids, one per price step: Creator Dashboard > (the experience) > Monetization > Developer Products
	-- > Create: "Revive" 49 R$, "Revive II" 99 R$, "Revive III" 149 R$; paste each id here. 0 = not set up yet: the
	-- revive is free in Studio and for admins only (like Config/SkillTree.RefundProduct), nobody else sees a price.
	Products = { 0, 0, 0 },
	Prices = { 49, 99, 149 }, -- the button label; must match the products' prices on the dashboard
	Max = 3, -- revives per player per match
	HoldTime = 7, -- everyone down / dead: seconds the game over waits for a revive ("REVIVE TO CONTINUE"; user: 12 "too long")
	Protect = 3, -- seconds of spawn protection (ForceField: Survivors.hurt ignores the hits)
	PushRadius = 12, -- zombies this close to the revive spot are shoved out to PushTo and dazed
	PushTo = 16,
	Daze = 2, -- seconds those zombies stand still (Brain: StunnedUntil)
}
