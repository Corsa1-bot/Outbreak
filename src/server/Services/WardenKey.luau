-- Map 2 (Blackwell) exit: the Warden's Key, PDF page 3 (Config/WardenKey; client World/WardenKey, UI/KeyTracker,
-- World/VaultCutscene; models Shared/Modules/KeyParts). Only on a map with Level1 attr Map = "Blackwell".
--   Parts: Key Blade (round 5 boss), Warden's Seal (on the Warden's desk, office behind the power doors), Keycard Chip
--     (round 10 boss), Key Core (round 20 boss). Boss drops come from ServerStorage.Signals.BossDefeated
--     (variantName, deathCFrame, round), a BindableEvent made here or by the boss code, whichever starts first
--     ("Patient" opens Sub-Level B through Progress.openSeal); with no named boss the last kill of tier 1 / 2 / 4
--     drops them (Zombies.onBossDown). A part drops once a match.
--   A drop is a glowing pickup at the spot (the piece built from Parts, a light pillar, a hum: client World/WardenKey),
--     prompt "PICK UP KEY BLADE". A checklist, not a craft (user 2026-12-13: the Key Jig + its 45 s defence were cut as a
--     "boring step"): a part picked up counts for the whole team at once and for good (never carried, never re-dropped
--     on a death or a leave), in any order; the HUD ticks it off (UI/KeyTracker).
--   The 4th part = the key is whole straight away: the vault door cutscene for everyone (CutAt), then Match ends the run
--     as a WIN ("TO BE CONTINUED", lobby).
--   The vault door (map prop VaultDoor, back of Sub-Level B) carries a prompt that says what opens it (user 2026-12-13):
--     "NEEDS THE WARDEN'S KEY" / "KEY PARTS n/4", Kind "VaultDoor" (client World/Progress: a locked rattle + toast on E);
--     off once the key is whole (the cutscene opens it).
--   Dying on round FinalRound restarts it (Match asks WardenKey.retry); workspace attr Hardcore = true: game over.
-- State for late joiners: ReplicatedStorage.WardenKey attrs: <Piece> = "" | "World" | "Have", <Piece>By (finder's name),
-- <Piece>Id (UserId), Stage = "parts" | "full", CutAt (server time). News: remote WardenKey { kind = "Loot" | "Found" |
-- "Full" | "Retry", piece?, by?, n? }.
-- Studio hook: workspace attr DevKey = "blade" | "seal" | "chip" | "core" (drop it 8 studs in front of player 1, the boss
-- drop path) | "take[:Piece]" (player 1 picks up the nearest / named lying piece, the real path) | "parts" (blade, seal,
-- chip dropped + taken) | "cutscene" (the cutscene only, the match goes on) | "win" (all four in: cutscene + the real
-- win) | "reset". A pickup with DevPrompt = "KeyBlade" (etc).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.Config.WardenKey)
local KeyParts = require(ReplicatedStorage.Shared.Modules.KeyParts)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Survivors = require(script.Parent.Survivors)
local Daily = require(script.Parent.Daily)
local Zombies = require(script.Parent.Zombies)
local Progress = require(script.Parent.Progress)
local PlayerData = require(script.Parent.PlayerData)
local DevPrompt = require(script.Parent.DevPrompt)

local SHAFT = "rbxassetid://80374982610574" -- library light shaft (lessons/vfx)
local MOTE = "rbxasset://textures/particles/sparkles_main.dds"

local WardenKey = {}
local on = false
local level: Model
local state: Folder -- ReplicatedStorage.WardenKey
local folder: Folder -- Level1.KeyParts: the live pickups
local pickups = {} -- [piece] = Model lying in the world
local doorPrompt: ProximityPrompt? -- on the vault door: what it needs
local stage = "parts"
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

local function have(piece: string): boolean
	return state:GetAttribute(piece) == "Have"
end

-- pieces the team has ticked off
local function secured(): number
	local n = 0
	for _, piece in Config.Parts do
		if have(piece) then
			n += 1
		end
	end
	return n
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
local refreshDoor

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

local beginEnding -- (below)

-- the 4th part is in: the key is whole
local function completeKey(why: string)
	if stage == "full" then
		return
	end
	stage = "full"
	state:SetAttribute("Stage", stage)
	news({ kind = "Full" })
	print("[WardenKey] the key is whole: " .. why)
	refreshDoor()
	beginEnding()
end

function pickUp(player: Player, piece: string)
	if not on or not pickups[piece] or not Survivors.standing(player) or not playing() then
		return
	end
	pickups[piece]:Destroy()
	pickups[piece] = nil
	setPiece(piece, "Have", player)
	Daily.team("KeyPart", Survivors.list())
	local n = secured()
	news({ kind = "Found", piece = piece, by = player.DisplayName, n = n })
	print(("[WardenKey] %s picked up by %s (%d/4)"):format(piece, player.Name, n))
	refreshDoor()
	if n >= #Config.Parts then
		task.delay(1.2, function() -- a beat for the tick + toast before the cutscene takes the camera
			if stage == "parts" and secured() >= #Config.Parts then
				completeKey("last part picked up by " .. player.Name)
			end
		end)
	end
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

-- the vault door's prompt: the info line (ObjectText) first, then the Label whose change redraws it (UI/ActionPrompt)
function refreshDoor()
	if not doorPrompt then
		return
	end
	doorPrompt.Enabled = stage ~= "full"
	doorPrompt.ObjectText = ("KEY PARTS %d/%d"):format(secured(), #Config.Parts)
	local label = "NEEDS THE WARDEN'S KEY"
	doorPrompt.ActionText = label
	doorPrompt:SetAttribute("Label", label)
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
-- would a fall on `round` restart it? (Services/Revive: no paid revive hold then; Match asks retry)
function WardenKey.canRetry(round: number): boolean
	return on and not won and round == Config.FinalRound and workspace:GetAttribute("Hardcore") ~= true
end

function WardenKey.retry(round: number): boolean
	if not WardenKey.canRetry(round) then
		return false
	end
	news({ kind = "Retry", round = round })
	print("[WardenKey] the team fell on round " .. round .. ": it restarts")
	return true
end

-- New match (Match.runGame, after Progress.reset): no pieces, the seal back on the Warden's desk.
function WardenKey.reset()
	if not on then
		return
	end
	won = false
	endsAt = 0
	stage = "parts"
	for _, m in pickups do
		m:Destroy()
	end
	table.clear(pickups)
	folder:ClearAllChildren()
	for _, piece in Config.Parts do
		setPiece(piece, "")
	end
	state:SetAttribute("Stage", stage)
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
	refreshDoor()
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
		for _, k in { "Blade", "Seal", "Chip" } do
			if not have(k) and root and p then
				makePickup(k, root.Position + root.CFrame.LookVector * 6)
				pickUp(p, k)
			end
		end
	elseif cmd == "cutscene" then
		for _, pl in Players:GetPlayers() do
			pl:SetAttribute("VaultCutSkip", true)
		end
		state:SetAttribute("CutAt", now() + 0.4)
	elseif cmd == "win" then
		for _, k in Config.Parts do
			if pickups[k] then
				pickups[k]:Destroy()
				pickups[k] = nil
			end
			if not have(k) then
				setPiece(k, "Have", p)
			end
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
