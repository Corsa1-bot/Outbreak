-- Boss rounds: every `Every` rounds a Behemoth leads the horde. Tier = round / Every (1 at round 5, 2 at 10...).
local Boss = {}

Boss.Every = 5
Boss.Name = "BEHEMOTH"
Boss.Titles = { "THE BEHEMOTH", "BEHEMOTH, REBORN", "BEHEMOTH, UNCHAINED" } -- tier 4+ keeps the last one

-- Health = Base x Grow^(tier-1) x (1 + PerPlayer x (players-1)).
-- Pistol per shot: weak spot 180, head 60, body ~38. Round 5 solo = ~75 body shots or ~16 weak-spot hits
-- (a round's 88 rounds + knife 150/slash), 4 players = 3.25x with 4 guns. Round 10 = x1.8, 15 = x3.2.
Boss.Health = { Base = 2800, Grow = 1.8, PerPlayer = 0.75 }
Boss.CardTime = 4 -- BOSS ROUND title card before he comes in
Boss.HordeMult = 0.45 -- normal zombies that come with him (x the round's count)

Boss.Speed = { Walk = 7, Run = 12 } -- runs once a target is beyond RunFrom studs (and always when enraged)
Boss.RunFrom = 26
Boss.EnrageAt = 0.4 -- health fraction: roar, +25% speed, slams come faster
Boss.EnrageSpeed = 1.25

-- Damage is x (1 + 0.25 x (tier-1)).
Boss.Smash = { Damage = 70, Range = 9, Cone = 0.35, Cooldown = 2.4, WindUp = 0.85, Length = 1.7 }
Boss.Slam = {
	Every = 5, -- seconds between slams, if someone is within Trigger
	EnragedEvery = 3.5,
	Trigger = 24,
	MinRange = 0, -- also slams on top of you if you hug him
	Crouch = 0.6, -- telegraph before take-off
	Air = 0.85,
	Land = 0.9, -- recovery after landing (he is open here)
	Radius = 16, -- damage falls off to 0 at the edge
	Damage = 45,
	ConcussRadius = 26,
	ConcussTime = 3.5,
}
Boss.Roar = 2.2
Boss.HitReactEvery = 0.12 -- flinch each time this fraction of health goes
Boss.WeakMult = 3 -- on top of the head multiplier, for the WeakSpot growth
Boss.HeadMult = 2 -- his head is huge, so plain head hits count less than a zombie's x4
Boss.Points = { Kill = 1000, Hit = 10, Weak = 20 }
Boss.Drop = "Legendary" -- guaranteed boost rarity on kill (plus a power-up)

return Boss
