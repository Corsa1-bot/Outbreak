-- The Vault Cell (user 2026-12-06): the bunker's weapon upgrade machine (Services/VaultCell, World/VaultCell,
-- UI/VaultCards). Put the gun in up to 3 times; each time costs more. Time 1 picks an ELEMENT (4 cards), times 2 and 3
-- pick one of 3 additions on that element's path. While upgrading the gun is locked (attr InVault); it comes out and
-- waits ("Ready") until its owner takes it back. Picks are stored as attrs Element_<Gun>, Cell_<Gun> (times done),
-- Perk2_<Gun>, Perk3_<Gun>. Tier I is live (user 2026-12-07): the element's effect (Services/Elements, FX/ElementFX,
-- World/ElementStatus) AND a base stat boost per gun (Tier1, applied in Shared/Modules/Gunsmith.cfg). Tiers II / III:
-- placeholders still.
return {
	Costs = { 5000, 15000, 30000 }, -- time 1, 2, 3
	Work = 11, -- s the gun spends inside with the door shut (the timer; the build-up VFX run on it, World/VaultCellFX)
	DoorTime = 1.1, -- s for the door to swing shut / open (the server adds both to Work)
	ChooseTime = 25, -- s the card pop-up waits before it cancels (nothing is charged until a card is picked)
	LiftTime = 0.6, -- s the upgraded gun takes to lift off the tray; then State "Ready" until its owner takes it
	ShowTime = 3, -- s the coolant takes to drain after the door opens
	-- the gun is locked while it's inside (player attr InVault = gun: can't equip it) until its owner presses E on the
	-- machine to take it back (user 2026-12-07). Untaken after ClaimTime s it is LOST: it dissolves on the tray and is
	-- gone from their loadout for good (user 2026-12-07 "if player doesnt take gun within 15s ... it will disappear
	-- completely from the game"); State "Lost" for LostTime s, then Idle.
	ClaimTime = 15,
	LostTime = 1.6,

	Order = { "Ice", "Electric", "Fire", "Metal" },
	Elements = {
		Ice = {
			Name = "ICE", Color = Color3.fromRGB(143, 227, 255), Deep = Color3.fromRGB(24, 70, 96),
			Icon = "rbxassetid://114253316027607", Glow = "rbxassetid://120857711072285", Tag = "Hits chill zombies. 4 hits in a row freeze one solid.",
		},
		Electric = {
			Name = "ELECTRIC", Color = Color3.fromRGB(176, 146, 255), Deep = Color3.fromRGB(48, 30, 104),
			Icon = "rbxassetid://85124140154942", Glow = "rbxassetid://76386175807041", Tag = "Every hit arcs to a nearby zombie for half damage.",
		},
		Fire = {
			Name = "FIRE", Color = Color3.fromRGB(255, 122, 48), Deep = Color3.fromRGB(104, 34, 10),
			Icon = "rbxassetid://91908427511367", Glow = "rbxassetid://116799142870628", Tag = "Hits set zombies burning for 3 seconds.",
		},
		Metal = {
			Name = "METAL", Color = Color3.fromRGB(206, 212, 220), Deep = Color3.fromRGB(58, 62, 70),
			Icon = "rbxassetid://100637486788292", Glow = "rbxassetid://115190620229808", Tag = "Shots pierce 1 more zombie. Double damage to armour.",
		},
	},

	-- Tier I base stats (user 2026-12-07: "they get the effect BUT also get a damage base boost aswell as other stats you
	-- decide per gun"): multipliers on the gun's Config/Weapons numbers (Reload = every reload time, Spread = every spread
	-- field, Mag / Pellets / Reserve rounded). All = every gun, then the gun's own row on top; melee gets Melee.
	Tier1 = {
		All = { Reserve = 1.25 },
		Default = { Damage = 1.4 },
		Melee = { Damage = 1.4 },
		Guns = {
			Pistol = { Damage = 1.6, Mag = 1.5, Rate = 1.15 },
			SMG = { Damage = 1.4, Mag = 1.34, Reload = 0.85 },
			Shotgun = { Damage = 1.35, Pellets = 1.25, Spread = 0.8, Reload = 0.8 },
			MG = { Damage = 1.3, Mag = 1.34, Reload = 0.85 },
			Coachgun = { Damage = 1.5, Spread = 0.8, Reload = 0.8 },
			Ranger = { Damage = 1.4, Mag = 1.4, Rate = 1.1 },
			Patriot = { Damage = 1.35, Rate = 1.15, Mag = 1.2 },
			Speakeasy = { Damage = 1.35, Mag = 1.28, Spread = 0.8 },
			Warden = { Damage = 1.4, Rate = 1.15, Reload = 0.85 },
			Rattler = { Damage = 1.4, Spread = 0.75, Mag = 1.25 },
			Mauler = { Damage = 1.35, Mag = 1.4, Spread = 0.85 },
			Brigand = { Damage = 1.35, Mag = 1.34, Reload = 0.85 },
			Hammer = { Damage = 1.3, Reload = 0.75 },
			Longbow = { Damage = 1.3, Rate = 1.2, Mag = 1.4 },
			Thumper = { Damage = 1.3, Reload = 0.8 },
			Sovereign = { Damage = 1.35, Mag = 1.29, Rate = 1.1 },
			Vandal = { Damage = 1.5, Mag = 1.36, Falloff = 1.4 },
			Kestrel = { Damage = 1.35, Mag = 1.34, Spread = 0.85 },
			Bulwark = { Damage = 1.35, Rate = 1.15, Mag = 1.3 },
			Quarrel = { Damage = 1.3, Reload = 0.75 },
			Nova = { Damage = 1.3, Mag = 1.4 },
			ArcCoil = { Damage = 1.3, Mag = 1.34 },
			Gale = { Damage = 1.3, Mag = 1.5 },
		},
	},
	-- Tier I element effects (Services/Elements). Shares are of the hit's own damage.
	Effects = {
		-- each hit adds a chill stack (one per zombie per 0.1 s, so a shotgun blast is one); chilled = Slow x speed;
		-- Stacks in a row (each within ChillTime of the last) freeze it solid for FreezeTime, then Cooldown before the next
		-- FreezeTime 1.5 -> 3 (user 2026-12-07: "freeze needs to last a bit longer on a zombie once they are actually froze")
		Ice = { ChillTime = 2.5, Slow = 0.65, Stacks = 4, FreezeTime = 3, Cooldown = 3 },
		-- each hit arcs to the nearest other zombie within Range for Share of the hit (one arc per player per Gap s)
		Electric = { Share = 0.5, Range = 10, Gap = 0.07 },
		-- each hit burns for Time s, Share of the hit in all (bosses BossShare of that); a new hit refreshes it
		Fire = { Share = 0.45, Time = 3, Tick = 0.5, BossShare = 0.5 },
		-- +Pierce zombies per shot (each at least PenDamage), armour / helmets let through Armour x as much
		Metal = { Pierce = 1, PenDamage = 0.75, Armour = 2 },
	},

	-- the additions on each path (placeholders: names + ideas only, no effect yet). [element][time] = 3 cards
	Perks = {
		Ice = {
			[2] = {
				{ Id = "Shatter", Name = "SHATTER", Desc = "Frozen zombies burst into ice shards on death." },
				{ Id = "DeepFreeze", Name = "DEEP FREEZE", Desc = "Chill stacks until a zombie freezes solid." },
				{ Id = "FrostNova", Name = "FROST NOVA", Desc = "Reloading empty blasts a ring of frost around you." },
			},
			[3] = {
				{ Id = "AbsoluteZero", Name = "ABSOLUTE ZERO", Desc = "A frozen kill freezes the zombies next to it." },
				{ Id = "CryoLance", Name = "CRYO LANCE", Desc = "Every 5th shot is an ice spike that pierces a line." },
				{ Id = "Permafrost", Name = "PERMAFROST", Desc = "Shots leave ice on the floor that slows the horde." },
			},
		},
		Electric = {
			[2] = {
				{ Id = "Chain", Name = "CHAIN ARC", Desc = "Arcs jump to 2 more zombies." },
				{ Id = "Overcharge", Name = "OVERCHARGE", Desc = "Hold fire to charge a heavier shot." },
				{ Id = "Static", Name = "STATIC FIELD", Desc = "Zombies that touch you get shocked." },
			},
			[3] = {
				{ Id = "Storm", Name = "THUNDERSTORM", Desc = "Kills can call down a lightning strike." },
				{ Id = "Tesla", Name = "TESLA CORE", Desc = "Arcs stun bosses for a moment." },
				{ Id = "Dynamo", Name = "DYNAMO", Desc = "Arc kills refill your magazine." },
			},
		},
		Fire = {
			[2] = {
				{ Id = "Napalm", Name = "NAPALM", Desc = "Hits splash burning fuel on the floor." },
				{ Id = "Wildfire", Name = "WILDFIRE", Desc = "Burning zombies set their neighbours alight." },
				{ Id = "Scorch", Name = "SCORCH", Desc = "Burn damage grows the longer it lasts." },
			},
			[3] = {
				{ Id = "Inferno", Name = "INFERNO", Desc = "Burning kills explode in a fireball." },
				{ Id = "Cinder", Name = "CINDER ROUNDS", Desc = "Headshots ignite instantly at full heat." },
				{ Id = "Phoenix", Name = "PHOENIX", Desc = "Once a round, going down sets off a fire nova." },
			},
		},
		Metal = {
			[2] = {
				{ Id = "Tungsten", Name = "TUNGSTEN CORE", Desc = "Shots pierce one more zombie." },
				{ Id = "HeavyMag", Name = "HEAVY MAG", Desc = "Bigger magazine, slower reload." },
				{ Id = "Ricochet", Name = "RICOCHET", Desc = "Missed shots bounce off walls into the horde." },
			},
			[3] = {
				{ Id = "Juggernaut", Name = "JUGGERNAUT ROUNDS", Desc = "Hits stagger zombies and knock them back." },
				{ Id = "Shrapnel", Name = "SHRAPNEL", Desc = "Kills spray shrapnel into nearby zombies." },
				{ Id = "Titan", Name = "TITAN", Desc = "Huge damage to bosses and armour." },
			},
		},
	},
}
