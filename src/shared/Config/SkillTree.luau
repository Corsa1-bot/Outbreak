-- The skill tree's layout and text (user 2026-12-02: design A, three columns climbing to a keystone). Design only for
-- now: the effects come in a later pass. Each branch: a core node, then tiers going up, the keystone at the top
-- (one keystone across all branches). Nodes: { Key, Name, Text, Tier (1 bottom .. 5 keystone), Col (-1 / 0 / 1 within
-- the branch), From = { keys it grows from } }. Synergies = dotted gold links between branches.
local function n(key, name, tier, col, from, text)
	return { Key = key, Name = name, Tier = tier, Col = col, From = from, Text = text }
end

return {
	Branches = {
		{
			Key = "Phantom",
			Name = "PHANTOM",
			Blurb = "Abilities and movement",
			Color = Color3.fromRGB(150, 124, 255),
			Nodes = {
				n("LightFeet", "LIGHT FEET", 1, 0, {}, "Sprint and slide a little faster."),
				n("Momentum", "MOMENTUM", 2, 0, { "LightFeet" }, "A kill during a slide or dash refunds half your ability cooldown."),
				n("Slipstream", "SLIPSTREAM", 3, -1, { "Momentum" }, "Your slide leaves a burning trail behind it."),
				n("Afterimage", "AFTERIMAGE", 3, 1, { "Momentum" }, "Dashing through zombies hits every one you pass."),
				n("GhostStep", "GHOST STEP", 4, 0, { "Slipstream", "Afterimage" }, "Your ability holds a second charge."),
				n("LoneWolf", "LONE WOLF", 5, 0, { "GhostStep" }, "KEYSTONE. Much stronger when you play alone, weaker in a party."),
			},
		},
		{
			Key = "Executioner",
			Name = "EXECUTIONER",
			Blurb = "Headshots and precision",
			Color = Color3.fromRGB(236, 112, 78),
			Nodes = {
				n("SteadyAim", "STEADY AIM", 1, 0, {}, "Aim in faster and recoil settles sooner."),
				n("Headhunter", "HEADHUNTER", 2, 0, { "SteadyAim" }, "Headshot kills pop the head and stagger zombies near it."),
				n("Overkill", "OVERKILL", 3, -1, { "Headhunter" }, "Damage past a kill carries into the next zombie in line."),
				n("Deadeye", "DEADEYE", 3, 1, { "Headhunter" }, "Boss weak spots glow brighter and take more damage."),
				n("FinalWord", "FINAL WORD", 4, 0, { "Overkill", "Deadeye" }, "The last bullet in every magazine hits twice as hard."),
				n("GlassCannon", "GLASS CANNON", 5, 0, { "FinalWord" }, "KEYSTONE. +40% damage, -40% max health."),
			},
		},
		{
			Key = "Juggernaut",
			Name = "JUGGERNAUT",
			Blurb = "Toughness, revives and bosses",
			Color = Color3.fromRGB(70, 190, 150),
			Nodes = {
				n("ThickSkin", "THICK SKIN", 1, 0, {}, "More max health."),
				n("SecondWind", "SECOND WIND", 2, 0, { "ThickSkin" }, "Get yourself back up once per match."),
				n("FieldMedic", "FIELD MEDIC", 3, -1, { "SecondWind" }, "Revive teammates faster and heal them as they stand."),
				n("Bulwark", "BULWARK", 3, 1, { "SecondWind" }, "Take less damage from bosses."),
				n("Adrenaline", "ADRENALINE", 4, 0, { "FieldMedic", "Bulwark" }, "Below a quarter health you reload and sprint faster."),
				n("Unbreakable", "UNBREAKABLE", 5, 0, { "Adrenaline" }, "KEYSTONE. +50% max health, but you move slower."),
			},
		},
	},
	-- dotted gold links between branches (a bonus when you hold both ends)
	Synergies = {
		{ A = "Afterimage", B = "Overkill", Name = "CHAIN REACTION", Text = "Dash kills reload your gun." },
		{ A = "Deadeye", B = "FieldMedic", Name = "SPOTTER", Text = "Teammates you revive see weak spots too." },
	},
}
