-- Player footsteps (World/Footsteps), replacing Roblox's default run loop. Three styles to pick from by ear
-- (user 2026-12-02: "add player steps ... give me 3 samples to choose from"); the admin panel's STEPS + buttons set
-- workspace attr StepStyle for the whole server. Default = the style in use until one is chosen.
-- Research (agent, 2026-12-02): steps by distance, not a timer; walk ~2 steps/s, sprint ~2.9, crouch ~1.4; own steps 2D,
-- other players 3D; quiet under the guns so the horde stays audible; landing heavier (World/JumpSounds).
return {
	Default = "Boots",
	-- studs per step at each state (Config/Movement: sprint x1.45, crouch x0.55 of the walk speed)
	-- Sprint was 9 = 2.3 steps/s at today's 21 studs/s (the base speed came down to 14.5 since): too slow for the ground
	-- going by (user 2026-12-16: "the boots dont match up in time with actual player speed") -> 2.8 steps/s.
	-- Still a jog (same day: "walking boots is ok but when running boots noise isnt matching up to running pace"): a run
	-- takes shorter, quicker steps than the walk's 1.9 a second -> 3.5 steps/s. FX/Others' running legs use it too.
	Stride = { Walk = 7.5, Sprint = 6, Crouch = 5 },
	-- volume x by state
	Volume = { Walk = 0.7, Sprint = 1, Crouch = 0.4 },
	MinSpeed = 3, -- studs/s: below this no steps
	OthersFar = 70, -- other players' steps carry this far (3D)
	Styles = {
		-- A. clean boots: a dry heel-toe on hard floor, almost no cloth. Tight, neutral, arcade.
		Boots = { Label = "A  BOOTS", Step = "StepBoots" },
		-- B. heavy tactical: a firmer, lower boot with a gritty scuff and a cloth/gear layer that gets louder sprinting.
		Tactical = { Label = "B  TACTICAL", Step = "StepTactical", Layer = "StepGear", LayerSprint = 1, LayerWalk = 0.45 },
		-- C. quiet scuff: soft, short, gritty steps of rubber soles on dirt and concrete, very low in the mix.
		Scuff = { Label = "C  SCUFF", Step = "StepScuff", Layer = "StepCloth", LayerSprint = 0.6, LayerWalk = 0.25 },
	},
}
