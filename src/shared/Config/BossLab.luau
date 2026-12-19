-- Map 3 (The Lab) bosses, one per 5 rounds (assets/design/Map3/PLAN.md decision 1): THE NIGHT GUARD (5, drops the
-- Access Code), THE CONTAINMENT CHIEF (10, out of the Rod Bay, drops the Reactor Rod), THE OVERGROWN (15, bursts from the
-- biggest tank, opens the Observatory stair), THE DIRECTOR (20, his last phase rips the reactor cables; drops the
-- Keycard), SUBJECT ZERO (25, the core giant: Services/LabCore's breakout, S3). Config/Boss merges these into Boss.Kinds
-- and picks them on Level1 attr Map = "Lab" (Boss.MapOrder.Lab).
-- Each runs a Map 2 boss's brain (Config/BossBlackwell: server module Zombie/Bosses/<Module>, client Boss/<Module>; same
-- timings + damage) in its OWN look (2026-12-19: Claude Design kits assets/design/Map3Bosses/lab-*-kit.js -> Build/
-- LabBossKit, ModelKey below), its own BossPose STYLE and its own ability looks (client kind branches on BossKind).
-- Health = Config/Boss.Health by tier x HealthMult.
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

-- ROUND 5: the facility's night guard: riot armour, a torch in his left fist, a telescoping shock baton in his right.
-- The Orderly's brain: the throw is his BATON (Throw.Prop: he keeps it in his fist, throws a copy, one-handed clip
-- ThrowBaton; the torch beam sweeps the lane and locks on), then the lunge. Hit box + flight height for a baton.
local guardThrow = table.clone(Blackwell.Kinds.Orderly.Throw)
guardThrow.Prop, guardThrow.Clip, guardThrow.Half, guardThrow.Height = "Baton", "ThrowBaton", Vector3.new(1.6, 1.6, 2.2), 3.2
K.NightGuard = from("Orderly", {
	Titles = { "THE NIGHT GUARD" }, HealthMult = 1.2, Light = Color3.fromRGB(150, 200, 255), ModelKey = "NightGuardBoss", Throw = guardThrow,
})

-- ROUND 10: the keeper of the Rod Bay in his inflated hazmat command suit, a cattle prod in his right fist, the amber
-- containment beacon on his air pack. The Head Doctor's brain: the syringe volleys are ARC BALLS off the prod that leave
-- static fields, his call is the CONTAINMENT SIREN (the beacon spins) and brings Containment zombies instead of Nurses.
local chief = table.clone(Blackwell.Kinds.HeadDoctor.Nurses)
chief.Kind = "Containment"
K.ContainmentChief = from("HeadDoctor", {
	Titles = { "THE CONTAINMENT CHIEF" }, HealthMult = 1.4, Light = Color3.fromRGB(255, 190, 110), Nurses = chief,
	ModelKey = "ContainmentChiefBoss",
})

-- ROUND 15: the specimen grown too big for the biggest tank: wet skin stretched see-through over the spore heart, snapped
-- feeding tubes, a fungal club arm. The Patient's brain (lights out, hunts by sound, pounce): it VENTS toxic gas from
-- its sacs + tube ends as the lights go, drips and leaks gas while it hunts.
K.Overgrown = from("Patient", {
	Titles = { "THE OVERGROWN" }, HealthMult = 1.25, Light = Color3.fromRGB(190, 255, 120), ModelKey = "OvergrownBoss",
})

-- ROUND 20: the Director, wired into his lab: long lab coat, a crown of spine-harness cables, the reactor implant in
-- his chest, a ripped-out reactor cable as his club (KeyClub) and a coiled cable + grab clamp as his hook (KeyRing).
-- The Warden's brain: containment shutters (gates), the cable hook, the electric shockwave. His phase 3 (model attr
-- Phase = 3) = he rips the reactor cables: Services/Lab cuts the power to backup (LabPower "cut") and clamp 2 snaps.
-- (TODO: P1 behind glass needs Lab hooks.)
K.Director = from("Warden", {
	Titles = { "THE DIRECTOR" }, HealthMult = 1.55, Light = Color3.fromRGB(150, 235, 255), ModelKey = "DirectorBoss",
})

-- ROUND 25: SUBJECT ZERO, the core giant. External = Services/LabCore (S3) runs the breakout fight when it is there
-- (Services/Lab hands the round to it); without it this stand-in (a huge Behemoth) is spawned so the chain still ends.
K.SubjectZero = {
	Titles = { "SUBJECT ZERO" }, External = true, Stand = "Behemoth", Scale = 2.2, HealthMult = 2.2,
	Light = Color3.fromRGB(120, 232, 255), Weather = "quake",
}

return {
	Kinds = K,
	Order = { "NightGuard", "ContainmentChief", "Overgrown", "Director", "SubjectZero" },
	-- the Map 2 boss whose clips each one borrows (Modules/BossPose gives each its own STYLE)
	PoseAs = { NightGuard = "Orderly", ContainmentChief = "HeadDoctor", Overgrown = "Patient", Director = "Warden" },
}
