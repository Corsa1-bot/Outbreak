-- Client side of the boss: plays his pose (Modules/BossPose) with heavy footfalls, his growl and core glow,
-- the music layer, and routes the server's Boss events to the bars and impacts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Pose = require(ReplicatedStorage.Shared.Modules.BossPose)
local Net = require(script.Parent.Net)
local Sfx = require(script.Parent.FX.Sfx)
local Fx = require(script.Parent.FX.Fx)
local FirstPerson = require(script.Parent.Camera.FirstPerson)
local Bars = require(script.Bars)
local Impacts = require(script.Impacts)
local Acid = require(script.Acid)
local Necro = require(script.Necro)
local Sweep = require(script.Sweep)
local Weather = require(script.Weather)
local Presence = require(script.Presence)
local ZombieSmooth = require(script.Parent.World.ZombieSmooth)
local BossConfig = require(ReplicatedStorage.Shared.Config.Boss)

local Boss = {}
local live = {} -- model -> { drive, growl }
local music

-- Map 2 bosses: Config Module = a sibling module (Boss/Orderly ...) with handlers for its "<Module>.<Event>" events and
-- optional track(model, cfg) / untrack(model) / impact(e) (his Slam / Smash) / start()
local kindModules = {}
local function kindModule(name: string?)
	if not name then
		return nil
	end
	if kindModules[name] == nil then
		local m = script:FindFirstChild(name)
		local ok, mod = pcall(function()
			return m and require(m)
		end)
		if not ok then
			warn("[Boss] " .. name .. ": " .. tostring(mod))
		end
		kindModules[name] = ok and mod or false
	end
	return kindModules[name] or nil
end
local function moduleOf(model)
	local kind = typeof(model) == "Instance" and model:GetAttribute("BossKind")
	return kind and kindModule(BossConfig.kind(kind).Module)
end

local stepDust = Fx.emitter({
	Color = ColorSequence.new(Color3.fromRGB(104, 98, 88)),
	LightInfluence = 1,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 3.5) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(0.8, 1.3),
	Speed = NumberRange.new(5, 9),
	SpreadAngle = Vector2.new(80, 10),
	Drag = 4,
	Rotation = NumberRange.new(0, 360),
})

local function cameraDistance(pos: Vector3): number
	return (workspace.CurrentCamera.CFrame.Position - pos).Magnitude
end

local function startMusic(name: string?)
	if music then
		return
	end
	music = Sfx.loop(name or "BossMusic") or Sfx.loop("BossMusic")
	if music then
		local full = music.Volume
		music.Volume = 0
		TweenService:Create(music, TweenInfo.new(2.5), { Volume = full }):Play()
	end
end

local function stopMusic()
	local m = music
	music = nil
	if m then
		TweenService:Create(m, TweenInfo.new(2.5), { Volume = 0 }):Play()
		task.delay(2.6, m.Destroy, m)
	end
end

local function track(model: Model)
	if live[model] or not model:GetAttribute("Boss") then
		return
	end
	local root = model:WaitForChild("HumanoidRootPart", 5)
	local head = model:WaitForChild("Head", 5)
	if not root then
		return
	end
	local entry = {}
	live[model] = entry
	local cfg = BossConfig.kind(model:GetAttribute("BossKind") or "Behemoth")
	local step = cfg.Step
	-- each footfall (Modules/BossPose: timed to the feet touching down, measured; user 2026-12-02: "make sure they match
	-- the steps of the boss")
	entry.drive = Pose.driver(model, function(side)
		local foot = model:FindFirstChild(side > 0 and "RightFoot" or "LeftFoot")
		if not foot then
			return
		end
		local at = foot.Position - Vector3.new(0, foot.Size.Y / 2, 0)
		local d = cameraDistance(at)
		if d < 140 then
			for _, name in { step.Sound, step.Layer } do
				local s = name and Sfx.play(name, at)
				if s then
					s.RollOffMinDistance = 10
					s.RollOffMaxDistance = 140
				end
			end
		end
		-- the footfall's look + the near tremble (Boss/Presence: floor-fitted puff, mark, theme bit; user 2026-12-19);
		-- a kind with no Config/BossFX row keeps the old puff + kick
		if not Presence.step(model, side, at) then
			if d < 140 then
				Fx.burst(stepDust, at, Vector3.yAxis, step.Dust or 4)
			end
			if d < 40 then
				local k = (1 - d / 40) * (step.Kick or 1)
				FirstPerson.kick(-1.6 * k, 0, side * 1.2 * k)
			end
		end
		Weather.step(model, at)
	end, ZombieSmooth.bossTurn)
	Weather.start(cfg.Weather, model)
	if head then
		entry.growl = Sfx.loop(cfg.Growl or "BossGrowl", head)
	end
	Bars.track(model)
	startMusic(cfg.Music)
	local mod = kindModule(cfg.Module)
	if mod and mod.track then
		task.spawn(mod.track, model, cfg)
	end
	-- the Last Stop bosses' living-body effects (Config Fx = "Brutes")
	local fxMod = kindModule(cfg.Fx)
	if fxMod and fxMod.track then
		task.spawn(fxMod.track, model, cfg)
	end
	-- every boss's presence: footfalls, movement, action emphasis, aura / eyes / rim (Boss/Presence, Config/BossFX)
	task.spawn(Presence.track, model, cfg)
	-- rage: the core and eyes burn hotter, the music pushes
	model:GetAttributeChangedSignal("Rage"):Connect(function()
		local core = model:FindFirstChild("CoreLight", true)
		if core then
			TweenService:Create(core, TweenInfo.new(0.6), { Brightness = 3.2, Range = 20 }):Play()
		end
		if music then
			TweenService:Create(music, TweenInfo.new(1), { PlaybackSpeed = 1.06 }):Play()
		end
	end)
end

local function untrack(model)
	local entry = live[model]
	live[model] = nil
	if entry then
		Weather.stop(model)
		local mod = moduleOf(model)
		if mod and mod.untrack then
			mod.untrack(model)
		end
		local cfg = BossConfig.kind(model:GetAttribute("BossKind") or "Behemoth")
		local fxMod = kindModule(cfg.Fx)
		if fxMod and fxMod.untrack then
			fxMod.untrack(model)
		end
		Presence.untrack(model)
	end
	if entry and entry.growl then
		entry.growl:Destroy()
	end
end

local function roar(model: Model)
	local head = model and model:FindFirstChild("Head")
	if not head then
		return
	end
	-- every boss has its own (Config RoarSfx, user 2026-12-13 "bosses scream need to be individual", Map 1 too)
	local cfg = BossConfig.kind(model:GetAttribute("BossKind") or "Behemoth")
	local s = Sfx.play(cfg.RoarSfx or "BossRoar", head) or Sfx.play("BossRoar", head)
	if s then
		s.RollOffMaxDistance = 300
		s.RollOffMinDistance = 20
	end
	local k = math.clamp(1 - cameraDistance(head.Position) / 90, 0.15, 1)
	FirstPerson.kick(-4 * k, 0, 3 * k)
	task.delay(0.4, FirstPerson.kick, 2 * k, 0, -4 * k)
end

-- the world holds its breath before a boss attack lands (user pick 2026-12-14): the ambience + zombie voices dip for
-- the last ~1.2 s of the tell (Sfx.hush), the hit comes in at full; at most once per HUSH_GAP s so a fight never pumps
local TELLS = {
	SlamWarn = true, ChargeWarn = true, SummonWarn = true, HowlWarn = true,
	["Warden.LockWarn"] = true, ["Warden.HookWarn"] = true, ["Warden.QuakeWarn"] = true,
	["Orderly.ThrowWarn"] = true, ["HeadDoctor.Wind"] = true, ["HeadDoctor.Bell"] = true,
	["Patient.Shriek"] = true, ["Patient.PounceWarn"] = true,
	-- Map 3's own (Boss/Chief, Overgrown, Director)
	["Chief.CellWind"] = true, ["Chief.FoamAim"] = true, ["Chief.VentWarn"] = true,
	["Overgrown.Lock"] = true, ["Overgrown.FeedWarn"] = true,
	["Director.Command"] = true, ["Director.GridWarn"] = true, ["Director.Scan"] = true,
}
local HUSH_GAP, HUSH_NEAR, HUSH_MAX = 8, 80, 1.2
local lastHush = -99
local function hushBefore(e)
	local lead = if type(e.at) == "number" then e.at - workspace:GetServerTimeNow() elseif type(e.time) == "number" then e.time else nil
	if not lead or lead < 0.4 or os.clock() - lastHush < HUSH_GAP then
		return
	end
	local root = typeof(e.boss) == "Instance" and e.boss:FindFirstChild("HumanoidRootPart")
	local pos = root and root.Position or (typeof(e.pos) == "Vector3" and e.pos) or (typeof(e.from) == "Vector3" and e.from) or nil
	if pos and cameraDistance(pos) > HUSH_NEAR then
		return
	end
	lastHush = os.clock()
	local length = math.min(lead, HUSH_MAX)
	task.delay(lead - length, Sfx.hush, length)
end

Net.on("Boss", function(e)
	if type(e) ~= "table" then
		return
	end
	if TELLS[e.kind] then
		hushBefore(e)
	end
	local modName, fn
	if type(e.kind) == "string" then
		modName, fn = e.kind:match("^(%a+)%.(%a+)$") -- (not `x and s:match()`: `and` keeps only the first value)
	end
	if modName then
		local mod = kindModule(modName)
		if mod and type(mod[fn]) == "function" then
			local ok, err = pcall(mod[fn], e)
			if not ok then
				warn("[Boss] " .. e.kind .. ": " .. tostring(err))
			end
		end
		return
	end
	if (e.kind == "Slam" or e.kind == "Smash") and typeof(e.boss) == "Instance" then
		local mod = moduleOf(e.boss)
		if mod and mod.impact then
			task.spawn(mod.impact, e)
		end
	end
	if e.kind == "Intro" and typeof(e.boss) == "Instance" then
		task.spawn(track, e.boss)
		roar(e.boss)
		task.spawn(Presence.entrance, e.boss)
	elseif e.kind == "Enrage" then
		roar(e.boss)
	elseif e.kind == "ChargeWarn" and typeof(e.from) == "Vector3" then
		Impacts.lane(e.from, e.dir, e.length, e.width, e.time)
		local head = typeof(e.boss) == "Instance" and e.boss:FindFirstChild("Head")
		if head then
			local s = Sfx.play("BossCharge", head)
			if s then
				s.RollOffMaxDistance = 200
			end
		end
	elseif e.kind == "SlamWarn" and typeof(e.pos) == "Vector3" then
		Impacts.warn(e.pos, e.radius or 16, e.at or workspace:GetServerTimeNow() + 1)
	elseif e.kind == "Slam" and typeof(e.pos) == "Vector3" then
		Impacts.slam(e.pos, e.radius or 16, e.concuss or 24, e.time or 3)
	elseif e.kind == "Smash" and typeof(e.pos) == "Vector3" then
		Impacts.smash(e.pos, e.power or 1)
	elseif e.kind == "Dead" then
		local head = typeof(e.boss) == "Instance" and e.boss:FindFirstChild("Head")
		local s = Sfx.play("BossDeath", head or e.pos)
		if s then
			s.RollOffMaxDistance = 300
		end
		-- keep driving his pose for the death; only the growl stops
		local entry = e.boss and live[e.boss]
		if entry and entry.growl then
			entry.growl:Destroy()
			entry.growl = nil
		end
		Bars.defeated()
		stopMusic()
		local mod = moduleOf(e.boss)
		if mod and mod.dead then
			task.spawn(mod.dead, e)
		end
		if typeof(e.boss) == "Instance" then
			Weather.stop(e.boss)
			Presence.dead(e.boss)
		end
	elseif e.kind == "Spit" and typeof(e.from) == "Vector3" and typeof(e.to) == "Vector3" then
		Acid.spit(e)
	elseif e.kind == "SummonWarn" and type(e.spots) == "table" then
		Necro.summonWarn(e.spots, e.at or workspace:GetServerTimeNow() + 1)
	elseif e.kind == "Summon" and type(e.spots) == "table" then
		Necro.summon(e.spots, e.rise or 1.4)
	elseif e.kind == "HowlWarn" and typeof(e.boss) == "Instance" then
		Necro.howlWarn(e.boss, e.at or workspace:GetServerTimeNow() + 0.7, e.lead)
	elseif e.kind == "Howl" and typeof(e.pos) == "Vector3" then
		Necro.howl(e.boss, e.pos, e.radius or 30, e.hold)
	elseif e.kind == "HowlPulse" and typeof(e.pos) == "Vector3" then
		Necro.pulse(e.boss, e.pos, e.radius or 30)
	elseif e.kind == "SweepWarn" and typeof(e.boss) == "Instance" then
		Sweep.warn(e)
	elseif e.kind == "SweepHit" then
		Sweep.hit(e)
	elseif e.kind == "Fall" and typeof(e.pos) == "Vector3" then
		Impacts.fall(e.pos)
	end
end)

function Boss.start()
	Acid.start()
	Necro.start()
	for _, order in { BossConfig.MapOrder.Blackwell, BossConfig.MapOrder.Lab } do
		for _, name in order or {} do
			local cfg = BossConfig.kind(name)
			local mod = cfg and kindModule(cfg.Module)
			if mod and mod.start then
				task.spawn(mod.start)
			end
		end
	end
	local folder = workspace:WaitForChild("Zombies")
	folder.ChildAdded:Connect(function(z)
		task.defer(track, z)
	end)
	folder.ChildRemoved:Connect(untrack)
	for _, z in folder:GetChildren() do
		task.spawn(track, z)
	end
	RunService.PreSimulation:Connect(function(dt)
		for model, entry in live do
			if model.Parent then
				entry.drive(dt)
			end
		end
	end)
	-- game over / back to lobby: drop everything
	workspace:GetAttributeChangedSignal("GameState"):Connect(function()
		if workspace:GetAttribute("GameState") ~= "Playing" then
			for model in live do
				untrack(model)
			end
			Bars.clear()
			stopMusic()
			Weather.stop()
		end
	end)
end

return Boss
