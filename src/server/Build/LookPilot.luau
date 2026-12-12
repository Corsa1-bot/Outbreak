--!strict
-- Blackwell look PILOT, Warden's office only (zone 6, x -62..-36, z 36..48, Floor 2): painted PBR surfaces + a moonlight
-- shaft + a desk-lamp pool, to judge the "textured, lit like a real game" look before any map-wide roll-out
-- (lead 2026-12-12; techniques from the user's reference screenshots, our own asylum palette: grimy, muted, no red).
-- How: MaterialVariants in MaterialService (shared 1024 maps from tools/look/make_look_textures.py, near-neutral so the
-- part's palette Color tints them) set by name on the office's kit MeshParts. Roblox projects material maps by
-- StudsPerTile on MeshParts, so the kit's palette-strip UVs need no change and nothing is re-exported.
-- Run from BuildBlackwell after Polish (idempotent: variants are replaced, the LookPilot folder is rebuilt).
-- Client World/Look keeps Metal on parts with a MaterialVariant (the variant's MetalnessMap decides how metal it is).
local MaterialService = game:GetService("MaterialService")

local M = {}

local function img(id: number): string
	return "rbxassetid://" .. id
end

-- image ids (decal -> image resolved in Studio; decal ids in assets/ids.md)
local SETS = {
	wood = { color = 90301318259081, normal = 121503322064377, rough = 84997519615251 },
	wallpaper = { color = 70714471353585, normal = 129085901309375, rough = 93973983971557 }, -- v4 (jittered re-upload: the v1-v3 pixel hashes never rendered on surfaces)
	paintmetal = { color = 101005802088276, normal = 113501840930070, rough = 102789778706927, metal = 86969297984246 },
	brass = { color = 93116752580054, normal = 117569722296368, rough = 85615110552872, metal = 132434290705258 },
	leather = { color = 117236296013766, normal = 106483734271353, rough = 125520712165620 },
}

-- variant name -> { texture set, base material, studs per tile }
local VARIANTS: { [string]: { any } } = {
	BW_Wood = { "wood", Enum.Material.Wood, 5 },
	BW_Wallpaper = { "wallpaper", Enum.Material.Plaster, 8 },
	BW_PaintP = { "paintmetal", Enum.Material.Plaster, 4 }, -- painted sheet metal modelled as Plaster (cabinets)
	BW_Iron = { "paintmetal", Enum.Material.Metal, 4 },
	BW_Brass = { "brass", Enum.Material.Metal, 2 },
	BW_Leather = { "leather", Enum.Material.Fabric, 2.5 },
}

-- the office box (Roblox studs) and the models in it that get dressed
local BOX_MIN, BOX_MAX = Vector3.new(-62.3, 15.5, 35.7), Vector3.new(-35.7, 31, 48.3)
local MODELS = { "^Shell_warden_", "^Desk_s41$", "^Bookcase_s95$", "^Armchair_", "^BentChair_s41$", "^FilingCab4_s7[56]$",
	"^Portrait_s46$", "^Sconce$", "^PendantGlobe", "^TapeRecorder$" }

local function inBox(p: Vector3): boolean
	return p.X > BOX_MIN.X and p.X < BOX_MAX.X and p.Y > BOX_MIN.Y and p.Y < BOX_MAX.Y and p.Z > BOX_MIN.Z and p.Z < BOX_MAX.Z
end

local function listed(name: string): boolean
	for _, pat in MODELS do
		if string.find(name, pat) then return true end
	end
	return false
end

local function variants()
	for name, v in VARIANTS do
		local old = MaterialService:FindFirstChild(name)
		if old then old:Destroy() end
		local set = SETS[v[1]]
		local mv = Instance.new("MaterialVariant")
		mv.Name = name
		mv.BaseMaterial = v[2]
		mv.StudsPerTile = v[3]
		mv.ColorMap = img(set.color)
		mv.NormalMap = img(set.normal)
		mv.RoughnessMap = img(set.rough)
		if set.metal then mv.MetalnessMap = img(set.metal) end
		mv.Parent = MaterialService
	end
end

-- which variant a kit part gets: by its material, warm metals are brass, thin sheets (papers) stay plain
local function pick(p: BasePart, shell: boolean): string?
	local m, c, s = p.Material, p.Color, p.Size
	if string.find(p.Name, "_Glow_") or math.min(s.X, s.Y, s.Z) < 0.06 then return nil end
	if m == Enum.Material.Wood then return "BW_Wood" end
	if m == Enum.Material.Fabric then return "BW_Leather" end
	-- wallpaper on the wall shells only: thin flat plaster (ceiling field, cornice cap, y-size < 2) is painted plaster, not striped
	if m == Enum.Material.Plaster then return (shell and p.Size.Y >= 2) and "BW_Wallpaper" or "BW_PaintP" end
	if m == Enum.Material.Metal then return (c.R > c.B * 1.6 and c.R > 0.25) and "BW_Brass" or "BW_Iron" end
	return nil
end

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, props: { [string]: any }?): Part
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Anchored = name, size, cf, true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in props or {} do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local BRASS = Color3.new(0.55, 0.44, 0.23)

-- moonlight through the office's south window (x -49, z 36, sill y 19.5, head 27): a shadow-casting spot outside the
-- glass so the glazing bars throw shadows, and a faint camera-facing shaft from the glass to the floor pool (~(-39, 16, 46))
local function moon(folder: Instance)
	local glass = Vector3.new(-49, 23.25, 36)
	local src = Vector3.new(-52, 25.5, 33.0) -- a low moon from the south-west: the shaft crosses the room toward the doorway
	local holder = part(folder, "LookMoon", Vector3.new(0.4, 0.4, 0.4), CFrame.lookAt(src, glass), { Transparency = 1, CastShadow = false })
	local l = Instance.new("SpotLight")
	l.Face, l.Angle, l.Range, l.Brightness = Enum.NormalId.Front, 40, 30, 1.6
	l.Color, l.Shadows = Color3.fromRGB(168, 188, 226), true
	l.Parent = holder
	local floorHit = src + (glass - src) * ((src.Y - 16.05) / (src.Y - glass.Y))
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Parent, a1.Parent = holder, holder
	a0.WorldPosition, a1.WorldPosition = glass + Vector3.new(0, 0, 0.3), floorHit
	local b = Instance.new("Beam")
	b.Name = "MoonShaft"
	b.Attachment0, b.Attachment1 = a0, a1
	b.Texture = "rbxassetid://80374982610574"
	b.Width0, b.Width1, b.FaceCamera = 4.2, 5.4, true
	b.LightEmission, b.LightInfluence, b.Brightness = 1, 0, 2
	b.Color = ColorSequence.new(Color3.fromRGB(150, 172, 212))
	b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.72), NumberSequenceKeypoint.new(0.8, 0.86), NumberSequenceKeypoint.new(1, 1) })
	b.Segments = 1
	b.Parent = holder
end

-- a banker's lamp on the Warden's desk (desk top y 18.94 (Desk_s41 spans x -53.1..-46.9, z 40.45..43.55), back-left corner): brass foot + stem, muted green
-- glass shade, a warm shadow-casting pool on the blotter
local function deskLamp(folder: Instance)
	local lamp = Instance.new("Model")
	lamp.Name = "LookDeskLampProp"
	lamp.Parent = folder
	local at = Vector3.new(-52.3, 18.94, 42.9)
	local up = CFrame.Angles(0, 0, math.rad(90)) -- cylinder axis (X) -> up
	local brass = { Material = Enum.Material.Metal, MaterialVariant = "BW_Brass", Color = BRASS }
	part(lamp, "Foot", Vector3.new(0.08, 0.72, 0.72), CFrame.new(at + Vector3.new(0, 0.04, 0)) * up, brass).Shape = Enum.PartType.Cylinder
	part(lamp, "Stem", Vector3.new(1.1, 0.09, 0.09), CFrame.new(at + Vector3.new(0, 0.6, 0)) * up, brass).Shape = Enum.PartType.Cylinder
	part(lamp, "Yoke", Vector3.new(0.08, 0.08, 0.9), CFrame.new(at + Vector3.new(0, 1.15, 0)), brass)
	part(lamp, "Shade", Vector3.new(1.15, 0.5, 0.5), CFrame.new(at + Vector3.new(0, 1.28, 0)) * CFrame.Angles(0, math.rad(90), 0),
		{ Material = Enum.Material.Glass, Color = Color3.fromRGB(46, 74, 58), Transparency = 0.15 }).Shape = Enum.PartType.Cylinder
	part(lamp, "Pull", Vector3.new(0.04, 0.32, 0.04), CFrame.new(at + Vector3.new(0.3, 0.96, 0.2)), brass)
	local holder = part(lamp, "LookDeskLamp", Vector3.new(0.2, 0.2, 0.2), CFrame.lookAt(at + Vector3.new(0, 1.1, 0), at + Vector3.new(0.9, 0, -1.2)),
		{ Transparency = 1, CastShadow = false })
	local l = Instance.new("SpotLight")
	l.Face, l.Angle, l.Range, l.Brightness = Enum.NormalId.Front, 110, 10, 2
	l.Color, l.Shadows = Color3.fromRGB(255, 196, 128), true
	l.Parent = holder
end

function M.apply(root: Instance): { dressed: number }
	variants()
	local dressed = 0
	for _, m in root:GetDescendants() do
		if m:IsA("Model") and listed(m.Name) then
			local shell = string.find(m.Name, "^Shell_") ~= nil
			for _, p in m:GetChildren() do
				if p:IsA("BasePart") and inBox(p.Position) then
					-- the office window glass (Shell_warden_glass) renders opaque and blocked the moon: it lets light through
					if string.find(m.Name, "^Shell_warden_glass") then p.CastShadow = false end
					local v = pick(p, shell)
					if v then
						p.MaterialVariant = v
						dressed += 1
					end
				end
			end
		end
	end
	local old = root:FindFirstChild("LookPilot")
	if old then old:Destroy() end
	local folder = Instance.new("Folder")
	folder.Name = "LookPilot"
	folder.Parent = root
	moon(folder)
	deskLamp(folder)
	return { dressed = dressed }
end

return M
