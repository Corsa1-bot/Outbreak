-- Load order (fast-load 2026-12-03): what the first seconds in a match need is fetched first, the rest after it.
-- Priority (Preload.start at boot, Preload.gui once Main has built the HUD): the first-person arms, the equipped gun +
-- knife models and their skins, their sounds, the combat / footstep / round sounds, the HUD's images. HUD fonts are the
-- built-in Oswald (rbxasset://, shipped with the client): nothing to fetch.
-- Background (Preload.later): every other sound template (FX/Sfx), weapon FX textures, zombie voices, then the shop's
-- skin tiles, one job at a time after the priority set AND the join loader's map set (ReplicatedFirst attr LoaderDone,
-- ReplicatedFirst.Loader: meshes + textures round the spawn / menu camera), so they never compete. Nothing here blocks
-- the menu.
-- Studio A/B: workspace attr PreloadOff = true -> the old order (no priority pass, background jobs start at once);
-- both modes log when the priority set is fetched: "[Preload] first-person assets ready ...".
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sounds = require(ReplicatedStorage.Shared.Config.Sounds)
local Weapons = require(ReplicatedStorage.Shared.Config.Weapons)
local Shop = require(ReplicatedStorage.Shared.Config.Shop)
local SkinCfg = require(ReplicatedStorage.Shared.Config.Skins)

local player = Players.LocalPlayer
local T0 = os.clock()

local Preload = {}
Preload.off = workspace:GetAttribute("PreloadOff") == true

-- sounds the first seconds of a match play, by name; plus every entry named after the equipped gun / knife
local CORE = {
	-- every gun: dry fire, reload cues, body layer, room tails, pickups
	"DryFire", "MagOut", "MagIn", "Slide", "ShellIn", "GunBody", "GunTailIn", "GunTailOut", "GunGrab", "MagDrop", "ShellClink",
	-- melee + hits
	"KnifeSwing", "KnifeHit", "MeleeWhooshLight", "MeleeWhooshBlade", "MeleeMiss", "MeleeHitBlade", "MeleeHitStab",
	"FleshHit", "FleshHit2", "BodyThud", "HitTick", "HeadTick", "ZombieDeath", "BodyHit",
	-- moving
	"StepBoots", "StepTactical", "StepGear", "StepScuff", "StepCloth", "Jump", "Land",
	-- the round-1 intro + round flow (UI/RoundIntro, UI/RoundFlow, Camera/SpawnCam)
	"CamWhoosh", "RadioIntro", "RadioSquelch", "RadioLastUntilDawn", "Round1Slam", "Round1Boom", "RoundStart",
}

local CONTENT = {
	MeshPart = { "MeshId", "TextureID" },
	SpecialMesh = { "MeshId", "TextureId" },
	FileMesh = { "MeshId", "TextureId" },
	Decal = { "Texture" },
	Texture = { "Texture" },
	ImageLabel = { "Image" },
	ImageButton = { "Image" },
	SurfaceAppearance = { "ColorMap", "NormalMap", "RoughnessMap", "MetalnessMap" },
	ParticleEmitter = { "Texture" },
	Beam = { "Texture" },
	Trail = { "Texture" },
	Sound = { "SoundId" },
}

local ids, seen = {}, {} -- the priority set's content ids (for the ready log)
local function addId(id)
	if type(id) == "string" and id ~= "" and not seen[id] then
		seen[id] = true
		table.insert(ids, id)
	end
end
-- content ids of a tree; returns whether it held any
local function collect(root: Instance): boolean
	local n = #ids
	local all = root:GetDescendants()
	table.insert(all, root)
	for _, d in all do
		for class, props in CONTENT do
			if d:IsA(class) then
				for _, prop in props do
					local ok, v = pcall(function()
						return (d :: any)[prop]
					end)
					if ok then
						addId(v)
					end
				end
			end
		end
	end
	return #ids > n
end

local function sound(id: number): Sound
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. id
	addId(s.SoundId)
	return s
end

local function soundsFor(names: { string }, list)
	for _, name in names do
		local cfg = Sounds[name]
		if cfg then
			for _, id in cfg.Ids or { cfg.Id } do
				if id and id ~= 0 then
					table.insert(list, sound(id))
				end
			end
		end
	end
end

local function equipped(): { string }
	return { player:GetAttribute("StartGun") or Shop.Defaults.Gun, player:GetAttribute("StartKnife") or Shop.Defaults.Knife }
end

local SKIN_TEX = {}
for _, s in SkinCfg.List do
	SKIN_TEX[s.Key] = s.Texture
end

-- stage 1: arms, equipped models, their skins and sounds, the core sounds
local function stageModels()
	local list = {}
	local models = ReplicatedStorage:WaitForChild("Models", 30)
	local arms = models and models:FindFirstChild("Arms")
	if arms and collect(arms) then
		table.insert(list, arms)
	end
	local sleeves = models and models:FindFirstChild("ArmSleeves")
	if sleeves and collect(sleeves) then
		table.insert(list, sleeves)
	end
	local names = table.clone(CORE)
	for _, w in equipped() do
		local m = models and models:FindFirstChild("Weapons") and models.Weapons:FindFirstChild(w)
		if m and collect(m) then
			table.insert(list, m)
		end
		local tex = SKIN_TEX[player:GetAttribute("Skin_" .. w) or ""]
		if tex and tex ~= 0 then
			addId("rbxassetid://" .. tex)
			table.insert(list, "rbxassetid://" .. tex)
			addId("rbxassetid://98551930641826") -- Skin's sheen layer
			table.insert(list, "rbxassetid://98551930641826")
		end
		local cfg = Weapons[w]
		if cfg and type(cfg.Fire) == "string" then
			table.insert(names, cfg.Fire)
		end
		for name in Sounds do
			if string.sub(name, 1, #w) == w then
				table.insert(names, name)
			end
		end
	end
	soundsFor(names, list)
	return list
end

local waiting = {} -- background jobs queued before the priority set finished
local priorityDone = false
local guiList: { Instance }? = nil
local guiSignal = Instance.new("BindableEvent")

local function preload(list)
	-- a bare image id string can read Failure (a not-yet-cached card did, 2026-12-14): fetch it through a Decal
	for i, v in list do
		if type(v) == "string" then
			local d = Instance.new("Decal")
			d.Texture = v
			list[i] = d
		end
	end
	if #list > 0 then
		pcall(function()
			ContentProvider:PreloadAsync(list)
		end)
	end
end

local function runLater()
	-- the loader's map textures round the spawn come before shop tiles / voices (capped: the loader itself stops at 25 s)
	local RF = game:GetService("ReplicatedFirst")
	local t0 = os.clock()
	while not Preload.off and not RF:GetAttribute("LoaderDone") and os.clock() - t0 < 30 do
		task.wait(0.1)
	end
	priorityDone = true
	local jobs = waiting
	waiting = nil
	table.sort(jobs, function(a, b)
		return a.rank < b.rank or (a.rank == b.rank and a.n < b.n)
	end)
	for _, job in jobs do
		local ok, err = pcall(job.fn)
		if not ok then
			warn("[Preload] " .. job.label .. ": " .. tostring(err))
		end
	end
	print(("[Preload] background done %.2f s after client start"):format(os.clock() - T0))
end

-- the ready log: polls the priority set's fetch status (both modes, so the old order can be timed the same way)
local function watch()
	task.spawn(function()
		repeat
			task.wait(0.05)
		until guiList ~= nil or os.clock() - T0 > 60
		local deadline = os.clock() + 120
		while os.clock() < deadline do
			local left = 0
			for _, id in ids do
				local st = ContentProvider:GetAssetFetchStatus(id)
				if st == Enum.AssetFetchStatus.None or st == Enum.AssetFetchStatus.Loading then
					left += 1
				end
			end
			if left == 0 then
				break
			end
			task.wait(0.05)
		end
		local dt = os.clock() - T0
		ReplicatedStorage:SetAttribute("PreloadReady", dt)
		print(("[Preload] first-person assets ready %.2f s after client start (%d assets, %s)"):format(dt, #ids, Preload.off and "old order" or "priority"))
	end)
end

function Preload.start()
	watch()
	if Preload.off then
		-- old order: nothing preloaded up front, background jobs run as they register; still collect ids to time them
		task.spawn(function()
			stageModels()
		end)
		runLater()
		return
	end
	task.spawn(function()
		preload(stageModels())
		-- stage 2: the HUD's images once Main has built it (Preload.gui)
		if not guiList then
			guiSignal.Event:Wait()
		end
		preload(guiList :: { Instance })
		runLater()
	end)
end

-- Main calls this once every UI module is built: the in-match HUD's images join the priority set
function Preload.gui(roots: { Instance })
	local list = {}
	for _, r in roots do
		if collect(r) then
			table.insert(list, r)
		end
	end
	guiList = list
	guiSignal:Fire()
end

-- a background job: runs after the priority set, one at a time, lowest rank first (then in the order queued).
-- Ranks: 0 skins in the lobby, 1 match sounds, 2 match FX, 3 zombie voices, 9 menu extras (skins in a match)
function Preload.later(label: string, fn: () -> (), rank: number?)
	if priorityDone then
		task.spawn(fn)
	else
		table.insert(waiting, { label = label, fn = fn, rank = rank or 5, n = #waiting + 1 })
	end
end

return Preload
