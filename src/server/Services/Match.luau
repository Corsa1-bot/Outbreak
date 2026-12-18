-- Match flow: Match.join spawns you in the map, rounds run until everyone is down, then back to the menu.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Points = require(ReplicatedStorage.Shared.Config.Points)
local Rounds = require(ReplicatedStorage.Shared.Config.Rounds)
local BossConfig = require(ReplicatedStorage.Shared.Config.Boss)
local Levels = require(ReplicatedStorage.Shared.Config.Levels)
local Market = require(ReplicatedStorage.Shared.Config.Market)
local Survival = require(ReplicatedStorage.Shared.Config.Survival)
local Survivors = require(script.Parent.Survivors)
local PlayerData = require(script.Parent.PlayerData)
local Daily = require(script.Parent.Daily)
local Windows = require(script.Parent.Windows)
local Zombies = require(script.Parent.Zombies)
local Combat = require(script.Parent.Combat)
local Upgrades = require(script.Parent.Upgrades)
local Unlocks = require(script.Parent.Unlocks)
local Box = require(script.Parent.Box)
local Bunker = require(script.Parent.Bunker)
local VaultCell = require(script.Parent.VaultCell)
local Progress = require(script.Parent.Progress)
local WardenKey = require(script.Parent.WardenKey)
local Lab = require(script.Parent.Lab) -- Map 3: the objective chain, round 25's breakout, the lift ending
local EndChoice = require(script.Parent.EndChoice) -- every map: the escape / endless vote (an escape = a won run)
local RadioTower = require(script.Parent.RadioTower) -- Map 1: the radio tower parts
local Pickups = require(script.Parent.Pickups) -- Map 2 items (bw-items)
local LightsOut = require(script.Parent.LightsOut) -- Map 2 lights-out rounds (bw-items)
local WardenEgg = require(script.Parent.WardenEgg)
local Sedate = require(script.Parent.Sedate)
local Drops = require(script.Parent.Drops)
local Freeze = require(script.Parent.Freeze)
local SpawnFormation = require(script.Parent.SpawnFormation)
local Restore = require(script.Parent.Restore)
local Revive = require(script.Parent.Revive) -- paid REVIVE: holds the game over while a fallen team can still buy one
local EndGame = require(ReplicatedStorage.Shared.Config.EndGame)

local GAME_OVER_TIME = 8

local Match = {}
local running = false
local slots = {} -- player -> spawn formation slot, in join order (kept for respawns; freed at game over / leave)
local squad = 0 -- players launched together (Match.expect): the first one spawned already knows the formation size
local abandoned = false -- the last survivor left with END GAME: the run ends without the downed beat or a retry

-- the lowest free slot, kept for the whole match
local function slotOf(player): number
	if not slots[player] then
		local used = {}
		for _, s in slots do
			used[s] = true
		end
		local i = 1
		while used[i] do
			i += 1
		end
		slots[player] = i
	end
	return slots[player]
end

local function formationSize(): number
	local n, top = 0, 0
	for _, s in slots do
		n += 1
		top = math.max(top, s)
	end
	return math.max(squad, n, top)
end

local function setState(state: string)
	workspace:SetAttribute("GameState", state)
end

local function spawnPlayer(player)
	local slot = slotOf(player)
	player:SetAttribute("SquadSlot", slot) -- (client UI/TeamBar: teammates' panels in join order)
	player:LoadCharacter()
	local char = player.Character
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	-- co-op formation round the spawn (SpawnFormation): back to back, a triangle, a 2x2 grid
	local spawn = workspace.Map.Level1.PlayerSpawn.CFrame
	char:PivotTo(SpawnFormation.place(spawn, formationSize(), slot, hum.HipHeight + root.Size.Y / 2))
	local regen = char:FindFirstChild("Health")
	if regen then
		regen:Destroy()
	end
	char.ChildAdded:Connect(function(c)
		if c.Name == "Health" and c:IsA("Script") then
			c:Destroy()
		end
	end)
	hum.MaxHealth, hum.Health = 100, 100
	hum.UseJumpPower = false
	hum.JumpHeight = Survival.JumpHeight
	Upgrades.apply(player)
	-- the server sets speed once; after spawn the client owns WalkSpeed (sprint/crouch/crawl, contract)
	hum.WalkSpeed = player:GetAttribute("BaseWalkSpeed") or Survival.WalkSpeed
end

local function roundEvent(data)
	Remotes.get("RoundEvent"):FireAllClients(data)
end

-- Interest upgrade: a cut of your banked points at the start of each round.
local function payInterest(player)
	local rate = Upgrades.stat(player, "Interest")
	if rate > 0 then
		Survivors.addPoints(player, math.min(500, math.floor((player:GetAttribute("Points") or 0) * rate)))
	end
end

-- won = Map 2's vault door opened (Services/WardenKey) or an ESCAPE (Services/EndChoice): the run counts its last round and the results say ESCAPED
local function gameOver(won: boolean?)
	-- run results (the client's death screen reads these attrs when GameState turns GameOver)
	local survived = math.max((workspace:GetAttribute("Round") or 1) - (if won then 0 else 1), 0)
	workspace:SetAttribute("MatchWon", if won then true else nil)
	for _, p in Survivors.list() do
		local money = math.floor((p:GetAttribute("Points") or 0) * Levels.MoneyPerPoint)
		PlayerData.addMoney(p, money)
		p:SetAttribute("RunMoney", money)
		p:SetAttribute("RunRounds", survived)
		task.spawn(PlayerData.save, p)
	end
	setState("GameOver")
	Zombies.clear()
	Drops.reset()
	task.wait(GAME_OVER_TIME)
	for _, p in Survivors.list() do
		Survivors.remove(p)
		p:SetAttribute("SquadSlot", nil)
		if p.Character then
			p.Character:Destroy()
		end
	end
	table.clear(slots)
	squad = 0
	abandoned = false
	workspace:SetAttribute("Round", 0)
	workspace:SetAttribute("Cleared", 0)
	setState("Lobby")
	running = false
end

local function runGame()
	running = true
	Windows.reset()
	Unlocks.reset()
	Bunker.reset()
	VaultCell.reset()
	Progress.reset() -- Map 2: fresh fuse picks, Sub-Level B sealed (after Unlocks.reset)
	WardenKey.reset() -- Map 2: no key parts, the Warden's Seal back on his desk
	Lab.reset() -- Map 3: fresh cell spots, power off, the doors sealed, containment 100%
	RadioTower.reset() -- Map 1: no tower parts, empty sockets
	EndChoice.reset() -- no vote, no endless XP
	Pickups.reset() -- Map 2: patient files out, fresh syringe spots, nobody carrying items
	LightsOut.reset()
	WardenEgg.reset() -- Map 2 easter egg: tapes from the start, the bookcase shut, the Lullaby on its pedestal
	Sedate.reset()
	workspace:SetAttribute("MatchWon", nil)
	Box.reset()
	abandoned = false
	setState("Playing")
	workspace:SetAttribute("Round", 0)
	workspace:SetAttribute("Cleared", 0) -- rounds fully survived (Config/EndGame: an END GAME's ROUNDS SURVIVED)
	Freeze.wait(Rounds.FirstDelay)
	local round = 0
	local again = false -- Map 2: everyone fell on the final round, which starts over (WardenKey.retry)
	while Survivors.anyStanding() or again do
		again = false
		if WardenKey.won() or EndChoice.won() then
			break -- the key opened the vault (or the team escaped) between rounds
		end
		-- a way out queued during the last break (after its upgrade pick): the vote opens now, before the next round
		if round > 0 and EndChoice.atBreak() == "escape" then
			EndChoice.holdEscape() -- the escape sequence plays out; no next round
			continue
		end
		round = (workspace:GetAttribute("DevRound") or round + 1)
		workspace:SetAttribute("DevRound", nil)
		Zombies.resetSkip()
		workspace:SetAttribute("Round", round)
		Windows.newRound()
		Survivors.newRound()
		Drops.newRound()
		Pickups.newRound(round) -- Map 2: syringe top-up, the defibrillator from round 16
		for _, p in Survivors.list() do
			if not Survivors.body(p) then
				spawnPlayer(p)
				Restore.respawned(p) -- starter + knife free; RESTORE LOADOUT offer for anything else lost
			end
			Combat.refill(p)
			payInterest(p)
		end
		local tier = Zombies.bossTier(round)
		local count = Rounds.count(round, #Survivors.list())
		if tier then
			-- boss round: the client shows the BOSS ROUND card instead of the zombie count
			local kind = BossConfig.lineup(tier)[1]
			local titles = BossConfig.kind(kind).Titles
			local title = titles[math.min(tier, #titles)]
			roundEvent({ kind = "Start", round = round, zombies = math.floor(count * BossConfig.HordeMult) + 1, boss = { tier = tier, title = title } })
			Freeze.wait(BossConfig.CardTime)
		else
			roundEvent({ kind = "Start", round = round, zombies = count })
			-- round 1 is the match intro: the big ROUND 1 reveal + the radio line (client UI/RoundIntro)
			Freeze.wait(if round == 1 then Rounds.IntroTime else Rounds.StartTime)
		end
		LightsOut.roundStart(round) -- Map 2: some rounds in the dark
		Lab.roundStart(round) -- Map 3: containment %, clamps, heartbeat, PA, breaches, the giant's state
		Daily.roundStart(round, Survivors.list()) -- (the round's clock starts with the fighting; round 1 = a match played)
		-- (nobody standing but a REVIVE hold running = the round goes on: Services/Revive, "REVIVE TO CONTINUE")
		local function alive()
			return Survivors.anyStanding() or (not abandoned and Revive.holding())
		end
		Zombies.runRound(round, #Survivors.list(), alive, if round == 1 then Rounds.FirstSpawnGap else Rounds.SpawnGap)
		LightsOut.roundEnd() -- before the win check: the vault cutscene never plays in a lights-out dark
		if WardenKey.won() or EndChoice.won() then
			break -- the vault door: the cutscene, then the win (or the escape: Services/EndChoice)
		end
		-- (a REVIVE hold still running when the round's last zombie fell: wait it out; a revive carries on as a survived round)
		if not Survivors.anyStanding() and (abandoned or not Revive.waitHold()) then
			if abandoned then
				break -- nobody left (END GAME): no downed beat, no final-round retry
			end
			-- everyone down or dead: a moment on the downed screen, then game over (a REVIVE hold that ran or was
			-- skipped was that moment already)
			if not Revive.spent() then
				task.wait(Survival.SoloDelay)
			end
			if Survivors.anyStanding() then
				-- a paid REVIVE receipt landed in that beat (Services/Revive honours it until the game over): the round
				-- starts over rather than ending a run someone paid to continue
				Zombies.clear()
				round -= 1
				again = true
				continue
			end
			if WardenKey.retry(round) or Lab.retry(round) then
				-- Map 2's final round (Map 3: round 25) outside hardcore: the field is cleared and the round starts over (the next round's
				-- start revives the downed and respawns the dead, as usual)
				Zombies.clear()
				Drops.reset()
				Freeze.wait(3)
				round -= 1
				again = true
				continue
			end
			break
		end
		if workspace:GetAttribute("DevRound") then
			continue -- jumped (admin /round): straight into the asked round, no banner or upgrade pick
		end
		roundEvent({ kind = "Survived", round = round, boss = tier ~= nil })
		Lab.roundEnd(round) -- Map 3: the heartbeat stops after round 24
		workspace:SetAttribute("Cleared", round)
		for _, p in Survivors.list() do
			PlayerData.addPassXP(p, Market.Pass.XP.Round * EndChoice.xpMult()) -- (ENDLESS rounds pay more: Config/EndChoice)
		end
		Daily.roundEnd(Survivors.list(), round)
		Freeze.wait(Rounds.SurvivedTime)
		-- the round is over: a queued escape / endless vote opens now, never mid-round (user 2026-12-15). ESCAPE = no
		-- upgrade cards and no next round (the heli takes over); ENDLESS = the cards as usual.
		if EndChoice.atBreak() == "escape" then
			EndChoice.holdEscape()
			continue
		end
		Upgrades.offerAll(Survivors.list(), round)
		Freeze.wait(Rounds.ChosenTime)
	end
	local won = WardenKey.won() or EndChoice.won()
	if WardenKey.won() then
		WardenKey.finish() -- the vault cutscene + TO BE CONTINUED card play out first
	elseif Lab.won() then
		Lab.finish() -- Map 3: the lift ride + the sunrise card play out first
	elseif won then
		EndChoice.finish()
	end
	gameOver(won)
end

-- Called by Launch (Studio PLAY, or a game server once the squad is in). True if the player joined.
function Match.join(player): boolean
	if not player:GetAttribute("Loaded") or Survivors.isPlaying(player) then
		return false
	end
	if workspace:GetAttribute("GameState") == "GameOver" or abandoned then
		return false -- (abandoned: the run everyone left is still winding down to its game over)
	end
	Survivors.add(player)
	Upgrades.reset(player)
	player:SetAttribute("Points", Points.Start)
	for _, stat in { "RunKills", "RunHeadshots", "RunPoints", "RunRounds", "RunMoney", "RunGain" } do
		player:SetAttribute(stat, 0)
	end
	player:SetAttribute("RunEnded", nil)
	Combat.loadout(player)
	Restore.reset(player)
	spawnPlayer(player)
	if not running then
		task.spawn(runGame)
	end
	return true
end

-- END GAME (settings panel, UI/EndGame -> Services/Session): the player's run ends now, as a death would, never better
-- (Config/EndGame.terms: the unspent starting points don't bank). Solo = the match ends; co-op = they leave, the team
-- plays on. Player attr RunEnded = true puts up their results (UI/DeathScreen). Returns ok, others still playing.
function Match.endEarly(player): (boolean, boolean)
	if not running or workspace:GetAttribute("GameState") ~= "Playing" or not Survivors.isPlaying(player)
		or WardenKey.won() or EndChoice.won() then -- (the vault cutscene / the escape: the run is already won)
		return false, false
	end
	local t = EndGame.terms(player:GetAttribute("Points") or 0, player:GetAttribute("RunGain") or 0,
		workspace:GetAttribute("Round") or 0, workspace:GetAttribute("Cleared") or 0, PlayerData.xpMult(player))
	PlayerData.addMoney(player, t.money)
	player:SetAttribute("RunMoney", t.money)
	player:SetAttribute("RunRounds", t.rounds)
	task.spawn(PlayerData.save, player)
	Survivors.remove(player)
	Upgrades.drop(player)
	slots[player] = nil
	player:SetAttribute("SquadSlot", nil)
	player:SetAttribute("Downed", false)
	player:SetAttribute("BeingRevived", false)
	player:SetAttribute("RunEnded", true)
	if player.Character then
		player.Character:Destroy()
	end
	local others = #Survivors.list() > 0
	if not others then
		abandoned = true
		Zombies.skipRound() -- the round loop sees nobody standing and ends the run
	end
	print(("[Match] %s ended the game at round %d: +$%d banked (%d pts), %d rounds survived, %s"):format(
		player.Name, t.round, t.money, t.points, t.rounds, if others then "the team plays on" else "match over"))
	return true, others
end

-- Services/Revive: a dead player back in the match (a fresh body at the formation spot; Revive moves it after)
function Match.respawn(player)
	spawnPlayer(player)
end

-- Launch: `n` players are joining together; the formation is sized for all of them from the first spawn.
function Match.expect(n: number)
	squad = math.max(squad, n)
end

-- Admin: end the current round (zombies and drops cleared) and start round n. False if no match is on.
function Match.jumpTo(n: number): boolean
	if not running or workspace:GetAttribute("GameState") ~= "Playing" then
		return false
	end
	workspace:SetAttribute("DevRound", n)
	return true
end

function Match.start()
	Players.CharacterAutoLoads = false
	Players.PlayerRemoving:Connect(function(p)
		slots[p] = nil
	end)
	-- Workspace attr DevRound = n (Studio command bar, or the admin /round command via Match.jumpTo)
	workspace:GetAttributeChangedSignal("DevRound"):Connect(function()
		if workspace:GetAttribute("DevRound") and running then
			Zombies.skipRound()
			Drops.reset()
		end
	end)
	setState("Lobby")
	workspace:SetAttribute("Round", 0)
	workspace:SetAttribute("ZombiesLeft", 0)
end

return Match
