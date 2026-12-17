-- Map 2 (Blackwell Asylum) progression gates, the PDF's "Warden's Key" page (Config/Progress; user 2026-12-11).
-- Fuses on every map with FuseSpot_<n> anchors (Blackwell, Last Stop); the seal + power doors on Blackwell only.
--   Fuses: each match picks Config.Fuses of the FuseSpot_<n> anchors (kind "fuse", attrs { Zone }), one per zone where
--     it can, and lays a ceramic fuse on the floor there (prompt Kind "Fuse", "PICK UP FUSE"). A pickup bumps workspace
--     attr FusesFound (FuseBy = who; client World/Progress toasts it). The power prompt carries FusesNeed and shows
--     "NEEDS FUSES n/3" / "GENERATOR OFF" until they are all in (Unlocks.gate refuses meanwhile), then "TURN ON POWER" =
--     the usual power flow at the shared power box (Build/PowerBox, Last Stop's box on the generator hall wall).
--   Power doors: a door anchor with attrs Kind = "power" (the Warden's office) gets NeedsPower on its Buy_<name>
--     buyable: "NEEDS POWER" until workspace Power, then it opens like any door (free, or at its Cost).
--   Sub-Level B: zone Config.SealZone is locked (never bought, /open skips it). The SubLevelSeal anchor (kind "seal",
--     pos = bottom centre like a door, size = the opening) becomes a steel hatch that blocks players, zombies and paths.
--     The last boss of a tier >= Config.SealTier fight dying (round 15), or a round past it, grinds it open (workspace
--     SealOpenAt + SealPos: client sound + radio line), then the zone opens. A new match reseals it.
--     The hatch's hand-wheel (map prop SubBWheel) carries a prompt that says what opens it (user 2026-12-13: "at the
--     wheel it should say what it needs"): "SEALED" / "THE PATIENT HOLDS THE SEAL: ROUND 15", Kind "Seal" (client
--     World/Progress: a locked rattle + toast on E); off once the seal opens.
-- Anchors come from Build/BlackwellHooks (the same table BuildBlackwell reads) and, in Studio only, from Parts in
-- workspace.DevAnchors with the same names (pos = the part's bottom centre, yaw = its Y turn, size = its Size, attrs =
-- its attributes); a DevAnchors part overrides a hook of its name.
-- Studio hooks: workspace attr DevFuse = "spawn" (new picks, counter 0) | "collect" (the first player picks up the
-- next fuse, the real path) | "reset" (fuses gone, counter 0, power off); DevSeal = "open" | "reset".
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.Progress)
local BossConfig = require(ReplicatedStorage.Shared.Config.Boss)
local Unlocks = require(script.Parent.Unlocks)
local Zombies = require(script.Parent.Zombies)
local Survivors = require(script.Parent.Survivors)
local Daily = require(script.Parent.Daily)
local DevPrompt = require(script.Parent.DevPrompt)
local FuseModel = require(ReplicatedStorage.Shared.Modules.FuseModel)

local rng = Random.new()

local Progress = {}
local level: Model
local on = false -- this map has fuses (Blackwell, and Last Stop since 2026-12-14)
local blackwell = false -- the seal + power doors are Blackwell only
local folder: Folder -- Level1.Fuses: the live pickups
local fuses = {} -- [model] = true while it lies there
local need = 0 -- fuses this match asks for (0 = no fuse anchors: the generator works as before)
local seal: Model?
local sealHome: CFrame?
local sealSize = Vector3.zero
local flat = true -- a hatch lying over the stair (slides aside) vs an upright slab in a doorway (sinks)
local sealOpen = false
local sealGen = 0
local wheelPrompt: ProximityPrompt?

local FUSE_BODY = Color3.fromRGB(232, 226, 210) -- glazed ceramic
local FUSE_BAND = Color3.fromRGB(46, 42, 38)
local BRASS = Color3.fromRGB(140, 98, 44) -- (196,150,72) read toy yellow under the grading
local GLOW = Color3.fromRGB(255, 196, 130) -- amber, the Map 2 accent (never a neon shape)

-- the anchors this code reads, by name
local function anchors(): { [string]: any }
	local byName = {}
	local mod = script.Parent.Parent:FindFirstChild("Build") and script.Parent.Parent.Build:FindFirstChild(if blackwell then "BlackwellHooks" else "LastStopHooks")
	local ok, data = pcall(function()
		return mod and require(mod)
	end)
	if ok and type(data) == "table" then
		for _, h in data do
			if h.kind == "fuse" or h.kind == "seal" or (h.kind == "door" and h.attrs and h.attrs.Kind == "power") then
				byName[h.name] = h
			end
		end
	end
	local dev = RunService:IsStudio() and workspace:FindFirstChild("DevAnchors")
	for _, p in dev and dev:GetChildren() or {} do
		if p:IsA("BasePart") then
			local kind = p:GetAttribute("Kind") == "power" and "door" or (p.Name:match("^FuseSpot") and "fuse")
				or (p.Name == "SubLevelSeal" and "seal")
			if kind then
				byName[p.Name] = {
					name = p.Name, kind = kind, pos = p.Position - Vector3.yAxis * p.Size.Y / 2, yaw = p.Orientation.Y,
					size = p.Size, attrs = p:GetAttributes(),
				}
			end
		end
	end
	return byName
end

local function frameOf(h): CFrame
	return CFrame.new(h.pos) * CFrame.Angles(0, math.rad(h.yaw or 0), 0)
end

local function part(name: string, parent: Instance, size: Vector3, cf: CFrame, props): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CanTouch = false
	for k, v in props or {} do
		p[k] = v
	end
	p.Parent = parent
	return p
end

local function powerPrompt(): ProximityPrompt?
	for _, b in level.Buyables:GetChildren() do
		local prompt = b:FindFirstChildOfClass("ProximityPrompt")
		if prompt and prompt:GetAttribute("Kind") == "Power" then
			return prompt
		end
	end
	return nil
end

-- the power box's prompt (Build/PowerBox, Last Stop's box): locked while the generator lacks fuses - "NEEDS FUSES n/3"
-- over "GENERATOR OFF" (the info line is the prompt's ObjectText; set before the Label, whose change redraws it) -
-- then Last Stop's plain "TURN ON POWER"
local function refreshGenerator()
	local prompt = powerPrompt()
	if not prompt then
		return
	end
	local found = workspace:GetAttribute("FusesFound") or 0
	prompt:SetAttribute("FusesNeed", if need > 0 then need else nil)
	workspace:SetAttribute("FusesNeed", if need > 0 then need else nil) -- (client toast: n/need)
	local locked = found < need
	prompt.ObjectText = if locked then "GENERATOR OFF" else ""
	prompt:SetAttribute("Label", if locked then ("NEEDS FUSES %d/%d"):format(found, need) else "TURN ON POWER")
end

-- the floor (or shelf) under an anchor point
local function surfaceAt(pos: Vector3): Vector3
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { level.Structure }
	rp.RespectCanCollide = true
	local hit = workspace:Raycast(pos + Vector3.new(0, 2, 0), Vector3.new(0, -6, 0), rp)
	return hit and hit.Position or pos
end

local pickup -- (defined below; the prompt handlers call it)

-- a knife-blade cartridge fuse lying on its side (Claude Design kit, Modules/FuseModel) + a faint amber glow
local function makeFuse(h): Model
	local at = surfaceAt(h.pos)
	local cf = CFrame.new(at) * CFrame.Angles(0, math.rad((h.yaw or 0) + rng:NextNumber(-35, 35)), 0)
	local m = Instance.new("Model")
	m.Name = h.name
	-- the Claude Design fuse (Modules/FuseModel <- Config/FuseKit): origin on the floor, returns the ceramic "Body"
	local body = FuseModel.build(m, cf)
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Shadows = GLOW, 0.8, 7, false
	light.Parent = body
	m.PrimaryPart = body
	local pr = Instance.new("ProximityPrompt")
	pr.Style = Enum.ProximityPromptStyle.Custom
	pr.ActionText = "PICK UP FUSE"
	pr.ObjectText = "Fuse"
	pr.HoldDuration = 0
	pr.MaxActivationDistance = 7
	pr.RequiresLineOfSight = false
	pr.KeyboardKeyCode = Enum.KeyCode.E
	pr:SetAttribute("Kind", "Fuse")
	pr:SetAttribute("Label", "PICK UP FUSE")
	pr.Parent = body
	pr.Triggered:Connect(function(player)
		pickup(player, m)
	end)
	DevPrompt.register(pr, function(player)
		pickup(player, m)
	end)
	m.Parent = folder
	return m
end

function pickup(player: Player, m: Model)
	if not fuses[m] or not Survivors.standing(player) or workspace:GetAttribute("GameState") ~= "Playing" then
		return
	end
	fuses[m] = nil
	m:Destroy()
	local n = (workspace:GetAttribute("FusesFound") or 0) + 1
	workspace:SetAttribute("FuseBy", player.DisplayName) -- before the count: the client toast reads it on the change
	workspace:SetAttribute("FusesFound", n)
	Daily.add(player, "Fuse", 1)
	refreshGenerator()
	print(("[Progress] fuse %s picked up by %s: %d/%d"):format(m.Name, player.Name, n, need))
end

local function clearFuses()
	for m in fuses do
		m:Destroy()
	end
	table.clear(fuses)
	folder:ClearAllChildren()
end

-- Config.Fuses spots, a different zone each where the anchors allow, then any others to make up the number
local function spawnFuses(list: { any })
	clearFuses()
	local byZone, zones = {}, {}
	for _, h in list do
		local z = h.attrs and h.attrs.Zone or 0
		if not byZone[z] then
			byZone[z] = {}
			table.insert(zones, z)
		end
		table.insert(byZone[z], h)
	end
	for i = #zones, 2, -1 do
		local j = rng:NextInteger(1, i)
		zones[i], zones[j] = zones[j], zones[i]
	end
	local picks, taken = {}, {}
	for _, z in zones do
		if #picks >= Config.Fuses then
			break
		end
		local h = byZone[z][rng:NextInteger(1, #byZone[z])]
		table.insert(picks, h)
		taken[h] = true
	end
	local rest = {}
	for _, h in list do
		if not taken[h] then
			table.insert(rest, h)
		end
	end
	while #picks < Config.Fuses and #rest > 0 do
		table.insert(picks, table.remove(rest, rng:NextInteger(1, #rest)))
	end
	local names = {}
	for _, h in picks do
		fuses[makeFuse(h)] = true
		table.insert(names, ("%s(Z%s)"):format(h.name, tostring(h.attrs and h.attrs.Zone or "?")))
	end
	need = #picks
	workspace:SetAttribute("FusesFound", 0)
	workspace:SetAttribute("FuseBy", nil)
	workspace:SetAttribute("FuseSpots", table.concat(names, ","))
	refreshGenerator()
	if need > 0 then
		print(("[Progress] %d fuses from %d spots: %s"):format(need, #list, table.concat(names, ", ")))
	end
end

-- the steel hatch over the Sub-Level B stair: one colliding slab the size of the opening + two non-colliding braces
local function buildSeal(h)
	if seal then
		seal:Destroy()
		seal = nil
	end
	if not h then
		return
	end
	local cf = frameOf(h)
	sealSize = h.size
	flat = sealSize.Y <= math.min(sealSize.X, sealSize.Z)
	local m = Instance.new("Model")
	m.Name = "SubLevelSeal"
	local centre = cf * CFrame.new(0, sealSize.Y / 2, 0)
	-- cool steel (84,86,82 read olive under the warm morgue lamps, review 2026-12-12)
	local slab = part("Slab", m, sealSize, centre, {
		Material = Enum.Material.DiamondPlate, Color = Color3.fromRGB(96, 101, 108), CanCollide = true, CanQuery = true,
	})
	local brace = { Material = Enum.Material.Metal, Color = Color3.fromRGB(104, 78, 56), CanCollide = false, CanQuery = false }
	local seam = { Material = Enum.Material.Metal, Color = Color3.fromRGB(58, 61, 66), CanCollide = false, CanQuery = false }
	if flat then -- welded plate sections across the long run (strips stand on the top face, no shared face)
		local n = math.max(1, math.floor(sealSize.Z / 6))
		for k = 1, n - 1 do
			local z = -sealSize.Z / 2 + k * sealSize.Z / n
			part("Seam", m, Vector3.new(sealSize.X * 0.97, 0.08, 0.14), centre * CFrame.new(0, sealSize.Y / 2 + 0.04, z), seam)
		end
	end
	for _, s in { -1, 1 } do
		if flat then
			part("Brace", m, Vector3.new(sealSize.X * 0.94, 0.25, 0.6), centre * CFrame.new(0, sealSize.Y / 2 + 0.12, s * sealSize.Z * 0.28), brace)
		else
			for _, face in { -1, 1 } do
				part("Brace", m, Vector3.new(sealSize.X * 0.94, 0.6, 0.25), centre * CFrame.new(0, s * sealSize.Y * 0.28, face * (sealSize.Z / 2 + 0.12)), brace)
			end
		end
	end
	if flat then -- a U pull handle at the edge it slides from (a cylinder ring read as an egg, review 2026-12-12)
		local grip = { Material = Enum.Material.Metal, Color = Color3.fromRGB(70, 72, 76), CanCollide = false, CanQuery = false }
		local base = centre * CFrame.new(-sealSize.X * 0.4, sealSize.Y / 2, 0)
		for _, s in { -1, 1 } do
			part("HandlePost", m, Vector3.new(0.22, 0.55, 0.22), base * CFrame.new(0, 0.275, s * 0.75), grip)
			part("HandleFoot", m, Vector3.new(0.5, 0.06, 0.5), base * CFrame.new(0, 0.03, s * 0.75), grip)
		end
		local bar = part("Handle", m, Vector3.new(1.72, 0.2, 0.2), base * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, math.rad(90), 0), grip)
		bar.Shape = Enum.PartType.Cylinder
	end
	m.PrimaryPart = slab
	m.Parent = level.Structure
	seal = m
	sealHome = m:GetPivot()
end

-- the hand-wheel on the hatch housing (map prop SubBWheel): a prompt that says what opens the seal, never silent
local function setupWheel()
	local wheel = level.Structure:FindFirstChild("SubBWheel", true)
	local host: BasePart? = nil
	for _, p in wheel and wheel:GetDescendants() or {} do
		if p:IsA("BasePart") and p.Transparency < 1 and (not host or p.Size.Magnitude > host.Size.Magnitude) then
			host = p
		end
	end
	if not host then
		warn("[Progress] no SubBWheel in the map: the seal has no prompt")
		return
	end
	local pr = Instance.new("ProximityPrompt")
	pr.Name = "SealPrompt"
	pr.Style = Enum.ProximityPromptStyle.Custom
	pr.HoldDuration = 0
	pr.MaxActivationDistance = 9
	pr.RequiresLineOfSight = false
	pr.KeyboardKeyCode = Enum.KeyCode.E
	pr.ActionText = "SEALED"
	pr.ObjectText = ("THE PATIENT HOLDS THE SEAL: ROUND %d"):format(Config.SealTier * BossConfig.Every)
	pr:SetAttribute("Kind", "Seal")
	pr:SetAttribute("Label", "SEALED")
	pr.Parent = host
	wheelPrompt = pr
end

-- the "SUB-LEVEL B / SEALED" stencil beside the hatch (BuildBlackwell graffiti sheet): shown while shut, gone once open
local function sealStencil(show: boolean)
	local sheet = level:FindFirstChild("Graffiti_subbSealed", true)
	if sheet then
		for _, g in sheet:GetDescendants() do
			if g:IsA("SurfaceGui") then
				g.Enabled = show
			end
		end
	end
end

local function setZoneOpen(n: number, open: boolean)
	for _, m in level.Structure:GetChildren() do
		if m:GetAttribute("Zone") == n then
			m:SetAttribute("Open", open)
		end
	end
end

local function openSeal(why: string)
	if not on or sealOpen then
		return
	end
	sealOpen = true
	sealGen += 1
	local my = sealGen
	local function finish()
		Unlocks.lockZone(Config.SealZone, false)
		Unlocks.openZone(Config.SealZone)
		workspace:SetAttribute("SealOpen", true)
		sealStencil(false)
		print(("[Progress] Sub-Level B open (zone %d open = %s)"):format(Config.SealZone, tostring(Unlocks.isOpen(Config.SealZone))))
	end
	print("[Progress] Sub-Level B seal opening: " .. why)
	if wheelPrompt then
		wheelPrompt.Enabled = false
	end
	if not seal or not sealHome then
		workspace:SetAttribute("SealOpenAt", workspace:GetServerTimeNow())
		finish()
		return
	end
	workspace:SetAttribute("SealPos", seal:GetPivot().Position)
	workspace:SetAttribute("SealFrame", sealHome) -- the shut slab, for client World/SealFX
	workspace:SetAttribute("SealSize", sealSize)
	workspace:SetAttribute("SealOpenAt", workspace:GetServerTimeNow())
	local home = sealHome
	task.spawn(function()
		local t0 = os.clock()
		while sealGen == my and os.clock() - t0 < Config.SealJudder do -- shudders in its frame
			local k = os.clock() - t0 < Config.SealUnseat and 0.25 or 1.3 -- a tremble, then loose in its frame
			seal:PivotTo(home * CFrame.new(rng:NextNumber(-0.05, 0.05) * k, rng:NextNumber(0, 0.06) * k, rng:NextNumber(-0.05, 0.05) * k))
			task.wait(0.05)
		end
		if sealGen ~= my then
			return
		end
		-- nothing collides once it moves: whoever stands on it drops onto the stair instead of being flung
		for _, p in seal:GetDescendants() do
			if p:IsA("BasePart") then
				p.CanCollide, p.CanQuery = false, false
			end
		end
		local goal = if flat then home * CFrame.new(sealSize.X + 0.4, 0.15, 0) else home * CFrame.new(0, -(sealSize.Y + 0.3), 0)
		t0 = os.clock()
		while sealGen == my do
			local a = math.min(1, (os.clock() - t0) / Config.SealMove)
			local e = a * a * (3 - 2 * a)
			local shake = (1 - a) * 0.035
			seal:PivotTo(home:Lerp(goal, e) * CFrame.new(rng:NextNumber(-shake, shake), 0, rng:NextNumber(-shake, shake)))
			if a >= 1 then
				break
			end
			task.wait()
		end
		if sealGen == my then
			finish()
		end
	end)
end

-- a new match (or DevSeal "reset"): the hatch back, solid, the zone locked and closed
local function resetSeal(list: { [string]: any })
	sealGen += 1
	sealOpen = false
	buildSeal(list.SubLevelSeal)
	Unlocks.lockZone(Config.SealZone, true)
	setZoneOpen(Config.SealZone, false)
	workspace:SetAttribute("SealOpen", false)
	sealStencil(true)
	if wheelPrompt then
		wheelPrompt.Enabled = true
	end
	workspace:SetAttribute("SealOpenAt", nil)
	workspace:SetAttribute("SealPos", nil)
	workspace:SetAttribute("SealFrame", nil)
	workspace:SetAttribute("SealSize", nil)
end

local function markPowerDoors(list: { [string]: any })
	for _, h in list do
		if h.kind == "door" then
			local b = level.Buyables:FindFirstChild("Buy_" .. h.name)
			if b then
				b:SetAttribute("NeedsPower", true)
			else
				warn("[Progress] power door anchor without a buyable: Buy_" .. h.name)
			end
		end
	end
	Unlocks.refreshPower()
end

local function fuseList(list: { [string]: any }): { any }
	local out = {}
	for _, h in list do
		if h.kind == "fuse" then
			table.insert(out, h)
		end
	end
	table.sort(out, function(a, b)
		return a.name < b.name
	end)
	return out
end

-- New match (Match.runGame, after Unlocks.reset): fresh fuse picks, counter 0, the seal shut.
function Progress.reset()
	if not on then
		return
	end
	local list = anchors()
	spawnFuses(fuseList(list))
	if blackwell then
		markPowerDoors(list)
		resetSeal(list)
	end
end

-- Services/WardenKey: the Patient (round 15 boss) fell, from ServerStorage.Signals.BossDefeated (idempotent)
function Progress.openSeal(why: string)
	if workspace:GetAttribute("GameState") == "Playing" then
		openSeal(why)
	end
end

local function firstPlayer(): Player?
	for _, p in Survivors.list() do
		return p
	end
	return Players:GetPlayers()[1]
end

local function dev(attr: string, fn)
	workspace:GetAttributeChangedSignal(attr):Connect(function()
		local cmd = workspace:GetAttribute(attr)
		if type(cmd) == "string" and cmd ~= "" then
			workspace:SetAttribute(attr, nil)
			fn(cmd)
		end
	end)
end

local function devFuse()
	dev("DevFuse", function(cmd)
		local list = anchors()
		if cmd == "spawn" then
			markPowerDoors(list)
			spawnFuses(fuseList(list))
		elseif cmd == "collect" then
			local p = firstPlayer()
			local m = next(fuses)
			if p and m then
				pickup(p, m)
			else
				warn("[Progress] DevFuse collect: no player or no fuse left")
			end
		elseif cmd == "reset" then
			clearFuses()
			workspace:SetAttribute("FusesFound", 0)
			Unlocks.resetPower()
			refreshGenerator()
			print("[Progress] fuses reset, power off")
		end
	end)
end

function Progress.start()
	level = workspace.Map.Level1
	blackwell = level:GetAttribute("Map") == "Blackwell"
	-- (user 2026-12-14: Last Stop gets the fuses too, 0/3 before the power: spawn room, diner, laundromat)
	on = true
	folder = level:FindFirstChild("Fuses") or Instance.new("Folder")
	folder.Name = "Fuses"
	folder.Parent = level
	if RunService:IsStudio() then
		devFuse() -- (every map with fuses: Last Stop's 3 too)
	end
	if not blackwell then
		Progress.reset()
		return -- Last Stop: fuses only (no seal, no power doors, no dev seal hooks needed)
	end
	setupWheel()
	Zombies.onBossDown(function(tier, last)
		if last and tier >= Config.SealTier and workspace:GetAttribute("GameState") == "Playing" then
			openSeal(("boss tier %d down"):format(tier))
		end
	end)
	-- a round past the seal's boss with it still shut (admin /round 20): open it, the arena is down there
	workspace:GetAttributeChangedSignal("Round"):Connect(function()
		local round = workspace:GetAttribute("Round") or 0
		if round > Config.SealTier * BossConfig.Every and workspace:GetAttribute("GameState") == "Playing" then
			openSeal("round " .. round)
		end
	end)
	Progress.reset()
	if RunService:IsStudio() then
		dev("DevSeal", function(cmd)
			if cmd == "open" then
				openSeal("DevSeal")
			elseif cmd == "reset" then
				resetSeal(anchors())
				print("[Progress] seal reset")
			end
		end)
	end
end

return Progress
