-- The Vault Cell (user 2026-12-06): the bunker's weapon upgrade machine (Services/VaultCell, World/VaultCell,
-- UI/VaultCards). Put the gun in up to 3 times; each time costs more. Time 1 picks an ELEMENT (4 cards), times 2 and 3
-- pick one of 3 additions on that element's path. While upgrading the gun is locked (attr InVault); it comes out and
-- waits ("Ready") until its owner takes it back. PROTOTYPE: none of the picks change the gun yet (the user: "these
-- wont do anything for now"); they're stored as attrs Element_<Gun>, Cell_<Gun> (times done), Perk2_<Gun>, Perk3_<Gun>.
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
			Icon = "rbxassetid://114253316027607", Glow = "rbxassetid://120857711072285", Tag = "Frost rounds chill what they hit.",
		},
		Electric = {
			Name = "ELECTRIC", Color = Color3.fromRGB(176, 146, 255), Deep = Color3.fromRGB(48, 30, 104),
			Icon = "rbxassetid://85124140154942", Glow = "rbxassetid://76386175807041", Tag = "Shots arc between nearby zombies.",
		},
		Fire = {
			Name = "FIRE", Color = Color3.fromRGB(255, 122, 48), Deep = Color3.fromRGB(104, 34, 10),
			Icon = "rbxassetid://91908427511367", Glow = "rbxassetid://116799142870628", Tag = "Rounds set zombies burning.",
		},
		Metal = {
			Name = "METAL", Color = Color3.fromRGB(206, 212, 220), Deep = Color3.fromRGB(58, 62, 70),
			Icon = "rbxassetid://100637486788292", Glow = "rbxassetid://115190620229808", Tag = "Heavier rounds punch through.",
		},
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
