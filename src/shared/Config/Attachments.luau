-- Gunsmith attachments (the Garage bench, Services/Gunsmith + UI/Gunsmith). Bought with points per gun per match, lost on
-- death (RESTORE LOADOUT brings them back). Player attrs: Att_<Gun>_<Slot> = the fitted item, AttOwn_<Gun> = "id,id" bought.
-- Stats multiply the gun's own Config/Weapons fields (Shared/Modules/Gunsmith.cfg): Pattern scales every entry,
-- Falloff scales its start/end range, Reload covers Reload/ReloadEmpty/ShellTime/ReloadStart/ReloadEnd.
-- Power = needs the map's power on to buy. Zoom = aim magnification (optics). Flash = muzzle flash size.
-- Optics: Kit = the optic model (Config/OpticKit asset, from assets/design/OutbreakGuns/optics-kit.js), Reticle = what LensFront shows (AttachModels.reticle),
-- Eye = eye relief in ADS (studs from the rear lens; else the gun's own Viewmodel FEEL sight), Cod = the CoD optic it copies.
-- Sound = per-shot sound (FX/ShotMod): "Suppressed" = per-gun suppressed takes, "Comp" adds a sharp crack.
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
	MiniDot = {
		Name = "Mini Reflex", Slot = "Optic", Cost = 600,
		Desc = "A small open red dot on its own clamp. Fastest to raise, clear view round it.",
		Stats = { AdsSpeed = 1.15, AdsSpread = 0.85 },
		Zoom = 1.3, Kit = "OpticMini", Reticle = "dot", Eye = 0.2, Cod = "Operator Reflex Sight (MW2019; DeltaPoint Pro)",
	},
	RedDot = {
		Name = "Tube Red Dot", Slot = "Optic", Cost = 900,
		Desc = "A sealed tube sight on a riser. A crisp dot in a round window.",
		Stats = { AdsSpeed = 1.08, AdsSpread = 0.75 },
		Zoom = 1.4, Kit = "OpticTube", Reticle = "tube", Eye = 0.26, Cod = "Aim-Op Reflex Sight (MW2019; Aimpoint CompM4)",
	},
	Holo = {
		Name = "Holo Sight", Slot = "Optic", Cost = 1200, Power = true,
		Desc = "Wide holographic window with a ringed reticle. Tighter aimed fire.",
		Stats = { AdsSpeed = 1.03, AdsSpread = 0.65 },
		Zoom = 1.5, Kit = "OpticHolo", Reticle = "holo", Eye = 0.3, Cod = "Corp Combat Holo Sight (MW2019; EOTech EXPS3)",
	},
	Prism4x = {
		Name = "4x Combat Scope", Slot = "Optic", Cost = 1750, Power = true,
		Desc = "A rugged 4x prism scope with a lit chevron. Strong at mid range.",
		Stats = { AdsSpeed = 0.85, AdsSpread = 0.45, Falloff = 1.2 },
		Zoom = 4, Kit = "OpticPrism", Reticle = "chevron", Eye = 0.24, Cod = "Scout Combat Optic (MW2019; Trijicon ACOG TA31)",
	},
	Scope6x = {
		Name = "6x Marksman Scope", Slot = "Optic", Cost = 2250, Power = true,
		Desc = "A long rifle scope with a fine crosshair. Pin-point at range, slow to raise.",
		Stats = { AdsSpeed = 0.72, AdsSpread = 0.3, Falloff = 1.35 },
		Zoom = 6, Kit = "OpticScope", Reticle = "scope", Eye = 0.3, Cod = "Sniper Scope (MW2019; Leupold Mark 4 style)",
	},
	Compensator = {
		Name = "Compensator", Slot = "Muzzle", Cost = 500,
		Desc = "Vents the blast upward. Less climb, steadier sideways.",
		Stats = { Climb = 0.7, Kick = 0.8, Pattern = 0.65 },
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
		Stats = { Falloff = 0.85, Kick = 0.9, Climb = 0.88 },
		Sound = "Suppressed",
		Flash = 0.3,
	},
	Grip = {
		Name = "Vertical Grip", Slot = "Under", Cost = 500,
		Desc = "Something solid for the front hand. Less kick on every shot.",
		Stats = { Kick = 0.75, Climb = 0.75, Pattern = 0.8 },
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
A.Order = { "MiniDot", "RedDot", "Holo", "Prism4x", "Scope6x", "Compensator", "Choke", "Suppressor", "Grip", "Laser", "FastMag", "ExtMag" }

-- which items each gun takes (a gun not listed takes none: wonder weapons, launchers, the crossbow). Optics are global:
-- every gun with a top rail takes all five, except pistols (only the mini reflex: a slide can't carry the rest), SMGs (no
-- 6x), shotguns (no magnified optic). The Longbow and Bulwark keep their own scopes (no optic); revolvers /
-- break-actions / drums skip the mag items that can't fit them.
local OPTICS = { "MiniDot", "RedDot", "Holo", "Prism4x", "Scope6x" }
local CLOSE = { "MiniDot", "RedDot", "Holo" } -- (shotguns)
local MID = { "MiniDot", "RedDot", "Holo", "Prism4x" } -- (SMGs)
local function with(optics, rest)
	return table.move(rest, 1, #rest, #optics + 1, table.clone(optics))
end
local PISTOL = with({ "MiniDot" }, { "Compensator", "Suppressor", "Laser", "FastMag", "ExtMag" })
local SMG = with(MID, { "Compensator", "Suppressor", "Grip", "Laser", "FastMag", "ExtMag" })
local RIFLE = with(OPTICS, { "Compensator", "Suppressor", "Grip", "Laser", "FastMag", "ExtMag" })
local SHOTGUN = with(CLOSE, { "Choke", "Suppressor", "Grip", "Laser", "FastMag", "ExtMag" })
A.Guns = {
	Pistol = PISTOL,
	Sovereign = PISTOL,
	Vandal = PISTOL,
	Warden = with({ "MiniDot" }, { "Compensator", "Laser", "FastMag" }),
	SMG = with(MID, { "Compensator", "Suppressor", "Laser", "FastMag" }), -- (its own vertical foregrip, a drum)
	Rattler = SMG,
	Speakeasy = with(MID, { "Compensator", "Suppressor", "Grip", "Laser", "FastMag" }),
	Patriot = RIFLE,
	Brigand = RIFLE,
	Kestrel = RIFLE,
	Ranger = RIFLE,
	MG = with(OPTICS, { "Compensator", "Suppressor", "Laser", "FastMag", "ExtMag" }), -- (its own foregrip)
	Hammer = RIFLE,
	Bulwark = { "Compensator", "Suppressor", "Grip", "Laser", "FastMag", "ExtMag" },
	Longbow = { "Suppressor", "Laser", "FastMag", "ExtMag" },
	Shotgun = SHOTGUN,
	Mauler = with(CLOSE, { "Choke", "Suppressor", "Grip", "Laser", "FastMag" }),
	Coachgun = { "FastMag" }, -- (a choke is one tube: it can't sit over two barrels side by side)
}

return A
