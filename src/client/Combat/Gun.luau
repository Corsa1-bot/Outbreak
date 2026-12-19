-- Guns: semi/auto fire with client raycasts -> one Fire remote per trigger pull (all pellets), bloom
-- spread, recoil pattern, mag or shell-by-shell reload. Mag/Reserve are server attributes; the client
-- predicts them locally so the HUD reacts at once.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Gunsmith = require(ReplicatedStorage.Shared.Modules.Gunsmith)
local Net = require(script.Parent.Parent.Net)
local Viewmodel = require(script.Parent.Viewmodel)
local FirstPerson = require(script.Parent.Parent.Camera.FirstPerson)
local Fx = require(script.Parent.Parent.FX.Fx)
local Impact = require(script.Parent.Parent.FX.Impact)
local ElementFX = require(script.Parent.Parent.FX.ElementFX)
local MotionBlur = require(script.Parent.Parent.FX.MotionBlur)
local Aim = require(script.Parent.Aim)
local Movement = require(script.Parent.Movement)
local Ragdolls = require(script.Parent.Parent.World.Ragdolls)
local HitPredict = require(script.Parent.HitPredict)
local Diag = require(script.Parent.Parent.Diag)

local player = Players.LocalPlayer
local call = Diag.call -- every look / feel step after the shot is protected: one error never stops the gun

local Gun = { active = false, held = false }

local name = Weapons.Start
local cfg = Weapons[name]
local lastShot = -math.huge
local bloom = 0
local spread = cfg.Spread
local reloading = false
local reloadDeadline = math.huge -- watchdog: a reload still "on" past this is cleared (Gun.step)
local busySince: number? = nil -- watchdog: Viewmodel.busy() (pump) held this long is ignored
local token = 0
local streak = 0 -- shots in the current burst (recoil pattern index)
local bursting = false -- burst guns: a trigger pull fires Burst rounds at Rate, then waits BurstGap
local burstEnd = -math.huge
local charging = false -- Charge guns (Arc Coil): the trigger winds up, the shot leaves at the end of it

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.CollisionGroup = "Shot" -- also hits the boss's Ghost-group body (Services/Physics)

-- Studio test hook: LocalPlayer attr DevShot = CFrame fires one real shot from it, no spread (tools/tests)
local devAim: CFrame? = nil

-- Upgrade multipliers (server writes them), each x the base value: ReloadMult x reload time,
-- FireRateMult x shots/s, SpreadMult x spread, RecoilMult x kick/climb.
local function mult(attr)
	return player:GetAttribute(attr) or 1
end

local function ammo()
	return player:GetAttribute("Mag") or 0, player:GetAttribute("Reserve") or 0
end

-- Same as the server's Combat.magSize: level share + the pistol-sized MagAdd upgrade scaled to this gun.
function Gun.magSize(gunName)
	local c = Gunsmith.cfg(player, gunName) -- (a fitted extended mag counts)
	local level = Weapons.Levels[player:GetAttribute("Level_" .. gunName) or 1] or Weapons.Levels[1]
	return math.floor(c.Mag * (level.Mag or 1)) + math.floor((player:GetAttribute("MagAdd") or 0) * c.Mag / Weapons.Pistol.Mag + 0.5)
end

-- Loadout switches guns; the server swaps Mag/Reserve, the client mirrors it at once.
function Gun.set(gunName)
	Gun.cancel()
	local c = Weapons[gunName]
	Gun.active = c ~= nil and c.Mag ~= nil
	if not Gun.active then
		return
	end
	if gunName ~= name then
		local mag, reserve = player:GetAttribute("Mag_" .. gunName), player:GetAttribute("Reserve_" .. gunName)
		if mag then
			player:SetAttribute("Mag", mag)
			player:SetAttribute("Reserve", reserve)
		end
	end
	name, cfg = gunName, Gunsmith.cfg(player, gunName) -- the gun with its bench attachments' stats
	bloom, streak = 0, 0
	lastShot = os.clock() - 1 / cfg.Rate + 0.2 -- small raise before the first shot
end

-- Called once per frame; returns the current cone half-angle in degrees.
-- Gun.parts splits it (base, move, fire) for the crosshair's movement/firing error lines.
Gun.parts = { base = cfg.Spread, move = 0, fire = 0 }
function Gun.spread(dt)
	bloom *= math.exp(-cfg.BloomRecovery * dt)
	if os.clock() - lastShot > 0.3 then
		streak = 0
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local v = root and root.AssemblyLinearVelocity or Vector3.zero
	local move = math.clamp(Vector3.new(v.X, 0, v.Z).Magnitude / 16, 0, 1.5) * cfg.MoveSpread
	-- air/landing penalty sits on top of the normal cap: jump shots are a gamble
	local raw = cfg.Spread + move + bloom
	local k = math.min(raw, cfg.MaxSpread) / raw * (1 - (1 - cfg.AdsSpread) * Aim.amount()) * mult("SpreadMult")
	local parts = Gun.parts
	parts.base, parts.move = cfg.Spread * k, move * k
	parts.fire = bloom * k + Movement.spreadPenalty() * mult("SpreadMult")
	spread = parts.base + parts.move + parts.fire
	return spread
end

local function cone(cam)
	if devAim then
		return cam.LookVector
	end
	local angle = math.rad(spread) * math.sqrt(math.random())
	return (cam * CFrame.Angles(0, 0, math.random() * 2 * math.pi) * CFrame.Angles(angle, 0, 0)).LookVector
end

local function folderHas(part)
	local folder = workspace:FindFirstChild("Zombies")
	return folder ~= nil and part:IsDescendantOf(folder)
end

local function zombieOf(part)
	local folder = workspace:FindFirstChild("Zombies")
	while part and part.Parent ~= folder do
		part = part.Parent
	end
	return part
end

-- One bullet: first hit, plus up to cfg.Penetration zombies behind it for guns that punch through (a Vault Cell Metal
-- gun gets one more: Shared/Modules/Gunsmith.vaultApply).
local function cast(origin, dir)
	local result = workspace:Raycast(origin, dir * cfg.Range, params)
	local shot = { dir, result and result.Instance, result and result.Position }
	local zombie = result and folderHas(result.Instance) and zombieOf(result.Instance)
	if zombie and (cfg.Penetration or 0) > 0 then
		local through = RaycastParams.new()
		through.FilterType = Enum.RaycastFilterType.Exclude
		through.CollisionGroup = "Shot"
		local ignore = table.clone(params.FilterDescendantsInstances)
		local at = result.Position
		for k = 1, cfg.Penetration do
			table.insert(ignore, zombie)
			through.FilterDescendantsInstances = ignore
			local left = cfg.Range - (at - origin).Magnitude
			local nextHit = left > 0.5 and workspace:Raycast(at, dir * left, through)
			if not (nextHit and folderHas(nextHit.Instance)) then
				break
			end
			shot[2 + 2 * k], shot[3 + 2 * k] = nextHit.Instance, nextHit.Position
			at, zombie = nextHit.Position, zombieOf(nextHit.Instance)
		end
	end
	return shot, result
end

local function finishReload(mine)
	if mine ~= token then
		return
	end
	reloading = false
	local m, r = ammo()
	local take = math.min(Gun.magSize(name) - m, r)
	player:SetAttribute("Mag", m + take)
	player:SetAttribute("Reserve", r - take)
end

-- Shotgun: one shell per ShellTime until full / out / interrupted (server-counted); the closing pump at the end.
local function shellReload(mine)
	local speed = mult("ReloadMult")
	call("shellStart", Viewmodel.shellStart, cfg.ReloadStart * speed)
	task.wait(cfg.ReloadStart * speed)
	local stall, lastM, lastR = 0, nil, nil
	while mine == token do
		local m, r = ammo()
		if m >= Gun.magSize(name) or r <= 0 then
			break
		end
		-- the server adds each shell (Mag/Reserve replicate); predicting them here as well drifts. If no shell comes for
		-- 3 rounds (the server refused or dropped the reload), stop instead of loading air forever (co-op desync 2026-12-03)
		if m == lastM and r == lastR then
			stall += 1
			if stall >= 3 then
				Diag.note(("shell reload stalled: no shells from the server (%s %d/%d)"):format(name, m, r))
				break
			end
		else
			stall = 0
		end
		lastM, lastR = m, r
		call("shellIn", Viewmodel.shellIn, cfg.ShellTime * speed)
		task.wait(cfg.ShellTime * speed + 0.05)
		if mine ~= token then
			return
		end
	end
	if mine ~= token then
		return
	end
	-- every reload plays the empty one (user 2026-11-28): the closing pump after the shells, tac or empty
	call("shellEnd", Viewmodel.shellEnd, true)
	do
		local t = cfg.ReloadEnd * speed + 0.15 -- the hand lands on the pump before it racks (rest-layer review S1)
		call("pump", Viewmodel.pump, t, true)
		task.wait(t)
	end
	if mine == token then
		reloading = false
	end
end

function Gun.reload()
	local mag, reserve = ammo()
	if Movement.stowed or reloading or not Gun.active or mag >= Gun.magSize(name) or reserve <= 0 then
		return
	end
	reloading = true
	token += 1
	local mine = token
	local empty = mag == 0
	Net.fire("Reload", name)
	local speed = mult("ReloadMult")
	if cfg.ShellTime then
		-- the longest it can take: every shell + both ends, with room for a slow server
		local shells = math.max(Gun.magSize(name) - mag, 1)
		reloadDeadline = os.clock() + (cfg.ReloadStart + shells * (cfg.ShellTime + 0.05) + cfg.ReloadEnd) * speed + 2
		task.spawn(function()
			local ok = call("shellReload", shellReload, mine)
			if not ok and mine == token then
				reloading = false
			end
		end)
		return
	end
	local time = (empty and cfg.ReloadEmpty or cfg.Reload) * speed
	reloadDeadline = os.clock() + time + 1
	task.delay(time, finishReload, mine) -- (scheduled first: the animation below can't keep the reload from ending)
	call("reload", Viewmodel.reload, time, empty)
end

function Gun.cancel()
	if reloading then
		reloading = false
		token += 1
		call("stopReload", Viewmodel.stopReload)
	end
end

function Gun.reloading()
	return reloading
end

-- Viewmodel.busy() (the shotgun's pump) can't hold the trigger for longer than any pump takes: past 2.5 s it's stuck
local function vmBusy(): boolean
	local ok, busy = call("busy", Viewmodel.busy)
	if not ok or not busy then
		busySince = nil
		return false
	end
	local now = os.clock()
	busySince = busySince or now
	if now - busySince > 2.5 then
		if now - busySince < 2.6 then
			Diag.note("viewmodel busy > 2.5 s: ignored (" .. name .. ")")
		end
		return false
	end
	return true
end

-- what a shot looks and feels like here (viewmodel, recoil, impacts) and the instant ragdoll: none of it may stop the gun
local function afterShot(mag, cam, shots, results)
	call("ragdoll", Ragdolls.shot, name, cfg, cam.Position, shots) -- a kill goes limp this frame (World/Ragdolls)
	call("predict", HitPredict.shot, name, cfg, cam.Position, shots) -- hitmarker, damage number, flinch this frame
	call("fire", Viewmodel.fire, mag == 0)
	streak += 1
	-- x1.5 on every gun (user 2026-12-04: "a little bit of recoil for all the guns ... not much" x1.3; 2026-12-05 "add more
	-- recoil ... so when they get attachments theres noticeable difference" x1.5): the camera kick and the climb you pull
	-- back down. Attachments scale cfg.Kick / Climb / Pattern (Shared/Modules/Gunsmith.cfg).
	local recoil = 1.5 * mult("RecoilMult") * (1 - 0.4 * Aim.amount())
	local side = cfg.Pattern and cfg.Pattern[(streak - 1) % #cfg.Pattern + 1] or (math.random() - 0.5) * 0.6
	FirstPerson.kick(cfg.Kick * recoil, (side + (math.random() - 0.5) * 0.3) * cfg.Kick * recoil, (math.random() - 0.5) * 0.6)
	FirstPerson.climb(cfg.Climb * recoil)
	MotionBlur.pulse(cfg.Pellets and 1.6 or 1)
	bloom += cfg.ShotSpread
	-- shotgun: impacts from a few pellets only (8 blood pops at once is noise)
	for i, result in results do
		if result and i <= 3 then
			call("impact", Impact.hit, result, false, shots[i][1], name)
		end
	end
end

-- One shot (all pellets). False when it didn't fire (cadence, empty mag).
local function shoot(now, inBurst)
	local mag = ammo()
	local interval = 1 / (cfg.Rate * mult("FireRateMult"))
	if not inBurst and (now - lastShot < interval or vmBusy()) then
		return false
	end
	-- held autos keep an even cadence instead of snapping to frame times
	-- (a Charge gun's shots are interval + Charge apart: the even cadence booked each one Charge s early, so held fire ran
	-- ahead of the server's schedule and it threw every few Arc Coil shots away, 2026-12-16)
	lastShot = not cfg.Charge and now - lastShot < interval * 1.5 and lastShot + interval or now
	if mag <= 0 then
		call("dry", Viewmodel.dry)
		Gun.reload()
		return false
	end
	mag -= 1
	player:SetAttribute("Mag", mag)

	local cam = devAim or workspace.CurrentCamera.CFrame
	-- bullets pass barricade planks so zombies behind them / climbing through can be hit
	local ignore = CollectionService:GetTagged("Barricade")
	table.insert(ignore, player.Character)
	table.insert(ignore, workspace.CurrentCamera)
	table.insert(ignore, Fx.folder)
	params.FilterDescendantsInstances = ignore
	local shots, results = {}, {}
	for i = 1, cfg.Pellets or 1 do
		local dir = cone(cam)
		shots[i], results[i] = cast(cam.Position, dir)
	end
	-- (the server time it left: the server judges the hit where this client saw the zombie, Zombie/Rewind)
	Net.fire("Fire", name, cam.Position, shots, workspace:GetServerTimeNow())
	call("afterShot", afterShot, mag, cam, shots, results)
	call("element", ElementFX.own, name, cam.Position, shots) -- a Vault Cell element's tracers + shot layer
	if mag == 0 then
		task.delay(0.3, Gun.reload)
	end
	return true
end

function Gun.trigger()
	local now = os.clock()
	if not Gun.active then
		return
	end
	if Movement.stowed then
		return
	end
	if not Movement.canFire() and not devAim then
		-- pulling the trigger drops the sprint; the gun comes up after a short raise
		Movement.stopSprint()
		return
	end
	local mag = ammo()
	if reloading then
		if not (cfg.ShellTime and mag > 0) then
			return
		end
		Gun.cancel() -- shotgun: fire straight out of the reload
	end
	if cfg.Charge then
		-- the server only takes the shot Charge s after the last one: wind up, then fire at the end
		local interval = 1 / (cfg.Rate * mult("FireRateMult"))
		if charging or now - lastShot < interval or vmBusy() then
			return
		end
		charging = true
		call("charge", Viewmodel.charge, cfg.Charge)
		local gun, aim = name, devAim
		task.delay(cfg.Charge, function()
			charging = false
			if name == gun and Gun.active and not reloading then
				devAim = aim
				call("shoot", shoot, os.clock(), true)
				devAim = nil
			end
		end)
		return
	end
	if cfg.Burst then
		-- one pull = Burst rounds; the next pull waits for BurstGap after the last one
		if bursting or now - burstEnd < cfg.BurstGap or vmBusy() then
			return
		end
		bursting = true
		local aim = devAim -- a Studio DevShot aims the whole burst
		task.spawn(function()
			local gun = name
			for i = 1, cfg.Burst do
				devAim = aim
				-- (protected: an error here used to leave `bursting` on for good, a gun that never fired again)
				local fired = false
				if name == gun and not reloading and Gun.active then
					local ok, shot = call("shoot", shoot, os.clock(), true)
					fired = ok and shot == true
				end
				devAim = nil
				if not fired then
					break
				end
				if i < cfg.Burst then
					task.wait(1 / (cfg.Rate * mult("FireRateMult")))
				end
			end
			bursting, burstEnd = false, os.clock()
		end)
		return
	end
	call("shoot", shoot, now)
end

-- Autos fire while the trigger is held (Loadout calls this every frame). Also the reload watchdog: a reload still on
-- well past its own length (an error mid-reload, a lost server reply) is cleared, so the gun can't stay dead
-- (co-op desync 2026-12-03: "their primary stopped working for a while, they had to switch").
function Gun.step()
	if reloading and os.clock() > reloadDeadline then
		Diag.note(("reload watchdog: %s stuck reloading, cleared"):format(name))
		reloadDeadline = math.huge
		Gun.cancel()
	end
	if bursting and os.clock() - burstEnd > 5 and os.clock() - lastShot > 5 then
		Diag.note("burst watchdog: cleared")
		bursting = false
	end
	if Gun.held and Gun.active and cfg.Auto then
		Gun.trigger()
	end
end

-- an attachment fitted at the bench changes the held gun's numbers at once
player.AttributeChanged:Connect(function(attr)
	if attr:sub(1, 4 + #name) == "Att_" .. name or attr == "Cell_" .. name or attr == "Element_" .. name then
		cfg = Gunsmith.cfg(player, name) -- (a Vault Cell tier changes its numbers too)
	end
end)

if game:GetService("RunService"):IsStudio() then
	player:GetAttributeChangedSignal("DevShot"):Connect(function()
		local cf = player:GetAttribute("DevShot")
		if typeof(cf) ~= "CFrame" then
			return
		end
		player:SetAttribute("DevShot", nil)
		devAim, lastShot = cf, -math.huge
		Gun.trigger()
		devAim = nil
	end)
	-- Studio test hook: LocalPlayer attr DevReload = true starts a reload (a tac one when the mag isn't empty; Anim Lab gates)
	player:GetAttributeChangedSignal("DevReload"):Connect(function()
		if player:GetAttribute("DevReload") == true then
			player:SetAttribute("DevReload", nil)
			Gun.reload()
		end
	end)
end

return Gun
