-- Map 2 (Blackwell) exit: the Warden's Key, PDF page 3 (Config/WardenKey; client World/WardenKey, UI/KeyTracker,
-- World/VaultCutscene; models Shared/Modules/KeyParts). Only on a map with Level1 attr Map = "Blackwell".
--   Parts: Key Blade (round 5 boss), Warden's Seal (on the Warden's desk, office behind the power doors), Keycard Chip
--     (round 10 boss), Key Core (round 20 boss). Boss drops come from ServerStorage.Signals.BossDefeated
--     (variantName, deathCFrame, round), a BindableEvent made here or by the boss code, whichever starts first
--     ("Patient" opens Sub-Level B through Progress.openSeal); with no named boss the last kill of tier 1 / 2 / 4
--     drops them (Zombies.onBossDown). A part drops once a match.
--   A drop is a glowing pickup at the spot (the piece built from Parts, a light pillar, a hum: client World/WardenKey),
--     prompt "PICK UP KEY BLADE". Parts belong to the team: the one who picks it up carries it; if they die (or leave)
--     it drops where they fell, glowing, for anyone.
--   The jig (Build/KeyJig, porter's workshop): with power, Blade + Seal + Chip held and round >= AssembleFrom, a hold on
--     it starts the assembly: AssembleTime s of jig time that only runs while a round's horde is up; the horde rushes in
--     (Zombies.rush) and is lured to the jig (Zombie/Brain lure), each claw on it stalls it HitPause s. Done = the
--     incomplete key ("MISSING CORE") lies in the jig. The core picked up then (or held when it finishes) = the full key:
--     the vault door cutscene for everyone (CutAt), then Match ends the run as a WIN ("TO BE CONTINUED", lobby).
--   The vault door (map prop VaultDoor, back of Sub-Level B) carries a prompt that says what opens it (user 2026-12-13):
--     "NEEDS THE WARDEN'S KEY" / "KEY PARTS n/4" (or "MISSING THE KEY CORE" / "THE WARDEN CARRIES IT: ROUND 20"), Kind "VaultDoor" (client World/Progress:
--     a locked rattle + toast on E); off once the key is whole (the cutscene opens it).
--   Dying on round FinalRound restarts it (Match asks WardenKey.retry); workspace attr Hardcore = true: game over.
-- State for late joiners: ReplicatedStorage.WardenKey attrs: <Piece> = "" | "World" | "Held" | "Jig", <Piece>By (name),
-- <Piece>Id (UserId), Stage = "parts" | "assembling" | "incomplete" | "full", Progress 0-1, Paused ("" | "JAMMED" |
-- "NEXT ROUND"), JamAt / CutAt (server time). News: remote WardenKey { kind = "Loot" | "Found" | "Dropped" | "Assembling" |
-- "Incomplete" | "Full" | "Retry", piece?, by?, n? }.
-- Studio hook: workspace attr DevKey = "blade" | "seal" | "chip" | "core" (drop it 8 studs in front of player 1, the boss
-- drop path) | "take[:Piece]" (player 1 picks up the nearest / named lying piece, the real path) | "parts" (blade, seal,
-- chip dropped + taken) | "die" (player 1's pieces drop where they stand, the carrier-death path) | "assemble" (start now,
-- missing pieces granted, gates skipped) | "hit" (a zombie claw on the jig) | "finish" (jig to 100%) | "cutscene" (the
-- cutscene only, the match goes on) | "win" (core in: cutscene + the real win) | "reset". Press the jig with DevPrompt =
-- "KeyJig", a pickup with DevPrompt = "KeyBlade" (etc).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config.WardenKey)
local KeyParts = require(ReplicatedStorage.Shared.Modules.KeyParts)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Survivors = require(script.Parent.Survivors)
local Zombies = require(script.Parent.Zombies)
local Progress = require(script.Parent.Progress)
local PlayerData = require(script.Parent.PlayerData)
local Freeze = require(script.Parent.Freeze)
local DevPrompt = require(script.Parent.DevPrompt)
local Brain = require(script.Parent.Parent.Zombie.Brain)
local KeyJig = require(script.Parent.Parent.Build.KeyJig)

local SHAFT = "rbxassetid://80374982610574" -- library light shaft (lessons/vfx)
local MOTE = "rbxasset://textures/particles/sparkles_main.dds"

local WardenKey = {}
local on = false
local level: Model
local state: Folder -- ReplicatedStorage.WardenKey
local folder: Folder -- Level1.KeyParts: the live pickups
local pickups = {} -- [piece] = Model lying in the world
local carrier = {} -- [piece] = Player
local jig: Model?
local prompt: ProximityPrompt?
local doorPrompt: ProximityPrompt? -- on the vault door: what it needs
local display: Model? -- the key in the jig
local stage = "parts"
local progress = 0
local jamUntil = 0
local gen = 0
local won = false
local endsAt = 0
local rng = Random.new()

local function now(): number
	return workspace:GetServerTimeNow()
end

local function playing(): boolean
	return workspace:GetAttribute("GameState") == "Playing"
end

local function news(data)
	Remotes.get("WardenKey"):FireAllClients(data)
end

local function setPiece(piece: string, where: string, who: Player?)
	state:SetAttribute(piece .. "By", if who then who.DisplayName else "")
	state:SetAttribute(piece .. "Id", if who then who.UserId else 0)
	state:SetAttribute(piece, where)
end

-- pieces the team has (carried or in the jig)
local function secured(): number
	local n = 0
	for _, piece in Config.Parts do
		local s = state:GetAttribute(piece)
		if s == "Held" or s == "Jig" then
			n += 1
		end
	end
	return n
end

local function held(piece: string): boolean
	return state:GetAttribute(piece) == "Held"
end

-- the anchors this reads by name (Build/BlackwellHooks; in Studio Parts in workspace.DevAnchors override them)
local function anchor(name: string): CFrame?
	local dev = RunService:IsStudio() and workspace:FindFirstChild("DevAnchors")
	local p = dev and dev:FindFirstChild(name)
	if p and p:IsA("BasePart") then
		return CFrame.new(p.Position - Vector3.yAxis * p.Size.Y / 2) * CFrame.Angles(0, math.rad(p.Orientation.Y), 0)
	end
	local mod = script.Parent.Parent.Build:FindFirstChild("BlackwellHooks")
	local ok, data = pcall(require, mod)
	if ok and type(data) == "table" then
		for _, h in data do
			if h.name == name then
				return CFrame.new(h.pos) * CFrame.Angles(0, math.rad(h.yaw or 0), 0)
			end
		end
	end
	return nil
end

-- the floor (or desk) under a point; characters, zombies and pickups are skipped
local function floorUnder(pos: Vector3): Vector3?
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { level.Structure }
	rp.RespectCanCollide = true
	local hit = workspace:Raycast(pos + Vector3.new(0, 2.5, 0), Vector3.new(0, -40, 0), rp)
	return hit and hit.Position
end

local pickUp -- (below; prompts call it)
local refreshPrompt

-- a glowing pickup: the piece turning over the spot (client spins it + hums), a light pillar, motes, a warm light pool
local function makePickup(piece: string, pos: Vector3, height: number?)
	if pickups[piece] then
		pickups[piece]:Destroy()
		pickups[piece] = nil
	end
	local spawnAt = level:FindFirstChild("PlayerSpawn")
	if pos.Y < -70 and spawnAt then -- fell out of the world: back at the spawn
		pos = spawnAt.Position
	end
	local h = height or Config.PickupHeight
	local m = KeyParts.build(piece, Config.PickupScale[piece])
	-- keep its turning sweep out of walls (a boss can fall against one): push off whatever is within reach, then floor it
	local _, box = m:GetBoundingBox()
	local reach = math.sqrt(box.X * box.X + box.Z * box.Z) / 2 + 0.3
	local first = floorUnder(pos) or pos
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { level.Structure }
	rp.RespectCanCollide = true
	local mid = first + Vector3.new(0, h, 0)
	local push = Vector3.zero
	for k = 0, 7 do
		local d = Vector3.new(math.cos(k * math.pi / 4), 0, math.sin(k * math.pi / 4))
		local hit = workspace:Raycast(mid, d * reach, rp)
		if hit then
			push -= d * (reach - hit.Distance)
		end
	end
	local ground = if push.Magnitude > 0.01 then floorUnder(first + push) or first else first
	m.Name = "Key" .. piece
	m:SetAttribute("Piece", piece)
	m:SetAttribute("Ground", ground)
	m:PivotTo(CFrame.new(ground + Vector3.new(0, h, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0))
	local r = m.PrimaryPart :: BasePart
	local a0 = Instance.new("Attachment")
	a0.Name = "Foot"
	a0.Position = Vector3.new(0, -h + 0.1, 0)
	a0.Parent = r
	local a1 = Instance.new("Attachment")
	a1.Name = "Top"
	a1.Position = Vector3.new(0, 10, 0)
	a1.Parent = r
	for _, b in { { 1.6, 0.7, 0.62 }, { 0.45, 0.2, 0.35 } } do -- wide soft shaft + a thin hot core
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a0, a1
		beam.Texture = SHAFT
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.Width0, beam.Width1 = b[1], b[2]
		beam.FaceCamera = true
		beam.LightEmission, beam.LightInfluence = 1, 0
		beam.Color = ColorSequence.new(KeyParts.GLOW)
		beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, b[3]), NumberSequenceKeypoint.new(0.6, 0.85), NumberSequenceKeypoint.new(1, 1) })
		beam.Segments = 1
		beam.Parent = r
	end
	local motes = Instance.new("ParticleEmitter")
	motes.Texture = MOTE
	motes.Rate = 5
	motes.Lifetime = NumberRange.new(1.4, 2.4)
	motes.Speed = NumberRange.new(0.5, 1.2)
	motes.SpreadAngle = Vector2.new(25, 25)
	motes.EmissionDirection = Enum.NormalId.Top
	motes.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.18), NumberSequenceKeypoint.new(1, 0) })
	motes.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	motes.Color = ColorSequence.new(KeyParts.GLOW)
	motes.LightEmission, motes.LightInfluence = 1, 0
	motes.Parent = a0
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Shadows = KeyParts.GLOW, 1.3, 11, false
	light.Parent = r
	local pr = Instance.new("ProximityPrompt")
	pr.Style = Enum.ProximityPromptStyle.Custom
	pr.ActionText = "PICK UP " .. Config.Names[piece]
	pr.ObjectText = "WARDEN'S KEY"
	pr.HoldDuration = 0
	pr.MaxActivationDistance = Config.PickupReach
	pr.RequiresLineOfSight = false
	pr.KeyboardKeyCode = Enum.KeyCode.E
	pr:SetAttribute("Kind", "KeyPart")
	pr:SetAttribute("Label", "PICK UP " .. Config.Names[piece])
	pr.Parent = r
	pr.Triggered:Connect(function(player)
		pickUp(player, piece)
	end)
	DevPrompt.register(pr, function(player)
		pickUp(player, piece)
	end)
	m.Parent = folder
	pickups[piece] = m
	setPiece(piece, "World")
	print(("[WardenKey] %s lies at %s"):format(piece, tostring(ground)))
end

-- the key on the jig: the pieces in it, laid on the jig's KeyAt frame
local function showKey(have: { [string]: boolean })
	if display then
		display:Destroy()
		display = nil
	end
	local at = jig and jig:FindFirstChild("KeyAt")
	if not at then
		return
	end
	display = KeyParts.key(have, 1)
	display:PivotTo(at.CFrame)
	display.Parent = jig
end

local beginEnding -- (below)

-- the core goes into the incomplete key: the full key
local function completeKey(why: string)
	if stage == "full" then
		return
	end
	stage = "full"
	state:SetAttribute("Stage", stage)
	carrier.Core = nil
	setPiece("Core", "Jig")
	showKey({ Blade = true, Seal = true, Chip = true, Core = true })
	news({ kind = "Full" })
	print("[WardenKey] the key is whole: " .. why)
	refreshPrompt()
	beginEnding()
end

function pickUp(player: Player, piece: string)
	if not on or not pickups[piece] or not Survivors.standing(player) or not playing() then
		return
	end
	pickups[piece]:Destroy()
	pickups[piece] = nil
	carrier[piece] = player
	setPiece(piece, "Held", player)
	news({ kind = "Found", piece = piece, by = player.DisplayName, n = secured() })
	print(("[WardenKey] %s picked up by %s (%d/4)"):format(piece, player.Name, secured()))
	if piece == "Core" and stage == "incomplete" then
		task.delay(1.2, function() -- a beat for the banner before the cutscene takes the camera
			if stage == "incomplete" and held("Core") then
				completeKey("core picked up by " .. player.Name)
			end
		end)
	end
	refreshPrompt()
end

-- a carrier fell (or left): their pieces drop where they were, for anyone
local function dropCarried(player: Player, pos: Vector3?, why: string)
	for piece, p in carrier do
		if p == player then
			carrier[piece] = nil
			if on and stage ~= "full" then
				local spawnAt = level:FindFirstChild("PlayerSpawn")
				makePickup(piece, pos or (spawnAt and spawnAt.Position) or Vector3.zero)
				news({ kind = "Dropped", piece = piece, by = player.DisplayName })
				print(("[WardenKey] %s dropped by %s (%s)"):format(piece, player.Name, why))
			end
		end
	end
	refreshPrompt()
end

-- a boss dropped its piece (once a match)
local function bossDrop(piece: string, pos: Vector3, why: string)
	if not on or not playing() or (state:GetAttribute(piece) or "") ~= "" then
		return
	end
	print(("[WardenKey] %s drops the %s"):format(why, piece))
	makePickup(piece, pos)
	news({ kind = "Loot", piece = piece })
end

-- ---------------------------------------------------------------- the jig

local function reasonNot(): string?
	if stage == "assembling" then
		return ("ASSEMBLING %d%%"):format(math.floor(progress * 100))
	elseif stage == "incomplete" then
		return "MISSING CORE"
	elseif stage == "full" then
		return "KEY COMPLETE"
	elseif workspace:GetAttribute("Power") ~= true then
		return "NEEDS POWER"
	end
	local n = 0
	for _, piece in Config.Assembly do
		if held(piece) then
			n += 1
		end
	end
	if n < #Config.Assembly then
		return ("NEEDS KEY PARTS %d/%d"):format(n, #Config.Assembly)
	elseif (workspace:GetAttribute("Round") or 0) < Config.AssembleFrom then
		return ("ASSEMBLE FROM ROUND %d"):format(Config.AssembleFrom)
	end
	return nil
end

-- the vault door's prompt: the info line (ObjectText) first, then the Label whose change redraws it (UI/ActionPrompt)
local function refreshDoor()
	if not doorPrompt then
		return
	end
	doorPrompt.Enabled = stage ~= "full"
	doorPrompt.ObjectText = if stage == "incomplete" then ("THE WARDEN CARRIES IT: ROUND %d"):format(Config.FinalRound)
		else ("KEY PARTS %d/%d"):format(secured(), #Config.Parts)
	local label = if stage == "incomplete" then "MISSING THE KEY CORE" else "NEEDS THE WARDEN'S KEY"
	doorPrompt.ActionText = label
	doorPrompt:SetAttribute("Label", label)
end

function refreshPrompt()
	refreshDoor()
	if not prompt then
		return
	end
	local why = reasonNot()
	prompt.ObjectText = if stage == "incomplete" then "INCOMPLETE KEY" else "KEY JIG"
	prompt.HoldDuration = if why then 0 else 1.2
	prompt:SetAttribute("Label", why or "ASSEMBLE THE KEY")
	prompt.ActionText = why or "ASSEMBLE THE KEY"
end

-- why the jig isn't turning this tick ("" = it is)
local function pausedWhy(): string
	if not playing() or Freeze.on() then
		return "PAUSED"
	elseif (workspace:GetAttribute("ZombiesLeft") or 0) <= 0 then
		return "NEXT ROUND"
	elseif os.clock() < jamUntil then
		return "JAMMED"
	end
	return ""
end

local function onJigHit(zombie: Model)
	if stage ~= "assembling" then
		return
	end
	jamUntil = os.clock() + Config.HitPause
	state:SetAttribute("JamAt", now())
end

local function finishAssembly()
	Brain.setLure(nil)
	progress = 1
	state:SetAttribute("Progress", 1)
	state:SetAttribute("Paused", "")
	if held("Core") then
		stage = "incomplete" -- (completeKey moves it on)
		completeKey("assembled with the core in hand")
		return
	end
	stage = "incomplete"
	state:SetAttribute("Stage", stage)
	news({ kind = "Incomplete" })
	print("[WardenKey] assembled: incomplete key, missing core")
	refreshPrompt()
end

local function startAssembly(player: Player?, force: boolean?)
	if not on or not jig or (reasonNot() and not force) or stage ~= "parts" then
		return
	end
	if force then
		for _, piece in Config.Assembly do
			if not held(piece) then
				if pickups[piece] then
					pickups[piece]:Destroy()
					pickups[piece] = nil
				end
				carrier[piece] = player
				setPiece(piece, "Held", player)
			end
		end
	end
	stage = "assembling"
	state:SetAttribute("Stage", stage)
	for _, piece in Config.Assembly do
		carrier[piece] = nil
		setPiece(piece, "Jig")
	end
	showKey({ Blade = true, Seal = true, Chip = true })
	progress = 0
	jamUntil = 0
	state:SetAttribute("Progress", 0)
	local lurePart = jig:FindFirstChild("Lure")
	Brain.setLure(lurePart and { part = lurePart, pull = Config.LurePull, hit = onJigHit })
	Zombies.rush(math.max(1, #Survivors.list())) -- the horde comes for the jig
	news({ kind = "Assembling", by = player and player.DisplayName or "" })
	print(("[WardenKey] assembly started by %s"):format(player and player.Name or "?"))
	gen += 1
	local my = gen
	task.spawn(function()
		local last = os.clock()
		while gen == my and stage == "assembling" do
			task.wait(0.1)
			local t = os.clock()
			local dt = t - last
			last = t
			local why = pausedWhy()
			if why == "" then
				progress = math.min(1, progress + dt / Config.AssembleTime)
			end
			state:SetAttribute("Paused", why)
			state:SetAttribute("Progress", math.floor(progress * 1000) / 1000)
			refreshPrompt()
			if progress >= 1 then
				finishAssembly()
			end
		end
	end)
	refreshPrompt()
end

local function findJig(): Model?
	local m = level.Structure:FindFirstChild("KeyJig", true)
	if m and m:IsA("Model") then
		return m
	end
	-- no jig in the place yet (BuildBlackwell bakes one): build it at the anchor
	return KeyJig.apply(level.Structure, anchor("KeyJig") or KeyJig.FRAME)
end

local function setupJig()
	jig = findJig()
	local spot = jig and jig:FindFirstChild("Prompt")
	if not spot then
		warn("[WardenKey] no key jig")
		return
	end
	if prompt then
		prompt:Destroy()
	end
	local pr = Instance.new("ProximityPrompt")
	pr.Style = Enum.ProximityPromptStyle.Custom
	pr.MaxActivationDistance = 7
	pr.RequiresLineOfSight = false
	pr.KeyboardKeyCode = Enum.KeyCode.E
	pr:SetAttribute("Kind", "KeyJig")
	pr.Parent = spot
	pr.Triggered:Connect(function(player)
		if Survivors.standing(player) and playing() then
			startAssembly(player)
		end
	end)
	DevPrompt.register(pr, function(player)
		startAssembly(player)
	end)
	prompt = pr
	refreshPrompt()
end

local function setupDoor()
	local door = level.Structure:FindFirstChild("VaultDoor", true)
	local host: BasePart? = nil
	for _, p in door and door:GetDescendants() or {} do
		if p:IsA("BasePart") and p.Transparency < 1 and (not host or p.Size.Magnitude > host.Size.Magnitude) then
			host = p
		end
	end
	if not host then
		warn("[WardenKey] no VaultDoor in the map: the door has no prompt")
		return
	end
	-- at chest height on the door's face (the door's middle stands ~11 over the Sub-Level B floor: out of reach)
	local cf, size = (door :: Model):GetBoundingBox()
	local spot = Instance.new("Attachment")
	spot.Name = "VaultPromptSpot"
	spot.Parent = host
	spot.WorldPosition = Vector3.new(host.Position.X, cf.Y - size.Y / 2 + 4.5, host.Position.Z)
	local pr = Instance.new("ProximityPrompt")
	pr.Name = "VaultPrompt"
	pr.Style = Enum.ProximityPromptStyle.Custom
	pr.HoldDuration = 0
	pr.MaxActivationDistance = 10
	pr.RequiresLineOfSight = false
	pr.KeyboardKeyCode = Enum.KeyCode.E
	pr:SetAttribute("Kind", "VaultDoor")
	pr.Parent = spot
	doorPrompt = pr
	refreshDoor()
end

-- ---------------------------------------------------------------- the end

function beginEnding()
	if won then
		return
	end
	won = true
	endsAt = os.clock() + Config.CutsceneTime + Config.EndCardTime
	Brain.setLure(nil)
	for _, p in Players:GetPlayers() do
		-- skippable once seen (saved flag; Studio never saves, so it is always fresh there)
		p:SetAttribute("VaultCutSkip", PlayerData.flag(p, "SeenVaultCut"))
		PlayerData.setFlag(p, "SeenVaultCut")
	end
	state:SetAttribute("CutAt", now() + 0.4)
	Zombies.skipRound() -- the horde is gone; Match ends the run once the cutscene + end card are done (WardenKey.finish)
	print("[WardenKey] the vault door opens: match won")
end

-- Match: the key opened the vault (stop the rounds)
function WardenKey.won(): boolean
	return won
end

-- Match: wait out the cutscene + end card before the results
function WardenKey.finish()
	while os.clock() < endsAt do
		task.wait(0.2)
	end
end

-- Match: everyone fell on `round`. True = play it again (the final round outside hardcore).
function WardenKey.retry(round: number): boolean
	if not on or won or round ~= Config.FinalRound or workspace:GetAttribute("Hardcore") == true then
		return false
	end
	news({ kind = "Retry", round = round })
	print("[WardenKey] the team fell on round " .. round .. ": it restarts")
	return true
end

-- New match (Match.runGame, after Progress.reset): no pieces, the seal back on the Warden's desk, the jig idle.
function WardenKey.reset()
	if not on then
		return
	end
	gen += 1
	won = false
	endsAt = 0
	stage = "parts"
	progress = 0
	Brain.setLure(nil)
	table.clear(carrier)
	for _, m in pickups do
		m:Destroy()
	end
	table.clear(pickups)
	folder:ClearAllChildren()
	if display then
		display:Destroy()
		display = nil
	end
	for _, piece in Config.Parts do
		setPiece(piece, "")
	end
	state:SetAttribute("Stage", stage)
	state:SetAttribute("Progress", 0)
	state:SetAttribute("Paused", "")
	state:SetAttribute("JamAt", nil)
	state:SetAttribute("CutAt", nil)
	local desk = anchor("KeyPart2Spot")
	if desk then
		-- on the middle of the desk under the hook (the easter egg moved the desk: the hook now sits on its edge, by the lamp)
		local at = desk.Position
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Include
		rp.FilterDescendantsInstances = { level.Structure }
		local hit = workspace:Raycast(at + Vector3.new(0, 2.5, 0), Vector3.new(0, -6, 0), rp)
		local prop = hit and hit.Instance.Parent
		if prop and prop:IsA("Model") then
			local cf, size = prop:GetBoundingBox()
			if math.max(size.X, size.Z) < 10 then
				at = Vector3.new(cf.Position.X, at.Y, cf.Position.Z)
			end
		end
		makePickup("Seal", at, 1.3)
	else
		warn("[WardenKey] no KeyPart2Spot anchor: the seal has nowhere to lie")
	end
	refreshPrompt()
end

local function firstPlayer(): Player?
	for _, p in Survivors.list() do
		return p
	end
	return Players:GetPlayers()[1]
end

local function devKey(cmd: string)
	local p = firstPlayer()
	local root = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local piece = cmd:sub(1, 1):upper() .. cmd:sub(2)
	if piece == "Headdoctor" then
		piece = "Chip"
	end
	if Config.Names[piece] then
		if not root then
			return warn("[WardenKey] DevKey: no player")
		end
		carrier[piece] = nil
		setPiece(piece, "")
		makePickup(piece, root.Position + root.CFrame.LookVector * 8)
	elseif cmd == "take" or cmd:match("^take:") then
		local want = cmd:match("^take:(%a+)")
		local best, bestD = nil, math.huge
		for k, m in pickups do
			local d = root and (m:GetPivot().Position - root.Position).Magnitude or 0
			if (not want or k:lower() == want:lower()) and d < bestD then
				best, bestD = k, d
			end
		end
		if p and best then
			pickUp(p, best)
		else
			warn("[WardenKey] DevKey take: nothing lying (or no player)")
		end
	elseif cmd == "parts" then
		for _, k in Config.Assembly do
			if not held(k) and root and p then
				makePickup(k, root.Position + root.CFrame.LookVector * 6)
				pickUp(p, k)
			end
		end
	elseif cmd == "die" then
		if p and root then
			dropCarried(p, root.Position, "DevKey die")
		end
	elseif cmd == "assemble" then
		startAssembly(p, true)
	elseif cmd == "hit" then
		onJigHit(nil :: any)
	elseif cmd == "finish" then
		progress = 1
	elseif cmd == "cutscene" then
		for _, pl in Players:GetPlayers() do
			pl:SetAttribute("VaultCutSkip", true)
		end
		state:SetAttribute("CutAt", now() + 0.4)
	elseif cmd == "win" then
		if stage == "parts" or stage == "assembling" then
			stage = "incomplete"
		end
		completeKey("DevKey win")
	elseif cmd == "reset" then
		WardenKey.reset()
		print("[WardenKey] reset")
	else
		warn("[WardenKey] DevKey: unknown " .. cmd)
	end
end

function WardenKey.start()
	level = workspace.Map.Level1
	on = level:GetAttribute("Map") == "Blackwell"
	state = ReplicatedStorage:FindFirstChild("WardenKey") or Instance.new("Folder")
	state.Name = "WardenKey"
	state:SetAttribute("On", on)
	state.Parent = ReplicatedStorage
	if not on then
		return
	end
	folder = level:FindFirstChild("KeyParts") or Instance.new("Folder")
	folder.Name = "KeyParts"
	folder.Parent = level
	setupJig()
	setupDoor()

	-- the boss code's signal (whichever side starts first makes it)
	local signals = ServerStorage:FindFirstChild("Signals") or Instance.new("Folder")
	signals.Name = "Signals"
	signals.Parent = ServerStorage
	local defeated = signals:FindFirstChild("BossDefeated") or Instance.new("BindableEvent")
	defeated.Name = "BossDefeated"
	defeated.Parent = signals
	defeated.Event:Connect(function(variant, deathCFrame, round)
		local key = tostring(variant):lower():gsub("[%s_%-']", "")
		local pos = if typeof(deathCFrame) == "CFrame" then deathCFrame.Position elseif typeof(deathCFrame) == "Vector3" then deathCFrame else nil
		if key == "patient" then
			Progress.openSeal("BossDefeated Patient")
		elseif Config.Bosses[key] and pos then
			bossDrop(Config.Bosses[key], pos, ("%s (round %s)"):format(tostring(variant), tostring(round)))
		end
	end)
	-- fallback: the last boss of a tier's fight (a named boss's BossDefeated usually got there first: a part drops once)
	Zombies.onBossDown(function(tier, last, pos)
		local piece = Config.Tiers[tier]
		if last and piece and pos then
			task.delay(0.5, bossDrop, piece, pos, "boss tier " .. tier)
		end
	end)

	-- carriers: a death drops what they carried where they fell; leaving drops it too
	local function watch(player: Player)
		player.CharacterAdded:Connect(function(char)
			local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
			if hum then
				hum.Died:Connect(function()
					local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
					dropCarried(player, root and root.Position, "died")
				end)
			end
		end)
	end
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(player)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		dropCarried(player, root and root.Position, "left")
	end)
	workspace:GetAttributeChangedSignal("Power"):Connect(refreshPrompt)
	workspace:GetAttributeChangedSignal("Round"):Connect(refreshPrompt)
	WardenKey.reset()

	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("DevKey"):Connect(function()
			local cmd = workspace:GetAttribute("DevKey")
			if type(cmd) == "string" and cmd ~= "" then
				workspace:SetAttribute("DevKey", nil)
				devKey(cmd:lower())
			end
		end)
	end
end

return WardenKey
