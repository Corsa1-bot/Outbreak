-- Customise screen (UI/Customize) + unlocks (Services/Shop). Money is the saved currency (PlayerData Money).
-- Buy once, keep forever: every item shows a gold price banner until it is owned. Price 0 = owned by everyone.
-- Starter: Slot "Gun" = the gun you spawn with (slot 1), Slot "Knife" = what sits in the knife slot (slot 3).
-- The server sets player attrs StartGun / StartKnife; a key not built yet in Config/Weapons falls back to the default.
-- Abilities: bought once, then one equipped at a time (Slot "Ability"; "None" = nothing on the key). Config/Abilities.
return {
	-- given once to every admin (Services/Admin.is) on their first join after this shipped
	AdminGrant = 100000,

	Defaults = { Gun = "Pistol", Knife = "Knife", Ability = "None" },

	-- in screen order: guns first, then knives
	Starters = {
		{ Key = "Pistol", Slot = "Gun", Price = 0, Name = "PISTOL", Blurb = "9mm sidearm. Reliable, cheap ammo." },
		{ Key = "Vandal", Slot = "Gun", Price = 7500, Name = "VANDAL", Blurb = "Full-auto machine pistol with a wire stock." },
		{ Key = "Sovereign", Slot = "Gun", Price = 15000, Name = "SOVEREIGN", Blurb = ".50 hand cannon. Seven rounds, huge hits." },
		{ Key = "Knife", Slot = "Knife", Price = 0, Name = "KNIFE", Blurb = "Standard combat knife." },
		{ Key = "Karambit", Slot = "Knife", Price = 5000, Name = "KARAMBIT", Blurb = "Hooked claw blade with a finger ring: fast ripping cuts." },
		{ Key = "Hawk", Slot = "Knife", Price = 9000, Name = "HAWK", Blurb = "Tomahawk: slower chops that hit harder." },
	},

	Abilities = {
		{ Key = "Slide", Slot = "Ability", Price = 8000, Name = "SLIDE", Blurb = "A low, fast slide along the floor." },
		{ Key = "Dash", Slot = "Ability", Price = 10000, Name = "DASH", Blurb = "A quick burst in any direction." },
		{ Key = "GroundSlam", Slot = "Ability", Price = 18000, Name = "GROUND SLAM", Blurb = "Leap and slam down: the crowd round you is thrown back." },
		{ Key = "Scream", Slot = "Ability", Price = 22000, Name = "SCREAM", Blurb = "A roar that staggers every zombie near you." },
	},

	-- skin picker: every weapon, grouped. No skins exist yet; the screen says so per weapon.
	SkinGroups = {
		{ Name = "PISTOLS", Keys = { "Pistol", "Vandal", "Sovereign", "Warden", "Nova" } },
		{ Name = "SMGS", Keys = { "SMG", "Rattler", "Speakeasy" } },
		{ Name = "RIFLES", Keys = { "Patriot", "Brigand", "Kestrel", "Bulwark", "Ranger" } },
		{ Name = "SHOTGUNS", Keys = { "Coachgun", "Shotgun", "Mauler" } },
		{ Name = "HEAVY", Keys = { "MG", "Hammer" } },
		{ Name = "SNIPERS", Keys = { "Longbow" } },
		{ Name = "SPECIALS", Keys = { "Thumper", "Quarrel", "ArcCoil" } },
		{ Name = "MELEE", Keys = { "Knife", "Karambit", "Hawk", "Tsukiyo", "Firebreak", "Ripsaw" } },
	},
}
