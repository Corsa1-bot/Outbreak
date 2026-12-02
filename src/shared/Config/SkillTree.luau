-- The skill tree's layout and text (user 2026-12-02: design A, three columns climbing to a keystone). Design only for
-- now: the effects come in a later pass. Each branch: a core node, then tiers going up, the keystone at the top
-- (one keystone across all branches). A node costs 1 skill point, a keystone 2 (Services/Skills). Nodes: { Key, Name, Text, Tier (1 bottom .. 5 keystone), Col (-1 / 0 / 1 within
-- the branch), From = { keys it grows from } }. Synergies = dotted gold links between branches.
local function n(key, name, tier, col, from, text)
	return { Key = key, Name = name, Tier = tier, Col = col, From = from, Text = text }
end

return {
	-- REFUND (refund every skill point) is a Robux purchase. RefundProduct = the developer product id (Creator Dashboard >
	-- Monetization > Developer Products, 49 Robux); 0 = not set up yet: refunds are free in Studio / for admins only.
	RefundProduct = 0,
	RefundPrice = 49,
	AdminPoints = 100, -- extra skill points for admins (testing)
	Branches = {
		{
			Key = "Phantom",
			Name = "PHANTOM",
			Blurb = "Abilities and movement",
			Color = Color3.fromRGB(150, 124, 255),
			Nodes = {
				n("LightFeet", "LIGHT FEET", 1, 0, {}, "Move 6% faster, sprints and slides included."),
				n("Momentum", "MOMENTUM", 2, 0, { "LightFeet" }, "A kill during a slide or dash refunds half your ability cooldown."),
				n("Slipstream", "SLIPSTREAM", 3, -1, { "Momentum" }, "Your slide leaves a burning trail that hurts zombies."),
				n("Afterimage", "AFTERIMAGE", 3, 1, { "Momentum" }, "Dashing through zombies hits every one you pass."),
				n("GhostStep", "GHOST STEP", 4, 0, { "Slipstream", "Afterimage" }, "Your ability holds a second charge."),
				n("LoneWolf", "LONE WOLF", 5, 0, { "GhostStep" }, "KEYSTONE. Alone: +25% damage, -20% damage taken. In a party: -10% damage."),
			},
		},
		{
			Key = "Executioner",
			Name = "EXECUTIONER",
			Blurb = "Headshots and precision",
			Color = Color3.fromRGB(236, 112, 78),
			Nodes = {
				n("SteadyAim", "STEADY AIM", 1, 0, {}, "Aim in 15% faster, 15% less recoil."),
				n("Headhunter", "HEADHUNTER", 2, 0, { "SteadyAim" }, "Headshot kills stagger every zombie around it."),
				n("Overkill", "OVERKILL", 3, -1, { "Headhunter" }, "Damage past a kill carries into the next zombie in line."),
				n("Deadeye", "DEADEYE", 3, 1, { "Headhunter" }, "Boss weak spots take +50% damage."),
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
				n("ThickSkin", "THICK SKIN", 1, 0, {}, "+25 max health."),
				n("SecondWind", "SECOND WIND", 2, 0, { "ThickSkin" }, "Once per match, get back up on your own 3 s after going down."),
				n("FieldMedic", "FIELD MEDIC", 3, -1, { "SecondWind" }, "Revives take 40% less time and bring them back at full health."),
				n("Bulwark", "BULWARK", 3, 1, { "SecondWind" }, "Take 25% less damage from bosses."),
				n("Adrenaline", "ADRENALINE", 4, 0, { "FieldMedic", "Bulwark" }, "Below a quarter health you reload 30% and move 20% faster."),
				n("Unbreakable", "UNBREAKABLE", 5, 0, { "Adrenaline" }, "KEYSTONE. +50 max health, 10% slower."),
			},
		},
	},
	-- dotted gold links between branches (a bonus when you hold both ends)
	Synergies = {
		{ A = "Afterimage", B = "Overkill", Name = "CHAIN REACTION", Text = "Dash kills reload your gun." },
		{ A = "Deadeye", B = "FieldMedic", Name = "SPOTTER", Text = "Teammates you revive deal +50% to weak spots for 30 s." },
	},
}
