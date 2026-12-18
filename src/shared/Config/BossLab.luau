-- Map 3 (The Lab) bosses, one per 5 rounds (assets/design/Map3/PLAN.md decision 1): THE NIGHT GUARD (5, drops the
-- Access Code), THE CONTAINMENT CHIEF (10, out of the Rod Bay, drops the Reactor Rod), THE OVERGROWN (15, bursts from the
-- biggest tank, opens the Observatory stair), THE DIRECTOR (20, his last phase rips the reactor cables; drops the
-- Keycard), SUBJECT ZERO (25, the core giant: Services/LabCore's breakout, S3). Config/Boss merges these into Boss.Kinds
-- and picks them on Level1 attr Map = "Lab" (Boss.MapOrder.Lab).
-- STAND-INS (TODO, a later task: each its own look + abilities, assets/design/Map3/PLAN.md): each copies a Map 2 boss
-- (Config/BossBlackwell: model, server module Zombie/Bosses/<Module>, client Boss/<Module>, BossPose style via the alias
-- in Modules/BossPose) with its own name, title, health and drop. Health = Config/Boss.Health by tier x HealthMult.
local Blackwell = require(script.Parent.BossBlackwell)

local K = {}

local function from(base: string, over: { [string]: any })
	local k = table.clone(Blackwell.Kinds[base])
	for key, v in over do
		k[key] = v
	end
	k.As = base -- (the Map 2 boss it stands in as)
	return k
end

-- ROUND 5: the facility's night guard (TODO own look: riot vest, torch, baton). Stands in as the Orderly (throw + lunge).
K.NightGuard = from("Orderly", { Titles = { "THE NIGHT GUARD" }, HealthMult = 1.2, Light = Color3.fromRGB(255, 214, 150) })

-- ROUND 10: the keeper of the Rod Bay (TODO own look: hazmat command suit, cattle prod). Stands in as the Head Doctor:
-- his syringes + his call, which brings Containment zombies (Config/Zombies, Map 3) instead of Nurses.
local chief = table.clone(Blackwell.Kinds.HeadDoctor.Nurses)
chief.Kind = "Containment"
K.ContainmentChief = from("HeadDoctor", {
	Titles = { "THE CONTAINMENT CHIEF" }, HealthMult = 1.4, Light = Color3.fromRGB(150, 255, 200), Nurses = chief,
})

-- ROUND 15: the specimen in the biggest tank (TODO own look: wet, see-through, feeding tubes; toxic gas). Stands in as the
-- Patient (lights out, hunts by sound).
K.Overgrown = from("Patient", { Titles = { "THE OVERGROWN" }, HealthMult = 1.25, Light = Color3.fromRGB(190, 255, 170) })

-- ROUND 20: the Director (TODO own look + P1 behind glass / P2 Patient Zero leaps / P3 cable rip). Stands in as the
-- Warden (gates, chain hook, shockwave). His phase 3 (model attr Phase = 3) = he rips the reactor cables: Services/Lab
-- cuts the power to backup (LabPower "cut") and clamp 2 snaps.
K.Director = from("Warden", { Titles = { "THE DIRECTOR" }, HealthMult = 1.55, Light = Color3.fromRGB(220, 235, 255) })

-- ROUND 25: SUBJECT ZERO, the core giant. External = Services/LabCore (S3) runs the breakout fight when it is there
-- (Services/Lab hands the round to it); without it this stand-in (a huge Behemoth) is spawned so the chain still ends.
K.SubjectZero = {
	Titles = { "SUBJECT ZERO" }, External = true, Stand = "Behemoth", Scale = 2.2, HealthMult = 2.2,
	Light = Color3.fromRGB(120, 232, 255), Weather = "quake",
}

return {
	Kinds = K,
	Order = { "NightGuard", "ContainmentChief", "Overgrown", "Director", "SubjectZero" },
	-- the BossPose style each stands in with (Modules/BossPose aliases them)
	PoseAs = { NightGuard = "Orderly", ContainmentChief = "HeadDoctor", Overgrown = "Patient", Director = "Warden" },
}
