-- Map 3 (The Lab) hooks contract (assets/design/Map3/PLAN.md "Hooks contract"; positions from the map build in
-- assets/design/Map3/HOOKS.md): Level1.LabHooks = invisible anchored parts, each with attr Kind (+ Spot / Id / Dir /
-- Zone / Row / Opens). The objective systems read ONLY these. Only on Level1 attr Map = "Lab".
--   A hook's floor point = the middle of its BOTTOM face (LabHooks.floor); its facing = the part's own -Z (LookVector).
--   Door hooks (BlastDoorEast, RodBayDoor, ObsStair, LiftDoor): the geometry that clears is the Structure instance named
--     by the hook's attr Target (FindFirstChild recursive), else one named like the hook's Kind; none = only the zone opens.
-- Started early (Main.server, before Box / VaultCell) to hand the shared systems their usual handles:
--   BoxSpot hooks -> workspace.Map.BoxSpots (Services/Box; attr Start on one = the first box; else the first hook),
--   VaultCellSpot -> Level1.Structure.VaultCellSpot (Services/VaultCell: a floor point, the machine faces the hook's +Z).
-- API: LabHooks.on(), .all(kind) -> { BasePart }, .one(kind, attr?, value?) -> BasePart?, .floor(part) -> CFrame,
--   .target(hook) -> Instance?, .level() -> Model
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config.Lab)

local LabHooks = {}
local on = false
local level: Model
local folder: Instance?
local warned = {}

function LabHooks.on(): boolean
	return on
end

function LabHooks.level(): Model
	return level
end

function LabHooks.all(kind: string): { BasePart }
	local out = {}
	for _, p in folder and folder:GetDescendants() or {} do
		if p:IsA("BasePart") and p:GetAttribute("Kind") == kind then
			table.insert(out, p)
		end
	end
	table.sort(out, function(a, b)
		return tostring(a:GetAttribute("Id") or a:GetAttribute("Spot") or a.Name) < tostring(b:GetAttribute("Id") or b:GetAttribute("Spot") or b.Name)
	end)
	return out
end

-- the first hook of a kind (attr = value when given); warns once when the map has none
function LabHooks.one(kind: string, attr: string?, value: any?): BasePart?
	for _, p in LabHooks.all(kind) do
		if not attr or p:GetAttribute(attr) == value then
			return p
		end
	end
	local key = kind .. tostring(value or "")
	if on and not warned[key] then
		warned[key] = true
		warn(("[LabHooks] no %s hook%s in Level1.LabHooks"):format(kind, if attr then (" with %s = %s"):format(attr, tostring(value)) else ""))
	end
	return nil
end

function LabHooks.floor(p: BasePart): CFrame
	return p.CFrame * CFrame.new(0, -p.Size.Y / 2, 0)
end

-- the Structure geometry a door hook clears
-- the door geometry a story-door hook opens: attr Target, else the map's Structure.Story_<hook name> (BuildLab: a Leaf
-- model + a Seal collider, HOOKS.md), else a Structure descendant named like the Kind
function LabHooks.target(hook: BasePart): Instance?
	local structure = level:FindFirstChild("Structure")
	if not structure then
		return nil
	end
	local t = hook:GetAttribute("Target")
	if type(t) == "string" then
		return structure:FindFirstChild(t, true)
	end
	return structure:FindFirstChild("Story_" .. hook.Name) or structure:FindFirstChild(tostring(hook:GetAttribute("Kind")), true)
end

-- BoxSpot hooks -> the handles Services/Box reads (workspace.Map.BoxSpots: Models with a Handle part)
local function boxSpots()
	local map = workspace.Map
	local hooks = LabHooks.all("BoxSpot")
	if map:FindFirstChild("BoxSpots") or #hooks == 0 then
		return
	end
	local f = Instance.new("Folder")
	f.Name = "BoxSpots"
	local start = false
	for _, h in hooks do
		start = start or h:GetAttribute("Start") == true
	end
	for i, h in hooks do
		local m = Instance.new("Model")
		m.Name = tostring(h:GetAttribute("Name") or h:GetAttribute("Id") or ("Lab" .. i))
		local handle = Instance.new("Part")
		handle.Name = "Handle"
		handle.Size, handle.CFrame = h.Size, h.CFrame
		handle.Anchored, handle.Transparency = true, 1
		handle.Parent = m
		m:SetAttribute("Start", if start then h:GetAttribute("Start") == true else i == 1)
		m.Parent = f
	end
	f.Parent = map
	print(("[LabHooks] %d box spots"):format(#hooks))
end

-- VaultCellSpot -> Structure.VaultCellSpot (the floor point Services/VaultCell builds the machine on)
local function vaultCell()
	local structure = level:FindFirstChild("Structure")
	local h = LabHooks.one("VaultCellSpot")
	if not structure or not h or structure:FindFirstChild("VaultCellSpot") then
		return
	end
	local p = Instance.new("Part")
	p.Name = "VaultCellSpot"
	p.Size = Vector3.new(1, 0.2, 1)
	p.CFrame = LabHooks.floor(h)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency = true, false, false, false, 1
	p.Parent = structure
end

-- hooks the chain needs within reach, made when the map has none: RodLoad (the crane's controls on the +36 ring walkway,
-- on the crane's bearing from CoreCentre: the crane head itself hangs over the pit) and LiftKeySlot (at the LiftDoor)
local function derive(kind: string, cf: CFrame, why: string)
	if not folder or #LabHooks.all(kind) > 0 then
		return
	end
	local p = Instance.new("Part")
	p.Name = kind
	p.Size = Vector3.new(2, 4, 2)
	p.CFrame = cf + Vector3.new(0, 2, 0)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency = true, false, false, false, 1
	p:SetAttribute("Kind", kind)
	p:SetAttribute("Derived", why)
	p.Parent = folder
	print(("[LabHooks] %s derived: %s"):format(kind, why))
end

local function deriveAll()
	local crane, centre = LabHooks.all("RodCrane")[1], LabHooks.all("CoreCentre")[1]
	local ringY = centre and centre:GetAttribute("Ring36")
	if crane and centre and type(ringY) == "number" then
		local flat = (crane.Position - centre.Position) * Vector3.new(1, 0, 1)
		local dir = if flat.Magnitude > 0.1 then flat.Unit else Vector3.new(0, 0, 1)
		local at = Vector3.new(centre.Position.X, ringY, centre.Position.Z) + dir * Config.Rod.LoadRingR
		derive("RodLoad", CFrame.lookAt(at, Vector3.new(centre.Position.X, ringY, centre.Position.Z)), "the +36 ring under the crane")
	elseif crane then
		derive("RodLoad", LabHooks.floor(crane), "at the crane hook (no CoreCentre Ring36)")
	end
	local door = LabHooks.all("LiftDoor")[1]
	if door then
		derive("LiftKeySlot", LabHooks.floor(door) * CFrame.new(door.Size.X / 2 + 2, 0, 1), "beside the LiftDoor")
	end
end

function LabHooks.start()
	local map = workspace:FindFirstChild("Map")
	level = map and map:FindFirstChild("Level1") :: Model
	on = level ~= nil and level:GetAttribute("Map") == "Lab"
	if not on then
		return
	end
	folder = level:FindFirstChild("LabHooks")
	if not folder then
		warn("[LabHooks] Level1 has no LabHooks folder: the Map 3 objectives have nothing to stand on")
	end
	local counts = {}
	for _, p in folder and folder:GetDescendants() or {} do
		if p:IsA("BasePart") then
			local k = tostring(p:GetAttribute("Kind"))
			counts[k] = (counts[k] or 0) + 1
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		end
	end
	local list = {}
	for k, n in counts do
		table.insert(list, k .. " " .. n)
	end
	table.sort(list)
	print("[LabHooks] " .. table.concat(list, ", "))
	boxSpots()
	vaultCell()
	deriveAll()
end

return LabHooks
