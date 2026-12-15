-- Map 1 (Last Stop) ending, slice 2: the car-park radio tower (user 2026-12-14; Config/RadioTower; client
-- World/RadioTower + UI/KeyTracker; models Shared/Modules/TowerParts; the Map 2 pattern of Services/WardenKey, with the
-- pickup look + placement shared through Services/BossLoot). Only on Last Stop (Level1 has no Map attr, or "LastStop").
--   Parts: POWER COIL (round 5 boss), BATTERY PACK (10), TRANSMITTER VALVE (15), FREQUENCY CARD (20), one per fuse-box
--     socket left to right (round, square, hex, tall card slot). ServerStorage.Signals.BossDefeated(kind, cf, round)
--     drops a named boss's part on its own boss round (Config Bosses), else the LAST boss of a tier's fight drops that
--     tier's part (Zombies.onBossDown). Once a match. A glowing pickup "PICK UP <PART>"; picked up = the team has it
--     (never carried or re-dropped), the HUD checklist ticks it ("TOWER PARTS n/4").
--   Installing: the fuse box prompt (on the tower's RepairPanel) installs the next part the team holds, in socket order:
--     "NEEDS POWER" until workspace Power (Last Stop's 3 fuses + the lever, Services/Progress), then "INSTALL <PART>" or
--     "NEEDS TOWER PARTS n/4" (n = installed). A Highlight sits on the box while a held part can go in. Installing seats
--     a small copy of the part on Socket<n> and lights SocketLamp<n>.
--   The 4th install: Stage = "live" + LiveAt (server time), news "Live" (the client's activation sequence, ~6 s:
--     World/RadioTower), radio LsLive; the global choice (Services/EndChoice) is QUEUED: it opens at the round break
--     (Match -> EndChoice.atBreak, never mid-round), no sooner than Config.ChoiceDelay s after going live. Meanwhile
--     state ChoiceWait = true (the HUD checklist: TOWER LIVE: HOLD OUT TILL THE ROUND ENDS).
--     ESCAPE = the helicopter (Services/EvacHeli: fly-in, ladder, radio LsHeli1-5; the run is won when the team
--     climbs aboard), state EscapeAt for the client. ENDLESS = the match goes on (x1.25 pass XP).
--   (Round 20 on Last Stop unlocking Blackwell for the whole match: Services/MapLocks, rule in Config/Play.)
-- THE TOWER MODEL (imported on lead/radio-tower; lead's convention 2026-12-14): a Model named "RadioTower" under
--   Level1 with an invisible anchored PrimaryPart "Root". Until one exists a placeholder built THE SAME WAY stands at the
--   LastStopHooks "RadioTower" hook (kind "radiotower", (156, 0, 106), yaw 45 = the panel faces -X/-Z into the lot): a
--   grey 3 x 4.5 x 2 cabinet, a shelf with 4 sockets, a 50 stud mast.
--   MARKERS = Attachments under Root named exactly (their WorldCFrame):
--     RepairPanel        the fuse box face: the prompt sits here; the Highlight goes on the nearest visible part (the box)
--     Socket1..4         left to right seen from the lot: round, square, hex, tall card slot. A seated part stands on it
--                        upright along its +Y, its front facing its LookVector (-Z)
--     TopSpark           the mast top: where the activation lightning ends (client)
--     Beacon             the beacon's spot (client)
--     LightPoint1..8     the mast lamps' spots (client)
--     CableRun1..5       from the box up the mast: the activation lightning's path, in order (client)
--     SparkWire          on the box, where the sparks jump (client)
--   LIGHTS = MeshParts (any BasePart in the placeholder) named exactly, dark by default; lit = Neon + a PointLight:
--     SocketLamp1..4 (server, as each socket fills), PanelLamp, Beacon, Lens1..8 (client, once live).
-- State: ReplicatedStorage.RadioTower attrs On, <Piece> = "" | "World" | "Have" | "In", <Piece>By, <Piece>Id,
--   Installed (n), Stage = "parts" | "live", LiveAt, EscapeAt, ChoiceWait. News: remote RadioTower { kind = "Loot" | "Found" |
--   "Installed" | "Live" | "Locked" | "Escape", piece?, by?, n?, text? }.
-- Studio hook: workspace attr DevTower = "drop:<n|name>" (part n dropped 8 studs in front of player 1, the boss-drop
--   path) | "take" (player 1 picks up the nearest lying part, the real path) | "power" (workspace Power on) | "install"
--   (player 1 installs the next held part, the real path) | "live" (every part in, the tower goes live = the admin
--   panel's TOWER: INSTALL ALL PARTS, RadioTower.installAll) | "choice" (open the escape / endless choice now, mid-round
--   too: a dev shortcut) | "escape" | "endless" (everyone votes that, the choice closes) | "reset".
--   Prompts: DevPrompt = "TowerCoil" (etc, a lying part) | "RepairPanel" (the fuse box: its prompt sits on that attachment).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.RadioTower)
local RadioConfig = require(ReplicatedStorage.Shared.Config.Radio)
local TowerParts = require(ReplicatedStorage.Shared.Modules.TowerParts)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Survivors = require(script.Parent.Survivors)
local Zombies = require(script.Parent.Zombies)
local DevPrompt = require(script.Parent.DevPrompt)
local BossLoot = require(script.Parent.BossLoot)
local Radio = require(script.Parent.Radio)
local EndChoice = require(script.Parent.EndChoice)

local GLOW = TowerParts.GLOW
local LAMP_ON = Color3.fromRGB(120, 255, 150) -- a filled socket's lamp

local RadioTower = {}
local on = false
local level: Model
local state: Folder
local folder: Folder -- Level1.TowerParts: the live pickups
local tower: Model? -- the real model, or the placeholder
local seated: Folder? -- tower.Installed: the seated copies
local pickups = {} -- [piece] = Model lying in the world
local boxPrompt: ProximityPrompt?
local highlight: Highlight?
local lampLook = {} -- [lamp part] = { Material, Color } before it was lit
local stage = "parts"
local gen = 0 -- a new match / reset cancels the pending choice + escape

local function now(): number
	return workspace:GetServerTimeNow()
end

local function playing(): boolean
	return workspace:GetAttribute("GameState") == "Playing"
end

local function powered(): boolean
	return workspace:GetAttribute("Power") == true
end

local function news(data)
	Remotes.get("RadioTower"):FireAllClients(data)
end

local function setPiece(piece: string, where: string, who: Player?)
	if who then
		state:SetAttribute(piece .. "By", who.DisplayName)
		state:SetAttribute(piece .. "Id", who.UserId)
	elseif where == "" or where == "World" then
		state:SetAttribute(piece .. "By", "")
		state:SetAttribute(piece .. "Id", 0)
	end
	state:SetAttribute(piece, where)
end

local function where(piece: string): string
	return state:GetAttribute(piece) or ""
end

local function installed(): number
	local n = 0
	for _, piece in Config.Parts do
		if where(piece) == "In" then
			n += 1
		end
	end
	return n
end

-- the next part the team holds, in socket order
local function nextHeld(): string?
	for _, piece in Config.Parts do
		if where(piece) == "Have" then
			return piece
		end
	end
	return nil
end

-- ---------------------------------------------------------------- the tower model

-- a marker Attachment under the tower's Root
local function marker(name: string): CFrame?
	local root = tower and (tower.PrimaryPart or tower:FindFirstChild("Root"))
	local a = root and root:FindFirstChild(name)
	if a and a:IsA("Attachment") then
		return a.WorldCFrame
	end
	return nil
end

-- a light (MeshPart in the real model) by name
local function lamp(name: string): BasePart?
	for _, d in tower and tower:GetDescendants() or {} do
		if d.Name == name and d:IsA("BasePart") then
			return d
		end
	end
	return nil
end

local function hook(): CFrame?
	local dev = RunService:IsStudio() and workspace:FindFirstChild("DevAnchors")
	local p = dev and dev:FindFirstChild("RadioTower")
	if p and p:IsA("BasePart") then
		return CFrame.new(p.Position - Vector3.yAxis * p.Size.Y / 2) * CFrame.Angles(0, math.rad(p.Orientation.Y), 0)
	end
	local mod = script.Parent.Parent.Build:FindFirstChild("LastStopHooks")
	local ok, data = pcall(require, mod)
	if ok and type(data) == "table" then
		for _, h in data do
			if h.name == "RadioTower" then
				return CFrame.new(h.pos) * CFrame.Angles(0, math.rad(h.yaw or 0), 0)
			end
		end
	end
	return nil
end

local function part(name: string, parent: Instance, size: Vector3, cf: CFrame, props): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CanTouch = false
	p.Material = Enum.Material.Metal
	p.Color = Color3.fromRGB(120, 124, 128)
	for k, v in props or {} do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local function point(name: string, host: BasePart, world: CFrame)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Parent = host
	a.WorldCFrame = world
	return a
end

-- the stand-in until the real model lands, built like it (Root + marker Attachments + named lamp parts): a grey
-- cabinet facing the lot, a shelf with the 4 sockets, a 50 stud mast
local function buildPlaceholder(): Model?
	local at = hook()
	if not at then
		warn("[RadioTower] no RadioTower hook: no tower")
		return nil
	end
	local ground = BossLoot.floorUnder(level, at.Position + Vector3.new(0, 4, 0)) or at.Position
	local cf = CFrame.new(ground) * at.Rotation
	local size = Config.Placeholder.Cabinet
	local m = Instance.new("Model")
	m.Name = "RadioTower"
	m:SetAttribute("Placeholder", true)
	local root = part("Root", m, Vector3.one, cf, { Transparency = 1, CanCollide = false, CanQuery = false })
	m.PrimaryPart = root
	local glass = { Material = Enum.Material.Glass, CanCollide = false, CanQuery = false }
	part("Cabinet", m, size, cf * CFrame.new(0, size.Y / 2, 0), { CanCollide = true })
	local front = -size.Z / 2 -- local -Z = the face towards the lot
	point("RepairPanel", root, cf * CFrame.new(0, 3, front - 0.05))
	-- the shelf the parts stand on + a socket plate per part, shaped like its plug
	local shelfY = 1.3
	part("Shelf", m, Vector3.new(size.X, 0.15, 0.7), cf * CFrame.new(0, shelfY - 0.075, front - 0.35), { Color = Color3.fromRGB(70, 72, 76) })
	local shapes = { Enum.PartType.Cylinder, Enum.PartType.Block, Enum.PartType.Cylinder, Enum.PartType.Block }
	local plates = { Vector3.new(0.05, 0.5, 0.5), Vector3.new(0.48, 0.05, 0.48), Vector3.new(0.05, 0.56, 0.56), Vector3.new(0.62, 0.05, 0.14) }
	for n = 1, 4 do
		-- left to right as seen from the lot (facing the panel, the cabinet's local +X is on the viewer's left)
		local x = size.X / 2 - 0.375 - (n - 1) * 0.75
		local spot = cf * CFrame.new(x, shelfY, front - 0.35)
		point("Socket" .. n, root, spot)
		local plateCF = spot * CFrame.new(0, 0.025, 0) * (if shapes[n] == Enum.PartType.Cylinder then CFrame.Angles(0, 0, math.pi / 2) else CFrame.identity)
		local plate = part("SocketMark" .. n, m, plates[n], plateCF, { Color = Color3.fromRGB(24, 24, 26), Material = Enum.Material.SmoothPlastic, CanCollide = false, CanQuery = false })
		plate.Shape = shapes[n]
		part("SocketLamp" .. n, m, Vector3.new(0.22, 0.22, 0.08), cf * CFrame.new(x, 3.4, front - 0.04), glass).Color = Color3.fromRGB(40, 60, 44)
	end
	part("PanelLamp", m, Vector3.new(0.4, 0.25, 0.08), cf * CFrame.new(0, 4.0, front - 0.04), glass).Color = Color3.fromRGB(70, 50, 30)
	point("SparkWire", root, cf * CFrame.new(-size.X / 2 + 0.3, size.Y + 0.05, 0))
	-- the mast behind the cabinet
	local h = Config.Placeholder.PoleHeight
	local mastCF = cf * CFrame.new(0, 0, size.Z / 2 + 0.6)
	part("Mast", m, Vector3.new(0.5, h, 0.5), mastCF * CFrame.new(0, h / 2, 0), { Color = Color3.fromRGB(96, 98, 100) })
	point("TopSpark", root, mastCF * CFrame.new(0, h + 0.3, 0))
	point("Beacon", root, mastCF * CFrame.new(0, h + 0.35, 0))
	local beacon = part("Beacon", m, Vector3.new(0.7, 0.7, 0.7), mastCF * CFrame.new(0, h + 0.35, 0), glass)
	beacon.Shape, beacon.Color = Enum.PartType.Ball, Color3.fromRGB(80, 20, 18)
	for n = 1, 8 do
		local at8 = mastCF * CFrame.new(0, n * h / 9, -0.3)
		point("LightPoint" .. n, root, at8)
		local lens = part("Lens" .. n, m, Vector3.new(0.3, 0.3, 0.3), at8, glass)
		lens.Shape, lens.Color = Enum.PartType.Ball, Color3.fromRGB(80, 20, 18)
	end
	for n = 1, 5 do
		point("CableRun" .. n, root, mastCF * CFrame.new(0.3, 3 + (n - 1) * (h - 3) / 4, 0))
	end
	m.Parent = level
	print(("[RadioTower] placeholder tower at %s"):format(tostring(ground)))
	return m
end

local function findTower(): Model?
	for _, d in level:GetDescendants() do
		if d.Name == "RadioTower" and d:IsA("Model") and not d:GetAttribute("Placeholder") then
			return d
		end
	end
	return nil
end

local function setLamp(name: string, lit: boolean)
	local l0 = lamp(name)
	if not l0 then
		return
	end
	local lamp = l0 :: BasePart
	if lit then
		if not lampLook[lamp] then
			lampLook[lamp] = { lamp.Material, lamp.Color }
		end
		lamp.Material = Enum.Material.Neon
		lamp.Color = LAMP_ON
		if not lamp:FindFirstChild("LampLight") then
			local l = Instance.new("PointLight")
			l.Name = "LampLight"
			l.Color, l.Brightness, l.Range, l.Shadows = LAMP_ON, 0.8, 5, false
			l.Parent = lamp
		end
	else
		local look = lampLook[lamp]
		if look then
			lamp.Material, lamp.Color = look[1], look[2]
			lampLook[lamp] = nil
		end
		local l = lamp:FindFirstChild("LampLight")
		if l then
			l:Destroy()
		end
	end
end

-- ---------------------------------------------------------------- the fuse box

local function refreshBox()
	if not boxPrompt then
		return
	end
	local held = nextHeld()
	local n = installed()
	local live = stage == "live"
	boxPrompt.Enabled = not live
	local label
	if not powered() then
		boxPrompt.ObjectText = ("TOWER PARTS %d/%d"):format(n, #Config.Parts)
		label = "NEEDS POWER"
	elseif held then
		boxPrompt.ObjectText = ("INSTALLED %d/%d"):format(n, #Config.Parts)
		label = "INSTALL " .. Config.Names[held]
	else
		boxPrompt.ObjectText = "RADIO TOWER"
		label = ("NEEDS TOWER PARTS %d/%d"):format(n, #Config.Parts)
	end
	-- (the info line first, then the Label whose change redraws it: UI/ActionPrompt)
	boxPrompt.ActionText = label
	boxPrompt:SetAttribute("Label", label)
	if highlight then
		highlight.Enabled = not live and powered() and held ~= nil and playing()
	end
end

-- seat a small copy of the part on its socket (its plug down on the marker)
local function seat(piece: string)
	local at = marker("Socket" .. Config.Socket[piece])
	if not at or not tower then
		warn("[RadioTower] no Socket" .. Config.Socket[piece] .. " on the tower")
		return
	end
	if not seated then
		seated = Instance.new("Folder")
		seated.Name = "Installed"
		seated.Parent = tower
	end
	local m = TowerParts.build(piece, Config.SeatScale)
	m:PivotTo(at * CFrame.new(0, m:GetAttribute("Half") or 0, 0))
	m.Parent = seated
end

local goLive -- (below)

local function install(player: Player)
	if not on or stage ~= "parts" or not playing() or not Survivors.standing(player) then
		return
	end
	if not powered() then
		Remotes.get("RadioTower"):FireClient(player, { kind = "Locked", text = "THE TOWER NEEDS POWER" })
		return
	end
	local piece = nextHeld()
	if not piece then
		Remotes.get("RadioTower"):FireClient(player, { kind = "Locked", text = ("NEEDS TOWER PARTS %d/%d"):format(installed(), #Config.Parts) })
		return
	end
	setPiece(piece, "In", player)
	seat(piece)
	setLamp("SocketLamp" .. Config.Socket[piece], true)
	local n = installed()
	state:SetAttribute("Installed", n)
	news({ kind = "Installed", piece = piece, by = player.DisplayName, n = n })
	print(("[RadioTower] %s installed by %s (%d/4)"):format(piece, player.Name, n))
	if n >= #Config.Parts then
		goLive("last part installed by " .. player.Name)
	else
		Radio.say(RadioConfig.TowerIn[piece])
	end
	refreshBox()
end

-- the visible part nearest a point (the fuse box, for the Highlight)
local function nearestPart(pos: Vector3): BasePart?
	local best, bestD = nil, math.huge
	for _, d in tower and tower:GetDescendants() or {} do
		if d:IsA("BasePart") and d.Transparency < 1 and d.Size.Magnitude < 20 then
			local rel = d.CFrame:PointToObjectSpace(pos)
			local h = d.Size / 2
			local out = Vector3.new(math.max(math.abs(rel.X) - h.X, 0), math.max(math.abs(rel.Y) - h.Y, 0), math.max(math.abs(rel.Z) - h.Z, 0))
			local dist = out.Magnitude - d.Size.Magnitude * 0.01 -- ties: the bigger part (the box, not a lamp on it)
			if dist < bestD then
				best, bestD = d, dist
			end
		end
	end
	return best
end

local function setupBox()
	local root = tower and (tower.PrimaryPart or tower:FindFirstChild("Root"))
	local spot = root and root:FindFirstChild("RepairPanel")
	if not spot or not spot:IsA("Attachment") then
		warn("[RadioTower] the tower has no RepairPanel attachment under Root: no fuse box prompt")
		return
	end
	local panel = spot
	local pr = Instance.new("ProximityPrompt")
	pr.Name = "TowerPrompt"
	pr.Style = Enum.ProximityPromptStyle.Custom
	pr.HoldDuration = 0
	pr.MaxActivationDistance = Config.BoxReach
	pr.RequiresLineOfSight = false
	pr.KeyboardKeyCode = Enum.KeyCode.E
	pr:SetAttribute("Kind", "TowerBox")
	pr.Parent = panel
	pr.Triggered:Connect(install)
	DevPrompt.register(pr, install)
	boxPrompt = pr
	local hl = Instance.new("Highlight")
	hl.Name = "TowerHighlight"
	hl.Adornee = nearestPart(spot.WorldPosition) or tower
	hl.FillColor = GLOW
	hl.FillTransparency = 0.8
	hl.OutlineColor = GLOW
	hl.OutlineTransparency = 0.1
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Enabled = false
	hl.Parent = tower
	highlight = hl
	refreshBox()
end

-- ---------------------------------------------------------------- the parts

local pickUp -- (below)

local function makePickup(piece: string, pos: Vector3)
	if pickups[piece] then
		pickups[piece]:Destroy()
		pickups[piece] = nil
	end
	local h = Config.PickupHeight
	local m = TowerParts.build(piece, Config.PickupScale[piece])
	m:SetAttribute("Piece", piece)
	local ground = BossLoot.place(level, m, pos, h)
	local pr = BossLoot.dress(m, h, GLOW, {
		action = "PICK UP " .. Config.Names[piece], object = "RADIO TOWER PART", kind = "TowerPart", reach = Config.PickupReach,
	})
	pr.Triggered:Connect(function(player)
		pickUp(player, piece)
	end)
	DevPrompt.register(pr, function(player)
		pickUp(player, piece)
	end)
	m.Parent = folder
	pickups[piece] = m
	setPiece(piece, "World")
	print(("[RadioTower] %s lies at %s"):format(piece, tostring(ground)))
end

function pickUp(player: Player, piece: string)
	if not on or not pickups[piece] or not Survivors.standing(player) or not playing() then
		return
	end
	pickups[piece]:Destroy()
	pickups[piece] = nil
	setPiece(piece, "Have", player)
	local n = 0
	for _, p in Config.Parts do
		local w = where(p)
		if w == "Have" or w == "In" then
			n += 1
		end
	end
	news({ kind = "Found", piece = piece, by = player.DisplayName, n = n })
	print(("[RadioTower] %s picked up by %s (%d/4)"):format(piece, player.Name, n))
	refreshBox()
end

-- a boss dropped its part (once a match)
local function bossDrop(piece: string, pos: Vector3, why: string)
	if not on or not playing() or where(piece) ~= "" then
		return
	end
	print(("[RadioTower] %s drops the %s"):format(why, piece))
	makePickup(piece, pos)
	news({ kind = "Loot", piece = piece })
	Radio.say(RadioConfig.TowerLoot[piece])
end

-- ---------------------------------------------------------------- live, the choice, the escape

local function escape()
	if not on or not playing() then
		return
	end
	state:SetAttribute("EscapeAt", now())
	news({ kind = "Escape" })
	-- the helicopter flies in, hovers, drops its ladder; the run is won when the team climbs it (Services/EvacHeli: its
	-- own radio LsHeli1-5 timed to its stages, a safety win if nobody boards)
	require(script.Parent.EvacHeli).call()
	print("[RadioTower] ESCAPE: the helicopter is called")
end

local function choiceOpts()
	return {
		map = "LastStop",
		title = "THE TOWER IS LIVE",
		escapeDesc = "CALL THE HELICOPTER AND END THE RUN",
		endlessDesc = "KEEP FIGHTING FOR MORE XP",
		lines = { open = "LsChoice", endless = "LsEndless" },
		onEscape = escape,
		onOpen = function()
			state:SetAttribute("ChoiceWait", nil)
		end,
	}
end

local function openChoice()
	EndChoice.open(choiceOpts())
end

function goLive(why: string)
	if stage == "live" then
		return
	end
	stage = "live"
	local my = gen
	state:SetAttribute("Stage", stage)
	state:SetAttribute("LiveAt", now())
	news({ kind = "Live" })
	Radio.say("LsLive")
	refreshBox()
	print("[RadioTower] the tower is live: " .. why)
	-- the vote waits for the round to end (user 2026-12-15: "should only appear after the round ends"): queued here,
	-- Match opens it at the round break (EndChoice.atBreak), no sooner than ChoiceDelay s from now (the activation).
	-- ChoiceWait = queued, not open yet (the HUD checklist: HOLD OUT TILL THE ROUND ENDS)
	if my == gen and EndChoice.queue(choiceOpts(), Config.ChoiceDelay) then
		state:SetAttribute("ChoiceWait", true)
	end
end

-- every part in the tower now (power on first): the tower goes live, the vote queues for the round break.
-- Admin panel "TOWER: INSTALL ALL PARTS" (Services/Admin) + DevTower "live". False: no tower here / no match.
function RadioTower.installAll(by: Player?): boolean
	if not on or not playing() then
		return false
	end
	if not powered() then
		workspace:SetAttribute("Power", true)
	end
	for _, k in Config.Parts do
		if pickups[k] then
			pickups[k]:Destroy()
			pickups[k] = nil
		end
		if where(k) ~= "In" then
			setPiece(k, "In", by)
			seat(k)
			setLamp("SocketLamp" .. Config.Socket[k], true)
		end
	end
	state:SetAttribute("Installed", installed())
	goLive("every part installed" .. (if by then " by " .. by.Name else ""))
	refreshBox()
	return true
end

-- ---------------------------------------------------------------- match

-- New match (Match.runGame): no parts, empty sockets, the tower dark.
function RadioTower.reset()
	if not on then
		return
	end
	gen += 1
	stage = "parts"
	for _, m in pickups do
		m:Destroy()
	end
	table.clear(pickups)
	folder:ClearAllChildren()
	if seated then
		seated:ClearAllChildren()
	end
	for n = 1, #Config.Parts do
		setLamp("SocketLamp" .. n, false)
	end
	for _, piece in Config.Parts do
		setPiece(piece, "")
	end
	state:SetAttribute("Installed", 0)
	state:SetAttribute("Stage", stage)
	state:SetAttribute("LiveAt", nil)
	state:SetAttribute("EscapeAt", nil)
	state:SetAttribute("ChoiceWait", nil)
	refreshBox()
end

local function firstPlayer(): Player?
	for _, p in Survivors.list() do
		return p
	end
	return Players:GetPlayers()[1]
end

local function pieceOf(arg: string): string?
	local n = tonumber(arg)
	if n then
		return Config.Parts[n]
	end
	for _, piece in Config.Parts do
		if piece:lower() == arg:lower() then
			return piece
		end
	end
	return nil
end

local function devTower(cmd: string)
	local p = firstPlayer()
	local root = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local arg = cmd:match("^drop:(.+)$")
	if arg then
		local piece = pieceOf(arg)
		if not piece or not root then
			return warn("[RadioTower] DevTower drop: no such part or no player (" .. arg .. ")")
		end
		if where(piece) == "Have" or where(piece) == "In" then
			return warn("[RadioTower] DevTower drop: the team already has " .. piece)
		end
		setPiece(piece, "")
		makePickup(piece, root.Position + root.CFrame.LookVector * 8)
		news({ kind = "Loot", piece = piece })
		Radio.say(RadioConfig.TowerLoot[piece]) -- (its call too, like a real boss drop)
	elseif cmd == "take" then
		local best, bestD = nil, math.huge
		for k, m in pickups do
			local d = root and (m:GetPivot().Position - root.Position).Magnitude or 0
			if d < bestD then
				best, bestD = k, d
			end
		end
		if p and best then
			pickUp(p, best)
		else
			warn("[RadioTower] DevTower take: nothing lying (or no player)")
		end
	elseif cmd == "power" then
		workspace:SetAttribute("Power", true)
	elseif cmd == "install" then
		if p then
			install(p)
		end
	elseif cmd == "live" then
		RadioTower.installAll(p)
	elseif cmd == "choice" then
		if not EndChoice.isOpen() then
			EndChoice.reset()
			openChoice()
		end
	elseif cmd == "escape" or cmd == "endless" then
		EndChoice.force(cmd)
	elseif cmd == "reset" then
		EndChoice.reset()
		RadioTower.reset()
		print("[RadioTower] reset")
	else
		warn("[RadioTower] DevTower: unknown " .. cmd)
	end
end

function RadioTower.start()
	level = workspace.Map.Level1
	on = (level:GetAttribute("Map") or "LastStop") == "LastStop"
	state = ReplicatedStorage:FindFirstChild("RadioTower") or Instance.new("Folder")
	state.Name = "RadioTower"
	state:SetAttribute("On", on)
	state.Parent = ReplicatedStorage
	if not on then
		return
	end
	folder = level:FindFirstChild("TowerParts") or Instance.new("Folder")
	folder.Name = "TowerParts"
	folder.Parent = level
	tower = findTower() or buildPlaceholder()
	setupBox()

	BossLoot.defeated().Event:Connect(function(kind, deathCFrame, round)
		local key = tostring(kind):lower():gsub("[%s_%-']", "")
		local piece = Config.Bosses[key]
		local tier = Zombies.bossTier(tonumber(round) or 0)
		local pos = if typeof(deathCFrame) == "CFrame" then deathCFrame.Position elseif typeof(deathCFrame) == "Vector3" then deathCFrame else nil
		if piece and pos and tier and Config.Tiers[tier] == piece then
			bossDrop(piece, pos, ("%s (round %s)"):format(tostring(kind), tostring(round)))
		end
	end)
	-- fallback: the last boss of a tier's fight (a named boss's BossDefeated usually got there first: a part drops once)
	Zombies.onBossDown(function(tier, last, pos)
		local piece = Config.Tiers[tier]
		if last and piece and pos then
			task.delay(0.5, bossDrop, piece, pos, "boss tier " .. tier)
		end
	end)
	workspace:GetAttributeChangedSignal("Power"):Connect(refreshBox)
	workspace:GetAttributeChangedSignal("GameState"):Connect(refreshBox)

	RadioTower.reset()

	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("DevTower"):Connect(function()
			local cmd = workspace:GetAttribute("DevTower")
			if type(cmd) == "string" and cmd ~= "" then
				workspace:SetAttribute("DevTower", nil)
				devTower(cmd:lower())
			end
		end)
	end
end

return RadioTower
