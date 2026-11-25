-- Boss rounds: every `Every` rounds a Behemoth leads the horde. Tier = round / Every (1 at round 5, 2 at 10...).
local Boss = {}

Boss.Every = 5
Boss.Name = "BEHEMOTH"
Boss.Titles = { "THE BEHEMOTH", "BEHEMOTH, REBORN", "BEHEMOTH, UNCHAINED" } -- tier 4+ keeps the last one

-- Health = Base x Grow^(tier-1) x (1 + PerPlayer x (players-1)).
-- 2026-11-25 (user: needs more HP): 2800 -> 8500. Body damage per second at level I: Hornet ~340, Grinder ~500, Brigand ~560,
-- Arc Coil 3600 a shot; so ~20 s of steady fire from a wall gun, weak spot hits are x6. Pistol: weak spot 180, head 60, body 38.
-- 2026-11-25 (user, with the charge out): -15 %
Boss.Health = { Base = 7225, Grow = 1.8, PerPlayer = 0.75 }
Boss.CardTime = 4 -- BOSS ROUND title card before he comes in
Boss.HordeMult = 0.45 -- normal zombies that come with him (x the round's count)

Boss.Speed = { Walk = 10, Run = 16 } -- runs once a target is beyond RunFrom studs (and always when enraged)
Boss.RunFrom = 20
Boss.Commit = 4 -- seconds he sticks with a target before looking for a nearer one
Boss.Circle = { From = 14, To = 26, Offset = 6, Flip = 1.8 } -- between attacks he prowls round you instead of standing
-- the charge: paws the ground (a lane shows where), then a straight run; a wall at the end dazes him (your opening)
-- Off (user 2026-11-25: kept for something else later)
Boss.Charge = { On = false, Every = 8, EnragedEvery = 5, Min = 12, Max = 60, WindUp = 0.85, Speed = 34, Time = 1.6, Turn = 40, Damage = 60, Width = 5, Stun = 1.8 }
Boss.EnrageAt = 0.4 -- health fraction: roar, +25% speed, slams come faster
Boss.EnrageSpeed = 1.25

-- Damage is x (1 + 0.25 x (tier-1)).
Boss.Smash = { Damage = 70, Range = 9, Cone = 0.35, Cooldown = 1.6, WindUp = 0.85, Length = 1.7, ReachUp = 10 }
Boss.Slam = {
	Every = 5, -- seconds between slams, if someone is within Trigger
	EnragedEvery = 3.5,
	Trigger = 24,
	MinRange = 0, -- also slams on top of you if you hug him
	Lead = 0.55, -- aims this many seconds ahead of where you are running
	Crouch = 0.6, -- telegraph before take-off
	Air = 0.85,
	Land = 0.9, -- recovery after landing (he is open here)
	Radius = 16, -- damage falls off to 0 at the edge
	Damage = 45,
	ConcussRadius = 26,
	ConcussTime = 3.5,
}
Boss.Roar = 2.2
Boss.HitReactEvery = 0.2 -- flinch each time this fraction of health goes
Boss.WeakFlinch = 5 -- seconds between weak-spot flinches (1.5 kept him frozen)
Boss.WeakMult = 3 -- on top of the head multiplier, for the WeakSpot growth
Boss.HeadMult = 2 -- his head is huge, so plain head hits count less than a zombie's x4
Boss.Points = { Kill = 1000, Hit = 10, Weak = 20 }
Boss.Drop = "Legendary" -- guaranteed boost rarity on kill (plus a power-up)

return Boss
