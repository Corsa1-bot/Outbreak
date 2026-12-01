-- Player abilities (user 2026-12-01): one picked on the Customise screen (Config/Shop Abilities, Slot "Ability", attr
-- StartAbility), fired with the Ability key (Settings KeyAbility, default C). Slide and Dash are client movement
-- (Combat/Ability); Ground Slam and Scream are the bosses' moves made smaller (the Behemoth's slam, THE HOLLOW's howl):
-- the client plays them, the server checks the cooldown and hurts / staggers the zombies (Services/Abilities).
return {
	Slide = {
		Name = "SLIDE",
		Cooldown = 1.1,
		Time = 0.9, -- s gliding
		Boost = 1.45, -- x the speed you had (at least a sprint)
		EndShare = 0.42, -- of the start speed left when it hands back to running
		Drop = 1.75, -- studs the eye drops
	},
	Dash = {
		Name = "DASH",
		Cooldown = 2.4,
		Time = 0.24,
		Distance = 16, -- studs, any direction you hold (forward if none), in the air too
	},
	GroundSlam = {
		Name = "GROUND SLAM",
		Cooldown = 10,
		Hop = 46, -- up-speed off the ground when it starts grounded (studs/s)
		Hang = 0.32, -- s rising before it drives down (~6 studs up)
		Drop = 110, -- down-speed into the floor
		Radius = 14, -- the boss's is 16+ (and it concusses: this one never touches players)
		Damage = 240, -- at the centre, half at the edge
		Knock = 38, -- studs/s thrown out from the centre (+ a little up)
		Stun = 1.2, -- s staggered
	},
	Scream = {
		Name = "SCREAM",
		Cooldown = 16,
		Release = 0.45, -- the breath in before the blast
		Time = 2.9, -- s the whole move (you move slowly meanwhile); 1.4 + 1.5 so it lasts as long as the voice (user 2026-12-01)
		Radius = 24, -- THE HOLLOW's reaches 30
		Damage = 70, -- at the centre, half at the edge
		Stun = 2.8, -- (the first blast) s staggered at least
		-- the roar keeps working where you look (user 2026-12-02): every Pulse s while it lasts, zombies in a Cone
		-- (half-angle, degrees) in front of you within Radius are hit (damage once each) and stay stunned until After s
		-- past the end of the scream
		Pulse = 0.25,
		Cone = 55,
		After = 3,
	},
}
