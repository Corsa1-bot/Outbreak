-- Gunsmith attachments (the Garage bench, Services/Gunsmith + UI/Gunsmith). Bought with points per gun per match, lost on
-- death (RESTORE LOADOUT brings them back). Player attrs: Att_<Gun>_<Slot> = the fitted item, AttOwn_<Gun> = "id,id" bought.
-- Stats multiply the gun's own Config/Weapons fields (Shared/Modules/Gunsmith.cfg): Pattern scales every entry,
-- Falloff scales its start/end range, Reload covers Reload/ReloadEmpty/ShellTime/ReloadStart/ReloadEnd.
-- Power = needs the map's power on to buy. Zoom = aim magnification (optics). Flash = muzzle flash size.
-- Sound = per-shot sound treatment (FX/Sfx): "Suppressed" muffles, "Comp" adds a sharper crack.
local A = {}

A.Slots = { "Optic", "Muzzle", "Under", "Mag" }
A.SlotNames = { Optic = "OPTIC", Muzzle = "MUZZLE", Under = "UNDERBARREL", Mag = "MAGAZINE" }

-- what each stat bar shows (UI/Gunsmith): field -> label, and +1 when a bigger number is better
A.Bars = {
	{ "Spread", "HIP FIRE", -1 },
	{ "AdsSpread", "AIM ACCURACY", -1 },
	{ "Climb", "RECOIL", -1 },
	{ "Pattern", "SIDE KICK", -1 },
	{ "AdsSpeed", "AIM SPEED", 1 },
	{ "Reload", "RELOAD SPEED", -1 },
	{ "Mag", "MAG SIZE", 1 },
	{ "Falloff", "RANGE", 1 },
	{ "Zoom", "ZOOM", 1 },
}

A.Items = {
	Reflex = {
		Name = "Reflex Sight", Slot = "Optic", Cost = 750,
		Desc = "Open red dot. Snaps in faster and keeps the target clear.",
		Stats = { AdsSpeed = 1.15, AdsSpread = 0.85 },
		Zoom = 1.35,
	},
	Holo = {
		Name = "Holo Sight", Slot = "Optic", Cost = 1000, Power = true,
		Desc = "Wide holographic window with a ringed reticle. Tighter aimed fire.",
		Stats = { AdsSpeed = 1.05, AdsSpread = 0.65 },
		Zoom = 1.5,
	},
	Scope4x = {
		Name = "4x Scope", Slot = "Optic", Cost = 1750, Power = true,
		Desc = "Magnified rifle scope. Pin-point at range, slower to raise.",
		Stats = { AdsSpeed = 0.82, AdsSpread = 0.4, Falloff = 1.25 },
		Zoom = 4,
	},
	Compensator = {
		Name = "Compensator", Slot = "Muzzle", Cost = 500,
		Desc = "Vents the blast upward. Less climb, steadier sideways.",
		Stats = { Climb = 0.7, Kick = 0.85, Pattern = 0.6 },
		Sound = "Comp",
	},
	Choke = {
		Name = "Full Choke", Slot = "Muzzle", Cost = 500,
		Desc = "Squeezes the pellets together. Tighter spread, longer reach.",
		Stats = { Spread = 0.72, AdsSpread = 0.85, Falloff = 1.3 },
	},
	Suppressor = {
		Name = "Suppressor", Slot = "Muzzle", Cost = 1000,
		Desc = "Quiet shots and almost no flash. A little less range.",
		Stats = { Falloff = 0.85, Kick = 0.92, Climb = 0.9 },
		Sound = "Suppressed",
		Flash = 0.3,
	},
	Grip = {
		Name = "Vertical Grip", Slot = "Under", Cost = 500,
		Desc = "Something solid for the front hand. Less kick on every shot.",
		Stats = { Kick = 0.78, Climb = 0.85, Pattern = 0.85 },
	},
	Laser = {
		Name = "Laser Sight", Slot = "Under", Cost = 750, Power = true,
		Desc = "Visible beam and dot. Much tighter hip fire.",
		Stats = { Spread = 0.65, MoveSpread = 0.8 },
		Beam = true,
	},
	FastMag = {
		Name = "Fast Mag", Slot = "Mag", Cost = 750,
		Desc = "Pull-tab base and a smoothed feed lip. Reloads 20% quicker.",
		Stats = { Reload = 0.8 },
	},
	ExtMag = {
		Name = "Extended Mag", Slot = "Mag", Cost = 1250, Power = true,
		Desc = "About 40% more rounds per mag. A touch heavier to aim.",
		Stats = { Mag = 1.4, AdsSpeed = 0.93 },
	},
}

-- the order items are listed in the picker
A.Order = { "Reflex", "Holo", "Scope4x", "Compensator", "Choke", "Suppressor", "Grip", "Laser", "FastMag", "ExtMag" }

-- which items each gun takes (a gun not listed takes none: wonder weapons, launchers, the crossbow).
-- The Longbow and Bulwark keep their own scopes (no optic); revolvers / break-actions / drums skip the mag items that
-- can't fit them.
local PISTOL = { "Reflex", "Compensator", "Suppressor", "Laser", "FastMag", "ExtMag" }
local SMG = { "Reflex", "Holo", "Compensator", "Suppressor", "Grip", "Laser", "FastMag", "ExtMag" }
local RIFLE = { "Reflex", "Holo", "Scope4x", "Compensator", "Suppressor", "Grip", "Laser", "FastMag", "ExtMag" }
local SHOTGUN = { "Reflex", "Holo", "Choke", "Suppressor", "Grip", "Laser", "FastMag", "ExtMag" }
A.Guns = {
	Pistol = PISTOL,
	Sovereign = PISTOL,
	Vandal = PISTOL,
	Warden = { "Reflex", "Compensator", "Laser", "FastMag" },
	SMG = { "Reflex", "Holo", "Compensator", "Suppressor", "Laser", "FastMag" }, -- (its own vertical foregrip, a drum)
	Rattler = SMG,
	Speakeasy = { "Reflex", "Holo", "Compensator", "Suppressor", "Grip", "Laser", "FastMag" },
	Patriot = RIFLE,
	Brigand = RIFLE,
	Kestrel = RIFLE,
	Ranger = RIFLE,
	MG = { "Reflex", "Holo", "Scope4x", "Compensator", "Suppressor", "Laser", "FastMag", "ExtMag" }, -- (its own foregrip)
	Hammer = RIFLE,
	Bulwark = { "Compensator", "Suppressor", "Grip", "Laser", "FastMag", "ExtMag" },
	Longbow = { "Suppressor", "Laser", "FastMag", "ExtMag" },
	Shotgun = SHOTGUN,
	Mauler = { "Reflex", "Holo", "Choke", "Suppressor", "Grip", "Laser", "FastMag" },
	Coachgun = { "FastMag" }, -- (a choke is one tube: it can't sit over two barrels side by side)
}

return A
