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
local Weather = require(script.Weather)
local BossConfig = require(ReplicatedStorage.Shared.Config.Boss)

local Boss = {}
local live = {} -- model -> { drive, growl }
local music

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

local function startMusic()
	if music then
		return
	end
	music = Sfx.loop("BossMusic")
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
	-- footfalls come from the feet themselves (user 2026-12-02: "make sure they match the steps of the boss"): a foot
	-- that was lifted and is back on the ground is a step, whatever the clip (walk, run, charge, slam landing)
	local function onStep(side, _foot, at)
		local d = cameraDistance(at)
		if d < 140 then
			for _, name in { step.Sound, step.Layer } do
				local s = name and Sfx.play(name, at)
				if s then
					s.RollOffMinDistance = 10
					s.RollOffMaxDistance = 140
				end
			end
			Fx.burst(stepDust, at, Vector3.yAxis, step.Dust or 4)
		end
		if d < 40 then
			local k = (1 - d / 40) * (step.Kick or 1)
			FirstPerson.kick(-1.6 * k, 0, side * 1.2 * k)
		end
		Weather.step(model, at)
	end
	entry.drive = Pose.driver(model)
	entry.feet = {}
	for side, name in { [1] = "RightFoot", [-1] = "LeftFoot" } do
		local foot = model:FindFirstChild(name)
		if foot then
			table.insert(entry.feet, { side = side, foot = foot, up = false })
		end
	end
	entry.onStep = onStep
	Weather.start(cfg.Weather, model)
	if head then
		entry.growl = Sfx.loop("BossGrowl", head)
	end
	Bars.track(model)
	startMusic()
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
	local s = Sfx.play("BossRoar", head)
	if s then
		s.RollOffMaxDistance = 300
		s.RollOffMinDistance = 20
	end
	local k = math.clamp(1 - cameraDistance(head.Position) / 90, 0.15, 1)
	FirstPerson.kick(-4 * k, 0, 3 * k)
	task.delay(0.4, FirstPerson.kick, 2 * k, 0, -4 * k)
end

Net.on("Boss", function(e)
	if type(e) ~= "table" then
		return
	end
	if e.kind == "Intro" and typeof(e.boss) == "Instance" then
		task.spawn(track, e.boss)
		roar(e.boss)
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
		if typeof(e.boss) == "Instance" then
			Weather.stop(e.boss)
		end
	elseif e.kind == "Spit" and typeof(e.from) == "Vector3" and typeof(e.to) == "Vector3" then
		Acid.spit(e)
	elseif e.kind == "SummonWarn" and type(e.spots) == "table" then
		Necro.summonWarn(e.spots, e.at or workspace:GetServerTimeNow() + 1)
	elseif e.kind == "Summon" and type(e.spots) == "table" then
		Necro.summon(e.spots, e.rise or 1.4)
	elseif e.kind == "HowlWarn" and typeof(e.boss) == "Instance" then
		Necro.howlWarn(e.boss, e.at or workspace:GetServerTimeNow() + 0.7)
	elseif e.kind == "Howl" and typeof(e.pos) == "Vector3" then
		Necro.howl(e.boss, e.pos, e.radius or 30, e.hold)
	elseif e.kind == "HowlPulse" and typeof(e.pos) == "Vector3" then
		Necro.pulse(e.boss, e.pos, e.radius or 30)
	elseif e.kind == "Fall" and typeof(e.pos) == "Vector3" then
		Impacts.fall(e.pos)
	end
end)

function Boss.start()
	Acid.start()
	Necro.start()
	local folder = workspace:WaitForChild("Zombies")
	folder.ChildAdded:Connect(function(z)
		task.defer(track, z)
	end)
	folder.ChildRemoved:Connect(untrack)
	for _, z in folder:GetChildren() do
		task.spawn(track, z)
	end
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	RunService.PreSimulation:Connect(function(dt)
		for model, entry in live do
			if model.Parent then
				entry.drive(dt)
				-- footfalls: lifted LIFT+ studs off the ground, then back within LAND
				ray.FilterDescendantsInstances = { folder, model }
				for _, f in entry.feet or {} do
					local bottom = f.foot.Position - Vector3.new(0, f.foot.Size.Y / 2, 0)
					local hit = workspace:Raycast(bottom + Vector3.new(0, 1, 0), Vector3.new(0, -6, 0), ray)
					local h = hit and bottom.Y - hit.Position.Y or 5
					if h > 0.55 then
						f.up = true
					elseif f.up and h < 0.25 then
						f.up = false
						entry.onStep(f.side, f.foot, hit and Vector3.new(bottom.X, hit.Position.Y, bottom.Z) or bottom)
					end
				end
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
