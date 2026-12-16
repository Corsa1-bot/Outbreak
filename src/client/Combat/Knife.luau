-- Knife: slash with a short lunge toward the zombie in front, then a sphere cast -> Knife remote.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local KnifeSlot = require(ReplicatedStorage.Shared.Modules.KnifeSlot)
local Net = require(script.Parent.Parent.Net)
local Viewmodel = require(script.Parent.Viewmodel)
local Movement = require(script.Parent.Movement)
local MeleeMoves = require(script.Parent.MeleeMoves)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local MeleeCam = require(script.Parent.MeleeCam)
local Fx = require(script.Parent.Parent.FX.Fx)
local Impact = require(script.Parent.Parent.FX.Impact)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local AimPart = require(script.Parent.AimPart)
local Zombies = require(ReplicatedStorage.Shared.Modules.Zombies)
local Ragdolls = require(script.Parent.Parent.World.Ragdolls)

local player = Players.LocalPlayer
local STOP_SHORT = 2.5
local cfg = KnifeSlot.cfg(player) -- the slot-3 knife's stats follow StartKnife (Knife / Karambit / Hawk)

local Knife = {}
local last = -math.huge
local side = -1
local combo = 0
local lastEnd = -math.huge -- the knife slot's combo starts over unless the next click comes within COMBO_RESET of the last
local COMBO_RESET = 0.35 -- swing's end (user 2026-11-30: "the full 2 swings ... only if in continuous swing"; as Melee / Combat)
-- each knife-slot pick sounds like itself (Config/Sounds): the trench knife's light flick and stab, the tomahawk's
-- thicker swish and wet hack
local PICK = {
	Karambit = { whoosh = "MeleeWhooshLight", hit = "MeleeHitStab", punch = "KnuckPunch" }, -- the Knuckler's sounds, kept
	Hawk = { whoosh = "HawkWhoosh", hit = "HawkHit", layer = "GoreSplat" },
}

-- the plain knife's own two-swing combo (user refs 2026-11-30: a smooth swing right across the screen out the bottom
-- right, then a slash down to the bottom left; MeleeMoves KnifeSwing1/2). Client feel only: Time / Hit keep the knife's
-- Swing 0.5 / HitDelay 0.17, and its own "Swing" cue (the default knife's sounds stay)
-- 2026-12-01 (user: "swift", "clunky going back into its default position before slicing again"): the cut lands at
-- ~0.12-0.16 s and each move outlasts the 0.42 s Cooldown, so the next slash starts during the return and blends out of
-- it (Viewmodel play: from = the current pose) instead of settling at the hold first
local KNIFE_MOVES = { { Name = "KnifeSwing1", Time = 0.55, Hit = 0.12 }, { Name = "KnifeSwing2", Time = 0.58, Hit = 0.157 } }
local BUFFER = 0.2 -- a click this close to the cooldown's end is kept and swung the moment it ends (no lost clicks)
local queued = false

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.CollisionGroup = "Shot" -- also hits the boss's Ghost-group body (Services/Physics)

-- Studio test hook: LocalPlayer attr DevSlash = CFrame slashes once as if the camera were there (tools/tests)
local devCam: CFrame? = nil
local function camera(): CFrame
	return devCam or workspace.CurrentCamera.CFrame
end

local function target(root)
	local folder = workspace:FindFirstChild("Zombies")
	if not folder then
		return nil
	end
	local look = camera().LookVector
	local best, bestDist = nil, cfg.Range
	for _, zombie in folder:GetChildren() do
		local humanoid = zombie:FindFirstChildOfClass("Humanoid")
		local part = zombie:FindFirstChild("HumanoidRootPart")
		if humanoid and humanoid.Health > 0 and part then
			local offset = part.Position - root.Position
			local dist = offset.Magnitude
			if dist < bestDist and offset.Unit:Dot(look) > 0.55 then
				best, bestDist = part, dist
			end
		end
	end
	return best
end

local function lunge(root, goal)
	local flat = (goal.Position - root.Position) * Vector3.new(1, 0, 1)
	local distance = math.min(cfg.Lunge, flat.Magnitude - STOP_SHORT)
	if distance <= 0.05 then
		return
	end
	local dir = flat.Unit
	params.FilterDescendantsInstances = { player.Character, workspace.CurrentCamera, Fx.folder, workspace:FindFirstChild("Zombies") }
	local wall = workspace:Raycast(root.Position, dir * (distance + 1), params)
	if wall then
		distance = math.min(distance, wall.Distance - 1)
	end
	if distance <= 0.05 then
		return
	end
	local moved = 0
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		local step = math.min(distance - moved, distance * dt / cfg.LungeTime)
		moved += step
		if root.Parent then
			root.CFrame += dir * step
		end
		if moved >= distance - 1e-3 or not root.Parent then
			conn:Disconnect()
		end
	end)
end

-- Inspect / flourish (the Karambit in the knife slot, user 2026-11-30): the user's video, one cycle (MeleeMoves.inspectSpin)
local INSPECT_TIME = 3.8 * 1.35 -- the video's cycle, slowed (user 2026-11-30: "just slow it down")
function Knife.inspect()
	if KnifeSlot.key(player) ~= "Karambit" then
		return
	end
	if Viewmodel.inspect("KarambitInspect", INSPECT_TIME) then
		local keys = MeleeCam.keys.KarambitInspect
		if keys then
			FirstPerson.path(function(u)
				return MeleeCam.sample(keys, u)
			end, INSPECT_TIME)
		end
	end
end

local lastMove = nil
function Knife.slash()
	local now = os.clock()
	if Movement.stowed or KnifeSlot.inVault(player, "Knife") then
		return
	end
	cfg = KnifeSlot.cfg(player)
	-- a pick's next swing waits until the last one has left the screen (MeleeMoves.OFF), never cutting a swing off
	-- before it lands (user 2026-12-01, Karambit spam: the hook was cut short by the next click at the 0.42 s Cooldown)
	local gap = cfg.Cooldown
	local off = cfg.Moves and lastMove and MeleeMoves.OFF[lastMove.Name]
	if off then
		gap = math.max(gap, off.u * lastMove.Time)
	end
	if now - last < gap then
		local wait = gap - (now - last)
		if wait <= BUFFER and not queued then
			queued = true
			task.delay(wait + 0.005, function()
				queued = false
				Knife.slash()
			end)
		end
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	last = now
	side = -side
	-- knife-slot picks (Karambit / Hawk) swing their own moves in turn (MeleeMoves), with their own sounds (PICK)
	local moves = cfg.Moves or (cfg.Name == "Knife" and KNIFE_MOVES) or nil
	-- the plain knife's two swings start over unless clicked in a run (user 2026-11-30); the picks with a moveset (Hawk,
	-- Karambit) cycle as a pattern and never start over (user 2026-12-01: "shouldnt reset moves")
	if not cfg.Moves and (now - lastEnd > COMBO_RESET or not Viewmodel.knifeOut()) then
		combo = 0 -- a quick-knife from a gun always opens with the first swing
	end
	local move = moves and moves[(combo % #moves) + 1]
	combo += 1
	lastMove = move
	lastEnd = now + (move and move.Time or cfg.Swing)
	local hitDelay = move and move.Hit or cfg.HitDelay
	local plain = cfg.Name == "Knife"
	Viewmodel.slash(move and move.Time or cfg.Swing, move and 1 or side, move and move.Name, plain, move and move.Hit)
	if move and not plain then
		task.delay(math.max(0, hitDelay - 0.08), Sfx.play, (PICK[cfg.Name] or PICK.Karambit).whoosh)
	end
	-- the view moves with a keyed move (MeleeCam: Hawk, Karambit); else a tiny wind-up pull, then the arc's punch
	local camKeys = move and MeleeCam.keys[move.Name]
	if camKeys then
		local long = MeleeMoves.length(move.Time, move.Hit)
		FirstPerson.path(function(u)
			return MeleeCam.sample(camKeys, MeleeMoves.at(u * long, move.Time, move.Hit))
		end, long)
	else
		FirstPerson.kick(0.5, -0.8 * side, 1.2 * side)
	end

	local goal = target(root)
	if goal then
		task.delay(math.max(0, hitDelay - cfg.LungeTime), lunge, root, goal)
	end

	task.delay(hitDelay, function()
		FirstPerson.kick(-1.4, 2.6 * side, -4 * side)
		local cam = camera()
		params.FilterDescendantsInstances = { player.Character, workspace.CurrentCamera, Fx.folder }
		local reach = cam.LookVector * cfg.Range * (player:GetAttribute("KnifeRangeMult") or 1)
		local result = workspace:Spherecast(cam.Position, 0.9, reach, params)
		if result and not Zombies.modelOf(result.Instance) then
			-- the fat sphere caught a window/door frame next to the zombie: a thin ray through the gap, then the
			-- lunge target if nothing solid stands between us
			local ray = workspace:Raycast(cam.Position, reach, params)
			if ray and Zombies.modelOf(ray.Instance) then
				result = ray
			elseif goal and goal.Parent then
				local to = goal.Position - cam.Position
				local block = workspace:Raycast(cam.Position, to, params)
				if not block or Zombies.modelOf(block.Instance) or block.Distance > to.Magnitude - 1 then
					result = nil
				end
			end
		end
		local hit = result and result.Instance or (goal and goal.Parent and goal)
		local pos = result and result.Position or (hit and hit.Position)
		-- the fat sphere touches whatever reaches out first (an arm, the invisible root): cut the body box the
		-- crosshair is on instead, so aiming at the head takes the head (main-slot melee does the same)
		local model = hit and Zombies.modelOf(hit)
		if model then
			local best, at = AimPart.pick(model, cam, reach.Magnitude + 2.5)
			if best and best ~= hit then
				hit, pos = best, at
			end
		end
		Net.fire("Knife", hit, pos)
		Ragdolls.knife(cfg, hit, pos, root.Position) -- a kill goes limp this frame (World/Ragdolls)
		if result then
			Impact.hit(result, true, cam.LookVector, KnifeSlot.key(player))
		end
		if hit and Zombies.modelOf(hit) then
			if move then
				-- the picks (Karambit / Hawk) sound like themselves, with the zombie's pain on top (the default knife below
				-- keeps its own sound, user 2026-11-28)
				local pick = PICK[cfg.Name] or PICK.Karambit
				local s = move.Punch and pick.punch and Sfx.play(pick.punch)
				if not s then
					Sfx.play(move.Punch and "MeleePunch" or pick.hit)
				end
				if pick.layer then
					Sfx.play(pick.layer)
				end
				if hit.Name == "Head" then
					Sfx.play("MeleeHead")
				end
				Viewmodel.hitstop(0.045)
			else
				Sfx.play("KnifeHit")
			end
			FirstPerson.kick(-1.6, 0.6 * side, -1.5 * side)
		elseif move then
			Sfx.play("MeleeMiss")
		end
	end)
end

if RunService:IsStudio() then
	-- Studio only: LocalPlayer attr DevInspect = true plays the inspect (checks without a key press)
	player:GetAttributeChangedSignal("DevInspect"):Connect(function()
		if player:GetAttribute("DevInspect") == true then
			player:SetAttribute("DevInspect", nil)
			Knife.inspect()
		end
	end)
	player:GetAttributeChangedSignal("DevSlash"):Connect(function()
		local cf = player:GetAttribute("DevSlash")
		if typeof(cf) ~= "CFrame" then
			return
		end
		player:SetAttribute("DevSlash", nil)
		devCam, last = cf, -math.huge
		Knife.slash()
		task.delay(cfg.HitDelay + 0.05, function()
			if devCam == cf then
				devCam = nil
			end
		end)
	end)
end

return Knife
