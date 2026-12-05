-- Gunsmith attachment models and where they sit on each gun. One path for the first-person gun (Combat/Viewmodel), the
-- gun a teammate holds (FX/Others, Shared/Modules/HeldGun) and the bench clones (UI/Gunsmith).
-- Mount points are measured once per gun from its source model (ReplicatedStorage.Models.Weapons[gun]) in the gun's
-- Grip space (-Z = barrel, +Y = up), then kept relative to the part that carries them (the slide for a pistol optic, the
-- mag for mag items, else the handle), so they ride the slide / mag in every pose. FIX nudges a gun's mounts by hand.
-- Pieces are named "Att*", carry NoSkin and sit in a folder "Attachments"; irons under an optic hide (Transparency 1,
-- the old value in attr AttT) and the Muzzle attachment moves to the device's front (old Position in attr AttPos).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local A = require(ReplicatedStorage.Shared.Config.Attachments)
local OpticKit = require(ReplicatedStorage.Shared.Config.OpticKit) -- Claude Design optics (tools/design/kit_to_parts.mjs)

local AttachModels = {}

local OWNERS = { "Slide", "Mag", "Bolt", "Pump", "Barrels" } -- (Rig.weapon's moving groups that can carry a mount)

-- per gun: slot -> CFrame offset in mount space (+Y up, -Z forward), for anything the measure gets wrong
local FIX = {}
-- per gun: move the under-barrel point along the barrel before it is measured (+ = back toward the grip)
local UNDER_Z = { SMG = 0.12, Sovereign = -0.11, Longbow = -0.3 }
-- per gun size of the pieces (small guns get smaller ones)
local SCALE = { Pistol = 0.85, Sovereign = 0.9, Vandal = 0.85, Warden = 0.9 }

local C = {
	body = Color3.fromRGB(30, 31, 34),
	grey = Color3.fromRGB(62, 64, 68),
	accent = Color3.fromRGB(132, 106, 72),
	glass = Color3.fromRGB(150, 190, 200),
	dot = Color3.fromRGB(255, 40, 30),
	laser = Color3.fromRGB(255, 50, 40),
	tab = Color3.fromRGB(150, 36, 30),
}

-- piece builders: each returns a list of { name, shape, size, cf (mount space), color, material?, transparency? }
local function cyl(len, d, z0, y, color, name, x)
	-- a cylinder along -Z from z0, centre height y
	return { name = name or "AttBody", shape = Enum.PartType.Cylinder, size = Vector3.new(len, d, d),
		cf = CFrame.new(x or 0, y or 0, z0 - len / 2) * CFrame.Angles(0, math.rad(90), 0), color = color or C.body }
end
local function blk(size, pos, color, name)
	return { name = name or "AttBody", size = size, cf = CFrame.new(pos), color = color or C.body }
end

local BUILD = {}

-- muzzle devices start at the barrel's face (z 0) and run forward; r = the barrel's radius
function BUILD.Suppressor(r, k)
	local d = math.clamp(r * 2 * 1.9, 0.085, 0.13) * k
	local len = 0.42 * k
	return {
		cyl(0.05 * k, math.max(r * 2 + 0.02, d * 0.72), 0, 0, C.grey, "AttCollar"), -- threaded on the barrel tip
		cyl(len, d, -0.02 * k, 0, C.body),
		cyl(0.014 * k, d + 0.006, -0.09 * k, 0, C.grey, "AttBand"),
		cyl(0.014 * k, d + 0.006, -0.02 * k - len + 0.08 * k, 0, C.grey, "AttBand"),
		cyl(0.01 * k, d * 0.82, -0.02 * k - len, 0, C.grey, "AttCap"),
		cyl(0.004, d * 0.32, -0.02 * k - len - 0.01 * k, 0, Color3.fromRGB(8, 8, 9), "AttBore"),
	}, 0.02 * k + len + 0.01 * k
end

function BUILD.Compensator(r, k)
	local d = math.clamp(r * 2 * 1.45, 0.065, 0.1) * k
	local len = 0.14 * k
	local out = {
		cyl(len, d, 0, 0, C.body),
		cyl(0.012 * k, d + 0.008, -len + 0.016 * k, 0, C.grey, "AttBand"), -- (off the front face: no shared plane)
	}
	-- three ports on top (dark slots standing just proud) and one long side cut each side
	for i = 0, 2 do
		table.insert(out, blk(Vector3.new(d * 0.42, 0.006, 0.018 * k), Vector3.new(0, d / 2 + 0.001, -0.035 * k - i * 0.032 * k), Color3.fromRGB(10, 10, 11), "AttPort"))
	end
	for _, s in { -1, 1 } do
		table.insert(out, blk(Vector3.new(0.006, d * 0.22, len * 0.55), Vector3.new(s * (d / 2 + 0.001), 0, -len * 0.5), Color3.fromRGB(10, 10, 11), "AttPort"))
	end
	return out, len
end

function BUILD.Choke(r, k)
	local d = (r * 2 + 0.02) * k
	local len = 0.11 * k
	return {
		cyl(len, d, 0, 0, C.grey),
		cyl(0.016 * k, d + 0.008, -0.02 * k, 0, C.body, "AttBand"),
		cyl(0.016 * k, d + 0.008, -0.06 * k, 0, C.body, "AttBand"),
		cyl(0.004, d * 0.6, -len, 0, Color3.fromRGB(8, 8, 9), "AttBore"),
	}, len
end

-- optics stand on the rail (y 0) with their back at z 0 and run forward; eye = the sight axis (rear, front) in mount space
function BUILD.Reflex(_, k)
	local w, len = 0.075 * k, 0.12 * k
	local deck, h = 0.034 * k, 0.095 * k -- housing top, hood top
	local cheekLen = len * 0.55
	local eyeY = (deck + h - 0.012 * k) / 2 -- the window's centre: the dot sits on the sight axis
	local out = {
		blk(Vector3.new(w, 0.016 * k, len), Vector3.new(0, 0.008 * k, -len / 2), C.body, "AttBase"),
		blk(Vector3.new(w * 0.92, deck - 0.016 * k, len * 0.96), Vector3.new(0, (0.016 * k + deck) / 2, -len / 2), C.grey, "AttHousing"),
		blk(Vector3.new(0.018 * k, 0.012 * k, 0.012 * k), Vector3.new(w * 0.46 + 0.009 * k, deck - 0.008 * k, -len * 0.3), C.accent, "AttKnob"),
		-- the hood over the window: a top bar on two sloped cheeks rising from the deck
		blk(Vector3.new(w * 0.92, 0.012 * k, 0.022 * k), Vector3.new(0, h - 0.006 * k, -len + 0.011 * k + len * 0.02), C.body, "AttHood"),
	}
	for _, s in { -1, 1 } do
		table.insert(out, { name = "AttHood", wedge = true, size = Vector3.new(0.01 * k, h - 0.012 * k - deck, cheekLen), color = C.body,
			cf = CFrame.new(s * (w * 0.46 - 0.005 * k - 0.002), (deck + h - 0.012 * k) / 2, -len + len * 0.02 + cheekLen / 2)
				* CFrame.Angles(0, math.pi, 0) })
	end
	local lens = blk(Vector3.new(w * 0.92 - 0.024 * k, h - 0.012 * k - deck, 0.003), Vector3.new(0, eyeY, -len + len * 0.02 + 0.016 * k), C.glass, "AttLens")
	lens.transparency = 0.85
	lens.reticle = "dot"
	table.insert(out, lens)
	return out, nil, { rear = Vector3.new(0, eyeY, 0), front = Vector3.new(0, eyeY, -len) }, lens
end

function BUILD.Holo(_, k)
	local w, len = 0.1 * k, 0.17 * k
	local base, h = 0.04 * k, 0.13 * k
	local eyeY = (base + h) / 2
	local out = {
		blk(Vector3.new(w * 0.8, 0.016 * k, len), Vector3.new(0, 0.008 * k, -len / 2), C.body, "AttBase"),
		blk(Vector3.new(w, base - 0.016 * k, len), Vector3.new(0, 0.016 * k + (base - 0.016 * k) / 2, -len / 2), C.grey, "AttHousing"),
		-- a box hood round a square window, open front and back
		blk(Vector3.new(0.014 * k, h - base, len * 0.62), Vector3.new(-w / 2 + 0.007 * k, (base + h) / 2, -len * 0.62 / 2), C.body, "AttHood"),
		blk(Vector3.new(0.014 * k, h - base, len * 0.62), Vector3.new(w / 2 - 0.007 * k, (base + h) / 2, -len * 0.62 / 2), C.body, "AttHood"),
		blk(Vector3.new(w, 0.016 * k, len * 0.62), Vector3.new(0, h + 0.008 * k, -len * 0.62 / 2), C.body, "AttHood"),
		blk(Vector3.new(0.018 * k, 0.03 * k, 0.03 * k), Vector3.new(w / 2 + 0.009 * k, base * 0.6, -len * 0.8), C.accent, "AttButton"),
	}
	local lens = blk(Vector3.new(w - 0.028 * k, h - base - 0.002, 0.003), Vector3.new(0, eyeY, -len * 0.62 + 0.004), C.glass, "AttLens")
	lens.transparency = 0.82
	lens.reticle = "holo"
	table.insert(out, lens)
	return out, nil, { rear = Vector3.new(0, eyeY, 0), front = Vector3.new(0, eyeY, -len) }, lens
end

function BUILD.Scope4x(_, k)
	local len = 0.52 * k
	local tube = 0.07 * k
	local axis = 0.085 * k -- the tube's centre above the rail
	local out = {
		blk(Vector3.new(0.05 * k, 0.02 * k, len * 0.6), Vector3.new(0, 0.01 * k, -len * 0.5), C.body, "AttBase"),
		cyl(len * 0.62, tube, -0.1 * k, axis, C.body, "AttTube"),
		cyl(0.13 * k, 0.11 * k, -0.1 * k - len * 0.62 + 0.02 * k, axis, C.body, "AttBell"), -- objective
		cyl(0.11 * k, 0.095 * k, 0, axis, C.body, "AttEye"), -- ocular
		cyl(0.012 * k, 0.1 * k, -0.02 * k, axis, C.accent, "AttBand"),
	}
	-- two rings standing on the base
	for _, z in { -0.16 * k, -0.36 * k } do
		table.insert(out, blk(Vector3.new(0.04 * k, axis - 0.02 * k, 0.03 * k), Vector3.new(0, 0.02 * k + (axis - 0.02 * k) / 2, z), C.grey, "AttRing"))
		table.insert(out, cyl(0.03 * k, tube + 0.012 * k, z + 0.015 * k, axis, C.grey, "AttRing"))
	end
	-- turrets: top + right
	table.insert(out, cyl(0.03 * k, 0.04 * k, 0, 0, C.grey, "AttTurret"))
	out[#out].cf = CFrame.new(0, axis + tube / 2 + 0.015 * k, -0.26 * k) * CFrame.Angles(0, 0, math.rad(90))
	table.insert(out, cyl(0.03 * k, 0.04 * k, 0, 0, C.grey, "AttTurret"))
	out[#out].cf = CFrame.new(tube / 2 + 0.015 * k, axis, -0.26 * k)
	local lens = cyl(0.003, 0.082 * k, 0.002, axis, Color3.fromRGB(40, 60, 70), "AttLens")
	lens.transparency = 0.35
	lens.reticle = "scope"
	lens.face = Enum.NormalId.Left -- (the cylinder's end toward the eye)
	table.insert(out, lens)
	local front = cyl(0.003, 0.1 * k, -0.1 * k - len * 0.62 - 0.11 * k + 0.002, axis, Color3.fromRGB(60, 90, 110), "AttLensFront")
	front.transparency = 0.3
	table.insert(out, front)
	return out, nil, { rear = Vector3.new(0, axis, 0), front = Vector3.new(0, axis, -len) }, lens
end

-- Claude Design optics (Config/OpticKit, asset = the item's Kit): kit origin = the rail's top centre at the base's rear
-- end, -Z forward, which is this module's mount frame. Markers EyeRear / EyeFront give the sight axis; the reticle is drawn
-- on the part LensFront (the face toward the eye). Glass is a faint tint (two lenses in the aim line).
local KIT_MAT = { Steel = Enum.Material.Metal, SteelDark = Enum.Material.Metal, SteelWorn = Enum.Material.Metal,
	Brass = Enum.Material.Metal }
local KIT_TINT = { ["7b7e81"] = Color3.fromRGB(66, 68, 72) } -- (raw kit steel goes near-white under the lamps)
local function kitOptic(asset: string, reticleKind: string?)
	local data = OpticKit.Assets[asset]
	if not data then
		return nil
	end
	return function(_, k)
		local out, marks, lens = {}, {}, nil
		for _, grp in data do
			for _, e in grp.parts or {} do
				local c = e.cf
				local spec = {
					name = "Att" .. e.name,
					size = Vector3.new(e.size[1], e.size[2], e.size[3]) * k,
					cf = CFrame.new(c[1] * k, c[2] * k, c[3] * k, c[4], c[5], c[6], c[7]),
					color = KIT_TINT[e.color] or Color3.fromHex(e.color),
					material = if e.glow then Enum.Material.Neon else KIT_MAT[e.slot],
				}
				if e.shape ~= "Block" then
					local sz = spec.size
					local even = math.abs(sz.Y - sz.Z) < 0.002 and (e.shape == "Cylinder" or math.abs(sz.X - sz.Y) < 0.002)
					if even then
						spec.shape = Enum.PartType[e.shape]
					else
						spec.mesh = if e.shape == "Ball" then Enum.MeshType.Sphere else Enum.MeshType.Cylinder
					end
				end
				if e.slot == "Glass" or e.slot == "GlassRear" then
					spec.transparency = if e.name == "LensFront" then 0.82 else 0.88
				end
				if e.name == "LensFront" then
					lens = spec
					spec.reticle = reticleKind or "dot"
					spec.face = Enum.NormalId.Back -- (+Z: toward the eye)
				end
				table.insert(out, spec)
			end
			for _, m in grp.markers or {} do
				marks[m.name] = Vector3.new(m.pos[1], m.pos[2], m.pos[3]) * k
			end
		end
		local sight = marks.EyeRear and marks.EyeFront and { rear = marks.EyeRear, front = marks.EyeFront } or nil
		return out, nil, sight, lens
	end
end
-- stand-ins until each optic's Claude Design kit is in Config/OpticKit (then the kit replaces them below)
BUILD.MiniDot, BUILD.RedDot, BUILD.Prism4x, BUILD.Scope6x = BUILD.Reflex, BUILD.Reflex, BUILD.Scope4x, BUILD.Scope4x

for id, item in A.Items do
	if item.Kit then
		BUILD[id] = kitOptic(item.Kit, item.Reticle) or BUILD[id]
	end
end

-- under-barrel pieces hang down from the fore-end's bottom (y 0) at z 0
function BUILD.Grip(_, k)
	local h, d = 0.24 * k, 0.07 * k
	local out = {
		blk(Vector3.new(0.05 * k, 0.02 * k, 0.12 * k), Vector3.new(0, -0.01 * k, 0), C.grey, "AttClamp"),
		{ name = "AttBody", shape = Enum.PartType.Cylinder, size = Vector3.new(h, d, d),
			cf = CFrame.new(0, -0.02 * k - h / 2, 0) * CFrame.Angles(math.rad(-8), 0, math.rad(90)), color = C.body },
		{ name = "AttCap", shape = Enum.PartType.Cylinder, size = Vector3.new(0.016 * k, d + 0.01, d + 0.01),
			cf = CFrame.new(0, -0.02 * k - h + 0.008 * k, 0.017 * k) * CFrame.Angles(math.rad(-8), 0, math.rad(90)), color = C.accent },
	}
	return out
end

function BUILD.Laser(_, k)
	local out = {
		blk(Vector3.new(0.05 * k, 0.016 * k, 0.1 * k), Vector3.new(0, -0.008 * k, 0), C.grey, "AttClamp"),
		blk(Vector3.new(0.06 * k, 0.05 * k, 0.12 * k), Vector3.new(0, -0.016 * k - 0.025 * k, -0.01 * k), C.body),
		blk(Vector3.new(0.02 * k, 0.018 * k, 0.03 * k), Vector3.new(0.03 * k + 0.01 * k, -0.04 * k, 0.02 * k), C.accent, "AttSwitch"),
		cyl(0.004, 0.024 * k, -0.07 * k, -0.041 * k, C.laser, "AttEmitter"),
	}
	out[#out].material = Enum.Material.Neon
	return out
end

-- mag pieces hang below the bottom of the mag's lowest piece (y 0) along its axis (-Y), w x d = its cross-section
function BUILD.ExtMag(_, k, w, d, magLen)
	local len = math.clamp(magLen * 0.4, 0.05, 0.16)
	return {
		blk(Vector3.new(w * 0.98, len, d * 0.98), Vector3.new(0, -len / 2, 0), C.body, "AttSleeve"),
		blk(Vector3.new(w + 0.012, 0.018, d + 0.016), Vector3.new(0, -len - 0.009, 0.004), C.grey, "AttBasePad"),
	}
end

function BUILD.FastMag(_, k, w, d)
	return {
		blk(Vector3.new(w + 0.008, 0.012, d + 0.01), Vector3.new(0, -0.006, 0), C.grey, "AttBasePad"),
		-- the pull tab: a loop of red cord below the pad
		blk(Vector3.new(0.012, 0.05, 0.01), Vector3.new(0, -0.012 - 0.025, d * 0.3), C.tab, "AttTab"),
		blk(Vector3.new(0.012, 0.05, 0.01), Vector3.new(0, -0.012 - 0.025, -d * 0.3), C.tab, "AttTab"),
		blk(Vector3.new(0.012, 0.01, d * 0.6 + 0.01), Vector3.new(0, -0.012 - 0.05, 0), C.tab, "AttTab"),
	}
end

-- measuring ---------------------------------------------------------------------------------------------------------------

local function ownerOf(part: BasePart, model: Model, handle: BasePart): BasePart
	local node: Instance? = part
	while node and node ~= model do
		if node:IsA("BasePart") and table.find(OWNERS, node.Name) then
			return node
		end
		node = node.Parent
	end
	return handle
end

-- the iron sights an optic replaces (rear group + front posts; front towers / bases stay on the barrel)
local IRONS = { "^RearSight", "^RearBase$", "^RearBridge$", "^RearHinge$", "^RearPlate$", "^RearPost", "^RearWing", "^RearEar",
	"^RearDrum", "^RearLeaf", "^RearWindage", "^FrontSightPost", "^FrontSightBlade", "^FrontSightBead", "^FrontSightDot",
	"^FrontSightEar", "^FrontSightTip", "^FrontSightHood", "^FrontSightDetent", "^FrontEar", "^FrontDot", "^SightTip$" }
-- a gun's own muzzle device (flash hider / birdcage / prongs / brake / built-in comp): hidden when a muzzle part is fitted
local MUZZLE_OWN = { "^FlashHider", "^HiderSlot", "^HiderCrown", "^FlashSlot", "^Birdcage", "^Prong%d", "^Compensator$", "^Comp%u", "^Brake",
	"^MuzzleRim", "^MuzzleWear", "^Breacher" }
-- per gun: parts that belong to its own device (the Speakeasy's front sight sits on its Cutts compensator)
local MUZZLE_EXTRA = { Speakeasy = { "^FrontSight" } }
local function isMuzzleOwn(p: BasePart, gun: string?): boolean
	for _, pat in MUZZLE_OWN do
		if p.Name:match(pat) then
			return true
		end
	end
	for _, pat in gun and MUZZLE_EXTRA[gun] or {} do
		if p.Name:match(pat) then
			return true
		end
	end
	return false
end
-- per gun: parts taken off when an under-barrel part is fitted (the Ranger's hanging sling strap runs through it)
local UNDER_HIDE = { Ranger = { "^Sling%d", "^SlingBuckle$", "^SlingKeeper$" } }
local EXTRA = {
	Kestrel = { "^CarryBar", "^FrontSightBase$" }, -- (its base sits under a scope's bell)
	Ranger = { "^ElevationKnob", "^WindageKnob", "^ElevationMark", "^WindageMark" },
	Patriot = { "^HandleTop", "^HandleFrontLeg$", "^HandleRearHousing$", "^HandleThumbScrew$", "^Windage" },
}
local function isIron(p: BasePart, gun: string?): boolean
	for _, pat in IRONS do
		if p.Name:match(pat) then
			return true
		end
	end
	for _, pat in gun and EXTRA[gun] or {} do
		if p.Name:match(pat) then
			return true
		end
	end
	return false
end
-- front sights an optic folds away when they reach up near its sight line (gas blocks / bases lower down stay)
local FRONT = { "^FrontSight", "^FrontBase$", "^FrontTower", "^Tower", "^FrontEar", "^FrontBead", "^FrontPost", "^HoodBase$",
	"^HoodRing$", "^OpticFrontPost$" }
local function isFront(p: BasePart): boolean
	for _, pat in FRONT do
		if p.Name:match(pat) then
			return true
		end
	end
	return false
end
local function isSight(p: BasePart, gun: string?): boolean
	return isIron(p, gun) or p.Name:find("Sight") ~= nil or p.Name:find("Aperture") ~= nil
end

-- the part's box extents along the grip axes: centre, half sizes (grip space)
local function extents(g: CFrame, p: BasePart)
	local cf = g:ToObjectSpace(p.CFrame)
	local s = p.Size / 2
	local hx = math.abs(cf.XVector.X) * s.X + math.abs(cf.YVector.X) * s.Y + math.abs(cf.ZVector.X) * s.Z
	local hy = math.abs(cf.XVector.Y) * s.X + math.abs(cf.YVector.Y) * s.Y + math.abs(cf.ZVector.Y) * s.Z
	local hz = math.abs(cf.XVector.Z) * s.X + math.abs(cf.YVector.Z) * s.Y + math.abs(cf.ZVector.Z) * s.Z
	return cf.Position, Vector3.new(hx, hy, hz)
end

-- top / bottom of the parts over a column of the gun (x within +-hx, z between z0 and z1), skipping `skip`
local function column(model, g, z0, z1, hx, skip)
	local top, bottom, topPart, bottomPart = -math.huge, math.huge, nil, nil
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.9 and not p.Name:match("^Att") and not (skip and skip(p)) then
			local c, h = extents(g, p)
			if math.abs(c.X) - h.X < hx and c.Z + h.Z > math.min(z0, z1) and c.Z - h.Z < math.max(z0, z1) then
				if c.Y + h.Y > top then
					top, topPart = c.Y + h.Y, p
				end
				if c.Y - h.Y < bottom then
					bottom, bottomPart = c.Y - h.Y, p
				end
			end
		end
	end
	return top, bottom, topPart, bottomPart
end

local layouts = {}

-- slot -> { owner = part name, rel = CFrame in the owner's space (the mount frame), ... } for a gun, from its source model
function AttachModels.layout(gun: string)
	if layouts[gun] ~= nil then
		return layouts[gun] or nil
	end
	local models = ReplicatedStorage:FindFirstChild("Models")
	local src = models and models:FindFirstChild("Weapons") and models.Weapons:FindFirstChild(gun)
	local grip = src and src:FindFirstChild("Grip", true)
	if not (grip and grip:IsA("Attachment") and grip.Parent:IsA("BasePart")) then
		layouts[gun] = false
		return nil
	end
	local handle = grip.Parent
	local g = grip.WorldCFrame
	local out = { k = SCALE[gun] or 1 }
	local function mount(slot, part: BasePart, at: CFrame)
		local owner = ownerOf(part, src, handle)
		if slot == "Optic" and owner.Name ~= "Slide" then
			owner = handle -- (an optic rides a pistol's slide, never a bolt / charging handle that pulls back on a reload)
		end
		at = at * ((FIX[gun] and FIX[gun][slot]) or CFrame.identity)
		out[slot] = { owner = owner.Name, rel = owner.CFrame:ToObjectSpace(g * at) }
	end

	-- muzzle: the Muzzle attachment, the barrel's radius from the part round it
	local mz = src:FindFirstChild("Muzzle", true)
	if mz and mz:IsA("Attachment") then
		local at = g:PointToObjectSpace(mz.WorldPosition)
		-- behind the gun's own device (hidden under ours): its back end is the bare barrel tip
		local back = 0
		for _, p in src:GetDescendants() do
			if p:IsA("BasePart") and isMuzzleOwn(p, gun) then
				local c, h = extents(g, p)
				if math.abs(c.X - at.X) < 0.08 and math.abs(c.Y - at.Y) < 0.08 then
					back = math.max(back, c.Z + h.Z - at.Z)
				end
			end
		end
		back = math.clamp(back, 0, 0.4)
		out.muzzleBack = back
		at += Vector3.new(0, 0, back)
		local best, bestD, r = nil, math.huge, 0.03
		for _, p in src:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 0.9 and not isSight(p) and not isMuzzleOwn(p, gun) then
				local c, h = extents(g, p)
				-- a part reaching the muzzle's face along the barrel, round the bore
				if math.abs(c.Z - h.Z - at.Z) < 0.03 and math.abs(c.X - at.X) < 0.02 and math.abs(c.Y - at.Y) < 0.03 then
					local d = math.abs(c.Z - h.Z - at.Z)
					if d < bestD then
						best, bestD, r = p, d, math.max(h.X, h.Y)
					end
				end
			end
		end
		out.barrelR = math.clamp(r, 0.02, 0.05)
		mount("Muzzle", best or handle, CFrame.new(at))
	end

	-- optic: back over where the rear sight was (else the grip), on the highest non-sight part over the receiver
	local rearZ = nil
	for _, p in src:GetDescendants() do
		if p:IsA("BasePart") and isIron(p, gun) and p.Name:match("^Rear") then
			local c = g:PointToObjectSpace(p.Position)
			rearZ = if rearZ then math.max(rearZ, c.Z) else c.Z
		end
	end
	rearZ = (rearZ or 0) + 0.02
	local top, _, topPart = column(src, g, rearZ, rearZ - 0.16, 0.015, function(p)
		return isSight(p, gun)
	end)
	if topPart then
		-- the part it stands on starts ahead of the old rear sight (MG feed cover): slide forward onto it
		-- (a rail's ribs are not that: the optic stays at the back of the rail, over the rear of the receiver)
		local c, h = extents(g, topPart)
		if c.Z + h.Z < rearZ - 0.04 and not topPart.Name:find("Rib") and not topPart.Name:find("Rail") then
			rearZ = c.Z + h.Z
		end
		out.rearZ = rearZ
		mount("Optic", topPart, CFrame.new(0, top, rearZ))
	end

	-- under-barrel: just ahead of the front hand (LeftGrip), else half way from the trigger guard to the muzzle
	local left = src:FindFirstChild("LeftGrip", true)
	local uz
	if left and left:IsA("Attachment") then
		uz = g:PointToObjectSpace(left.WorldPosition).Z - 0.22
	else
		local guardZ = -0.2
		for _, p in src:GetDescendants() do
			if p:IsA("BasePart") and p.Name:match("^Guard") then
				guardZ = math.min(guardZ, g:PointToObjectSpace(p.Position).Z)
			end
		end
		local muzzleZ = mz and g:PointToObjectSpace(mz.WorldPosition).Z or guardZ - 0.3
		uz = (guardZ + muzzleZ) / 2
	end
	uz += UNDER_Z[gun] or 0
	local _, bottom, _, bottomPart = column(src, g, uz - 0.04, uz + 0.04, 0.015, function(p)
		return p.Name:match("^Guard") ~= nil or p.Name:match("^Trigger") ~= nil or isSight(p)
	end)
	if bottomPart then
		mount("Under", bottomPart, CFrame.new(0, bottom, uz))
	end

	-- mag: below the lowest piece of the Mag group, along that piece's own long axis
	local mag = src:FindFirstChild("Mag", true)
	if mag and mag:IsA("BasePart") then
		-- (wide pieces only: a detent or a rib at the bottom gave a thin rod)
		local lowest, low = mag, math.huge
		local minY, maxY = math.huge, -math.huge
		for _, p in { mag, unpack(mag:GetDescendants()) } do
			if p:IsA("BasePart") and p.Transparency < 0.9 then
				local c, h = extents(g, p)
				minY, maxY = math.min(minY, c.Y - h.Y), math.max(maxY, c.Y + h.Y)
				if c.Y - h.Y < low and h.X * 2 >= mag.Size.X * 0.6 and h.Z * 2 >= mag.Size.Z * 0.6 then
					lowest, low = p, c.Y - h.Y
				end
			end
		end
		-- the piece's axis nearest the gun's down, and its bottom face
		local cf = lowest.CFrame
		local down = g:VectorToWorldSpace(-Vector3.yAxis)
		local axes = { { cf.XVector, lowest.Size.X }, { cf.YVector, lowest.Size.Y }, { cf.ZVector, lowest.Size.Z } }
		table.sort(axes, function(a, b)
			return math.abs(a[1]:Dot(down)) > math.abs(b[1]:Dot(down))
		end)
		local ax = axes[1][1] * math.sign(axes[1][1]:Dot(down))
		local fwd = g:VectorToWorldSpace(-Vector3.zAxis)
		fwd = (fwd - ax * fwd:Dot(ax)).Unit
		local bottomPos = lowest.Position + ax * axes[1][2] / 2
		local frame = CFrame.fromMatrix(bottomPos, fwd:Cross(-ax), -ax) -- +Y = up the mag, -Z = forward
		-- cross-section: the mag body's (the Mag part: X across the gun, Z along it)
		local w, d = mag.Size.X, mag.Size.Z
		local owner = ownerOf(mag, src, handle)
		out.Mag = { owner = owner.Name, rel = owner.CFrame:ToObjectSpace(frame), w = w, d = d, len = maxY - minY }
	end
	layouts[gun] = out
	return out
end

-- building ----------------------------------------------------------------------------------------------------------------

local function findPart(model: Model, name: string): BasePart?
	if model.PrimaryPart and model.PrimaryPart.Name == name then
		return model.PrimaryPart
	end
	local p = model:FindFirstChild(name, true)
	return p and p:IsA("BasePart") and p or nil
end

local function reticle(lens: BasePart, kind: string, face: Enum.NormalId?)
	-- drawn on the lens's face toward the eye, unlit so it reads like a projected dot
	local sg = Instance.new("SurfaceGui")
	sg.Name = "AttReticle"
	sg.Face = face or Enum.NormalId.Back
	local fw, fh = lens.Size.X, lens.Size.Y
	if sg.Face == Enum.NormalId.Left or sg.Face == Enum.NormalId.Right then
		fw = lens.Size.Z
	end
	sg.LightInfluence = 0
	sg.Brightness = 2
	sg.CanvasSize = Vector2.new(200, 200)
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sg.ClipsDescendants = true
	local function circle(size, color, thick)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.Size = UDim2.fromScale(size, size * fw / fh)
		f.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = f
		if thick then
			f.BackgroundTransparency = 1
			local s = Instance.new("UIStroke")
			s.Color, s.Thickness = color, thick
			s.Parent = f
		else
			f.BackgroundColor3 = color
		end
		f.Parent = sg
		return f
	end
	-- a bar centred at (x, y) (fractions of the face width from its centre, +y down), w x h in face widths, turned rot deg
	local function bar(x, y, w, h, color, rot)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5 + x, 0.5 + y * fw / fh)
		f.Size = UDim2.fromScale(w, h * fw / fh)
		f.Rotation = rot or 0
		f.BackgroundColor3 = color
		f.BorderSizePixel = 0
		f.Parent = sg
		return f
	end
	local black = Color3.new(0, 0, 0)
	if kind == "dot" then
		circle(0.11, C.dot) -- (0.07 read faint through the pistol's small window in Play)
	elseif kind == "tube" then
		circle(0.07, C.dot) -- (a 2 MOA dot in a round window)
	elseif kind == "holo" then
		-- the CoD / EOTech ring-dot: a 1 MOA dot inside a 65 MOA ring with four short ticks on it
		circle(0.045, C.dot)
		circle(0.5, C.dot, 2)
		for _, t in { { 0, -0.25, 0.012, 0.05 }, { 0, 0.25, 0.012, 0.05 }, { -0.25, 0, 0.05, 0.012 }, { 0.25, 0, 0.05, 0.012 } } do
			bar(t[1], t[2], t[3], t[4], C.dot)
		end
	elseif kind == "chevron" then
		-- the ACOG chevron: a lit red chevron over a thin black drop line with range ticks, black posts at the sides
		bar(-0.026, 0.018, 0.075, 0.016, C.dot, -55)
		bar(0.026, 0.018, 0.075, 0.016, C.dot, 55)
		bar(0, 0.22, 0.008, 0.36, black)
		for i, w in { 0.09, 0.07, 0.05, 0.035 } do
			bar(0, 0.06 + i * 0.07, w, 0.008, black)
		end
		bar(-0.36, 0, 0.28, 0.02, black)
		bar(0.36, 0, 0.28, 0.02, black)
	else
		-- 6x: a duplex crosshair (heavy outer posts, fine centre) with mil dots and a small red centre
		bar(0, 0, 0.5, 0.004, black)
		bar(0, 0, 0.004, 0.5, black)
		for _, sgn in { -1, 1 } do
			bar(sgn * 0.37, 0, 0.24, 0.018, black)
			bar(0, sgn * 0.37, 0.018, 0.24, black)
			for i = 1, 4 do
				bar(sgn * i * 0.05, 0, 0.012, 0.012, black)
				bar(0, sgn * i * 0.05, 0.012, 0.012, black)
			end
		end
		circle(0.022, C.dot)
	end
	sg.Parent = lens
end

local function makePart(spec, folder): BasePart
	local p = Instance.new(if spec.wedge then "WedgePart" else "Part")
	p.Name = spec.name
	if spec.shape then
		p.Shape = spec.shape
	end
	p.Size = spec.size
	if spec.mesh then
		local m = Instance.new("SpecialMesh")
		m.MeshType = spec.mesh
		m.Parent = p
	end
	p.Color = spec.color
	p.Material = spec.material or Enum.Material.SmoothPlastic
	p.Transparency = spec.transparency or 0
	if spec.transparency then
		p.Reflectance = 0.15
	end
	p.Anchored = false
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p:SetAttribute("NoSkin", true)
	p.Parent = folder
	return p
end

local function restore(model: Model)
	local old = model:FindFirstChild("Attachments")
	if old then
		old:Destroy()
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("AttT") ~= nil then
			d.Transparency = d:GetAttribute("AttT")
			d:SetAttribute("AttT", nil)
		elseif d:IsA("Attachment") and d:GetAttribute("AttPos") ~= nil then
			d.Position = d:GetAttribute("AttPos")
			d:SetAttribute("AttPos", nil)
		end
	end
end

local function hide(p: BasePart)
	if p:GetAttribute("AttT") == nil then
		p:SetAttribute("AttT", p.Transparency)
	end
	p.Transparency = 1
end

-- Fit `ids` (slot -> item id) onto a built gun model of `gun` (any pose). Returns info for the viewmodel:
-- { sight = { rear, front } in grip space when an optic is on, lens = the optic's lens part, push = muzzle move (studs),
-- laser = the laser emitter part }.
function AttachModels.apply(model: Model, gun: string, ids: { [string]: string })
	restore(model)
	local info = { push = 0 }
	local layout = AttachModels.layout(gun)
	local grip = model:FindFirstChild("Grip", true)
	if not layout or not grip or not next(ids) then
		return info
	end
	local folder = Instance.new("Folder")
	folder.Name = "Attachments"
	local k = layout.k
	for slot, id in ids do
		local m = layout[slot]
		local build = BUILD[id]
		local owner = m and findPart(model, m.owner)
		if m and build and owner then
			local mountCF = owner.CFrame * m.rel
			local specs, push, sight, lensSpec = build(layout.barrelR or 0.03, k, m.w, m.d, m.len)
			for _, spec in specs do
				local p = makePart(spec, folder)
				p.CFrame = mountCF * spec.cf
				local w = Instance.new("Weld")
				w.Part0, w.Part1 = owner, p
				w.C0 = owner.CFrame:ToObjectSpace(p.CFrame)
				w.Parent = p
				if spec == lensSpec then
					info.lens = p
					reticle(p, spec.reticle, spec.face)
				end
				if spec.name == "AttEmitter" then
					info.laser = p
				end
			end
			if slot == "Optic" then
				local g = grip.WorldCFrame
				info.eye = A.Items[id] and A.Items[id].Eye
				if sight then
					info.sight = { rear = g:PointToObjectSpace(mountCF:PointToWorldSpace(sight.rear)), front = g:PointToObjectSpace(mountCF:PointToWorldSpace(sight.front)) }
				end
				-- the irons go, and any front sight reaching within 0.075 of the sight line (it would sit in the window)
				local axisY = info.sight and math.min(info.sight.rear.Y, info.sight.front.Y) or math.huge
				for _, d in model:GetDescendants() do
					if d:IsA("BasePart") and not d:IsDescendantOf(folder) then
						if isIron(d, gun) then
							hide(d)
						elseif isFront(d) then
							local c, h = extents(g, d)
							if c.Y + h.Y > axisY - 0.075 then
								hide(d)
							end
						end
					end
				end
			elseif slot == "Under" and UNDER_HIDE[gun] then
				for _, d in model:GetDescendants() do
					if d:IsA("BasePart") and not d:IsDescendantOf(folder) then
						for _, pat in UNDER_HIDE[gun] do
							if d.Name:match(pat) then
								hide(d)
							end
						end
					end
				end
			elseif slot == "Muzzle" and push then
				for _, d in model:GetDescendants() do
					if d:IsA("BasePart") and isMuzzleOwn(d, gun) then
						hide(d)
					end
				end
				push -= layout.muzzleBack or 0 -- (from where the Muzzle attachment was: our device seats behind it)
				info.push = push
				local mz = model:FindFirstChild("Muzzle", true)
				if mz and mz:IsA("Attachment") then
					mz:SetAttribute("AttPos", mz.Position)
					mz.Position += mz.CFrame.LookVector * push
				end
			end
		end
	end
	folder.Parent = model
	return info
end

-- the item ids a player has fitted on a gun, ready for apply (Shared/Modules/Gunsmith.fitted)
function AttachModels.clear(model: Model)
	restore(model)
end

AttachModels.Items = A.Items
return AttachModels
