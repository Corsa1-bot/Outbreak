-- Map 2 (Blackwell) side pickups, the PDF's page 5 (Config/Asylum, lore Config/PatientFiles). Blackwell only.
--   Patient Files: a manila folder on every FileSpot_<n> anchor (Build/BlackwellHooks; moved ones: BlackwellPickups
--     FILE_MOVES), there every match for everyone. E = READ FILE: the note opens (client UI/PatientFile via the Items
--     remote) and the find is saved per player (PlayerData flag "File:<n>"; player attr FilesFound = "1,4,7" for the
--     HUD). All of them = flag "Files:All" + the badge (Config/Asylum.Files.BadgeId, 0 = none made yet).
--   Adrenaline Syringe: lies on carts / desks / sinks (Config/Asylum.Syringe.Props, found by name, so hand-moved props
--     keep theirs), a different few each match, topped up every Refill rounds; a dead Nurse may drop one. Carried in
--     player attr Syringes; Items "use" (client key G) = AdrenalineUntil (faster: client Combat/Movement, harder hits:
--     Zombie/Damage).
--   Defibrillator: one lies out from round Defib.FromRound (or by Chance from EarlyRound); player attr Defib = carried,
--     Services/Survivors spends it on a self-revive when you go down.
-- Studio hooks: workspace attr DevItem = "syringe" | "defib" (the first player gets one) | "file:<n>" (picks file n up,
--   the real path) | "files" (every file: the badge path) | "spawn" (items laid out again) | "drop" (a nurse syringe
--   at the first player's feet).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BadgeService = game:GetService("BadgeService")

local Cfg = require(ReplicatedStorage.Shared.Config.Asylum)
local Files = require(ReplicatedStorage.Shared.Config.PatientFiles)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Survivors = require(script.Parent.Survivors)
local PlayerData = require(script.Parent.PlayerData)
local DevPrompt = require(script.Parent.DevPrompt)
local Kinds = require(script.Parent.Parent.Zombie.Kinds)
local Spots = require(script.Parent.Parent.Build.BlackwellPickups)

local rng = Random.new()

local Pickups = {}
local on = false
local level: Instance
local folder: Folder -- Level1.Pickups: the live items
local live = {} -- [model] = "Syringe" | "Defib" | "File"
local remote: RemoteEvent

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

-- the surface under a point (props and floors), or the point
local function surfaceAt(pos: Vector3): Vector3
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { level.Structure }
	rp.RespectCanCollide = false
	local hit = workspace:Raycast(pos + Vector3.new(0, 2, 0), Vector3.new(0, -12, 0), rp)
	return hit and hit.Position or pos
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
		local id = Cfg.Files.BadgeId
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

-- a manila folder with a sheet half out and a clip, lying at a slight angle, a faint warm light so it can be found
local function makeFile(n: number, at: Vector3): Model
	local m = Instance.new("Model")
	m.Name = "PatientFile_" .. n
	m:SetAttribute("File", n)
	local top = surfaceAt(at)
	local cf = CFrame.new(top + Vector3.new(0, 0.04, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	local body = part("Folder", m, Vector3.new(0.95, 0.05, 1.25), cf, TAN, Enum.Material.Fabric)
	part("Sheet", m, Vector3.new(0.85, 0.02, 1.15), cf * CFrame.new(0.06, 0.035, -0.12) * CFrame.Angles(0, math.rad(6), 0), PAPER)
	part("Tab", m, Vector3.new(0.32, 0.05, 0.12), cf * CFrame.new(-0.25, 0, -0.68), TAN, Enum.Material.Fabric)
	part("Clip", m, Vector3.new(0.08, 0.06, 0.3), cf * CFrame.new(0.2, 0.06, 0.5), Color3.fromRGB(150, 152, 150))
	glow(body, Color3.fromRGB(255, 214, 160), 6, 0.55)
	m.PrimaryPart = body
	prompt(m, body, "READ FILE", "Patient File", "File", readFile)
	m.Parent = folder
	live[m] = "File"
	return m
end

local function placeFiles()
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
local function propTops(patterns: { string }): { Vector3 }
	local out = {}
	for _, m in level.Structure:GetDescendants() do
		if m:IsA("Model") then
			for _, pat in patterns do
				if m.Name:match(pat) then
					local cf, size = m:GetBoundingBox()
					local rp = RaycastParams.new()
					rp.FilterType = Enum.RaycastFilterType.Include
					rp.FilterDescendantsInstances = { m }
					local at = cf.Position + cf.RightVector * rng:NextNumber(-0.25, 0.25) * size.X + cf.LookVector * rng:NextNumber(-0.25, 0.25) * size.Z
					local hit = workspace:Raycast(at + Vector3.new(0, size.Y, 0), Vector3.new(0, -size.Y * 2, 0), rp)
					-- a flat-ish top, not the side of a cabinet
					if hit and hit.Normal.Y > 0.8 then
						table.insert(out, hit.Position)
					end
					break
				end
			end
		end
	end
	return out
end

local function count(kind: string): number
	local n = 0
	for m, k in live do
		if k == kind and m.Parent then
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
local function makeSyringe(at: Vector3, life: number?): Model
	local m = Instance.new("Model")
	m.Name = "AdrenalineSyringe"
	local cf = CFrame.new(at + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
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
local function makeDefib(at: Vector3): Model
	local m = Instance.new("Model")
	m.Name = "Defibrillator"
	local cf = CFrame.new(at + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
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

-- free prop tops, away from the items already out
local function freeSpots(patterns): { Vector3 }
	local spots = propTops(patterns)
	local out = {}
	for _, p in spots do
		local clear = true
		for m in live do
			if m.Parent and (m:GetPivot().Position - p).Magnitude < 3 then
				clear = false
			end
		end
		if clear then
			table.insert(out, p)
		end
	end
	return out
end

local function topUpSyringes()
	local spots = freeSpots(Cfg.Syringe.Props)
	while count("Syringe") < Cfg.Syringe.OnMap and #spots > 0 do
		makeSyringe(table.remove(spots, rng:NextInteger(1, #spots)))
	end
end

local function placeDefib(why: string)
	if count("Defib") > 0 then
		return
	end
	local spots = freeSpots(Cfg.Defib.Props)
	if #spots > 0 then
		local at = spots[rng:NextInteger(1, #spots)]
		makeDefib(at)
		print(("[Pickups] defibrillator out (%s) at %s"):format(why, tostring(at)))
	end
end

-- a dead nurse's syringe, on the floor where she fell (gone after 40 s)
function Pickups.dropSyringe(pos: Vector3)
	if on and folder then
		makeSyringe(surfaceAt(pos), 40)
	end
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

-- New match (Match.runGame): files out, fresh syringe spots, no defib, nobody carrying anything.
function Pickups.reset()
	if not on then
		return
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
	on = level:GetAttribute("Map") == "Blackwell"
	remote.OnServerEvent:Connect(function(player, what, arg)
		if on and what == "use" and arg == "Syringe" then
			useSyringe(player)
		end
	end)
	if not on then
		return -- Last Stop: none of this
	end
	folder = level:FindFirstChild("Pickups") or Instance.new("Folder")
	folder.Name = "Pickups"
	folder.Parent = level
	-- a Nurse may leave her syringe (Zombie/Kinds)
	table.insert(Kinds.died, function(zombie, pos)
		if zombie.Name == "Nurse" and pos and not zombie:GetAttribute("Summoned") and rng:NextNumber() < Cfg.Nurse.SyringeDrop then
			Pickups.dropSyringe(pos)
		end
	end)
	-- each player's found files, once their save has loaded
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
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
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
