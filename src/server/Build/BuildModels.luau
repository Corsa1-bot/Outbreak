-- Edit-time builder (never required at runtime): ReplicatedStorage.Models from the Claude Design kit.
-- Regenerate ModelKit: node tools/design/kit_to_parts.mjs assets/design/OutbreakModels/outbreak-kit.js > src/server/Build/ModelKit.luau
-- ModelKit2 (tier zombies + boss, own proportions): same tool on assets/design/OutbreakZombies2/zombies2-kit.js
-- Bake in Studio (Edit, command bar): require(game.ServerScriptService.Server.Build.BuildModels).bake()
-- That leaves ReplicatedStorage.Models (+ Drops) in the place, so a save keeps it and live servers skip the build.
-- Main calls ensure() at boot: it builds only when the place's Models carry another kit version (a new REV or kit that
-- nobody baked yet), so a change still works without the manual step; it just costs ~seconds of boot until baked.
-- Weapons/Arms: primitive parts in gun space. Zombies: an R15 Motor6D rig with the kit's parts welded onto
-- each (invisible) body part, fitted to that part's size, so limbs still animate and come off.
local Kit = require(script.Parent.ModelKit)
local Kit2 = require(script.Parent.ModelKit2)
-- GunKit (wall-buy guns): same tool on assets/design/OutbreakGuns/guns-kit.js
local Kit3 = require(script.Parent.GunKit)
-- ArmouryKit (armoury guns, one Claude Design file per gun): same tool on assets/design/OutbreakGuns/armoury-kit.js
local Kit4 = require(script.Parent.ArmouryKit)
-- BoxKit: the box guns after art pass 2 (tools/design/box_guns.py edits the ArmouryKit ones); wins over ArmouryKit
local Kit5 = require(script.Parent.BoxKit)
-- ModelKit3: bosses 2-4 (BossBoulder / BossBloat / BossAbom), same tool on assets/design/OutbreakZombies2/bosses-kit.js
local Kit6 = require(script.Parent.ModelKit3)
-- ModelKit4: THE HOLLOW's skeletons (Skeleton), same tool on assets/design/OutbreakZombies2/skeletons-kit.js
local Kit7 = require(script.Parent.ModelKit4)
-- MeleeKit: Armoury II melee (Karambit, Hawk, Tsukiyo, Firebreak, Ripsaw), same tool on assets/design/Armoury2/melee-kit.mjs
local KitMelee = require(script.Parent.MeleeKit)
-- AsylumKit: Map 2 (Blackwell Asylum) bosses + zombie types (OrderlyBoss, HeadDoctorBoss, PatientBoss, WardenBoss,
-- NurseZombie, StraitjacketZombie, VentCrawlerZombie, SleeperZombie), one Claude Design file each in assets/design/Map2Bosses:
-- node tools/design/kit_to_parts.mjs assets/design/Map2Bosses/asylum-*-kit.js > src/server/Build/AsylumKit.luau
local KitAsylum = require(script.Parent.AsylumKit)
-- LabKit: Map 3 (The Lab) hazmat zombies (SubjectZombie, DeconZombie, ContainmentZombie), same build as AsylumKit:
-- node tools/design/kit_to_parts.mjs assets/design/Map3Zombies/lab-subject-kit.js > src/server/Build/LabKit.luau
local KitLab = require(script.Parent.LabKit)
-- LabBossKit: Map 3 (The Lab) bosses (NightGuardBoss, ContainmentChiefBoss, OvergrownBoss, DirectorBoss), same build:
-- sh tools/design/lab_boss_kit.sh (kit_to_parts on assets/design/Map3Bosses/lab-*-kit.js)
local KitLabBoss = require(script.Parent.LabBossKit)
-- CharacterKit: the player character (Operator, the menu campfire's survivors), same tool on assets/design/Operator/operator-kit.js
local KitChar = require(script.Parent.CharacterKit)
-- LullabyKit: THE LULLABY (Blackwell easter egg wonder weapon), interim Parts-code model on the Thumper's frame
local KitLullaby = require(script.Parent.LullabyKit)
-- every weapon gets a clean-up pass by class (trims cut to their host, z-fighting faces made proud) + per-weapon shape fixes
local WeaponTidy = require(script.Parent.WeaponTidy)
-- the regular zombies' upgraded look (folded cloth, joined limbs, no ball joints): meshes put on the built rigs
local ZombieMesh = require(script.Parent.ZombieMesh)
local REV = "b33" -- bump when this builder changes how models come out (forces a rebuild at boot)

local VERSION = Kit.Version .. Kit2.Version .. Kit3.Version .. Kit4.Version .. Kit5.Version .. Kit6.Version .. Kit7.Version .. KitMelee.Version .. KitChar.Version .. KitAsylum.Version .. KitLab.Version .. KitLabBoss.Version .. KitLullaby.Version .. ZombieMesh.Version .. REV

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MAT = {
	Skin = Enum.Material.SmoothPlastic, SkinDark = Enum.Material.SmoothPlastic, Flesh = Enum.Material.SmoothPlastic,
	Blood = Enum.Material.SmoothPlastic, Bone = Enum.Material.SmoothPlastic, Teeth = Enum.Material.SmoothPlastic,
	Eye = Enum.Material.Neon, Hair = Enum.Material.Fabric, Cloth = Enum.Material.Fabric, ClothDark = Enum.Material.Fabric,
	Denim = Enum.Material.Fabric, Leather = Enum.Material.Leather, Steel = Enum.Material.Metal, SteelDark = Enum.Material.Metal,
	Polymer = Enum.Material.SmoothPlastic, Wood = Enum.Material.Wood, Glass = Enum.Material.Glass, Sleeve = Enum.Material.Fabric, Glove = Enum.Material.Leather,
	Kevlar = Enum.Material.Fabric, Armor = Enum.Material.SmoothPlastic, Visor = Enum.Material.Glass, Vein = Enum.Material.SmoothPlastic,
	Accent = Enum.Material.SmoothPlastic, Furniture = Enum.Material.SmoothPlastic, Brass = Enum.Material.Metal, ShellRed = Enum.Material.SmoothPlastic,
	Rope = Enum.Material.Fabric,
	-- modelled wood (grain strips, worn edges, stain as their own parts) stays flat; Roblox Wood texture read ugly
	WalnutDark = Enum.Material.SmoothPlastic, WalnutGrain = Enum.Material.SmoothPlastic, WalnutWorn = Enum.Material.SmoothPlastic,
	OilStain = Enum.Material.SmoothPlastic, SteelWorn = Enum.Material.Metal,
	-- Kit6 bosses (Claude Design): THE BOULDER's stone plates
	Stone = Enum.Material.Slate, StoneDark = Enum.Material.Slate, StoneLight = Enum.Material.Slate,
	-- Kit7 skeletons: the cold light deep in the eye sockets
	Soul = Enum.Material.Neon,
	-- Map 2 Warden: the greatcoat is worn wool (lead 2026-12-13: lifted from near-black so it reads at night)
	Coat = Enum.Material.Fabric, CoatWear = Enum.Material.Fabric,
	-- Map 3 hazmat suits (LabKit): the suit + its grime are cloth (the worked-mesh pass folds and rags them)
	Canvas = Enum.Material.Fabric, CanvasDirty = Enum.Material.Fabric,
	-- Map 3 bosses (LabBossKit): duty uniforms, the lab coat + suit are cloth; the Overgrown's wet skin is finish()ed
	Navy = Enum.Material.Fabric, NavyDark = Enum.Material.Fabric, LabCoat = Enum.Material.Fabric, LabCoatDirty = Enum.Material.Fabric,
	Suit = Enum.Material.Fabric, HazYellow = Enum.Material.Fabric, HazDark = Enum.Material.Fabric, Torch = Enum.Material.Metal,
	-- MeleeKit blades + fittings (the rest of its slots stay SmoothPlastic)
	BladeSteel = Enum.Material.Metal, BladeEdge = Enum.Material.Metal, Hamon = Enum.Material.Metal, Silver = Enum.Material.Metal,
	Gold = Enum.Material.Metal, Ito = Enum.Material.Fabric, Paracord = Enum.Material.Fabric, Tape = Enum.Material.Fabric,
}
-- design groups that stay out of the game model (Tsukiyo's scabbard is shown beside the sword in the viewer only)
local DROP = { Tsukiyo = { Saya = true } }
-- melee grips read skinny in first person (user 2026-11-27): the Handle group's cross-section grows by k about the
-- haft line (kit x = 0, y = 0, along Z) for parts centred at z >= zMin (the hands' end, not inside the head); skip = names
local THICK = {
	Hawk = { k = 1.35, zMin = -0.45, skip = "^HeadScrew" },
	Tsukiyo = { k = 1.25, zMin = 0.03 },
	Firebreak = { k = 1.4, zMin = -2 },
}
-- melee proportions (user 2026-11-27: "too long, the head not big enough"): along the haft (kit -Z from the grip at
-- z = 0) parts between the hand and headAt move in by `haft` (lengths along Z shrink with them); parts past headAt
-- (the head, the ferrule under it) grow by `head` about the head's base, which slides in with the haft. Markers too.
-- `butt` pulls the end behind the hand (z > 0) in the same way (the Firebreak's knob grazed the sleeve in swings).
-- `leftGrip` (shaped z) moves the left hand's marker: the Firebreak's left fist sits ~38% up the haft (Dead Island 2's
-- two-hand spacing, vault/models-vfx.md) instead of ~26%.
local SHAPE = {
	Firebreak = { headAt = -2.1, haft = 0.55, head = 1.55, butt = 0.8, leftGrip = -0.55 },
	Hawk = { headAt = -0.62, haft = 0.85, head = 1.25 },
}
local function shapePos(sh, v: Vector3): (Vector3, boolean)
	if v.Z >= 0 then
		return Vector3.new(v.X, v.Y, v.Z * (sh.butt or 1)), false
	elseif v.Z > sh.headAt then
		return Vector3.new(v.X, v.Y, v.Z * sh.haft), false
	end
	local base = Vector3.new(0, 0, sh.headAt)
	return base * sh.haft + (v - base) * sh.head, true
end
local function shaped(sh, e)
	local c = e.cf
	local cf = CFrame.new(c[1], c[2], c[3], c[4], c[5], c[6], c[7])
	local pos, inHead = shapePos(sh, cf.Position)
	local size = Vector3.new(e.size[1], e.size[2], e.size[3])
	if inHead then
		size *= sh.head
	elseif cf.Position.Z < 0 or sh.butt then
		local k = if cf.Position.Z < 0 then sh.haft else sh.butt
		local function f(a: Vector3)
			return math.sqrt(1 - a.Z * a.Z + (k * a.Z) ^ 2)
		end
		size = Vector3.new(size.X * f(cf.RightVector), size.Y * f(cf.UpVector), size.Z * f(cf.LookVector))
	end
	local copy = table.clone(e)
	copy.cf = { pos.X, pos.Y, pos.Z, c[4], c[5], c[6], c[7] }
	copy.size = { size.X, size.Y, size.Z }
	return copy
end
-- Wall guns have no wood texture and no wood detail slivers (grain, worn chips, bevel lines, checkering): flat dark
-- walnut parts only (user, 2026-11-25). Box guns keep theirs until the user gets to them.
local PLAIN_WOOD = { SMG = true, Shotgun = true, MG = true, Coachgun = true, Ranger = true, Patriot = true, Speakeasy = true }
local WALNUT = { ["6b4a2e"] = Color3.fromHex("40322a"), ["8a6a46"] = Color3.fromHex("4e3f33"), ["8a5a36"] = Color3.fromHex("4a3629") } -- muted: anything redder reads as orange plastic under the look
-- nudges (studs): the Shotgun's comb cut through the camera while aiming; the Speakeasy's notch was narrower than its blade
-- (the rest lift a detail off a face it shared a plane with: z-fighting)
local NUDGE = { MG = { AmmoLid = Vector3.new(0, 0.012, 0), ChargingSlot = Vector3.new(0.003, 0, 0) },
	Shotgun = { StockComb = Vector3.new(0, -0.03, 0) }, Speakeasy = { BoltFace = Vector3.new(0.003, 0, 0), RearSightLeft = Vector3.new(-0.008, 0, 0), RearSightRight = Vector3.new(0.008, 0, 0) } }
-- parts recoloured by name (hex): the pistols' mag body a lighter metal than the grip, so a fresh mag reads as its own part
-- going into the well (user 2026-11-28: it read as mesh clipping into the grip); the dark baseplate stays as its lip.
-- Ranger: its mag body matched the dark well, so the reload's line-up gap didn't read (reviewer, rifles v5); same class
-- fixed on the SMGs (Rattler's mag = its well's hex, Hornet's curved 3-piece body barely lighter)
local RECOLOR = { Pistol = { MagBody = "60646a" }, Sovereign = { MagBody = "54585d" }, Ranger = { MagBody = "62666b" },
	SMG = { MagBody1 = "62666b", MagBody2 = "62666b", MagBody3 = "62666b", MagBody4 = "62666b" }, Rattler = { MagBody = "62666b" }, Speakeasy = { MagBody = "62666b" },
	Vandal = { MagBody = "62666b" }, Mauler = { MagBody = "62666b" }, Bulwark = { MagBody = "62666b" } }
-- groups swapped out of the design kit. Speakeasy: a straight box mag instead of the drum (user's reference).
local OVERRIDE = {
	Speakeasy = {
		Mag = {
			{ name = "MagBody", shape = "Block", slot = "SteelDark", color = "34373a", size = { 0.058, 0.46, 0.105 }, cf = { 0, -0.115, -0.27, 0, 0, 0, 1 } },
			{ name = "MagSpine", shape = "Block", slot = "SteelDark", color = "34373a", size = { 0.034, 0.45, 0.014 }, cf = { 0, -0.12, -0.212, 0, 0, 0, 1 } },
			{ name = "MagNose", shape = "Block", slot = "SteelDark", color = "34373a", size = { 0.04, 0.45, 0.012 }, cf = { 0, -0.12, -0.327, 0, 0, 0, 1 } },
			{ name = "MagPressL", shape = "Block", slot = "Polymer", color = "2a2b29", size = { 0.003, 0.36, 0.034 }, cf = { -0.029, -0.14, -0.27, 0, 0, 0, 1 } },
			{ name = "MagPressR", shape = "Block", slot = "Polymer", color = "2a2b29", size = { 0.003, 0.36, 0.034 }, cf = { 0.029, -0.14, -0.27, 0, 0, 0, 1 } },
			{ name = "MagHole1", shape = "Cylinder", slot = "Brass", color = "b88e40", size = { 0.061, 0.012, 0.012 }, cf = { 0, -0.06, -0.235, 0, 0, 1, 0 } },
			{ name = "MagHole2", shape = "Cylinder", slot = "Brass", color = "b88e40", size = { 0.061, 0.012, 0.012 }, cf = { 0, -0.16, -0.235, 0, 0, 1, 0 } },
			{ name = "MagHole3", shape = "Cylinder", slot = "Brass", color = "b88e40", size = { 0.061, 0.012, 0.012 }, cf = { 0, -0.26, -0.235, 0, 0, 1, 0 } },
			{ name = "MagFloor", shape = "Block", slot = "Steel", color = "7b7e81", size = { 0.066, 0.016, 0.122 }, cf = { 0, -0.352, -0.27, 0, 0, 0, 1 } },
			{ name = "MagFloorLip", shape = "Block", slot = "Steel", color = "7b7e81", size = { 0.066, 0.024, 0.01 }, cf = { 0, -0.346, -0.336, 0, 0, 0, 1 } },
			{ name = "MagLips", shape = "Block", slot = "Steel", color = "7b7e81", size = { 0.048, 0.012, 0.09 }, cf = { 0, 0.119, -0.27, 0, 0, 0, 1 } },
			{ name = "MagRound", shape = "Cylinder", slot = "Brass", color = "b88e40", size = { 0.085, 0.026, 0.026 }, cf = { 0, 0.126, -0.27, 0.5, -0.5, 0.5, 0.5 } },
		},
	},
}
-- The kit's default grey-green reads yellow under the room's warm lamps; re-tune just those hexes
-- (variants that set their own skin colours keep them).
local building = "" -- asset being built (some tints don't apply to every asset)
local EXACT = { Operator = true } -- built 1:1 from the kit (see makePart)
local KEEP_STEEL = { Knife = true } -- the knife's honed edge should stay bright steel

local TINT = {
	["6c7862"] = Color3.fromRGB(86, 100, 92),
	["485241"] = Color3.fromRGB(58, 70, 64),
	["69665a"] = Color3.fromRGB(82, 80, 74),
	["7b7e81"] = Color3.fromRGB(66, 68, 72), -- Steel: gunmetal, the lamp turns raw steel near-white
}
local OWNER = { Muzzle = "Slide", Tip = "Blade", RightGrip = "RightArm", LeftGrip = "LeftArm", Grip = "Handle" }
local BODY = {
	Walker = { 1, 1, 1 },
	Runner = { 1.05, 0.8, 0.85 },
	Brute = { 1.3, 1.45, 1.3 },
}

local function axisScale(d: Vector3, s: Vector3): number
	return math.abs(d.X) * s.X + math.abs(d.Y) * s.Y + math.abs(d.Z) * s.Z
end

local function makePart(e, parent: Instance, base: CFrame, scale: Vector3?)
	local c = e.cf
	local cf = CFrame.new(c[1], c[2], c[3], c[4], c[5], c[6], c[7]) + (NUDGE[building] and NUDGE[building][e.name] or Vector3.zero)
	local size = Vector3.new(e.size[1], e.size[2], e.size[3])
	if scale then
		local r = cf.Rotation
		size = Vector3.new(size.X * axisScale(r.RightVector, scale), size.Y * axisScale(r.UpVector, scale), size.Z * axisScale(r.LookVector, scale))
		cf = r + cf.Position * scale
	end
	local p = Instance.new("Part")
	p.Name = e.name
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	local uniform = math.abs(size.Y - size.Z) < 0.01 and (e.shape == "Cylinder" or math.abs(size.X - size.Y) < 0.01)
	if e.shape ~= "Block" and uniform then
		p.Shape = Enum.PartType[e.shape]
	elseif e.shape ~= "Block" then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = e.shape == "Ball" and Enum.MeshType.Sphere or Enum.MeshType.Cylinder
		mesh.Parent = p
	end
	p.Size = size
	p.CFrame = base * cf
	local tint = TINT[e.color]
	if e.color == "7b7e81" and KEEP_STEEL[building] then
		tint = nil
	end
	p.Color = tint or Color3.fromHex(e.color)
	local recolor = RECOLOR[building] and RECOLOR[building][e.name]
	if recolor then
		p.Color = Color3.fromHex(recolor)
	end
	local glow = e.glow and e.slot ~= "Visor" -- the riot visor is tinted glass, not a light
	p.Material = glow and Enum.Material.Neon or MAT[e.slot] or Enum.Material.SmoothPlastic
	if PLAIN_WOOD[building] then
		if p.Material == Enum.Material.Wood or e.name:match("^Sling") then
			p.Material = Enum.Material.SmoothPlastic
		end
		p.Color = WALNUT[e.color] or p.Color
	end
	if glow and e.slot ~= "Eye" then
		p.Color = p.Color:Lerp(Color3.new(0, 0, 0), 0.3) -- bright Neon blows out in the dark (models-vfx: ~60-70%)
	end
	-- exact copies of the Claude Design model (user 2026-12-02: "1:1 copy ... exact details"): the kit's own colour on
	-- every part, flat SmoothPlastic like its viewer (no tints, no textured materials), Neon only where it glows
	if EXACT[building] then
		p.Color = Color3.fromHex(e.color)
		p.Material = if e.glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.Reflectance = if e.slot == "Lens" then 0.2 else 0
	end
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	p:SetAttribute("Slot", e.slot) -- weapon levels recolour the Furniture slot
	if e.slot == "Glass" or e.slot == "Visor" then
		-- gun optics: the aim line looks through two lenses, so a weapon's glass is only a faint tint (two 0.45
		-- lenses left ~20% of the view); props, levels and visors keep the stronger tint
		local gunGlass = e.slot == "Glass" and (Kit3.Assets[building] or Kit4.Assets[building]) and building ~= "MysteryBox"
		p.Transparency = gunGlass and 0.85 or 0.45
	end
	p.Parent = parent
	return p
end

local function biggestFirst(parts)
	table.sort(parts, function(a, b)
		return a.size[1] * a.size[2] * a.size[3] > b.size[1] * b.size[2] * b.size[3]
	end)
	return parts
end

local function attach(part: BasePart, name: string, pos)
	local a = Instance.new("Attachment")
	a.Name = name
	a.CFrame = part.CFrame:ToObjectSpace(CFrame.new(pos[1], pos[2], pos[3]))
	a.Parent = part
end

local function buildProp(name: string, groups)
	building = name
	local model = Instance.new("Model")
	model.Name = name
	local mains, markers = {}, {}
	for _, g in groups do
		if DROP[name] and DROP[name][g.group] then
			continue
		elseif g.marker then
			local pos = g.marker
			if SHAPE[name] and g.group == "LeftGrip" and SHAPE[name].leftGrip then
				pos = { pos[1], pos[2], SHAPE[name].leftGrip }
			elseif SHAPE[name] then
				local v = shapePos(SHAPE[name], Vector3.new(pos[1], pos[2], pos[3]))
				pos = { v.X, v.Y, v.Z }
			end
			table.insert(markers, { name = g.group, pos = pos })
		elseif #g.parts > 0 then
			local source = OVERRIDE[name] and OVERRIDE[name][g.group] or g.parts
			if PLAIN_WOOD[name] then
				local kept = {}
				for _, e in source do
					if e.slot ~= "Wood" and not (e.slot:match("^Walnut") and e.name:match("Grain")) then
						table.insert(kept, e)
					end
				end
				source = #kept > 0 and kept or source
			end
			local list = biggestFirst(source)
			local th = g.group == "Handle" and THICK[name]
			local function thick(e)
				if th and e.cf[3] >= th.zMin and not (th.skip and e.name:match(th.skip)) then
					return Vector3.new(th.k, th.k, 1)
				end
				return nil
			end
			local sh = SHAPE[name]
			local function put(e, parent)
				return makePart(if sh then shaped(sh, e) else e, parent, CFrame.identity, thick(e))
			end
			local main = put(list[1], model)
			main.Name = g.group
			for i = 2, #list do
				put(list[i], main)
			end
			mains[g.group] = main
			if g.group == "RightFist" then -- hidden until the knife is out (lane B toggles it)
				main.Transparency = 1
				for _, d in main:GetDescendants() do
					if d:IsA("BasePart") then
						d.Transparency = 1
					end
				end
			end
			for _, m in g.markers do
				local pos = m.pos
				if SHAPE[name] then
					local v = shapePos(SHAPE[name], Vector3.new(pos[1], pos[2], pos[3]))
					pos = { v.X, v.Y, v.Z }
				end
				table.insert(markers, { name = m.name, pos = pos, owner = g.group })
			end
		end
	end
	local primary = mains.Handle or mains.Root or model:FindFirstChildWhichIsA("BasePart")
	for _, m in markers do
		attach(mains[OWNER[m.name] or ""] or mains[m.owner or ""] or primary, m.name, m.pos)
	end
	if mains.Root then
		mains.Root.Transparency = 1
	end
	model.PrimaryPart = primary
	return model
end

local function toMotors(model: Model)
	for _, c in model:GetDescendants() do
		if c:IsA("AnimationConstraint") then
			local a0, a1 = c.Attachment0, c.Attachment1
			local motor = Instance.new("Motor6D")
			motor.Name = c.Name
			motor.Part0, motor.Part1 = a0.Parent, a1.Parent
			motor.C0, motor.C1 = a0.CFrame, a1.CFrame
			motor.Parent = a1.Parent
		end
	end
	for _, c in model:GetDescendants() do
		if c:IsA("AnimationConstraint") or c:IsA("BallSocketConstraint") or c:IsA("BaseScript") or c:IsA("WrapTarget") then
			c:Destroy()
		end
	end
end

local function buildZombie(name: string, groups)
	local b = BODY[name]
	local desc = Instance.new("HumanoidDescription")
	desc.HeightScale, desc.WidthScale, desc.DepthScale = b[1], b[2], b[3]
	desc.BodyTypeScale, desc.ProportionScale = 0, 0
	local rig = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	toMotors(rig)
	local face = rig.Head:FindFirstChildOfClass("Decal")
	if face then
		face:Destroy()
	end
	for _, g in groups do
		local body = rig:FindFirstChild(g.group)
		if body and g.parts then
			local scale = body.Size / Vector3.new(g.bounds[1], g.bounds[2], g.bounds[3])
			for _, e in g.parts do
				local p = makePart(e, body, body.CFrame, scale)
				local weld = Instance.new("WeldConstraint")
				weld.Part0, weld.Part1 = body, p
				weld.Parent = p
			end
			body.Transparency = 1
		end
	end
	rig.Name = name
	return rig
end

-- Custom-proportion rigs (Kit2): every body part sits where the design put it (no stretching onto a stock
-- R15 body), joined by Motor6Ds at the seams. Joint frames are world-aligned, so animation angles mean
-- the same as on the stock rigs. Each joint hangs Part1 from Part0 at Part1's top (Root: LowerTorso centre).
local JOINTS = {
	{ "Root", "HumanoidRootPart", "LowerTorso", 0 },
	{ "Waist", "LowerTorso", "UpperTorso", -1 },
	{ "Neck", "UpperTorso", "Head", -1 },
}
for _, side in { "Left", "Right" } do
	table.insert(JOINTS, { side .. "Shoulder", "UpperTorso", side .. "UpperArm", 1 })
	table.insert(JOINTS, { side .. "Elbow", side .. "UpperArm", side .. "LowerArm", 1 })
	table.insert(JOINTS, { side .. "Wrist", side .. "LowerArm", side .. "Hand", 1 })
	table.insert(JOINTS, { side .. "Hip", "LowerTorso", side .. "UpperLeg", 1 })
	table.insert(JOINTS, { side .. "Knee", side .. "UpperLeg", side .. "LowerLeg", 1 })
	table.insert(JOINTS, { side .. "Ankle", side .. "LowerLeg", side .. "Foot", 1 })
end

local function bodyPart(name: string, size: Vector3, cf: CFrame, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Transparency = 1
	p.CanCollide, p.CanTouch = false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Kit2 polish (build-reviewer): only the boils on the belly and the seam ooze glow (rims, drips and the
-- rest go matte bile green), the riot visor is dark tinted plastic (Glass renders pale), tiny bits cast no shadow.
local MATTE_BILE = Color3.fromHex("5f7f2c")
local function finish(p: BasePart, e, model: string)
	if model == "BossBloat" then
		-- THE SWELL keeps its glowing boils, sacs and ooze; only the drips and drool go matte
		if e.slot == "Bile" and (p.Name:match("Drip%d*$") or p.Name:match("Drool%d*$")) then
			p.Material = Enum.Material.SmoothPlastic
			p.Color = MATTE_BILE
		end
	elseif e.slot == "Bile" and not (p.Name:match("^Boil[DB][oe]") and not p.Name:match("Rim$")) and not p.Name:match("Ooze$") then
		p.Material = Enum.Material.SmoothPlastic
		p.Color = MATTE_BILE
	elseif e.slot == "Visor" then
		p.Material = Enum.Material.SmoothPlastic
		p.Color = Color3.fromHex("1b2a33")
		p.Transparency = 0.3
		p.Reflectance = 0.12
	elseif e.slot == "Membrane" then
		-- the Overgrown's skin stretched thin: see-through + wet (the ribs and the spore heart show through it)
		p.Material = Enum.Material.SmoothPlastic
		p.Transparency = 0.45
		p.Reflectance = 0.18
		p.CastShadow = false
	elseif e.slot == "WetSkin" or e.slot == "WetSkinDark" then
		p.Reflectance = 0.08
	end
	if math.max(p.Size.X, p.Size.Y, p.Size.Z) < 0.4 then
		p.CastShadow = false
	end
end

-- per-model body part scale on top of the design (grown from the part's bottom, so the neck stays put)
local GROW = { Boss = { Head = 1.3 } }

-- Map 2 extras: kit groups that are not one of the 15 body parts (the Orderly's Gurney) become their own invisible
-- box, joined by a Motor6D named after the group to PROP_PARENT (default the root), so FX can move it (Transform).
-- They are looks only: no hit box (CanQuery off), bullets pass to the body.
local PROP_PARENT = { IVStand = "LeftHand", KeyClub = "RightHand", KeyRing = "LowerTorso", Baton = "RightHand", Prod = "RightHand" }
-- removable layers: parts whose name matches get attr Layer = <name> (the Warden's phase 3 tears off every Layer "Coat")
local LAYERS = { WardenBoss = { Coat = "^Coat" } }
-- prop lights: a SpotLight on marker `at`, shining away from marker `from` (the Night Guard's torch: Boss/Orderly
-- brightens it and sweeps it with him when he aims a throw)
local SPOTS = { NightGuardBoss = { { at = "TorchBeam", from = "TorchBack", color = Color3.fromRGB(255, 236, 200), bright = 1.6, range = 24, angle = 36 } } }
local BODY_PARTS = { HumanoidRootPart = true }
for _, j in JOINTS do
	BODY_PARTS[j[3]] = true
end

local function buildCustom(name: string, groups)
	building = name
	local model = Instance.new("Model")
	model.Name = name
	local parts, extras = {}, {}
	for _, g in groups do
		if g.at then
			local a = g.at
			local k = GROW[name] and GROW[name][g.group] or 1
			local size = Vector3.new(g.bounds[1], g.bounds[2], g.bounds[3])
			local cf = CFrame.new(a[1], a[2], a[3], a[4], a[5], a[6], a[7]) * CFrame.new(0, size.Y * (k - 1) / 2, 0)
			local body = bodyPart(g.group, size * k, cf, model)
			for _, e in g.parts do
				local p = makePart(e, body, cf, k ~= 1 and Vector3.one * k or nil)
				finish(p, e, name)
				-- Map 2 kits design their own eye colour: Rig.make skips KeepColor parts when it recolours *Eye
				if (KitAsylum.Assets[name] or KitLab.Assets[name] or KitLabBoss.Assets[name]) and e.name:match("Eye$") then
					p:SetAttribute("KeepColor", true)
				end
				for layer, pattern in LAYERS[name] or {} do
					if e.name:match(pattern) then
						p:SetAttribute("Layer", layer)
					end
				end
				local weld = Instance.new("WeldConstraint")
				weld.Part0, weld.Part1 = body, p
				weld.Parent = p
			end
			-- kit markers (Map 2 kits: GurneyHandleL, ElectrodeL, SyringeHand...) -> Attachments for FX + animation
			for _, m in g.markers or {} do
				local a = Instance.new("Attachment")
				a.Name = m.name
				a.Position = Vector3.new(m.pos[1], m.pos[2], m.pos[3]) * k
				a.Parent = body
			end
			for _, sp in SPOTS[name] or {} do
				local at, from = body:FindFirstChild(sp.at), body:FindFirstChild(sp.from)
				if at and from and at:IsA("Attachment") and from:IsA("Attachment") then
					at.CFrame = CFrame.lookAt(at.Position, at.Position + (at.Position - from.Position))
					local l = Instance.new("SpotLight")
					l.Name = "Spot"
					l.Face = Enum.NormalId.Front
					l.Color, l.Brightness, l.Range, l.Angle, l.Shadows = sp.color, sp.bright, sp.range, sp.angle, false
					l.Parent = at
				end
			end
			parts[g.group] = body
			if not BODY_PARTS[g.group] then
				body.CanQuery, body.Massless = false, true
				table.insert(extras, g.group)
			end
		end
	end
	-- the collision box: torso-wide, 2 high, centred on the hips (feet are at y = 0 in the kit)
	local lt = parts.LowerTorso
	local rootSize = Vector3.new(math.clamp(lt.Size.X, 1.6, 3), 2, math.clamp(lt.Size.Z, 1, 2))
	local root = bodyPart("HumanoidRootPart", rootSize, CFrame.new(lt.Position), model)
	parts.HumanoidRootPart = root
	for _, j in JOINTS do
		local p0, p1 = parts[j[2]], parts[j[3]]
		if p0 and p1 then
			local at = j[4] == 0 and p1.Position or (p1.CFrame * CFrame.new(0, j[4] * p1.Size.Y / 2, 0)).Position
			local frame = CFrame.new(at)
			local motor = Instance.new("Motor6D")
			motor.Name = j[1]
			motor.Part0, motor.Part1 = p0, p1
			motor.C0, motor.C1 = p0.CFrame:ToObjectSpace(frame), p1.CFrame:ToObjectSpace(frame)
			motor.Parent = p1
			for _, pair in { { p0, motor.C0 }, { p1, motor.C1 } } do
				local att = Instance.new("Attachment")
				att.Name = j[1] .. "RigAttachment"
				att.CFrame = pair[2]
				att.Parent = pair[1]
			end
		end
	end
	for _, group in extras do
		local p0, p1 = parts[PROP_PARENT[group] or "HumanoidRootPart"], parts[group]
		local frame = CFrame.new(p1.Position)
		local motor = Instance.new("Motor6D")
		motor.Name = group
		motor.Part0, motor.Part1 = p0, p1
		motor.C0, motor.C1 = p0.CFrame:ToObjectSpace(frame), p1.CFrame:ToObjectSpace(frame)
		motor.Parent = p1
	end
	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R15
	hum.HipHeight = root.Position.Y - rootSize.Y / 2
	Instance.new("Animator").Parent = hum
	hum.Parent = model
	model.PrimaryPart = root
	return model
end

local Build = {}

function Build.build()
	local models = ReplicatedStorage:FindFirstChild("Models") or Instance.new("Folder")
	models.Name = "Models"
	-- the first-person sleeve meshes live in here but are not ours to build (Build/ArmSleeves): carried over, or the bake
	-- strips the arms back to plain blocks (it did on 2026-12-16, in both places)
	local sleeves = models:FindFirstChild("ArmSleeves")
	if sleeves then
		sleeves.Parent = nil
	end
	models:ClearAllChildren()
	if sleeves then
		sleeves.Parent = models
	end
	local weapons = Instance.new("Folder")
	weapons.Name = "Weapons"
	weapons.Parent = models
	local zombies = Instance.new("Folder")
	zombies.Name = "Zombies"
	zombies.Parent = models

	for name, groups in Kit.Assets do
		local kind = name:match("^%a+")
		if kind == "Walker" then
			-- Walker variants live in a folder; Rig picks one at random per spawn
			local folder = zombies:FindFirstChild("Walker") or Instance.new("Folder")
			folder.Name = "Walker"
			folder.Parent = zombies
			local model = buildZombie(kind, groups)
			model.Name = name == "Walker" and "Walker1" or name
			model.Parent = folder
		elseif BODY[kind] then
			buildZombie(kind, groups).Parent = zombies
		elseif name == "Arms" then
			buildProp(name, groups).Parent = models
		else
			local m = buildProp(name, Kit5.Assets[name] or groups) -- BoxKit may replace a starter gun too (Pistol)
			WeaponTidy.run(m)
			m.Parent = weapons
		end
	end
	for name, groups in Kit2.Assets do
		buildCustom(name, groups).Parent = zombies
	end
	for name, groups in Kit6.Assets do
		buildCustom(name, groups).Parent = zombies
	end
	for name, groups in Kit7.Assets do
		buildCustom(name, groups).Parent = zombies
	end
	for name, groups in KitAsylum.Assets do
		buildCustom(name, groups).Parent = zombies
	end
	for name, groups in KitLab.Assets do
		buildCustom(name, groups).Parent = zombies
	end
	for name, groups in KitLabBoss.Assets do
		buildCustom(name, groups).Parent = zombies
	end
	for name, groups in Kit3.Assets do
		local m = buildProp(name, groups)
		WeaponTidy.run(m)
		m.Parent = weapons
	end
	for name, groups in Kit4.Assets do
		groups = Kit5.Assets[name] or groups
		-- the box is a prop the client clones per spot (World/MysteryBox), not a weapon
		local m = buildProp(name, groups)
		if name ~= "MysteryBox" then
			WeaponTidy.run(m)
		end
		m.Parent = name == "MysteryBox" and models or weapons
	end
	for name, groups in KitMelee.Assets do
		local m = buildProp(name, groups)
		WeaponTidy.run(m)
		m.Parent = weapons
	end
	for name, groups in KitLullaby.Assets do
		local m = buildProp(name, groups)
		WeaponTidy.run(m)
		m.Parent = weapons
	end
	local chars = Instance.new("Folder")
	chars.Name = "Characters"
	chars.Parent = models
	for name, groups in KitChar.Assets do
		buildCustom(name, groups).Parent = chars
	end
	-- the zombies' and bosses' meshes (Build/ZombieMesh; fetched, so this waits): a failed one keeps its part look
	local waiting, failed = 0, {}
	for _, d in zombies:GetChildren() do
		for _, m in d:IsA("Folder") and d:GetChildren() or { d } do
			waiting += 1
			task.spawn(function()
				local ran, ok, why = pcall(ZombieMesh.apply, m, m.Name)
				if not (ran and ok) then
					table.insert(failed, m.Name .. ": " .. tostring(ran and why or ok))
				end
				waiting -= 1
			end)
		end
	end
	while waiting > 0 do
		task.wait()
	end
	if #failed > 0 then
		warn("[Outbreak] zombies left on their old look: " .. table.concat(failed, "; "))
	end
	models:SetAttribute("Kit", #failed == 0 and VERSION or "incomplete")
	models.Parent = ReplicatedStorage
	return "built " .. #models:GetDescendants()
end

-- the sleeve meshes, fetched if the place lost them (a failure leaves the plain block arms, as before)
local function ensureSleeves()
	local models = ReplicatedStorage:FindFirstChild("Models")
	if models and not models:FindFirstChild("ArmSleeves") then
		local ok, res = pcall(require(script.Parent.ArmSleeves).apply)
		warn("[Outbreak] the place had no arm sleeves: " .. (if ok then "fetched " else "FAILED ") .. tostring(res))
	end
end

function Build.ensure()
	local models = ReplicatedStorage:FindFirstChild("Models")
	local have = models and models:GetAttribute("Kit")
	if have == VERSION then
		print("[Outbreak] Models baked in the place (kit " .. VERSION .. "): no build")
		ensureSleeves()
		return
	end
	local t = os.clock()
	local res = Build.build()
	print(("[Outbreak] building Models from kit %s %s in %.2f s (the place has %s: bake it, BuildModels.bake() in Edit)"):format(VERSION, res, os.clock() - t, tostring(have)))
	ensureSleeves()
end

-- Edit-time bake (fast-load 2026-12-03): builds Models + Drops in the open place, one undo step. Save the place after
-- (Team Create: File > Save, then publish) so servers find Kit == VERSION and skip the build.
function Build.bake()
	assert(not game:GetService("RunService"):IsRunning(), "bake runs in Edit, not in Play (a Play build is never saved)")
	local History = game:GetService("ChangeHistoryService")
	local rec = History:TryBeginRecording("BakeModels")
	local t = os.clock()
	local ok, res = pcall(Build.build)
	if ok then
		ok, res = pcall(function()
			require(script.Parent.BuildDrops).build()
			return res
		end)
	end
	if ok then
		ensureSleeves()
	end
	if rec then
		History:FinishRecording(rec, ok and Enum.FinishRecordingOperation.Commit or Enum.FinishRecordingOperation.Cancel)
	end
	assert(ok, res)
	local out = ("baked Models kit %s: %s instances in %.2f s"):format(VERSION, #ReplicatedStorage.Models:GetDescendants(), os.clock() - t)
	print("[Outbreak] " .. out)
	return out
end

-- Edit-time look at ONE Map 2 model without touching ReplicatedStorage.Models (skill dawn-design-part, "Boss models"):
-- clone the Build folder, require the clone, then Build.preview("OrderlyBoss", CFrame.new(0, 0, 0)) -> the model, anchored
-- in workspace, feet at the given CFrame. Destroy it after the capture.
function Build.preview(name: string, at: CFrame?)
	local groups = KitAsylum.Assets[name] or KitLab.Assets[name] or KitLabBoss.Assets[name]
	assert(groups, name .. " is not in AsylumKit, LabKit or LabBossKit")
	local m = buildCustom(name, groups)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	local root = m.HumanoidRootPart
	local hum = m:FindFirstChildOfClass("Humanoid")
	m:PivotTo((at or CFrame.identity) * CFrame.new(0, hum.HipHeight + root.Size.Y / 2, 0))
	m.Parent = workspace
	return m
end

Build.VERSION = VERSION

return Build
