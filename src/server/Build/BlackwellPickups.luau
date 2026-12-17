-- Map 2 (Blackwell) map pieces for the PDF's new zombie types + items (Config/Asylum): the ceiling vents the Vent
-- Crawlers drop out of, and where the Patient Files lie. Data + an idempotent builder.
--   Edit (alone, never the full BuildBlackwell.build: that wipes hand edits):
--     require(game.ServerScriptService.Server.Build.BlackwellPickups:Clone()).apply()
--   BuildBlackwell.build() also calls apply() after UserEdits.
--   Runtime (Zombie/Kinds) calls ensure(): it builds any vent the place is missing, so it works before a bake.
-- Each vent = Level1.Vents.Vent_<n>: a dark "Hole" plate flush under the ceiling + a louvred "Grate" model under it
-- (SmoothPlastic grey, never Metal: night metal reads black). Spots were picked on ceilings probed in Edit
-- (2026-12-13, visible ceiling heights in the comments); the floor under each is checked again at runtime.
local M = {}

-- { name, centre of the ceiling face (x, ceiling y, z), zone }
M.VENTS = {
	{ "Vent_1", Vector3.new(-49, 14.06, -14), 1 }, -- porter's workshop (Roof_8 underside 14.06)
	{ "Vent_2", Vector3.new(-22, 13.6, -8), 1 }, -- stair hall, west (HallSlabs 13.6)
	{ "Vent_3", Vector3.new(22, 13.6, -8), 1 }, -- stair hall, east
	{ "Vent_4", Vector3.new(-60, 14.06, 16), 4 }, -- seclusion ward
	{ "Vent_5", Vector3.new(-88, 14.06, 16), 4 }, -- seclusion ward, far end
	{ "Vent_6", Vector3.new(-49, 14.06, 86), 5 }, -- scrub room
	{ "Vent_7", Vector3.new(-15, 0, 70), 8 }, -- morgue (the theatre gallery's underside)
	{ "Vent_8", Vector3.new(15, 0, 80), 8 }, -- morgue
}

-- Patient File anchors that moved with a user hand edit (BlackwellUserEdits): FileSpot_2 sat on the upright piano
-- the user moved from x 79 to 88.4
M.FILE_MOVES = {
	FileSpot_2 = Vector3.new(88.4, 5.4, 31.7),
	FileSpot_7 = Vector3.new(14, -45.83, 112), -- on Sub-Level B's new floor (bays, plate, dirt), not under it
}

local SIZE = 3.2
local GREY = Color3.fromRGB(92, 94, 96)
local DARK = Color3.fromRGB(10, 10, 11)

local function part(name: string, parent: Instance, size: Vector3, cf: CFrame, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Material = Enum.Material.SmoothPlastic
	p.Color = color
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.CastShadow = false
	p.Parent = parent
	return p
end

-- one vent: the dark hole plate + the grate (frame, 6 angled louvres, 4 screws), hanging just under the ceiling
local function buildVent(v): Model
	local m = Instance.new("Model")
	m.Name = v[1]
	m:SetAttribute("Zone", v[3])
	local top = CFrame.new(v[2])
	part("Hole", m, Vector3.new(SIZE - 0.2, 0.05, SIZE - 0.2), top * CFrame.new(0, -0.03, 0), DARK)
	local g = Instance.new("Model")
	g.Name = "Grate"
	local c = top * CFrame.new(0, -0.14, 0)
	local frame = part("Frame", g, Vector3.new(SIZE, 0.16, 0.3), c * CFrame.new(0, 0, -SIZE / 2 + 0.15), GREY)
	part("Frame", g, Vector3.new(SIZE, 0.16, 0.3), c * CFrame.new(0, 0, SIZE / 2 - 0.15), GREY)
	part("Frame", g, Vector3.new(0.3, 0.16, SIZE - 0.6), c * CFrame.new(-SIZE / 2 + 0.15, 0, 0), GREY)
	part("Frame", g, Vector3.new(0.3, 0.16, SIZE - 0.6), c * CFrame.new(SIZE / 2 - 0.15, 0, 0), GREY)
	for k = 1, 6 do
		local z = -SIZE / 2 + 0.3 + (k - 0.5) * (SIZE - 0.6) / 6
		part("Louvre", g, Vector3.new(SIZE - 0.6, 0.06, 0.34), c * CFrame.new(0, -0.01, z) * CFrame.Angles(math.rad(35), 0, 0), GREY:Lerp(DARK, 0.25))
	end
	for _, s in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do
		local screw = part("Screw", g, Vector3.new(0.05, 0.14, 0.14), c * CFrame.new(s[1] * (SIZE / 2 - 0.15), -0.09, s[2] * (SIZE / 2 - 0.15)) * CFrame.Angles(0, 0, math.rad(90)), GREY:Lerp(DARK, 0.5))
		screw.Shape = Enum.PartType.Cylinder
	end
	g.PrimaryPart = frame
	g.Parent = m
	m.PrimaryPart = frame
	return m
end

local function folderOf(level: Instance): Folder
	local f = level:FindFirstChild("Vents")
	if not f then
		f = Instance.new("Folder")
		f.Name = "Vents"
		f.Parent = level
	end
	return f
end

-- builds the vents that are missing (rebuild = true: every vent fresh). Returns the Vents folder.
function M.ensure(level: Instance?, rebuild: boolean?): Folder?
	level = level or (workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Level1"))
	if not level or level:GetAttribute("Map") ~= "Blackwell" then
		return nil
	end
	local f = folderOf(level)
	for _, v in M.VENTS do
		local old = f:FindFirstChild(v[1])
		if old and rebuild then
			old:Destroy()
			old = nil
		end
		if not old then
			buildVent(v).Parent = f
		end
	end
	return f
end

-- Edit: (re)build every vent in the open place, one undo step
function M.apply(level: Instance?)
	local History = game:GetService("ChangeHistoryService")
	local rec = not game:GetService("RunService"):IsRunning() and History:TryBeginRecording("BlackwellPickups") or nil
	local ok, err = pcall(M.ensure, level, true)
	if rec then
		History:FinishRecording(rec, ok and Enum.FinishRecordingOperation.Commit or Enum.FinishRecordingOperation.Cancel)
	end
	assert(ok, err)
	return ("Blackwell vents: %d"):format(#M.VENTS)
end

return M
