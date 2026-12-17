-- Side pickups, the Map 2 PDF's page 5. Syringes + defibs on EVERY map (Config/Items; user 2026-12-14 "our
-- defibrilitator and syringe drops need to be in map1"); Patient Files + the Nurse's syringe Blackwell only
-- (Config/Asylum, lore Config/PatientFiles). Gates: `on` = items (every map), `files` = Level1 attr Map "Blackwell".
--   Patient Files (Blackwell): a manila folder on every FileSpot_<n> anchor (Build/BlackwellHooks; moved ones: BlackwellPickups
--     FILE_MOVES), there every match for everyone. E = READ FILE: the note opens (client UI/PatientFile via the Items
--     remote) and the find is saved per player (PlayerData flag "File:<n>"; player attr FilesFound = "1,4,7" for the
--     HUD). All of them = flag "Files:All" + the badge (Config/Asylum.Files.BadgeId, 0 = none made yet).
--   Adrenaline Syringe: lies on desks / trolleys / counters (Config/Items.Syringe.Props[map], found by name, so
--     hand-moved props keep theirs; topSpot = a free, flat, visible top 2-4.3 up in a zone), a different few each match
--     (open zones likelier), topped up every Refill rounds; a dead Nurse may drop one (Blackwell). Carried in
--     player attr Syringes; Items "use" (client key G) = AdrenalineUntil (faster: client Combat/Movement, harder hits:
--     Zombie/Damage).
--   Defibrillator: one lies out from round Defib.FromRound (or by Chance from EarlyRound); player attr Defib = carried,
--     Services/Survivors spends it on a self-revive when you go down.
--   Rare drops (Config/Items.Drops): any ordinary zombie kill may leave a syringe, a defib or (Blackwell) a Patient File
--     (the lowest one someone in the match hasn't read), capped per round and lying out, gone after Life s. Never
--     bosses/summons.
--   Client World/ItemGlow outlines the nearest lying items (fuses, syringes, defibs, unread files, unplayed tapes).
-- Studio hooks: workspace attr DevItem = "syringe" | "defib" (the first player gets one) | "file:<n>" (picks file n up,
--   the real path) | "files" (every file: the badge path) | "spawn" (items laid out again) | "drop" (a nurse syringe
--   at the first player's feet) | "loot:syringe|defib|file" (a rare kill drop 4 studs in front of the first player,
--   chance skipped, caps kept) | "lootat:<kind>" (the same at workspace attr DevItemAt, caps skipped: tools/review/
--   item_overlap.luau) | "spots" (prints every prop spot the syringes / defib may use: DevItemResult).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BadgeService = game:GetService("BadgeService")

local Cfg = require(ReplicatedStorage.Shared.Config.Items)
local Asylum = require(ReplicatedStorage.Shared.Config.Asylum)
local Files = require(ReplicatedStorage.Shared.Config.PatientFiles)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Survivors = require(script.Parent.Survivors)
local PlayerData = require(script.Parent.PlayerData)
local DevPrompt = require(script.Parent.DevPrompt)
local Drops = require(script.Parent.Drops)
local Unlocks = require(script.Parent.Unlocks)
local Kinds = require(script.Parent.Parent.Zombie.Kinds)
local Spots = require(script.Parent.Parent.Build.BlackwellPickups)

local rng = Random.new()

local Pickups = {}
local on = false -- syringes + defibs (every map)
local files = false -- Patient Files + the Nurse's syringe (Blackwell)
local mapKey = "LastStop" -- Level1 attr Map (Config/Items Props lists)
local rule = Cfg.Spots.Blackwell -- this map's Config/Items.Spots (Top range, Hidden meshes)
local level: Instance
local folder: Folder -- Level1.Pickups: the live items
local live = {} -- [model] = "Syringe" | "Defib" | "File"
local remote: RemoteEvent
local dropped = { Syringe = 0, Defib = 0, File = 0 } -- rare kill drops this round

local TAN = Color3.fromRGB(196, 168, 116)
local PAPER = Color3.fromRGB(226, 222, 206)
local AMBER = Color3.fromRGB(235, 110, 30) -- deep orange (pale amber reads lime under the grading)
local GLASS = Color3.fromRGB(220, 228, 232)
local CASE = Color3.fromRGB(196, 170, 46) -- defib case: safety yellow, never red
local DARK = Color3.fromRGB(40, 42, 44)

local function part(name: string, parent: Instance, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Parent = parent
	return p
end

local function glow(p: BasePart, color: Color3, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, brightness, false
	l.Parent = p
end

local function prompt(m: Model, host: BasePart, action: string, object: string, kind: string, fn)
	local pr = Instance.new("ProximityPrompt")
	pr.Style = Enum.ProximityPromptStyle.Custom
	pr.ActionText = action
	pr.ObjectText = object
	pr.HoldDuration = 0
	pr.MaxActivationDistance = 7
	pr.RequiresLineOfSight = false
	pr.KeyboardKeyCode = Enum.KeyCode.E
	pr:SetAttribute("Kind", kind)
	pr:SetAttribute("Label", action)
	pr.Parent = host
	pr.Triggered:Connect(function(player)
		fn(player, m)
	end)
	DevPrompt.register(pr, function(player)
		fn(player, m)
	end)
end

-- a ray into the map that passes through invisible parts (prop collision boxes, zone bounds): items lay on those
local function castVisible(origin: Vector3, dir: Vector3, solidOnly: boolean?): RaycastResult?
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { level.Structure }
	rp.RespectCanCollide = solidOnly == true
	local len, unit = dir.Magnitude, dir.Unit
	for _ = 1, 8 do
		local hit = workspace:Raycast(origin, unit * len, rp)
		if not hit or hit.Instance.Transparency < 0.95 then
			return hit
		end
		local step = (hit.Position - origin).Magnitude + 0.02
		origin += unit * step
		len -= step
		if len <= 0 then
			return nil
		end
	end
	return nil
end

-- the surface under a point (props and floors), or the point. No visible part under it (the prop it lay on was taken
-- out of the place, and a room's floor mesh can be CanQuery off): the floor's invisible collider, so it never hangs in
-- the air (user 2026-12-14: Patient File 4 floated 3.7 over the records room floor, its desk gone)
-- the point under pos, and whether it is a room's floor (not a prop's top)
local function surfaceAt(pos: Vector3): (Vector3, boolean)
	local hit = castVisible(pos + Vector3.new(0, 2, 0), Vector3.new(0, -12, 0))
	if not hit then
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Include
		rp.FilterDescendantsInstances = { level.Structure }
		rp.RespectCanCollide = true
		hit = workspace:Raycast(pos + Vector3.new(0, 2, 0), Vector3.new(0, -40, 0), rp)
	end
	return hit and hit.Position or pos, hit ~= nil and (hit.Instance.Name:find("Floor") ~= nil or hit.Instance.Name:find("^Shell_") ~= nil) -- (HallFloor_*, Shell_<room>_*: Blackwell)
end

-- ── room for an item (user 2026-12-13 twice: "syringe still spawning in items") ──
-- Rays and spatial queries never see CanQuery-false props: the front desk's glass DeskScreen took 5 of 18 match-start
-- syringes/defibs (tools/review/item_overlap.luau), kill drops landed in bed frames / a cage bay. So every item spot
-- is also tested by points through the item's own box (+ a column over it) against the boxes of every visible map
-- part <= MAXDIM studs (any CanQuery; room shells and other big meshes skipped: their box holds the room).
-- On a Hidden map (Config/Items.Spots: Last Stop) the invisible collision box of a prop (CarBox, DinerBox: an
-- invisible colliding part beside visible ones in the same Model) counts too, whatever its size: the car / booth
-- meshes themselves are bigger than MAXDIM or hull-shaped.
-- Item sizes (full x, height, z; x = its long axis, the yaw it is laid at):
local SIZE = {
	Syringe = Vector3.new(1.4, 0.22, 0.24),
	Defib = Vector3.new(1.35, 0.62, 1.0),
	File = Vector3.new(1.0, 0.1, 1.35),
}
local CELL, MAXDIM, MARGIN = 8, 14, 0.02
local grid: { [string]: { BasePart } }? = nil -- small visible map parts by 8-stud cell (the map is static)
local propsFolder: Instance?

local function cellKey(x: number, z: number): string
	return math.floor(x / CELL) .. ":" .. math.floor(z / CELL)
end

-- an invisible colliding part that is a prop's collision box (its Model also holds visible parts)
local function propBox(p: BasePart): boolean
	local m = p.Parent
	if not (p.CanCollide and m and m:IsA("Model")) then
		return false
	end
	for _, c in m:GetChildren() do
		if c:IsA("BasePart") and c.Transparency < 0.95 then
			return true
		end
	end
	return false
end

local function buildGrid()
	local g = {}
	for _, p in level.Structure:GetDescendants() do
		if p:IsA("BasePart") and (if p.Transparency < 0.95 then math.max(p.Size.X, p.Size.Y, p.Size.Z) <= MAXDIM
			else rule.Hidden == true and propBox(p)) then
			local cf, h = p.CFrame, p.Size / 2
			local ex = math.abs(cf.XVector.X) * h.X + math.abs(cf.YVector.X) * h.Y + math.abs(cf.ZVector.X) * h.Z
			local ez = math.abs(cf.XVector.Z) * h.X + math.abs(cf.YVector.Z) * h.Y + math.abs(cf.ZVector.Z) * h.Z
			for cx = math.floor((cf.X - ex) / CELL), math.floor((cf.X + ex) / CELL) do
				for cz = math.floor((cf.Z - ez) / CELL), math.floor((cf.Z + ez) / CELL) do
					local k = cx .. ":" .. cz
					g[k] = g[k] or {}
					table.insert(g[k], p)
				end
			end
		end
	end
	grid = g
	propsFolder = level.Structure:FindFirstChild("Props", true)
end

-- the small map part a point is inside (not counting parts of `ignore`), or nil
local function blockerAt(pt: Vector3, ignore: Instance?): BasePart?
	if not grid then
		buildGrid()
	end
	for _, p in (grid :: any)[cellKey(pt.X, pt.Z)] or {} do
		if not (ignore and p:IsDescendantOf(ignore)) then
			local o = p.CFrame:PointToObjectSpace(pt)
			local h = p.Size / 2
			if math.abs(o.X) < h.X - MARGIN and math.abs(o.Y) < h.Y - MARGIN and math.abs(o.Z) < h.Z - MARGIN then
				return p
			end
		end
	end
	return nil
end

-- the item laid at cf (its base on the surface) has room: nothing inside its box, nothing within 2.5 over it
local function roomFor(cf: CFrame, size: Vector3, ignore: Instance?): (boolean, string?)
	local hx, hz = size.X / 2, size.Z / 2
	for _, fx in { -1, -0.5, 0, 0.5, 1 } do
		for _, fz in { -1, 0, 1 } do
			for _, y in { 0.06, size.Y, size.Y + 0.6, size.Y + 1.4, 2.5 } do
				local b = blockerAt(cf * Vector3.new(fx * hx, y, fz * hz), ignore)
				if b then
					return false, b.Name
				end
			end
		end
	end
	return true
end

-- a ray for floors: visible parts AND invisible colliding ones (many rooms' floor meshes are CanQuery-false, the only
-- thing a ray meets is Colliders.Floor_<room>: the chapel, the morgue, the wards); zone bounds etc. are passed through
local function castFloor(origin: Vector3, dir: Vector3): RaycastResult?
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { level.Structure }
	rp.RespectCanCollide = false
	local len, unit = dir.Magnitude, dir.Unit
	for _ = 1, 10 do
		local hit = workspace:Raycast(origin, unit * len, rp)
		local name = hit and hit.Instance.Name
		if not hit or hit.Instance.Transparency < 0.95 or (hit.Instance.CanCollide and (name:match("^Floor_") or name == "Ground")) then
			return hit -- (other invisible colliders - perch caps, door seals, path posts - are passed through)
		end
		local step = (hit.Position - origin).Magnitude + 0.02
		origin += unit * step
		len -= step
		if len <= 0 then
			return nil
		end
	end
	return nil
end

-- the whole footprint lies flat on the surface at cf (on `onModel` if given; never on a prop when floorOnly)
local function flatUnder(cf: CFrame, size: Vector3, onModel: Instance?, floorOnly: boolean?): boolean
	local hx, hz = size.X / 2, size.Z / 2
	for _, fx in { -1, -0.5, 0, 0.5, 1 } do
		for _, fz in { -1, 1 } do
			local pt = cf * Vector3.new(fx * hx, 0, fz * hz)
			local hit = if floorOnly then castFloor(pt + Vector3.new(0, 1, 0), Vector3.new(0, -1.6, 0))
				else castVisible(pt + Vector3.new(0, 1, 0), Vector3.new(0, -1.6, 0))
			if not hit or hit.Normal.Y < 0.85 or math.abs(hit.Position.Y - cf.Y) > (if floorOnly then 0.15 else 0.08) then
				return false
			end
			if onModel and not hit.Instance:IsDescendantOf(onModel) then
				return false
			end
			if floorOnly and propsFolder and hit.Instance:IsDescendantOf(propsFolder) then
				return false
			end
		end
	end
	return true
end

-- the floor under a point, through any furniture (a ray that hits a prop, or its collision box, goes on below it)
local function floorUnder(pos: Vector3): RaycastResult?
	if not grid then
		buildGrid()
	end
	local origin, left = pos + Vector3.new(0, 2.5, 0), 18
	for _ = 1, 6 do
		local hit = castFloor(origin, Vector3.new(0, -left, 0))
		if not hit or not (propsFolder and hit.Instance:IsDescendantOf(propsFolder)) then
			return hit
		end
		left -= origin.Y - hit.Position.Y + 0.05
		origin = hit.Position - Vector3.new(0, 0.05, 0)
		if left <= 0 then
			return nil
		end
	end
	return nil
end

-- clear floor for a kind's item where something fell: the floor under the point (through furniture), else the
-- nearest of 24 spots in rings 1.2 / 2.4 / 3.6 out on the same floor; nil = none (skip the drop)
local lastWhy = "" -- why the last floorSpot found nothing (DevItem lootat prints it)
local function floorSpot(at: Vector3, size: Vector3): (Vector3?, number?)
	local base = floorUnder(at)
	if not base then
		lastWhy = "no floor under " .. tostring(at)
		return nil
	end
	local whys = {}
	local tries = { Vector3.zero }
	for _, r in { 1.2, 2.4, 3.6 } do
		for k = 0, 7 do
			local a = k * math.pi / 4 + r
			table.insert(tries, Vector3.new(math.cos(a) * r, 0, math.sin(a) * r))
		end
	end
	for _, off in tries do
		local hit = floorUnder(Vector3.new(at.X + off.X, base.Position.Y, at.Z + off.Z))
		if hit and math.abs(hit.Position.Y - base.Position.Y) < 1 and hit.Normal.Y > 0.85 and Kinds.zoneAt(hit.Position) then
			for _ = 1, 2 do
				local yaw = rng:NextNumber(0, math.pi * 2)
				local cf = CFrame.new(hit.Position) * CFrame.Angles(0, yaw, 0)
				local flat = flatUnder(cf, size, nil, true)
				local room, by = roomFor(cf, size)
				if flat and room then
					return hit.Position, yaw
				end
				whys[if not flat then "flat" else "in " .. tostring(by)] = true
			end
		else
			whys[if not hit then "nohit" elseif math.abs(hit.Position.Y - base.Position.Y) >= 1 then "level" elseif hit.Normal.Y <= 0.85 then "slope" else "nozone"] = true
		end
	end
	local list = {}
	for k in whys do
		table.insert(list, k)
	end
	lastWhy = table.concat(list, ",")
	return nil
end

local function tell(player: Player, ...)
	remote:FireClient(player, ...)
end

-- ───────────────────────── Patient Files ─────────────────────────
local function found(player: Player): { number }
	local list = {}
	for n in Files do
		if PlayerData.flag(player, "File:" .. n) then
			table.insert(list, n)
		end
	end
	table.sort(list)
	return list
end

local function publishFiles(player: Player)
	local list = found(player)
	local parts = {}
	for _, n in list do
		table.insert(parts, tostring(n))
	end
	player:SetAttribute("FilesFound", table.concat(parts, ","))
	local total = 0
	for _ in Files do
		total += 1
	end
	player:SetAttribute("FilesTotal", total)
	return #list, total
end

local function readFile(player: Player, m: Model)
	local n = m:GetAttribute("File")
	if not n or not Files[n] then
		return
	end
	local fresh = not PlayerData.flag(player, "File:" .. n)
	if fresh then
		PlayerData.setFlag(player, "File:" .. n)
	end
	local have, total = publishFiles(player)
	tell(player, "file", n, fresh, have, total)
	if fresh then
		print(("[Pickups] %s found Patient File %d (%d/%d)"):format(player.Name, n, have, total))
	end
	if fresh and have >= total and not PlayerData.flag(player, "Files:All") then
		PlayerData.setFlag(player, "Files:All")
		task.spawn(PlayerData.save, player)
		local id = Asylum.Files.BadgeId
		if id and id > 0 then
			task.spawn(function()
				local ok, err = pcall(BadgeService.AwardBadge, BadgeService, player.UserId, id)
				if not ok then
					warn("[Pickups] badge award failed:", err)
				end
			end)
		else
			print("[Pickups] all Patient Files found by " .. player.Name .. " (no badge id yet: Config/Asylum.Files.BadgeId)")
		end
	end
end

-- a manila folder with a sheet half out and a clip, lying at a slight angle, a faint warm light so it can be found.
-- life = a kill drop: gone after that many s.
local function makeFile(n: number, at: Vector3, life: number?, yaw: number?): Model
	local m = Instance.new("Model")
	m.Name = "PatientFile_" .. n
	m:SetAttribute("File", n)
	m:SetAttribute("Dropped", life ~= nil)
	local top, onFloor = at, false -- (a checked spot comes with its yaw: laid exactly there)
	if not yaw then
		top, onFloor = surfaceAt(at)
	end
	-- a floor's dirt cards lie up to .12 over it (Build/GrimePass; the vault hall's slabs and cards up to .24): the file on top
	local lift = if not onFloor then 0.04 elseif at.Y < -40 then 0.27 else 0.15
	local cf = CFrame.new(top + Vector3.new(0, lift, 0)) * CFrame.Angles(0, yaw or rng:NextNumber(0, math.pi * 2), 0)
	local body = part("Folder", m, Vector3.new(0.95, 0.05, 1.25), cf, TAN, Enum.Material.Fabric)
	part("Sheet", m, Vector3.new(0.85, 0.02, 1.15), cf * CFrame.new(0.06, 0.035, -0.12) * CFrame.Angles(0, math.rad(6), 0), PAPER)
	part("Tab", m, Vector3.new(0.32, 0.05, 0.12), cf * CFrame.new(-0.25, 0, -0.68), TAN, Enum.Material.Fabric)
	part("Clip", m, Vector3.new(0.08, 0.06, 0.3), cf * CFrame.new(0.2, 0.06, 0.5), Color3.fromRGB(150, 152, 150))
	glow(body, Color3.fromRGB(255, 214, 160), 6, 0.55)
	m.PrimaryPart = body
	prompt(m, body, "READ FILE", "Patient File", "File", readFile)
	m.Parent = folder
	live[m] = "File"
	if life then
		task.delay(life, function()
			if live[m] then
				live[m] = nil
				m:Destroy()
			end
		end)
	end
	return m
end

local function placeFiles()
	if not files then
		return
	end
	local ok, hooks = pcall(function()
		return require(script.Parent.Parent.Build.BlackwellHooks)
	end)
	for _, h in ok and hooks or {} do
		local n = h.kind == "file" and tonumber(h.name:match("^FileSpot_(%d+)$"))
		if n and Files[n] then
			makeFile(n, Spots.FILE_MOVES[h.name] or h.pos)
		end
	end
end

-- ───────────────────────── Syringes + defibs ─────────────────────────
-- A free spot on a prop's top (user 2026-12-13 "syringes are found in weird places"; the old rule cast at the prop
-- alone from over its bounding box and took any upward face: filing-cabinet tops over eye level, the front desk's
-- glass screen, inside the tape recorders on desks, a trolley's lower shelf). Now: a ray from 4.6 over the floor
-- through the whole map (invisible boxes skipped) must land on THIS prop (nothing else lies there), flat, 2-4.3 studs
-- up (seen from standing), flat 0.45 round it (not an edge or rail), nothing within 2.5 over it, inside a zone.
-- 2026-12-13 round 2: the whole item footprint (at the yaw it is laid) lies flat on the prop, and roomFor finds no
-- other part in or over it (the DeskScreen on the front desk is CanQuery-false: rays went straight through it).
-- (Top range per map: Config/Items.Spots, Blackwell 2-4.3.)
local function findTop(m: Model, item: Vector3): (Vector3?, number?, number?)
	local TOP_MIN, TOP_MAX = rule.Top[1], rule.Top[2]
	local cf, size = m:GetBoundingBox()
	local beside = castVisible(cf.Position + cf.RightVector * (size.X / 2 + 0.6), Vector3.new(0, -size.Y - 2, 0), true)
	local floor = if beside then beside.Position.Y else cf.Y - size.Y / 2
	for _ = 1, 12 do
		local at = cf.Position + cf.RightVector * rng:NextNumber(-0.35, 0.35) * size.X + cf.LookVector * rng:NextNumber(-0.35, 0.35) * size.Z
		local hit = castVisible(Vector3.new(at.X, floor + 4.6, at.Z), Vector3.new(0, -3, 0))
		local h = hit and hit.Position.Y - floor
		if hit and hit.Instance:IsDescendantOf(m) and hit.Normal.Y > 0.9 and h >= TOP_MIN and h <= TOP_MAX then
			local ok = true
			for _, o in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
				local h2 = castVisible(hit.Position + o * 0.45 + Vector3.yAxis, Vector3.new(0, -1.4, 0))
				if not h2 or not h2.Instance:IsDescendantOf(m) or math.abs(h2.Position.Y - hit.Position.Y) > 0.12 then
					ok = false
					break
				end
			end
			if ok and not castVisible(hit.Position + Vector3.new(0, 0.05, 0), Vector3.new(0, 2.5, 0)) then
				local zone = Kinds.zoneAt(hit.Position)
				local yaw = rng:NextNumber(0, math.pi * 2)
				local spot = CFrame.new(hit.Position) * CFrame.Angles(0, yaw, 0)
				if zone and flatUnder(spot, item, m) and roomFor(spot, item, m) then
					return hit.Position, zone, yaw
				end
			end
		end
	end
	return nil
end

-- findTop on a prop; on a Hidden map (Last Stop) the prop's own CanQuery-false visible meshes answer rays for the
-- moment of the test (set back before anything can yield: nothing else ever sees them queryable)
local function topSpot(m: Model, item: Vector3): (Vector3?, number?, number?)
	if not rule.Hidden then
		return findTop(m, item)
	end
	local shown = {}
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and not p.CanQuery and p.Transparency < 0.95 then
			p.CanQuery = true
			table.insert(shown, p)
		end
	end
	local ok, pos, zone, yaw = pcall(findTop, m, item)
	for _, p in shown do
		p.CanQuery = false
	end
	if not ok then
		warn("[Pickups] topSpot " .. m.Name .. ": " .. tostring(pos))
		return nil
	end
	return pos, zone, yaw
end

-- one spot per matching prop (a fresh random point on its top each call, room for `item`): { pos, zone, yaw, name }
local function propTops(patterns: { string }, item: Vector3): { any }
	local out = {}
	for _, m in level.Structure:GetDescendants() do
		if m:IsA("Model") then
			for _, pat in patterns do
				if m.Name:match(pat) then
					local pos, zone, yaw = topSpot(m, item)
					if pos then
						table.insert(out, { pos = pos, zone = zone, yaw = yaw, name = m.Name })
					end
					break
				end
			end
		end
	end
	return out
end

local function count(kind: string, placedOnly: boolean?): number
	local n = 0
	for m, k in live do
		if k == kind and m.Parent and not (placedOnly and m:GetAttribute("Dropped")) then
			n += 1
		end
	end
	return n
end

local function remove(m: Model)
	live[m] = nil
	m:Destroy()
end

local takeSyringe, takeDefib -- (defined below the makers)

-- an auto-injector: clear barrel with amber adrenaline, a plunger, a capped needle; lying on its side
local function makeSyringe(at: Vector3, life: number?, yaw: number?): Model
	local m = Instance.new("Model")
	m.Name = "AdrenalineSyringe"
	m:SetAttribute("Dropped", life ~= nil)
	local cf = CFrame.new(at + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, yaw or rng:NextNumber(0, math.pi * 2), 0)
	local barrel = part("Barrel", m, Vector3.new(0.75, 0.18, 0.18), cf, GLASS, Enum.Material.Glass)
	barrel.Shape = Enum.PartType.Cylinder
	barrel.Transparency = 0.35
	local fluid = part("Fluid", m, Vector3.new(0.6, 0.13, 0.13), cf * CFrame.new(0.04, 0, 0), AMBER)
	fluid.Shape = Enum.PartType.Cylinder
	part("Plunger", m, Vector3.new(0.3, 0.06, 0.06), cf * CFrame.new(-0.5, 0, 0), DARK)
	local thumb = part("Thumb", m, Vector3.new(0.04, 0.2, 0.2), cf * CFrame.new(-0.66, 0, 0), DARK)
	thumb.Shape = Enum.PartType.Cylinder
	local cap = part("Cap", m, Vector3.new(0.3, 0.1, 0.1), cf * CFrame.new(0.52, 0, 0), Color3.fromRGB(230, 120, 30))
	cap.Shape = Enum.PartType.Cylinder
	glow(fluid, AMBER, 5, 0.7)
	m.PrimaryPart = barrel
	prompt(m, barrel, "TAKE ADRENALINE", "Adrenaline Syringe", "Syringe", takeSyringe)
	m.Parent = folder
	live[m] = "Syringe"
	if life then
		task.delay(life, function()
			if live[m] then
				remove(m)
			end
		end)
	end
	return m
end

-- a portable defibrillator case: safety-yellow body, two grey paddles on top, a green ready light
local function makeDefib(at: Vector3, life: number?, yaw: number?): Model
	local m = Instance.new("Model")
	m.Name = "Defibrillator"
	m:SetAttribute("Dropped", life ~= nil)
	local cf = CFrame.new(at + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, yaw or rng:NextNumber(0, math.pi * 2), 0)
	local body = part("Case", m, Vector3.new(1.3, 0.56, 0.95), cf, CASE)
	part("Face", m, Vector3.new(1.1, 0.04, 0.4), cf * CFrame.new(0, 0.3, 0.2), DARK)
	for _, s in { -1, 1 } do
		part("Paddle", m, Vector3.new(0.4, 0.14, 0.32), cf * CFrame.new(s * 0.3, 0.35, -0.22), Color3.fromRGB(120, 122, 124))
		part("Grip", m, Vector3.new(0.1, 0.12, 0.2), cf * CFrame.new(s * 0.3, 0.47, -0.22), DARK)
	end
	part("Handle", m, Vector3.new(0.7, 0.1, 0.12), cf * CFrame.new(0, 0.36, 0.42), DARK)
	local led = part("Ready", m, Vector3.new(0.08, 0.05, 0.08), cf * CFrame.new(0.42, 0.33, 0.25), Color3.fromRGB(90, 230, 120))
	glow(led, Color3.fromRGB(110, 255, 150), 5, 0.6)
	m.PrimaryPart = body
	prompt(m, body, "TAKE DEFIBRILLATOR", "Defibrillator", "Defib", takeDefib)
	m.Parent = folder
	live[m] = "Defib"
	if life then
		task.delay(life, function()
			if live[m] then
				remove(m)
			end
		end)
	end
	return m
end

function takeSyringe(player: Player, m: Model)
	if not live[m] or not Survivors.standing(player) or workspace:GetAttribute("GameState") ~= "Playing" then
		return
	end
	local have = player:GetAttribute("Syringes") or 0
	if have >= Cfg.Syringe.Carry then
		tell(player, "full", "Syringe")
		return
	end
	remove(m)
	player:SetAttribute("Syringes", have + 1)
	tell(player, "got", "Syringe")
end

function takeDefib(player: Player, m: Model)
	if not live[m] or not Survivors.standing(player) or workspace:GetAttribute("GameState") ~= "Playing" then
		return
	end
	if player:GetAttribute("Defib") then
		tell(player, "full", "Defib")
		return
	end
	remove(m)
	player:SetAttribute("Defib", true)
	tell(player, "got", "Defib")
	print("[Pickups] defibrillator taken by " .. player.Name)
end

-- free prop tops, away from the items already out, never in a zone that stays shut (Sub-Level B before its seal)
local function freeSpots(patterns, item: Vector3): { any }
	local out = {}
	for _, s in propTops(patterns, item) do
		local clear = not (Unlocks.isLocked(s.zone) and not Unlocks.isOpen(s.zone))
		for m in live do
			if m.Parent and (m:GetPivot().Position - s.pos).Magnitude < 3 then
				clear = false
			end
		end
		if clear then
			table.insert(out, s)
		end
	end
	return out
end

-- a random spot, open zones OpenWeight x likelier (removed from the list)
local function pickSpot(spots: { any }): any
	local total = 0
	for _, s in spots do
		total += if Unlocks.isOpen(s.zone) then Cfg.Syringe.OpenWeight else 1
	end
	local x = rng:NextNumber(0, total)
	for i, s in spots do
		x -= if Unlocks.isOpen(s.zone) then Cfg.Syringe.OpenWeight else 1
		if x <= 0 then
			return table.remove(spots, i)
		end
	end
	return table.remove(spots)
end

local function topUpSyringes()
	local spots = freeSpots(Cfg.Syringe.Props[mapKey] or {}, SIZE.Syringe)
	while count("Syringe", true) < Cfg.Syringe.OnMap and #spots > 0 do
		local s = pickSpot(spots)
		makeSyringe(s.pos, nil, s.yaw)
		print(("[Pickups] syringe on %s (zone %d) at %s"):format(s.name, s.zone, tostring(s.pos)))
	end
end

local function placeDefib(why: string)
	if count("Defib") > 0 then
		return
	end
	local spots = freeSpots(Cfg.Defib.Props[mapKey] or {}, SIZE.Defib)
	if #spots > 0 then
		local s = pickSpot(spots)
		makeDefib(s.pos, nil, s.yaw)
		print(("[Pickups] defibrillator out (%s) on %s at %s"):format(why, s.name, tostring(s.pos)))
	end
end

-- a dead nurse's syringe, on clear floor where she fell (gone after 40 s; none if there's no clear floor near)
function Pickups.dropSyringe(pos: Vector3)
	if on and folder then
		local at, yaw = floorSpot(pos, SIZE.Syringe)
		if at then
			makeSyringe(at, 40, yaw)
		end
	end
end

-- dropped ones of a kind lying out now
local function droppedOut(kind: string): number
	local n = 0
	for m, k in live do
		if k == kind and m.Parent and m:GetAttribute("Dropped") then
			n += 1
		end
	end
	return n
end

-- the lowest Patient File someone in the match hasn't read and no dropped copy is lying out for, or nil
local function fileToDrop(): number?
	local out = {}
	for m, k in live do
		if k == "File" and m.Parent and m:GetAttribute("Dropped") then
			out[m:GetAttribute("File")] = true
		end
	end
	local list = {}
	for n in Files do
		table.insert(list, n)
	end
	table.sort(list)
	local who = Survivors.list()
	if #who == 0 then
		who = Players:GetPlayers()
	end
	for _, n in list do
		if not out[n] then
			for _, p in who do
				if p:GetAttribute("Loaded") and not PlayerData.flag(p, "File:" .. n) then
					return n
				end
			end
		end
	end
	return nil
end

-- a rare item off a kill (Config/Items.Drops; a File only on Blackwell). force = that kind, chance skipped (DevItem loot:<kind>).
local function lootDrop(zombie: Model?, at: Vector3?, force: string?, noCaps: boolean?)
	if not on or workspace:GetAttribute("GameState") ~= "Playing" then
		return
	end
	if zombie and (zombie:GetAttribute("Boss") or zombie:GetAttribute("Summoned")) then
		return -- no farming a boss's summons, and bosses drop their own things
	end
	local D = Cfg.Drops
	local kind = force
	if not kind then
		local x = rng:NextNumber()
		for _, k in { "Defib", "File", "Syringe" } do
			if x < D[k].Chance then
				kind = k
				break
			end
			x -= D[k].Chance
		end
	end
	if not kind or (kind == "File" and not files) then
		return -- (off Blackwell the File slice of the roll drops nothing: syringe / defib odds stay the same)
	end
	local c = D[kind]
	local round = workspace:GetAttribute("Round") or 0
	if not force and round < c.FromRound then
		return
	end
	if not noCaps and (dropped[kind] >= c.PerRound or droppedOut(kind) >= c.Alive) then
		return
	end
	local file = kind == "File" and fileToDrop()
	if kind == "File" and not file then
		return
	end
	at = at or (zombie and Drops.killSpot(zombie))
	local ground, yaw
	if at then
		ground, yaw = floorSpot(at + Vector3.new(0, 1, 0), SIZE[kind])
	end
	if not ground then
		return -- fell somewhere nobody walks (a vent, out of the map) or no clear floor near (in a bed, a cage)
	end
	dropped[kind] += 1
	if kind == "Syringe" then
		makeSyringe(ground, c.Life, yaw)
	elseif kind == "Defib" then
		makeDefib(ground, c.Life, yaw)
	else
		makeFile(file :: number, ground, c.Life, yaw)
	end
	print(("[Pickups] kill drop: %s%s at %s (round %d, %d this round)"):format(kind, if file then " " .. file else "", tostring(ground), round, dropped[kind]))
end

local function useSyringe(player: Player)
	local have = player:GetAttribute("Syringes") or 0
	if have <= 0 or not Survivors.standing(player) then
		return
	end
	player:SetAttribute("Syringes", have - 1)
	player:SetAttribute("AdrenalineUntil", workspace:GetServerTimeNow() + Cfg.Syringe.Time)
end

-- ───────────────────────── match flow ─────────────────────────
local function clearAll()
	for m in live do
		m:Destroy()
	end
	table.clear(live)
	if folder then
		folder:ClearAllChildren()
	end
end

-- New match (Match.runGame): files out (Blackwell), fresh syringe spots, no defib, nobody carrying anything.
function Pickups.reset()
	if not on then
		return
	end
	for k in dropped do
		dropped[k] = 0
	end
	clearAll()
	placeFiles()
	topUpSyringes()
	for _, p in Players:GetPlayers() do
		p:SetAttribute("Syringes", nil)
		p:SetAttribute("Defib", nil)
		p:SetAttribute("AdrenalineUntil", nil)
	end
end

-- Each round start (Match): syringes topped up every Refill rounds, the defib from its round.
function Pickups.newRound(round: number)
	if not on then
		return
	end
	for k in dropped do
		dropped[k] = 0
	end
	if round > 1 and (round - 1) % Cfg.Syringe.Refill == 0 then
		topUpSyringes()
	end
	local D = Cfg.Defib
	if round >= D.FromRound then
		placeDefib("round " .. round)
	elseif round >= D.EarlyRound and rng:NextNumber() < D.Chance then
		placeDefib("early, round " .. round)
	end
end

local function firstPlayer(): Player?
	for _, p in Survivors.list() do
		return p
	end
	return Players:GetPlayers()[1]
end

local function dev(cmd: string)
	local p = firstPlayer()
	if cmd == "syringe" and p then
		p:SetAttribute("Syringes", math.min(Cfg.Syringe.Carry, (p:GetAttribute("Syringes") or 0) + 1))
	elseif cmd == "defib" and p then
		p:SetAttribute("Defib", true)
	elseif cmd == "spawn" then
		clearAll()
		placeFiles()
		topUpSyringes()
		placeDefib("DevItem")
	elseif cmd == "drop" and p and p.Character then
		Pickups.dropSyringe(p.Character:GetPivot().Position + p.Character:GetPivot().LookVector * 4)
	elseif cmd:match("^loot:") and p and p.Character then
		local kind = ({ syringe = "Syringe", defib = "Defib", file = "File" })[cmd:sub(6)]
		if kind then
			lootDrop(nil, p.Character:GetPivot().Position + p.Character:GetPivot().LookVector * 4, kind)
		end
	elseif cmd:match("^lootat:") then -- a kill drop at workspace attr DevItemAt (the death point), caps skipped
		local kind = ({ syringe = "Syringe", defib = "Defib", file = "File" })[cmd:sub(8)]
		local at = workspace:GetAttribute("DevItemAt")
		if kind and typeof(at) == "Vector3" then
			lastWhy = ""
			lootDrop(nil, at, kind, true)
			workspace:SetAttribute("DevItemResult", lastWhy)
		end
	elseif cmd == "spots" then
		local lines, zones = {}, {}
		for _, s in propTops(Cfg.Syringe.Props[mapKey] or {}, SIZE.Syringe) do
			table.insert(lines, ("%s z%d (%.1f, %.2f, %.1f)"):format(s.name, s.zone, s.pos.X, s.pos.Y, s.pos.Z))
			zones[s.zone] = (zones[s.zone] or 0) + 1
		end
		table.sort(lines)
		local per = {}
		for z, n in zones do
			table.insert(per, ("z%d=%d"):format(z, n))
		end
		table.sort(per)
		local defibs = #propTops(Cfg.Defib.Props[mapKey] or {}, SIZE.Defib)
		local head = ("%s: %d syringe spots (%s), %d defib spots"):format(mapKey, #lines, table.concat(per, " "), defibs)
		print("[Pickups] " .. head .. ":\n  " .. table.concat(lines, "\n  "))
		workspace:SetAttribute("DevItemResult", head .. " | " .. table.concat(lines, " | "))
	elseif cmd == "files" and p then
		for m, k in live do
			if k == "File" then
				readFile(p, m)
			end
		end
	elseif cmd:match("^file:%d+$") and p then
		local n = tonumber(cmd:match("%d+"))
		for m, k in live do
			if k == "File" and m:GetAttribute("File") == n then
				readFile(p, m)
			end
		end
	end
	print("[Pickups] DevItem " .. cmd .. " done; on map: " .. count("Syringe") .. " syringes, " .. count("Defib") .. " defib, " .. count("File") .. " files")
end

function Pickups.start()
	remote = Remotes.get("Items")
	level = workspace.Map.Level1
	mapKey = level:GetAttribute("Map") or "LastStop"
	rule = Cfg.Spots[mapKey] or Cfg.Spots.Blackwell
	files = mapKey == "Blackwell"
	on = true
	remote.OnServerEvent:Connect(function(player, what, arg)
		if on and what == "use" and arg == "Syringe" then
			useSyringe(player)
		end
	end)
	folder = level:FindFirstChild("Pickups") or Instance.new("Folder")
	folder.Name = "Pickups"
	folder.Parent = level
	-- a Nurse may leave her syringe (Zombie/Kinds; only Blackwell has Nurses)
	table.insert(Kinds.died, function(zombie, pos)
		if files and zombie.Name == "Nurse" and pos and not zombie:GetAttribute("Summoned") and rng:NextNumber() < Asylum.Nurse.SyringeDrop then
			Pickups.dropSyringe(pos)
		else
			lootDrop(zombie) -- any other kill: the rare item roll (Config/Items.Drops)
		end
	end)
	-- each player's found files, once their save has loaded (Blackwell)
	local function watch(p: Player)
		if p:GetAttribute("Loaded") then
			publishFiles(p)
		end
		p:GetAttributeChangedSignal("Loaded"):Connect(function()
			if p:GetAttribute("Loaded") then
				publishFiles(p)
			end
		end)
	end
	if files then
		Players.PlayerAdded:Connect(watch)
		for _, p in Players:GetPlayers() do
			watch(p)
		end
	end
	Pickups.reset()
	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("DevItem"):Connect(function()
			local cmd = workspace:GetAttribute("DevItem")
			if type(cmd) == "string" and cmd ~= "" then
				workspace:SetAttribute("DevItem", nil)
				dev(cmd)
			end
		end)
	end
end

return Pickups
