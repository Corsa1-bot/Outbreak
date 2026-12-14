-- Weapon feel FX: muzzle smoke + lingering wisp, physical shell casings, the dropped mag,
-- and the weapon sounds tied to shots and animation cues.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Fx = require(script.Parent.Fx)
local Quality = require(script.Parent.Quality)
local Sfx = require(script.Parent.Sfx)
local Look = require(script.Parent.Parent.World.Look)
local ShotMod = require(script.Parent.ShotMod)

local player = Players.LocalPlayer
local MAX_CASINGS, MAX_MAGS = 16, 4
local CASING_LIFE, MAG_LIFE = 5, 8
local BRASS = Color3.fromRGB(184, 142, 64)
-- spent case per gun: size, colour (shotgun = red hull, kicked out by the pump)
local CASES = {
	Pistol = { Vector3.new(0.07, 0.035, 0.035), BRASS },
	SMG = { Vector3.new(0.07, 0.035, 0.035), BRASS },
	MG = { Vector3.new(0.11, 0.04, 0.04), BRASS },
	Shotgun = { Vector3.new(0.2, 0.075, 0.075), Color3.fromRGB(142, 42, 34) },
	Coachgun = { Vector3.new(0.2, 0.075, 0.075), Color3.fromRGB(142, 42, 34) },
	Ranger = { Vector3.new(0.1, 0.04, 0.04), BRASS },
	Patriot = { Vector3.new(0.08, 0.035, 0.035), BRASS },
	Speakeasy = { Vector3.new(0.07, 0.04, 0.04), BRASS },
	Warden = { Vector3.new(0.06, 0.04, 0.04), BRASS },
	Longbow = { Vector3.new(0.13, 0.045, 0.045), BRASS },
	Brigand = { Vector3.new(0.08, 0.035, 0.035), BRASS },
	Hammer = { Vector3.new(0.11, 0.04, 0.04), BRASS },
	Mauler = { Vector3.new(0.2, 0.075, 0.075), Color3.fromRGB(142, 42, 34) },
	Rattler = { Vector3.new(0.07, 0.035, 0.035), BRASS },
	-- Armoury II
	Sovereign = { Vector3.new(0.08, 0.05, 0.05), BRASS },
	Vandal = { Vector3.new(0.07, 0.035, 0.035), BRASS },
	Kestrel = { Vector3.new(0.08, 0.035, 0.035), BRASS },
	Bulwark = { Vector3.new(0.11, 0.04, 0.04), BRASS },
}
-- reload cue sounds that differ per gun
-- dropped mags, hulls and casings: the Gibs group meets the world but not the players or zombies (Services/Physics), so a
-- dropped mag falls to the floor instead of resting on the player's own invisible root part in view (review N1)
local DEBRIS = "Gibs"

local CUE_SOUND = {
	-- Thumper break-open reload, one take per step (Poses.cues.breakSingle; 2026-11-28 user: the old one was off)
	Thumper = { Latch = "ThumperLatch", BreakOpen = "ThumperOpen", CaseOut = "ThumperCaseOut", ShellIn = "ThumperRoundIn",
		Seat = "ThumperSeat", BreakClose = "ThumperClose", Slap = "ThumperSlap" },
	-- THE LULLABY: the Thumper's frame and break-open, the same takes
	Lullaby = { Latch = "ThumperLatch", BreakOpen = "ThumperOpen", CaseOut = "ThumperCaseOut", ShellIn = "ThumperRoundIn",
		Seat = "ThumperSeat", BreakClose = "ThumperClose", Slap = "ThumperSlap" },
	SMG = { Slide = "SMGBolt" },
	MG = { Slide = "MGBolt", MagOut = "MGBelt", MagPull = "MGBelt" },
	Hammer = { Slide = "MGBolt", MagPull = "MGBelt" },
	Rattler = { Slide = "SMGBolt" },
	Brigand = { Slide = "SMGBolt" },
	Mauler = { Slide = "MGBolt" },
	Longbow = { Slide = "BoltUp" },
	ArcCoil = { Slide = "ArcCoilPower", MagPull = "NovaVent" },
	Vandal = { MagPull = "VandalMagOut", MagIn = "VandalMagIn", BoltBack = "VandalChargeBack", BoltRelease = "VandalChargeHome",
		MagCatch = "VandalDry" },
	Kestrel = { MagPull = "KestrelMagOut", MagIn = "KestrelMagIn", BoltBack = "KestrelBoltBack", BoltRelease = "KestrelBoltHome",
		MagCatch = "KestrelDry" },
	Bulwark = { MagPull = "BulwarkMagOut", MagIn = "BulwarkMagIn", BoltBack = "BulwarkBoltBack", BoltRelease = "BulwarkBoltHome",
		MagCatch = "BulwarkDry" },
	Quarrel = { Tip = "QuarrelDrawGrab", DrawGrab = "QuarrelDrawGrab", Cock = "QuarrelCock", Latch = "QuarrelLatch", BoltDraw = "QuarrelBoltDraw",
		BoltRail = "QuarrelBoltRail", BoltSeat = "QuarrelBoltSeat" },
	-- feel pass: each step of the keyframed reloads (Poses.RELOAD) has its own take, on the keyframe it belongs to
	Sovereign = { MagRelease = "SovereignMagRelease", MagOut = "SovereignMagOut", MagCatch = "SovereignMagCatch", MagIn = "SovereignMagIn",
		SlideRelease = "SovereignSlide" },
}
-- the dry click when the mag is empty, per gun (default DryFire)
local DRY = { Sovereign = "SovereignDry", Vandal = "VandalDry", Kestrel = "KestrelDry", Bulwark = "BulwarkDry", Quarrel = "QuarrelDry" }

local GunFX = {}

-- where the held gun's muzzle is drawn (nil when it isn't), for bolts and rounds that must start there
local held
function GunFX.muzzleAt()
	return held and held.muzzle and held.model.Parent and held.muzzle.WorldPosition or nil
end

local SMOKE = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(190, 188, 182)),
	Size = NumberSequence.new(0.08, 0.5),
	Transparency = NumberSequence.new(0.55, 1),
	Lifetime = NumberRange.new(0.6, 1.1),
	Speed = NumberRange.new(0.6, 1.6),
	SpreadAngle = Vector2.new(15, 15),
	Acceleration = Vector3.new(0, 1.2, 0),
	Drag = 2.5,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-40, 40),
	EmissionDirection = Enum.NormalId.Front,
})
local WISP = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(200, 198, 192)),
	Size = NumberSequence.new(0.04, 0.22),
	Transparency = NumberSequence.new(0.7, 1),
	Lifetime = NumberRange.new(0.9, 1.4),
	Speed = NumberRange.new(0.2, 0.5),
	SpreadAngle = Vector2.new(8, 8),
	Acceleration = Vector3.new(0, 1.6, 0),
	Rate = 7,
})
local PHYS = PhysicalProperties.new(2, 0.4, 0.45)

local heat, lastShot, hot = 0, 0, false
local current
local casings, mags = {}, {}

local function keep(list, max, part, life)
	max = Quality.cap(max, 4) -- (fewer lying about on a low device budget, FX/Quality)
	table.insert(list, part)
	while #list > max do
		table.remove(list, 1):Destroy()
	end
	task.delay(life * Quality.lifeScale(), function() -- (shorter in performance mode)
		local i = table.find(list, part)
		if i then
			table.remove(list, i)
		end
		part:Destroy()
	end)
end

-- Clink on the first couple of hard landings.
local function clinks(part, sound, times)
	local last = 0
	part.Touched:Connect(function(other)
		local now = os.clock()
		if times > 0 and now - last > 0.12 and other.CanCollide and part.AssemblyLinearVelocity.Magnitude > 2.5 then
			times -= 1
			last = now
			Sfx.play(sound, part.Position)
		end
	end)
end

local function playerVelocity()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root and root.AssemblyLinearVelocity or Vector3.zero
end

-- Called once per rigged weapon by Viewmodel.
function GunFX.setup(gun)
	if not gun.muzzle then
		return
	end
	gun.smoke = SMOKE:Clone()
	gun.smoke.Parent = gun.muzzle
	gun.wisp = WISP:Clone()
	gun.wisp.Parent = gun.muzzle
	gun.port = gun.model:FindFirstChild("EjectionPort", true)
	-- Nova: the reload's vent puffs off its side vents (VentL2), rising off the gun (out to its left it billowed at
	-- the eye in the turned load pose and hid the cell dropping out, Play video)
	local vent = gun.model:FindFirstChild("VentL2", true)
	if vent and vent:IsA("BasePart") then
		local at = Instance.new("Attachment")
		at.Parent = vent
		gun.vent = SMOKE:Clone()
		gun.vent.Parent = at
	end
end

function GunFX.equip(gun)
	held = gun
	local c = Weapons[gun.name]
	if not (type(c) == "table" and (c.KnifeSlot or c.Melee)) then -- no gun-grab rattle for blades
		Sfx.play("GunGrab")
	end
end

local function ejectCasing(gun)
	local cam = workspace.CurrentCamera.CFrame
	local port = gun.port
	local from = port and (port:IsA("Attachment") and port.WorldPosition or port.Position) or gun.muzzle.WorldPosition
	local case = CASES[gun.name] or CASES.Pistol
	local c = Instance.new("Part")
	c.Name = "Casing"
	c.Shape = Enum.PartType.Cylinder
	c.Size = case[1]
	c.Color = case[2]
	c.Material = Enum.Material.Metal
	c.CanQuery = false
	c.CastShadow = false
	c.CustomPhysicalProperties = PHYS
	c.CollisionGroup = DEBRIS
	c.CFrame = CFrame.new(from) * cam.Rotation * CFrame.Angles(0, math.rad(90), 0)
	c.Parent = Fx.folder
	c.AssemblyLinearVelocity = playerVelocity()
		+ cam.RightVector * (5 + math.random() * 2)
		+ cam.UpVector * (4 + math.random() * 2)
		- cam.LookVector * math.random()
	c.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 40
	clinks(c, "ShellClink", 2)
	keep(casings, MAX_CASINGS, c, CASING_LIFE)
end

-- a copy of a viewmodel shell (rim, brass, hull welded together) thrown from where it sits
local function flingHull(parts, i, toss)
	local hull
	parts = table.clone(parts)
	table.sort(parts, function(a, b) -- the hull body (biggest part) carries the physics
		return a.Size.Magnitude > b.Size.Magnitude
	end)
	for _, p in parts do
		if p.Transparency < 1 then
			local c = p:Clone()
			c:ClearAllChildren()
			c.Anchored, c.CanQuery, c.CanTouch, c.CastShadow = false, false, hull == nil, false
			c.CanCollide = hull == nil
			c.CollisionGroup = DEBRIS
			c.Massless = hull ~= nil
			c.LocalTransparencyModifier = 0
			c.CFrame = p.CFrame
			if hull then
				local weld = Instance.new("WeldConstraint")
				weld.Part0, weld.Part1 = hull, c
				weld.Parent = c
				c.Parent = hull -- goes with the hull when it's cleaned up
			else
				hull = c
				c.CustomPhysicalProperties = PHYS
				c.Parent = Fx.folder
			end
		end
	end
	if not hull then
		return
	end
	local cam = workspace.CurrentCamera.CFrame
	hull.AssemblyLinearVelocity = toss -- flicked out of the hand (Thumper): away to the left, low, tumbling
			and playerVelocity() + cam.UpVector * (2.5 + math.random()) - cam.RightVector * (5 + math.random() * 1.5) - cam.LookVector * 0.5
		or playerVelocity() + cam.UpVector * (6 + math.random() * 1.5)
			- cam.LookVector * (2 + math.random()) + cam.RightVector * (i == 1 and 1.6 or 0.6)
	hull.AssemblyAngularVelocity = cam.RightVector * (12 + math.random() * 6) + cam.LookVector * (math.random() - 0.5) * 8
	clinks(hull, "ShellClink", 2)
	keep(casings, MAX_CASINGS, hull, CASING_LIFE)
end

local function dropMag(gun, tossed)
	local source = gun.Mag and gun.Mag.Part1
	if not source then
		return
	end
	local mag = source:Clone()
	for _, d in mag:GetDescendants() do
		if d:IsA("JointInstance") or d:IsA("WeldConstraint") then
			d:Destroy()
		end
	end
	for _, p in { mag, table.unpack(mag:GetDescendants()) } do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.CanQuery = false
			p.CanTouch = p == mag
			p.CanCollide = p == mag
			p.CollisionGroup = DEBRIS
			p.Massless = p ~= mag
			if gun.magParts then
				p.Transparency = gun.magParts[source] or 0
			end
			if p ~= mag then
				local weld = Instance.new("WeldConstraint")
				weld.Part0, weld.Part1 = mag, p
				weld.Parent = p
			end
		end
	end
	mag.CustomPhysicalProperties = PHYS
	mag.CFrame = source.CFrame
	mag.Parent = Fx.folder
	mag.AssemblyLinearVelocity = playerVelocity() - source.CFrame.UpVector * 3
	if tossed then
		-- thrown off to the left, tumbling
		local cam = workspace.CurrentCamera.CFrame
		mag.AssemblyLinearVelocity = playerVelocity() - cam.RightVector * 5 + cam.LookVector * 5 + Vector3.new(0, 5, 0)
	end
	mag.AssemblyAngularVelocity = workspace.CurrentCamera.CFrame.RightVector * (math.random() * 4 - 2)
	clinks(mag, "MagDrop", 2)
	keep(mags, MAX_MAGS, mag, MAG_LIFE)
end

-- every shot: crack/body takes + a mechanical layer (Config/Sounds, takes rotate + pitch/volume jitter)
local LAYERS = {
	Pistol = { "PistolFire" },
	SMG = { "SMGFire", "SMGBoltClack" },
	Shotgun = { "ShotgunFire", "ShotgunBody" },
	MG = { "MGFire", "GunBody", "MGBeltRattle" },
	Coachgun = { "CoachFire", "ShotgunBody" },
	Ranger = { "RangerFire", "GunBody", "RangerAction" },
	Patriot = { "PatriotFire", "SMGBoltClack" },
	Speakeasy = { "SpeakeasyFire", "GunBody", "SMGBoltClack" },
	Nova = { "NovaFire", "NovaBody" },
	Warden = { "WardenFire", "GunBody" },
	Longbow = { "LongbowFire", "LongbowBody" },
	Brigand = { "BrigandFire", "GunBody", "SMGBoltClack" },
	Hammer = { "HammerFire", "GunBody", "MGBeltRattle" },
	Mauler = { "MaulerFire", "ShotgunBody" },
	Rattler = { "RattlerFire", "SMGBoltClack" },
	Thumper = { "ThumperFire", "GunBody" },
	Lullaby = { "LullabyFire", "GunBody" },
	ArcCoil = { "ArcFire", "ArcBody" },
	Gale = { "GaleFire" },
	-- Armoury II: the closest licensed sets for now
	Sovereign = { "SovereignFire", "SovereignBoom", "SovereignClack", "SovereignTail" }, -- 2026-11-28 .50: crack + boom + slide + tail
	Vandal = { "VandalFire", "SMGBoltClack" },
	Kestrel = { "KestrelFire", "GunBody", "SMGBoltClack" },
	Bulwark = { "BulwarkFire", "GunBody" },
	Quarrel = { "QuarrelFire" },
}
local INDOOR = { [1] = true, [2] = true, [4] = true } -- shop, garage, diner (as World/Ambience)
local lastTail = 0

function GunFX.shot(gun)
	current = gun
	lastShot = os.clock()
	heat = math.min(heat + 1, 8)
	-- a gunsmith muzzle device (suppressor / compensator) treats every layer and the tail (FX/ShotMod)
	local mod = ShotMod.of(player, gun.name)
	ShotMod.play(gun.name, LAYERS[gun.name] or { Weapons[gun.name].Fire or "PistolFire" }, mod)
	-- the room or the night answers: a distant report outside, a short slap indoors (not every auto round)
	local now = os.clock()
	-- (a suppressed shot has none: the tails are Delay sounds, so a volume scale on them never applied)
	if now - lastTail > 0.22 and not (mod and mod.kind == "Suppressed") then
		lastTail = now
		local inside = Look.inside
		if inside == nil then
			inside = INDOOR[Look.zone or 0] == true
		end
		Sfx.play(inside and "GunTailIn" or "GunTailOut")
	end
	if gun.smoke then
		gun.smoke:Emit((gun.Pump or gun.Barrels) and 5 or 2)
		-- pump and break-action guns keep their hulls until the action opens; energy weapons have none
		local cfg = Weapons[gun.name]
		-- (a revolver keeps its empties in the cylinder until the reload dumps them: Warden review)
		if not gun.Pump and not gun.Barrels and not gun.Cylinder and not cfg.Wonder and not cfg.Projectile then
			ejectCasing(gun)
		end
	end
end

function GunFX.charge(gun)
	Sfx.play(gun.name .. "Charge")
end

function GunFX.dry(gun)
	Sfx.play(gun and DRY[gun.name] or "DryFire")
end

local CUES = {
	MagOut = function(gun)
		Sfx.play("MagOut")
		dropMag(gun)
	end,
	-- the hand takes the mag with it (nothing falls)
	MagPull = function()
		Sfx.play("MagOut")
	end,
	MagToss = function(gun)
		dropMag(gun, true)
	end,
	-- the mag catching on the edge of the well
	MagCatch = function()
		Sfx.play("DryFire")
	end,
	-- Nova: the spent cell vents, the fresh one spins up
	Vent = function(gun)
		Sfx.play("NovaVent")
		if gun and gun.vent then
			gun.vent:Emit(6)
		end
	end,
	PowerUp = function(gun)
		Sfx.play(gun.name .. "Power")
	end,
	SlideBack = function()
		Sfx.play("BoltUp")
	end,
	Pump = function()
		Sfx.play("ShotgunPump")
	end,
	Eject = ejectCasing,
	ShellIn = function()
		Sfx.play("ShellIn")
	end,
	Belt = function(gun)
		if gun and gun.belt then
			Sfx.play("MGBelt")
		end
	end,
	BreakOpen = function()
		Sfx.play("CoachOpen")
	end,
	BreakClose = function()
		Sfx.play("CoachClose")
	end,
	BoltUp = function()
		Sfx.play("BoltUp")
	end,
	BoltHome = function()
		Sfx.play("BoltHome")
	end,
	CylinderOut = function()
		Sfx.play("CylinderOut")
	end,
	CylinderIn = function()
		Sfx.play("CylinderIn")
	end,
	-- revolver: the ejector rod dumps all six empties out of the BACK of the swung-out cylinder, each from its own
	-- chamber (Warden review A1: they used to fly out of the muzzle like a pistol's brass)
	RevolverEject = function(gun)
		local rims = {}
		for _, p in gun.cylRounds or {} do
			if p.Name:match("^CaseRim%d") then
				table.insert(rims, p)
			end
		end
		local grip = gun.model:FindFirstChild("Grip", true)
		if #rims == 0 or not grip then
			for i = 0, 5 do
				task.delay(i * 0.02, ejectCasing, gun)
			end
			return
		end
		local g = grip.WorldCFrame
		local back = g.ZVector -- out of the cylinder's rear face (the muzzle is up: it points down)
		local case = CASES[gun.name] or CASES.Pistol
		for i, rim in rims do
			task.delay((i - 1) * 0.012, function()
				local c = Instance.new("Part")
				c.Name = "Casing"
				c.Shape = Enum.PartType.Cylinder
				c.Size = case[1]
				c.Color = case[2]
				c.Material = Enum.Material.Metal
				c.CanQuery = false
				c.CastShadow = false
				c.CustomPhysicalProperties = PHYS
				c.CollisionGroup = DEBRIS -- (the world, not players / zombies: like the other casings, #389)
				-- a cylinder part's axis is its X: lay it along the bore, sitting where the round's rim was
				c.CFrame = CFrame.fromMatrix(rim.Position + back * case[1].X * 0.5, back, g.YVector)
				c.Parent = Fx.folder
				c.AssemblyLinearVelocity = playerVelocity() + back * (2.5 + math.random() * 1.5)
					+ g.XVector * (math.random() - 0.5) * 1.2 + g.YVector * (math.random() - 0.5) * 1.2
				c.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 12
				clinks(c, "ShellClink", 2)
				keep(casings, MAX_CASINGS, c, CASING_LIFE)
			end)
		end
	end,
	-- break-action: the extractor flicks both hulls out of the open chambers, back over the shoulder
	ShellsOut = function(gun)
		if not gun.shells then
			ejectCasing(gun)
			task.delay(0.04, ejectCasing, gun)
			return
		end
		for i, sh in gun.shells do
			flingHull(sh.parts, i)
		end
	end,
	CaseToss = function(gun) -- the hand flicks the spent case away (Thumper); the empty aluminium case clatters down
		Sfx.play("ThumperCaseLand")
		for i, sh in gun.shells or {} do
			flingHull(sh.parts, i, true)
		end
	end,
	MagIn = function()
		Sfx.play("MagIn")
	end,
	Slide = function()
		Sfx.play("Slide")
	end,
	Swing = function()
		Sfx.play("KnifeSwing")
	end,
}

-- the keyframed reloads' step names fall back to a gun's older cue (its own Slide sound, the generic bolt-up) when it
-- has no take of its own for that step
local ALIAS = { BoltRelease = "Slide", BoltBack = "SlideBack", SlideRelease = "Slide" }

function GunFX.cue(name, gun)
	local own = gun and CUE_SOUND[gun.name] and CUE_SOUND[gun.name][name]
	if not own and not CUES[name] and ALIAS[name] then
		return GunFX.cue(ALIAS[name], gun)
	end
	if own then
		Sfx.play(own)
		if name == "MagOut" then
			dropMag(gun)
		end
		return
	end
	local fn = CUES[name]
	if fn then
		fn(gun)
	end
end

-- After rapid fire, a thin wisp keeps rising from the barrel until it cools.
RunService.Heartbeat:Connect(function(dt)
	if heat <= 0 then
		return
	end
	heat = math.max(0, heat - dt * 0.8)
	hot = heat >= 3 or (hot and heat > 0.6)
	if current and current.wisp then
		current.wisp.Enabled = hot and os.clock() - lastShot > 0.25 and current.model.Parent ~= nil
	end
end)

return GunFX
