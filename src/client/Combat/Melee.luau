-- Main-slot melee (Config/Weapons Melee: Tsukiyo, Firebreak, Ripsaw). A swing finds up to Hits zombies inside its
-- arc (Range from the eye, Arc half-angle, a clear line to each) and sends them on the Knife remote as
-- (hits, nil, name, move); the server checks every one (Services/Combat onMelee). Swings follow cfg.Moves in turn
-- (MeleeMoves poses, whoosh before contact, hit-stop + kick on contact, a miss tail otherwise) and keep coming while
-- the button is held. Hold weapons (Ripsaw) grind at Cooldown ticks while held and the tank has fuel; its engine idles
-- while it is out and revs while held.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CollectionService = game:GetService("CollectionService")
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Net = require(script.Parent.Parent.Net)
local Viewmodel = require(script.Parent.Viewmodel)
local Movement = require(script.Parent.Movement)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local MeleeCam = require(script.Parent.MeleeCam)
local MeleeMoves = require(script.Parent.MeleeMoves)
local Fx = require(script.Parent.Parent.FX.Fx)
local Impact = require(script.Parent.Parent.FX.Impact)
local Sfx = require(script.Parent.Parent.FX.Sfx)
local AimPart = require(script.Parent.AimPart)
local Zombies = require(ReplicatedStorage.Shared.Modules.Zombies)
local Ragdolls = require(script.Parent.Parent.World.Ragdolls)

local player = Players.LocalPlayer
local STOP_SHORT = 2.5

local Melee = { held = false }
local last = -math.huge
local side = -1
local name, cfg
local combo, lastEnd = 0, -math.huge -- which of cfg.Moves comes next (a pattern: never starts over, only on equip)

-- per weapon sounds (Config/Sounds; melee sound pass 2026-11-28: each melee its own whoosh, flesh hit, head / lodge
-- hit, a layer under it, and the old shared sound as a fallback) + camera kick scale. A swing into a wall hits the wall
-- (metal / wood by material) instead of whiffing. No pain vocal on hits (user 2026-11-28): the zombies' own voices do it.
local FEEL = {
	Tsukiyo = { whoosh = "TsukiWhistle", hit = "TsukiSlice", head = "TsukiLodge", layer = "GoreSplat", kick = 1,
		old = { whoosh = "MeleeWhooshBlade", hit = "MeleeHitBlade" } },
	Firebreak = { whoosh = "FirebreakWhoosh", hit = "FirebreakHit", head = "FirebreakHead", layer = "BoneCrack", kick = 1.8,
		old = { whoosh = "MeleeWhooshHeavy", hit = "MeleeHitHeavy" } },
	Ripsaw = { hit = "RipGrind", layer = "RipsawHit", kick = 0.2, old = { hit = "RipsawHit" } }, -- its swing is the engine
}
local HARD_METAL = { [Enum.Material.Metal] = true, [Enum.Material.DiamondPlate] = true, [Enum.Material.CorrodedMetal] = true, [Enum.Material.Foil] = true }

-- play a melee sound, falling back to the older shared one while a new one isn't in Config/Sounds
local function sound(feel, key, at)
	local s = feel[key] and Sfx.play(feel[key], at)
	if not s and feel.old and feel.old[key] then
		s = Sfx.play(feel.old[key], at)
	end
	return s
end

-- Ripsaw engine (2026-11-28 pass 3, user: the old run loop was terrible): two seamless loops cut from one recorded
-- two-stroke saw, the idle and the full rev, both always running and crossfaded (equal power) by the trigger; a small
-- pitch bend rides the rev up, and the chain biting flesh drags it down (engineLoad).
local Sounds = require(ReplicatedStorage.Shared.Config.Sounds)
local engines, engineConn = {}, nil
local engineLoad = 0
local function stopEngine()
	if engineConn then
		engineConn:Disconnect()
		engineConn = nil
	end
	for _, s in engines do
		s:Destroy()
	end
	engines = {}
end
local function loopOf(key)
	local e = Sounds[key]
	local s = Instance.new("Sound")
	s.Name = key
	s.SoundId = "rbxassetid://" .. e.Id
	s.Volume = 0
	s.Looped = true
	s.SoundGroup = Sfx.groups.SFX
	s.Parent = Sfx.groups.SFX
	s:Play()
	return s, e
end
local function startEngine()
	stopEngine()
	if not (Sounds.RipIdle and Sounds.RipRev) then
		return
	end
	Sfx.play("RipsawStart")
	local idle, ie = loopOf("RipIdle")
	local revS, re = loopOf("RipRev")
	engines = { idle, revS }
	local rev = 0
	engineConn = RunService.Heartbeat:Connect(function(dt)
		-- revs up quicker than it drops back, like a throttle
		local want = Melee.held and 1 or 0
		rev += (want - rev) * math.min(1, dt * (want > rev and 7 or 3.5))
		engineLoad = math.max(0, engineLoad - dt * 3)
		local bend = 1 - 0.1 * engineLoad
		idle.PlaybackSpeed = ie.Pitch * (1 + 0.12 * rev) * bend
		revS.PlaybackSpeed = re.Pitch * (0.9 + 0.1 * rev) * bend
		idle.Volume = ie.Volume * math.cos(rev * math.pi / 2)
		revS.Volume = re.Volume * math.sin(rev * math.pi / 2)
	end)
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.CollisionGroup = "Shot" -- also hits the boss's Ghost-group body (Services/Physics)

-- Studio test hook: LocalPlayer attr DevSwing = CFrame swings once as if the camera were there (tools/tests)
local devCam: CFrame? = nil
local function camera(): CFrame
	return devCam or workspace.CurrentCamera.CFrame
end

function Melee.set(weapon: string?)
	local c = weapon and Weapons[weapon]
	if type(c) == "table" and c.Melee then
		name, cfg = weapon, c
	else
		name, cfg = nil, nil
	end
	combo, lastMove, queued = 0, nil, false
	Melee.held = false
	Viewmodel.grind(false)
	if cfg and cfg.Fuel then
		startEngine()
	else
		stopEngine()
	end
end

function Melee.active(): boolean
	return cfg ~= nil
end

-- every live zombie whose nearest body part is inside the cut, nearest first, one part each
local function inArc(cam: CFrame)
	local folder = workspace:FindFirstChild("Zombies")
	if not folder then
		return {}
	end
	local cosArc = math.cos(math.rad(cfg.Arc))
	params.FilterDescendantsInstances = { player.Character, workspace.CurrentCamera, Fx.folder, folder }
	local found = {}
	for _, zombie in folder:GetChildren() do
		local hum = zombie:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			-- in the cut at all: any body box (invisible, queryable; the skin rides on them) within reach and the arc
			local inCut = false
			for _, part in AimPart.bodies(zombie) do
				local inside = part.CFrame:PointToObjectSpace(cam.Position)
				local half = part.Size / 2
				local p = part.CFrame:PointToWorldSpace(Vector3.new(
					math.clamp(inside.X, -half.X, half.X), math.clamp(inside.Y, -half.Y, half.Y), math.clamp(inside.Z, -half.Z, half.Z)))
				local to = p - cam.Position
				local d = to.Magnitude
				if d < cfg.Range and (d < 1.5 or to.Unit:Dot(cam.LookVector) > cosArc) then
					inCut = true
					break
				end
			end
			-- which part: the one the crosshair is on (aim at an arm, take the arm, AimPart), else the nearest in the cut
			local best, bestPos
			if inCut then
				best, bestPos = AimPart.pick(zombie, cam, cfg.Range + 1)
				if not best then
					local bestD = math.huge
					for _, part in AimPart.bodies(zombie) do
						local inside = part.CFrame:PointToObjectSpace(cam.Position)
						local half = part.Size / 2
						local p = part.CFrame:PointToWorldSpace(Vector3.new(
							math.clamp(inside.X, -half.X, half.X), math.clamp(inside.Y, -half.Y, half.Y), math.clamp(inside.Z, -half.Z, half.Z)))
						local d = (p - cam.Position).Magnitude
						if d < bestD then
							best, bestPos, bestD = part, p, d
						end
					end
				end
			end
			local bestDist = bestPos and (bestPos - cam.Position).Magnitude
			-- nothing solid between the eye and the cut (no swinging through a wall)
			if best and not workspace:Raycast(cam.Position, (bestPos - cam.Position) * 0.95, params) then
				table.insert(found, { best, bestPos, bestDist })
			end
		end
	end
	table.sort(found, function(a, b)
		return a[3] < b[3]
	end)
	return found
end

local function lunge(root, goal: Vector3)
	local flat = (goal - root.Position) * Vector3.new(1, 0, 1)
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
	local moved, time = 0, 0.1
	local conn
	conn = RunService.Heartbeat:Connect(function(dt)
		local step = math.min(distance - moved, distance * dt / time)
		moved += step
		if root.Parent then
			root.CFrame += dir * step
		end
		if moved >= distance - 1e-3 or not root.Parent then
			conn:Disconnect()
		end
	end)
end

local function shootable(part: Instance): Instance?
	while part and part ~= workspace do
		if part:IsA("Model") and CollectionService:HasTag(part, "Shootable") then
			return part
		end
		part = part.Parent
	end
	return nil
end

local function cut(weapon, move)
	local cam = camera()
	local hits, sent = inArc(cam), {}
	for i = 1, math.min(#hits, cfg.Hits) do
		table.insert(sent, { hits[i][1], hits[i][2] })
	end
	-- no zombie in the cut: a wall in reach. A shootable one (the bunker door, Services/Shootables) takes the swing.
	local ray
	if #sent == 0 and not cfg.Hold then
		params.FilterDescendantsInstances = { player.Character, workspace.CurrentCamera, Fx.folder }
		ray = workspace:Raycast(cam.Position, cam.LookVector * cfg.Range, params)
	end
	local target = ray and shootable(ray.Instance)
	Net.fire("Knife", if target then { { ray.Instance, ray.Position } } else sent, nil, weapon, move)
	Ragdolls.melee(weapon, cfg, sent, move, cam.LookVector) -- a kill goes limp this frame (World/Ragdolls)
	local feel = FEEL[weapon] or FEEL.Tsukiyo
	local m = move and cfg.Moves and cfg.Moves[move]
	if #sent == 0 then
		if not cfg.Hold then
			-- a wall in reach: the blade hits it (metal rings, the rest thuds); otherwise the swing whiffs
			if ray and not Zombies.modelOf(ray.Instance) then
				Sfx.play(HARD_METAL[ray.Material] and "HardMetal" or "HardWood", ray.Position)
			else
				Sfx.play("MeleeMiss")
			end
		end
		return 0
	end
	local head = false
	for _, h in sent do
		Impact.hit({ Instance = h[1], Position = h[2], Normal = -cam.LookVector }, true, cam.LookVector, weapon)
		head = head or h[1].Name == "Head"
	end
	-- the hit: the weapon's own impact (a head gets its heavier lodge / crunch take), a layer under it, the zombie's pain
	local s = head and not cfg.Hold and feel.head and Sfx.play(feel.head) or sound(feel, "hit")
	if s and cfg.Hold then
		s.Volume *= 0.6
	elseif s and m and m.Big then
		-- depth: a big swing lands lower and heavier
		s.PlaybackSpeed *= 0.93
		s.Volume *= 1.15
	end
	if feel.layer and (not cfg.Hold or math.random() < 0.35) then
		Sfx.play(feel.layer)
	end
	if head and not cfg.Hold and not feel.head then
		Sfx.play("MeleeHead")
	end
	if cfg.Hold then
		engineLoad = 1
	end
	if not cfg.Hold then
		-- weight: the swing holds on contact, the view jolts with it (heavier weapons more)
		-- a head hit that may lodge (Stick, not a Big swing) holds a touch longer, so the server's Stick lands on the
		-- contact pose instead of snapping back out of the follow-through
		local m = move and cfg.Moves and cfg.Moves[move]
		local mayStick = head and (cfg.Stick or 0) > 0 and not (m and m.Big)
		Viewmodel.hitstop(mayStick and math.max(cfg.HitStop or 0.06, 0.14) or cfg.HitStop or 0.06)
		local k = feel.kick
		FirstPerson.kick(-2.4 * k, 1.4 * side * k, -3 * side * k)
	end
	return #sent
end

-- the combo is a pattern (user 2026-12-01: "spam clicking ... shouldnt reset moves just going through them like a
-- pattern"): moves go 1, 2, 3, 1 ... and never start over mid-match (only on equip, Melee.set). The next swing may start
-- once the last one is into its recovery (CHAIN of its Time, and never sooner than the server's stamp for the next move:
-- Services/Combat, 0.7 x its Time); a click up to BUFFER early is kept and swung then, so spam clicks flow.
local CHAIN, BUFFER = 0.85, 0.25
local lastMove = nil
local queued = false
local function swing()
	local now = os.clock()
	if not cfg or Movement.stowed then
		return
	end
	if not cfg.Hold and lastMove then
		local nextMove = cfg.Moves[combo % #cfg.Moves + 1]
		local readyAt = last + math.max(lastMove.Time * CHAIN, nextMove.Time * 0.75)
		if now < readyAt then
			if readyAt - now <= BUFFER and not queued then
				queued = true
				local weapon = name
				task.delay(readyAt - now + 0.005, function()
					queued = false
					if name == weapon then
						swing()
					end
				end)
			end
			return
		end
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	if cfg.Fuel and (player:GetAttribute("Fuel_" .. name) or 0) <= 0 then
		Viewmodel.grind(false)
		return
	end
	local weapon = name
	if cfg.Hold then
		if now - last < cfg.Cooldown then
			return
		end
		last = now
		Viewmodel.grind(true)
		FirstPerson.kick(0.25, (math.random() - 0.5) * 0.5, (math.random() - 0.5) * 0.7)
		cut(weapon)
		return
	end
	combo = combo % #cfg.Moves + 1
	local index = combo
	local move = cfg.Moves[index]
	last = now
	lastEnd = now + move.Time
	lastMove = move
	side = move.Back and -1 or 1 -- (Back: cuts left to right, so the view kicks the other way)
	Viewmodel.swing(move.Name, move.Time, 1, move.OneHand, move.Hit)
	local feel = FEEL[weapon] or FEEL.Tsukiyo
	-- the view moves with the swing: a keyed path where the move has one (MeleeCam, user 2026-11-30: heavy swings move
	-- the camera), else the wind-up lean
	local camKeys = MeleeCam.keys[move.Name]
	if camKeys then
		local mirror = Vector3.new(1, side, side)
		local long = MeleeMoves.length(move.Time, move.Hit)
		FirstPerson.path(function(u)
			return MeleeCam.sample(camKeys, MeleeMoves.at(u * long, move.Time, move.Hit)) * mirror
		end, long)
	else
		FirstPerson.kick(0.6 * feel.kick, -0.6 * side, 1 * side)
	end
	local first = inArc(camera())[1]
	if first and cfg.Lunge > 0 then
		task.delay(math.max(0, move.Hit - 0.1), lunge, root, first[2])
	end
	task.delay(math.max(0, move.Hit - 0.09), function()
		if name == weapon then
			if move.OneHand then
				Sfx.play("MeleeWhooshLight")
			else
				local w = sound(feel, "whoosh")
				if w and move.Big then
					w.PlaybackSpeed *= 0.92
				end
			end
		end
	end)
	task.delay(move.Hit, function()
		if name ~= weapon then
			return -- swapped away mid-swing
		end
		cut(weapon, index)
	end)
end

-- what the server decided about a hit (Services/Combat onMelee): a lodged blade, or a head / limb thrown off
Net.on("Knife", function(info)
	if type(info) ~= "table" or not cfg then
		return
	end
	if info.kind == "Stick" then
		Viewmodel.stick(0.3)
		FirstPerson.kick(-1, 0.4, 1.5)
		task.delay(0.3, function()
			Sfx.play("MeleeYank")
			Sfx.play("WetPull") -- the wet tear as it comes free
			FirstPerson.kick(2.2, -0.6, -2)
		end)
	elseif info.kind == "Sever" then
		Sfx.play("MeleeSever")
		Viewmodel.hitstop(0.08)
		FirstPerson.kick(-3, 1.5 * side, -4 * side)
	end
end)

function Melee.press()
	Melee.held = true
	swing()
end

function Melee.release()
	Melee.held = false
	Viewmodel.grind(false)
end

-- hold weapons keep cutting; every frame from Loadout
function Melee.step()
	if cfg and cfg.Hold then
		if Melee.held then
			swing()
		else
			Viewmodel.grind(false)
		end
	elseif cfg and Melee.held then
		swing() -- held down: the combo carries on swing after swing
	end
end

if RunService:IsStudio() then
	player:GetAttributeChangedSignal("DevSwing"):Connect(function()
		local cf = player:GetAttribute("DevSwing")
		if typeof(cf) ~= "CFrame" or not cfg then
			return
		end
		player:SetAttribute("DevSwing", nil)
		devCam, last = cf, -math.huge -- the combo carries on between dev swings (lastEnd kept)
		swing()
		task.delay(1.2, function()
			if devCam == cf then
				devCam = nil
			end
		end)
	end)
end

return Melee
