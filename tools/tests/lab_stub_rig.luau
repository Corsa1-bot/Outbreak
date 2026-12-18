-- Map 3 stub hooks rig (skill dawn-lab-test): paste into execute_luau, datamodel Edit, in YOUR OWN place file
-- (Outbreak-lab/Lab-s2.rbxl built by rojo), never in Lab.rbxl / the Team Create place. Replaces workspace.Map with a flat
-- 3x3 grid of zones (Zone1 open, 2-9 shut), two ground spawns per zone, light groups, door geometry, the Server buyable
-- and one of every LabHooks Kind the chain reads (Services/LabHooks). Hooks get unique names (Terminal_T1 ...) so
-- workspace DevPrompt = "<name>" presses the right one.
workspace:SetAttribute("DevMockSave", true) -- an unpublished place has no DataStore
if workspace:FindFirstChild("Map") then
	workspace.Map:Destroy()
end
local map = Instance.new("Folder")
map.Name = "Map"
local L = Instance.new("Model")
L.Name = "Level1"
L:SetAttribute("Map", "Lab")
L:SetAttribute("Version", 2)
L.Parent = map
local function folder(n)
	local f = Instance.new("Folder")
	f.Name = n
	f.Parent = L
	return f
end
local S, B, SP, H = folder("Structure"), folder("Buyables"), folder("Spawns"), folder("LabHooks")
folder("PlayerWalls")
folder("Windows")
folder("Entries")
folder("FX")
folder("Lights")
local function part(parent, name, size, cf, props)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Anchored = name, size, cf, true
	for k, v in props or {} do
		p[k] = v
	end
	p.Parent = parent
	return p
end
local ground = Instance.new("Model")
ground.Name = "Ground"
ground.Parent = S
part(ground, "Floor", Vector3.new(900, 2, 900), CFrame.new(0, -1, 0), { Color = Color3.fromRGB(90, 96, 104), Material = Enum.Material.Concrete })
part(ground, "Catwalk", Vector3.new(40, 1, 20), CFrame.new(-150, 15.5, 170), { Color = Color3.fromRGB(70, 70, 70) })
local ZC = {
	[1] = Vector3.new(0, 0, 0), [2] = Vector3.new(150, 0, 0), [3] = Vector3.new(150, 0, 150), [4] = Vector3.new(0, 0, 150),
	[5] = Vector3.new(-150, 0, 150), [6] = Vector3.new(-150, 0, 0), [7] = Vector3.new(-150, 0, -150), [8] = Vector3.new(0, 0, -150), [9] = Vector3.new(150, 0, -150),
}
local hidden = { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false }
for z, c in ZC do
	local m = Instance.new("Model")
	m.Name = "Zone" .. z
	m:SetAttribute("Zone", z)
	m:SetAttribute("Open", z == 1)
	m.Parent = S
	part(m, "Bounds", Vector3.new(146, 80, 146), CFrame.new(c + Vector3.new(0, 30, 0)), hidden)
	part(m, "Marker", Vector3.new(4, 0.2, 4), CFrame.new(c + Vector3.new(0, 0.1, 0)), { Color = Color3.fromHSV(z / 9, 0.6, 0.9), CanCollide = false })
	for k = -1, 1, 2 do
		local s = part(SP, "Spawn" .. z .. "_" .. k, Vector3.new(2, 1, 2), CFrame.new(c + Vector3.new(40 * k, 0.5, 40)), hidden)
		s:SetAttribute("Zone", z)
		s:SetAttribute("Ground", true)
	end
	local lg = Instance.new("Model")
	lg.Name = "Lights" .. z
	lg:SetAttribute("LightGroup", if z % 2 == 0 then "Main" else "Backup")
	lg.Parent = L
	local pl = Instance.new("PointLight")
	pl.Range = 40
	pl.Parent = part(lg, "Lamp", Vector3.one, CFrame.new(c + Vector3.new(0, 20, 0)), hidden)
end
local em = Instance.new("Model")
em.Name = "Emergency"
em:SetAttribute("LightGroup", "Emergency")
em.Parent = L
local el = Instance.new("PointLight")
el.Color = Color3.new(1, 0.1, 0.1)
el.Parent = part(em, "Lamp", Vector3.one, CFrame.new(0, 12, 0), hidden)
part(L, "PlayerSpawn", Vector3.new(6, 1, 6), CFrame.new(0, 0.5, -10), hidden)
for _, d in {
	{ "BlastDoorEastGeo", Vector3.new(0, 6, -80) }, { "RodBayDoorGeo", Vector3.new(-150, 6, 80) }, { "ObsStairGeo", Vector3.new(-150, 6, -80) },
	{ "LiftDoorGeo", Vector3.new(150, 6, -136) }, { "DoorServer", Vector3.new(-80, 6, 150) },
} do
	local m = Instance.new("Model")
	m.Name = d[1]
	m.Parent = S
	part(m, "Leaf", Vector3.new(12, 12, 1), CFrame.new(d[2]), { Color = Color3.fromRGB(200, 60, 40) })
end
local bs = part(B, "Buy_Server", Vector3.new(4, 7, 4), CFrame.new(-86, 3.5, 150), hidden)
bs:SetAttribute("Opens", 5)
bs:SetAttribute("Target", "DoorServer")
local pr = Instance.new("ProximityPrompt")
pr:SetAttribute("Kind", "Door")
pr:SetAttribute("Label", "OPEN DOOR")
pr:SetAttribute("Cost", 1500)
pr.Style = Enum.ProximityPromptStyle.Custom
pr.Parent = bs
local function hook(kind, size, cf, attrs, name)
	local p = part(H, name or kind, size, cf, hidden)
	p:SetAttribute("Kind", kind)
	for k, v in attrs or {} do
		p:SetAttribute(k, v)
	end
	return p
end
for spot, pos in { A = Vector3.new(10, 1, 10), B = Vector3.new(150, 1, 10), C = Vector3.new(10, 1, 150), D = Vector3.new(150, 1, 150) } do
	hook("CoolantSpot", Vector3.new(2, 2, 2), CFrame.new(pos), { Spot = spot }, "CoolantSpot_" .. spot)
end
local rig = hook("CoolantRig", Vector3.new(6, 5, 2), CFrame.new(100, 2.5, 100))
for i = 1, 3 do
	local a = Instance.new("Attachment")
	a.Name = "Socket" .. i
	a.Position = Vector3.new((i - 2) * 1.8, 0.5, -1.2)
	a.Parent = rig
end
hook("PowerSwitch", Vector3.new(2, 4, 1), CFrame.new(92, 2, 100))
hook("Terminal", Vector3.new(3, 5, 2), CFrame.new(-170, 2.5, 150), { Id = "T1" }, "Terminal_T1")
hook("Terminal", Vector3.new(3, 5, 2), CFrame.new(-150, 18.5, 170), { Id = "T2" }, "Terminal_T2")
hook("Terminal", Vector3.new(3, 5, 2), CFrame.new(-130, 2.5, 130), { Id = "T3" }, "Terminal_T3")
hook("BlastDoorEast", Vector3.new(12, 12, 2), CFrame.new(0, 6, -80), { Opens = 8, Target = "BlastDoorEastGeo" })
hook("RodBayDoor", Vector3.new(12, 12, 2), CFrame.lookAt(Vector3.new(-150, 6, 80), Vector3.new(-150, 6, 100)), { Opens = 6, Target = "RodBayDoorGeo" })
hook("ObsStair", Vector3.new(12, 12, 2), CFrame.lookAt(Vector3.new(-150, 6, -80), Vector3.new(-150, 6, -100)), { Opens = 7, Target = "ObsStairGeo" })
hook("RodCrane", Vector3.new(3, 3, 3), CFrame.new(-140, 40, 0))
hook("RodSlot", Vector3.new(3, 2, 3), CFrame.new(-140, 1, 0))
hook("RodLever", Vector3.new(2, 4, 1), CFrame.new(-120, 2, 0))
hook("CoreCentre", Vector3.new(4, 2, 4), CFrame.new(-150, 1, 0), { Radius = 16, PitY = 0 })
for i = 1, 6 do
	hook("Clamp", Vector3.new(2, 2, 2), CFrame.new(-150 + math.cos(i) * 16, 10 * i, math.sin(i) * 16), { Id = i }, "Clamp_" .. i)
end
for i, d in { "N", "E", "S", "W" } do
	hook("Viewport", Vector3.new(10, 8, 1), CFrame.new(-150 + 50 * math.cos(i * math.pi / 2), 10, 50 * math.sin(i * math.pi / 2)), { Dir = d }, "Viewport_" .. d)
end
for _, z in { 1, 5, 6 } do
	hook("Board", Vector3.new(6, 4, 0.2), CFrame.lookAt(ZC[z] + Vector3.new(0, 6, -20), ZC[z] + Vector3.new(0, 6, -30)), { Zone = z }, "Board_" .. z)
end
hook("BoxSpot", Vector3.new(4, 1, 2), CFrame.new(20, 0.5, 150), { Start = true })
hook("VaultCellSpot", Vector3.new(4, 1, 4), CFrame.new(-170, 0.5, 20))
hook("PerkSpot", Vector3.new(3, 7, 3), CFrame.new(-120, 3.5, 30))
hook("LiftPlatform", Vector3.new(20, 1, 20), CFrame.new(150, 0.5, -150))
hook("LiftDoor", Vector3.new(12, 12, 2), CFrame.new(150, 6, -138), { Target = "LiftDoorGeo", Opens = 9 })
hook("LiftTop", Vector3.new(4, 1, 4), CFrame.lookAt(Vector3.new(150, 60, -150), Vector3.new(160, 60, -150)))
hook("TankBig", Vector3.new(20, 34, 20), CFrame.lookAt(Vector3.new(150, 17, 190), Vector3.new(150, 17, 150)))
hook("Tank", Vector3.new(8, 14, 8), CFrame.new(120, 7, 170), { Row = 1, Zone = 3 }, "Tank_1")
hook("Tank", Vector3.new(8, 14, 8), CFrame.new(180, 7, 170), { Row = 1, Zone = 3 }, "Tank_2")
local sl = Instance.new("SpawnLocation")
sl.Name, sl.Anchored, sl.Size, sl.Position, sl.Transparency, sl.CanCollide = "SafeSpawn", true, Vector3.new(6, 1, 6), Vector3.new(0, 0.5, -20), 1, false
sl.Parent = L
map.Parent = workspace
return "stub rig: " .. #H:GetChildren() .. " hooks"
