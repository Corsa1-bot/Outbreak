-- The Vault Cell (user 2026-12-06): the bunker's weapon upgrade machine (Services/VaultCell, World/VaultCell,
-- UI/VaultCards). Put the gun in up to 3 times; each time costs more. Time 1 picks an ELEMENT (4 cards), times 2 and 3
-- pick one of 3 additions on that element's path. While upgrading the gun is locked (attr InVault); it comes out and
-- waits ("Ready") until its owner takes it back. Picks are stored as attrs Element_<Gun>, Cell_<Gun> (times done),
-- Perk2_<Gun>, Perk3_<Gun>. Tier I is live (user 2026-12-07): the element's effect (Services/Elements, FX/ElementFX,
-- World/ElementStatus) AND a base stat boost per gun (Tier1, applied in Shared/Modules/Gunsmith.cfg). Tier II is live
-- (user 2026-12-08): the picked perk (Perk2 below; Services/ElementPerks, FX/PerkFX) on top of the tier I effect, and
-- every use lifts the base stats again (Tier2 / Tier3). Tier III is live (user 2026-12-09): the third perk (Perk3 below;
-- Services/ElementPerks3, FX/PerkFX3) on top of both.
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
		-- the knife slot starts far weaker, so each use does more: Damage per use, and a floor like the big melees'
		-- OneShot (share of a normal zombie's max health a hit) per tier
		Knife = { Damage = 2, OneShot = { 0.35, 0.6, 1 } },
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
			Lullaby = { Damage = 1.3, Reload = 0.8 },
		},
	},
	-- every further use lifts the base stats again (user 2026-12-08: "every pack a punch will upgrade base stats"), on top
	-- of Tier1 (melee: Damage only)
	Tier2 = { Damage = 1.3, Reload = 0.9, Reserve = 1.2, Spread = 0.9 },
	Tier3 = { Damage = 1.3, Rate = 1.1, Mag = 1.2 },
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

	-- Tier II perks (Services/ElementPerks; looks FX/PerkFX + World/ElementStatus). Each builds on its element's tier I
	-- effect, which stays as it is. Shares are of the hit / the gun's damage unless said.
	Perk2 = {
		-- a frozen zombie that dies bursts: Share of its max health (<= Max) to everyone within Radius, + Chill stacks
		Shatter = { Radius = 11, Share = 0.4, Max = 900, Chill = 2 },
		-- freezes after Stacks (not 4), stays FreezeTime, frozen bodies take Brittle x damage from everyone; bosses slow
		DeepFreeze = { Stacks = 3, FreezeTime = 4.5, Brittle = 1.3, BossSlow = 0.8 },
		-- any reload (user 2026-12-09, was an empty mag only): Damage x the gun's damage to all within Radius, frozen
		-- solid inside FreezeRadius, the rest 2 chill stacks; once per Cooldown s
		FrostNova = { Radius = 14, FreezeRadius = 7, Damage = 3, Cooldown = 5 },
		-- the tier I arc jumps on: Jumps zombies in all, each Falloff x the last
		Chain = { Jumps = 3, Falloff = 0.8, Range = 12 },
		-- every Hits-th hit discharges: Mult x the hit to all within Radius, arcs to Arcs of them, a Stun s stun
		Overcharge = { Hits = 10, Radius = 12, Mult = 3, Arcs = 6, Stun = 0.8 },
		-- holding the gun: zombies within Radius are zapped every Tick s (Share x the gun's damage, a Stun s stun, a push),
		-- each at most once per Cooldown s
		Static = { Radius = 6, Tick = 0.4, Share = 1.2, Stun = 0.5, Cooldown = 1.2, Push = 34 },
		-- a hit (once per Gap s) leaves burning fuel on the floor: Radius, Life s, zombies in it burn (Share x the hit)
		Napalm = { Gap = 0.5, Radius = 4.5, Life = 5, Max = 6, Share = 0.8 },
		-- a burning zombie lights the zombies within Radius once per Tick s, Depth jumps from the first one
		Wildfire = { Radius = 7, Tick = 0.8, Depth = 2 },
		-- burns last Time s and the burn's damage grows to Grow x by the end
		Scorch = { Time = 5, Grow = 3 },
		-- one more zombie per shot, at full damage
		Tungsten = { Pierce = 1, PenDamage = 1 },
		-- the mag x Mag, reloads x Reload, damage x Damage
		HeavyMag = { Mag = 1.5, Reload = 1.12, Damage = 1.1 },
		-- a shot that hits a wall bounces to the nearest zombie within Range it can see, Share x the gun's damage
		Ricochet = { Range = 28, Share = 0.75, Gap = 0.06 },
	},

	-- Tier III perks (user 2026-12-09, Services/ElementPerks3; looks FX/PerkFX3). On top of tier I + the tier II perk.
	-- Damage = x the gun's damage (all pellets) unless said.
	Perk3 = {
		-- a frozen kill (frozen by this gun) freezes the Max nearest within Radius for FreezeTime + Damage; they carry it on
		AbsoluteZero = { Radius = 9, Max = 4, Damage = 1.5, FreezeTime = 3 },
		-- every Every-th shot: an ice lance down the line (Length, Width round it), Damage to Max zombies + Chill stacks
		CryoLance = { Every = 5, Length = 70, Width = 3, Damage = 4, Max = 8, Chill = 3 },
		-- a hit (once per Gap s) leaves ice on the floor (Radius, Life s, Max per player): a chill stack per Tick on it
		Permafrost = { Gap = 0.45, Radius = 4.5, Life = 6, Max = 6, Tick = 0.5 },
		-- a kill: Chance (once per Gap s) of a strike on it Delay s later: Damage within Radius + a Stun s stun
		Storm = { Chance = 0.35, Gap = 0.8, Delay = 0.35, Radius = 9, Damage = 5, Stun = 1 },
		-- the tier I arc: x Mult damage, a Stun s stun; a boss flinches (once per BossGap s)
		Tesla = { Mult = 1.5, Stun = 0.6, BossGap = 3 },
		-- an arc kill puts Rounds back in the mag, once per Gap s, never over full (user 2026-12-09: "nerf it a bit")
		Dynamo = { Rounds = 1, Gap = 1 },
		-- a burning death explodes: Damage within Radius (bosses BossShare of it) + sets them burning; once per Gap s
		Inferno = { Radius = 9, Damage = 2.5, BossShare = 0.5, Gap = 0.2 },
		-- a headshot burns at Heat x the tier I burn, full-heat look
		Cinder = { Heat = 2.5 },
		-- going down, once a round: Damage within Radius (bosses BossShare), sets them burning, Push away
		Phoenix = { Radius = 18, Damage = 8, BossShare = 0.4, Push = 60 },
		-- a hit: a Stun s stagger + a shove back (Push studs/s over Elements.shove's 0.22 s slide, ~4 studs), once per Gap s per zombie; not bosses
		Juggernaut = { Stun = 0.35, Push = 18, Gap = 0.6 },
		-- a kill sprays Damage into the Max nearest within Radius (once per Gap s)
		Shrapnel = { Radius = 11, Max = 4, Damage = 0.8, Gap = 0.08 },
		-- x Boss on bosses, x Armour on armoured / helmeted zombies, and their armour lets everything through
		Titan = { Boss = 1.6, Armour = 1.3 },
	},

	-- MELEES (user 2026-12-16 "pack-a-punching on melees needs to work"): the same cards, but the ones made of shots /
	-- reloads / magazines do a melee thing instead. Numbers here, card wording in MeleeCards (by card id).
	Melee = {
		Cleave = { Share = 0.75, Reach = 7 }, -- Metal + Tungsten: the cut carries on into the zombies beside the one hit
		HeavyMag = { Damage = 1.35, Push = 30, Burn = 0.67 }, -- harder, throws them back; the Ripsaw burns less fuel
		Ricochet = { Range = 24, Share = 0.6, Gap = 0.4 }, -- every swing also throws a shard at a zombie ahead
		-- a killing blow passes the element to the Max nearest within Radius (Ice: Chill stacks); Shatter / Absolute Zero
		-- go off on it at most once per Gap s
		Felled = { Radius = 8, Max = 3, Chill = 2, Gap = 0.8 },
		LanceGap = 0.4, -- the Ripsaw's ticks don't all count as swings
		Dynamo = { Mult = 2, Fuel = 8 }, -- an arc kill: the next hit x Mult (the Ripsaw: fuel back)
	},
	MeleeCards = {
		Ice = { Desc = "Hits chill and freeze zombies. A kill chills the ones beside it." },
		Electric = { Desc = "Every hit and kill arcs to a nearby zombie." },
		Fire = { Desc = "Hits set zombies burning. A kill sets the ones beside it alight." },
		Shatter = { Desc = "Kills burst into ice shards that hit the zombies around." },
		AbsoluteZero = { Desc = "A kill freezes the zombies next to it." },
		Inferno = { Desc = "Kills explode in a fireball." },
		Metal = { Desc = "Cuts carry into 1 more zombie. Double damage to armour." },
		FrostNova = { Desc = "Landing a hit blasts a ring of frost around you, every 5 seconds." },
		CryoLance = { Desc = "Every 5th swing throws an ice spike that pierces a line." },
		Permafrost = { Desc = "Hits leave ice on the floor that slows the horde." },
		Overcharge = { Desc = "Keep hitting to charge up. Every 10th hit unleashes a lightning blast." },
		Dynamo = { Desc = "Arc kills charge your next hit to double damage. The chainsaw gets fuel back." },
		Cinder = { Name = "CINDER EDGE" },
		Tungsten = { Name = "TUNGSTEN EDGE", Desc = "Cuts carry into one more zombie at full damage." },
		HeavyMag = { Name = "HEAVY HEAD", Desc = "Much harder hits that throw zombies back." },
		Ricochet = { Name = "SHARD THROW", Desc = "Every swing throws a metal shard at a zombie ahead of you." },
		Juggernaut = { Name = "JUGGERNAUT" },
	},

	-- the additions on each path. [element][time] = 3 cards
	Perks = {
		Ice = {
			[2] = {
				{ Id = "Shatter", Name = "SHATTER", Desc = "Frozen zombies burst into ice shards on death." },
				{ Id = "DeepFreeze", Name = "DEEP FREEZE", Desc = "Freezes faster and longer. Frozen zombies take more damage." },
				{ Id = "FrostNova", Name = "FROST NOVA", Desc = "Reloading blasts a ring of frost around you." },
			},
			[3] = {
				{ Id = "AbsoluteZero", Name = "ABSOLUTE ZERO", Desc = "A frozen kill freezes the zombies next to it." },
				{ Id = "CryoLance", Name = "CRYO LANCE", Desc = "Every 5th shot is an ice spike that pierces a line." },
				{ Id = "Permafrost", Name = "PERMAFROST", Desc = "Shots leave ice on the floor that slows the horde." },
			},
		},
		Electric = {
			[2] = {
				{ Id = "Chain", Name = "CHAIN ARC", Desc = "Arcs jump on to 2 more zombies." },
				{ Id = "Overcharge", Name = "OVERCHARGE", Desc = "Keep firing to charge up. Every 10th hit unleashes a lightning blast." },
				{ Id = "Static", Name = "STATIC FIELD", Desc = "Zombies that touch you get shocked." },
			},
			[3] = {
				{ Id = "Storm", Name = "THUNDERSTORM", Desc = "Kills can call down a lightning strike." },
				{ Id = "Tesla", Name = "TESLA CORE", Desc = "Arcs hit harder and stun what they hit. Even bosses flinch." },
				{ Id = "Dynamo", Name = "DYNAMO", Desc = "Arc kills put a round back in your magazine (once a second)." },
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
				{ Id = "Tungsten", Name = "TUNGSTEN CORE", Desc = "Shots pierce one more zombie at full damage." },
				{ Id = "HeavyMag", Name = "HEAVY MAG", Desc = "50% bigger magazine and harder hits, slower reload." },
				{ Id = "Ricochet", Name = "RICOCHET", Desc = "Shots that hit a wall bounce into the nearest zombie." },
			},
			[3] = {
				{ Id = "Juggernaut", Name = "JUGGERNAUT ROUNDS", Desc = "Hits stagger zombies and knock them back." },
				{ Id = "Shrapnel", Name = "SHRAPNEL", Desc = "Kills spray shrapnel into nearby zombies." },
				{ Id = "Titan", Name = "TITAN", Desc = "Huge damage to bosses and armour." },
			},
		},
	},
}
