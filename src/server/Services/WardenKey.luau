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
--   The 4th part = the key is whole (user 2026-12-17, the vault ending, assets/design/VaultEnding/SHOTLIST.md; order
--     changed 2026-12-18: "the key needs to be put in first BEFORE the screen comes up"): Stage "ready" at once, the
--     vault door says INSERT THE WARDEN'S KEY (HUD: take it to the vault; the keyhole glows, client World/VaultCutscene).
--     The first player to use it starts Stage "cycling" (CycleAt, CutBy = that player = the cutscene's eyes): HoldTime s
--     of the door drawing its bolts while a horde pours in (Config.Hold). Then Stage "choice": the ESCAPE / ENDLESS
--     vote (Services/EndChoice, the horde frozen). ESCAPE -> the door blasts open for everyone (CutAt, CutFrom = how far
--     in it starts), the walk into Map 3 (client World/VaultEnding), the card, then Match ends the run as a WIN.
--     ENDLESS -> Stage "endless", attr Endless, the door stays shut and the match goes on.
--   The vault door (map prop VaultDoor, back of Sub-Level B) carries a prompt that says what opens it (user 2026-12-13):
--     "NEEDS THE WARDEN'S KEY" / "KEY PARTS n/4", Kind "VaultDoor" (client World/Progress: a locked rattle + toast on E);
--     off once the key is whole (the cutscene opens it).
--   Dying on round FinalRound restarts it (Match asks WardenKey.retry); workspace attr Hardcore = true: game over.
-- State for late joiners: ReplicatedStorage.WardenKey attrs: <Piece> = "" | "World" | "Have", <Piece>By (finder's name),
-- <Piece>Id (UserId), Stage = "parts" | "full" | "ready" | "cycling" | "choice" | "endless", Endless, CycleAt, CutBy (UserId),
-- CutAt (server time), CutFrom (s into the cutscene). News: remote WardenKey { kind = "Loot" | "Found" |
-- "Full" | "Retry", piece?, by?, n? }.
-- Studio hook: workspace attr DevKey = "blade" | "seal" | "chip" | "core" (drop it 8 studs in front of player 1, the boss
-- drop path) | "take[:Piece]" (player 1 picks up the nearest / named lying piece, the real path) | "parts" (blade, seal,
-- chip dropped + taken) | "cutscene" (the cutscene only, the match goes on) | "win" (all four in: the vote queues) |
-- "ready" (all four in, the vote skipped: INSERT is live) | "insert" (player 1 inserts the key: the hold-out) |
-- "end" (the cutscene + the real win now) | "reset". A pickup with DevPrompt = "KeyBlade" (etc).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config.WardenKey)
local KeyParts = require(ReplicatedStorage.Shared.Modules.KeyParts)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Survivors = require(script.Parent.Survivors)
local Daily = require(script.Parent.Daily)
local Zombies = require(script.Parent.Zombies)
local Progress = require(script.Parent.Progress)
local PlayerData = require(script.Parent.PlayerData)
local DevPrompt = require(script.Parent.DevPrompt)
local BossLoot = require(script.Parent.BossLoot)
local EndChoice = require(script.Parent.EndChoice)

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
local gen = 0 -- a new match / reset stops a hold-out's timers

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

local pickUp -- (below; prompts call it)
local refreshDoor

-- a glowing pickup: the piece turning over the spot (client spins it + hums), a light pillar, motes, a warm light pool
-- (the look + placement are shared with Map 1's tower parts: Services/BossLoot)
local function makePickup(piece: string, pos: Vector3, height: number?)
	if pickups[piece] then
		pickups[piece]:Destroy()
		pickups[piece] = nil
	end
	local h = height or Config.PickupHeight
	local m = KeyParts.build(piece, Config.PickupScale[piece])
	m.Name = "Key" .. piece
	m:SetAttribute("Piece", piece)
	local ground = BossLoot.place(level, m, pos, h)
	local pr = BossLoot.dress(m, h, KeyParts.GLOW, {
		action = "PICK UP " .. Config.Names[piece], object = "WARDEN'S KEY", kind = "KeyPart", reach = Config.PickupReach,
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
	print(("[WardenKey] %s lies at %s"):format(piece, tostring(ground)))
end

local beginEnding -- (below)
local ready, insert -- (below: the vote and the door prompt call them)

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
	-- (user 2026-12-18: "the key needs to be put in first BEFORE the screen comes up"): the door takes the key at once;
	-- the ESCAPE / ENDLESS vote comes after the hold-out (insert -> choose)
	ready("the key is whole")
end

-- ESCAPE: the door takes the key
function ready(why: string)
	if stage ~= "full" then
		return
	end
	stage = "ready"
	state:SetAttribute("Stage", stage)
	state:SetAttribute("ChoiceWait", nil)
	news({ kind = "Ready" })
	refreshDoor()
	print("[WardenKey] the key goes down to the vault: " .. why)
end

local function standingPov(first: Player?): Player?
	if first and first.Parent and Survivors.standing(first) then
		return first
	end
	for _, p in Survivors.list() do
		if Survivors.standing(p) then
			return p
		end
	end
	return nil
end

-- the door has drawn its bolts: ESCAPE = the door blasts open (the cutscene, then the win), ENDLESS = it stays shut and
-- the match goes on. The horde holds still while the screen is up (EndChoice).
local function choose(player: Player)
	stage = "choice"
	state:SetAttribute("Stage", stage)
	local function escape()
		local pov = standingPov(player)
		if not pov then
			return -- everyone is down: Match ends the run as a loss
		end
		state:SetAttribute("CutBy", pov.UserId)
		beginEnding(Config.CutFrom)
	end
	if not EndChoice.open({
		map = "Blackwell",
		title = "THE VAULT IS UNLOCKED",
		escapeLabel = "OPEN THE VAULT",
		escapeDesc = "BLAST THE VAULT OPEN AND END THE RUN",
		endlessDesc = "KEEP FIGHTING FOR MORE XP",
		onEscape = escape,
		onEndless = function()
			stage = "endless"
			state:SetAttribute("Stage", stage)
			state:SetAttribute("Endless", true)
			print("[WardenKey] ENDLESS: the vault stays shut")
		end,
	}) then
		escape() -- (no vote to hold: an ENDLESS earlier this match, or the choice is busy)
	end
end

-- the key goes in: the door draws its bolts for HoldTime s while the horde comes (the final stand), then the vote
function insert(player: Player)
	if stage ~= "ready" or won or not Survivors.standing(player) or not playing() then
		return
	end
	stage = "cycling"
	gen += 1
	local my = gen
	state:SetAttribute("Stage", stage)
	state:SetAttribute("CutBy", player.UserId)
	state:SetAttribute("CycleAt", now() + 0.2)
	refreshDoor()
	news({ kind = "Insert", by = player.DisplayName })
	local h = Config.Hold
	local n = h.Base + h.PerPlayer * #Survivors.list()
	print(("[WardenKey] %s turns the key: %d s hold-out, %d zombies"):format(player.Name, Config.HoldTime, n))
	Zombies.extra(n, h.Gap)
	task.delay(Config.HoldTime * 0.5, function()
		if my == gen and stage == "cycling" and playing() then
			Zombies.extra(math.ceil(n * h.Second), h.Gap)
		end
	end)
	task.delay(Config.HoldTime, function()
		if my ~= gen or stage ~= "cycling" or not playing() then
			return
		end
		if not standingPov(player) then
			return -- everyone is down: Match ends the run as a loss
		end
		choose(player)
	end)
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
	doorPrompt.Enabled = stage == "parts" or stage == "ready"
	local open = stage == "ready"
	doorPrompt.ObjectText = if open then "THE VAULT" else ("KEY PARTS %d/%d"):format(secured(), #Config.Parts)
	doorPrompt.HoldDuration = if open then 0.8 else 0
	doorPrompt:SetAttribute("Open", open) -- (client World/Progress: no locked rattle)
	local label = if open then "INSERT THE WARDEN'S KEY" else "NEEDS THE WARDEN'S KEY"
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
	pr.Triggered:Connect(function(who)
		insert(who)
	end)
	doorPrompt = pr
	refreshDoor()
end

-- ---------------------------------------------------------------- the end

function beginEnding(from: number?)
	if won then
		return
	end
	won = true
	EndChoice.win() -- (ends an ESCAPE's hold; Match sees WardenKey.won first and waits out the cutscene)
	state:SetAttribute("CutFrom", from or 0)
	-- the door, then the walk into Map 3 (client World/VaultEnding, Config.WalkInTime), then the card
	endsAt = os.clock() + Config.CutsceneTime - (from or 0) + Config.WalkInTime + Config.EndCardTime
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
-- admin /key (user 2026-12-18: "get all parts for warden key"): every piece in, found by the admin, through the real
-- completeKey path, so the ESCAPE / ENDLESS vote opens at the round's break as in a real run. false + why if it can't.
function WardenKey.giveAll(player: Player): (boolean, string?)
	if not on then
		return false, "No Warden's Key on this map (Blackwell only)"
	elseif workspace:GetAttribute("GameState") ~= "Playing" then
		return false, "No match running"
	elseif stage ~= "parts" then
		return false, "The key is already whole"
	end
	for _, k in Config.Parts do
		if pickups[k] then
			pickups[k]:Destroy()
			pickups[k] = nil
		end
		if not have(k) then
			setPiece(k, "Have", player)
		end
	end
	completeKey("admin /key by " .. player.Name)
	return true
end

function WardenKey.on(): boolean
	return on
end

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
	gen += 1
	stage = "parts"
	for _, a in { "ChoiceWait", "Endless", "CycleAt", "CutBy", "CutFrom" } do
		state:SetAttribute(a, nil)
	end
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
	elseif cmd == "ready" or cmd == "insert" then
		for _, k in Config.Parts do
			if not have(k) then
				setPiece(k, "Have", p)
			end
		end
		stage = if stage == "parts" then "full" else stage
		ready("DevKey " .. cmd)
		if cmd == "insert" and p then
			insert(p)
		end
	elseif cmd == "end" then
		beginEnding()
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
	BossLoot.defeated().Event:Connect(function(variant, deathCFrame, round)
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
